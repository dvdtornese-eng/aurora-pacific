#!/usr/bin/env node
// Apre un pacchetto web del gioco in Chromium e fa delle foto. Con --come iphone il browser dichiara i limiti veri di quasi tutti
// gli iPhone (16 texture per materiale, blocchi di uniform da 16 KB, niente filtro lineare sulle texture a 32 bit): il Chromium
// del cloud ne dichiara il doppio, e i difetti che nascono da lì non si vedrebbero.
//   node strumenti/mondo/browser.mjs CARTELLA --foto /tmp/x [--come iphone] [--res 844x390] [--dopo 40,60] [--args "--missione=op3-m1 --scena=volo"]
// Se il pacchetto parte da prove/mondo/foto.tscn le foto le fa la scena (--args "--foto=x --inquadrature=…") e qui si aspettano:
// --fino 160 invece di --dopo.
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';

const { chromium } = createRequire(import.meta.url)('playwright');
const [cartella, ...resto] = process.argv.slice(2);
const op = { res: '844x390', dopo: '40', args: '', foto: '/tmp/browser', come: '', nome: 'web' };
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

const CLOUD = '/opt/pw-browsers/chromium';      // nel cloud il browser è uno solo, di un'altra versione di Playwright
const browser = await chromium.launch({ executablePath: fs.existsSync(CLOUD) ? CLOUD : undefined, args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--autoplay-policy=no-user-gesture-required'] });
const pagina = await browser.newPage({ viewport: { width: largo, height: alto }, hasTouch: op.come === 'iphone', isMobile: op.come === 'iphone' });
if (op.come === 'iphone') await pagina.addInitScript(fingiIphone);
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
await pagina.goto(`http://127.0.0.1:${server.address().port}/`);
for (; op.fino && !finite && Date.now() - inizio < op.fino * 1000;) await new Promise((ok) => setTimeout(ok, 500));
await Promise.all(scaricate);
if (!op.fino) for (const s of op.dopo.split(',').map(Number)) {
  await new Promise((ok) => setTimeout(ok, Math.max(0, s * 1000 - (Date.now() - inizio))));
  const f = path.join(op.foto, `${op.nome}-${s}.png`);
  await pagina.screenshot({ path: f, timeout: 120000 }).then(() => console.log(f), (e) => console.log(`niente foto a ${s} s: ${String(e).slice(0, 120)}`));
}
console.log(`${((Date.now() - inizio) / 1000).toFixed(0)} s`);
for (const [t, n] of righe) console.log(`${n}× ${t}`);
await browser.close();
server.close();
