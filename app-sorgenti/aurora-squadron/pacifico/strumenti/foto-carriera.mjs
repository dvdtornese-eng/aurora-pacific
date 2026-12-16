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
  c.medaglie = { campagna: '2026-12-10', air: '2026-12-12', cuore: '2026-12-14' }; C.sostituisci(c, true); }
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



async function apri(W, H, tocco, modalita = 'dogfight', hangar = null) {
  carrieraServita = carrieraDi('p51'); const vera = carrieraServita;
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
  await p.evaluate(() => localStorage.setItem('aurora-pacifico:vista-giocatore', '1'));
  await p.reload(); await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 120000 }); await p.waitForTimeout(1500);
  if (await p.evaluate(() => window.__volo.menu.aperto())) { await p.evaluate(() => window.__volo.menu.chiudi()); await p.waitForTimeout(500); }
  await p.evaluate(() => window.__volo.menu.apri('pilota')); await p.waitForTimeout(900);
  await foto(p, nome, '1-libretto');
  await p.evaluate(() => { const s = document.querySelector('[data-scheda="medaglie"]'); const b = [...document.querySelectorAll('#pilota-foglio ~ * [data-t], .linguette button, [role=tab]')].find(x => /MEDALS/.test(x.textContent)); if (b) b.click(); });
  await p.waitForTimeout(700);
  await foto(p, nome, '2-medaglie');
  await p.evaluate(() => { const b = [...document.querySelectorAll('.linguette button, [role=tab]')].find(x => /DIARY/.test(x.textContent)); if (b) b.click(); });
  await p.waitForTimeout(600);
  await foto(p, nome, '2b-diario');
  await p.evaluate(() => window.__volo.menu.chiudi()); await p.waitForTimeout(300);
  await p.evaluate(() => window.__volo.menu.apri('missione', { id: 'convoy' })); await p.waitForTimeout(900);
  await p.evaluate(() => { const f = document.getElementById('missione-foglio'); f.scrollTop = f.scrollHeight; document.querySelector('#missione-foglio .sfide')?.scrollIntoView(); });
  await foto(p, nome, '3-briefing-sfide');
  await p.evaluate(() => window.__volo.menu.chiudi()); await p.waitForTimeout(300);
  await p.evaluate(() => window.__volo.menu.apri('carico', { famiglia: 'attacco', scheda: 'armi' })); await p.waitForTimeout(700);
  await foto(p, nome, '4-carico-blocchi');
  await p.evaluate(() => { const b = [...document.querySelectorAll('.linguette button, [role=tab]')].find(x => /LIVERY/.test(x.textContent)); if (b) b.click(); }); await p.waitForTimeout(500);
  await foto(p, nome, '5-livree');
  await p.click('.c-voce[data-id="mare"]').catch(() => {}); await p.waitForTimeout(400);
  await p.evaluate(() => window.__volo.menu.chiudi()); await p.waitForTimeout(300);
  await p.evaluate(() => window.__volo.menu.apriGarage({ tipo: 'menu' })); await p.waitForTimeout(3000);
  await foto(p, nome, '6-hangar-livrea');
  await p.evaluate(() => window.__volo.menu.chiudiTutto?.()); await p.waitForTimeout(300);
  await p.evaluate(() => window.__volo.vaiMissione('convoy'));
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 120000 });
  await p.waitForTimeout(1500);
  // il volo finisce da solo (la partita ha tutto fatto): epilogo, poi il debriefing vero con il rapporto della carriera
  await p.evaluate(() => { const s = window.__volo.partita(); Object.assign(s, { esito: 1, finitoAl: s.passo, abbattuti: 9, spari: 240, centrati: 120, abbattutoVolte: 0, schianti: 0, naviAffondate: 3, portaereiGiu: 1, appontaggi: 2 }); s.mis.saluteMin = 100; s.mis.fatti = s.mis.fatti.map(() => 1); });
  await p.waitForSelector('#debriefing-foglio .d-testa', { timeout: 30000 });
  await p.waitForTimeout(14000);
  await foto(p, nome, '7-debriefing-a');
  await p.evaluate(() => { const f = document.getElementById('debriefing-foglio'); f.scrollTop = 99999; });
  await p.waitForTimeout(400);
  await foto(p, nome, '7-debriefing-b');
  await p.context().close();
}
await b.close(); srv.close();
console.log(errori ? `${errori} errori` : 'foto fatte in ' + OUT);
