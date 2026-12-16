// Aurora Squadron: Pacific 1942 — il PESO dei suoni (16/12, «audio a livello tripla A»).
//
// Le registrazioni (Pixabay, Freesound) danno la cresta e il timbro, ma da sole suonano sottili: uno scoppio vero ha sotto
// un tonfo che si sente nello sterno, sopra una coda di pezzi che ricadono, e dentro una stanza (l'aria, il mare, le
// nuvole) che lo fa rimbombare. Qui si aggiungono, a tempo reale e senza altri file da scaricare:
//   · tonfo(): un colpo grave (una sinusoide che scende di tono), il «pugno» di uno sparo o di uno scoppio;
//   · detriti(): una pioggia di schegge e crepitii che ricade dopo lo scoppio (un buffer generato una volta sola);
//   · schegge(): il sibilo breve dei pezzi di lamiera che passano;
//   · l'eco: un riverbero di convoluzione (risposta generata: rumore che decade e si scurisce) a cui ogni suono può
//     mandare una parte di sé; lo scoppio lontano ne ha di più, quello vicino quasi niente;
//   · calore(): una saturazione dolce sul mix (tanh) e una spalla di bassi, che danno densità senza alzare i picchi.
// Niente Math.random in rendering (le prove, strumenti/prova-audio.mjs, danno lo stesso suono con lo stesso seme: il caso
// viene da Math.random, che la prova rimpiazza con il suo generatore).

const SR_BUF = 32000;

// un generatore di rumore bianco in un buffer
function rumore(ctx, secondi) {
  const b = ctx.createBuffer(1, Math.ceil(secondi * SR_BUF), SR_BUF);
  const d = b.getChannelData(0);
  for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;
  return b;
}

// la risposta all'impulso del riverbero: stereo, `secondi` di rumore che decade (e si scurisce: un passa-basso a un polo
// che si chiude col tempo), con 12 ms di attesa davanti. Destra e sinistra diverse: l'eco si apre in larghezza
function rispostaEco(ctx, secondi) {
  const SR = ctx.sampleRate;       // il convolutore vuole la frequenza del contesto
  const n = Math.ceil(secondi * SR), b = ctx.createBuffer(2, n, SR);
  for (let c = 0; c < 2; c++) {
    const d = b.getChannelData(c); let y = 0;
    const pre = Math.floor(0.012 * SR);
    for (let i = pre; i < n; i++) {
      const t = (i - pre) / SR;
      const k = 0.16 + 0.8 * Math.exp(-t * 1.9);       // coefficiente del polo: bassa col tempo = più scuro
      y += k * ((Math.random() * 2 - 1) - y);
      d[i] = y * Math.exp(-t * 2.9) * (t < 0.03 ? t / 0.03 : 1);
    }
  }
  return b;
}

// la pioggia di detriti: rumore passa-banda che decade più piano di uno scoppio, con piccoli «tac» sparsi che si
// diradano (pezzi di lamiera, terra, acqua che ricadono). `secondi` di coda
function bufferDetriti(ctx, secondi) {
  const n = Math.ceil(secondi * SR_BUF), b = ctx.createBuffer(1, n, SR_BUF), d = b.getChannelData(0);
  let y = 0, z = 0;
  for (let i = 0; i < n; i++) {
    const t = i / SR_BUF;
    const bianco = Math.random() * 2 - 1;
    y += 0.34 * (bianco - y);              // passa-basso (circa 2 kHz)
    z += 0.02 * (y - z);                   // e togli i gravissimi: resta la banda 150–2000 Hz
    d[i] = (y - z) * 0.9 * Math.exp(-t * 2.4) * Math.min(1, t / 0.02);
  }
  // i «tac»: un impulso corto, più rado col tempo
  let t = 0.05;
  while (t < secondi - 0.05) {
    const i0 = Math.floor(t * SR_BUF), a = (0.35 + Math.random() * 0.65) * Math.exp(-t * 1.5), f = 0.25 + Math.random() * 0.5;
    for (let k = 0; k < 90; k++) d[i0 + k] += (Math.random() * 2 - 1) * a * Math.exp(-k * f * 0.18) * 0.9;
    t += 0.012 + Math.random() * 0.03 * (1 + t * 3);
  }
  // fine dolce
  const f = Math.floor(0.12 * SR_BUF);
  for (let i = 0; i < f; i++) d[n - 1 - i] *= i / f;
  return b;
}

// la curva della saturazione: tanh(k·x)/k (nei piccoli segnali guadagno 1, sui picchi si ammorbidisce)
function curvaCalore(k) {
  const n = 2048, c = new Float32Array(n);
  for (let i = 0; i < n; i++) { const x = (i / (n - 1)) * 2 - 1; c[i] = Math.tanh(k * x) / k; }
  return c;
}

// ctx: il contesto; uscita: dove vanno l'eco e i suoni di peso (il mix del gioco)
export function creaPeso(ctx, uscita) {
  const bianco = rumore(ctx, 1.5);
  const detritiBuf = bufferDetriti(ctx, 2.4);

  // l'eco: entrata → riverbero → ritorno (scurito un po') → uscita
  const entrata = ctx.createGain(); entrata.gain.value = 1;
  const conv = ctx.createConvolver(); conv.normalize = true; conv.buffer = rispostaEco(ctx, 2.2);
  const ritorno = ctx.createGain(); ritorno.gain.value = 0.55;
  const scuro = ctx.createBiquadFilter(); scuro.type = 'lowpass'; scuro.frequency.value = 5200; scuro.Q.value = 0.4;
  entrata.connect(conv); conv.connect(scuro); scuro.connect(ritorno); ritorno.connect(uscita);

  // un nodo che manda una parte di sé all'eco
  const mandaAllEco = (nodo, quanto) => {
    if (!(quanto > 0.005)) return;
    const s = ctx.createGain(); s.gain.value = quanto; nodo.connect(s); s.connect(entrata);
  };

  // un suono di una sorgente con inviluppo: sorgente → (filtro) → volume (A, D) → pan → uscita (+ eco)
  function chiudi(src, t, durata, { g, pan = 0, eco = 0, filtro = null, attacco = 0.002, dest = uscita }) {
    let nodo = src;
    if (filtro) { const f = ctx.createBiquadFilter(); f.type = filtro.tipo; f.frequency.value = filtro.f; f.Q.value = filtro.q ?? 0.7; nodo.connect(f); nodo = f; }
    const gn = ctx.createGain();
    gn.gain.setValueAtTime(0.0001, t);
    gn.gain.linearRampToValueAtTime(g, t + attacco);
    gn.gain.setTargetAtTime(0, t + attacco, durata / 4.2);      // cala in ~durata
    nodo.connect(gn); nodo = gn;
    if (ctx.createStereoPanner && pan) { const p = ctx.createStereoPanner(); p.pan.value = Math.max(-1, Math.min(1, pan)); nodo.connect(p); nodo = p; }
    nodo.connect(dest); mandaAllEco(nodo, eco);
  }

  return {
    entrata, mandaAllEco,

    // il tonfo: una sinusoide che scende da f0 a f1 Hz in `dur` s (più un attimo di seconda armonica: si sente anche
    // dagli altoparlanti piccoli del telefono, che sotto i 100 Hz non suonano)
    tonfo(t, { f0 = 80, f1 = 30, dur = 0.5, g = 0.5, pan = 0, eco = 0, armonica = 0.35 }) {
      const o = ctx.createOscillator(); o.type = 'sine';
      o.frequency.setValueAtTime(f0, t); o.frequency.exponentialRampToValueAtTime(Math.max(10, f1), t + dur * 0.8);
      chiudi(o, t, dur, { g, pan, eco });
      o.start(t); o.stop(t + dur * 1.6 + 0.1);
      if (armonica > 0) {
        const o2 = ctx.createOscillator(); o2.type = 'triangle';
        o2.frequency.setValueAtTime(f0 * 2, t); o2.frequency.exponentialRampToValueAtTime(Math.max(20, f1 * 2), t + dur * 0.6);
        chiudi(o2, t, dur * 0.55, { g: g * armonica, pan, eco });
        o2.start(t); o2.stop(t + dur + 0.1);
      }
    },

    // lo schiocco secco all'attacco: un breve scoppio di rumore passa-banda (la «cresta» che si sente nel petto e nelle orecchie)
    schiocco(t, { f = 1800, q = 0.8, dur = 0.04, g = 0.3, pan = 0, eco = 0 }) {
      const s = ctx.createBufferSource(); s.buffer = bianco; s.playbackRate.value = 1;
      chiudi(s, t, dur, { g, pan, eco, filtro: { tipo: 'bandpass', f, q }, attacco: 0.0008 });
      s.start(t, Math.random() * 1.0, dur * 3 + 0.05);
    },

    // la pioggia di detriti dopo lo scoppio: parte da `t`, dura `dur` s (al massimo 2,3), a tono `rate`
    detriti(t, { dur = 1.4, g = 0.3, pan = 0, eco = 0.3, rate = 1, lp = 4000 }) {
      const s = ctx.createBufferSource(); s.buffer = detritiBuf; s.playbackRate.value = rate;
      const f = ctx.createBiquadFilter(); f.type = 'lowpass'; f.frequency.value = lp; f.Q.value = 0.5;
      const gn = ctx.createGain(); gn.gain.setValueAtTime(g, t); gn.gain.setTargetAtTime(0, t + dur * 0.55, dur * 0.18);
      s.connect(f); f.connect(gn);
      let nodo = gn;
      if (ctx.createStereoPanner && pan) { const p = ctx.createStereoPanner(); p.pan.value = Math.max(-1, Math.min(1, pan)); nodo.connect(p); nodo = p; }
      nodo.connect(uscita); mandaAllEco(nodo, eco);
      s.start(t, 0, Math.min(dur * rate, 2.3)); 
    },

    // il sibilo breve di una scheggia che passa: rumore passa-banda che scende di tono
    schegge(t, { g = 0.12, pan = 0, f0 = 5200, f1 = 1500, dur = 0.22, eco = 0.1 }) {
      const s = ctx.createBufferSource(); s.buffer = bianco;
      const f = ctx.createBiquadFilter(); f.type = 'bandpass'; f.Q.value = 3.5;
      f.frequency.setValueAtTime(f0, t); f.frequency.exponentialRampToValueAtTime(f1, t + dur);
      const gn = ctx.createGain(); gn.gain.setValueAtTime(0.0001, t); gn.gain.linearRampToValueAtTime(g, t + 0.01); gn.gain.setTargetAtTime(0, t + 0.02, dur / 3.5);
      s.connect(f); f.connect(gn);
      let nodo = gn;
      if (ctx.createStereoPanner && pan) { const p = ctx.createStereoPanner(); p.pan.value = Math.max(-1, Math.min(1, pan)); nodo.connect(p); nodo = p; }
      nodo.connect(uscita); mandaAllEco(nodo, eco);
      s.start(t, Math.random() * 1.0, dur * 2 + 0.1);
    },

    // la catena del mix: una spalla di bassi, poi la saturazione dolce. Prende l'ingresso e torna l'uscita
    calore(ctx2, dentro, fuori) {
      const spalla = ctx2.createBiquadFilter(); spalla.type = 'lowshelf'; spalla.frequency.value = 110; spalla.gain.value = 3;
      const presenza = ctx2.createBiquadFilter(); presenza.type = 'peaking'; presenza.frequency.value = 2400; presenza.Q.value = 0.7; presenza.gain.value = 1.2;
      const sat = ctx2.createWaveShaper(); sat.curve = curvaCalore(1.35); sat.oversample = '2x';
      dentro.connect(spalla); spalla.connect(presenza); presenza.connect(sat); sat.connect(fuori);
    },
  };
}
