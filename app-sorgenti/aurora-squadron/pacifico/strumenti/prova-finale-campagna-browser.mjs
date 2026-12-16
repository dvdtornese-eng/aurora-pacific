// prova dei filmati d'operazione: foto a istanti fissi (tempo fermato con __filmati.fino)
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = req('/opt/node-tools/node_modules/playwright/index.js');
const RAD = path.resolve(import.meta.dirname, '../../../../dist/_privato/apps/aurora-squadron/pacifico');   // (16/12) relativo: prima puntava a una cartella di un'altra macchina
const OUT = process.env.FOTO || '/tmp/filmati'; fs.mkdirSync(OUT, { recursive: true });
const mime = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.webp': 'image/webp', '.png': 'image/png', '.glb': 'model/gltf-binary', '.woff2': 'font/woff2', '.mp3': 'audio/mpeg', '.ogg': 'audio/ogg', '.wasm': 'application/wasm' };
const srv = http.createServer((q, r) => {
  const u = new URL(q.url, 'http://x'); let p = u.pathname;
  const json = o => { r.setHeader('content-type', 'application/json'); r.end(JSON.stringify(o)); };
  if (p === '/api/sessione.php') return json({ autenticato: true, csrf: 'tok', utente: 'davide' });
  if (p === '/api/gestione.php') { r.statusCode = 404; return r.end(); }
  if (!p.startsWith('/apps/aurora-squadron/pacifico/')) { r.statusCode = 404; return r.end(); }
  p = p.slice('/apps/aurora-squadron/pacifico/'.length) || 'index.html'; const f = path.join(RAD, p);
  if (!fs.existsSync(f) || fs.statSync(f).isDirectory()) { r.statusCode = 404; return r.end(); }
  r.setHeader('content-type', mime[path.extname(f)] || 'application/octet-stream'); fs.createReadStream(f).pipe(r);
}).listen(0);
const port = srv.address().port;
const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--autoplay-policy=no-user-gesture-required'] });

const ctx = await b.newContext({ viewport: { width: 1280, height: 720 }, deviceScaleFactor: 1 });
await ctx.addInitScript(() => { localStorage.setItem('aurora-pacifico:pref', JSON.stringify({ filmatiVisti: [10] })); });
const p = await ctx.newPage(); let err = 0;
p.on('console', m => { if (['error','warning'].includes(m.type())) console.error('[console]', m.text().slice(0, 300)); });
p.on('pageerror', e => { console.error('[pageerror]', e.message); err++; });
await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&q=bassa&modalita=dogfight`);
await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 180000 });
await p.waitForTimeout(2000);
await p.evaluate(() => window.__volo.vaiMissione('op10final'));
await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 60000 });
for (let i = 0; i < 3; i++) { await p.waitForTimeout(600); if (!(await p.$('#clicca:not([hidden])'))) break; await p.mouse.click(640, 360); }
await p.waitForTimeout(3000);
console.log('in volo', await p.evaluate(() => window.__volo.corrente()));
await p.evaluate(() => { const s = window.__volo.partita(); s.esito = 1; s.finitoAl = s.passo; s.eventi.push('finito'); });
await p.waitForTimeout(8000);
console.log('diag', JSON.stringify(await p.evaluate(() => ({ modo: window.__volo.modo(), ep: window.__volo.epilogo(), fa: window.__volo.partita().finitoAl, es: window.__volo.partita().esito, c: window.__volo.corrente(), classi: document.body.className, vuole: window.__volo.vuoleFilmato('op10final', 11), pref: localStorage.getItem('aurora-pacifico:pref') }))));
await p.waitForFunction(() => document.body.classList.contains('filmato'), null, { timeout: 30000 });
console.log('film finale partito, modo', await p.evaluate(() => window.__volo.modo()));
await p.waitForTimeout(9000);
await p.screenshot({ path: `${OUT}/finale-in-corso.png` });
const t0 = Date.now();
await p.waitForFunction(() => !document.body.classList.contains('filmato'), null, { timeout: 240000 });
console.log('film finito dopo', Math.round((Date.now() - t0) / 1000), 's');
await p.waitForTimeout(2500);
await p.screenshot({ path: `${OUT}/finale-debriefing.png` });
console.log('debriefing', await p.evaluate(() => ({ modo: window.__volo.modo(), testo: (document.querySelector('#debriefing, .debriefing, [id^=d-]') || {}).id })));
console.log('errori', err); await b.close(); srv.close();
