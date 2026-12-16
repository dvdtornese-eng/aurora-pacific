// Prova d'ascolto delle armi per calibro (16/12): 36 secondi col VERO volo della simulazione (sim/volo.js),
// suonati «fuori linea» con audio/gioco.js, senza musica né nemici. Lo guida strumenti/prova-audio.mjs:
//   node strumenti/prova-audio.mjs --pagina=armi --solo=dopo --uscita=DIR [--wav]
// Il pilota automatico (comandi interi, come strumenti/prova-atterraggio.mjs): avvicinamento a 3,5° sulla pista 0 di
// Eastern Island senza freno, tocco, corsa SENZA comandi (rallenta da sola), fermo al minimo, poi turbo, stick tirato da
// 38 m/s, stacco e salita a tutto gas. I tratti (TRATTI) li misura prova-audio.mjs: qui si stampano anche gli istanti veri
// degli eventi (tocco, ritocchi, fermo, stacco) in window.__eventi.
import { creaAudioGioco, COMPRESSORE, LIMITATORE, dinamica } from '../../src/audio/gioco.js';
import { TASTO } from '../../src/sim/volo.js';

const SR = 48000, Q = 128, HZ = 60, DURATA = 60;
export const TRATTI = [['p51-50', 0, 6], ['p47-50x8', 6, 12], ['f4u-50x6', 12, 18], ['p38-50-20', 18, 24], ['a6m-77-20', 24, 30], ['jfight-77', 30, 36], ['zero-nemico-77-20', 36, 42], ['navi-25mm-giapponesi', 42, 48], ['navi-5pollici-usa', 48, 54], ['pausa', 54, 60]];

function conSeme(a) {
  return () => { a |= 0; a = (a + 0x6D2B79F5) | 0; let t = Math.imul(a ^ (a >>> 15), 1 | a); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
}
const veroTimeout = window.setTimeout.bind(window);
const pausa = ms => new Promise(ok => veroTimeout(ok, ms));

// i motori a confronto: per ogni aereo 9 s: 3 s al minimo sul ponte (fermo, vista da dietro), 3 s in crociera da fuori, 3 s in crociera dalla cabina.
// L'ultimo tratto: il Corsair al minimo e poi a tutto gas, dalla cabina. Nessuna simulazione: la partita finta ha solo ciò che l'audio legge.
const ORDINE = ['p51', 'p47', 'f4u', 'p38', 'a6m', 'jfight'];
// i colpi nemici (partita.colpiNemici, dal più vecchio al più nuovo) e i lampi come li fa la simulazione
function colpiDi(tipo, f) { return Array.from({ length: 8 }, (_, i) => ({ x: f(i)[0], y: f(i)[1], z: f(i)[2], tipo })); }
function creaVolo() {
  const s = { passo: 0, pos: [0, 900, 0], dir: [0, 0, -1], vel: 62, aereo: 'p51', rulla: 0, hR: 9, suolo: 0, salute: 100, eventi: [], terreno: null };
  const w = { s, eventi: [], b: 0, cabina: false, tosse: false, spinta: (62 - 24) / (160 - 24), stormo: [], colpi: [], lampi: [] };
  w.passo = () => {
    s.passo++;
    const t = s.passo / HZ, k = Math.floor(t / 6), r = t - k * 6;
    s.pos[1] = k >= 7 ? 120 : 900;   // sulle navi si vola basso
    s.eventi.length = 0; w.colpi = k === 6 ? colpiDi(0, i => [60 + i * 2, 905, -120 + i * 3]) : k === 7 ? colpiDi(1, i => [-300 + i * 4, 20 + i, -450]) : [];
    if (k < 6) {
      s.aereo = ORDINE[k];
      if (r >= 0.5 && r < 3.5 && s.passo % 5 === 0) s.eventi.push('sparo');
    } else if (k === 6) {         // uno Zero a 120 m che spara (7,7 mm e ogni quarto colpo un 20 mm)
      s.aereo = 'p51';
      if (r >= 0.5 && r < 3.5 && s.passo % 5 === 0) s.eventi.push('sparoNemico');
    } else if (k === 7) {         // una nave giapponese a 700 m: raffiche di 25 mm
      s.aereo = 'p51';
      if (r >= 0.5 && r < 3.5 && s.passo % 6 === 0) s.eventi.push('contraerea');
    } else if (k === 8) {         // la portaerei americana a 600 m: un 5 pollici ogni 0,6 s, con lo scoppio a tempo davanti
      s.aereo = 'p51';
      if (r >= 0.5 && r < 3.5 && s.passo % 36 === 0) w.lampi.push({ tipo: 'raffica', x: 150, y: 28, z: -500, fx: 0.1, fy: 0.25, fz: 0.96, sq: 1, bocca: 0 });
    }
  };
  w.vistaAudio = () => ({ passo: s.passo, pos: s.pos, dir: s.dir, vel: s.vel, aereo: s.aereo, rulla: s.rulla, hR: s.hR, suolo: 0, salute: 100,
    zeri: [], stormo: [], navi: [], mezzi: [], colpiNemici: w.colpi, lampi: w.lampi, terreno: null, eventi: s.eventi.slice() });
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
      vistaA.lampi = w.lampi.splice(0);
      vistaA.eventi = p.eventi;
      const spinta = w.spinta;
      audio.eventi(vistaA, passiEventi); audio.lampi(vistaA);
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
    console.warn('[armi] eventi ' + JSON.stringify(w.eventi));
    return { modo, campioni: buf.length, frequenza: SR, tempoRendering: +((performance.now() - t0) / 1000).toFixed(1), fotogrammi: 0, costoMs: {}, vociMassime: {}, intensita: [], brani: [], spari: [], anelli: 0, extra: {}, ingressi: null, eventi: w.eventi };
  } finally { window.AudioContext = vecchi.AC; window.webkitAudioContext = vecchi.wAC; Math.random = vecchi.random; }
}

async function compensa() { return {}; }
window.__provaAudio = { rendi, compensa, TRATTI };
