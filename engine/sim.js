/* CON-ONMIX economy engine (shared by browser and Node).
   Deterministic: all randomness comes from a seeded mulberry32 generator held in the game object.
   This is the quarterly policy-dial model that the street game uses. It is NOT knowledge/sim/montecarlo.js,
   which is a separate long-run model with no policy dials (see docs/ENGINE_NOTES.md). */
(function(root,factory){if(typeof module==='object'&&module.exports)module.exports=factory();else root.Engine=factory()})(typeof self!=='undefined'?self:this,function(){
"use strict";
const POL0={rate:5,tax:25,spend:20,reserve:10,subsidy:2,minwage:95,edu:2,tariff:5,ctrl:0,dep:1};
const B={mpc:.75,invAnimal:1,rateSens:1.2,bankRisk:.8,farmVol:.08,wageStick:.6,infExp:.4};

const clamp=(v,l,h)=>Math.max(l,Math.min(h,v));
function mulberry(a){return function(){a|=0;a=a+0x6D2B79F5|0;let t=Math.imul(a^a>>>15,1|a);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296}}
function gauss(g){return Math.sqrt(-2*Math.log(g.rng()+1e-9))*Math.cos(2*Math.PI*g.rng())}
function advisors(g){
 const hawk={rate:Math.min(15,g.P.rate+3),tax:g.P.tax,spend:Math.max(5,g.P.spend-5),reserve:15,subsidy:1,minwage:90};
 const dove={rate:Math.max(0,g.P.rate-3),tax:Math.max(5,g.P.tax-4),spend:g.P.spend+5,reserve:6,subsidy:4,minwage:105};
 if(g.S.infl>.05)hawk.rate=Math.max(hawk.rate,g.S.infl*100+2);
 if(g.S.unemp>8){dove.spend=Math.max(dove.spend,28);dove.rate=Math.min(dove.rate,2)}
 return{hawk,dove}}
function enact(g){const{hawk,dove}=advisors(g),w=g.trust,o=(1-w)/2,e={};
 for(const k of ['rate','tax','spend','reserve','subsidy','minwage'])e[k]=w*g.P[k]+o*hawk[k]+o*dove[k];
 for(const k of ['edu','tariff','ctrl','dep'])e[k]=g.P[k];return e}

function newGame(seed){
 seed=(seed===undefined?(Math.random()*1e9):seed)|0;
 const g={seed,rng:mulberry(seed),trust:.5,P:{...POL0}};
 g.S={year:0,Y:100,Yp:100,infl:.02,debt:30,bank:1,unemp:5,over:0,short:0,hist:[{real:100}],vis:{harvest:1,inv:.12,evt:null},boom:0};
 return g}
// events the player can respond to, rolled before the year runs
function rollEvents(g){
 const ev=[];const r=g.rng();
 if(r<.10)ev.push({t:'drought'});else if(r<.17)ev.push({t:'energy'});else if(r<.24)ev.push({t:'boom'});
 const depMul=[1,.6,.3][g.P.dep];
 const haz=(.02+.22*(1-g.S.bank)+.05*Math.max(0,g.S.debt/g.S.Y-.9)+.04*g.S.boom)*depMul;
 if(g.rng()<haz)ev.push({t:'panic'});
 return ev}
function simYear(g,mods){
 const e=enact(g);let evt=null,sev=0;
 for(const v of mods.events){if(v.t==='drought')evt='Drought hits the farms';if(v.t==='energy')evt='Energy price shock';if(v.t==='boom')evt='Global commodity boom';if(v.t==='panic'){evt='Financial panic';sev=.15+.5*Math.pow(g.rng(),2)}}
 const start=g.S.hist[g.S.hist.length-1].real,over0=g.S.over;
 // releasing price caps frees repressed inflation
 const ctrl=e.ctrl/100;if(g.S.lastCtrl!==undefined&&ctrl<g.S.lastCtrl&&g.S.over>0){g.S.relInfl=.5*g.S.over;g.S.over*=.5}else g.S.relInfl=0;g.S.lastCtrl=ctrl;
 let boomSum=0;
 for(let q=0;q<4;q++){
  let rate=e.rate+(mods.liq?-2:0);
  const rr_=rate/100-g.S.infl,harvestBase=1+gauss(g)*B.farmVol*.5+e.subsidy*.01;
  let harvest=harvestBase;if(evt==='Drought hits the farms')harvest+=mods.aid?-.04:(mods.imp?0:-.08);
  const credit=B.bankRisk*(1-e.reserve/100)*g.S.bank,cf=clamp(.5+.5*credit/.72,.2,1.5);
  const wageF=1+.003*(e.minwage-100);
  const Cc=B.mpc*(1-e.tax/100)*clamp(1-rr_+.02,.7,1.2)*.8*wageF;
  const Ic=.15*B.invAnimal*clamp(1-B.rateSens*(rr_-.02)*3,.2,1.6)*cf*.8;
  const debtDrag=g.S.debt/g.S.Y>1.5?.97:1;
  const G=(e.spend+e.edu)/100*g.S.Yp;
  let X=(.23+.2*(harvest-1)+(evt==='Global commodity boom'?.03:0)-(sev?.04*sev/.4:0)-(evt==='Energy price shock'&&!mods.sub?.015:0))*g.S.Yp*debtDrag*(1-Math.max(0,g.S.infl-.03)*7);
  X*=1-.004*e.tariff;
  const D=(Cc+Ic)*g.S.Y+G+X;
  g.S.Y=clamp(g.S.Y+.5*(D-g.S.Y),.3*g.S.Yp,1.1*g.S.Yp);
  g.S.Yp*=1+.005+.06*(Ic-.1)+.0004*e.edu;
  const gap=clamp((g.S.Y-g.S.Yp)/g.S.Yp,-.3,.3);boomSum+=Math.max(0,gap);
  const costpush=(e.minwage-100)/100*.02*(1-B.wageStick*.5)+.0006*e.tariff+(evt==='Energy price shock'?(mods.sub?.004:.012):0)+(mods.imp?.004:0);
  const raw=.5*g.S.infl+.5*(.02+.03*(B.infExp-.4))+.25*gap+costpush+(1-harvest)*.03+g.S.relInfl/4;
  g.S.relInfl=Math.max(0,g.S.relInfl-g.S.relInfl/4);
  g.S.infl=clamp((1-ctrl)*raw,-.03,.4);
  g.S.over=Math.max(0,g.S.over+ctrl*Math.max(0,raw)*1.4-.01*g.S.over*0);
  g.S.short=clamp(g.S.over*9,0,1.4);g.S.Y*=1-.006*g.S.short;
  g.S.unemp=clamp(5-gap*40+Math.max(0,e.minwage-100)*.1+(sev&&mods.bail===2?2:0),2,25);
  const deficit=G+g.S.debt*(.02+rate/100)/4*4-g.S.Y*(e.tax/100*.9+.0005*e.tariff*10)+[0,.5,1.5][e.dep];
  g.S.debt=Math.max(0,g.S.debt+deficit*.25);
  const effSev=sev?sev*(mods.bail===1?.25:mods.bail===2?1:.55):0;
  const stress=Math.max(0,-gap)*.6*B.bankRisk+effSev*(q===0?1:0)+(g.S.debt/g.S.Y>1.5?.01:0);
  g.S.bank=clamp(g.S.bank-stress*(.5+g.rng())+.02,.2,1);
  g.S.hist.push({real:g.S.Y});g.S.vis={harvest,inv:Ic,evt};
 }
 if(mods.bail===1)g.S.debt+=8;else if(mods.bail===3)g.S.debt+=2;
 if(mods.aid)g.S.debt+=2;if(mods.sub)g.S.debt+=3;
 g.S.boom=boomSum/4*10;g.S.year++;
 const end=g.S.hist[g.S.hist.length-1].real,growth=(end/start-1)*100;
 if(growth>2)g.trust=Math.min(.9,g.trust+.06);else if(growth<0)g.trust=Math.max(.3,g.trust-.06);
 return{e,evt,growth,start,end}}


return {POL0,B,mulberry,newGame,advisors,enact,rollEvents,simYear,clamp};
});
