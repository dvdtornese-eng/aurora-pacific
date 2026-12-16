// Aurora Squadron: Pacific 1942 — l'AVVIAMENTO del motore (16/12): a cartuccia (cartridge starter) come sulle portaerei e sulle piste
// avanzate. Sequenza (≈ 5 s): lo scoppio secco della cartuccia e il sibilo del gas, l'elica che gira a strappi, i primi scoppi
// irregolari (uno, due, un vuoto, tre), il motore che «prende» e il minimo che ancora balbetta. Sintetizzato in codice: nessun file.
// `parti(t0, { cil, grave })` programma i suoni dall'istante t0; torna la durata (s) e una funzione `giri(t)` 0..1 (quanto girare
// rispetto al minimo: la usa il mix per far salire il motore del giocatore e farlo balbettare).
export const DURATA_AVVIO = 5.2;

export function creaAvviamento(ctx, uscita) {
  const rumore = (() => { const b = ctx.createBuffer(1, ctx.sampleRate * 1.5, ctx.sampleRate), d = b.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1; return b; })();
  const nodo = (tipo, f, q = 0.7) => { const x = ctx.createBiquadFilter(); x.type = tipo; x.frequency.value = f; x.Q.value = q; return x; };
  const sorgente = (t, dur) => { const s = ctx.createBufferSource(); s.buffer = rumore; s.start(t, Math.random() * 0.4); s.stop(t + dur + 0.05); return s; };
  const inv = (g, t, picco, att, dur) => { g.gain.setValueAtTime(0.0001, t); g.gain.linearRampToValueAtTime(picco, t + att); g.gain.exponentialRampToValueAtTime(0.0001, t + dur); };
  // un colpo di scarico: tonfo grave + schiocco; `forza` 0..1
  function scoppio(t, forza, grave) {
    const o = ctx.createOscillator(), g = ctx.createGain(); o.type = 'triangle';
    o.frequency.setValueAtTime(grave * 1.6, t); o.frequency.exponentialRampToValueAtTime(grave * 0.5, t + 0.12);
    inv(g, t, 0.5 * forza, 0.004, 0.16); o.connect(g); g.connect(uscita); o.start(t); o.stop(t + 0.2);
    const n = sorgente(t, 0.1), f = nodo('bandpass', 700 + 600 * Math.random(), 1.1), gn = ctx.createGain();
    inv(gn, t, 0.3 * forza, 0.002, 0.07); n.connect(f); f.connect(gn); gn.connect(uscita);
  }
  return {
    parti(t0, { cil = 14, grave = 70 } = {}) {
      // 1) la cartuccia: colpo secco + sbuffo di gas che si spegne in ~0,8 s
      scoppio(t0, 1.2, 55);
      { const n = sorgente(t0, 0.9), f = nodo('bandpass', 2400, 0.6), g = ctx.createGain();
        f.frequency.setValueAtTime(3200, t0); f.frequency.exponentialRampToValueAtTime(900, t0 + 0.9); inv(g, t0, 0.22, 0.02, 0.9); n.connect(f); f.connect(g); g.connect(uscita); }
      // 2) l'elica che gira a strappi: il vuoto delle camere, un battito cupo che accelera (4 → 9 giri/s) per ≈ 2,2 s
      { const o = ctx.createOscillator(), g = ctx.createGain(), lp = nodo('lowpass', 260); o.type = 'sawtooth';
        o.frequency.setValueAtTime(grave * 0.7, t0 + 0.1); o.frequency.linearRampToValueAtTime(grave * 1.5, t0 + 2.4);
        const l = ctx.createOscillator(), lg = ctx.createGain(); l.frequency.setValueAtTime(4, t0); l.frequency.linearRampToValueAtTime(9, t0 + 2.4); lg.gain.value = 0.5;
        l.connect(lg); const am = ctx.createGain(); am.gain.value = 0.5; lg.connect(am.gain);
        g.gain.setValueAtTime(0.0001, t0); g.gain.linearRampToValueAtTime(0.2, t0 + 0.3); g.gain.setValueAtTime(0.2, t0 + 2.2); g.gain.linearRampToValueAtTime(0.0001, t0 + 2.9);
        o.connect(am); am.connect(lp); lp.connect(g); g.connect(uscita); o.start(t0); o.stop(t0 + 3); l.start(t0); l.stop(t0 + 3); }
      // 3) i primi scoppi: radi e forti, poi più fitti, con vuoti — il motore tossisce prima di prendere
      const tempi = [1.15, 1.6, 1.78, 2.4, 2.62, 2.8, 3.05, 3.2, 3.33, 3.45, 3.6, 3.7, 3.85];   // qualche buco apposta: 1,78→2,4 e 3,05
      tempi.forEach((s, i) => scoppio(t0 + s + (Math.random() - 0.5) * 0.04, 0.5 + 0.5 * Math.min(1, i / 8) * (0.8 + Math.random() * 0.4), grave * (1 - i * 0.015)));
      // 4) un po' di fumo: sbuffo scuro all'accensione (rumore passa-basso lento)
      { const n = sorgente(t0 + 1.1, 1.3), f = nodo('lowpass', 500), g = ctx.createGain(); inv(g, t0 + 1.1, 0.16, 0.2, 1.3); n.connect(f); f.connect(g); g.connect(uscita); }
      const colpi = tempi.map(s => t0 + s);
      // giri(t): 0 durante lo strappo, sale a 1 dopo i primi scoppi, poi il minimo balbetta fino a DURATA_AVVIO
      return { durata: DURATA_AVVIO, colpi,
        giri(t) { const x = t - t0; if (x < 1.1) return 0; if (x < 3.9) return Math.min(1, (x - 1.1) / 2.8) * (0.55 + 0.45 * Math.abs(Math.sin(x * 11))); return 1; },
        balbetta(t) { const x = t - t0; return x < DURATA_AVVIO ? 1 + Math.max(0, (DURATA_AVVIO - x) / DURATA_AVVIO) * 0.5 : 1; } };
    },
  };
}
