// Aurora Squadron: Pacific 1942 — i cannoni, fatti in codice (16/12), senza campioni:
//   · c20(): il cannone da 20 mm (Zero, P-38): schiocco secco, «bomp» di culatta che scende di tono, tintinnio dell'otturatore;
//   · c25(): la 25 mm giapponese delle navi, a raffica: un «pom» sordo e ritmico, più lento e leggero del 20 mm;
//   · boom5(): la bocca da fuoco di un 5 pollici americano: un botto profondo e lo spostamento d'aria;
//   · scoppio5(): lo scoppio a tempo in quota (spoletta di prossimità): crepitio secco e una piccola nuvola che ricade.
// Ogni voce va su `uscita` (il mix per le armi del giocatore, il gruppo «fuori» per il mondo), con un tetto agli acuti `lp` (l'aria
// da lontano) e un volume `g`. `peso` è audio/peso.js (eco).

export function creaCannoni(ctx, peso) {
  const n = Math.floor(ctx.sampleRate * 1.0), bianco = ctx.createBuffer(1, n, ctx.sampleRate), d = bianco.getChannelData(0);
  for (let i = 0; i < n; i++) d[i] = Math.random() * 2 - 1;

  const catena = (uscita, g, pan, lp, eco) => {
    const gn = ctx.createGain(); gn.gain.value = g;
    let nodo = gn;
    if (lp) { const f = ctx.createBiquadFilter(); f.type = 'lowpass'; f.frequency.value = lp; f.Q.value = 0.5; gn.connect(f); nodo = f; }
    if (ctx.createStereoPanner && pan) { const p = ctx.createStereoPanner(); p.pan.value = Math.max(-1, Math.min(1, pan)); nodo.connect(p); nodo = p; }
    nodo.connect(uscita); if (eco > 0) peso?.mandaAllEco?.(nodo, eco);
    return gn;
  };
  const rumore = (t, dur, tipo, f, q, v, dest, att = 0.002) => {
    const s = ctx.createBufferSource(); s.buffer = bianco; s.loop = true;
    const fl = ctx.createBiquadFilter(); fl.type = tipo; fl.frequency.value = f; fl.Q.value = q;
    const g = ctx.createGain(); g.gain.setValueAtTime(0.0001, t); g.gain.linearRampToValueAtTime(v, t + att); g.gain.exponentialRampToValueAtTime(0.0005, t + dur);
    s.connect(fl); fl.connect(g); g.connect(dest); s.start(t, Math.random() * 0.5, dur + 0.05);
  };
  const seno = (t, dur, f0, f1, v, dest, tipo = 'sine') => {
    const o = ctx.createOscillator(); o.type = tipo; o.frequency.setValueAtTime(f0, t); o.frequency.exponentialRampToValueAtTime(Math.max(10, f1), t + dur);
    const g = ctx.createGain(); g.gain.setValueAtTime(0.0001, t); g.gain.linearRampToValueAtTime(v, t + 0.004); g.gain.exponentialRampToValueAtTime(0.0005, t + dur);
    o.connect(g); g.connect(dest); o.start(t); o.stop(t + dur + 0.05);
  };

  return {
    c20(t, { uscita, g = 1, pan = 0, lp = 0, eco = 0.1 }) {
      const o = catena(uscita, g, pan, lp, eco);
      rumore(t, 0.035, 'bandpass', 2300 + Math.random() * 400, 1.1, 0.5, o);          // lo schiocco
      seno(t, 0.14, 150, 48, 0.55, o);                                                 // il «bomp» di culatta
      seno(t, 0.09, 100, 60, 0.18, o, 'sawtooth');                                     // il corpo
      rumore(t + 0.012, 0.16, 'bandpass', 900, 7, 0.16, o, 0.004);                    // il tintinnio dell'otturatore
    },
    c25(t, { uscita, g = 1, pan = 0, lp = 0, eco = 0.08 }) {
      const o = catena(uscita, g, pan, lp, eco);
      seno(t, 0.1, 125, 52, 0.5, o);                                                   // il «pom» sordo
      rumore(t, 0.05, 'lowpass', 1100, 0.7, 0.32, o);
      rumore(t, 0.025, 'bandpass', 1500, 1.2, 0.2, o);
    },
    boom5(t, { uscita, g = 1, pan = 0, lp = 0, eco = 0.25 }) {
      const o = catena(uscita, g, pan, lp, eco);
      seno(t, 0.9, 68, 26, 0.7, o);                                                    // il botto profondo
      rumore(t, 0.45, 'lowpass', 420, 0.7, 0.45, o, 0.006);                            // lo spostamento d'aria
      rumore(t, 0.05, 'bandpass', 1400, 0.8, 0.35, o);                                 // lo schiocco di volata
    },
    scoppio5(t, { uscita, g = 1, pan = 0, lp = 0, eco = 0.3 }) {
      const o = catena(uscita, g, pan, lp, eco);
      rumore(t, 0.09, 'bandpass', 2800, 0.8, 0.55, o, 0.001);                          // il crepitio secco
      rumore(t + 0.03, 0.38, 'highpass', 1500, 0.5, 0.2, o, 0.02);                     // i pezzi che ricadono
      seno(t, 0.28, 115, 44, 0.35, o);
    },
  };
}
