// Foto nel browser della difesa dei bombardieri (16/12): la formazione di G3M che si stringe e il bombardiere colpito che esce.
//   npx vite build --config app-sorgenti/aurora-squadron/pacifico/vite.config.js      (prima si compila il gioco)
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/foto-bombardieri-browser.mjs      (foto in $FOTO, di base /tmp/bombardieri)
// Modello: prova-atterraggio-browser.mjs (sito finto con l'accesso fatto). Il pulsante, il tasto T e la radio passano dal
// percorso vero (clic e tastiera); foto in $FOTO (di base /tmp/attacco). Playwright: $PLAYWRIGHT.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = req(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const OUT = process.env.FOTO || '/tmp/bombardieri'; fs.mkdirSync(OUT, { recursive: true });

// la carriera di prova (stessa logica del gioco, con un localStorage finto), una per aereo
const mem = new Map();
globalThis.localStorage = { getItem: k => (mem.has(k) ? mem.get(k) : null), setItem: (k, v) => { mem.set(k, String(v)); }, removeItem: k => { mem.delete(k); } };
const C = await import(path.join(PAC, 'src/carriera.js'));
const { VERSIONE_REGOLE } = await import(path.join(PAC, 'src/registro.js'));
const { AEREI_GIOCO } = await import(path.join(PAC, 'src/aerei/index.js'));
C.cambiaProfilo('Prova', 'TORNY');
const carrieraDi = id => { const c = C.leggi(); c.aereo = id; c.punti = 9000; c.agg = Date.now(); C.sostituisci(c, true); return mem.get('aurora-pacifico:carriera'); };
const REG = JSON.stringify({ v: VERSIONE_REGOLE, seme: 1, modalita: 'esplora', righe: [[0, 0, 0, 10]], aereo: 'p51' });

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

async function apri(W, H, tocco) {
  carrieraServita = carrieraDi('p51'); const vera = carrieraServita;
  const ctx = await b.newContext({ viewport: { width: W, height: H }, hasTouch: tocco, isMobile: tocco, deviceScaleFactor: 1 });
  await ctx.addInitScript(([v, r]) => {
    localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', r);
  }, [vera, REG]);
  const p = await ctx.newPage();
  p.on('pageerror', e => { console.error('[pageerror]', e.message); errori++; });
  p.on('console', m => { if (m.type() === 'error') console.error('[console.error]', m.text().slice(0, 160)); });
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&q=bassa&modalita=esplora`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 120000 });
  await p.waitForTimeout(1500);
  await p.getByText('NOT NOW', { exact: true }).click({ timeout: 20000 }).then(() => p.waitForTimeout(800)).catch(() => {});   // l'offerta della scuola, se c'è
  await p.click('#vai', { timeout: 8000 }).catch(async e => { await p.screenshot({ path: `${OUT}/errore-menu.png` }); throw e; });
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 120000 });
  if (!tocco) { for (let i = 0; i < 3; i++) { await p.waitForTimeout(600); const v = await p.$('#clicca:not([hidden])'); if (!v) break; await p.mouse.click(W / 2, H / 2); } }
  await p.waitForTimeout(2500);
  return p;
}

const inc = `(() => { const s = window.__volo.partita(); return s.stormo.filter(a => a.vivo && a.ruolo === 1 && a.incursione && !a.aCasa); })()`;
const p = await apri(844, 390, true);
await p.evaluate(() => { const s = window.__volo.partita(); s.invulnerabileFino = 1e9; });
// l'incursione parte dopo circa un minuto: il giocatore aspetta lontano, in quota
await p.waitForFunction(() => { const s = window.__volo.partita(); return s.stormo.filter(a => a.vivo && a.ruolo === 1 && a.incursione && !a.aCasa).length >= 8; }, null, { timeout: 200000, polling: 1000 });
const piazza = (back, up, side) => p.evaluate(([back, up, side]) => {
  const s = window.__volo.partita(), b = s.stormo.filter(a => a.vivo && a.ruolo === 1 && a.incursione && !a.aCasa);
  let cx = 0, cy = 0, cz = 0; for (const a of b) { cx += a.x; cy += a.y; cz += a.z; } cx /= b.length; cy /= b.length; cz /= b.length;
  const f = b[0], l = Math.hypot(f.fx, f.fz) || 1, fx = f.fx / l, fz = f.fz / l;
  s.pos[0] = cx - fx * back - fz * side; s.pos[1] = cy + up; s.pos[2] = cz - fz * back + fx * side;
  s.dir[0] = fx; s.dir[1] = 0; s.dir[2] = fz; s.vel = 72; s.invulnerabileFino = 1e9;
  const ang = Math.atan2(-fx, -fz); s.q = [Math.cos(ang / 2), 0, Math.sin(ang / 2), 0]; s.qv = s.q.slice(); s.rol = 0;
  return b.length;
}, [back, up, side]);
const larghezza = () => p.evaluate(() => { const b = window.__volo.partita().stormo.filter(a => a.vivo && a.ruolo === 1 && a.incursione && !a.aCasa); let cx = 0, cz = 0; for (const a of b) { cx += a.x; cz += a.z; } cx /= b.length; cz /= b.length; return Math.round(b.reduce((m, a) => m + Math.hypot(a.x - cx, a.z - cz), 0) / b.length); });
await p.evaluate(() => window.__volo.cambiaVisuale && 0);
ok('la formazione c\'e', (await piazza(2500, 80, 0)) >= 8);
const w0 = await larghezza();
await p.screenshot({ path: `${OUT}/formazione-larga.png` });
for (let i = 0; i < 12; i++) { await piazza(260, 40, 0); await p.waitForTimeout(500); }
const w1 = await larghezza();
await p.screenshot({ path: `${OUT}/formazione-stretta.png` });
ok('la formazione si stringe all\'arrivo', w1 < w0, `${w0} → ${w1} m`);
// un bombardiere colpito esce
const id = await p.evaluate(() => { const s = window.__volo.partita(), b = s.stormo.filter(a => a.vivo && a.ruolo === 1 && a.incursione && !a.aCasa); b[3].colpitoAl = s.passo; return b[3].id; });
for (let i = 0; i < 12; i++) { await piazza(260, 40, 0); await p.waitForTimeout(500); if (i === 3) await p.screenshot({ path: `${OUT}/bombardiere-esce-1.png` }); }
await p.screenshot({ path: `${OUT}/bombardiere-esce-2.png` });
const distanza = await p.evaluate(i => { const s = window.__volo.partita(), a = s.stormo.find(x => x.id === i), b = s.stormo.filter(x => x.vivo && x.ruolo === 1 && x.incursione && x.id !== i); let cx = 0, cz = 0; for (const x of b) { cx += x.x; cz += x.z; } cx /= b.length; cz /= b.length; return { esce: !!a.esce, d: Math.round(Math.hypot(a.x - cx, a.z - cz)) }; }, id);
ok('il colpito esce di formazione', distanza.esce && distanza.d > 25, JSON.stringify(distanza));
await b.close(); srv.close();
console.log(errori ? `${errori} NO` : 'tutto ok');
process.exit(errori ? 1 : 0);
