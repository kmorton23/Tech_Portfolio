const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict');
const source=fs.readFileSync(require('node:path').join(__dirname,'../doom-watchlist.user.js'),'utf8');
const code=source.slice(source.indexOf('  const bound = new WeakSet();'),source.indexOf('  const resumeDisplay'))+'\nglobalThis.check=probe;';
let passed=0;
function test(name,fn){fn();passed++;console.log('PASS '+name)}
function harness(){
 const h={index:0,series:false,onMovie:true,scans:0,plays:0,saves:[],moves:[],timers:new Map(),de:{},we:{},id:0,roots:[],frames:[]};
 h.document={hidden:false,querySelectorAll:s=>{h.scans++;return s==='video'?h.roots:h.frames},addEventListener:(n,f)=>h.de[n]=f};
 h.ctx={document:h.document,window:{addEventListener:(n,f)=>h.we[n]=f},slot:()=>h.index,isSeries:()=>h.series,onMovie:()=>h.onMovie,movies:[[10,'A'],[20,'B']],atPrime:false,hydra:false,say:()=>{},save:(...a)=>h.saves.push(a),go:i=>h.moves.push(i),setTimeout:(f,ms)=>{h.timers.set(++h.id,{f,ms});return h.id},clearTimeout:i=>h.timers.delete(i),mountObserver:{observe:()=>{},disconnect:()=>{}},host:{isConnected:true},reveal:()=>{}};
 vm.runInNewContext(code,h.ctx);h.tick=()=>{const [id,t]=h.timers.entries().next().value;h.timers.delete(id);t.f()};
 h.video=(duration=7200)=>({duration,isConnected:true,paused:false,ended:false,events:{},addEventListener(n,f){(this.events[n]??=[]).push(f)},play(){h.plays++;return Promise.resolve()},end(){this.ended=true;for(const f of this.events.ended??[])f()}});
 return h;
}
test('five-second timer',()=>{const h=harness();assert.equal([...h.timers.values()][0].ms,5000)});
test('no discovery without queue',()=>{const h=harness();h.index=-1;h.tick();assert.equal(h.scans,0)});
test('no discovery for series or unrelated page',()=>{const h=harness();h.series=true;h.tick();h.series=false;h.onMovie=false;h.tick();assert.equal(h.scans,0)});
test('trailers ignored; longest movie selected',()=>{const h=harness();const short=h.video(120),a=h.video(2200),b=h.video(7200);h.roots=[short,a,b];h.ctx.check();assert.equal(b.events.ended.length,1);assert.equal(a.events.ended,undefined);assert.equal(short.events.ended,undefined)});
test('cached player avoids all subsequent DOM scans',()=>{const h=harness();const v=h.video();h.roots=[v];h.ctx.check();const n=h.scans;for(let i=0;i<100;i++)h.tick();assert.equal(h.scans,n);assert.equal(v.events.ended.length,1)});
test('removed player replaced',()=>{const h=harness();const a=h.video(),b=h.video();h.roots=[a];h.ctx.check();a.isConnected=false;h.roots=[b];h.tick();assert.equal(b.events.ended.length,1);a.end();assert.equal(h.moves.length,0)});
test('hidden tab stops timers but ended advances queue',()=>{const h=harness();const v=h.video();h.roots=[v];h.ctx.check();h.document.hidden=true;h.de.visibilitychange();assert.equal(h.timers.size,0);v.end();assert.equal(h.moves[0],1);assert.equal(h.saves[0][0],10)});
test('hidden-created player discovered on return',()=>{const h=harness();h.document.hidden=true;h.de.visibilitychange();h.roots=[h.video()];assert.equal(h.scans,0);h.document.hidden=false;h.de.visibilitychange();assert.equal(h.roots[0].events.ended.length,1);assert.equal(h.timers.size,1)});
test('stopped queue ignores old ended listener',()=>{const h=harness();const v=h.video();h.roots=[v];h.ctx.check();h.index=-1;v.end();assert.equal(h.moves.length,0)});
test('same-origin iframe player discovered; cross-origin access tolerated',()=>{const h=harness();const v=h.video();h.frames=[{get contentDocument(){throw Error('cross origin')}},{contentDocument:{querySelectorAll:s=>s==='video'?[v]:[]}}];h.ctx.check();assert.equal(v.events.ended.length,1)});
test('Prime does not autoplay',()=>{const h=harness();h.ctx.atPrime=true;const v=h.video();v.paused=true;h.roots=[v];h.ctx.check(true);assert.equal(h.plays,0)});
test('autoplay attempted only once per player',()=>{const h=harness();const v=h.video();v.paused=true;h.roots=[v];h.ctx.check();h.ctx.check();assert.equal(h.plays,1)});
test('page exit cleans timer; cache restore keeps one timer',()=>{const h=harness();h.we.pagehide();assert.equal(h.timers.size,0);h.we.pageshow();h.we.pageshow();assert.equal(h.timers.size,1)});
test('source and distribution match',()=>assert.equal(source,fs.readFileSync(require('node:path').join(__dirname,'../dist/doom-watchlist.user.js'),'utf8')));
console.log(`${passed} tests passed`);
