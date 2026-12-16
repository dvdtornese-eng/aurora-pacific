// Prova nel browser della tempesta sonora (16/12): il gioco vero con ?meteo=temporale, e l'audio reale della pagina registrato
// con un MediaRecorder sul bus principale (si aggancia ad ogni nodo collegato alla destinazione). Scrive $FOTO/tempesta.webm (di base /tmp/tempesta).
//   npx vite build --config app-sorgenti/aurora-squadron/pacifico/vite.config.js   poi   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-tempesta-browser.mjs
// Foto in $FOTO (di base /tmp/tempesta). Sito finto come prova-atterraggio-browser.mjs. Playwright: $PLAYWRIGHT.
// governa solo lo stick e il freno. Foto in $FOTO (di base /tmp/tempesta). Playwright: $PLAYWRIGHT.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = req(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const [cosa = 'volo', W0, H0] = process.argv.slice(2);
const OUT = process.env.FOTO || '/tmp/tempesta'; fs.mkdirSync(OUT, { recursive: true });

// la carriera di prova (stessa logica del gioco, con un localStorage finto), una per aereo
const mem = new Map();
globalThis.localStorage = { getItem: k => (mem.has(k) ? mem.get(k) : null), setItem: (k, v) => { mem.set(k, String(v)); }, removeItem: k => { mem.delete(k); } };
const C = await import(path.join(PAC, 'src/carriera.js'));
const { VERSIONE_REGOLE } = await import(path.join(PAC, 'src/registro.js'));
const { AEREI_GIOCO } = await import(path.join(PAC, 'src/aerei/index.js'));
const { PISTA } = await import(path.join(PAC, 'src/sim/pista.js'));
const { AEREI } = await import(path.join(PAC, 'src/sim/aerei-dati.js'));
C.cambiaProfilo('Prova', 'TORNY');
const carrieraDi = id => { const c = C.leggi(); c.aereo = id; c.punti = 9000; c.agg = Date.now(); C.sostituisci(c, true); return mem.get('aurora-pacifico:carriera'); };
const REG = JSON.stringify({ v: VERSIONE_REGOLE, seme: 1, modalita: 'dogfight', righe: [[0, 0, 0, 10]], aereo: 'p51' });

const mime = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.webp': 'image/webp', '.png': 'image/png', '.glb': 'model/gltf-binary', '.woff2': 'font/woff2', '.mp3': 'audio/mpeg', '.ogg': 'audio/ogg', '.wasm': 'application/wasm', '.webmanifest': 'application/manifest+json' };
let carrieraServita = carrieraDi('p51');
const srv = http.createServer((q, r) => {
  const u = new URL(q.url, 'http://x'); let p = u.pathname;
  const json = o => { r.setHeader('content-type', 'application/json'); r.end(JSON.stringify(o)); };
  if (p === '/api/sessione.php') return json({ autenticato: true, csrf: 'tok', utente: 'davide' });
  if (p === '/api/gestione.php') {
    const az = u.searchParams.get('azione');
    if (az === 'giochi.salvataggio') return json({ dati: JSON.parse(carrieraServita), giro: 3, aggiornato: '2026-12-16' });
    if (az === 'giochi.salva') { q.resume(); return json({ salvato: true, giro: 4 }); }
    r.statusCode = 404; return r.end();
  }
  if (!p.startsWith('/apps/aurora-squadron/pacifico/')) { r.statusCode = 404; return r.end(); }
  p = p.slice('/apps/aurora-squadron/pacifico/'.length) || 'index.html'; const f = path.join(RAD, p);
  if (!f.startsWith(RAD) || !fs.existsSync(f) || fs.statSync(f).isDirectory()) { r.statusCode = 404; return r.end(); }
  r.setHeader('content-type', mime[path.extname(f)] || 'application/octet-stream'); fs.createReadStream(f).pipe(r);
}).listen(0);
const port = srv.address().port;

let errori = 0;
const ok = (c, si, d) => { console.log(`${si ? 'ok  ' : 'NO  '} ${c}${d ? '  ' + d : ''}`); if (!si) errori++; };
const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--autoplay-policy=no-user-gesture-required'] });

// apre il gioco in un formato, con l'aereo `id`; torna la pagina già in volo (modo 'volo')
async function apri(W, H, tocco, id, query = '') {
  carrieraServita = carrieraDi(id); const vera = carrieraServita;
  const ctx = await b.newContext({ viewport: { width: W, height: H }, hasTouch: tocco, isMobile: tocco, deviceScaleFactor: 1 });
  await ctx.addInitScript(() => {
    const AC = window.AudioContext;
    window.AudioContext = class extends AC { constructor(...a) { super(...a); window.__ctx = this; window.__dest = this.createMediaStreamDestination(); } };
    const oc = AudioNode.prototype.connect;
    AudioNode.prototype.connect = function (t, ...r) { const res = oc.call(this, t, ...r); if (window.__ctx && t === window.__ctx.destination) oc.call(this, window.__dest); return res; };
  });
  await ctx.addInitScript(([v, r]) => {
    localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', r); localStorage.setItem('aurora-pacifico:scuola2', JSON.stringify({ fatte: [], visto: true }));   // (16/12) niente foglio della scuola sopra FLY
  }, [vera, REG]);
  const p = await ctx.newPage();
  p.on('pageerror', e => { console.error('[pageerror]', e.message); errori++; });
  p.on('console', m => { if (m.type() === 'error') console.error('[console.error]', m.text().slice(0, 160)); });
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&q=bassa&modalita=dogfight${query}`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 120000 });
  await p.waitForTimeout(1500);
  await p.waitForTimeout(2000);
  await p.click('#vai');   // (16/12) un solo clic: con scuola2 già «vista» il foglio non si apre; cliccare ancora rimetterebbe in menu
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 30000 }).catch(() => {});
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 60000 }).catch(async e => { await p.screenshot({ path: `${OUT}/errore-avvio.png` }); throw e; });
  if (!tocco) { for (let i = 0; i < 3; i++) { await p.waitForTimeout(600); const v = await p.$('#clicca:not([hidden])'); if (!v) break; await p.mouse.click(W / 2, H / 2); } }
  return p;
}
const LW = 1280, LH = 720;
const p = await apri(LW, LH, false, 'p51', '&debug&meteo=temporale');
await p.evaluate(() => {
  window.__chunks = [];
  window.__rec = new MediaRecorder(window.__dest.stream, { mimeType: 'audio/webm;codecs=opus' });
  window.__rec.ondataavailable = e => window.__chunks.push(e.data);
  window.__rec.start(500);
});
const vista = async v => { await p.evaluate(v => window.__volo.impostaVisuale(v), v); };
const livello = () => p.evaluate(() => { const c = window.__meteo?.stato?.() ?? null; return c && { pioggia: +c.pioggia.toFixed(2), temporale: +c.temporale.toFixed(2) }; });
await vista('dietro'); await p.waitForTimeout(12000);
const c1 = await livello(); ok('il cielo è un temporale', !!c1 && c1.temporale > 0.3, JSON.stringify(c1));
await vista('cabina'); await p.waitForTimeout(18000);
await vista('dietro'); await p.waitForTimeout(10000);
const blob64 = await p.evaluate(() => new Promise(ok => {
  window.__rec.onstop = () => { const r = new FileReader(); r.onload = () => ok(String(r.result).split(',')[1]); r.readAsDataURL(new Blob(window.__chunks, { type: 'audio/webm' })); };
  window.__rec.stop();
}));
fs.writeFileSync(`${OUT}/tempesta.webm`, Buffer.from(blob64, 'base64'));
ok('audio registrato', blob64.length > 20000, `${(blob64.length * 0.75 / 1024).toFixed(0)} KB`);
await p.screenshot({ path: `${OUT}/tempesta.png` });
console.log(errori ? `${errori} errori` : 'tempesta: tutto in regola'); await b.close(); srv.close(); process.exit(errori ? 1 : 0);
