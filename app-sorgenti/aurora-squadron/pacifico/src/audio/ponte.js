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
      // (16/12) il gancio che gratta il ponte mentre il cavo si svolge (stridio che scende), il cavo che «canta» e il tonfo dei
      // pesi dei freni idraulici di coperta
      soffio(t + 0.05, 1.5, 'bandpass', [2200, 640], 0.8 * forza, 1.6, 0.02);
      tono(t + 0.05, 1.4, 'sawtooth', 560, 250, 0.1 * forza, 1600, 0.03);
      for (const [f, ritardo, gg] of [[1180, 0.02, 0.12], [1760, 0.05, 0.08], [2490, 0.09, 0.06]]) tono(t + ritardo, 1.6, 'sine', f, f * 0.96, gg * forza, 0, 0.002);
      peso?.tonfo?.(t + 0.04, { f0: 55, f1: 24, dur: 0.6, g: 0.3 * forza, armonica: 0.1 });
    },
    // (16/12) la catapulta, prima: il vapore in pressione che sibila nell'attesa (parte col conto alla rovescia, `dur` s)
    pressione(t, dur = 2.2, forza = 1) {
      soffio(t, dur, 'highpass', [2200, 3400], 0.3 * forza, 0.7, dur * 0.7);
      tono(t, dur, 'sawtooth', 62, 74, 0.09 * forza, 260, dur * 0.6);          // lo shuttle in tensione: un ronzio basso
    },
    // (16/12) la corsa dello shuttle: i giunti della rotaia che battono sempre più fitti (rampa 0,4 → 1,6 s), poi il freno ad acqua
    corsa(t, forza = 1) {
      let x = 0, passo = 0.16;
      while (x < 1.6) {
        soffio(t + x, 0.05, 'bandpass', 1300 + 900 * (x / 1.6), 0.7 * forza * (0.5 + x / 3.2), 3, 0.002);
        peso?.tonfo?.(t + x, { f0: 120, f1: 60, dur: 0.05, g: 0.08 * forza, armonica: 0 });
        x += passo; passo = Math.max(0.035, passo * 0.82);
      }
      soffio(t + 1.62, 0.7, 'lowpass', [1800, 200], 0.6 * forza, 0.8, 0.01);   // il freno ad acqua: lo scroscio di fine corsa
      peso?.tonfo?.(t + 1.62, { f0: 80, f1: 28, dur: 0.5, g: 0.5 * forza, eco: 0.1 });
      tono(t + 1.64, 0.5, 'square', 310, 190, 0.05 * forza, 900, 0.002);        // il clang del ponte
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
