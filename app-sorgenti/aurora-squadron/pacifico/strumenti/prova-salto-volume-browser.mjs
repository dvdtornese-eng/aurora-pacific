// Salto di volume menu → volo (18/12, «suoni a palla» su iPhone): registra il bus del gioco vero dal menu (10 s) e poi in volo (20 s),
// misura i LUFS (ffmpeg ebur128) e si ferma se il volo è più forte del menu di più di 9 dB (prima del fix: ~15 dB). TOCCO=1 = 844x390 a tocco.
// Uso: npm run build && node strumenti/prova-salto-volume-browser.mjs   (WebKit non c'è nel cloud: Chromium con le misure del telefono [DA VERIFICARE su Safari])
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path'; import { spawnSync } from 'node:child_process';
import { PAC, RAD, playwright, cartellaFoto } from './comune.mjs';
const { chromium } = playwright();
const OUT = cartellaFoto('salto-volume');
const MAX_SALTO = 9;   // dB

// la carriera di prova (stessa logica del gioco, con un localStorage finto), una per aereo
const mem = new Map();
globalThis.localStorage = { getItem: k => (mem.has(k) ? mem.get(k) : null), setItem: (k, v) => { mem.set(k, String(v)); }, removeItem: k => { mem.delete(k); } };
const C = await import(path.join(PAC, 'src/carriera.js'));
const { VERSIONE_REGOLE } = await import(path.join(PAC, 'src/registro.js'));
const { AEREI_GIOCO } = await import(path.join(PAC, 'src/aerei/index.js'));
const { PISTA } = await import(path.join(PAC, 'src/sim/pista.js'));
const { AEREI } = await import(path.join(PAC, 'src/sim/aerei-dati.js'));
C.cambiaProfilo('Prova', 'TORNY');
const carrieraDi = id => { const c = C.leggi(); c.aereo = id; c.punti = 30000; c.agg = Date.now(); C.sostituisci(c, true); return mem.get('aurora-pacifico:carriera'); };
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
const ok = (c, si) => { console.log(`${si ? 'ok  ' : 'NO  '} ${c}`); if (!si) errori++; };
const b = await chromium.launch({ args: ['--no-sandbox', '--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--autoplay-policy=no-user-gesture-required'] });

// apre il gioco in un formato, con l'aereo `id`; torna la pagina già in volo (modo 'volo')
async function apri(W, H, tocco, id, query = '', senzaVia = false) {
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
  if (senzaVia) { await p.mouse.click(W - 40, H / 2); return p; }
  await p.click('#vai');   // (16/12) un solo clic: con scuola2 già «vista» il foglio non si apre; cliccare ancora rimetterebbe in menu
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 30000 }).catch(() => {});
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 60000 }).catch(async e => { await p.screenshot({ path: `${OUT}/errore-avvio.png` }); throw e; });
  if (!tocco) { for (let i = 0; i < 3; i++) { await p.waitForTimeout(600); const v = await p.$('#clicca:not([hidden])'); if (!v) break; await p.mouse.click(W / 2, H / 2); } }
  return p;
}




const TOCCO = !!process.env.TOCCO, W = TOCCO ? 844 : 1280, H = TOCCO ? 390 : 720;
const p = await apri(W, H, TOCCO, 'p51', '&debug', true);
await p.evaluate(() => { window.__chunks = []; window.__rec = new MediaRecorder(window.__dest.stream, { mimeType: 'audio/webm;codecs=opus' }); window.__rec.ondataavailable = e => window.__chunks.push(e.data); window.__rec.start(500); window.__t0 = Date.now(); });
await p.waitForTimeout(10000);
const tClic = await p.evaluate(() => (Date.now() - window.__t0) / 1000);
await p.click('#vai');
await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 60000 });
for (let i = 0; i < 3; i++) { await p.waitForTimeout(600); const v = await p.$('#clicca:not([hidden])'); if (!v) break; await p.mouse.click(W / 2, H / 2); }
const tVolo = await p.evaluate(() => (Date.now() - window.__t0) / 1000);
await p.waitForTimeout(20000);
const blob64 = await p.evaluate(() => new Promise(ok => { window.__rec.onstop = () => { const r = new FileReader(); r.onload = () => ok(String(r.result).split(',')[1]); r.readAsDataURL(new Blob(window.__chunks, { type: 'audio/webm' })); }; window.__rec.stop(); }));
const file = `${OUT}/bus${TOCCO ? '-tocco' : ''}.webm`; fs.writeFileSync(file, Buffer.from(blob64, 'base64'));
const mis = (da, a) => { const r = spawnSync('ffmpeg', ['-nostats', '-ss', String(da), '-t', String(a - da), '-i', file, '-af', 'ebur128', '-f', 'null', '-'], { encoding: 'utf8' }); const m = [...String(r.stderr).matchAll(/I:\s+(-?[\d.]+) LUFS/g)].pop(); return m ? +m[1] : NaN; };
const menu = mis(2, tClic - 1), volo = mis(tVolo + 2, tVolo + 18);
const salto = volo - menu;
ok(`menu→volo: salto ${salto.toFixed(1)} dB (menu ${menu} LUFS, volo ${volo} LUFS) ≤ ${MAX_SALTO} dB`, Number.isFinite(salto) && salto <= MAX_SALTO && salto >= -3);
await b.close(); srv.close();
process.exit(errori ? 1 : 0);
