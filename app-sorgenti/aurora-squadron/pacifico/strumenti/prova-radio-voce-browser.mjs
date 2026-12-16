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
// prova della radio parlata (regole 66): una sceneggiata finta di speechSynthesis conta le frasi dette, le interrotte e la lingua
const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--autoplay-policy=no-user-gesture-required'] });
const ctx = await b.newContext({ viewport: { width: 844, height: 390 } });
await ctx.addInitScript(() => {
  const dette = []; window.__dette = dette; let parla = false;
  window.SpeechSynthesisUtterance = function (t) { this.text = t; };
  const finta = { speaking: false, pending: false, getVoices: () => [{ lang: 'ja-JP', name: 'Kyoko', localService: true }, { lang: 'en-US', name: 'Sam', localService: true }], addEventListener() {}, cancel() { finta.speaking = false; }, speak(u) { dette.push([u.text, u.lang, u.volume, u.voice && u.voice.name]); finta.speaking = true; setTimeout(() => { finta.speaking = false; }, 3000); } };
  Object.defineProperty(window, 'speechSynthesis', { value: finta });
});
const p = await ctx.newPage(); let err = 0;
p.on('pageerror', e => { console.error('[pageerror]', e.message); err++; });
await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&q=bassa&dpr=1&debug=1`);
await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 180000 });
const off = await p.evaluate(() => ({ visibile: !document.getElementById('o-radio-voce').closest('label').hidden, acceso: document.getElementById('o-radio-voce').checked }));
console.log('opzione', JSON.stringify(off));
await p.evaluate(() => { const c = document.getElementById('o-radio-voce'); c.checked = true; c.dispatchEvent(new Event('change')); });
await p.evaluate(() => window.__volo.radio([['MIDWAY', 'Bombers over the reef. Break them up!'], ['RED TWO', 'Splash one!']]));
await p.waitForTimeout(1200);
console.log('dette', JSON.stringify(await p.evaluate(() => window.__dette)));
await b.close(); srv.close(); process.exit(err ? 1 : 0);
