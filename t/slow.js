const z=ms=>new Promise(r=>setTimeout(r,ms)); await z(3500); clockOverride=12; S.wx=null; try{ closeWins(); }catch(e){}
const imena=new Map(); if(typeof petTex!=='undefined') for(const n in petTex) imena.set(petTex[n],n);
const hud={}, plohie=[]; let kadrov=0, vsego=new Set(), nan=0;
const obhod=(c,f)=>{ if(!c.visible) return; if(c instanceof PIXI.Mesh) f(c); for(const k of c.children||[]) obhod(k,f); };
app.ticker.maxFPS=FPS; const t0=performance.now();
await new Promise(r=>{ const shag=()=>{ kadrov++; obhod(app.stage,m=>{ const p=m.geometry.positions||m.geometry.getBuffer('aPosition').data; if(!p||p.length<8) return; let x0=1e9,x1=-1e9,y0=1e9,y1=-1e9,bad=false; for(let i=0;i<p.length;i+=2){ const x=p[i],y=p[i+1]; if(!Number.isFinite(x)||!Number.isFinite(y)){ bad=true; break; } if(x<x0)x0=x; if(x>x1)x1=x; if(y<y0)y0=y; if(y>y1)y1=y; } const n=imena.get(m.texture)||('другое '+Math.round(m.texture.width)+'x'+Math.round(m.texture.height)); vsego.add(n); if(bad){ nan++; hud[n]=[Infinity,Infinity]; return; } const kx=(x1-x0)/m.texture.width, ky=(y1-y0)/m.texture.height; const h=hud[n]||(hud[n]=[0,0]); if(kx>h[0]) h[0]=kx; if(ky>h[1]) h[1]=ky; }); if(performance.now()-t0<SEK*1000) return; app.ticker.remove(shag); r(); }; app.ticker.add(shag); });
const spis=Object.entries(hud).map(([n,h])=>[n,+h[0].toFixed(2),+h[1].toFixed(2)]).sort((a,b)=>Math.max(b[1],b[2])-Math.max(a[1],a[2]));
return { скорость:FPS, кадров:kadrov, сеток:vsego.size, nan, stretch:spis.filter(s=>s[1]>2.5||s[2]>2.5||!Number.isFinite(s[1])).slice(0,20).map(s=>s.join(' ')), самые_большие:spis.slice(0,6) };
