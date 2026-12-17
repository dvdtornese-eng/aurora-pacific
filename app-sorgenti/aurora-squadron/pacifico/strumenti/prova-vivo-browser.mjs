// Aurora Squadron: Pacific 1942 — prova «il mondo gira» sulla BUILD DI PRODUZIONE (17/12: Davide, «tutto il mondo congelato»). Avvia dist/ (non il
// server di sviluppo) e controlla che a volo iniziato: il tempo di gioco avanzi, l'aereo si muova, non ci siano errori di pagina né errori in console,
// e che continui così dopo colpi, mare, contraerea ed esplosioni (effetti.colpo/flak/esplodi). Un'eccezione nel ciclo di disegno ferma tutto.
//   npm run build && PLAYWRIGHT=/opt/node-tools/node_modules/playwright/index.js node strumenti/prova-vivo-browser.mjs [larghezza altezza]
// Non è nella build (serve il browser); gira nel workflow dei controlli se c'è.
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
const [W, H] = [+process.argv[2] || 844, +process.argv[3] || 390];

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


mem.clear();
C.cambiaProfilo('Prova', 'TORNY');
const c = C.leggi(); c.aereo = 'p51'; c.punti = 9000; c.agg = Date.now(); C.sostituisci(c, true);
car = mem.get('aurora-pacifico:carriera');
const ctx = await b.newContext({ viewport: { width: W, height: H }, hasTouch: true, isMobile: true });
await ctx.addInitScript(([v, r]) => {
  localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', r);
  localStorage.setItem('aurora-pacifico:scuola', JSON.stringify({ fatte: [], visto: true })); localStorage.setItem('aurora-pacifico:scuola2', JSON.stringify({ fatte: [], visto: true }));
}, [car, REG]);
const p = await ctx.newPage();
const guasti = [];
p.on('pageerror', e => guasti.push('pagina: ' + e.message.slice(0, 160)));
p.on('console', m => { if (m.type() === 'error' && !/favicon|Failed to load resource/.test(m.text())) guasti.push('console: ' + m.text().slice(0, 160)); });
await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&test=1&modalita=dogfight&debug`);
await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 180000 });
await p.waitForFunction(() => !document.body.classList.contains('apertura'), null, { timeout: 180000 });
await p.waitForSelector('#vai', { state: 'visible' }); await p.click('#vai');
await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 180000 });
for (let i = 0; i < 3; i++) { await p.waitForTimeout(800); if (!(await p.$('#clicca:not([hidden])'))) break; await p.touchscreen.tap(W / 2, H / 2); }
const STATO = () => ({ t: (document.body.innerText.match(/\d:\d\d\.\d/) || [''])[0], pos: window.__scena.aereo.position.toArray() });
let errori = 0;
const ok = (nome, bene, dett = '') => { if (!bene) errori++; console.log(bene ? 'ok  ' : 'NO  ', nome, dett); };
const EFFETTI = [['colpo su aereo', "e.colpo(g.x+20,g.y,g.z-60,'aereo')"], ['colpo su nave', "e.colpo(g.x+20,g.y,g.z-300,'nave')"], ['colpo sul mare', "e.colpo(g.x+20,0,g.z-300,'mare')"], ['contraerea', "e.flak(g.x+20,g.y,g.z-300,300)"], ['esplosione', "e.esplodi(g.x+20,g.y,g.z-300)"]];
for (const [nome, codice] of [['volo', null], ...EFFETTI]) {
  if (codice) await p.evaluate(`(() => { const g = __scena.aereo.position, e = __scena.effetti; ${codice}; })()`);
  const a = await p.evaluate(STATO); await p.waitForTimeout(3000); const d = await p.evaluate(STATO);
  const muove = Math.hypot(d.pos[0] - a.pos[0], d.pos[2] - a.pos[2]);
  ok(`${nome}: il tempo di gioco avanza e l'aereo si muove`, a.t !== d.t && muove > 20, `${a.t} → ${d.t}, ${muove.toFixed(0)} m`);
}
ok('nessun errore di pagina o di console', guasti.length === 0, guasti.slice(0, 3).join(' | '));
await b.close(); srv.close();
console.log(errori ? `\n${errori} controlli falliti` : '\ntutto ok');
process.exit(errori ? 1 : 0);
