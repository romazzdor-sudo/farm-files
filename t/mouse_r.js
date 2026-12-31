// поворот украшений: готовит пустое поле, мышкой водит mouse_r.mjs
prep(); S.level=20; S.meadowOpen=true; S.coins=999999; S.store=[]; S.guide='done'; S.rotHint=true; S.daily=null; S.fairIn=9999; nextCust=9999;
const PL={house:[9,9],barn:[14,9],well:[19,9],doghouse:[22,9],barrel:[25,9],notice:[27,9],stall:[29,9],mill:[33,9]}; S.objs=S.objs.filter(o=>PL[o.type]||RELICS[o.type]); for(const o of S.objs) if(PL[o.type]){ [o.gx,o.gy]=PL[o.type]; delete o.rot; } S.objs=S.objs.filter(o=>!RELICS[o.type]||!(o.gx>12&&o.gx<36&&o.gy>13&&o.gy<37)); S.obstacles=[]; decorList=[]; gridCache=null; for(const [id,v] of [...views]){ objLayer.removeChild(v); v.destroy({children:true}); views.delete(id); } syncViews(); terrSync(true); pm.gx=20;pm.gy=13.5; refresh(); await sleep(400);
openSq('36,32'); S.objs=S.objs.filter(o=>o.type!=='willow'); syncViews(); refresh();   // ива двигается, когда её участок расчищен
const BASE=new Set(S.objs.map(o=>o.id)); t.enterBuild(); await sleep(300);
window.__zclear=()=>{ bClear(); if(carry){carry=null;ghostOff();} S.objs=S.objs.filter(o=>BASE.has(o.id)); S.store=[]; undoStack=[]; gridCache=null; syncViews(); refresh(); return S.objs.length; };
window.__take=(ty,rot)=>{ takeNew({type:ty,isNew:true}); return carry&&carry.type; };
window.__drop=()=>{ if(carry){carry=null;ghostOff();} bClear(); refresh(); return 1; };
window.__put=(ty,x,y,rot)=>{ const o={id:S.nextId++,type:ty,gx:x,gy:y}; if(rot) o.rot=rot; if(/^wf/.test(ty)) o.src=x+','+y;   // у лугового цветка всегда есть клетка, где он вырос
  try{initProd(o)}catch(e){} S.objs.push(o); syncViews(); refresh(); return o.id; };
window.__go=(gx,gy,z)=>{centerOn(gx,gy,z); return cam.z;}; window.__xy=(gx,gy)=>{const c=iso(gx,gy); return [cam.x+c.x*cam.z,cam.y+c.y*cam.z];};
window.__f=()=>S.objs.filter(o=>isFence(o.type)).map(o=>[o.type,o.gx,o.gy,o.id]); window.__cost=()=>S.coins; window.__un=()=>undoStack.length;
window.__clean=on=>{ for(const e of document.body.children) if(e!==app.canvas&&e.tagName!=='SCRIPT'&&!e.contains(app.canvas)) e.style.visibility=on?'hidden':''; $('tip').style.display='none'; return 1; };
window.__play=on=>{ if(on){ if(build) t.exitBuild(); } else if(!build) t.enterBuild(); return build; };
window.__shot=async n=>{ await sleep(380); return shot(n); }; window.__tip=()=>$('tip').style.display==='flex'?$('tip').dataset.full||'':''; window.__pm=(x,y)=>{pm.gx=x;pm.gy=y;pm.way=null;pm.queue.length=0;pm.cur=null;return 1;};
window.__tl=[]; const _t0=toast; toast=s=>{ window.__tl.push(String(s)); return _t0(s); }; window.__toasts=()=>{const a=window.__tl.slice(); window.__tl.length=0; return a.join(' / ');}; window.__dog=()=>{const A=animals,q=[]; for(const [n,a] of [['щенок',A.dog],['котёнок',A.kit],...A.hens.map(h=>['курица',h])]) if(a&&!a.inn) q.push([n,a.gx,a.gy]); return q;};

window.__types=()=>[...ROT_BACK,...ROT_SAME]; window.__find=ty=>{const o=S.objs.filter(q=>q.type===ty&&!BASE.has(q.id)).pop(); return o?[o.id,o.gx,o.gy,o.rot||0]:null;};
window.__spot=id=>{const o=S.objs.find(q=>q.id===id); if(!o) return null; const b=bBoxOf(o); for(const fy of [.55,.62,.48,.7,.4,.78,.3,.85,.2]) for(const fx of [.5,.42,.58,.34,.66,.26,.74]){ const x=Math.round(b.x+b.w*fx),y=Math.round(b.y+b.h*fy); if(x<8||y<110||x>innerWidth-8||y>innerHeight-150) continue; if(document.elementFromPoint(x,y)!==app.canvas) continue; if(bAt(x,y)===o) return [x,y]; } return null;};
window.__hits=id=>{const o=S.objs.find(q=>q.id===id); if(!o) return ''; const v=views.get(id),sp=v.spr,W=sp.width,H=sp.height,X=sp.x-W*sp.anchor.x,Y=sp.y-H*sp.anchor.y; let s=''; for(let j=0;j<24;j++){ for(let i=0;i<24;i++) s+=hitSp(sp,X+W*(i+.5)/24,Y+H*(j+.5)/24)?'1':'0'; s+='/'; } return s;};
window.__key=k=>{const e=[...document.querySelectorAll('#bmenu .bmk')].find(b=>b.dataset.k===k); if(!e||$('bmenu').style.display==='none') return null; const r=e.getBoundingClientRect(); return [r.x+r.width/2,r.y+r.height/2];};
window.__st=()=>({sel:bSel,carry:carry?[carry.type,carry.rot||0,!!carry.fromStore,carry.isNew]:null,menu:$('bmenu').style.display!=='none'?[...document.querySelectorAll('#bmenu .bmk')].map(b=>b.dataset.k).join():'',store:(S.store||[]).map(o=>o.type+(o.rot||0)).join(),undo:undoStack.length});
window.__pic=id=>{const v=views.get(id); if(!v||!v.spr) return null; const t=v.spr.texture; return [Object.keys(TEX).find(k=>TEX[k]===t)||'?',+v.spr.x.toFixed(1),+v.spr.y.toFixed(1),Math.round(v.spr.width),Math.round(v.spr.height),v.zIndex];};
window.__gpic=()=>{ if(!ghostSp||!ghostSp.visible) return null; const t=ghostSp.spr.texture; return [Object.keys(TEX).find(k=>TEX[k]===t)||'?', carry&&carry.gx, carry&&carry.gy, carry&&carry.why||'']; };
window.__undoBtn=()=>{const e=$('undo')||document.querySelector('[id*=undo]'); if(!e) return null; const r=e.getBoundingClientRect(); return [r.x+r.width/2,r.y+r.height/2];};
window.__save=()=>{const d=JSON.parse(JSON.stringify(S)); normalizeSave(d); return d.objs?d.objs.filter(o=>!BASE.has(o.id)).map(o=>o.type+':'+(o.rot||0)).join():'нет';};
window.__card=ty=>{const b=[...document.querySelectorAll('#shelf [data-t], #shelf .card, #shelf button')].filter(e=>(e.dataset.t||'')===ty); return b.length;};
window.__errs=errs; window.__ready=true; for(let i=0;i<36000&&!window.__stop;i++) await sleep(100); r.конец=!!window.__stop; return fin();
