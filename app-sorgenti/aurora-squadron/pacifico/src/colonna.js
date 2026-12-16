// Aurora Squadron: Pacific 1942 — la colonna sonora: brani veri scelti da Davide (25/11, «musiche più decenti»), in
// fila a caso, uno dopo l'altro, senza ripetere lo stesso brano due volte di seguito. Crediti in CREDITS.md.
//
// Stessa interfaccia della marcia fatta in codice (musica.js: suona, ferma, volume), che resta come riserva: se un
// brano non si carica (rete assente, formato non letto) suona la marcia, così il gioco non resta mai muto.
// I file si leggono a pezzi mentre suonano (un elemento <audio>, non tutto in memoria) e passano per il contesto
// audio del gioco, così il cursore del volume e la pausa li comandano come prima.
//
// (15/12, Davide: «usa la cartella di musica nuova per dare dignità al gioco», poi «nuovi e vecchi insieme») In volo
// sedici brani: gli undici nuovi (Pixabay, Content License: uso commerciale anche in un'app, crediti in CREDITS.md;
// ricodificati a 96 kbps con il silenzio tolto e lo stesso volume percepito, −15,4 LUFS) e i cinque di prima. La musica
// SEGUE L'AZIONE: audio/gioco.js calcola un'intensità (0,3 calma, 0,6 nemici in vista, 1 combattimento) e qui
//   · il brano nuovo si sceglie dalla fila giusta: «attesa» (i brani più radi, che crescono: pattuglia, avvicinamento) o
//     «battaglia» (i più fitti di colpi e percussioni). Le due file le ha decise la misura degli attacchi al secondo
//     (strumenti: 1,6-3,3 contro 3,9-5,3) e dei tratti piano;
//   · se il combattimento comincia mentre suona un brano d'attesa (e dura), il brano sfuma e parte uno di battaglia; dopo
//     mezzo minuto di calma si torna all'attesa;
//   · con l'intensità bassa la musica è un po' più piano e più scura (un passa-basso), così lascia spazio al motore e
//     al vento; nel combattimento è piena;
//   · un colpo forte vicino (esplosione, colpi presi) la abbassa per un attimo (abbassa()).
// g: guadagno del brano in dB, per portare i cinque vecchi allo stesso volume dei nuovi (misurati −15,0 · −15,6 ·
// −9,5 · −14,7 · −13,1 LUFS). entra: da dove parte un brano di battaglia (s), per saltare un'introduzione piano: chi
// entra in combattimento vuole la musica piena subito, non quattro secondi di quasi silenzio (misurato: il primo tratto
// di 3 s a non più di 4 dB sotto la media del brano)
import { creaFinale } from './finale.js';
import { creaStrati } from './musica-strati.js';
import { creaGiappone } from './musica-giappone.js';
// (16/12) più reattiva: gli strati dell'asso e del boss (musica-strati.js), il brano del menu dalla parte del Giappone
// (musica-giappone.js, scelta 'menuGiap') e il silenzio drammatico della kill cam (silenzioDrammatico()). Tutto in codice.

const brano = (f, fila, g = 0, entra = 0) => ({ url: new URL(`./musica/${f}.mp3`, import.meta.url).href, fila, g, entra });
const BRANI = [
  brano('senormusica81-epic-3', 'battaglia', -2.3, 4.0),
  brano('cyberwave-orchestra-combat-loop', 'battaglia', -0.4),
  brano('electroanimals-air', 'battaglia', 0.2),
  brano('playlistsons-combat', 'battaglia', -0.7),
  brano('muzaproduction-air-combat', 'battaglia', -5.9, 2.2),
  brano('apalonbeats-war', 'battaglia'),
  brano('india-happy-war-drums', 'battaglia', 0, 18.5),
  brano('rinesh-the-war', 'battaglia', 0, 4.7),
  brano('viacheslavstarostin-war-music', 'battaglia'),
  brano('atlasaudio-war-epic', 'attesa'),
  brano('dennish18-military-battle-ww2', 'attesa'),
  brano('nastelbom-war', 'attesa'),
  brano('paulyudin-war', 'attesa'),
  brano('the-mountain-war', 'attesa'),
  brano('yevhenastafiev-military-war', 'attesa'),
  brano('yevhenastafiev-war-trailer', 'attesa'),
];
// la soglia dell'intensità sopra cui si vuole un brano di battaglia, e quanto deve durare prima di cambiare brano
const BATTAGLIA = 0.75, DURA_BATTAGLIA = 4, DURA_CALMA = 30, MINIMO_BRANO = 15;

// La musica del menu (e della schermata di fine volo). (4/12 sera, Davide: «prevedi anche una musichetta per il menu»)
// prima era la parte calma di Epic 3. (6/12, Davide: «il menu deve avere una sua melodia a parte, due tre canzoncine
// diverse (ricorda sempre roba diritti per apple store)») Ora tre brani orchestrali solo suoi, mai in volo, di Kevin
// MacLeod (incompetech.com): licenza CC BY 4.0, uso commerciale permesso anche in un'app, basta il credito (CREDITS.md e
// crediti del menu). Ricodificati come gli altri (96 kbps, silenzio finale tolto, stesso volume percepito -17 LUFS, un
// filo sotto la musica del volo). In fila a caso, senza ripetere lo stesso due volte di seguito; finito uno parte il
// prossimo. Si scarica solo il brano che suona (circa 2 MB)
const BRANI_MENU = [
  new URL('./musica/kevin-macleod-at-launch.mp3', import.meta.url).href,
  new URL('./musica/kevin-macleod-americana.mp3', import.meta.url).href,
  new URL('./musica/kevin-macleod-thaxted.mp3', import.meta.url).href,
];

export function creaColonna(ctx, destinazione, riserva) {
  const finale = creaFinale(ctx, destinazione);
  const uscita = ctx.createGain(); uscita.gain.value = 0; uscita.connect(destinazione);
  // (15/12) prima del volume: il guadagno del brano, il passa-basso dell'intensità e l'abbassamento sotto i colpi
  const guadagno = ctx.createGain(); guadagno.gain.value = 1;
  const scuro = ctx.createBiquadFilter(); scuro.type = 'lowpass'; scuro.frequency.value = 20000; scuro.Q.value = 0.5;
  const sotto = ctx.createGain(); sotto.gain.value = 1;
  // drama: il silenzio drammatico della kill cam, dopo l'abbassamento dei colpi e prima del volume
  const drama = ctx.createGain(); drama.gain.value = 1;
  guadagno.connect(scuro); scuro.connect(sotto); sotto.connect(drama); drama.connect(uscita);
  const strati = creaStrati(ctx, sotto), giap = creaGiappone(ctx, drama);
  let stratoVoluto = null; const LIVELLO_STRATO = 0.7;
  const audio = new Audio();
  audio.preload = 'auto';
  let sorgente = null, acceso = false, guasta = false, volume = 0.5, forza = 1, ultimo = -1, ultimoMenu = -1;
  // scelta: cosa chiede il gioco ('menu' o 'volo') · inCorso: cosa c'è caricato nell'elemento <audio> · silenzio: tra
  // un brano e l'altro (cambio o ripresa del menu) il volume resta a zero, qualunque cosa chieda il cursore
  let scelta = 'volo', inCorso = null, silenzio = false, giro = 0;
  // l'intensità dell'azione (audio/gioco.js) e da quando dura quella di adesso; quando è partito il brano
  let intensita = 0.3, alta = 0, bassa = 0, partitoAl = 0, mutaIntensita = 1, chiestaAl = -1;
  try { sorgente = ctx.createMediaElementSource(audio); sorgente.connect(guadagno); } catch { guasta = true; }

  const livello = () => (silenzio ? 0 : volume * 0.8 * forza * mutaIntensita);
  const metti = src => { audio.src = src; if (acceso) audio.play().catch(() => {}); };
  // un brano a caso della lista, mai quello appena suonato
  const aCaso = (lista, prima) => {
    let i = Math.floor(Math.random() * lista.length);
    if (lista.length > 1 && i === prima) i = (i + 1) % lista.length;
    return i;
  };
  // il prossimo brano del volo, dalla fila che va con l'intensità di adesso (mai quello appena suonato)
  function prossimo() {
    giap.ferma();
    const fila = intensita >= BATTAGLIA ? 'battaglia' : 'attesa';
    const scelti = BRANI.map((b, i) => i).filter(i => BRANI[i].fila === fila && i !== ultimo);
    ultimo = scelti[Math.floor(Math.random() * scelti.length)]; inCorso = 'volo';
    guadagno.gain.value = Math.pow(10, BRANI[ultimo].g / 20);
    partitoAl = ctx.currentTime; alta = bassa = 0;
    // un brano di battaglia parte dal suo tratto pieno (#t=: il frammento dei media, letto da tutti i browser)
    const da = BRANI[ultimo].entra;
    metti(da ? `${BRANI[ultimo].url}#t=${da}` : BRANI[ultimo].url);
  }
  function prossimoMenu() {
    giap.ferma();
    ultimoMenu = aCaso(BRANI_MENU, ultimoMenu); inCorso = 'menu';
    guadagno.gain.value = 1; scuro.frequency.value = 20000; mutaIntensita = 1;
    metti(BRANI_MENU[ultimoMenu]);
  }
  // il menu dalla parte del Giappone: il brano in codice al posto dei file (l'elemento <audio> sta fermo)
  function prossimoGiap() { inCorso = 'menuGiap'; audio.pause(); mutaIntensita = 1; scuro.frequency.value = 20000; if (acceso) giap.suona(); }
  // il brano di ciò che si è scelto (menu, menu giapponese o volo); a brano finito, il prossimo della stessa lista
  const carica = () => { if (scelta === 'menu') prossimoMenu(); else if (scelta === 'menuGiap') prossimoGiap(); else prossimo(); applicaStrato(); };
  const avanti = () => (inCorso === 'menu' ? prossimoMenu() : inCorso === 'menuGiap' ? undefined : prossimo());
  // abbassa fino a zero in `secondi`, fa `poi` e torna al volume giusto; un cambio più nuovo annulla quelli vecchi
  function sfumaE(secondi, poi) {
    const mio = ++giro;
    silenzio = true;
    uscita.gain.setTargetAtTime(0, ctx.currentTime, secondi / 4);
    setTimeout(() => {
      if (mio !== giro) return;
      poi();
      silenzio = false;
      if (acceso) uscita.gain.setTargetAtTime(livello(), ctx.currentTime, 0.4);
    }, secondi * 1000);
  }
  audio.addEventListener('ended', avanti);
  // un brano rotto: si prova il successivo; due errori di fila, e si passa alla marcia per il resto della partita
  let errori = 0;
  audio.addEventListener('playing', () => { errori = 0; });
  audio.addEventListener('error', () => {
    if (++errori >= 2) { guasta = true; if (acceso) { audio.pause(); riserva.volume(volume, forza); riserva.suona(forza); } return; }
    avanti();
  });

  // lo strato suona solo in volo, con la musica accesa
  function applicaStrato() { strati.strato(acceso && inCorso === 'volo' && !guasta ? stratoVoluto : null, stratoVoluto === 'boss' ? 1.2 : 1.1); }
  return {
    // 'menu', 'menuGiap' o 'volo'. A musica ferma il cambio si fa alla prossima partenza; a musica accesa sfuma e cambia
    scegli(quale) {
      if (quale === scelta) return;
      scelta = quale;
      if (guasta || !acceso || !inCorso) return;
      sfumaE(0.35, carica);
    },
    suona(f = 1) {
      forza = f;
      if (guasta) { riserva.volume(volume, f); riserva.suona(f); return; }
      if (!acceso) {
        acceso = true;
        if (inCorso !== scelta) { ++giro; silenzio = false; carica(); } else if (inCorso === 'menuGiap') giap.suona(); else audio.play().catch(() => {});
        applicaStrato();
      }
      uscita.gain.setTargetAtTime(livello(), ctx.currentTime, 0.4);
    },
    ferma() {
      riserva.ferma();
      if (!acceso) return;
      acceso = false; giap.ferma(); strati.strato(null);
      uscita.gain.setTargetAtTime(0, ctx.currentTime, 0.15);
      setTimeout(() => { if (!acceso) audio.pause(); }, 400);
    },
    volume(v, f = 1) {
      volume = v; forza = f;
      if (guasta) { riserva.volume(v, f); return; }
      if (acceso) uscita.gain.setTargetAtTime(livello(), ctx.currentTime, 0.1);
    },
    // (15/12) l'intensità dell'azione 0..1 (audio/gioco.js, a ogni fotogramma del volo): suono e scelta dei brani
    intensita(x) {
      if (guasta || inCorso !== 'volo') return;
      const t = ctx.currentTime, dt = chiestaAl < 0 ? 0 : Math.min(0.25, Math.max(0, t - chiestaAl)); chiestaAl = t;
      intensita = x;
      scuro.frequency.setTargetAtTime(1400 + 18600 * Math.pow(Math.min(1, x), 1.6), t, 0.3);
      const m = 0.8 + 0.3 * Math.min(1, x);   // calma −1 dB, combattimento +0,8 dB (misurato: effetti 4-6 dB sopra)
      if (Math.abs(m - mutaIntensita) > 0.01) { mutaIntensita = m; if (acceso && !silenzio) uscita.gain.setTargetAtTime(livello(), t, 0.5); }
      if (!acceso || silenzio || scelta !== 'volo') return;
      // battaglia che dura su un brano d'attesa, o calma che dura su un brano di battaglia: si cambia brano
      alta = x >= BATTAGLIA ? alta + dt : 0;
      bassa = x < 0.45 ? bassa + dt : 0;
      const fila = ultimo >= 0 ? BRANI[ultimo].fila : null;
      const suonato = t - partitoAl;
      if (fila === 'attesa' && alta > DURA_BATTAGLIA && suonato > MINIMO_BRANO) sfumaE(1.6, prossimo);
      else if (fila === 'battaglia' && bassa > DURA_CALMA && suonato > MINIMO_BRANO * 2) sfumaE(3, prossimo);
    },
    // (16/12) 'asso', 'boss' o null: lo strato che entra sopra il brano del volo (musica-strati.js)
    strato(quale) { stratoVoluto = quale || null; applicaStrato(); },
    // (16/12) la kill cam: la musica cala quasi a zero (resta un fruscio) con un tonfo sordo, e torna piano a fine ripresa
    silenzioDrammatico(si) {
      const t = ctx.currentTime;
      drama.gain.cancelScheduledValues(t);
      if (si) {
        drama.gain.setTargetAtTime(0.04, t, 0.07);
        if (acceso && volume > 0) {   // il tonfo: un colpo grave che muore in un secondo
          const o = ctx.createOscillator(); o.type = 'sine'; o.frequency.setValueAtTime(70, t); o.frequency.exponentialRampToValueAtTime(34, t + 0.5);
          const g = ctx.createGain(); g.gain.setValueAtTime(0.5, t); g.gain.exponentialRampToValueAtTime(0.001, t + 1.1);
          o.connect(g); g.connect(uscita); o.start(t); o.stop(t + 1.2);
        }
      } else drama.gain.setTargetAtTime(1, t + 0.15, 0.7);
    },
    // (16/12) il finale del volo: il brano si abbassa e sopra suona la fanfara (vittoria) o il lamento (sconfitta)
    finale(vittoria) {
      const durata = finale.suona(vittoria, volume * forza);
      if (durata) this.abbassa(0.7, durata, ctx.currentTime);
    },
    // (15/12) un colpo forte: la musica scende di `quanto` (0..1) all'istante `quando` (orologio dell'audio) e torna su
    // piano in circa `secondi`
    abbassa(quanto, secondi = 1, quando = ctx.currentTime) {
      const t = Math.max(ctx.currentTime, quando);
      sotto.gain.cancelScheduledValues(t);
      sotto.gain.setTargetAtTime(Math.max(0.2, 1 - quanto), t, 0.03);
      sotto.gain.setTargetAtTime(1, t + 0.15, Math.max(0.1, secondi / 3));
    },
  };
}
