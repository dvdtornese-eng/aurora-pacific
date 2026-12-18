// Prova nel browser dello SGANCIO (16/12, rientra 18/12, voce AR-2): bomba, siluro e razzi partono dal pilone del loro pezzo appeso (con il muso che beccheggia
// e la vampata dei razzi), il carico rimasto scende di un pezzo. Foto in $FOTO (di base /tmp/sgancio); $AEREI = elenco separato da virgole (di base f4u; con tbf
// lancia il Mk 13); $VISTA = visuale (di base `ala`); $ESTERNA=1 (o un numero: 0.4 = più vicino) = camera fuori dietro l'aereo (foto del pezzo che parte dal pilone).
//   npx vite build --config app-sorgenti/aurora-squadron/pacifico/vite.config.js      (prima si compila il gioco)
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-sgancio-browser.mjs [W H]    (di base 844 390, telefono orizzontale)
// Modello: prova-atterraggio-browser.mjs (sito finto con l'accesso fatto). Playwright: $PLAYWRIGHT.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = req(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const [W0, H0] = process.argv.slice(2);
const OUT = process.env.FOTO || '/tmp/sgancio'; fs.mkdirSync(OUT, { recursive: true });

// la carriera di prova (stessa logica del gioco, con un localStorage finto), una per aereo
const mem = new Map();
globalThis.localStorage = { getItem: k => (mem.has(k) ? mem.get(k) : null), setItem: (k, v) => { mem.set(k, String(v)); }, removeItem: k => { mem.delete(k); } };
const C = await import(path.join(PAC, 'src/carriera.js'));
const { VERSIONE_REGOLE } = await import(path.join(PAC, 'src/registro.js'));
const { AEREI_GIOCO } = await import(path.join(PAC, 'src/aerei/index.js'));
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
async function apri(W, H, tocco, id, missione, query = '') {
  carrieraServita = carrieraDi(id); const vera = carrieraServita;
  const ctx = await b.newContext({ viewport: { width: W, height: H }, hasTouch: tocco, isMobile: tocco, deviceScaleFactor: 1 });
  await ctx.addInitScript(([v, r]) => {
    localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', r);
  }, [vera, REG]);
  const p = await ctx.newPage();
  p.on('pageerror', e => { console.error('[pageerror]', e.message); errori++; });
  p.on('console', m => { if (m.type() === 'error') console.error('[console.error]', m.text().slice(0, 160)); });
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&test=1&q=bassa&modalita=dogfight${query}`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 120000 });
  await p.waitForTimeout(1500);
  await p.evaluate(m => window.__volo.vaiMissione(m), missione);
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 120000 });
  if (!tocco) { for (let i = 0; i < 3; i++) { await p.waitForTimeout(600); const v = await p.$('#clicca:not([hidden])'); if (!v) break; await p.mouse.click(W / 2, H / 2); } }
  return p;
}

const W = +(W0 || 844), H = +(H0 || 390), nome = `${W}x${H}`, tocco = W < 1000;
const elenco = (process.env.AEREI || 'f4u').split(',');
for (const id of elenco) {
  const p = await apri(W, H, tocco, id, 'scramble', process.env.ESTERNA ? '&debug' : '');
  await p.evaluate(sil => { const s = window.__volo.partita(); s.invulnerabileFino = 1e9; const o = sil ? { b: 1, g: 0, r: 4 } : { b: 4, g: 2, r: 8 }; s.ord = { ...o }; s.ordPieno = { ...o }; s.siluroCarico = sil ? 1 : 0; s.ordTasto = 0; }, id === 'tbf');
  await p.waitForTimeout(1500);
  await p.evaluate(v => window.__volo.impostaVisuale(v), process.env.VISTA || 'ala');
  await p.waitForTimeout(1000);
  // ESTERNA=1: la camera sta fuori, dietro e un po' di lato all'aereo, e lo segue (si vede il pezzo che se ne va dal pilone); si rimette ogni 100 ms
  const fuori = () => process.env.ESTERNA ? p.evaluate(k => { const s = window.__volo.partita(), l = Math.hypot(s.dir[0], s.dir[2]) || 1, fx = s.dir[0] / l, fz = s.dir[2] / l;
    window.__scena.cinepresa({ pos: [s.pos[0] - fx * 22 * k - fz * 9 * k, s.pos[1] - 1, s.pos[2] - fz * 22 * k + fx * 9 * k], mira: [s.pos[0] + fx * 6, s.pos[1] - 3, s.pos[2] + fz * 6], fov: 55 }); }, +process.env.ESTERNA || 1) : null;
  await fuori();
  await p.screenshot({ path: `${OUT}/${nome}-${id}-0-pieno.png` });
  const conto = () => p.evaluate(() => { const s = window.__volo.partita(); return { ord: { ...s.ord }, in: s.ordigni.length }; });
  await p.keyboard.press('Digit1');
  const frames = [];
  // dove parte l'ordigno rispetto all'asse dell'aereo (metri, + = destra): deve stare vicino al suo pilone
  const lat = () => p.evaluate(() => { const s = window.__volo.partita(), o = s.ordigni[0]; if (!o) return null; const l = Math.hypot(s.dir[0], s.dir[2]) || 1, rx = -s.dir[2] / l, rz = s.dir[0] / l;
    return { lat: +((o.x - s.pos[0]) * rx + (o.z - s.pos[2]) * rz).toFixed(2), giu: +(o.y - s.pos[1]).toFixed(2), vOrd: [o.vx, o.vz].map(v => +v.toFixed(1)), vAer: [s.dir[0] * s.vel, s.dir[2] * s.vel].map(v => +v.toFixed(1)) }; });
  console.log('  partenza sim', JSON.stringify(await lat()));
  for (let k = 0; k < 4; k++) { await fuori(); await p.waitForTimeout(120); await p.screenshot({ path: `${OUT}/${nome}-${id}-bomba-${k}.png` }); }
  await p.waitForTimeout(500);
  await p.keyboard.press('Digit3');
  for (let k = 0; k < 4; k++) { await fuori(); await p.waitForTimeout(100); await p.screenshot({ path: `${OUT}/${nome}-${id}-razzi-${k}.png` }); }
  const c = await conto();
  ok(`${id}: dopo uno sgancio e una salva`, (id === 'tbf' ? c.ord.b === 0 && c.ord.r === 2 : c.ord.b === 3 && c.ord.r === 6), JSON.stringify(c));
  await fuori(); await p.waitForTimeout(1500); await fuori();
  await p.screenshot({ path: `${OUT}/${nome}-${id}-dopo.png` });
  await p.context().close();
}
await b.close(); srv.close();
console.log(errori ? `FALLITO: ${errori}` : 'ok: sgancio');
process.exit(errori ? 1 : 0);
