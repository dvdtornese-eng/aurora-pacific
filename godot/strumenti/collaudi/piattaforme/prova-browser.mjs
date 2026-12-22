#!/usr/bin/env node
// Apre il gioco esportato per il browser e lo prova come farebbe un giocatore: menu, tocco su «Vola», briefing, volo.
//   node godot/strumenti/collaudi/piattaforme/prova-browser.mjs --cartella godot-prove/pacchi/gioco-web-app-op3-m1 --missione op3-m1
//        [--motore chromium|webkit] [--formati iphone-lato,ipad] [--secondi 40] [--tappe menu,volo]
// Guarda errori, pagina chiusa, schermo nero, secondi per arrivare, memoria di WebAssembly e delle immagini, chiamate di disegno e triangoli
// (contati dentro WebGL, quindi valgono anche senza scheda grafica; i fotogrammi al secondo invece qui sono finti e non si giudicano).
// Scrive foto e resoconto.json in godot-prove/uscite/browser-<motore>/. Uscite: 0 bene, 1 difetto, 2 non verificato. Tetti: prestazioni/tetti.json, «web».
import fs from 'node:fs';
import http from 'node:http';
import path from 'node:path';
import { createRequire } from 'node:module';
import { RADICE } from '../comune.mjs';

const op = {};
for (let i = 2; i < process.argv.length; i += 2) op[process.argv[i].replace(/^--/, '')] = process.argv[i + 1];
const SCHERMI = { iphone: [390, 844], 'iphone-lato': [844, 390], ipad: [820, 1180], 'ipad-lato': [1180, 820], mac: [1440, 900] };
// Godot riconosce il telefono da qui: senza, su uno schermo da iPhone partirebbe il gioco da computer. L'iPad si presenta come un Mac
const SAFARI = 'AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0';
const CHI = {
  iphone: `Mozilla/5.0 (iPhone; CPU iPhone OS 18_7 like Mac OS X) ${SAFARI} Mobile/15E148 Safari/604.1`,
  ipad: `Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) ${SAFARI} Safari/605.1.15`,
};
const TIPI = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png' };
const TETTI = JSON.parse(fs.readFileSync(path.join(RADICE, 'godot/strumenti/collaudi/prestazioni/tetti.json'), 'utf8')).web;

// dentro la pagina, prima del gioco: conta ciò che passa da WebGL e tiene d'occhio la memoria di WebAssembly
function spia() {
  const s = window.__spia = { chiamate: 0, triangoli: 0, quadri: 0, immagini: 0, programmi: 0, memoria: null, giri: [] };
  const P = WebGL2RenderingContext.prototype, legata = new Map(), pesi = new WeakMap();
  let unita = 0;
  const prima = (nome, fa) => { const vero = P[nome]; P[nome] = function (...a) { fa.call(this, ...a); return vero.apply(this, a); }; };
  const tri = (modo, n, copie = 1) => { s.chiamate++; if (modo === 4) s.triangoli += n / 3 * copie; else if (modo >= 5) s.triangoli += Math.max(0, n - 2) * copie; };
  prima('drawArrays', (m, _i, n) => tri(m, n)); prima('drawElements', (m, n) => tri(m, n)); prima('drawRangeElements', (m, _a, _b, n) => tri(m, n));
  prima('drawArraysInstanced', (m, _i, n, c) => tri(m, n, c)); prima('drawElementsInstanced', (m, n, _t, _o, c) => tri(m, n, c));
  prima('linkProgram', () => { s.programmi++; });
  prima('activeTexture', (u) => { unita = u; });
  const genere = (b) => (b >= 0x8515 && b <= 0x851a ? 0x8513 : b);   // le sei facce di un cubo
  prima('bindTexture', (b, t) => legata.set(`${unita}:${b}`, t));
  const pesa = (b, pezzo, byte) => {
    const t = legata.get(`${unita}:${genere(b)}`);
    if (!t) return;
    if (!pesi.has(t)) pesi.set(t, new Map());
    const m = pesi.get(t);
    s.immagini += byte - (m.get(pezzo) || 0); m.set(pezzo, byte);
  };
  // byte per punto dei formati interni che Godot usa; gli altri contano 4
  const BPP = { 0x8229: 1, 0x822b: 2, 0x8231: 1, 0x822d: 2, 0x822e: 4, 0x822f: 4, 0x8230: 8, 0x881a: 8, 0x8814: 16, 0x8c3a: 4, 0x1903: 1, 0x1909: 1, 0x8227: 2 };
  const bpp = (f) => BPP[f] || 4;
  prima('texImage2D', (b, l, f, w, h) => { if (typeof h === 'number') pesa(b, `${b}.${l}`, w * h * bpp(f)); });
  prima('texImage3D', (b, l, f, w, h, d) => pesa(b, `${b}.${l}`, w * h * d * bpp(f)));
  prima('texStorage2D', (b, n, f, w, h) => pesa(b, 'tutta', w * h * bpp(f) * (n > 1 ? 4 / 3 : 1)));
  prima('texStorage3D', (b, n, f, w, h, d) => pesa(b, 'tutta', w * h * d * bpp(f) * (n > 1 ? 4 / 3 : 1)));
  // il motore passa tutta la sua memoria e, in fondo, da dove e quanti byte leggere
  const lunghi = (dati, altri) => (typeof dati === 'number' ? dati : altri.length > 1 ? altri[1] : dati.byteLength);
  prima('compressedTexImage2D', (b, l, _f, _w, _h, _o, dati, ...x) => pesa(b, `${b}.${l}`, lunghi(dati, x)));
  prima('compressedTexImage3D', (b, l, _f, _w, _h, _d, _o, dati, ...x) => pesa(b, `${b}.${l}`, lunghi(dati, x)));
  prima('deleteTexture', (t) => { if (t && pesi.has(t)) { for (const x of pesi.get(t).values()) s.immagini -= x; pesi.delete(t); } });
  for (const nome of ['instantiate', 'instantiateStreaming']) {
    const vero = WebAssembly[nome];
    WebAssembly[nome] = async (...a) => { const r = await vero.apply(WebAssembly, a); for (const e of Object.values((r.instance || r).exports)) if (e instanceof WebAssembly.Memory) s.memoria = e; return r; };
  }
  let c = 0, t = 0;
  const giro = () => {
    if (s.chiamate > c) { s.quadri++; s.giri.push([s.chiamate - c, s.triangoli - t]); if (s.giri.length > 40) s.giri.shift(); }
    c = s.chiamate; t = s.triangoli; requestAnimationFrame(giro);
  };
  requestAnimationFrame(giro);
}
// chiamate e triangoli sono la mediana degli ultimi 40 fotogrammi: i primi preparano riflessi e ombre e non fanno testo
const leggiSpia = () => {
  const s = window.__spia, mezzo = (i) => s.giri.map((g) => g[i]).sort((a, b) => a - b)[s.giri.length >> 1] || 0;
  return { immagini: s.immagini, programmi: s.programmi, quadri: s.quadri, chiamate: mezzo(0), triangoli: mezzo(1), memoria: s.memoria ? s.memoria.buffer.byteLength : 0 };
};

function servi(cartella) {
  const s = http.createServer((q, r) => {
    const u = new URL(q.url, 'http://x'), f = path.join(cartella, u.pathname.endsWith('/') ? 'index.html' : path.normalize(u.pathname));
    if (!fs.existsSync(f)) { r.writeHead(u.pathname === '/favicon.ico' ? 204 : 404); return r.end(); }
    r.writeHead(200, { 'content-type': TIPI[path.extname(f)] || 'application/octet-stream' });
    if (path.basename(f) !== 'index.html') return fs.createReadStream(f).pipe(r);
    const args = u.searchParams.getAll('a');
    return r.end(fs.readFileSync(f, 'utf8').replace('"args":[]', `"args":${JSON.stringify(args.length ? ['--', ...args] : [])}`));
  });
  return new Promise((fatto) => { s.listen(0, '127.0.0.1', () => fatto(s)); });
}

const MB = 1024 * 1024;
async function tappa(contesto, porta, quale, nome, dove) {
  const difetti = [], righe = [], pagina = await contesto.newPage(), t0 = Date.now(), secondi = () => Math.round((Date.now() - t0) / 100) / 10;
  await pagina.addInitScript(spia);
  let chiusa = false;
  pagina.on('crash', () => { chiusa = true; });
  pagina.on('pageerror', (e) => difetti.push(`errore della pagina: ${String(e).slice(0, 300)}`));
  pagina.on('console', (m) => righe.push(m.text()));
  const attesa = Number(op.attesa || 240) * 1000;
  const scena = async (s) => {
    const fine = Date.now() + attesa;
    while (!righe.some((r) => r.includes(`SCENA ${s}`))) {
      if (chiusa) throw new Error('la pagina si è chiusa da sola (memoria finita?)');
      if (Date.now() > fine) throw new Error(`dopo ${attesa / 1000} s la scena «${s}» non è arrivata`);
      await new Promise((f) => { setTimeout(f, 250); });
    }
    return secondi();
  };
  const foto = async (cosa) => {
    const file = path.join(dove, `${nome}-${cosa}.png`), dati = await pagina.screenshot({ path: file, timeout: 120000 });
    if (dati.length < pagina.viewportSize().width * pagina.viewportSize().height / 40) difetti.push(`${cosa}: la foto è quasi vuota (${dati.length} byte), schermo nero?`);
  };
  const esito = { tappa: quale, schermo: nome };
  try {
    const args = quale === 'volo' ? ['--scena=volo', `--missione=${op.missione || 'op3-m1'}`, '--seme=7'] : [];
    await pagina.goto(`http://127.0.0.1:${porta}/?${args.map((a) => `a=${encodeURIComponent(a)}`).join('&')}`);
    esito.pronta_s = await scena(quale);
    await pagina.waitForTimeout(Number(op.secondi || 40) * 1000);
    await foto(quale);
    if (quale === 'menu') {   // «Vola» sta in basso a destra in ogni formato: un tocco vero, come il pollice
      const { width: w, height: h } = pagina.viewportSize();
      const tocca = async (x, y) => (contesto.tocco ? pagina.touchscreen.tap(x, y) : pagina.mouse.click(x, y, { delay: 80 }));
      await tocca(w - Math.min(120, w / 4), h - 45);
      esito.briefing_s = await scena('briefing').catch(() => { throw new Error('ho toccato «Vola» e il briefing non si è aperto'); });
      await pagina.waitForTimeout(8000);
      await foto('briefing');
    }
  } catch (e) { difetti.push(e.message.split('\n')[0]); }
  if (!chiusa) {
    const s = await pagina.evaluate(leggiSpia).catch(() => null);
    if (s) Object.assign(esito, { wasm_mb: Math.round(s.memoria / MB), immagini_mb: Math.round(s.immagini / MB), chiamate: s.chiamate, triangoli: Math.round(s.triangoli), programmi: s.programmi, quadri: s.quadri });
  }
  for (const r of new Set(righe)) if (/ERROR:|CONTEXT_LOST|out of memory/i.test(r)) difetti.push(r.split('\n')[0].slice(0, 300));
  for (const [cosa, tetto] of Object.entries(TETTI)) if (esito[cosa] > tetto) difetti.push(`${cosa} ${esito[cosa]} sopra il tetto di ${tetto}`);
  esito.avvisi = [...new Set(righe.filter((r) => /WARNING:/.test(r)).map((r) => r.split('\n')[0]))];
  fs.writeFileSync(path.join(dove, `${nome}-${quale}.txt`), righe.join('\n'));
  await pagina.close().catch(() => {});
  return { ...esito, difetti };
}

try {
  const cartella = path.resolve(op.cartella || path.join(RADICE, 'godot-prove/pacchi/gioco-web-app-op3-m1'));
  if (!fs.existsSync(path.join(cartella, 'index.html'))) throw new Error(`manca ${cartella}/index.html: prima esporta.mjs --per web`);
  const { chromium, webkit } = createRequire(import.meta.url)(process.env.PLAYWRIGHT || 'playwright');
  const motore = op.motore || 'chromium', dove = path.join(RADICE, 'godot-prove/uscite', `browser-${motore}`);
  fs.rmSync(dove, { recursive: true, force: true }); fs.mkdirSync(dove, { recursive: true });
  const server = await servi(cartella), porta = server.address().port, resoconto = [];
  const peso = fs.readdirSync(cartella).reduce((s, f) => s + fs.statSync(path.join(cartella, f)).size, 0) / MB;
  for (const nome of String(op.formati || 'iphone-lato,ipad').split(',')) {
    if (!SCHERMI[nome]) throw new Error(`schermo sconosciuto: ${nome} (ci sono ${Object.keys(SCHERMI).join(', ')})`);
    const [width, height] = SCHERMI[nome], tocco = nome !== 'mac';
    for (const quale of String(op.tappe || 'menu,volo').split(',')) {
      // un browser nuovo ogni volta: la memoria della tappa prima non deve pesare su questa
      const browser = motore === 'webkit' ? await webkit.launch() : await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
      const contesto = await browser.newContext({ viewport: { width, height }, hasTouch: tocco, isMobile: tocco, userAgent: CHI[nome.split('-')[0]] });
      contesto.tocco = tocco;
      const e = await tappa(contesto, porta, quale, nome, dove);
      resoconto.push(e);
      console.log(`${e.difetti.length ? 'ERRORE' : 'ok    '} ${motore} ${nome} ${quale}: pronta in ${e.pronta_s ?? '—'} s, WebAssembly ${e.wasm_mb ?? '?'} MB, immagini ${e.immagini_mb ?? '?'} MB, ${e.chiamate ?? '?'} chiamate, ${e.triangoli ?? '?'} triangoli`);
      for (const d of e.difetti.slice(0, 12)) console.log(`       ${d}`);
      await browser.close().catch(() => {});
    }
  }
  server.close();
  fs.writeFileSync(path.join(dove, 'resoconto.json'), JSON.stringify({ motore, peso_mb: Math.round(peso), tappe: resoconto }, null, 2));
  console.log(`pacchetto ${peso.toFixed(0)} MB, foto in ${path.relative(RADICE, dove)}`);
  process.exit(resoconto.some((e) => e.difetti.length) ? 1 : 0);
} catch (e) {
  console.error(`NON VERIFICATO: ${e.message}`);
  process.exit(2);
}
