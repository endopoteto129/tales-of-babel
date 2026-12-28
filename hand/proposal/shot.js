const {chromium}=require('playwright');
(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:960,height:900}});
const errs=[];p.on('pageerror',e=>errs.push(e.message));p.on('console',m=>{if(m.type()=='error')errs.push(m.text())});
await p.goto('http://localhost:8765/index.html');await p.waitForFunction('window.ready',null,{timeout:15000}).catch(()=>errs.push('not ready'));
const list=JSON.parse(process.argv[2]);
for(const [i,t] of list){const d=await p.evaluate(([i,t])=>{const o=PL[i];o.run=false;o.t=t;o.draw();return o.cv.toDataURL('image/jpeg',.8)},[i,t]);
require('fs').writeFileSync(`/tmp/hs/s${i}_${t}.jpg`,Buffer.from(d.split(',')[1],'base64'))}
console.log(errs.join('\n')||'ok');await b.close()})();
