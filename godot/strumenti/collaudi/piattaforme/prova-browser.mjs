#!/usr/bin/env node
// Apre il gioco esportato per il browser e lo prova come farebbe un giocatore: menu, tocco su «Vola», briefing, volo.
// Prima si prepara la pagina vera, con i pacchetti tagliati:
//   node godot/strumenti/pacchetti/confeziona.mjs --in godot-prove/pacchi/web
//   node godot/strumenti/web/impacchetta.mjs --da godot-prove/pacchi/web --in godot-prove/pacchi/pagina-web --versione prova
// --chi true: dopo il decollo scrive quali materiali fanno i triangoli.
//   node godot/strumenti/collaudi/piattaforme/prova-browser.mjs [--cartella godot-prove/pacchi/pagina-web] [--missione op3-m1]
//        [--motore chromium|webkit|safari] [--formati iphone-lato,ipad] [--secondi 40] [--tappe menu,volo]
// «safari» è il Safari vero, solo su un Mac (sudo safaridriver --enable): mac = quello del computer, iphone e ipad = quello dei simulatori di
// Xcode, che stanno solo in piedi. Non dice quanto corre un iPhone vero né quando gli finisce la memoria.
// Guarda errori, pagina chiusa, schermo nero, secondi per arrivare, memoria di WebAssembly e delle immagini, chiamate di disegno e triangoli
// (contati dentro WebGL, quindi valgono anche senza scheda grafica; i fotogrammi al secondo invece qui sono finti e non si giudicano).
// Scrive foto e resoconto.json in godot-prove/uscite/browser-<motore>/. Uscite: 0 bene, 1 difetto, 2 non verificato. Tetti: prestazioni/tetti.json, «web».
import fs from 'node:fs';
import http from 'node:http';
import path from 'node:path';
import { execFileSync, spawn } from 'node:child_process';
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
  const s = window.__spia = { chiamate: 0, triangoli: 0, quadri: 0, immagini: 0, programmi: 0, memoria: null, giri: [], conti: [], righe: [], guasti: [] };
  for (const nome of ['log', 'warn', 'error']) { const vero = console[nome]; console[nome] = (...a) => { if (!s.motore && String(a[0]).includes('Godot Engine')) s.motore = performance.now(); if (s.righe.length < 3000) s.righe.push(a.join(' ')); vero.apply(console, a); }; }
  addEventListener('error', (e) => s.guasti.push(String(e.message))); addEventListener('unhandledrejection', (e) => s.guasti.push(String(e.reason)));
  const P = WebGL2RenderingContext.prototype, legata = new Map(), pesi = new WeakMap();
  let unita = 0;
  const prima = (nome, fa) => { const vero = P[nome]; P[nome] = function (...a) { fa.call(this, ...a); return vero.apply(this, a); }; };
  // chi disegna, in un fotogramma solo: per ogni programma e misura della tela i triangoli, e i nomi delle variabili che dicono di quale materiale si tratta
  let programma = null, tela = '', chi = null;
  prima('useProgram', (p) => { programma = p; }); prima('viewport', (_x, _y, w, h) => { tela = `${w}x${h}`; });
  const tri = (modo, n, copie = 1) => {
    const t = modo === 4 ? n / 3 * copie : modo >= 5 ? Math.max(0, n - 2) * copie : 0;
    s.chiamate++; s.triangoli += t;
    if (!chi) return;
    if (!chi.has(programma)) chi.set(programma, {});
    const v = chi.get(programma)[tela] ||= { triangoli: 0, chiamate: 0, copie: 0 };
    v.triangoli += t; v.chiamate++; v.copie = Math.max(v.copie, copie);
  };
  const elenca = (gl) => [...chi].flatMap(([p, tele]) => {
    const nomi = [...Array(gl.getProgramParameter(p, gl.ACTIVE_UNIFORMS)).keys()].map((i) => gl.getActiveUniform(p, i)?.name || '');
    return Object.entries(tele).map(([dove, v]) => ({ ...v, dove, nomi: nomi.filter((n) => /^m_/.test(n)).concat(nomi).slice(0, 6).join(' ') }));
  }).sort((a, b) => b.triangoli - a.triangoli).slice(0, 14);
  prima('drawArrays', (m, _i, n) => tri(m, n)); prima('drawElements', (m, n) => tri(m, n)); prima('drawRangeElements', (m, _a, _b, n) => tri(m, n));
  prima('drawArraysInstanced', (m, _i, n, c) => tri(m, n, c)); prima('drawElementsInstanced', (m, n, _t, _o, c) => tri(m, n, c));
  prima('linkProgram', () => { s.programmi++; });
  // quanto il gioco resta fermo ad aspettare che la scheda grafica finisca di compilare: è lì, alla domanda «è pronto?», che si aspetta
  s.compila = 0;
  for (const nome of ['compileShader', 'linkProgram', 'getProgramParameter', 'getShaderParameter', 'getUniformLocation', 'getUniformBlockIndex']) {
    const vero = P[nome];
    P[nome] = function (...a) { const da = performance.now(); try { return vero.apply(this, a); } finally { s.compila += performance.now() - da; } };
  }
  // se la scheda grafica molla il gioco, tutto ciò che viene dopo sembra un errore di shader: si segna il primo momento e perché
  const ora = () => `a ${Math.round(performance.now() / 100) / 10} s, ${s.programmi} programmi, ${s.chiamate} chiamate, texture ${Math.round(s.immagini / 1048576)} MB`;
  addEventListener('webglcontextlost', (e) => s.guasti.push(`il browser ha tolto la scheda grafica al gioco ${ora()} ${e.statusMessage || ''}`), true);
  const stato = P.getShaderParameter;
  P.getShaderParameter = function (sh, q) {
    const bene = stato.call(this, sh, q);
    if (q === 0x8b81 && !bene && !s.shader) {   // lo stesso shader in una tela nuova: se lì va, la colpa non è sua
      const nuova = document.createElement('canvas').getContext('webgl2'), copia = nuova?.createShader(stato.call(this, sh, 0x8b4f) || 0x8b31), testo = this.getShaderSource(sh) || '';
      if (copia) { nuova.shaderSource(copia, testo); nuova.compileShader(copia); }
      s.shader = `primo shader respinto ${ora()}; scheda persa: ${this.isContextLost()}; errore ${this.getError()}; dice «${(this.getShaderInfoLog(sh) || '').slice(0, 600)}»; ${testo.length} caratteri; in una tela nuova ${copia ? stato.call(nuova, copia, q) || `no: «${(nuova.getShaderInfoLog(copia) || '').slice(0, 600)}»` : 'non si apre'}`;
      s.guasti.push(s.shader);
    }
    return bene;
  };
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
  // il fotogramma appena disegnato, letto dalla scheda grafica: in Safari su un Mac virtuale toDataURL del gioco torna vuoto
  const copia = (tela) => {
    const gl = tela.getContext('webgl2'), w = tela.width || 1, h = tela.height || 1, dati = new Uint8Array(w * h * 4), su = new Uint8ClampedArray(w * h * 4);
    const tenuti = [gl.getParameter(gl.READ_FRAMEBUFFER_BINDING), gl.getParameter(gl.PIXEL_PACK_BUFFER_BINDING)];
    gl.bindFramebuffer(gl.READ_FRAMEBUFFER, null); gl.bindBuffer(gl.PIXEL_PACK_BUFFER, null);
    gl.readPixels(0, 0, w, h, gl.RGBA, gl.UNSIGNED_BYTE, dati);
    gl.bindFramebuffer(gl.READ_FRAMEBUFFER, tenuti[0]); gl.bindBuffer(gl.PIXEL_PACK_BUFFER, tenuti[1]);
    for (let y = 0; y < h; y++) su.set(dati.subarray((h - 1 - y) * w * 4, (h - y) * w * 4), y * w * 4);
    for (let i = 3; i < su.length; i += 4) su[i] = 255;
    const c = Object.assign(document.createElement('canvas'), { width: w, height: h });
    c.getContext('2d').putImageData(new ImageData(su, w, h), 0, 0);
    return c;
  };
  // «Vola» è l'unico pulsante color ambra pieno: dove sta lo dice l'immagine, così la prova regge se il menu cambia disposizione
  const pulsante = (tela) => {
    const w = 240, h = Math.round(240 * tela.height / tela.width), c = Object.assign(document.createElement('canvas'), { width: w, height: h }).getContext('2d');
    c.drawImage(copia(tela), 0, 0, w, h);
    const p = c.getImageData(0, 0, w, h).data;
    let n = 0, x = 0, y = 0;
    for (let i = 0; i < w * h; i++) if (p[i * 4] > 225 && Math.abs(p[i * 4 + 1] - 177) < 25 && p[i * 4 + 2] < 110) { n++; x += i % w; y += Math.floor(i / w); }
    const q = tela.getBoundingClientRect();
    return n > 60 ? [q.left + (x / n + 0.5) / w * q.width, q.top + (y / n + 0.5) / h * q.height] : null;
  };
  // quanto lavora il processore a ogni fotogramma (script, fisica, preparare i disegni): qui è vero, la scheda grafica finta sta in un altro processo
  const chiede = window.requestAnimationFrame.bind(window);
  window.requestAnimationFrame = (f) => chiede((x) => { const da = performance.now(), prima = s.chiamate; if (s.guarda) chi = new Map(); f(x); if (chi?.size) { s.guarda = false; s.chi = elenca(document.querySelector('canvas').getContext('webgl2')); chi = null; } if (s.chiamate > prima) { if (s.scatta) { s.scatta = false; s.scatto = copia(document.querySelector('canvas')).toDataURL('image/png'); } if (s.cercaVola) { s.cercaVola = false; s.vola = pulsante(document.querySelector('canvas')); } s.conti.push(performance.now() - da); if (s.conti.length > 40) s.conti.shift(); } });
  let c = 0, t = 0;
  const giro = () => {
    if (s.chiamate > c) { s.quadri++; s.giri.push([s.chiamate - c, s.triangoli - t]); if (s.giri.length > 40) s.giri.shift(); }
    c = s.chiamate; t = s.triangoli; chiede(giro);
  };
  chiede(giro);
}
// chiamate e triangoli sono la mediana degli ultimi 40 fotogrammi: i primi preparano riflessi e ombre e non fanno testo
const leggiScheda = () => {
  const gl = document.createElement('canvas').getContext('webgl2');
  if (!gl) return 'WebGL 2 non si apre';
  const vera = gl.getExtension('WEBGL_debug_renderer_info');
  return `${gl.getParameter(vera ? vera.UNMASKED_RENDERER_WEBGL : gl.RENDERER)} · texture ${gl.getParameter(gl.MAX_TEXTURE_SIZE)} · ${gl.getSupportedExtensions().filter((x) => /astc|etc|s3tc|float/.test(x)).map((x) => x.replace(/^(WEBGL|EXT|OES)_/, '')).join(' ')}`;
};
// quanto è grande la tela del gioco: in Safari su Mac (22/12) risultava di zero punti, e chi gioca avrebbe visto nero
const leggiTela = () => {
  const tele = [...document.querySelectorAll('canvas')], t = tele[0], q = t.getBoundingClientRect();
  return { vuota: !t.width || !t.height, testo: `tele ${tele.length}, la prima ${t.width}x${t.height} punti (in pagina ${Math.round(q.width)}x${Math.round(q.height)}), finestra ${innerWidth}x${innerHeight} di ${outerWidth}x${outerHeight}, densità ${devicePixelRatio}, schermo ${screen.width}x${screen.height}, ${document.visibilityState}` };
};
const leggiSpia = () => {
  const s = window.__spia, mezzo = (i) => s.giri.map((g) => g[i]).sort((a, b) => a - b)[s.giri.length >> 1] || 0;
  return { conti: s.conti.sort((a, b) => a - b)[s.conti.length >> 1] || 0, immagini: s.immagini, programmi: s.programmi, quadri: s.quadri, righe: s.righe, guasti: s.guasti, chiamate: mezzo(0), triangoli: mezzo(1), memoria: s.memoria ? s.memoria.buffer.byteLength : 0 };
};

// quanto è durato ogni passo dell'attesa: il gioco lo scrive in attesa.cfg per la barra della volta dopo, e nel browser i suoi file stanno in IndexedDB
const leggiAttesa = async () => {
  const chiedi = (q) => new Promise((si, no) => { q.onsuccess = () => si(q.result); q.onerror = () => no(q.error); });
  const base = await chiedi(indexedDB.open('/userfs')), voci = base.transaction('FILE_DATA').objectStore('FILE_DATA');
  const via = (await chiedi(voci.getAllKeys())).find((k) => k.endsWith('/attesa.cfg'));
  const testo = via ? new TextDecoder().decode((await chiedi(base.transaction('FILE_DATA').objectStore('FILE_DATA').get(via))).contents) : '';
  base.close();
  return { motore: Math.round(window.__spia.motore), passi: [...testo.matchAll(/^"(.+)": ([\d.]+),?$/gm)].map((m) => [m[1], Math.round(m[2])]) };
};

function servi(cartella) {
  const s = http.createServer((q, r) => {
    const u = new URL(q.url, 'http://x'), f = path.join(cartella, u.pathname.endsWith('/') ? 'index.html' : path.normalize(u.pathname));
    if (!fs.existsSync(f)) { r.writeHead(u.pathname === '/favicon.ico' ? 204 : 404); return r.end(); }
    s.dati = (s.dati || 0) + fs.statSync(f).size;
    r.writeHead(200, { 'content-type': TIPI[path.extname(f)] || 'application/octet-stream' });
    if (path.basename(f) !== 'index.html') return fs.createReadStream(f).pipe(r);
    return r.end(fs.readFileSync(f, 'utf8').replace(/<head>/i, `<head><script>(${spia})()</script>`));
  });
  return new Promise((fatto) => { s.listen(0, '127.0.0.1', () => fatto(s)); });
}

const MB = 1024 * 1024, pausa = (ms) => new Promise((f) => { setTimeout(f, ms); });

/** Una pagina nuova in un browser nuovo: la memoria della tappa prima non deve pesare su questa. Playwright e Safari si usano allo stesso modo. */
async function apri(motore, nome) {
  const [width, height] = SCHERMI[nome], tocco = nome !== 'mac';
  if (motore === 'safari') return apriSafari(nome);
  const { chromium, webkit } = createRequire(import.meta.url)(process.env.PLAYWRIGHT || 'playwright');
  const browser = motore === 'webkit' ? await webkit.launch() : await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  const pagina = await (await browser.newContext({ viewport: { width, height }, hasTouch: tocco, isMobile: tocco, userAgent: CHI[nome.split('-')[0]] })).newPage();
  const p = { chiusa: false, lati: async () => [width, height] };
  pagina.on('crash', () => { p.chiusa = true; });
  return Object.assign(p, {
    vai: (u) => pagina.goto(u), valuta: (f) => pagina.evaluate(f), foto: async () => {
      if (!op.lettura) return pagina.screenshot({ timeout: 120000 });
      await pagina.evaluate(() => { window.__spia.scatto = ''; window.__spia.scatta = true; }); await pausa(4000);
      return Buffer.from((await pagina.evaluate(() => window.__spia.scatto)).split(',')[1] || '', 'base64');
    },
    tocca: (x, y) => (tocco ? pagina.touchscreen.tap(x, y) : pagina.mouse.click(x, y, { delay: 80 })), chiudi: () => browser.close(),
  });
}

/** accende un iPhone o un iPad simulato e aspetta che sia pronto: safaridriver da solo non aspetta abbastanza */
function accendi(tipo) {
  const xcrun = (...a) => execFileSync('xcrun', ['simctl', ...a], { encoding: 'utf8', maxBuffer: 1 << 26 });
  const tutti = Object.entries(JSON.parse(xcrun('list', 'devices', 'available', '-j')).devices).filter(([s]) => s.includes('iOS')).sort(([a], [b]) => b.localeCompare(a, 'en', { numeric: true }));
  const d = tutti.flatMap(([, l]) => l).find((x) => x.name.startsWith(tipo));
  if (!d) throw new Error(`nessun ${tipo} simulato su questo Mac`);
  if (d.state !== 'Shutdown') xcrun('shutdown', d.udid);   // dopo una tappa Safari non risponde più: si riparte da acceso di fresco
  xcrun('boot', d.udid);
  xcrun('bootstatus', d.udid, '-b');
  return d.udid;
}

async function apriSafari(nome) {
  const porta = 4800 + Math.floor(Math.random() * 1000), autista = spawn('safaridriver', ['-p', String(porta)], { stdio: 'inherit' });
  const chiedi = async (metodo, via, corpo) => {
    const r = await fetch(`http://127.0.0.1:${porta}${via}`, { method: metodo, body: corpo ? JSON.stringify(corpo) : undefined, headers: { 'content-type': 'application/json' }, signal: AbortSignal.timeout(300000) });
    const { value } = await r.json();
    if (!r.ok) throw new Error(`Safari: ${value?.message || value?.error || r.status}`);
    return value;
  };
  for (let i = 0; i < 40; i++) { try { await chiedi('GET', '/status'); break; } catch { await pausa(500); } }
  const vuole = nome === 'mac' ? { browserName: 'Safari' } : { browserName: 'Safari', platformName: 'iOS', 'safari:useSimulator': true, 'safari:deviceType': nome.startsWith('ipad') ? 'iPad' : 'iPhone' };
  if (nome !== 'mac') vuole['safari:deviceUDID'] = accendi(nome.startsWith('ipad') ? 'iPad' : 'iPhone');
  const inizio = Date.now();
  let aperta;
  for (let giro = 1; !aperta; giro++) {   // su un Mac di GitHub il simulatore appena acceso può non rispondere al primo colpo
    try { aperta = await chiedi('POST', '/session', { capabilities: { alwaysMatch: vuole } }); } catch (e) { if (giro === 4) { autista.kill(); throw e; } console.log(`Safari non risponde (${e.message.slice(0, 120)}), riprovo`); await pausa(15000); }
  }
  console.log(`Safari ${aperta.capabilities.browserVersion}, ${aperta.capabilities['safari:deviceName'] || 'Mac'} ${aperta.capabilities['safari:platformVersion'] || ''}`);
  const s = `/session/${aperta.sessionId}`;
  if (nome === 'mac') await chiedi('POST', `${s}/window/rect`, { width: SCHERMI.mac[0], height: SCHERMI.mac[1] });
  const valuta = (f) => chiedi('POST', `${s}/execute/sync`, { script: `return (${f})()`, args: [] });
  return {
    chiusa: false, valuta, lati: () => valuta(() => [innerWidth, innerHeight]), vai: (u) => chiedi('POST', `${s}/url`, { url: u }),
    // nella foto di safaridriver il disegno di WebGL manca (Mac di GitHub, 22/12): si prende il fotogramma appena disegnato dal gioco
    foto: async () => {
      await valuta(() => { window.__spia.scatto = ''; window.__spia.scatta = true; });
      for (let i = 0; i < 120; i++) { const d = await valuta(() => window.__spia.scatto); if (d) return d.length < 100 ? Buffer.alloc(0) : Buffer.from(d.split(',')[1], 'base64'); await pausa(500); }
      throw new Error('il gioco non disegna più: nessun fotogramma in un minuto');
    },
    tocca: (x, y) => chiedi('POST', `${s}/actions`, { actions: [{ type: 'pointer', id: 'dito', parameters: { pointerType: nome === 'mac' ? 'mouse' : 'touch' },
      actions: [{ type: 'pointerMove', duration: 0, x: Math.round(x), y: Math.round(y) }, { type: 'pointerDown', button: 0 }, { type: 'pause', duration: 100 }, { type: 'pointerUp', button: 0 }] }] }),
    // solo nei simulatori: che cosa si vedeva, che cosa ha scritto WebKit e quali programmi si sono arresi
    indaga: async (dove, etichetta) => {
      if (nome === 'mac') return;
      const u = vuole['safari:deviceUDID'], prova = (f) => { try { return f(); } catch (e) { return String(e.message).slice(0, 200); } };
      prova(() => execFileSync('xcrun', ['simctl', 'io', u, 'screenshot', path.join(dove, `${etichetta}-schermo.png`)], { timeout: 60000 }));
      const cartella = path.join(process.env.HOME, 'Library/Logs/DiagnosticReports');
      for (const f of prova(() => fs.readdirSync(cartella).filter((x) => x.endsWith('.ips') && fs.statSync(path.join(cartella, x)).mtimeMs > inizio)) || []) console.log(`         arresto ${f}: ${prova(() => fs.readFileSync(path.join(cartella, f), 'utf8').match(/"(termination|exception|asi)"\s*:\s*\{[^}]*\}/g)?.join(' ').slice(0, 500))}`);
      const diario = prova(() => execFileSync('xcrun', ['simctl', 'spawn', u, 'log', 'show', '--last', '15m', '--style', 'compact', '--predicate', '(process CONTAINS "WebKit" OR process CONTAINS "Safari" OR process == "kernel" OR process == "runningboardd") AND (eventMessage CONTAINS[c] "context lost" OR eventMessage CONTAINS[c] "GPU process" OR eventMessage CONTAINS[c] "jetsam" OR eventMessage CONTAINS[c] "terminat" OR eventMessage CONTAINS[c] "memory limit" OR eventMessage CONTAINS[c] "Metal")'], { encoding: 'utf8', timeout: 180000, maxBuffer: 1 << 28 }));
      console.log(String(diario).split('\n').slice(-30).map((x) => `         : ${x.slice(0, 260)}`).join('\n'));
    },
    chiudi: async () => { await chiedi('DELETE', s).catch(() => {}); autista.kill(); },
  };
}

async function tappa(motore, server, quale, nome, dove) {
  const difetti = [], pagina = await apri(motore, nome), t0 = Date.now(), secondi = () => Math.round((Date.now() - t0) / 100) / 10;
  let righe = [];
  server.dati = 0;
  const attesa = Number(op.attesa || (motore === 'safari' && nome !== 'mac' ? 600 : 240)) * 1000;   // il simulatore disegna piano
  const scena = async (s) => {
    const fine = Date.now() + attesa;
    for (;;) {
      if (pagina.chiusa) throw new Error('la pagina si è chiusa da sola (memoria finita?)');
      righe = await pagina.valuta(() => (window.__spia ? window.__spia.righe : null));
      if (!righe) throw new Error('la pagina è ripartita da capo (memoria finita?)');
      if (righe.some((r) => r.includes(`SCENA ${s}`))) return secondi();
      if (Date.now() > fine) throw new Error(`dopo ${attesa / 1000} s la scena «${s}» non è arrivata`);
      await pausa(500);
    }
  };
  const foto = async (cosa) => {
    const dati = await pagina.foto(), [w, h] = await pagina.lati();
    fs.writeFileSync(path.join(dove, `${nome}-${cosa}.png`), dati);
    if (dati.length < w * h / 40) difetti.push(`${cosa}: la foto è quasi vuota (${dati.length} byte), schermo nero?`);
  };
  /** tocca «Vola» dove si vede, come il pollice, e aspetta la scena dopo */
  const vola = async (da, verso) => {
    await pagina.valuta(() => { window.__spia.vola = null; window.__spia.cercaVola = true; });
    await pausa(3000);
    const dove = await pagina.valuta(() => window.__spia.vola);
    if (!dove) throw new Error(`nella scena «${da}» non trovo il pulsante «Vola»`);
    await pagina.tocca(...dove);
    return scena(verso).catch(() => { throw new Error(`ho toccato «Vola» e la scena «${verso}» non si è aperta`); });
  };
  const esito = { tappa: quale, schermo: nome };
  try {
    await pagina.vai(`http://127.0.0.1:${server.address().port}/${quale === 'volo' ? `?scena=volo&missione=${op.missione || 'op3-m1'}&seme=7` : op.anticipo ? '?anticipo=1' : ''}`);
    console.log(`       ${nome}: ${await pagina.valuta(leggiScheda).catch((e) => e.message)}`);
    esito.pronta_s = await scena(quale);
    const tela = await pagina.valuta(leggiTela);
    console.log(`       ${nome}: ${tela.testo}`);
    if (tela.vuota) difetti.push(`la tela del gioco non ha punti: si vede nero (${tela.testo})`);
    await pausa(Number(op.secondi || 40) * 1000);
    await foto(quale);
    if (quale === 'menu') {
      const a = await pagina.valuta(leggiAttesa).catch((e) => ({ passi: [], guasto: e.message }));
      a.passi.sort((x, y) => y[1] - x[1]);
      console.log(`       apertura ${nome}: motore acceso a ${a.motore / 1000} s, poi ${a.passi.length} passi in ${Math.round(a.passi.reduce((t, x) => t + x[1], 0) / 1000)} s${a.guasto ? ` (${a.guasto})` : ''}\n         ${a.passi.slice(0, 14).map(([k, ms]) => `${k} ${ms} ms`).join('\n         ')}`);
      esito.attesa = a;
      // il percorso di chi gioca, nella stessa pagina: la memoria si somma e si vede se basta
      const compila = () => pagina.valuta(() => Math.round(window.__spia.compila)), al_menu = await compila();
      esito.briefing_s = await vola('menu', 'briefing');
      esito.compila_ms = [al_menu, await compila() - al_menu];
      console.log(`       ${nome}: fermo ad aspettare gli shader ${esito.compila_ms[0]} ms fino al menu, ${esito.compila_ms[1]} ms dal menu al briefing`);
      for (const r of (await pagina.valuta(() => window.__spia.righe)).filter((x) => x.startsWith('ATTESA '))) console.log(`       ${nome}: ${r}`);
      await pausa(8000);
      await foto('briefing');
      esito.decollo_s = await vola('briefing', 'volo');
      // uno shader nuovo a battaglia cominciata è un gioco che si ferma un attimo: qui si contano
      await pausa(5000);
      const prima = await pagina.valuta(() => window.__spia.programmi);
      await pausa(20000);
      esito.programmi_in_volo = await pagina.valuta(() => window.__spia.programmi) - prima;
      await foto('decollo');
      if (op.chi) {
        await pagina.valuta(() => { window.__spia.guarda = true; });
        await pausa(8000);
        for (const x of await pagina.valuta(() => window.__spia.chi || [])) console.log(`       ${String(Math.round(x.triangoli)).padStart(8)} triangoli, ${x.chiamate} chiamate, fino a ${x.copie} copie, tela ${x.dove}: ${x.nomi}`);
      }
      if (op.anticipo) {   // la seconda apertura, coi programmi della scheda grafica ricordati dalla prima (strumenti/web/programmi.js)
        const conto = () => pagina.valuta(() => JSON.stringify(window.auroraProgrammi || {}));
        console.log(`       ${nome}: prima apertura, programmi ${await conto()}`);
        const da = secondi();
        await pagina.vai(`http://127.0.0.1:${server.address().port}/?anticipo=1`);
        const menu = await scena('menu') - da, al_menu2 = await compila();
        await foto('ritorno');
        const tocco = secondi(), briefing = await vola('menu', 'briefing') - tocco;
        esito.ritorno = { menu_s: menu, briefing_s: briefing, compila_ms: [al_menu2, await compila() - al_menu2] };
        console.log(`       ${nome}: seconda apertura, menu in ${menu.toFixed(1)} s, briefing ${briefing.toFixed(1)} s dopo il tocco, fermo per gli shader ${esito.ritorno.compila_ms.join(' + ')} ms, programmi ${await conto()}`);
        for (const r of righe.filter((x) => x.startsWith('ATTESA '))) console.log(`       ${nome}: ${r}`);
      }
      console.log(`       ${nome}: briefing a ${esito.briefing_s} s (scarico e preparazione del volo), in volo a ${esito.decollo_s} s, shader nuovi in volo ${esito.programmi_in_volo}`);
    }
  } catch (e) { difetti.push(e.message.split('\n')[0]); }
  if (!pagina.chiusa) {
    const s = await pagina.valuta(leggiSpia).catch(() => null);
    if (s) ({ righe } = s, difetti.push(...s.guasti.map((g) => `errore della pagina: ${g.slice(0, 300)}`)));
    if (s) Object.assign(esito, { wasm_mb: Math.round(s.memoria / MB), immagini_mb: Math.round(s.immagini / MB), chiamate: s.chiamate, triangoli: Math.round(s.triangoli), programmi: s.programmi, quadri: s.quadri, processore_ms: Math.round(s.conti * 10) / 10 });
  }
  esito.scaricati_mb = Math.round(server.dati / MB);
  for (const r of new Set(righe)) if (/ERROR:|CONTEXT_LOST|out of memory/i.test(r)) difetti.push(r.split('\n')[0].slice(0, 300));
  for (const [cosa, tetto] of Object.entries(TETTI)) if (esito[cosa] > tetto) difetti.push(`${cosa} ${esito[cosa]} sopra il tetto di ${tetto}`);
  esito.avvisi = [...new Set(righe.filter((r) => /WARNING:/.test(r)).map((r) => r.split('\n')[0]))];
  fs.writeFileSync(path.join(dove, `${nome}-${quale}.txt`), righe.join('\n'));
  if (difetti.length) {
    for (const r of [...new Set(righe.filter((x) => /ERROR:/.test(x)))].slice(0, 2)) if (r.includes('\n')) console.log(r.split('\n').slice(0, 12).map((x) => `         | ${x.slice(0, 200)}`).join('\n'));
    await pagina.indaga?.(dove, `${nome}-${quale}`);
  }
  await pagina.chiudi().catch(() => {});
  return { ...esito, difetti };
}

try {
  const cartella = path.resolve(op.cartella || path.join(RADICE, 'godot-prove/pacchi/pagina-web'));
  if (!fs.existsSync(path.join(cartella, 'index.html'))) throw new Error(`manca ${cartella}/index.html: va preparata, i comandi sono in cima a questo file`);
  const motore = op.motore || 'chromium', dove = path.join(RADICE, 'godot-prove/uscite', `browser-${motore}`);
  fs.rmSync(dove, { recursive: true, force: true }); fs.mkdirSync(dove, { recursive: true });
  const server = await servi(cartella), resoconto = [];
  for (const nome of String(op.formati || 'iphone-lato,ipad').split(',')) {
    if (!SCHERMI[nome]) throw new Error(`schermo sconosciuto: ${nome} (ci sono ${Object.keys(SCHERMI).join(', ')})`);
    for (const quale of String(op.tappe || 'menu,volo').split(',')) {
      const e = await tappa(motore, server, quale, nome, dove);
      resoconto.push(e);
      console.log(`${e.difetti.length ? 'ERRORE' : 'ok    '} ${motore} ${nome} ${quale}: pronta in ${e.pronta_s ?? '—'} s, scaricati ${e.scaricati_mb} MB, WebAssembly ${e.wasm_mb ?? '?'} MB, immagini ${e.immagini_mb ?? '?'} MB, ${e.chiamate ?? '?'} chiamate, ${e.triangoli ?? '?'} triangoli, processore ${e.processore_ms ?? '?'} ms a fotogramma`);
      for (const d of e.difetti.slice(0, 12)) console.log(`       ${d}`);
    }
  }
  server.close();
  fs.writeFileSync(path.join(dove, 'resoconto.json'), JSON.stringify({ motore, tappe: resoconto }, null, 2));
  console.log(`foto in ${path.relative(RADICE, dove)}`);
  process.exit(resoconto.some((e) => e.difetti.length) ? 1 : 0);
} catch (e) {
  console.error(`NON VERIFICATO: ${e.message}`);
  process.exit(2);
}
