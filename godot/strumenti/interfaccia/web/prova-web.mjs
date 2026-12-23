#!/usr/bin/env node
// La versione per browser, provata davvero: esporta da una COPIA del progetto (una missione sola, per fare presto), la serve su
// 127.0.0.1 con la stessa CSP di tornil.it e la apre col Chromium di Playwright: tocca, gira, ricarica, ascolta e fotografa.
//   node godot/strumenti/interfaccia/web/prova-web.mjs [--solo-pacchetto | --usa-pacchetto] [--giro=iphone,volo,seconda,ipad,controller,computer,suoni,audio] [--con-thread]
// --solo-pacchetto esporta e basta; poi i giri si possono lanciare uno per processo con --usa-pacchetto.
// Uscita: 0 tutto bene · 1 almeno un difetto · 2 non si è potuto provare. Foto in /tmp/foto-web/, numeri in esito-<giri>.json.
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
const MISSIONI = (process.env.WEB_MISSIONE || 'op3-m1,op1-m4').split(',');
const FOTO = process.env.WEB_FOTO || '/tmp/foto-web';
const GODOT = process.env.GODOT_BIN || '/opt/godot/godot';
const CON_THREAD = process.argv.includes('--con-thread');
const GIRI = (process.argv.find(a => a.startsWith('--giro=')) || '--giro=iphone,volo,seconda,ipad,controller,computer,suoni,audio').slice(7).split(',');
const VIA = '/apps/aurora-pacific-3d/gioco/';       // il percorso vero sul sito
// quella di tornil.it per le app, più ciò che serve a WebAssembly: niente eval, niente script nella pagina
const CSP = "default-src 'self'; img-src 'self' data: blob:; style-src 'self'; script-src 'self' 'wasm-unsafe-eval'; connect-src 'self'; worker-src 'self'; object-src 'none'; base-uri 'none'; frame-ancestors 'self'";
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
  // la prima volta si parte dall'importazione già fatta dal progetto vero: rifarla da zero costa molti minuti
  if (!fs.existsSync(path.join(PROGETTO, '.godot')) && fs.existsSync(path.join(GIOCO, '.godot')))
    execFileSync('cp', ['-a', path.join(GIOCO, '.godot'), PROGETTO]);
  // si tiene solo .godot (l'importazione già fatta): il resto si ricopia, così i file tolti spariscono
  for (const n of fs.readdirSync(PROGETTO)) if (n !== '.godot') fs.rmSync(path.join(PROGETTO, n), { recursive: true, force: true });
  fs.cpSync(GIOCO, PROGETTO, { recursive: true, preserveTimestamps: true, filter: s => !['.godot', 'strumenti', 'uscite'].includes(path.relative(GIOCO, s)) });
  fs.copyFileSync(path.join(QUI, 'sonda.gd'), path.join(PROGETTO, 'sonda.gd'));
  aggiungi_aerei();
  sfoltisci();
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

/// due missioni (la seconda serve al giro «seconda») con ciò che serve loro, e di ogni immagine la misura da telefono: qui si provano interfaccia e comandi, non il peso
function sfoltisci() {
  const scelte = MISSIONI.map(m => JSON.parse(fs.readFileSync(path.join(PROGETTO, `dati/campagna/missioni/${m}.json`), 'utf8')));
  const testo = JSON.stringify(scelte), mia = n => MISSIONI.some(m => n.startsWith(m)), tieni = (c, si) => {
    const dove = path.join(PROGETTO, c);
    for (const n of fs.existsSync(dove) ? fs.readdirSync(dove) : []) if (!si(n)) fs.rmSync(path.join(dove, n), { recursive: true });
  };
  tieni('dati/campagna/missioni', mia);
  tieni('dati/mappe', n => !/\.bin/.test(n) || scelte.some(m => m.ambiente.mappa && n.startsWith(m.ambiente.mappa)));
  for (const c of ['aerei', 'navi', 'edifici']) tieni('mezzi/' + c, n => testo.includes(`"${n}"`) || !fs.statSync(path.join(PROGETTO, 'mezzi', c, n)).isDirectory());
  for (const l of ['en', 'ja']) tieni('personaggi/voci/' + l, n => mia(n) || !/^op\d+-/.test(n));
  for (const f of fs.readdirSync(PROGETTO, { recursive: true })) {
    if (!f.endsWith('_telefono.webp') || f.startsWith('.godot')) continue;
    for (const coda of ['.webp', '.webp.import']) fs.rmSync(path.join(PROGETTO, f.replace('_telefono.webp', coda)), { force: true });
  }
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
const PAGINA = {
  'index.html': `<!doctype html><html lang="it"><head><meta charset="utf-8"><title>Prova</title>
<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,viewport-fit=cover"><link rel="stylesheet" href="pagina.css"></head>
<body><canvas id="canvas" tabindex="0"></canvas><script src="programmi.js"></script><script src="index.js"></script><script src="pagina.js"></script></body></html>`,
  // quello vero della pagina di tornil.it
  'programmi.js': fs.readFileSync(path.join(REPO, 'strumenti/web/programmi.js'), 'utf8'),
  'pagina.css': 'html,body{margin:0;height:100%;overflow:hidden;background:#0a1216}canvas{display:block;outline:none;touch-action:none}',
  // ciò che la pagina vera offre al gioco, con la tacca che decide la prova
  'pagina.js': `window.auroraPagina = { margini: () => window.__tacca, densita: () => devicePixelRatio, esci: () => { window.__uscite++; }, inHome: false,
  pacchetti: () => '{}' };   // qui il gioco è intero: niente da scaricare
window.__sonda = { prendi: () => window.__ordini.length ? window.__ordini.shift() : '', stato: t => { window.__stato = JSON.parse(t); } };
new Engine({ executable: 'index', args: new URLSearchParams(location.search).has('diretto') ? ['--', '--scena=menu'] : [], canvas: document.getElementById('canvas'), canvasResizePolicy: 2, focusCanvas: true, experimentalVK: true,
  ensureCrossOriginIsolationHeaders: false }).startGame().catch(e => console.error('avvio: ' + e));`,
  // per ascoltare ciò che va agli altoparlanti
  'presa.js': `registerProcessor("presa",class extends AudioWorkletProcessor{process(i){const c=i[0][0];this.port.postMessage([currentTime,c?c.slice(0):new Float32Array(128)]);return true}})`,
};
function servi(isolato) {
  const s = http.createServer((rq, rs) => {
    const via = decodeURIComponent(rq.url.split('?')[0]);
    const testa = { 'Cache-Control': 'no-store', 'Content-Security-Policy': CSP };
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
    // il menu chiede se c'è lo studio: chi prova non è l'autore (204: niente studio, e niente errore in console)
    if (via.endsWith('/studio/')) { rs.writeHead(204, testa); rs.end(); return; }
    const nome = via === VIA ? 'index.html' : path.basename(via);
    if (via.startsWith(VIA) && PAGINA[nome]) { rs.writeHead(200, { ...testa, 'Content-Type': TIPI[path.extname(nome)] || 'text/css' }); rs.end(PAGINA[nome]); return; }
    const f = via.startsWith(VIA) ? path.join(USCITA, nome) : '';
    if (!fs.existsSync(f)) { rs.writeHead(404, testa); rs.end(); return; }
    rs.writeHead(200, { ...testa, 'Content-Type': TIPI[path.extname(f)] || 'application/octet-stream', 'Content-Length': fs.statSync(f).size });
    fs.createReadStream(f).pipe(rs);
  });
  return new Promise(ok => s.listen(0, '127.0.0.1', () => ok({ s, url: `http://127.0.0.1:${s.address().port}${VIA}` })));
}

// ------------------------------------------------------------------ nel browser, prima che il gioco parta
function aggancia() {
  window.__ordini = []; window.__stato = null; window.__ctx = []; window.__wasm = []; window.__fuoco = []; window.__presa = [];
  window.__uscite = 0; window.__vibra = []; window.__blocchi = [];
  window.__tacca = { sinistra: 0, alto: 0, destra: 0, basso: 0 };
  // un controller finto, con la forma di quelli veri (mappa «standard»)
  window.__pad = null;
  Navigator.prototype.getGamepads = () => [window.__pad];
  window.__collega = (id, si = true) => {
    const e = new Event(si ? 'gamepadconnected' : 'gamepaddisconnected');
    window.__pad ??= { index: 0, id, mapping: 'standard', connected: true, axes: [0, 0, 0, 0],
      buttons: Array.from({ length: 17 }, () => ({ pressed: false, touched: false, value: 0 })),
      vibrationActuator: { playEffect: (tipo, come) => { window.__vibra.push({ tipo, ...come }); return Promise.resolve('complete'); } } };
    e.gamepad = window.__pad;
    if (!si) window.__pad = null;
    window.dispatchEvent(e);
  };
  if (navigator.wakeLock) {
    const chiedi = WakeLock.prototype.request;
    WakeLock.prototype.request = function (...a) { window.__blocchi.push(a[0]); return chiedi.apply(this, a); };
  }
  // ogni AudioContext, e una presa su tutto ciò che va agli altoparlanti
  const AC = window.AudioContext;
  const collega = AudioNode.prototype.connect;
  window.AudioContext = class extends AC {
    constructor(o) {
      super(o);
      window.__ctx.push(this);
      this.__somma = this.createGain();
      this.audioWorklet.addModule('presa.js').then(() => {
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
  // i programmi della scheda grafica, col momento in cui nascono: in volo ognuno è uno scatto. Il nome sono i suoi valori e le sue opzioni
  window.__programmi = [];
  const gl = WebGL2RenderingContext.prototype, testi = new WeakMap(), pezzi = new WeakMap();
  const sorgente = gl.shaderSource, attacca = gl.attachShader, lega = gl.linkProgram;
  gl.shaderSource = function (o, t) { testi.set(o, t); return sorgente.call(this, o, t); };
  gl.attachShader = function (p, o) { pezzi.set(p, [...(pezzi.get(p) || []), testi.get(o) || '']); return attacca.call(this, p, o); };
  gl.linkProgram = function (p) {
    const t = (pezzi.get(p) || []).join('\n');
    const valori = [...new Set(t.match(/\bm_[a-z_0-9]+/g) || [])].slice(0, 5).join(' ');
    const opzioni = [...new Set([...t.matchAll(/^#define ([A-Z][A-Z_0-9]+)\s*(?:true)?$/gm)].map(x => x[1]))].join(' ');
    if (t.length < 200 && t.includes('void main() {}')) { vuoti.add(p); window.__vuoti.quanti++; }
    window.__programmi.push({ ms: Math.round(performance.now()), valori, opzioni, lungo: t.length });
    return lega.call(this, p);
  };
  // i programmi che programmi.js svuota perché Godot non li usa: se uno disegnasse, qualcosa sullo schermo mancherebbe
  const vuoti = new WeakSet(), usa = gl.useProgram;
  let vuoto = false;
  window.__vuoti = { quanti: 0, disegni: 0 };
  gl.useProgram = function (p) { vuoto = !!p && vuoti.has(p); return usa.call(this, p); };
  for (const n of ['drawArrays', 'drawElements', 'drawArraysInstanced', 'drawElementsInstanced']) {
    const disegna = gl[n];
    gl[n] = function (...a) { if (vuoto) window.__vuoti.disegni++; return disegna.apply(this, a); };
  }
  // quanto il gioco sta fermo ad aspettare che un programma sia pronto
  window.__compila = 0;
  for (const n of ['compileShader', 'linkProgram', 'getProgramParameter', 'getShaderParameter', 'getUniformLocation', 'getUniformBlockIndex']) {
    const vera = gl[n];
    gl[n] = function (...a) { const da = performance.now(); try { return vera.apply(this, a); } finally { window.__compila += performance.now() - da; } };
  }
  // dove e quando il gioco chiede la tastiera: Safari la apre solo se è dentro un tocco
  const fuoco = HTMLElement.prototype.focus;
  HTMLInputElement.prototype.focus = function (...a) { window.__fuoco.push({ tipo: this.type, evento: window.event?.type || '' }); return fuoco.apply(this, a); };
}

// ------------------------------------------------------------------ misure del suono
function fft(re, im) {
  const N = re.length;
  for (let i = 1, j = 0; i < N; i++) { let b = N >> 1; for (; j & b; b >>= 1) j ^= b; j ^= b; if (i < j) { [re[i], re[j]] = [re[j], re[i]]; [im[i], im[j]] = [im[j], im[i]]; } }
  for (let l = 2; l <= N; l <<= 1) {
    const a = -2 * Math.PI / l;
    for (let i = 0; i < N; i += l) for (let k = 0; k < l / 2; k++) {
      const c = Math.cos(a * k), s = Math.sin(a * k), p = i + k, q = p + l / 2;
      const tr = re[q] * c - im[q] * s, ti = re[q] * s + im[q] * c;
      re[q] = re[p] - tr; im[q] = im[p] - ti; re[p] += tr; im[p] += ti;
    }
  }
}
/// «nessun fischio fisso» (Davide, 17/12): una riga stretta fra 1,2 e 9 kHz, 20 dB sopra ciò che le sta attorno e oltre
/// −55 dB, che resta alla stessa altezza; torna il tratto più lungo, in secondi, e la sua frequenza
function fischio(x, hz) {
  const N = 4096, passo = N / 2, da = Math.ceil(1200 * N / hz), a = Math.floor(9000 * N / hz);
  const re = new Float64Array(N), im = new Float64Array(N), p = new Float64Array(N / 2);
  const w = Float64Array.from({ length: N }, (_, i) => 0.5 - 0.5 * Math.cos(2 * Math.PI * i / N));
  const soglia = (0.0018 * N / 4) ** 2;
  let prima = new Map(), giri = 0, dove = 0;
  for (let s = 0; s + N <= x.length; s += passo) {
    for (let i = 0; i < N; i++) { re[i] = x[s + i] * w[i]; im[i] = 0; }
    fft(re, im);
    for (let i = 0; i < N / 2; i++) p[i] = re[i] * re[i] + im[i] * im[i];
    const ora = new Map();
    for (let i = da; i <= a; i++) {
      if (p[i] < soglia || p[i] < p[i - 1] || p[i] < p[i + 1]) continue;
      if (p[i] < 100 * p.slice(i - 24, i + 25).sort()[24]) continue;
      const n = 1 + Math.max(prima.get(i - 1) || 0, prima.get(i) || 0, prima.get(i + 1) || 0);
      ora.set(i, n);
      if (n > giri) { giri = n; dove = i; }
    }
    prima = ora;
  }
  return { secondi: +(giri * passo / hz).toFixed(2), hz: Math.round(dove * hz / N) };
}
function spettro(x, hz) {
  const N = 4096, re = new Float64Array(N), im = new Float64Array(N), pot = new Float64Array(N / 2);
  let giri = 0, w2 = 0;
  const w = Float64Array.from({ length: N }, (_, i) => 0.5 - 0.5 * Math.cos(2 * Math.PI * i / N));
  for (const v of w) w2 += v * v;
  for (let da = 0; da + N <= x.length; da += N / 2, giri++) {
    for (let i = 0; i < N; i++) { re[i] = x[da + i] * w[i]; im[i] = 0; }
    fft(re, im);
    for (let i = 0; i < N / 2; i++) pot[i] += (re[i] * re[i] + im[i] * im[i]);
  }
  const db = v => +(10 * Math.log10(v + 1e-12)).toFixed(1);
  const banda = (a, b) => { let s = 0; for (let i = Math.ceil(a * N / hz); i < Math.min(N / 2, b * N / hz); i++) s += pot[i]; return db(2 * s / (Math.max(1, giri) * N * w2)); };
  let picco = 0, q = 0;
  for (const v of x) { picco = Math.max(picco, Math.abs(v)); q += v * v; }
  return { tutto: db(q / Math.max(1, x.length)), bassi: banda(30, 300), medi: banda(600, 2000), alti: banda(6000, 16000), picco: +(20 * Math.log10(picco + 1e-9)).toFixed(1) };
}

// ------------------------------------------------------------------ il browser
/// quanti programmi (non vuoti) possono nascere in volo: uno, quello dei nastri di fumo, che il passo «scie» dell'attesa mostra senza che
/// disegnino niente (lo corregge il lavoro sugli effetti: poi 0)
const NATI_IN_VOLO = 1;
let browser = null;
const server = [];
const esterne = new Set();

const SAFARI = 'AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0';
/// tacca = [sinistra, alto, destra, basso] in piedi e di lato
const FORMATI = {
  iphone: { viewport: { width: 390, height: 844 }, tacca: { piedi: [0, 59, 0, 34], lato: [59, 0, 59, 21] }, ua: `Mozilla/5.0 (iPhone; CPU iPhone OS 26_0 like Mac OS X) ${SAFARI} Mobile/15E148 Safari/604.1` },
  // Safari su iPad si presenta come un Mac: lo tradiscono solo le dita
  ipad: { viewport: { width: 1180, height: 820 }, tacca: { piedi: [0, 24, 0, 20], lato: [0, 24, 0, 20] }, ua: `Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) ${SAFARI} Safari/605.1.15` },
  computer: { viewport: { width: 1440, height: 900 } },
};
const tacca_di = (f, w, h) => { const [sinistra, alto, destra, basso] = f.tacca?.[w > h ? 'lato' : 'piedi'] || [0, 0, 0, 0]; return { sinistra, alto, destra, basso }; };

/// `diretto` salta le schermate di caricamento (qui, senza scheda grafica, durano un minuto e mezzo): le guardano i giri iphone e volo
async function apri(url, formato, nome, { viewport = FORMATI[formato].viewport, diretto = false } = {}) {
  const f = FORMATI[formato], telefono = formato !== 'computer';
  const c = await browser.newContext(telefono
    ? { viewport, deviceScaleFactor: 2, isMobile: true, hasTouch: true, locale: 'it-IT', userAgent: f.ua }
    : { viewport, locale: 'it-IT' });
  await c.addInitScript(aggancia);
  await c.addInitScript(([t, dita, iphone]) => {
    window.__tacca = t;
    if (dita) Object.defineProperty(Navigator.prototype, 'maxTouchPoints', { get: () => 5 });
    // Safari su iPhone non offre lo schermo intero alle pagine
    if (iphone) for (const n of ['fullscreenEnabled', 'webkitFullscreenEnabled']) Object.defineProperty(Document.prototype, n, { get: () => undefined });
  }, [tacca_di(f, viewport.width, viewport.height), telefono, formato === 'iphone']);
  const p = await c.newPage();
  const g = { c, p, nome, telefono, f, errori: [], avvisi: [], cdp: await c.newCDPSession(p) };
  const registro = fs.createWriteStream(path.join(LAVORO, `console-${nome}.log`));
  p.on('console', m => {
    registro.write(`[${m.type()}] ${m.text()}\n`);
    // Godot scrive nella console degli errori anche i suoi avvisi («WARNING: …», e la riga «at: …» che lo segue): restano annotati a parte
    const avviso = /^WARNING:/.test(m.text()) || (g.era_avviso && /^\s+at: /.test(m.text()));
    g.era_avviso = avviso;
    if (m.type() === 'error') (avviso ? g.avvisi : g.errori).push(m.text());
    if (m.type() === 'warning') g.avvisi.push(m.text());
  });
  p.on('pageerror', e => { registro.write('[pageerror] ' + e.stack + '\n'); g.errori.push(String(e)); });
  p.on('request', r => { const u = r.url(); if (!/^(http:\/\/127\.0\.0\.1[:/]|blob:|data:)/.test(u)) esterne.add(u); });
  await p.goto(url + (diretto ? '?diretto' : ''), { waitUntil: 'commit' });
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
    // uno script che non si compila non guarisce aspettando
    const rotto = g.errori.findIndex(e => /SCRIPT ERROR|Failed to load script/.test(e));
    if (rotto >= 0) throw new Error(`${g.nome}: aspettando «${cosa}», ${g.errori.slice(rotto, rotto + 2).join(' ')}`);
    await pausa(100);
  }
  throw new Error(`${g.nome}: non succede «${cosa}» (ultimo stato ${JSON.stringify(s).slice(0, 400)})`);
}
async function pronto(g) {
  await aspetta(g, 'menu con l’hangar', s => s.scena === 'menu' && s.hangar_pronto && s.posti.vola && !s.attesa, 280000);
  g.al_menu = Math.round(await js(g, () => performance.now()));
  await fotogrammi(g, 3);
}
/// gira il telefono: la pagina dà subito i margini nuovi, come fa Safari
async function gira(g, width, height) {
  await js(g, t => { window.__tacca = t; }, tacca_di(g.f, width, height));
  await g.p.setViewportSize({ width, height });
}
/// un controller finto: tasti e levette coi numeri della mappa «standard» del browser
const PAD = { giu: 0, destra: 1, sinistra: 2, su: 3, l1: 4, r1: 5, l2: 6, r2: 7, share: 8, start: 9, l3: 10, r3: 11, dsu: 12, dgiu: 13, dsx: 14, ddx: 15 };
const tasto = (g, nome, v) => js(g, ([i, x]) => { Object.assign(window.__pad.buttons[i], { pressed: x > 0.5, value: x }); }, [PAD[nome], v]);
async function premi(g, nome) {
  await tasto(g, nome, 1);
  await fotogrammi(g, 2);
  await tasto(g, nome, 0);
  await fotogrammi(g, 3);
  return stato(g);
}
const leva = (g, asse, v) => js(g, ([i, x]) => { window.__pad.axes[i] = x; }, [asse, v]);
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

/// nel menu la colonna sonora esce davvero dal browser (Davide, 23/12: «non c’è musica»): si ascolta, non si chiede al lettore
async function musica_nel_menu(g) {
  await pausa(1800);
  let picco = -200;
  let quante = 0;
  for (let i = 0; i < 4; i++) {
    const m = (await stato(g)).musica_menu || {};
    quante = m.quante || 0;
    picco = Math.max(picco, m.picco ?? -200);
    await pausa(300);
  }
  const uscita = spettro(...await registra(g, 1500).then(r => [r.x, r.hz])).tutto;
  esito.numeri["musica_menu_" + g.nome] = { bus_dB: +picco.toFixed(1), uscita_dB: uscita };
  prova('nel menu suona la colonna sonora e si sente davvero', quante === 1 && picco > -30 && uscita > -45, `${quante} brano, bus ${picco.toFixed(1)} dB, all’uscita ${uscita} dB`);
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
  const m = tacca_di(g.f, 390, 844);
  prova('i margini della tacca arrivano dalla pagina', JSON.stringify(s.margini) === JSON.stringify([m.sinistra, m.alto, m.destra, m.basso]), JSON.stringify(s.margini));
  prova('su iPhone non c’è il tasto schermo intero, c’è quello per uscire', !!s.posti.esci && !s.posti.intero && s.posti.esci[1] > m.alto + 20, JSON.stringify([s.posti.esci, s.posti.intero]));
  prova('nel browser si usa il profilo «web»', s.profilo === 'web', `profilo «${s.profilo}», web_ios ${s.ios}`);
  esito.numeri.memoria = { wasm_MB: mb(await js(g, () => Math.max(0, ...window.__wasm.map(m => m.buffer.byteLength)))), video_MB: mb(s.memoria_video), ...memoria_del_browser() };
  await ordine(g, { fa: 'tre_d', si: true, scala: 0.75 });
  await foto(g, '01-menu-in-piedi');
  await ordine(g, { fa: 'tre_d', si: false });

  const audio_prima = await js(g, () => window.__ctx.map(c => c.state));
  await tocca(g, 'pilota'); await tocca(g, 'account');   // il conto sta nel libretto del pilota
  const audio_dopo = await js(g, () => window.__ctx.map(c => c.state));
  esito.numeri.audio_al_tocco = { prima: audio_prima, dopo: audio_dopo };
  prova('l’audio parte solo dopo il primo tocco', audio_prima[0] === 'suspended' && audio_dopo[0] === 'running', `${audio_prima} → ${audio_dopo}`);
  await musica_nel_menu(g);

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
  // la tastiera di iPhone copre la pagina senza rimpicciolirla: si vede solo da visualViewport
  await js(g, () => { Object.defineProperty(window, 'visualViewport', { configurable: true, value: { offsetTop: 0, height: innerHeight - 336, scale: 1 } }); });
  await fotogrammi(g, 4);
  s = await stato(g);
  prova('con la tastiera aperta il campo resta in vista', s.posti.password[1] < 844 - 336 && s.posti.password[1] > m.alto, `password a ${Math.round(s.posti.password[1])}`);
  await foto(g, '02-tastiera');
  await js(g, () => { delete window.visualViewport; });
  await fotogrammi(g, 4);
  await tocca(g, 'entra');
  s = await aspetta(g, 'risposta all’accesso', x => x.conto?.errore);
  prova('la chiamata all’account parte e la risposta si legge', richieste.some(r => r.via === '/api/accesso.php' && r.corpo.includes('pilota.finto')), `«${s.conto.errore}»`);
  await foto(g, '02-accesso-in-piedi');
  await tocca(g, 'chiudi');

  // rotazione sul menu
  await ordine(g, { fa: 'tre_d', si: true, scala: 0.3 });
  await gira(g, 844, 390);
  s = await aspetta(g, 'menu di lato', x => x.finestra[0] > x.finestra[1] && x.posti.vola && x.posti.vola[0] > 390);
  prova('girando il telefono il menu si ridispone', s.posti.vola[0] < 844 && s.posti.vola[1] < 390, `VOLA a ${s.posti.vola.slice(0, 2).map(Math.round)}`);
  await foto(g, '03-menu-di-lato');
  await gira(g, 390, 844);
  await aspetta(g, 'di nuovo in piedi', x => x.finestra[0] < x.finestra[1]);

  // salvataggio dopo il ricaricamento
  await ordine(g, { fa: 'tre_d', si: false });
  await ordine(g, { fa: 'impostazione', voce: 'gioco/difficolta', valore: 'difficile' });
  await ordine(g, { fa: 'pilota', nome: 'Prova Web', nominativo: 'FINTO' });
  await aspetta(g, 'scritto', x => x.difficolta === 'difficile' && x.pilota === 'Prova Web');
  // Godot scrive in IndexedDB dopo, a pezzi fra un fotogramma e l'altro. I due file c'erano già: si aspetta che dentro ci sia il nuovo
  const scritto = Date.now();
  let chiavi = [], dentro = false;
  while (Date.now() - scritto < 30000 && !dentro) {
    await pausa(250);
    [chiavi, dentro] = await js(g, () => new Promise(ok => {
      const r = indexedDB.open('/userfs');
      r.onerror = () => ok([[], false]);
      r.onsuccess = () => {
        const chiavi = [], attese = { 'carriera.json': 'Prova Web', 'impostazioni.cfg': 'difficile' };
        let trovate = 0;
        const c = r.result.transaction('FILE_DATA').objectStore('FILE_DATA').openCursor();
        c.onerror = () => ok([chiavi, false]);
        c.onsuccess = () => {
          const q = c.result;
          if (!q) return ok([chiavi, trovate === 2]);
          if (/\.(cfg|json)$/.test(q.key)) chiavi.push(q.key);
          const atteso = attese[String(q.key).split('/').pop()];
          if (atteso && q.value.contents && new TextDecoder().decode(q.value.contents).includes(atteso)) trovate++;
          q.continue();
        };
      };
    }));
  }
  prova('impostazioni e carriera arrivano nella memoria del browser', dentro, `${chiavi.map(k => k.split('/').pop())} dopo ${Date.now() - scritto} ms`);
  esito.numeri.in_indexeddb = { file: chiavi, dopo_ms: Date.now() - scritto };
  await g.p.reload({ waitUntil: 'commit' });
  await pronto(g);
  s = await stato(g);
  esito.numeri.al_menu_seconda_volta_ms = g.al_menu;
  // i programmi della scheda grafica della prima volta, alla seconda, sono pronti prima che il gioco li chieda (programmi.js)
  const pg = esito.numeri.programmi_in_anticipo = await js(g, () => window.auroraProgrammi || {});
  prova('alla seconda apertura il gioco trova pronti i suoi programmi', pg.usati >= 15 && pg.nuovi === 0 && !pg.guasto, JSON.stringify(pg));
  await ordine(g, { fa: 'tre_d', si: true, scala: 0.5 });
  await fotogrammi(g, 3);
  await foto(g, '03-menu-seconda-volta');
  await ordine(g, { fa: 'tre_d', si: false });
  prova('impostazioni e carriera restano dopo il ricaricamento', s.difficolta === 'difficile' && s.pilota === 'Prova Web', `${s.difficolta}, «${s.pilota}»`);

  return g;
}

/// iPhone: dal menu al volo con due dita, pausa, telefono girato, e poi il menu in giapponese
async function prova_volo(url) {
  const g = await apri(url, 'iphone', 'volo');
  await ordine(g, { fa: 'tre_d', si: false });
  await volo(g);
  let s;

  // giapponese
  await ordine(g, { fa: 'tre_d', si: false });
  await ordine(g, { fa: 'vai', scena: 'menu' });
  await ordine(g, { fa: 'impostazione', voce: 'gioco/lingua', valore: 'ja' });
  s = await aspetta(g, 'menu in giapponese', x => x.scena === 'menu' && x.hangar_pronto && x.lingua === 'ja' && x.posti.vola);
  prova('in giapponese nessun carattere mancante nel menu', s.mancanti === '', s.mancanti);
  prova('le frasi già composte dell’HUD si traducono', s.frase_hud !== 'BOMBERS', `«BOMBERS» → «${s.frase_hud}»`);
  await ordine(g, { fa: 'tre_d', si: true, scala: 0.3 }); // l'hangar torna in foto
  await fotogrammi(g, 3);
  await foto(g, '08-menu-giapponese');
  await ordine(g, { fa: 'tre_d', si: false });
  await tocca(g, 'pilota'); await tocca(g, 'account');   // il conto sta nel libretto del pilota
  s = await stato(g);
  prova('in giapponese nessun carattere mancante nell’account', s.mancanti === '', s.mancanti);
  await foto(g, '09-accesso-giapponese');
  return g;
}

async function volo(g) {
  await ordine(g, { fa: 'tre_d', si: true, scala: 0.15 });
  await tocca(g, 'vola');
  const da = Date.now(), al_menu = await js(g, () => Math.round(window.__compila));
  let s = await aspetta(g, 'in volo o al briefing', x => x.scena === 'volo' || x.scena === 'briefing', 280000);   // prima si prepara la missione
  await ordine(g, { fa: 'tempi' });
  esito.numeri.attesa = (await aspetta(g, 'i tempi dell’attesa', x => x.tempi.length > 0)).tempi;
  esito.numeri.compila_ms = { fino_al_menu: al_menu, attesa: await js(g, () => Math.round(window.__compila)) - al_menu };
  esito.numeri.apertura = { menu_s: +(g.al_menu / 1000).toFixed(1), prima_missione_s: +((Date.now() - da) / 1000).toFixed(1) };
  if (s.scena === 'briefing') await ordine(g, { fa: 'vai', scena: 'volo' });
  s = await aspetta(g, 'in volo coi comandi', x => x.volo, 60000);
  prova('in volo le nuvole si caricano', s.nuvole === true);
  const gia_pronti = await js(g, () => window.__programmi.length);
  if (s.filmato) {
    await foto(g, '04-filmato');
    let tocchi = 0;     // i primi sei decimi (di gioco) non si saltano
    while (s.filmato && tocchi++ < 12) {
      await g.p.touchscreen.tap(195, 500);
      await fotogrammi(g, 3);
      s = await stato(g);
    }
    prova('un tocco salta il filmato d’apertura', !s.filmato, `${tocchi} tocchi`);
  }
  s = await aspetta(g, 'i comandi a tocco', x => x.posti.turbo && x.posti.pausa);
  const [tx, ty] = s.posti.turbo;
  const cdp = await g.c.newCDPSession(g.p);
  const dita = (tipo, punti) => cdp.send('Input.dispatchTouchEvent', { type: tipo, touchPoints: punti.map(([x, y, id]) => ({ x, y, id })) });
  const sx = 110, sy = s.finestra[1] / 3 * 0.62;
  await dita('touchStart', [[sx, sy, 1]]);
  await dita('touchStart', [[sx, sy, 1], [tx, ty, 2]]);
  await dita('touchMove', [[sx + 55, sy - 45, 1], [tx, ty, 2]]);
  await fotogrammi(g, 6);
  s = await stato(g);
  const v = s.volo;
  prova('due dita insieme: leva e TURBO', v.stick && v.rollio > 0.2 && Math.abs(v.beccheggio) > 0.1 && v.turbo,
    `rollio ${v.rollio.toFixed(2)} beccheggio ${v.beccheggio.toFixed(2)} turbo ${v.turbo}`);
  await foto(g, '04-volo-due-dita');
  await dita('touchEnd', [[tx, ty, 2]]);     // Chromium vuole qui il dito che si alza, non quelli che restano
  await fotogrammi(g, 6);
  s = await stato(g);
  prova('lasciato TURBO, l’altro dito tiene la leva', !s.volo.turbo && s.volo.rollio > 0.2, `turbo ${s.volo.turbo}, rollio ${s.volo.rollio.toFixed(2)}`);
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
  // la colonna sonora parte davvero anche nel browser (pacchetto scaricato, audio sbloccato) e alla radio non sparisce
  let picco = -200, piu_giu = 0;
  for (let i = 0; i < 6; i++) {
    const musica = (await stato(g)).musica || {};
    if (musica.suona && !musica.muto) picco = Math.max(picco, musica.picco);
    piu_giu = Math.min(piu_giu, musica.abbassa_db || 0);
    await pausa(500);
  }
  esito.numeri.musica_in_volo = { picco_dB: +picco.toFixed(1), abbassa_dB: +piu_giu.toFixed(1) };
  prova('in volo suona la colonna sonora', picco > -32, `picco del bus musica ${picco.toFixed(1)} dB`);
  prova('sotto le voci la musica resta', piu_giu >= -12.5, `scende di ${piu_giu.toFixed(1)} dB`);
  await tocca(g, 'pausa');
  s = await aspetta(g, 'pausa', x => x.pausa && x.posti.riprendi);
  prova('il tasto pausa ferma il gioco', s.pausa);
  await foto(g, '05-pausa-in-piedi');
  await gira(g, 844, 390);
  s = await aspetta(g, 'pausa di lato', x => x.finestra[0] > x.finestra[1] && x.posti.riprendi && x.posti.riprendi[1] < 390);
  prova('girando in pausa i tasti restano sullo schermo', s.posti.riprendi[0] < 844 && s.posti.riprendi[1] < 390);
  await foto(g, '06-pausa-di-lato');
  await tocca(g, 'riprendi');
  s = await aspetta(g, 'ripresa', x => !x.pausa);
  s = await aspetta(g, 'HUD di lato', x => x.posti.pausa && x.posti.pausa[0] > 390);
  prova('riprende e l’HUD sta nello schermo di lato, fuori dalla tacca', s.posti.pausa[0] + 22 <= 844 - 59 + 1 && s.posti.turbo[1] < 390 - 21, JSON.stringify(s.posti.pausa));
  await foto(g, '07-volo-di-lato');
  const larga = s.carta.larga;
  await tocca(g, 'carta');
  s = await aspetta(g, 'mappa ingrandita', x => x.carta.grande && x.carta.larga > larga * 1.4);
  prova('un tocco sulla mappa la ingrandisce, e resta nello schermo', s.posti.carta[0] + s.carta.larga / 2 <= 844 - 59 + 1 && !s.pausa,
    `${Math.round(larga)} → ${Math.round(s.carta.larga)} punti`);
  await foto(g, '08-mappa-ingrandita');
  await tocca(g, 'carta');
  s = await aspetta(g, 'mappa piccola', x => !x.carta.grande && x.carta.larga < larga * 1.05);
  await gira(g, 390, 844);
  await aspetta(g, 'in piedi', x => x.finestra[0] < x.finestra[1]);
  const nuovi = await js(g, n => window.__programmi.slice(n).filter(x => x.lungo > 200), gia_pronti);     // quelli vuoti non costano
  esito.numeri.programmi = { pronti: gia_pronti, in_volo: nuovi };
  prova('in volo la scheda grafica non deve preparare altro', nuovi.length <= NATI_IN_VOLO,
    `${gia_pronti} programmi pronti prima, ${nuovi.length} nati volando${nuovi.map(n => `\n         ${n.valori || '(ossa)'}`).join('')}`);
  const vuoti = esito.numeri.vuoti = await js(g, () => window.__vuoti);
  prova('i programmi svuotati dalla pagina ci sono e non disegnano mai', vuoti.quanti > 50 && vuoti.disegni === 0, `${vuoti.quanti} vuoti, ${vuoti.disegni} disegni`);
}

/// iPad: Safari dice «Macintosh», il gioco deve capire che è un tablet
async function prova_ipad(url) {
  const g = await apri(url, 'ipad', 'ipad', { diretto: true });
  let s = await stato(g);
  prova('l’iPad che si dice Mac è riconosciuto', s.ipad && s.profilo === 'web', `ipad ${s.ipad}, profilo ${s.profilo}`);
  await ordine(g, { fa: 'tre_d', si: true, scala: 0.5 });
  await foto(g, '20-ipad-menu');
  await ordine(g, { fa: 'tre_d', si: false });
  await gira(g, 820, 1180);
  s = await aspetta(g, 'iPad in piedi', x => x.finestra[0] < x.finestra[1] && x.posti.vola && x.posti.vola[0] < 820);
  await tocca(g, 'esci');
  prova('il tasto in alto torna al Portale', await js(g, () => window.__uscite) === 1);
  return g;
}

/// tutto il gioco senza mai toccare lo schermo: iPhone di lato con un DualSense
async function prova_controller(url) {
  const g = await apri(url, 'iphone', 'controller', { viewport: { width: 844, height: 390 }, diretto: true });
  await ordine(g, { fa: 'tre_d', si: false });
  await fotogrammi(g, 2);
  await js(g, () => window.__collega('DualSense Wireless Controller Extended Gamepad'));
  await fotogrammi(g, 2);
  let s = await stato(g);
  prova('il controller si vede appena si collega', s.controller === 1);
  prova('ed è riconosciuto come PlayStation', s.marca === 0, `marca ${s.marca}`);
  // menu → impostazioni (guida dei tasti) → indietro → hangar → campagna → volo
  // i tasti stanno in fila e in alto: la croce li cerca nelle quattro direzioni, come fa il pollice
  const vai_a = async (nome) => {
    for (const verso of ['dsu', 'ddx', 'dgiu', 'dsx']) {
      for (let i = 0; i < 4; i++) {
        s = await stato(g);
        if (s.fuoco === nome) return true;
        await premi(g, verso);
      }
    }
    s = await stato(g);
    return s.fuoco === nome;
  };
  await premi(g, 'dsx');
  prova('la croce arriva alle impostazioni', await vai_a('impostazioni'), s.fuoco);
  s = await premi(g, 'giu');
  prova('✕ apre le impostazioni', s.sopra === 'SchedaImpostazioni', s.sopra);
  await premi(g, 'r1');
  await premi(g, 'ddx');
  for (let i = 0; i < 7; i++) await premi(g, 'dgiu');
  await foto(g, '30-controller-guida');
  s = await premi(g, 'destra');
  prova('○ chiude', s.sopra === '', s.sopra);
  prova('la croce arriva all’hangar', await vai_a('hangar'), s.fuoco);
  s = await premi(g, 'giu');
  prova('✕ entra nell’hangar', s.pagina === 'hangar');
  s = await premi(g, 'destra');
  prova('○ torna alla casa', s.pagina === 'casa');
  prova('la croce arriva alla campagna', await vai_a('campagna'), s.fuoco);
  s = await premi(g, 'giu');
  prova('✕ apre la campagna', s.sopra === 'SchermoCampagna', s.sopra);
  await premi(g, 'l1');
  await premi(g, 'r1');
  await foto(g, '31-controller-campagna');
  await ordine(g, { fa: 'tre_d', si: true, scala: 0.15 });
  await tasto(g, 'start', 1);
  s = await aspetta(g, 'OPTIONS fa partire', x => x.scena !== 'menu', 60000);
  await tasto(g, 'start', 0);
  if (s.scena === 'briefing') {
    await fotogrammi(g, 6);
    await tasto(g, 'giu', 1);
    await fotogrammi(g, 2);
    await tasto(g, 'giu', 0);
    s = await aspetta(g, 'dal briefing al volo', x => x.scena === 'volo' && x.volo, 90000).catch(async e => { await foto(g, '32-controller-briefing'); throw e; });
  }
  s = await aspetta(g, 'in volo', x => x.volo, 60000);
  if (s.filmato) {
    // i primi sei decimi (di gioco) non si saltano, e qui i fotogrammi sono pochi: si preme finché serve, come farebbe una persona
    let colpi = 0;
    while (s.filmato && colpi++ < 12) s = await premi(g, 'giu');
    prova('un tasto del controller salta il filmato', !s.filmato, `${colpi} pressioni`);
  }
  await leva(g, 0, 1); await leva(g, 1, 1);
  await fotogrammi(g, 4);
  s = await stato(g);
  prova('la levetta sinistra pilota', s.volo.rollio > 0.9 && Math.abs(s.volo.beccheggio) > 0.9, `rollio ${s.volo.rollio}, beccheggio ${s.volo.beccheggio}`);
  prova('col controller i pulsanti a tocco non ci sono', !s.posti.fuoco && s.volo.dispositivo === 'controller');
  await leva(g, 0, 0); await leva(g, 1, 0);
  const gas = s.volo.manetta;
  await leva(g, 3, 1);
  await fotogrammi(g, 8);
  await leva(g, 3, 0);
  await tasto(g, 'r1', 1); await tasto(g, 'r2', 1);
  await fotogrammi(g, 6);
  s = await stato(g);
  prova('levetta destra: meno motore', s.volo.manetta < gas, `${gas} → ${s.volo.manetta}`);
  prova('R1 spara e R2 dà la spinta', s.volo.fuoco && s.volo.turbo);
  await foto(g, '33-controller-volo');
  for (let i = 0; i < 40 && !(await js(g, () => window.__vibra.length)); i++) await fotogrammi(g, 2);
  const v = await js(g, () => window.__vibra);
  prova('sparando il controller vibra', v.length > 0 && v[0].tipo === 'dual-rumble', JSON.stringify(v[0] || null));
  await tasto(g, 'r1', 0); await tasto(g, 'r2', 0);
  prova('in volo si chiede di tenere acceso lo schermo', (await js(g, () => window.__blocchi)).includes('screen'));
  s = await premi(g, 'start');
  prova('OPTIONS mette in pausa', s.pausa);
  s = await premi(g, 'destra');
  prova('○ riprende', !s.pausa);
  await js(g, () => window.__collega('', false));
  s = await aspetta(g, 'pausa quando il controller si spegne', x => x.pausa);
  prova('se il controller si spegne il volo va in pausa', s.pausa);
  await tocca(g, 'riprendi');
  s = await aspetta(g, 'si riprende col dito', x => !x.pausa && x.posti.fuoco);
  prova('e tornano i pulsanti a tocco', !!s.posti.fuoco);
  // altra app o telefono bloccato
  await js(g, () => { Object.defineProperty(document, 'hidden', { configurable: true, get: () => true }); document.dispatchEvent(new Event('visibilitychange')); });
  s = await aspetta(g, 'pausa con la pagina nascosta', x => x.pausa);
  prova('se si cambia app il volo va in pausa', s.pausa);
  return g;
}

function chiudi_con_errori(g) {
  // Non conta il 401, che è la risposta voluta del sito finto. Gli avvisi («manca il modello di …») restano annotati in esito.json.
  const aerei_mancanti = [...new Set(g.avvisi.join('\n').match(/manca il modello di «[^»]+»/g) || [])];
  if (aerei_mancanti.length) esito.numeri['modelli_mancanti_' + g.nome] = aerei_mancanti;
  const veri = [...new Set(g.errori)].filter(e => !/status of 401/.test(e));
  prova(`${g.nome}: nessun errore in console`, veri.length === 0, veri.slice(0, 6).map(e => e.slice(0, 160)).join(' | '));
  esito.numeri['avvisi_console_' + g.nome] = [...new Set(g.avvisi)].filter(a => !/^\s+at: /.test(a)).slice(0, 12);
}

// ------------------------------------------------------------------ tutto
async function tutto() {
    fs.mkdirSync(FOTO, { recursive: true });
  if (!fs.existsSync(path.join(MODELLI, '4.8.stable', CON_THREAD ? 'web_release.zip' : 'web_nothreads_release.zip')))
    throw Object.assign(new Error('mancano i modelli di esportazione web in ' + MODELLI), { nonprovato: true });
  const require = createRequire(import.meta.url);
  const { chromium } = require('playwright');
  if (!process.argv.includes('--usa-pacchetto')) {
    dico('copia del progetto e importazione');
    prepara();
    godot('importa', ['--headless', '--path', PROGETTO, '--import'], 900000);
    dico('esportazione web' + (CON_THREAD ? ' con thread' : ' senza thread'));
    esporta(USCITA);
    dico('pacchetto', mb(fs.statSync(path.join(USCITA, 'index.pck')).size), 'MB');
  }
  if (process.argv.includes('--solo-pacchetto')) return;
  const semplice = await servi(false), isolato = await servi(true);
  server.push(semplice.s, isolato.s);
  browser = await chromium.launch({
    args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--autoplay-policy=document-user-activation-required', '--no-proxy-server'],
    ignoreDefaultArgs: ['--autoplay-policy=no-user-gesture-required'],
  });

  const url = CON_THREAD ? isolato.url : semplice.url;
  for (const [nome, giro] of [['iphone', prova_telefono], ['volo', prova_volo], ['ipad', prova_ipad], ['controller', prova_controller], ['computer', prova_computer], ['seconda', prova_seconda], ['suoni', prova_suoni]]) {
    if (!GIRI.includes(nome)) continue;
    dico(nome);
    const g = await giro(url);
    chiudi_con_errori(g);
    await g.c.close();
  }
  if (GIRI.includes('audio')) await prova_audio(isolato.url);
  prova('nessuna richiesta fuori da 127.0.0.1', esterne.size === 0, [...esterne].slice(0, 3).join(' '));
}

/// ciò che esce davvero dal browser, schermata per schermata, sul formato iPhone (Davide, 23/12: musica ovunque, niente
/// fischi): le registrazioni restano in LAVORO/suoni, per ascoltarle
async function prova_suoni(url) {
  const g = await apri(url, 'iphone', 'suoni', { diretto: true });
  await ordine(g, { fa: 'tre_d', si: false });
  await g.p.touchscreen.tap(5, 420);   // il primo tocco accende l'audio
  const dir = path.join(LAVORO, 'suoni');
  fs.mkdirSync(dir, { recursive: true });
  const ascolta = async (nome, ms) => {
    await pausa(2500);
    const r = await registra(g, ms), x = Float32Array.from(r.x);
    fs.writeFileSync(path.join(dir, `${nome}-${r.hz}.f32`), Buffer.from(x.buffer));
    const s = spettro(x, r.hz), f = fischio(x, r.hz);
    esito.numeri['suoni_' + nome] = { ...s, fischio: f };
    prova(`${nome}: si sente`, s.tutto > -45, `${s.tutto} dB`);
    prova(`${nome}: nessun fischio fisso`, f.secondi < 3, `${f.secondi} s a ${f.hz} Hz`);
    return { x, hz: r.hz };
  };
  const m = await ascolta('menu', 10000);
  const finto = m.x.map((v, i) => v + 0.03 * Math.sin(2 * Math.PI * 3000 * i / m.hz));
  prova('controprova: un fischio aggiunto si trova', fischio(finto, m.hz).secondi >= 3);
  await ordine(g, { fa: 'vai', scena: 'hangar' });
  await aspetta(g, 'l’hangar', s => s.scena === 'hangar');
  await ascolta('hangar', 8000);
  await ordine(g, { fa: 'vai', scena: 'menu' });
  await aspetta(g, 'il menu', s => s.scena === 'menu' && !s.attesa);
  await ordine(g, { fa: 'gioca', missione: MISSIONI[0] });
  let s = await aspetta(g, 'il briefing', x => x.scena === 'briefing' || x.scena === 'volo', 280000);
  if (s.scena === 'briefing') {
    await ascolta('briefing', 8000);
    await ordine(g, { fa: 'vai', scena: 'volo' });
  }
  s = await aspetta(g, 'in volo coi comandi', x => x.volo, 120000);
  if (s.filmato) await ordine(g, { fa: 'salta' });
  await ascolta('volo', 20000);
  return g;
}

/// una missione dopo l'altra: la seconda prepara solo ciò che non si è ancora visto, e in volo non deve nascere niente lo stesso
async function prova_seconda(url) {
  const g = await apri(url, 'iphone', 'seconda', { viewport: { width: 844, height: 390 } });
  await ordine(g, { fa: 'tre_d', si: true, scala: 0.15 });
  const attese = [];
  for (const m of MISSIONI.slice(0, 2)) {
    await ordine(g, { fa: 'gioca', missione: m });
    await aspetta(g, `il briefing di ${m}`, x => x.scena === 'briefing' || x.scena === 'volo', 200000);
    await ordine(g, { fa: 'tempi' });
    attese.push((await aspetta(g, 'i tempi dell’attesa', x => x.tempi.length > 0)).tempi);
    if (attese.length === 1) { await ordine(g, { fa: 'vai', scena: 'menu' }); await aspetta(g, 'il menu', x => x.scena === 'menu', 60000); }
  }
  const [prima, dopo] = attese.map(t => Math.round(t.reduce((s, x) => s + x[1], 0) / 1000));
  esito.numeri.seconda = { prima_s: prima, dopo_s: dopo, passi: attese[1].slice(0, 12) };
  prova('la seconda missione si prepara in metà tempo', dopo < prima / 2, `${MISSIONI[0]} ${prima} s, ${MISSIONI[1]} ${dopo} s`);
  const al_briefing = await js(g, () => window.__programmi.length);
  await ordine(g, { fa: 'vai', scena: 'volo' });
  let s = await aspetta(g, 'in volo', x => x.volo, 90000);
  const pronti = await js(g, () => window.__programmi.length);
  for (let i = 0; s.filmato && i < 12; i++) { await g.p.touchscreen.tap(420, 200); await fotogrammi(g, 3); s = await stato(g); }
  await new Promise(ok => setTimeout(ok, 20000));
  await foto(g, '13-seconda-missione');
  const nuovi = await js(g, n => window.__programmi.slice(n).filter(x => x.lungo > 200), pronti);
  esito.numeri.seconda.dietro_al_sipario = pronti - al_briefing;
  prova('e in volo la scheda grafica non prepara altro', nuovi.length <= NATI_IN_VOLO, `${pronti - al_briefing} dietro al sipario, ${nuovi.length} volando${nuovi.map(n => `\n         ${n.valori || '(ossa)'}`).join('')}`);
  return g;
}

/// computer: schermo intero, volo con tastiera e mouse, Esc che libera il puntatore
async function prova_computer(url) {
  const g = await apri(url, 'computer', 'computer', { diretto: true });
  let s = await stato(g);
  await foto(g, '10-menu-computer');
  await g.p.mouse.click(5, 5);
  await musica_nel_menu(g);
  await ordine(g, { fa: 'tre_d', si: false });
  await tocca(g, 'intero');
  prova('il tasto apre lo schermo intero', await js(g, () => document.fullscreenElement !== null));
  await tocca(g, 'intero');
  prova('e lo stesso tasto torna alla finestra', await js(g, () => document.fullscreenElement === null));
  await ordine(g, { fa: 'tre_d', si: true, scala: 0.15 });
  await tocca(g, 'vola');
  s = await aspetta(g, 'al briefing', x => x.scena !== 'menu', 60000);
  if (s.scena === 'briefing') await ordine(g, { fa: 'vai', scena: 'volo' });
  s = await aspetta(g, 'in volo', x => x.volo, 60000);
  const tieni = async (...nomi) => { for (const n of nomi) await g.p.keyboard.down(n); await fotogrammi(g, 4); const x = await stato(g); for (const n of nomi) await g.p.keyboard.up(n); return x; };
  let colpi = 0;
  while (s.filmato && colpi++ < 12) { await tieni('Space'); await fotogrammi(g, 2); s = await stato(g); }
  prova('un tasto salta il filmato', !s.filmato, `${colpi} pressioni`);
  s = await tieni('ArrowRight', 'Space');
  prova('tastiera: si vira e si spara', s.volo.rollio > 0.5 && s.volo.fuoco, `rollio ${s.volo.rollio}, fuoco ${s.volo.fuoco}`);
  await g.p.mouse.click(700, 450);
  await fotogrammi(g, 4);
  prova('il clic prende il puntatore', await js(g, () => document.pointerLockElement !== null));
  await foto(g, '11-volo-computer');
  await js(g, () => document.exitPointerLock());   // ciò che fa il browser quando si preme Esc: il tasto al gioco non arriva
  s = await aspetta(g, 'pausa con Esc', x => x.pausa);
  prova('Esc libera il puntatore e mette in pausa', s.pausa);
  await foto(g, '12-pausa-computer');
  return g;
}

/// i suoni che escono davvero dal browser, contro quelli del computer
async function prova_audio(url) {
  // il peso e il riferimento audio si calcolano intanto che il browser lavora
  const peso = pesa();
  const riferimento = banco_computer();
  dico('computer (con COOP/COEP) e banco audio nel browser');
  const com = await apri(url, 'computer', 'audio', { diretto: true });
  prova('con le intestazioni COOP/COEP il gioco parte e la pagina è isolata', await js(com, () => crossOriginIsolated) === true);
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

}

let codice = 0;
const sveglia = setTimeout(() => { console.log('PROVA WEB: NON PROVATO · oltre i 20 minuti'); process.exit(2); }, 1200000);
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
fs.writeFileSync(path.join(FOTO, `esito-${GIRI.join('-')}.json`), JSON.stringify(esito, null, 1));
for (const a of esito.avvisi) console.log('avviso:', a);
console.log(`PROVA WEB: ${codice === 0 && esito.difetti.length === 0 ? 'PASS' : codice === 2 ? 'NON PROVATO' : 'FAIL (' + esito.difetti.length + ')'} · ${esito.secondi} s · foto in ${FOTO}`);
process.exit(codice || (esito.difetti.length ? 1 : 0));
