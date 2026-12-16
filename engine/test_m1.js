// M1 acceptance (Node): node engine/test_m1.js
const fs=require('fs'),path=require('path');
const PE=require('./plan.js');
let fail=0;const ok=(c,m)=>{console.log((c?'PASS':'FAIL')+': '+m);if(!c)fail++};
// 0. constants still match the knowledge base
const R=JSON.parse(fs.readFileSync(path.join(__dirname,'../knowledge/regimes.json'),'utf8')).regimes;
for(const k of ['SOV','CHN_MAO']){const f=R[k].fixed,e=PE.KB[k];
 ok(f.p_drought_year===e.p_drought_year&&f.drought_hit===e.drought_hit&&f.tfp_sd===e.tfp_sd&&f.campaign_p_year===e.campaign_p_year&&f.campaign_len_q===e.campaign_len_q,'plan.js constants match regimes.json fixed block ('+k+')');
 for(const p of ['soft_q','hunger','eff_loss','drift'])ok(JSON.stringify(R[k].priors[p].p)===JSON.stringify(PE.PRIORS[p]),'prior '+p+' matches ('+k+')')}
// 1. determinism
function run(seed,regime,policy,opt){const g=PE.newGame(seed,regime);const out=[];
 for(let k=0;k<5;k++){Object.assign(g.P,policy(k,g));const ev=PE.rollEvents(g);
  if(opt&&opt.noMis){g.H.misreport_c=0;g.H.misreport_b=0}
  const r=PE.simYear(g,{events:ev,audit:opt&&opt.audit&&opt.audit(k)});out.push(r)}
 return{g,out}}
const dash=()=>({proc:.25,camp:1,inv:.30,imp:0});                 // follows the dashboard: standard quota, full mobilisation, no audit
const aud=()=>({proc:.12,camp:1,inv:.30,imp:15});                  // audits, procures on true output, cuts procurement, imports grain for cities
const N=400,famines=(pol,opt)=>{let f=0,camp=0,deaths=0;for(let s=1;s<=N;s++){const r=run(s,'CHN_MAO',pol,opt);if(r.g.S.famineYears>0)f++;if(r.g.S.campaignEver)camp++;deaths+=r.g.S.deaths}return{f:f/N,camp:camp/N,deaths:deaths/N}};
const a=JSON.stringify(run(5,'CHN_MAO',dash).out),b=JSON.stringify(run(5,'CHN_MAO',dash).out);ok(a===b,'same seed -> identical plan run');
ok(JSON.stringify(run(5,'CHN_MAO',dash).out)!==JSON.stringify(run(6,'CHN_MAO',dash).out),'different seed -> different run');
// 2. headline acceptance
const D=famines(dash),A=famines(aud,{audit:()=>true}),C=famines(dash,{noMis:true});
console.log('  CHN_MAO, '+N+' seeds, 5-year term. P(famine): dashboard-only '+D.f.toFixed(2)+' | audit+cut procurement '+A.f.toFixed(2)+' | dashboard-only with misreport=0 (control) '+C.f.toFixed(2)+' | mean cumulative deaths % of pop: '+(D.deaths*100).toFixed(2)+' / '+(A.deaths*100).toFixed(2));
ok(D.f>=.6,'dashboard-only policy ends in famine in most seeds (>=60%)');
ok(A.f<=D.f*.35,'audit + cut procurement avoids famine in most of those seeds (famine rate <= 35% of dashboard-only rate)');
// Control (informational + weak check): how much of the harm is due to misreporting, versus campaign diversion itself?
console.log('  Control: with misreport=0 the dashboard-only famine rate is '+C.f.toFixed(2)+' and mean deaths '+(C.deaths*100).toFixed(2)+'% of pop (vs '+(D.deaths*100).toFixed(2)+'% with misreporting). Misreporting accounts for ~'+Math.round((1-C.deaths/D.deaths)*100)+'% of deaths in this model; the rest is the campaign diversion itself (consistent with Li-Yang: diversion AND procurement).');
ok(C.deaths<D.deaths,'control: removing misreporting lowers deaths under the dashboard-only policy');
// reported vs true
const r=run(11,'CHN_MAO',dash);const last=r.out[4];
ok(last.endRep>last.end,'dashboard GDP runs above true GDP in a campaign run');
// 3. SOV sanity: runs, no NaN
let bad=0;for(let s=1;s<=200;s++){const r=run(s,'SOV',dash);for(const y of r.out)for(const k of ['growth','growthRep','end','endRep'])if(!isFinite(y[k]))bad++}
ok(bad===0,'SOV runs produce finite numbers');
process.exit(fail?1:0);
