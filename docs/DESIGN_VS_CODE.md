# Where GAME_DESIGN.md disagrees with the code and the knowledge base

`GAME_DESIGN.md` is saved verbatim and has **not** been edited. These are the differences found when reading it against the repo (checked with `graph.js`, `validate.js`, `mc_results/*.json` and the source files).

## Things that are wrong or unsupported
1. **"17 cases" (header).** `knowledge/cases.json` has **16** cases (the README said 17 earlier; the file has 16).
2. **The Great Leap mechanism is not in `montecarlo.js`.** The design says the campaign logic is "already in `montecarlo.js`". It is only a random supply shock: `campHit ~ tri(.15,.25,.4)`, and `ev.famines++` when `campHit > .22`. There is **no reported/true split, no procurement, no misreport parameter and no rural-food-versus-subsistence test**. The equation exists only as text in `models.json` (`li_yang`, grade A). The new `engine/plan.js` implements it.
3. **"P(famine) 0.44 SOV / 0.80 CHN_MAO" are not famine probabilities from a food balance.** They are P(a campaign happened and its hit exceeded 0.22). The design itself says the SOV figure looks high; the reason is this definition.
4. **There are two different simulations, not one.** The street game used a quarterly Keynesian toy with ten policy dials and hawk/dove advisors. `knowledge/sim/montecarlo.js` is a long-run model that takes only `rate_bias` and `fiscal(y)`. Section 4.8 and 8 assume one `simulate(regime, seed, policy)` serving both. See `docs/ENGINE_NOTES.md`. The two are still not merged.
5. **"The existing hawk/dove advisors are a Taylor-rule pair."** They are hand-written blends of fixed offsets, not a Taylor rule (`engine/sim.js`, `advisors`). The `taylor_1993` source is grade B (unverified) anyway.
6. **`misreport` is not in `regimes.json`.** It exists only as a text parameter in `models.json` ("0.1-0.5 in campaign phase (assumption)"). Grade C. The new engine draws it from `tri(.1,.3,.5)` and labels it C.
7. **`audit_capital` does not exist** as a node in `nodes.json` (the design lists it as a variable to add). `reported_output` does exist.
8. **HTML entities in the document.** The text as received contains `&gt;` and `&lt;` (for example "`d/b &gt;= 1`", "`graph.js loops &lt;system&gt;`"). They are saved as received, so they look wrong when the Markdown is shown raw.

## Things that match
Edge grades (37 A / 111 B / 13 C), loop counts (CAP 16, SOC 17, CHN 9, SOV 0), 59 sources / 26 verified, 26 models, growth medians (CAP 2.0, SOC 2.1, SOV 3.5, CHN 6.3, CHN_MAO 3.9), SOV first-decade 4.66 to last-five 2.62, P(panic) CAP 0.57, and the grade of every source id it cites (checked one by one: the B-graded ones are `diamond_dybvig_1983`, `ramey_2019`, `taylor_1993`, `lqr_2000`, `dornbusch_edwards_1991`, `ward_1958`, `harrison_1985`, `card_krueger_1994`, `reinhart_rogoff_2010`, `autor_2013`, `kornai_1992`).

## Honesty notes on what M1 built
* Misreport size, the subsistence line, urban grain need, investment-to-growth, the scenario start of the campaign, the audit rules and the mapping from food shortfall to deaths are **design assumptions (grade C)**. The death mapping constant was chosen so a dashboard-only run lands inside the sourced historical range (2.5 to 7 percent of population); that is a calibration choice, not a result.
* In the model, removing misreporting lowers deaths by about two thirds, but famine still occurs in most runs because the campaign diversion alone pushes the villages below the subsistence line. This agrees with Li and Yang (diversion **and** procurement), and it means the design's stronger reading ("the dashboard causes the famine") does not hold in this model by itself.
