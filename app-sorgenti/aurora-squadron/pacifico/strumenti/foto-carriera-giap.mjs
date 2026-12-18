// Foto della carriera imperiale di Pacific (rientrata il 18/12, regole 79/117): libretto del pilota (gradi, medaglie, livree) e briefing con un asso di metà
// campagna, con l'aereo giapponese (A6M) e, come confronto, col P-51D. Uso: compilare il gioco, poi  FOTO=/tmp/carr node strumenti/foto-carriera-giap.mjs  (SOLO=verticale|orizzontale|pc).
// Modello: prova-hangar-browser.mjs (sito finto con l'accesso fatto). Playwright: $PLAYWRIGHT.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = req(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const OUT = process.env.FOTO || '/tmp/interfaccia'; fs.mkdirSync(OUT, { recursive: true });

// la carriera di prova (stessa logica del gioco, con un localStorage finto), una per aereo
const mem = new Map();
globalThis.localStorage = { getItem: k => (mem.has(k) ? mem.get(k) : null), setItem: (k, v) => { mem.set(k, String(v)); }, removeItem: k => { mem.delete(k); } };
const C = await import(path.join(PAC, 'src/carriera.js'));
const { VERSIONE_REGOLE } = await import(path.join(PAC, 'src/registro.js'));
const { AEREI_GIOCO } = await import(path.join(PAC, 'src/aerei/index.js'));
const { MISSIONI } = await import(path.join(PAC, 'src/sim/missioni.js'));
C.cambiaProfilo('Prova', 'TORNY');
// la carriera americana ha già 3 missioni a tre stelle: dal lato giapponese (regole 117) non devono contare
const carrieraDi = id => {
  const c = C.leggi(); c.lato = 'usa'; c.altro = { missioni: {} };
  c.missioni = Object.fromEntries(MISSIONI.slice(0, 3).map(m => [m.id, { stelle: [1, 1, 1], volte: 2, riuscite: 2, tempo: 1200, sfide: [0, 0] }]));
  c.aereo = id; c.punti = 9000; c.agg = Date.now(); C.sostituisci(c, true); return mem.get('aurora-pacifico:carriera');
};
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



async function apri(W, H, tocco, aereo, modalita = 'dogfight', hangar = null) {
  carrieraServita = carrieraDi(aereo); const vera = carrieraServita;
  const ctx = await b.newContext({ viewport: { width: W, height: H }, hasTouch: tocco, isMobile: tocco, deviceScaleFactor: 1 });
  await ctx.addInitScript(([v, r, h]) => {
    if (sessionStorage.getItem('pronto')) return;   // solo alla prima apertura: le scelte dell'hangar devono restare
    sessionStorage.setItem('pronto', '1');
    localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', r);
    if (h) localStorage.setItem('aurora-pacifico:hangar', h);
    localStorage.setItem('aurora-pacifico:scuola2', JSON.stringify({ fatte: [], visto: true }));   // niente invito alla scuola
  }, [vera, REG, hangar && JSON.stringify(hangar)]);
  const p = await ctx.newPage();
  p.on('pageerror', e => { console.error('[pageerror]', e.message); errori++; });
  p.on('console', m => { if (m.type() === 'error') console.error('[console.error]', m.text().slice(0, 160)); });
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&q=bassa&modalita=${modalita}${process.env.LINGUA ? `&lingua=${process.env.LINGUA}` : ""}`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 120000 });
  await p.waitForTimeout(1500);
  if (await p.evaluate(() => window.__volo.menu.aperto())) { await p.evaluate(() => window.__volo.menu.chiudi()); await p.waitForTimeout(500); }   // l'invito alla scuola
  return p;
}

const FORMATI = [['verticale-390x844', 390, 844, true], ['orizzontale-844x390', 844, 390, true], ['pc-1280x720', 1280, 720, false]].filter(f => !process.env.SOLO || f[0].startsWith(process.env.SOLO));
const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--autoplay-policy=no-user-gesture-required'] });
let errori = 0;
const foto = (p, nome, n) => p.screenshot({ path: `${OUT}/${nome}-${n}.png` });
for (const [nome, W, H, tocco] of FORMATI) {
  console.log('---', nome);
  let p = await apri(W, H, tocco, 'a6m');
  // il libretto: ogni scheda (profilo, medaglie...) con i gradi e le medaglie imperiali
  await p.evaluate(() => window.__volo.menu.apri('pilota', { scheda: 'profilo' })); await p.waitForTimeout(900);
  const schede = await p.evaluate(() => [...document.querySelectorAll('#foglio [role=tab][data-scheda]')].map(x => x.dataset.scheda));
  console.log('schede del libretto:', JSON.stringify(schede));
  await p.evaluate(() => window.__volo.menu.apri('pilota', { scheda: 'libretto' })); await p.waitForTimeout(700);
  const stelle = async () => +((await p.evaluate(() => document.getElementById('foglio').innerText)).match(/STARS\s*(\d+)/) || [0, -1])[1];
  const sg = await stelle(); console.log('stelle del libretto con l\'A6M:', sg, sg === 0 ? 'ok' : 'NO: le stelle americane contano nella carriera giapponese'); if (sg !== 0) errori++;
  for (const s of schede.length ? schede : ['profilo']) {
    await p.evaluate(x => window.__volo.menu.apri('pilota', { scheda: x }), s); await p.waitForTimeout(700);
    await foto(p, nome, 'giap-libretto-' + s);
    const t = await p.evaluate(() => document.getElementById('foglio').innerText);
    const us = t.match(/US Navy|U\.S\. Navy|AIR MEDAL|NAVY CROSS|MEDAL OF HONOR|BLUE ANGELS|PURPLE HEART|AMERICAN/gi);
    if (us) { console.error('NO: parole americane nel libretto, scheda', s, [...new Set(us)].join(', ')); errori++; }
  }
  // l'hangar (livree) e i carichi: gli sblocchi dicono i gradi e le medaglie imperiali
  await p.evaluate(() => window.__volo.menu.apri('hangar', { scheda: 'a6m' })); await p.waitForTimeout(900);
  await foto(p, nome, 'giap-hangar');
  await p.evaluate(() => window.__volo.menu.apri('carico', { famiglia: 'aria', scheda: 'armi' })); await p.waitForTimeout(900);
  await foto(p, nome, 'giap-carico');
  const ct = await p.evaluate(() => document.getElementById('foglio').innerText);
  console.log('carico:', JSON.stringify((ct.match(/Reach[^\n]*|Earn[^\n]*/g) || []).slice(0, 4)));
  // un asso di metà campagna: il briefing deve dire il colore e nominare un asso americano
  await p.evaluate(() => window.__volo.menu.apri('missione', { id: 'op4m7' })); await p.waitForTimeout(900);
  await foto(p, nome, 'giap-asso-op4m7');
  const bt = await p.evaluate(() => document.getElementById('foglio').innerText);
  console.log('briefing op4m7:', JSON.stringify(bt.replace(/\s+/g, ' ').slice(0, 260)));
  if (!process.env.LINGUA && (!/ACE HARLAN/.test(bt) || /TAKEDA/.test(bt))) { console.error('NO: asso americano non nel briefing'); errori++; }
  await p.context().close();
  // confronto: lo stesso libretto e lo stesso briefing col P-51D
  p = await apri(W, H, tocco, 'p51');
  await p.evaluate(() => window.__volo.menu.apri('pilota', { scheda: 'profilo' })); await p.waitForTimeout(900);
  await foto(p, nome, 'usa-libretto-profilo');
  await p.evaluate(() => window.__volo.menu.apri('pilota', { scheda: 'libretto' })); await p.waitForTimeout(700);
  const su = await p.evaluate(() => (document.getElementById('foglio').innerText.match(/STARS\s*(\d+)/) || [0, -1])[1]);
  console.log('stelle del libretto con il P-51D:', su, +su === 9 ? 'ok' : 'NO'); if (+su !== 9) errori++;
  await p.evaluate(() => window.__volo.menu.apri('missione', { id: 'op4m7' })); await p.waitForTimeout(900);
  await foto(p, nome, 'usa-asso-op4m7');
  await p.context().close();
}
await b.close(); srv.close();
console.log(errori ? `${errori} errori` : 'foto fatte in ' + OUT);
process.exit(errori ? 1 : 0);
