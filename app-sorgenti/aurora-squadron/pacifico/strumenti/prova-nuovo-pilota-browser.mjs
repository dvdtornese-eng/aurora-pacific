// Prova nel browser del «NEW PILOT» (N1, 15/12): `node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-nuovo-pilota-browser.mjs [nome W H tocco]`
// Prima si compila il gioco: `npx vite build --config app-sorgenti/aurora-squadron/pacifico/vite.config.js`. Si serve la
// cartella compilata con un sito finto (accesso fatto, carriera nell'account) e si fa tutto il percorso: foglio del pilota →
// NEW PILOT → il trailer riparte → menu con carriera vuota e blocchi veri → NEW PILOT AGAIN → BACK TO MY RECORD.
// Controlla che la carriera vera e il localStorage restino identici e che all'account non parta nemmeno un POST.
// Con VOLO=1 fa anche un volo di prova (conta solo nella carriera di prova). Foto in $FOTO (o /tmp/nuovo-pilota/<nome>).
// Playwright: PLAYWRIGHT=/percorso/playwright/index.js (di base quello del cloud). Vedi anche prova-nuovo-pilota.mjs (senza browser).
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = req(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const [nome = 'pc', W = '1280', H = '720', tocco = ''] = process.argv.slice(2);

// ---- una carriera vera «ricca» (stessa logica del codice del gioco, con un localStorage finto) ----
const mem = new Map();
globalThis.localStorage = { getItem: k => (mem.has(k) ? mem.get(k) : null), setItem: (k, v) => { mem.set(k, String(v)); }, removeItem: k => { mem.delete(k); } };
const C = await import(path.join(PAC, 'src/carriera.js'));
C.cambiaProfilo('Davide Real', 'TORNY');
const c = C.leggi();
c.punti = 9000; c.voli = 12; c.vittorie = 40; c.migliore = 7; c.secondi = 3000; c.aereo = 'p38';
c.missioni.scramble = { stelle: [1, 1, 1], volte: 3, riuscite: 3, tempo: 3000 };
c.missioni.bombers = { stelle: [1, 1, 0], volte: 2, riuscite: 1, tempo: 4000 };
c.agg = Date.now();
C.sostituisci(c, true);
const VERA = mem.get('aurora-pacifico:carriera');
const { VERSIONE_REGOLE } = await import(path.join(PAC, 'src/registro.js'));   // la versione delle regole di adesso (B1: 27)
const REG = JSON.stringify({ v: VERSIONE_REGOLE, seme: 1, modalita: 'dogfight', righe: [[0, 0, 0, 10]], aereo: 'p51' });

// ---- il server: il gioco costruito + un sito finto (accesso fatto, salvataggio in account) ----
const mime = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.webp': 'image/webp', '.png': 'image/png', '.glb': 'model/gltf-binary', '.woff2': 'font/woff2', '.mp3': 'audio/mpeg', '.ogg': 'audio/ogg', '.webmanifest': 'application/manifest+json' };
const posts = []; let gets = 0;
const srv = http.createServer((q, r) => {
  const u = new URL(q.url, 'http://x'); let p = u.pathname;
  const json = o => { r.setHeader('content-type', 'application/json'); r.end(JSON.stringify(o)); };
  if (p === '/api/sessione.php') return json({ autenticato: true, csrf: 'tok', utente: 'davide' });
  if (p === '/api/gestione.php') {
    const az = u.searchParams.get('azione');
    if (az === 'giochi.salvataggio') { gets++; return json({ dati: JSON.parse(VERA), giro: 3, aggiornato: '2026-12-15' }); }
    if (az === 'giochi.salva') { let b = ''; q.on('data', d => b += d); q.on('end', () => { posts.push(b); json({ salvato: true, giro: 4 }); }); return; }
    r.statusCode = 404; return r.end();
  }
  if (!p.startsWith('/apps/aurora-squadron/pacifico/')) { r.statusCode = 404; return r.end(); }
  p = p.slice('/apps/aurora-squadron/pacifico/'.length) || 'index.html'; const f = path.join(RAD, p);
  if (!f.startsWith(RAD) || !fs.existsSync(f) || fs.statSync(f).isDirectory()) { r.statusCode = 404; return r.end(); }
  r.setHeader('content-type', mime[path.extname(f)] || 'application/octet-stream'); fs.createReadStream(f).pipe(r);
}).listen(0);
const port = srv.address().port;

let errori = 0;
const ok = (cosa, si, d) => { console.log(`${si ? 'ok  ' : 'NO  '} ${cosa}${d ? '  ' + d : ''}`); if (!si) errori++; };
const out = path.join(process.env.FOTO || '/tmp/nuovo-pilota', nome); fs.mkdirSync(out, { recursive: true });

const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--autoplay-policy=no-user-gesture-required'] });
const ctx = await b.newContext({ viewport: { width: +W, height: +H }, hasTouch: !!tocco, isMobile: !!tocco, deviceScaleFactor: 1 });
await ctx.addInitScript(([vera, reg]) => {
  if (!localStorage.getItem('aurora-pacifico:carriera')) {
    localStorage.setItem('aurora-pacifico:carriera', vera);
    localStorage.setItem('aurora-pacifico:conto', 'davide');
    localStorage.setItem('aurora-pacifico:ultimo', reg);
  }
}, [VERA, REG]);
const p = await ctx.newPage();
const errs = [];
p.on('pageerror', e => { errs.push(e.message); console.error('[pageerror]', e.message); });
p.on('console', m => { if (m.type() === 'error') console.error('[console.error]', m.text().slice(0, 160)); });
const fotografa = async n => p.screenshot({ path: `${out}/${n}.png` });
const dump = () => p.evaluate(() => JSON.stringify(Object.keys(localStorage).sort().map(k => [k, localStorage.getItem(k)])));
const attendi = (f, arg, ms = 90000) => p.waitForFunction(f, arg, { timeout: ms });

await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0`);
await attendi(() => window.__volo && !document.getElementById('vai').disabled);
// l'account allinea: aspetto la lettura e che il menu riposi
await attendi(() => window.__volo.carriera().voli === 12);
await p.waitForTimeout(2500);
ok('avvio: carriera vera caricata (12 voli, P-38 scelto)', await p.evaluate(() => window.__volo.carriera().aereo === 'p38'));
ok('avvio: l\'account è stato letto', gets >= 1, `letture ${gets}`);
const postIniziali = posts.length;
const disco0 = await dump();
const vera0 = await p.evaluate(() => JSON.stringify(window.__volo.carriera()));
await fotografa('1-menu-vero');

// ---- il foglio del pilota col pulsante ----
await p.click('#pilota');
await attendi(() => document.querySelector('#pilota-foglio [data-np=nuovo]'), null, 15000);
ok('il pulsante NEW PILOT c\'è nel foglio del pilota', true);
await p.waitForTimeout(500);
await fotografa('2-foglio-pilota');
const testoPulsante = await p.textContent('#pilota-foglio [data-np=nuovo]');
ok('pulsante «NEW PILOT»', testoPulsante.trim() === 'NEW PILOT', testoPulsante);

// ---- premo: parte il primo avvio ----
async function nuovoPilota(giro) {
  await p.click('#pilota-foglio [data-np=nuovo]');
  await attendi(() => window.__volo.inProva(), null, 15000);
  ok(`giro ${giro}: in prova`, true);
  ok(`giro ${giro}: carriera di prova vuota`, await p.evaluate(() => { const c = window.__volo.carriera(); return c.punti === 0 && c.voli === 0 && c.vittorie === 0 && c.aereo === 'p51'; }));
  // il trailer riparte
  await attendi(() => document.body.classList.contains('apertura'), null, 60000);
  ok(`giro ${giro}: il trailer riparte`, true);
  await p.waitForTimeout(800);
  if (giro === 1) await fotografa('3-trailer');
  // lo salto
  await p.keyboard.press('Escape');   // il SKIP col mouse è coperto dalla scena anche nel WATCH INTRO di sempre: si salta con Esc
  await attendi(() => !document.body.classList.contains('apertura') && !document.body.classList.contains('ap-trailer'), null, 30000);
  await p.waitForTimeout(2500);
  ok(`giro ${giro}: dopo il trailer c'è il menu`, await p.evaluate(() => window.__volo.modo() === 'menu' && !document.getElementById('vai').disabled));
}
await nuovoPilota(1);
await fotografa('4-menu-prova');
const plate = await p.evaluate(() => [document.getElementById('p-grado').textContent, document.getElementById('p-sotto').textContent]);
ok('menu in prova: scheda «TEST PILOT»', /TEST PILOT/.test(plate[0]), plate.join(' | '));
ok('menu in prova: aereo P-51D, blocchi veri', await p.evaluate(() => { const c = window.__volo.carriera(); return c.aereo === 'p51'; }));
ok('durante la prova: dispositivo identico', (await dump()) === disco0);
ok('durante la prova: nessun POST all\'account', posts.length === postIniziali, `POST ${posts.length - postIniziali}`);

// la mappa della campagna coi blocchi veri
// al pilota nuovo il menu offre la scuola di volo (NOT NOW): se il foglio è aperto lo si chiude prima di toccare altro
const chiudiOfferta = async () => { if (await p.$('#foglio[data-pagina=scuola]:not([hidden]) #scuola-dopo')) { await p.click('#scuola-dopo'); await p.waitForTimeout(800); } };
await chiudiOfferta();
await p.click('#b-campagna');
await p.waitForTimeout(2500);
await fotografa('5-campagna-prova');
const bloccati = await p.evaluate(() => ({ chiusi: document.querySelectorAll('.sa-aereo.chiuso, .chiuso').length, testo: (document.getElementById('garage') || document.body).innerText.slice(0, 300) }));
console.log('   campagna:', JSON.stringify(bloccati).slice(0, 260));
await p.keyboard.press('Escape'); await p.waitForTimeout(1200);
await p.evaluate(() => { const g = document.getElementById('garage'); if (g && !g.hidden && window.__volo.menu.chiudiTutto) window.__volo.menu.chiudiTutto(); });
await p.waitForTimeout(500);

// ---- di nuovo: ricomincia da zero ----
await chiudiOfferta();
await p.click('#pilota');
await attendi(() => document.querySelector('#pilota-foglio [data-np=nuovo]'), null, 15000);
await fotografa('6-foglio-in-prova');
ok('in prova il foglio dice NEW PILOT AGAIN', /AGAIN/.test(await p.textContent('#pilota-foglio [data-np=nuovo]')));
await nuovoPilota(2);

// ---- un volo nel pilota di prova (solo con VOLO=1): conta nella prova, non nella carriera vera ----
if (process.env.VOLO) {
  await chiudiOfferta();   // il foglio «scuola di volo» riappare per ogni pilota nuovo e coprirebbe il pulsante
  await p.click('#vai');
  await attendi(() => window.__volo.modo() === 'volo', null, 90000);
  ok('volo in prova: parte', true);
  await p.waitForTimeout(4000);
  await p.evaluate(() => { window.__volo.partita().passo = 60 * 40; });   // basta per il minimo dei 20 secondi (solo per la prova)
  await p.keyboard.press('Escape');
  await attendi(() => window.__volo.modo() === 'pausa', null, 20000);
  await p.waitForTimeout(500);
  await fotografa('8-pausa-in-prova');
  await p.click('#al-menu');
  await attendi(() => { const b = document.getElementById('lascia-si'); return b && b.offsetParent !== null; }, null, 15000);
  await p.click('#lascia-si');
  await attendi(() => window.__volo.modo() === 'menu', null, 30000);
  await p.waitForTimeout(1500);
  ok('volo in prova: conta nella carriera di prova (1 volo)', await p.evaluate(() => window.__volo.carriera().voli === 1), await p.evaluate(() => JSON.stringify({ voli: window.__volo.carriera().voli, punti: window.__volo.carriera().punti })));
  ok('volo in prova: REPLAY LAST FLIGHT del volo di prova c\'è', await p.evaluate(() => !!window.__volo.salvato()));
  ok('volo in prova: dispositivo identico', (await dump()) === disco0);
  ok('volo in prova: nessun POST all\'account', posts.length === postIniziali, `POST ${posts.length - postIniziali}`);
  await fotografa('9-menu-dopo-volo-prova');
}

// ---- torno al mio ----
await chiudiOfferta();
await p.click('#pilota');
await attendi(() => document.querySelector('#pilota-foglio [data-np=torna]'), null, 15000);
await p.click('#pilota-foglio [data-np=torna]');
await attendi(() => !window.__volo.inProva(), null, 15000);
await p.waitForTimeout(1500);
await fotografa('7-di-nuovo-mio');
ok('BACK TO MY RECORD: carriera vera identica', (await p.evaluate(() => JSON.stringify(window.__volo.carriera()))) === vera0);
ok('BACK TO MY RECORD: P-38 di nuovo scelto', await p.evaluate(() => window.__volo.carriera().aereo === 'p38'));
ok('alla fine: dispositivo identico (impronta localStorage)', (await dump()) === disco0);
ok('alla fine: nessun POST all\'account in tutto il percorso', posts.length === postIniziali, `POST ${posts.length - postIniziali}`);
ok('nessun errore di pagina', errs.length === 0, errs.join(' / ').slice(0, 200));
// dopo la prova il REPLAY (ultimo volo vero) è ancora lì
ok('REPLAY LAST FLIGHT del pilota vero ancora presente', await p.evaluate(() => !!window.__volo.salvato()));

await b.close(); srv.close();
if (errori) { console.error(`\n${errori} controlli falliti`); process.exit(1); }
console.log('\ntutto ok');
