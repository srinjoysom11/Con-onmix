# GROUND TRUTH — design document for the next Con-onmix game

*A game about what rulers cannot see.* Working title. Built directly on the research already in this repo (`knowledge/`): 59 sources (26 verified), 26 models, 17 cases, a 96-variable causal graph, and a Monte Carlo engine with four systems plus a Maoist variant (CAP, SOC, SOV, CHN, CHN_MAO).

Every mechanic below names the source id, model or case it comes from, and its evidence grade (A = abstract seen via search, B = recalled and must be verified, C = modelling assumption). Where a feature is a design choice with no research behind it, it is labelled **[design]**.

---

## 1. What the research actually says (and what it means for design)

The repo's research points to one dominant idea: **systems differ less in their policy dials than in what information they receive, which feedback loops exist, and who bears the cost of mistakes.** That is the game.

| # | Research finding (id, grade) | Evidence in the repo | Design consequence |
|---|---|---|---|
| 1 | **Reported ≠ true.** In the Great Leap Forward, procurement was set on *reported* output, reports were inflated, and that drove famine. 61% of the grain decline came from diversion plus excess procurement; deaths 16.5-45 million (`li_yang_2005` A, `mqy_2015` A, `fan_xiong_zhou_2016` A). | `cases.json: chn_glf`; `montecarlo.js` campaign shock | Core mechanic: the player sees **reports**, not truth. Truth is found on the ground. |
| 2 | **Measured ≠ true, even in a success story.** Young (2003): 1986-98 growth about 6.2% vs 9.2% official (`young_2003` A). | `chn_growth` | Statistics have a drift term in every regime, not only in campaign eras. |
| 3 | **Planning information is coarse.** Material balances are in aggregated physical units, so mismatches become shortages (`montias_1959` A; Kantorovich shadow prices `kantorovich_1939` A, little used in practice). | `models.json: material balance` | A planning mini-game where more goods planned means higher accuracy and higher cost. |
| 4 | **Shortage is systemic, not a planner's blunder.** Soft budget constraints make demand price-insensitive: "investment hunger" (`kornai_1980` A, `kmr_2003` A, `qian_1994` A). But Popov (2020, A): the soft budget was selective, not pervasive. | `soft budget` model, `q` prior 0.3-0.9 (C) | Shortage index (D-S)/S and queues. The effect size is uncertain on purpose. |
| 5 | **Fewer loops means fewer automatic corrections.** The repo's graph: CAP has 16 feedback loops, SOC 17, CHN 9, **SOV 0**. `node graph.js validate` prints these. | `edges.psv`, `graph.js loops` | Under markets, shocks self-propagate and the world corrects itself, sometimes violently. Under planning, nothing corrects unless the player does. |
| 6 | **Extensive growth works, then stalls.** USSR &gt;5%/yr 1928-70, 2.0% in 1980-85; low capital-labour substitutability made diminishing returns acute (`allen_2003` A, `easterly_fischer_1995` A). | `sov_industrialization`, `sov_stagnation`, CES with low sigma | A growth curve the player can ride and then must reinvent. The engine already shows SOV p50 growth 4.7% in the first decade falling to 2.6% in the last five years. |
| 7 | **Markets produce panics and cycles.** Bank runs have two equilibria (`diamond_dybvig_1983` B); the financial accelerator amplifies shocks (`bgg_1999` A); multipliers are state dependent (`blanchard_leigh_2013` A, `ramey_2019` B); expectations de-anchor (`furlanetto_lepetit_2024` A, `taylor_1993` B). Engine: P(at least one panic) is about 57% in CAP. | `cap_depression`, `cap_stagflation`, `cap_gfc`, `cap_cattle_dairy` | Hidden fragility that only shows after it is too late, plus a policy-rule baseline (the existing hawk/dove advisors are a Taylor-rule pair). |
| 8 | **Reform can run through incentives at the margin.** Dual-track pricing gives market incentives and keeps incumbents whole (`lqr_2000` B). Misallocation variance explains a 25-45% manufacturing TFP gap (`hsieh_klenow_2009` A). HRS explained about 47-50% of 1978-84 farm growth, contested, with some re-analyses finding no effect (`lin_1992` A). Local competition drives growth and local debt (`xu_2011` A). | `chn_hrs`, `chn_growth` | A "Misallocation Meter" and a reform tool that is a *pilot*, not a button (see section 4.5). |
| 9 | **Early success can be the trap.** Populist cycles: expansion, shortage, inflation, austerity (`dornbusch_edwards_1991` B, Chile 1970-73). Worker-managed firms hire less and fall into inflation without hard budgets (`ward_1958` B, Yugoslavia). Partial market reform without hard budgets leaves shortage intact (Hungary). | `soc_chile`, `soc_yugoslavia`, `soc_hungary` | Scenarios where year 1 looks like a triumph and the score is only fair after year 5. |
| 10 | **Early recapitalisation works.** Sweden 1991-94: recapitalise banks early to limit the credit crunch (`bgg_1999` link). | `soc_sweden` | A scenario where the right answer is fast and unpopular. |
| 11 | **Planning can win on simple goals.** Wartime planning efficient for a few simple priorities (`harrison_1985` B, `montias_1959`). | `sov_war` | The game must not be rigged: one chapter where the planned system outperforms. |
| 12 | **Effect sizes are uncertain, so the engine samples parameters once per world and shocks every quarter** (`regimes.json` readme; priors as `[min, mode, max]`). Minimum-wage effect -0.3 to +0.1 (`card_krueger_1994` B). Debt "90% rule" was contested (`reinhart_rogoff_2010` B). | `regimes.json`, `montecarlo.js` | The "hidden constants" system (section 4.4): you do not know your world's true parameters. |
| 13 | **Supply chains turn local shocks into cascades.** Leontief propagation validated on 2021-22 inflation (`luo_villar_2022` A, `nber_w31218` A, `weber_peri` A); cobweb and livestock cycles (`nerlove_1958` A, `askari_cummings_1976` A). Farm supply elasticity can be as low as 0.05. | `sector_mc.js`, cheese to restaurants chain | Street-level tutorial and a side module (section 4.6). |
| 14 | **Trade shocks are local and persistent** (`autor_2013` B). | `chn_trade_shock` | Regional map layer for later. |

**Current engine outputs (plausibility checks, not findings):** `mc_results/*.json` gives median mean growth CAP 2.0%, SOC 2.1%, SOV 3.5%, CHN 6.3%, CHN_MAO 3.9%; P(famine) 0.44 for SOV and 0.80 for CHN_MAO. The repo's own README says priors were tuned until 16 of 16 checks passed, so these numbers need hold-out validation (milestone M7) before the game claims anything about history. The SOV famine rate in particular looks high and should be reviewed.

---

## 2. Ideation: concepts considered

| Concept | One line | Research fit | Fun | Verdict |
|---|---|---|---|---|
| **A. Ground Truth** | Govern under fog: see reports, walk the street for the truth, replay your world under other regimes | Highest: uses findings 1-12 | High, unique | **Chosen as the spine** |
| B. The Plan Balance | Leontief puzzle: balance a shrinking plan of goods | Findings 3, 4, 13 | Medium alone | Absorbed as mini-game |
| C. Cobweb Farm / Cheese chain tycoon | Livestock lags, cheese craze, restaurant prices | Finding 13 | Good tutorial | Absorbed as tutorial and street module |
| D. Honeymoon Trap roguelike | Populist boom then bust (Chile arc) | Finding 9 | High | Absorbed as scenario type |
| E. Twin Worlds versus | Two players, same seed, different regimes, compare | Findings 5, 12 | High, social | Absorbed as multiplayer mode |
| F. Provincial Experimenter | Pilot reforms in one province, scale what works (HRS, dual-track) | Finding 8 | High | Absorbed as the reform mechanic |
| G. Constitution Designer | Build a regime out of rule cards, no fixed ideology | Findings 4, 5, 8 | Sandbox | Absorbed as sandbox mode |
| H. Household agent-based city | Thousands of households and firms | Weak: the KB is macro and has no micro calibration | Medium | **Rejected for now** (would give false precision) |

**Chosen design: A, with B-G as modules.** Reason: it is the only concept where the game's central tension (you cannot see the truth) is itself a documented historical mechanism, and it needs no ideology to win. A planner, a banker and a commissar all face the same problem in different forms.

---

## 3. The game in one page

**You are the economic advisor** in a country at a chosen moment in history (or a sandbox country). You serve a term of N years. Each year you:

1. **Read the Ministry dashboard.** Numbers are *reports* (see section 4.1).
2. **Walk the Street** (the existing pixel side-scroller). Queues, empty shelves, bank doors, field yields, prices on chalkboards show the *truth* for the district you visit. Visiting costs a year-fraction of time and political capital.
3. **Set policy** through the rules your regime allows (section 5).
4. **Run the year.** The engine rolls shocks (drought, energy, boom, panic, campaign), resolves feedback loops and returns the year report.
5. **Postmortem.** The "why" panel traces causal paths through `causal_graph.json` (`graph.js ripple`), and shows the evidence grade of each link.

At the end you get a **Fork Lab** report: your world replayed under other policies and regimes with the same seed, plus fan charts across the Monte Carlo ensemble.

**Pillars**

* **Truth is expensive.** Information is the scarce resource, not money.
* **No ideology wins by decree.** Outcomes come from the data-driven engine; the scoreboard offers multiple value lenses (section 7).
* **You never see one future.** Uncertainty is part of the UI, not hidden.
* **Every claim shows its evidence.** Grade A/B/C badges everywhere.
* **Respect for the dead.** Famine and panic outcomes are shown as human cost, factually, never as jokes (section 9).

---

## 4. Core systems

### 4.1 Truth vs Report (the headline mechanic)

Each state variable has a true value `T` held by the engine and a reported value `R` shown on the dashboard.

`R = T * (1 + bias + noise)`

* **Campaign-era planning (SOV, CHN_MAO):** `bias` rises with quota pressure and with the career risk of reporting a shortfall. Taken straight from the GLF model: `reported = true * (1 + misreport)` with misreport 0.1-0.5 in campaign phase (grade C assumption), and the planner sets procurement `pi_t = theta * reported_output_t`. Rural food per head `c_r = (1 - pi) * A(L_a)/N_r`, with `A = A0 * (1 - phi*D)` where `D` is the share of resources diverted. Famine when `c_r &lt; subsistence` (`li_yang_2005`). **If the player trusts the dashboard, they over-procure and the famine happens off-screen.**
* **Reform-era China (CHN):** a smaller persistent drift. Young (2003): non-agricultural growth overstated by about 2.5%/yr, so reported growth runs above true growth.
* **Market regimes (CAP, SOC):** prices are honest but **balance-sheet fragility is hidden**. `bank_health` and `bank_run_risk` are lagged and revealed by stress tests or by a run. The Diamond-Dybvig hazard rises as bank health and asset prices fall (`montecarlo.js` panic hazard).
* **Tools to see the truth:** (a) walk the street, (b) spend capital to order an **audit** (cost, delay, and in planned regimes a political cost to the officials audited), (c) rely on advisors whose track record you learn over time (the existing hawk/dove `trust` variable generalises into reliability per advisor).

**Acceptance criterion:** in a seeded CHN_MAO run, a player who follows only the dashboard reaches the same famine outcome the engine reaches with `misreport` at its prior mode, and a player who audits and cuts procurement avoids it in most runs. Test with fixed seeds.

### 4.2 Feedback loops as game feel

Use `graph.js loops &lt;system&gt;` to classify what the player can lean on:

* **CAP/SOC:** reinforcing loops (bank_health ↔ bank_run_risk; aggregate demand → output → bank_health → credit → investment), balancing loops (inflation → consumption; investment → capital stock → marginal product of capital). The game shows a "loop pulse" icon when a reinforcing loop is active, which is the early warning for a panic or a boom.
* **SOV:** zero loops in the graph. Prices do not feed back. The dashboard shows shortage building but nothing pulls it back, so the player has to be the feedback.

This is a structural result of the map (stated in the repo README), and it is exposed to the player as a mechanic, not a lecture.

### 4.3 Shortage, queues and the monetary overhang (SOV, SOC)

* Fixed prices accumulate overhang `O_t = O_{t-1} + (nominal income - p_fixed * C_supply)` and shortage index `(D - S)/S` (`kornai_1980`, `kornai_1992`).
* **Street effect:** queues lengthen, shelves empty, a black market appears (nodes `shortage`, `queues`, `black_market`).
* **Liberalising prices** releases the overhang as a price jump (Russia 1992 about 2,500%, grade B). The player chooses speed: shock, gradual, or dual-track (4.5).
* **Soft budgets:** each firm has bailout probability `q` (prior 0.3-0.9, C). "Hardening budgets" cuts shortage but creates bankruptcies and unemployment, which in SOV start near zero in the engine. This is the hard trade-off.

### 4.4 Hidden constants and the Research Desk

The engine already samples parameters **once per world** from `[min, mode, max]` priors (`regimes.json`). In the game, those draws are hidden: the true Okun slope, multiplier, supply elasticity, HRS effect size, `q`, misreport level. The player sees only the prior range and its evidence grade.

* **Research Desk:** spend capital to commission a study. It narrows the displayed range for one parameter (it does not reveal the exact draw). Grade A parameters narrow easily; grade C parameters stay wide. This mirrors the repo's own honesty about the weakness of priors.
* **Contested badge:** minimum wage (-0.3 to +0.1), the Lin HRS share (0 to 50%), the debt threshold, and the Phillips slope are tagged contested because the sources are.
* This makes "experiment before you scale" a real strategy (4.5).

### 4.5 Pilots, dual-track and reform without losers

Based on `lqr_2000` (dual track), `lin_1992` (HRS), `hsieh_klenow_2009` and `xu_2011`.

* **Pilot a reform** in one province/district for a few years before national rollout. The pilot reveals a noisy estimate of the hidden effect size (HRS-style).
* **Dual-track:** producers deliver a plan quota `qbar` at plan price and sell the rest at market price. Marginal decisions use the market price (efficient), and rents `qbar * (p_plan - p_m)` keep incumbents whole. It lowers political resistance and raises growth but extends the period of two price systems, with arbitrage corruption **[design]**.
* **Misallocation Meter:** `Var(ln TFPR)` across firms. `d ln TFP = (sigma/2) * (Var_before - Var_after)`. Soft budgets and favouritism raise it, hard budgets and entry lower it. The headline number is shown to the player with its grade A range (25-45% for China).
* **Local tournaments (CHN):** provinces compete on growth. The game shows local growth rising and local debt rising together (`xu_2011` edges `local_gov_competition → local_gov_debt`).

### 4.6 Street module: supply chains and cycles (tutorial and sandbox)

From `sector_mc.js` and models `cobweb/Nerlove`, `Leontief`:

* Cheese craze → milk price → herd size → beef supply → ice cream costs → restaurant menu prices.
* Supply elasticity is low (0.05-0.4), so shocks show up as price spikes, and biological lags (hogs about 1 year, cattle several years) create cycles that oscillate if `d/b &gt;= 1`.
* Use as the tutorial because it teaches loops, lags and fog without politics, and as a recurring "market day" side-quest in every regime.

### 4.7 Plan Balance mini-game (SOV, CHN_MAO)

* Small economy of N goods with input-output matrix `A`; required output `x = (I - A)^-1 d`.
* The player chooses **how many goods to plan individually** versus aggregate (`montias_1959`). More goods means better balance and more ministry staff/time cost; aggregation leaves mismatches that appear as street shortages next year.
* Unlock **shadow prices** (Kantorovich dual) as a tool that improves allocation but requires accurate data; if the data are misreported (4.1), the shadow prices are wrong.
* Wartime scenario (`sov_war`): few simple priorities, so planning performs well. The game must let planned regimes win here, otherwise the design is rigged.

### 4.8 Fork Lab (the ground-breaking part)

The engine's `simulate(system, seed, {rate_bias, fiscal(y), params})` is deterministic given a seed (mulberry32). That enables something history never offers: **the same country, same shocks, different institutions.**

* After a run, the player picks "Fork at year k" and replays the identical shock sequence under: a different policy path, a different regime, or the same regime without their key decision.
* Show fan charts for each branch (the engine already outputs `fan`, p05/p50/p95), plus `P(panic)`, `P(famine)`, `worst_year_growth_p05`.
* **Scoring is on the distribution, not just your draw.** Being lucky should not win.
* The "why did that happen" panel explains differences via ripple paths (`graph.js ripple &lt;shock&gt; &lt;system&gt;`).

---

## 5. Regimes as rule-card bundles ("fronts")

A regime is a **set of rule cards** (data in `regimes.json`, extended), not a script. Players in sandbox mode can mix cards (market socialism, dual-track, etc.). Presets map to what the knowledge base already models:

| Front | Rule cards | Core dynamics from research | In KB? |
|---|---|---|---|
| **Market capitalism (CAP)** | Private firms; price-based allocation; central bank (Taylor-style rule); bank deposits | Boom-bust, accelerator, panics, cobweb, Phillips/Okun, state-dependent multiplier | Yes |
| **Social democracy / welfare state (SOC)** | CAP plus high taxes and transfers; optional worker-managed firms; optional populist expansion | Weaker rate channel, soft budgets/bailouts, higher unemployment sensitivity; Sweden 1991 recap | Yes |
| **Worker self-management (Yugoslav)** | Labour-managed firms, market prices | Ward: hires fewer workers, backward-bending supply; late inflation | Partial (model B) |
| **Populist socialism (Chile arc)** | Wage hikes, price caps, monetised deficit | Four-phase honeymoon trap | Partial (model B) |
| **Soviet planning (SOV)** | State ownership; physical plans; fixed prices; soft budgets | Extensive growth then stagnation; shortage; no loops; low sigma | Yes |
| **Maoist campaign (CHN_MAO)** | Mass campaigns on top of plan; procurement on reported output | GLF mechanism; famine risk; info distortion | Yes |
| **Market-Leninist / Dengist (CHN)** | Dual-track, household responsibility, local tournaments, SOEs, exports | Misallocation shrinking, high investment, local debt, measured vs true growth | Yes |
| **Open slots** | Anything you add with sources: commons/cooperative economies (Ostrom-style), Nordic bargaining, Latin American developmentalism, Cuba | Research first, add as `verified:false` | **No: research needed** |

**Neutrality rule:** the labels are broad (the repo README says so: "regimes are parameter sets, not verdicts on any ideology"). Real cases mix features; the game shows that.

---

## 6. Modes and chapters

* **Campaign chapters** built from `cases.json` with calibration targets:
  1. *Cheese, Cows and Cobwebs* — tutorial (cap_cattle_dairy).
  2. *The Panic of 1929-33* — banks, money supply (cap_depression). Win condition is surviving the run without the money supply collapsing.
  3. *Five-Year Plan, 1928* — growth versus consumption sacrifice (sov_industrialization).
  4. *The Great Leap, 1958* — campaign and reports (chn_glf). Intended to be the hardest to see through; the game's moral centre.
  5. *Household Responsibility, 1978* — pilots and dual-track (chn_hrs).
  6. *Chile, 1970* — the honeymoon trap (soc_chile).
  7. *Stockholm, 1991* — fast recapitalisation (soc_sweden).
  8. *Moscow, 1991* — price liberalisation and overhang (sov_collapse).
  9. *The Long War Economy, 1941* — planning succeeds (sov_war).
* **Sandbox / Constitution Designer:** pick rule cards, pick a shock schedule, watch fan charts.
* **Daily seed:** same world for everyone; leaderboard is the median across 200 hidden-constant redraws of your *policy rule*, not your single run. Rewards robust policy over luck.
* **Twin Worlds (hot-seat or online):** two players, same seed, different regimes; compare at the end.

---

## 7. Scoring: value lenses instead of a single "winner"

Report all of these; the player (or scenario) selects a lens that weights them. The same run is shown under multiple lenses.

| Axis | Measure | Source in KB |
|---|---|---|
| Material | Median real consumption per head growth | engine output |
| Security | Deaths (famine), panic years, unemployment | `prob_famine`, `panics`, Okun |
| Resilience | Worst-year growth p05, drawdown | `worst_year_growth_p05` |
| Stability | Inflation, shortage index, debt/GDP (soft thresholds only) | engine; `reinhart_rogoff_2010` contested |
| Truthfulness | Gap between reported and true (average abs(R-T)/T) | new, from 4.1 |
| Equality, Freedom, Legitimacy | **[design]** — not yet modelled; no data in the KB. Add as clearly labelled assumptions (grade C) or research them first | none |

Lenses (all labelled as value choices, not facts): *Rawlsian* (weights the worst-off and mortality), *Growth-first*, *Stability-first*, *Plan-faithful* (hits the plan), *Libertarian* (weights freedom, once modelled). A player can see their score under every lens, which is how the game stays non-partisan.

---

## 8. Technical plan for this repo

Current state: `index.html` (724 lines, pixel-art side-scroller, inline sim with hawk/dove advisors and dials `rate, tax, spend, reserve, subsidy, minwage, edu, tariff, ctrl, dep`) plus `knowledge/` (data, Node sims, `mc_results/`).

**Architecture**

* `engine/` shared ES module used by both the browser and the Node scripts: `simulate(regime, seed, policy)`, `rng` (mulberry32), `truthReport(state, regime)`, `fork(state, branchSpec)`. Single source of truth; regression vectors from `mc_results`.
* Data stays in `knowledge/*.json`: extend `regimes.json` with `rule_cards`, `reporting` (bias/noise priors per regime), `hidden_constants`.
* Extend `nodes.json` / `edges.psv` with new variables: `reported_*` mirrors, `audit_capital`, `equality`, `freedom` (mark grade C).
* Game UI: keep the pixel street; add dashboard (reports), audit and research desk, Fork Lab screen with fan charts (canvas), grade badges in tooltips.
* Persistence: replay codes = `{regime, seed, policy_path}` so any run can be shared and forked.

**Milestones with acceptance tests**

| M | Deliverable | Test |
|---|---|---|
| M0 | Extract sim from `index.html` into `engine/`, same behaviour | Same seed in browser and in Node gives identical year-by-year output; `node sim/validate.js` still passes |
| M1 | Regime picker with CAP, SOV, CHN_MAO; truth/report layer; street cues (queues, shelves, bank doors) | Seeded CHN_MAO: dashboard-only policy famine, audit policy avoids it in most seeds |
| M2 | Fork Lab with fan charts and same-seed counterfactuals | Fork at year k reproduces the original run exactly before k |
| M3 | Hidden constants, Research Desk, pilots | A pilot's estimate converges to the hidden draw as pilot size grows; contested badges display |
| M4 | Plan Balance mini-game and soft-budget hardening | More planned goods lowers street shortage and raises cost; misreporting breaks shadow prices |
| M5 | Campaign chapters 1-9 with calibration targets | Each chapter's baseline policy lands in the target ranges from `cases.json` |
| M6 | Lenses, daily seed, Twin Worlds | Leaderboard score stable under re-seeding of shocks |
| M7 | **Hold-out validation**: fit priors on one era and predict another (addresses README limitation 1) | Documented error bars; grade changes when a check fails |

---

## 9. Research gaps, honesty and sensitivity rules

1. **Grade B items are not yet verified** (about 111 of 161 edges are B). The game must show badges and the Research Desk must be honest that B/C parameters have wide bands. A task before shipping: verify the B-graded sources used by chapters 2, 6, 7, 8.
2. **Verified papers were seen as abstracts or listings, not full text.** Do not quote findings in the UI beyond what `papers.md` states.
3. **Tuned priors:** the 16/16 calibration pass is a plausibility check. Do not market outputs as predictions. Show them as "one model's range".
4. **Add research before adding a front.** To add commons/cooperatives, Cuba, Nordic, developmentalist states, hyperinflation (Weimar), land reform and so on, first add sources to `sources.json` with `verified:false`, then verify, then model.
5. **Famine and mass death are real.** Present them as human cost with the sourced ranges (16.5-45 million for 1959-61; contested), not as a game-over gag. Include an "About this chapter" screen with sources and the uncertainty in the estimates.
6. **No hidden thumb on the scale.** Every regime should be able to score well in at least one chapter (SOV in wartime; CAP after 1945-style stability; CHN in reform; SOC in Sweden 1991), and every regime should have failure modes that come from documented mechanisms.
7. **New variables labelled as design.** Equality, freedom and legitimacy are not in the research base yet; do not present them as findings.

---

## 10. Why this is ground-breaking

* The historically central insight (rulers rely on distorted information; incentives and loops differ by system) is the **gameplay**, not flavour text.
* The **Fork Lab** turns the Monte Carlo engine into a counterfactual machine: same world, different institutions. It teaches that you only ever see one draw of a distribution.
* **Parameter uncertainty is a mechanic**: hidden constants, a Research Desk, pilots, grade badges. Players learn how economists actually argue.
* **Ideology-neutral** by construction: lenses and sourced mechanisms, with every front able to win somewhere and fail somewhere.
* **Ground-based** both ways: grounded in the repo's sourced evidence, and played at ground level (the street shows the truth the ministry cannot).
