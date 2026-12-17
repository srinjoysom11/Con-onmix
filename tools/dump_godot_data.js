// Generates the data the Godot project shares with the web game:
//   godot/data/policies.json  (menu questions, options, evidence tags, regimes) read from the live index.html
//   godot/tests/expected.json (year-by-year engine traces from Node, for the GDScript port to match)
// Run: NODE_PATH=$(npm root -g) node tools/dump_godot_data.js
const path=require('path'),fs=require('fs');
const {chromium}=require('playwright');
const E=require('../engine/sim.js'),PE=require('../engine/plan.js'),T=require('../engine/trace.js');
(async()=>{
 const b=await chromium.launch(),p=await b.newPage();
 await p.goto('file://'+path.resolve(__dirname,'../index.html'));
 const pol=await p.evaluate(()=>({dial:SPOTS_DIAL,plan:SPOTS_PLAN,regimes:REGIMES,planNames:PLAN_NAMES,bankHide:BANK_HIDE}));
 fs.writeFileSync(path.resolve(__dirname,'../godot/data/policies.json'),JSON.stringify(pol,null,1));
 await b.close();
 const dial={};
 for(const s of [1,2,3,42,12345]){let g;dial[s]=T.trace({start:x=>{g=E.newGame(x)},setPolicy:o=>Object.assign(g.P,o),roll:()=>E.rollEvents(g),sim:m=>E.simYear(g,m),state:()=>g.S,trust:()=>g.trust},s)}
 const plan={};
 for(const reg of ['CHN_MAO','SOV'])for(const s of [1,2,3,7,11]){const g=PE.newGame(s,reg),out=[];
  for(let k=0;k<5;k++){Object.assign(g.P,{proc:[.15,.25,.35,.25,.2][k],camp:[1,.6,.2,1,.6][k],inv:[.3,.4,.2,.3,.3][k],imp:[0,10,0,20,0][k]});const ev=PE.rollEvents(g);out.push(PE.simYear(g,{events:ev,audit:k%2===1}))}
  plan[reg+':'+s]=out}
 fs.writeFileSync(path.resolve(__dirname,'../godot/tests/expected.json'),JSON.stringify({dial,plan}));
 console.log('wrote policies.json and expected.json');
})();
