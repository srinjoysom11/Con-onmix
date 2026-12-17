extends Node2D
## CON-ONMIX, Godot 4 slice: walk a town street, open policy menus at the buildings, submit the plan at the Palace.
## Engines are the GDScript ports in res://engine (verified equal to the web engines by tests/run_tests.gd).
## Controls: A/D or arrows walk, E or Enter at a door, 1-3 choose, Esc back. Mouse/touch: click an option or a door.

const W := 640
const H := 360
const GY := 262            # ground line
const YEARS := 5
const BANK_HIDE := 0.65    # design assumption, grade C (same as web build)
const PAL := {
	"sky0": Color("0b1030"), "sky1": Color("1a2060"), "sky2": Color("3a2a78"), "ground": Color("2a2a3a"), "grass": Color("1f5a2a"),
	"ink": Color("f4f0d8"), "dim": Color("8a88a8"), "gold": Color("ffd23f"), "red": Color("e8453c"), "green": Color("5fd35f"),
	"blue": Color("4aa3ff"), "panel": Color("101428"), "edge": Color("ffd23f")}

var data: Dictionary
var state := "title"       # title, regime, play, menu, evt, sim, report, end
var regime := "CAP"
var g: Dictionary
var spots: Dictionary      # id -> {name,npc,qs}
var order: Array = []      # building ids left to right (palace last)
var bx := {}               # id -> centre x
var px := 60.0
var face := 1
var step := 0.0
var cur_id := ""
var cur_q := 0
var hover := 0
var answered := {}         # building id -> {k: option index}
var reg_i := 0
var capital := 3
var stress_year := -1
var evt_queue: Array = []
var evt_mods := {}
var last_res := {}
var log_years: Array = []
var tick := 0
var toast := ""
var toast_t := 0
var click_boxes: Array = []  # [Rect2, action]
var demo_steps: Array = []
var demo_i := 0
var shot_dir := ""

func _ready() -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/policies.json"))
	RenderingServer.set_default_clear_color(PAL["sky0"])
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--shots="):
			shot_dir = a.substr(8)
			demo_steps = _demo_script()
	set_process_unhandled_input(true)

# ---------------------------------------------------------------- game flow
func start_game(r: String) -> void:
	regime = r
	var seed_v: int = int(Time.get_unix_time_from_system()) % 100000
	if shot_dir != "":
		seed_v = 7
	if r == "CAP":
		g = DialSim.new_game(seed_v)
		spots = data["dial"]
		order = ["farm", "market", "hall", "bank", "treasury", "palace"]
	else:
		g = PlanSim.new_game(seed_v, r)
		spots = data["plan"]
		order = ["farm", "market", "factory", "treasury", "palace"]
	var span := float(W - 120) / float(order.size() - 1)
	for i in order.size():
		bx[order[i]] = 60.0 + span * i
	answered = {}
	capital = 3
	stress_year = -1
	log_years = []
	px = 40.0
	state = "play"
	say("WALK TO A DOOR AND PRESS E. FINISH THE YEAR AT THE PALACE.")

func say(t: String) -> void:
	toast = t
	toast_t = 360

func is_plan() -> bool:
	return g.get("kind", "") == "plan"

func name_of(id: String) -> String:
	if id == "palace": return "PALACE"
	if is_plan():
		return data["planNames"].get(id, id.to_upper())
	return spots[id]["name"] if spots.has(id) else id.to_upper()

func has_menu(id: String) -> bool:
	return spots.has(id) and not spots[id]["qs"].is_empty()

func near_door() -> String:
	for id in order:
		if absf(px - bx[id]) < 34.0:
			return id
	return ""

func open_building(id: String) -> void:
	if id == "palace":
		cur_id = "palace"
		cur_q = 0
		hover = 0
		state = "menu"
	elif has_menu(id):
		cur_id = id
		cur_q = 0
		hover = 0
		state = "menu"
	else:
		say("%s: NOTHING TO DECIDE HERE. WATCH THE STREET INSTEAD." % name_of(id))

func palace_options() -> Array:
	var o := []
	o.append(["SUBMIT THE PLAN", "go", "RUNS THE YEAR WITH YOUR CURRENT SETTINGS."])
	if is_plan():
		o.append(["SUBMIT WITH AN AUDIT (1 CAPITAL)", "audit", "SENDS INSPECTORS TO COUNT THE REAL HARVEST. YOU SEE TRUE NUMBERS AND PLAN ON THEM. CAPITAL LEFT: %d" % g["S"]["capital"]])
	else:
		o.append(["SUBMIT WITH A BANK STRESS TEST (1 CAPITAL)", "audit", "SHOWS THE TRUE STATE OF THE BANKS THIS YEAR. CAPITAL LEFT: %d" % capital])
	o.append(["LEAVE", "leave", "GO BACK TO THE STREET."])
	return o

func choose(i: int) -> void:
	if state == "menu":
		if cur_id == "palace":
			var opts := palace_options()
			if i >= opts.size(): return
			var kind: String = opts[i][1]
			if kind == "leave":
				state = "play"
			else:
				submit(kind == "audit")
			return
		var qs: Array = spots[cur_id]["qs"]
		var q: Dictionary = qs[cur_q]
		if i >= q["o"].size(): return
		var val = q["o"][i][1]
		g["P"][q["k"]] = val
		if not answered.has(cur_id): answered[cur_id] = {}
		answered[cur_id][q["k"]] = i
		cur_q += 1
		hover = 0
		if cur_q >= qs.size():
			state = "play"
			say("%s: POLICY SET." % name_of(cur_id))
	elif state == "evt":
		var item: Dictionary = evt_queue[0]
		var opt: Array = item["opts"][i] if i < item["opts"].size() else []
		if opt.is_empty(): return
		for k in opt[1]:
			evt_mods[k] = opt[1][k]
		evt_queue.pop_front()
		hover = 0
		if evt_queue.is_empty():
			run_year()

func submit(audit: bool) -> void:
	var aud := audit
	if audit and not is_plan():
		if capital <= 0:
			say("NO POLITICAL CAPITAL LEFT.")
			return
		capital -= 1
		stress_year = g["S"]["year"]
		aud = false
	if audit and is_plan() and g["S"]["capital"] <= 0:
		say("NO POLITICAL CAPITAL LEFT.")
		return
	var events: Array = PlanSim.roll_events(g) if is_plan() else DialSim.roll_events(g)
	evt_mods = {"events": events, "audit": aud}
	evt_queue = []
	if not is_plan():
		for e in events:
			match e["t"]:
				"panic":
					evt_queue.append({"title": "FINANCIAL PANIC: DEPOSITORS ARE QUEUEING AT THE BANKS", "ev": "GRADE B: DIAMOND-DYBVIG 1983 (RUNS), KEYNES",
						"opts": [["RESCUE THE BANKS", {"bail": 1}, "STOPS THE RUN FAST. ADDS 8 TO PUBLIC DEBT."],
							["LET WEAK BANKS FAIL", {"bail": 2}, "NO COST NOW. UNEMPLOYMENT AND CREDIT SUFFER."],
							["EMERGENCY LIQUIDITY", {"bail": 3, "liq": true}, "LEND TO SOLVENT BANKS. ADDS 2 TO DEBT."]]})
				"drought":
					evt_queue.append({"title": "DROUGHT HITS THE FARMS", "ev": "GRADE C: GAME EVENT",
						"opts": [["EMERGENCY FARM AID", {"aid": true}, "HALVES THE HARVEST LOSS. ADDS 2 TO DEBT."],
							["IMPORT GRAIN", {"imp": true}, "AVOIDS THE LOSS BUT PUSHES PRICES A LITTLE."],
							["DO NOTHING", {}, "THE FARMS TAKE THE FULL HIT."]]})
				"energy":
					evt_queue.append({"title": "ENERGY PRICE SHOCK", "ev": "GRADE C: GAME EVENT",
						"opts": [["SUBSIDISE ENERGY", {"sub": true}, "SOFTENS PRICES. ADDS 3 TO DEBT."], ["DO NOTHING", {}, "PRICES RISE FOR EVERYONE."]]})
	if evt_queue.is_empty():
		run_year()
	else:
		state = "evt"
		hover = 0

func run_year() -> void:
	var res: Dictionary = PlanSim.sim_year(g, evt_mods) if is_plan() else DialSim.sim_year(g, evt_mods)
	last_res = res
	var S: Dictionary = g["S"]
	log_years.append({"year": S["year"], "res": res.duplicate(true), "deaths": float(S["deaths"]) if is_plan() else 0.0,
		"bank": float(S["bank"]) if not is_plan() else 1.0})
	state = "sim"
	tick = 0

# ---------------------------------------------------------------- input
func press(a: String) -> void:
	match state:
		"title":
			if a == "ok": state = "regime"
		"regime":
			if a == "left": reg_i = posmod(reg_i - 1, 3)
			elif a == "right": reg_i = posmod(reg_i + 1, 3)
			elif a == "ok": start_game(data["regimes"][reg_i]["id"])
			elif a == "back": state = "title"
		"play":
			if a == "ok":
				var d := near_door()
				if d != "": open_building(d)
				else: say("NO DOOR HERE. WALK TO A BUILDING.")
		"menu":
			var n: int = palace_options().size() if cur_id == "palace" else int(spots[cur_id]["qs"][cur_q]["o"].size())
			if a == "up": hover = posmod(hover - 1, n)
			elif a == "down": hover = posmod(hover + 1, n)
			elif a == "ok": choose(hover)
			elif a == "back": state = "play"
			elif a in ["1", "2", "3"]: choose(int(a) - 1)
		"evt":
			var n2: int = evt_queue[0]["opts"].size()
			if a == "up": hover = posmod(hover - 1, n2)
			elif a == "down": hover = posmod(hover + 1, n2)
			elif a == "ok": choose(hover)
			elif a in ["1", "2", "3"]: choose(int(a) - 1)
		"report":
			if a == "ok":
				if g["S"]["year"] >= YEARS: state = "end"
				else: state = "play"; say("YEAR %d. WALK THE STREET, SET POLICY, THEN SUBMIT AT THE PALACE." % (g["S"]["year"] + 1))
		"end":
			if a == "ok": state = "title"

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		match ev.keycode:
			KEY_ENTER, KEY_KP_ENTER, KEY_E, KEY_SPACE: press("ok")
			KEY_ESCAPE: press("back")
			KEY_LEFT: press("left")
			KEY_RIGHT: press("right")
			KEY_UP: press("up")
			KEY_DOWN: press("down")
			KEY_1: press("1")
			KEY_2: press("2")
			KEY_3: press("3")
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		click_at(get_global_mouse_position())
	elif ev is InputEventScreenTouch and ev.pressed:
		click_at(get_canvas_transform().affine_inverse() * ev.position)

func click_at(p: Vector2) -> void:
	for b in click_boxes:
		if (b[0] as Rect2).has_point(p):
			var a: String = b[1]
			if a.begins_with("opt"):
				if state == "menu" or state == "evt": choose(int(a.substr(3)))
			elif a.begins_with("reg"):
				reg_i = int(a.substr(3)); press("ok")
			elif a.begins_with("door"):
				var id := a.substr(4)
				px = bx[id]; open_building(id)
			else:
				press(a)
			return
	if state in ["title", "report", "end", "regime"]:
		press("ok")

# ---------------------------------------------------------------- update
func _process(_d: float) -> void:
	tick += 1
	if toast_t > 0: toast_t -= 1
	if state == "play":
		var dir := 0.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): dir -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): dir += 1.0
		if dir != 0.0:
			px = clampf(px + dir * 2.2, 16.0, W - 16.0)
			face = int(dir)
			step += 0.18
	if state == "sim" and tick > 50:
		state = "report"
	if demo_i < demo_steps.size() and tick >= int(demo_steps[demo_i][0]):
		_run_demo(demo_steps[demo_i])
		demo_i += 1
	queue_redraw()

# ---------------------------------------------------------------- drawing helpers
func R(x: float, y: float, w: float, h: float, c: Color) -> void:
	draw_rect(Rect2(x, y, w, h), c)

func T(s: String, x: float, y: float, c: Color = PAL["ink"], sc: int = 1, shadow: bool = true) -> void:
	var cx := x
	for ch in s:
		var t := Font7.glyph(ch)
		if t != null:
			if shadow:
				draw_texture_rect(t, Rect2(cx + sc, y + sc, 5 * sc, 7 * sc), false, Color(0, 0, 0, .75))
			draw_texture_rect(t, Rect2(cx, y, 5 * sc, 7 * sc), false, c)
		cx += 6 * sc

func TC(s: String, cx: float, y: float, c: Color = PAL["ink"], sc: int = 1) -> void:
	T(s, cx - Font7.width(s, sc) / 2.0, y, c, sc)

func wrap_text(s: String, maxch: int) -> Array:
	var lines := []
	var cur := ""
	for w in s.split(" "):
		if cur.length() + w.length() + (1 if cur != "" else 0) > maxch:
			lines.append(cur); cur = w
		else:
			cur = (cur + " " + w) if cur != "" else w
	if cur != "": lines.append(cur)
	return lines

func panel(x: float, y: float, w: float, h: float) -> void:
	R(x - 2, y - 2, w + 4, h + 4, Color.BLACK)
	R(x, y, w, h, PAL["panel"])
	R(x, y, w, 2, PAL["edge"]); R(x, y + h - 2, w, 2, PAL["edge"])
	R(x, y, 2, h, PAL["edge"]); R(x + w - 2, y, 2, h, PAL["edge"])

func badge(grade: String, x: float, y: float) -> void:
	var c: Color = {"A": PAL["green"], "B": PAL["gold"], "C": PAL["red"]}.get(grade, PAL["dim"])
	R(x, y - 1, 9, 9, c)
	T(grade, x + 2, y, Color.BLACK, 1, false)

# ---------------------------------------------------------------- scene
func _draw() -> void:
	click_boxes = []
	match state:
		"title": draw_title()
		"regime": draw_regime()
		"end":
			draw_street()
			draw_end()
		_:
			draw_street()
			draw_hud()
			if state == "menu": draw_menu()
			elif state == "evt": draw_evt()
			elif state == "sim": draw_sim()
			elif state == "report": draw_report()
			if toast_t > 0 and state == "play":
				panel(40, H - 54, W - 80, 20)
				TC(toast, W / 2.0, H - 48, PAL["ink"])
			if state == "play":
				var d := near_door()
				if d != "":
					TC("[E] " + name_of(d), px, GY - 150, PAL["gold"])

func draw_sky() -> void:
	R(0, 0, W, 90, PAL["sky0"]); R(0, 90, W, 60, PAL["sky1"]); R(0, 150, W, 120, PAL["sky2"])
	for i in 40:
		var sx := float((i * 97) % W); var sy := float((i * 53) % 130)
		if (tick / 20 + i) % 7 != 0: R(sx, sy, 2, 2, Color(1, 1, .9, .8))
	R(W - 90, 40, 26, 26, PAL["ink"]); R(W - 82, 40, 20, 26, PAL["sky0"].lerp(PAL["ink"], .15))
	R(W - 90, 40, 26, 26, Color(.95, .93, .8)); R(W - 78, 36, 24, 30, PAL["sky0"])

func draw_street() -> void:
	draw_sky()
	R(0, GY, W, H - GY, PAL["ground"])
	R(0, GY, W, 6, PAL["grass"])
	for x in range(0, W, 24): R(x, GY + 30, 12, 3, Color(.35, .35, .45))
	if state == "title" or state == "regime" or g.is_empty(): return
	var S: Dictionary = g["S"]
	for id in order:
		draw_building(id)
	# street cues use the TRUE state at the end of last year
	var short: float = S["short"]
	if is_plan():
		if S["sev"] > 0:
			for i in clampi(int(S["sev"] * 8) + 2, 2, 9):
				draw_person(bx["farm"] - 30 + i * 9, GY + 26, Color("6b6b7b"), true)
	else:
		if S["bank"] < .35 and S["year"] > 0:
			for i in 8: draw_person(bx["bank"] - 34 + i * 9, GY + 26, Color("c9a06a"), false)
	for i in clampi(int(short * 6), 0, 8):
		draw_person(bx["market"] + 30 + i * 9, GY + 24, Color("b0b0c0"), false)
	draw_player()

func draw_building(id: String) -> void:
	var cx: float = bx[id]
	var w := 64.0; var h := 110.0
	var cols := {"farm": Color("8a5a2a"), "market": Color("3a7a5a"), "hall": Color("7a3a5a"), "bank": Color("3a5a9a"), "treasury": Color("6a6a8a"),
		"palace": Color("c9a23a"), "factory": Color("7a4a3a")}
	var c: Color = cols.get(id, Color("555566"))
	var x := cx - w / 2.0; var y := GY - h
	if id == "palace":
		w = 76.0; x = cx - w / 2.0; h = 130.0; y = GY - h
		R(x, y, w, h, c); R(x - 4, y - 8, w + 8, 10, c.lightened(.2))
		for i in 5: R(x + 6 + i * 14, y + 10, 6, 70, c.lightened(.3))
	else:
		R(x, y, w, h, c); R(x, y, w, 8, c.darkened(.35))
		for r in 3:
			for q in 3:
				var lit := ((r * 3 + q + int(cx)) % 4 != 0)
				R(x + 8 + q * 18, y + 18 + r * 20, 10, 12, Color("ffe08a") if lit else Color("1a1a2a"))
	R(cx - 7, GY - 28, 14, 28, Color("1a1020")); R(cx + 3, GY - 15, 2, 2, PAL["gold"])
	var nm := name_of(id)
	var near := absf(px - cx) < 34.0
	R(cx - Font7.width(nm) / 2.0 - 4, y - 14, Font7.width(nm) + 8, 11, Color.BLACK)
	T(nm, cx - Font7.width(nm) / 2.0, y - 12, PAL["gold"] if near else PAL["ink"], 1, false)
	if has_menu(id) or id == "palace":
		click_boxes.append([Rect2(x, y, w, h), "door" + id])
	# bank closed sign
	if id == "bank" and not is_plan() and g["S"]["bank"] < .35 and g["S"]["year"] > 0:
		R(cx - 22, GY - 60, 44, 14, PAL["red"]); TC("CLOSED", cx, GY - 57, Color.WHITE)
	if id == "market" and g["S"]["short"] > .5:
		R(x + 4, y + 92, w - 8, 10, Color("1a1a2a")); TC("EMPTY SHELVES", cx, y + 93, PAL["red"])

func draw_person(x: float, y: float, c: Color, thin: bool) -> void:
	var w := 4 if thin else 6
	R(x, y - 18, w, 6, Color("e0b080"))
	R(x - 1, y - 12, w + 2, 9 if not thin else 10, c)
	R(x, y - 3, 2, 5, Color("202030")); R(x + w - 2, y - 3, 2, 5, Color("202030"))

func draw_player() -> void:
	var x := px; var y := GY + 30.0
	var bob := 0 if state != "play" else int(sin(step * 2) * 1.5)
	var legs := int(step) % 2
	R(x - 5, y - 30 + bob, 10, 8, Color("e0b080"))
	R(x - 5, y - 32 + bob, 10, 4, Color("3a2a1a"))
	R(x - 6, y - 22 + bob, 12, 12, Color("2a4aa0")); R(x - 1, y - 22 + bob, 2, 12, PAL["red"])
	R(x - 5 + legs * 2, y - 10, 4, 10, Color("202040")); R(x + 1 - legs * 2, y - 10, 4, 10, Color("202040"))
	R(x + face * 3 - 1, y - 28 + bob, 2, 2, Color.BLACK)

func draw_hud() -> void:
	var S: Dictionary = g["S"]
	R(0, 0, W, 26, Color(0, 0, 0, .85)); R(0, 26, W, 2, PAL["edge"])
	var reg_name: String = ""
	for r in data["regimes"]:
		if r["id"] == regime: reg_name = r["name"]
	T(reg_name, 6, 4, PAL["gold"])
	T("YEAR %d OF %d" % [mini(S["year"] + 1, YEARS), YEARS], 6, 14, PAL["ink"])
	var x := 200
	if is_plan():
		var gr: float = 0.0 if S["hist"].size() < 2 else (S["gdpRep"] / S["gdpPrevRep"] - 1) * 100
		T("REPORTED GDP* %+.1f%%" % gr, x, 4, PAL["ink"])
		T("GRAIN* %d" % int(S["grainRep"]), x, 14, PAL["ink"])
		T("CAPITAL %d" % S["capital"], x + 140, 4, PAL["gold"])
		T("APPROVAL %d/5" % S["approval"], x + 140, 14, PAL["ink"])
		T("* REPORTED, NOT VERIFIED", x + 260, 9, PAL["dim"])
	else:
		var Y: float = S["Y"]
		var rb: float = minf(1.0, S["bank"] + (1.0 - S["bank"]) * BANK_HIDE)
		var shown: bool = (stress_year == int(S["year"]))
		T("OUTPUT %d" % int(Y), x, 4, PAL["ink"])
		T("INFLATION %.1f%%" % (S["infl"] * 100), x, 14, PAL["ink"])
		T("UNEMP %.1f%%" % S["unemp"], x + 120, 4, PAL["ink"])
		T("DEBT %d" % int(S["debt"]), x + 120, 14, PAL["ink"])
		T("BANKS %s%d%%" % ["" if shown else "*", int(100 * (S["bank"] if shown else rb))], x + 220, 4, PAL["green"] if shown else PAL["ink"])
		T("CAPITAL %d" % capital, x + 220, 14, PAL["gold"])
		T("TRUST %d%%" % int(g["trust"] * 100), x + 320, 4, PAL["ink"])
	R(0, H - 30, W, 30, Color(0, 0, 0, .0))

func draw_menu() -> void:
	var px0 := 60.0; var py0 := 40.0; var pw := W - 120.0; var ph := 250.0
	panel(px0, py0, pw, ph)
	var opts := []
	var title := ""
	var evg := ""
	var src := ""
	if cur_id == "palace":
		title = "THE PALACE. SUBMIT YOUR PLAN FOR YEAR %d." % (g["S"]["year"] + 1)
		for o in palace_options(): opts.append([o[0], o[2]])
	else:
		var q: Dictionary = spots[cur_id]["qs"][cur_q]
		title = "%s: %s" % [spots[cur_id]["npc"], q["q"]]
		evg = q["ev"][0]; src = q["ev"][1]
		for o in q["o"]: opts.append([o[0], o[2]])
	var y := py0 + 10.0
	for l in wrap_text(title, 88):
		T(l, px0 + 12, y, PAL["ink"]); y += 11
	if evg != "":
		y += 3
		badge(evg, px0 + 12, y)
		T(("EVIDENCE GRADE %s: %s" % [evg, src]) if evg != "C" else ("ASSUMPTION (GRADE C): " + src.trim_prefix("DESIGN ASSUMPTION").trim_prefix(" ").trim_prefix("(").trim_suffix(")")), px0 + 26, y, PAL["dim"])
		y += 14
	y += 6
	for i in opts.size():
		var sel: bool = (i == hover)
		var r := Rect2(px0 + 10, y, pw - 20, 18)
		R(r.position.x, r.position.y, r.size.x, r.size.y, PAL["blue"].darkened(.5) if sel else Color(1, 1, 1, .05))
		if sel: R(r.position.x, r.position.y, 3, 18, PAL["gold"])
		T("%d  %s" % [i + 1, opts[i][0]], px0 + 20, y + 5, PAL["gold"] if sel else PAL["ink"])
		click_boxes.append([r, "opt%d" % i])
		y += 22
	y += 4
	R(px0 + 10, y, pw - 20, 1, PAL["dim"]); y += 6
	for l in wrap_text(opts[hover][1], 88):
		T(l, px0 + 14, y, PAL["dim"]); y += 11
	T("1-3 OR CLICK TO CHOOSE.  ESC TO LEAVE.", px0 + 12, py0 + ph - 14, PAL["dim"])
	click_boxes.append([Rect2(px0, py0, pw, ph), "noop"])

func draw_evt() -> void:
	var item: Dictionary = evt_queue[0]
	var px0 := 70.0; var py0 := 50.0; var pw := W - 140.0
	panel(px0, py0, pw, 230)
	var y := py0 + 12
	for l in wrap_text(item["title"], 80):
		T(l, px0 + 12, y, PAL["red"]); y += 11
	T(item["ev"], px0 + 12, y + 2, PAL["dim"]); y += 20
	for i in item["opts"].size():
		var sel: bool = (i == hover)
		R(px0 + 10, y, pw - 20, 18, PAL["blue"].darkened(.5) if sel else Color(1, 1, 1, .05))
		T("%d  %s" % [i + 1, item["opts"][i][0]], px0 + 20, y + 5, PAL["gold"] if sel else PAL["ink"])
		click_boxes.append([Rect2(px0 + 10, y, pw - 20, 18), "opt%d" % i])
		y += 22
	y += 4
	for l in wrap_text(item["opts"][hover][2], 80):
		T(l, px0 + 14, y, PAL["dim"]); y += 11

func draw_sim() -> void:
	R(0, 0, W, H, Color(0, 0, 0, .55))
	var dots := ".".repeat(1 + (tick / 8) % 3)
	TC("THE YEAR PASSES" + dots, W / 2.0, H / 2.0 - 4, PAL["gold"], 2)

func draw_report() -> void:
	var S: Dictionary = g["S"]
	var r := last_res
	panel(90, 40, W - 180, 270)
	var y := 52.0
	TC("YEAR %d REPORT" % S["year"], W / 2.0, y, PAL["gold"], 2); y += 24
	if r.get("evt") != null:
		TC(str(r["evt"]).to_upper(), W / 2.0, y, PAL["red"]); y += 14
	if is_plan():
		T("REPORTED GROWTH*      %+.1f%%" % r["growthRep"], 106, y, PAL["ink"]); y += 12
		T("PLAN OFFICE TOTAL*    %d" % int(r["endRep"]), 106, y, PAL["ink"]); y += 12
		if r["audit"]:
			T("TRUE GROWTH (AUDIT)   %+.1f%%" % r["growth"], 106, y, PAL["green"]); y += 12
			T("HARVEST TRUE %d  REPORTED %d" % [int(r["grainTrue"]), int(r["grainRep"])], 106, y, PAL["green"]); y += 12
			T("VILLAGE FOOD %d (SUBSISTENCE %d)" % [int(r["ruralFood"]), int(PlanSim.SUBSIST)], 106, y, PAL["green"] if r["ruralFood"] >= PlanSim.SUBSIST else PAL["red"]); y += 12
		else:
			T("TRUE FIGURES NOT VERIFIED. ORDER AN AUDIT TO SEE THEM.", 106, y, PAL["dim"]); y += 12
		if S["sev"] > 0:
			y += 4
			T("THE VILLAGES ARE HUNGRY. SEE THE STREET.", 106, y, PAL["red"]); y += 12
		T("APPROVAL %d/5   CAPITAL %d" % [S["approval"], S["capital"]], 106, y + 4, PAL["ink"])
	else:
		T("OUTPUT GROWTH        %+.1f%%" % r["growth"], 106, y, PAL["green"] if r["growth"] > 0 else PAL["red"]); y += 12
		T("INFLATION            %.1f%%" % (S["infl"] * 100), 106, y, PAL["ink"]); y += 12
		T("UNEMPLOYMENT         %.1f%%" % S["unemp"], 106, y, PAL["ink"]); y += 12
		T("PUBLIC DEBT          %d" % int(S["debt"]), 106, y, PAL["ink"]); y += 12
		var rb: float = minf(1.0, S["bank"] + (1.0 - S["bank"]) * BANK_HIDE)
		var shown: bool = (stress_year == int(S["year"]) - 1)
		T("BANK HEALTH%s        %d%%" % ["" if shown else "*", int(100 * (S["bank"] if shown else rb))], 106, y, PAL["green"] if shown else PAL["ink"]); y += 12
		T("* REPORTED HEALTH. A STRESS TEST SHOWS THE TRUTH.", 106, y + 2, PAL["dim"])
	TC("PRESS ENTER", W / 2.0, 292, PAL["gold"])
	click_boxes.append([Rect2(0, 0, W, H), "ok"])

func draw_end() -> void:
	var S: Dictionary = g["S"]
	R(0, 0, W, H, Color(0, 0, 0, .8))
	panel(70, 24, W - 140, 312)
	TC("WHAT REALLY HAPPENED", W / 2.0, 36, PAL["gold"], 2)
	var y := 64.0
	if is_plan():
		var rep := 0.0; var tru := 0.0
		var y0: float = S["hist"][0]["real"]; var yr0: float = S["hist"][0]["rep"]
		var last: Dictionary = S["hist"][S["hist"].size() - 1]
		rep = (pow(last["rep"] / yr0, 1.0 / YEARS) - 1) * 100
		tru = (pow(last["real"] / y0, 1.0 / YEARS) - 1) * 100
		T("REPORTED GROWTH PER YEAR*   %+.1f%%" % rep, 86, y, PAL["ink"]); y += 12
		T("TRUE GROWTH PER YEAR        %+.1f%%" % tru, 86, y, PAL["green"]); y += 12
		T("FAMINE YEARS                %d" % S["famineYears"], 86, y, PAL["red"] if S["famineYears"] > 0 else PAL["ink"]); y += 12
		T("MODEL DEATHS                %.1f%% OF POPULATION" % (S["deaths"] * 100), 86, y, PAL["red"] if S["deaths"] > 0 else PAL["ink"]); y += 18
		for l in wrap_text("THE HISTORICAL RANGE FOR CHINA 1959-61 IS ROUGHLY 16.5 TO 45 MILLION EXCESS DEATHS (GRADE B: DIKOTTER, YANG, AND OTHERS). THE MODEL'S DEATH RATE IS A CALIBRATED ASSUMPTION (GRADE C), NOT A FINDING.", 80):
			T(l, 86, y, PAL["dim"]); y += 11
		y += 8
		for l in wrap_text("LI AND YANG (2005, GRADE A): INFLATED REPORTS FED INTO PROCUREMENT QUOTAS SET ON THOSE REPORTS, WHILE LABOUR LEFT THE FIELDS. YOU CAN TEST THAT BY AUDITING.", 80):
			T(l, 86, y, PAL["ink"]); y += 11
	else:
		var last2: Dictionary = S["hist"][S["hist"].size() - 1]
		var g5 := (pow(last2["real"] / 100.0, 1.0 / YEARS) - 1) * 100
		T("AVERAGE GROWTH PER YEAR     %+.1f%%" % g5, 86, y, PAL["ink"]); y += 12
		T("FINAL INFLATION             %.1f%%" % (S["infl"] * 100), 86, y, PAL["ink"]); y += 12
		T("FINAL UNEMPLOYMENT          %.1f%%" % S["unemp"], 86, y, PAL["ink"]); y += 12
		T("PUBLIC DEBT                 %d" % int(S["debt"]), 86, y, PAL["ink"]); y += 12
		T("TRUE BANK HEALTH            %d%%" % int(S["bank"] * 100), 86, y, PAL["gold"]); y += 18
		for l in wrap_text("THE BANK FIGURE ON YOUR DASHBOARD WAS A REPORTED ONE. WITH BANK RUNS (DIAMOND AND DYBVIG 1983, GRADE B) THE TRUE STATE MATTERS MORE THAN THE REPORT.", 80):
			T(l, 86, y, PAL["dim"]); y += 11
	TC("PRESS ENTER FOR THE TITLE", W / 2.0, 318, PAL["gold"])

func draw_title() -> void:
	draw_sky()
	R(0, GY, W, H - GY, PAL["ground"]); R(0, GY, W, 6, PAL["grass"])
	for i in 9:
		var hh := 40 + (i * 37) % 90
		R(i * 72 + 8, GY - hh, 60, hh, Color("2a2a5a").lerp(Color("4a3a7a"), float(i % 3) / 3.0))
		for r in hh / 14:
			R(i * 72 + 16, GY - hh + 8 + r * 14, 8, 6, Color("ffe08a") if (r + i) % 3 != 0 else Color("1a1a2a"))
	TC("CON-ONMIX", W / 2.0, 70, PAL["gold"], 6)
	TC("THE CHIEF ECONOMIC ADVISOR", W / 2.0, 120, PAL["ink"], 2)
	if (tick / 30) % 2 == 0: TC("PRESS ENTER", W / 2.0, 190, PAL["ink"], 2)
	TC("GODOT 4 PROTOTYPE   ENGINES VERIFIED AGAINST THE WEB BUILD", W / 2.0, H - 18, PAL["dim"])
	click_boxes.append([Rect2(0, 0, W, H), "ok"])

func draw_regime() -> void:
	draw_sky()
	TC("CHOOSE YOUR REGIME", W / 2.0, 20, PAL["gold"], 2)
	for i in 3:
		var r: Dictionary = data["regimes"][i]
		var x := 24.0 + i * 204.0
		var sel: bool = (i == reg_i)
		panel(x, 52, 192, 230)
		if sel: R(x, 52, 192, 230, Color(1, 1, 1, .06))
		var yy := 64.0
		for l in wrap_text(r["name"], 28):
			T(l, x + 10, yy, PAL["gold"] if sel else PAL["ink"], 1); yy += 11
		yy += 6
		for l in wrap_text(r["sub"], 28):
			T(l, x + 10, yy, PAL["ink"]); yy += 11
		yy += 6
		badge(r["ev"], x + 10, yy)
		T("EVIDENCE GRADE %s" % r["ev"], x + 24, yy, PAL["dim"]); yy += 14
		for l in wrap_text(r["src"], 28):
			T(l, x + 10, yy, PAL["dim"]); yy += 11
		click_boxes.append([Rect2(x, 52, 192, 230), "reg%d" % i])
	TC("LEFT/RIGHT TO CHOOSE, ENTER TO BEGIN. OR CLICK A CARD.", W / 2.0, 300, PAL["ink"])

# ---------------------------------------------------------------- headless demo (used to take screenshots)
func _demo_script() -> Array:
	return [[5, "shot:title"], [8, "ok"], [12, "shot:regime"], [14, "right"], [16, "right"], [18, "ok"], [22, "tp:farm"], [24, "ok"], [28, "shot:menu"],
		[30, "3"], [32, "tp:treasury"], [34, "ok"], [36, "3"], [38, "tp:palace"], [40, "ok"], [44, "shot:palace"], [46, "2"], [120, "shot:report"]]

func _run_demo(step_v: Array) -> void:
	var a: String = step_v[1]
	if a.begins_with("shot:"):
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png("%s/%s.png" % [shot_dir, a.substr(5)])
	elif a.begins_with("tp:"):
		px = bx[a.substr(3)]
	else:
		press(a)
