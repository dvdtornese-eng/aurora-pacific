// Genera i casi di parità facendo girare il VERO PAC/src/comandi.js (con mira.js) in Node, con un DOM minimo finto.
// Uso: node genera-parita.mjs CARTELLA_PAC file-uscita.json
import { writeFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';
import path from 'node:path';

const [pac, uscita] = process.argv.slice(2);

// ---- DOM minimo ----
class Nodo {
  constructor() { this.h = {}; this.style = {}; this.hidden = true; this.classi = new Set();
    this.classList = { add: c => this.classi.add(c), remove: c => this.classi.delete(c), contains: c => this.classi.has(c) }; }
  addEventListener(n, f) { (this.h[n] ||= []).push(f); }
  emetti(n, e = {}) { const ev = { preventDefault() {}, stopPropagation() {}, ...e }; for (const f of this.h[n] || []) f(ev); }
  setPointerCapture() {}
}
let ora = 0, vib = 0, pad = null;
const win = new Nodo(); win.innerWidth = 390; win.innerHeight = 844; win.orientation = 0;
const body = new Nodo();
const doc = { pointerLockElement: null, body };
const coarse = { matches: false };
const metti = (n, v) => Object.defineProperty(globalThis, n, { value: v, configurable: true, writable: true });
metti('window', win); metti('document', doc); metti('screen', { orientation: null });
metti('matchMedia', () => coarse);
metti('performance', { now: () => ora });
metti('navigator', { getGamepads: () => (pad ? [pad] : []), vibrate: () => { vib++; return true; } });
win.DeviceOrientationEvent = function () {};

// una copia del modulo per caso: comandi.js tiene l'ora dell'ultima vibrazione fuori da creaComandi
let copia = 0;
const carica = () => import(pathToFileURL(path.join(pac, 'src/comandi.js')).href + '?caso=' + copia++);
const { TASTO } = await import(pathToFileURL(path.join(pac, 'src/sim/volo.js')).href);

// ---- un caso: una lista di operazioni, fatte su un comandi.js nuovo ----
async function esegui(ops) {
  const { creaComandi } = await carica();
  win.h = {}; win.innerWidth = 390; win.innerHeight = 844; win.orientation = 0;
  body.classi = new Set(['in-volo']); doc.pointerLockElement = null; coarse.matches = false; pad = null; vib = 0; ora = 0;
  const superficie = new Nodo(), stick = new Nodo(), pomello = new Nodo();
  const tasti = { FUOCO: new Nodo(), TURBO: new Nodo(), FRENO: new Nodo() };
  const az = { manovra: new Nodo(), carrello: new Nodo(), ordini: new Nodo(), bomba: new Nodo(), grappolo: new Nodo(), razzi: new Nodo() };
  const c = creaComandi({ superficie, stick, pomello, tasti, manovra: az.manovra, carrello: az.carrello, ordini: az.ordini,
    armi: { bomba: az.bomba, grappolo: az.grappolo, razzi: az.razzi } });
  c.ascoltaInclinazione();
  const partite = new Map(), letture = [];
  const xy = s => (s.match(/-?[\d.]+(e-?\d+)?/g) || [0, 0]).map(Number);
  for (const [op, ...a] of ops) {
    if (op === 'giu') { const [tipo, id, x, y, button, t] = a; ora = t; superficie.emetti('pointerdown', { pointerType: tipo, pointerId: id, clientX: x, clientY: y, button, timeStamp: t }); }
    else if (op === 'muovi') { const [tipo, id, x, y, mx, my] = a; const e = { pointerType: tipo, pointerId: id, clientX: x, clientY: y, movementX: mx, movementY: my }; superficie.emetti('pointermove', e); win.emetti('pointermove', e); }
    else if (op === 'su') { const [tipo, id, button, t, annulla] = a; ora = t; superficie.emetti(annulla ? 'pointercancel' : 'pointerup', { pointerType: tipo, pointerId: id, button, timeStamp: t }); }
    else if (op === 'pgiu') { const [nome, id, tipo] = a; (tasti[nome] || az[nome]).emetti('pointerdown', { pointerId: id, pointerType: tipo }); }
    else if (op === 'psu') { const [nome, id] = a; if (tasti[nome]) tasti[nome].emetti('pointerup', { pointerId: id }); }
    else if (op === 'kgiu') win.emetti('keydown', { code: a[0], repeat: a[1] });
    else if (op === 'ksu') win.emetti('keyup', { code: a[0] });
    else if (op === 'sfoca') win.emetti('blur');
    else if (op === 'pad') pad = a[0] && { connected: true, axes: a[0].assi, buttons: a[0].premuti.map((p, i) => ({ pressed: p, value: a[0].valori[i] })),
      vibrationActuator: { playEffect: () => { vib++; return Promise.resolve(); } } };
    else if (op === 'orient') { win.orientation = a[2]; win.emetti('deviceorientation', { beta: a[0], gamma: a[1] }); }
    else if (op === 'opz') c.stato.opzioni[a[0]] = a[1];
    else if (op === 'amb') {
      const [k, v] = a;
      if (k === 'larg') win.innerWidth = v; else if (k === 'alt') win.innerHeight = v;
      else if (k === 'grossolano') coarse.matches = v;
      else if (k === 'bloccato') doc.pointerLockElement = v ? superficie : null;
      else if (k === 'senza_blocco') c.stato.senzaBlocco = v;
      else if (k === 'in_volo') { if (v) body.classi.add('in-volo'); else body.classi.delete('in-volo'); }
    }
    else if (op === 'leggi') {
      const [p, t] = a; ora = t;
      let s = null;
      if (p) { s = partite.get(p.id) || {}; partite.set(p.id, s); s.passo = p.passo; s.fermoFino = p.fermoFino; }
      const r = c.leggi(s);
      const o = xy(stick.style.transform || ''), m = xy(pomello.style.transform || '');
      letture.push([r.sx, r.sy, r.b, c.stato.dispositivo, stick.hidden ? 0 : 1, stick.hidden ? 0 : o[0], stick.hidden ? 0 : o[1], stick.hidden ? 0 : m[0], stick.hidden ? 0 : m[1], vib]);
    }
  }
  return letture;
}

// ---- i casi. Numeri sempre esatti in binario (multipli di 1/64), così passano dal JSON senza cambiare ----
let seme = 1942;
const caso = () => { seme = (seme + 0x6D2B79F5) | 0; let t = Math.imul(seme ^ (seme >>> 15), 1 | seme); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
const intero = (a, b) => a + Math.floor(caso() * (b - a + 1));
const num = (a, b) => intero(a * 64, b * 64) / 64;
const scegli = v => v[intero(0, v.length - 1)];
const casi = [];
const nuovi = [];
const nuovo = (nome, ops) => nuovi.push({ nome, ops });

// stick a tocco: griglia di posizioni, compresi l'orlo della zona morta e l'inseguimento oltre il raggio
const SPOSTA = [-200, -90, -80.25, -64, -48, -20, -8, -4, -3.875, -3.8125, -1, 0, 1, 3.8125, 3.875, 4, 8, 20, 48, 64, 80, 80.25, 90, 200];
for (const dx of SPOSTA) {
  const ops = [];
  for (const dy of SPOSTA) ops.push(['giu', 'touch', 1, 100, 600, 0, 10], ['muovi', 'touch', 1, 100 + dx, 600 + dy, 0, 0], ['leggi', null, 20], ['su', 'touch', 1, 0, 30, false], ['leggi', null, 40]);
  nuovo('stick dx=' + dx, ops);
}
// mouse a puntatore bloccato e libero
for (let i = 0; i < 40; i++) {
  const libero = i % 2 === 1;
  const ops = [['amb', 'larg', scegli([844, 1180, 1440, 390])], ['amb', 'alt', scegli([390, 820, 900, 844])], ['amb', 'senza_blocco', libero], ['amb', 'bloccato', !libero],
    ['giu', 'mouse', 9, num(0, 1440), num(0, 900), 0, 5], ['leggi', { id: 1, passo: 1, fermoFino: 0 }, 6]];
  for (let j = 0; j < 30; j++) {
    const salto = caso() < 0.1;
    ops.push(['muovi', 'mouse', 9, num(0, 1440), num(0, 900), salto ? num(-500, 500) : num(-30, 30), salto ? num(-500, 500) : num(-30, 30)]);
    ops.push(['leggi', { id: caso() < 0.03 ? 2 : 1, passo: 10 + j, fermoFino: caso() < 0.05 ? 10 + j : 0 }, 10 + j]);
    if (caso() < 0.15) ops.push(['su', 'mouse', 9, scegli([0, 2]), 12 + j, false]);
    if (caso() < 0.15) ops.push(['giu', 'mouse', 9, num(0, 1440), num(0, 900), scegli([0, 2]), 13 + j]);
  }
  nuovo((libero ? 'mouse libero ' : 'mouse bloccato ') + i, ops);
}
// tastiera: tutte le combinazioni dei tasti di volo e dei tenuti
const CODICI = ['ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight', 'KeyW', 'KeyA', 'KeyS', 'KeyD', 'Space', 'KeyJ', 'ShiftLeft', 'ShiftRight', 'KeyK',
  'ControlLeft', 'ControlRight', 'KeyQ', 'KeyL', 'KeyE', 'KeyR', 'KeyG', 'KeyT', 'Digit1', 'Digit2', 'Digit3', 'Numpad1', 'Numpad2', 'Numpad3', 'KeyV'];
for (const a of CODICI) {
  const ops = [];
  for (const b of CODICI) ops.push(['kgiu', a, false], ['kgiu', b, false], ['leggi', null, 1], ['leggi', null, 2], ['ksu', a], ['ksu', b], ['leggi', null, 3]);
  nuovo('tastiera ' + a, ops);
}
// doppio tocco: tempi e distanze attorno alle soglie (320 ms, 70 pt), anche da mancino e col pollice già sullo stick
for (const mancino of [false, true]) for (const tempo of [1, 319, 320, 321]) for (const dist of [0, 69.984375, 70, 71]) for (const stickGiu of [false, true]) {
  const x = mancino ? 60 : 330;
  nuovo(`doppio ${mancino} ${tempo} ${dist} ${stickGiu}`, [['opz', 'mancino', mancino], ...(stickGiu ? [['giu', 'touch', 7, 390 - x, 700, 0, 100]] : []),
    ['giu', 'touch', 1, x, 500, 0, 1000], ['su', 'touch', 1, 0, 1000, false], ['giu', 'touch', 2, x + dist, 500, 0, 1000 + tempo], ['leggi', null, 2000], ['leggi', null, 2001]]);
}
// mescolanza di tutto
const NOMI = ['FUOCO', 'TURBO', 'FRENO', 'manovra', 'carrello', 'ordini', 'bomba', 'grappolo', 'razzi'];
for (let i = 0; i < 300; i++) {
  let t = 1000;
  const ops = [['amb', 'grossolano', caso() < 0.5], ['opz', 'facile', caso() < 0.7], ['opz', 'autofuoco', caso() < 0.7], ['opz', 'inverti', caso() < 0.3],
    ['opz', 'inclina', caso() < 0.5], ['opz', 'mancino', caso() < 0.3], ['opz', 'vibra', scegli(['piena', 'leggera', 'spenta'])]];
  const soloTocco = i % 3 === 0;
  for (let j = 0; j < 80; j++) {
    t += intero(1, 200);
    const che = soloTocco ? scegli([0, 0, 1, 2, 3, 8, 9, 9, 9, 9]) : intero(0, 9);
    if (che === 0) ops.push(['giu', 'touch', intero(1, 3), num(0, 390), num(0, 844), 0, t]);
    else if (che === 1) ops.push(['muovi', 'touch', intero(1, 3), num(0, 390), num(0, 844), 0, 0]);
    else if (che === 2) ops.push(['su', 'touch', intero(1, 3), 0, t, caso() < 0.2]);
    else if (che === 3) ops.push(caso() < 0.6 ? ['pgiu', scegli(NOMI), intero(4, 6), caso() < 0.9 ? 'touch' : 'mouse'] : ['psu', scegli(NOMI), intero(4, 6)]);
    else if (che === 4) ops.push(caso() < 0.6 ? ['kgiu', scegli(CODICI), caso() < 0.1] : ['ksu', scegli(CODICI)]);
    else if (che === 5) ops.push(['muovi', 'mouse', 9, num(0, 390), num(0, 844), num(-20, 20), num(-20, 20)]);
    else if (che === 6) {
      if (caso() < 0.15) ops.push(['pad', null]);
      else {
        const premuti = Array.from({ length: 16 }, () => caso() < 0.12);
        ops.push(['pad', { assi: [caso() < 0.4 ? num(-0.125, 0.125) : num(-1, 1), caso() < 0.4 ? num(-0.125, 0.125) : num(-1, 1)], premuti, valori: premuti.map(p => (p ? 1 : (caso() < 0.05 ? num(0, 1) : 0))) }]);
      }
    } else if (che === 7) ops.push(caso() < 0.8 ? ['orient', num(-180, 180), num(-90, 90), scegli([0, 90, -90, 180])] : ['amb', scegli(['in_volo', 'bloccato', 'senza_blocco']), caso() < 0.6]);
    else if (che === 8) { if (caso() < 0.1) ops.push(['sfoca']); }
    else ops.push(['leggi', caso() < 0.8 ? { id: intero(1, 2), passo: j, fermoFino: intero(0, 10) } : null, t]);
  }
  ops.push(['leggi', null, t + 1]);
  nuovo('misto ' + i, ops);
}
for (const c of nuovi) casi.push({ ...c, atteso: await esegui(c.ops) });
writeFileSync(uscita, JSON.stringify({ TASTO, casi }));
console.log(`generati ${casi.length} casi, ${casi.reduce((n, c) => n + c.atteso.length, 0)} letture da comandi.js`);
