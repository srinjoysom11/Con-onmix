#!/usr/bin/env node
// Stochastic sector-chain simulation: consumers shift to cheese -> milk price -> herd (lagged cobweb) & cow culling -> beef supply/price
//   -> ice-cream costs/output -> restaurant costs -> menu prices.   node sector_mc.js [N=4000] [taste_shift=0.10]
// All elasticities are drawn from ranges (see PRIORS). Grades: A = supported by the Nerlove/Askari-Cummings survey (farm supply response is low),
// B = standard structure (cobweb, heifer lags), C = assumption (shares, pass-through). This is an illustration of the method, not a forecast.
const mulberry = a => () => { a |= 0; a = a + 0x6D2B79F5 | 0; let t = Math.imul(a ^ a >>> 15, 1 | a); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
const PRIORS = {
  eps_milk_sr:   [0.05, 0.15, 0.40, 'A short-run milk supply elasticity (farm supply response is low)'],
  eta_milk:      [0.30, 0.50, 0.80, 'C milk demand price elasticity (absolute)'],
  heifer_lag_q:  [4, 6, 8, 'B quarters from price signal to added milk (calf + maturation)'],
  herd_speed:    [0.04, 0.10, 0.20, 'B response of herd growth to lagged price (per quarter per log-price)'],
  cull_resp:     [0.5, 1.5, 3.0, 'C elasticity of culling to (lagged) milk price, negative'],
  cullcow_beef_share: [0.10, 0.18, 0.25, 'C share of beef supply from dairy cull cows (recall, verify)'],
  eps_beef_sr:   [0.1, 0.3, 0.6, 'B short-run beef supply elasticity'],
  eta_beef:      [0.4, 0.7, 1.1, 'C beef demand elasticity (absolute)'],
  cheese_milk_share: [0.30, 0.40, 0.50, 'C share of raw milk used for cheese'],
  icecream_milk_cost_share: [0.15, 0.25, 0.40, 'C milk-derived share of ice-cream input cost'],
  icecream_demand_elast: [0.3, 0.7, 1.2, 'C ice-cream price elasticity of demand'],
  rest_beef_w:   [0.04, 0.08, 0.14, 'C beef weight in restaurant cost basket'],
  rest_dairy_w:  [0.02, 0.05, 0.09, 'C dairy weight in restaurant cost basket'],
  menu_pass:     [0.3, 0.6, 0.9, 'B pass-through of costs to menu prices (sticky)'],
};
function tri(u, a, m, b) { const U = u(), F = (m - a) / (b - a); return U < F ? a + Math.sqrt(U * (b - a) * (m - a)) : b - Math.sqrt((1 - U) * (b - a) * (b - m)); }
const norm = u => Math.sqrt(-2 * Math.log(u() + 1e-12)) * Math.cos(2 * Math.PI * u());
const pct = (arr, p) => { const s = arr.slice().sort((a, b) => a - b), i = (s.length - 1) * p, lo = Math.floor(i); return s[lo] + (s[Math.ceil(i)] - s[lo]) * (i - lo); };

function run(seed, shift, T = 40) {
  const u = mulberry(seed), P = {}; for (const k in PRIORS) P[k] = tri(u, ...PRIORS[k].slice(0, 3));
  const lag = Math.round(P.heifer_lag_q);
  const lnPm = [0], lnH = [0]; let lnPb = 0, lnIc = 0, menu = 0, taste = 0;
  const out = { pm: [], pb: [], ic: [], menu: [], herd: [] };
  const taste_target = shift * (0.5 + u());                      // realised size of the preference shift is itself uncertain
  for (let t = 1; t <= T; t++) {
    taste = t >= 4 ? taste * .9 + taste_target * .1 + .003 * norm(u) : 0;   // gradual adoption from quarter 4
    const yieldShock = .01 * norm(u), feed = .02 * norm(u);       // stochastic yields/feed costs
    // milk demand: cheese part scales with taste
    const lnQd_shift = P.cheese_milk_share * taste;
    // herd responds to price LAGGED (cobweb)
    const lagged = lnPm[Math.max(0, lnPm.length - 1 - lag)];
    lnH[t] = lnH[t - 1] + P.herd_speed * lagged - 0.01 * (lnH[t - 1]);       // slow mean reversion
    const lnS = lnH[t] + yieldShock - 0.3 * feed;
    const lnP = (lnQd_shift - lnS) / (P.eta_milk + P.eps_milk_sr);
    lnPm[t] = lnP;
    // culling falls when milk price is high (cows retained) -> beef supply drops
    const lnCull = -P.cull_resp * lnPm[Math.max(0, t - 1)];
    const lnBeefS = P.cullcow_beef_share * lnCull - 0.3 * feed + .01 * norm(u);
    lnPb = (0 - lnBeefS) / (P.eta_beef + P.eps_beef_sr);
    // ice cream: input cost up -> price up -> output down
    const dCost = P.icecream_milk_cost_share * lnP;
    lnIc = -P.icecream_demand_elast * dCost;
    // restaurants: sticky pass-through
    const target = P.rest_beef_w * lnPb + P.rest_dairy_w * lnP;
    menu += (1 - Math.exp(-P.menu_pass)) * (target - menu);
    out.pm.push(lnP * 100); out.pb.push(lnPb * 100); out.ic.push(lnIc * 100); out.menu.push(menu * 100); out.herd.push(lnH[t] * 100);
  }
  return out;
}
if (require.main === module) {
  const N = +(process.argv[2] || 4000), shift = +(process.argv[3] || 0.10), runs = [];
  for (let i = 0; i < N; i++) runs.push(run(7919 * (i + 1), shift));
  console.log(`Cheese-chain Monte Carlo: consumer cheese demand +${(shift * 100).toFixed(0)}% (realised shift uncertain), N=${N}`);
  console.log('Each cell: median [5%, 95%] percent change vs baseline');
  const names = { pm: 'Raw milk price', pb: 'Beef price', ic: 'Ice-cream output', menu: 'Restaurant menu prices', herd: 'Dairy herd size' };
  for (const k of Object.keys(names)) {
    const cells = [4, 8, 16, 24, 40].map(q => { const col = runs.map(r => r[k][q - 1]); return `Q${q}: ${pct(col, .5).toFixed(1)} [${pct(col, .05).toFixed(1)},${pct(col, .95).toFixed(1)}]`; });
    console.log(names[k].padEnd(24), cells.join('   '));
  }
  const peakBeef = runs.map(r => Math.max(...r.pb)), minIc = runs.map(r => Math.min(...r.ic));
  console.log(`P(beef price rises >2% at some point) = ${(runs.filter((r, i) => peakBeef[i] > 2).length / N).toFixed(2)}`);
  console.log(`P(ice-cream output falls >1% at some point) = ${(runs.filter((r, i) => minIc[i] < -1).length / N).toFixed(2)}`);
  // overshoot: milk-price peak (Q4-Q24) exceeds the late (Q32-Q40) average by more than 1pp, i.e. the cobweb overshoots then settles
  const over = runs.filter(r => Math.max(...r.pm.slice(3, 24)) - r.pm.slice(31).reduce((x, y) => x + y, 0) / 9 > 1).length / N;
  console.log(`Share of worlds where milk price overshoots its long-run level by >1pp (cobweb overshoot): ${over.toFixed(2)}`);
}
module.exports = { run, PRIORS };
