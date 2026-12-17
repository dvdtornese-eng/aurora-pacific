// Aurora Squadron: Pacific 1942 — i suoni d'impatto più ricchi (16/12), sintetizzati a tempo reale (nessun file):
//  · lamiera(): un proiettile sulla lamiera del giocatore, con direzione: il «ping» risonante della pelle (due risonanze
//    che dipendono dal lato), una sventagliata di pannelli che vibrano e, più cupo, il colpo sulla struttura. Da dietro è
//    più scuro e smorzato, da davanti più netto; il pan segue il lato;
//  · grandine(): le schegge di un flak vicino che grandinano sulla lamiera: da 6 a 16 tic piccoli in mezzo secondo, che
//    calano di forza, con lo «sbuffo» di pressione che li precede;
//  · scricchiolio(g, cabina): la struttura sotto i 3,5 g tace, sopra comincia a lamentarsi (un gemito basso che vaga) e
//    sopra 5,5 g ogni tanto fa un colpo secco di rivetto; dalla cabina si sente più forte e più vicino;
//  · sirena(): la «tromba di Gerico» dei bombardieri in picchiata nemici: due seghe quasi uguali con tremolo, il tono sale
//    con la velocità di picchiata, Doppler vero, pan e filtro dall'aria; si spegne quando il tuffatore riprende quota.
const lim = (x, a, b) => Math.max(a, Math.min(b, x));
const rnd = (a, b) => a + Math.random() * (b - a);

export function creaImpatti(ctx, uscita) {
  const n = ctx.sampleRate * 2, bianco = ctx.createBuffer(1, n, ctx.sampleRate), d = bianco.getChannelData(0);
  for (let i = 0; i < n; i++) d[i] = Math.random() * 2 - 1;
  const porta = (p, v, tau) => p.setTargetAtTime(v, ctx.currentTime, tau);
  const sp = pan => { if (!ctx.createStereoPanner) return null; const p = ctx.createStereoPanner(); p.pan.value = lim(pan, -1, 1); return p; };
  const via = (nodo, pan) => { const p = sp(pan); if (p) { nodo.connect(p); p.connect(uscita); } else nodo.connect(uscita); };
  function rumore(t, dur, f, q, g, pan, tipo = 'bandpass', rate = 1) {
    const s = ctx.createBufferSource(); s.buffer = bianco; s.playbackRate.value = rate;
    const fl = ctx.createBiquadFilter(); fl.type = tipo; fl.frequency.value = f; fl.Q.value = q;
    const gn = ctx.createGain(); gn.gain.setValueAtTime(0.0001, t); gn.gain.linearRampToValueAtTime(g, t + 0.0012); gn.gain.exponentialRampToValueAtTime(0.0006, t + dur);
    s.connect(fl); fl.connect(gn); via(gn, pan); s.start(t, Math.random() * 1.5, dur + 0.05);
  }
  function risonanza(t, f, dur, g, pan) {   // una risonanza metallica: sinusoide che muore piano
    const o = ctx.createOscillator(); o.type = 'sine'; o.frequency.setValueAtTime(f * 1.03, t); o.frequency.exponentialRampToValueAtTime(f, t + 0.02);
    const gn = ctx.createGain(); gn.gain.setValueAtTime(g, t); gn.gain.exponentialRampToValueAtTime(0.0006, t + dur);
    o.connect(gn); via(gn, pan); o.start(t); o.stop(t + dur + 0.05);
  }

  // ---- il gemito della struttura (continuo) ----
  const gem = ctx.createOscillator(); gem.type = 'sawtooth'; gem.frequency.value = 95;
  const gemF = ctx.createBiquadFilter(); gemF.type = 'bandpass'; gemF.frequency.value = 330; gemF.Q.value = 7;
  const gemG = ctx.createGain(); gemG.gain.value = 0;
  gem.connect(gemF); gemF.connect(gemG); gemG.connect(uscita); gem.start(0);
  const vaga = ctx.createOscillator(); vaga.frequency.value = 0.37; const vagaG = ctx.createGain(); vagaG.gain.value = 22; vaga.connect(vagaG); vagaG.connect(gem.frequency); vaga.start(0);
  let prossimoRivetto = 0, gemT = 0;

  // ---- la sirena del tuffatore (continua) ----
  const si = [0, 1].map(k => { const o = ctx.createOscillator(); o.type = 'sawtooth'; o.frequency.value = 600; o.detune.value = k ? 9 : -9; return o; });
  const siF = ctx.createBiquadFilter(); siF.type = 'bandpass'; siF.frequency.value = 1100; siF.Q.value = 1.6;
  const siL = ctx.createBiquadFilter(); siL.type = 'lowpass'; siL.frequency.value = 18000;
  const siG = ctx.createGain(); siG.gain.value = 0;
  const trem = ctx.createOscillator(); trem.frequency.value = 7; const tremG = ctx.createGain(); tremG.gain.value = 0.25; trem.connect(tremG); tremG.connect(siG.gain);
  const siP = sp(0);
  for (const o of si) { o.connect(siF); o.start(0); }
  siF.connect(siL); siL.connect(siG); if (siP) { siG.connect(siP); siP.connect(uscita); } else siG.connect(uscita); trem.start(0);

  return {
    // pan -1..1 (da che parte arriva il colpo), dietro 0..1 (1 = da dietro: più cupo), forza 0..1
    lamiera(t, { pan = 0, dietro = 0, forza = 1 } = {}) {
      const lato = pan >= 0 ? 1 : -1, nitido = 1 - 0.6 * dietro;
      risonanza(t, rnd(1500, 2100) * (1 - 0.25 * dietro), 0.16, 0.22 * forza * nitido, pan);
      risonanza(t + 0.002, rnd(3100, 4200) * (1 - 0.3 * dietro), 0.07, 0.1 * forza * nitido, pan * 1.1);
      rumore(t, 0.035, 2600 * nitido + 400, 1.2, 0.28 * forza, pan);                       // il colpo secco
      rumore(t + 0.01, 0.12, 700, 1.4, 0.2 * forza, pan * 0.7, 'bandpass', 0.7);           // la struttura che sorda
      for (let i = 0; i < 4; i++) rumore(t + 0.03 + i * rnd(0.025, 0.05), 0.04, rnd(900, 2400), 3, 0.06 * forza * (1 - i * 0.18), pan * rnd(0.4, 0.9));   // i pannelli che vibrano
      risonanza(t, 84, 0.22, 0.28 * forza, pan * 0.4); void lato;
    },
    // le schegge di un flak vicino: n tic che calano; pan -1..1 dal lato del lampo; forza 0..1
    grandine(t, { pan = 0, forza = 1, n = 6 + Math.floor(Math.random() * 11) } = {}) {
      rumore(t, 0.12, 260, 0.6, 0.45 * forza, pan * 0.3, 'lowpass');                        // lo sbuffo di pressione
      for (let i = 0; i < n; i++) {
        const x = t + 0.05 + Math.pow(i / n, 1.4) * 0.55 + rnd(0, 0.03), f = 1 - (i / n) * 0.6;
        rumore(x, rnd(0.012, 0.03), rnd(2200, 6500), 2, 0.6 * forza * f * rnd(0.5, 1), pan + rnd(-0.35, 0.35));
        if (Math.random() < 0.3) risonanza(x, rnd(1800, 3400), 0.05, 0.06 * forza * f, pan);
      }
    },
    // il lamento della struttura: g = fattore di carico (1 = volo livellato)
    scricchiolio(g, cabina, dt = 1 / 60) {
      const t = ctx.currentTime, x = lim((g - 3.5) / 3, 0, 1);
      gemT += dt;
      porta(gemG.gain, 0.7 * x * x * (cabina ? 1.4 : 0.6), 0.15);
      porta(gemF.frequency, 260 + 260 * x + (cabina ? 0 : 60), 0.2);
      gemF.Q.value = 4 + 2.5 * Math.sin(gemT * 3.1);
      if (g > 5.5 && t >= prossimoRivetto) {   // un colpo secco di rivetto, ogni tanto
        prossimoRivetto = t + rnd(0.5, 1.8);
        const pan = rnd(-0.6, 0.6), tt = t + 0.01;
        rumore(tt, 0.03, rnd(1800, 3000), 2, 0.2 * (cabina ? 1.3 : 0.7), pan); risonanza(tt, rnd(700, 1100), 0.12, 0.1, pan);
      }
    },
    // un tuffatore nemico: vel m/s, dop = rapporto di Doppler (0,85..1,2), pan, volume 0..1 (att), aria = filtro; attiva=false la spegne
    sirena({ attiva = false, vel = 80, dop = 1, pan = 0, volume = 0, aria = 8000 } = {}) {
      // (17/12) un ululato (il tono sale e scende), non un tono fisso; più basso di prima
      const f = (420 + 3.4 * vel) * dop * (1 + 0.07 * Math.sin(ctx.currentTime * 5.5));
      for (const o of si) porta(o.frequency, f, 0.15);
      porta(siF.frequency, f * 1.6, 0.2);
      porta(siG.gain, attiva ? 0.3 * volume : 0, 0.25);
      porta(siL.frequency, aria, 0.15);
      if (siP) porta(siP.pan, pan, 0.1);
    },
    zitto() { porta(gemG.gain, 0, 0.2); porta(siG.gain, 0, 0.2); },
  };
}
