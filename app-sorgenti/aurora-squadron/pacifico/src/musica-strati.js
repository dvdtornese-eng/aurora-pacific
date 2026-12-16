// Aurora Squadron: Pacific 1942 — gli strati della musica (16/12): entrano sopra il brano quando arriva un ASSO o un BOSS.
// Musica originale in codice (Web Audio, niente file né licenze), come finale.js. Due strati, uno alla volta:
//  · asso: archi in tremolo su re-la che stringono, un battito sordo di timpano ogni 0,65 s (il cuore) e, ogni due battute,
//    un'ottava alta che sfiora: tensione, non rumore;
//  · boss: taiko pesanti in crome (grancassa grave + schiocco), un grappolo di ottoni bassi con il tritono (re-la-sol#) e
//    un colpo d'ottone ogni due battute: peso.
// strato(nome|null): entra o esce in circa 2 s; l'uscita va sotto il brano (colonna.js la manda al suo volume).
const hz = n => 440 * Math.pow(2, (n - 69) / 12);

export function creaStrati(ctx, destinazione) {
  const uscita = ctx.createGain(); uscita.gain.value = 0; uscita.connect(destinazione);
  const rumore = ctx.createBuffer(1, ctx.sampleRate, ctx.sampleRate);
  { const d = rumore.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1; }
  let nome = null, timer = 0, prossimo = 0, passo = 0, pad = null;

  function timpano(t, f0, forza, durata = 0.9) {
    const o = ctx.createOscillator(); o.type = 'sine';
    o.frequency.setValueAtTime(f0 * 1.5, t); o.frequency.exponentialRampToValueAtTime(f0, t + 0.09);
    const g = ctx.createGain(); g.gain.setValueAtTime(forza, t); g.gain.exponentialRampToValueAtTime(0.001, t + durata);
    o.connect(g); g.connect(uscita); o.start(t); o.stop(t + durata + 0.05);
  }
  function schiocco(t, forza) {
    const s = ctx.createBufferSource(); s.buffer = rumore;
    const f = ctx.createBiquadFilter(); f.type = 'bandpass'; f.frequency.value = 1800; f.Q.value = 0.8;
    const g = ctx.createGain(); g.gain.setValueAtTime(forza, t); g.gain.exponentialRampToValueAtTime(0.001, t + 0.12);
    s.connect(f); f.connect(g); g.connect(uscita); s.start(t, Math.random() * 0.8, 0.15);
  }
  function ottone(t, nota, durata, forza, aperto) {
    const f = ctx.createBiquadFilter(); f.type = 'lowpass'; f.Q.value = 1;
    f.frequency.setValueAtTime(aperto * 0.3, t); f.frequency.linearRampToValueAtTime(aperto, t + 0.1);
    const g = ctx.createGain(); g.gain.setValueAtTime(0.0001, t); g.gain.linearRampToValueAtTime(forza, t + 0.05); g.gain.setTargetAtTime(0.0001, t + durata, 0.2);
    f.connect(g); g.connect(uscita);
    for (let k = 0; k < 3; k++) { const o = ctx.createOscillator(); o.type = 'sawtooth'; o.frequency.value = hz(nota); o.detune.value = (k - 1) * 8; o.connect(f); o.start(t); o.stop(t + durata + 1); }
  }
  // il tappeto continuo (archi in tremolo, o grappolo di ottoni): nasce con lo strato e si spegne con lui
  function tappeto(note, tipo, aperto, forza, tremolo) {
    const g = ctx.createGain(); g.gain.value = forza; g.connect(uscita);
    const f = ctx.createBiquadFilter(); f.type = 'lowpass'; f.frequency.value = aperto; f.Q.value = 0.7; f.connect(g);
    const oscs = [];
    for (const n of note) for (let k = 0; k < 2; k++) { const o = ctx.createOscillator(); o.type = tipo; o.frequency.value = hz(n); o.detune.value = (k ? 6 : -6); o.connect(f); o.start(); oscs.push(o); }
    if (tremolo) {   // il tremolo degli archi: il volume trema 13 volte al secondo
      const l = ctx.createOscillator(); l.frequency.value = tremolo; const lg = ctx.createGain(); lg.gain.value = forza * 0.6; l.connect(lg); lg.connect(g.gain); l.start(); oscs.push(l);
    }
    return { fine() { g.gain.setTargetAtTime(0, ctx.currentTime, 0.5); setTimeout(() => { for (const o of oscs) try { o.stop(); } catch { /* già fermo */ } g.disconnect(); }, 2500); } };
  }
  function suonaPasso(t, p) {
    if (nome === 'asso') {
      const s = p % 4, battuta = Math.floor(p / 4);
      if (s === 0) timpano(t, 52, 0.55, 0.7);               // il battito: un colpo ogni 0,65 s
      if (s === 2) timpano(t, 52, 0.2, 0.4);               // e il mezzo battito
      if (s === 0 && battuta % 2 === 0) ottone(t, 86, 1.4, 0.022, 2600);   // un'ottava alta (re) che sfiora
    } else if (nome === 'boss') {
      const s = p % 8, battuta = Math.floor(p / 8);
      if (s === 0 || s === 3 || s === 4 || s === 6) { timpano(t, 44, s === 0 ? 1.4 : 1, 0.55); schiocco(t, s === 0 ? 0.4 : 0.25); }
      // il motivo del boss (riconoscibile): re-re-la-sol# / sol-sol#-la lunga, in ottoni bassi raddoppiati all'ottava, ogni due battute
      const M = battuta % 2 === 0 ? [[0, 2, 38], [3, 1, 38], [4, 2, 45], [6, 2, 44]] : [[0, 3, 43], [3, 1, 44], [4, 4, 45]];
      for (const [i, d, n] of M) if (i === s) { ottone(t, n, d * PASSO.boss * 0.95, 0.16, 1900); ottone(t, n + 12, d * PASSO.boss * 0.95, 0.09, 2300); }
    }
  }
  const PASSO = { asso: 0.325, boss: 0.3 };   // un ottavo: asso a 92 BPM, boss a 100
  function pianifica() {
    while (nome && prossimo < ctx.currentTime + 0.2) { suonaPasso(prossimo, passo++); prossimo += PASSO[nome]; }
  }
  return {
    nome: () => nome,
    // 'asso', 'boss' o null; `livello` 0..1 (il volume della musica, deciso da colonna.js)
    strato(quale, livello = 1) {
      if (quale === nome) { if (nome) uscita.gain.setTargetAtTime(livello, ctx.currentTime, 0.3); return; }
      if (pad) { pad.fine(); pad = null; }
      clearInterval(timer); nome = quale; passo = 0;
      if (!nome) { uscita.gain.setTargetAtTime(0, ctx.currentTime, 0.6); return; }
      prossimo = ctx.currentTime + 0.1;
      pad = nome === 'asso' ? tappeto([50, 57, 62], 'sawtooth', 1100, 0.06, 13) : tappeto([38, 45, 44], 'sawtooth', 800, 0.12, 0);
      uscita.gain.cancelScheduledValues(ctx.currentTime); uscita.gain.setTargetAtTime(livello, ctx.currentTime, 0.8);
      timer = setInterval(pianifica, 50); pianifica();
    },
    livello(l) { if (nome) uscita.gain.setTargetAtTime(l, ctx.currentTime, 0.1); },
  };
}
