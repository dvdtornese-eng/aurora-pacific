// Aurora Squadron: Pacific 1942 — gli ambienti sonori dei teatri (16/12): gabbiani vicino alle isole e alla barriera,
// la giungla (uccelli e insetti) sulle isole del teatro vulcanico, il vento in quota. Tutto sintetizzato a tempo reale
// (nessun file, nessuna licenza); audio/gioco.js calcola i livelli (vicinanza della terra, quota, notte) e li passa qui.
//   · gabbiani: grido (sega con vibrato nel passa-banda che scende da 1,9 a 1,4 kHz) in serie di 2-4, a distanze irregolari;
//   · uccelli: cinguettii veloci a più note e il fischio a due toni della giungla; di notte tacciono;
//   · insetti: di giorno le cicale (rumore a 4-5 kHz che pulsa a 40 Hz), di notte i grilli (un tono a 4,4 kHz a raffiche);
//   · vento in quota: un lamento di rumore passa-banda che gira piano di tono e sale da 500 m a 2500 m (da dentro la cabina è più cupo).
// Le dissolvenze in base alla quota le decide gioco.js (gabbiani fino a 500 m, uccelli fino a 350 m, insetti fino a 180 m).
const lim = (x, a, b) => Math.max(a, Math.min(b, x));
const rnd = (a, b) => a + Math.random() * (b - a);

export function creaTeatri(ctx, uscita) {
  const n = Math.ceil(ctx.sampleRate * 3), bianco = ctx.createBuffer(1, n, ctx.sampleRate), d = bianco.getChannelData(0);
  for (let i = 0; i < n; i++) d[i] = Math.random() * 2 - 1;
  const porta = (p, v, tau) => p.setTargetAtTime(v, ctx.currentTime, tau);
  const panner = p => { if (!ctx.createStereoPanner) return null; const s = ctx.createStereoPanner(); s.pan.value = p; return s; };
  const collega = (nodo, pan) => { const s = panner(pan); if (s) { nodo.connect(s); s.connect(uscita); } else nodo.connect(uscita); };

  // ---- continui: cicale, grilli, vento in quota ----
  function rumoreFiltrato(f, q, tipo = 'bandpass') {
    const s = ctx.createBufferSource(); s.buffer = bianco; s.loop = true;
    const b = ctx.createBiquadFilter(); b.type = tipo; b.frequency.value = f; b.Q.value = q;
    const g = ctx.createGain(); g.gain.value = 0;
    s.connect(b); b.connect(g); s.start(0, Math.random() * 2);
    return { s, b, g };
  }
  // le cicale: due bande di rumore, il volume pulsa a 38 e 46 Hz (la «raspa»), con una lenta ondata sopra
  const cicale = [[4300, 7, 38], [5600, 8, 46]].map(([f, q, hz]) => {
    const r = rumoreFiltrato(f, q), m = ctx.createGain(); m.gain.value = 0.5;
    const o = ctx.createOscillator(); o.type = 'square'; o.frequency.value = hz; const og = ctx.createGain(); og.gain.value = 0.5; o.connect(og); og.connect(m.gain);
    r.g.disconnect(); r.b.disconnect(); r.b.connect(m); m.connect(r.g); r.g.connect(uscita); o.start(0);
    return r;
  });
  const ondata = ctx.createOscillator(); ondata.frequency.value = 0.13; const ondataG = ctx.createGain(); ondataG.gain.value = 0.25;
  ondata.connect(ondataG); ondata.start(0);
  // i grilli: un tono a 4,4 kHz che si accende a raffiche di 5 al secondo
  const grillo = ctx.createOscillator(); grillo.type = 'sine'; grillo.frequency.value = 4400;
  const grilloG = ctx.createGain(); grilloG.gain.value = 0;
  const raffica = ctx.createOscillator(); raffica.type = 'square'; raffica.frequency.value = 5.2; const rg = ctx.createGain(); rg.gain.value = 0.5;
  const rm = ctx.createGain(); rm.gain.value = 0.5; raffica.connect(rg); rg.connect(rm.gain);
  grillo.connect(rm); rm.connect(grilloG); grilloG.connect(uscita); grillo.start(0); raffica.start(0);
  // il vento in quota: banda larga e bassa (400-900 Hz) con ondate lente, e un filo più acuto
  const vento = rumoreFiltrato(520, 0.8), ventoAcuto = rumoreFiltrato(1900, 1.6);
  vento.g.connect(uscita); ventoAcuto.g.connect(uscita);
  const girovento = ctx.createOscillator(); girovento.frequency.value = 0.09; const gvG = ctx.createGain(); gvG.gain.value = 180; girovento.connect(gvG); gvG.connect(vento.b.frequency); girovento.start(0);

  // ---- a eventi: gabbiani e uccelli, pianificati un po' avanti ----
  function gabbiano(t, forza, pan) {
    const durata = rnd(0.28, 0.5), f0 = rnd(1700, 2100);
    const o = ctx.createOscillator(); o.type = 'sawtooth'; o.frequency.setValueAtTime(f0, t); o.frequency.linearRampToValueAtTime(f0 * 0.72, t + durata);
    const v = ctx.createOscillator(); v.frequency.value = rnd(28, 40); const vg = ctx.createGain(); vg.gain.value = f0 * 0.06; v.connect(vg); vg.connect(o.frequency);
    const f = ctx.createBiquadFilter(); f.type = 'bandpass'; f.frequency.value = f0 * 1.1; f.Q.value = 3;
    const g = ctx.createGain(); g.gain.setValueAtTime(0.0001, t); g.gain.linearRampToValueAtTime(0.17 * forza, t + 0.05); g.gain.setTargetAtTime(0.0001, t + durata * 0.7, 0.08);
    o.connect(f); f.connect(g); collega(g, pan); o.start(t); v.start(t); o.stop(t + durata + 0.4); v.stop(t + durata + 0.4);
  }
  function uccello(t, forza, pan, giungla) {
    const tipo = giungla && Math.random() < 0.5 ? 'fischio' : 'trillo';
    const g = ctx.createGain(); g.gain.value = 0; collega(g, pan);
    if (tipo === 'fischio') {   // due toni che salgono e scendono, tropicale: «u-i-u»
      const base = rnd(1100, 1700), note = [[base, base * 1.5], [base * 1.5, base * 1.2], [base * 1.2, base * 0.9]];
      let x = t;
      for (const [a, b] of note) {
        const o = ctx.createOscillator(); o.type = 'sine'; o.frequency.setValueAtTime(a, x); o.frequency.linearRampToValueAtTime(b, x + 0.13);
        const gg = ctx.createGain(); gg.gain.setValueAtTime(0.0001, x); gg.gain.linearRampToValueAtTime(0.13 * forza, x + 0.03); gg.gain.setTargetAtTime(0.0001, x + 0.1, 0.03);
        o.connect(gg); gg.connect(g); g.gain.value = 1; o.start(x); o.stop(x + 0.3); x += 0.15;
      }
    } else {   // trillo: 3-8 note brevi e acute con piccoli salti
      const k = 3 + Math.floor(Math.random() * 6), base = rnd(2600, 4600);
      let x = t;
      for (let i = 0; i < k; i++) {
        const o = ctx.createOscillator(); o.type = 'sine'; const f = base * (1 + 0.12 * Math.sin(i * 1.7)) * (1 + 0.1 * (i % 2));
        o.frequency.setValueAtTime(f, x); o.frequency.exponentialRampToValueAtTime(f * rnd(0.75, 1.3), x + 0.05);
        const gg = ctx.createGain(); gg.gain.setValueAtTime(0.0001, x); gg.gain.linearRampToValueAtTime(0.06 * forza, x + 0.008); gg.gain.exponentialRampToValueAtTime(0.0005, x + 0.06);
        o.connect(gg); gg.connect(g); g.gain.value = 1; o.start(x); o.stop(x + 0.1); x += rnd(0.07, 0.11);
      }
    }
  }
  let prossimoGabbiano = 0, prossimoUccello = 0;
  const stato = { gabbiani: 0, uccelli: 0, giungla: false };

  return {
    // livelli 0..1: gabbiani, uccelli, insetti (la giungla ne ha più delle altre isole), notte (grilli al posto di cicale e uccelli),
    // vento (quota) e cabina (da dentro più cupo)
    aggiorna({ gabbiani = 0, uccelli = 0, insetti = 0, giungla = false, notte = false, vento: vq = 0, cabina = false, tempesta = 0 } = {}) {
      const t = ctx.currentTime, tt = 1 - 0.7 * lim(tempesta, 0, 1);   // sotto la tempesta gli animali tacciono
      stato.gabbiani = gabbiani * tt; stato.uccelli = notte ? 0 : uccelli * tt; stato.giungla = giungla;
      for (const c of cicale) porta(c.g.gain, notte ? 0 : 0.28 * insetti * tt, 0.5);
      porta(grilloG.gain, notte ? 0.018 * insetti * tt : 0, 0.5);
      porta(vento.g.gain, 0.34 * vq * vq, 0.6); porta(ventoAcuto.g.gain, 0.06 * vq * vq * vq, 0.6);
      porta(vento.b.frequency, (cabina ? 380 : 520) + 220 * vq, 0.5);
      porta(ventoAcuto.b.frequency, cabina ? 1400 : 1900 + 700 * vq, 0.5);
      if (stato.gabbiani > 0.03 && t >= prossimoGabbiano) {
        const k = 2 + Math.floor(Math.random() * 3), pan = rnd(-0.8, 0.8);
        for (let i = 0; i < k; i++) gabbiano(t + 0.05 + i * rnd(0.42, 0.6), stato.gabbiani, pan);
        prossimoGabbiano = t + rnd(3.5, 9) / (0.4 + stato.gabbiani);
      }
      if (stato.uccelli > 0.03 && t >= prossimoUccello) {
        uccello(t + 0.05, stato.uccelli, rnd(-0.9, 0.9), stato.giungla);
        prossimoUccello = t + rnd(0.7, 3) / (0.3 + stato.uccelli * (stato.giungla ? 1.6 : 1));
      }
    },
    zitto() { for (const c of cicale) porta(c.g.gain, 0, 0.3); porta(grilloG.gain, 0, 0.3); porta(vento.g.gain, 0, 0.3); porta(ventoAcuto.g.gain, 0, 0.3); stato.gabbiani = stato.uccelli = 0; },
  };
}
