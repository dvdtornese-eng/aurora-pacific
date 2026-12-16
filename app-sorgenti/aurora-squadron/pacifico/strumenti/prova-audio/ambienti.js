// Prova d'ascolto degli AMBIENTI dei teatri (16/12): costa con gabbiani, dissolvenza con la quota, giungla di giorno e di notte, vento in quota, pioggia sulla carlinga. Basata sulla prova della tempesta; la partita è finta ma con terreno e cielo veri. Prima riga originale: Prova d'ascolto della tempesta (16/12): 38 secondi col VERO volo della simulazione (sim/volo.js),
// suonati «fuori linea» con audio/gioco.js, senza musica né nemici. Lo guida strumenti/prova-audio.mjs:
//   node strumenti/prova-audio.mjs --pagina=tempesta --solo=dopo --uscita=DIR [--wav]
// Il pilota automatico (comandi interi, come strumenti/prova-atterraggio.mjs): avvicinamento a 3,5° sulla pista 0 di
// Eastern Island senza freno, tocco, corsa SENZA comandi (rallenta da sola), fermo al minimo, poi turbo, stick tirato da
// 38 m/s, stacco e salita a tutto gas. I tratti (TRATTI) li misura prova-audio.mjs: qui si stampano anche gli istanti veri
// degli eventi (tocco, ritocchi, fermo, stacco) in window.__eventi.
import { creaAudioGioco, COMPRESSORE, LIMITATORE, dinamica } from '../../src/audio/gioco.js';
import { TASTO } from '../../src/sim/volo.js';

const SR = 48000, Q = 128, HZ = 60, DURATA = 56;
export const TRATTI = [['costa-gabbiani', 0, 8], ['salita-dissolvenza', 8, 16], ['giungla-giorno', 16, 24], ['giungla-notte', 24, 32], ['vento-quota', 32, 40], ['tempesta-cabina', 40, 48], ['mare-aperto', 48, 56]];

function conSeme(a) {
  return () => { a |= 0; a = (a + 0x6D2B79F5) | 0; let t = Math.imul(a ^ (a >>> 15), 1 | a); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
}
const veroTimeout = window.setTimeout.bind(window);
const pausa = ms => new Promise(ok => veroTimeout(ok, ms));

// i motori a confronto: per ogni aereo 9 s: 3 s al minimo sul ponte (fermo, vista da dietro), 3 s in crociera da fuori, 3 s in crociera dalla cabina.
// L'ultimo tratto: il Corsair al minimo e poi a tutto gas, dalla cabina. Nessuna simulazione: la partita finta ha solo ciò che l'audio legge.
// la tempesta a copione: il cielo (pioggia, temporale) e i tuoni già in ritardo dal lampo, come li dà scena.meteo() / scena.tuono()
const TUONI = [[18, 0.9], [23, 0.5], [29, 0.95], [34, 0.4]];
function creaVolo() {
  const s = { passo: 0, pos: [0, 600, 0], dir: [0, 0, -1], vel: 62, aereo: 'p51', rulla: 0, hR: 9, suolo: 0, salute: 100, eventi: [], terreno: null };
  const w = { s, eventi: [], b: 0, cabina: false, tosse: false, spinta: (62 - 24) / (160 - 24), stormo: [], colpi: [], lampi: [], cielo: { pioggia: 0, temporale: 0 }, tuoni: [], tuonoDato: 0 };
  const ISOLA_G = { nome: 'Eastern Island', giungla: true, box: { x0: -400, x1: 400, z0: -900, z1: 100 } };
  const ISOLA_C = { nome: 'Spit Island', box: { x0: -300, x1: 300, z0: -300, z1: 300 } };
  const TR = [{ a: 0, liv: 0 }];
  // il copione: posizione e quota per tratto
  w.copione = t => {
    if (t < 8) { s.pos = [2000, 60, 450]; s.terreno = { teatro: 2, atollo: { cx: -2000, cz: -3600, r: 4118 }, isole: [{ ...ISOLA_C, box: { x0: 1900, x1: 2500, z0: 100, z1: 700 } }] }; s.progCielo = { fisso: true, ora0: 12, tratti: TR }; w.cielo = { pioggia: 0, temporale: 0 }; w.cabina = false; }
    else if (t < 16) { const q = (t - 8) / 8; s.pos = [2000, 60 + 800 * q, 450]; w.cabina = false; }
    else if (t < 24) { s.pos = [0, 55, -600]; s.terreno = { teatro: 1, atollo: { cx: -2000, cz: -700, r: 3000 }, isole: [ISOLA_G] }; s.progCielo = { fisso: true, ora0: 8, tratti: TR }; }
    else if (t < 32) { s.progCielo = { fisso: true, ora0: 22, tratti: TR }; }
    else if (t < 40) { s.pos = [9000, 2500, 9000]; s.progCielo = { fisso: true, ora0: 12, tratti: TR }; s.terreno = { teatro: 0, atollo: { cx: -2000, cz: -3600, r: 4118, assente: true }, isole: [] }; }
    else if (t < 48) { s.pos = [9000, 150, 9000]; w.cabina = true; w.cielo = { pioggia: 0.9, temporale: 0.3 }; }
    else { s.pos = [9000, 80, 9000]; w.cabina = false; w.cielo = { pioggia: 0, temporale: 0 }; }
  };
  w.passo = () => { s.passo++; s.eventi.length = 0; w.copione(s.passo / HZ); };
  w.vistaAudio = () => ({ passo: s.passo, pos: s.pos, dir: s.dir, vel: s.vel, aereo: s.aereo, rulla: s.rulla, hR: s.hR, suolo: 0, salute: 100,
    zeri: [], stormo: [], navi: [], mezzi: [], colpiNemici: [], lampi: [], terreno: s.terreno, progCielo: s.progCielo, eventi: [] });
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
      audio.eventi(vistaA, passiEventi); audio.meteo(w.cielo); 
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
    console.warn('[ambienti] eventi ' + JSON.stringify(w.eventi));
    return { modo, campioni: buf.length, frequenza: SR, tempoRendering: +((performance.now() - t0) / 1000).toFixed(1), fotogrammi: 0, costoMs: {}, vociMassime: {}, intensita: [], brani: [], spari: [], anelli: 0, extra: {}, ingressi: null, eventi: w.eventi };
  } finally { window.AudioContext = vecchi.AC; window.webkitAudioContext = vecchi.wAC; Math.random = vecchi.random; }
}

async function compensa() { return {}; }
window.__provaAudio = { rendi, compensa, TRATTI };
