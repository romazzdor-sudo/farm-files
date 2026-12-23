// подключается к открытой игре и жмёт кнопки, как человек. drive.mjs <шаг> <папка снимков>
import fs from 'node:fs';
const [,, step, out] = process.argv, sl = ms => new Promise(r => setTimeout(r, ms));
let page; for (let i = 0; i < 90 && !page; i++) { try { page = (await (await fetch('http://127.0.0.1:9333/json/list')).json()).find(p => p.type === 'page'); } catch {} if (!page) await sl(1000); }
if (!page) { console.log('ИГРА НЕ ОТКРЫЛАСЬ'); process.exit(1); }
const ws = new WebSocket(page.webSocketDebuggerUrl); await new Promise((r, j) => { ws.onopen = r; ws.onerror = j; });
let id = 0; const wait = new Map(), errs = []; ws.onmessage = m => { const d = JSON.parse(m.data); if (d.id) { wait.get(d.id)?.(d); wait.delete(d.id); } else if (d.method === 'Runtime.exceptionThrown') errs.push(d.params.exceptionDetails.exception?.description || d.params.exceptionDetails.text); };
const call = (method, params = {}) => new Promise(r => { const n = ++id; wait.set(n, r); ws.send(JSON.stringify({ id: n, method, params })); setTimeout(() => { if (wait.delete(n)) r({ timeout: true }); }, 30000); });
const ev = async e => { const r = await call('Runtime.evaluate', { expression: e, awaitPromise: true, returnByValue: true }); return r.result?.exceptionDetails ? 'ОШИБКА ' + (r.result.exceptionDetails.exception?.description || '') : r.result?.result?.value; };
const shot = async n => { const r = await call('Page.captureScreenshot', { format: 'png' }); if (r.result?.data) fs.writeFileSync(out + '/' + n + '.png', Buffer.from(r.result.data, 'base64')); };
await call('Runtime.enable'); await call('Page.enable');
const state = () => ev(`JSON.stringify({ver:UPD.ver,can:UPD.can,st:UPD.st,open:updOpen(),coins:S.coins,lvl:S.level,objs:S.objs.length,saved:S.ver})`);
for (let i = 0; i < 90; i++) { const v = await ev(`typeof S!=='undefined'&&typeof UPD!=='undefined'&&!!UPD.ver`); if (v === true) break; await sl(1000); }
console.log(step, 'открыта:', await state()); console.log('видеокарта:', await ev(`(()=>{const g=document.createElement('canvas').getContext('webgl');const e=g&&g.getExtension('WEBGL_debug_renderer_info');return e?g.getParameter(e.UNMASKED_RENDERER_WEBGL):String(!!g)})()`)); await shot(step + '_1_заставка');
await ev(`document.querySelector('#sp_row .btn')?.click(); hideSplash(true); 1`); await sl(2500); await shot(step + '_2_ферма');
if (step === 'old') {
  for (let i = 0; i < 60 && await ev('updOpen()') !== true; i++) await sl(1000);
  console.log('табличка:', await state(), '|', await ev(`$('upd_t').textContent+' / '+$('upd_n').innerText`)); await shot('old_3_табличка');
  if (process.env.FPS) { await ev('app.ticker.maxFPS=' + process.env.FPS + '; 1'); console.log('кадров в секунду не больше', process.env.FPS); }
  await ev('S.coins=9876; 1'); await ev(`$('upd_go').click(); 1`); const t0 = Date.now(); let again = 0;
  for (let i = 0; i < 1200; i++) { const s = await ev('UPD.st+" "+Math.floor(UPD.pc)'); if (String(s).startsWith('fail') && again < 2) { again++; console.log('не скачалось, жму «Ещё раз»', s); await ev(`$('upd_go').click(); 1`); await sl(1000); continue; } if (s === undefined || !String(s).startsWith('load')) { console.log('после загрузки:', s, Math.round((Date.now() - t0) / 1000) + ' с'); break; } if (i % 20 === 0) console.log('  ', s); await sl(500); }
  await shot('old_4_ставит'); console.log('ошибки игры:', errs.length, errs.slice(0, 3).join(' | '));
} else {
  await sl(9000); console.log('само предложило:', await state()); await ev('openLang(false); 1'); await sl(600); await shot('new_3_настройки'); await ev(`$('l_upd').click(); 1`); await sl(4000);
  console.log('проверить обновление:', await ev(`$('tip').dataset.full`), await state()); console.log('ошибки игры:', errs.length, errs.slice(0, 3).join(' | '));
}
process.exit(0);
