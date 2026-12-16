// Aurora Pacific — prova dei rottami con la fisica di Jolt (grafica/rottami.js, 10/12).
//
// Serve il gioco compilato (dist/_privato/apps/aurora-squadron/pacifico) con la stessa Content-Security-Policy del
// cancello del sito (server/gate.php, CSP_APP più le eccezioni di apps/apps.json), così si vede se WebAssembly passa.
// Poi: quanto pesa Jolt scaricato, quanto ci mette a partire, quanto costa per fotogramma con 0, ~50 e ~100 pezzi
// (anche con il processore rallentato come un telefono), e le foto di ogni rottura con la cinepresa ferma.
//
// Uso (dopo vite build): node strumenti/prova-rottami.mjs <cartella-uscita> [--q=media] [--cpu=4] [--foto] [--senza-wasm]
//   --senza-wasm: la CSP di prima (senza 'wasm-unsafe-eval'): Jolt non deve partire e il gioco deve restare com'era
//   --rottami=0: il gioco con i rottami spenti, per il confronto dei fotogrammi
//   --solo=2,6: solo quelle scene delle foto (1 aereo colpito, 2 relitto a terra, 3 in mare, 4 edificio, 5 nave, 6 schianto)
import { createRequire } from 'node:module';
import { createServer } from 'node:http';
import { mkdirSync, writeFileSync, readFileSync, existsSync, statSync } from 'node:fs';
import { join, extname, resolve, normalize } from 'node:path';

const args = process.argv.slice(2);
const opz = Object.fromEntries(args.filter(a => a.startsWith('--')).map(a => { const [k, v] = a.slice(2).split('='); return [k, v ?? true]; }));
const [uscita = '/tmp/prova-rottami'] = args.filter(a => !a.startsWith('--'));
mkdirSync(uscita, { recursive: true });
const Q = opz.q || 'media', CPU = +(opz.cpu || 1), FOTO = !!opz.foto, DPR = FOTO ? 2 : 1;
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
  '.glb': 'model/gltf-binary', '.bin': 'application/octet-stream', '.mp3': 'audio/mpeg', '.webp': 'image/webp', '.png': 'image/png',
  '.jpg': 'image/jpeg', '.svg': 'image/svg+xml', '.woff2': 'font/woff2', '.webmanifest': 'application/manifest+json' };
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
const browser = await chromium.launch({ dumpio: !!opz.dumpio, args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await browser.newPage({ viewport: { width: 844, height: 390 }, deviceScaleFactor: DPR });
const errori = [], avvisi = [], scaricati = {};
page.on('pageerror', e => errori.push(e.message));
page.on('crash', () => console.log('LA PAGINA È CADUTA'));
page.on('console', m => { if (m.type() === 'error' || m.type() === 'warning') avvisi.push(m.text().slice(0, 300)); });
page.on('response', async r => {
  const u = r.url();
  if (/jolt/.test(u)) scaricati[u.split('/').pop()] = +(r.headers()['content-length'] || 0);
});
await page.addInitScript(() => { window.AudioContext = window.webkitAudioContext = undefined; });
const extra = opz.rottami === '0' ? '&rottami=0' : '';
await page.goto(`${base}/?debug&modalita=dogfight&q=${Q}&meteo=sereno&ora=11&scenario=1&dpr=${DPR}&intro=0${extra}`);
await page.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 240000 });
await page.click('#vai');
await page.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 90000 });
const t0 = Date.now();
await page.waitForFunction(() => ['pronto', 'no', 'spento'].includes(window.__volo.rottami().info().stato), null, { timeout: 60000 }).catch(() => {});
const righe = [];
const info = () => page.evaluate(() => window.__volo.rottami().info());
let i0 = await info();
righe.push(`q=${Q} cpu/${CPU} CSP: ${opz['senza-wasm'] ? "SENZA 'wasm-unsafe-eval'" : "con 'wasm-unsafe-eval'"}${extra}`);
righe.push(`stato di Jolt dopo ${Date.now() - t0} ms di volo: ${i0.stato}; avvio misurato nel gioco: ${i0.avvio} ms`);
righe.push(`scaricati: ${Object.entries(scaricati).map(([n, b]) => `${n} ${(b / 1024).toFixed(0)} KB`).join(', ') || 'niente'}`);
await page.evaluate(() => { window.__volo.risparmia(0); for (const id of ['hud', 'strumenti', 'debug', 'radio', 'messaggio', 'avviso', 'stick', 'pulsanti']) { const e = document.getElementById(id); if (e) e.style.visibility = 'hidden'; } });
if (CPU > 1) { const cdp = await page.context().newCDPSession(page); await cdp.send('Emulation.setCPUThrottlingRate', { rate: CPU }); }

// i fotogrammi: tempo medio e 95° percentile tra un disegno e l'altro, per s secondi
const fotogrammi = s => page.evaluate(s => new Promise(fine => {
  const d = []; let p = performance.now(); const t = p;
  const giro = o => { d.push(o - p); p = o; if (o - t < s * 1000) requestAnimationFrame(giro); else { d.sort((a, b) => a - b); fine({ medio: d.reduce((a, b) => a + b, 0) / d.length, p95: d[Math.floor(d.length * 0.95)], n: d.length }); } };
  requestAnimationFrame(giro);
}), s);

// la cinepresa ferma su un punto (debug: window.__scena.cinepresa) e il punto delle prove
const ferma = (pos, mira, fov = 42) => page.evaluate(({ pos, mira, fov }) => window.__scena.cinepresa({ pos, mira, fov }), { pos, mira, fov });
const libera = () => page.evaluate(() => window.__scena.cinepresa(null));
const prova = (cosa, x, y, z) => page.evaluate(({ cosa, x, y, z }) => window.__volo.provaRottami(cosa, x, y, z), { cosa, x, y, z });
const foto = async nome => { if (FOTO) await page.screenshot({ path: join(uscita, nome + '.png') }); };
const attendi = ms => page.waitForTimeout(ms);
// il tempo della fisica, non dell'orologio: con fotogrammi lenti (il browser di prova disegna in software) Jolt fa al
// massimo tre passi per fotogramma e resta indietro, quindi le foto si scattano dopo i secondi di fisica voluti
const attendiSim = async secondi => {
  const passi = () => page.evaluate(() => window.__volo.rottami().info().passi);
  const fine = (await passi()) + Math.round(secondi * 30), limite = Date.now() + 90000;
  while ((await passi()) < fine && Date.now() < limite) await page.waitForTimeout(100);
};
const SOLO = opz.solo ? String(opz.solo).split(',').map(Number) : null;
const scena = n => !SOLO || SOLO.includes(n);

// i posti: un edificio vero della base (terra), una nave (mare)
const posti = await page.evaluate(() => {
  const ed = (window.__scena.edifici() || []).filter(e => e.r >= 6 && e.r <= 14);
  const s = window.__volo.partita();
  const nave = (s.navi || []).find(n => n.vivo) || null;
  return { ed: ed.slice(0, 6).map(e => ({ x: e.x, y: e.y, z: e.z, r: e.r, h: e.h })), nave: nave && { x: nave.x, z: nave.z, fx: nave.fx, fz: nave.fz } };
});
righe.push(`edifici trovati: ${posti.ed.length}, nave: ${posti.nave ? 'sì' : 'no'}`);

if (opz['solo-volo']) {
  // controllo: si vola e basta (con o senza Jolt), per vedere se la pagina regge il rallentamento
  for (let k = 0; k < +opz['solo-volo']; k += 5) { const f = await fotogrammi(5); righe.push(`volo ${k + 5} s: fotogramma ${f.medio.toFixed(1)} ms`); }
} else if (i0.stato === 'pronto') {
  const e = posti.ed[0] || { x: -3300, y: 3, z: 600, r: 9, h: 8 };
  const mare = posti.nave ? { x: posti.nave.x - posti.nave.fz * 160, z: posti.nave.z + posti.nave.fx * 160 } : { x: -2500, z: 0 };
  // ---- 1. aereo colpito in volo: lamiere ----
  if (scena(1)) {
    await ferma([e.x + 70, e.y + 330, e.z + 70], [e.x, e.y + 300, e.z]);
    await attendi(400);
    await prova('aereo', e.x, e.y + 300, e.z);
    await attendiSim(0.5); await foto('1-aereo-colpito-0,5s');
    await attendiSim(1.5); await foto('1-aereo-colpito-2s');
  }
  // ---- 2. relitto a terra: tocca il suolo, rotola, si ferma, brucia ----
  if (scena(2)) {
    const rx = e.x + 60, rz = e.z + 40;
    await ferma([rx + 30, e.y + 26, rz + 70], [rx, e.y + 2, rz - 25], 50);
    await attendi(400);
    await prova('relitto', rx, undefined, rz);
    await attendiSim(1); await foto('2-relitto-terra-1s');
    await attendiSim(4); await foto('2-relitto-terra-5s');
  }
  // ---- 3. relitto in mare: galleggia, schiuma, poi affonda ----
  if (scena(3)) {
    await ferma([mare.x + 40, 14, mare.z + 40], [mare.x, 0, mare.z], 48);
    await attendi(400);
    await prova('relitto', mare.x, 20, mare.z);
    await attendiSim(2); await foto('3-relitto-mare-2s');
    await attendiSim(12); await foto('3-relitto-mare-14s');
  }
  // ---- 4. edificio che crolla: la bomba vera (scena.lampi) e le macerie ----
  if (scena(4)) {
    await ferma([e.x + 45, e.y + 18, e.z + 45], [e.x, e.y + 3, e.z], 50);
    await attendi(400);
    await page.evaluate(e => { window.__volo.lampi([{ tipo: 'bomba', x: e.x, y: e.y + 1, z: e.z }]); window.__scena.rottami.crollo(e); }, e);
    await attendiSim(0.7); await foto('4-edificio-0,7s');
    await attendiSim(2.3); await foto('4-edificio-3s');
  }
  // ---- 5. nave che salta: rottami che galleggiano ----
  if (scena(5) && posti.nave) {
    const n = posti.nave;
    await ferma([n.x + n.fz * 140 + 60, 35, n.z - n.fx * 140 + 60], [n.x, 2, n.z], 50);
    await attendi(400);
    await page.evaluate(n => window.__volo.lampi([{ tipo: 'esplosione', x: n.x, y: 6, z: n.z }]), n);
    await prova('nave', n.x, 0, n.z);
    await attendiSim(1); await foto('5-nave-1s');
    await attendiSim(5); await foto('5-nave-6s');
  }
  // ---- 6. lo schianto del giocatore ----
  if (scena(6)) {
    const sx = e.x - 70, sz = e.z - 30;
    await ferma([sx + 25, e.y + 45, sz + 60], [sx, e.y + 1, sz - 40], 55);
    await attendi(400);
    await prova('schianto', sx, undefined, sz);
    await attendiSim(1.5); await foto('6-schianto-1,5s');
  }

  // ---- costo: 0, ~50, al tetto (non con --solo: lì si guardano solo le foto) ----
  if (!SOLO) {
  await page.evaluate(() => window.__volo.rottami().svuota(false));
  await ferma([e.x + 150, e.y + 120, e.z + 150], [e.x, e.y, e.z], 60);
  await attendi(1500);
  const misura = async (nome) => {
    await page.evaluate(() => { const r = window.__volo.rottami(); r.info(); });
    const f = await fotogrammi(4);
    const i = await info();
    righe.push(`${nome}: pezzi ${i.pezzi} (in moto ${i.attivi}), tetto ${i.tetto}, Jolt+rottami ${i.ms} ms/fotogramma (max ${i.max}), fotogramma ${f.medio.toFixed(1)} ms (95° ${f.p95.toFixed(1)})`);
  };
  await misura('0 pezzi');
  for (let k = 0; k < 4; k++) await prova('edificio', e.x + (k - 2) * 25, undefined, e.z + 20);
  for (let k = 0; k < 3; k++) await prova('aereo', e.x + k * 20, e.y + 120 + k * 15, e.z);
  await attendi(300);
  await misura(`~50 pezzi (in volo e a terra)`);
  for (let k = 0; k < 10; k++) await prova(k % 2 ? 'aereo' : 'edificio', e.x + (k - 5) * 18, k % 2 ? e.y + 100 : undefined, e.z - 30);
  await attendi(300);
  await misura('pieno (fino al tetto)');
  await attendi(6000);
  await misura('pieno, dopo 6 s (molti fermi)');
  }
  await libera();
} else {
  // Jolt non è partito: il gioco deve andare lo stesso
  const f = await fotogrammi(4);
  righe.push(`senza Jolt: fotogramma ${f.medio.toFixed(1)} ms (95° ${f.p95.toFixed(1)}), modo ${await page.evaluate(() => window.__volo.modo())}`);
}
if (opz.rottami === '0' || i0.stato !== 'pronto') {
  const f = await fotogrammi(4);
  righe.push(`volo: fotogramma ${f.medio.toFixed(1)} ms (95° ${f.p95.toFixed(1)})`);
}
righe.push(`errori della pagina: ${errori.length ? errori.join(' | ') : 'nessuno'}`);
const jolt = avvisi.filter(a => /rottami|jolt|wasm|Content Security/i.test(a));
righe.push(`avvisi su Jolt/CSP: ${jolt.length ? jolt.join(' | ') : 'nessuno'}`);
console.log(righe.join('\n'));
writeFileSync(join(uscita, `misure-${Q}-cpu${CPU}${opz['senza-wasm'] ? '-senzawasm' : ''}${extra ? '-spento' : ''}.txt`), righe.join('\n') + '\n');
await browser.close();
server.close();
