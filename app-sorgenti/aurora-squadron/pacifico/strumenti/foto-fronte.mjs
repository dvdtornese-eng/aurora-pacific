// Foto del fronte del Pacifico (rientrato il 18/12): il bottone nella mappa della campagna, la carta del fronte americana (P-51D) e giapponese (A6M, Hawaii e
// Australia), e il debriefing che dice quale isola è stata presa. Uso: compilare il gioco, poi  FOTO=/tmp/fronte node strumenti/foto-fronte.mjs
// (SOLO=verticale|orizzontale|pc, LINGUA=ja per un'altra lingua).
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
// la carriera di prova: le prime due isole prese (20 missioni a una stella), la terza a metà, un po' di pressione dove si è perso tempo.
// Lo stesso avanzamento sta nei due lati (americano e giapponese), come una carriera giocata da entrambe le parti.
const carrieraDi = (id, persa = false) => {
  const c = C.leggi(); c.lato = 'usa';
  const fatta = { stelle: [1, 1, 0], volte: 1, riuscite: 1, tempo: 120, sfide: [0, 0] };
  const prese = MISSIONI.filter(m => m.capitolo <= 2 || (m.capitolo === 3 && MISSIONI.filter(x => x.capitolo === 3).indexOf(m) < 9));
  c.missioni = Object.fromEntries(prese.map(m => [m.id, { ...fatta }]));
  c.altro = { missioni: Object.fromEntries(prese.slice(0, 14).map(m => [m.id, { ...fatta }])), fronte: { pen: [0, 12, 0, 0, 0, 0, 0, 0, 0, 0] } };
  c.fronte = { pen: [persa ? 45 : 0, 0, 6, 0, 0, 0, 0, 0, 0, 0] };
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



async function apri(W, H, tocco, aereo, modalita = 'dogfight', hangar = null, persa = false) {
  carrieraServita = carrieraDi(aereo, persa); const vera = carrieraServita;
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
  if (LING) base.set(p, new Set(await p.evaluate(() => window.__lingua.mancanti())));
  return p;
}

const FORMATI = [['verticale-390x844', 390, 844, true], ['orizzontale-844x390', 844, 390, true], ['pc-1280x720', 1280, 720, false]].filter(f => !process.env.SOLO || f[0].startsWith(process.env.SOLO));
const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--autoplay-policy=no-user-gesture-required'] });
let errori = 0;
const foto = (p, nome, n) => p.screenshot({ path: `${OUT}/${nome}-${n}.png` });
// con LINGUA=xx: si tocca ogni isola (anche quella persa) e le frasi senza traduzione fanno fallire la prova
const LING = !!process.env.LINGUA;
const base = new WeakMap();
const senzaTraduzione = async (p, dove) => {
  if (!LING) return;
  const n = await p.evaluate(() => document.querySelectorAll('[data-isola]').length);
  for (let k = 1; k <= n; k++) { await p.evaluate(i => document.querySelector(`[data-isola="${i}"]`)?.click(), k); await p.waitForTimeout(250); }
  const m = (await p.evaluate(() => window.__lingua.mancanti())).filter(f => !(base.get(p) || new Set()).has(f));
  if (m.length) { console.error(`NO: ${dove}: ${m.length} frasi senza traduzione`, JSON.stringify(m.slice(0, 8))); errori++; } else console.log(`traduzioni ${dove}: ok`);
};
const testoFoglio = p => p.evaluate(() => document.getElementById('foglio').innerText);
for (const [nome, W, H, tocco] of FORMATI) {
  console.log('---', nome);
  // americano: il bottone nella campagna, la carta del fronte, un'isola scelta
  let p = await apri(W, H, tocco, 'p51');
  await p.evaluate(() => window.__volo.menu.apri('campagna')); await p.waitForTimeout(900);
  await foto(p, nome, 'usa-1-campagna-bottone');
  const bottone = await p.evaluate(() => document.getElementById('c-fronte')?.innerText || '');
  console.log('bottone:', JSON.stringify(bottone)); if (!LING && !/FRONT MAP/.test(bottone)) { console.error('NO: il bottone del fronte non c\'è nella campagna'); errori++; }
  await p.evaluate(() => window.__volo.menu.apri('fronte')); await p.waitForTimeout(900);
  await foto(p, nome, 'usa-2-fronte');
  await p.evaluate(() => document.querySelector('[data-isola="2"]').click()); await p.waitForTimeout(500);
  await foto(p, nome, 'usa-3-isola-presa');
  await senzaTraduzione(p, 'americano');
  const t = await testoFoglio(p);
  if (!LING && (!/2 islands held|ISLANDS HELD/i.test(t + bottone) || !/HELD/.test(t))) { console.error('NO: la carta non mostra le isole tenute'); errori++; }
  await p.context().close();
  // giapponese: la carta ruotata (Hawaii e Australia), con la scelta della via, e il fronte americano che resta suo
  p = await apri(W, H, tocco, 'a6m');
  await p.evaluate(() => window.__volo.menu.apri('fronte')); await p.waitForTimeout(900);
  await foto(p, nome, 'giap-1-fronte-hawaii');
  const th = await testoFoglio(p);
  if (!LING && (!/TOWARD HAWAII/.test(th) || !/WAKE ISLAND|PEARL HARBOR/.test(th))) { console.error('NO: il fronte giapponese non ha le sue stazioni e la scelta della via'); errori++; }
  await p.evaluate(() => document.querySelector('[data-rotta="australia"]').click()); await p.waitForTimeout(700);
  await foto(p, nome, 'giap-2-fronte-australia');
  await senzaTraduzione(p, 'giapponese, Australia');
  const ta = await testoFoglio(p);
  if (!LING && (!/RABAUL|TRUK LAGOON/.test(ta) || /PEARL HARBOR/.test(ta))) { console.error('NO: la via per l\'Australia non cambia le isole'); errori++; }
  await p.context().close();
  // un'isola persa (pressione 45 sulla prima): il comunicato di contrattacco e il bottone per riprenderla
  p = await apri(W, H, tocco, 'p51', 'dogfight', null, true);
  await p.evaluate(() => window.__volo.menu.apri('fronte')); await p.waitForTimeout(900);
  await foto(p, nome, 'usa-5-isola-persa');
  const tp = await testoFoglio(p);
  if (!LING && (!/LOST/.test(tp) || !/Counterattack|pressure/i.test(tp))) { console.error('NO: l\'isola persa non si vede sul fronte'); errori++; }
  await senzaTraduzione(p, 'isola persa');
  await p.context().close();
  // il debriefing: finire una missione della terza isola dice che cosa cambia sul fronte, con il cinegiornale se l'isola cambia mano
  p = await apri(W, H, tocco, 'p51');
  const MI = MISSIONI.filter(m => m.capitolo === 3)[9].id;
  await p.evaluate(id => window.__volo.vaiMissione(id), MI);
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 120000 });
  await p.waitForTimeout(1500);
  await p.evaluate(() => { const s = window.__volo.partita(); Object.assign(s, { esito: 1, finitoAl: s.passo, abbattuti: 9, spari: 240, centrati: 120, abbattutoVolte: 0, schianti: 0 }); s.mis.saluteMin = 100; s.mis.fatti = s.mis.fatti.map(() => 1); });
  await p.waitForSelector('#debriefing-foglio .d-testa', { timeout: 30000 });
  await p.waitForTimeout(9000);
  await p.evaluate(() => document.querySelector('#debriefing-foglio .d-fronte')?.scrollIntoView());
  await p.waitForTimeout(1500);
  await foto(p, nome, 'usa-4-debriefing-fronte');
  const dt = await p.evaluate(() => document.getElementById('debriefing-foglio')?.innerText || '');
  console.log('debriefing:', JSON.stringify((dt.match(/THE FRONT[\s\S]{0,200}/) || [''])[0].replace(/\s+/g, ' ')));
  if (!LING && (!/THE FRONT/.test(dt) || !/is ours|pressure/.test(dt))) { console.error('NO: il debriefing non dice che cosa cambia sul fronte'); errori++; }
  // nel debriefing il resto della pagina ha i suoi testi: qui si guarda solo il pezzo del fronte, che non deve avere parole inglesi
  if (LING) {
    const fr = await p.evaluate(() => [...document.querySelectorAll('#debriefing-foglio .d-fronte, #debriefing-foglio .cine, #debriefing-foglio .d-carriera ~ .d-squadra')].map(e => e.innerText).join(' | '));
    const ing = fr.match(/\b(is ours|The front|pressure|retaken|enemy|reinforcement|NEWSREEL)\b/);
    console.log('fronte nel debriefing:', JSON.stringify(fr.slice(0, 160)));
    if (!fr || ing) { console.error(`NO: debriefing: ${fr ? 'parola inglese «' + ing[0] + '»' : 'nessun pezzo del fronte'}`); errori++; }
  }
  await p.context().close();
}
await b.close(); srv.close();
console.log(errori ? `${errori} errori` : 'foto fatte in ' + OUT);
process.exit(errori ? 1 : 0);
