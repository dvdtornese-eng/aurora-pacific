// (regole 76) la carta del fronte dalla parte giapponese: AEREO=a6m FOTO=/tmp/fronte-giap SOLO=orizzontale; ROTTA=australia per l'altra via.
// Foto dell'interfaccia di Pacific (16/12): menu, hangar, loadout, mappa della campagna, briefing, debriefing, fine missione,
// nei tre formati. Uso: compilare il gioco, poi  FOTO=/tmp/prima node strumenti/foto-interfaccia.mjs  (SOLO=390 per un formato).
// Modello: prova-hangar-browser.mjs (sito finto con l'accesso fatto). Playwright: $PLAYWRIGHT.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = req(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const MISS = process.env.MISSIONE || 'convoy';
const OUT = process.env.FOTO || '/tmp/carriera'; fs.mkdirSync(OUT, { recursive: true });

// la carriera di prova (stessa logica del gioco, con un localStorage finto), una per aereo
const mem = new Map();
globalThis.localStorage = { getItem: k => (mem.has(k) ? mem.get(k) : null), setItem: (k, v) => { mem.set(k, String(v)); }, removeItem: k => { mem.delete(k); } };
const C = await import(path.join(PAC, 'src/carriera.js'));
const { VERSIONE_REGOLE } = await import(path.join(PAC, 'src/registro.js'));
const { AEREI_GIOCO } = await import(path.join(PAC, 'src/aerei/index.js'));
C.cambiaProfilo('Prova', 'TORNY');
{ const c = C.leggi(); Object.assign(c, { voli: 27, vittorie: 24, navi: 6, portaerei: 0, appontaggi: 3, atterraggi: 9, abbattuto: 2, bombardieri: 4, terra: 9, secondi: 9000, punti: 4200, migliore: 7 });
  c.diario = [{ d: '2026-12-10', k: 'm', m: 'convoy', e: 0, a: 3, t: 0, v: 0, p: 1, g: 2, s: 0, T: 140, i: 25 }, { d: '2026-12-12', k: 'd', m: '', e: 1, a: 8, t: 0, v: 0, p: 0, g: 0, s: 0, T: 300, i: 26 }, { d: '2026-12-14', k: 'o', m: '', e: 0, a: 4, t: 5, v: 2, p: 0, g: 0, s: 0, T: 400, i: 27 }];
  c.squadra = [{ id: 1, n: 'J. DUNN', a: 6, v: 9, s: 0, r: 0 }, { id: 2, n: 'R. HALE', a: 2, v: 5, s: 0, r: 0 }, { id: 3, n: 'W. MORENO', a: 4, v: 4, s: 1, r: 1 }, { id: 4, n: 'T. NOVAK', a: 3, v: 6, s: 2, r: 0 }]; c.reclute = 4;
  const { MISSIONI } = await import(path.join(PAC, 'src/sim/missioni.js'));
  for (const m of MISSIONI.filter(m => m.capitolo <= 2 || (m.capitolo === 3 && ['0','1','2','3'].includes(String(MISSIONI.filter(x => x.capitolo === 3).indexOf(m)))))) c.missioni[m.id] = { stelle: [1, 1, 0], volte: 1, riuscite: 1, tempo: 120, sfide: [0, 0] };
  c.fronte = { pen: [0, 45, 8, 0, 0, 0, 0, 0, 0, 0] };
  c.medaglie = { campagna: '2026-12-10', air: '2026-12-12', cuore: '2026-12-14' }; C.sostituisci(c, true); }
const carrieraDi = id => { const c = C.leggi(); c.aereo = id; if (['a6m', 'jfight'].includes(id)) c.lato = 'giap'; if (process.env.ROTTA) c.rotta = process.env.ROTTA; c.punti = 9000; c.agg = Date.now(); C.sostituisci(c, true); return mem.get('aurora-pacifico:carriera'); };
const REG = JSON.stringify({ v: VERSIONE_REGOLE, seme: 1, modalita: 'dogfight', righe: [[0, 0, 0, 10]], aereo: 'p51' });

const mime = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.webp': 'image/webp', '.png': 'image/png', '.glb': 'model/gltf-binary', '.woff2': 'font/woff2', '.mp3': 'audio/mpeg', '.ogg': 'audio/ogg', '.wasm': 'application/wasm', '.webmanifest': 'application/manifest+json' };
let carrieraServita = carrieraDi(process.env.AEREO || 'p51');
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



async function apri(W, H, tocco, modalita = 'dogfight', hangar = null) {
  carrieraServita = carrieraDi(process.env.AEREO || 'p51'); const vera = carrieraServita;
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
  const p = await apri(W, H, tocco);
  if (!process.env.TUTTO_APERTO) await p.evaluate(() => localStorage.setItem('aurora-pacifico:vista-giocatore', '1'));   // TUTTO_APERTO=1: niente blocchi, per vedere i testi dell'aereo scelto
  await p.reload(); await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 120000 }); await p.waitForTimeout(1500);
  if (await p.evaluate(() => window.__volo.menu.aperto())) { await p.evaluate(() => window.__volo.menu.chiudi()); await p.waitForTimeout(500); }
  await p.evaluate(() => window.__volo.menu.apri('campagna')); await p.waitForTimeout(900);
  await foto(p, nome, '1-campagna');
  await p.evaluate(() => window.__volo.menu.apri('fronte')); await p.waitForTimeout(900);
  await foto(p, nome, '2-fronte');
  await p.evaluate(() => { const f = document.querySelector('#fronte-foglio'); f.querySelector('.fronte-scheda').scrollIntoView(); });
  await p.waitForTimeout(300);
  await foto(p, nome, '3-isola');
  await p.evaluate(() => document.querySelector('[data-isola="2"]').click()); await p.waitForTimeout(500);
  await p.evaluate(() => document.querySelector('#fronte-foglio .fronte-scheda').scrollIntoView());
  await foto(p, nome, '4-isola-persa');
  // (regole 79) il libretto del pilota (gradi imperiali) e il briefing di una missione con i compagni giapponesi
  await p.evaluate(() => window.__volo.menu.apri('pilota')); await p.waitForTimeout(900);
  await foto(p, nome, '5-pilota');
  await p.evaluate(() => { const f = document.querySelector('#pilota-foglio'); f.scrollTop = 600; }); await p.waitForTimeout(300);
  await foto(p, nome, '6-pilota-gradi');
  await p.evaluate(() => window.__volo.menu.apri('pilota', { scheda: 'medaglie' })); await p.waitForTimeout(900);
  await foto(p, nome, '6b-medaglie');
  await p.evaluate(() => window.__volo.menu.apri('missione', { id: 'scramble' })); await p.waitForTimeout(900);
  await foto(p, nome, '7-briefing');
  await p.context().close();
}
await b.close(); srv.close();
console.log(errori ? `${errori} errori` : 'foto fatte in ' + OUT);
