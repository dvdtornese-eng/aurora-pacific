// Prova nel browser dei comandi delle armi d'attacco (D1, regole 31): tasti 1/2/3, pulsanti a schermo, radio, carico nell'HUD, foto.
//   npx vite build --config app-sorgenti/aurora-squadron/pacifico/vite.config.js      (prima si compila il gioco)
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-comandi-armi.mjs [missione]    (di base convoy; foto nei tre formati in $FOTO)
// Modello: prova-atterraggio-browser.mjs (sito finto con l'accesso fatto). Il pulsante, il tasto T e la radio passano dal
// percorso vero (clic e tastiera); foto in $FOTO (di base /tmp/comandi-armi). Playwright: $PLAYWRIGHT.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = req(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const [MIS = 'convoy'] = process.argv.slice(2);
const OUT = process.env.FOTO || '/tmp/comandi-armi'; fs.mkdirSync(OUT, { recursive: true });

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

for (const [nome, W, H, tocco] of [['verticale-390x844', 390, 844, true], ['orizzontale-844x390', 844, 390, true], ['pc-1280x720', 1280, 720, false]]) {
  console.log(`--- ${nome}`);
  const p = await apri(W, H, tocco, MIS);
  const v0 = await ord(p);
  ok(`${nome}: la missione ${MIS} ha le armi`, !!v0 && v0[0] === 4 && v0[1] === 2 && v0[2] === 8, JSON.stringify(v0));
  const vis = await p.evaluate(() => ['t-bomba', 't-grappolo', 't-razzi', 'carico'].map(i => !document.getElementById(i).hidden));
  ok(`${nome}: pulsanti e carico visibili`, vis.every(Boolean), JSON.stringify(vis));
  // nessuna sovrapposizione con gli altri controlli
  const R = await rett(p);
  const armi = ['t-bomba', 't-grappolo', 't-razzi'], altri = Object.keys(R).filter(k => !armi.includes(k));
  const urti = [];
  for (const a of armi) if (R[a]) for (const k of altri) if (tocca(R[a], R[k])) urti.push(`${a}x${k}`);
  for (const a of armi) if (R[a] && (R[a][0] < 0 || R[a][2] > W || R[a][1] < 0 || R[a][3] > H)) urti.push(`${a} fuori schermo`);
  ok(`${nome}: i pulsanti delle armi non coprono altro`, !urti.length, urti.join(' ') + ' ' + JSON.stringify(Object.fromEntries(armi.map(a => [a, R[a]?.map(Math.round)]))));
  await p.screenshot({ path: `${OUT}/${nome}-armi.png` });
  // sgancio: da tastiera (pc) o toccando i pulsanti
  const premi = async (n, id) => { if (tocco) { if (await p.evaluate(i => document.getElementById(i).disabled, id)) return; await p.tap(`#${id}`); } else await p.keyboard.press('Digit' + n); await p.waitForTimeout(700); };
  await premi(1, 't-bomba');
  let v = await ord(p); ok(`${nome}: 1 / BOMB scende (4→3)`, v && v[0] === 3 && v[1] === 2 && v[2] === 8, JSON.stringify(v));
  await p.waitForTimeout(500);
  let r = await radio(p); ok(`${nome}: la radio dice lo sgancio`, r.some(t => /bomb|away|pickle|down she goes/i.test(t)), JSON.stringify(r));
  await premi(2, 't-grappolo');
  v = await ord(p); ok(`${nome}: 2 / CLUSTER scende (2→1)`, v && v[1] === 1, JSON.stringify(v));
  await premi(3, 't-razzi');
  v = await ord(p); ok(`${nome}: 3 / ROCKETS scende (8→6)`, v && v[2] === 6, JSON.stringify(v));
  r = await radio(p); ok(`${nome}: la radio dice i razzi`, r.some(t => /rocket|salvo/i.test(t)), JSON.stringify(r));
  const num = await p.evaluate(() => ['t-bomba', 't-grappolo', 't-razzi'].map(i => document.getElementById(i).lastElementChild.textContent).join('/') + ' ' + document.getElementById('carico').textContent);
  ok(`${nome}: i numeri su pulsanti e HUD seguono`, /^3\/1\/6 .*B3.*C1.*R6/.test(num), num);
  await p.screenshot({ path: `${OUT}/${nome}-dopo.png` });
  // svuoto il carico (il gioco in prova è lento: si scarica a colpi di tasto) e guardo lo spegnimento e la radio "out of"
  for (let k = 0; k < 14 && (await ord(p)).some(x => x > 0); k++) {
    await p.evaluate(() => { const s = window.__volo.partita(); s.ordPronto = 0; }); await premi(1, 't-bomba'); await premi(2, 't-grappolo'); await premi(3, 't-razzi');
  }
  v = await ord(p); ok(`${nome}: carico a zero`, v && v.every(x => x === 0), JSON.stringify(v));
  const spenti = await p.evaluate(() => ['t-bomba', 't-grappolo', 't-razzi'].map(i => document.getElementById(i).disabled));
  ok(`${nome}: pulsanti spenti a 0`, spenti.every(Boolean), JSON.stringify(spenti));
  await p.waitForTimeout(1500);
  const finali = await p.evaluate(() => document.getElementById('carico').textContent);
  ok(`${nome}: contatori a 0`, /B0.*C0.*R0/.test(finali), finali);
  await p.screenshot({ path: `${OUT}/${nome}-vuoto.png` });
  await p.context().close();
}

// il Dogfight non ha niente di nuovo
{
  const p = await apri(844, 390, true, 'scramble');
  const o = await ord(p);
  const vis = await p.evaluate(() => ['t-bomba', 't-grappolo', 't-razzi', 'carico'].map(i => !document.getElementById(i).hidden));
  ok('missione di caccia: ord nullo e nessun pulsante né carico', o === null && !vis.some(Boolean), JSON.stringify([o, vis]));
  await p.screenshot({ path: `${OUT}/caccia-844x390.png` });
}
await b.close(); srv.close();
console.log(errori ? `${errori} NO` : 'tutto ok');
process.exit(errori ? 1 : 0);
