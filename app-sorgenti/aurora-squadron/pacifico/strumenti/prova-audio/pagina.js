// Prova d'ascolto dell'audio del volo (15/12): 74 secondi di volo finto (pattuglia, duello con due Zero, contraerea,
// attacco alla flotta, picchiata e abbattuto) suonati «fuori linea» due volte, col gioco di prima (synth di suoni.js
// e i cinque brani di prima, dal commit indicato a strumenti/prova-audio.mjs) e con quello di adesso (audio/gioco.js
// e la musica che segue l'azione). Lo guida strumenti/prova-audio.mjs (Playwright + Vite): qui non c'è niente da cliccare.
//
// Come funziona: un OfflineAudioContext a 4 canali (effetti 0-1, musica 2-3) prende il posto dell'AudioContext; il
// rendering si ferma (suspend) a ogni fotogramma, qui si fa un fotogramma del gioco (passi della simulazione a 60 Hz,
// eventi, lampi, camera) e si riparte. I fotogrammi durano 13-21 ms a caso (sempre gli stessi nelle due prove: un
// telefono che non tiene il passo), così si sente anche se gli spari vanno a tempo. Math.random ha un seme: due
// giri uguali danno lo stesso suono. L'elemento <audio> dei brani e i setTimeout sono finti, a tempo con l'audio.
//
// Gli ingressi per i suoni nuovi (15/12), tutti senza Math.random (stesso seme → stesso risultato) e spegnibili uno a
// uno con `senza` (strumenti/prova-audio.mjs --senza=mezzi,cabina,incursione,lontani | tutti):
//   · mezzi: partita.mezzi, quattro veicoli a terra (jeep e camion, due fermi e due in moto a 9 e 13 m/s) di fianco alla rotta;
//   · cabina: la vista cabina anche fra 14 e 24 s (prima solo in picchiata, 63,5-69 s);
//   · incursione: l'evento 'incursione' a 1,0 s e a 42 s;
//   · lontani: due onde di aerei oltre il raggio dei motori vicini di audio/gioco.js (altriAerei: 1400 m i caccia, 2600 i
//     bombardieri), 9-29 s e 41-60 s, in partita.stormo. I giapponesi stanno a più di 2500 m in orizzontale, così non
//     cambiano l'intensità della musica (intensita() guarda i nemici sotto 2500 m).
// Il codice di prima (suoni.js, colonna.js) non vede la partita: riceve solo i nomi degli eventi e ignora quelli che non conosce.
import { creaAudioGioco, COMPRESSORE, LIMITATORE, dinamica } from '../../src/audio/gioco.js';
// le piste di Midway: se sim/mondo.js le esporta si usano quelle, se no la copia qui sotto (serve solo a misurare)
import * as mondo from '../../src/sim/mondo.js';

const SR = 48000, Q = 128, HZ = 60, DURATA = 74;
export const TRATTI = [['pattuglia', 0, 10], ['duello', 10, 28], ['flak', 28, 42], ['flotta', 42, 58], ['picchiata', 58, 74]];

// un generatore di numeri a caso con seme (mulberry32)
function conSeme(a) {
  return () => { a |= 0; a = (a + 0x6D2B79F5) | 0; let t = Math.imul(a ^ (a >>> 15), 1 | a); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
}
const veroTimeout = window.setTimeout.bind(window);
const pausa = ms => new Promise(ok => veroTimeout(ok, ms));

// ---- il finto ambiente: contesto, <audio>, timer ----
function installa(ctx) {
  const attese = [], timer = [], registro = [];
  let nTimer = 0;
  const vecchi = { AC: window.AudioContext, wAC: window.webkitAudioContext, Audio: window.Audio, st: window.setTimeout, ct: window.clearTimeout, si: window.setInterval, ci: window.clearInterval, random: Math.random };
  window.AudioContext = function () { return ctx; };
  window.webkitAudioContext = window.AudioContext;
  window.setTimeout = (f, ms = 0) => { const id = ++nTimer; timer.push({ id, t: ctx.currentTime + ms / 1000, f }); return id; };
  window.clearTimeout = id => { const i = timer.findIndex(x => x.id === id); if (i >= 0) timer.splice(i, 1); };
  window.setInterval = (f, ms = 0) => { const id = ++nTimer; const giro = () => { f(); timer.push({ id, t: ctx.currentTime + ms / 1000, f: giro }); }; timer.push({ id, t: ctx.currentTime + ms / 1000, f: giro }); return id; };
  window.clearInterval = window.clearTimeout;
  ctx.createMediaElementSource = el => { const g = ctx.createGain(); el._nodo = g; return g; };
  // le sorgenti create: a fine prova quelle in loop sono gli anelli (motori, vento, mezzi, aerei lontani…)
  const sorgenti = [], creaSorgente = ctx.createBufferSource.bind(ctx);
  ctx.createBufferSource = () => { const s = creaSorgente(); sorgenti.push(s); return s; };
  const brani = new Map();
  const decodificaBrano = url => {
    if (!brani.has(url)) brani.set(url, fetch(url).then(r => r.arrayBuffer()).then(b => ctx.decodeAudioData(b)));
    return brani.get(url);
  };
  class FintoAudio extends EventTarget {
    constructor() { super(); this.preload = ''; this._src = ''; this.paused = true; this._nodo = null; this._sorg = null; this._t0 = 0; this._pos = 0; }
    get src() { return this._src; }
    set src(v) { this._ferma(); this.paused = true; const [u, fr] = v.split('#t='); this._src = u; this._pos = fr ? Number(fr) : 0; }
    play() { if (!this.paused) return Promise.resolve(); this.paused = false; const p = this._avvia(); attese.push(p); return p; }
    pause() { if (this.paused) return; this._pos += ctx.currentTime - this._t0; this._ferma(); this.paused = true; }
    async _avvia() {
      const b = await decodificaBrano(this._src);
      if (this.paused || !this._nodo) return;
      const s = ctx.createBufferSource(); s.buffer = b; s.connect(this._nodo); s.start(ctx.currentTime, this._pos);
      this._sorg = s; this._t0 = ctx.currentTime;
      registro.push({ t: +ctx.currentTime.toFixed(2), brano: decodeURIComponent(this._src.split('/').pop()) });
      const mio = s;
      timer.push({ id: ++nTimer, t: ctx.currentTime + b.duration - this._pos, f: () => { if (this._sorg === mio) { this._ferma(); this.paused = true; this.dispatchEvent(new Event('ended')); } } });
      this.dispatchEvent(new Event('playing'));
    }
    _ferma() { if (this._sorg) { try { this._sorg.stop(); } catch { /* ferma */ } this._sorg.disconnect(); this._sorg = null; } }
  }
  window.Audio = FintoAudio;
  return {
    attese, registro,
    anelli: () => sorgenti.filter(s => s.loop).length,
    // i timer scaduti (anche quelli aggiunti da un timer)
    scadenze() {
      for (let giri = 0; giri < 50; giri++) {
        const i = timer.findIndex(x => x.t <= ctx.currentTime + 1e-6);
        if (i < 0) return;
        const [x] = timer.splice(i, 1); x.f();
      }
    },
    togli() {
      window.AudioContext = vecchi.AC; window.webkitAudioContext = vecchi.wAC; window.Audio = vecchi.Audio;
      window.setTimeout = vecchi.st; window.clearTimeout = vecchi.ct; window.setInterval = vecchi.si; window.clearInterval = vecchi.ci;
      Math.random = vecchi.random;
    },
  };
}

// ---- il volo finto ----
const norm = v => { const l = Math.hypot(...v) || 1; return v.map(x => x / l); };
const misto = (a, b, k) => norm(a.map((x, i) => x + (b[i] - x) * Math.max(0, Math.min(1, k))));
const USA = 1, GIAPPONE = 0;

const INGRESSI_NUOVI = ['mezzi', 'cabina', 'incursione', 'lontani'];

function creaVolo(senza = new Set()) {
  const p = {
    passo: 0, pos: [0, 400, 0], dir: [0, 0, -1], vel: 82, aereo: 'p51',
    zeri: [], stormo: [], navi: [], colpiNemici: [], eventi: [], lampi: [], terreno: null,
    mezzi: [],   // come nella simulazione c'è sempre (vuota se i mezzi sono spenti)
  };
  const w = { p, visuale: 'dietro', acceso: true, azioni: [], continui: [], segnati: {} };
  const t = () => p.passo / HZ;
  const ev = (...e) => p.eventi.push(...e);
  const lampo = l => p.lampi.push(l);
  const rel = (dx, dy, dz) => [p.pos[0] + dx, p.pos[1] + dy, p.pos[2] + dz];
  const aereo = (pos, dir, vel, extra = {}) => ({ x: pos[0], y: pos[1], z: pos[2], fx: dir[0], fy: dir[1], fz: dir[2], vel, vivo: 1, ...extra });
  const colpo = (a, tipo) => { p.colpiNemici.push({ x: a.x, y: a.y, z: a.z, tipo }); if (p.colpiNemici.length > 300) p.colpiNemici.shift(); };
  const a = (tt, f) => w.azioni.push({ t: tt, f });
  // f a ogni `ogni` passi fra t0 e t1
  const ripeti = (t0, t1, ogni, f) => { let k = 0; w.continui.push({ t0, t1, f: () => { if (k++ % ogni === 0) f(Math.floor(k / ogni)); } }); };
  const raffica = (t0, t1, centri = 0) => ripeti(t0, t1, 5, n => { ev('sparo'); if (centri && n % centri === 0) ev('centro'); });

  // il giocatore: velocità e direzione nel tempo
  w.pilota = tt => {
    if (tt < 10) { p.vel = 82; p.dir = [0, 0, -1]; }
    else if (tt < 28) { p.vel = 128; p.dir = [0, 0, -1]; }
    else if (tt < 58) { p.vel = 82; p.dir = [0, 0, -1]; }
    else if (tt < 70) {
      const giu = norm([0, -0.8, -0.6]);
      p.dir = tt < 66 ? misto([0, 0, -1], giu, (tt - 58) / 2) : misto(giu, [0, 0, -1], (tt - 66) / 1.5);
      p.vel = tt < 66 ? Math.min(160, 82 + (tt - 58) * 20) : Math.max(128, 160 - (tt - 66) * 20);
    } else { p.vel = Math.max(0, p.vel - 2); }
    // la cabina: in picchiata (63,5-69 s) e, per i suoni dell'abitacolo, anche fra 14 e 24 s (nel duello)
    w.visuale = (tt >= 63.5 && tt < 69) || (!senza.has('cabina') && tt >= 14 && tt < 24) ? 'cabina' : 'dietro';
    w.acceso = tt < 70;
  };

  // 0-10 pattuglia: tre B-17 amici incrociano 35 m sopra a 7 s
  a(0, () => { for (const [dx, dy] of [[0, 35], [-30, 30], [30, 30]]) p.stormo.push(aereo(rel(dx, dy, -1120), [0, 0, 1], 78, { squadra: USA, ruolo: 1, id: `b${dx}` })); });
  // 10-28 duello: lo Zero A frontale (passa a 17 m a 15 s), poi torna da dietro e spara (colpiti); lo Zero B davanti,
  // inseguito e abbattuto a 22,6 s; a destra un duello fra un caccia americano e uno giapponese
  let A = null, B = null;
  a(10, () => { A = aereo(rel(12, 12, -1090), [0, 0, 1], 90, { id: 'zA' }); p.zeri.push(A); });
  ripeti(12.3, 14.0, 6, () => { colpo(A, 0); ev('sparoNemico'); });
  raffica(13.0, 14.2);
  a(16.5, () => { A.fx = 0; A.fz = -1; A.vel = 160; });
  a(16, () => { B = aereo(rel(-20, -5, -420), [0, 0, -1], 100, { id: 'zB' }); p.zeri.push(B); });
  raffica(17.0, 18.2);
  ripeti(18.6, 19.5, 6, () => { colpo(A, 0); ev('sparoNemico'); });
  for (const tt of [19.0, 19.2, 19.45]) a(tt, () => ev('colpito'));
  raffica(20.0, 21.0, 3);
  a(20.5, () => { A.fx = 1; A.fz = 0; A.vel = 90; });
  raffica(21.8, 22.6, 3);
  a(22.6, () => { ev('abbattuto'); lampo({ tipo: 'zeroColpito', x: B.x, y: B.y, z: B.z }); B.vivo = 0; B.fy = -0.6; B.fz = -0.8; B.vel = 110; B.cade = 1; });
  a(26.0, () => { lampo({ tipo: 'esplosione', x: B.x, y: 1, z: B.z, aereo: 1, fx: 0, fz: -1 }); ev('impatto'); B.y = -50; B.cade = 0; });
  const U = aereo([0, 0, 0], [0, 0, -1], 90, { squadra: USA, ruolo: 0, id: 'u1' }), G = aereo([0, 0, 0], [0, 0, -1], 90, { squadra: GIAPPONE, ruolo: 0, id: 'g1' });
  a(23.5, () => { p.stormo.push(U, G); });
  w.continui.push({ t0: 23.5, t1: 28.5, f: () => {
    const tt = t(), c = rel(350, 20, -80);
    for (const [x, fase] of [[U, 0], [G, Math.PI * 0.7]]) {
      const th = tt * 1.1 + fase, v = [-Math.sin(th) * 90 + p.dir[0] * p.vel, 0, Math.cos(th) * 90 + p.dir[2] * p.vel];
      x.x = c[0] + 80 * Math.cos(th); x.y = c[1]; x.z = c[2] + 80 * Math.sin(th);
      const l = Math.hypot(...v); x.fx = v[0] / l; x.fy = 0; x.fz = v[2] / l; x.vel = l; x.fisso = 1;
    }
  } });
  ripeti(24.2, 27.8, 7, n => { const x = n % 2 ? U : G; lampo({ tipo: 'raffica', x: x.x, y: x.y, z: x.z, fx: x.fx, fy: 0, fz: x.fz, sq: x.squadra }); });
  a(28.5, () => { U.vivo = 0; G.vivo = 0; A.vivo = 0; });
  // 28-42 contraerea: i colpi del cannone da laggiù, le granate sempre più vicine, poi la contraerea leggera delle navi
  ripeti(28, 40, 30, () => ev('cannone'));
  for (const [tt, dx, dy, dz] of [[28.5, 300, 200, -1200], [29.3, -500, 100, -900], [30.1, 200, -50, -600], [31.0, -150, 80, -400],
    [31.8, 120, 30, -250], [32.5, -60, 20, -120], [33.1, 40, -15, -60], [33.8, 80, 40, -200], [34.6, -30, 10, -40], [35.5, 600, 300, -1500],
    [36.4, -90, -30, -140], [37.6, 250, 60, -700], [39.0, -40, 25, -90], [40.2, 400, 150, -1000]]) {
    a(tt, () => { lampo({ tipo: 'flak', x: p.pos[0] + dx, y: p.pos[1] + dy, z: p.pos[2] + dz }); if (Math.hypot(dx, dy, dz) < 160) ev('flakVicino'); });
  }
  let cannoni = [];
  a(34, () => { cannoni = [aereo(rel(-60, -390, -700), [0, 1, 0], 0), aereo(rel(60, -390, -720), [0, 1, 0], 0)]; });
  ripeti(34.5, 41, 8, n => { colpo(cannoni[n % 2], 1); ev('contraerea'); });
  // 42-58 la flotta: bombe dei B-17 su una nave e in mare, la nave colpita dal giocatore salta e affonda (sirena), una
  // seconda formazione di B-17 passa sopra mentre gli Zero le sparano
  let nave = null;
  a(42, () => { nave = { x: p.pos[0] + 200, z: p.pos[2] - 600, vivo: 1, affondataAl: -1, tipo: 1 }; p.navi.push(nave); });
  a(43.0, () => lampo({ tipo: 'bombaNave', x: p.pos[0] - 350, y: 10, z: p.pos[2] - 900 }));
  a(43.6, () => lampo({ tipo: 'bombaMare', x: p.pos[0] - 300, y: 0, z: p.pos[2] - 850 }));
  a(44.1, () => lampo({ tipo: 'bombaMare', x: p.pos[0] - 420, y: 0, z: p.pos[2] - 800 }));
  raffica(44.5, 45.8, 4);
  a(46.0, () => {
    nave.vivo = 0; nave.affondataAl = p.passo; ev('distrutto', 'affondata');
    for (let k = -1; k <= 1; k++) lampo({ tipo: 'esplosione', x: nave.x, y: 8, z: nave.z + 40 * k });
  });
  const B17 = [];
  a(44, () => { for (const [dx, dy] of [[0, 35], [-30, 30], [30, 30]]) { const b = aereo(rel(dx, dy, -1120), [0, 0, 1], 78, { squadra: USA, ruolo: 1, id: `c${dx}` }); B17.push(b); p.stormo.push(b); } });
  ripeti(49.5, 51.5, 6, n => { const b = B17[n % 3]; lampo({ tipo: 'raffica', x: b.x + 60, y: b.y + 20, z: b.z - 90, fx: -0.5, fy: -0.2, fz: 0.85, sq: GIAPPONE }); });
  ripeti(50, 51.4, 18, n => { const b = B17[n % 3]; lampo({ tipo: 'colpoAereo', x: b.x, y: b.y, z: b.z }); });
  // 58-74 picchiata (dalla cabina da 63,5 a 69), si riprende, uno Zero da dietro, colpiti e abbattuti a 70 s
  let C = null;
  a(67.5, () => { C = aereo(rel(10, 5, 130), p.dir, p.vel + 5, { id: 'zC' }); p.zeri.push(C); });
  ripeti(68.3, 69.4, 6, () => { colpo(C, 0); ev('sparoNemico'); });
  for (const tt of [68.6, 68.9, 69.2]) a(tt, () => ev('colpito'));
  a(70, () => { lampo({ tipo: 'esplosione', x: p.pos[0], y: p.pos[1], z: p.pos[2] }); ev('abbattutoIo'); });

  // ---- gli ingressi per i suoni nuovi (vedi in cima; spenti con `senza`). Il giocatore vola a 400 m lungo -z, a x = 0 ----
  // (a) mezzi a terra, come li fa la simulazione (sim/nemici.js: tipo 0 camion, 1 jeep; y = suolo + 1,2; fx, fz, vel in m/s;
  // fermo = parcheggiato, vel 0), tutti di fianco alla rotta (x = distanza laterale): due in moto nello stesso verso del
  // giocatore, la jeep a 13 m/s (entro 450 m in orizzontale da 0 a 11,5 s) e il camion a 9 m/s più avanti (da 8 a 15,5 s,
  // quindi per un po' sono due insieme), e due fermi: una jeep a 250 m e un camion a 100 m dalla rotta, che a 15 s è il
  // veicolo più vicino di tutti anche se non si muove
  if (!senza.has('mezzi')) {
    const SUOLO = 4.2;
    const mezzo = (tipo, squadra, x, z, vel) => ({ tipo, squadra, fermo: vel === 0, x, y: SUOLO, z, ox: x, oy: SUOLO, oz: z, fx: 0, fz: -1, vel, salute: tipo ? 25 : 50, vivo: 1 });
    p.mezzi.push(mezzo(1, USA, 120, -430, 13), mezzo(0, GIAPPONE, -200, -987, 9), mezzo(1, GIAPPONE, 250, -500, 0), mezzo(0, USA, -100, -1500, 0));
  }
  // (c) l'incursione su Midway: l'evento della simulazione (battaglia.js), la prima volta subito e la seconda a inizio flotta
  if (!senza.has('incursione')) { a(1.0, () => ev('incursione')); a(42, () => ev('incursione')); }
  // (d) aerei lontani, in partita.stormo, in due onde (9-29 s: tratto duello; 41-60 s: tratto flotta; a fine onda muoiono,
  // come nella simulazione restano nella lista con vivo = 0). Distanze di progetto dalla camera: sempre oltre 1400 m i
  // caccia e 2600 i bombardieri (le soglie di altriAerei in audio/gioco.js), e i giapponesi oltre 2500 m in orizzontale.
  // [id, di lato, su, avanti/indietro rispetto al giocatore, direzione, velocità, squadra e ruolo]
  if (!senza.has('lontani')) {
    const onda = (t0, t1, lista) => {
      const fatti = [];
      a(t0, () => { for (const [id, dx, dy, dz, dir, vel, extra] of lista) { const x = aereo(rel(dx, dy, dz), dir, vel, { id: `lont-${id}`, ...extra }); fatti.push(x); p.stormo.push(x); } });
      a(t1, () => { for (const x of fatti) x.vivo = 0; });
    };
    onda(9, 29, [
      ['a', 1900, 500, -150, [0, 0, -1], 95, { squadra: USA, ruolo: 0 }],          // caccia americano in parallelo, a 1,9 km
      ['b', -2900, 1000, -300, [0, 0, 1], 105, { squadra: GIAPPONE, ruolo: 0 }],   // caccia giapponese che incrocia a 2,9 km, in senso contrario
      ['c', -3200, 800, 200, [0, 0, -1], 78, { squadra: USA, ruolo: 1 }],          // quadrimotore americano, a 3,2 km, più lento (resta indietro)
    ]);
    onda(41, 60, [
      ['d', -1800, 600, -500, [0, 0, 1], 95, { squadra: USA, ruolo: 0 }],                       // caccia americano in senso contrario, a 1,8 km
      ['e', 3400, 1500, -400, [0, 0, 1], 90, { squadra: GIAPPONE, ruolo: 1, incursione: 1 }],   // due bombardieri giapponesi dell'incursione
      ['f', 3600, 1600, -150, [0, 0, 1], 90, { squadra: GIAPPONE, ruolo: 1, incursione: 1 }],   // verso Midway, a 3,4-3,6 km
    ]);
  }
  w.azioni.sort((x, y) => x.t - y.t);

  // un passo della simulazione (60 Hz)
  w.passo = () => {
    const tt = t();
    w.pilota(tt);
    for (let i = 0; i < 3; i++) p.pos[i] += p.dir[i] * p.vel / HZ;
    p.pos[1] = Math.max(250, p.pos[1]);
    for (const x of [...p.zeri, ...p.stormo]) if ((x.vivo || x.cade) && !x.fisso) { x.x += x.fx * x.vel / HZ; x.y += x.fy * x.vel / HZ; x.z += x.fz * x.vel / HZ; }
    for (const m of p.mezzi) { m.ox = m.x; m.oy = m.y; m.oz = m.z; if (m.vivo && !m.fermo) { m.x += m.fx * m.vel / HZ; m.z += m.fz * m.vel / HZ; } }
    while (w.azioni.length && w.azioni[0].t <= tt + 1e-9) w.azioni.shift().f();
    for (const c of w.continui) if (tt >= c.t0 && tt < c.t1) c.f();
    p.passo++;
  };
  // la camera: dietro (15 m dietro, 3 su) o in cabina
  const e = new Float32Array(16);
  w.vista = { camera: { matrixWorld: { elements: e } } };
  w.camera = () => {
    const d = p.dir, r = norm([-d[2], 0, d[0]]), u = norm([r[1] * d[2] - r[2] * d[1], r[2] * d[0] - r[0] * d[2], r[0] * d[1] - r[1] * d[0]]);
    const c = w.visuale === 'cabina' ? [p.pos[0], p.pos[1] + 1, p.pos[2]] : [p.pos[0] - d[0] * 15 + u[0] * 3, p.pos[1] - d[1] * 15 + u[1] * 3, p.pos[2] - d[2] * 15 + u[2] * 3];
    e.set([r[0], r[1], r[2], 0, u[0], u[1], u[2], 0, -d[0], -d[1], -d[2], 0, c[0], c[1], c[2], 1]);
  };
  return w;
}

// il gioco di prima (main.js al commit di prima): ogni evento un suono del synth, i lampi muti
function primaEventi(suoni, e, spari, ora) {
  if (e === 'sparo') { suoni.sparo(); spari.push(ora); }   // il synth suona subito: al fotogramma
  else if (e === 'centro') suoni.centro();
  else if (e === 'schianto') suoni.schianto();
  else if (e === 'sparoNemico') suoni.sparoNemico();
  else if (e === 'contraerea') suoni.contraerea();
  else if (e === 'cannone') suoni.cannone();
  else if (e === 'flakVicino') suoni.flak();
  else if (e === 'colpito') suoni.colpito();
  else if (e === 'abbattuto' || e === 'distrutto') suoni.esplosione();
  else if (e === 'impatto') suoni.esplosione(0.5);
  else if (e === 'bomba') suoni.esplosione(0.22);
  else if (e === 'abbattutoIo') suoni.schianto();
}

// ---- quanto il volo finto esercita gli ingressi nuovi (solo letture: non tocca il volo né l'audio) ----
// le soglie di altriAerei in audio/gioco.js: oltre, il motore di un caccia / bombardiere non è più fra i vicini
const LONTANO = { caccia: 1400, bombardiere: 2600 };
const SOGLIA_MEZZO = 450;   // m: la jeep che si sente è la più vicina in moto entro questa distanza
// le piste di Midway (sim/mondo.js, PISTE_MIDWAY: se non è esportata questa è la copia dei suoi numeri, [DA VERIFICARE] come loro)
const PISTE = mondo.PISTE_MIDWAY || [
  { ax: -800, az: 110, bx: 650, bz: -470 }, { ax: -560, az: 235, bx: 780, bz: 380 }, { ax: 690, az: -470, bx: 730, bz: 460 },
];
function distSegmento(px, pz, ax, az, bx, bz) {
  const dx = bx - ax, dz = bz - az, u = Math.max(0, Math.min(1, ((px - ax) * dx + (pz - az) * dz) / (dx * dx + dz * dz)));
  return Math.hypot(px - (ax + dx * u), pz - (az + dz * u));
}
function creaMisura() {
  const vuoto = () => ({
    secondi: 0, cabina: 0, mezzoMoto450: 0, mezzoMoto3D450: 0, fermoPiuVicino: 0, mezzoMotoMinOrizz: Infinity, mezzoMotoMin3D: Infinity,
    lontaniMin: Infinity, lontaniMax: 0, lontaniSottoSoglia: 0, lontaniDistMin: Infinity, giapponesiLontaniMinOrizz: Infinity,
  });
  const per = Object.fromEntries(TRATTI.map(([n]) => [n, vuoto()])), incursioni = [];
  const fin = x => (Number.isFinite(x) ? +x.toFixed(1) : null);
  const manca = (lista, campi, nome) => { for (const o of lista) for (const c of campi) if (!Number.isFinite(o[c])) throw new Error(`${nome}: campo «${c}» mancante o non numerico`); };
  return {
    fotogramma(ora, dt, p, w, e) {
      // i campi che l'audio leggerà devono esserci (tutti numeri, più vivo, fermo e squadra)
      manca(p.mezzi, ['tipo', 'x', 'y', 'z', 'fx', 'fz', 'vel'], 'partita.mezzi');
      manca(p.stormo, ['x', 'y', 'z', 'fx', 'fy', 'fz', 'vel', 'squadra', 'ruolo'], 'partita.stormo');
      for (const m of p.mezzi) if (m.vivo === undefined || m.fermo === undefined || m.squadra === undefined) throw new Error('partita.mezzi: vivo, fermo e squadra servono');
      const cx = e[12], cy = e[13], cz = e[14];
      if (p.eventi.includes('incursione')) {
        let h = Infinity;
        for (const s of PISTE) h = Math.min(h, distSegmento(p.pos[0], p.pos[2], s.ax, s.az, s.bx, s.bz));
        incursioni.push({ t: +ora.toFixed(2), distPistaOrizzM: Math.round(h), distPista3DM: Math.round(Math.hypot(h, cy)) });
      }
      const tr = TRATTI.find(([, da, a]) => ora >= da && ora < a);
      if (!tr) return;
      const T = per[tr[0]];
      T.secondi += dt;
      if (w.visuale === 'cabina') T.cabina += dt;
      // i mezzi: il più vicino in moto (in orizzontale dal giocatore; in 3D dalla camera) e se il più vicino di tutti sta fermo
      let motoO = Infinity, moto3 = Infinity, vicinoO = Infinity, vicinoFermo = false;
      for (const m of p.mezzi) {
        if (!m.vivo) continue;
        const h = Math.hypot(m.x - p.pos[0], m.z - p.pos[2]);
        if (h < vicinoO) { vicinoO = h; vicinoFermo = !!m.fermo; }
        if (!m.fermo) { motoO = Math.min(motoO, h); moto3 = Math.min(moto3, Math.hypot(m.x - cx, m.y - cy, m.z - cz)); }
      }
      if (motoO <= SOGLIA_MEZZO) T.mezzoMoto450 += dt;
      if (moto3 <= SOGLIA_MEZZO) T.mezzoMoto3D450 += dt;
      if (motoO <= SOGLIA_MEZZO && vicinoFermo) T.fermoPiuVicino += dt;
      T.mezzoMotoMinOrizz = Math.min(T.mezzoMotoMinOrizz, motoO); T.mezzoMotoMin3D = Math.min(T.mezzoMotoMin3D, moto3);
      // gli aerei lontani aggiunti (id «lont-…»): quanti sono oltre la soglia, il più vicino, e i giapponesi in orizzontale
      let n = 0, dMin = Infinity;
      for (const x of p.stormo) {
        if (!x.vivo || !String(x.id).startsWith('lont-')) continue;
        const d = Math.hypot(x.x - cx, x.y - cy, x.z - cz);
        if (d > (x.ruolo === 1 ? LONTANO.bombardiere : LONTANO.caccia)) n++; else T.lontaniSottoSoglia += dt;
        dMin = Math.min(dMin, d);
        if (x.squadra === GIAPPONE) T.giapponesiLontaniMinOrizz = Math.min(T.giapponesiLontaniMinOrizz, Math.hypot(x.x - p.pos[0], x.z - p.pos[2]));
      }
      T.lontaniMin = Math.min(T.lontaniMin, n); T.lontaniMax = Math.max(T.lontaniMax, n); T.lontaniDistMin = Math.min(T.lontaniDistMin, dMin);
    },
    risultato: () => ({ tratti: Object.fromEntries(Object.entries(per).map(([n, T]) => [n, Object.fromEntries(Object.entries(T).map(([k, v]) => [k, fin(v)]))])), incursioni }),
  };
}

// ---- un giro intero ----
// senza: gli ingressi nuovi da spegnere (INGRESSI_NUOVI, o 'tutti'): il volo torna quello di prima
async function rendi(modo, { seme = 7, durata = DURATA, senza = [] } = {}) {
  const n = Math.ceil(durata * SR / Q) * Q;
  const ctx = new OfflineAudioContext(4, n, SR);
  const amb = installa(ctx);
  try {
    Math.random = conSeme(seme);
    // (la copia di prima esiste solo con --solo=prima o senza --solo: l'import con nome in una variabile non la cerca finché non serve)
    const copiaPrima = './_prima/suoni.js';
    const { creaSuoni } = modo === 'prima' ? await import(/* @vite-ignore */ copiaPrima) : await import('../../src/suoni.js');
    const suoni = creaSuoni();
    suoni.avvia();
    // effetti e musica su canali separati (la somma è quello che esce dalle casse: il generale vale 1)
    const pr = suoni.prese();
    pr.generale.disconnect(); pr.effetti.disconnect(); pr.musica.disconnect();
    const unisci = ctx.createChannelMerger(4);
    for (const [nodo, k] of [[pr.effetti, 0], [pr.musica, 2]]) {
      const div = ctx.createChannelSplitter(2); nodo.connect(div); div.connect(unisci, 0, k); div.connect(unisci, 1, k + 1);
    }
    unisci.connect(ctx.destination);
    suoni.effetti(1); suoni.generale(1);
    let audio = null;
    if (modo === 'dopo') {
      audio = creaAudioGioco(suoni);
      audio.carica();
      while (audio.stato().stato === 'carica') await pausa(30);
      if (!audio.pronto()) throw new Error(`suoni del volo non pronti: ${audio.stato().stato}`);
    }
    suoni.musica(0.5, 1, 'volo');
    await Promise.all(amb.attese.splice(0));

    const spenti = new Set(senza.includes('tutti') ? INGRESSI_NUOVI : senza);
    const w = creaVolo(spenti), p = w.p;
    const misura = creaMisura(), extra = {};
    const passiEventi = [];
    const durataFot = conSeme(99);   // la durata dei fotogrammi: uguale nelle due prove
    const voci = {}, intensita = [], costo = [];
    const spari = audio ? audio.traccia(true) : [];
    let accumulo = 0, prima = 0, ultimaNota = -1;
    function fotogramma() {
      const ora = ctx.currentTime, dt = ora - prima; prima = ora;
      accumulo += dt * HZ;
      while (accumulo >= 1) { w.passo(); accumulo -= 1; while (passiEventi.length < p.eventi.length) passiEventi.push(p.passo); }
      w.camera();
      const spinta = (p.vel - 24) / (160 - 24);
      const c0 = performance.now();
      if (audio) {
        // il decollo dell'incursione legge le piste da partita.terreno: nel banco il terreno è nullo (inMare lo vuole così),
        // quindi solo per questa chiamata e solo con l'evento 'incursione' gli si dà un terreno con le sole piste
        const conPiste = p.eventi.includes('incursione');
        if (conPiste) p.terreno = { piste: PISTE };
        try { audio.eventi(p, passiEventi); } finally { if (conPiste) p.terreno = null; }
        audio.lampi(p);
        suoni.motore(spinta, false);
        audio.aggiorna(p, w.vista, w.visuale, w.acceso, spinta, dt || 1 / 60);
      } else {
        for (const e of p.eventi) primaEventi(suoni, e, spari, ora);
        suoni.motore(spinta, w.acceso);
      }
      costo.push(performance.now() - c0);
      misura.fotogramma(ora, dt, p, w, w.vista.camera.matrixWorld.elements);   // prima di svuotare gli eventi
      p.eventi.length = 0; passiEventi.length = 0; p.lampi.length = 0;
      if (audio) {
        const s = audio.stato();
        for (const [k, v] of Object.entries(s.voci)) voci[k] = Math.max(voci[k] || 0, v);
        // ogni altro numero che stato() mostra (anelli, contatori nuovi): il massimo della prova, con nome puntato se annidato
        const numeri = (k, v) => {
          if (typeof v === 'number' || typeof v === 'boolean') extra[k] = Math.max(extra[k] ?? -Infinity, Number(v));
          else if (Array.isArray(v)) extra[k] = Math.max(extra[k] ?? -Infinity, v.length);
          else if (v && typeof v === 'object') for (const [k2, v2] of Object.entries(v)) numeri(`${k}.${k2}`, v2);
        };
        for (const [k, v] of Object.entries(s)) if (!['stato', 'intensita', 'voci'].includes(k)) numeri(k, v);
        if (ora - ultimaNota >= 0.5) { ultimaNota = ora; intensita.push([+ora.toFixed(1), +s.intensita.toFixed(2)]); }
      }
      amb.scadenze();
    }
    // il fotogramma 0 subito, poi uno a ogni sospensione
    fotogramma();
    const lunghezza = () => window.__fotMs ? (window.__fotMs + Math.floor(durataFot() * 3) * 5) / 1000 : (5 + Math.floor(durataFot() * 3)) * Q / SR;   // FOT_MS=100: un telefono lento (10 fotogrammi al secondo)
    let errore = null;
    const prossima = t => {
      if (t >= durata - 0.02) return;
      ctx.suspend(t).then(async () => {
        try { fotogramma(); await Promise.all(amb.attese.splice(0)); } catch (e) { errore = errore || e; }
        prossima(ctx.currentTime + lunghezza());
        ctx.resume();
      });
    };
    prossima(lunghezza());
    const t0 = performance.now();
    const buf = await ctx.startRendering();
    if (errore) throw errore;
    const tempo = (performance.now() - t0) / 1000;
    // i 4 canali intrecciati in float32, mandati a node a pezzi
    const can = [0, 1, 2, 3].map(i => buf.getChannelData(i));
    const tutto = new Float32Array(buf.length * 4);
    for (let i = 0; i < buf.length; i++) { tutto[i * 4] = can[0][i]; tutto[i * 4 + 1] = can[1][i]; tutto[i * 4 + 2] = can[2][i]; tutto[i * 4 + 3] = can[3][i]; }
    const byte = new Uint8Array(tutto.buffer), PEZZO = 3 << 20;
    for (let k = 0, i = 0; k < byte.length; k += PEZZO, i++) {
      const b64 = await new Promise(ok => { const r = new FileReader(); r.onload = () => ok(String(r.result).split(',')[1]); r.readAsDataURL(new Blob([byte.subarray(k, k + PEZZO)])); });
      await window.__salvaPezzo(modo, i, b64);
    }
    costo.sort((x, y) => x - y);
    const media = costo.reduce((s, x) => s + x, 0) / costo.length;
    return {
      modo, campioni: buf.length, frequenza: SR, tempoRendering: +tempo.toFixed(1),
      fotogrammi: costo.length, costoMs: { media: +media.toFixed(3), p99: +costo[Math.floor(costo.length * 0.99)].toFixed(3), max: +costo[costo.length - 1].toFixed(3) },
      vociMassime: voci, intensita, brani: amb.registro, spari: spari.map(x => +x.toFixed(5)),
      // nuovi (15/12): gli anelli (sorgenti in loop create), gli altri numeri di stato() e quanto il volo finto esercita gli ingressi
      anelli: amb.anelli(), extra,
      ingressi: { senza: [...spenti], mezzi: p.mezzi.map(m => ({ tipo: m.tipo, squadra: m.squadra, fermo: m.fermo, vel: m.vel })), ...misura.risultato() },
    };
  } finally { amb.togli(); }
}

// quanto alzano da soli compressore e limitatore (makeup automatico di Web Audio): una sinusoide da 1 kHz ben sotto la
// soglia, il rapporto fra uscita e ingresso. COMPENSA in audio/gioco.js è l'inverso
async function compensa() {
  const r = {};
  for (const [nome, par] of [['comp', COMPRESSORE], ['limitatore', LIMITATORE]]) {
    for (const db of [-40, -34]) {
      const c = new OfflineAudioContext(1, SR, SR);
      const o = c.createOscillator(); o.frequency.value = 1000;
      const g = c.createGain(); g.gain.value = Math.pow(10, db / 20);
      const d = dinamica(c, par); o.connect(g); g.connect(d); d.connect(c.destination); o.start();
      const b = (await c.startRendering()).getChannelData(0);
      let s = 0; for (let i = SR / 2; i < SR; i++) s += b[i] * b[i];
      const rms = Math.sqrt(s / (SR / 2)), att = Math.pow(10, db / 20) / Math.SQRT2;
      r[`${nome}@${db}`] = +(rms / att).toFixed(4);
    }
  }
  return r;
}

window.__provaAudio = { rendi, compensa, TRATTI };
