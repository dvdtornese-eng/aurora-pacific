// Foto del lato giapponese di Pacific (rientrato il 18/12, regole 116): operazioni e briefing con l'aereo giapponese (A6M) e, come confronto,
// col P-51D; la radio imperiale in volo. Uso: compilare il gioco, poi  FOTO=/tmp/lato node strumenti/foto-lato-giap.mjs  (SOLO=390 per un formato).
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
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&q=bassa&modalita=${modalita}`);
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
  // il lato giapponese: operazioni, due briefing con obiettivi propri, il finale della portaerei, poi il volo con la radio imperiale
  let p = await apri(W, H, tocco, 'a6m');
  await p.evaluate(() => window.__volo.menu.apri('campagna')); await p.waitForTimeout(900);
  await foto(p, nome, 'giap-1-campagna');
  for (const [id, n] of [['op6m2', 'giap-2-henderson'], ['op5m5', 'giap-3-betty'], ['op7final', 'giap-4-portaerei']]) {
    await p.evaluate(i => window.__volo.menu.apri('missione', { id: i }), id); await p.waitForTimeout(900);
    await foto(p, nome, n);
  }
  await p.evaluate(() => window.__volo.menu.chiudi()); await p.waitForTimeout(300);
  await p.evaluate(() => window.__volo.vaiMissione('op5m5'));
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 120000 });
  await p.waitForTimeout(1500);
  if (!tocco) { for (let i = 0; i < 3; i++) { await p.waitForTimeout(600); if (!(await p.$('#clicca:not([hidden])'))) break; await p.mouse.click(W / 2, H / 2); } }
  await p.waitForTimeout(9000);
  await foto(p, nome, 'giap-5-volo-radio');
  const radio = await p.evaluate(() => [...document.querySelectorAll('#radio p')].map(x => x.textContent.trim()).slice(-4));
  console.log('radio:', JSON.stringify(radio));
  const scorta = await p.evaluate(() => window.__volo.partita().stormo.filter(q => q.scorta && q.vivo).length);
  console.log('Betty da scortare in volo:', scorta, scorta === 6 ? 'ok' : 'NO'); if (scorta !== 6) errori++;
  if (/Fortress|Zero|Midway|Red (Two|Three|Leader)/.test(radio.join(' '))) { console.error('NO: la radio dice parole americane', radio); errori++; }
  await p.context().close();
  // confronto: lo stesso briefing con il P-51D (nome, testo e obiettivi originali)
  p = await apri(W, H, tocco, 'p51');
  await p.evaluate(() => window.__volo.menu.apri('missione', { id: 'op6m2' })); await p.waitForTimeout(900);
  await foto(p, nome, 'usa-1-henderson');
  await p.context().close();
}
await b.close(); srv.close();
console.log(errori ? `${errori} errori` : 'foto fatte in ' + OUT);
