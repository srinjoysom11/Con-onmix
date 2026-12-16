# Engine notes

There are **two separate economic models** in this repo. They are not the same code and do not share parameters.

| | `engine/sim.js` | `knowledge/sim/montecarlo.js` |
|---|---|---|
| Used by | the street game (`index.html`) | calibration, `mc_results/`, `validate.js` |
| Model | quarterly Keynesian-style toy with policy dials (rate, tax, spend, reserve, subsidy, minwage, edu, tariff, ctrl, dep) and hawk/dove advisors | long-run growth + shocks model per system (CAP, SOC, SOV, CHN, CHN_MAO), parameters drawn from `regimes.json` priors |
| Policy inputs | ten dials | only `rate_bias` and a `fiscal(y)` impulse |
| Randomness | seeded mulberry32 (`Engine.newGame(seed)`) | seeded mulberry32 (`mkRng`) |
| Calibrated to history | no | tuned until 16/16 plausibility checks pass (not validated) |

`engine/sim.js` works in the browser (`window.Engine`) and in Node (`require`). All randomness comes from the seeded generator held in the game object, so a seed gives an identical year-by-year path anywhere V8 runs the same floating-point maths.

## Tests

```bash
node engine/test_m0.js                                  # Node determinism
NODE_PATH=$(npm root -g) node engine/test_browser.js    # browser == Node (needs Playwright + Chromium)
node knowledge/sim/validate.js                          # knowledge-base calibration, 16 checks
```

Pass an old copy of `index.html` (with the inline simulation) to `test_browser.js` as its first argument to also check that the extracted engine reproduces the old inline code exactly.

## Planned-economy engine (M1)

`engine/plan.js` (`window.PlanEngine` / `require`) is a separate annual model for the SOV and CHN_MAO regimes. It implements the Li-Yang procurement mechanism (grade A), the campaign shock from `montecarlo.js`, and the shortage block from `regimes.json`. Everything not in the knowledge base is marked grade C in the file header. Its constants are checked against `regimes.json` by `engine/test_m1.js`.

```bash
node engine/test_m1.js     # constants match regimes.json, determinism, dashboard-only vs audit famine rates over 400 seeds
```
