// Aurora Squadron: Pacific 1942 — la musica: una marcia di guerra incalzante, suonata in codice con Web Audio.
//
// Perché in codice e non un file: niente licenze da controllare (la scriviamo noi), niente download (pesa pochi KB di
// codice) e nessun server da cui dipendere. Lo stile è quello delle colonne sonore dei film di guerra anni '40:
// tamburo militare con i rulli, grancassa e timpani, archi che martellano in sedicesimi e ottoni che cantano un tema
// in re minore. Un giro di 32 battute che si ripete: entrata (tamburi e archi), tema, tema con i timpani, ripresa con
// il rullo che riporta all'inizio.
//
// Si suona con un «pianificatore»: ogni 50 ms si mettono in fila le note dei prossimi 200 ms sull'orologio dell'audio,
// così il tempo resta preciso anche se la pagina rallenta. Davide (22/11): «musica da guerra … qualcosa di incalzante».

const BPM = 116;
const SEDICESIMO = 60 / BPM / 4;          // durata di un sedicesimo, in secondi
const BATTUTE = 32;                        // il giro completo

// accordi del giro di 8 battute (re minore): fondamentale e note dell'accordo, in note MIDI
const GIRO = [
  { nome: 'Dm', basso: 38, note: [62, 65, 69] },
  { nome: 'Dm', basso: 38, note: [62, 65, 69] },
  { nome: 'Bb', basso: 34, note: [62, 65, 70] },
  { nome: 'C',  basso: 36, note: [60, 64, 67] },
  { nome: 'Dm', basso: 38, note: [62, 65, 69] },
  { nome: 'Dm', basso: 38, note: [62, 65, 69] },
  { nome: 'Gm', basso: 43, note: [62, 67, 70] },
  { nome: 'A',  basso: 45, note: [61, 64, 69] },
];

// il tema degli ottoni: per ogni battuta [sedicesimo d'inizio, durata in sedicesimi, nota MIDI]
const TEMA = [
  [[0, 3, 69], [3, 1, 69], [4, 4, 74], [8, 4, 69], [12, 4, 65]],
  [[0, 3, 67], [3, 1, 65], [4, 4, 64], [8, 8, 62]],
  [[0, 3, 65], [3, 1, 65], [4, 4, 70], [8, 4, 69], [12, 4, 67]],
  [[0, 3, 69], [3, 1, 67], [4, 4, 65], [8, 4, 64], [12, 4, 72]],
  [[0, 3, 74], [3, 1, 74], [4, 4, 77], [8, 4, 76], [12, 4, 74]],
  [[0, 3, 72], [3, 1, 69], [4, 4, 69], [8, 4, 65], [12, 4, 69]],
  [[0, 3, 70], [3, 1, 69], [4, 4, 67], [8, 4, 74], [12, 4, 70]],
  [[0, 4, 69], [4, 4, 73], [8, 4, 76], [12, 4, 69]],
];

// tamburo militare: colpi per sedicesimo (0 niente, 1 colpo, 2 accento); grancassa sull'uno e sul tre
const RULLANTE = [2, 0, 1, 1, 1, 0, 1, 0, 2, 0, 1, 1, 1, 0, 1, 1];
const hz = n => 440 * Math.pow(2, (n - 69) / 12);

export function creaMusica(ctx, destinazione) {
  const uscita = ctx.createGain(); uscita.gain.value = 0; uscita.connect(destinazione);
  // un'eco di sala (riverbero fatto con un'onda di rumore che si spegne in 2 s): dà profondità a ottoni e tamburi
  const sala = ctx.createConvolver();
  {
    const n = Math.floor(ctx.sampleRate * 2.2), b = ctx.createBuffer(2, n, ctx.sampleRate);
    for (let c = 0; c < 2; c++) { const d = b.getChannelData(c); for (let i = 0; i < n; i++) d[i] = (Math.random() * 2 - 1) * Math.pow(1 - i / n, 3); }
    sala.buffer = b;
  }
  const mandata = ctx.createGain(); mandata.gain.value = 0.28; mandata.connect(sala); sala.connect(uscita);
  const secco = ctx.createGain(); secco.gain.value = 1; secco.connect(uscita);
  const verso = (nodo, eco = 1) => { nodo.connect(secco); if (eco) { const g = ctx.createGain(); g.gain.value = eco; nodo.connect(g); g.connect(mandata); } };

  // rumore bianco riusato da tamburi e piatti
  const rumore = ctx.createBuffer(1, ctx.sampleRate, ctx.sampleRate);
  { const d = rumore.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1; }

  // ---- strumenti: ognuno crea i suoi nodi al momento della nota e li lascia spegnere ----
  function rullante(t, forza) {
    const s = ctx.createBufferSource(); s.buffer = rumore;
    const f = ctx.createBiquadFilter(); f.type = 'highpass'; f.frequency.value = 1400;
    const g = ctx.createGain();
    g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(0.32 * forza, t + 0.004); g.gain.exponentialRampToValueAtTime(0.001, t + 0.14);
    s.connect(f); f.connect(g); verso(g, 0.5);
    s.start(t, Math.random() * 0.8, 0.16);
    // la pelle: un colpetto intonato sotto il rumore
    const o = ctx.createOscillator(); o.type = 'triangle'; o.frequency.setValueAtTime(210, t); o.frequency.exponentialRampToValueAtTime(150, t + 0.06);
    const go = ctx.createGain(); go.gain.setValueAtTime(0.16 * forza, t); go.gain.exponentialRampToValueAtTime(0.001, t + 0.07);
    o.connect(go); verso(go, 0.3); o.start(t); o.stop(t + 0.08);
  }
  function grancassa(t, forza = 1) {
    const o = ctx.createOscillator(); o.type = 'sine';
    o.frequency.setValueAtTime(110, t); o.frequency.exponentialRampToValueAtTime(42, t + 0.22);
    const g = ctx.createGain(); g.gain.setValueAtTime(0.7 * forza, t); g.gain.exponentialRampToValueAtTime(0.001, t + 0.4);
    o.connect(g); verso(g, 0.4); o.start(t); o.stop(t + 0.42);
  }
  function timpano(t, nota, forza = 1) {
    const f0 = hz(nota);
    for (const [k, v] of [[1, 0.5], [1.5, 0.18], [2, 0.1]]) {
      const o = ctx.createOscillator(); o.type = 'sine';
      o.frequency.setValueAtTime(f0 * k * 1.04, t); o.frequency.exponentialRampToValueAtTime(f0 * k, t + 0.08);
      const g = ctx.createGain(); g.gain.setValueAtTime(v * forza, t); g.gain.exponentialRampToValueAtTime(0.001, t + 1.1 / k);
      o.connect(g); verso(g, 0.8); o.start(t); o.stop(t + 1.2);
    }
  }
  function piatto(t, forza = 1) {
    const s = ctx.createBufferSource(); s.buffer = rumore;
    const f = ctx.createBiquadFilter(); f.type = 'highpass'; f.frequency.value = 5200;
    const g = ctx.createGain(); g.gain.setValueAtTime(0.16 * forza, t); g.gain.exponentialRampToValueAtTime(0.001, t + 1.6);
    s.connect(f); f.connect(g); verso(g, 0.7); s.start(t, 0, 1.7);
  }
  // voce «a corde» o «a ottone»: due o tre seghe un po' stonate tra loro dentro un filtro che si apre sull'attacco
  function voce(t, nota, durata, { forza = 0.1, aperto = 2400, chiuso = 700, attacco = 0.03, stacco = 0.12, seghe = 3, vibrato = 0, eco = 1 } = {}) {
    const f0 = hz(nota), fine = t + durata;
    const filtro = ctx.createBiquadFilter(); filtro.type = 'lowpass'; filtro.Q.value = 1.2;
    filtro.frequency.setValueAtTime(chiuso, t); filtro.frequency.linearRampToValueAtTime(aperto, t + attacco * 2); filtro.frequency.setTargetAtTime(aperto * 0.7, t + attacco * 2, durata * 0.5);
    const g = ctx.createGain();
    g.gain.setValueAtTime(0.0001, t); g.gain.linearRampToValueAtTime(forza, t + attacco); g.gain.setTargetAtTime(forza * 0.75, t + attacco, durata * 0.4);
    g.gain.setTargetAtTime(0.0001, fine, stacco / 3);
    filtro.connect(g); verso(g, eco);
    let lfo = null;
    if (vibrato) { lfo = ctx.createOscillator(); lfo.frequency.value = 5.2; const lg = ctx.createGain(); lg.gain.value = f0 * vibrato; lfo.connect(lg); lfo.start(t + 0.12); lfo.stop(fine + stacco); lfo._g = lg; }
    for (let k = 0; k < seghe; k++) {
      const o = ctx.createOscillator(); o.type = 'sawtooth';
      o.frequency.value = f0; o.detune.value = (k - (seghe - 1) / 2) * 7;
      if (lfo) lfo._g.connect(o.frequency);
      o.connect(filtro); o.start(t); o.stop(fine + stacco + 0.05);
    }
  }

  // ---- il pianificatore ----
  let acceso = false, prossimo = 0, passo = 0, timer = 0;
  function suonaPasso(t, p) {
    const battuta = Math.floor(p / 16) % BATTUTE, s = p % 16, accordo = GIRO[battuta % 8];
    const parte = Math.floor(battuta / 8);         // 0 entrata, 1 tema, 2 tema con i timpani, 3 ripresa col rullo
    const ultima = battuta === BATTUTE - 1;
    // tamburi: marcia regolare; nell'ultima battuta della ripresa un rullo che cresce e riporta all'inizio
    if (ultima && s >= 8) { rullante(t, 0.4 + (s - 8) * 0.08); rullante(t + SEDICESIMO / 2, 0.35 + (s - 8) * 0.08); }
    else if (RULLANTE[s]) rullante(t, RULLANTE[s] === 2 ? 1 : 0.55);
    if (s === 0 || s === 8) grancassa(t, s === 0 ? 1 : 0.7);
    if (s === 0 && battuta % 8 === 0) piatto(t, parte === 0 ? 0.6 : 1);
    if (parte >= 2 && (s === 0 || (s === 12 && battuta % 2 === 1))) timpano(t, accordo.basso + 12, s === 0 ? 1 : 0.6);
    // archi che martellano: galoppo (lungo-corto-corto) sulla fondamentale e sulla quinta, ottava bassa
    if (parte !== 3 || s < 8) {
      const galoppo = [1, 0, 1, 1, 1, 0, 1, 1, 1, 0, 1, 1, 1, 0, 1, 1];
      if (galoppo[s]) voce(t, accordo.basso + 12 + (s >= 8 && s < 12 ? 7 : 0), SEDICESIMO * 0.8,
        { forza: s % 4 === 0 ? 0.075 : 0.05, aperto: 1700, chiuso: 500, attacco: 0.008, stacco: 0.05, seghe: 2, eco: 0.4 });
    }
    // ottoni bassi: l'accordo tenuto per tutta la battuta
    if (s === 0) for (const n of accordo.note) voce(t, n - 12, SEDICESIMO * 15, { forza: 0.035, aperto: 900, chiuso: 300, attacco: 0.12, stacco: 0.3, seghe: 2, eco: 1 });
    if (s === 0) voce(t, accordo.basso, SEDICESIMO * 15, { forza: 0.06, aperto: 500, chiuso: 200, attacco: 0.06, stacco: 0.2, seghe: 2, eco: 0.5 });
    // il tema degli ottoni (nelle parti 1 e 2), nella 2 raddoppiato un'ottava sotto
    if (parte === 1 || parte === 2) {
      for (const [inizio, durata, nota] of TEMA[battuta % 8]) {
        if (inizio !== s) continue;
        voce(t, nota, SEDICESIMO * durata * 0.92, { forza: 0.075, aperto: 2800, chiuso: 600, attacco: 0.035, stacco: 0.14, vibrato: 0.006 });
        if (parte === 2) voce(t, nota - 12, SEDICESIMO * durata * 0.92, { forza: 0.05, aperto: 1600, chiuso: 400, attacco: 0.04, stacco: 0.14, seghe: 2 });
      }
    }
  }
  function pianifica() {
    while (prossimo < ctx.currentTime + 0.2) { suonaPasso(prossimo, passo); prossimo += SEDICESIMO; passo++; }
  }

  let volume = 0.5;   // 0..1, dal menu
  return {
    // parte (o riprende) dal punto in cui era rimasta; `forza` 1 in volo, più bassa nei menu
    suona(forza = 1) {
      if (!acceso) {
        acceso = true; prossimo = ctx.currentTime + 0.08;
        timer = setInterval(pianifica, 50); pianifica();
      }
      uscita.gain.setTargetAtTime(volume * 0.55 * forza, ctx.currentTime, 0.4);
    },
    ferma() {
      if (!acceso) return;
      acceso = false; clearInterval(timer);
      uscita.gain.setTargetAtTime(0, ctx.currentTime, 0.15);
    },
    volume(v, forza = 1) { volume = v; if (acceso) uscita.gain.setTargetAtTime(volume * 0.55 * forza, ctx.currentTime, 0.1); },
  };
}
