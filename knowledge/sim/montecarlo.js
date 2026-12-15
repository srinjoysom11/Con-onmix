#!/usr/bin/env node
// Monte Carlo engine.  node montecarlo.js <CAP|SOC|SOV|CHN|CHN_MAO|ALL> [N=2000] [seed=1]
// Two layers of uncertainty:
//   (1) PARAMETER uncertainty: every simulated world draws its structural parameters from the
//       triangular priors in ../regimes.json (ranges anchored in the papers listed in sources.json).
//   (2) SHOCK uncertainty: every quarter draws random events (drought, energy jumps, financial panic with
//       endogenous hazard, planner campaigns, demand/TFP noise).
// Output: fan-chart percentiles, event probabilities and rank-correlation sensitivity of mean growth to each parameter.
const fs = require('fs'), path = require('path');
const REG = JSON.parse(fs.readFileSync(path.join(__dirname, '..', 'regimes.json'), 'utf8'));

function mulberry(a) { return function () { a |= 0; a = a + 0x6D2B79F5 | 0; let t = Math.imul(a ^ a >>> 15, 1 | a); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; }; }
function mkRng(seed) {
  const u = mulberry(seed);
  return { u, n: () => Math.sqrt(-2 * Math.log(u() + 1e-12)) * Math.cos(2 * Math.PI * u()),
    tri: (a, m, b) => { if (b === a) return a; const U = u(), F = (m - a) / (b - a); return U < F ? a + Math.sqrt(U * (b - a) * (m - a)) : b - Math.sqrt((1 - U) * (b - a) * (b - m)); } };
}
const DEF = { kappa: .05, omega: .6, okun_b: .3, a_r: .1, mu: .8, rho: .6, xi: 1, acc: 0, panic_h0: 0, panic_h1: 0, panic_h3: 0, soft_q: .5, hunger: .3, eff_loss: 2, drift: .025, ctrl: 0 };
const clamp = (v, l, h) => Math.max(l, Math.min(h, v));

function sampleParams(sys, rng, override) {
  const P = Object.assign({}, DEF);
  P.alpha = rng.tri(...REG.common.alpha_cap_share.p); P.depr = rng.tri(...REG.common.depr.p);
  P.n = rng.tri(...sys.init.L_growth);
  for (const [k, v] of Object.entries(sys.priors)) P[k] = rng.tri(...v.p);
  return Object.assign(P, override || {});
}

// opts: { rate_bias (pp added to Taylor rule), fiscal(y)->pp of GDP impulse, params:{override}, horizon_years }
function simulate(sysId, seed, opts = {}) {
  const sys = REG.regimes[sysId], F = sys.fixed, I = sys.init, rng = mkRng(seed);
  const P = sampleParams(sys, rng, opts.params);
  const horizon = opts.horizon_years || sys.horizon_years, T = Math.round(horizon * 4);
  const r = 1 - 1 / P.sigma, ces = (K, L) => Math.pow(P.alpha * Math.pow(K, r) + (1 - P.alpha) * Math.pow(L, r), 1 / r);
  let L = 100, K = I.K_over_Y * 100, A = 100 / ces(K, L);
  let g = 0, pi = I.pi, b = I.bank, d = I.debt, ld = 0, energy = 0, droughtQ = 0, campQ = 0, campHit = 0, SH = 0;
  const w = F.plan_weight, agriDecay = sysId === 'SOV' ? 50 : sysId.startsWith('CHN') ? 20 : 1e9;
  const Yq = [], piQ = [], uQ = [], gQ = [], bQ = [], hist = [];
  const ev = { panics: 0, droughts: 0, energy: 0, campaigns: 0, famines: 0, panicYears: [] };
  const gHist = [];
  const hkLn = P.hk_gain ? Math.log(1 + P.hk_gain) : 0;
  let Yprev = 100;
  for (let q = 0; q < T; q++) {
    const y = q / 4;
    // ---- supply side ----
    const s = P.s0 !== undefined ? P.s0 + (P.s1 - P.s0) * Math.min(1, y / horizon) : P.s;
    let dlnA = Math.log(1 + P.gA) / 4 + F.tfp_sd * rng.n();
    if (hkLn) dlnA += hkLn * (Math.exp(-P.reform_speed * y) - Math.exp(-P.reform_speed * (y + .25)));
    if (P.realloc_boost) dlnA += P.realloc_boost * Math.exp(-y / 15) / 4;
    A *= Math.exp(dlnA); L *= Math.pow(1 + P.n, .25);
    const Yp = A * ces(K, L);
    // ---- shocks ----
    const agri = F.agri_share * Math.exp(-y / agriDecay);
    if (!droughtQ && rng.u() < F.p_drought_year / 4) { droughtQ = 4; ev.droughts++; }
    let sup = 0, foodEff = 0;
    if (droughtQ) { sup -= F.drought_hit * 100 * agri; foodEff += 8 * agri; droughtQ--; }
    if (rng.u() < F.p_energy_year / 4) { const J = -Math.log(rng.u() + 1e-9) * F.energy_mean_pp; energy += rng.u() < .8 ? J : -J * .5; ev.energy++; }
    energy *= .75;
    if (!campQ && F.campaign_p_year && y < 25 && rng.u() < F.campaign_p_year / 4) {
      campQ = F.campaign_len_q || 12; campHit = rng.tri(.15, .25, .4); ev.campaigns++; if (campHit > .22) ev.famines++;
    }
    if (campQ) { sup -= agri * 100 * campHit; campQ--; }
    // ---- planned-economy shortage block ----
    SH = P.ctrl ? clamp(P.hunger * P.soft_q * Math.exp(P.drift * y * 1.0 * 40 / 10), 0, 2) : 0; // complexity growth of shortage
    const planLoss = P.ctrl ? P.eff_loss * SH : 0;
    // ---- policy / demand block (market-weighted) ----
    const fis = opts.fiscal ? opts.fiscal(y) : 0;
    const iNom = Math.max(0, F.r_star + pi + .5 * (pi - F.pi_star) + .5 * g + (opts.rate_bias || 0) + F.policy_sd * rng.n());
    const rr = iNom - pi - F.r_star;
    const fragile = 1 - b;
    const gMkt = P.rho * g - P.a_r * rr + P.mu * fis - P.xi * Math.max(0, fragile - .1) * (1 + P.acc * Math.max(0, -g) / 2) - .25 * energy * F.energy_importer + F.demand_sd * rng.n();
    const gPlan = .5 * g + F.demand_sd * rng.n();
    g = clamp((1 - w) * gMkt + w * gPlan + sup - planLoss * (q === 0 ? 0 : .25), -25, 8);
    // ---- inflation ----
    const piMkt = P.omega * pi + (1 - P.omega) * F.pi_star + P.kappa * g + (F.energy_importer ? 1 : .3) * energy * .5 + foodEff + F.pi_sd * rng.n();
    pi = clamp(P.ctrl ? (1 - P.ctrl) * piMkt : piMkt, -4, 60);
    // ---- finance ----
    if (F.fin_weight > 0) {
      gHist.push(g); if (gHist.length > 8) gHist.shift();
      const boom = Math.max(0, gHist.reduce((x, z) => x + z, 0) / gHist.length) / 3;
      const hazard = (P.panic_h0 + P.panic_h1 * fragile + P.panic_h3 * boom + .1 * Math.max(0, d - .9) + .3 * ld) * F.fin_weight;
      b = clamp(b - .012 * Math.max(0, -g) + F.bank_recovery * (1 - b), .2, 1);
      if (rng.u() < 1 - Math.exp(-hazard / 4)) {
        const sev = .15 + .55 * Math.pow(rng.u(), 2); b = clamp(b - sev, .2, 1); g = clamp(g - sev * 4, -25, 8); ev.panics++; ev.panicYears.push(+y.toFixed(2));
        d += .02 + .05 * sev * (P.soft_q || .5);                         // bailout cost
      }
    }
    if (P.local_debt_rate) ld += P.local_debt_rate / 4;
    // ---- public debt ----
    if (F.fin_weight > 0) {
      const rd = (iNom + .5 * Math.max(0, d - .9)) / 100, gAnn = 4 * Math.log((Yprev > 0 ? Math.max(1, Yp * Math.exp(g / 100)) : 1) / Math.max(1, Yprev));
      const pb = .4 * g / 100 - fis / 100 + .005;
      d = Math.max(0, d + (rd - gAnn) * d / 4 - pb / 4);
    }
    // ---- aggregates ----
    const Y = Yp * Math.exp(g / 100);
    K = (1 - P.depr / 4) * K + s * Y / 4;
    const u = P.ctrl ? 0 : clamp(F.u_star - P.okun_b * g, 1, 30);
    Yq.push(Y); piQ.push(pi); uQ.push(u); gQ.push(g); bQ.push(b); Yprev = Y;
  }
  // annual series
  const yrs = Math.floor(T / 4), Ya = [], growth = [], piA = [], uA = [];
  for (let k = 0; k < yrs; k++) {
    const sl = x => x.slice(4 * k, 4 * k + 4).reduce((p, c) => p + c, 0) / 4;
    Ya.push(sl(Yq)); piA.push(sl(piQ)); uA.push(sl(uQ));
    growth.push(k === 0 ? NaN : (Ya[k] / Ya[k - 1] - 1) * 100);
  }
  return { P, Ya, growth, piA, uA, bank: bQ[bQ.length - 1], debt: d, SH, ev,
    meanGrowth: avg(growth.filter(x => !isNaN(x))) };
}
const avg = a => a.reduce((x, y) => x + y, 0) / (a.length || 1);
const pct = (arr, p) => { const s = arr.slice().sort((a, b) => a - b); const i = (s.length - 1) * p, lo = Math.floor(i); return s[lo] + (s[Math.ceil(i)] - s[lo]) * (i - lo); };
function ranks(a) { const idx = a.map((v, i) => [v, i]).sort((x, y) => x[0] - y[0]), r = new Array(a.length); idx.forEach(([, i], k) => r[i] = k); return r; }
function spearman(x, y) { const a = ranks(x), b = ranks(y), ma = avg(a), mb = avg(b); let sxy = 0, sxx = 0, syy = 0; for (let i = 0; i < a.length; i++) { sxy += (a[i] - ma) * (b[i] - mb); sxx += (a[i] - ma) ** 2; syy += (b[i] - mb) ** 2; } return sxy / Math.sqrt(sxx * syy + 1e-12); }

function monteCarlo(sysId, N = 2000, seed = 1, opts = {}) {
  const runs = []; for (let i = 0; i < N; i++) runs.push(simulate(sysId, seed * 100003 + i, opts));
  const yrs = runs[0].growth.length, fan = [];
  for (let k = 0; k < yrs; k++) { const col = runs.map(r => r.growth[k]).filter(x => !isNaN(x)); fan.push(col.length ? { year: k, p05: pct(col, .05), p25: pct(col, .25), p50: pct(col, .5), p75: pct(col, .75), p95: pct(col, .95) } : { year: k }); }
  const mg = runs.map(r => r.meanGrowth);
  const recessionYears = runs.map(r => r.growth.filter(x => x < 0).length / (yrs - 1));
  const sens = Object.keys(runs[0].P).filter(k => new Set(runs.map(r => r.P[k])).size > 1).map(k => ({ param: k, spearman: +spearman(runs.map(r => r.P[k]), mg).toFixed(2) })).sort((a, b) => Math.abs(b.spearman) - Math.abs(a.spearman));
  const first = runs.map(r => avg(r.growth.slice(1, 11))), last = runs.map(r => avg(r.growth.slice(-5)));
  return {
    system: sysId, N, years: yrs,
    mean_growth: { p05: pct(mg, .05), p50: pct(mg, .5), p95: pct(mg, .95) },
    first_decade_growth_p50: pct(first, .5), last5_growth_p50: pct(last, .5),
    inflation_mean_p50: pct(runs.map(r => avg(r.piA)), .5), unemployment_mean_p50: pct(runs.map(r => avg(r.uA)), .5),
    recession_year_share_mean: avg(recessionYears),
    growth_sd_p50: pct(runs.map(r => { const x = r.growth.filter(v => !isNaN(v)), m = avg(x); return Math.sqrt(avg(x.map(v => (v - m) ** 2))); }), .5),
    prob_at_least_one_panic: runs.filter(r => r.ev.panics > 0).length / N,
    panics_per_decade: avg(runs.map(r => r.ev.panics)) / (yrs / 10),
    prob_campaign: runs.filter(r => r.ev.campaigns > 0).length / N, prob_famine: runs.filter(r => r.ev.famines > 0).length / N,
    worst_year_growth_p50: pct(runs.map(r => Math.min(...r.growth.filter(x => !isNaN(x)))), .5),
    worst_year_growth_p05: pct(runs.map(r => Math.min(...r.growth.filter(x => !isNaN(x)))), .05),
    end_bank_health_p50: pct(runs.map(r => r.bank), .5), end_debt_p50: pct(runs.map(r => r.debt), .5),
    sensitivity_mean_growth: sens, fan
  };
}

if (require.main === module) {
  const arg = process.argv[2] || 'ALL', N = +(process.argv[3] || 2000), seed = +(process.argv[4] || 1);
  const list = arg === 'ALL' ? Object.keys(REG.regimes) : [arg];
  const outDir = path.join(__dirname, '..', 'mc_results'); fs.mkdirSync(outDir, { recursive: true });
  for (const s of list) {
    const res = monteCarlo(s, N, seed), f = x => x.toFixed(2);
    fs.writeFileSync(path.join(outDir, s + '.json'), JSON.stringify(res, null, 1));
    console.log(`\n=== ${s}: ${REG.regimes[s].label}  (N=${N}, ${res.years} years) ===`);
    console.log(`mean real growth %/yr   5%/50%/95%: ${f(res.mean_growth.p05)} / ${f(res.mean_growth.p50)} / ${f(res.mean_growth.p95)}`);
    console.log(`first-decade growth p50 ${f(res.first_decade_growth_p50)}  |  last-5-yr growth p50 ${f(res.last5_growth_p50)}`);
    console.log(`inflation mean p50 ${f(res.inflation_mean_p50)}%  unemployment mean p50 ${f(res.unemployment_mean_p50)}%  recession-year share ${f(res.recession_year_share_mean * 100)}%  growth s.d. p50 ${f(res.growth_sd_p50)}pp`);
    console.log(`P(>=1 panic) ${f(res.prob_at_least_one_panic)}  panics/decade ${f(res.panics_per_decade)}  P(campaign) ${f(res.prob_campaign)}  P(famine) ${f(res.prob_famine)}`);
    console.log(`worst-year growth p50 ${f(res.worst_year_growth_p50)}  p05 ${f(res.worst_year_growth_p05)}`);
    console.log('top drivers of mean growth (Spearman):', res.sensitivity_mean_growth.slice(0, 5).map(x => `${x.param} ${x.spearman}`).join(', '));
  }
}
module.exports = { simulate, monteCarlo, REG };
