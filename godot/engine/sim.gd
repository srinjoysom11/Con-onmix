class_name DialSim
## GDScript port of engine/sim.js (the quarterly policy-dial economy used by the street game).
## Game state is a Dictionary: {seed, rng, trust, P, S}. Same seed => same numbers as the web build (see tests/run_tests.gd).
const POL0 := {"rate": 5, "tax": 25, "spend": 20, "reserve": 10, "subsidy": 2, "minwage": 95, "edu": 2, "tariff": 5, "ctrl": 0, "dep": 1}
const B := {"mpc": .75, "invAnimal": 1.0, "rateSens": 1.2, "bankRisk": .8, "farmVol": .08, "wageStick": .6, "infExp": .4}

static func new_game(seed: int) -> Dictionary:
	var g := {"seed": seed, "rng": Mulberry.new(seed), "trust": .5, "P": POL0.duplicate()}
	g["S"] = {"year": 0, "Y": 100.0, "Yp": 100.0, "infl": .02, "debt": 30.0, "bank": 1.0, "unemp": 5.0, "over": 0.0, "short": 0.0,
		"hist": [{"real": 100.0}], "vis": {"harvest": 1.0, "inv": .12, "evt": null}, "boom": 0.0, "relInfl": 0.0}
	return g

static func advisors(g: Dictionary) -> Dictionary:
	var P: Dictionary = g["P"]
	var S: Dictionary = g["S"]
	var hawk := {"rate": minf(15, P["rate"] + 3), "tax": P["tax"], "spend": maxf(5, P["spend"] - 5), "reserve": 15, "subsidy": 1, "minwage": 90}
	var dove := {"rate": maxf(0, P["rate"] - 3), "tax": maxf(5, P["tax"] - 4), "spend": P["spend"] + 5, "reserve": 6, "subsidy": 4, "minwage": 105}
	if S["infl"] > .05:
		hawk["rate"] = maxf(hawk["rate"], S["infl"] * 100 + 2)
	if S["unemp"] > 8:
		dove["spend"] = maxf(dove["spend"], 28)
		dove["rate"] = minf(dove["rate"], 2)
	return {"hawk": hawk, "dove": dove}

static func enact(g: Dictionary) -> Dictionary:
	var ad := advisors(g)
	var w: float = g["trust"]
	var o: float = (1.0 - w) / 2.0
	var e := {}
	for k in ["rate", "tax", "spend", "reserve", "subsidy", "minwage"]:
		e[k] = w * g["P"][k] + o * ad["hawk"][k] + o * ad["dove"][k]
	for k in ["edu", "tariff", "ctrl", "dep"]:
		e[k] = g["P"][k]
	return e

static func roll_events(g: Dictionary) -> Array:
	var ev := []
	var rng: Mulberry = g["rng"]
	var S: Dictionary = g["S"]
	var r: float = rng.u()
	if r < .10:
		ev.append({"t": "drought"})
	elif r < .17:
		ev.append({"t": "energy"})
	elif r < .24:
		ev.append({"t": "boom"})
	var dep_mul: float = [1.0, .6, .3][int(g["P"]["dep"])]
	var haz: float = (.02 + .22 * (1 - S["bank"]) + .05 * maxf(0, S["debt"] / S["Y"] - .9) + .04 * S["boom"]) * dep_mul
	if rng.u() < haz:
		ev.append({"t": "panic"})
	return ev

static func sim_year(g: Dictionary, mods: Dictionary) -> Dictionary:
	var rng: Mulberry = g["rng"]
	var S: Dictionary = g["S"]
	var e := enact(g)
	var evt = null
	var sev := 0.0
	for v in mods["events"]:
		if v["t"] == "drought": evt = "Drought hits the farms"
		if v["t"] == "energy": evt = "Energy price shock"
		if v["t"] == "boom": evt = "Global commodity boom"
		if v["t"] == "panic":
			evt = "Financial panic"
			sev = .15 + .5 * pow(rng.u(), 2)
	var start: float = S["hist"][S["hist"].size() - 1]["real"]
	var ctrl: float = e["ctrl"] / 100.0
	if S.has("lastCtrl") and ctrl < S["lastCtrl"] and S["over"] > 0:
		S["relInfl"] = .5 * S["over"]
		S["over"] *= .5
	else:
		S["relInfl"] = 0.0
	S["lastCtrl"] = ctrl
	var boom_sum := 0.0
	for q in 4:
		var rate: float = e["rate"] + (-2.0 if mods.get("liq", false) else 0.0)
		var rr_: float = rate / 100.0 - S["infl"]
		var harvest_base: float = 1.0 + rng.n_dial() * B["farmVol"] * .5 + e["subsidy"] * .01
		var harvest := harvest_base
		if evt == "Drought hits the farms":
			harvest += -.04 if mods.get("aid", false) else (0.0 if mods.get("imp", false) else -.08)
		var credit: float = B["bankRisk"] * (1 - e["reserve"] / 100.0) * S["bank"]
		var cf: float = clampf(.5 + .5 * credit / .72, .2, 1.5)
		var wage_f: float = 1 + .003 * (e["minwage"] - 100)
		var Cc: float = B["mpc"] * (1 - e["tax"] / 100.0) * clampf(1 - rr_ + .02, .7, 1.2) * .8 * wage_f
		var Ic: float = .15 * B["invAnimal"] * clampf(1 - B["rateSens"] * (rr_ - .02) * 3, .2, 1.6) * cf * .8
		var debt_drag: float = .97 if S["debt"] / S["Y"] > 1.5 else 1.0
		var Gv: float = (e["spend"] + e["edu"]) / 100.0 * S["Yp"]
		var X: float = (.23 + .2 * (harvest - 1) + (.03 if evt == "Global commodity boom" else 0.0) - (.04 * sev / .4 if sev != 0.0 else 0.0) - (.015 if (evt == "Energy price shock" and not mods.get("sub", false)) else 0.0)) * S["Yp"] * debt_drag * (1 - maxf(0, S["infl"] - .03) * 7)
		X *= 1 - .004 * e["tariff"]
		var D: float = (Cc + Ic) * S["Y"] + Gv + X
		S["Y"] = clampf(S["Y"] + .5 * (D - S["Y"]), .3 * S["Yp"], 1.1 * S["Yp"])
		S["Yp"] *= 1 + .005 + .06 * (Ic - .1) + .0004 * e["edu"]
		var gap: float = clampf((S["Y"] - S["Yp"]) / S["Yp"], -.3, .3)
		boom_sum += maxf(0, gap)
		var costpush: float = (e["minwage"] - 100) / 100.0 * .02 * (1 - B["wageStick"] * .5) + .0006 * e["tariff"] + ((.004 if mods.get("sub", false) else .012) if evt == "Energy price shock" else 0.0) + (.004 if mods.get("imp", false) else 0.0)
		var raw: float = .5 * S["infl"] + .5 * (.02 + .03 * (B["infExp"] - .4)) + .25 * gap + costpush + (1 - harvest) * .03 + S["relInfl"] / 4
		S["relInfl"] = maxf(0, S["relInfl"] - S["relInfl"] / 4)
		S["infl"] = clampf((1 - ctrl) * raw, -.03, .4)
		S["over"] = maxf(0, S["over"] + ctrl * maxf(0, raw) * 1.4 - .01 * S["over"] * 0)
		S["short"] = clampf(S["over"] * 9, 0, 1.4)
		S["Y"] *= 1 - .006 * S["short"]
		S["unemp"] = clampf(5 - gap * 40 + maxf(0, e["minwage"] - 100) * .1 + (2.0 if (sev != 0.0 and mods.get("bail", 0) == 2) else 0.0), 2, 25)
		var dep_add: float = [0, .5, 1.5][int(e["dep"])]
		var deficit: float = Gv + S["debt"] * (.02 + rate / 100.0) / 4 * 4 - S["Y"] * (e["tax"] / 100.0 * .9 + .0005 * e["tariff"] * 10) + dep_add
		S["debt"] = maxf(0, S["debt"] + deficit * .25)
		var bail: int = mods.get("bail", 0)
		var eff_sev: float = sev * (.25 if bail == 1 else (1.0 if bail == 2 else .55)) if sev != 0.0 else 0.0
		var stress: float = maxf(0, -gap) * .6 * B["bankRisk"] + eff_sev * (1.0 if q == 0 else 0.0) + (.01 if S["debt"] / S["Y"] > 1.5 else 0.0)
		S["bank"] = clampf(S["bank"] - stress * (.5 + rng.u()) + .02, .2, 1)
		S["hist"].append({"real": S["Y"]})
		S["vis"] = {"harvest": harvest, "inv": Ic, "evt": evt}
	var bail2: int = mods.get("bail", 0)
	if bail2 == 1: S["debt"] += 8
	elif bail2 == 3: S["debt"] += 2
	if mods.get("aid", false): S["debt"] += 2
	if mods.get("sub", false): S["debt"] += 3
	S["boom"] = boom_sum / 4 * 10
	S["year"] += 1
	var end_v: float = S["hist"][S["hist"].size() - 1]["real"]
	var growth: float = (end_v / start - 1) * 100
	if growth > 2: g["trust"] = minf(.9, g["trust"] + .06)
	elif growth < 0: g["trust"] = maxf(.3, g["trust"] - .06)
	return {"e": e, "evt": evt, "growth": growth, "start": start, "end": end_v}
