// Aurora Squadron: Pacific 1942 — i suoni dell'aereo del giocatore sulla pista (16/12, regole 32).
//
// Davide, dopo aver atterrato: «si deve sentire il rumore della ruota, della gomma sull'asfalto». Prima, coi suoni registrati
// pronti, il tocco era muto (il sintetizzatore di suoni.js suonava le gomme solo quando l'audio registrato mancava). Qui,
// tutto generato a tempo reale (nessun file in più da scaricare) e mandato al mix di audio/gioco.js:
//   · stridio(): il tocco. La gomma ferma che prende di colpo la velocità della pista strilla: rumore con tre risonanze
//     strette (la carcassa che vibra) e una nota ruvida che scende un poco, tanto più lunga e forte quanto più veloci e
//     quanto più forte la discesa; sotto il tonfo delle gambe che si comprimono e il «clonk» metallico degli
//     ammortizzatori che arrivano in fondo. Un ritocco dopo un rimbalzo è lo stesso, più leggero;
//   · il rotolamento, continuo finché le ruote toccano: un rombo cupo (le gomme sull'asfalto, sente il peso) e un fruscio
//     più chiaro che sale di tono con la velocità, modulati al giro della ruota, e i giunti della pista che battono sotto
//     a tempo con la velocità. Calano con la velocità fino a sparire da fermi;
//   · i freni: un fischio sottile con tremolo quando si frena piano, sotto i 18 m/s;
//   · lo scricchiolio delle gambe quando l'aereo si ferma e si siede sugli ammortizzatori.
// Niente Math.random dentro il rendering vero e proprio dei nodi: il caso (Math.random) lo sostituisce la prova
// strumenti/prova-audio.mjs con un generatore col seme.

const lim = (x, a, b) => Math.max(a, Math.min(b, x));

// i volumi (provati con strumenti/prova-audio.mjs --pagina=atterraggio)
const G = { stridio: 0.62, tono: 0.07, tonfo: 0.5, clonk: 0.22, rombo: 0.55, fruscio: 0.16, giunto: 0.12, freni: 0.035, scricchiolio: 0.06 };
const GIUNTO = 7.5;       // metri fra un giunto della pista e l'altro
const RUOTA = 2.3;        // metri di circonferenza della ruota principale (il giro modula il fruscio)

export function creaTerra(ctx, uscita, peso) {
  // il rumore: due secondi di bianco in un buffer, in loop per il rotolamento e a pezzi per gli stridii
  const n = Math.ceil(ctx.sampleRate * 2), bianco = ctx.createBuffer(1, n, ctx.sampleRate), d = bianco.getChannelData(0);
  for (let i = 0; i < n; i++) d[i] = Math.random() * 2 - 1;

  // ---- il rotolamento: rumore → (rombo: passa-basso) + (fruscio: passa-banda) → volumi; il giro della ruota modula il fruscio
  const src = ctx.createBufferSource(); src.buffer = bianco; src.loop = true;
  const lp = ctx.createBiquadFilter(); lp.type = 'lowpass'; lp.frequency.value = 160; lp.Q.value = 0.9;
  const lp2 = ctx.createBiquadFilter(); lp2.type = 'lowpass'; lp2.frequency.value = 220; lp2.Q.value = 0.5;
  const gRombo = ctx.createGain(); gRombo.gain.value = 0;
  src.connect(lp); lp.connect(lp2); lp2.connect(gRombo); gRombo.connect(uscita);
  const bp = ctx.createBiquadFilter(); bp.type = 'bandpass'; bp.frequency.value = 600; bp.Q.value = 1.3;
  const gFruscio = ctx.createGain(); gFruscio.gain.value = 0;
  src.connect(bp); bp.connect(gFruscio); gFruscio.connect(uscita);
  const giro = ctx.createOscillator(); giro.frequency.value = 1;
  const giroG = ctx.createGain(); giroG.gain.value = 0;
  giro.connect(giroG); giroG.connect(gFruscio.gain);
  src.start(0, Math.random() * 1.5); giro.start(0);
  // i freni: un fischio con tremolo
  const fr = ctx.createOscillator(); fr.type = 'triangle'; fr.frequency.value = 2350;
  const fr2 = ctx.createOscillator(); fr2.type = 'sine'; fr2.frequency.value = 4730;
  const gFreni = ctx.createGain(); gFreni.gain.value = 0;
  const trem = ctx.createOscillator(); trem.frequency.value = 7; const tremG = ctx.createGain(); tremG.gain.value = 0;
  trem.connect(tremG); tremG.connect(gFreni.gain);
  fr.connect(gFreni); fr2.connect(gFreni); gFreni.connect(uscita);
  fr.start(0); fr2.start(0); trem.start(0);

  // il raschio dei freni: rumore passa-banda con un tremolio lento (i ceppi che mordono)
  const srcR = ctx.createBufferSource(); srcR.buffer = bianco; srcR.loop = true;
  const bpR = ctx.createBiquadFilter(); bpR.type = 'bandpass'; bpR.frequency.value = 700; bpR.Q.value = 2.2;
  const gRaschio = ctx.createGain(); gRaschio.gain.value = 0;
  srcR.connect(bpR); bpR.connect(gRaschio); gRaschio.connect(uscita); srcR.start(0, Math.random() * 1.5);
  let frenoPrima = false;
  const porta = (p, v, tau) => p.setTargetAtTime(v, ctx.currentTime, tau);
  let metri = 0, ultimoGiunto = 0, fermo = true, prossimoScricchiolio = 0;

  // un pezzo di rumore filtrato da un passa-banda, con inviluppo (attacco, durata, coda): per stridii e clonk
  function pezzo(t, { f, q, dur, g, glide = 1, attacco = 0.006, pan = 0, dest = uscita }) {
    const s = ctx.createBufferSource(); s.buffer = bianco;
    const b = ctx.createBiquadFilter(); b.type = 'bandpass'; b.Q.value = q;
    b.frequency.setValueAtTime(f, t); b.frequency.exponentialRampToValueAtTime(f * glide, t + dur);
    const gg = ctx.createGain();
    gg.gain.setValueAtTime(0.0001, t); gg.gain.linearRampToValueAtTime(g, t + attacco);
    gg.gain.setTargetAtTime(0.0001, t + attacco + dur * 0.35, dur * 0.3);
    s.connect(b); b.connect(gg);
    let nodo = gg;
    if (pan && ctx.createStereoPanner) { const p = ctx.createStereoPanner(); p.pan.value = pan; gg.connect(p); nodo = p; }
    nodo.connect(dest);
    s.start(t, Math.random() * 1.4, dur * 2 + 0.1);
    return gg;
  }

  // il tocco: forza 0..1,5 (dalla discesa), vel in m/s; ritocco: dopo un rimbalzo (più corto e leggero)
  function stridio(t, { discesa = 2, vel = 50, ritocco = false } = {}) {
    const forza = lim((0.45 + discesa * 0.16) * (ritocco ? 0.7 : 1), 0.3, 1.5);
    const dur = lim(0.1 + discesa * 0.05 + vel / 260, 0.14, 0.62) * (ritocco ? 0.7 : 1);
    const r = 0.92 + Math.random() * 0.16;
    // le due ruote toccano quasi insieme: due stridii a pochi millisecondi, un po' a destra e a sinistra
    for (const [dt, pan, k] of [[0, -0.25, 1], [0.012 + Math.random() * 0.03, 0.25, 0.85]]) {
      const tt = t + dt, gg = G.stridio * forza * k;
      // le risonanze della gomma che slitta, con un tremolio ruvido (la gomma salta sulla pista)
      const a = pezzo(tt, { f: 1120 * r, q: 14, dur, g: gg, glide: 0.9, pan });
      pezzo(tt, { f: 1980 * r, q: 16, dur: dur * 0.85, g: gg * 0.55, glide: 0.92, pan });
      pezzo(tt, { f: 3200 * r, q: 10, dur: dur * 0.6, g: gg * 0.3, glide: 0.95, pan });
      pezzo(tt, { f: 650, q: 1.2, dur: dur * 0.7, g: gg * 0.45, pan });   // il soffio largo dello strisciare
      const ruv = ctx.createOscillator(); ruv.type = 'square'; ruv.frequency.value = 38 + Math.random() * 20;
      const ruvG = ctx.createGain(); ruvG.gain.value = gg * 0.35;
      ruv.connect(ruvG); ruvG.connect(a.gain); ruv.start(tt); ruv.stop(tt + dur * 2.2);
      // la nota: una sega filtrata che scende
      const o = ctx.createOscillator(); o.type = 'sawtooth';
      o.frequency.setValueAtTime(860 * r, tt); o.frequency.exponentialRampToValueAtTime(700 * r, tt + dur);
      const ob = ctx.createBiquadFilter(); ob.type = 'bandpass'; ob.frequency.value = 1700; ob.Q.value = 2.5;
      const og = ctx.createGain(); og.gain.setValueAtTime(0.0001, tt); og.gain.linearRampToValueAtTime(G.tono * forza * k, tt + 0.01);
      og.gain.setTargetAtTime(0.0001, tt + dur * 0.4, dur * 0.25);
      o.connect(ob); ob.connect(og); og.connect(uscita); o.start(tt); o.stop(tt + dur * 2.2);
    }
    // le gambe: il tonfo che si sente nello sterno e il clonk metallico degli ammortizzatori
    peso.tonfo(t + 0.008, { f0: 95, f1: 38, dur: 0.22 + 0.04 * discesa, g: G.tonfo * lim(0.35 + discesa * 0.18, 0.3, 1.4) * (ritocco ? 0.6 : 1), armonica: 0.25 });
    if (discesa > 1.2) {
      pezzo(t + 0.03, { f: 340, q: 5, dur: 0.05, g: G.clonk * lim(discesa / 4, 0.3, 1.3), attacco: 0.002 });
      pezzo(t + 0.11, { f: 520, q: 6, dur: 0.04, g: G.clonk * 0.5 * lim(discesa / 4, 0.3, 1.3), attacco: 0.002 });
    }
  }

  // ogni fotogramma: aTerra (le ruote toccano), vel m/s, freno (tasto premuto), dt s
  function aggiorna(aTerra, vel, freno, dt, ponte = false) {
    const v = aTerra ? vel : 0, k = lim(v / 50, 0, 1.3);
    // (16/12) sul ponte d'acciaio il rombo è più asciutto (non c'è l'asfalto) e le gomme graffiano l'antiscivolo
    porta(gRombo.gain, G.rombo * Math.pow(k, 0.7) * (ponte ? 0.75 : 1), aTerra ? 0.04 : 0.02);
    porta(lp.frequency, 90 + 4 * v, 0.1);
    porta(gFruscio.gain, G.fruscio * k, aTerra ? 0.05 : 0.02);
    porta(bp.frequency, 380 + 14 * v, 0.1);
    porta(giro.frequency, Math.max(0.5, v / RUOTA), 0.1);
    porta(giroG.gain, G.fruscio * k * 0.35, 0.1);
    // i giunti: un colpetto ogni GIUNTO metri, a tutte e due le ruote (la seconda un attimo dopo); sul ponte le piastre d'acciaio
    // battono ogni 2,4 m e risuonano (un «tin» metallico sopra il tonfo)
    if (aTerra && v > 3) {
      metri += v * dt;
      if (metri - ultimoGiunto >= (ponte ? 2.4 : GIUNTO)) {
        ultimoGiunto = metri;
        if (ponte) pezzo(ctx.currentTime + 0.02, { f: 1500 + Math.random() * 700, q: 14, dur: 0.07, g: 0.05 * Math.pow(k, 0.7), attacco: 0.001, pan: (Math.random() - 0.5) * 0.3 });
        const t = ctx.currentTime + 0.02, g = G.giunto * Math.pow(k, 0.8) * (0.7 + Math.random() * 0.5);
        peso.tonfo(t, { f0: 120, f1: 55, dur: 0.06, g, armonica: 0 });
        peso.tonfo(t + 0.012 + Math.random() * 0.01, { f0: 110, f1: 50, dur: 0.05, g: g * 0.7, armonica: 0 });
      }
    }
    // i freni fischiano piano solo verso la fine della frenata
    const fischio = aTerra && freno && v > 1.5 && v < 18 ? (1 - v / 18) * lim(v / 4, 0, 1) : 0;
    porta(gFreni.gain, G.freni * fischio, 0.08); porta(tremG.gain, G.freni * fischio * 0.6, 0.08);
    // (16/12) i freni a regime: la frenata si sente su tutta la corsa, un raschio sordo (ceppi) più forte a bassa velocità, e
    // quando si molla il pedale lo sfiato idraulico
    const raschio = aTerra && freno && v > 1.5 ? lim(v / 25, 0.2, 1) * lim(v / 4, 0, 1) : 0;
    porta(gRaschio.gain, G.freni * 3.2 * raschio, 0.06); porta(bpR.frequency, 520 + 12 * v, 0.1);
    if (frenoPrima && !freno && aTerra && vel > 1) pezzo(ctx.currentTime + 0.02, { f: 3600, q: 1.5, dur: 0.35, g: 0.05, glide: 0.5, attacco: 0.02 });
    frenoPrima = freno;
    // fermi: le gambe si siedono, uno scricchiolio (una volta, poi ogni tanto)
    if (aTerra && vel < 0.6) {
      if (!fermo || ctx.currentTime > prossimoScricchiolio) {
        fermo = true; prossimoScricchiolio = ctx.currentTime + 6 + Math.random() * 6;
        pezzo(ctx.currentTime + 0.05, { f: 900 + Math.random() * 400, q: 9, dur: 0.18, g: G.scricchiolio, glide: 0.8, attacco: 0.03 });
      }
    } else if (vel > 2) fermo = false;
  }

  function zitto() {
    porta(gRombo.gain, 0, 0.05); porta(gFruscio.gain, 0, 0.05); porta(giroG.gain, 0, 0.05);
    porta(gFreni.gain, 0, 0.05); porta(tremG.gain, 0, 0.05); porta(gRaschio.gain, 0, 0.05);
  }
  return { stridio, aggiorna, zitto, G };
}
