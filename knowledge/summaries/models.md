# Mathematical models: how one thing affects another

Generated from `models.json`. Grade A = checked via search, B = standard literature recalled (verify), C = assumption.

## Solow growth  (grade B)

- **Systems:** CAP, SOC, CHN
- **Equation:** `Y = K^a (A L)^(1-a);  dk/dt = s*y - (n+g+d)*k;  steady state k* = (s/(n+g+d))^(1/(1-a))`
- **Parameters / priors:**
  - a (capital share): about 1/3 (MRW 1992)
  - s: 0.15-0.25 CAP, 0.35-0.45 CHN
  - d: 0.04-0.08
- **Game use:** potential output path; raising investment gives growth only temporarily without TFP
- **Sources:** solow_1956, mrw_1992

## Augmented Solow (human capital)  (grade A)

- **Systems:** ALL
- **Equation:** `Y = K^a H^b (A L)^(1-a-b); explains ~80% of cross-country income variation`
- **Parameters / priors:**
  - a: ~1/3
  - b: ~1/3 (recall)
- **Game use:** education spending option
- **Sources:** mrw_1992

## CES production and diminishing returns  (grade A)

- **Systems:** SOV, CAP, CHN
- **Equation:** `Y = A [ a K^r + (1-a) L^r ]^(1/r),  r = 1 - 1/sigma;  MPK = a A^r (Y/K)^(1-r) = a A^r (Y/K)^(1/sigma)`
- **Parameters / priors:**
  - sigma_CAP: 0.4-1.0 (assumption range)
  - sigma_SOV: low, below 1 (Easterly-Fischer; numeric prior 0.3-0.6 is an assumption)
- **Game use:** low sigma makes capital deepening choke growth fast: Soviet slowdown reproduced with constant TFP growth
- **Sources:** easterly_fischer_1995

## Harrod-Domar  (grade B)

- **Systems:** SOV, CHN
- **Equation:** `g = s / v   (s saving rate, v capital-output ratio)`
- **Parameters / priors:**
  - v: 2.5-5; rises over time under extensive growth
- **Game use:** planned investment drive; fails when v rises
- **Sources:** domar_1946

## Fel'dman two-sector planning model  (grade B)

- **Systems:** SOV, CHN
- **Equation:** `dK1/dt = lambda1 * a * I ; dK2/dt = lambda2 * (1-a) * I ; long-run growth of consumption-goods capacity grows with a (share of investment in capital goods)`
- **Parameters / priors:**
  - a: 0.3-0.7 policy choice
- **Game use:** heavy-industry priority: low consumption early, higher growth later
- **Sources:** feldman_1928

## Samuelson multiplier-accelerator  (grade B)

- **Systems:** CAP, SOC
- **Equation:** `Y_t = C_t + I_t + G;  C_t = c Y_{t-1};  I_t = v (C_t - C_{t-1});  characteristic eq: lambda^2 - c(1+v) lambda + c v = 0;  oscillatory when c(1+v)^2 < 4v ... (roots complex iff discriminant < 0); explosive if c v > 1`
- **Parameters / priors:**
  - c: 0.6-0.9
  - v: 0.5-3
- **Game use:** endogenous boom-bust cycles
- **Sources:** samuelson_1939

## Fiscal multiplier  (grade A)

- **Systems:** CAP, SOC, CHN
- **Equation:** `dY/dG = 1 / (1 - c(1-t) + m)   (closed-economy simple form m=0); empirical range 0.5-1.5, higher in slumps, with monetary accommodation and at the zero lower bound, lower in booms or with high debt`
- **Parameters / priors:**
  - multiplier: 0.4-1.8, state dependent; Blanchard-Leigh implied larger early in the crisis, later work found smaller
- **Game use:** effect of govt_spend and tax_rate on demand
- **Sources:** blanchard_leigh_2013, ramey_2019

## Taylor rule  (grade B)

- **Systems:** CAP, SOC
- **Equation:** `i = r* + pi + 0.5 (pi - pi*) + 0.5 y_gap`
- **Parameters / priors:**
  - r*: 1-3%
  - phi_pi: 1.5 effective
  - phi_y: 0.5
- **Game use:** advisor B/C default rules; baseline policy in Monte Carlo
- **Sources:** taylor_1993

## New Keynesian Phillips curve  (grade A)

- **Systems:** CAP, SOC, CHN
- **Equation:** `pi_t = beta E[pi_{t+1}] + kappa x_t + u_t   (hybrid: add lagged inflation weight omega)`
- **Parameters / priors:**
  - kappa: small, 0.01-0.1 quarterly; flattened pre-pandemic, debated since
  - omega: 0.3-0.7 inertia
- **Game use:** inflation from output gap, expectations and cost-push
- **Sources:** calvo_1983, furlanetto_lepetit_2024

## Okun's law  (grade A)

- **Systems:** CAP, SOC
- **Equation:** `d(u) = beta (g - g*)   with beta around -0.3 to -0.6; gap form: u - u* = -b * y_gap`
- **Parameters / priors:**
  - beta: -0.3 (orig 1947-60) to -0.45 US; Japan -0.15; Spain -0.85; developing ~ -0.2 or ~0
- **Game use:** unemployment from output gap
- **Sources:** ball_leigh_loungani_2013

## Financial accelerator  (grade A)

- **Systems:** CAP, SOC, CHN
- **Equation:** `EFP = s(N/K)*R ,  s' < 0 (premium falls with net worth share); EFP rises -> investment falls -> output and asset prices fall -> net worth falls (reinforcing). Slope nu = 0 means no accelerator`
- **Parameters / priors:**
  - nu: 0.02-0.1 (assumption range around BGG calibration, not verified)
- **Game use:** credit crunch amplification; interacts with bank_health
- **Sources:** bgg_1999

## Diamond-Dybvig bank run  (grade B)

- **Systems:** CAP, SOC, CHN
- **Equation:** `Two equilibria: no run (withdraw only if needing liquidity) and run (everyone withdraws if fraction f > 1/(1+pi)), pi = return on illiquid asset; sunspot-triggered`
- **Parameters / priors:**
  - hazard: endogenous: rises as bank_health falls and as asset prices fall
- **Game use:** probabilistic panic hazard in Monte Carlo
- **Sources:** diamond_dybvig_1983

## Debt dynamics  (grade B)

- **Systems:** ALL
- **Equation:** `d_{t+1} = d_t (1+r)/(1+g) - pb_t   (d = debt/GDP, pb = primary balance); stable if r < g or pb sufficient`
- **Parameters / priors:**
  - r-g: -2% to +4%
- **Game use:** debt pressure; thresholds soft (RR 90% rule was contested)
- **Sources:** reinhart_rogoff_2010

## Cobweb / Nerlove supply response  (grade A)

- **Systems:** ALL
- **Equation:** `Cobweb: D_t = a - b P_t ;  S_t = c + d P_{t-1} ;  P_t = (a - c)/b ... ; P_{t+1} - P* = -(d/b)(P_t - P*)  -> stable (damped) iff d/b < 1, oscillates with period 2 lags.  Nerlove: Q*_t = a0 + a1 E[P_t] ; E[P_t]-E[P_{t-1}] = gamma (P_{t-1} - E[P_{t-1}]) ; Q_t - Q_{t-1} = delta (Q*_t - Q_{t-1})`
- **Parameters / priors:**
  - short-run supply elasticity: 0.05-0.4 (aggregate farm supply response is low; estimates vary up to 500% across crops/regions)
  - delta: 0.2-0.6/yr
  - lag: hogs ~ 1 yr, cattle several years
- **Game use:** milk/beef/grain price swings, herd cycles, dairy-beef link
- **Sources:** ezekiel_1938, nerlove_1958, askari_cummings_1976

## Leontief quantity and price model  (grade A)

- **Systems:** ALL
- **Equation:** `x = (I - A)^-1 d  (output needed for final demand d);  p' = v' (I - A)^-1  (prices from value added v);  cost shock dv: dp = (I - A')^-1 dv ;  with sticky prices use frequency-adjusted matrix: persistence higher when suppliers have stickier prices`
- **Parameters / priors:**
  - A: input-output coefficients (country tables)
- **Game use:** cheese->milk->ice cream->restaurants cascades; supply-shock inflation
- **Sources:** leontief_1936, nber_w31218, luo_villar_2022, weber_peri

## Goodwin growth cycle  (grade B)

- **Systems:** CAP, SOC
- **Equation:** `d ln(w)/dt = -gamma + rho e ;  d ln(e)/dt = (1/nu)(1 - w) - (alpha + beta)   (w = wage share, e = employment rate): closed orbits (predator-prey)`
- **Parameters / priors:**
  - empirical: mixed support; structural breaks
- **Game use:** wage-profit-employment oscillation; treat as stylised
- **Sources:** goodwin_1967

## Tax revenue curve (Laffer, illustrative)  (grade C)

- **Systems:** CAP, SOC
- **Equation:** `R(t) = t * B0 * (1 - e t),  peak at t* = 1/(2e); revenue falls above t*`
- **Parameters / priors:**
  - e: calibrated so t* about 0.5-0.7 (assumption)
- **Game use:** diminishing tax revenue at very high rates
- **Sources:** assumption

## Material-balance planning and Kantorovich LP  (grade A)

- **Systems:** SOV, CHN
- **Equation:** `max c'x s.t. A x <= b ; dual: min b'y s.t. A'y >= c gives shadow prices y. Material balance: supply_i = sum_j a_ij x_j + final_i for each physical good i; aggregated balances leave mismatches => shortages`
- **Parameters / priors:**
  - aggregation level: coarse balances (thousands of goods vs millions)
- **Game use:** planning accuracy decreases with complexity -> shortage index
- **Sources:** montias_1959, kantorovich_1939, lange_1936

## Soft budget constraint and investment hunger  (grade A)

- **Systems:** SOV, SOC, CHN
- **Equation:** `Hard: firm demand D_i = D(p_i, profit_i, budget_i). Soft: bailout probability q -> expected loss (1-q) L, so D_i insensitive to price: D_i -> capacity. Shortage S = sum D_i - Q. Popov (2020): SBC selective not pervasive`
- **Parameters / priors:**
  - q (bailout probability): 0.3-0.9 (assumption)
- **Game use:** soft_budget regime parameter in Monte Carlo
- **Sources:** kornai_1980, kmr_2003, qian_1994, popov_2020

## Great Leap Forward planner model  (grade A)

- **Systems:** SOV, CHN
- **Equation:** `Rural food per head c_r = (1 - pi) * A(L_a)/N_r ;  A = A0 * (1 - phi*D) where D = share of resources diverted, pi = procurement share; planner's pi_t = theta * reported_output_t ; reported = true * (1 + misreport). Famine when c_r < subsistence s. 61% of output decline from diversion+procurement`
- **Parameters / priors:**
  - deaths: 16.5-45 million (MQY 2015)
  - misreport: 0.1-0.5 in campaign phase (assumption)
- **Game use:** plan_campaign shock
- **Sources:** li_yang_2005, mqy_2015

## Labour-managed firm (Illyria)  (grade B)

- **Systems:** SOC
- **Equation:** `max over L of y = (p f(L) - F)/L ;  FOC: p f'(L) = y ;  dQ/dp < 0 in the short run (backward-bending supply); fewer workers hired than in a profit-maximiser`
- **Game use:** worker_managed regime option
- **Sources:** ward_1958

## Hsieh-Klenow misallocation  (grade A)

- **Systems:** CHN, SOV, SOC, CAP
- **Equation:** `ln TFP_agg ~ ln TFP_efficient - (sigma/2) Var(ln TFPR_i)  (under joint log-normality; sigma = elasticity of substitution among varieties). Reforms that shrink Var(ln TFPR) raise TFP: d ln TFP = (sigma/2) (Var_before - Var_after)`
- **Parameters / priors:**
  - China gain to US efficiency: 25-45% manufacturing TFP (versions differ)
  - India: 40-60%
- **Game use:** reform lowers misallocation variance; soft budgets raise it
- **Sources:** hsieh_klenow_2009

## Dual-track pricing  (grade B)

- **Systems:** CHN
- **Equation:** `Producer delivers quota qbar at plan price p_plan, sells Q - qbar at market p_m. Marginal decision uses p_m (efficient); infra-marginal rents qbar (p_plan - p_m) keep incumbents whole -> Pareto improvement`
- **Game use:** reform without losers option
- **Sources:** lqr_2000

## Repressed inflation and monetary overhang  (grade B)

- **Systems:** SOV
- **Equation:** `Overhang O_t = O_{t-1} + (Y_nom_income - p_fixed C_supply) ; shortage index = (D - S)/S ; when prices freed: P jumps by O / (real money demand)`
- **Game use:** liberalising prices releases inflation
- **Sources:** kornai_1980, kornai_1992

## Populist macro cycle  (grade B)

- **Systems:** SOC
- **Equation:** `Phase 1: expansion, wages up, GDP up, inflation low. Phase 2: shortages, price caps bind, reserves fall. Phase 3: inflation, depreciation, deficit monetisation. Phase 4: stabilisation with large real wage cuts`
- **Game use:** Chile 1970-73 style arc
- **Sources:** dornbusch_edwards_1991

## Minimum wage employment effect  (grade B)

- **Systems:** CAP, SOC
- **Equation:** `dln(Emp) = eta * dln(MW), eta near 0 to -0.3 (contested)`
- **Parameters / priors:**
  - eta: -0.3 to +0.1
- **Game use:** min_wage option effect size is uncertain; sample eta in Monte Carlo
- **Sources:** card_krueger_1994
