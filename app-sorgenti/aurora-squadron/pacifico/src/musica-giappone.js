// Aurora Squadron: Pacific 1942 — la musica del menu dalla parte del Giappone (16/12).
// Originale, in codice (Web Audio: nessun file, nessuna licenza). Scala hirajoshi su re (re mi fa la sib), un koto che
// pizzica un motivo lento che ritorna sul re, un flauto di bambù (suono con fiato) sulle note lunghe e un taiko sordo ogni
// quattro tempi. 60 BPM, giro di 8 battute che si ripete con piccole varianti (sempre uguali tra una partita e l'altra:
// un generatore a semi). Stesso volume del resto dei brani del menu: lo decide colonna.js.
const hz = n => 440 * Math.pow(2, (n - 69) / 12);
const SCALA = [62, 64, 65, 69, 70];            // re mi fa la sib
const nota = (g, ottava = 0) => SCALA[g % 5] + 12 * (Math.floor(g / 5) + ottava);
// il motivo: gradi della scala per ottavo, null = pausa (una battuta = 8 ottavi)
const MOTIVO = [
  [0, null, 2, null, 3, null, 2, null], [1, null, 0, null, null, null, null, null],
  [0, null, 2, 3, 5, null, 3, null], [2, null, 1, null, 0, null, null, null],
  [3, null, 5, null, 6, null, 5, null], [3, null, 2, null, 1, null, 0, null],
  [0, null, 2, null, 3, null, 4, null], [2, null, 0, null, null, null, null, null],
];
const FLAUTO = [[0, 8, 5], [0, 4, 3], [4, 4, 2], [0, 8, 6], [0, 8, 3], [0, 4, 2], [4, 4, 1], [0, 8, 0]];   // per battuta: [inizio, durata, grado] (un solo gruppo)
const OTTAVO = 0.5;

export function creaGiappone(ctx, destinazione) {
  const uscita = ctx.createGain(); uscita.gain.value = 0.73; uscita.connect(destinazione);   // 0,73 = −2,7 dB: stesso volume dei brani del menu (misurato in gioco)
  const sala = ctx.createConvolver();
  { const n = Math.floor(ctx.sampleRate * 2.6), b = ctx.createBuffer(2, n, ctx.sampleRate);
    for (let c = 0; c < 2; c++) { const d = b.getChannelData(c); for (let i = 0; i < n; i++) d[i] = (Math.random() * 2 - 1) * Math.pow(1 - i / n, 2.6); }
    sala.buffer = b; }
  const eco = ctx.createGain(); eco.gain.value = 0.45; eco.connect(sala); sala.connect(uscita);
  const verso = n => { n.connect(uscita); n.connect(eco); };
  const rumore = ctx.createBuffer(1, ctx.sampleRate, ctx.sampleRate);
  { const d = rumore.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1; }

  function koto(t, n, forza) {   // corda pizzicata: attacco secco, due armoniche che decadono, un filo di scatto
    const f0 = hz(n);
    for (const [k, v, d] of [[1, 1, 1.6], [2, 0.35, 0.9], [3, 0.12, 0.5]]) {
      const o = ctx.createOscillator(); o.type = k === 1 ? 'triangle' : 'sine'; o.frequency.setValueAtTime(f0 * k * 1.012, t); o.frequency.exponentialRampToValueAtTime(f0 * k, t + 0.05);
      const g = ctx.createGain(); g.gain.setValueAtTime(forza * v * 0.16, t); g.gain.exponentialRampToValueAtTime(0.0008, t + d);
      o.connect(g); verso(g); o.start(t); o.stop(t + d + 0.05);
    }
    const s = ctx.createBufferSource(); s.buffer = rumore; const f = ctx.createBiquadFilter(); f.type = 'bandpass'; f.frequency.value = 3200; f.Q.value = 2;
    const g = ctx.createGain(); g.gain.setValueAtTime(forza * 0.05, t); g.gain.exponentialRampToValueAtTime(0.001, t + 0.03);
    s.connect(f); f.connect(g); verso(g); s.start(t, Math.random() * 0.8, 0.05);
  }
  function flauto(t, n, durata, forza) {   // sinusoide con vibrato lento e fiato (rumore filtrato) all'attacco
    const o = ctx.createOscillator(); o.type = 'sine'; o.frequency.value = hz(n);
    const l = ctx.createOscillator(); l.frequency.value = 4.6; const lg = ctx.createGain(); lg.gain.value = hz(n) * 0.006; l.connect(lg); lg.connect(o.frequency);
    const g = ctx.createGain(); g.gain.setValueAtTime(0.0001, t); g.gain.linearRampToValueAtTime(forza * 0.11, t + 0.35); g.gain.setTargetAtTime(0.0001, t + durata, 0.35);
    o.connect(g); verso(g); o.start(t); l.start(t); o.stop(t + durata + 2); l.stop(t + durata + 2);
    const s = ctx.createBufferSource(); s.buffer = rumore; s.loop = true;
    const f = ctx.createBiquadFilter(); f.type = 'bandpass'; f.frequency.value = hz(n) * 2; f.Q.value = 5;
    const gs = ctx.createGain(); gs.gain.setValueAtTime(0.0001, t); gs.gain.linearRampToValueAtTime(forza * 0.05, t + 0.2); gs.gain.setTargetAtTime(0.0001, t + durata, 0.3);
    s.connect(f); f.connect(gs); verso(gs); s.start(t); s.stop(t + durata + 2);
  }
  function taiko(t, forza) {
    const o = ctx.createOscillator(); o.type = 'sine'; o.frequency.setValueAtTime(95, t); o.frequency.exponentialRampToValueAtTime(48, t + 0.25);
    const g = ctx.createGain(); g.gain.setValueAtTime(forza * 0.6, t); g.gain.exponentialRampToValueAtTime(0.001, t + 1.2);
    o.connect(g); verso(g); o.start(t); o.stop(t + 1.3);
  }
  let acceso = false, timer = 0, prossimo = 0, passo = 0, volume = 0;
  function suonaPasso(t, p) {
    const battuta = Math.floor(p / 8) % 8, s = p % 8;
    const g = MOTIVO[battuta][s];
    if (g !== null) koto(t, nota(g, 0), s === 0 ? 1 : 0.75);
    if (s === 0 && battuta % 2 === 0) koto(t, nota(0, -1) + 0, 0.9);   // il re basso che regge il giro
    if (s === 0 && battuta % 4 === 0) taiko(t, battuta === 0 ? 1 : 0.7);
    if (s === 4 && battuta % 4 === 3) taiko(t, 0.5);
    const [ini, dur, gr] = FLAUTO[battuta];
    if (s === ini && battuta % 2 === 0) flauto(t, nota(gr, 1), dur * OTTAVO * 0.95, 1);
  }
  function pianifica() { while (prossimo < ctx.currentTime + 0.25) { suonaPasso(prossimo, passo++); prossimo += OTTAVO; } }
  return {
    attivo: () => acceso,
    suona() { if (acceso) return; acceso = true; prossimo = ctx.currentTime + 0.1; passo = 0; timer = setInterval(pianifica, 50); pianifica(); },
    ferma() { if (!acceso) return; acceso = false; clearInterval(timer); },
  };
}
