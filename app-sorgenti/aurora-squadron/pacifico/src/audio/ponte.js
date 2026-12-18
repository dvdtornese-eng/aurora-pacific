// Aurora Squadron: Pacific 1942 — i suoni del ponte della portaerei (16/12), tutti fabbricati qui (nessun file nuovo):
//   · strappo(): il cavo d'arresto che prende il gancio: il frustare del cavo teso (rumore a banda stretta che scende di
//     tono), il suo «ding» metallico e il rullare dello scorrimento sul ponte;
//   · vapore(): la catapulta: lo shuttle che prende velocità (una sega che sale) con lo sfiato del vapore sopra;
//   · fischio(): il fischietto dell'ufficiale di ponte (due toni vicini col trillo della pallina), uno o due fischi.
// Escono nel mix del volo (`uscita`), con un filo di eco dal ponte. `peso` è audio/peso.js.

export function creaPonte(ctx, uscita, peso) {
  const n = Math.floor(ctx.sampleRate * 1.2), bianco = ctx.createBuffer(1, n, ctx.sampleRate), d = bianco.getChannelData(0);
  for (let i = 0; i < n; i++) d[i] = Math.random() * 2 - 1;

  // rumore filtrato con un inviluppo, f può essere [da, a] (il filtro scorre)
  function soffio(t, dur, tipo, f, g, q = 1, attacco = 0.01) {
    const s = ctx.createBufferSource(); s.buffer = bianco; s.loop = true;
    const fl = ctx.createBiquadFilter(); fl.type = tipo; fl.Q.value = q;
    if (Array.isArray(f)) { fl.frequency.setValueAtTime(f[0], t); fl.frequency.exponentialRampToValueAtTime(f[1], t + dur); } else fl.frequency.value = f;
    const gn = ctx.createGain(); gn.gain.setValueAtTime(0.0001, t); gn.gain.linearRampToValueAtTime(g, t + attacco);
    gn.gain.exponentialRampToValueAtTime(0.0005, t + dur);
    s.connect(fl); fl.connect(gn); gn.connect(uscita); peso?.mandaAllEco?.(gn, 0.12);
    s.start(t, Math.random() * 0.5, dur + 0.05);
  }
  function tono(t, dur, tipo, f0, f1, g, lp = 0, attacco = 0.008) {
    const o = ctx.createOscillator(); o.type = tipo;
    o.frequency.setValueAtTime(f0, t); o.frequency.exponentialRampToValueAtTime(f1, t + dur);
    let nodo = o;
    if (lp) { const fl = ctx.createBiquadFilter(); fl.type = 'lowpass'; fl.frequency.value = lp; o.connect(fl); nodo = fl; }
    const gn = ctx.createGain(); gn.gain.setValueAtTime(0.0001, t); gn.gain.linearRampToValueAtTime(g, t + attacco);
    gn.gain.exponentialRampToValueAtTime(0.0005, t + dur);
    nodo.connect(gn); gn.connect(uscita); o.start(t); o.stop(t + dur + 0.05);
  }

  return {
    strappo(t, forza = 1) {
      soffio(t, 0.55, 'bandpass', [2600, 650], 0.32 * forza, 7, 0.004);          // il cavo teso che frusta
      tono(t, 0.9, 'sawtooth', 190, 85, 0.1 * forza, 700, 0.004);                  // il cavo che cede e si allunga
      tono(t + 0.01, 1.1, 'sine', 1850, 1780, 0.07 * forza, 0, 0.002);            // il «ding» del metallo
      soffio(t + 0.12, 1.3, 'lowpass', [900, 220], 0.2 * forza, 0.7, 0.15);        // il rullare sul ponte mentre si ferma
    },
    vapore(t, forza = 1) {
      tono(t, 1.6, 'sawtooth', 70, 430, 0.12 * forza, 900, 0.25);                  // lo shuttle che prende velocità
      soffio(t, 1.8, 'highpass', [1400, 3400], 0.3 * forza, 0.6, 0.12);            // lo sfiato del vapore
      soffio(t + 1.4, 0.9, 'bandpass', 600, 0.14 * forza, 0.8, 0.02);              // il colpo di fine corsa
    },
    // uno o due fischi: pallina che trilla (due toni vicini con un vibrato di 26 Hz)
    fischio(t, { fischi = 1, durata = 0.32, forza = 1 } = {}) {
      for (let k = 0; k < fischi; k++) {
        const t0 = t + k * (durata + 0.1);
        for (const f of [2750, 3020]) {
          const o = ctx.createOscillator(); o.type = 'sine'; o.frequency.value = f;
          const lfo = ctx.createOscillator(); lfo.frequency.value = 26; const lg = ctx.createGain(); lg.gain.value = 75;
          lfo.connect(lg); lg.connect(o.frequency);
          const gn = ctx.createGain(); gn.gain.setValueAtTime(0.0001, t0); gn.gain.linearRampToValueAtTime(0.05 * forza, t0 + 0.02);
          gn.gain.setValueAtTime(0.05 * forza, t0 + durata - 0.04); gn.gain.exponentialRampToValueAtTime(0.0005, t0 + durata);
          o.connect(gn); gn.connect(uscita); peso?.mandaAllEco?.(gn, 0.15);
          o.start(t0); lfo.start(t0); o.stop(t0 + durata + 0.05); lfo.stop(t0 + durata + 0.05);
        }
      }
    },
  };
}
