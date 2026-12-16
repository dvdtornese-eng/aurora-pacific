// Prova d'ascolto dei motori a confronto (16/12): 54 secondi col VERO volo della simulazione (sim/volo.js),
// suonati «fuori linea» con audio/gioco.js, senza musica né nemici. Lo guida strumenti/prova-audio.mjs:
//   node strumenti/prova-audio.mjs --pagina=motori --solo=dopo --uscita=DIR [--wav]
// Il pilota automatico (comandi interi, come strumenti/prova-atterraggio.mjs): avvicinamento a 3,5° sulla pista 0 di
// Eastern Island senza freno, tocco, corsa SENZA comandi (rallenta da sola), fermo al minimo, poi turbo, stick tirato da
// 38 m/s, stacco e salita a tutto gas. I tratti (TRATTI) li misura prova-audio.mjs: qui si stampano anche gli istanti veri
// degli eventi (tocco, ritocchi, fermo, stacco) in window.__eventi.
import { creaAudioGioco, COMPRESSORE, LIMITATORE, dinamica } from '../../src/audio/gioco.js';
import { TASTO } from '../../src/sim/volo.js';

const SR = 48000, Q = 128, HZ = 60, DURATA = 100;
export const TRATTI = [['p51', 0, 9], ['p38', 9, 18], ['f4u', 18, 27], ['p47', 27, 36], ['a6m', 36, 45], ['tbf', 45, 54], ['sbd', 54, 63], ['jfight', 63, 72], ['g3m', 72, 78], ['b5n', 78, 84], ['b17', 84, 90], ['avvio-f4u', 90, 100]];

function conSeme(a) {
  return () => { a |= 0; a = (a + 0x6D2B79F5) | 0; let t = Math.imul(a ^ (a >>> 15), 1 | a); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
}
const veroTimeout = window.setTimeout.bind(window);
const pausa = ms => new Promise(ok => veroTimeout(ok, ms));

// i motori a confronto: per ogni aereo 9 s: 3 s al minimo sul ponte (fermo, vista da dietro), 3 s in crociera da fuori, 3 s in crociera dalla cabina.
// L'ultimo tratto: il Corsair al minimo e poi a tutto gas, dalla cabina. Nessuna simulazione: la partita finta ha solo ciò che l'audio legge.
const ORDINE = ['p51', 'p38', 'f4u', 'p47', 'a6m', 'tbf', 'sbd', 'jfight'];
const PASSANTI = ['g3m', 'b5n', 'b17'];   // 6 s ciascuno: passano da sinistra a destra a 160 m davanti, a 70 m/s
function creaVolo() {
  const s = { passo: 0, pos: [0, 900, 0], dir: [0, 0, -1], vel: 0, aereo: 'p51', rulla: 1, hR: 0, suolo: 0, salute: 100, eventi: [], terreno: null };
  const w = { s, eventi: [], b: 0, prossimo: 0, cabina: false, tosse: false, spinta: 0, stormo: [] };
  w.passo = () => {
    s.passo++;
    const t = s.passo / HZ, k = Math.floor(t / 9), r = t - k * 9;
    w.stormo = [];
    w.acceso = true;
    if (t >= 90) { s.aereo = 'f4u'; s.rulla = 1; s.vel = 0; s.hR = 0; w.cabina = false; w.spinta = 0; w.b = 0; w.acceso = t >= 91; return; }
    if (t < 72) {
      s.aereo = ORDINE[k];
      if (r < 3) { s.rulla = 1; s.vel = 0; s.hR = 0; w.cabina = false; w.spinta = 0; w.b = 0; }
      else { s.rulla = 0; s.vel = 62; s.hR = 9; w.cabina = r >= 6; w.spinta = (62 - 24) / (160 - 24); w.b = 0; }
    } else {
      s.aereo = 'p51'; s.rulla = 1; s.vel = 0; s.hR = 0; w.cabina = false; w.spinta = 0; w.b = 0;   // l'aereo proprio fermo al minimo: si sente il nemico che passa
      const j = Math.floor((t - 72) / 6), rr = (t - 72) - j * 6;
      w.stormo = [{ id: j, vivo: true, x: -210 + 70 * rr, y: 910, z: -160, vel: 70, fx: 1, fy: 0, fz: 0, m: PASSANTI[j], squadra: 0, ruolo: j === 2 ? 1 : 0 }];
    }
  };
  w.vistaAudio = () => ({ passo: s.passo, pos: s.pos, dir: s.dir, vel: s.vel, aereo: s.aereo, rulla: s.rulla, hR: s.hR, suolo: 0, salute: 100,
    zeri: [], stormo: w.stormo, navi: [], mezzi: [], colpiNemici: [], lampi: [], terreno: null, eventi: [] });
  // la camera di dietro: 12 m dietro e 3 sopra, guarda avanti
  const el = new Float32Array(16);
  w.camera = () => {
    let fx = s.dir[0], fz = s.dir[2]; const l = Math.hypot(fx, fz) || 1; fx /= l; fz /= l;
    el.set([-fz, 0, fx, 0, 0, 1, 0, 0, -fx, 0, -fz, 0, s.pos[0] - fx * 12, s.pos[1] + 3, s.pos[2] - fz * 12, 1]);
    return { camera: { matrixWorld: { elements: el } } };
  };
  return w;
}

async function rendi(modo, { seme = 7, durata = DURATA, senza = [] } = {}) {
  globalThis.__SENZA_FIRMA = senza.includes('firma');   // --senza=firma: senza la firma dei motori (audio/motori-firma.js)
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
      const spinta = w.spinta;
      audio.eventi(vistaA, passiEventi);
      suoni.motore(spinta, false);
      if (w.tosse) audio.tosse();
      audio.aggiorna(vistaA, w.camera(), w.cabina ? 'cabina' : 'dietro', w.acceso, spinta, dt || 1 / 60, w.b);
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
    console.warn('[motori] eventi ' + JSON.stringify(w.eventi));
    return { modo, campioni: buf.length, frequenza: SR, tempoRendering: +((performance.now() - t0) / 1000).toFixed(1), fotogrammi: 0, costoMs: {}, vociMassime: {}, intensita: [], brani: [], spari: [], anelli: 0, extra: {}, ingressi: null, eventi: w.eventi };
  } finally { window.AudioContext = vecchi.AC; window.webkitAudioContext = vecchi.wAC; Math.random = vecchi.random; }
}

async function compensa() { return {}; }
window.__provaAudio = { rendi, compensa, TRATTI };
