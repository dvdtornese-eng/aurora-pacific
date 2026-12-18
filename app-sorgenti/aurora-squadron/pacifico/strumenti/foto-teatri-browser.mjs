// Foto dei teatri (16/12): giungla vulcanica (teatro 1) e atollo di corallo (teatro 2). Dopo la build di Vite: FOTO=/tmp/teatri node strumenti/foto-teatri-browser.mjs [prefisso]
// governa solo lo stick e il freno. Foto in $FOTO (di base /tmp/basi). Playwright: $PLAYWRIGHT.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = req(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const [cosa = 'volo', W0, H0] = process.argv.slice(2);
const OUT = process.env.FOTO || '/tmp/teatri'; fs.mkdirSync(OUT, { recursive: true });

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
  await ctx.addInitScript(([v, r]) => {
    localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', r); localStorage.setItem('aurora-pacifico:scuola2', JSON.stringify({ fatte: [], visto: true }));   // (16/12) niente foglio della scuola sopra FLY
  }, [vera, REG]);
  const p = await ctx.newPage();
  p.on('pageerror', e => { console.error('[pageerror]', e.message); errori++; });
  p.on('console', m => { if (m.type() === 'error') console.error('[console.error]', m.text().slice(0, 160)); });
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&q=bassa&modalita=dogfight${query}`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 120000 });
  await p.waitForTimeout(1500);
  for (let k = 0; k < 8 && await p.$('#foglio[aria-modal="true"]:not([hidden])'); k++) { const no = await p.$('#scuola-dopo'); if (no) await no.click(); else await p.keyboard.press('Escape'); await p.waitForTimeout(700); }   // il foglio può arrivare in ritardo
  for (let k = 0; k < 10; k++) {   // il foglio della scuola può arrivare proprio ora: si chiude e si riprova
    const no = await p.$('#scuola-dopo'); if (no && await no.isVisible()) await no.click({ timeout: 3000 }).catch(() => {});
    if (await p.click('#vai', { timeout: 2500 }).then(() => true, () => false)) break;
  }
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 120000 });
  if (!tocco) { for (let i = 0; i < 3; i++) { await p.waitForTimeout(600); const v = await p.$('#clicca:not([hidden])'); if (!v) break; await p.mouse.click(W / 2, H / 2); } }
  return p;
}
const PRE = process.argv[2] || 'x';
// ogni teatro: scenario 1 (base nemica «East Island»); le viste sono scritte a mano nel mondo di quel teatro
const VISTE = {
  0: [['panorama', [-2600, 700, 2200], [200, 20, -700], 70], ['piste', [-1300, 140, 700], [0, 4, -100], 58]],
  1: [
    ['panorama', [-2600, 700, 2200], [200, 20, -700], 70],
    ['isola-amica', [-1800, 260, 900], [300, 120, -1100], 62],
    ['monte', [1800, 160, -500], [450, 150, -1250], 58],
    ['piste', [-1300, 140, 700], [0, 4, -100], 58],
    ['nemica', [4300, 220, 1300], [2800, 60, -1400], 62],
    ['collina-sand', [-3100, 160, 900], [-4350, 80, -150], 62],
  ],
  2: [
    ['panorama', [-2000, 900, 2400], [-2000, 0, -2600], 75],
    ['laguna', [-1500, 220, 1500], [-2400, 0, -1200], 65],
    ['motu', [-4800, 120, -5600], [-4400, 0, -6000], 60],
    ['piste', [-1300, 140, 700], [0, 4, -100], 58],
    ['nemica', [4300, 160, 1300], [2800, 20, -1400], 62],
  ],
};
for (const t of (process.env.TEATRI || '1,2').split(',').map(Number)) {
  const p = await apri(1280, 720, false, 'p51', `&debug&teatro=${t}&scenario=1&ora=${t === 1 ? 8 : 12}&meteo=0`);
  await p.evaluate(() => { const s = window.__volo.partita(); s.invulnerabileFino = 1e9; s.vel = 0; });
  const info = await p.evaluate(() => ({ teatro: window.__volo.partita().terreno.teatro, isole: window.__volo.partita().terreno.isole.length }));
  ok(`teatro ${t} caricato`, info.teatro === t, JSON.stringify(info));
  for (const [n, pos, mira, fov] of VISTE[t]) {
    await p.evaluate(a => window.__scena.cinepresa(a), { pos, mira, fov });
    await p.waitForTimeout(2500);
    await p.screenshot({ path: `${OUT}/${PRE}-t${t}-${n}.png` });
    console.log('foto', t, n, await p.evaluate(() => document.getElementById('debug')?.innerText.match(/calls \d+\s+tris \d+k/)?.[0]));
  }
  await p.context().close();
}
await b.close(); srv.close(); process.exit(errori ? 1 : 0);
