// Prova nel browser dei guasti del motore (16/12): fumo bianco (glicole) e nero (olio) da dietro. Foto in $FOTO.
//   npx vite build --config app-sorgenti/aurora-squadron/pacifico/vite.config.js   poi   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-danni-browser.mjs [W H]
// Foto in $FOTO (di base /tmp/danni). Sito finto come prova-atterraggio-browser.mjs. Playwright: $PLAYWRIGHT.
// governa solo lo stick e il freno. Foto in $FOTO (di base /tmp/danni). Playwright: $PLAYWRIGHT.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = req(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const [cosa = 'volo', W0, H0] = process.argv.slice(2);
const OUT = process.env.FOTO || '/tmp/danni'; fs.mkdirSync(OUT, { recursive: true });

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
  p.on('pageerror', e => { console.error('[pageerror]', e.message, (e.stack||'').slice(0,400)); errori++; });
  p.on('console', m => { if (process.env.LOG_ALL) console.log('[c]', m.text().slice(0,200)); if (m.type() === 'error') console.error('[console.error]', m.text().slice(0, 160)); });
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&test=1&test=1&q=bassa&modalita=dogfight${query}`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 280000 });
  await p.waitForFunction(() => !document.body.classList.contains('apertura'), null, { timeout: 120000 });   // il caricamento con la barra ha un'uscita lenta: il menu si vede solo dopo
  await p.waitForTimeout(1500);
  for (let k = 0; k < 8 && await p.$('#foglio[aria-modal="true"]:not([hidden])'); k++) { const no = await p.$('#scuola-dopo'); if (no) await no.click(); else await p.keyboard.press('Escape'); await p.waitForTimeout(700); }   // il foglio può arrivare in ritardo
  // il foglio della scuola può coprire FLY o offrirsi dopo il clic: si chiude con NOT NOW e si riprova finché non si vola
  for (let k = 0; k < 10 && (await p.evaluate(() => window.__volo.modo())) !== 'volo'; k++) {
    const no = await p.$('#scuola-dopo'); if (no && await no.isVisible()) { await no.click({ timeout: 3000 }).catch(() => {}); await p.waitForTimeout(1200); }
    await p.click('#vai', { timeout: 4000 }).catch(() => {});
    await p.waitForTimeout(2500);
  }
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 280000 });
  if (!tocco) { for (let i = 0; i < 3; i++) { await p.waitForTimeout(600); const v = await p.$('#clicca:not([hidden])'); if (!v) break; await p.mouse.click(W / 2, H / 2); } }
  return p;
}
const LW = +(process.argv[2] || 1280), LH = +(process.argv[3] || 720), tocco = LW < 900, nome = `${LW}x${LH}`;
const p = await apri(LW, LH, tocco, 'p51', '&debug');
const dammi = (salute, ala) => p.evaluate(([sa, al]) => { const s = window.__volo.partita(); s.invulnerabileFino = 1e9; s.salute = sa; s.ala = al; s.colpiPresi += 3; }, [salute, ala]);
const info = () => p.evaluate(() => {
  const s = window.__volo.partita(), f = window.__scena.fori, o = document.getElementById('olio');
  return { salute: s.salute, fori: f.count, olio: +o.style.opacity, ala: s.ala.map(x => +x.toFixed(2)) };
});
const vista = async v => { await p.evaluate(v => window.__volo.impostaVisuale(v), v); await p.waitForTimeout(700); };
const foto = async n => { await p.screenshot({ path: `${OUT}/${nome}-${n}.png` }); };
// (16/12) guasti del motore: fumo bianco (glicole) e nero (olio), e l'ammaraggio. Foto da dietro.
const guasto = (m, sal) => p.evaluate(([m, sal]) => { const s = window.__volo.partita(); s.invulnerabileFino = 1e9; s.motore = m; s.salute = sal; s.colpiPresi += 1; }, [m, sal]);
await vista('dietro');
for (const [m, nomeG] of [[1, 'glicole'], [2, 'olio']]) {
  for (const sal of [60, 30]) {
    await guasto(m, sal);
    for (let k = 0; k < 3; k++) { await p.waitForTimeout(1500); await guasto(m, sal); }
    await foto(`motore-${nomeG}-${sal}`);
  }
}
// ammaraggio: l'aereo a un metro dal mare, piano, malconcio
const mare = await p.evaluate(() => {
  const s = window.__volo.partita(); s.invulnerabileFino = 1e9; s.motore = 1; s.salute = 30; s.guastoDeciso = 1;
  const q = window.__scena.quotaSuolo ? window.__scena.quotaSuolo : null; void q;
  return [s.pos[0], s.pos[2]];
});
console.log('pos', mare);
await b.close(); srv.close(); process.exit(errori ? 1 : 0);