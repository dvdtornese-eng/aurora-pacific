// Prova nel browser della scuola di volo (C, W11): `node strumenti/prova-scuola-browser.mjs [nome W H tocco]`
// Prima si compila: `npx vite build --config app-sorgenti/aurora-squadron/pacifico/vite.config.js`. Sito finto come in
// prova-nuovo-pilota-browser.mjs. Controlla: il pulsante nel menu, il foglio, ogni lezione parte e l'istruttore parla alla radio
// (testo giusto per il dispositivo, mai una scritta sullo schermo), la carriera e il localStorage non cambiano, nessun POST.
// NEW PILOT: dopo il trailer il foglio si offre da solo. Foto in $FOTO (o /tmp/scuola/<nome>). Playwright: $PLAYWRIGHT.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = req(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const [nome = 'pc', W = '1280', H = '720', tocco = ''] = process.argv.slice(2);

const mem = new Map();
globalThis.localStorage = { getItem: k => (mem.has(k) ? mem.get(k) : null), setItem: (k, v) => { mem.set(k, String(v)); }, removeItem: k => { mem.delete(k); } };
const C = await import(path.join(PAC, 'src/carriera.js'));
C.cambiaProfilo('Davide Real', 'TORNY');
const c = C.leggi(); c.punti = 9000; c.voli = 12; c.vittorie = 40; c.aereo = 'p38'; c.agg = Date.now(); C.sostituisci(c, true);
const VERA = mem.get('aurora-pacifico:carriera');
const { VERSIONE_REGOLE } = await import(path.join(PAC, 'src/registro.js'));
const REG = JSON.stringify({ v: VERSIONE_REGOLE, seme: 1, modalita: 'dogfight', righe: [[0, 0, 0, 10]], aereo: 'p51' });

const mime = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.webp': 'image/webp', '.png': 'image/png', '.glb': 'model/gltf-binary', '.woff2': 'font/woff2', '.mp3': 'audio/mpeg', '.ogg': 'audio/ogg', '.webmanifest': 'application/manifest+json' };
const posts = [];
const srv = http.createServer((q, r) => {
  const u = new URL(q.url, 'http://x'); let p = u.pathname;
  const json = o => { r.setHeader('content-type', 'application/json'); r.end(JSON.stringify(o)); };
  if (p === '/api/sessione.php') return json({ autenticato: true, csrf: 'tok', utente: 'davide' });
  if (p === '/api/gestione.php') {
    const az = u.searchParams.get('azione');
    if (az === 'giochi.salvataggio') return json({ dati: JSON.parse(VERA), giro: 3, aggiornato: '2026-12-15' });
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
const out = path.join(process.env.FOTO || '/tmp/scuola', nome); fs.mkdirSync(out, { recursive: true });

const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--autoplay-policy=no-user-gesture-required'] });
const ctx = await b.newContext({ viewport: { width: +W, height: +H }, hasTouch: !!tocco, isMobile: !!tocco, deviceScaleFactor: 1 });
await ctx.addInitScript(([vera, reg]) => {
  if (!localStorage.getItem('aurora-pacifico:carriera')) {
    localStorage.setItem('aurora-pacifico:carriera', vera); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', reg);
  }
}, [VERA, REG]);
const p = await ctx.newPage();
const errs = [];
p.on('pageerror', e => { errs.push(e.message); console.error('[pageerror]', e.message); });
const attendi = (f, arg, ms = 90000) => p.waitForFunction(f, arg, { timeout: ms });
const foto = n => p.screenshot({ path: `${out}/${n}.png` });
const dump = () => p.evaluate(() => JSON.stringify(Object.keys(localStorage).filter(k => !k.startsWith('aurora-pacifico:scuola')).sort().map(k => [k, localStorage.getItem(k)])));

await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0`);
await attendi(() => window.__volo && !document.getElementById('vai').disabled);
await attendi(() => window.__volo.carriera().voli === 12);
await p.waitForTimeout(2500);
const disco0 = await dump(); const post0 = posts.length;
ok('menu: pulsante FLIGHT SCHOOL', await p.evaluate(() => /FLIGHT SCHOOL/i.test(document.getElementById('b-scuola')?.textContent || '')));
await foto('1-menu');
await p.click('#b-scuola'); await p.waitForTimeout(1200);
ok('foglio EARN YOUR WINGS: un solo pulsante START', await p.evaluate(() => !!document.getElementById('scuola-via') && !document.querySelector('#scuola-foglio .scuola-lez')));
await foto('2-foglio');

// la sessione unica: parte, e per ogni passo scelto: titolo, radio, segni 3D (pixel rossi) e il verde quando si fa
const radioTesto = () => p.evaluate(() => (document.getElementById('radio')?.innerText || '').replace(/\s+/g, ' ').trim());
// conta i pixel «rossi» e «verdi» dei segni nella foto (frecce e anelli 3D, titolo, tasti)
async function pixel(buf) {
  return p.evaluate(async b64 => {
    const img = new Image(); img.src = 'data:image/png;base64,' + b64; await img.decode();
    const c = document.createElement('canvas'); c.width = img.width; c.height = img.height;
    const x = c.getContext('2d', { willReadFrequently: true }); x.drawImage(img, 0, 0);
    const d = x.getImageData(0, 0, c.width, c.height).data; let r = 0, v = 0;
    for (let i = 0; i < d.length; i += 4) {
      if (d[i] > 210 && d[i + 1] < 90 && d[i + 2] < 85) r++;
      else if (d[i + 1] > 170 && d[i] < 90 && d[i + 2] < 120) v++;
    }
    return { r, v };
  }, buf.toString('base64'));
}
await p.evaluate(() => window.__volo.vaiScuola(1));
await attendi(() => window.__volo.modo() === 'volo' && window.__volo.partita()?.scuola, null, 30000);
ok('sessione: parte (un solo volo)', await p.evaluate(() => window.__volo.partita().scuola.id === 1));
await attendi(() => !document.getElementById('scuola-segno').hidden, null, 40000);
ok('il titolo del passo 1 è a schermo', (await p.textContent('#scuola-segno .ss-titolo')) === 'TURN LEFT');
const passi = await p.evaluate(() => window.__volo.partita().scuola.lez.passi.length);
const PASSI = (process.env.PASSI || '0,1,2,3,4,5,6,7,8,9,10,13,14,16,17,18,19,20,21,22').split(',').map(Number);
for (const k of PASSI) {
  await p.evaluate(k => {
    const s = window.__volo.partita(), S = s.scuola;
    S.p = k; S.a = 0; S.b = 0; S.da = s.passo; S.lez.passi[k].entra?.(s, S); S.lez.passi[k].fatto = () => false;   // (solo per fotografare: il passo resta fermo)
    if (k === 17) { s.pos[0] = -1930; s.pos[1] = 500; s.pos[2] = 900; s.dir[0] = 0; s.dir[1] = -0.1; s.dir[2] = -1; s.q = [1, 0, 0, 0]; s.qv = [1, 0, 0, 0]; }   // sopra Spit Island, verso i bersagli
    else if (k >= 18) { s.pos[0] = -2300; s.pos[2] = 700; }   // vicino alla pista, per vederla
  }, k);
  await attendi(([k]) => document.querySelector('#scuola-segno .ss-titolo').textContent === window.__volo.partita().scuola.lez.passi[k].titolo, [k], 60000);
  await p.waitForTimeout(900);
  const titolo = await p.textContent('#scuola-segno .ss-titolo');
  const t = await radioTesto();
  const n = String(k + 1).padStart(2, '0');
  const buf = await p.screenshot({ path: `${out}/4-passo-${n}.png` });
  const px = await pixel(buf);
  ok(`passo ${k + 1} «${titolo}»: segni a schermo (rosso ${px.r} px)`, px.r + px.v > 120, `radio: ${t.slice(0, 60)}`);
  ok(`passo ${k + 1}: testo della radio senza segnaposto`, !/[{}]/.test(t));
  // (18/12, collaudo: «su iPhone di lato i cartelli della scuola coprono l'aereo e la chat»): col telefono girato il cartello è una targhetta in alto
  // al centro (sotto il 22% dell'altezza: l'aereo sta più in basso) e non tocca la chat della radio né i pulsanti dell'HUD
  if (+H <= 500 && +W > +H) {
    const g = await p.evaluate(() => {
      const r = id => { const e = document.querySelector(id); if (!e || e.hidden) return null; const q = e.getBoundingClientRect(); return q.width ? [q.left, q.top, q.right, q.bottom] : null; };
      const sg = r('#scuola-segno'), tocca = (a, b) => a && b && a[0] < b[2] && b[0] < a[2] && a[1] < b[3] && b[1] < a[3];
      return { sg, alto: innerHeight, copre: ['#radio', '#visuale', '#musica', '#pausa', '#h-tempo', '#armi', '#carico'].filter(id => tocca(sg, r(id))) };
    });
    ok(`passo ${k + 1}: il cartello sta in alto (sotto il 22% dell'altezza) e non copre chat né pulsanti`, !!g.sg && g.sg[3] <= g.alto * 0.22 && !g.copre.length, `cartello ${JSON.stringify(g.sg)} copre ${g.copre.join(',') || '-'}`);
  }
}
// il verde: il passo della velocità, con l'aereo già veloce
await p.evaluate(() => { const s = window.__volo.partita(), S = s.scuola; S.p = 4; S.a = 0; S.b = 0; s.vel = s.P.velTurbo * 0.8; });
await attendi(() => document.querySelector('#scuola-segno .ss-titolo').textContent === 'SPEED UP', null, 60000);
await p.evaluate(() => { const s = window.__volo.partita(); s.vel = s.P.velTurbo * 0.87; });   // quasi: il passo non finisce, ma il segno non è ancora verde
await p.waitForTimeout(600);
await p.waitForTimeout(300);
const rossoPrima = (await pixel(await p.screenshot())).r;
await p.evaluate(() => { const L = window.__volo.partita().scuola.lez.passi[4]; L.fatto = () => false; L.segni = () => [{ t: 'su', ok: true }, { t: 'tasto', k: 'boost', ok: true }]; });   // il segno dice «fatto»: deve diventare verde (la regola degli ok sta in prova-scuola.mjs)
await p.waitForTimeout(2500);
const bufV = await p.screenshot({ path: `${out}/5-verde.png` }); const pv = await pixel(bufV);
ok('il segno diventa verde quando si fa la cosa (velocità alta)', pv.v > 120, `verde ${pv.v} px, rosso prima ${rossoPrima} px`);
ok('la sessione non tocca la carriera né il dispositivo', (await dump()) === disco0);
ok('nessun POST all\'account', posts.length === post0, `POST ${posts.length - post0}`);
ok('nessun errore di pagina', errs.length === 0, errs.join(' / ').slice(0, 200));
await b.close(); srv.close();
if (errori) { console.error(`\n${errori} controlli falliti`); process.exit(1); }
console.log('\ntutto ok');
