// Aurora Squadron: Pacific 1942 — l'ARIA (17/12, «suoni ancora da migliorare»), tutta in codice:
//   · buffet(): la turbolenza del vento sul corpo dell'aereo. Rumore (mai un tono) in due bande, una cupa (70-250 Hz, il pugno
//     d'aria sulla fusoliera) e una media (350-1100 Hz, il fruscio sulle ali), il cui volume ondeggia a caso, a ondate lente
//     e a scosse veloci. Cresce con la velocità, in picchiata, con gli alti g e a salute bassa; più forte in cabina (si sente
//     la struttura), più sibilante fuori;
//   · stanza(): la cabina è una scatola piccola: un riverbero cortissimo e scuro (90 ms) sul mix che si apre in cabina e si
//     chiude fuori, dove c'è solo l'aria aperta (l'eco lunga degli scoppi la fa peso.js);
//   · onda(): l'onda d'urto di uno scoppio vicino: un colpo di pressione grave che schiaccia, il soffio d'aria che lo segue e,
//     più tardi, il rimbalzo secco sul mare (l'eco corta di una superficie piana).
// Nessun oscillatore a frequenza fissa: il rumore filtrato non può fischiare (vedi 0dbed0b, il fischio tipo Larsen).

export function creaAria(ctx, mix, caldo) {
  const n = Math.floor(ctx.sampleRate * 2), bianco = ctx.createBuffer(1, n, ctx.sampleRate), d = bianco.getChannelData(0);
  for (let i = 0; i < n; i++) d[i] = Math.random() * 2 - 1;
  const rnd = (a, b) => a + Math.random() * (b - a);
  const lim = (x, a, b) => Math.max(a, Math.min(b, x));

  // ---- il buffet (continuo) ----
  const banda = (tipo, f, q) => {
    const s = ctx.createBufferSource(); s.buffer = bianco; s.loop = true;
    const fl = ctx.createBiquadFilter(); fl.type = tipo; fl.frequency.value = f; fl.Q.value = q;
    const g = ctx.createGain(); g.gain.value = 0;
    s.connect(fl); fl.connect(g); g.connect(mix); s.start(0, Math.random());
    return { fl, g };
  };
  const cupo = banda('bandpass', 140, 0.7), medio = banda('bandpass', 640, 0.6);
  let prossima = 0, ondata = 0.5, scossa = 0.5;

  // ---- la stanza di cabina ----
  const SR = ctx.sampleRate, nr = Math.ceil(0.11 * SR), ir = ctx.createBuffer(2, nr, SR);
  for (let c = 0; c < 2; c++) {
    const x = ir.getChannelData(c); let y = 0;
    for (let i = 0; i < nr; i++) { const t = i / SR; y += (0.55 - 3 * t) * ((Math.random() * 2 - 1) - y); x[i] = y * Math.exp(-t * 38) * (t < 0.004 ? t / 0.004 : 1); }
    for (const [t, a] of [[0.0031, 0.5], [0.0047, 0.36], [0.0069, 0.28]]) x[Math.floor((t + c * 0.0006) * SR)] += a;   // le prime riflessioni sul vetro e sulla lamiera
  }
  const conv = ctx.createConvolver(); conv.buffer = ir;
  const stanzaG = ctx.createGain(); stanzaG.gain.value = 0;
  mix.connect(conv); conv.connect(stanzaG); stanzaG.connect(caldo);

  return {
    // vel in m/s, giu 0..1 (picchiata), g carico (1 = livellato), salute 0..100, cabina, acceso
    buffet({ vel = 0, giu = 0, g = 1, salute = 100, cabina = false, acceso = true } = {}) {
      const t = ctx.currentTime, v = lim(vel / 160, 0, 1.4);
      if (t >= prossima) {   // le ondate (lente) e le scosse (veloci) cambiano a caso: ogni 0,12-0,35 s un nuovo bersaglio
        prossima = t + rnd(0.12, 0.35);
        ondata = lim(ondata + rnd(-0.35, 0.35), 0.1, 1); scossa = Math.random() < 0.25 ? rnd(0.6, 1) : rnd(0.1, 0.5);
      }
      const carico = lim((g - 3) / 4, 0, 1), danno = lim((70 - salute) / 70, 0, 1);
      const forza = acceso ? lim(0.1 * v * v + 0.55 * giu * v + 0.5 * carico + 0.35 * danno, 0, 1.2) : 0;
      const k = forza * forza;
      cupo.g.gain.setTargetAtTime(0.17 * k * (0.35 + 0.65 * ondata) * (cabina ? 1.35 : 0.8), t, 0.06);
      cupo.fl.frequency.setTargetAtTime(110 + 140 * scossa, t, 0.1);
      medio.g.gain.setTargetAtTime(0.1 * k * (0.2 + 0.8 * scossa) * (cabina ? 0.7 : 1.1), t, 0.04);
      medio.fl.frequency.setTargetAtTime(420 + 650 * ondata + 300 * v, t, 0.1);
    },
    stanza(cabina) { stanzaG.gain.setTargetAtTime(cabina ? 0.22 : 0, ctx.currentTime, 0.12); },
    // forza 0..1.5 (vicinanza × taglia), q = istante, pan -1..1, uscita dove mandare (il mix)
    onda(q, { forza = 1, pan = 0 } = {}) {
      const dest = ctx.createGain(); dest.gain.value = 1;
      let nodo = dest;
      if (ctx.createStereoPanner) { const p = ctx.createStereoPanner(); p.pan.value = lim(pan, -1, 1) * 0.4; dest.connect(p); nodo = p; }
      nodo.connect(mix);
      const rum = (t, dur, tipo, f0, f1, v, att) => {
        const s = ctx.createBufferSource(); s.buffer = bianco; s.loop = true;
        const fl = ctx.createBiquadFilter(); fl.type = tipo; fl.frequency.setValueAtTime(f0, t); fl.frequency.exponentialRampToValueAtTime(f1, t + dur); fl.Q.value = 0.6;
        const g = ctx.createGain(); g.gain.setValueAtTime(0.0001, t); g.gain.linearRampToValueAtTime(v, t + att); g.gain.exponentialRampToValueAtTime(0.0005, t + dur);
        s.connect(fl); fl.connect(g); g.connect(dest); s.start(t, Math.random(), dur + 0.05);
      };
      const f = lim(forza, 0, 1.5);
      rum(q, 0.22, 'lowpass', 220, 50, 0.6 * f, 0.004);                    // il colpo di pressione: schiaccia
      rum(q + 0.05, 0.55, 'bandpass', 900, 180, 0.28 * f, 0.05);           // il soffio d'aria che segue
      rum(q + rnd(0.28, 0.5), 0.16, 'bandpass', 1700, 600, 0.12 * f, 0.004);   // il rimbalzo secco sul mare
    },
  };
}
