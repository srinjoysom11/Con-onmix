/* Deterministic year-by-year trace of the street-game economy, for cross-environment equality tests.
   adapter: {start(seed), setPolicy(obj), roll()->events, sim(mods)->res, state()->S snapshot source, trust()} */
(function(root,factory){if(typeof module==='object'&&module.exports)module.exports=factory();else root.EngineTrace=factory()})(typeof self!=='undefined'?self:this,function(){
const SCHED={rate:[2,5,9,3,6],tax:[15,25,38,20,30],spend:[30,20,12,25,18],reserve:[5,10,18,10,8],subsidy:[0,3,7,2,2],
 minwage:[80,95,115,95,100],edu:[0,2,4,2,3],tariff:[0,5,25,5,0],ctrl:[0,35,0,70,0],dep:[1,0,2,1,1]};
function trace(ad,seed){
 ad.start(seed);const out=[];
 for(let k=0;k<5;k++){
  const pol={};for(const key in SCHED)pol[key]=SCHED[key][k];ad.setPolicy(pol);
  const events=ad.roll(),mods={events};
  for(const e of events){if(e.t==='panic'){mods.bail=1+(k%3);if(mods.bail===3)mods.liq=1}
   if(e.t==='drought'){if(k%2===0)mods.aid=1;else mods.imp=1}
   if(e.t==='energy'&&k%2===0)mods.sub=1}
  const r=ad.sim(mods),S=ad.state();
  out.push({k,events:events.map(e=>e.t),res:{evt:r.evt,growth:r.growth,start:r.start,end:r.end},
   S:{Y:S.Y,Yp:S.Yp,infl:S.infl,debt:S.debt,bank:S.bank,unemp:S.unemp,over:S.over,short:S.short,boom:S.boom,year:S.year},trust:ad.trust()})}
 return out}
return {trace,SCHED};
});
