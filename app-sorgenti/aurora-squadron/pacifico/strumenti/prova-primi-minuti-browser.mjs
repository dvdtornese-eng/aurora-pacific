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
const req = createRequire(import.meta.url); const { chromium } = (await import('./comune.mjs')).playwright();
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


const FOTO = process.env.FOTO || '/tmp/primi'; fs.mkdirSync(FOTO, { recursive: true });
const W = +(process.env.W || 844), H = +(process.env.H || 390), SEC = +(process.env.SEC || 70);
console.log(`--- primi minuti ${W}x${H}`);
const ctx = await b.newContext({ viewport: { width: W, height: H }, hasTouch: true, isMobile: true, deviceScaleFactor: 1 });
await ctx.addInitScript(() => { localStorage.setItem('aurora-pacifico:conto', 'davide'); });
const p = await ctx.newPage();
p.on('pageerror', e => { console.error('[pageerror]', e.message); errori++; });
carrieraServita = JSON.stringify(C.leggi().voli === 0 ? C.leggi() : {});
await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?q=bassa`);
const t0 = Date.now();
const vis = () => p.evaluate(() => {
  const r = [];
  for (const e of document.querySelectorAll('button,select,a,[role=button]')) {
    const q = e.getBoundingClientRect(); const cs = getComputedStyle(e);
    if (!q.width || !q.height || cs.visibility === 'hidden' || cs.display === 'none' || e.closest('[hidden]') || q.bottom < 0 || q.top > innerHeight) continue;
    const el = document.elementFromPoint(q.left + q.width / 2, q.top + q.height / 2); if (!el || !(e === el || e.contains(el))) continue;
    r.push((e.textContent || e.id || '').trim().slice(0, 22));
  }
  return [window.__volo ? window.__volo.modo() : '?', [...new Set(r)].join(' | ')];
});
let n = 0;
const foto = async nome => { await p.screenshot({ path: `${FOTO}/${W}x${H}-${String(n++).padStart(2, '0')}-${nome}.png` }); };
const dirai = async t => console.log(`t=${((Date.now() - t0) / 1000).toFixed(0)}s [${t}] ${(await vis()).join(' > ').replace(/\s+/g, ' ').slice(0, 240)}`);
// il giocatore tocca il primo pulsante che compare: conta i tocchi fino a un volo vero
await p.waitForFunction(() => window.__volo && window.__volo.modo() === 'menu', null, { timeout: 120000 });
await dirai('menu aperto');
let tocchi = 0;
async function premi(testo, nome) {
  const q = await p.evaluate(t => { for (const e of document.querySelectorAll('button')) { const r = e.getBoundingClientRect(); if (r.width && (e.textContent || '').trim().toUpperCase().startsWith(t) && !e.closest('[hidden]')) return [r.left + r.width / 2, r.top + r.height / 2]; } return null; }, testo);
  if (!q) { console.log('NON TROVO', testo); return false; }
  await p.touchscreen.tap(q[0], q[1]); tocchi++; await p.waitForTimeout(1500); await foto(nome); await dirai(`dopo ${testo}`); return true;
}
{ const fine = p.waitForFunction(() => [...document.querySelectorAll('button')].some(e => /NOT NOW/.test(e.textContent) && e.getBoundingClientRect().width), null, { timeout: 120000 }); let k = 0, finito = false; fine.then(() => { finito = true; });
  while (!finito && k < 40) { await Promise.race([p.waitForTimeout(3000), fine]); if (finito) break; await foto('apertura' + k++); console.log(`apertura t=${((Date.now() - t0) / 1000).toFixed(0)}s`, await p.evaluate(() => document.body.className.split(' ').filter(c => /^ap-/.test(c)).join(','))); } }
await p.waitForFunction(() => [...document.querySelectorAll('button')].some(e => /NOT NOW/.test(e.textContent) && e.getBoundingClientRect().width), null, { timeout: 120000 });
await dirai('trailer finito, offerta'); await foto('offerta');
await premi('NOT NOW', 'dopo-notnow');
await premi('FLY', 'dopo-fly');
const PRIMA = process.env.PRIMA === '1';
await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 60000 });
// (18/12, Davide: «basta scritte a schermo, via radio») i consigli del primo volo li dice la radio di Midway: si legge la chat
const consiglio = () => p.evaluate(() => [...document.querySelectorAll('#radio p')].map(r => r.textContent).join(' | '));
await p.waitForTimeout(2500); await foto('volo-2s');
const t1 = await consiglio(); console.log('consiglio a 2 s:', JSON.stringify(t1));
// un dito che striscia: touchstart a metà schermo, poi si sposta di 70 px a destra e giù
const cdp = await ctx.newCDPSession(p);
const tocco = (tipo, x, y) => cdp.send('Input.dispatchTouchEvent', { type: tipo, touchPoints: tipo === 'touchEnd' ? [] : [{ x, y, id: 1 }] });
await tocco('touchStart', W * 0.4, H * 0.5);
for (let k = 1; k <= 8; k++) { await tocco('touchMove', W * 0.4 + k * 9, H * 0.5 + k * 3); await p.waitForTimeout(150); }
await p.waitForTimeout(1200);
const t2 = await consiglio(); console.log('dopo lo strisciare:', JSON.stringify(t2)); await foto('dopo-sterzo');
await tocco('touchEnd');
// un nemico davanti al muso: il consiglio diventa «tieni il mirino»
await p.evaluate(() => { const s = window.__volo.partita(); const z = s.zeri.find(q => q.vivo), F = s.dir; z.x = s.pos[0] + F[0] * 500; z.y = s.pos[1] + F[1] * 500; z.z = s.pos[2] + F[2] * 500; });
await p.waitForTimeout(1200); const t3 = await consiglio(); console.log('nemico davanti:', JSON.stringify(t3)); await foto('nemico-davanti');
await p.evaluate(() => { const s = window.__volo.partita(); const z = s.zeri.find(q => q.vivo); z.vivo = 0; z.stato = 4; s.abbattuti++; });
await p.waitForTimeout(800); const t4 = await consiglio(); console.log('dopo l\'abbattimento:', JSON.stringify(t4)); await foto('abbattuto');
if (!PRIMA) {
  ok('a 2 s dal via: la radio dice come sterzare', /to steer/.test(t1));
  ok('dopo lo strisciare: la radio indica il nemico («rosso»)', /red marker/.test(t2) || /in the ring/.test(t2), t2);
  ok('nemico davanti: la radio dice di tenere il mirino e fuoco', /in the ring/.test(t3), t3);
  ok('abbattuto: la radio dice di finire gli altri', /finish the rest/.test(t4), t4);
  await p.waitForTimeout(14000); ok('la chat si svuota da sola e il consiglio non si ripete', !/steer|red marker|in the ring|finish the rest/.test(await consiglio()));
  ok('nessun cartello #consiglio sulla scena', await p.evaluate(() => !document.getElementById('consiglio')));
  ok('non torna nei voli dopo il primo abbattimento', await p.evaluate(() => (JSON.parse(localStorage.getItem('aurora-pacifico:pref') || '{}').consigliVisti || []).includes('primo')));
}
console.log('tocchi dal trailer al volo:', tocchi, errori ? `${errori} NO` : 'tutto ok');
await ctx.close(); await b.close(); srv.close(); process.exit(errori ? 1 : 0);
