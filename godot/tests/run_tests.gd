extends SceneTree
## Checks that the GDScript engines reproduce the JavaScript engines (expected.json is written by tools/dump_godot_data.js).
## Run: godot --headless --path godot --script res://tests/run_tests.gd
const TOL := 1e-9
var fails := 0
var checked := 0
var max_rel := 0.0

func _initialize() -> void:
	var txt := FileAccess.get_file_as_string("res://tests/expected.json")
	var exp: Dictionary = JSON.parse_string(txt)
	var sched := {"rate": [2, 5, 9, 3, 6], "tax": [15, 25, 38, 20, 30], "spend": [30, 20, 12, 25, 18], "reserve": [5, 10, 18, 10, 8], "subsidy": [0, 3, 7, 2, 2],
		"minwage": [80, 95, 115, 95, 100], "edu": [0, 2, 4, 2, 3], "tariff": [0, 5, 25, 5, 0], "ctrl": [0, 35, 0, 70, 0], "dep": [1, 0, 2, 1, 1]}
	for seed_s in exp["dial"]:
		var g := DialSim.new_game(int(seed_s))
		var want: Array = exp["dial"][seed_s]
		for k in 5:
			for key in sched:
				g["P"][key] = sched[key][k]
			var ev := DialSim.roll_events(g)
			var mods := {"events": ev}
			for e in ev:
				if e["t"] == "panic":
					mods["bail"] = 1 + (k % 3)
					if mods["bail"] == 3: mods["liq"] = true
				if e["t"] == "drought":
					if k % 2 == 0: mods["aid"] = true
					else: mods["imp"] = true
				if e["t"] == "energy" and k % 2 == 0: mods["sub"] = true
			var r := DialSim.sim_year(g, mods)
			var w: Dictionary = want[k]
			var tag := "dial seed %s year %d" % [seed_s, k]
			cmp(tag + " events", ev.map(func(e): return e["t"]), w["events"])
			cmp(tag + " res", {"evt": r["evt"], "growth": r["growth"], "start": r["start"], "end": r["end"]}, w["res"])
			var S: Dictionary = g["S"]
			cmp(tag + " S", {"Y": S["Y"], "Yp": S["Yp"], "infl": S["infl"], "debt": S["debt"], "bank": S["bank"], "unemp": S["unemp"], "over": S["over"], "short": S["short"], "boom": S["boom"], "year": S["year"]}, w["S"])
			cmp(tag + " trust", g["trust"], w["trust"])
	for key in exp["plan"]:
		var parts: PackedStringArray = key.split(":")
		var g2 := PlanSim.new_game(int(parts[1]), parts[0])
		var want2: Array = exp["plan"][key]
		for k in 5:
			g2["P"]["proc"] = [.15, .25, .35, .25, .2][k]
			g2["P"]["camp"] = [1.0, .6, .2, 1.0, .6][k]
			g2["P"]["inv"] = [.3, .4, .2, .3, .3][k]
			g2["P"]["imp"] = [0.0, 10.0, 0.0, 20.0, 0.0][k]
			var ev2 := PlanSim.roll_events(g2)
			var r2 := PlanSim.sim_year(g2, {"events": ev2, "audit": k % 2 == 1})
			var w2: Dictionary = want2[k]
			var want_core := {}
			for f in r2:
				want_core[f] = w2[f]
			cmp("plan %s year %d" % [key, k], r2, want_core)
	print("checked ", checked, " values, ", fails, " mismatches, max relative difference ", max_rel)
	print("PASS" if fails == 0 else "FAIL")
	quit(1 if fails > 0 else 0)

func cmp(tag: String, a, b) -> void:
	if a is Dictionary:
		for k in a:
			cmp(tag + "." + str(k), a[k], b.get(k))
	elif a is Array:
		checked += 1
		if a.size() != b.size() or str(a) != str(b):
			fails += 1; print("MISMATCH ", tag, " ", a, " vs ", b)
	elif (a is float or a is int) and (b is float or b is int):
		checked += 1
		var rel: float = absf(float(a) - float(b)) / maxf(1.0, absf(float(b)))
		max_rel = maxf(max_rel, rel)
		if rel > TOL:
			fails += 1; print("MISMATCH ", tag, " ", a, " vs ", b)
	else:
		checked += 1
		if a != b and not (a == null and b == null):
			fails += 1; print("MISMATCH ", tag, " ", a, " vs ", b)
