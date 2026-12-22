#!/usr/bin/env node
// Apre un pacchetto web del gioco in Chromium e fa delle foto. Con --come iphone il browser dichiara i limiti veri di quasi tutti
// gli iPhone (16 texture per materiale, blocchi di uniform da 16 KB, niente filtro lineare sulle texture a 32 bit): il Chromium
// del cloud ne dichiara il doppio, e i difetti che nascono da lì non si vedrebbero.
//   node strumenti/mondo/browser.mjs CARTELLA --foto /tmp/x [--come iphone] [--res 844x390] [--dopo 40,60] [--args "--missione=op3-m1 --scena=volo"]
// Se il pacchetto parte da prove/mondo/foto.tscn le foto le fa la scena (--args "--foto=x --inquadrature=…") e qui si aspettano:
// --fino 160 invece di --dopo.
// La pagina vera del sito non legge --args: la missione si chiede con --url "missione=op3-m1&scena=volo" (in volo dopo 60-90 s).
// --conta si: a ogni foto anche il conto di un fotogramma: chiamate di disegno, triangoli e punti per tela, memoria delle texture,
// errori di WebGL. --conta tempi divide anche il tempo fra gli shader (li riconosce dai loro uniform): vale il confronto fra uno
// e l'altro, non i millisecondi, perché qui la scheda grafica è il processore del cloud.
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';

const { chromium } = createRequire(import.meta.url)('playwright');
const [cartella, ...resto] = process.argv.slice(2);
const op = { res: '844x390', dopo: '40', args: '', foto: '/tmp/browser', come: '', nome: 'web', conta: '', url: '' };
for (let i = 0; i < resto.length; i += 2) op[resto[i].replace(/^--/, '')] = resto[i + 1];
const [largo, alto] = op.res.split('x').map(Number);
const TIPI = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png' };

const server = http.createServer((q, r) => {
  const f = path.join(cartella, decodeURIComponent(new URL(q.url, 'http://x').pathname).replace(/\/$/, '/index.html'));
  if (!f.startsWith(path.resolve(cartella)) || !fs.existsSync(f)) return r.writeHead(404).end();
  r.writeHead(200, { 'Content-Type': TIPI[path.extname(f)] ?? 'application/octet-stream', 'Cross-Origin-Opener-Policy': 'same-origin', 'Cross-Origin-Embedder-Policy': 'require-corp' });
  if (f.endsWith('index.html')) return r.end(fs.readFileSync(f, 'utf8').replace('"args":[]', `"args":${JSON.stringify(op.args ? ['--', ...op.args.split(' ')] : [])}`));
  fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => server.once('listening', ok));

// gira nella pagina, prima di tutto il resto
function fingiIphone() {
  const limiti = { 0x8872: 16, 0x8B4C: 16, 0x8B4D: 32, 0x8A30: 16384, 0x8DFB: 1024, 0x8DFD: 1024 };   // MAX_*_TEXTURE_IMAGE_UNITS, MAX_UNIFORM_BLOCK_SIZE, MAX_*_UNIFORM_VECTORS
  const p = WebGL2RenderingContext.prototype, { getParameter, getExtension, getSupportedExtensions } = p;
  p.getParameter = function (k) { return limiti[k] ?? getParameter.call(this, k); };
  p.getExtension = function (n) { return n === 'OES_texture_float_linear' ? null : getExtension.call(this, n); };
  p.getSupportedExtensions = function () { return getSupportedExtensions.call(this).filter((n) => n !== 'OES_texture_float_linear'); };
}

// conta ciò che passa dalla scheda; `window.contoWebgl` è l'ultimo fotogramma intero
function conta(tempi) {
  const p = WebGL2RenderingContext.prototype;
  const tele = new Map([[null, 'schermo']]);
  const peso = new Map();                       // texture -> byte
  let ora = {}, orologio = {}, tela = 'schermo', gl = null, nate = 0, buffer = 0;
  const avvolgi = (nome, prima, dopo) => { const vera = p[nome]; if (vera) p[nome] = function (...a) { gl = this; if (tempi && nome.startsWith('draw')) { aspetta(this); quando = performance.now(); } prima?.call(this, ...a); const r = vera.apply(this, a); dopo?.call(this, r, ...a); return r; }; if (vera) p[nome].vera = vera; };
  const nomi = new Map();
  const nome = (g) => {
    const prog = g.getParameter(g.CURRENT_PROGRAM);
    if (!nomi.has(prog)) {
      const testo = g.getAttachedShaders(prog).map((x) => g.getShaderSource(x)).join('\n');
      nomi.set(prog, [...new Set([...testo.matchAll(/^uniform .*sampler\w+ (m_\w+);/gm)].map((x) => x[1].slice(2)))].slice(0, 4).join(' ') || `motore ${nomi.size}`);
    }
    return nomi.get(prog);
  };
  let quando = 0, spia = null;
  // aspetta che la scheda abbia finito: finish() in Chromium torna subito, leggere un punto no
  const aspetta = (g) => {
    const vera = g.getParameter(g.READ_FRAMEBUFFER_BINDING);
    if (!spia) {
      const [t, prima] = [g.createTexture(), g.getParameter(g.TEXTURE_BINDING_2D)];
      spia = g.createFramebuffer();
      g.bindTexture(g.TEXTURE_2D, t); g.texStorage2D(g.TEXTURE_2D, 1, g.RGBA8, 1, 1); g.bindTexture(g.TEXTURE_2D, prima);
      p.bindFramebuffer.vera.call(g, g.READ_FRAMEBUFFER, spia);
      g.framebufferTexture2D(g.READ_FRAMEBUFFER, g.COLOR_ATTACHMENT0, g.TEXTURE_2D, t, 0);
    }
    p.bindFramebuffer.vera.call(g, g.READ_FRAMEBUFFER, spia);
    g.readPixels(0, 0, 1, 1, g.RGBA, g.UNSIGNED_BYTE, new Uint8Array(4));
    p.bindFramebuffer.vera.call(g, g.READ_FRAMEBUFFER, vera);
  };
  const disegna = (modo, punti, volte = 1) => {
    const s = (orologio[`${tela} ${nome(gl)}`] ??= { ms: 0, chiamate: 0, triangoli: 0 });
    s.chiamate++; s.triangoli += (modo === 4 ? punti / 3 : modo > 4 ? punti - 2 : 0) * volte;
    if (tempi) {
      aspetta(gl);
      s.ms += performance.now() - quando;
    }
    const c = (ora[tela] ??= { chiamate: 0, triangoli: 0, vertici: 0, programmi: new Set() });
    c.chiamate++; c.vertici += punti * volte;
    c.triangoli += (modo === 4 ? punti / 3 : modo > 4 ? punti - 2 : 0) * volte;
    c.programmi.add(gl.getParameter(gl.CURRENT_PROGRAM));
  };
  avvolgi('drawArrays', null, (_r, m, _i, n) => disegna(m, n));
  avvolgi('drawElements', null, (_r, m, n) => disegna(m, n));
  avvolgi('drawArraysInstanced', null, (_r, m, _i, n, v) => disegna(m, n, v));
  avvolgi('drawElementsInstanced', null, (_r, m, n, _t, _o, v) => disegna(m, n, v));
  avvolgi('bindFramebuffer', null, function (_r, _dove, f) { if (!tele.has(f)) tele.set(f, `tela ${++nate}`); const v = this.getParameter(this.VIEWPORT); tela = `${tele.get(f)}`; ora[tela] && (ora[tela].misura = `${v[2]}x${v[3]}`); });
  const BYTE = { 0x8058: 4, 0x8C43: 4, 0x881A: 8, 0x8814: 16, 0x822B: 2, 0x8229: 1, 0x822D: 2, 0x822F: 4, 0x8C3A: 4, 0x8059: 4, 0x81A6: 4, 0x8CAC: 4, 0x88F0: 4, 0x81A5: 2, 0x8051: 3, 0x822E: 4, 0x8230: 8 };
  const segna = function (dove, livello, byte) { const t = this.getParameter(dove === 0x8C1A ? this.TEXTURE_BINDING_2D_ARRAY : dove === 0x806F ? this.TEXTURE_BINDING_3D : dove === 0x0DE1 ? this.TEXTURE_BINDING_2D : this.TEXTURE_BINDING_CUBE_MAP); if (!t) return; const v = peso.get(t) ?? {}; v[`${dove}:${livello}`] = byte; peso.set(t, v); };
  avvolgi('texImage2D', null, function (_r, dove, l, f, w, h) { if (typeof h === 'number') segna.call(this, dove, l, w * h * (BYTE[f] ?? 4)); });
  avvolgi('texImage3D', null, function (_r, dove, l, f, w, h, d) { segna.call(this, dove, l, w * h * d * (BYTE[f] ?? 4)); });
  avvolgi('compressedTexImage2D', null, function (_r, dove, l, _f, _w, _h, _b, d, _i, n) { segna.call(this, dove, l, n || (d?.byteLength ?? d)); });
  avvolgi('compressedTexImage3D', null, function (_r, dove, l, _f, _w, _h, _d, _b, d, _i, n) { segna.call(this, dove, l, n || (d?.byteLength ?? d)); });
  avvolgi('texStorage2D', null, function (_r, dove, n, f, w, h) { for (let i = 0; i < n; i++) segna.call(this, dove, i, Math.max(1, w >> i) * Math.max(1, h >> i) * (BYTE[f] ?? 1)); });
  avvolgi('deleteTexture', (t) => peso.delete(t));
  const carica = (_d, _a, x, _i, n) => { buffer += n || (x?.byteLength ?? 0); };
  avvolgi('bufferData', (d, x, _u, i, n) => carica(d, 0, x, i, n));
  avvolgi('bufferSubData', carica);
  // la scena delle foto scrive «FOTO nome» appena disegnato: il conto di quella vista è l'ultimo fotogramma
  window.contiWebgl = {};
  const scrivi = console.log.bind(console);
  console.log = (...a) => { if (`${a[0]}`.startsWith('FOTO ')) window.contiWebgl[`${a[0]}`.trim()] = window.contoWebgl; scrivi(...a); };
  const giro = window.requestAnimationFrame.bind(window);
  window.requestAnimationFrame = (f) => giro((t) => {
    ora = {}; orologio = {}; buffer = 0;
    f(t);
    if (!gl) return;
    const errori = []; for (let e; (e = gl.getError()) && errori.length < 5;) errori.push(e);
    if (errori.length) console.warn(`ERRORE WebGL ${errori}`);
    if (!Object.keys(ora).length) return;
    const totale = { chiamate: 0, triangoli: 0, vertici: 0 };
    for (const c of Object.values(ora)) { for (const k in totale) totale[k] += Math.round(c[k]); c.programmi = c.programmi.size; }
    let mb = 0; for (const v of peso.values()) for (const b of Object.values(v)) mb += b / 1e6;
    window.contoWebgl = { ...totale, texture_mb: Math.round(mb), caricati_kb: Math.round(buffer / 1000), tele: ora, orologio };
  });
}

const CLOUD = '/opt/pw-browsers/chromium';      // nel cloud il browser è uno solo, di un'altra versione di Playwright
const browser = await chromium.launch({ executablePath: fs.existsSync(CLOUD) ? CLOUD : undefined, args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--autoplay-policy=no-user-gesture-required'] });
const pagina = await browser.newPage({ viewport: { width: largo, height: alto }, hasTouch: op.come === 'iphone', isMobile: op.come === 'iphone' });
if (op.come === 'iphone') await pagina.addInitScript(fingiIphone);
if (op.conta) await pagina.addInitScript(conta, op.conta === 'tempi');
const conto = async (nome) => {
  if (!op.conta) return;
  for (const [n, c] of Object.entries(await pagina.evaluate((x) => x ? { [x]: window.contoWebgl } : window.contiWebgl, nome))) {
    const { tele, orologio, ...tutto } = c;
    console.log(n, JSON.stringify(tutto));
    for (const [t, x] of Object.entries(tele)) console.log(`   ${t.padEnd(8)} ${JSON.stringify(x)}`);
    for (const [t, ms] of Object.entries(orologio).sort((a, b) => b[1].ms - a[1].ms || b[1].chiamate - a[1].chiamate)) console.log(`   ${ms.ms.toFixed(1).padStart(7)} ms ${`${ms.chiamate}`.padStart(4)} chiamate ${`${Math.round(ms.triangoli)}`.padStart(7)} triangoli  ${t}`);
  }
};
const righe = new Map();
const segna = (t) => righe.set(t, (righe.get(t) ?? 0) + 1);
pagina.on('console', (m) => segna(m.text().slice(0, 300)));
pagina.on('pageerror', (e) => segna(`ERRORE ${String(e).slice(0, 300)}`));
fs.mkdirSync(op.foto, { recursive: true });
let finite = false;
const scaricate = [];
pagina.on('download', (d) => { const f = path.join(op.foto, `${op.nome}-${d.suggestedFilename()}`); scaricate.push(d.saveAs(f).then(() => console.log(f))); });
pagina.on('console', (m) => { finite ||= m.text().includes('FOTO FINITE'); });
const inizio = Date.now();
await pagina.goto(`http://127.0.0.1:${server.address().port}/${op.url && `?${op.url}`}`);
for (; op.fino && !finite && Date.now() - inizio < op.fino * 1000;) await new Promise((ok) => setTimeout(ok, 500));
await Promise.all(scaricate);
if (op.fino) await conto();
if (!op.fino) for (const s of op.dopo.split(',').map(Number)) {
  await new Promise((ok) => setTimeout(ok, Math.max(0, s * 1000 - (Date.now() - inizio))));
  const f = path.join(op.foto, `${op.nome}-${s}.png`);
  await conto(`a ${s} s`);
  await pagina.screenshot({ path: f, timeout: 120000 }).then(() => console.log(f), (e) => console.log(`niente foto a ${s} s: ${String(e).slice(0, 120)}`));
}
console.log(`${((Date.now() - inizio) / 1000).toFixed(0)} s`);
for (const [t, n] of righe) console.log(`${n}× ${t}`);
await browser.close();
server.close();
