#!/usr/bin/env node
// La versione per browser, provata davvero: esporta da una COPIA del progetto, la serve su 127.0.0.1, la apre col Chromium
// di Playwright (iPhone in piedi e di lato, computer), tocca, gira, ricarica, ascolta e fotografa.
//   node godot/strumenti/interfaccia/web/prova-web.mjs [--con-thread]
// Uscita: 0 tutto bene · 1 almeno un difetto · 2 non si è potuto provare. Foto in /tmp/foto-web/, numeri in esito.json.
// Chromium non è Safari: su iPhone vero resta tutto da provare.
import fs from 'node:fs';
import path from 'node:path';
import http from 'node:http';
import zlib from 'node:zlib';
import { execFile, execFileSync, spawnSync } from 'node:child_process';
import { promisify } from 'node:util';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';

const QUI = path.dirname(fileURLToPath(import.meta.url));
const REPO = path.resolve(QUI, '../../..');
// WEB_GIOCO: un'altra cartella del gioco da provare (per esempio una copia con una correzione da verificare)
const GIOCO = process.env.WEB_GIOCO || REPO;
const LAVORO = process.env.WEB_LAVORO || '/tmp/web-prova';
const FOTO = process.env.WEB_FOTO || '/tmp/foto-web';
const GODOT = process.env.GODOT_BIN || '/opt/godot/godot';
const CON_THREAD = process.argv.includes('--con-thread');
const MODELLI = process.env.WEB_MODELLI || path.join(process.env.HOME, '.local/share/godot/export_templates');
const INIZIO = Date.now();
const esito = { difetti: [], avvisi: [], numeri: {} };
const t = () => ((Date.now() - INIZIO) / 1000).toFixed(0).padStart(3) + 's';
const dico = (...a) => console.log(t(), ...a);
function prova(nome, va, dettaglio = '') {
  dico(va ? '  ok ' : '  NO ', nome, dettaglio);
  if (!va) esito.difetti.push(nome + (dettaglio ? ' — ' + dettaglio : ''));
  return va;
}
const pausa = ms => new Promise(r => setTimeout(r, ms));

// ------------------------------------------------------------------ la copia e l'esportazione
const PROGETTO = path.join(LAVORO, 'progetto');
const USCITA = path.join(LAVORO, 'uscita');
const CASA = path.join(LAVORO, 'casa');

function prepara() {
  fs.mkdirSync(PROGETTO, { recursive: true });
  // si tiene solo .godot (l'importazione già fatta): il resto si ricopia, così i file tolti spariscono
  for (const n of fs.readdirSync(PROGETTO)) if (n !== '.godot') fs.rmSync(path.join(PROGETTO, n), { recursive: true, force: true });
  fs.cpSync(GIOCO, PROGETTO, { recursive: true, preserveTimestamps: true, filter: s => !['.godot', 'strumenti', 'uscite'].includes(path.relative(GIOCO, s)) });
  fs.copyFileSync(path.join(QUI, 'sonda.gd'), path.join(PROGETTO, 'sonda.gd'));
  aggiungi_aerei();
  const pg = path.join(PROGETTO, 'project.godot');
  fs.writeFileSync(pg, fs.readFileSync(pg, 'utf8').replace(/^(Sessione=.*)$/m, '$1\nSonda="*res://sonda.gd"'));
  // il motore di volo vero non c'è ancora: nella copia si vola con la partita finta delle prove
  const vera = path.join(PROGETTO, 'nucleo/battaglia.gd');
  esito.numeri.motore_di_volo = fs.existsSync(vera) ? 'vero' : 'finto';
  if (!fs.existsSync(vera))
    fs.writeFileSync(vera, fs.readFileSync(path.join(GIOCO, 'prove/base/partita_finta.gd'), 'utf8').replace(/^class_name .*$/m, ''));
  const ep = path.join(PROGETTO, 'export_presets.cfg');
  let preset = fs.readFileSync(ep, 'utf8');
  if (!preset.includes('platform="Web"')) {
    const n = (preset.match(/^\[preset\.\d+\]$/gm) || []).length;
    preset += fs.readFileSync(path.join(QUI, 'profilo_web.cfg'), 'utf8').replaceAll('preset.6', 'preset.' + n);
  }
  if (CON_THREAD) preset = preset.replace('variant/thread_support=false', 'variant/thread_support=true');
  fs.writeFileSync(ep, preset);
  const dati = path.join(CASA, 'dati/godot');
  fs.mkdirSync(dati, { recursive: true });
  fs.rmSync(path.join(dati, 'export_templates'), { recursive: true, force: true });
  fs.symlinkSync(MODELLI, path.join(dati, 'export_templates'));
}

/// se il ramo non ha ancora nessun aereo, nella COPIA si mettono quelli di origin/main: hangar e peso diventano veri
function aggiungi_aerei() {
  const miei = path.join(PROGETTO, 'mezzi/aerei');
  const da = process.env.WEB_AEREI || 'origin/main';
  if (!fs.existsSync(miei)) {
    const r = spawnSync('git', ['-C', REPO, 'archive', da, 'mezzi/aerei'], { maxBuffer: 1 << 28 });
    if (r.status === 0) execFileSync('tar', ['-xf', '-', '-C', PROGETTO], { input: r.stdout });
  }
  const aerei = fs.existsSync(miei) ? fs.readdirSync(miei) : [];
  esito.numeri.aerei = { nomi: aerei, da: fs.existsSync(path.join(GIOCO, 'mezzi/aerei')) ? 'questo ramo' : aerei.length ? da : 'nessuno' };
  if (esito.numeri.aerei.da !== 'questo ramo') dico(aerei.length ? `aerei presi da ${da}: ${aerei}` : 'nessun aereo nel progetto: hangar vuoto');
}

const AMBIENTE = { ...process.env, HOME: CASA, XDG_DATA_HOME: path.join(CASA, 'dati'), XDG_CONFIG_HOME: path.join(CASA, 'config'), XDG_CACHE_HOME: path.join(CASA, 'cache') };
function godot(nome, argomenti, scade = 150000) {
  const r = spawnSync(GODOT, argomenti, { env: AMBIENTE, encoding: 'utf8', timeout: scade, maxBuffer: 1 << 26 });
  const registro = (r.stdout || '') + (r.stderr || '');
  fs.writeFileSync(path.join(LAVORO, nome + '.log'), registro);
  if (r.status !== 0) throw new Error(`${nome}: Godot è uscito con ${r.status ?? r.signal}\n` + registro.slice(-1500));
  return registro;
}

function esporta(cartella) {
  fs.rmSync(cartella, { recursive: true, force: true });
  fs.mkdirSync(cartella, { recursive: true });
  godot('esporta', ['--headless', '--path', PROGETTO, '--export-release', 'Web', path.join(cartella, 'index.html')]);
  if (!fs.existsSync(path.join(cartella, 'index.pck'))) throw new Error('l’esportazione non ha scritto index.pck');
}

// ------------------------------------------------------------------ il peso
function voci_del_pck(file) {
  const b = fs.readFileSync(file), u64 = o => Number(b.readBigUInt64LE(o));
  let p = u64(32);
  const n = b.readUInt32LE(p); p += 4;
  const voci = [];
  for (let i = 0; i < n; i++) {
    const l = b.readUInt32LE(p); p += 4;
    const nome = b.toString('utf8', p, p + l).replace(/\0+$/, '').replace(/^res:\/\//, ''); p += l;
    const inizio = u64(p) + u64(24), lungo = u64(p + 8); p += 36;
    voci.push({ nome, lungo, dati: b.subarray(inizio, inizio + lungo) });
  }
  return voci;
}

function categoria(n) {
  if (/\.(etc2|s3tc|astc|bptc)\.ctex$/.test(n)) return 'texture per la scheda (' + n.match(/(\w+)\.ctex$/)[1] + ')';
  if (/\.ctex$|icona\.png|\.fontdata$/.test(n)) return /fontdata/.test(n) ? 'caratteri' : 'altre immagini';
  if (/oggvorbisstr|\.sample$|\.mp3str$/.test(n)) return 'audio';
  if (/\.glb.*\.scn$/.test(n)) return 'modelli';
  if (/^oceano\//.test(n)) return 'dati del mare';
  if (/^nuvole\//.test(n)) return 'dati delle nuvole';
  if (/^cielo\//.test(n)) return 'dati del cielo';
  if (/translation$|^lingue\//.test(n)) return 'traduzioni';
  return 'codice, scene e dati';
}

const gz = promisify(zlib.gzip), brotli = promisify(zlib.brotliCompress);
const br = async (b, q) => (await brotli(b, { params: { [zlib.constants.BROTLI_PARAM_QUALITY]: q, [zlib.constants.BROTLI_PARAM_SIZE_HINT]: b.length } })).length;
const mb = n => +(n / 1e6).toFixed(2);

async function pesa() {
  const file = {};
  for (const f of fs.readdirSync(USCITA)) {
    const b = fs.readFileSync(path.join(USCITA, f)), pck = f.endsWith('.pck');
    // brotli a qualità bassa per stare nei tempi: con la massima il motore scende ancora di circa il 15%
    file[f] = { MB: mb(b.length), gzip: mb((await gz(b, { level: pck ? 4 : 9 })).length), brotli: mb(await br(b, pck ? 4 : 6)) };
  }
  const gruppi = {}, voci = voci_del_pck(path.join(USCITA, 'index.pck'));
  for (const v of voci) {
    const g = (gruppi[categoria(v.nome)] ??= { MB: 0, gzip: 0 }), z = (await gz(v.dati, { level: 1 })).length;
    v.z = z; g.MB += v.lungo / 1e6; g.gzip += z / 1e6;
  }
  for (const g of Object.values(gruppi)) { g.MB = +g.MB.toFixed(2); g.gzip = +g.gzip.toFixed(2); }
  // che cosa si può togliere dal pacchetto del telefono: le voci si sommano in quest'ordine, senza doppioni
  const tagli = [
    ['texture da computer (S3TC, BPTC)', /\.(s3tc|bptc)\.ctex$/],
    ['texture degli aerei da 4096 (restano le _telefono e «lontano»)', /imported\/[a-z0-9]+_(colore|normali|orm)\.webp-/],
    ['piloti a piena misura (restano i «leggero»)', /imported\/pilota-(usa|giap)(_(colore|normali|orm|denti|bocca))?\.(glb|webp)-/],
    ['icona.png copiata com’è', /^icona\.png$/],
  ];
  const tolte = new Set(), piano = {};
  for (const [nome, re] of tagli) {
    let n = 0, z = 0;
    for (const v of voci) if (!tolte.has(v) && re.test(v.nome)) { tolte.add(v); n += v.lungo; z += v.z; }
    piano[nome] = { MB: mb(n), gzip: mb(z) };
  }
  const resto = voci.filter(v => !tolte.has(v));
  const somma = k => +Object.values(file).reduce((a, f) => a + f[k], 0).toFixed(1);
  return {
    file, totale: { MB: somma('MB'), gzip: somma('gzip'), brotli: somma('brotli') }, dentro_il_pck: gruppi, tagli_per_il_telefono: piano,
    pck_dopo_i_tagli: { MB: mb(resto.reduce((a, v) => a + v.lungo, 0)), gzip: mb(resto.reduce((a, v) => a + v.z, 0)) },
  };
}

/// gli stessi suoni di prova sul computer, col motore vero di Godot: è il riferimento
async function banco_computer() {
  const dove = path.join(LAVORO, 'banco');
  fs.rmSync(dove, { recursive: true, force: true });
  await promisify(execFile)(GODOT, ['--headless', '--path', PROGETTO, '--', '--banco=' + dove], { env: AMBIENTE, timeout: 90000, maxBuffer: 1 << 26 });
  const hz = +fs.readFileSync(path.join(dove, 'frequenza'), 'utf8'), pc = {};
  for (const f of fs.readdirSync(dove).filter(f => f.endsWith('.f32'))) {
    const b = fs.readFileSync(path.join(dove, f));
    pc[f.slice(0, -4)] = spettro(new Float32Array(b.buffer, b.byteOffset, b.length >> 2), hz);
  }
  return pc;
}

// ------------------------------------------------------------------ il server (solo 127.0.0.1)
const TIPI = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.wasm': 'application/wasm', '.pck': 'application/octet-stream', '.png': 'image/png', '.json': 'application/json' };
const richieste = [];
function servi(isolato) {
  const s = http.createServer((rq, rs) => {
    const via = decodeURIComponent(rq.url.split('?')[0]);
    const testa = { 'Cache-Control': 'no-store' };
    if (isolato) Object.assign(testa, { 'Cross-Origin-Opener-Policy': 'same-origin', 'Cross-Origin-Embedder-Policy': 'require-corp' });
    if (via.startsWith('/api/')) {
      // un sito finto: nessun accesso, e la password (finta) è sempre sbagliata
      let corpo = '';
      rq.on('data', d => { corpo += d; });
      rq.on('end', () => {
        richieste.push({ via, metodo: rq.method, corpo });
        const no = via === '/api/accesso.php';
        rs.writeHead(no ? 401 : 200, { ...testa, 'Content-Type': 'application/json' });
        rs.end(JSON.stringify(no ? {} : { autenticato: false, csrf: 'finto' }));
      });
      return;
    }
    const f = path.join(USCITA, via === '/' ? 'index.html' : path.basename(via));
    if (!fs.existsSync(f)) { rs.writeHead(404, testa); rs.end(); return; }
    rs.writeHead(200, { ...testa, 'Content-Type': TIPI[path.extname(f)] || 'application/octet-stream', 'Content-Length': fs.statSync(f).size });
    fs.createReadStream(f).pipe(rs);
  });
  return new Promise(ok => s.listen(0, '127.0.0.1', () => ok({ s, url: `http://127.0.0.1:${s.address().port}/index.html` })));
}

// ------------------------------------------------------------------ nel browser, prima che il gioco parta
function aggancia() {
  window.__ordini = []; window.__stato = null; window.__ctx = []; window.__wasm = []; window.__fuoco = []; window.__presa = [];
  // ogni AudioContext, e una presa su tutto ciò che va agli altoparlanti
  const AC = window.AudioContext;
  const collega = AudioNode.prototype.connect;
  window.AudioContext = class extends AC {
    constructor(o) {
      super(o);
      window.__ctx.push(this);
      this.__somma = this.createGain();
      const codice = 'registerProcessor("presa",class extends AudioWorkletProcessor{process(i){const c=i[0][0];this.port.postMessage([currentTime,c?c.slice(0):new Float32Array(128)]);return true}})';
      this.audioWorklet.addModule(URL.createObjectURL(new Blob([codice], { type: 'text/javascript' }))).then(() => {
        const n = new AudioWorkletNode(this, 'presa', { channelCount: 1, channelCountMode: 'explicit' });
        n.port.onmessage = e => { if (window.__registra) window.__presa.push(e.data); };
        collega.call(this.__somma, n);
        collega.call(n, this.destination);
        this.__pronta = true;
      });
    }
  };
  AudioNode.prototype.connect = function (dove, ...altro) {
    const c = this.context;
    if (dove === c.destination && c.__somma && this !== c.__somma) collega.call(this, c.__somma);
    return collega.call(this, dove, ...altro);
  };
  for (const nome of ['instantiate', 'instantiateStreaming']) {
    const vera = WebAssembly[nome];
    WebAssembly[nome] = async function (sorgente, importi) {
      const r = await vera.call(WebAssembly, sorgente, importi);
      for (const v of [...Object.values((r.instance || r).exports), ...Object.values(importi?.env || {})]) if (v instanceof WebAssembly.Memory) window.__wasm.push(v);
      return r;
    };
  }
  // dove e quando il gioco chiede la tastiera: Safari la apre solo se è dentro un tocco
  const fuoco = HTMLElement.prototype.focus;
  HTMLInputElement.prototype.focus = function (...a) { window.__fuoco.push({ tipo: this.type, evento: window.event?.type || '' }); return fuoco.apply(this, a); };
}

// ------------------------------------------------------------------ misure del suono
function spettro(x, hz) {
  const N = 4096, re = new Float64Array(N), im = new Float64Array(N), pot = new Float64Array(N / 2);
  let giri = 0, w2 = 0;
  const w = Float64Array.from({ length: N }, (_, i) => 0.5 - 0.5 * Math.cos(2 * Math.PI * i / N));
  for (const v of w) w2 += v * v;
  for (let da = 0; da + N <= x.length; da += N / 2, giri++) {
    for (let i = 0; i < N; i++) { re[i] = x[da + i] * w[i]; im[i] = 0; }
    for (let i = 1, j = 0; i < N; i++) { let b = N >> 1; for (; j & b; b >>= 1) j ^= b; j ^= b; if (i < j) [re[i], re[j]] = [re[j], re[i]]; }
    for (let l = 2; l <= N; l <<= 1) {
      const a = -2 * Math.PI / l;
      for (let i = 0; i < N; i += l) for (let k = 0; k < l / 2; k++) {
        const c = Math.cos(a * k), s = Math.sin(a * k), p = i + k, q = p + l / 2;
        const tr = re[q] * c - im[q] * s, ti = re[q] * s + im[q] * c;
        re[q] = re[p] - tr; im[q] = im[p] - ti; re[p] += tr; im[p] += ti;
      }
    }
    for (let i = 0; i < N / 2; i++) pot[i] += (re[i] * re[i] + im[i] * im[i]);
  }
  const db = v => +(10 * Math.log10(v + 1e-12)).toFixed(1);
  const banda = (a, b) => { let s = 0; for (let i = Math.ceil(a * N / hz); i < Math.min(N / 2, b * N / hz); i++) s += pot[i]; return db(2 * s / (Math.max(1, giri) * N * w2)); };
  let picco = 0, q = 0;
  for (const v of x) { picco = Math.max(picco, Math.abs(v)); q += v * v; }
  return { tutto: db(q / Math.max(1, x.length)), bassi: banda(30, 300), medi: banda(600, 2000), alti: banda(6000, 16000), picco: +(20 * Math.log10(picco + 1e-9)).toFixed(1) };
}

// ------------------------------------------------------------------ il browser
let browser = null;
const server = [];
const esterne = new Set();

async function apri(url, formato, nome) {
  const telefono = formato !== 'computer';
  const c = await browser.newContext(telefono ? {
    viewport: { width: 390, height: 844 },
    deviceScaleFactor: 2, isMobile: true, hasTouch: true, locale: 'it-IT',
    userAgent: 'Mozilla/5.0 (iPhone; CPU iPhone OS 26_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Mobile/15E148 Safari/604.1',
  } : { viewport: { width: 1440, height: 900 }, locale: 'it-IT' });
  await c.addInitScript(aggancia);
  const p = await c.newPage();
  const g = { c, p, nome, telefono, errori: [], avvisi: [], cdp: await c.newCDPSession(p) };
  const registro = fs.createWriteStream(path.join(LAVORO, `console-${nome}.log`));
  p.on('console', m => {
    registro.write(`[${m.type()}] ${m.text()}\n`);
    if (m.type() === 'error') g.errori.push(m.text());
    if (m.type() === 'warning') g.avvisi.push(m.text());
  });
  p.on('pageerror', e => { registro.write('[pageerror] ' + e.stack + '\n'); g.errori.push(String(e)); });
  p.on('request', r => { const u = r.url(); if (!/^(http:\/\/127\.0\.0\.1[:/]|blob:|data:)/.test(u)) esterne.add(u); });
  await p.goto(url, { waitUntil: 'commit' });
  await pronto(g);
  return g;
}

/// come page.evaluate, ma senza il finto «gesto dell'utente» che Playwright aggiunge (farebbe partire l'audio da solo)
async function js(g, fn, arg) {
  const r = await g.cdp.send('Runtime.evaluate', { expression: `(${fn})(${JSON.stringify(arg ?? null)})`, returnByValue: true, awaitPromise: true, userGesture: false });
  if (r.exceptionDetails) throw new Error(r.exceptionDetails.exception?.description || r.exceptionDetails.text);
  return r.result.value;
}
const stato = g => js(g, () => window.__stato);
async function aspetta(g, cosa, va, scade = 20000) {
  const fine = Date.now() + scade;
  let s;
  while (Date.now() < fine) {
    s = await stato(g);
    if (s && va(s)) return s;
    await pausa(100);
  }
  throw new Error(`${g.nome}: non succede «${cosa}» (ultimo stato ${JSON.stringify(s).slice(0, 400)})`);
}
async function pronto(g) {
  await aspetta(g, 'menu con l’hangar', s => s.scena === 'menu' && s.hangar_pronto && s.posti.vola, 90000);
  g.al_menu = Math.round(await js(g, () => performance.now()));
  await fotogrammi(g, 3);
}
async function fotogrammi(g, n) {
  const da = (await stato(g)).giri;
  await aspetta(g, n + ' fotogrammi', s => s.giri >= da + n);
}
const ordine = (g, o) => js(g, x => window.__ordini.push(JSON.stringify(x)), o);
async function foto(g, nome) {
  await fotogrammi(g, 3);
  await g.p.screenshot({ path: path.join(FOTO, nome + '.png'), timeout: 20000 });
}
async function tocca(g, posto) {
  const s = await aspetta(g, 'si vede ' + posto, x => x.posti[posto]);
  const [x, y] = s.posti[posto];
  if (g.telefono) await g.p.touchscreen.tap(x, y); else await g.p.mouse.click(x, y);
  await fotogrammi(g, 3);
}

async function registra(g, ms, intoppo = 0) {
  await js(g, () => { window.__presa = []; window.__registra = true; });
  if (intoppo) {
    await pausa(400);
    await js(g, d => { const f = performance.now() + d; while (performance.now() < f); }, intoppo);
  }
  await pausa(ms);
  return js(g, () => {
    window.__registra = false;
    const x = new Float32Array(window.__presa.length * 128);
    window.__presa.forEach((b, i) => x.set(b[1], i * 128));
    return { x: Array.from(x), hz: window.__ctx[0].sampleRate };
  });
}

/// il tratto muto più lungo, in ms, fra il primo e l'ultimo suono
function buco({ x, hz }) {
  const vivi = [];
  for (let i = 0; i + 128 <= x.length; i += 128) vivi.push(Math.max(...x.slice(i, i + 128).map(Math.abs)) > 0.01);
  let massimo = 0, ora = 0;
  for (let i = vivi.indexOf(true); i >= 0 && i <= vivi.lastIndexOf(true); i++) { ora = vivi[i] ? 0 : ora + 1; massimo = Math.max(massimo, ora); }
  return vivi.includes(true) ? Math.round(massimo * 128000 / hz) : -1;
}

async function banco(g) {
  const casi = ['effetti', 'tettuccio', 'voce', 'radio', 'motori', 'abbassa', 'volume', 'limite'];
  const m = { gioco: {}, sample: {}, attacco_ms: {}, buco_senza_intoppo_ms: {}, buco_con_intoppo_250ms: {} };
  for (const modo of ['gioco', 'sample']) {
    for (const caso of casi) {
      await ordine(g, { fa: 'suona', caso, modo });
      await fotogrammi(g, 3);
      await pausa(150);
      const r = await registra(g, 400);
      m[modo][caso] = spettro(r.x, r.hz);
      await ordine(g, { fa: 'zitto' });
      await fotogrammi(g, 2);
    }
    await pausa(300);
    // quanto passa fra l'ordine e il primo campione udibile (c'è dentro un fotogramma del gioco)
    const da = await js(g, o => { window.__presa = []; window.__registra = true; window.__ordini.push(o); return window.__ctx[0].currentTime; }, JSON.stringify({ fa: 'suona', caso: 'tono', modo }));
    await pausa(700);
    m.attacco_ms[modo] = await js(g, t0 => { window.__registra = false; const b = window.__presa.find(b => b[1].some(v => Math.abs(v) > 0.01)); return b ? Math.round((b[0] - t0) * 1000) : -1; }, da);
    m.buco_senza_intoppo_ms[modo] = buco(await registra(g, 600));
    m.buco_con_intoppo_250ms[modo] = buco(await registra(g, 600, 250));
    await ordine(g, { fa: 'zitto' });
    await fotogrammi(g, 2);
  }
  return m;
}

function memoria_del_browser() {
  // RSS dei processi figli di questa prova: pagina e scheda grafica (qui finta, quindi in RAM)
  const righe = execFileSync('ps', ['-e', '-o', 'pid=,ppid=,rss=,args='], { encoding: 'utf8', maxBuffer: 1 << 24 }).split('\n')
    .map(r => r.match(/^\s*(\d+)\s+(\d+)\s+(\d+)\s+(.*)$/)).filter(Boolean).map(m => ({ pid: +m[1], ppid: +m[2], rss: +m[3], args: m[4] }));
  const miei = new Set([process.pid]);
  for (let i = 0; i < 6; i++) for (const r of righe) if (miei.has(r.ppid)) miei.add(r.pid);
  const tipo = k => Math.round(Math.max(0, ...righe.filter(r => miei.has(r.pid) && r.args.includes('--type=' + k)).map(r => r.rss)) / 1024);
  return { pagina_MB: tipo('renderer'), grafica_MB: tipo('gpu-process') };
}

// ------------------------------------------------------------------ le prove
async function prova_telefono(url) {
  const g = await apri(url, 'iphone', 'iphone');
  let s = await stato(g);
  esito.numeri.al_menu_ms = g.al_menu;
  esito.numeri.telefono = { finestra: s.finestra, punto: +s.punto.toFixed(2), disegno: s.disegno, profilo: s.profilo, ios: s.ios, mobile: s.mobile, margini: s.margini, fps_qui: s.fps };
  prova('il menu si apre con l’hangar', s.scena === 'menu', `in ${(g.al_menu / 1000).toFixed(1)} s, profilo ${s.profilo}`);
  prova('su iPhone nel browser si usa il profilo da telefono', !s.ios || s.profilo === 'mobile', `profilo «${s.profilo}», web_ios ${s.ios}, mobile ${s.mobile}`);
  esito.numeri.memoria = { wasm_MB: mb(await js(g, () => Math.max(0, ...window.__wasm.map(m => m.buffer.byteLength)))), video_MB: mb(s.memoria_video), ...memoria_del_browser() };
  await ordine(g, { fa: 'tre_d', si: true, scala: 0.75 });
  await foto(g, '01-menu-in-piedi');
  await ordine(g, { fa: 'tre_d', si: false });

  const audio_prima = await js(g, () => window.__ctx.map(c => c.state));
  await tocca(g, 'account');
  const audio_dopo = await js(g, () => window.__ctx.map(c => c.state));
  esito.numeri.audio_al_tocco = { prima: audio_prima, dopo: audio_dopo };
  prova('l’audio parte solo dopo il primo tocco', audio_prima[0] === 'suspended' && audio_dopo[0] === 'running', `${audio_prima} → ${audio_dopo}`);

  // tastiera virtuale e modulo di accesso (nome e password finti, sito finto qui)
  await js(g, () => { window.__fuoco = []; });
  await tocca(g, 'utente');
  const vk = await js(g, () => ({ tag: document.activeElement?.tagName, tipo: document.activeElement?.type, f: window.__fuoco }));
  prova('toccando il nome si attiva un campo vero del browser', vk.tag === 'INPUT', `${vk.tag} ${vk.tipo || ''}`);
  // iOS apre la tastiera solo se il campo prende il fuoco mentre si gestisce un tocco
  esito.numeri.tastiera_chiesta_durante = vk.f.map(x => x.evento);
  prova('il campo si chiede dentro il gestore del tocco', vk.f.some(x => /^(touchstart|touchend|click)$/.test(x.evento)), vk.f.map(x => x.evento).join(', '));
  await g.p.keyboard.type('pilota.finto');
  await fotogrammi(g, 4);
  await tocca(g, 'password');
  const tipo_password = await js(g, () => document.activeElement?.type);
  await g.p.keyboard.type('parolafinta');
  await fotogrammi(g, 4);
  s = await stato(g);
  prova('quello che si scrive arriva al gioco', s.conto?.utente === 'pilota.finto' && s.conto?.lettere_password === 11, JSON.stringify(s.conto));
  prova('la password ha il campo da password', tipo_password === 'password', String(tipo_password));
  await tocca(g, 'entra');
  s = await aspetta(g, 'risposta all’accesso', x => x.conto?.errore);
  prova('la chiamata all’account parte e la risposta si legge', richieste.some(r => r.via === '/api/accesso.php' && r.corpo.includes('pilota.finto')), `«${s.conto.errore}»`);
  await foto(g, '02-accesso-in-piedi');
  await tocca(g, 'chiudi');

  // rotazione sul menu
  await ordine(g, { fa: 'tre_d', si: true, scala: 0.3 });
  await g.p.setViewportSize({ width: 844, height: 390 });
  s = await aspetta(g, 'menu di lato', x => x.finestra[0] > x.finestra[1] && x.posti.vola && x.posti.vola[0] > 390);
  prova('girando il telefono il menu si ridispone', s.posti.vola[0] < 844 && s.posti.vola[1] < 390, `VOLA a ${s.posti.vola.slice(0, 2).map(Math.round)}`);
  await foto(g, '03-menu-di-lato');
  await g.p.setViewportSize({ width: 390, height: 844 });
  await aspetta(g, 'di nuovo in piedi', x => x.finestra[0] < x.finestra[1]);

  // salvataggio dopo il ricaricamento
  await ordine(g, { fa: 'tre_d', si: false });
  await ordine(g, { fa: 'impostazione', voce: 'gioco/difficolta', valore: 'difficile' });
  await ordine(g, { fa: 'pilota', nome: 'Prova Web', nominativo: 'FINTO' });
  // dal ricaricamento in poi si gioca col profilo che su iPhone dovrebbe venire da solo
  await ordine(g, { fa: 'impostazione', voce: 'grafica/profilo', valore: 'mobile' });
  await aspetta(g, 'scritto', x => x.difficolta === 'difficile' && x.pilota === 'Prova Web');
  // Godot scrive in IndexedDB dopo, a pezzi fra un fotogramma e l'altro: si aspetta che ci siano tutti e due i file
  const scritto = Date.now();
  let chiavi = [];
  while (Date.now() - scritto < 20000 && !['carriera.json', 'impostazioni.cfg'].every(n => chiavi.some(k => k.endsWith('/' + n)))) {
    await pausa(250);
    chiavi = await js(g, () => new Promise(ok => {
      const r = indexedDB.open('/userfs');
      r.onsuccess = () => { const q = r.result.transaction('FILE_DATA').objectStore('FILE_DATA').getAllKeys(); q.onsuccess = () => ok(q.result.filter(k => /\.(cfg|json)$/.test(k))); };
      r.onerror = () => ok([]);
    }));
  }
  esito.numeri.in_indexeddb = { file: chiavi, dopo_ms: Date.now() - scritto };
  await g.p.reload({ waitUntil: 'commit' });
  await pronto(g);
  s = await stato(g);
  esito.numeri.al_menu_seconda_volta_ms = g.al_menu;
  prova('impostazioni e carriera restano dopo il ricaricamento', s.difficolta === 'difficile' && s.pilota === 'Prova Web', `${s.difficolta}, «${s.pilota}»`);

  await volo(g);

  // giapponese
  await ordine(g, { fa: 'tre_d', si: false });
  await ordine(g, { fa: 'vai', scena: 'menu' });
  await ordine(g, { fa: 'impostazione', voce: 'gioco/lingua', valore: 'ja' });
  s = await aspetta(g, 'menu in giapponese', x => x.scena === 'menu' && x.hangar_pronto && x.lingua === 'ja' && x.posti.vola);
  prova('in giapponese nessun carattere mancante nel menu', s.mancanti === '', s.mancanti);
  prova('le frasi già composte dell’HUD si traducono', s.frase_hud !== 'PULL UP', `«PULL UP» → «${s.frase_hud}»`);
  await ordine(g, { fa: 'tre_d', si: true, scala: 0.3 }); // l'hangar torna in foto
  await fotogrammi(g, 3);
  await foto(g, '08-menu-giapponese');
  await ordine(g, { fa: 'tre_d', si: false });
  await tocca(g, 'account');
  s = await stato(g);
  prova('in giapponese nessun carattere mancante nell’account', s.mancanti === '', s.mancanti);
  await foto(g, '09-accesso-giapponese');
  return g;
}

async function volo(g) {
  await ordine(g, { fa: 'tre_d', si: true, scala: 0.15 });
  await tocca(g, 'vola');
  let s = await aspetta(g, 'in volo o al briefing', x => x.scena === 'volo' || x.scena === 'briefing');
  if (s.scena === 'briefing') await ordine(g, { fa: 'vai', scena: 'volo' });
  s = await aspetta(g, 'in volo coi comandi', x => x.volo && x.posti.leva && x.posti.pausa, 60000);
  prova('in volo le nuvole si caricano', s.nuvole === true);
  if (s.filmato) {
    esito.numeri.filmato_d_apertura = 'saltato dalla prova';
    await ordine(g, { fa: 'salta' });
    s = await aspetta(g, 'fine del filmato', x => !x.filmato);
    await fotogrammi(g, 3);
    s = await stato(g);
  }
  const [lx, ly, , lh] = s.posti.leva;
  const cdp = await g.c.newCDPSession(g.p);
  const dita = (tipo, punti) => cdp.send('Input.dispatchTouchEvent', { type: tipo, touchPoints: punti.map(([x, y, id]) => ({ x, y, id })) });
  const sx = 110, sy = s.finestra[1] / 3 * 0.62;
  await dita('touchStart', [[sx, sy, 1]]);
  await dita('touchStart', [[sx, sy, 1], [lx, ly, 2]]);
  await dita('touchMove', [[sx + 55, sy - 45, 1], [lx, ly - lh * 0.6, 2]]);
  await fotogrammi(g, 6);
  s = await stato(g);
  const v = s.volo;
  prova('due dita insieme: leva e gas', v.stick && v.rollio > 0.2 && Math.abs(v.beccheggio) > 0.1 && v.manetta > 0.95,
    `rollio ${v.rollio.toFixed(2)} beccheggio ${v.beccheggio.toFixed(2)} manetta ${v.manetta.toFixed(2)}`);
  await foto(g, '04-volo-due-dita');
  await dita('touchMove', [[sx + 55, sy - 45, 1], [lx, ly + lh, 2]]);
  await fotogrammi(g, 6);
  s = await stato(g);
  prova('il gas scende mentre l’altro dito tiene la leva', s.volo.manetta < 0.05 && s.volo.rollio > 0.2, `manetta ${s.volo.manetta.toFixed(2)}`);
  await dita('touchEnd', []);
  await fotogrammi(g, 6);
  s = await stato(g);
  prova('alzate le dita la leva torna al centro', !s.volo.stick && Math.abs(s.volo.rollio) < 0.01);
  const passi = s.volo.passi;
  await pausa(1000);
  s = await stato(g);
  esito.numeri.volo = { passi_al_secondo_qui: s.volo.passi - passi, fps_qui: s.fps, video_MB: mb(s.memoria_video) };
  const suono = spettro(...await registra(g, 800).then(r => [r.x, r.hz]));
  esito.numeri.suono_in_volo = suono;
  prova('in volo si sente qualcosa', suono.tutto > -60, `${suono.tutto} dB`);
  await tocca(g, 'pausa');
  s = await aspetta(g, 'pausa', x => x.pausa && x.posti.riprendi);
  prova('il tasto pausa ferma il gioco', s.pausa);
  await foto(g, '05-pausa-in-piedi');
  await g.p.setViewportSize({ width: 844, height: 390 });
  s = await aspetta(g, 'pausa di lato', x => x.finestra[0] > x.finestra[1] && x.posti.riprendi && x.posti.riprendi[1] < 390);
  prova('girando in pausa i tasti restano sullo schermo', s.posti.riprendi[0] < 844 && s.posti.riprendi[1] < 390);
  await foto(g, '06-pausa-di-lato');
  await tocca(g, 'riprendi');
  s = await aspetta(g, 'ripresa', x => !x.pausa);
  s = await aspetta(g, 'HUD di lato', x => x.posti.pausa && x.posti.pausa[0] > 390);
  prova('riprende e l’HUD sta nello schermo di lato', s.posti.pausa[0] < 844 && s.posti.leva[1] < 390);
  await foto(g, '07-volo-di-lato');
  await g.p.setViewportSize({ width: 390, height: 844 });
  await aspetta(g, 'in piedi', x => x.finestra[0] < x.finestra[1]);
}

function chiudi_con_errori(g) {
  // Non contano: il 401, che è la risposta voluta del sito finto, e «manca il modello di …», che è un avviso
  // del gioco su un aereo non ancora consegnato (uguale sul computer): resta annotato in esito.json.
  const aerei_mancanti = [...new Set(g.errori.join('\n').match(/manca il modello di «[^»]+»/g) || [])];
  if (aerei_mancanti.length) esito.numeri['modelli_mancanti_' + g.nome] = aerei_mancanti;
  const veri = [...new Set(g.errori)].filter(e => !/status of 401|manca il modello di|^\s*at: push_warning/.test(e));
  prova(`${g.nome}: nessun errore in console`, veri.length === 0, veri.slice(0, 6).map(e => e.slice(0, 160)).join(' | '));
  esito.numeri['avvisi_console_' + g.nome] = [...new Set(g.avvisi)].slice(0, 12);
}

// ------------------------------------------------------------------ tutto
async function tutto() {
  fs.rmSync(FOTO, { recursive: true, force: true });
  fs.mkdirSync(FOTO, { recursive: true });
  if (!fs.existsSync(path.join(MODELLI, '4.8.stable', CON_THREAD ? 'web_release.zip' : 'web_nothreads_release.zip')))
    throw Object.assign(new Error('mancano i modelli di esportazione web in ' + MODELLI), { nonprovato: true });
  const require = createRequire(import.meta.url);
  const { chromium } = require('playwright');
  dico('copia del progetto e importazione');
  prepara();
  godot('importa', ['--headless', '--path', PROGETTO, '--import']);
  dico('esportazione web' + (CON_THREAD ? ' con thread' : ' senza thread'));
  esporta(USCITA);
  // il peso e il riferimento audio si calcolano intanto che il browser lavora
  const peso = pesa();
  const riferimento = banco_computer();

  const semplice = await servi(false), isolato = await servi(true);
  server.push(semplice.s, isolato.s);
  browser = await chromium.launch({
    args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--autoplay-policy=document-user-activation-required', '--no-proxy-server'],
    ignoreDefaultArgs: ['--autoplay-policy=no-user-gesture-required'],
  });

  dico('iPhone in piedi (senza COOP/COEP)');
  if (CON_THREAD) {
    // l'export con thread senza intestazioni non deve partire: è il suo limite, lo si controlla
    const c = await browser.newContext(); const p = await c.newPage();
    await p.goto(semplice.url);
    await pausa(4000);
    const avviso = await p.evaluate(() => document.getElementById('status-notice')?.textContent || '');
    esito.numeri.con_thread_senza_intestazioni = avviso.slice(0, 200);
    prova('con i thread e senza COOP/COEP il gioco si rifiuta di partire', /Cross.?Origin|SharedArrayBuffer/i.test(avviso), avviso.slice(0, 100));
    await c.close();
  }
  const tel = await prova_telefono(CON_THREAD ? isolato.url : semplice.url);
  chiudi_con_errori(tel);
  await tel.c.close();

  dico('computer (con COOP/COEP) e banco audio nel browser');
  const com = await apri(isolato.url, 'computer', 'computer');
  prova('con le intestazioni COOP/COEP il gioco parte e la pagina è isolata', await js(com, () => crossOriginIsolated) === true);
  await foto(com, '10-menu-computer');
  await ordine(com, { fa: 'tre_d', si: false });
  await com.p.mouse.click(700, 450);
  for (let i = 0; !(await js(com, () => window.__ctx[0]?.state === 'running' && window.__ctx[0].__pronta)); i++) {
    if (i > 100) throw new Error('l’audio del computer non si accende col clic');
    await pausa(100);
  }
  const audio = await banco(com);
  esito.numeri.audio = { ...audio };
  chiudi_con_errori(com);

  const pc = await riferimento;
  esito.numeri.peso = await peso;
  esito.numeri.audio.computer = pc;
  const g = audio.gioco, d = (m, a, b, banda) => +(m[a][banda] - m[b][banda]).toFixed(1);
  const effetto = {
    'tettuccio: acuti': ['tettuccio', 'effetti', 'alti'], 'radio: bassi': ['radio', 'voce', 'bassi'], 'radio: acuti': ['radio', 'voce', 'alti'],
    'abbassamento': ['abbassa', 'motori', 'tutto'], 'volume a metà': ['volume', 'effetti', 'tutto'],
  };
  esito.numeri.effetti_dB = {};
  for (const [nome, [a, b, banda]] of Object.entries(effetto)) {
    const [v, w, z] = [d(pc, a, b, banda), d(g, a, b, banda), d(audio.sample, a, b, banda)];
    esito.numeri.effetti_dB[nome] = { computer: v, browser_stream: w, browser_sample: z };
    // i filtri tolgono decine di dB: oltre 15 conta che ci siano, il fondo del browser non è muto come quello del computer
    prova(`nel browser come sul computer — ${nome}`, v < -4 && (Math.abs(v - w) <= 2 || (v < -15 && w < -15)), `computer ${v} · browser ${w} · con Sample ${z} dB`);
  }
  esito.numeri.effetti_dB['limitatore: picco'] = { computer: pc.limite.picco, browser_stream: g.limite.picco, browser_sample: audio.sample.limite.picco };
  prova('il limitatore tiene il picco anche nel browser', g.limite.picco <= -1.0, `computer ${pc.limite.picco} · browser ${g.limite.picco} · con Sample ${audio.sample.limite.picco} dBFS`);
  dico('  attacco ms', JSON.stringify(audio.attacco_ms), ' buco con un intoppo di 250 ms:', JSON.stringify(audio.buco_con_intoppo_250ms));

  prova('nessuna richiesta fuori da 127.0.0.1', esterne.size === 0, [...esterne].slice(0, 3).join(' '));
  prova('il file HTML non chiede di disegnare sotto la tacca', !fs.readFileSync(path.join(USCITA, 'index.html'), 'utf8').includes('viewport-fit=cover'));
}

let codice = 0;
const sveglia = setTimeout(() => { console.log('PROVA WEB: NON PROVATO · oltre i 5 minuti'); process.exit(2); }, 290000);
try {
  await tutto();
} catch (e) {
  codice = e.nonprovato ? 2 : 1;
  esito.difetti.push(e.message);
  console.error(e.message);
} finally {
  if (browser) await browser.close().catch(() => {});
  for (const s of server) { s.closeAllConnections(); s.close(); }
  clearTimeout(sveglia);
}
esito.secondi = Math.round((Date.now() - INIZIO) / 1000);
fs.writeFileSync(path.join(FOTO, 'esito.json'), JSON.stringify(esito, null, 1));
for (const a of esito.avvisi) console.log('avviso:', a);
console.log(`PROVA WEB: ${codice === 0 && esito.difetti.length === 0 ? 'PASS' : codice === 2 ? 'NON PROVATO' : 'FAIL (' + esito.difetti.length + ')'} · ${esito.secondi} s · foto in ${FOTO}`);
process.exit(codice || (esito.difetti.length ? 1 : 0));
