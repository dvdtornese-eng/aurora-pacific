// Aurora Squadron: Pacific 1942 — i due finali della musica: la fanfara della vittoria e il lamento della sconfitta.
//
// Musica originale, scritta qui e suonata in codice con Web Audio (nessun file, nessuna licenza da controllare).
// Si sente a fine volo, sopra il brano che suona (colonna.js lo abbassa per qualche secondo, così non si coprono).
//  · vittoria: re maggiore, rullo di timpani che sale, ottoni che salgono per l'arpeggio e tengono l'accordo, piatto;
//  · sconfitta: re minore, ottoni bassi e scuri che scendono piano (la, sol, fa, re), un timpano sordo, niente piatto.
// Lunghi circa 6 s. Il volume lo decide chi chiama (il cursore Musica), a zero non si sente niente.
const hz = n => 440 * Math.pow(2, (n - 69) / 12);

export function creaFinale(ctx, destinazione) {
  const uscita = ctx.createGain(); uscita.gain.value = 1; uscita.connect(destinazione);
  // eco di sala breve (2 s), come in musica.js
  const sala = ctx.createConvolver();
  {
    const n = Math.floor(ctx.sampleRate * 2), b = ctx.createBuffer(2, n, ctx.sampleRate);
    for (let c = 0; c < 2; c++) { const d = b.getChannelData(c); for (let i = 0; i < n; i++) d[i] = (Math.random() * 2 - 1) * Math.pow(1 - i / n, 3); }
    sala.buffer = b;
  }
  const eco = ctx.createGain(); eco.gain.value = 0.35; eco.connect(sala); sala.connect(uscita);
  const verso = nodo => { nodo.connect(uscita); nodo.connect(eco); };

  function ottone(t, nota, durata, forza, aperto) {
    const f0 = hz(nota), fine = t + durata;
    const filtro = ctx.createBiquadFilter(); filtro.type = 'lowpass'; filtro.Q.value = 1;
    filtro.frequency.setValueAtTime(aperto * 0.3, t); filtro.frequency.linearRampToValueAtTime(aperto, t + 0.12);
    const g = ctx.createGain();
    g.gain.setValueAtTime(0.0001, t); g.gain.linearRampToValueAtTime(forza, t + 0.06);
    g.gain.setTargetAtTime(forza * 0.8, t + 0.06, durata * 0.4); g.gain.setTargetAtTime(0.0001, fine, 0.25);
    filtro.connect(g); verso(g);
    for (let k = 0; k < 3; k++) {
      const o = ctx.createOscillator(); o.type = 'sawtooth'; o.frequency.value = f0; o.detune.value = (k - 1) * 7;
      o.connect(filtro); o.start(t); o.stop(fine + 1.2);
    }
  }
  function timpano(t, nota, forza) {
    const f0 = hz(nota);
    for (const [k, v] of [[1, 0.5], [1.5, 0.15]]) {
      const o = ctx.createOscillator(); o.type = 'sine';
      o.frequency.setValueAtTime(f0 * k * 1.05, t); o.frequency.exponentialRampToValueAtTime(f0 * k, t + 0.08);
      const g = ctx.createGain(); g.gain.setValueAtTime(v * forza, t); g.gain.exponentialRampToValueAtTime(0.001, t + 1.4 / k);
      o.connect(g); verso(g); o.start(t); o.stop(t + 1.5);
    }
  }
  function piatto(t, forza) {
    const n = Math.floor(ctx.sampleRate * 2), b = ctx.createBuffer(1, n, ctx.sampleRate), d = b.getChannelData(0);
    for (let i = 0; i < n; i++) d[i] = Math.random() * 2 - 1;
    const s = ctx.createBufferSource(); s.buffer = b;
    const f = ctx.createBiquadFilter(); f.type = 'highpass'; f.frequency.value = 5000;
    const g = ctx.createGain(); g.gain.setValueAtTime(0.14 * forza, t); g.gain.exponentialRampToValueAtTime(0.001, t + 1.9);
    s.connect(f); f.connect(g); verso(g); s.start(t);
  }

  return {
    // vittoria (true) o sconfitta (false); `v` 0..1 è il volume della musica, `quando` l'istante sull'orologio dell'audio
    suona(vittoria, v, quando = ctx.currentTime + 0.05) {
      if (!(v > 0)) return 0;
      uscita.gain.setValueAtTime(Math.min(1, v * 1.6), quando);
      const t = quando;
      if (vittoria) {
        for (let i = 0; i < 12; i++) timpano(t + i * 0.1, 50, 0.25 + i * 0.05);   // rullo che sale
        timpano(t + 1.3, 50, 1);
        [[62, 0], [66, 0.28], [69, 0.56], [74, 0.84]].forEach(([n, d]) => ottone(t + 1.3 + d * 0.5, n, 3.4 - d * 0.5, 0.09, 3000));
        for (const n of [50, 57, 62, 66]) ottone(t + 1.3, n, 3.6, 0.06, 1500);
        piatto(t + 1.3, 1);
        return 6;
      }
      timpano(t, 45, 0.8); timpano(t + 1.9, 45, 0.5);
      [[57, 0], [55, 1.3], [53, 2.6], [50, 3.9]].forEach(([n, d]) => { ottone(t + 0.4 + d, n, 2.2, 0.08, 900); ottone(t + 0.4 + d, n - 12, 2.2, 0.06, 500); });
      timpano(t + 4.3, 38, 0.9);
      return 7;
    },
  };
}
