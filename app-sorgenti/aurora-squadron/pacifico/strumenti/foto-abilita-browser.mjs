// Foto nel browser dei colori dei piloti nemici (16/12): novellino (verde pallido), normale e veterano (rosso scuro).
//   npx vite build --config app-sorgenti/aurora-squadron/pacifico/vite.config.js      (prima si compila il gioco)
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/foto-abilita-browser.mjs      (foto in $FOTO, di base /tmp/abilita)
// Modello: prova-atterraggio-browser.mjs (sito finto con l'accesso fatto). Il pulsante, il tasto T e la radio passano dal
// percorso vero (clic e tastiera); foto in $FOTO (di base /tmp/attacco). Playwright: $PLAYWRIGHT.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = req(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const OUT = process.env.FOTO || '/tmp/abilita'; fs.mkdirSync(OUT, { recursive: true });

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

async function apri(W, H, tocco) {
  carrieraServita = carrieraDi('p51'); const vera = carrieraServita;
  const ctx = await b.newContext({ viewport: { width: W, height: H }, hasTouch: tocco, isMobile: tocco, deviceScaleFactor: 1 });
  await ctx.addInitScript(([v, r]) => {
    localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', r);
  }, [vera, REG]);
  const p = await ctx.newPage();
  p.on('pageerror', e => { console.error('[pageerror]', e.message); errori++; });
  p.on('console', m => { if (m.type() === 'error') console.error('[console.error]', m.text().slice(0, 160)); });
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&q=bassa&modalita=dogfight`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 120000 });
  await p.waitForTimeout(1500);
  await p.getByText('NOT NOW', { exact: true }).click({ timeout: 20000 }).then(() => p.waitForTimeout(800)).catch(() => {});   // l'offerta della scuola, se c'è
  await p.click('#vai', { timeout: 8000 }).catch(async e => { await p.screenshot({ path: `${OUT}/errore-menu.png` }); throw e; });
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 120000 });
  if (!tocco) { for (let i = 0; i < 3; i++) { await p.waitForTimeout(600); const v = await p.$('#clicca:not([hidden])'); if (!v) break; await p.mouse.click(W / 2, H / 2); } }
  await p.waitForTimeout(2500);
  return p;
}

const p = await apri(844, 390, true);
await p.waitForFunction(() => window.__volo.partita().zeri.filter(z => z.vivo).length >= 2, null, { timeout: 200000, polling: 1000 });
// i primi tre Zero: novellino, normale, veterano; il giocatore si mette dietro e accanto a loro, alla loro rotta
await p.evaluate(() => { const s = window.__volo.partita(); s.zeri.filter(z => z.vivo).slice(0, 2).forEach((z, i) => { z.abilita = [0, 2][i]; }); });
const segui = () => p.evaluate(() => {
  const s = window.__volo.partita(), zs = s.zeri.filter(z => z.vivo).slice(0, 2);
  let cx = 0, cy = 0, cz = 0; for (const z of zs) { cx += z.x; cy += z.y; cz += z.z; } cx /= zs.length; cy /= zs.length; cz /= zs.length;
  const f = zs[0], l = Math.hypot(f.fx, f.fz) || 1, fx = f.fx / l, fz = f.fz / l;
  s.pos[0] = cx - fx * 70 - fz * 150; s.pos[1] = cy + 25; s.pos[2] = cz - fz * 70 + fx * 150;
  let dx = cx - s.pos[0], dy = cy - s.pos[1], dz = cz - s.pos[2]; const dl = Math.hypot(dx, dy, dz) || 1; dx /= dl; dy /= dl; dz /= dl;
  s.dir[0] = dx; s.dir[1] = dy; s.dir[2] = dz; s.vel = 100; s.invulnerabileFino = 1e9;
  const ang = Math.atan2(-dx, -dz), pit = Math.asin(dy), cy2 = Math.cos(ang / 2), sy = Math.sin(ang / 2), cx2 = Math.cos(pit / 2), sx = Math.sin(pit / 2);
  s.q = [cy2 * cx2, cy2 * sx, sy * cx2, -sy * sx]; s.qv = s.q.slice(); s.rol = 0;
  return zs.map(z => z.abilita);
});
let ab; for (let i = 0; i < 40; i++) { ab = await segui(); await p.waitForTimeout(150); }
ok('novellino e veterano', JSON.stringify(ab) === '[0,2]', JSON.stringify(ab));
await p.screenshot({ path: `${OUT}/colori-abilita.png` });
await b.close(); srv.close();
console.log(errori ? `${errori} NO` : 'tutto ok');
process.exit(errori ? 1 : 0);
