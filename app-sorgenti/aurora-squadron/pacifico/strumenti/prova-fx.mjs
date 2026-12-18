// Aurora Pacific — prova di Effekseer nel gioco (grafica/fx/, 12/12, piano grande W4a).
//
// Serve il gioco compilato (dist/_privato/apps/aurora-squadron/pacifico) con la stessa Content-Security-Policy del
// cancello del sito (server/gate.php più le eccezioni di Pacific in apps/apps.json), come prova-rottami.mjs.
// La simulazione resta ferma (niente blocco del puntatore: il gioco aspetta il clic), la camera ferma
// (window.__scena.cinepresa) e il TEMPO FINTO di Playwright (page.clock): ogni fotogramma vale 1/60 di secondo anche se
// il browser di prova disegna in software, così le foto cadono agli stessi istanti con e senza Effekseer.
//
// Uso (dopo vite build):
//   node strumenti/prova-fx.mjs /tmp/fx/dopo --foto            → strisce con Effekseer
//   node strumenti/prova-fx.mjs /tmp/fx/prima --foto --fx=0    → le stesse senza (solo fiamme.js)
//   node strumenti/prova-fx.mjs /tmp/fx --unisci               → un foglio per famiglia: prima sopra, dopo sotto
//        --titoli=prima,dopo   → le scritte delle due righe (di base «prima (fiamme.js)» e «Effekseer»)
//   node strumenti/prova-fx.mjs /tmp/fx/misure [--q=alta]      → la scena peggiore (attacco alla flotta): tempi e conti
//   node strumenti/prova-fx.mjs /tmp/fx/senza --senza-wasm     → CSP senza 'wasm-unsafe-eval': stato 'no', gioco uguale
import { createRequire } from 'node:module';
import { createServer } from 'node:http';
import { mkdirSync, writeFileSync, readFileSync, existsSync, statSync, readdirSync } from 'node:fs';
import { join, extname, resolve, normalize } from 'node:path';

const args = process.argv.slice(2);
const opz = Object.fromEntries(args.filter(a => a.startsWith('--')).map(a => { const [k, v] = a.slice(2).split('='); return [k, v ?? true]; }));
const [uscita = '/tmp/prova-fx'] = args.filter(a => !a.startsWith('--'));
mkdirSync(uscita, { recursive: true });
const TEMPI = opz.tempi ? String(opz.tempi).split(',').map(Number) : [0.05, 0.15, 0.3, 0.6, 1.2, 2.5];   // secondi dopo lo scoppio (skill effekseer-vfx-web §5); --tempi=0.15,0.6 per meno foto

// ---------------------------------------------------------------- unire le strisce: prima (fiamme.js) sopra, dopo sotto
if (opz.unisci) {
  const sharp = createRequire(import.meta.url)('sharp');
  const famiglie = [...new Set(readdirSync(join(uscita, 'dopo')).filter(f => f.endsWith('.png')).map(f => f.split('@')[0]))];
  for (const fam of famiglie) {
    const righe = ['prima', 'dopo'].map(r => TEMPI.map(t => join(uscita, r, `${fam}@${t}.png`)).filter(existsSync));
    if (righe.some(r => !r.length)) continue;
    const m = await sharp(righe[1][0]).metadata();
    const w = Math.round(m.width / 2), h = Math.round(m.height / 2), etichetta = 26;
    const pezzi = [];
    for (let r = 0; r < 2; r++) for (let c = 0; c < righe[r].length; c++) {
      pezzi.push({ input: await sharp(righe[r][c]).resize(w, h).png().toBuffer(), left: c * w, top: etichetta + r * (h + etichetta) });
      const titoli = typeof opz.titoli === 'string' ? opz.titoli.split(',') : ['prima (fiamme.js)', 'Effekseer'];
      const testo = `${titoli[r]} · ${TEMPI[c]} s`;
      pezzi.push({ input: Buffer.from(`<svg width="${w}" height="${etichetta}"><rect width="100%" height="100%" fill="#111"/><text x="8" y="18" font-family="sans-serif" font-size="15" fill="#eee">${testo}</text></svg>`), left: c * w, top: r * (h + etichetta) });
    }
    await sharp({ create: { width: w * TEMPI.length, height: 2 * (h + etichetta), channels: 3, background: '#111' } }).composite(pezzi).jpeg({ quality: 88 }).toFile(join(uscita, `striscia-${fam}.jpg`));
    console.log('foglio', `striscia-${fam}.jpg`);
  }
  process.exit(0);
}

const Q = opz.q || 'media', FOTO = !!opz.foto, SPENTO = opz.fx === '0';
const RADICE = resolve(import.meta.dirname, '../../../../dist/_privato/apps/aurora-squadron/pacifico');
if (!existsSync(join(RADICE, 'index.html'))) { console.error('manca la compilazione in', RADICE); process.exit(1); }

// ---- la CSP del cancello (server/gate.php) con le eccezioni di Pacific in apps/apps.json ----
const BASE = "default-src 'self'; script-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob:; "
  + "media-src 'self' blob:; font-src 'self' data:; connect-src 'self'; worker-src 'self' blob:; "
  + "object-src 'none'; base-uri 'self'; form-action 'self'; frame-ancestors 'self'";
const manifesto = JSON.parse(readFileSync(resolve(import.meta.dirname, '../../../../apps/apps.json'), 'utf8'));
const pacific = (Array.isArray(manifesto) ? manifesto : manifesto.apps || []).find(a => a.slug === 'aurora-pacifico');
const direttive = Object.fromEntries(BASE.split(';').map(p => p.trim().split(/\s+/)).map(([k, ...v]) => [k, v]));
for (const [k, fonti] of Object.entries((pacific && pacific.csp) || {})) {
  if (opz['senza-wasm'] && k === 'script-src') continue;
  direttive[k] ??= [...direttive['default-src']];
  for (const f of fonti) if (!direttive[k].includes(f)) direttive[k].push(f);
}
const CSP = Object.entries(direttive).map(([k, v]) => [k, ...v].join(' ')).join('; ');
const TIPI = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.wasm': 'application/wasm', '.json': 'application/json',
  '.glb': 'model/gltf-binary', '.mp3': 'audio/mpeg', '.webp': 'image/webp', '.png': 'image/png', '.jpg': 'image/jpeg',
  '.svg': 'image/svg+xml', '.woff2': 'font/woff2', '.webmanifest': 'application/manifest+json' };
const server = createServer((req, res) => {
  let p = decodeURIComponent(new URL(req.url, 'http://x').pathname);
  if (p.endsWith('/')) p += 'index.html';
  const f = normalize(join(RADICE, p));
  if (!f.startsWith(RADICE) || !existsSync(f) || statSync(f).isDirectory()) { res.writeHead(404); res.end(); return; }
  res.writeHead(200, { 'Content-Type': TIPI[extname(f)] || 'application/octet-stream', 'Content-Security-Policy': CSP, 'Content-Length': statSync(f).size });
  res.end(readFileSync(f));
});
await new Promise(r => server.listen(0, '127.0.0.1', r));
const base = `http://127.0.0.1:${server.address().port}`;

function trovaPlaywright() {
  const req = createRequire(import.meta.url);
  for (const p of [process.env.PLAYWRIGHT, 'playwright', 'playwright-core', '/opt/node-tools/node_modules/playwright/index.js'].filter(Boolean)) { try { return req(p); } catch { /* prossimo */ } }
  throw new Error('playwright non trovato');
}
const { chromium } = trovaPlaywright();
const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const DPR = FOTO ? +(opz.dpr || 2) : 1;   // --w=390 --h=844 --dpr=1: altre misure (telefono in piedi, desktop), foto più rapide
const page = await browser.newPage({ viewport: { width: +(opz.w || 844), height: +(opz.h || 390) }, deviceScaleFactor: DPR });
const errori = [], avvisi = [], scaricati = {};
page.on('pageerror', e => errori.push(e.message));
page.on('crash', () => console.log('LA PAGINA È CADUTA'));
page.on('console', m => { if (m.type() === 'error' || m.type() === 'warning') avvisi.push(m.text().slice(0, 300)); });
page.on('response', r => {
  const nome = r.url().split('/').pop();
  if (/effekseer|\.efk$|^(fuoco|fumo|lampo|bagliore|scintilla|anello)-/.test(nome)) scaricati[nome] = +(r.headers()['content-length'] || 0);
});
await page.addInitScript(() => {
  window.AudioContext = window.webkitAudioContext = undefined;
  // niente blocco del puntatore: il gioco resta su «clicca per volare», la simulazione ferma, la scena si disegna
  delete Element.prototype.requestPointerLock;
  // la proposta della scuola di volo (NEW PILOT / primo avvio) copre il pulsante: la si dà per già vista
  try { localStorage.setItem('aurora-pacifico:scuola2', JSON.stringify({ fatte: [], visto: true })); } catch { /* pazienza */ }
  // quanti programmi compila la scheda (dopo l'avvio non ne deve compilare nessuno: sarebbe uno scatto a metà volo)
  window.__compilati = 0;
  // le chiamate di disegno vere, di chiunque (three ed Effekseer), e i fotogrammi: per le chiamate per fotogramma
  window.__draw = 0; window.__fotogrammi = 0;
  const raf = window.requestAnimationFrame.bind(window);
  (function conta() { window.__fotogrammi++; raf(conta); })();
  for (const C of [window.WebGLRenderingContext, window.WebGL2RenderingContext]) {
    if (!C) continue;
    for (const m of ['drawArrays', 'drawElements', 'drawArraysInstanced', 'drawElementsInstanced', 'drawRangeElements']) {
      const o = C.prototype[m];
      if (o) C.prototype[m] = function (...x) { window.__draw++; return o.apply(this, x); };
    }
  }
  for (const C of [window.WebGLRenderingContext, window.WebGL2RenderingContext]) {
    if (!C) continue;
    const o = C.prototype.compileShader;
    C.prototype.compileShader = function (s) {
      window.__compilati++;
      // dopo l'avvio si tiene anche chi l'ha chiesto (le prime righe della pila), per capire di chi è lo scatto
      if (window.__traccia) {
        // il nome del programma (three scrive SHADER_TYPE e SHADER_NAME in testa) e le sue varianti dicono quale materiale è
        const src = this.getShaderSource(s) || '';
        const tipo = (src.match(/#define SHADER_TYPE (\S+)/) || [])[1] || '?', nome = (src.match(/#define SHADER_NAME (.*)/) || [])[1] || '';
        const varianti = [...src.matchAll(/#define (USE_[A-Z_]+|INSTANCED?_[A-Z_]+|FOG_[A-Z]+)/g)].map(m => m[1]).slice(0, 8).join(',');
        (window.__pile = window.__pile || []).push(`${tipo}${nome ? ' «' + nome.trim() + '»' : ''} [${varianti}]`);
      }
      return o.call(this, s);
    };
  }
});
// il tempo finto: scorre da solo finché non lo si ferma (pauseAt). Non nelle misure: lì servono i tempi veri di
// Effekseer, e con l'orologio finto performance.now sta fermo dentro un fotogramma (escono 0 µs)
if (!opz.misure) await page.clock.install();
await page.goto(`${base}/?debug&modalita=dogfight&q=${Q}&meteo=sereno&ora=11&scenario=1&dpr=${DPR}&intro=0${SPENTO ? '&fx=0' : ''}`);
await page.waitForFunction(() => window.__volo && window.__scena && !document.getElementById('vai').disabled, null, { timeout: 240000 });
await page.click('#vai');
await page.waitForTimeout(1500);
const fx = () => page.evaluate(() => window.__scena.fx.info());
await page.waitForFunction(() => ['pronto', 'no', 'spento'].includes(window.__scena.fx.info().stato), null, { timeout: 60000 }).catch(() => {});
const righe = [];
const i0 = await fx();
righe.push(`q=${Q}${SPENTO ? ' ?fx=0' : ''} CSP: ${opz['senza-wasm'] ? "SENZA 'wasm-unsafe-eval'" : "con 'wasm-unsafe-eval'"}; modo ${await page.evaluate(() => window.__volo.modo())}`);
righe.push(`Effekseer: ${i0.stato}${i0.motivo ? ` (${i0.motivo})` : ''}, avvio ${i0.avvioMs} ms, effetti ${i0.effetti.join(', ')}, distanza massima ${i0.lontano} m`);
righe.push(`scaricati: ${Object.entries(scaricati).map(([n, b]) => `${n} ${(b / 1024).toFixed(1)} KB`).join(', ') || 'niente'}`);
await page.evaluate(() => { window.__volo.risparmia(0); for (const id of ['hud', 'strumenti', 'debug', 'radio', 'messaggio', 'avviso', 'stick', 'pulsanti', 'attesa', 'clicca']) { const e = document.getElementById(id); if (e) e.style.visibility = 'hidden'; } });

// ---- il tempo: fermo, poi avanti a passi di fotogramma ----
// (con la scheda lenta il tempo può superare il punto scelto prima che arrivi pauseAt: si riprova un po' più avanti)
let adesso = 0;
for (let k = 1; !opz.misure; k++) {
  adesso = (await page.evaluate(() => Date.now())) + 1000 * k;
  try { await page.clock.pauseAt(adesso); break; } catch (err) { if (k >= 5) throw err; }
}
const avanti = async ms => { if (opz.misure) await page.waitForTimeout(ms); else await page.clock.runFor(ms); adesso += ms; };
const ferma = (pos, mira, fov = 42) => page.evaluate(({ pos, mira, fov }) => window.__scena.cinepresa({ pos, mira, fov }), { pos, mira, fov });
const foto = async nome => { if (FOTO) await page.screenshot({ path: join(uscita, nome + '.png') }); };
const svuota = () => page.evaluate(() => { window.__scena.effetti.svuota(); window.__scena.fx.svuota(); window.__scena.fx.semi(1); });
// una striscia: lo scoppio, poi le foto agli istanti di TEMPI
async function striscia(nome, inquadra, scoppia) {
  await inquadra();
  await svuota();
  await avanti(600);   // la camera si posa e il fumo di prima se ne va
  await svuota();
  await page.evaluate(scoppia);
  let fatto = 0;
  for (const t of TEMPI) { await avanti(Math.round((t - fatto) * 1000)); fatto = t; await foto(`${nome}@${t}`); }
  const i = await fx();
  righe.push(`${nome}: Effekseer suonati ${i.suonati}, vivi ${i.vivi}, rifiutati ${i.rifiutati}`);
}

// i posti: un edificio vero della base (terra)
const posti = await page.evaluate(() => (window.__scena.edifici() || []).filter(e => e.r >= 6 && e.r <= 16 && e.h >= 6).slice(0, 4).map(e => ({ x: e.x, y: e.y, z: e.z, r: e.r, h: e.h })));
const e = posti[0] || { x: -3300, y: 3, z: 600, r: 9, h: 8 };
righe.push(`edificio per le prove: ${JSON.stringify(e)}`);
await page.evaluate(({ p, e }) => { window.__scena.__p = p; window.__scena.__e = e; }, { p: [e.x, e.y + 150, e.z], e });   // il punto delle prove (in cielo sopra l'edificio)
const compilatiPrima = await page.evaluate(() => { window.__traccia = true; return window.__compilati; });

if (!opz.misure) {
  const SOLO = opz.solo ? String(opz.solo).split(',') : null;
  const vuoi = n => !SOLO || SOLO.includes(n);
  // 1. un caccia che salta in cielo, a 120 m (dietro: mare e orizzonte)
  if (vuoi('scoppio')) await striscia('scoppio', () => ferma([e.x + 85, e.y + 160, e.z + 85], [e.x, e.y + 150, e.z]),
    () => { const s = window.__scena; s.effetti.esplodi(...s.__p, 1, false); });
  // 2. a terra, vicino agli edifici, a 90 m
  if (vuoi('terra')) await striscia('terra', () => ferma([e.x + 70, e.y + 25, e.z + 60], [e.x + 10, e.y + 4, e.z - 10], 50),
    () => { const s = window.__scena; s.effetti.esplodi(s.__p[0] + 10, s.__p[1] - 146, s.__p[2] - 10, 1, true); });
  // 3. un colpo su un aereo, a 35 m
  if (vuoi('colpo')) await striscia('colpo', () => ferma([e.x + 25, e.y + 152, e.z + 25], [e.x, e.y + 150, e.z]),
    () => { const s = window.__scena; s.effetti.colpo(...s.__p, 'aereo'); });
  // 4. flak a 150 m, in alto
  if (vuoi('flak')) await striscia('flak', () => ferma([e.x + 106, e.y + 600, e.z + 106], [e.x, e.y + 610, e.z]),
    () => { const s = window.__scena; s.effetti.flak(s.__p[0], s.__p[1] + 460, s.__p[2]); });
  // 6. solo Effekseer (niente fiamme.js), per vedere la sua parte da sola: scoppio a 120 m, flak a 150 m, colpo a 35 m
  if (vuoi('efk-scoppio')) await striscia('efk-scoppio', () => ferma([e.x + 85, e.y + 160, e.z + 85], [e.x, e.y + 150, e.z]),
    () => { const s = window.__scena; s.fx.suona('scoppio', ...s.__p, { d: 120 }); });
  if (vuoi('efk-flak')) await striscia('efk-flak', () => ferma([e.x + 106, e.y + 600, e.z + 106], [e.x, e.y + 610, e.z]),
    () => { const s = window.__scena; s.fx.suona('flak', s.__p[0], s.__p[1] + 460, s.__p[2], { d: 150 }); });
  if (vuoi('efk-colpo')) await striscia('efk-colpo', () => ferma([e.x + 25, e.y + 152, e.z + 25], [e.x, e.y + 150, e.z]),
    () => { const s = window.__scena; s.fx.suona('colpo', ...s.__p, { d: 35 }); });
  // diagnosi: lo stato di Effekseer fotogramma per fotogramma dopo un suona
  if (opz.diag) {
    await ferma([e.x + 85, e.y + 160, e.z + 85], [e.x, e.y + 150, e.z]);
    await avanti(300);
    // per ogni effetto: quante istanze di Effekseer occupa al massimo (il numero da scrivere in catalogo.js)
    for (const nome of ['scoppio', 'colpo', 'flak']) {
      await svuota(); await avanti(100);
      await page.evaluate(n => { const s = window.__scena; s.fx.suona(n, ...s.__p, { d: 120 }); }, nome);
      let max = 0;
      for (let k = 0; k < 40; k++) { await avanti(50); max = Math.max(max, (await fx()).istanze); }
      righe.push(`diag ${nome}: istanze al massimo ${max}`);
    }
  }
  // 7. (17/12) l'acqua: un aereo che cade in mare (tuffo), un .50 che colpisce il mare da 250 m (mare), un colpo su una nave
  //    (da 60 m, in cielo: conta il lampo con le strisce, non lo scafo)
  const mare = () => page.evaluate(() => { const s = window.__scena, p = window.__volo.partita(); s.__m = [p.pos[0], 0, p.pos[2]]; });
  if (vuoi('tuffo')) { await mare(); await striscia('tuffo', () => page.evaluate(() => { const [x, , z] = window.__scena.__m; window.__scena.cinepresa({ pos: [x + 70, 22, z + 110], mira: [x, 14, z], fov: 42 }); }),
    () => { const s = window.__scena, [x, , z] = s.__m; s.effetti.tuffo(x, z, 1.3, 0, -1); }); }
  if (vuoi('mare')) { await mare(); await striscia('mare', () => page.evaluate(() => { const [x, , z] = window.__scena.__m; window.__scena.cinepresa({ pos: [x, 45, z + 250], mira: [x, 6, z], fov: 42 }); }),
    () => { const s = window.__scena, [x, , z] = s.__m; for (let k = 0; k < 9; k++) s.effetti.colpo(x + (k - 4) * 3, 0, z - k * 2, 'mare'); }); }
  if (vuoi('nave')) await striscia('nave', () => ferma([e.x + 50, e.y + 154, e.z + 40], [e.x, e.y + 150, e.z]),
    () => { const s = window.__scena; for (let k = 0; k < 4; k++) s.effetti.colpo(s.__p[0] + k * 4 - 6, s.__p[1] + (k % 2) * 3, s.__p[2], 'nave'); });
  // 8. (17/12) i traccianti del giocatore visti dalla camera del volo, col lampo alle bocche fisso e il soffio di fumo: colpi finti nella
  //    simulazione ferma, in fila davanti al muso (fine decide da quanto sono partiti)
  if (vuoi('sparo')) {
    await page.evaluate(() => window.__scena.cinepresa(null));
    await svuota(); await avanti(600);
    await page.evaluate(() => {
      const s = window.__volo.partita(), q = window.__scena.aereo.quaternion;
      const f = [2 * (q.x * q.z + q.w * q.y) * -1, 2 * (q.y * q.z - q.w * q.x) * -1, (1 - 2 * (q.x * q.x + q.y * q.y)) * -1];   // (0,0,-1) ruotato
      window.__scena.fissaLampo(true);
      for (let k = 0; k < 14; k++) {
        const v = 870 + s.vel, volo = 0.012 * (k + 1), lato = k % 2 ? 1 : -1;
        s.colpi.push({ x: s.pos[0] + f[0] * (4 + v * volo) + lato * 2.6, y: s.pos[1] + f[1] * (4 + v * volo), z: s.pos[2] + f[2] * (4 + v * volo), vx: f[0] * v, vy: f[1] * v, vz: f[2] * v, fine: s.passo + 160 - Math.round(volo * 60), danno: 1 });
      }
    });
    for (const t of [0.05, 0.15, 0.3]) { await avanti(Math.round(t * 1000)); await foto(`sparo@${t}`); }
    await page.evaluate(() => { window.__scena.fissaLampo(false); window.__volo.partita().colpi.length = 0; });
  }
  // 5. dietro un edificio: la camera bassa da una parte, lo scoppio piccolo dall'altra → non si deve vedere
  if (vuoi('dietro')) await striscia('dietro', () => ferma([e.x + 55, e.y + 2, e.z], [e.x, e.y + e.h * 0.4, e.z], 40),
    () => { const s = window.__scena, e = s.__e; s.effetti.colpo(s.__p[0] - e.r - 12, e.y + e.h * 0.35, s.__p[2], 'aereo'); });
} else {
  // ---- la scena peggiore: attacco alla flotta (scoppi, colpi e flak insieme, vicini alla camera) ----
  await ferma([e.x + 200, e.y + 220, e.z + 200], [e.x, e.y + 150, e.z], 60);
  await avanti(600);
  const misura = async (nome, ms = 1000) => {
    const t0 = await page.evaluate(() => performance.now());
    const r0 = Date.now();
    let peggio = { agg: 0, dis: 0, ist: 0, part: 0, chiamate: 0, tri: 0, vere: 0 };
    for (let k = 0; k < ms / 100; k++) {
      const d0 = await page.evaluate(() => [window.__draw, window.__fotogrammi]);
      await avanti(100);
      const m = await page.evaluate(d0 => { const i = window.__scena.fx.info(), v = window.__volo.info(); const nf = Math.max(1, window.__fotogrammi - d0[1]); return { agg: i.aggiornaUs, dis: i.disegnoUs, ist: i.istanze, part: window.__scena.effetti.quanti(), chiamate: v.chiamate, tri: v.triangoli, vere: Math.round((window.__draw - d0[0]) / nf) }; }, d0);
      for (const k2 of Object.keys(peggio)) peggio[k2] = Math.max(peggio[k2], m[k2]);
    }
    const i = await fx();
    righe.push(`${nome}: Effekseer aggiorna ≤ ${peggio.agg} µs, disegna ≤ ${peggio.dis} µs (CPU), istanze ≤ ${peggio.ist}, effetti vivi max ${i.maxVivi}, rifiutati ${i.rifiutati}; fiamme.js ≤ ${peggio.part} particelle; chiamate ≤ ${peggio.chiamate} (three) e ≤ ${peggio.vere} vere per fotogramma (three + Effekseer), triangoli ≤ ${peggio.tri}; ${((Date.now() - r0) / (ms / 1000 * 60)).toFixed(0)} ms veri per fotogramma (software)`);
    void t0;
  };
  await misura('vuoto (niente scoppi)');
  await page.evaluate(() => {
    const s = window.__scena, [x, y, z] = s.__p;
    for (let k = 0; k < 6; k++) s.effetti.esplodi(x + (k - 3) * 30, y - 60 + k * 15, z + k * 10, k % 3 === 0 ? 2.5 : 1, false);
    for (let k = 0; k < 14; k++) s.effetti.flak(x + Math.sin(k) * 120, y + 60 + (k % 4) * 30, z + Math.cos(k) * 120);
    for (let k = 0; k < 20; k++) s.effetti.colpo(x + (k % 5) * 8, y + (k % 3) * 6, z - k * 4, k % 2 ? 'aereo' : 'nave');
  });
  await misura('attacco alla flotta (6 scoppi, 14 flak, 20 colpi insieme)', 1500);
  // (17/12) l'acqua: due aerei in mare, una bomba grossa e una raffica sul mare, insieme (i getti sono nastri: una chiamata in più)
  await page.evaluate(() => window.__scena.effetti.svuota());
  await avanti(1500);
  await page.evaluate(() => {
    const s = window.__scena, p = window.__volo.partita(), x = p.pos[0], z = p.pos[2];
    for (let k = 0; k < 2; k++) s.effetti.tuffo(x + k * 60, z, 1.3, 0, -1);
    s.effetti.colonna(x - 80, z - 20, 1.6);
    for (let k = 0; k < 12; k++) s.effetti.colpo(x + k * 4 - 20, 0, z - 30 - k * 5, 'mare');
  });
  await misura('acqua (2 tuffi, una bomba in mare, 12 colpi in mare insieme)', 1500);
  await foto('peggiore');
}

const compilati = (await page.evaluate(() => window.__compilati)) - compilatiPrima;
righe.push(`programmi compilati durante le prove (dopo l'avvio): ${compilati}`);
if (compilati) righe.push('  quali programmi: ' + [...new Set(await page.evaluate(() => window.__pile || []))].slice(0, 12).join('\n    '));
righe.push(`errori della pagina: ${errori.length ? errori.join(' | ') : 'nessuno'}`);
righe.push(`avvisi/errori in console: ${avvisi.length ? [...new Set(avvisi)].slice(0, 8).join(' | ') : 'nessuno'}`);
writeFileSync(join(uscita, 'risultati.txt'), righe.join('\n') + '\n');
console.log(righe.join('\n'));
await browser.close();
server.close();
