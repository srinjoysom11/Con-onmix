# Con-onmix knowledge base

Engine-independent data + simulation for the economic-advisor game. Everything here is plain JSON/CSV-like text plus small Node scripts, so any front end (Godot, Unity, a pixel-art web build) can read it or port it.

## Contents

| File | What it is |
|---|---|
| `sources.json` | 60 papers/books. `verified: true` = surfaced by web search while building (abstract/listing seen, **not full text**). `verified: false` = from background knowledge, **check before citing**. |
| `nodes.json` / `edges.psv` | The causal map: 96 variables, 161 signed links with lag, strength, system (CAP/SOC/SOV/CHN), sources and an evidence grade. `edges.psv` is the human-edited source, `causal_graph.json` is generated. |
| `models.json` | 26 mathematical relations (Solow, CES, multiplier, Taylor, NK Phillips, Okun, financial accelerator, bank runs, cobweb/Nerlove, Leontief, Goodwin, Kantorovich LP, soft budget, Li-Yang GLF, Ward-Domar, Hsieh-Klenow, dual-track, populism cycle...). |
| `cases.json` | 17 case studies across four systems with numbers, mechanisms and calibration targets. |
| `regimes.json` | Priors (min/mode/max) and shock settings per system for Monte Carlo. |
| `sim/graph.js` | `validate`, `build`, `loops`, `ripple` (propagate a shock through the graph). |
| `sim/montecarlo.js` | Quarterly stochastic macro simulation per system with parameter *and* shock uncertainty. |
| `sim/sector_mc.js` | Stochastic cheese -> milk -> herd -> beef -> ice cream -> restaurants chain. |
| `sim/validate.js` | Calibration checks against historical anchors. |

## Evidence grades (edges, models, priors)

* **A** - supported by a source whose abstract/finding was seen during building (listed `verified: true`).
* **B** - standard literature recalled from background knowledge; plausible, **must be verified**.
* **C** - modelling assumption. Treat as a hypothesis; Monte Carlo samples it widely.

`node sim/graph.js validate` enforces: every grade-A edge cites at least one verified source.

## Commands

```bash
cd knowledge/sim
node graph.js validate                       # integrity + feedback loops per system
node graph.js build                          # regenerate causal_graph.json
node graph.js ripple taste_cheese CAP + 6    # how a cheese craze spreads
node graph.js ripple plan_campaign SOV       # GLF-style campaign
node graph.js loops CAP 5                    # reinforcing/balancing loops
node montecarlo.js ALL 2000 1                # fan charts -> ../mc_results/*.json
node sector_mc.js 4000 0.10                  # cheese chain, +10% cheese demand
node validate.js                             # calibration checks
```

## How the four systems differ in the model

* **CAP** - demand-driven cycles, Taylor-rule rates, endogenous financial-panic hazard (bank fragility, credit booms, debt), financial accelerator. 
* **SOC** - same plus weaker rate channel, soft budgets/bailouts, higher unemployment sensitivity; options for worker-managed firms and populist expansion.
* **SOV** - supply-determined output, CES technology with *low* elasticity of substitution (Easterly-Fischer), investment rate pushed up (Allen), controlled prices turning inflation into shortage, soft budget constraints, planner campaigns with misreporting (Li-Yang).
* **CHN** - gradual reform: misallocation shrinks (Hsieh-Klenow), farm-to-factory reallocation (Young), high investment, local competition and local debt (Xu), weaker Okun link. `CHN_MAO` is the planned/campaign era.

The SOV subgraph has **0 feedback loops** while CAP has 16 and CHN 9: without price signals the cycles that discipline markets (and that create their crises) are missing. That is a structural result of the map, not a tuned number.

## Honest limitations

1. **Calibration is a plausibility check, not validation.** `validate.js` passes 16/16 checks, but the priors were tuned until those checks passed, so passing proves little. A proper test would hold out data (e.g. fit on one era, predict another).
2. Only abstracts/listings of the key papers were read through search, not full texts. Numbers from papers (Okun -0.3..-0.6, Lin ~47-50 %, Li-Yang 61 %, Hsieh-Klenow 25-45 %, Young 6.2 vs 9.2 %) are quoted as the searches showed them; several are contested and are sampled wide.
3. Edge `strength` values are relative gains and mostly assumptions (grade C/B); only the sign and the existence of mechanisms are literature-backed.
4. Quoted background figures (Depression -25..-30 %, Volcker rates, Russian 1992 inflation, famine ranges beyond MQY) are grade B: verify before publishing.
5. The model is annual-quarterly and stylised: no explicit sectors in the macro run, no foreign sector detail, one representative policy rule. Sector chains are a separate module.
6. Capitalism, socialism, Soviet planning and Chinese reform are broad labels; real cases mix features. Regimes are parameter sets, not verdicts on any ideology.

## Using this in the game / porting to an engine

* The game should read `causal_graph.json` for "why did that happen" explanations (follow `ripple` paths) and `regimes.json` for system rules.
* `montecarlo.js#simulate(system, seed, {rate_bias, fiscal(y), params})` already accepts policy hooks: player choices become parameters or policy paths; random events come from the shock draws.
* For C#/GDScript ports keep these files as data and re-implement `simulate()` (about 150 lines); use `node sim/montecarlo.js` outputs for the same seed as regression test vectors.
