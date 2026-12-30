#!/usr/bin/env node
// Apre il gioco esportato per il browser e lo prova come farebbe un giocatore: menu, tocco su «Vola», briefing, volo.
// Prima si prepara la pagina vera, con i pacchetti tagliati:
//   node godot/strumenti/pacchetti/confeziona.mjs --in godot-prove/pacchi/web
//   node godot/strumenti/web/impacchetta.mjs --da godot-prove/pacchi/web --in godot-prove/pacchi/pagina-web --versione prova
// --chi true: dopo il decollo scrive quali materiali fanno i triangoli. --ritorno true (o quante): riapre la pagina tre volte, senza e con i programmi in anticipo.
// --registra true: mette nella pagina i programmi della scheda grafica che il gioco ha chiesto (../../web/registra-programmi.mjs).
//   node godot/strumenti/collaudi/piattaforme/prova-browser.mjs [--cartella godot-prove/pacchi/pagina-web] [--missione op3-m1]
//        [--motore chromium|webkit|safari|aperto] [--formati iphone-lato,ipad,android] [--secondi 40] [--tappe menu,volo | giro: la Battaglia aperta nei momenti fissi]
//        [--scelte aereo=f6f,carico=pieno: solo nei voli liberi] [--premi 0.93x0.55: un tocco lì, in parti dello schermo, o un tasto (Digit1), e due foto dopo]
// «safari» è il Safari vero, solo su un Mac (sudo safaridriver --enable): mac = quello del computer, iphone e ipad = quello dei simulatori di
// Xcode, che stanno solo in piedi. Non dice quanto corre un iPhone vero né quando gli finisce la memoria.
// «aperto» è il browser di tutti i giorni, senza safaridriver: su un Mac vero misura quanto corre davvero (browser-aperto.mjs).
// Guarda errori, pagina chiusa, schermo nero, secondi per arrivare, memoria di WebAssembly e delle immagini, chiamate di disegno e triangoli
// (contati dentro WebGL, quindi valgono anche senza scheda grafica; i fotogrammi al secondo invece qui sono finti e non si giudicano).
// Scrive foto e resoconto.json in godot-prove/uscite/browser-<motore>/. Uscite: 0 bene, 1 difetto, 2 non verificato. Tetti: prestazioni/tetti.json, «web».
import fs from 'node:fs';
import http from 'node:http';
import https from 'node:https';
import path from 'node:path';
import { execFileSync, spawn } from 'node:child_process';
import { createRequire } from 'node:module';
import { pathToFileURL } from 'node:url';
import { RADICE } from '../comune.mjs';
import { codifica, leggi } from '../immagini/png.mjs';
import { mettiProgrammi } from '../../web/registra-programmi.mjs';
import { apriAperto, macchina, posta, ubbidisci } from './browser-aperto.mjs';

const op = {};
for (let i = 2; i < process.argv.length; i += 2) op[process.argv[i].replace(/^--/, '')] = process.argv[i + 1];
export const SCHERMI = { iphone: [390, 844], 'iphone-lato': [844, 390], ipad: [820, 1180], 'ipad-lato': [1180, 820], mac: [1440, 900],
  'mac-quadro': [900, 925],   // la finestra di Safari com'era davvero sul Mac di Davide (22/12): titolo del briefing sopra il casco
  android: [412, 915], 'android-lato': [915, 412] };   // un Pixel, in piedi e di lato
// Godot riconosce il telefono da qui: senza, su uno schermo da iPhone partirebbe il gioco da computer. L'iPad si presenta come un Mac
const SAFARI = 'AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0';
const CHI = {
  iphone: `Mozilla/5.0 (iPhone; CPU iPhone OS 18_7 like Mac OS X) ${SAFARI} Mobile/15E148 Safari/604.1`,
  ipad: `Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) ${SAFARI} Safari/605.1.15`,
  // Chrome su Android dichiara sempre «Android 10; K», qualunque sia il telefono
  android: 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/141.0.0.0 Mobile Safari/537.36',
};
export const RIGHE_GUASTE = /ERROR:|CONTEXT_LOST|out of memory/i;   // le righe del diario che sono un difetto
const TIPI = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png' };
let cartella;
const TETTI = JSON.parse(fs.readFileSync(path.join(RADICE, 'godot/strumenti/collaudi/prestazioni/tetti.json'), 'utf8')).web;

/** quanta parte del terzo in alto è nera del tutto: di giorno il cielo non lo è mai, e di notte resta un filo di blu */
export function cieloNero(png) {
  const { larghezza: w, altezza: h, dati } = leggi(png), righe = Math.floor(h / 3), passo = dati.length / (w * h);
  let nero = 0;
  for (let i = 0; i < w * righe; i++) if (dati[i * passo] + dati[i * passo + 1] + dati[i * passo + 2] === 0) nero++;
  return nero / (w * righe);
}

const stampa = (f) => {   // i punti letti dalla scheda grafica, in un PNG
  const rgb = Buffer.from(f.dati, 'base64'), rgba = new Uint8Array(f.w * f.h * 4).fill(255);
  for (let i = 0; i < f.w * f.h; i++) for (let c = 0; c < 3; c++) rgba[i * 4 + c] = rgb[i * 3 + c];
  return codifica({ larghezza: f.w, altezza: f.h, dati: rgba });
};

// dentro la pagina, prima del gioco: conta ciò che passa da WebGL e tiene d'occhio la memoria di WebAssembly
function spia() {
  const s = window.__spia = { chiamate: 0, triangoli: 0, quadri: 0, immagini: 0, programmi: 0, memoria: null, giri: [], conti: [], righe: [], guasti: [], passi: [] };
  for (const nome of ['log', 'warn', 'error']) { const vero = console[nome]; console[nome] = (...a) => { if (!s.motore && String(a[0]).includes('Godot Engine')) s.motore = performance.now(); if (s.righe.length < 3000) s.righe.push(a.join(' ')); vero.apply(console, a); }; }
  // con il posto e la pila: senza, un errore visto solo in Safari non si ritrova
  const dove = (x) => String(x?.stack || '').replaceAll('\n', ' < ').slice(0, 500);
  addEventListener('error', (e) => s.guasti.push(`${e.message} @ ${String(e.filename).split('/').pop()}:${e.lineno}:${e.colno} ${dove(e.error)}`));
  addEventListener('unhandledrejection', (e) => s.guasti.push(`${e.reason} ${dove(e.reason)}`));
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
  // quali programmi nascono a volo cominciato (s.in_volo lo accende la prova): mai visti o rifatti, con le opzioni e i nomi del materiale
  const testi = new WeakMap(), fatti = new Set();
  s.nati = []; s.tolti = 0;
  prima('shaderSource', (o, t) => testi.set(o, t));
  prima('deleteProgram', (p) => { if (p && s.in_volo) s.tolti++; });
  prima('linkProgram', function (p) {
    const testo = (this.getAttachedShaders(p) || []).map((o) => testi.get(o) || '').join('\n');
    let a = testo.length, b = 0x41c6ce57;
    for (let i = 0; i < testo.length; i++) { const c = testo.charCodeAt(i); a = Math.imul(a ^ c, 2654435761); b = Math.imul(b ^ c, 1597334677); }
    const h = `${(a >>> 0).toString(36)}.${(b >>> 0).toString(36)}`, rifatto = fatti.has(h);
    fatti.add(h);
    if (!s.in_volo || s.nati.length >= 300 || testo.length < 200) return;   // i programmi vuoti di programmi.js non costano niente
    const elenco = (re) => [...new Set([...testo.matchAll(re)].map((m) => m[1]))];
    s.nati.push({ quando: Math.round(performance.now() / 1000), h, rifatto, opzioni: elenco(/^#define ((?:MODE|USE|DISABLE|ADDITIVE|BASE)_\w+)\s*$/gm), nomi: elenco(/\b(m_\w+)/g).slice(0, 14) });
  });
  // quanto il gioco resta fermo ad aspettare che la scheda grafica finisca di compilare: è lì, alla domanda «è pronto?», che si aspetta
  s.compila = 0;
  for (const nome of ['compileShader', 'linkProgram', 'getProgramParameter', 'getShaderParameter', 'getUniformLocation', 'getUniformBlockIndex']) {
    const vero = P[nome];
    P[nome] = function (...a) { const da = performance.now(); try { return vero.apply(this, a); } finally { s.compila += performance.now() - da; } };
  }
  // se la scheda grafica molla il gioco, tutto ciò che viene dopo sembra un errore di shader: si segna il primo momento e perché
  const ora = () => `a ${Math.round(performance.now() / 100) / 10} s, ${s.programmi} programmi, ${s.chiamate} chiamate, texture ${Math.round(s.immagini / 1048576)} MB`;
  addEventListener('webglcontextlost', (e) => { s.persa = true; s.guasti.push(`il browser ha tolto la scheda grafica al gioco ${ora()} ${e.statusMessage || ''}; prima di cadere: ${ultime.join(' · ')}`); }, true);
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
  // ciò che resta acceso sulla scheda grafica: quanti oggetti per genere, e i byte dei modelli e delle tele fuori schermo (la prova lunga: una perdita si vede qui)
  const vivi = s.vivi = {}, di = {};
  for (const g of ['Buffer', 'Texture', 'Program', 'Shader', 'Framebuffer', 'Renderbuffer', 'VertexArray', 'Sampler', 'Query', 'TransformFeedback', 'Sync']) {
    const tutti = di[g] = new Set(), nasce = g === 'Sync' ? 'fenceSync' : `create${g}`, vero = P[nasce];
    vivi[g] = 0;
    P[nasce] = function (...a) { const o = vero.apply(this, a); if (o) { tutti.add(o); vivi[g] = tutti.size; } return o; };
    prima(`delete${g}`, (o) => { if (tutti.delete(o)) vivi[g] = tutti.size; });
  }
  s.modelli = 0; s.tele = 0;
  const lunghezze = new WeakMap(), tampone = new Map();
  let vao = null;
  const chiave = (b) => (b === 0x8893 ? vao || 'indici' : b);   // gli indici stanno dentro l'oggetto dei vertici legato in quel momento
  const segna = (o, byte, dove) => { if (!o) return; s[dove] += byte - (lunghezze.get(o) || 0); lunghezze.set(o, byte); };
  prima('bindVertexArray', (v) => { vao = v; });
  prima('bindBuffer', (b, o) => tampone.set(chiave(b), o));
  prima('bufferData', (b, d, _u, da, n) => segna(tampone.get(chiave(b)), typeof d === 'number' ? d : n || (d ? d.byteLength - (da || 0) * (d.BYTES_PER_ELEMENT || 1) : 0), 'modelli'));
  prima('deleteBuffer', (o) => { if (o) segna(o, 0, 'modelli'); });
  let tela2 = null;
  prima('bindRenderbuffer', (_b, o) => { tela2 = o; });
  prima('renderbufferStorage', (_b, _f, w, h) => segna(tela2, w * h * 4, 'tele'));
  prima('renderbufferStorageMultisample', (_b, n, _f, w, h) => segna(tela2, w * h * 4 * Math.max(1, n), 'tele'));
  prima('deleteRenderbuffer', (o) => { if (o) segna(o, 0, 'tele'); });
  prima('activeTexture', (u) => { unita = u; });
  // le ultime cose chieste alla scheda grafica: se si arrende, il colpevole di solito è fra queste
  const ultime = [], annota = (nome, come) => prima(nome, (...a) => { ultime.push(`${Math.round(performance.now() / 100) / 10} ${nome.replace('compressed', 'c.')} ${come ? come(...a) : ''}`); if (ultime.length > 14) ultime.shift(); });
  const esa = (n) => (typeof n === 'number' ? n.toString(16) : '?');
  for (const n of ['texImage2D', 'texStorage2D', 'compressedTexImage2D']) annota(n, (_b, l, f, w, h) => `${esa(f)} liv ${l} ${w}x${h}`);
  for (const n of ['texImage3D', 'texStorage3D', 'compressedTexImage3D']) annota(n, (_b, l, f, w, h, d) => `${esa(f)} liv ${l} ${w}x${h}x${d}`);
  annota('renderbufferStorageMultisample', (_b, n, f, w, h) => `${esa(f)} x${n} ${w}x${h}`); annota('blitFramebuffer'); annota('generateMipmap'); annota('linkProgram'); annota('clear'); annota('readPixels');
  annota('bufferData', (_b, d, _u, _o, n) => `${n || (typeof d === 'number' ? d : d?.byteLength)} byte`);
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
  // il fotogramma appena disegnato, letto punto per punto dalla scheda grafica e rimpicciolito facendo la media. Niente tele 2D: in Safari su un Mac
  // virtuale (22/12) toDataURL torna vuoto e getImageData dà InvalidStateError, e una foto mancata non dice se il gioco si vede
  const leggi = (tela, larga) => {
    const gl = tela.getContext('webgl2'), W = tela.width || 1, H = tela.height || 1, punti = new Uint8Array(W * H * 4);
    const tenuti = [gl.getParameter(gl.READ_FRAMEBUFFER_BINDING), gl.getParameter(gl.PIXEL_PACK_BUFFER_BINDING)];
    gl.bindFramebuffer(gl.READ_FRAMEBUFFER, null); gl.bindBuffer(gl.PIXEL_PACK_BUFFER, null);
    gl.readPixels(0, 0, W, H, gl.RGBA, gl.UNSIGNED_BYTE, punti);
    gl.bindFramebuffer(gl.READ_FRAMEBUFFER, tenuti[0]); gl.bindBuffer(gl.PIXEL_PACK_BUFFER, tenuti[1]);
    const k = Math.max(1, Math.ceil(W / larga)), w = Math.max(1, Math.floor(W / k)), h = Math.max(1, Math.floor(H / k)), dati = new Uint8Array(w * h * 3);
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) for (let c = 0; c < 3; c++) {
      let somma = 0;
      for (let j = 0; j < k; j++) for (let i = 0; i < k; i++) somma += punti[((H - 1 - y * k - j) * W + x * k + i) * 4 + c] || 0;
      dati[(y * w + x) * 3 + c] = somma / (k * k);
    }
    return { w, h, dati };
  };
  const scatta = (tela) => {
    const { w, h, dati } = leggi(tela, 1500);
    let testo = '';
    for (let i = 0; i < dati.length; i += 30000) testo += String.fromCharCode.apply(null, dati.subarray(i, i + 30000));
    return { w, h, dati: btoa(testo) };
  };
  // «Vola» è l'unico pulsante color ambra pieno: dove sta lo dice l'immagine, così la prova regge se il menu cambia disposizione
  const pulsante = (tela) => {
    const { w, h, dati: p } = leggi(tela, 300), q = tela.getBoundingClientRect();
    let n = 0, x = 0, y = 0;
    for (let i = 0; i < w * h; i++) if (p[i * 3] > 225 && Math.abs(p[i * 3 + 1] - 177) < 25 && p[i * 3 + 2] < 110) { n++; x += i % w; y += Math.floor(i / w); }
    return n > w * h / 700 ? [q.left + (x / n + 0.5) / w * q.width, q.top + (y / n + 0.5) / h * q.height] : null;
  };
  // quanto lavora il processore a ogni fotogramma (script, fisica, preparare i disegni): qui è vero, la scheda grafica finta sta in un altro processo
  const chiede = window.requestAnimationFrame.bind(window);
  // dove se ne va un'attesa: il tempo dentro ogni famiglia di chiamate, solo quando `cronometro` è acceso (misurare costa)
  const cronometra = (gruppo, nomi) => { for (const n of nomi) { const vero = P[n]; P[n] = function (...a) { if (!s.cronometro) return vero.apply(this, a); const da = performance.now(), x = vero.apply(this, a); s.cronometro[gruppo] = (s.cronometro[gruppo] || 0) + performance.now() - da; return x; }; } };
  cronometra('immagini', ['texImage2D', 'texImage3D', 'texSubImage2D', 'texSubImage3D', 'texStorage2D', 'texStorage3D', 'compressedTexImage2D', 'compressedTexImage3D', 'compressedTexSubImage2D', 'compressedTexSubImage3D', 'generateMipmap']);
  cronometra('modelli', ['bufferData', 'bufferSubData']);
  cronometra('disegni', ['drawArrays', 'drawElements', 'drawArraysInstanced', 'drawElementsInstanced', 'clear', 'blitFramebuffer']);
  cronometra('riletture', ['readPixels', 'getBufferSubData', 'finish', 'clientWaitSync', 'getError']);
  window.requestAnimationFrame = (f) => chiede((x) => { const da = performance.now(), prima = s.chiamate; if (s.guarda) chi = new Map(); f(x); if (s.cronometro) s.cronometro.gioco = (s.cronometro.gioco || 0) + performance.now() - da; if (chi?.size) { s.guarda = false; s.chi = elenca(document.querySelector('canvas').getContext('webgl2')); chi = null; } if (s.chiamate > prima) { if (s.scatta) { s.scatta = false; s.scatto = scatta(document.querySelector('canvas')); } if (s.cercaVola) { s.cercaVola = false; s.vola = pulsante(document.querySelector('canvas')); } s.conti.push(performance.now() - da); if (s.conti.length > 40) s.conti.shift(); } });
  let c = 0, t = 0, ultimo = 0;
  const giro = () => {
    if (s.chiamate > c) { const ora = performance.now(); if (ultimo) s.passi.push(ora - ultimo); if (s.passi.length > 60000) s.passi.shift(); ultimo = ora; s.quadri++; s.giri.push([s.chiamate - c, s.triangoli - t]); if (s.giri.length > 40) s.giri.shift(); }
    c = s.chiamate; t = s.triangoli; chiede(giro);
  };
  chiede(giro);
}
// chiamate e triangoli sono la mediana degli ultimi 40 fotogrammi: i primi preparano riflessi e ombre e non fanno testo
export const leggiScheda = () => {
  const gl = document.createElement('canvas').getContext('webgl2');
  if (!gl) return 'WebGL 2 non si apre';
  const vera = gl.getExtension('WEBGL_debug_renderer_info');
  // un quadratino rosso letto indietro: dove non va, foto vuote e tele 2D rotte sono della macchina, non del gioco
  const due = document.createElement('canvas').getContext('2d');
  let foglio = 'va';
  try { due.fillStyle = '#f00'; due.fillRect(0, 0, 9, 9); if (due.getImageData(2, 2, 1, 1).data[0] !== 255) foglio = 'dà nero'; } catch (e) { foglio = `non si rilegge (${e.name})`; }
  return `tela 2D ${foglio} · ${gl.getParameter(vera ? vera.UNMASKED_RENDERER_WEBGL : gl.RENDERER)} · texture ${gl.getParameter(gl.MAX_TEXTURE_SIZE)} · ${gl.getSupportedExtensions().filter((x) => /astc|etc|s3tc|float/.test(x)).map((x) => x.replace(/^(WEBGL|EXT|OES)_/, '')).join(' ')}`;
};
// quanto è grande la tela del gioco: in Safari su Mac (22/12) risultava di zero punti, e chi gioca avrebbe visto nero
export const leggiTela = () => {
  const tele = [...document.querySelectorAll('canvas')], t = tele[0], q = t.getBoundingClientRect();
  return { vuota: !t.width || !t.height, testo: `tele ${tele.length}, la prima ${t.width}x${t.height} punti (in pagina ${Math.round(q.width)}x${Math.round(q.height)}), finestra ${innerWidth}x${innerHeight} di ${outerWidth}x${outerHeight}, densità ${devicePixelRatio}, schermo ${screen.width}x${screen.height}, ${document.visibilityState}` };
};
// quanto corre: dice qualcosa solo dove c'è una scheda grafica vera
const leggiRitmo = () => {
  const p = window.__spia.passi.splice(0).sort((a, b) => a - b), t = p.reduce((a, b) => a + b, 0), q = (x) => Math.round(p[Math.min(p.length - 1, Math.floor(p.length * x))] * 10) / 10;
  return p.length < 2 ? { testo: 'nessun fotogramma' } : { fps: Math.round(p.length / t * 10000) / 10, meta_ms: q(0.5), p95_ms: q(0.95), peggiore_ms: q(1), scatti: p.filter((x) => x > 50).length,
    testo: `${Math.round(p.length / t * 10000) / 10} fps in ${Math.round(t / 1000)} s, metà dei fotogrammi in ${q(0.5)} ms, il 95% in ${q(0.95)}, il peggiore ${q(1)}, ${p.filter((x) => x > 50).length} oltre 50 ms` };
};
const leggiSpia = () => {
  const s = window.__spia, mezzo = (i) => s.giri.map((g) => g[i]).sort((a, b) => a - b)[s.giri.length >> 1] || 0;
  return { conti: s.conti.sort((a, b) => a - b)[s.conti.length >> 1] || 0, immagini: s.immagini, programmi: s.programmi, quadri: s.quadri, righe: s.righe, guasti: s.guasti, chiamate: mezzo(0), triangoli: mezzo(1), memoria: s.memoria ? s.memoria.buffer.byteLength : 0 };
};

// di un'attesa: quanto dura, quanto lavora il gioco e in che cosa. Ciò che manca sono fotogrammi vuoti e lo scarico
const leggiCronometro = () => {
  const s = window.__spia, c = s.cronometro || {}, sec = (x = 0) => (x < 1000 ? `${Math.round(x)} ms` : `${Math.round(x / 100) / 10} s`);
  const testo = c.inizio ? `${sec(performance.now() - c.inizio)}, il gioco lavora ${sec(c.gioco)}: shader ${sec(s.compila - c.compila)} (${s.programmi - c.programmi} programmi), disegni ${sec(c.disegni)}, immagini ${sec(c.immagini)}, modelli ${sec(c.modelli)}, riletture ${sec(c.riletture)}` : '';
  s.cronometro = { inizio: performance.now(), programmi: s.programmi, compila: s.compila };
  return testo;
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

export function servi(cartella) {
  const rispondi = (q, r) => {
    const u = new URL(q.url, 'http://x');
    if (s.posta?.rispondi(q, r, u)) return undefined;
    if (u.pathname === '/portale') { r.writeHead(200, { 'content-type': 'text/html; charset=utf-8', 'cache-control': 'no-store' }); return r.end('<!doctype html><title>Portale</title><p>Il gioco è chiuso.'); }
    const f = path.join(cartella, u.pathname.endsWith('/') ? 'index.html' : path.normalize(u.pathname));
    if (!fs.existsSync(f)) { r.writeHead(u.pathname === '/favicon.ico' ? 204 : 404); return r.end(); }
    s.dati = (s.dati || 0) + fs.statSync(f).size;
    // le stesse regole di tornil.it (server/gate.php): la pagina mai tenuta, i pezzi con l'impronta nel nome per sempre
    const tieni = path.basename(f) === 'index.html' ? 'private, no-store' : f.includes(`${path.sep}pezzi${path.sep}`) ? 'private, max-age=31536000, immutable' : 'private, max-age=3600';
    // Cross-Origin-Opener-Policy: la pagina del gioco sta in un processo suo, e chi torna al Portale lo chiude con tutta la sua memoria (--coop no: senza)
    const suo = path.basename(f) === 'index.html' && op.coop !== 'no' ? { 'cross-origin-opener-policy': 'same-origin' } : {};
    r.writeHead(200, { 'content-type': TIPI[path.extname(f)] || 'application/octet-stream', 'cache-control': tieni, ...suo });
    if (path.basename(f) !== 'index.html') return fs.createReadStream(f).pipe(r);
    return r.end(fs.readFileSync(f, 'utf8').replace(/<head>/i, `<head><script>(${spia})()${s.posta ? `;(${ubbidisci})()` : ''}</script>`));
  };
  // --https CARTELLA: col certificato di certificato-prova.sh. Safari butta la pagina «no-store» solo in https, e la memoria di chi riapre si misura così
  const sicuro = op.https && fs.existsSync(path.join(op.https, 'fidato'));
  const s = sicuro ? https.createServer({ key: fs.readFileSync(path.join(op.https, 'chiave.pem')), cert: fs.readFileSync(path.join(op.https, 'certificato.pem')) }, rispondi) : http.createServer(rispondi);
  s.via = () => `http${sicuro ? 's' : ''}://127.0.0.1:${s.address().port}/`;
  return new Promise((fatto) => { s.listen(0, '127.0.0.1', () => fatto(s)); });
}

const MB = 1024 * 1024, pausa = (ms) => new Promise((f) => { setTimeout(f, ms); });

/** Una pagina nuova in un browser nuovo: la memoria della tappa prima non deve pesare su questa. Playwright e Safari si usano allo stesso modo. */
export async function apri(motore, nome, server) {
  const [width, height] = SCHERMI[nome], tocco = !nome.startsWith('mac');
  if (motore === 'safari') return apriSafari(nome);
  if (motore === 'aperto') return apriAperto(nome, server, { accendi, stampa, pesi });
  const { chromium, webkit } = createRequire(import.meta.url)(process.env.PLAYWRIGHT || 'playwright');
  const browser = motore === 'webkit' ? await webkit.launch() : await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  const pagina = await (await browser.newContext({ viewport: { width, height }, hasTouch: tocco, isMobile: tocco, locale: op.tappe === 'giro' ? 'it-IT' : undefined, userAgent: CHI[nome.split('-')[0]] })).newPage();
  const p = { chiusa: false, lati: async () => [width, height] };
  pagina.on('crash', () => { p.chiusa = true; });
  // quello che la scheda grafica di un iPhone non sa fare (letto il 22/12 dal simulatore su un Mac fisico): senza questo, qui passa e lì si vede nero.
  // Vale anche per Android: è il caso più stretto fra i telefoni
  // Mac, iPhone e iPad leggono 16 immagini per disegno, questa scheda finta 32: con 16 una in più del dovuto scrive sopra a quelle del motore. Dal 29/12
  // il mare ne aveva 13 e su ogni apparecchio Apple il cielo era nero, qui azzurro (controlla-struttura.mjs conta i materiali)
  await pagina.addInitScript(() => {
    const W = WebGL2RenderingContext.prototype, { getParameter } = W;
    W.getParameter = function (n) { return n === 0x8872 ? Math.min(16, getParameter.call(this, n)) : getParameter.call(this, n); };   // MAX_TEXTURE_IMAGE_UNITS
  });
  if (tocco) await pagina.addInitScript(() => {
    const W = WebGL2RenderingContext.prototype, { getExtension, getSupportedExtensions } = W, manca = (n) => ['OES_texture_float_linear', 'EXT_float_blend'].includes(n) || /s3tc/.test(n);
    W.getExtension = function (n) { return manca(n) ? null : getExtension.call(this, n); };
    W.getSupportedExtensions = function () { return (getSupportedExtensions.call(this) || []).filter((n) => !manca(n)); };
  });
  return Object.assign(p, {
    vai: (u) => pagina.goto(u), valuta: (f) => pagina.evaluate(f), foto: async () => {
      if (!op.lettura) return pagina.screenshot({ timeout: 120000 });
      await pagina.evaluate(() => { window.__spia.scatto = null; window.__spia.scatta = true; }); await pausa(4000);
      return stampa(await pagina.evaluate(() => window.__spia.scatto));
    },
    tocca: (x, y) => (tocco ? pagina.touchscreen.tap(x, y) : pagina.mouse.click(x, y, { delay: 80 })),
    batti: (tasto, ms = 150) => pagina.keyboard.press(tasto, { delay: ms }), chiudi: () => browser.close(),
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

// quanta memoria tengono la pagina e la scheda grafica, come le conta il sistema (quella per cui un iPhone chiude la pagina)
export const processi = () => {
  try {
    // «top» taglia i nomi: quale WebKit sia (la pagina, WebContent, o la scheda grafica, GPU) lo dice «ps»
    const nome = (pid, corto) => { try { return execFileSync('ps', ['-p', pid, '-o', 'comm='], { encoding: 'utf8', stdio: 'pipe' }).trim().split('/').at(-1); } catch { return corto; } };
    return execFileSync('top', ['-l', '1', '-o', 'mem', '-n', '40', '-stats', 'mem,pid,command'], { encoding: 'utf8', timeout: 30000, stdio: 'pipe' }).split('\n').filter((x) => /WebKit|SimMetal|Safari/.test(x))
      .map((x) => { const [peso, pid, ...resto] = x.trim().split(/\s+/); return { peso, pid: Number(pid), nome: nome(pid, resto.join(' ')) }; });
  } catch { return []; }   // il top di Linux è un altro
};
const scritti = (p) => p.map((x) => `${x.peso} ${x.nome}`).join(', ');
const pesi = () => scritti(processi());
// le pagine del gioco ancora in memoria, in MB, dalla più nuova: la prima è quella aperta adesso, le altre sono di chi è già uscito
export const megabyte = (peso) => parseFloat(peso) * (/G/.test(peso) ? 1024 : /K/.test(peso) ? 1 / 1024 : 1);
const pagineAperte = (p) => p.filter((x) => /WebContent/.test(x.nome) && megabyte(x.peso) > 250).sort((a, b) => b.pid - a.pid).map((x) => Math.round(megabyte(x.peso)));

async function apriSafari(nome) {
  const porta = 4800 + Math.floor(Math.random() * 1000), autista = spawn('safaridriver', ['-p', String(porta)], { stdio: 'inherit' });
  const chiedi = async (metodo, via, corpo) => {
    const r = await fetch(`http://127.0.0.1:${porta}${via}`, { method: metodo, body: corpo ? JSON.stringify(corpo) : undefined, headers: { 'content-type': 'application/json' }, signal: AbortSignal.timeout(300000) });
    const { value } = await r.json();
    if (!r.ok) throw new Error(`Safari: ${value?.message || value?.error || r.status}`);
    return value;
  };
  for (let i = 0; i < 40; i++) { try { await chiedi('GET', '/status'); break; } catch { await pausa(500); } }
  const vuole = nome.startsWith('mac') ? { browserName: 'Safari' } : { browserName: 'Safari', platformName: 'iOS', 'safari:useSimulator': true, 'safari:deviceType': nome.startsWith('ipad') ? 'iPad' : 'iPhone' };
  if (!nome.startsWith('mac')) vuole['safari:deviceUDID'] = accendi(nome.startsWith('ipad') ? 'iPad' : 'iPhone');
  const inizio = Date.now();
  let aperta;
  for (let giro = 1; !aperta; giro++) {   // su un Mac di GitHub il simulatore appena acceso può non rispondere al primo colpo
    try { aperta = await chiedi('POST', '/session', { capabilities: { alwaysMatch: vuole } }); } catch (e) { if (giro === 4) { autista.kill(); throw e; } console.log(`Safari non risponde (${e.message.slice(0, 120)}), riprovo`); await pausa(15000); }
  }
  console.log(`Safari ${aperta.capabilities.browserVersion}, ${aperta.capabilities['safari:deviceName'] || 'Mac'} ${aperta.capabilities['safari:platformVersion'] || ''}`);
  const s = `/session/${aperta.sessionId}`;
  if (nome.startsWith('mac')) await chiedi('POST', `${s}/window/rect`, { width: SCHERMI[nome][0], height: SCHERMI[nome][1] });
  const valuta = (f) => chiedi('POST', `${s}/execute/sync`, { script: `return (${f})()`, args: [] });
  return {
    chiusa: false, valuta, lati: () => valuta(() => [innerWidth, innerHeight]), vai: (u) => chiedi('POST', `${s}/url`, { url: u }),
    // nella foto di safaridriver il disegno di WebGL manca (Mac di GitHub, 22/12): si prende il fotogramma appena disegnato dal gioco
    foto: async () => {
      await valuta(() => { window.__spia.scatto = null; window.__spia.scatta = true; });
      for (let i = 0; i < 120; i++) { const d = await valuta(() => window.__spia.scatto); if (d) return stampa(d); await pausa(500); }
      throw new Error('il gioco non disegna più: nessun fotogramma in un minuto');
    },
    batti: (tasto, ms = 150) => chiedi('POST', `${s}/actions`, { actions: [{ type: 'key', id: 'tasti',
      actions: [{ type: 'keyDown', value: tasto.slice(-1).toLowerCase() }, { type: 'pause', duration: ms }, { type: 'keyUp', value: tasto.slice(-1).toLowerCase() }] }] }),
    tocca: (x, y) => chiedi('POST', `${s}/actions`, { actions: [{ type: 'pointer', id: 'dito', parameters: { pointerType: nome.startsWith('mac') ? 'mouse' : 'touch' },
      actions: [{ type: 'pointerMove', duration: 0, x: Math.round(x), y: Math.round(y) }, { type: 'pointerDown', button: 0 }, { type: 'pause', duration: 100 }, { type: 'pointerUp', button: 0 }] }] }),
    pesi, processi,
    // solo nei simulatori: che cosa si vedeva, che cosa ha scritto WebKit e quali programmi si sono arresi
    indaga: async (dove, etichetta) => {
      if (nome.startsWith('mac')) return;
      const u = vuole['safari:deviceUDID'], prova = (f) => { try { return f(); } catch (e) { return String(e.message).slice(0, 200); } };
      prova(() => execFileSync('xcrun', ['simctl', 'io', u, 'screenshot', path.join(dove, `${etichetta}-schermo.png`)], { timeout: 60000 }));
      const cartella = path.join(process.env.HOME, 'Library/Logs/DiagnosticReports');
      // dal più vecchio: il primo arresto è la causa, gli altri gli vanno dietro. Del programma che fa da scheda grafica si legge anche dove si è fermato
      const arresti = (prova(() => fs.readdirSync(cartella).filter((x) => x.endsWith('.ips')).map((x) => [fs.statSync(path.join(cartella, x)).mtimeMs, x]).filter(([t]) => t > inizio).sort((x, y) => x[0] - y[0])) || []);
      const referti = arresti.slice(0, 8).map(([, f]) => prova(() => {
        const testo = fs.readFileSync(path.join(cartella, f), 'utf8'), j = JSON.parse(testo.slice(testo.indexOf('\n'))), filo = j.threads?.[j.faultingThread ?? 0];
        const dove = f.startsWith('SimMetalHost') || f.includes('WebKit') ? `\n           ${(filo?.frames || []).slice(0, 16).map((q) => q.symbol || `${j.usedImages?.[q.imageIndex]?.name}+${q.imageOffset}`).join(' < ').slice(0, 1200)}` : '';
        return `         arresto ${f}, acceso ${j.procLaunch}, caduto ${j.captureTime}: ${j.exception?.signal} ${JSON.stringify(j.asi || j.termination || '').slice(0, 700)}${dove}`;
      }));
      console.log(referti.join('\n'));
      const diario = prova(() => execFileSync('xcrun', ['simctl', 'spawn', u, 'log', 'show', '--last', '15m', '--style', 'compact', '--predicate', '(process CONTAINS "WebKit" OR process CONTAINS "Safari" OR process CONTAINS "Metal") AND (eventMessage CONTAINS[c] "context lost" OR eventMessage CONTAINS[c] "GPU process" OR eventMessage CONTAINS[c] "jetsam" OR eventMessage CONTAINS[c] "terminat" OR eventMessage CONTAINS[c] "memory limit" OR eventMessage CONTAINS[c] "XPC" OR eventMessage CONTAINS[c] "assert" OR eventMessage CONTAINS[c] "allocat")'], { encoding: 'utf8', timeout: 180000, maxBuffer: 1 << 28 }));
      console.log(String(diario).split('\n').filter((x) => x.trim() && !/BackgroundTask/.test(x)).slice(0, 25).map((x) => `         : ${x.slice(0, 260)}`).join('\n'));
      // la scheda grafica dei Mac virtuali di GitHub si ferma da sola nel simulatore, al primo disegno dell'interfaccia (22/12): su un iPhone vero e su
      // un Mac fisico quel pezzo non c'è, quindi non è un difetto trovato e nemmeno una prova passata
      return referti.some((x) => x.includes('AppleParavirtGPU')) ? 'si è fermata la scheda grafica del Mac virtuale (AppleParavirtGPU), non il gioco: serve un Mac fisico' : '';
    },
    chiudi: async () => { await chiedi('DELETE', s).catch(() => {}); autista.kill(); },
  };
}

/** la pagina sa fare un video di ciò che si vede (la giocata migliore)? Lo registra davvero, lo riapre e guarda che non sia nero o tutto uguale */
async function provaVideo(pagina) {
  // sul Mac virtuale di GitHub Safari non regge le tele 2D nemmeno senza il gioco (vedi leggiScheda), e copiarci il gioco gli fa perdere la scheda grafica: lì il video non si può provare
  if (/tela 2D non si rilegge/.test(await pagina.valuta(leggiScheda))) return { testo: 'video NON VERIFICATO: su questo computer le tele 2D sono rotte anche senza il gioco. Si prova su un Mac vero' };
  const p = await pagina.valuta(() => typeof window.auroraPagina?.gira === 'function' && (window.auroraPagina.buttaVideo(), window.auroraPagina.gira(true), true));
  if (!p) return { testo: 'questa pagina non fa video' };
  // con la scheda grafica finta di GitHub un fotogramma dura più di un secondo, e di tre fotogrammi non esce un video: se ne aspettano 15, al massimo un minuto
  await pagina.valuta(() => { const s = window.__spia, conta = () => { s.ripresi++; requestAnimationFrame(conta); }; s.ripresi = 0; requestAnimationFrame(conta); });
  for (let i = 0; i < 120 && (i < 10 || await pagina.valuta(() => window.__spia.ripresi) < 15); i++) await pausa(500);
  await pagina.valuta(() => { window.auroraPagina.gira(false); });
  for (let i = 0; i < 60 && !await pagina.valuta(() => window.auroraPagina.haVideo()); i++) await pausa(250);
  if (!await pagina.valuta(() => window.auroraPagina.haVideo())) return { testo: 'questo browser non sa registrare: il tasto VIDEO non compare' };
  await pagina.valuta(() => {
    const crea = URL.createObjectURL, clic = HTMLAnchorElement.prototype.click, puo = navigator.canShare;
    let file = null;
    navigator.canShare = () => false; HTMLAnchorElement.prototype.click = () => {}; URL.createObjectURL = (f) => { file = f; return crea.call(URL, f); };
    window.auroraPagina.condividiVideo('prova');
    navigator.canShare = puo; HTMLAnchorElement.prototype.click = clic; URL.createObjectURL = crea;
    const v = window.__spia.film = document.createElement('video');
    v.muted = v.playsInline = true; v.src = crea.call(URL, file); v.file = file; v.play().catch(() => {});
  });
  // con la macchina carica aprirlo può voler più di qualche secondo: si aspetta il primo fotogramma, non un tempo fisso
  for (let i = 0; i < 60 && !await pagina.valuta(() => { const v = window.__spia.film; return !!v.error || (v.readyState >= 2 && v.currentTime > 0.5); }); i++) await pausa(500);
  return pagina.valuta(() => {
    const v = window.__spia.film, t = document.createElement('canvas'), largo = t.width = t.height = 16, d = t.getContext('2d');
    d.drawImage(v, 0, 0, largo, largo);
    const p = d.getImageData(0, 0, largo, largo).data, luce = [...Array(largo * largo).keys()].map((i) => p[i * 4] + p[i * 4 + 1] + p[i * 4 + 2]);
    const chiaro = Math.round(Math.max(...luce) / 3), scuro = Math.round(Math.min(...luce) / 3), r = { testo: `video ${v.videoWidth}x${v.videoHeight}, ${window.__spia.ripresi} fotogrammi, ${v.file.type}, ${Math.round(v.file.size / 1024)} KB, dal più scuro ${scuro} al più chiaro ${chiaro}` };
    if (v.error || !v.videoWidth || chiaro < 40 || chiaro - scuro < 15) r.difetto = `il video della giocata non si vede: ${r.testo}${v.error ? `, ${v.error.message}` : ''}`;
    return r;
  });
}

// Il giro di controllo della Battaglia aperta (--tappe giro): il gioco porta l'aereo nei momenti fissi (godot/avvio/controllo_vista.gd), qui si
// fotografa e si controlla ciò che si può misurare. Le foto poi si guardano: cielo, colori, ruote, navi, scoppi, barre, elica.
const NAVI_MIN_M = 700;   // le due navi più vicine non stanno mai sotto questa distanza
async function giro(pagina, foto, difetti, nome, attesa) {
  for (const momento of ['partenza', 'duello', 'aeroporto', 'flotta', 'mare']) {
    await pagina.valuta(new Function(`window.auroraVisto = null; window.auroraControllo('${momento}')`));
    let visto = null;
    for (const fine = Date.now() + attesa; !visto && Date.now() < fine;) { await pausa(500); visto = await pagina.valuta(() => window.auroraVisto || null); }
    if (!visto) throw new Error(`giro: il momento «${momento}» non è arrivato`);
    console.log(`       ${nome} giro ${momento}: ${JSON.stringify(visto)}`);
    await foto(`giro-${momento}`);
    if (visto.ruote_fuori.length) difetti.push(`giro ${momento}: carrello fuori in volo (${visto.ruote_fuori.join(', ')})`);
    if (visto.navi_m >= 0 && visto.navi_m < NAVI_MIN_M) difetti.push(`giro ${momento}: due navi a ${visto.navi_m} m (almeno ${NAVI_MIN_M})`);
  }
}

async function tappa(motore, server, quale, nome, dove) {
  const difetti = [], pagina = await apri(motore, nome, server), t0 = Date.now(), secondi = () => Math.round((Date.now() - t0) / 100) / 10;
  let righe = [];
  server.dati = 0;
  const attesa = Number(op.attesa || (motore === 'safari' && !nome.startsWith('mac') ? 600 : 240)) * 1000;   // il simulatore disegna piano
  const scena = async (s) => {
    const fine = Date.now() + attesa;
    for (;;) {
      if (pagina.chiusa) throw new Error('la pagina si è chiusa da sola (memoria finita?)');
      righe = await pagina.valuta(() => (window.__spia ? window.__spia.righe : null));
      if (!righe) throw new Error('la pagina è ripartita da capo (memoria finita?)');
      // «briefing|volo»: dalla prima schermata VOLA porta nella Battaglia aperta, che non ha briefing
      if (s.split('|').some((n) => righe.some((r) => r.includes(`SCENA ${n}`)))) return secondi();
      if (await pagina.valuta(() => window.__spia?.persa)) throw new Error(`il browser ha tolto la scheda grafica al gioco prima della scena «${s}»`);
      if (Date.now() > fine) throw new Error(`dopo ${attesa / 1000} s la scena «${s}» non è arrivata`);
      await pausa(500);
    }
  };
  let al_primo_menu = 0;
  const ritorni = [], vecchie = [];   // dopo ogni riapertura: MB della pagina aperta, quante pagine di prima restano
  const foto = async (cosa) => {
    const dati = await pagina.foto(), [w, h] = await pagina.lati();
    const tutti = pagina.processi?.(), peso = tutti ? scritti(tutti) : pagina.pesi?.();
    if (peso) console.log(`       ${nome} ${cosa}, memoria: ${peso}`);
    // chi riapre il gioco non deve tenersi in memoria anche la pagina di prima: 505, 567, 556, 540 MB in https, 520, 1366, 1440 se resta (22/12, Safari 26)
    const [mb = NaN, ...prima] = tutti ? pagineAperte(tutti) : [parseInt(peso, 10)];
    if (cosa === 'menu') al_primo_menu = mb;
    if (cosa.startsWith('ritorno-')) { ritorni.push(mb); vecchie.push(prima.length); }
    fs.writeFileSync(path.join(dove, `${nome}-${cosa}.png`), dati);
    if (dati.length < w * h / 40) difetti.push(`${cosa}: la foto è quasi vuota (${dati.length} byte), schermo nero?`);
    if (cosa === 'volo' || (cosa.startsWith('giro-') && cosa !== 'giro-menu')) { const nero = cieloNero(dati); if (nero > 0.3) difetti.push(`${cosa}: il cielo è nero (${Math.round(nero * 100)}% del terzo in alto)`); }
  };
  /** tocca «Vola» dove si vede, come il pollice, e aspetta la scena dopo */
  const vola = async (da, verso) => {
    const cerca = async () => {
      await pagina.valuta(() => { window.__spia.vola = null; window.__spia.cercaVola = true; });
      await pausa(3000);
      return pagina.valuta(() => window.__spia.vola);
    };
    // «SCENA menu» dice che la scena c'è, non che si vede: sopra può stare ancora la schermata d'attesa (Safari, al ritorno dal volo)
    // e le carte entrano scivolando. Si guarda finché il tasto ambra non compare, poi ancora una volta per toccarlo dove è arrivato
    let dove = null;
    for (const fine = Date.now() + 45000; !dove && Date.now() < fine;) dove = await cerca();
    if (dove) dove = await cerca() || dove;
    if (!dove) throw new Error(`nella scena «${da}» non trovo il pulsante «Vola»`);
    await pagina.valuta(leggiCronometro);
    await pagina.tocca(...dove);
    const quando = await scena(verso).catch(() => { throw new Error(`ho toccato «Vola» e la scena «${verso}» non si è aperta`); });
    console.log(`       ${nome}, da «Vola» a ${verso}: ${await pagina.valuta(leggiCronometro)}`);
    await pagina.valuta(() => { window.__spia.cronometro = null; });
    return quando;
  };
  const esito = { tappa: quale, schermo: nome }, corre = motore === 'aperto' || (motore === 'safari' && nome.startsWith('mac'));
  try {
    if (quale === 'giro') {   // il menu è uno dei momenti fissi: si fotografa prima di andare in battaglia
      await pagina.vai(server.via());
      await scena('menu');
      await pausa(5000);
      await foto('giro-menu');
    }
    await pagina.vai(`${server.via()}${quale === 'giro' ? '?scena=volo&missione=atollo&seme=7&controllo=1' : quale === 'volo' ? `?scena=volo&missione=${op.missione || 'op3-m1'}&seme=7${op.scelte ? '&' + op.scelte.replaceAll(',', '&') : ''}` : op.registra ? '?prepara=tutto' : ''}`);
    console.log(`       ${nome}: ${await pagina.valuta(leggiScheda).catch((e) => e.message)}`);
    esito.pronta_s = await scena(quale === 'giro' ? 'volo' : quale);
    const tela = await pagina.valuta(leggiTela);
    console.log(`       ${nome}: ${tela.testo}`);
    if (tela.vuota) difetti.push(`la tela del gioco non ha punti: si vede nero (${tela.testo})`);
    await pagina.valuta(leggiRitmo);
    await pausa(Number(op.secondi || (quale === 'giro' ? 8 : 40)) * 1000);
    if (corre) { esito.ritmo = await pagina.valuta(leggiRitmo); console.log(`       ${nome} ${quale}: ${esito.ritmo.testo}`); }
    if (quale === 'giro') await giro(pagina, foto, difetti, nome, attesa);
    else await foto(quale);
    if (quale === 'volo' && op.premi) {      // un tasto dello schermo: «--premi 0.72x0.62», in parti della pagina
      if (/^[A-Z]/.test(op.premi)) {         // o un tasto del computer, col nome del browser: «--premi Digit1»
        await pagina.batti(op.premi);
      } else {
        const [px, py] = op.premi.split('x').map(Number), [lx, ly] = await pagina.valuta(() => [innerWidth, innerHeight]);
        await pagina.tocca(px * lx, py * ly);
      }
      for (const n of [1, 2]) { await pausa(1500); await foto(`tocco-${n}`); }
    }
    if (quale === 'volo') {
      const v = await provaVideo(pagina);
      console.log(`       ${nome}: ${v.testo}`);
      if (v.difetto) difetti.push(v.difetto);
    }
    if (quale === 'menu') {
      const a = await pagina.valuta(leggiAttesa).catch((e) => ({ passi: [], guasto: e.message }));
      a.passi.sort((x, y) => y[1] - x[1]);
      console.log(`       apertura ${nome}: motore acceso a ${a.motore / 1000} s, poi ${a.passi.length} passi in ${Math.round(a.passi.reduce((t, x) => t + x[1], 0) / 1000)} s${a.guasto ? ` (${a.guasto})` : ''}\n         ${a.passi.slice(0, 14).map(([k, ms]) => `${k} ${ms} ms`).join('\n         ')}`);
      esito.attesa = a;
      // il percorso di chi gioca, nella stessa pagina: la memoria si somma e si vede se basta
      const compila = () => pagina.valuta(() => Math.round(window.__spia.compila));
      // chi gioca ha poca rete: stando fermi sul menu non deve scendere la partita, che arriva dopo «Vola» (tetto in tetti.json)
      if (!op.registra) { esito.menu_fermo_mb = Math.round(server.dati / MB); console.log(`       ${nome}: fermi sul menu, scaricati ${esito.menu_fermo_mb} MB`); }
      esito.briefing_s = await vola('menu', 'briefing|volo');
      for (const r of (await pagina.valuta(() => window.__spia.righe)).filter((x) => x.startsWith('ATTESA '))) console.log(`       ${nome}: ${r}`);
      await pausa(8000);
      await foto('briefing');
      esito.decollo_s = righe.some((r) => r.includes('SCENA volo')) ? esito.briefing_s : await vola('briefing', 'volo');
      // uno shader nuovo a battaglia cominciata è un gioco che si ferma un attimo: qui si contano
      await pausa(5000);
      await pagina.valuta(() => { window.__spia.in_volo = true; });   // da qui si contano (quelli vuoti di programmi.js no)
      await pagina.valuta(leggiRitmo);
      await pausa(20000);
      if (corre) { esito.ritmo_missione = await pagina.valuta(leggiRitmo); console.log(`       ${nome} prima missione: ${esito.ritmo_missione.testo}`); }
      esito.programmi_in_volo = await pagina.valuta(() => window.__spia.nati.length);
      await foto('decollo');
      if (op.chi) {
        await pagina.valuta(() => { window.__spia.guarda = true; });
        await pausa(8000);
        for (const x of await pagina.valuta(() => window.__spia.chi || [])) console.log(`       ${String(Math.round(x.triangoli)).padStart(8)} triangoli, ${x.chiamate} chiamate, fino a ${x.copie} copie, tela ${x.dove}: ${x.nomi}`);
      }
      const conto = () => pagina.valuta(() => JSON.stringify(window.auroraProgrammi || {}));
      console.log(`       ${nome}: programmi della scheda grafica in anticipo ${await conto()}`);
      if (op.registra) console.log(`       ${nome}: ${mettiProgrammi(cartella, motore, Buffer.from(await pagina.valuta(() => window.auroraProgrammi.esporta())))} programmi messi nella pagina`);
      // chi torna, senza e con i programmi preparati in anticipo (strumenti/web/programmi.js): anche il sistema se li ricorda, quindi si confronta
      for (const [volta, come] of (op.ritorno ? ['?anticipo=0', ...Array(Math.max(2, Number(op.ritorno) - 1 || 0)).fill('')] : []).entries()) {
        // chi esce dal gioco torna al Portale e poi lo riapre: due pagine, non una sull'altra
        if (op.portale) { await pagina.vai(`${server.via()}portale`); await pausa(1500); }
        const da = secondi();
        await pagina.vai(`${server.via()}${come}`);
        const menu = await scena('menu') - da, al_menu = await compila();
        await foto(`ritorno-${volta + 1}`);
        const tocco = secondi(), briefing = await vola('menu', 'briefing|volo') - tocco;
        (esito.ritorni ||= []).push({ come, menu_s: menu, briefing_s: briefing, compila_ms: [al_menu, await compila() - al_menu] });
        console.log(`       ${nome}: di nuovo, ${come || 'in anticipo'}: menu in ${menu.toFixed(1)} s, briefing ${briefing.toFixed(1)} s dopo il tocco, fermo per gli shader ${esito.ritorni.at(-1).compila_ms.join(' + ')} ms, programmi ${await conto()}`);
        for (const r of righe.filter((x) => x.startsWith('ATTESA '))) console.log(`       ${nome}: ${r}`);
      }
      // Dal Portale il gioco si apre ogni volta in un processo nuovo (Cross-Origin-Opener-Policy): la pagina aperta pesa come la prima volta (circa 530 MB) e
      // Safari ne tiene da parte al massimo una di prima, che butta quando serve posto (misure del 23/12). Il difetto è se la pagina aperta cresce, all'ultima
      // riapertura o in due di fila, o se le vecchie si accumulano. Ricaricare la pagina sopra sé stessa invece resta nello stesso processo, a 800-960 MB.
      const alta = ritorni.map((mb) => mb > al_primo_menu * 1.6);
      if (server.via().startsWith('https')) {
        if (alta.some((x, i) => x && (i === alta.length - 1 || alta[i + 1])))
          difetti.push(`riaprendo, ${ritorni.join(', ')} MB contro ${al_primo_menu} la prima volta: la pagina di prima è rimasta in memoria`);
        if (vecchie.some((n) => n > 1)) difetti.push(`riaprendo restano in memoria ${vecchie.join(', ')} pagine di prima: si accumulano`);
        if (motore === 'safari' && ![al_primo_menu, ...ritorni].every((mb) => mb > 0)) difetti.push('la memoria di Safari non si è letta: la prova non vale');
        if (ritorni.length) console.log(`       ${nome}: riaprendo, la pagina aperta pesa ${ritorni.join(', ')} MB contro ${al_primo_menu} la prima volta; di prima ne restano ${vecchie.join(', ')}`);
      }
      console.log(`       ${nome}: briefing a ${esito.briefing_s} s (scarico e preparazione del volo), in volo a ${esito.decollo_s} s, shader nuovi in volo ${esito.programmi_in_volo}`);
    }
  } catch (e) { difetti.push(e.message.split('\n')[0]); }
  if (!pagina.chiusa) {
    const s = await pagina.valuta(leggiSpia).catch(() => null);
    if (s) ({ righe } = s, difetti.push(...s.guasti.map((g) => `errore della pagina: ${g.slice(0, 900)}`)));
    if (s) Object.assign(esito, { wasm_mb: Math.round(s.memoria / MB), immagini_mb: Math.round(s.immagini / MB), chiamate: s.chiamate, triangoli: Math.round(s.triangoli), programmi: s.programmi, quadri: s.quadri, processore_ms: Math.round(s.conti * 10) / 10 });
  }
  esito.scaricati_mb = Math.round(server.dati / MB);
  for (const r of new Set(righe)) if (RIGHE_GUASTE.test(r)) difetti.push(r.split('\n')[0].slice(0, 300));
  for (const [cosa, tetto] of Object.entries(TETTI)) if (esito[cosa] > tetto) difetti.push(`${cosa} ${esito[cosa]} sopra il tetto di ${tetto}`);
  esito.avvisi = [...new Set(righe.filter((r) => /WARNING:/.test(r)).map((r) => r.split('\n')[0]))];
  fs.writeFileSync(path.join(dove, `${nome}-${quale}.txt`), righe.join('\n'));
  if (difetti.length) {
    for (const r of [...new Set(righe.filter((x) => /ERROR:/.test(x)))].slice(0, 2)) if (r.includes('\n')) console.log(r.split('\n').slice(0, 12).map((x) => `         | ${x.slice(0, 200)}`).join('\n'));
    esito.non_verificato = await pagina.indaga?.(dove, `${nome}-${quale}`);
  }
  await pagina.chiudi().catch(() => {});
  return { ...esito, difetti };
}

// prova-lunga.mjs prende di qui server, spia e browser: la prova corre solo se questo file è quello lanciato
if (import.meta.url === pathToFileURL(fs.realpathSync(process.argv[1])).href) try {
  cartella = path.resolve(op.cartella || path.join(RADICE, 'godot-prove/pacchi/pagina-web'));
  if (!fs.existsSync(path.join(cartella, 'index.html'))) throw new Error(`manca ${cartella}/index.html: va preparata, i comandi sono in cima a questo file`);
  const motore = op.motore || 'chromium', dove = path.join(RADICE, 'godot-prove/uscite', `browser-${motore}`);
  fs.rmSync(dove, { recursive: true, force: true }); fs.mkdirSync(dove, { recursive: true });
  const server = await servi(cartella), resoconto = [];
  if (motore === 'aperto') { server.posta = posta(); console.log(macchina()); }
  for (const nome of String(op.formati || 'iphone-lato,ipad').split(',')) {
    if (!SCHERMI[nome]) throw new Error(`schermo sconosciuto: ${nome} (ci sono ${Object.keys(SCHERMI).join(', ')})`);
    for (const quale of String(op.tappe || 'menu,volo').split(',')) {
      const e = await tappa(motore, server, quale, nome, dove);
      resoconto.push(e);
      if (e.non_verificato) console.log(`NON VERIFICATO: ${e.non_verificato}`);
      console.log(`${e.difetti.length ? 'ERRORE' : 'ok    '} ${motore} ${nome} ${quale}: pronta in ${e.pronta_s ?? '—'} s, scaricati ${e.scaricati_mb} MB, WebAssembly ${e.wasm_mb ?? '?'} MB, immagini ${e.immagini_mb ?? '?'} MB, ${e.chiamate ?? '?'} chiamate, ${e.triangoli ?? '?'} triangoli, processore ${e.processore_ms ?? '?'} ms a fotogramma`);
      for (const d of e.difetti.slice(0, 12)) console.log(`       ${d}`);
    }
  }
  server.close();
  fs.writeFileSync(path.join(dove, 'resoconto.json'), JSON.stringify({ motore, tappe: resoconto }, null, 2));
  console.log(`foto in ${path.relative(RADICE, dove)}`);
  process.exit(resoconto.some((e) => e.difetti.length && !e.non_verificato) ? 1 : resoconto.some((e) => e.non_verificato) ? 2 : 0);
} catch (e) {
  console.error(`NON VERIFICATO: ${e.message}`);
  process.exit(2);
}
