#!/usr/bin/env node
// Calibration check: do Monte Carlo outputs bracket the historical anchors in cases.json / sources.json?
// Prints PASS/FAIL per check. Failing checks are not bugs to hide: they flag where priors need revisiting.
const { monteCarlo } = require('./montecarlo.js');
const N = +(process.argv[2] || 1500);
const checks = [];
const add = (name, ok, detail) => checks.push({ name, ok, detail });
const C = monteCarlo('CAP', N, 11), S = monteCarlo('SOV', N, 11), H = monteCarlo('CHN', N, 11), M = monteCarlo('CHN_MAO', N, 11), O = monteCarlo('SOC', N, 11);
const f = x => x.toFixed(2);
add('CAP mean growth median in 1.5-3.0 %/yr', C.mean_growth.p50 > 1.5 && C.mean_growth.p50 < 3.0, f(C.mean_growth.p50));
add('CAP inflation median 1-3.5 %', C.inflation_mean_p50 > 1 && C.inflation_mean_p50 < 3.5, f(C.inflation_mean_p50));
add('CAP unemployment median 4-8 %', C.unemployment_mean_p50 > 4 && C.unemployment_mean_p50 < 8, f(C.unemployment_mean_p50));
add('CAP recession-year share 5-15 %', C.recession_year_share_mean * 100 > 5 && C.recession_year_share_mean * 100 < 15, f(C.recession_year_share_mean * 100));
add('CAP 5th-percentile worst year is a Depression-scale event (< -8 %)', C.worst_year_growth_p05 < -8, f(C.worst_year_growth_p05));
add('CAP panics per decade 0.2-0.8', C.panics_per_decade > .2 && C.panics_per_decade < .8, f(C.panics_per_decade));
add('SOV early growth (first decade median) >= 4 % [Allen: >5% 1928-70]', S.first_decade_growth_p50 >= 4, f(S.first_decade_growth_p50));
add('SOV late growth (last 5 yrs median) in 1-3 % [Allen: 2.0% 1980-85]', S.last5_growth_p50 > 1 && S.last5_growth_p50 < 3, f(S.last5_growth_p50));
add('SOV growth declines over time (Easterly-Fischer)', S.last5_growth_p50 < S.first_decade_growth_p50 - 1, `${f(S.first_decade_growth_p50)} -> ${f(S.last5_growth_p50)}`);
add('SOV inflation (measured) near zero because prices are controlled', Math.abs(S.inflation_mean_p50) < 1.5, f(S.inflation_mean_p50));
add('CHN reform mean growth 5-8.5 % (official ~9-10, Young-adjusted ~6-7)', H.mean_growth.p50 > 5 && H.mean_growth.p50 < 8.5, f(H.mean_growth.p50));
add('CHN growth declines from first decade to last 5 yrs', H.last5_growth_p50 < H.first_decade_growth_p50, `${f(H.first_decade_growth_p50)} -> ${f(H.last5_growth_p50)}`);
add('CHN_MAO: campaigns occur in most worlds', M.prob_campaign > .5, f(M.prob_campaign));
add('CHN_MAO: worst year is a severe contraction (median < -4 %)', M.worst_year_growth_p50 < -4, f(M.worst_year_growth_p50));
add('Planned economies have higher growth volatility than reform China? (CHN_MAO sd > CAP sd)', M.growth_sd_p50 > C.growth_sd_p50, `${f(M.growth_sd_p50)} vs ${f(C.growth_sd_p50)}`);
add('SOC unemployment >= CAP unemployment (labour-managed/soft-budget drag)', O.unemployment_mean_p50 >= C.unemployment_mean_p50 - .2, `${f(O.unemployment_mean_p50)} vs ${f(C.unemployment_mean_p50)}`);
let bad = 0; checks.forEach(c => { console.log((c.ok ? 'PASS ' : 'FAIL ') + c.name + '  [' + c.detail + ']'); if (!c.ok) bad++; });
console.log(`\n${checks.length - bad}/${checks.length} calibration checks pass`);
process.exit(bad ? 1 : 0);
