// Prova nel browser della PORTAEREI NEMICA colpita e affondata (16/12): incendi sul ponte, aerei che scivolano, prua o poppa secondo il punto colpito.
//   PUNTO=1 (prua) o -1 (poppa); foto in $FOTO. Modello: prova-affondamento-browser.mjs.
// (copia di) Prova nel browser dell'affondamento (16/12): si affonda una nave a forza e si fotografano i secondi dopo.
//   node strumenti/prova-affondamento-browser.mjs   (foto in $FOTO, di base /tmp/affonda)
// Prova nel browser di un attacco vero (D1, regole 31): si sgancia una bomba su un trasporto del convoglio, foto nei tre formati.
//   npx vite build --config app-sorgenti/aurora-squadron/pacifico/vite.config.js      (prima si compila il gioco)
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-attacco-browser.mjs      (foto in $FOTO, di base /tmp/affonda)
// Modello: prova-atterraggio-browser.mjs (sito finto con l'accesso fatto). Il pulsante, il tasto T e la radio passano dal
// percorso vero (clic e tastiera); foto in $FOTO (di base /tmp/affonda). Playwright: $PLAYWRIGHT.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = req(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const [MIS = 'convoy'] = process.argv.slice(2);
const MISS = 'carriergroup', TIPO = 0, PUNTO = +(process.env.PUNTO ?? 1);   // la portaerei nemica; PUNTO: 1 colpita a prua, -1 a poppa   // trasporto nel convoglio, cacciatorpediniere nel gruppo di portaerei
const OUT = process.env.FOTO || '/tmp/affonda'; fs.mkdirSync(OUT, { recursive: true });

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
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&test=1&q=bassa&modalita=dogfight&debug`);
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


const FORM = process.env.FORMATI === 'pc' ? [['pc-1280x720', 1280, 720, false]] : process.env.FORMATI === 'tel' ? [['tel-844x390', 844, 390, true]] : [['pc-1280x720', 1280, 720, false], ['tel-844x390', 844, 390, true]];
for (const [nome, W, H, tocco] of FORM) {
  console.log(`--- ${nome} punto ${PUNTO}`);
  const p = await apri(W, H, tocco, MISS);
  const N = `s.navi.find(n => n.squadra === 0 && n.tipo === 0)`;
  // la foto: una cinepresa libera (scena.cinepresa, serve ?debug) di fianco alla portaerei, a `dist` m e `alt` m, puntata a `lungo` m dal centro verso la prua
  const guarda = (dist, alt, lungo = 0) => p.evaluate(([dist, alt, lungo]) => {
    const s = window.__volo.partita(), n = s.navi.find(n => n.squadra === 0 && n.tipo === 0);
    const px = -n.fz, pz = n.fx; s.invulnerabileFino = 1e9;
    window.__scena.cinepresa({ pos: [n.x + px * dist + n.fx * lungo * 0.4, alt, n.z + pz * dist + n.fz * lungo * 0.4], mira: [n.x + n.fx * lungo, 12, n.z + n.fz * lungo], su: [0, 1, 0], fov: 50, scossa: 0 });
  }, [dist, alt, lungo]);
  await guarda(330, 70);
  await p.waitForTimeout(600);
  await p.screenshot({ path: `${OUT}/${nome}-0-intera.png` });
  // danni a gradini: la nave perde salute, i colpi sono arrivati a prua o a poppa
  for (const dm of [0.3, 0.55, 0.85]) {
    await p.evaluate(([dm, punto]) => {
      const s = window.__volo.partita(), n = s.navi.find(n => n.squadra === 0 && n.tipo === 0);
      const tot = n.saluteMax + n.scudoMax; n.scudo = 0; n.salute = Math.max(1, n.saluteMax - tot * dm + 0); n.danni = Math.round(dm * 14); n.colpiPeso = 100; n.colpiLungo = 100 * 0.7 * punto;
    }, [dm, PUNTO]);
    await p.waitForTimeout(dm > 0.5 ? 7000 : 4500);
    if (process.env.FPS) console.log(`  d${Math.round(dm * 100)} fps`, Math.round(await p.evaluate(() => new Promise(r => { let n = 0; const t = performance.now(); const f = () => { n++; performance.now() - t < 3000 ? requestAnimationFrame(f) : r(n / 3); }; f(); }))));
    await guarda(300, 70, PUNTO * 40); await p.waitForTimeout(150);
    await p.screenshot({ path: `${OUT}/${nome}-d${Math.round(dm * 100)}.png` });
    await guarda(160, 45, PUNTO * 50); await p.waitForTimeout(150);
    await p.screenshot({ path: `${OUT}/${nome}-d${Math.round(dm * 100)}-vicino.png` });
  }
  await p.evaluate(() => { const s = window.__volo.partita(), n = s.navi.find(n => n.squadra === 0 && n.tipo === 0); n.vivo = 0; n.salute = 0; n.affondataAl = s.passo; });
  for (const sec of [4, 10, 20, 40, 70]) {
    const manca = await p.evaluate(sec => { const s = window.__volo.partita(); return sec * 60 - (s.passo - s.navi.find(n => n.squadra === 0 && n.tipo === 0).affondataAl); }, sec);
    if (manca > 0) await p.waitForFunction(m => { const s = window.__volo.partita(); return s.passo - s.navi.find(n => n.squadra === 0 && n.tipo === 0).affondataAl >= m; }, sec * 60, { timeout: 180000 });
    await guarda(330, 80); await p.waitForTimeout(150);
    await p.screenshot({ path: `${OUT}/${nome}-a${String(sec).padStart(2, '0')}s.png` });
    // aerei veri che cadono: istanze dei modelli nel gruppo «caduti» (nemici3d.js, cadPool)
    const cad = await p.evaluate(() => { let c = 0; window.__scena.scena.traverse(o => { if (o.isInstancedMesh && o.userData.caduti) c += o.count; }); return c; });
    console.log(`  a${sec}s aerei veri in caduta: ${cad}`);
  }
  const fps = await p.evaluate(() => new Promise(r => { let n = 0; const t = performance.now(); const f = () => { n++; performance.now() - t < 1500 ? requestAnimationFrame(f) : r(n / 1.5); }; f(); }));
  console.log('  fps', Math.round(fps), 'errori', errori);
  await p.context().close();
}
await b.close(); srv.close();
if (errori) process.exit(1);
