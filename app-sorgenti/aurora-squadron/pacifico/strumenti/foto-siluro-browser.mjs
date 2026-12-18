// Foto nel browser della corsa del siluro Mk 13 del TBF (16/12, rientra 18/12, voce AR, regole 135), 844x390, cielo sereno.
//   npx vite build --config app-sorgenti/aurora-squadron/pacifico/vite.config.js      (prima si compila il gioco)
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/foto-siluro-browser.mjs      (foto in $FOTO, di base /tmp/siluro)
// Modello: prova-atterraggio-browser.mjs (sito finto con l'accesso fatto). Il pulsante, il tasto T e la radio passano dal
// percorso vero (clic e tastiera); foto in $FOTO (di base /tmp/attacco). Playwright: $PLAYWRIGHT.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = req(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const OUT = process.env.FOTO || '/tmp/siluro'; fs.mkdirSync(OUT, { recursive: true });

// la carriera di prova (stessa logica del gioco, con un localStorage finto), una per aereo
const mem = new Map();
globalThis.localStorage = { getItem: k => (mem.has(k) ? mem.get(k) : null), setItem: (k, v) => { mem.set(k, String(v)); }, removeItem: k => { mem.delete(k); } };
const C = await import(path.join(PAC, 'src/carriera.js'));
const { VERSIONE_REGOLE } = await import(path.join(PAC, 'src/registro.js'));
const { AEREI_GIOCO } = await import(path.join(PAC, 'src/aerei/index.js'));
C.cambiaProfilo('Prova', 'TORNY');
const carrieraDi = id => { const c = C.leggi(); c.aereo = id; c.punti = 9000; c.agg = Date.now(); C.sostituisci(c, true); return mem.get('aurora-pacifico:carriera'); };
const REG = JSON.stringify({ v: VERSIONE_REGOLE, seme: 1, modalita: 'esplora', righe: [[0, 0, 0, 10]], aereo: 'tbf' });

const mime = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.webp': 'image/webp', '.png': 'image/png', '.glb': 'model/gltf-binary', '.woff2': 'font/woff2', '.mp3': 'audio/mpeg', '.ogg': 'audio/ogg', '.wasm': 'application/wasm', '.webmanifest': 'application/manifest+json' };
let carrieraServita = carrieraDi('tbf');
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
  carrieraServita = carrieraDi('tbf'); const vera = carrieraServita;
  const ctx = await b.newContext({ viewport: { width: W, height: H }, hasTouch: tocco, isMobile: tocco, deviceScaleFactor: 1 });
  await ctx.addInitScript(([v, r]) => {
    localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:hangar', JSON.stringify({ libero: 'mk13', attacco: 'mk13' })); localStorage.setItem('aurora-pacifico:ultimo', r);
  }, [vera, REG]);
  const p = await ctx.newPage();
  p.on('pageerror', e => { console.error('[pageerror]', e.message, process.env.PILA ? e.stack : ''); errori++; });
  p.on('console', m => { if (m.type() === 'error') console.error('[console.error]', m.text().slice(0, 160)); });
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&q=bassa&modalita=esplora&debug&meteo=sereno&ora=11`);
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
const prep = await p.evaluate(() => {
  const s = window.__volo.partita(); const n = s.navi.find(n => n.squadra === 0 && n.vivo && n.tipo === 0); window.__cc = n;
  s.invulnerabileFino = 1e9; s.fermoFino = 0;
  // 250 m al traverso della portaerei, 40 m sul mare, 60 m/s, muso verso di lei (con l'anticipo)
  s.pos[0] = n.x - n.fz * 250 + n.fx * 70; s.pos[2] = n.z + n.fx * 250 + n.fz * 70; s.pos[1] = 40;
  s.dir[0] = n.fz; s.dir[1] = 0; s.dir[2] = -n.fx; s.vel = 60;
  return { carico: s.carico, sil: s.siluroCarico, b: s.ord && s.ord.b };
});
ok('carico mk13 sul TBF', prep.carico === 'mk13' && prep.sil === 1, JSON.stringify(prep));
await p.screenshot({ path: `${OUT}/hud-verde.png` });
const lancio0 = await p.evaluate(() => document.getElementById('t-bomba').dataset.lancio + ' ' + document.getElementById('t-bomba').textContent);
ok('pulsante TORP verde', /^ok TORP/.test(lancio0), lancio0);
await p.keyboard.press('1');
const chase = () => p.evaluate(() => {
  const s = window.__volo.partita(), q = s.mk13[0]; if (!q) return null;
  const l = Math.hypot(q.vx, q.vz); const fx = q.vx / l, fz = q.vz / l;
  window.__scena.cinepresa({ pos: [q.x - fx * 38 - fz * 14, 12, q.z - fz * 38 + fx * 14], mira: [q.x + fx * 30, 0.5, q.z + fz * 30], fov: 55 });
  return s.mk13.length;
});
let visto = 0; for (let i = 0; i < 80 && visto < 1; i++) { await p.waitForTimeout(100); visto = (await chase()) || 0; }
ok('siluro in acqua', visto >= 1);
for (let i = 0; i < 50; i++) { await chase(); await p.waitForTimeout(100); }
await p.screenshot({ path: `${OUT}/corsa.png` });
// colpo: un secondo siluro già in acqua a 70 m dal fianco (prova della fiancata), la cinepresa sullo scafo
await p.evaluate(() => { const s = window.__volo.partita(), n = window.__cc; s.mk13.length = 0; s.mk13.push({ x: n.x - n.fz * 70, z: n.z + n.fx * 70, vx: n.fz * 24, vz: -n.fx * 24, fine: s.passo + 3000 }); });
for (let i = 0; i < 30; i++) { await p.evaluate(() => { const n = window.__cc; window.__scena.cinepresa({ pos: [n.x - n.fz * 150 + n.fx * 60, 22, n.z + n.fx * 150 + n.fz * 60], mira: [n.x, 5, n.z], fov: 55 }); }); await p.waitForTimeout(100); }
await p.screenshot({ path: `${OUT}/colpo.png` });
const danno = await p.evaluate(() => { const n = window.__cc; return n.scudo + n.salute; });
ok('portaerei danneggiata', danno < 19000, String(danno));
await b.close(); srv.close();
console.log(errori ? `${errori} NO` : 'tutto ok');
process.exit(errori ? 1 : 0);
