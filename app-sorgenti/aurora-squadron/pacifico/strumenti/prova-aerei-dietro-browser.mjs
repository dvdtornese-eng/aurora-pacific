// Aurora Squadron: Pacific 1942 — prova «aerei visti da dietro» (17/12). Davide: «i nuovi aerei non sono ben posizionati nella schermata
// giocatore che insegue l'aereo… forse le proporzioni». Per ogni aereo del giocatore: partenza del Dogfight, camera da dietro, foto e misura
// di quanto schermo occupa (larghezza e posizione del riquadro del modello) rispetto al P-51D, che è il riferimento.
// Passa se la larghezza sullo schermo è entro ±15 % da quella del P-51D e il centro del riquadro non sale né scende più di 0,2 (NDC).
//   npm run build && PLAYWRIGHT=/opt/node-tools/node_modules/playwright/index.js node strumenti/prova-aerei-dietro-browser.mjs [larghezza altezza dir-foto]
// Un aereo alla volta (swiftshader nel cloud è lento): ~30 s ciascuno. Non è nella build (serve il browser).
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';

const QUI = path.dirname(fileURLToPath(import.meta.url));
const PAC = path.join(QUI, '..');
const RAD = path.join(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const req = createRequire(import.meta.url);
const { chromium } = req(process.env.PLAYWRIGHT || 'playwright');
const AEREI = process.env.SOLO ? ['p51', ...process.env.SOLO.split(',')] : ['p51', 'f4u', 'p47', 'p38', 'a6m', 'jfight', 'sbd', 'tbf'];
const [W, H] = [+process.argv[2] || 844, +process.argv[3] || 390];
const OUT = process.argv[4] || '/tmp/aerei-dietro';
fs.mkdirSync(OUT, { recursive: true });

// la carriera di prova (localStorage finto per importare carriera.js in Node)
const mem = new Map();
globalThis.localStorage = { getItem: k => mem.has(k) ? mem.get(k) : null, setItem: (k, v) => { mem.set(k, String(v)); }, removeItem: k => { mem.delete(k); } };
const C = await import(path.join(PAC, 'src/carriera.js'));
const { VERSIONE_REGOLE } = await import(path.join(PAC, 'src/registro.js'));
const REG = JSON.stringify({ v: VERSIONE_REGOLE, seme: 1, modalita: 'dogfight', righe: [[0, 0, 0, 10]], aereo: 'p51' });
const mime = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.webp': 'image/webp', '.png': 'image/png', '.glb': 'model/gltf-binary', '.woff2': 'font/woff2', '.mp3': 'audio/mpeg', '.wasm': 'application/wasm', '.webmanifest': 'application/manifest+json' };
let car = '';
const srv = http.createServer((q, r) => {
  const u = new URL(q.url, 'http://x'); let p = u.pathname;
  const json = o => { r.setHeader('content-type', 'application/json'); r.end(JSON.stringify(o)); };
  if (p === '/api/sessione.php') return json({ autenticato: true, csrf: 'tok', utente: 'davide' });
  if (p === '/api/gestione.php') {
    const az = u.searchParams.get('azione');
    if (az === 'giochi.salvataggio') return json({ dati: JSON.parse(car), giro: 3, aggiornato: 'x' });
    if (az === 'giochi.salva') { q.resume(); return json({ salvato: true, giro: 4 }); }
    r.statusCode = 404; return r.end();
  }
  const B = '/apps/aurora-squadron/pacifico/';
  if (!p.startsWith(B)) { r.statusCode = 404; return r.end(); }
  p = p.slice(B.length) || 'index.html';
  const f = path.join(RAD, p);
  if (!fs.existsSync(f) || fs.statSync(f).isDirectory()) { r.statusCode = 404; return r.end(); }
  r.setHeader('content-type', mime[path.extname(f)] || 'application/octet-stream'); fs.createReadStream(f).pipe(r);
}).listen(0);
const port = srv.address().port;
const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--autoplay-policy=no-user-gesture-required'] });

// riquadro del modello sullo schermo (senza eliche, ombre, carrello): larghezza e centro in coordinate normalizzate (−1…1)
const MISURA = () => {
  const S = window.__scena, g = S.aereo, cam = S.camera;
  g.updateMatrixWorld(true); cam.updateMatrixWorld(true);
  const V = g.position.constructor, v = new V();
  let x0 = 9, x1 = -9, y0 = 9, y1 = -9;
  g.traverse(m => {
    if (!m.isMesh || !m.geometry || !m.geometry.attributes.position) return;
    for (let o = m; o && o !== g.parent; o = o.parent) if (!o.visible) return;
    if (/elica|disco|prop|ombra|shadow|fiamm|alone|scia|pilot|ruot|carrello/.test((m.name || '').toLowerCase())) return;
    const pos = m.geometry.attributes.position;
    for (let i = 0; i < pos.count; i += 3) {
      v.fromBufferAttribute(pos, i).applyMatrix4(m.matrixWorld).project(cam);
      if (v.x < x0) x0 = v.x; if (v.x > x1) x1 = v.x; if (v.y < y0) y0 = v.y; if (v.y > y1) y1 = v.y;
    }
  });
  return { larg: x1 - x0, alto: y1 - y0, cx: (x0 + x1) / 2, cy: (y0 + y1) / 2 };
};

const ris = {};
for (const aereo of AEREI) {
  mem.clear();
  C.cambiaProfilo('Prova', 'TORNY');
  const c = C.leggi(); c.aereo = aereo; c.punti = 9000; c.agg = Date.now(); C.sostituisci(c, true);
  car = mem.get('aurora-pacifico:carriera');
  const ctx = await b.newContext({ viewport: { width: W, height: H }, hasTouch: true, isMobile: true });
  await ctx.addInitScript(([v, r]) => {
    localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', r);
    localStorage.setItem('aurora-pacifico:scuola', JSON.stringify({ fatte: [], visto: true })); localStorage.setItem('aurora-pacifico:scuola2', JSON.stringify({ fatte: [], visto: true }));
  }, [car, REG]);
  const p = await ctx.newPage();
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&test=1&q=bassa&modalita=dogfight&meteo=0&ora=10&debug`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 180000 });
  await p.waitForFunction(() => !document.body.classList.contains('apertura'), null, { timeout: 180000 });
  await p.waitForSelector('#vai', { state: 'visible' }); await p.click('#vai');
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 180000 });
  for (let i = 0; i < 3; i++) { await p.waitForTimeout(800); if (!(await p.$('#clicca:not([hidden])'))) break; await p.touchscreen.tap(W / 2, H / 2); }
  await p.waitForTimeout(3000);
  const sceltoOk = await p.evaluate(() => window.__scena.aereo.name || '');
  ris[aereo] = await p.evaluate(MISURA);
  await p.screenshot({ path: path.join(OUT, `${aereo}.png`) });
  console.log(aereo.padEnd(7), 'larg', ris[aereo].larg.toFixed(2), 'alto', ris[aereo].alto.toFixed(2), 'centro', ris[aereo].cx.toFixed(2), ris[aereo].cy.toFixed(2), sceltoOk);
  await ctx.close();
}
await b.close(); srv.close();

let errori = 0;
const rif = ris.p51;
for (const a of AEREI.slice(1)) {
  const r = ris[a], rapp = r.larg / rif.larg, dy = r.cy - rif.cy;
  const bene = Math.abs(rapp - 1) <= 0.15 && Math.abs(dy) <= 0.2;
  if (!bene) errori++;
  console.log(bene ? 'ok  ' : 'MALE', a.padEnd(7), 'larghezza', (rapp * 100).toFixed(0) + '% del P-51D', 'centro y', (dy >= 0 ? '+' : '') + dy.toFixed(2));
}
console.log(errori ? `\n${errori} aerei fuori misura (foto in ${OUT})` : `\ntutto ok (foto in ${OUT})`);
process.exit(errori ? 1 : 0);
