// prova dei filmati d'operazione: foto a istanti fissi (tempo fermato con __filmati.fino)
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = req('/opt/node-tools/node_modules/playwright/index.js');
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
// AEREO=a6m|jfight: la carriera di prova sceglie quell'aereo (il filmato lo vede dalla parte giapponese)
const mem = new Map();
globalThis.localStorage = { getItem: k => (mem.has(k) ? mem.get(k) : null), setItem: (k, v) => { mem.set(k, String(v)); }, removeItem: k => { mem.delete(k); } };
const C = await import(path.join(PAC, 'src/carriera.js'));
C.cambiaProfilo('Prova', 'TORNY');
const c0 = C.leggi(); c0.aereo = process.env.AEREO || 'p51'; c0.punti = 9000; c0.agg = Date.now(); C.sostituisci(c0, true);
const CARRIERA = mem.get('aurora-pacifico:carriera');
const OUT = process.env.FOTO || '/tmp/filmati'; fs.mkdirSync(OUT, { recursive: true });
const mime = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.webp': 'image/webp', '.png': 'image/png', '.glb': 'model/gltf-binary', '.woff2': 'font/woff2', '.mp3': 'audio/mpeg', '.ogg': 'audio/ogg', '.wasm': 'application/wasm' };
const srv = http.createServer((q, r) => {
  const u = new URL(q.url, 'http://x'); let p = u.pathname;
  const json = o => { r.setHeader('content-type', 'application/json'); r.end(JSON.stringify(o)); };
  if (p === '/api/sessione.php') return json({ autenticato: true, csrf: 'tok', utente: 'davide' });
  if (p === '/api/gestione.php') { if (u.searchParams.get('azione') === 'giochi.salvataggio') return json({ dati: JSON.parse(CARRIERA), giro: 3, aggiornato: '2026-12-16' }); r.statusCode = 404; return r.end(); }
  if (!p.startsWith('/apps/aurora-squadron/pacifico/')) { r.statusCode = 404; return r.end(); }
  p = p.slice('/apps/aurora-squadron/pacifico/'.length) || 'index.html'; const f = path.join(RAD, p);
  if (!fs.existsSync(f) || fs.statSync(f).isDirectory()) { r.statusCode = 404; return r.end(); }
  r.setHeader('content-type', mime[path.extname(f)] || 'application/octet-stream'); fs.createReadStream(f).pipe(r);
}).listen(0);
const port = srv.address().port;
const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--autoplay-policy=no-user-gesture-required'] });
const [W = 844, H = 390, OPS = '7', TIMES = '2,8,13,19,23'] = process.argv.slice(2);
const tocco = +W < 900;
const ctx = await b.newContext({ viewport: { width: +W, height: +H }, hasTouch: tocco, isMobile: tocco, deviceScaleFactor: 1 });
const p = await ctx.newPage(); let err = 0;
p.on('pageerror', e => { console.error('[pageerror]', e.message); err++; });
p.on('console', m => { if (m.type() === 'error') console.error('[console.error]', m.text().slice(0, 200)); });
await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=prova&dt=0.0833&da=40&q=bassa&dpr=1`);
await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 180000 });
await p.waitForTimeout(3000);
for (const op of OPS.split(',')) {
  await p.evaluate(k => { window.__filmati.fino = 0.01; window.__volo.filmato(k); }, +op);
  await p.waitForTimeout(1500);
  const durata = await p.evaluate(() => window.__filmati.durata());
  console.log('op', op, 'durata', durata);
  for (const T of TIMES.split(',').map(Number)) {
    if (T > durata) continue;
    await p.evaluate(t => { window.__filmati.fino = t; }, T);
    await p.waitForFunction(t => window.__filmati.t >= t - 0.05, T, { timeout: 60000 });
    await p.waitForTimeout(900);
    await p.screenshot({ path: `${OUT}/${W}x${H}-op${op}-t${T}.png` });
    console.log('foto', op, T, 'inq', await p.evaluate(() => window.__filmati.inq()), 'vap', await p.evaluate(() => window.__filmati.vap), 'fx', await p.evaluate(() => window.__volo.info().effetti ?? JSON.stringify(window.__volo.info()).slice(0,200)));
  }
  await p.evaluate(() => window.__filmati.fino = 999);
  await p.waitForFunction(() => !window.__filmati.attivo(), null, { timeout: 120000 });
}
console.log('errori', err);
await b.close(); srv.close();
