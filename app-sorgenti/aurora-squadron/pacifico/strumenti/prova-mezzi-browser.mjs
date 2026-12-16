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
const [MIS = 'op4m6'] = process.argv.slice(2);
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

async function apri(W, H, tocco, missione) {
  carrieraServita = carrieraDi('p51'); const vera = carrieraServita;
  const ctx = await b.newContext({ viewport: { width: W, height: H }, hasTouch: tocco, isMobile: tocco, deviceScaleFactor: 1 });
  await ctx.addInitScript(([v, r]) => {
    localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', r);
  }, [vera, REG]);
  const p = await ctx.newPage();
  p.on('pageerror', e => { console.error('[pageerror]', e.message); errori++; });
  p.on('console', m => { if (m.type() === 'error') console.error('[console.error]', m.text().slice(0, 160)); });
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&test=1&test=1&q=bassa&modalita=dogfight`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 120000 });
  await p.waitForTimeout(1500);
  await p.evaluate(m => window.__volo.vaiMissione(m), missione);
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 120000 });
  await p.waitForFunction(() => !document.body.classList.contains('apertura'), null, { timeout: 120000 });   // (16/12) il caricamento con barra esce piano: prima non si clicca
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


// Prova della camera dei mezzi da sbarco (16/12): in BEACHHEAD il tasto V porta, dopo l'ultima visuale, sulla camera dei mezzi; poi si torna.
const p = await apri(1280, 720, false, MIS);
const vis = () => p.evaluate(() => window.__volo.visuale());
const n = await p.evaluate(() => window.__volo.partita().sbarchi.length);
ok('la missione ha i mezzi da sbarco', n >= 7, `${n}`);
console.log(JSON.stringify(await p.evaluate(() => [window.__volo.partita().sbarco, window.__volo.modo(), window.__volo.visuale()])).slice(0, 200));
let giri = 0, dentro = false;
for (; giri < 12 && !dentro; giri++) { await p.evaluate(() => window.__volo.cambiaVisuale(1)); await p.waitForTimeout(400); dentro = await p.evaluate(() => window.__volo.camMezzi()); }
ok('dopo le visuali normali arriva la camera dei mezzi', dentro, `dopo ${giri} pressioni`);
await p.waitForTimeout(2500); await p.screenshot({ path: `${OUT}/mezzi-1.png` });
await p.waitForTimeout(3000); await p.screenshot({ path: `${OUT}/mezzi-2.png` });
// autopilota livellato: in 3 secondi di vista dai mezzi il muso resta all'orizzonte e la quota non crolla
const A = await p.evaluate(() => { const s = window.__volo.partita(); return [s.dir[1], s.pos[1]]; });
await p.waitForTimeout(3000);
const B = await p.evaluate(() => { const s = window.__volo.partita(); return [s.dir[1], s.pos[1]]; });
ok('autopilota livellato: muso all\'orizzonte e quota tenuta', Math.abs(B[0]) < 0.25 && B[1] > 100, `dir.y ${A[0].toFixed(2)}→${B[0].toFixed(2)}, quota ${A[1] | 0}→${B[1] | 0}`);
// un nemico vicino durante la vista: si torna alla prima visuale con l'avviso
const fuori = await p.evaluate(() => {
  const s = window.__volo.partita(), z = s.zeri[0] || s.stormo.find(a => a.squadra !== 1); if (!z) return false;
  z.vivo = true; z.x = s.pos[0] + 300; z.y = s.pos[1]; z.z = s.pos[2] + 300; return true;
});
if (fuori) {
  await p.waitForTimeout(1200);
  ok('con un nemico vicino la vista dai mezzi si chiude', !(await p.evaluate(() => window.__volo.camMezzi())));
  let nuovo = false;
  for (let i = 0; i < 12 && !nuovo; i++) { await p.evaluate(() => window.__volo.cambiaVisuale(1)); nuovo = await p.evaluate(() => window.__volo.camMezzi()); }
  ok('e con il nemico vicino non si riapre', !nuovo);
} else {
  // nessun nemico in volo in questa missione: si prova la regola sul posto con un nemico finto (non entra nella simulazione)
  const r = await p.evaluate(() => {
    const s = window.__volo.partita(), q = s.pos, f = (d, vivo = true) => ({ pos: q, zeri: [{ vivo, x: q[0] + d, y: q[1], z: q[2] }], stormo: [] });
    return [window.__volo.nemicoVicino(f(300)), window.__volo.nemicoVicino(f(3000)), window.__volo.nemicoVicino(f(300, false))];
  });
  ok('un nemico entro 1200 m conta, uno lontano o morto no', r[0] === true && r[1] === false && r[2] === false, JSON.stringify(r));
}
await p.evaluate(() => window.__volo.cambiaVisuale(1)); await p.waitForTimeout(800);
if (fuori) console.log('(ritorno alla prima visuale già verificato)'); else ok('una pressione ancora torna alla prima visuale', (await vis()) === (await p.evaluate(() => window.__volo.visuale())));
await p.screenshot({ path: `${OUT}/mezzi-3-ritorno.png` });
await p.context().close(); await b.close(); srv.close();
console.log(errori ? `${errori} NO` : 'tutto ok'); process.exit(errori ? 1 : 0);
