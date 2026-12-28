// подключается к открытой игре и жмёт кнопки, как человек. drive.mjs <шаг> <папка снимков>
import fs from 'node:fs';
const [,, step, out] = process.argv, sl = ms => new Promise(r => setTimeout(r, ms));
let page; for (let i = 0; i < 90 && !page; i++) { try { page = (await (await fetch('http://127.0.0.1:9333/json/list')).json()).find(p => p.type === 'page'); } catch {} if (!page) await sl(1000); }
if (!page) { console.log('ИГРА НЕ ОТКРЫЛАСЬ'); process.exit(1); }
const ws = new WebSocket(page.webSocketDebuggerUrl); await new Promise((r, j) => { ws.onopen = r; ws.onerror = j; });
let id = 0; const wait = new Map(), errs = []; ws.onmessage = m => { const d = JSON.parse(m.data); if (d.id) { wait.get(d.id)?.(d); wait.delete(d.id); } else if (d.method === 'Runtime.exceptionThrown') errs.push(d.params.exceptionDetails.exception?.description || d.params.exceptionDetails.text); };
ws.onclose = () => { for (const r of wait.values()) r({ closed: true }); wait.clear(); };   // игра закрылась: ждать ответа больше не от кого
const call = (method, params = {}) => new Promise(r => { const n = ++id; wait.set(n, r); if (ws.readyState !== 1) { wait.delete(n); return r({ closed: true }); } ws.send(JSON.stringify({ id: n, method, params })); setTimeout(() => { if (wait.delete(n)) r({ timeout: true }); }, 30000); });
const ev = async e => { const r = await call('Runtime.evaluate', { expression: e, awaitPromise: true, returnByValue: true }); return r.result?.exceptionDetails ? 'ОШИБКА ' + (r.result.exceptionDetails.exception?.description || '') : r.result?.result?.value; };
const shot = async n => { const r = await call('Page.captureScreenshot', { format: 'png' }); if (r.result?.data) fs.writeFileSync(out + '/' + n + '.png', Buffer.from(r.result.data, 'base64')); };
await call('Runtime.enable'); await call('Page.enable');
// жмём как человек: кнопка должна быть на экране и ничем не закрыта
const press = async (b, name) => { const r = await ev(`(()=>{const b=$('${b}');if(!b)return 'такой кнопки нет';const r=b.getBoundingClientRect(),e=document.elementFromPoint(r.x+r.width/2,r.y+r.height/2);if(!e||(e!==b&&!b.contains(e)))return 'не дотянуться';b.click();return 'нажата'})()`); console.log('кнопка «' + name + '»:', r); return r === 'нажата'; };
const state = () => ev(`JSON.stringify({ver:UPD.ver,can:UPD.can,st:UPD.st,open:updOpen(),coins:S.coins,lvl:S.level,objs:S.objs.length,saved:S.ver})`);
for (let i = 0; i < 90; i++) { const v = await ev(`typeof S!=='undefined'&&typeof UPD!=='undefined'&&!!UPD.ver`); if (v === true) break; await sl(1000); }
console.log(step, 'открыта:', await state()); console.log('видеокарта:', await ev(`(()=>{const g=document.createElement('canvas').getContext('webgl');const e=g&&g.getExtension('WEBGL_debug_renderer_info');return e?g.getParameter(e.UNMASKED_RENDERER_WEBGL):String(!!g)})()`)); await shot(step + '_1_заставка');
const size = () => ev(`(async()=>JSON.stringify({окно:[innerWidth,innerHeight],экран:[screen.width,screen.height],dpr:devicePixelRatio,...(window.api.win?await api.win.info():{})}))()`), perf = () => ev(`(async()=>{let n=0;const t=performance.now();await new Promise(r=>{const f=()=>{n++;performance.now()-t<5000?requestAnimationFrame(f):r()};requestAnimationFrame(f)});return JSON.stringify({кадров_в_секунду:+(n/(performance.now()-t)*1000).toFixed(1),полегче:typeof S.lite==='undefined'?'нет':S.lite})})()`);
console.log('размер:', await size());
if (step === 'fresh') {                                      // первый запуск: язык, сценка приезда, имена, окно/весь экран, выход
  console.log('кнопки заставки:', await ev(`[...document.querySelectorAll('#sp_row .btn')].map(b=>b.textContent).join(' / ')`)); await ev(`document.querySelector('#sp_row .btn').click(); 1`);
  let was = '', n = 0; const t0 = Date.now(); while (Date.now() - t0 < 420000) { await sl(1000); const s = await ev(`(hello?hello.st+hello.i:'нет')+' '+($('gintro').style.display||'-')`); if (s !== was) { was = s; console.log('  начало:', s, Math.round((Date.now() - t0) / 1000) + ' с'); if (n < 6) { await sl(2500); await shot('fresh_2_приезд_' + n++); } } if (String(s).endsWith('flex')) break; }
  await sl(1500); await shot('fresh_3_имена'); await ev(`$('gi_ok').click(); 1`); await sl(9000); await shot('fresh_4_начало'); console.log('после имён:', await ev(`JSON.stringify({guide:S.guide,named:S.named,построек:S.objs.length,щенок:!!animals.dog,нет_картинок:(window.__missingArt||[]).length||0,вид:VID.on,потеряно:(window.__vidMissing||[]).length})`));
  console.log('скорость:', await perf()); await ev(`api.win.full(false)`); await sl(6000); console.log('в окне:', await size()); await shot('fresh_5_в_окне'); await ev(`api.win.full(true)`); await sl(6000); console.log('на весь экран:', await size());
  console.log('ошибки игры:', errs.length, errs.slice(0, 5).join(' | ')); await ev(`(async()=>{await saveNow();api.win.quit();return 1})()`); await sl(1500); process.exit(0);
}
await ev(`document.querySelector('#sp_row .btn')?.click(); hideSplash(true); 1`); await sl(2500); await shot(step + '_2_ферма');
if (step === 'old') {
  for (let i = 0; i < 90 && await ev('updOpen()') !== true; i++) { if (await ev(`typeof backOpen!=='undefined'&&backOpen`) === true) { await sl(1500); await shot('old_2_встреча'); await press('bk_ok', 'За дело!'); } await sl(1000); }   // «Добрый день!» закрывает сама, после него игра предлагает обновиться
  console.log('табличка:', await state(), '|', await ev(`$('upd_t').textContent+' / '+$('upd_n').innerText`)); await shot('old_3_табличка');
  if (process.env.FPS) { await ev('app.ticker.maxFPS=' + process.env.FPS + '; 1'); console.log('кадров в секунду не больше', process.env.FPS); }
  await ev('S.coins=9876; 1'); if (!await press('upd_go', 'Обновить')) { console.log('ОБНОВЛЕНИЕ НЕ НАЧАТЬ'); process.exit(2); } const t0 = Date.now(); let again = 0, last;
  for (let i = 0; i < 2600; i++) { const s = last = await ev('UPD.st+" "+Math.floor(UPD.pc)'); if (String(s).startsWith('fail') && again < 2) { again++; console.log('не скачалось, жму «Ещё раз»', s); await press('upd_go', 'Ещё раз'); await sl(1000); continue; } if (s === undefined || !String(s).startsWith('load')) { console.log('после загрузки:', s, Math.round((Date.now() - t0) / 1000) + ' с'); break; } if (i % 60 === 0) console.log('  ', s); await sl(500); }
  await shot('old_4_ставит'); console.log('ошибки игры:', errs.length, errs.slice(0, 3).join(' | ')); if (last !== undefined && !String(last).startsWith('put')) process.exit(2);
} else {
  await sl(9000); console.log('само предложило:', await state()); await shot('new_2_встреча'); await ev('closeWins(); openLang(false); 1'); await sl(600); await shot('new_3_настройки'); await ev(`$('l_upd').click(); 1`); await sl(4000);
  console.log('проверить обновление:', await ev(`$('tip').dataset.full`), await state()); await ev('closeLang(); 1'); console.log('скорость:', await perf()); await sl(1000); await shot('new_4_двор'); console.log('ошибки игры:', errs.length, errs.slice(0, 3).join(' | '));
}
process.exit(0);
