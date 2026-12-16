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
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&test=1&q=bassa&modalita=dogfight`);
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


// il giocatore automatico, nella pagina (stessa logica del bot provato in simulazione): si aggancia a `comandi.leggi` DOPO la
// lettura vera e governa stick e armi. Sceglie una portaerei e la tiene; a 250 m di quota fa passate in linea retta, sgancia
// le bombe in anticipo (cadono avanti con la velocità, e la nave si muove), poi i razzi; dopo il passaggio si allontana e rifà il giro.
const PAGINA = () => {
  const ap = window.__ap = { passi: 0, bombe: 0, razzi: 0, modo: 'dentro', nave: null };
  const C = window.__volo.comandi, orig = C.leggi.bind(C);
  const norm = v => { const l = Math.hypot(v[0], v[1], v[2]) || 1; return [v[0] / l, v[1] / l, v[2] / l]; };
  const cr = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
  const cl = (v, a, z) => Math.min(z, Math.max(a, v));
  {   // in posizione: 300 m, a un'incrociata dalle portaerei (come nelle altre prove, per non perdere minuti a scendere)
    const s = window.__volo.partita(); s.pos[1] = 300; s.pos[2] += 1400;
  }
  C.leggi = (s, dt) => {
    const c = orig(s, dt); ap.passi++;
    if (!ap.nave || !ap.nave.vivo) { ap.nave = null; let m0 = 1e18; for (const x of s.navi) if (x.vivo && x.squadra === 0 && x.tipo === 0) { const d = (x.x - s.pos[0]) ** 2 + (x.z - s.pos[2]) ** 2; if (d < m0) { m0 = d; ap.nave = x; } } }
    const n0 = ap.nave; if (!n0) return { sx: 0, sy: 0, b: 0 };
    const Tl = Math.sqrt(2 * Math.max(s.pos[1] - 8, 1) / 9.8), vs = n0.vel || 7;
    const n = { x: n0.x + (n0.fx || 0) * vs * Tl, z: n0.z + (n0.fz || 0) * vs * Tl };
    const dh = Math.hypot(n.x - s.pos[0], n.z - s.pos[2]), ant = s.vel * Tl, quota = 250;
    if (dh < ant - 100 && ap.modo === 'dentro') ap.modo = 'fuori'; else if (dh > ant + 450 && ap.modo === 'fuori') ap.modo = 'dentro';
    let mx = n.x, mz = n.z;
    if (ap.modo === 'fuori') { const ux = (s.pos[0] - n.x) / (dh || 1), uz = (s.pos[2] - n.z) / (dh || 1); mx = n.x + ux * (ant + 900); mz = n.z + uz * (ant + 900); }
    const F = norm(s.dir), R = norm(cr(F, [0, 1, 0]));
    const d = norm([mx - s.pos[0], quota - s.pos[1], mz - s.pos[2]]);
    const r = d[0] * R[0] + d[1] * R[1] + d[2] * R[2], f = d[0] * F[0] + d[1] * F[1] + d[2] * F[2];
    const sx = f < 0 && Math.abs(r) < 0.2 ? 100 : cl(Math.round(r * 260), -100, 100);
    const sy = cl(Math.round(100 * (cl((quota - s.pos[1]) / 600, -0.25, 0.25) - s.dir[1])), -100, 100);
    const h = s.pos[1] - 8; let b = 0;
    if (s.ord && f > 0.95 && Math.abs(r) < 0.06 && ap.modo === 'dentro' && Math.abs(dh - ant) < 18 && h < 340 && h > 60 && ap.passi % 45 === 0) {
      if (s.ord.b > 0) { b = 4096; ap.bombe++; } else if (s.ord.r > 0) { b = 16384; ap.razzi++; }
    }
    return { sx, sy, b: b | (s.vel < 95 ? 2 : 0) };
  };
};

const [nome, W, H, tocco] = ['pc-1280x720', 1280, 720, false];
console.log(`--- ${nome}, missione ${MIS}`);
const p = await apri(W, H, tocco, MIS);
const info = () => p.evaluate(() => { const s = window.__volo.partita(); return { esito: s.esito, t: Math.round(s.passo / 60), b: s.ord && s.ord.b, r: s.ord && s.ord.r, salute: Math.round(s.salute), schianti: s.schianti, portaerei: s.portaereiGiu || 0, navi: s.navi.filter(n => n.squadra === 0 && n.tipo === 0).map(n => Math.round(n.vivo ? n.salute + n.scudo : 0)), ap: window.__ap && { b: window.__ap.bombe, r: window.__ap.razzi, m: window.__ap.modo } }; });
await p.evaluate(PAGINA);
await p.screenshot({ path: `${OUT}/${nome}-1-inizio.png` });
const t0 = Date.now();
let k = 0, u = null;
while (Date.now() - t0 < +MAX * 1000) {
  await p.waitForTimeout(8000);
  u = await info(); k++;
  console.log('  ', JSON.stringify(u));
  if (k === 2 || k === 4) await p.screenshot({ path: `${OUT}/${nome}-2-attacco-${k}.png` });
  if (u.esito) break;
}
await p.waitForTimeout(1500);
await p.screenshot({ path: `${OUT}/${nome}-3-fine.png` });
ok('il bot affonda la portaerei e la missione si chiude con la vittoria', u && u.esito === 1, JSON.stringify(u));
await p.context().close(); await b.close(); srv.close();
console.log(errori ? `${errori} NO` : 'tutto ok');
process.exit(errori ? 1 : 0);
