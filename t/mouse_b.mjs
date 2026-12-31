// настоящая мышка по каждой постройке: щелчок по картинке, «забрать», «положить», кружок, правая кнопка

const sl=ms=>new Promise(r=>setTimeout(r,ms)); let page; for(let i=0;i<120&&!page;i++){ try{ page=(await (await fetch('http://127.0.0.1:9333/json/list')).json()).find(p=>p.type==='page'); }catch{} if(!page) await sl(500); }
if(!page){ console.log('окно не открылось'); process.exit(1); }
const ws=new WebSocket(page.webSocketDebuggerUrl); await new Promise((r,j)=>{ws.onopen=r;ws.onerror=j;}); let id=0; const wait=new Map(); ws.onmessage=m=>{const d=JSON.parse(m.data); if(d.id){wait.get(d.id)?.(d);wait.delete(d.id);}};
const call=(method,params={})=>new Promise(r=>{const n=++id; wait.set(n,r); ws.send(JSON.stringify({id:n,method,params})); setTimeout(()=>r({}),30000);});
const ev=async e=>{const r=await call('Runtime.evaluate',{expression:e,awaitPromise:true,returnByValue:true}); return r.result?.exceptionDetails?'ОШИБКА '+(r.result.exceptionDetails.exception?.description||''):r.result?.result?.value;};
for(let i=0;i<200;i++){ const v=await ev('window.__ready||false'); if(v) { if(v!==true) console.log(v); break; } await sl(500); }
const M=(type,x,y,o={})=>call('Input.dispatchMouseEvent',{type,x,y,button:'none',...o}), move=async(x,y)=>{await M('mouseMoved',x,y); await sl(60);};
const click=async(x,y,b='left')=>{ await move(x,y); await M('mousePressed',x,y,{button:b,buttons:b==='left'?1:2,clickCount:1}); await sl(60); await M('mouseReleased',x,y,{button:b,clickCount:1}); await sl(300); };
const cards=()=>ev('__h.cardsNow()'), jobs=()=>ev('__h.jobs()'), at=s=>ev(`(()=>{const b=document.querySelector(${JSON.stringify(s)}); if(!b) return null; const r=b.getBoundingClientRect(), x=r.x+r.width/2, y=r.y+r.height/2, e=document.elementFromPoint(x,y); return e&&(e===b||b.contains(e))?[x,y]:['закрыта',e&&(e.id||e.className)];})()`);
let bad=0; const chk=(ok,s)=>{ if(!ok) bad++; return (ok?'ok   ':'ПЛОХО ')+s; };
const L=await ev('__ALL'); console.log('постройки:',JSON.stringify(L));
for(const [T,has] of L){ if(!has){ console.log(T,'нет места'); bad++; continue; }
  let P=await ev(`__prepB('${T}')`); if(!P||!P.p){ console.log(chk(false,T+': не нашла точку на картинке '+JSON.stringify(P))); continue; }
  const s0=await ev(`__stT('${T}')`); await click(...P.p); const c1=await cards(); console.log(chk(/^take/.test(c1),`${T}: щелчок по картинке → ${c1}`));
  let q=await at('#seedpick [data-tp="take"]'); if(!q||typeof q[0]!=='number'){ console.log(chk(false,'  карточка «забрать» не нажимается '+JSON.stringify(q))); continue; } await click(...q); const j1=await jobs(); console.log(chk(/collect|:take/.test(j1),`  «забрать» → ${j1}`));
  const sel=/рецептов/.test(c1)?'#seedpick .rc':T==='coop'?'#seedpick [data-tp="corn"]':T==='cowshed'||T==='fold'?'#seedpick [data-tp="hay"]':'#seedpick [data-tp="put"]'; q=await at(sel); if(!q||typeof q[0]!=='number') console.log(chk(false,'  вторая карточка не нажимается '+JSON.stringify(q))); else { await click(...q); const j2=await jobs(); console.log(chk(j2!==j1&&!/дел нет/.test(j2),`  вторая карточка → ${j2}`)); }
  let ok=false; for(let i=0;i<500;i++){ if(await ev('__calm()')){ ok=true; break; } await sl(300); } const s1=await ev(`__stT('${T}')`); console.log(chk(ok&&s0!==s1,`  было ${s0}\n       стало ${s1}`));
  P=await ev(`__prepB('${T}')`); if(P.bub){ await click(...P.bub); const c2=await cards(), j3=await jobs(); console.log(chk(!/^take/.test(c2)&&!/дел нет/.test(j3)&&!/:take|:put/.test(j3),`  кружок → ${j3} | полка: ${c2}`)); const p2=await ev(`(async()=>{hideSeedPick(); return 1;})()`); const n0=(await jobs()).split(', ').length; await click(...P.p,'right'); const j4=await jobs(); console.log(chk(/дел нет/.test(j4)||j4.split(', ').length<n0,`  правая кнопка → ${j4}`)); } else console.log(chk(false,'  кружка нет'));
}
console.log('ПЛОХО:',bad); await ev('window.__stop=true'); await sl(1500); process.exit(0);
