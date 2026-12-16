// Prova nel browser del montaggio «momenti migliori» (16/12). Foto in $FOTO (di base /tmp/momenti).
// Prova nel browser di un finale (D3): il giocatore automatico gioca SINK THE CARRIER dall'inizio alla fine.
//   npx vite build --config app-sorgenti/aurora-squadron/pacifico/vite.config.js
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-finale-browser.mjs [missione] [secondi massimi]   (foto in $FOTO)
// Prova nel browser di un attacco vero (D1, regole 31): si sgancia una bomba su un trasporto del convoglio, foto nei tre formati.
//   npx vite build --config app-sorgenti/aurora-squadron/pacifico/vite.config.js      (prima si compila il gioco)
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-attacco-browser.mjs      (foto in $FOTO, di base /tmp/attacco)
// Modello: prova-atterraggio-browser.mjs (sito finto con l'accesso fatto). Il pulsante, il tasto T e la radio passano dal
// percorso vero (clic e tastiera); foto in $FOTO (di base /tmp/attacco). Playwright: $PLAYWRIGHT.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = req(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const [MIS = 'op7final', MAX = '420'] = process.argv.slice(2);
const MISS = process.env.MISSIONE || 'convoy', TIPO = MISS === 'convoy' ? 3 : 2;   // trasporto nel convoglio, cacciatorpediniere nel gruppo di portaerei
const OUT = process.env.FOTO || '/tmp/finale'; fs.mkdirSync(OUT, { recursive: true });

// la carriera di prova (stessa logica del gioco, con un localStorage finto), una per aereo
const mem = new Map();
globalThis.localStorage = { getItem: k => (mem.has(k) ? mem.get(k) : null), setItem: (k, v) => { mem.set(k, String(v)); }, removeItem: k => { mem.delete(k); } };
const C = await import(path.join(PAC, 'src/carriera.js'));
const { VERSIONE_REGOLE } = await import(path.join(PAC, 'src/registro.js'));
const { AEREI_GIOCO } = await import(path.join(PAC, 'src/aerei/index.js'));
C.cambiaProfilo('Prova', 'TORNY');
const carrieraDi = id => { const c = C.leggi(); c.aereo = id; c.punti = 9000; c.agg = Date.now(); C.sostituisci(c, true); return mem.get('aurora-pacifico:carriera'); };
const REG = JSON.stringify({ v: VERSIONE_REGOLE, seme: 1, modalita: 'dogfight', righe: [[0, 0, 0, 4000]], passi: 4000, momenti: [[900, 1], [1500, 4], [2400, 2], [3300, 3]], aereo: 'p51' });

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

async function apri(W, H, tocco, missione) {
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
  await p.evaluate(m => window.__volo.vaiMissione(m), missione);
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 120000 });
  if (!tocco) { for (let i = 0; i < 3; i++) { await p.waitForTimeout(600); const v = await p.$('#clicca:not([hidden])'); if (!v) break; await p.mouse.click(W / 2, H / 2); } }
  await p.waitForTimeout(2500);
  return p;
}
const ord = p => p.evaluate(() => { const o = window.__volo.partita().ord; return o ? [o.b, o.g, o.r] : null; });
const radio = p => p.evaluate(() => [...document.querySelectorAll('#radio .sr')].map(e => e.textContent));
// il rettangolo di ogni controllo visibile, per vedere che i pulsanti delle armi non ne coprano nessuno
const rett = p => p.evaluate(() => {
  const r = {};
  for (const id of ['t-fuoco', 't-turbo', 't-freno', 't-manovra', 't-carrello', 't-ordini', 't-vista', 't-dietro', 't-bomba', 't-grappolo', 't-razzi', 'riga-zeri', 'carico', 'armi', 'radio', 'pausa', 'visuale', 'musica']) {
    const e = document.getElementById(id); if (!e || e.hidden || e.offsetParent === null && getComputedStyle(e).position !== 'fixed') continue;
    const q = e.getBoundingClientRect(); if (q.width) r[id] = [q.left, q.top, q.right, q.bottom];
  }
  return r;
});
const tocca = (a, b2) => !(a[2] <= b2[0] || b2[2] <= a[0] || a[3] <= b2[1] || b2[3] <= a[1]);


// Filma i tagli di UNA scena del trailer di gameplay v2: un volo registrato (registra-scene-trailer.mjs / registra-appontaggio-trailer.mjs),
// con la camera CINEMA, a tempo FINTO (rAF e performance.now guidati a mano: 1/FPS di secondo per fotogramma, liscio anche se il
// disegno è lento). Ogni taglio = {id, da, a, tipo, frames}: parte al passo `da` e si filmano al massimo `frames` fotogrammi.
//   node .../strumenti/filma-scena.mjs <registri.json> <indice> <piano.json> <cartella>   → <cartella>/<id>/0001.jpg …
import { readFileSync } from 'node:fs';
const [FREG, IDX, FPIANO, CART] = process.argv.slice(2), FPS = +(process.env.FPS || 24), W = +(process.env.W || 1280), H = +(process.env.H || 720);
const reg = JSON.parse(readFileSync(FREG, 'utf8'))[+IDX || 0], piano = JSON.parse(readFileSync(FPIANO, 'utf8'));
// un primo taglio finto (senza fotogrammi): il primo vero taglio sennò parte con ~70 passi di ritardo (il velo nero cade un poco dopo)
piano.unshift({ id: '_', da: 100, a: 110, tipo: 1, frames: 0 });
reg.segmenti = piano.map(c => [c.da, c.a, c.tipo || 1]);
fs.mkdirSync(CART, { recursive: true });
for (const c of piano.slice(1)) { fs.rmSync(`${CART}/${c.id}`, { recursive: true, force: true }); fs.mkdirSync(`${CART}/${c.id}`, { recursive: true }); }
const ctx = await b.newContext({ viewport: { width: W, height: H }, deviceScaleFactor: 1 });
await ctx.addInitScript(() => { localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:pref', JSON.stringify({ consigliVisti: ['primo'], filmati: 'no', killcam: 'si' })); });
carrieraServita = JSON.stringify(C.leggi());
const p = await ctx.newPage();
p.on('pageerror', e => console.error('[pageerror]', e.message));
await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&q=${process.env.Q || 'alta'}`);
await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 120000 });
await p.waitForTimeout(1500);
await p.addStyleTag({ content: '#hud,#pulsanti,#stick,#radio,#riga-zeri,#replay-barra,#consiglio,#clicca{visibility:hidden!important}' });
await p.evaluate(() => {
  const vera = performance.now.bind(performance), cbs = []; let finto = vera();
  window.requestAnimationFrame = cb => { cbs.push(cb); return cbs.length; };
  performance.now = () => finto;
  window.__vera = vera; window.__fintoAvanza = ms => { finto += ms; const l = cbs.splice(0); for (const cb of l) cb(finto); };
  window.__fintoAlza = () => { finto = vera() + 2000; };
});
await p.waitForTimeout(400); await p.evaluate(() => window.__fintoAlza());
if (process.env.MEZZI) await p.evaluate(() => window.__volo.forzaCamMezzi(true));   // la camera dei mezzi da sbarco al posto del cinema
await p.evaluate(r => { window.__fine = false; window.__volo.catenaMomenti([r], 99, () => { window.__fine = true; }); }, reg);
let seg = -1, giri = 0, n = 0, tot = 0; const t0 = Date.now();
while (giri < 400000) {
  giri++;
  const r = await p.evaluate(ms => { window.__fintoAvanza(ms); return [window.__fine, window.__volo.segmentoMontaggio(), document.body.classList.contains('taglio') || /\bap-/.test(document.body.className) || !!document.querySelector('#apertura:not([hidden])')]; }, 1000 / FPS);
  if (r[0]) break;
  if (r[2]) continue;   // il taglio nero (salto) non si filma
  if (r[1] !== seg) { if (seg >= 0) console.log(`${piano[seg].id}: ${piano[seg].fatti || 0} fotogrammi`); seg = r[1]; n = 0; }
  const c = piano[seg]; if (!c) continue;
  if (n >= c.frames) continue;
  if (n === 0) c.passo0 = await p.evaluate(() => window.__volo.partita().passo);   // da dove parte davvero il taglio
  if (process.env.DBG2 && n < 40) console.log('  frame', n, 'seg', seg, 'passo', await p.evaluate(() => window.__volo.partita().passo), 'taglio', r[2]);
  await p.screenshot({ path: `${CART}/${c.id}/${String(++n).padStart(4, '0')}.jpg`, type: 'jpeg', quality: +(process.env.JQ || 90) }); c.fatti = n; tot++;
}
console.log(`${piano[piano.length - 1] && piano[piano.length - 1].id}: ${piano[piano.length - 1] && piano[piano.length - 1].fatti} fotogrammi; totale ${tot} in ${((Date.now() - t0) / 1000).toFixed(0)} s`);
fs.writeFileSync(`${CART}/manifest-${path.basename(FPIANO)}`, JSON.stringify(piano));
if (process.env.DBG) console.log('fine:', JSON.stringify(await p.evaluate(() => { const s = window.__volo.partita(); return [s.passo, s.esito, s.finitoAl, Math.round(s.salute), window.__volo.impronta(), window.__volo.modo(), s.pos.map(Math.round)]; })), 'attesa', reg.impronta);
await ctx.close(); await b.close(); srv.close(); process.exit(0);
