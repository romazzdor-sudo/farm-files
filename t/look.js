// снимки игры на Windows: день, ночь, дождь, повороты построек, все главные окна, обустройство, праздник; OUT подставляет запуск
const z = ms => new Promise(r => setTimeout(r, ms)), R = { err: [], shots: [] }, t = window.__test;
window.addEventListener('error', e => R.err.push(String(e.message))); window.addEventListener('unhandledrejection', e => R.err.push('R ' + String(e.reason && e.reason.message || e.reason)));
const ce = console.error; console.error = (...a) => { R.err.push('console ' + a.map(x => x && x.message || x).join(' ').slice(0, 200)); ce(...a); };
for (let i = 0; i < 600 && t.vid && !t.vid().ready; i++) await z(200); S.fairIn = 9999; nextCust = 9999; S.wx = null; clockOverride = 12;
const shot = async (n, ms = 3500) => { await z(ms); await window.api.shot(OUT + n + '.png'); R.shots.push(n); }, step = async (n, f) => { try { await f(); } catch (e) { R.err.push(n + ': ' + e.message); } };
await step('двор', async () => { centerOn(21, 22, 0.62); await shot('w01_день', 6000); centerOn(19, 25.5, 1.1); await shot('w02_ближе'); });
await step('повороты', async () => {
  for (const k of ['kitchen', 'cakery', 'cowshed', 'fold']) await upLoad(k, 1); const keep = S.objs.map(o => ({ ...o })), P = [13, 31]; S.obstacles.length = 0; const L = [];
  [['kitchen', 0], ['cakery', 0], ['cowshed', 1]].forEach(([k, lv], j) => { for (let r = 0; r < 4; r++) L.push({ id: 90000 + j * 10 + r, type: k, gx: P[0] + r * 5 + j * 5, gy: P[1] - r * 5 + j * 5, rot: r, lv, ready: 0, inB: 0 }); });
  const redraw = () => { for (const [id, v] of [...views]) { objLayer.removeChild(v); v.destroy({ children: true }); views.delete(id); } syncViews(); }, hit = o => { const d = dims(o); return L.some(q => o.gx < q.gx + 5 && q.gx < o.gx + d.w + 1 && o.gy < q.gy + 5 && q.gy < o.gy + d.h + 1); };
  S.objs = keep.filter(o => !hit(o)).concat(L); redraw(); centerOn(25.5, 28.5, 0.5); await shot('w03_повороты'); S.objs = keep; redraw(); });
await step('ночь', async () => { clockOverride = 23; centerOn(21, 22, 0.8); await shot('w04_ночь', 7000); clockOverride = 21; await shot('w05_закат', 6000); clockOverride = 12; });
await step('дождь', async () => { weather.kind = 'rain'; weather.k = 1; weather.t = 60; await shot('w06_дождь', 5000); weather.kind = null; weather.k = 0; });
for (const [n, f] of [['w07_амбар', openBarn], ['w08_планы', () => openPlans()], ['w09_наряды', openHats], ['w10_коллекции', () => openCol()], ['w11_задание', () => openQuest('baba')], ['w12_записки', openNotice], ['w13_настройки', () => openLang(false)]])
  await step(n, async () => { closeWins(); f(); await shot(n, 2500); closeWins(); if ($('lov').style.display !== 'none') closeLang(); });
await step('обустройство', async () => { closeWins(); enterBuild(); for (const s of ['garden', 'build', 'deco']) { shelfTab = s; refresh(); await shot('w14_полка_' + s, 2500); } exitBuild(); });
await step('украинский', async () => { t.setLang('uk'); openQuest('timosha'); await shot('w15_укр', 2500); closeWins(); t.setLang('ru'); });
await step('обновление', async () => { closeWins(); t.setLang('ru'); UPD.can = true; UPD.st = 'new'; UPD.v = '9.9.9'; UPD.raw = Array.from({ length: 9 }, (_, i) => 'Новая строка номер ' + (i + 1) + ': здесь длинный текст, чтобы появилась полоса прокрутки').join('\n') + '\n---uk---\nНове'; openUpd(); await z(2500); const N = document.getElementById('upd_n'); N.scrollTop = 40; R.bar = [N.offsetWidth - N.clientWidth, N.scrollHeight > N.clientHeight, getComputedStyle(N, '::-webkit-scrollbar').width]; await shot('w17_обновление', 2500); UPD.st = 'none'; document.getElementById('updov').style.display = 'none'; });
await step('праздник', async () => { partyStart(); for (let q = 0; q < 200 && !(party && party.st === 'play'); q++) await z(150); await shot('w16_праздник', 6000); if (party) partyEnd(true); });
let n = 0; const t0 = performance.now(); await new Promise(r => { const f = () => { n++; performance.now() - t0 < 6000 ? requestAnimationFrame(f) : r(); }; requestAnimationFrame(f); }); R.fps = +(n / 6).toFixed(1); R.dpr = devicePixelRatio; R.W = innerWidth; R.H = innerHeight; R.miss = window.__missingArt || 0; R.vidMiss = window.__vidMissing || [];
return R;
