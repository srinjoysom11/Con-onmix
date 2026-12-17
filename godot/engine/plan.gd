class_name PlanSim
## GDScript port of engine/plan.js (planned economies: SOV and CHN_MAO). Li-Yang procurement mechanism (grade A);
## misreport size, subsistence line, urban need, investment->growth, scenario campaign start and the deaths mapping are
## design assumptions (grade C). See the header of engine/plan.js.
const KB := {
	"SOV": {"label": "SOVIET PLAN", "year0": 1928, "p_drought_year": .12, "drought_hit": .12, "tfp_sd": .006, "campaign_p_year": .03, "campaign_len_q": 12, "rural_share": .78},
	"CHN_MAO": {"label": "MAOIST CHINA", "year0": 1958, "p_drought_year": .15, "drought_hit": .12, "tfp_sd": .008, "campaign_p_year": .08, "campaign_len_q": 12, "rural_share": .8}}
const SCENARIO := {"SOV": {"campaign_p_year": .25}, "CHN_MAO": {"campaign_start_year": 1}}
const SUBSIST := 55.0
const G0 := 100.0
const I0 := 60.0
const URBAN_PER_I := .5
const DEATH_K := .12
const POL0 := {"proc": .25, "camp": 1.0, "inv": .30, "imp": 0.0}

static func new_game(seed: int, regime: String) -> Dictionary:
	var rng := Mulberry.new(seed)
	var H := {}
	H["misreport_c"] = rng.tri(.1, .3, .5)
	H["misreport_b"] = rng.tri(0.0, .05, .15)
	H["campHit"] = rng.tri(.15, .25, .4)
	H["soft_q"] = rng.tri(.4, .7, .95)
	H["hunger"] = rng.tri(.2, .4, .7)
	H["eff_loss"] = rng.tri(1.0, 2.5, 6.0)
	H["drift"] = rng.tri(0.0, .004, .01)
	var S := {"year": 0, "capital": 3, "approval": 5, "campLeft": 0, "campaignEver": false,
		"G": G0, "I": I0, "Y": G0 + I0, "Yp": G0 + I0, "grainRep": G0, "gdpRep": G0 + I0, "gdpPrevRep": G0 + I0,
		"infl": 0.0, "unemp": 0.0, "debt": 30.0, "bank": 1.0, "over": 0.0, "short": 0.0, "SH": 0.0, "gapU": 0.0, "ruralFood": 70.0, "sev": 0.0,
		"deaths": 0.0, "famineYears": 0, "hist": [{"real": G0 + I0, "rep": G0 + I0}], "vis": {"harvest": 1.0, "inv": .12, "evt": null},
		"boom": 0.0, "audited": false, "lastTruth": null}
	return {"kind": "plan", "seed": seed, "regime": regime, "rng": rng, "H": H, "F": KB[regime], "P": POL0.duplicate(), "S": S}

static func roll_events(g: Dictionary) -> Array:
	var S: Dictionary = g["S"]
	var F: Dictionary = g["F"]
	var sc: Dictionary = SCENARIO.get(g["regime"], {})
	var rng: Mulberry = g["rng"]
	var ev := []
	if rng.u() < F["p_drought_year"]:
		ev.append({"t": "drought"})
	var start_now: bool = sc.has("campaign_start_year") and S["year"] == sc["campaign_start_year"] - 1 and not S["campaignEver"]
	var p_c: float = sc.get("campaign_p_year", F["campaign_p_year"])
	var r: float = rng.u()
	if S["campLeft"] == 0 and (start_now or (not sc.has("campaign_start_year") and r < p_c)):
		ev.append({"t": "campaign"})
	return ev

static func sim_year(g: Dictionary, mods: Dictionary) -> Dictionary:
	var S: Dictionary = g["S"]
	var F: Dictionary = g["F"]
	var H: Dictionary = g["H"]
	var P: Dictionary = g["P"]
	var rng: Mulberry = g["rng"]
	var evt = null
	var drought := false
	for e in mods["events"]:
		if e["t"] == "campaign":
			S["campLeft"] = int(round(F["campaign_len_q"] / 4.0))
			S["campaignEver"] = true
		if e["t"] == "drought":
			evt = "Drought hits the countryside"
			drought = true
	var campaign: bool = S["campLeft"] > 0
	var D: float = H["campHit"] * P["camp"] if campaign else 0.0
	var mu: float = H["misreport_c"] * (.4 + .6 * P["camp"]) if campaign else H["misreport_b"]
	var G: float = G0 * (1 + F["tfp_sd"] * rng.n_plan()) * (1 - D) * (1 - (F["drought_hit"] if drought else 0.0))
	var grain_rep: float = G * (1 + mu)
	var audit: bool = mods.get("audit", false) and S["capital"] > 0
	if audit:
		S["capital"] -= 1
	var basis: float = G if audit else grain_rep
	var procured: float = minf(G * .95, P["proc"] * basis)
	var rural_food: float = G - procured
	var sev: float = maxf(0, (SUBSIST - rural_food) / SUBSIST)
	var U: float = URBAN_PER_I * S["I"]
	var fed_u: float = minf(U, procured + P["imp"])
	var gap_u: float = maxf(0, (U - fed_u) / U) if U > 0 else 0.0
	var y: int = S["year"]
	var SH: float = clampf(H["hunger"] * H["soft_q"] * exp(H["drift"] * y * 4), 0, 2)
	var gI: float = .30 * P["inv"] - .01 - H["eff_loss"] * SH / 100.0 - .15 * gap_u
	var I: float = S["I"] * (1 + gI)
	var Y: float = G + I
	var gdp_rep: float = grain_rep + I * (1 + mu)
	var growth: float = (Y / S["Y"] - 1) * 100
	var growth_rep: float = (gdp_rep / S["gdpRep"] - 1) * 100
	var deaths: float = F["rural_share"] * clampf(sev, 0, 1) * DEATH_K if sev > 0 else 0.0
	S["deaths"] += deaths
	if sev > 0:
		S["famineYears"] += 1
	var appr := 0
	if growth_rep > 2: appr += 1
	if growth_rep < 0: appr -= 1
	if campaign and P["camp"] < .6: appr -= 1
	S["approval"] = int(clampf(S["approval"] + appr, 0, 5))
	if campaign:
		S["campLeft"] -= 1
	S["debt"] += P["imp"] * .12
	S["audited"] = audit
	var prev: Dictionary = S["hist"][S["hist"].size() - 1]
	S["G"] = G; S["I"] = I; S["Y"] = Y; S["Yp"] = Y; S["grainRep"] = grain_rep
	S["gdpPrevRep"] = S["gdpRep"]; S["gdpRep"] = gdp_rep; S["SH"] = SH; S["gapU"] = gap_u
	S["ruralFood"] = rural_food; S["sev"] = sev
	S["short"] = clampf(maxf(SH, gap_u * 1.2), 0, 1.4)
	S["over"] = S["short"] / 9.0
	S["hist"].append({"real": Y, "rep": gdp_rep})
	S["vis"] = {"harvest": G / G0, "inv": P["inv"] * .4, "evt": evt}
	S["year"] += 1
	S["lastTruth"] = {"grain": G, "gdp": Y, "growth": growth, "ruralFood": rural_food, "sev": sev, "mu": mu} if audit else null
	return {"evt": evt, "growth": growth, "growthRep": growth_rep, "start": prev["real"], "end": Y, "startRep": prev["rep"], "endRep": gdp_rep,
		"audit": audit, "mu": mu if audit else null, "campaign": campaign, "grainTrue": G if audit else null, "grainRep": grain_rep,
		"ruralFood": rural_food if audit else null, "sev": sev if audit else null, "deaths": deaths, "appr": appr}
