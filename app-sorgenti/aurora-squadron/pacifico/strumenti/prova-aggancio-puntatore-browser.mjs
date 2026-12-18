// Prova del blocco del puntatore nel browser (18/12, Icaro): CLICK TO FLY non deve mai lasciare il volo fermo.
//   npm run build   (prima)   poi   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-aggancio-puntatore-browser.mjs
// Difetto (collaudo Guardia, CI «webkit mac 1440x900: il volo gira» a 0,0 passi/s): sul computer col mouse il volo aspetta il clic che
// blocca il puntatore; se il browser non ha requestPointerLock (WebKit di Playwright su Linux, [DA VERIFICARE] iPadOS col trackpad) o non
// risponde, il clic non faceva niente e il volo restava fermo per sempre. Cinque casi, schermo 1440x900 col mouse, Chromium:
//   A  senza requestPointerLock: nessun velo, il volo gira da subito, il mouse vola a puntatore libero e lo si dice
//   B  requestPointerLock che non risponde mai (né blocco né errore): velo, un clic, poi si vola lo stesso a puntatore libero
//   C  requestPointerLock che dà solo errori (pointerlockerror): due clic e si vola a puntatore libero
//   D  requestPointerLock vero (come Chrome/Safari sul Mac): nessun cambio, il volo gira col blocco e NON si passa al puntatore libero
//   E  nel caso A i tasti della tastiera comandano comunque, e un cursore fermo in un angolo non tira l'aereo prima di muoversi
// WebKit se installato, altrimenti Chromium: dice quale ha usato (SOLO=A,B per scegliere i casi). Esce con codice 1 se un caso fallisce.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { PAC, REPO, motoriProva } from './comune.mjs';

const RAD = path.join(REPO, 'dist/_privato/apps/aurora-squadron/pacifico');
if (!fs.existsSync(RAD)) { console.error('manca la build: npm run build (o npx vite build) prima'); process.exit(1); }
const mime = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.webp': 'image/webp', '.png': 'image/png', '.glb': 'model/gltf-binary', '.woff2': 'font/woff2', '.mp3': 'audio/mpeg', '.ogg': 'audio/ogg', '.wasm': 'application/wasm', '.webmanifest': 'application/manifest+json' };
// un sito finto: sessione, nessun salvataggio, e i file della build
const srv = http.createServer((q, r) => {
  const u = new URL(q.url, 'http://x'); let p = u.pathname;
  const json = o => { r.setHeader('content-type', 'application/json'); r.end(JSON.stringify(o)); };
  if (p === '/api/sessione.php') return json({ autenticato: true, csrf: 'tok', utente: 'davide' });
  if (p === '/api/gestione.php') { q.resume(); r.statusCode = 404; return r.end(); }
  if (!p.startsWith('/apps/aurora-squadron/pacifico/')) { r.statusCode = 404; return r.end(); }
  p = p.slice('/apps/aurora-squadron/pacifico/'.length) || 'index.html'; const f = path.join(RAD, p);
  if (!f.startsWith(RAD) || !fs.existsSync(f) || fs.statSync(f).isDirectory()) { r.statusCode = 404; return r.end(); }
  r.setHeader('content-type', mime[path.extname(f)] || 'application/octet-stream'); fs.createReadStream(f).pipe(r);
}).listen(0);
const port = srv.address().port;

let errori = 0;
const ok = (c, si, d) => { console.log(`${si ? 'ok  ' : 'NO  '} ${c}${d ? '  ' + d : ''}`); if (!si) errori++; };
const motori = await motoriProva();
const m = motori.find(x => x.nome === 'webkit') || motori[0];
console.log('motore:', m.nome, '(WebKit non visto → [DA VERIFICARE su Safari])');

// come il browser del caso: lo script gira prima della pagina
const CASI = {
  A: () => { delete Element.prototype.requestPointerLock; },
  B: () => { Element.prototype.requestPointerLock = function () { /* silenzio */ }; },
  C: () => { Element.prototype.requestPointerLock = function () { setTimeout(() => document.dispatchEvent(new Event('pointerlockerror')), 30); }; },
  D: () => { /* il browser com'è */ },
};

const SOLO = process.env.SOLO;   // es. SOLO=A,B: solo quei casi
async function caso(nome, setup, prova) {
  if (SOLO && !SOLO.split(',').includes(nome[0])) return;
  console.log(`\n— caso ${nome}`);
  const ctx = await m.browser.newContext({ viewport: { width: 1440, height: 900 }, hasTouch: false, deviceScaleFactor: 1 });
  await ctx.addInitScript(setup);
  const p = await ctx.newPage(); const errs = [];
  p.on('pageerror', e => errs.push(e.message.slice(0, 140)));
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&test=1&q=bassa&modalita=dogfight`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 180000 });
  await p.evaluate(mm => window.__volo.vaiMissione(mm), 'convoy');
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 180000 });
  await p.waitForTimeout(1500);
  const S = {
    p, ctx,
    passiAlSecondo: async (ms = 3000) => { const a = await p.evaluate(() => ({ t: performance.now(), n: window.__volo.partita().passo })); await p.waitForTimeout(ms); const b = await p.evaluate(() => ({ t: performance.now(), n: window.__volo.partita().passo })); return (b.n - a.n) / ((b.t - a.t) / 1000); },
    stato: () => p.evaluate(() => ({ attesa: document.body.classList.contains('attesa'), senza: document.body.classList.contains('senza-blocco'), veloVisibile: !document.getElementById('clicca').hidden, bloccato: !!document.pointerLockElement, msg: document.getElementById('messaggio').hidden ? '' : document.getElementById('messaggio').textContent, mira: window.__volo.comandi.stato.mira.m.x, disp: window.__volo.comandi.stato.dispositivo })),
  };
  try { await prova(S); } finally { await ctx.close(); }
  ok(`caso ${nome}: nessun errore di pagina`, !errs.length, errs.join(' | '));
}
const PASSI_MIN = 3;   // swiftshader è ~1/3 del reale: soglia bassa, conta che non sia 0

await caso('A (senza requestPointerLock)', CASI.A, async S => {
  const s0 = await S.stato();
  ok('A: nessun velo CLICK TO FLY, volo non in attesa', !s0.attesa && !s0.veloVisibile, JSON.stringify(s0));
  const r = await S.passiAlSecondo();
  ok(`A: il volo gira da subito (passi/s > ${PASSI_MIN})`, r > PASSI_MIN, r.toFixed(1));
  await S.p.mouse.move(720, 450); await S.p.mouse.move(300, 450, { steps: 5 }); await S.p.waitForTimeout(600);
  const s1 = await S.stato();
  ok('A: a puntatore libero il cursore a sinistra del centro gira a sinistra (cloche x < 0)', s1.disp === 'mouse' && s1.mira < -0.3, `disp ${s1.disp} x ${s1.mira.toFixed(2)}`);
  ok('A: si dice che il mouse non si blocca', /MOUSE LOCK UNAVAILABLE/.test(s1.msg) && s1.senza, JSON.stringify({ msg: s1.msg, senza: s1.senza }));
  ok('A: il volo continua a girare', (await S.passiAlSecondo(1500)) > PASSI_MIN);
});

await caso('B (blocco che non risponde)', CASI.B, async S => {
  await S.p.waitForTimeout(500);
  const s0 = await S.stato();
  ok('B: prima del clic il velo CLICK TO FLY c\'è (il browser dice di saper bloccare)', s0.attesa && s0.veloVisibile, JSON.stringify(s0));
  ok('B: in attesa il volo è fermo', (await S.passiAlSecondo(1500)) < 1);
  await S.p.mouse.click(720, 450);
  // il velo si ritira da solo, entro qualche secondo, senza altri clic
  await S.p.waitForFunction(() => !document.body.classList.contains('attesa'), null, { timeout: 15000 }).catch(() => {});
  const s1 = await S.stato();
  ok('B: dopo il clic senza risposta non si aspetta più, si vola a puntatore libero', !s1.attesa && s1.senza && !s1.veloVisibile, JSON.stringify(s1));
  ok('B: il volo gira', (await S.passiAlSecondo()) > PASSI_MIN);
  ok('B: si dice che il mouse non si blocca', /MOUSE LOCK UNAVAILABLE/.test(s1.msg), s1.msg);
});

await caso('C (blocco rifiutato con errore)', CASI.C, async S => {
  await S.p.waitForTimeout(500);
  await S.p.mouse.click(720, 450); await S.p.waitForTimeout(900);
  const s1 = await S.stato();
  ok('C: dopo un solo rifiuto si aspetta ancora un clic (Chrome rifiuta anche per un Esc appena premuto)', s1.attesa, JSON.stringify(s1));
  await S.p.mouse.click(720, 450);
  await S.p.waitForFunction(() => !document.body.classList.contains('attesa'), null, { timeout: 15000 }).catch(() => {});
  const s2 = await S.stato();
  ok('C: dopo il secondo rifiuto si vola a puntatore libero', !s2.attesa && s2.senza, JSON.stringify(s2));
  ok('C: il volo gira', (await S.passiAlSecondo()) > PASSI_MIN);
});

await caso('D (blocco vero)', CASI.D, async S => {
  await S.p.waitForTimeout(500);
  let s0 = await S.stato();
  // Chromium senza testa concede il blocco anche senza un gesto; altrove (Safari, Chrome vero) serve il clic sul velo: lo si fa
  if (!s0.bloccato && s0.attesa) { await S.p.mouse.click(720, 450); await S.p.waitForTimeout(2500); s0 = await S.stato(); }
  if (!s0.bloccato) { console.log('     (questo browser di prova non concede il blocco del puntatore: caso D non applicabile [DA VERIFICARE sul Mac])'); return; }
  ok('D: col blocco vero si vola, senza passare al puntatore libero', !s0.attesa && !s0.senza && s0.bloccato && !s0.veloVisibile, JSON.stringify(s0));
  ok('D: il volo gira', (await S.passiAlSecondo()) > PASSI_MIN);
  await S.p.mouse.move(720, 450); await S.p.mouse.move(300, 450, { steps: 5 }); await S.p.waitForTimeout(600);
  const s1 = await S.stato();
  ok('D: nessun messaggio sul blocco non disponibile', !/MOUSE LOCK UNAVAILABLE/.test(s1.msg), s1.msg);
});

await caso('E (tastiera e cursore fermo)', CASI.A, async S => {
  // il cursore sta fermo in un angolo (nessun movimento dopo l'inizio del volo): la cloche resta al centro
  await S.p.waitForTimeout(800);
  const a = await S.stato();
  ok('E: cursore mai mosso, la cloche sta al centro', Math.abs(a.mira) < 0.01, a.mira.toFixed(3));
  const dir0 = await S.p.evaluate(() => window.__volo.partita().dir.slice());
  await S.p.keyboard.down('ArrowLeft'); await S.p.waitForTimeout(2500); await S.p.keyboard.up('ArrowLeft');
  const dir1 = await S.p.evaluate(() => window.__volo.partita().dir.slice());
  ok('E: la tastiera comanda comunque (la rotta cambia)', Math.hypot(dir1[0] - dir0[0], dir1[2] - dir0[2]) > 0.02, `${dir0.map(v => v.toFixed(2))} → ${dir1.map(v => v.toFixed(2))}`);
});

await m.browser.close(); srv.close();
if (errori) { console.error(`\n${errori} controlli falliti`); process.exit(1); }
console.log('\nblocco del puntatore: tutto in regola');
