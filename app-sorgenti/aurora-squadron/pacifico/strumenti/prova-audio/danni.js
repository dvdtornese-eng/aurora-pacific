// Prova d'ascolto dei danni al proprio aereo (16/12, regole 40): 26 secondi col VERO volo della simulazione (sim/volo.js),
// suonati «fuori linea» con audio/gioco.js, senza musica né nemici. Lo guida strumenti/prova-audio.mjs:
//   node strumenti/prova-audio.mjs --pagina=danni --solo=dopo --uscita=DIR [--wav]
// Il pilota automatico (comandi interi, come strumenti/prova-atterraggio.mjs): avvicinamento a 3,5° sulla pista 0 di
// Eastern Island senza freno, tocco, corsa SENZA comandi (rallenta da sola), fermo al minimo, poi turbo, stick tirato da
// 38 m/s, stacco e salita a tutto gas. I tratti (TRATTI) li misura prova-audio.mjs: qui si stampano anche gli istanti veri
// degli eventi (tocco, ritocchi, fermo, stacco) in window.__eventi.
import { creaAudioGioco, COMPRESSORE, LIMITATORE, dinamica } from '../../src/audio/gioco.js';
import { nuovaPartita, passo, TASTO } from '../../src/sim/volo.js';
import { AEREI } from '../../src/sim/aerei-dati.js';

const SR = 48000, Q = 128, HZ = 60, DURATA = 26;
export const TRATTI = [['crociera', 0, 4], ['colpi-esterno', 4, 9], ['tosse-esterno', 9, 13], ['cabina-fori', 13, 19], ['tosse-cabina', 19, 26]];

function conSeme(a) {
  return () => { a |= 0; a = (a + 0x6D2B79F5) | 0; let t = Math.imul(a ^ (a >>> 15), 1 | a); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
}
const veroTimeout = window.setTimeout.bind(window);
const pausa = ms => new Promise(ok => veroTimeout(ok, ms));

// il volo vero: crociera livellata a 62 m/s; la salute scende e i colpi arrivano a copione (come li manda main.js: evento 'colpito',
// e audio.tosse() dalla grafica dei danni). Dal secondo 13 la vista è la cabina.
const COPIONE = [[4.5, 'colpito', 82], [4.8, 'colpito', 74], [5.2, 'colpito', 66], [5.5, 'colpito', 58], [6.5, 'colpito', 50], [7.0, 'colpito', 44],
  [9.5, 'tosse'], [11.5, 'tosse'], [14, 'colpito', 36], [14.3, 'colpito', 30], [15, 'colpito', 24], [15.2, 'colpito', 20], [20, 'tosse'], [22.5, 'tosse']];
function creaVolo() {
  const s = nuovaPartita(1, 'esplora', { aereo: 'p51' });
  s.pos = [0, 900, 0]; s.dir = [0, 0, -1]; s.q = [1, 0, 0, 0]; s.qv = s.q.slice(); s.rol = 0; s.vel = 62; s.invulnerabileFino = 1e9; s.salute = 100;
  const w = { s, eventi: [], b: 0, prossimo: 0, cabina: false, sale: 100, tosse: false };
  w.passo = () => {
    const t = s.passo / HZ;
    s.eventi.length = 0; w.tosse = false;
    passo(s, { sx: 0, sy: Math.round(100 * (0 - s.dir[1])), b: 0 });
    while (w.prossimo < COPIONE.length && COPIONE[w.prossimo][0] <= t) {
      const [, tipo, salute] = COPIONE[w.prossimo++];
      if (tipo === 'colpito') { s.salute = salute; s.eventi.push('colpito'); w.eventi.push([+t.toFixed(2), tipo, salute]); } else { w.tosse = true; w.eventi.push([+t.toFixed(2), tipo]); }
    }
    w.cabina = t >= 13;
  };
  w.vistaAudio = () => ({
    passo: s.passo, pos: s.pos, dir: s.dir, vel: s.vel, aereo: s.aereo, rulla: 0, hR: 9, suolo: 0, salute: s.salute,
    zeri: [], stormo: [], navi: [], mezzi: [], colpiNemici: [], lampi: [], terreno: s.terreno, eventi: s.eventi.filter(e => e === 'colpito'),
  });
  // la camera di dietro: 12 m dietro e 3 sopra, guarda avanti
  const el = new Float32Array(16);
  w.camera = () => {
    let fx = s.dir[0], fz = s.dir[2]; const l = Math.hypot(fx, fz) || 1; fx /= l; fz /= l;
    el.set([-fz, 0, fx, 0, 0, 1, 0, 0, -fx, 0, -fz, 0, s.pos[0] - fx * 12, s.pos[1] + 3, s.pos[2] - fz * 12, 1]);
    return { camera: { matrixWorld: { elements: el } } };
  };
  return w;
}

async function rendi(modo, { seme = 7, durata = DURATA } = {}) {
  const n = Math.ceil(durata * SR / Q) * Q;
  const ctx = new OfflineAudioContext(4, n, SR);
  const vecchi = { AC: window.AudioContext, wAC: window.webkitAudioContext, random: Math.random };
  window.AudioContext = function () { return ctx; }; window.webkitAudioContext = window.AudioContext;
  try {
    Math.random = conSeme(seme);
    const { creaSuoni } = await import('../../src/suoni.js');
    const suoni = creaSuoni();
    suoni.avvia();
    const pr = suoni.prese();
    pr.generale.disconnect(); pr.effetti.disconnect(); pr.musica.disconnect();
    const unisci = ctx.createChannelMerger(4);
    const div = ctx.createChannelSplitter(2); pr.effetti.connect(div); div.connect(unisci, 0, 0); div.connect(unisci, 1, 1);
    unisci.connect(ctx.destination);
    suoni.effetti(1); suoni.generale(1);
    const audio = creaAudioGioco(suoni);
    audio.carica();
    while (audio.stato().stato === 'carica') await pausa(30);
    if (!audio.pronto()) throw new Error(`suoni del volo non pronti: ${audio.stato().stato}`);
    const w = creaVolo();
    const passiEventi = [];
    const durataFot = conSeme(99);
    let accumulo = 0, prima = 0;
    function fotogramma() {
      const ora = ctx.currentTime, dt = ora - prima; prima = ora;
      accumulo += dt * HZ;
      const p = { eventi: [] };
      let vistaA = null;
      while (accumulo >= 1) { w.passo(); accumulo -= 1; const v = w.vistaAudio(); for (const e of v.eventi) { p.eventi.push(e); passiEventi.push(w.s.passo); } vistaA = v; }
      vistaA = vistaA || w.vistaAudio();
      vistaA.eventi = p.eventi;
      const spinta = Math.max(0, Math.min(1, (w.s.vel - 24) / (160 - 24)));
      audio.eventi(vistaA, passiEventi);
      suoni.motore(spinta, false);
      if (w.tosse) audio.tosse();
      audio.aggiorna(vistaA, w.camera(), w.cabina ? 'cabina' : 'dietro', true, spinta, dt || 1 / 60, w.b);
      passiEventi.length = 0;
    }
    fotogramma();
    const lunghezza = () => (5 + Math.floor(durataFot() * 3)) * Q / SR;
    let errore = null;
    const prossima = t => {
      if (t >= durata - 0.02) return;
      ctx.suspend(t).then(() => { try { fotogramma(); } catch (e) { errore = errore || e; } prossima(ctx.currentTime + lunghezza()); ctx.resume(); });
    };
    prossima(lunghezza());
    const t0 = performance.now();
    const buf = await ctx.startRendering();
    if (errore) throw errore;
    const can = [0, 1, 2, 3].map(i => buf.getChannelData(i));
    const tutto = new Float32Array(buf.length * 4);
    for (let i = 0; i < buf.length; i++) { tutto[i * 4] = can[0][i]; tutto[i * 4 + 1] = can[1][i]; tutto[i * 4 + 2] = can[2][i]; tutto[i * 4 + 3] = can[3][i]; }
    const byte = new Uint8Array(tutto.buffer), PEZZO = 3 << 20;
    for (let k = 0, i = 0; k < byte.length; k += PEZZO, i++) {
      const b64 = await new Promise(ok => { const r = new FileReader(); r.onload = () => ok(String(r.result).split(',')[1]); r.readAsDataURL(new Blob([byte.subarray(k, k + PEZZO)])); });
      await window.__salvaPezzo(modo, i, b64);
    }
    console.warn('[danni] eventi ' + JSON.stringify(w.eventi));
    return { modo, campioni: buf.length, frequenza: SR, tempoRendering: +((performance.now() - t0) / 1000).toFixed(1), fotogrammi: 0, costoMs: {}, vociMassime: {}, intensita: [], brani: [], spari: [], anelli: 0, extra: {}, ingressi: null, eventi: w.eventi };
  } finally { window.AudioContext = vecchi.AC; window.webkitAudioContext = vecchi.wAC; Math.random = vecchi.random; }
}

async function compensa() { return {}; }
window.__provaAudio = { rendi, compensa, TRATTI };
