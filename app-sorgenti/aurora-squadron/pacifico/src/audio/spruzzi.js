// Aurora Squadron: Pacific 1942 — colpi nell'acqua e a terra, e lo schiocco dei proiettili che passano (17/12, «suoni ancora
// da migliorare»). Prima i proiettili che finivano in mare o sulla sabbia (lampo 'impatto') non facevano nessun suono e quelli
// nemici che sfioravano l'aereo non si sentivano: ora, tutto in codice (nessun file, nessuna licenza):
//   · spruzzo(): un colpo in acqua: lo schiaffo (rumore che scende di banda), il «bloop» della cavità che si richiude (un tono che
//     cala) e il sibilo di goccioline che ricadono. `taglia` > 1 aggiunge il tonfo sotto (bomba, aereo);
//   · polvere(): un colpo su terra: un tonfo secco e una nuvoletta di sabbia, con un sassolino ogni tanto;
//   · schiocco(): il proiettile supersonico che passa vicino: uno schiocco secco di banda alta e una frustata che scende.
// Ogni voce va su `uscita` con volume `g`, pan, tetto agli acuti `lp` (l'aria da lontano) e la mandata all'eco; stessa forma di cannoni.js.
// Niente toni fissi: ogni voce è rumore filtrato o un solo tono che scende e muore in meno di mezzo secondo.

export function creaSpruzzi(ctx, peso) {
  const n = Math.floor(ctx.sampleRate * 1.0), bianco = ctx.createBuffer(1, n, ctx.sampleRate), d = bianco.getChannelData(0);
  for (let i = 0; i < n; i++) d[i] = Math.random() * 2 - 1;
  const rnd = (a, b) => a + Math.random() * (b - a);

  const catena = (uscita, g, pan, lp, eco) => {
    const gn = ctx.createGain(); gn.gain.value = g;
    let nodo = gn;
    if (lp) { const f = ctx.createBiquadFilter(); f.type = 'lowpass'; f.frequency.value = lp; f.Q.value = 0.5; gn.connect(f); nodo = f; }
    if (ctx.createStereoPanner && pan) { const p = ctx.createStereoPanner(); p.pan.value = Math.max(-1, Math.min(1, pan)); nodo.connect(p); nodo = p; }
    nodo.connect(uscita); if (eco > 0) peso?.mandaAllEco?.(nodo, eco);
    return gn;
  };
  // rumore filtrato con la banda che si sposta da f0 a f1 mentre il suono muore
  const spazzata = (t, dur, tipo, f0, f1, q, v, dest, att = 0.002) => {
    const s = ctx.createBufferSource(); s.buffer = bianco; s.loop = true;
    const fl = ctx.createBiquadFilter(); fl.type = tipo; fl.frequency.setValueAtTime(f0, t); fl.frequency.exponentialRampToValueAtTime(Math.max(40, f1), t + dur); fl.Q.value = q;
    const g = ctx.createGain(); g.gain.setValueAtTime(0.0001, t); g.gain.linearRampToValueAtTime(v, t + att); g.gain.exponentialRampToValueAtTime(0.0005, t + dur);
    s.connect(fl); fl.connect(g); g.connect(dest); s.start(t, Math.random() * 0.5, dur + 0.05);
  };
  const seno = (t, dur, f0, f1, v, dest) => {
    const o = ctx.createOscillator(); o.type = 'sine'; o.frequency.setValueAtTime(f0, t); o.frequency.exponentialRampToValueAtTime(Math.max(10, f1), t + dur);
    const g = ctx.createGain(); g.gain.setValueAtTime(0.0001, t); g.gain.linearRampToValueAtTime(v, t + 0.004); g.gain.exponentialRampToValueAtTime(0.0005, t + dur);
    o.connect(g); g.connect(dest); o.start(t); o.stop(t + dur + 0.05);
  };

  return {
    spruzzo(t, { uscita, g = 1, pan = 0, lp = 0, eco = 0.12, taglia = 1 }) {
      const o = catena(uscita, g, pan, lp, eco);
      spazzata(t, 0.09 + 0.05 * taglia, 'bandpass', rnd(2200, 3200), 500, 0.9, 0.5, o, 0.001);             // lo schiaffo sull'acqua
      seno(t + 0.012, 0.11 + 0.05 * taglia, rnd(420, 560) / Math.sqrt(taglia), 130 / Math.sqrt(taglia), 0.3, o);   // il «bloop» della cavità
      spazzata(t + 0.04, 0.3 + 0.2 * taglia, 'highpass', 3600, 2400, 0.4, 0.12, o, 0.03);                   // le goccioline che ricadono
      if (taglia > 1) { seno(t, 0.35 * taglia, 90, 38, 0.4 * Math.min(1.5, taglia), o); spazzata(t, 0.3 * taglia, 'lowpass', 700, 200, 0.6, 0.3, o, 0.01); }
    },
    polvere(t, { uscita, g = 1, pan = 0, lp = 0, eco = 0.08 }) {
      const o = catena(uscita, g, pan, lp, eco);
      seno(t, 0.08, rnd(150, 210), 58, 0.9, o);                                                           // il tonfo secco
      spazzata(t, 0.1, 'bandpass', 2400, 800, 0.8, 0.6, o, 0.001);                                       // lo scoppio di sabbia
      spazzata(t + 0.03, 0.22, 'lowpass', 1800, 500, 0.5, 0.12, o, 0.02);                                 // la nuvoletta che ricade
      if (Math.random() < 0.35) spazzata(t + rnd(0.06, 0.16), 0.02, 'bandpass', rnd(3000, 5200), 1, 2.5, 0.12, o);   // un sassolino
    },
    schiocco(t, { uscita, g = 1, pan = 0, lp = 0, eco = 0.04 }) {
      const o = catena(uscita, g, pan, lp, eco);
      spazzata(t, 0.012, 'bandpass', rnd(4200, 5600), 3800, 1.4, 0.6, o, 0.0005);                          // lo schiocco secco
      spazzata(t + 0.004, 0.07, 'bandpass', 6500, 1800, 1.1, 0.22, o, 0.002);                              // la frustata che scende
    },
  };
}
