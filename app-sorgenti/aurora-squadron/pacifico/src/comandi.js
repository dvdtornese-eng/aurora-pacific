// Aurora Squadron: Pacific 1942 — comandi: telefono, mouse e tastiera, gamepad.
//
// Ogni dispositivo viene ridotto allo stesso "comando" di numeri interi che la simulazione riceve a ogni passo
// (sx, sy da −100 a 100, b a bit). Solo questi numeri entrano nella registrazione: quello che succede qui dentro
// (curve, zone morte, arrotondamenti) può usare tutta la matematica che vuole, perché non viene rigiocato.

import { TASTO } from './sim/volo.js';
import { creaMira } from './mira.js';

const RAGGIO_STICK = 64;     // px: spostamento del pollice per avere lo stick pieno
const ZONA_MORTA = 0.06;
const GRADI = Math.PI / 180;
const INCLINA_ROLLIO = 32 * GRADI;   // inclinazione del telefono (come un volante) per avere la virata piena
const INCLINA_BECCHEGGIO = 22 * GRADI;   // inclinazione avanti/indietro per avere cabrata o picchiata piene
const VIBRA_LIVELLO = { piena: 1, leggera: 0.5, spenta: 0 };   // opzione VIBRATION: vale per gamepad e telefono

// (18/12) Il browser sa bloccare il puntatore? Il WebKit di Playwright su Linux non ha requestPointerLock, e [DA VERIFICARE] neppure
// iPadOS col trackpad: lì il volo non deve aspettare un clic che non può mai bloccare niente (main.js, conClic). `el` serve alle prove.
export const puntatoreBloccabile = (el = globalThis.Element) => !!el && !!el.prototype && 'requestPointerLock' in el.prototype;

// Mouse a puntatore libero (senza blocco): la cloche segue il cursore, spostato dal centro della finestra. Stessa corsa del puntatore
// bloccato (mira.js, CORSA 0,3) ma un po' più larga, perché il cursore si vede e deve restare dentro la finestra. Torna −1..1 (y giù).
const CORSA_LIBERA = 0.35;
export function clocheDaPosizione(x, y, larg, alt) {
  const r = Math.max(120, Math.min(larg, alt) * CORSA_LIBERA);
  return { x: clamp((x - larg / 2) / r, -1, 1), y: clamp((y - alt / 2) / r, -1, 1) };
}

export function creaComandi({ superficie, stick, pomello, tasti, manovra, carrello, ordini, armi = {} }) {
  const stato = {
    dispositivo: 'nessuno',      // 'tocco' | 'mouse' | 'tastiera' | 'gamepad'
    opzioni: { facile: true, inverti: false, aiuto: 'medio', autofuoco: true, vibra: 'piena', inclina: false, mancino: false },
    tocco: { id: null, ox: 0, oy: 0, x: 0, y: 0, t0: 0 },
    inclina: { ok: false, x: 0, y: 1, z: 0, tara: true, neutro: 0 },   // gravità letta dal telefono, nel verso dello schermo
    mouse: { attivo: false, x: 0, y: 0, fuoco: false, mosso: false },   // mosso: dopo l'ultimo «via» il cursore si è mosso (puntatore libero)
    senzaBlocco: false,          // il puntatore non si può bloccare (main.js lo decide): la cloche segue il cursore
    premuti: new Set(),          // tasti della tastiera
    bottoni: { FUOCO: new Set(), TURBO: new Set(), FRENO: new Set() },   // dita sui pulsanti a schermo
    gamepad: null,
    vibra: null,
    manovra: false,              // acrobazia chiesta (pulsante, doppio tocco, doppio clic, E, X del gamepad): vale una lettura
    carrello: false,             // carrello chiesto (pulsante GEAR, tasto G, Y del gamepad): vale una lettura, come l'acrobazia
    ordini: false,               // ordine ai gregari chiesto (pulsante, tasto T, B del gamepad): vale una lettura (regole 28)
    armi: 0,                     // armi d'attacco chieste (bit TASTO.BOMBA, GRAPPOLO, RAZZI): valgono una lettura, come il carrello (regole 31)
    tocco2: { t: -1, x: 0, y: 0 },   // ultimo tocco sulla parte destra, per riconoscere il doppio tocco
    padX: false, padY: false, padB: false, padCroce: [false, false, false],
    mira: creaMira(),            // il mouse come una cloche (vedi mira.js)
    puntaEVola: false,           // vero quando, in questa lettura, comanda il mouse
  };
  const chiediManovra = () => { stato.manovra = true; };
  const chiediCarrello = () => { stato.carrello = true; };
  const chiediOrdini = () => { stato.ordini = true; };
  const chiediArma = bit => { stato.armi |= bit; };
  const cloche = { sx: 0, sy: 0 };   // lo stick del mouse letto a ogni passo (sempre lo stesso oggetto)
  // il puntatore resta dentro il gioco: così si gira senza fermarsi al bordo dello schermo (Esc lo libera).
  // Va chiesto durante un clic o un tasto (non Esc): lo fanno il clic in volo, CLICK TO FLY, Invio e i pulsanti FLY e
  // RESUME (main.js). Il rifiuto del browser arriva come evento `pointerlockerror`, che main.js ascolta: qui la promessa
  // rifiutata si ingoia solo perché non finisca in console.
  function blocca() {
    if (document.pointerLockElement === superficie || !superficie.requestPointerLock) return;
    try { const p = superficie.requestPointerLock(); if (p && p.catch) p.catch(() => {}); } catch { /* non permesso */ }
  }

  // ---- tocco: lo stick compare dove si appoggia il pollice (metà sinistra dello schermo) ----
  superficie.addEventListener('pointerdown', e => {
    if (e.pointerType === 'mouse') {
      stato.dispositivo = 'mouse'; stato.mouse.attivo = true;
      stato.mouse.x = e.clientX; stato.mouse.y = e.clientY;
      if (e.button === 0) stato.mouse.fuoco = true;
      if (e.button === 2) chiediManovra();   // tasto destro = acrobazia (il doppio clic no: si spara cliccando)
      blocca();
      return;
    }
    stato.dispositivo = 'tocco';
    if (stato.tocco.id !== null) return;
    // la parte dei pulsanti: a destra, o a sinistra per i mancini (opzione LEFT-HANDED)
    if (stato.opzioni.mancino ? e.clientX < window.innerWidth * 0.4 : e.clientX > window.innerWidth * 0.6) {
      // la parte destra è dei pulsanti; due tocchi veloci nello spazio libero = acrobazia
      const t2 = stato.tocco2, ora = e.timeStamp;
      if (ora - t2.t < 320 && Math.hypot(e.clientX - t2.x, e.clientY - t2.y) < 70) { chiediManovra(); t2.t = -1; }
      else { t2.t = ora; t2.x = e.clientX; t2.y = e.clientY; }
      return;
    }
    const t = stato.tocco;
    t.id = e.pointerId; t.t0 = e.timeStamp; t.ox = t.x = e.clientX; t.oy = t.y = e.clientY;
    stick.style.transform = `translate(${t.ox}px, ${t.oy}px)`;
    pomello.style.transform = 'translate(0px, 0px)';
    stick.hidden = false;
    try { superficie.setPointerCapture(e.pointerId); } catch { /* dito già sollevato */ }
  });
  // mouse e touchpad: si ascolta tutta la finestra, non solo la superficie di gioco. Prima, passando sopra la barra in
  // alto o un pulsante, gli spostamenti non arrivavano e la mira restava ferma ("si blocca").
  window.addEventListener('pointermove', e => {
    if (e.pointerType !== 'mouse') return;
    stato.mouse.x = e.clientX; stato.mouse.y = e.clientY;
    if (stato.dispositivo !== 'gamepad' || Math.abs(e.movementX) + Math.abs(e.movementY) > 4) { stato.dispositivo = 'mouse'; stato.mouse.attivo = true; }
    // la cloche si muove solo in volo e col puntatore bloccato: senza, il volo è fermo e aspetta il clic (main.js)
    if (document.pointerLockElement && document.body.classList.contains('in-volo')) stato.mira.muovi(e.movementX || 0, e.movementY || 0);
    else if (stato.senzaBlocco && document.body.classList.contains('in-volo')) stato.mouse.mosso = true;   // puntatore libero: vale la posizione, vedi leggi()
  });
  // in volo lo scorrimento a due dita e il pizzico del touchpad non devono muovere o ingrandire la pagina
  const ferma = e => { if (document.body.classList.contains('in-volo')) e.preventDefault(); };
  window.addEventListener('wheel', ferma, { passive: false });
  window.addEventListener('gesturestart', ferma);   // Safari: pizzico
  window.addEventListener('gesturechange', ferma);

  superficie.addEventListener('pointermove', e => {
    if (e.pointerType === 'mouse') return;
    const t = stato.tocco;
    if (e.pointerId !== t.id) return;
    t.x = e.clientX; t.y = e.clientY;
    // se il pollice va oltre il raggio, lo stick lo segue (così non si "perde" il centro)
    let dx = t.x - t.ox, dy = t.y - t.oy;
    const d = Math.hypot(dx, dy), max = RAGGIO_STICK * 1.25;
    if (d > max) { t.ox += dx * (1 - max / d); t.oy += dy * (1 - max / d); dx = t.x - t.ox; dy = t.y - t.oy; stick.style.transform = `translate(${t.ox}px, ${t.oy}px)`; }
    const k = Math.min(1, RAGGIO_STICK / Math.max(1, Math.hypot(dx, dy)));
    pomello.style.transform = `translate(${dx * k}px, ${dy * k}px)`;
  });
  const lascia = e => {
    if (e.pointerType === 'mouse') { if (e.button === 0) stato.mouse.fuoco = false; return; }
    if (e.pointerId !== stato.tocco.id) return;
    const t = stato.tocco;
    // con l'inclinazione, un tocco breve e fermo sul lato dello stick ricentra il telefono: «questa è la posizione dritta»
    if (stato.opzioni.inclina && e.timeStamp - t.t0 < 250 && Math.hypot(t.x - t.ox, t.y - t.oy) < 10) stato.inclina.tara = true;
    t.id = null; stick.hidden = true;
  };
  superficie.addEventListener('pointerup', lascia);
  superficie.addEventListener('pointercancel', lascia);
  superficie.addEventListener('contextmenu', e => e.preventDefault());
  // Davide (23/11): il doppio clic NON fa più partire l'acrobazia. Chi spara cliccando di fila faceva un doppio clic
  // senza volerlo, e l'aereo partiva da solo in un tonneau o in un Immelmann: sembrava che qualcosa togliesse i
  // comandi ("soprattutto girando a sinistra"). Col mouse l'acrobazia è il tasto destro (o E).
  superficie.addEventListener('dblclick', e => e.preventDefault());
  // pulsante delle acrobazie a schermo
  if (manovra) manovra.addEventListener('pointerdown', e => { e.preventDefault(); e.stopPropagation(); chiediManovra(); if (e.pointerType !== 'mouse') { stato.dispositivo = 'tocco'; tic(); } });
  // pulsante del carrello a schermo (compare solo vicino al suolo, vedi main.js)
  if (carrello) carrello.addEventListener('pointerdown', e => { e.preventDefault(); e.stopPropagation(); chiediCarrello(); if (e.pointerType !== 'mouse') { stato.dispositivo = 'tocco'; tic(); } });

  // pulsante degli ordini ai gregari (compare solo se ci sono gregari, vedi main.js)
  if (ordini) ordini.addEventListener('pointerdown', e => { e.preventDefault(); e.stopPropagation(); chiediOrdini(); if (e.pointerType !== 'mouse') { stato.dispositivo = 'tocco'; tic(); } });

  // pulsanti delle armi d'attacco (compaiono solo se la partita le ha, vedi main.js): bomba, grappolo, razzi
  for (const [bit, el] of [[TASTO.BOMBA, armi.bomba], [TASTO.GRAPPOLO, armi.grappolo], [TASTO.RAZZI, armi.razzi]]) {
    if (el) el.addEventListener('pointerdown', e => { e.preventDefault(); e.stopPropagation(); chiediArma(bit); if (e.pointerType !== 'mouse') { stato.dispositivo = 'tocco'; tic(); } });
  }

  // ---- pulsanti a schermo (destra): ogni dito si conta a parte, così si può tenere turbo e fuoco insieme ----
  for (const [nome, el] of Object.entries(tasti)) {
    const insieme = stato.bottoni[nome];
    el.addEventListener('pointerdown', e => { e.preventDefault(); e.stopPropagation(); insieme.add(e.pointerId); el.classList.add('premuto'); try { el.setPointerCapture(e.pointerId); } catch { /* dito già sollevato */ } if (e.pointerType !== 'mouse') { stato.dispositivo = 'tocco'; tic(); } });
    const via = e => { insieme.delete(e.pointerId); if (!insieme.size) el.classList.remove('premuto'); };
    el.addEventListener('pointerup', via);
    el.addEventListener('pointercancel', via);
    el.addEventListener('lostpointercapture', via);
  }

  // ---- tastiera ----
  window.addEventListener('keydown', e => {
    if (e.repeat) return;
    stato.premuti.add(e.code);
    if (['ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight', 'KeyW', 'KeyA', 'KeyS', 'KeyD'].includes(e.code)) stato.dispositivo = 'tastiera';
    if (e.code === 'Space' || e.code.startsWith('Arrow')) e.preventDefault();
    if (e.code === 'KeyE' || e.code === 'KeyR') chiediManovra();
    if (e.code === 'KeyG') chiediCarrello();
    if (e.code === 'KeyT') chiediOrdini();   // Tell the wingmen
    if (e.code === 'Digit1' || e.code === 'Numpad1') chiediArma(TASTO.BOMBA);
    if (e.code === 'Digit2' || e.code === 'Numpad2') chiediArma(TASTO.GRAPPOLO);
    if (e.code === 'Digit3' || e.code === 'Numpad3') chiediArma(TASTO.RAZZI);
  });
  window.addEventListener('keyup', e => stato.premuti.delete(e.code));
  window.addEventListener('blur', () => { stato.premuti.clear(); stato.mouse.fuoco = false; for (const s of Object.values(stato.bottoni)) s.clear(); });

  // ---- lettura del comando per il passo corrente ----
  // s: la partita in corso (per sapere dove guarda l'aereo); dt: secondi dall'ultima lettura
  function leggi(s, dt = 1 / 60) {
    let sx = 0, sy = 0, fuoco = false, turbo = false, freno = false;
    const k = stato.premuti;

    // gamepad (il primo collegato)
    const pads = navigator.getGamepads ? navigator.getGamepads() : [];
    let gp = null;
    for (const p of pads) if (p && p.connected) { gp = p; break; }
    stato.gamepad = gp;
    if (gp) {
      const ax = curva(gp.axes[0] || 0), ay = curva(gp.axes[1] || 0);
      const tasto = i => !!(gp.buttons[i] && (gp.buttons[i].pressed || gp.buttons[i].value > 0.4));
      if (ax || ay || tasto(0) || tasto(5) || tasto(6) || tasto(7)) stato.dispositivo = 'gamepad';
      if (stato.dispositivo === 'gamepad') {
        sx = ax;
        sy = ay;                               // classico dei giochi di volo: stick avanti = picchiata
        fuoco = tasto(0) || tasto(5);
        turbo = tasto(7); freno = tasto(6);
      }
      // Mappa completa (16/12; prima Y valeva carrello e cambio vista insieme, B ordini e sguardo dietro insieme):
      //   A / RB fuoco · RT turbo · LT freno · X acrobazia · Y carrello · LB ordine ai gregari
      //   B (tenuto) guardare dietro, in main.js · croce giù o R3 cambio vista, in main.js · croce su/sinistra/destra armi
      const x = tasto(2);
      if (x && !stato.padX) chiediManovra();
      stato.padX = x;
      const y = tasto(3);
      if (y && !stato.padY) chiediCarrello();
      stato.padY = y;
      const lb = tasto(4);
      if (lb && !stato.padB) chiediOrdini();
      stato.padB = lb;
      // vibrazione leggera mentre si spara (solo effetto): un colpetto ogni ~0,12 s
      if (stato.dispositivo === 'gamepad' && (tasto(0) || tasto(5)) && adesso() - ultimoRombo > 120) { ultimoRombo = adesso(); vibra(0.12, 50, true); }
      // croce: su = bomba, sinistra = grappolo, destra = razzi, alla pressione
      [12, 14, 15].forEach((i, n) => {
        const c = tasto(i);
        if (c && !stato.padCroce[n]) chiediArma([TASTO.BOMBA, TASTO.GRAPPOLO, TASTO.RAZZI][n]);
        stato.padCroce[n] = c;
      });
    }

    const tocca = stato.dispositivo === 'tocco' || (stato.dispositivo === 'nessuno' && grossolano.matches);
    if (tocca) {
      const t = stato.tocco;
      if (t.id !== null) {
        sx = curva(clamp((t.x - t.ox) / RAGGIO_STICK, -1, 1));
        sy = curva(clamp(-(t.y - t.oy) / RAGGIO_STICK, -1, 1));   // pollice in su = cabrata
      } else if (stato.opzioni.inclina && stato.inclina.ok) {
        // inclinazione: il telefono come un volante e una cloche. Girarlo (in senso orario) = virare a destra, spingere la
        // cima lontano da sé = picchiare. La posizione dritta si prende quando il volo parte e a ogni tocco breve.
        const q = stato.inclina;
        if (q.tara || !document.body.classList.contains('in-volo')) { q.neutro = Math.asin(clamp(q.z, -1, 1)); q.tara = false; }
        const piatto = Math.hypot(q.x, q.y) < 0.3;   // telefono quasi orizzontale: la rotazione non si legge
        const rollio = piatto ? 0 : Math.atan2(-q.x, q.y);
        const beccheggio = Math.asin(clamp(q.z, -1, 1)) - q.neutro;
        sx = curva(clamp(rollio / INCLINA_ROLLIO, -1, 1));
        sy = curva(clamp(-beccheggio / INCLINA_BECCHEGGIO, -1, 1));
      }
    }
    if (stato.dispositivo === 'mouse' && stato.mouse.attivo) {
      fuoco = stato.mouse.fuoco;
    }
    const kx = (k.has('ArrowRight') || k.has('KeyD') ? 1 : 0) - (k.has('ArrowLeft') || k.has('KeyA') ? 1 : 0);
    const ky = (k.has('ArrowUp') || k.has('KeyW') ? 1 : 0) - (k.has('ArrowDown') || k.has('KeyS') ? 1 : 0);
    // mouse: la cloche (vedi mira.js). Tenuta piegata, l'aereo continua a girare: niente punto da raggiungere, niente
    // ritorno da solo sulla rotta, niente aiuti. Dopo lo schianto e a partita nuova torna al centro.
    stato.puntaEVola = !!s && stato.dispositivo === 'mouse';
    if (stato.puntaEVola) {
      if (s !== stato.partita || s.passo <= s.fermoFino) { stato.partita = s; stato.mira.centra(); stato.mouse.mosso = false; }
      else if (stato.senzaBlocco && stato.mouse.mosso && !document.pointerLockElement) {
        // puntatore libero: la cloche è dov'è il cursore, ma solo dopo che si è mosso dall'inizio del volo (un cursore fermo in un
        // angolo mentre si vola con la tastiera non deve tirare l'aereo da una parte)
        const c = clocheDaPosizione(stato.mouse.x, stato.mouse.y, window.innerWidth, window.innerHeight);
        stato.mira.m.x = c.x; stato.mira.m.y = c.y;
      }
      stato.mira.stick(cloche); sx = cloche.sx; sy = cloche.sy;
    }
    // la tastiera si somma a tutto (frecce o WASD): tenuta premuta, l'aereo gira o sale finché non la si lascia
    if (kx) sx = kx;
    if (ky) sy = ky;
    if (k.has('Space') || k.has('KeyJ')) fuoco = true;
    if (k.has('ShiftLeft') || k.has('ShiftRight') || k.has('KeyK')) turbo = true;
    if (k.has('ControlLeft') || k.has('KeyQ') || k.has('KeyL')) freno = true;

    if (stato.bottoni.FUOCO.size) fuoco = true;
    if (stato.bottoni.TURBO.size) turbo = true;
    if (stato.bottoni.FRENO.size) freno = true;

    if (stato.opzioni.inverti) sy = -sy;
    let b = 0;
    if (fuoco) b |= TASTO.FUOCO;
    if (turbo) b |= TASTO.TURBO;
    if (freno && !turbo) b |= TASTO.FRENO;
    if (stato.opzioni.facile) b |= TASTO.FACILE;
    if (stato.opzioni.autofuoco) b |= TASTO.AUTOFUOCO;
    if (stato.puntaEVola) b |= TASTO.PUNTA;
    if (stato.manovra) { b |= TASTO.MANOVRA; stato.manovra = false; }
    if (stato.carrello) { b |= TASTO.CARRELLO; stato.carrello = false; }
    if (stato.ordini) { b |= TASTO.ORDINE; stato.ordini = false; }
    if (stato.armi) { b |= stato.armi; stato.armi = 0; }
    return { sx: Math.round(sx * 100), sy: Math.round(sy * 100), b };
  }

  // vibrazione (gamepad o telefono), solo come effetto: non entra nella simulazione
  // piano: solo il motore piccolo (il colpetto dello sparo, non una scossa)
  function vibra(forte, ms, piano = false) {
    const k = VIBRA_LIVELLO[stato.opzioni.vibra] ?? 1;
    if (!k) return;
    forte = Math.min(1, forte * k);
    const gp = stato.gamepad;
    if (stato.dispositivo === 'gamepad' && gp) {
      const att = gp.vibrationActuator;
      if (att?.playEffect) att.playEffect('dual-rumble', { duration: ms, strongMagnitude: piano ? 0 : forte, weakMagnitude: piano ? forte : forte * 0.6 }).catch(() => {});
      else if (gp.hapticActuators?.[0]?.pulse) gp.hapticActuators[0].pulse(forte, ms).catch?.(() => {});
    } else if (stato.dispositivo === 'tocco' || (stato.dispositivo === 'nessuno' && grossolano.matches)) {
      if (navigator.vibrate) { try { navigator.vibrate(Math.round(ms * forte)); } catch { /* alcuni browser non lo permettono */ } }
      else if (forte >= 0.3 && ms >= 40) tocIos();
    }
  }
  // un colpetto per ogni pulsante a schermo: sull'iPhone (niente navigator.vibrate) passa dal tasto «switch» di Safari
  const tic = () => { if ((VIBRA_LIVELLO[stato.opzioni.vibra] ?? 1) > 0) { if (navigator.vibrate) { try { navigator.vibrate(8); } catch { /* niente */ } } else tocIos(); } };

  // ---- inclinazione del telefono (opzione TILT STEERING) ----
  // sull'iPhone il permesso va chiesto durante un tocco: lo chiede la casella nelle opzioni (main.js)
  function ascoltaInclinazione() {
    if (ascolta) return Promise.resolve(true);
    const D = window.DeviceOrientationEvent;
    const avvia = () => { ascolta = true; window.addEventListener('deviceorientation', leggiOrientamento); return true; };
    if (D && typeof D.requestPermission === 'function') return D.requestPermission().then(r => (r === 'granted' ? avvia() : false)).catch(() => false);
    return Promise.resolve(D ? avvia() : false);
  }
  let ascolta = false;
  function leggiOrientamento(e) {
    if (e.beta == null || e.gamma == null) return;
    const b = e.beta * GRADI, g = e.gamma * GRADI;
    // la direzione «su» del mondo nel sistema del telefono (terza riga della matrice di W3C); poi girata come lo schermo
    const ux = -Math.cos(b) * Math.sin(g), uy = Math.sin(b), uz = Math.cos(b) * Math.cos(g);
    const a = (screen.orientation ? screen.orientation.angle : window.orientation || 0) * GRADI;
    const q = stato.inclina;
    q.x = ux * Math.cos(a) - uy * Math.sin(a); q.y = ux * Math.sin(a) + uy * Math.cos(a); q.z = uz; q.ok = true;
  }

  // la richiesta torna in coda (se in un fotogramma non è passato nessun passo di simulazione)
  return { stato, leggi, vibra, ascoltaInclinazione, chiediManovra, chiediCarrello, chiediOrdini, chiediArma, blocca };
}

const adesso = () => performance.now();
let ultimoRombo = 0;
const grossolano = typeof matchMedia === 'function' ? matchMedia('(pointer: coarse)') : { matches: false };   // (senza finestra, nelle prove in Node: nessun dito)
// colpetto sull'iPhone: da Safari 17.4 un interruttore (input switch) toccato dà un battito. Funziona solo da un tocco vero
let etichettaIos = null, ultimoIos = 0;
function tocIos() {
  const ora = adesso(); if (ora - ultimoIos < 60) return; ultimoIos = ora;
  if (!etichettaIos) {
    etichettaIos = document.createElement('label'); etichettaIos.className = 'aptico'; etichettaIos.setAttribute('aria-hidden', 'true');
    const i = document.createElement('input'); i.type = 'checkbox'; i.setAttribute('switch', ''); i.tabIndex = -1;
    etichettaIos.append(i); document.body.append(etichettaIos);
  }
  etichettaIos.click();
}
const clamp = (v, a, b) => (v < a ? a : v > b ? b : v);
// zona morta e curva: più fine vicino al centro, piena ai bordi
function curva(v) {
  const a = Math.abs(v);
  if (a < ZONA_MORTA) return 0;
  const t = (a - ZONA_MORTA) / (1 - ZONA_MORTA);
  return Math.sign(v) * (0.35 * t + 0.65 * t * t);
}
