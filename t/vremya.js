// 26.12: успеть ли каждое задание на время. Ферма самая скромная для своего уровня (3 курицы, 2 коровы, без улучшений), курятник, коровник, ульи и грядки пустые.
// Играет «человек»: одно дело за раз, 1,2 с на раздумье. Настоящие правила игры, время идёт быстро (sim + сдвиг часов).
const z=ms=>new Promise(r=>setTimeout(r,ms)), errs=[], bad=[], log=[]; window.addEventListener('error',e=>errs.push(String(e.message))); window.addEventListener('unhandledrejection',e=>errs.push('R '+String(e.reason&&e.reason.message||e.reason)));
await z(3500); clockOverride=12; try{ closeWins(); }catch(e){} for(let i=0;i<8;i++){ try{ closeWins(); }catch(e){} await z(100); }
const base=JSON.parse(JSON.stringify(S)); S.gear={}; S.tools={}; S.autoFert=false; S.fert=0; S.wx=null; S.rooster=false; S.neigh=null; askOff=true;
const cv=app.canvas; app.ticker.stop();   // рисовать не надо, считаем только правила
const step=dt=>{ clockOffset+=dt*1000; update(dt); };
const beds=()=>S.objs.filter(o=>o.type==='bed'), pust=o=>{ o.state='empty'; for(const k of ['crop','picks','gms','fert','readyAt']) delete o[k]; redrawBed(o); };
const T=[]; for(const [ch,C] of Object.entries(QUEST_CHARS)) C.list.forEach((d,i)=>{ if(d.timed) T.push({ch,i,d}); });
const HAVE=g=>g.ev.startsWith('have:'), allBeds=beds().slice(), allHives=S.objs.filter(o=>o.type==='hive'||o.type==='hive_paint'), one={ coop:S.objs.find(o=>o.type==='coop'), cowshed:S.objs.find(o=>o.type==='cowshed') };
if(!one.coop||!one.cowshed) return {ok:false,bad:['нет курятника или коровника в образце'],errs};
const only=(N>1?T.filter((t,k)=>k===N-2):T);
for(const start of ['пусто','готово']) for(const t of only){
  const d=t.d, lim=d.minLevel>=10?16:d.minLevel>=5?10:d.minLevel>=3?6:3, L=d.minLevel; S.level=L; S.xp=0; S.race=null; S.urgent=[]; pm.queue.length=0; pm.cur=null; pm.water=5; pm.gx=26; pm.gy=30; S.coins=5000; S.organic=0; S.rooster=false;
  const seeds=d.goals.filter(g=>g.ev.startsWith('harvest:')).map(g=>g.ev.slice(8)), kBeds=Math.max(3,Math.ceil(lim*0.7)), hv=allHives.slice(0,3);
  S.objs=S.objs.filter(o=>o.type!=='bed'&&o.type!=='hive'&&o.type!=='hive_paint').concat(allBeds.slice(0,kBeds),hv); for(const o of allBeds) pust(o);
  for(const k of Object.keys(S.stock)) S.stock[k]=0; for(const g of d.goals) if(HAVE(g)) S.stock[g.ev.slice(5)]=g.n; S.stock.corn=1; S.stock.hay=1; if(d.goals.some(g=>g.ev==='mill:make')) S.stock.wheat=9;
  const fresh=start==='готово'; one.coop.lv=0; one.cowshed.lv=0; one.coop.hens=3; one.coop.chicks=[]; delete one.coop.brood; one.coop.eggs=fresh?coopEggs(one.coop):0; one.coop.feed=coopFeed(one.coop); one.coop.nextAt=now()+eggMs(one.coop); one.cowshed.cows=2; one.cowshed.milk=fresh?milkCap(one.cowshed):0; one.cowshed.feed=cowFeed(one.cowshed); one.cowshed.nextAt=now()+milkMs(one.cowshed);
  for(const h of hv){ h.honey=fresh?HONEY_MAX:0; h.nextAt=now()+honeyMs(h); } for(const m of S.objs) if(m.type==='mow'){ m.state='ripe'; delete m.readyAt; }
  if(d.goals.some(g=>g.ev.startsWith('feed:'))){ one.coop.feed=0; one.cowshed.feed=0; one.coop.eggs=0; one.cowshed.milk=0; }
  if(fresh&&seeds.length) beds().forEach((o,k)=>{ const c=seeds[k%seeds.length]; o.crop=c; o.state='ripe'; o.picks=CROPS[c].picks; o.gms=CROPS[c].ms; redrawBed(o); });
  for(const c of custs.slice()) c.state='gone'; custs.length=0; nextCust=20;
  let q; if(QUEST_CHARS[t.ch].urgent||t.ch==='urgent'||!S.quests||!(t.ch in (S.quests||{}))){ S.race={ch:t.ch,i:t.i,k:0,st:'active',prog:{},left:d.timed}; for(const g of d.goals) if(/^feed:/.test(g.ev)&&allFed(g.ev)) S.race.prog[g.ev]=g.n; q=()=>S.race; } else { q=null; }
  if(!q){ const s=qState(t.ch); s.i=t.i; s.st='new'; s.prog={}; qAccept(t.ch,true); q=()=>qState(t.ch); }
  let s=0, think=0, done=false; const left=g=>g.n-((q()&&q().prog[g.ev])||0);
  while(s<d.timed+240){
    const Q=q(); if(!Q||Q.st==='ready'){ done=!!Q; break; } Q.left=Math.max(Q.left,50); if(S.level!==L){ S.level=L; S.xp=0; }
    step(0.05); s+=0.05; if(pm.cur||pm.queue.length){ think=1.2; continue; } think-=0.05; if(think>0) continue;
    let a=null; for(const g of d.goals){ if(HAVE(g)||left(g)<=0) continue; const [k,v]=g.ev.split(':');
      if(k==='harvest'){ const cr=v==='bouquet'?'daisy':v, r=beds().find(o=>o.state==='ripe'&&o.crop===cr); if(r){ a=['harvest',r.id]; break; } const w=beds().find(o=>o.state==='dry'); if(w){ a=['water',w.id]; break; }
        const have=beds().filter(o=>o.crop===cr&&o.state!=='empty').length, need=Math.ceil(left(g)/CROPS[cr].yield), e=beds().find(o=>o.state==='empty'); if(e&&have<need){ startPlant(e,cr); a='посадка'; break; } }
      else if(k==='collect'&&v==='egg'&&one.coop.eggs>0){ a=['collect',one.coop.id]; break; } else if(k==='collect'&&v==='milk'&&one.cowshed.milk>0){ a=['collect',one.cowshed.id]; break; } else if(k==='collect'&&v==='honey'){ const h=hv.find(h=>h.honey>0); if(h){ a=['collect',h.id]; break; } }
      else if(k==='mow'){ const m=S.objs.find(o=>o.type==='mow'&&o.state==='ripe'); if(m){ a=['mow',m.id]; break; } } else if(k==='feed'){ const o=one[v]; if(canFeed(o)){ a=['feed',o.id]; break; } }
      else if(k==='mill'){ const m=S.objs.find(o=>o.type==='mill'); if(m){ if((m.ready||0)>0||((m.inN||0)===0&&S.stock.wheat>=3)){ a=['proc',m.id]; break; } } } else if(k==='serve'){ const c=custs.find(c=>c.state==='wait'); if(c){ S.stock[c.item]=Math.max(S.stock[c.item]||0,c.want); serve(c); a='покупатель'; break; } } }
    if(Array.isArray(a)) enqueue(a[0],a[1]); think=1.2;
  }
  const pr=Math.round(s/d.timed*100); log.push(`${start} | ур.${L} ${d.title}: ${Math.round(s)} из ${d.timed} с (${pr}%)${done?'':' НЕ УСПЕЛА: '+JSON.stringify(q()&&q().prog)}`); if(!done||pr>(start==='пусто'?90:70)) bad.push(`${start}: ${d.title} ${Math.round(s)}/${d.timed}`); S.race=null; { const s1=S.quests&&S.quests[t.ch]; if(s1){ s1.st='new'; s1.prog={}; } }
  await z(5);
}
return {ok:!bad.length&&!errs.length,errs,bad,log};
