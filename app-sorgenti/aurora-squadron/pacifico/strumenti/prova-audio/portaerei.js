// Prova d'ascolto dell'appontaggio e del decollo dalla portaerei (16/12, regole 36-38): 52 secondi col VERO volo della simulazione (sim/volo.js),
// suonati «fuori linea» con audio/gioco.js, senza musica né nemici. Lo guida strumenti/prova-audio.mjs:
//   node strumenti/prova-audio.mjs --pagina=portaerei --solo=dopo --uscita=DIR [--wav]
// Il pilota automatico (comandi interi, come strumenti/prova-atterraggio.mjs): avvicinamento a 3,5° sulla pista 0 di
// Eastern Island senza freno, tocco, corsa SENZA comandi (rallenta da sola), fermo al minimo, poi turbo, stick tirato da
// 38 m/s, stacco e salita a tutto gas. I tratti (TRATTI) li misura prova-audio.mjs: qui si stampano anche gli istanti veri
// degli eventi (tocco, ritocchi, fermo, stacco) in window.__eventi.
import { creaAudioGioco, COMPRESSORE, LIMITATORE, dinamica } from '../../src/audio/gioco.js';
import { nuovaPartita, passo, TASTO } from '../../src/sim/volo.js';
import { AEREI } from '../../src/sim/aerei-dati.js';
import { PISTA } from '../../src/sim/pista.js';
import { PORTAEREI } from '../../src/sim/mondo.js';
import { atan2, cos, sen, clamp } from '../../src/sim/numeri.js';

const SR = 48000, Q = 128, HZ = 60, DURATA = 52;
export const TRATTI = [['avvicinamento', 0, 9], ['tocco-cavo', 9, 14], ['fermo', 14, 22], ['catapulta', 22, 30], ['salita', 30, 52]];

function conSeme(a) {
  return () => { a |= 0; a = (a + 0x6D2B79F5) | 0; let t = Math.imul(a ^ (a >>> 15), 1 | a); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
}
const veroTimeout = window.setTimeout.bind(window);
const pausa = ms => new Promise(ok => veroTimeout(ok, ms));

// il volo vero: appontaggio sul ponte angolato (pista 4) con cavo d'arresto, riarmo, catapulta e decollo dalla prua
// (come strumenti/prova-portaerei.mjs). Torna { s, passo(), cmd }
function creaVolo() {
  const s = nuovaPartita(1);
  const R = AEREI.p51.ruote, pst = () => { const p = s.terreno.piste[4], dx = p.bx - p.ax, dz = p.bz - p.az, L = Math.hypot(dx, dz); return { p, ux: dx / L, uz: dz / L }; };
  const g0 = pst(), dist = 700, oltre = 66;
  const a = atan2(-g0.ux, -g0.uz);
  s.pos = [g0.p.ax - g0.ux * dist, g0.p.quota + R + 0.0612 * (dist + oltre) + 4, g0.p.az - g0.uz * dist]; s.q = [cos(a / 2), 0, sen(a / 2), 0]; s.qv = s.q.slice(); s.rol = 0;
  s.dir = [g0.ux, 0, g0.uz]; s.vel = 62; s.invulnerabileFino = 1e9; s.salute = 40;
  const w = { s, fase: 'avvicina', fermoDa: -1, eventi: [], b: 0 };
  w.passo = () => {
    let c = { sx: 0, sy: 0, b: 0 };
    const g = pst();
    if (w.fase === 'avvicina') {
      const d = (g.p.ax - s.pos[0]) * g.ux + (g.p.az - s.pos[2]) * g.uz, lat = -(s.pos[0] - g.p.ax) * g.uz + (s.pos[2] - g.p.az) * g.ux;
      const hc = s.pos[1] - (g.p.quota + R), pend = 0.0612;
      const voluta = clamp(-pend + (pend * (d + oltre) - hc) / 120, -0.14, 0.04);
      const rot = s.dir[0] * g.uz - s.dir[2] * g.ux, voluta2 = clamp(0.004 * lat, -0.12, 0.12);
      c = { sx: clamp(Math.round(150 * (rot - voluta2)), -60, 60), sy: clamp(Math.round(100 * (voluta - s.dir[1])), -100, 100), b: 0 };
    } else if (w.fase === 'decolla') c = { sx: 0, sy: s.vel >= PISTA.velStacco ? 60 : 0, b: TASTO.TURBO };
    w.b = c.b;
    s.eventi.length = 0;
    passo(s, c);
    const t = s.passo / HZ;
    for (const e of s.eventi) if (/atterr|ritocco|decollo|carrello|riarm|cavo|catapulta|bolter|lso/.test(e)) w.eventi.push([+t.toFixed(2), e, +s.vel.toFixed(1), +(s.toccoDiscesa || 0).toFixed(2)]);
    if (w.fase === 'avvicina' && s.rulla) w.fase = 'corsa';
    if (w.fase === 'corsa' && s.vel < 0.5) { w.fase = 'fermo'; w.fermoDa = t; w.eventi.push([+t.toFixed(2), 'fermo', 0, 0, +s.pos[1].toFixed(1), +(s.pos[0] - PORTAEREI.x).toFixed(0), +(s.pos[2] - PORTAEREI.z).toFixed(0), PORTAEREI.quota]); }
    if (w.fase === 'fermo' && t - w.fermoDa > 6.5) w.fase = 'decolla';
  };
  // la partita come la vede l'audio: solo l'aereo del giocatore (niente nemici, niente lampi, eventi della pista)
  const vista = { s: null };
  w.vistaAudio = () => ({
    passo: s.passo, pos: s.pos, dir: s.dir, vel: s.vel, aereo: s.aereo, rulla: s.rulla, hR: s.hR, toccoDiscesa: s.toccoDiscesa, suolo: s.suolo,
    zeri: [], stormo: [], navi: [], mezzi: [], colpiNemici: [], lampi: [], terreno: s.terreno,
    eventi: s.eventi.filter(e => /atterr|ritocco|decollo|cavo|cata|bolter|lso/.test(e)),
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
      audio.aggiorna(vistaA, w.camera(), 'dietro', true, spinta, dt || 1 / 60, w.b);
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
    console.warn('[portaerei] eventi ' + JSON.stringify(w.eventi));
    return { modo, campioni: buf.length, frequenza: SR, tempoRendering: +((performance.now() - t0) / 1000).toFixed(1), fotogrammi: 0, costoMs: {}, vociMassime: {}, intensita: [], brani: [], spari: [], anelli: 0, extra: {}, ingressi: null, eventi: w.eventi };
  } finally { window.AudioContext = vecchi.AC; window.webkitAudioContext = vecchi.wAC; Math.random = vecchi.random; }
}

async function compensa() { return {}; }
window.__provaAudio = { rendi, compensa, TRATTI };
