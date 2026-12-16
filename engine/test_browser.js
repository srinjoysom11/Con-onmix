// M0 acceptance, browser side: node engine/test_browser.js
// Compares year-by-year traces from (1) Node engine, (2) the new index.html in Chromium, (3) the OLD inline simulation (git HEAD~ copy) in Chromium.
// Needs Playwright with Chromium. Old-code path is optional: pass its path as argv[2].
const path=require('path'),fs=require('fs');
const {chromium}=require('playwright');
const {traces,SEEDS}=require('./test_m0.js');
const T=fs.readFileSync(path.join(__dirname,'trace.js'),'utf8');
(async()=>{
 const b=await chromium.launch();let fail=0;
 // (2) new build
 const p=await b.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));
 await p.goto('file://'+path.resolve(__dirname,'../index.html'));
 await p.addScriptTag({content:T});
 const web=await p.evaluate(seeds=>{const out={};for(const s of seeds){let g;out[s]=EngineTrace.trace({start:x=>{g=Engine.newGame(x)},setPolicy:o=>Object.assign(g.P,o),roll:()=>Engine.rollEvents(g),sim:m=>Engine.simYear(g,m),state:()=>g.S,trust:()=>g.trust},s)}return out},SEEDS);
 for(const s of SEEDS){const ok=JSON.stringify(web[s])===JSON.stringify(traces[s]);console.log((ok?'PASS':'FAIL')+': browser(new) == node, seed',s);if(!ok)fail++}
 // plan engine (M1): same seed -> same run in browser and Node
 const PE=require('./plan.js');
 const planRun=(P,seed)=>{const g=P.newGame(seed,'CHN_MAO'),out=[];for(let k=0;k<5;k++){Object.assign(g.P,{proc:[.15,.25,.35,.25,.2][k],camp:[1,.6,.2,1,.6][k],inv:.3,imp:[0,10,0,20,0][k]});const ev=P.rollEvents(g);out.push(P.simYear(g,{events:ev,audit:k%2===1}))}return out};
 const webPlan=await p.evaluate(()=>{const f=(P,seed)=>{const g=P.newGame(seed,'CHN_MAO'),out=[];for(let k=0;k<5;k++){Object.assign(g.P,{proc:[.15,.25,.35,.25,.2][k],camp:[1,.6,.2,1,.6][k],inv:.3,imp:[0,10,0,20,0][k]});const ev=P.rollEvents(g);out.push(P.simYear(g,{events:ev,audit:k%2===1}))}return out};return [1,2,3].map(s=>f(PlanEngine,s))});
 [1,2,3].forEach((s,i)=>{const ok=JSON.stringify(webPlan[i])===JSON.stringify(planRun(PE,s));console.log((ok?'PASS':'FAIL')+': browser plan engine == node, seed',s);if(!ok)fail++});
 // game wired to the engine?
 const wired=await p.evaluate(()=>typeof CONgame==='function'&&CONgame()&&typeof CONgame().rng==='function');
 console.log((wired?'PASS':'FAIL')+': index.html game state comes from Engine');if(!wired)fail++;
 // (3) old inline code
 if(process.argv[2]){
  const q=await b.newPage();await q.goto('file://'+path.resolve(process.argv[2]));await q.addScriptTag({content:T});
  const old=await q.evaluate(seeds=>{const out={};for(const s of seeds){out[s]=EngineTrace.trace({start:x=>{newSim();rng=mulberry(x|0)},setPolicy:o=>Object.assign(P,o),roll:()=>rollEvents(),sim:m=>simYear(m),state:()=>S,trust:()=>trust},s)}return out},SEEDS);
  for(const s of SEEDS){const ok=JSON.stringify(old[s])===JSON.stringify(traces[s]);console.log((ok?'PASS':'FAIL')+': old inline code == new engine, seed',s);if(!ok)fail++}
 }
 console.log(errs.length?('page errors: '+errs.join('; ')):'no page errors');
 await b.close();process.exit(fail?1:0)})();
