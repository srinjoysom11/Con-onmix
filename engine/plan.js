/* CON-ONMIX planned-economy engine (SOV and CHN_MAO), annual steps, seeded and deterministic.
   Implements the Great Leap planner mechanism from knowledge/models.json "li_yang" (Li & Yang 2005, Meng-Qian-Yared 2015, grade A):
     reported = true * (1 + misreport);  procurement = theta * (reported output);  rural food = true output - procurement;
     famine when rural food < subsistence.
   and the campaign shock from knowledge/sim/montecarlo.js (campHit ~ tri(.15,.25,.4), campaign_len_q = 12 quarters = 3 years)
   and the shortage block (hunger, soft_q, drift, eff_loss) from knowledge/regimes.json.
   EVIDENCE GRADES: mechanism A; misreport size C (assumption); subsistence line, urban need, investment->growth, scenario
   start of the campaign, and the mapping from food shortfall to deaths are [design] assumptions (grade C). See GRADES below. */
(function(root,factory){if(typeof module==='object'&&module.exports)module.exports=factory();else root.PlanEngine=factory()})(typeof self!=='undefined'?self:this,function(){
"use strict";
const mulberry=a=>function(){a|=0;a=a+0x6D2B79F5|0;let t=Math.imul(a^a>>>15,1|a);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296};
const clamp=(v,l,h)=>Math.max(l,Math.min(h,v));
function mkRng(seed){const u=mulberry(seed);
 return{u,n:()=>Math.sqrt(-2*Math.log(u()+1e-12))*Math.cos(2*Math.PI*u()),
  tri:(a,m,b)=>{if(b===a)return a;const U=u(),F=(m-a)/(b-a);return U<F?a+Math.sqrt(U*(b-a)*(m-a)):b-Math.sqrt((1-U)*(b-a)*(b-m))}}}

// Constants copied from knowledge/regimes.json (SOV, CHN_MAO). engine/test_m1.js checks they still match.
const KB={
 SOV:    {label:'SOVIET PLAN',year0:1928,p_drought_year:.12,drought_hit:.12,tfp_sd:.006,campaign_p_year:.03,campaign_len_q:12,rural_share:.78},
 CHN_MAO:{label:'MAOIST CHINA',year0:1958,p_drought_year:.15,drought_hit:.12,tfp_sd:.008,campaign_p_year:.08,campaign_len_q:12,rural_share:.8}};
const PRIORS={soft_q:[.4,.7,.95],hunger:[.2,.4,.7],eff_loss:[1,2.5,6],drift:[0,.004,.01],camp_hit:[.15,.25,.4],
 misreport_campaign:[.1,.3,.5],misreport_base:[0,.05,.15]};
// Scenario settings that are NOT in the knowledge base. [design], grade C.
const SCENARIO={SOV:{campaign_p_year:.25},CHN_MAO:{campaign_start_year:1}};
const GRADES={mechanism:'A',misreport:'C',subsistence:'C',urban_need:'C',investment_growth:'C',scenario_campaign:'C',deaths_mapping:'C',audit:'C'};
const SUBSIST=55,G0=100,I0=60,URBAN_PER_I=.5,DEATH_K=.12; // [design] grain units; subsistence line; urban food need per industry unit; severity->mortality
const POL0={proc:.25,camp:1,inv:.30,imp:0};

function newGame(seed,regime){
 regime=regime||'CHN_MAO';seed=(seed===undefined?(Math.random()*1e9):seed)|0;
 const rng=mkRng(seed),F=KB[regime];
 // hidden constants: drawn once per world
 const H={misreport_c:rng.tri(...PRIORS.misreport_campaign),misreport_b:rng.tri(...PRIORS.misreport_base),campHit:rng.tri(...PRIORS.camp_hit),
  soft_q:rng.tri(...PRIORS.soft_q),hunger:rng.tri(...PRIORS.hunger),eff_loss:rng.tri(...PRIORS.eff_loss),drift:rng.tri(...PRIORS.drift)};
 const g={kind:'plan',seed,regime,rng,H,F,P:{...POL0},
  S:{year:0,capital:3,approval:5,campLeft:0,campaignEver:false,
   G:G0,I:I0,Y:G0+I0,Yp:G0+I0,grainRep:G0,gdpRep:G0+I0,gdpPrevRep:G0+I0,
   infl:0,unemp:0,debt:30,bank:1,over:0,short:0,SH:0,gapU:0,ruralFood:70,sev:0,deaths:0,famineYears:0,
   hist:[{real:G0+I0,rep:G0+I0}],vis:{harvest:1,inv:.12,evt:null},boom:0,audited:false,lastTruth:null}};
 return g}

function rollEvents(g){
 const S=g.S,F=g.F,sc=SCENARIO[g.regime]||{},ev=[];
 if(g.rng.u()<F.p_drought_year)ev.push({t:'drought'});
 const startNow=sc.campaign_start_year!==undefined&&S.year===sc.campaign_start_year-1&&!S.campaignEver;
 const pC=sc.campaign_p_year!==undefined?sc.campaign_p_year:F.campaign_p_year;
 const r=g.rng.u();
 if(!S.campLeft&&(startNow||(sc.campaign_start_year===undefined&&r<pC)))ev.push({t:'campaign'});
 return ev}

// mods: {events, audit:boolean}   policy g.P = {proc, camp, inv, imp}
function simYear(g,mods){
 const S=g.S,F=g.F,H=g.H,P=g.P,rng=g.rng;
 let evt=null;
 for(const e of mods.events){if(e.t==='campaign'){S.campLeft=Math.round(F.campaign_len_q/4);S.campaignEver=true}if(e.t==='drought')evt='Drought hits the countryside'}
 const campaign=S.campLeft>0;
 const startQuota=campaign;
 const D=campaign?H.campHit*P.camp:0;
 // misreport: rises with quota pressure (camp enthusiasm) during a campaign [assumption C]
 const mu=campaign?H.misreport_c*(.4+.6*P.camp):H.misreport_b;
 const drought=mods.events.some(e=>e.t==='drought');
 const prevG=S.G;
 // ---- true grain
 const G=G0*(1+F.tfp_sd*rng.n())*(1-D)*(1-(drought?F.drought_hit:0));
 const grainRep=G*(1+mu);
 // ---- procurement: planner sets procurement on REPORTED output unless an audit counts the real harvest
 const audit=!!mods.audit&&S.capital>0;if(audit)S.capital--;
 const basis=audit?G:grainRep;
 const procured=Math.min(G*.95,P.proc*basis);
 const ruralFood=G-procured;
 const sev=Math.max(0,(SUBSIST-ruralFood)/SUBSIST);
 // ---- cities and industry
 const U=URBAN_PER_I*S.I,fedU=Math.min(U,procured+P.imp);
 const gapU=U>0?Math.max(0,(U-fedU)/U):0;
 // shortage block from the knowledge base (soft budgets, information burden)
 const y=S.year;const SH=clamp(H.hunger*H.soft_q*Math.exp(H.drift*y*4),0,2);
 const gI=.30*P.inv-.01-H.eff_loss*SH/100-.15*gapU;
 const I=S.I*(1+gI);
 const Y=G+I,Yp=Y;
 const gdpTrue=Y,gdpRep=grainRep+I*(1+mu);
 const growth=(Y/S.Y-1)*100,growthRep=(gdpRep/S.gdpRep-1)*100;
 // ---- human cost (design mapping, grade C): share of total population
 const deaths=sev>0?g.F.rural_share*clamp(sev,0,1)*DEATH_K:0;
 S.deaths+=deaths;if(sev>0)S.famineYears++;
 // ---- approval: judged on REPORTS and on enthusiasm for the campaign [design]
 let appr=0;if(growthRep>2)appr+=1;if(growthRep<0)appr-=1;if(campaign&&P.camp<.6)appr-=1;
 S.approval=clamp(S.approval+appr,0,5);
 if(campaign)S.campLeft--;
 S.debt+=P.imp*.12;
 S.audited=audit;
 const prev=S.hist[S.hist.length-1];
 S.G=G;S.I=I;S.Y=Y;S.Yp=Yp;S.grainRep=grainRep;S.gdpPrevRep=S.gdpRep;S.gdpRep=gdpRep;S.SH=SH;S.gapU=gapU;S.ruralFood=ruralFood;S.sev=sev;
 S.short=clamp(Math.max(SH,gapU*1.2),0,1.4);S.over=S.short/9;S.infl=0;S.unemp=0;
 S.hist.push({real:Y,rep:gdpRep});S.vis={harvest:G/G0,inv:P.inv*.4,evt};S.year++;
 S.lastTruth=audit?{grain:G,gdp:Y,growth,ruralFood,sev,mu}:null;
 return{evt,growth,growthRep,start:prev.real,end:Y,startRep:prev.rep,endRep:gdpRep,audit,mu:audit?mu:null,campaign,
  grainTrue:audit?G:null,grainRep,ruralFood:audit?ruralFood:null,sev:audit?sev:null,deaths,appr,
  truth:{G,mu,sev,ruralFood,deaths}}}

return{KB,PRIORS,SCENARIO,GRADES,POL0,SUBSIST,newGame,rollEvents,simYear,mulberry,clamp};
});
