// Prova nel browser del lancio e del soccorso (16/12): il pilota si lancia sul mare, si fotografano il pilota vero sotto la calotta
// e il Catalina che arriva, ammara e lo raccoglie. Foto in $FOTO (di base /tmp/soccorso).
//   npx vite build --config app-sorgenti/aurora-squadron/pacifico/vite.config.js      (prima si compila il gioco)
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-soccorso-browser.mjs
// Modello: prova-affondamento-browser.mjs (sito finto con l'accesso fatto). Il lancio passa dal tasto J. Playwright: $PLAYWRIGHT.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = req(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const OUT = process.env.FOTO || '/tmp/soccorso'; fs.mkdirSync(OUT, { recursive: true });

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


const FORM = [['pc-960x540', 960, 540, false]];
const p = await apri(960, 540, false, 'convoy');
console.log('--- soccorso');
// in volo sopra il mare aperto: si accende il fuoco (senza il quale non ci si lancia) e si preme J
await p.evaluate(t => { window.__terra = t; }, process.env.LUOGO === 'terra');
await p.evaluate(() => { const s = window.__volo.partita(); if (window.__terra) { s.pos[0] = -4400; s.pos[2] = -200; s.pos[1] = 420; } else { s.pos[0] = -3000; s.pos[2] = 3000; s.pos[1] = 420; } s.dir[0] = 0; s.dir[1] = 0; s.dir[2] = -1; s.vel = 90; s.fuoco = 1; s.invulnerabileFino = 1e9; });
await p.keyboard.press('j');
const stato = () => p.evaluate(() => { const s = window.__volo.partita(), c = window.__scena.catalina.stato(), g = window.__scena.paracadute.gruppo; return { salto: !!s.salto, aperto: s.salto && s.salto.aperto, fine: s.salto && s.salto.fine, mare: s.salto && s.salto.mare, cat: c, p: [g.position.x, g.position.y, g.position.z], cv: window.__scena.catalina.gruppo.position.toArray() }; });
const cam = (dx, dy, dz, ax = 0, ay = 0, az = 0, fov = 50, su = 'p') => p.evaluate(([dx, dy, dz, ax, ay, az, fov, su]) => { const q = window.__scena.paracadute.gruppo.position, c = window.__scena.catalina.gruppo.position, o = su === 'c' ? c : q; window.__scena.cinepresa({ pos: [o.x + dx, o.y + dy, o.z + dz], mira: [o.x + ax, o.y + ay, o.z + az], fov }); }, [dx, dy, dz, ax, ay, az, fov, su]);
const foto = async n => { await p.waitForTimeout(400); await p.screenshot({ path: `${OUT}/${n}.png` }); console.log('foto', n, JSON.stringify(await stato())); };
// 1) calotta aperta: il pilota da vicino
await p.waitForFunction(() => { const z = window.__volo.partita().salto; return z && z.aperto && window.__volo.partita().passo - z.aperto > 90; }, null, { timeout: 280000 });
// la camera del gioco gira intorno al pilota (la cinepresa libera spegnerebbe il paracadute: scena.js, `!cine.attiva`)
await foto('1-camera-del-gioco');
await p.evaluate(() => { window.__scena.provaSalto.dist = 4.2; }); await foto('1b-pilota-da-vicino');
await p.evaluate(() => { window.__scena.provaSalto.dist = 9; }); await foto('1c-pilota-9-metri'); await p.evaluate(() => { window.__scena.provaSalto.dist = 0; });
if (process.env.LUOGO === 'terra') {
  // jeep e soldati: foto dalla cinepresa libera intorno alla jeep, a tempi dall'apertura (passi)
  for (const [sec, nome, dx, dy, dz] of [[5, 't1-jeep-arriva', 25, 5, -40], [10.5, 't2-jeep-quasi-ferma', 22, 4, -26], [13.8, 't3-soldati-scendono', 16, 3, -14], [16, 't4-soldati-col-pilota', 12, 3, 10]]) {
    await p.waitForFunction(m => { const s = window.__volo.partita(); return !s.salto || s.passo - s.salto.aperto >= m * 60; }, sec, { timeout: 280000 });
    await p.evaluate(([dx, dy, dz]) => { const j = window.__scena.soccorsoT.jeep.position, q = window.__scena.paracadute.gruppo.position, f = window.__scena.soccorsoT.fonte(); const o = sec_o(f, j); window.__scena.cinepresa({ pos: [o.x + dx, o.y + dy, o.z + dz], mira: [o.x, o.y + 1, o.z], fov: 55 }); function sec_o(f, j) { return j; } }, [dx, dy, dz]);
    await foto(nome);
  }
  await b.close(); srv.close(); console.log(errori ? 'ERRORI ' + errori : 'ok'); process.exit(0);
}
// 2) il Catalina in arrivo, in ammaraggio, fermo accanto al pilota
for (const [t, nome, dx, dy, dz, ax, ay, az] of [[6, '2-arrivo', 40, 14, -60, 0, 8, 0], [11.8, '3-ammaraggio', 55, 8, 30, 0, 2, 0], [19.2, '4-accanto-al-pilota', 22, 6, 24, 0, 2, 0]]) {
  await p.waitForFunction(m => window.__scena.catalina.stato().t >= m, t, { timeout: 280000 });
  await cam(dx, dy, dz, ax, ay, az, 50, 'c'); await foto(nome);
}
await b.close(); srv.close();
console.log(errori ? 'ERRORI ' + errori : 'ok');
