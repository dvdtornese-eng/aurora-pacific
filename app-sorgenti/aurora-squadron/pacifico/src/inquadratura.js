// Aurora Squadron: Pacific 1942 — l'inquadratura da dietro tiene INTERO l'aereo del giocatore nel rettangolo sicuro dello
// schermo (18/12). Davide: «sull'iPhone in piedi va ancora, ma in orizzontale lo schermo si riempie del culo dell'aereo».
// Causa misurata sui 15 aerei: la camera da dietro regolava solo l'apertura alare (CHASE_LARGO, pensata per il telefono dritto).
// Il telefono di lato è largo 2,16 volte l'altezza: il campo verticale è lo stesso di sempre, ma lo schermo è basso, e il B-25,
// il G4M e il C-47 (fusoliere lunghe 19-20 m, la coda a pochi metri dalla camera) coprivano dal 58% al 71% della larghezza e fino
// all'85% dell'altezza, sopra i pulsanti, la mappina e gli strumenti. Il C-47 usciva anche dal bordo alto.
//
// Solo numeri, niente three.js: la usano scena.js (a ogni fotogramma) e strumenti/prova-inquadratura.mjs (nella build, coi
// vertici veri dei 15 modelli). Il riferimento è quello della camera da dietro: x a destra, y in alto, f lungo il muso
// (il modello ha il muso a −z, qui f = −z), l'origine dell'aereo sta in (0, 0, 0).

// La camera da dietro (misure di scena.js, spiegate lì): dove sta rispetto all'aereo, in Dogfight (arena) e nel volo libero.
// dietro e su: metri dietro e sopra l'aereo; fov: campo verticale in gradi (solo l'arena; il volo libero usa quello della vista);
// mira: metri davanti al muso del punto guardato; altezza: dove sta l'origine dell'aereo, dall'alto dello schermo.
export const CHASE_ARENA = { dietro: 8, su: 2.8, fov: 56, mira: 30, altezza: 0.39 };
export const CHASE_LIBERO = { dietro: 10, su: 3.2, mira: 30, altezza: 0.39 };
export const SEGUE = 10.5;   // quanto in fretta la camera raggiunge il suo punto dietro l'aereo (1/s)
// la distanza voluta dietro l'aereo a velocità `vel` (cresce un poco con la velocità, mai meno di 6 m); quella vera è più grande
// della distanza che la molla lascia indietro, vel / SEGUE (lontanaChase)
export const dietroChase = (vicina, vel, velCrociera) => Math.max(6, vicina.dietro + (vel - velCrociera) * 0.035);
export const lontanaChase = (vicina, vel, velCrociera, fermo = false) => dietroChase(vicina, vel, velCrociera) + (fermo ? 0 : vel / SEGUE);

// Il rettangolo sicuro, in frazioni dello schermo. Ricavato dalle foto dei dispositivi (844×390, iPad 1180×820, Mac 1440×900):
//  · larghezza: l'aereo visto da dietro è largo `largAltezze` altezze dello schermo al massimo (il campo verticale è fisso, quindi
//    la larghezza in altezze di schermo non dipende dalla forma dello schermo: il TBF, il più largo dei caccia, è 1,06 su tutti
//    i dispositivi). Più largo di così non è più «un aereo nel cielo» ma uno schermo pieno;
//  · telefono di lato (schermo basso, meno di 500 px): a destra i pulsanti (BOOST, FIRE, EVADE…) e a sinistra la mappina e la
//    radio occupano circa 190 px per lato per tutta l'altezza, e all'aereo resta la fascia in mezzo (844 px → 0,50);
//    iPad e computer hanno la HUD solo negli angoli in basso;
//  · in basso gli strumenti (da 0,78 in giù), in alto i contatori (fino a 0,10).
// I caccia, misurati prima del cambio, stanno già tutti dentro (a velocità di crociera, sugli schermi principali): per loro la
// camera non si muove. Col telefono dritto vale ancora la regola dell'apertura (CHASE_LARGO in scena.js).
export const SICURO = {
  largAltezze: 1.1, // larghezza massima dell'aereo, in altezze di schermo
  largMax: 0.80,    // mai più largo di così (frazione della larghezza, schermi quasi quadrati)
  telefono: 500,    // px CSS: sotto questa altezza lo schermo è un telefono di lato
  lati: 190,        // px CSS occupati dalla HUD a destra e a sinistra su un telefono di lato
  margine: 1.1,     // un poco di respiro oltre la HUD
  largMin: 0.46,    // la fascia fra la HUD non scende sotto (telefoni piccoli)
  alto: 0.46,       // altezza massima dell'aereo
  sopra: 0.10,      // il bordo alto dell'aereo non sale sopra
  sotto: 0.72,      // il bordo basso dell'aereo non scende sotto
};

// larghezza massima dell'aereo (frazione dello schermo) per uno schermo di larghezza e altezza date, in pixel CSS
export function larghezzaSicura(larghezzaPx, altezzaPx) {
  let l = Math.min(SICURO.largMax, SICURO.largAltezze * altezzaPx / Math.max(1, larghezzaPx));
  if (altezzaPx < SICURO.telefono) l = Math.min(l, Math.max(SICURO.largMin, 1 - 2 * SICURO.lati * SICURO.margine / Math.max(1, larghezzaPx)));
  return l;
}

// Il profilo dell'aereo: la sua sagoma grossolana a fette lungo il muso, per non usare la scatola intera (una scatola ha l'angolo
// alto della deriva fin sul muso e fa sembrare l'aereo più alto e più largo di com'è, tanto che spostava anche i caccia).
// `posizioni` = vertici del corpo, x y z di fila, nel riferimento del modello (metri, muso −z). Per ogni fetta (parte della
// lunghezza) si tengono gli estremi di x e y: 8 punti per fetta, in tutto `fette` × 8, pochi per essere proiettati a ogni fotogramma.
export function profiloAereo(posizioni, fette = 12) {
  let z0 = Infinity, z1 = -Infinity;
  for (let i = 2; i < posizioni.length; i += 3) { z0 = Math.min(z0, posizioni[i]); z1 = Math.max(z1, posizioni[i]); }
  const passo = (z1 - z0) / fette || 1;
  const f = Array.from({ length: fette }, () => ({ x0: Infinity, x1: -Infinity, y0: Infinity, y1: -Infinity }));
  for (let i = 0; i + 2 < posizioni.length; i += 3) {
    const q = f[Math.min(fette - 1, Math.floor((posizioni[i + 2] - z0) / passo))], x = posizioni[i], y = posizioni[i + 1];
    if (x < q.x0) q.x0 = x; if (x > q.x1) q.x1 = x; if (y < q.y0) q.y0 = y; if (y > q.y1) q.y1 = y;
  }
  const punti = [];
  f.forEach((q, n) => {
    if (q.x0 > q.x1) return;   // fetta vuota
    for (const x of [q.x0, q.x1]) for (const y of [q.y0, q.y1]) for (const z of [z0 + n * passo, z0 + (n + 1) * passo]) punti.push([x, y, z]);
  });
  return punti;
}

// Dove guarda la camera da dietro (scena.js e inquadraDietro usano QUESTA funzione: la geometria è una sola). Con la camera dietro a
// `lontana` metri e `su` metri sopra l'aereo guarda in basso di `giu` radianti, tanto che l'origine dell'aereo sta a `altezza` dall'alto
// dello schermo; `bassa` = di quanto sta sotto l'asse del volo il punto guardato, a `mira` metri davanti al muso.
export function sguardoDietro({ lontana, su, mira, altezza, mezzoCampo }) {
  const abbassa = Math.atan((1 - 2 * altezza) * mezzoCampo);   // l'angolo sotto cui si vede l'aereo, sotto l'asse ottico
  const giu = Math.atan2(su, lontana) + abbassa;
  return { giu, bassa: Math.tan(giu) * (lontana + mira) - su };
}

// Dove cade l'aereo sullo schermo, con la camera dietro a `lontana` metri e `su` metri sopra l'origine, lo sguardo abbassato come
// fa scena.js (l'origine dell'aereo sta a `altezza` dall'alto dello schermo, il punto guardato a `mira` metri davanti).
// `punti` = profiloAereo(...). Ritorna { larg, alto, sopra, sotto } in frazioni dello schermo (sopra e sotto contate dall'alto),
// o null se un punto è dietro la camera.
export function inquadraDietro({ lontana, su, mira, altezza, mezzoCampo, aspetto, punti }) {
  const { giu } = sguardoDietro({ lontana, su, mira, altezza, mezzoCampo });   // di quanto la camera guarda in basso
  const c = Math.cos(giu), s = Math.sin(giu);
  let x0 = Infinity, x1 = -Infinity, v0 = Infinity, v1 = -Infinity;
  for (const [x, y, z] of punti) {
    const ry = y - su, rf = -z + lontana;             // rispetto alla camera (f = −z: davanti al muso)
    const prof = rf * c - ry * s;                     // lungo l'asse ottico
    if (prof <= 0.05) return null;
    const nx = x / (prof * mezzoCampo * aspetto);     // −1..1 sullo schermo
    const ny = (rf * s + ry * c) / (prof * mezzoCampo);
    x0 = Math.min(x0, nx); x1 = Math.max(x1, nx); v0 = Math.min(v0, ny); v1 = Math.max(v1, ny);
  }
  return { larg: (x1 - x0) / 2, alto: (v1 - v0) / 2, sopra: 0.5 - v1 / 2, sotto: 0.5 - v0 / 2 };
}

// il profilo sta nel rettangolo sicuro? (`tetto.larg`: frazione massima di larghezza)
export function staDentro(q, tetto) {
  return !!q && q.larg <= tetto.larg + 1e-6 && q.alto <= SICURO.alto + 1e-6 && q.sopra >= SICURO.sopra - 1e-6 && q.sotto <= SICURO.sotto + 1e-6;
}

// Di quanto va allontanata la camera (k ≥ 1: distanza e altezza crescono insieme, l'angolo con cui si vede l'aereo non cambia)
// perché l'aereo stia nel rettangolo sicuro. 1 se ci sta già: i caccia non si toccano. Col telefono dritto (aspetto < 1) non fa
// niente: lì vale la regola dell'apertura. `lontana0` e `su0` sono la distanza e l'altezza con k = 1.
export function kDietro({ lontana0, su0, mira, altezza, mezzoCampo, aspetto, larghezzaPx, altezzaPx, punti }) {
  if (!punti || aspetto < 1) return 1;
  const tetto = { larg: larghezzaSicura(larghezzaPx, altezzaPx) };
  const dentro = k => staDentro(inquadraDietro({ lontana: lontana0 * k, su: su0 * k, mira, altezza, mezzoCampo, aspetto, punti }), tetto);
  if (dentro(1)) return 1;
  let basso = 1, alto = 1.5;
  while (!dentro(alto) && alto < 40) { basso = alto; alto *= 1.5; }
  for (let i = 0; i < 18; i++) { const m = (basso + alto) / 2; if (dentro(m)) alto = m; else basso = m; }
  return alto;
}
