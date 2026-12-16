// M0 acceptance: node engine/test_m0.js   (Node trace; browser comparison is in engine/test_browser.js)
const E=require('./sim.js'),T=require('./trace.js');
const SEEDS=[1,2,3,42,12345];
function nodeAdapter(){let g;return{start:s=>{g=E.newGame(s)},setPolicy:p=>Object.assign(g.P,p),roll:()=>E.rollEvents(g),sim:m=>E.simYear(g,m),state:()=>g.S,trust:()=>g.trust}}
const traces={};for(const s of SEEDS)traces[s]=T.trace(nodeAdapter(),s);
// determinism within Node: two runs identical
for(const s of SEEDS){if(JSON.stringify(T.trace(nodeAdapter(),s))!==JSON.stringify(traces[s])){console.log('FAIL: Node not deterministic for seed',s);process.exit(1)}}
if(process.argv[2]==='--print')console.log(JSON.stringify(traces));
else console.log('PASS: Node engine deterministic for',SEEDS.length,'seeds x 5 years');
module.exports={traces,SEEDS,nodeAdapter};
