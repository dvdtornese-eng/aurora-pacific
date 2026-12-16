// Prova nel browser dalla parte del giocatore (regole 51): chi pilota A6M o Japanese Fighter ha gregari giapponesi dello stesso
// tipo e nemici americani; chi pilota un aereo americano ha gregari del suo tipo. Foto in $FOTO (di base /tmp/lato).
//   npx vite build --config app-sorgenti/aurora-squadron/pacifico/vite.config.js      (prima si compila il gioco)
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-gregari-browser.mjs [W H]    (di base 844 390, telefono orizzontale)
// Modello: prova-atterraggio-browser.mjs (sito finto con l'accesso fatto). Il pulsante, il tasto T e la radio passano dal
// percorso vero (clic e tastiera); foto in $FOTO (di base /tmp/gregari). Playwright: $PLAYWRIGHT.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = req(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const [W0, H0] = process.argv.slice(2);
const OUT = process.env.FOTO || '/tmp/lato'; fs.mkdirSync(OUT, { recursive: true });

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
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&q=bassa&modalita=dogfight${query}${process.env.NOTTE || process.env.MODELLO ? "&debug=1" : ""}`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 120000 });
  await p.waitForTimeout(1500);
  await p.evaluate(m => window.__volo.vaiMissione(m), missione);
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 120000 });
  await p.waitForFunction(() => !document.body.classList.contains('apertura'), null, { timeout: 120000 });   // (16/12) il caricamento con barra esce piano: prima non si clicca
  if (!tocco) { for (let i = 0; i < 3; i++) { await p.waitForTimeout(600); const v = await p.$('#clicca:not([hidden])'); if (!v) break; await p.mouse.click(W / 2, H / 2); } }
  return p;
}

const W = +(W0 || 844), H = +(H0 || 390), nome = `${W}x${H}`, tocco = W < 1000;
const SOLO = (process.env.SOLO || 'a6m,jfight,p51,f4u').split(',');
const { MODELLO_GREGARIO, giapponese } = await import(path.join(PAC, 'src/lato.js'));
for (const id of SOLO) {
  const p = await apri(W, H, tocco, id, process.env.MISSIONE || 'scramble');
  await p.evaluate(() => { window.__volo.partita().invulnerabileFino = 1e9; });
  await p.waitForTimeout(1500);
  const i = await p.evaluate(() => { const s = window.__volo.partita(); return { aereo: s.aereo, m: s.stormo.filter(a => a.gregario).map(a => a.m), n: s.nGregari, zeri: s.zeri.length }; });
  ok(`${id}: ${i.n} gregari col modello ${MODELLO_GREGARIO[id]}`, i.n === 2 && i.m.every(m => m === MODELLO_GREGARIO[id]) && i.aereo === id, JSON.stringify(i));
  await p.keyboard.press('KeyT'); await p.waitForTimeout(300); await p.keyboard.press('KeyT'); await p.waitForTimeout(300);   // FORM UP
  const lontani = () => p.evaluate(() => { const s = window.__volo.partita(); return Math.max(...s.stormo.filter(a => a.gregario && a.vivo).map(a => Math.hypot(a.x - s.pos[0], a.y - s.pos[1], a.z - s.pos[2]))); });
  for (let k = 0; k < 90 && (await lontani()) > 40; k++) await p.waitForTimeout(1000);
  const vista0 = await p.evaluate(() => window.__volo.visuale());
  await p.screenshot({ path: `${OUT}/${nome}-${id}-1-dietro.png` });
  for (let v = 1; v <= 3; v++) { await p.evaluate(() => window.__volo.cambiaVisuale(1)); await p.waitForTimeout(2500); await p.screenshot({ path: `${OUT}/${nome}-${id}-${v + 1}-vista${v}.png` }); }
  await p.evaluate(v => window.__volo.impostaVisuale(v), vista0);
  // la radio: dalla parte del Giappone le voci sono giapponesi
  await p.keyboard.press('KeyT');
  const leggi = () => p.evaluate(() => [...document.querySelectorAll('#radio p')].map(x => x.textContent.trim()));
  let radio = [];
  for (let k = 0; k < 40 && !radio.length; k++) { await p.waitForTimeout(1000); radio = await leggi(); }
  console.log('  radio:', JSON.stringify(radio));
  ok(`${id}: la radio ${giapponese(id) ? 'parla da giapponese (SAKURA, niente RED)' : 'resta americana (RED)'}`,
    radio.length > 0 && radio.every(r => giapponese(id) ? !/RED |Red Leader|Zero/.test(r) : !/SAKURA/.test(r)), radio.join(' | '));
  if (process.env.PONTE) {   // la base amica: la portaerei vista da lontano, da vicino, in finale e di fianco (foto)
    const metti = (d, lat, q, rotta = 0) => p.evaluate(([d, lat, q, rotta]) => {
      const s = window.__volo.partita(), c = s.terreno.piste[4], dx = c.bx - c.ax, dz = c.bz - c.az, L = Math.hypot(dx, dz), ux = dx / L, uz = dz / L;
      const v = [ux * Math.cos(rotta) - uz * Math.sin(rotta), ux * Math.sin(rotta) + uz * Math.cos(rotta)], a = Math.atan2(-v[0], -v[1]);
      s.pos = [c.ax - ux * d - uz * lat, c.quota + q, c.az - uz * d + ux * lat]; s.q = [Math.cos(a / 2), 0, Math.sin(a / 2), 0]; s.qv = s.q.slice(); s.rol = 0; s.dir = [v[0], 0, v[1]]; s.vel = 60; s.invulnerabileFino = 1e9;
    }, [d, lat, q, rotta]);
    if (process.env.NOTTE) await p.evaluate(() => window.__meteo.reimposta(1, { ora: 22 }));   // NOTTE=1 (serve ?debug): le luci del ponte
    for (const [n, d, lat, q, rot] of [['ponte-lontano', 700, 120, 70, 0], ['ponte-vicino', 220, 40, 30, 0], ['ponte-finale', 110, 0, 12, 0], ['ponte-fianco', -70, 90, 30, -Math.PI / 2], ['ponte-fianco2', -70, -90, 30, Math.PI / 2]]) {
      await metti(d, lat, q, rot); await p.waitForTimeout(1500); await p.screenshot({ path: `${OUT}/${nome}-${id}-${n}.png` });
    }
  }
  // un nemico davanti al muso, per vedere com'è vestito
  for (let k = 0; k < 60 && !(await p.evaluate(() => window.__volo.partita().zeri.length)); k++) await p.waitForTimeout(1000);
  await p.evaluate(() => { window.__tieni = setInterval(() => { const s = window.__volo.partita(); s.invulnerabileFino = 1e9;
    s.zeri.slice(0, 3).forEach((z, k) => { z.vivo = 1; z.x = s.pos[0] + s.dir[0] * (55 + k * 35) + (k - 1) * 22; z.y = s.pos[1] + 4 + k * 5; z.z = s.pos[2] + s.dir[2] * (55 + k * 35) - (k - 1) * 22 * s.dir[0]; z.ox = z.x; z.oy = z.y; z.oz = z.z; z.fx = s.dir[0]; z.fy = 0; z.fz = s.dir[2]; z.vel = s.vel; if (window.__M != null) { z.m = window.__M; z.id = +(window.__ID || 0); if (window.__ASSO) z.asso = 1; if (k !== 0) z.vivo = 0; else {   // MODELLO: l'aereo nemico fermo, ripreso da fuori con la cinepresa libera (__scena.cinepresa) a 40 m
      if (!window.__B) window.__B = [s.pos[0] + s.dir[0] * 300, s.pos[1] + 20, s.pos[2] + s.dir[2] * 300];
      z.x = window.__B[0]; z.y = window.__B[1]; z.z = window.__B[2]; z.ox = z.x; z.oy = z.y; z.oz = z.z; z.bancata = 0; z.fx = s.dir[0]; z.fy = 0; z.fz = s.dir[2]; z.vel = s.vel;
      s.pos[0] = z.x - s.dir[0] * 600; s.pos[1] = z.y; s.pos[2] = z.z - s.dir[2] * 600;
      const d = +(window.__DIST || 42), lx = -s.dir[2], lz = s.dir[0];
      window.__scena.cinepresa({ pos: [z.x + s.dir[0] * d * 0.6 + lx * d, z.y + d * 0.28, z.z + s.dir[2] * d * 0.6 + lz * d], mira: [z.x, z.y, z.z], fov: 38 }); } }}); }, 10); });
  if (process.env.MODELLO) await p.evaluate(([m, i, a]) => { window.__M = +m; window.__ID = +i; window.__ASSO = !!a; }, [process.env.MODELLO, process.env.ID || 0, process.env.ASSO || '']);   // MODELLO=5: i nemici sono G3M (visti dal Giappone: B-17)
  await p.waitForTimeout(300); await p.screenshot({ path: `${OUT}/${nome}-${id}-5-nemico.png` });
  await p.context().close();
}
await b.close(); srv.close();
console.log(errori ? `\n${errori} controlli falliti` : '\nok: la parte del giocatore nel browser');
process.exit(errori ? 1 : 0);
