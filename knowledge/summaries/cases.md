# Case studies by economic system

Generated from `cases.json`. Number grades: A = seen in search, B = recalled (verify before quoting), C = rough assumption.


## Capitalist

### cap_depression: 1929-1933 (US)

Stock crash, bank runs and a collapse of money supply and credit produced a deep deflationary slump; policy initially tightened.

- **Mechanisms:** financial_panic, bank_health, bank_run_risk, credit_supply, investment, confidence, unemployment
- Real GDP fall peak to trough: roughly -25% to -30% *(grade B)*
- Unemployment peak: roughly 25% (1933) *(grade B)*
- Bank failures: thousands (about 9,000 commonly cited) *(grade B)*
- **Lesson:** Banking panics are self-reinforcing loops (bank_run_risk <-> bank_health)
- **Lesson:** Letting money supply collapse deepens slumps (Friedman-Schwartz)
- **Sources:** friedman_schwartz_1963, diamond_dybvig_1983, bgg_1999

### cap_stagflation: 1973-1982 (US/OECD)

Energy price shocks plus accommodative policy and de-anchored expectations produced inflation with high unemployment; Volcker disinflation raised rates sharply and caused a deep recession but anchored expectations.

- **Mechanisms:** energy_price, inflation, inflation_expect, policy_rate, unemployment, unit_labor_cost
- US inflation peak ~1980: about 13-14% *(grade B)*
- Fed funds peak 1981: about 19-20% *(grade B)*
- Unemployment peak 1982: about 10.8% *(grade B)*
- **Lesson:** Expectation de-anchoring turns a supply shock into persistent inflation
- **Lesson:** Disinflation has an output cost; Phillips slope and Okun coefficient matter
- **Sources:** furlanetto_lepetit_2024, taylor_1993, weber_peri

### cap_gfc: 2007-2012 (US/Euro area)

Housing and leverage boom, financial accelerator and bank capital losses; fiscal consolidation in Europe turned out to have larger multipliers than forecast early on.

- **Mechanisms:** asset_prices, firm_net_worth, ext_finance_premium, bank_health, credit_supply, govt_debt, sovereign_risk
- Forecast-error coefficient on planned consolidation: negative and significant early in crisis, weakening later (Blanchard-Leigh) *(grade A)*
- **Lesson:** Fiscal multipliers are state dependent
- **Lesson:** Sovereign-bank links create doom loops
- **Sources:** blanchard_leigh_2013, bgg_1999, reinhart_rogoff_2010

### cap_cattle_dairy: agricultural cycles (hogs ~4y, cattle ~10y)

Biological production lags (heifer retention, gestation) cause price-quantity cobweb cycles; higher milk prices retain cows, cutting beef supply and raising beef prices.

- **Mechanisms:** raw_milk_price, dairy_herd_size, cow_culling, beef_supply, beef_price, restaurant_costs, menu_prices
- Aggregate long-run farm supply elasticity: as low as 0.05, sometimes about zero *(grade A)*
- **Lesson:** Low supply elasticity means shocks show up in prices not quantities
- **Lesson:** Cross-commodity chains give surprising second-round effects
- **Sources:** nerlove_1958, askari_cummings_1976, harlow_1960, rosen_1987, ezekiel_1938


## Socialist / mixed

### soc_yugoslavia: 1950-1990 (Yugoslavia, worker self-management)

Firms run by worker councils with market pricing; theory (Ward/Domar) predicts fewer jobs, short investment horizons and perverse supply response; late-period high inflation and external debt.

- **Mechanisms:** labor_managed_firm, employment, investment, soft_budget, inflation
- Inflation late 1980s: triple-digit, hyperinflation by 1993 *(grade B)*
- **Lesson:** Self-management without hard budgets yields chronic inflation and unemployment
- **Sources:** ward_1958, kornai_1992

### soc_hungary: 1968-1989 (Hungary NEM, 'goulash communism')

Market elements inside a socialist system; Kornai's research documented persisting soft budget constraints and shortage even after reform.

- **Mechanisms:** soft_budget, investment_hunger, shortage, price_controls, bailouts
- **Lesson:** Partial market reform without hard budgets leaves shortage mechanisms intact
- **Sources:** kornai_1980, kmr_2003, popov_2020

### soc_chile: 1970-1973 (Chile, populist socialism)

Rapid wage and spending expansion, price controls, monetised deficits; initial boom followed by shortages, black markets, inflation and reserve exhaustion (Dornbusch-Edwards populism cycle).

- **Mechanisms:** populist_policy, price_controls, deficit, money_supply, inflation, exchange_rate, shortage
- Inflation 1973: several hundred percent *(grade B)*
- **Lesson:** Phase structure matters: early success then collapse
- **Sources:** dornbusch_edwards_1991

### soc_sweden: 1991-1994 (Sweden banking crisis and reform)

Social-democratic welfare state hit by credit boom-bust; bank guarantee and fiscal consolidation followed.

- **Mechanisms:** asset_prices, bank_health, bailouts, govt_debt, tax_rate
- **Lesson:** Early recapitalisation limits the credit crunch
- **Sources:** bgg_1999


## Soviet

### sov_industrialization: 1928-1940 (First Five-Year Plans)

Heavy-industry-first investment, collectivisation moved labour and grain to cities; extreme growth with consumer-goods sacrifice and famine in 1932-33 (famine figures not verified here).

- **Mechanisms:** plan_targets, heavy_industry_share, capital_stock, labor_reallocation, consumer_goods_supply
- GNP growth 1928-70: >5%/yr *(grade A)*
- **Lesson:** Extensive growth works while surplus labour and capital returns are high
- **Lesson:** Standards of living: Allen argues rose, older view says consumption fell
- **Sources:** allen_2003, feldman_1928

### sov_war: 1941-1945 (wartime mobilisation)

Planners reallocated the whole economy to military output.

- **Mechanisms:** plan_targets, defense_burden, consumer_goods_supply
- **Lesson:** Physical planning is efficient for a few simple priorities
- **Sources:** harrison_1985, montias_1959

### sov_stagnation: 1965-1985 (Kosygin reform, Brezhnev stagnation)

Growth fell as capital returns diminished with low capital-labour substitutability, soft budget constraints and shortage persisted; defence burden may have contributed.

- **Mechanisms:** capital_stock, marginal_product_capital, soft_budget, shortage, queues, labor_effort, misallocation, defense_burden
- GNP growth 1980-85: 2.0%/yr *(grade A)*
- Relative growth 1960-89: worst in world after controlling for investment and human capital *(grade A)*
- **Lesson:** Declining marginal product of capital with constant TFP growth explains the slowdown (Easterly-Fischer)
- **Sources:** easterly_fischer_1995, allen_2003, kornai_1980

### sov_collapse: 1985-1992 (perestroika, price liberalisation)

Monetary overhang and shortages met partial liberalisation and supply disruption; Russian price liberalisation in January 1992 released repressed inflation (several-hundred to thousands percent per year).

- **Mechanisms:** monetary_overhang, price_liberalization, inflation, shortage, black_market, soft_budget
- Russian inflation 1992: about 2,500% *(grade B)*
- **Lesson:** Liberalising prices with unsound money releases the overhang as a price jump
- **Sources:** kornai_1992


## Communist China

### chn_glf: 1958-1961 (Great Leap Forward)

Campaign targets, diversion of labour from farms to steel/industry, inflated output reports leading to excessive grain procurement; famine.

- **Mechanisms:** plan_campaign, plan_overambition, resource_diversion, info_distortion, reported_output, procurement_quota, food_per_capita, mortality, harvest
- Share of grain-output decline from diversion + procurement (Li-Yang): 61% *(grade A)*
- Rural deaths: 16.5-45 million *(grade A)*
- **Lesson:** Misreporting plus quotas on reported output is lethal; information distortion is as important as diversion
- **Sources:** li_yang_2005, mqy_2015, fan_xiong_zhou_2016

### chn_hrs: 1978-1984 (household responsibility system, dual-track)

Land allocated to households with residual claimancy; above-quota output sold at market; strong farm output growth and rural income gains.

- **Mechanisms:** hrs_decollectivization, farm_incentives, harvest, dual_track_prices, misallocation
- Share of 1978-84 output growth due to HRS (Lin): about 47-50% (contested; some re-analyses find insignificance) *(grade A)*
- **Lesson:** Incentives matter, magnitude uncertain: sample the effect wide
- **Sources:** lin_1992, lqr_2000

### chn_growth: 1978-2010 (export manufacturing, local competition, SOE reform)

Labour reallocation to export manufacturing, high investment, local government tournaments; growth official ~9-10% but lower on alternative deflators; misallocation remains large.

- **Mechanisms:** export_manufacturing, labor_reallocation, tfp, local_gov_competition, local_gov_debt, misallocation, investment
- 1986-98 GDP growth, Young vs official: about 6.2% vs 9.2% *(grade A)*
- Manufacturing TFP gain from US-level allocation: 25-45% *(grade A)*
- **Lesson:** Measured vs true growth differs; local competition fuels growth and debt
- **Sources:** young_2003, hsieh_klenow_2009, xu_2011, naughton_2007

### chn_trade_shock: 2001-2010 (WTO entry)

Export surge raised foreign demand for Chinese manufacturing and displaced manufacturing jobs in importing regions.

- **Mechanisms:** foreign_demand, export_manufacturing, exports, unemployment
- **Lesson:** Trade shocks are local and persistent
- **Sources:** autor_2013
