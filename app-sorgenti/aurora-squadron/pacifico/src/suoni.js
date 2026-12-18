// Aurora Squadron: Pacific 1942 — pochi suoni fatti in codice (motore, colpi, scoppi). (15/12) In volo ora suonano le
// registrazioni vere (audio/gioco.js): questi restano per il trailer e come riserva finché quelle non sono caricate.
// La musica: i brani di colonna.js (25/11); la marcia fatta in codice (musica.js) resta come riserva. Stesso contesto audio.
// I suoni dei nemici hanno un limite di frequenza, così tre Zero e la contraerea insieme non diventano un muro di rumore.

import { creaMusica } from './musica.js';
import { creaColonna } from './colonna.js';
import { calcolaColpo } from './colpo-arma.js';

// (6/12) volume del colpo delle mitragliatrici (colpo-arma.js): stesso picco del colpo di prima, molto più pieno
const FORZA_COLPO = 0.23;

export function creaSuoni() {
  let musica = null, voglia = { volume: 0.5, forza: 0, quale: 'volo' };   // voglia: cosa chiede il menu prima che l'audio esista
  let ctx = null, motore = null, filtro = null, volume = null, rumore = null, scroscio = null, sotto = null, scarico = null;
  // (4/12) il volume degli effetti (motore, colpi, scoppi, pioggia, tuoni), scelto nelle impostazioni: passano tutti di
  // qui prima delle casse. La musica no: ha il suo volume
  let bus = null, livelloEffetti = 1;
  // (9/12) il volume generale (Impostazioni → Audio): effetti, musica e trailer passano tutti di qui prima delle casse.
  // uscitaMusica: dove suonano i brani (colonna.js) e la musica del trailer, sotto il generale
  let generale = null, livelloGenerale = 1, uscitaMusica = null;
  // (9/12) i suoni delle riprese (trailer e menu dal vivo): il coro dei motori della formazione e il vento, sempre accesi
  // a volume zero finché qualcuno non li chiede (ambiente())
  let coro = null, vento = null, coroOsc = [];
  // (6/12) quattro colpi di mitragliatrice calcolati all'avvio (colpo-arma.js), suonati a caso con il tono che varia un
  // po'; a turno un po' a sinistra e un po' a destra (le ali)
  let colpiArma = [], lato = 1;

  // (18/12) iPhone: con l'interruttore del silenzioso la Web Audio resta muta (e il trailer «non ha audio»): la sessione audio
  // va dichiarata «playback» (Safari 16.4+), come per un video. Si rifà a ogni avvio: iOS la rimette a «auto» dopo una telefonata.
  function sessioneAudio() {
    try { if (navigator.audioSession && navigator.audioSession.type !== 'playback') navigator.audioSession.type = 'playback'; } catch { /* vecchio Safari */ }
  }
  function avvia() {
    sessioneAudio();
    if (ctx) { if (ctx.state !== 'running') ctx.resume?.().catch?.(() => {}); return; }
    const AC = window.AudioContext || window.webkitAudioContext;
    if (!AC) return;
    ctx = new AC();
    generale = ctx.createGain(); generale.gain.value = livelloGenerale;
    // (16/12) il limitatore finale sul bus principale (musica + effetti + trailer): prende solo i picchi sopra −2 dBFS. Il compressore di Web
    // Audio alza da sé il volume sotto soglia (makeup automatico): per soglia −2 e rapporto 20 è 1,141, qui tolto con 0,876
    const lim = ctx.createDynamicsCompressor();
    lim.threshold.value = -2; lim.knee.value = 0; lim.ratio.value = 20; lim.attack.value = 0.002; lim.release.value = 0.12;
    const limComp = ctx.createGain(); limComp.gain.value = 0.876;
    generale.connect(lim); lim.connect(limComp); limComp.connect(ctx.destination);
    uscitaMusica = ctx.createGain(); uscitaMusica.gain.value = 1; uscitaMusica.connect(generale);
    bus = ctx.createGain(); bus.gain.value = livelloEffetti; bus.connect(generale);
    volume = ctx.createGain(); volume.gain.value = 0.0; volume.connect(bus);
    filtro = ctx.createBiquadFilter(); filtro.type = 'lowpass'; filtro.frequency.value = 500; filtro.connect(volume);
    motore = ctx.createOscillator(); motore.type = 'sawtooth'; motore.frequency.value = 70; motore.connect(filtro); motore.start();
    // rumore bianco riusato per spari e scoppi
    const n = ctx.sampleRate * 0.5, buf = ctx.createBuffer(1, n, ctx.sampleRate), d = buf.getChannelData(0);
    for (let i = 0; i < n; i++) d[i] = Math.random() * 2 - 1;
    rumore = buf;
    for (let k = 0; k < 4; k++) {
      const d = calcolaColpo(ctx.sampleRate), b = ctx.createBuffer(1, d.length, ctx.sampleRate);
      b.getChannelData(0).set(d); colpiArma.push(b);
    }
    // (2/12) Davide: «il motore dell'aereo si deve sentire un po' più forte». Più volume (vedi motore()) e più corpo:
    // sotto la sega, un'onda quadra un'ottava più bassa (il battito dei cilindri) e un soffio filtrato che pulsa con
    // lei (lo scarico): da solo un suono così piatto, alzato, diventava un ronzio
    sotto = ctx.createOscillator(); sotto.type = 'square'; sotto.frequency.value = 35;
    const gSotto = ctx.createGain(); gSotto.gain.value = 0.3; sotto.connect(gSotto); gSotto.connect(filtro);
    const fs = ctx.createBiquadFilter(); fs.type = 'bandpass'; fs.frequency.value = 380; fs.Q.value = 0.8;
    scarico = ctx.createGain(); scarico.gain.value = 0.55;                 // 0,55 ± 0,45 al ritmo della quadra
    const battito = ctx.createGain(); battito.gain.value = 0.45; sotto.connect(battito); battito.connect(scarico.gain);
    const livello = ctx.createGain(); livello.gain.value = 0.9;
    const sc = ctx.createBufferSource(); sc.buffer = rumore; sc.loop = true;
    sc.connect(fs); fs.connect(scarico); scarico.connect(livello); livello.connect(volume);
    sotto.start(); sc.start();
    // la pioggia: rumore continuo, filtrato, a volume zero finché non piove
    const pf = ctx.createBiquadFilter(); pf.type = 'bandpass'; pf.frequency.value = 2600; pf.Q.value = 0.4;
    scroscio = ctx.createGain(); scroscio.gain.value = 0;
    const ps = ctx.createBufferSource(); ps.buffer = rumore; ps.loop = true;
    ps.connect(pf); pf.connect(scroscio); scroscio.connect(bus); ps.start();
    musica = creaColonna(ctx, uscitaMusica, creaMusica(ctx, uscitaMusica));
    // il coro della formazione: tre seghe un poco stonate tra loro (tre motori che non girano uguali, il battimento è
    // quello che si sente da terra quando passa una formazione), filtrate basse, e un brontolio di rumore sotto
    coro = ctx.createGain(); coro.gain.value = 0; coro.connect(bus);
    const fc = ctx.createBiquadFilter(); fc.type = 'lowpass'; fc.frequency.value = 520; fc.Q.value = 0.7; fc.connect(coro);
    for (const [f, g] of [[84, 0.32], [87.3, 0.28], [90.9, 0.24], [42.4, 0.3]]) {
      const o = ctx.createOscillator(); o.type = f < 50 ? 'square' : 'sawtooth'; o.frequency.value = f;
      const og = ctx.createGain(); og.gain.value = g; o.connect(og); og.connect(fc); o.start(); coroOsc.push(o);
    }
    const rb = ctx.createBufferSource(); rb.buffer = rumore; rb.loop = true;
    const rf = ctx.createBiquadFilter(); rf.type = 'lowpass'; rf.frequency.value = 180;
    const rg = ctx.createGain(); rg.gain.value = 0.9; rb.connect(rf); rf.connect(rg); rg.connect(coro); rb.start();
    // il vento: rumore in una banda che ondeggia piano (un oscillatore lentissimo muove il filtro)
    vento = ctx.createGain(); vento.gain.value = 0; vento.connect(bus);
    const vb = ctx.createBufferSource(); vb.buffer = rumore; vb.loop = true; vb.playbackRate.value = 0.5;
    const vf = ctx.createBiquadFilter(); vf.type = 'bandpass'; vf.frequency.value = 420; vf.Q.value = 0.6;
    const lfo = ctx.createOscillator(); lfo.frequency.value = 0.13; const lg = ctx.createGain(); lg.gain.value = 180;
    lfo.connect(lg); lg.connect(vf.frequency); lfo.start();
    vb.connect(vf); vf.connect(vento); vb.start();
    applicaMusica();
  }
  // un pan stereo, se il browser lo ha (Safari vecchi no: allora al centro)
  function panna(nodo, p) {
    if (!ctx.createStereoPanner) { nodo.connect(bus); return null; }
    const pn = ctx.createStereoPanner(); pn.pan.value = Math.max(-1, Math.min(1, p)); nodo.connect(pn); pn.connect(bus); return pn;
  }
  // rumore filtrato con un inviluppo: [attacco, durata] a forza f, filtro tipo/frequenza (anche un percorso [f0, f1])
  function soffio(t, durata, tipo, freq, f, pan = 0, attacco = 0.005, q = 0.8) {
    const sorg = ctx.createBufferSource(); sorg.buffer = rumore; sorg.loop = true;
    const fl = ctx.createBiquadFilter(); fl.type = tipo; fl.Q.value = q;
    if (Array.isArray(freq)) { fl.frequency.setValueAtTime(freq[0], t); fl.frequency.exponentialRampToValueAtTime(freq[1], t + durata); } else fl.frequency.value = freq;
    const g = ctx.createGain();
    g.gain.setValueAtTime(0.0001, t); g.gain.linearRampToValueAtTime(Math.max(0.0002, f), t + attacco);
    g.gain.exponentialRampToValueAtTime(0.0005, t + durata);
    sorg.connect(fl); fl.connect(g); panna(g, pan);
    sorg.start(t, Math.random() * 0.4); sorg.stop(t + durata + 0.05);
  }
  // un tonfo basso: un seno che scende da f0 a f1
  function tonfo(t, durata, f0, f1, forza, pan = 0) {
    const o = ctx.createOscillator(); o.type = 'sine';
    o.frequency.setValueAtTime(f0, t); o.frequency.exponentialRampToValueAtTime(f1, t + durata);
    const g = ctx.createGain(); g.gain.setValueAtTime(0.0001, t); g.gain.linearRampToValueAtTime(forza, t + 0.012);
    g.gain.exponentialRampToValueAtTime(0.0005, t + durata);
    o.connect(g); panna(g, pan); o.start(t); o.stop(t + durata + 0.05);
  }
  function applicaMusica() {
    if (!musica) return;
    musica.scegli(voglia.quale);
    musica.volume(voglia.volume, voglia.forza || 1);
    if (voglia.volume > 0 && voglia.forza > 0) musica.suona(voglia.forza); else musica.ferma();
  }

  function colpo(durata, freq, forza) {
    if (!ctx || !rumore) return;
    const s = ctx.createBufferSource(); s.buffer = rumore;
    const f = ctx.createBiquadFilter(); f.type = 'bandpass'; f.frequency.value = freq; f.Q.value = 0.8;
    const g = ctx.createGain(); const t = ctx.currentTime;
    g.gain.setValueAtTime(forza, t); g.gain.exponentialRampToValueAtTime(0.001, t + durata);
    s.connect(f); f.connect(g); g.connect(bus);
    s.start(t, Math.random() * 0.3, durata + 0.05);
  }

  // (6/12) un colpo delle mitragliatrici del giocatore
  function colpoArma() {
    if (!ctx || !colpiArma.length) return;
    const s = ctx.createBufferSource(); s.buffer = colpiArma[Math.floor(Math.random() * colpiArma.length)];
    s.playbackRate.value = 0.94 + Math.random() * 0.12;
    const g = ctx.createGain(); g.gain.value = FORZA_COLPO * (0.9 + Math.random() * 0.1);
    s.connect(g);
    if (ctx.createStereoPanner) {
      const p = ctx.createStereoPanner(); lato = -lato; p.pan.value = 0.12 * lato;
      g.connect(p); p.connect(bus);
    } else g.connect(bus);
    s.start();
  }

  const ultimo = {};
  const raro = (chi, ms, f) => { if (!ctx) return; const t = ctx.currentTime * 1000; if (t - (ultimo[chi] || 0) < ms) return; ultimo[chi] = t; f(); };

  // (16/12) la telescrivente del radiogramma di promozione: un colpo secco per lettera (niente per gli spazi), il rullo che
  // scatta a fine riga e il campanello in fondo. `periodo`: secondi per carattere, lo stesso con cui il menu scrive il testo
  function telescrivente(testo, periodo = 0.045) {
    if (!ctx || !rumore) return;
    const t0 = ctx.currentTime + 0.05;
    const tic = (t, freq, forza, durata) => {
      const s = ctx.createBufferSource(); s.buffer = rumore;
      const f = ctx.createBiquadFilter(); f.type = 'bandpass'; f.frequency.value = freq; f.Q.value = 1.4;
      const g = ctx.createGain(); g.gain.setValueAtTime(forza, t); g.gain.exponentialRampToValueAtTime(0.001, t + durata);
      s.connect(f); f.connect(g); g.connect(bus); s.start(t, Math.random() * 0.3, durata + 0.02);
    };
    [...testo].forEach((c, i) => {
      if (c === ' ') return;
      const t = t0 + i * periodo;
      tic(t, 2400 + Math.random() * 900, 0.16, 0.018);   // il martelletto sulla carta
      tic(t, 420, 0.1, 0.03);                            // il colpo nel telaio
    });
    const fine = t0 + testo.length * periodo + 0.12;
    tic(fine, 700, 0.2, 0.09);                           // il rullo che torna a capo
    const o = ctx.createOscillator(), g = ctx.createGain();   // il campanello
    o.type = 'sine'; o.frequency.value = 2350;
    g.gain.setValueAtTime(0.0001, fine + 0.1); g.gain.linearRampToValueAtTime(0.12, fine + 0.11); g.gain.exponentialRampToValueAtTime(0.001, fine + 0.9);
    o.connect(g); g.connect(bus); o.start(fine + 0.1); o.stop(fine + 1);
  }

  // (16/12) «banzai!» gridato da un gruppetto sul ponte giapponese: due volte «ban-zai», sintetizzato (segnale a dente di sega con
  // vibrato, due formanti che vanno da /a/ a /i/ sulla sillaba «zai», un soffio di rumore). Quattro voci un po' stonate e sfasate
  function banzai() {
    if (!ctx) return;
    const t0 = ctx.currentTime + 0.03;
    for (let v = 0; v < 4; v++) {
      const base = 118 + v * 17 + Math.random() * 8, ritardo = v * 0.018 + Math.random() * 0.02;
      for (let r = 0; r < 2; r++) {
        const t = t0 + ritardo + r * 0.82;
        // [inizio, durata, altezza di partenza e di fine, formanti 1 e 2 di partenza e di fine]
        for (const [i, d, f0, f1, a1, a2, b1, b2] of [[0, 0.26, 1.0, 1.1, 760, 1250, 700, 1150], [0.3, 0.46, 1.15, 1.45, 800, 1300, 330, 2300]]) {
          const o = ctx.createOscillator(); o.type = 'sawtooth';
          o.frequency.setValueAtTime(base * f0, t + i); o.frequency.linearRampToValueAtTime(base * f1, t + i + d);
          const lfo = ctx.createOscillator(), lg = ctx.createGain(); lfo.frequency.value = 5.5 + v * 0.3; lg.gain.value = 4; lfo.connect(lg); lg.connect(o.frequency);
          const g = ctx.createGain();
          g.gain.setValueAtTime(0.0001, t + i); g.gain.linearRampToValueAtTime(0.055, t + i + 0.04); g.gain.setValueAtTime(0.055, t + i + d * 0.7); g.gain.exponentialRampToValueAtTime(0.001, t + i + d);
          for (const [fa, fb, q] of [[a1, b1, 7], [a2, b2, 9]]) {
            const f = ctx.createBiquadFilter(); f.type = 'bandpass'; f.Q.value = q;
            f.frequency.setValueAtTime(fa, t + i); f.frequency.linearRampToValueAtTime(fb, t + i + d);
            o.connect(f); f.connect(g);
          }
          g.connect(bus); o.start(t + i); lfo.start(t + i); o.stop(t + i + d + 0.05); lfo.stop(t + i + d + 0.05);
        }
      }
    }
    if (rumore) for (let r = 0; r < 2; r++) {   // il fiato
      const t = t0 + r * 0.82, s = ctx.createBufferSource(); s.buffer = rumore;
      const f = ctx.createBiquadFilter(); f.type = 'bandpass'; f.frequency.value = 2800; f.Q.value = 0.8;
      const g = ctx.createGain(); g.gain.setValueAtTime(0.0001, t); g.gain.linearRampToValueAtTime(0.05, t + 0.03); g.gain.exponentialRampToValueAtTime(0.001, t + 0.7);
      s.connect(f); f.connect(g); g.connect(bus); s.start(t, Math.random() * 0.3, 0.75);
    }
  }

  return {
    avvia, telescrivente, banzai,
    // spinta 0..1: il motore sale di tono con la velocità
    motore(spinta, acceso) {
      if (!ctx) return;
      const t = ctx.currentTime;
      const f = 60 + spinta * 70;
      motore.frequency.setTargetAtTime(f, t, 0.15);
      sotto.frequency.setTargetAtTime(f / 2, t, 0.15);
      filtro.frequency.setTargetAtTime(380 + spinta * 900, t, 0.15);
      // (2/12) circa il doppio di prima (0,05-0,085): sopra la musica, sotto gli spari (FORZA_COLPO)
      volume.gain.setTargetAtTime(acceso ? 0.1 + spinta * 0.06 : 0, t, 0.1);
    },
    // (23/11) Davide: «spari più forti». (6/12) «sembrano scorregge»: ora un colpo vero calcolato in colpo-arma.js
    // (schiocco, tonfo, abbaio, coda), al posto dei due soffi di rumore filtrato
    sparo: colpoArma,
    centro: () => colpo(0.45, 700, 0.5),
    schianto: () => colpo(0.9, 220, 0.8),
    // (16/12) il tocco delle ruote sulla pista: il tonfo dei carrelli e lo stridio della gomma che prende velocità di colpo
    // (rumore filtrato stretto che sale un poco di tono, più un fischio sottile); forza 0..1,2 (l'atterraggio duro)
    gomme(forza = 1) {
      if (!ctx || !rumore) return;
      colpo(0.5 * forza, 140, 0.2);
      const t = ctx.currentTime, durata = 0.45 + 0.5 * forza;
      const s = ctx.createBufferSource(); s.buffer = rumore; s.loop = true;
      const f = ctx.createBiquadFilter(); f.type = 'bandpass'; f.Q.value = 7;
      f.frequency.setValueAtTime(820, t); f.frequency.linearRampToValueAtTime(1250, t + durata);
      const g = ctx.createGain();
      g.gain.setValueAtTime(0.0001, t); g.gain.linearRampToValueAtTime(0.32 * forza, t + 0.04); g.gain.exponentialRampToValueAtTime(0.001, t + durata);
      s.connect(f); f.connect(g); g.connect(bus); s.start(t, Math.random() * 0.3, durata + 0.05);
      const o = ctx.createOscillator(); o.type = 'triangle';
      o.frequency.setValueAtTime(690, t); o.frequency.linearRampToValueAtTime(960, t + durata);
      const go = ctx.createGain();
      go.gain.setValueAtTime(0.0001, t); go.gain.linearRampToValueAtTime(0.05 * forza, t + 0.05); go.gain.exponentialRampToValueAtTime(0.001, t + durata);
      o.connect(go); go.connect(bus); o.start(t); o.stop(t + durata + 0.05);
    },
    sparoNemico: () => raro('z', 90, () => colpo(0.05, 1500, 0.05)),
    contraerea: () => raro('aa', 120, () => colpo(0.08, 900, 0.07)),
    cannone: () => raro('c', 300, () => colpo(0.25, 160, 0.12)),
    flak: () => raro('f', 200, () => colpo(0.5, 120, 0.45)),
    // la radio: uno scroscio di statica prima della voce (24/11)
    radio: () => { colpo(0.25, 1700, 0.05); colpo(0.08, 2600, 0.04); },
    colpito: () => raro('h', 70, () => colpo(0.08, 3200, 0.35)),
    esplosione: (forza = 1) => colpo(0.8, 260, 0.6 * forza),
    // (16/12, D1) le armi d'attacco, solo se i suoni registrati mancano: lo sgancio è un colpo secco di ganci, i razzi un soffio che sale
    sgancio: () => { colpo(0.12, 900, 0.3); colpo(0.5, 700, 0.12); },
    razzi: () => { colpo(0.7, 2200, 0.28); colpo(0.25, 600, 0.3); },
    // il tuono: un colpo secco se è vicino, poi un brontolio basso che si allunga
    tuono(forza) {
      if (!ctx || !rumore) return;
      const t = ctx.currentTime;
      for (const [ritardo, durata, freq, f] of [[0, 0.5, 300, 0.5 * forza * forza], [0.08, 3.2, 90, 0.7 * forza], [0.6, 2.6, 60, 0.45 * forza]]) {
        const s = ctx.createBufferSource(); s.buffer = rumore; s.loop = true;
        const fl = ctx.createBiquadFilter(); fl.type = 'lowpass'; fl.frequency.value = freq;
        const g = ctx.createGain();
        g.gain.setValueAtTime(0.0001, t + ritardo); g.gain.linearRampToValueAtTime(Math.max(0.002, f), t + ritardo + 0.06);
        g.gain.exponentialRampToValueAtTime(0.001, t + ritardo + durata);
        s.connect(fl); fl.connect(g); g.connect(bus);
        s.start(t + ritardo, Math.random() * 0.3); s.stop(t + ritardo + durata + 0.1);
      }
    },
    // pioggia 0..1 (0 = smette)
    pioggia(f) { if (scroscio) scroscio.gain.setTargetAtTime(0.06 * f, ctx.currentTime, 0.5); },
    // musica: volume 0..1 (0 = spenta), forza (1 in volo, bassa in pausa, 0 ferma) e quale: 'menu' (il brano del menu,
    // colonna.js) o 'volo' (la fila dei brani)
    musica(volume, forza, quale = 'volo') { voglia = { volume, forza, quale }; applicaMusica(); },
    // (15/12) la musica che segue l'azione (audio/gioco.js → colonna.js): l'intensità 0..1 e l'abbassamento sotto un
    // colpo forte (quanto 0..1, per circa `secondi`, dall'istante `quando` dell'orologio dell'audio)
    intensita(x) { musica?.intensita?.(x); },
    // (16/12) fanfara o lamento a fine volo (finale.js, dentro colonna.js)
    finaleMusica(vittoria) { musica?.finale?.(vittoria); },
    // (16/12) gli strati dell'asso e del boss ('asso' | 'boss' | null) e il silenzio drammatico della kill cam
    stratoMusica(quale) { musica?.strato?.(quale); },
    silenzioKillcam(si) { musica?.silenzioDrammatico?.(si); },
    abbassaMusica(quanto, secondi, quando) { musica?.abbassa?.(quanto, secondi, quando); },
    // l'audio suona davvero: il contesto c'è ed è partito (i browser lo lasciano fermo finché non si tocca la pagina)
    pronto: () => !!ctx && ctx.state === 'running',
    // effetti: volume 0..1 (0 = muti), si ricorda anche prima che l'audio esista
    effetti(v) { livelloEffetti = v; if (bus) bus.gain.setTargetAtTime(v, ctx.currentTime, 0.03); },
    ferma() { if (ctx) { volume.gain.setTargetAtTime(0, ctx.currentTime, 0.05); scroscio.gain.setTargetAtTime(0, ctx.currentTime, 0.1); } },
    // (9/12) volume generale 0..1 (Impostazioni → Audio), si ricorda anche prima che l'audio esista
    generale(v) { livelloGenerale = v; if (generale) generale.gain.setTargetAtTime(v, ctx.currentTime, 0.03); },
    // l'orologio dell'audio (secondi), per tenere il trailer a tempo con la sua musica; null se l'audio non c'è
    ora: () => (ctx && ctx.state === 'running' ? ctx.currentTime : null),
    // (10/12) le prese per i suoni registrati del trailer (apertura/fonica.js): il contesto, l'ingresso degli effetti (il
    // loro volume, poi il generale), quello della musica, il generale (il trailer ci arriva da un suo limitatore, con
    // musica ed effetti insieme) e il livello del cursore Effetti. null finché l'audio non esiste
    prese: () => (ctx ? { ctx, effetti: bus, musica: uscitaMusica, generale, livelloEffetti } : null),

    // ---- (9/12) i suoni delle riprese: trailer d'apertura e menu dal vivo (apertura/) ----
    // la musica del trailer, già decodificata (decodifica() qui sotto): parte adesso (o fra `ritardo` s) dal secondo
    // `da`, al volume v. Torna { ferma(secondi) } per sfumarla; passa da uscitaMusica, quindi anche dal volume generale
    suonaBrano(buffer, v, da = 0, ritardo = 0) {
      if (!ctx || !buffer) return null;
      const sorg = ctx.createBufferSource(); sorg.buffer = buffer;
      const g = ctx.createGain(); g.gain.value = v;
      sorg.connect(g); g.connect(uscitaMusica);
      const t = ctx.currentTime + ritardo;
      sorg.start(t, Math.max(0, da));
      return {
        t0: t - da,
        volume(nv) { g.gain.setTargetAtTime(nv, ctx.currentTime, 0.05); },
        ferma(secondi = 0.4) {
          const t1 = ctx.currentTime;
          g.gain.cancelScheduledValues(t1); g.gain.setValueAtTime(g.gain.value, t1);
          g.gain.linearRampToValueAtTime(0.0001, t1 + Math.max(0.02, secondi));
          try { sorg.stop(t1 + Math.max(0.02, secondi) + 0.05); } catch { /* già fermo */ }
        },
      };
    },
    // l'ambiente delle riprese: coro dei motori della formazione (0..1) e vento (0..1), sfumati in `tempo` secondi.
    // giri: il tono dei motori (1 = crociera; più alto in picchiata)
    ambiente(motori, aria, tempo = 0.5, giri = 1) {
      if (!ctx) return;
      const t = ctx.currentTime;
      coro.gain.setTargetAtTime(0.11 * motori, t, tempo / 3);
      vento.gain.setTargetAtTime(0.05 * aria, t, tempo / 3);
      coroOsc.forEach((o, i) => o.frequency.setTargetAtTime([84, 87.3, 90.9, 42.4][i] * giri, t, 0.25));
    },
    // un aereo che passa vicino: il ronzio del motore sale, scende di tono al passaggio (Doppler) e si allontana, con il
    // soffio dell'aria; il suono va da pan0 a pan1. Il passaggio vero è a `durata` × 0,45 dall'inizio
    passaggio(durata = 1.6, pan0 = 0.7, pan1 = -0.7, forza = 1, ritardo = 0) {
      if (!ctx) return;
      const t = ctx.currentTime + ritardo, picco = t + durata * 0.45;
      const o = ctx.createOscillator(); o.type = 'sawtooth';
      o.frequency.setValueAtTime(118, t); o.frequency.linearRampToValueAtTime(108, picco - 0.05);
      o.frequency.exponentialRampToValueAtTime(74, picco + 0.25); o.frequency.linearRampToValueAtTime(70, t + durata);
      const o2 = ctx.createOscillator(); o2.type = 'square'; o2.frequency.setValueAtTime(59, t); o2.frequency.exponentialRampToValueAtTime(37, picco + 0.25);
      const lp = ctx.createBiquadFilter(); lp.type = 'lowpass'; lp.Q.value = 1.2;
      lp.frequency.setValueAtTime(500, t); lp.frequency.exponentialRampToValueAtTime(2600, picco); lp.frequency.exponentialRampToValueAtTime(420, t + durata);
      const g = ctx.createGain();
      g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(0.24 * forza, picco);
      g.gain.exponentialRampToValueAtTime(0.0005, t + durata);
      const g2 = ctx.createGain(); g2.gain.value = 0.5;
      o.connect(lp); o2.connect(g2); g2.connect(lp); lp.connect(g);
      const pn = panna(g, pan0);
      if (pn) { pn.pan.setValueAtTime(pan0, t); pn.pan.linearRampToValueAtTime(pan1, t + durata * 0.7); }
      o.start(t); o2.start(t); o.stop(t + durata + 0.05); o2.stop(t + durata + 0.05);
      // il soffio dell'aria spostata, più acuto all'arrivo e grave dopo
      soffio(t + durata * 0.2, durata * 0.7, 'bandpass', [2400, 380], 0.16 * forza, (pan0 + pan1) / 2, durata * 0.25, 0.7);
    },
    // una grande esplosione: lo schiocco, il corpo che si scurisce, il tonfo sotto e la coda che rotola. distanza 0..1:
    // da lontano arriva più scura, più piccola e senza schiocco
    boato(forza = 1, distanza = 0, pan = 0, ritardo = 0) {
      if (!ctx) return;
      const t = ctx.currentTime + ritardo, vicino = 1 - distanza;
      if (vicino > 0.3) soffio(t, 0.16, 'highpass', 1800, 0.35 * forza * vicino, pan, 0.002);
      soffio(t, 1.2 + 1.3 * forza, 'lowpass', [1400 * (0.4 + 0.6 * vicino), 160], 0.75 * forza * (0.5 + 0.5 * vicino), pan, 0.006, 0.6);
      tonfo(t, 0.7 + 0.3 * forza, 78, 32, 0.6 * forza * (0.6 + 0.4 * vicino), pan);
      soffio(t + 0.25, 2.6 * forza, 'lowpass', [380, 90], 0.3 * forza, -pan * 0.5, 0.4, 0.5);
    },
    // uno scoppio della contraerea pesante: secco e cavo (pan: dove sta, distanza 0..1)
    scoppio(forza = 1, distanza = 0.5, pan = 0, ritardo = 0) {
      if (!ctx) return;
      const t = ctx.currentTime + ritardo, vicino = 1 - distanza;
      soffio(t, 0.09, 'bandpass', 1300, 0.28 * forza * vicino, pan, 0.002, 0.9);
      soffio(t, 0.55 + 0.4 * distanza, 'lowpass', [900 * (0.5 + 0.5 * vicino), 140], 0.42 * forza * (0.35 + 0.65 * vicino), pan, 0.004, 0.7);
      tonfo(t, 0.35, 110, 48, 0.32 * forza * vicino, pan);
    },
    // una raffica di mitragliatrici del giocatore: n colpi ogni `passo` secondi, già in fila sull'orologio dell'audio
    // (a tempo anche se un fotogramma tarda)
    raffica(n = 10, passo = 0.072, forza = 1, pan = 0, ritardo = 0) {
      if (!ctx || !colpiArma.length) return;
      const t = ctx.currentTime + ritardo;
      for (let k = 0; k < n; k++) {
        const sorg = ctx.createBufferSource(); sorg.buffer = colpiArma[Math.floor(Math.random() * colpiArma.length)];
        sorg.playbackRate.value = 0.94 + Math.random() * 0.12;
        const g = ctx.createGain(); g.gain.value = FORZA_COLPO * forza * (0.88 + Math.random() * 0.12);
        sorg.connect(g); panna(g, pan + (k % 2 ? 0.1 : -0.1));
        sorg.start(t + k * passo + Math.random() * 0.006);
      }
    },
    // le mitragliere delle navi e degli Zero da lontano: colpi corti e chiari, un po' a caso
    crepitio(n = 8, passo = 0.09, forza = 1, pan = 0, ritardo = 0) {
      if (!ctx) return;
      const t = ctx.currentTime + ritardo;
      for (let k = 0; k < n; k++) soffio(t + k * passo * (0.8 + Math.random() * 0.4), 0.06, 'bandpass', 900 + Math.random() * 700, 0.09 * forza, pan, 0.002, 1.1);
    },
    // colpi a segno sul metallo (scintille sullo Zero, sul ponte)
    metallo(forza = 1, pan = 0, ritardo = 0) {
      if (!ctx) return;
      const t = ctx.currentTime + ritardo;
      soffio(t, 0.07, 'highpass', 3200, 0.22 * forza, pan, 0.001);
      tonfo(t, 0.08, 900, 400, 0.05 * forza, pan);
    },
  };
}

// (9/12) un file audio intero in memoria (la musica del trailer, sample per sample a tempo con le immagini). Si
// decodifica con un contesto «fuori linea», che i browser lasciano usare anche prima del primo tocco: così il trailer è
// pronto prima che l'audio sia sbloccato. Il buffer vale per qualunque contesto. (10/12) frequenza e canali: i suoni
// registrati del trailer sono mono a 32 kHz (apertura/suoni), decodificati così occupano un terzo della memoria
export async function decodifica(url, frequenza = 44100, canali = 2) {
  const r = await fetch(url, { credentials: 'same-origin' });
  if (!r.ok) throw new Error(`HTTP ${r.status}`);
  const dati = await r.arrayBuffer();
  const OAC = window.OfflineAudioContext || window.webkitOfflineAudioContext;
  if (!OAC) throw new Error('niente OfflineAudioContext');
  const c = new OAC(canali, 1, frequenza);
  return await new Promise((ok, ko) => { const p = c.decodeAudioData(dati, ok, ko); if (p && p.catch) p.catch(ko); });
}
