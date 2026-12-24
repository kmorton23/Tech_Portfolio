const {chromium}=require('playwright');
const fs=require('fs'),path=require('path');
(async()=>{
 const browser=await chromium.launch({executablePath:process.env.CHROMIUM_PATH || '/usr/bin/chromium',headless:true,args:['--no-sandbox']});
 const results=[];
 for(const [version,file] of [['1.5.4','../releases/v1.5.4/doom-watchlist.user.js'],['1.5.5','../doom-watchlist.user.js']]){
 const page=await browser.newPage();
 await page.setContent('<main>'+('<div><span>catalog</span></div>'.repeat(10000))+'</main><video></video>');
 const src=fs.readFileSync(path.join(__dirname,file),'utf8');
 const code=src.slice(src.indexOf('  const bound = new WeakSet();'),src.indexOf('  // Discovery is a visible-tab fallback.')>0?src.indexOf('  // Discovery is a visible-tab fallback.'):src.indexOf('  setInterval(probe,1000);'));
 await page.evaluate(code=>{
 window.slot=()=>0;window.isSeries=()=>false;window.onMovie=()=>true;window.movies=[[1,'Test']];window.say=()=>{};window.atPrime=true;window.hydra=false;window.save=()=>{};window.go=()=>{};
 Object.defineProperty(document.querySelector('video'),'duration',{value:7200});
 window.scans=0;const query=Document.prototype.querySelectorAll;
 Document.prototype.querySelectorAll=function(...a){window.scans++;return query.apply(this,a)};
 (0,eval)(code+'\nwindow.runProbe=probe;');window.runProbe();window.scans=0;
 },code);
 const cdp=await page.context().newCDPSession(page);await cdp.send('Performance.enable');await cdp.send('HeapProfiler.collectGarbage');
 const metrics=async()=>Object.fromEntries((await cdp.send('Performance.getMetrics')).metrics.map(x=>[x.name,x.value]));
 const before=await metrics();const start=Date.now();
 await page.evaluate(()=>{for(let i=0;i<1000;i++)window.runProbe()});
 const after=await metrics();await cdp.send('HeapProfiler.collectGarbage');const retained=await metrics();
 results.push({version,probeCalls:1000,domQueries:await page.evaluate(()=>window.scans),wallMs:Date.now()-start,taskCpuMs:+((after.TaskDuration-before.TaskDuration)*1000).toFixed(3),heapBeforeBytes:before.JSHeapUsedSize,heapAfterBytes:after.JSHeapUsedSize,heapRetainedBytes:retained.JSHeapUsedSize});await page.close();
 }
 console.log(JSON.stringify({browser:await browser.version(),fixture:'10000 catalog nodes plus one movie video; 1000 warmed player probes; isolated probe code; no network, extension or media decoding',results},null,2));await browser.close();
})().catch(e=>{console.error(e);process.exit(1)});
