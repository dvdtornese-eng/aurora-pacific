// Aurora Squadron: Pacific 1942 — i filmati d'inizio operazione (16/12). Davide: «brevi filmati tra le operazioni».
// Dieci copioni (uno per operazione, 22-30 s) per la regia di apertura/regia.js, quella del trailer: stessi modelli, stessa
// cinepresa, niente video. Ogni filmato ha: la mappa animata (la rotta dal Midway al bersaglio, SVG sopra la scena, vedi
// filmati.js), il decollo, la formazione in rotta e poi il bersaglio dell'operazione: la caccia (Zero dal sole, uno colpito),
// la flotta (picchiata nella contraerea, bombe sul ponte) o la base a terra. I testi sono d'epoca e in inglese, come la radio.
//
// Il cielo (ora, tempo) è di ogni operazione: alba, foschia, pioggia, tramonto, notte. Il filmato non entra nella
// simulazione: gira su una partita nuova e finta (main.js, avviaFilmato) e finisce col volo della prima missione.

import * as THREE from 'three';
import { direzioneSole } from '../grafica/meteo.js';
import { liscio, mix, mix3 } from './regia.js';
import { sullaFlotta, sulPonte, PONTE, inFormazione, zoom } from './copione.js';
import { SCENARI, PORTAEREI } from '../sim/mondo.js';

const PI = Math.PI;

// (16/12) le comparse (grafica/comparse.js, regia: `comparse(tau)` dell'inquadratura): chi saluta il pilota sul ponte, chi segnala, chi
// corre via. Posizioni nel riferimento dell'inquadratura (avanti, destra). moto: 0 fermo, 1 cammina, 2 saluta, 3 lavora, 4 corre
const GIALLO = 0xe0b820, VERDE = 0x3f8f4a, ROSSO = 0xb03030, VIOLA = 0x6a4aa0, KAKI = 0x8f8a55, OLIVA = 0x5c6a3c, CREMA = 0xe9e4cf;
const lin = (ch, t) => {   // chiavi [[t, a, s], ...] → [a, s] e la velocità [va, vs]
  let i = 0; while (i < ch.length - 2 && t >= ch[i + 1][0]) i++;
  const [t0, a0, s0] = ch[i], [t1, a1, s1] = ch[i + 1], u = Math.max(0, Math.min(1, (t - t0) / (t1 - t0)));
  return [a0 + (a1 - a0) * u, s0 + (s1 - s0) * u, (a1 - a0) / (t1 - t0), (s1 - s0) / (t1 - t0)];
};
// uno che sta fermo (moto) fino a `via`, poi corre lungo le chiavi e si ferma in fondo; guarda verso `guarda` finché è fermo
const poi = (colore, fase, p, moto, via, corsa, guarda, scala = 1, suolo = false) => tau => {
  if (tau < via) return { a: p[0], s: p[1], verso: guarda, moto, fase, colore, scala, suolo };
  const [a, s, va, vs] = lin(corsa, tau), fine = tau >= corsa[corsa.length - 1][0];
  return { a, s, verso: fine ? [va || 1, vs] : [va, vs], moto: fine ? 1 : 4, fase, colore, scala, suolo };
};

// (regole 86) il filmato finale dalla parte del Giappone: la flotta americana si ritira, la nostra resta padrona del mare
export const FINALE_GIAP = {
  11: { data: 'JUNE 7, 1942 · 18:20', luogo: 'THE FLEET HOLDS', marca: 'THE AMERICANS WITHDRAW',
    radio: [['AIRBASE', 'Sakura flight, the American carriers are turning away. The fleet is safe.'], ['LSO', 'Sakura Leader, you are on the glide path. Easy... cut!'], ['AKAGI', 'Well done, Sakura flight. The Emperor will hear of this day. Welcome home.']] },
};
// per ogni operazione (1..10): il cielo, che cosa si attacca (caccia | flotta | base | tutto), dove sta il bersaglio sulla
// mappa (0..1 da sinistra e dall'alto, il Midway sta a [0.2, 0.62]), la data, le tre righe di radio
export const FILMATI = {
  // 11: il filmato finale di campagna, dopo la vittoria nell'ultima operazione (main.js, mostraFine)
  11: { cielo: { ora: 18.3, livello: 0 }, tipo: 'finale', data: 'JUNE 7, 1942 · 18:20', luogo: 'VICTORY AT MIDWAY', bersaglio: [0.62, 0.42], marca: 'THE FLEET WITHDRAWS',
    radio: [['MIDWAY', 'Red flight, the Japanese fleet is turning back. Midway is ours.'], ['LSO', 'Red Leader, you are on the glide path. Easy... cut!'], ['MIDWAY', 'Well done, Red flight. Welcome home.']] },
  1: { cielo: { ora: 5.9, livello: 0 }, tipo: 'caccia', data: 'JUNE 3, 1942 · 05:50', luogo: 'NORTH-WEST OF MIDWAY', bersaglio: [0.42, 0.3], marca: 'SEARCH SECTOR',
    radio: [['MIDWAY', 'Red flight, you are cleared for take-off. Dawn patrol, sector north-west.'], ['RED TWO', 'Sun is just coming up. Keep your eyes open, Leader.'], ['MIDWAY', 'Radar has a contact. Bearing three-one-zero. Go get a look.']] },
  2: { cielo: { ora: 7.3, livello: 0, foschia: 2.6 }, tipo: 'flotta', data: 'JUNE 4, 1942 · 07:20', luogo: 'THE ATOLL UNDER ATTACK', bersaglio: [0.6, 0.38], marca: 'STRIKE FORCE',
    radio: [['MIDWAY', 'All fighters, scramble! The strike force is over the reef!'], ['RED TWO', 'Morning haze. We will not see them until they are on top of us.'], ['MIDWAY', 'Red Leader, hit the carriers and come home.']] },
  3: { cielo: { ora: 11, livello: 1 }, tipo: 'flotta', data: 'JUNE 4, 1942 · 11:00', luogo: 'FLAK ALLEY', bersaglio: [0.66, 0.5], marca: 'ANTI-AIRCRAFT BELT',
    radio: [['MIDWAY', 'Their guns have learned to shoot back. Stay low, stay fast.'], ['RED THREE', 'Flak in the clouds. I do not like this.'], ['RED TWO', 'Nobody likes it. Follow the Leader.']] },
  4: { cielo: { ora: 14.5, livello: 0 }, tipo: 'flotta', data: 'JUNE 4, 1942 · 14:30', luogo: 'THE SEA LANES', bersaglio: [0.7, 0.72], marca: 'TROOP CONVOY',
    radio: [['MIDWAY', 'Convoy at the edge of the chart. Cut the sea lanes, one hull at a time.'], ['RED TWO', 'Transports loaded to the rails. Do not let them land.'], ['RED THREE', 'Calm sea, clear sky. A good day to sink a ship.']] },
  5: { cielo: { ora: 18.1, livello: 0 }, tipo: 'caccia', data: 'JUNE 4, 1942 · 18:00', luogo: 'HAWK SQUADRONS', bersaglio: [0.5, 0.2], marca: 'ELITE FIGHTERS',
    radio: [['MIDWAY', 'Their elite units are in the air. Hard going from here on.'], ['RED TWO', 'Sun is behind them. They will come out of the glare.'], ['RED THREE', 'Hawks at twelve o\'clock! Break when I say!']] },
  6: { cielo: { ora: 8.5, livello: 0 }, tipo: 'base', data: 'JUNE 5, 1942 · 08:30', luogo: 'THE FORWARD AIRFIELD', bersaglio: [0.78, 0.45], marca: 'AIRFIELD',
    radio: [['MIDWAY', 'Take the war to their runways: aircraft on the ramp, guns on the perimeter.'], ['RED TWO', 'Bombs armed. Rockets armed.'], ['RED THREE', 'Light up the ramp, Leader. We follow.']] },
  7: { cielo: { ora: 16.6, livello: 0 }, tipo: 'flotta', data: 'JUNE 5, 1942 · 16:35', luogo: 'CARRIER HUNT', bersaglio: [0.75, 0.3], marca: 'ENEMY CARRIERS',
    radio: [['MIDWAY', 'Find the flat-tops. Without them there is no second wave.'], ['RED TWO', 'Carrier group, dead ahead. Fighters overhead.'], ['MIDWAY', 'All Mustangs, follow Red Leader down.']] },
  8: { cielo: { ora: 14.5, livello: 3 }, tipo: 'flotta', data: 'JUNE 6, 1942 · 14:30', luogo: 'STORM FRONT', bersaglio: [0.55, 0.58], marca: 'STORM FRONT',
    radio: [['MIDWAY', 'Fighters, bombers and ships all at once. Fewer breaks, bigger numbers.'], ['RED TWO', 'Lightning everywhere. I cannot see my wingman.'], ['RED THREE', 'Rain on the canopy. Eyes on the Leader\'s tail.']] },
  9: { cielo: { ora: 22, livello: 0 }, tipo: 'caccia', data: 'JUNE 6, 1942 · 22:00', luogo: 'BLACK SKY', bersaglio: [0.4, 0.45], marca: 'BLACK TAILS',
    radio: [['MIDWAY', 'Night mission. The sky is full of smoke and black tails.'], ['RED TWO', 'Moon is up. I can see exhaust flames.'], ['RED THREE', 'They are throwing everything in. So are we.']] },
  10: { cielo: { ora: 5.9, livello: 1 }, tipo: 'tutto', data: 'JUNE 7, 1942 · 05:45', luogo: 'THE LAST OPERATION', bersaglio: [0.62, 0.42], marca: 'FINAL ASSAULT',
    radio: [['MIDWAY', 'Everything that is left, on both sides. Midway is decided today.'], ['RED TWO', 'It has been a long war, Leader.'], ['MIDWAY', 'Good luck, Red flight. Make it count.']] },
};

const sole = (ora) => { const v = direzioneSole(ora, new THREE.Vector3()); return Math.atan2(v.z, v.x); };

// ---- i pezzi ----

// la mappa: la scena sotto è la laguna vista dall'alto, la mappa vera è nel DOM (filmati.js)
const mappa = (da, a, k, f) => ({
  da, a, nome: 'mappa',
  luogo: { x: -3600, z: -1900, y: 0, rotta: 0, vel: 12 },
  attori: {},
  camera(t, A, o) { o.pos = A.luogo(t, 0, 0, 2000); o.mira = A.luogo(t, 0, 0.01, 0); o.su = [0, 0, -1]; o.fov = 48; o.vento = 0; return o; },
  eventi: [
    { t: 0.1, fai: 'segnale', nome: 'mappa', k },
    { t: 0.8, fai: 'segnale', nome: 'radio', chi: f.radio[0][0], testo: f.radio[0][1] },
  ],
});

// il decollo dalla portaerei americana (16/12): la nave è quella del gioco (PORTAEREI: il luogo si calcola quando l'inquadratura
// comincia, dove la nave sta), la camera sul bordo sinistro a livello del ponte. Il capo parte da poppa sul ponte angolato,
// corre sui 190 m del ponte e lascia la prua; il gregario passa sopra, già in volo. Coordinate della nave: avanti = verso prua
const decolloNave = (da, a, f, giap = false) => ({
  da, a, nome: 'decollo', soggetto: 'eroe',
  luogo: () => {
    const fx = -Math.sin(PORTAEREI.psi), fz = -Math.cos(PORTAEREI.psi);
    return { x: PORTAEREI.x, z: PORTAEREI.z, y: PORTAEREI.quota, rotta: Math.atan2(fz, fx), vel: 0 };
  },
  attori: {
    // la catapulta del gioco (sim/pista.js: +30 m/s² da fermi fino a 56 m/s, cioè 1,9 s e 52 m): motore a pieno 1,3 s, lo
    // strappo, la corsa fino alla prua (124 m dal centro) e l'ala che lo porta via. Posizioni sul ponte [DA VERIFICARE]
    eroe: { ruolo: 'eroe', chiavi: giap ? CORSA_GIAP : [[0, 5, -10, 2.3], [1.3, 5, -10, 2.3], [1.9, 10.4, -10.3, 2.3], [2.5, 23.6, -11, 2.3], [3.17, 57.4, -12.5, 2.3], [3.8, 92.7, -15, 2.3], [4.36, 124, -18, 2.6], [4.9, 155, -20, 9], [(a - da), 190, -21, 20]],
      pilota: t => ({ guarda: [0.1, 0, -1], gesto: t < 1.2 ? ['segnale', t] : null }) },
    g1: { ruolo: 'gregario', modello: 'f6f', id: 1, chiavi: [[0, -430, -30, 70], [(a - da), -40, -34, 80]] },
  },
  // (16/12) sul ponte della catapulta: due saltano a salutare il pilota, uno gli fa il segnale con le braccia avanti, due corrono via
  // quando il motore va a pieno (1,3 s). Posizioni a occhio [DA VERIFICARE]; sul ponte giapponese non c'è la catapulta: niente
  comparse: (() => {
    if (giap) {
      // il ponte giapponese (16/12): niente catapulta, la corsa parte a 40 m dalla poppa. Quattro uomini a dritta (dalla parte della
      // camera) agitano il braccio, in alto, come con la bandierina e il «banzai»: due in bianco (chi dirige), due in cachi. Lo fanno
      // finché l'aereo è lontano (≈ 4 s); poi due corrono dietro alla corsa. Chi sta fermo ha la bandierina (sole rosso su bianco) e c'è il «banzai» sintetizzato (suoni.banzai, t 1,0 s)
      // [DA VERIFICARE a occhio]
      const sal = (colore, fase, p, fine) => tau => (tau > 6 ? null : { a: p[0], s: p[1], verso: [-40 - p[0], 3 - p[1]], moto: tau < fine ? 2 : 0, fase, colore, bandiera: tau < fine });
      const corre = (colore, fase, p, via, fine) => tau => (tau > 6 ? null : { ...poi(colore, fase, p, 2, via, [[via, p[0], p[1]], [fine, p[0] + 34, p[1] - 4]], [-40 - p[0], 3 - p[1]])(tau), bandiera: tau < via });
      const l = [sal(CREMA, 0, [-34, 12], 4.2), sal(CREMA, 1.4, [-46, 10.5], 3.8), corre(KAKI, 2.2, [-28, 14.5], 2.6, 5.2), corre(KAKI, 3.1, [-52, 13], 2.9, 5.5)];
      return tau => l.map(f => f(tau));
    }
    return (() => {
    const sal = (colore, fase, p, fine) => tau => (tau > 5.5 ? null : { a: p[0], s: p[1], verso: [5 - p[0], -10 - p[1]], moto: tau < fine ? 2 : 0, fase, colore });
    const segn = tau => (tau > 5.5 ? null : tau < 1.5 ? { a: 13, s: -14, verso: [-8, 4], moto: 3, fase: 0.7, colore: VERDE }
      : { ...poi(VERDE, 0.7, [13, -14], 3, 0, [[1.5, 13, -14], [4.2, 9, -27]], [-8, 4])(tau) });
    const c1 = poi(ROSSO, 1.3, [3, -14], 0, 0.9, [[0.9, 3, -14], [3.4, -22, -23]], [2, 4]);
    const c2 = poi(VIOLA, 2.6, [8, -5], 0, 0.9, [[0.9, 8, -5], [3.2, -14, 3]], [-3, -5]);
    const lista = [sal(GIALLO, 0, [6, -17.5], 3.2), sal(GIALLO, 2.1, [-2, -16], 3.6), segn, tau => (tau > 5.5 ? null : c1(tau)), tau => (tau > 5.5 ? null : c2(tau))];
    return tau => lista.map(f => f(tau));
    })();
  })(),
  camera(t, A, o) {
    o.pos = A.fermo(40, giap ? 52 : -52, 5);   // sul ponte giapponese la camera sta a dritta: a sinistra c'è l'isola
    const e = A.p('eroe');
    o.mira = [e[0], e[1] + 1.5, e[2]];
    o.su = A.inclina(o.pos, o.mira, -0.5);
    o.fov = zoom(A, o.pos, 'eroe', 0.4, 12, 52); o.vento = 0.2; o.mano = 0.6;
    return o;
  },
  eventi: [{ t: 0.4, fai: 'segnale', nome: 'radio', chi: f.radio[1][0], testo: f.radio[1][1] }, ...(giap ? [] : [{ t: 1.3, fai: 'segnale', nome: 'catapulta' }, { t: 1.35, fai: 'scossa', forza: 0.35 }]), { t: 3.4, fai: 'segnale', nome: 'passa' }, ...(giap ? [{ t: 1.0, fai: 'segnale', nome: 'banzai' }] : [])],
});
// (regole 60) il ponte giapponese non ha la catapulta: corsa libera dal punto di partenza (40 m a poppa del centro) fino alla prua (124 m)
const CORSA_GIAP = [[0, -40, 3, 2.3], [1.3, -40, 3, 2.3], [2.5, -23.7, 3, 2.3], [3.7, 25, 3, 2.3], [4.5, 76, 3, 2.6], [5.1, 124, 3, 4], [5.5, 150, 3, 12]];

// l'atterraggio sulla portaerei (filmato finale): la formazione rientra da poppa, il capo tocca al terzo cavo e il gancio lo
// ferma (come in sim/pista.js: cavo 3 a 66 m dal bordo di poppa, frenata in 60 m). Coordinate della nave, posizioni [DA VERIFICARE]
const atterraggio = (da, a, f, giap = false) => ({
  da, a, nome: 'atterraggio', soggetto: 'eroe',
  luogo: () => {
    const fx = -Math.sin(PORTAEREI.psi), fz = -Math.cos(PORTAEREI.psi);
    return { x: PORTAEREI.x, z: PORTAEREI.z, y: PORTAEREI.quota, rotta: Math.atan2(fz, fx), vel: 0 };
  },
  attori: {
    eroe: { ruolo: 'eroe', chiavi: giap   // (regole 64) sul ponte giapponese la pista è la mezzeria (destra +3), l'isola sta a sinistra
      ? [[0, -430, 3, 30], [3.0, -280, 3, 17], [6.0, -62, 3, 3.2], [6.5, -34, 3, 2.3], [7.2, 10, 3, 2.3], [7.9, 18, 3, 2.3], [(a - da), 18, 3, 2.3]]
      : [[0, -430, -2, 30], [3.0, -280, -3, 17], [6.0, -62, -7, 3.2], [6.5, -34, -8, 2.3], [7.2, 10, -9, 2.3], [7.9, 18, -9, 2.3], [(a - da), 18, -9, 2.3]],
      pilota: t => ({ guarda: [0, 0, -1], gesto: t > 7.4 ? ['saluto', t - 7.4] : null }) },
    g1: { ruolo: 'gregario', modello: 'f6f', id: 1, chiavi: [[0, -520, 20, 36], [6.0, -170, 8, 14], [(a - da), 90, -2, 30]] },
  },
  camera(t, A, o) {
    o.pos = A.fermo(55, giap ? 50 : -50, 7);
    const e = A.p('eroe');
    o.mira = [e[0], e[1] + 1.2, e[2]];
    o.su = A.inclina(o.pos, o.mira, -0.5);
    o.fov = zoom(A, o.pos, 'eroe', 0.38, 10, 50); o.vento = 0.2; o.mano = 0.6;
    return o;
  },
  eventi: [{ t: 0.4, fai: 'segnale', nome: 'radio', chi: f.radio[1][0], testo: f.radio[1][1] }, { t: 6.4, fai: 'segnale', nome: 'passa' }, { t: 6.5, fai: 'scossa', forza: 0.4 }, { t: 6.6, fai: 'segnale', nome: 'catapulta' }],
});

// la formazione in rotta: la camera a destra, le viene incontro e la passa
const rotta = (da, a, R, f) => {
  const d = a - da;
  return {
    da, a, nome: 'rotta', soggetto: 'eroe',
    luogo: { x: -2350, z: -3350, y: 170, rotta: R, vel: 125 },
    attori: {
      ...inFormazione(['eroe', 'g1', 'g2', 'g3']),
      eroe: { ruolo: 'eroe', chiavi: [[0, 0, 0, 0], [d * 0.5, 1.5, 0.6, 1.1], [d, 3, 0, 0.2]], pilota: t => ({ guarda: t < d * 0.45 ? 'g1' : [0, 0, -1], gesto: ['saluto', t - 0.7] }) },
    },
    camera(t, A, o) {
      const g = liscio(0, d, t);
      o.pos = A.luogo(t, mix(70, -34, g), mix(46, 42, g), mix(-3, 4, g));
      o.mira = mix3(A.luogo(t, -14, 6, -1), A.p('eroe'), 0.6);
      o.su = A.inclina(o.pos, o.mira, mix(-4, 3, g));
      o.fov = mix(30, 36, g); o.vento = 0.35; o.mano = 0.25;
      return o;
    },
    eventi: [{ t: 0.3, fai: 'segnale', nome: 'radio', chi: f.radio[2][0], testo: f.radio[2][1] }],
  };
};

// gli Zero escono dal sole (3,4 s): la camera guarda il sole basso e li aggancia uno dopo l'altro
const zeri = (da, a, AZ, notte) => ({
  da, a, nome: 'dal sole', soggetto: 'z1',
  luogo: { x: -3400, z: -1700, y: 420, rotta: AZ, vel: 0 },
  attori: {
    z1: { ruolo: 'zero', id: 0, chiavi: [[0, 215, 2, 112], [1.6, 0, 18, 8], [2.4, -104, 26, -40]], rollio: [[0, 0], [1.3, 8], [2.4, 18]], pilota: () => ({ guarda: [-0.3, -0.25, -1] }) },
    z2: { ruolo: 'zero', id: 3, chiavi: [[0.3, 215, -16, 118], [1.9, 0, -14, 15], [2.7, -104, -10, -32]], rollio: [[0, 0], [1.5, -6], [2.7, -12]], pilota: () => ({ guarda: [-0.3, -0.25, -1] }) },
    z3: { ruolo: 'zero', id: 6, chiavi: [[0.55, 215, 22, 105], [2.2, 0, 40, -6], [3.0, -104, 52, -50]], rollio: [[0, 0], [1.7, 10], [3.0, 22]], pilota: () => ({ guarda: [-0.3, -0.25, -1] }) },
  },
  camera(t, A, o) {
    o.pos = A.fermo(0, 0, 0);
    const f = liscio(0, 0.8, t);
    o.mira = A.p('z1');
    o.su = A.inclina(o.pos, o.mira, mix(0, -5, f));
    o.fov = zoom(A, o.pos, 'z1', 0.4, 10, 52); o.vento = 0.2; o.mano = 0.5; o.fuoco = 0.4;
    return o;
  },
  eventi: [{ t: 0.1, fai: 'segnale', nome: 'radio', chi: 'RED THREE', testo: notte ? 'Bandits! Zeros out of the dark, high and fast!' : 'Bandits! Zeros out of the sun!' }, { t: 1.6, fai: 'scossa', forza: 0.35 }, { t: 1.8, fai: 'segnale', nome: 'passa' }],
});

// lo Zero colpito: la camera gli vola a fianco, il capo dietro spara, il motore tossisce (3,2 s)
const colpito = (da, a) => ({
  da, a, nome: 'colpito', mira: 'z1', soggetto: 'z1',
  luogo: { x: -3219, z: -1564, y: 383, rotta: 2.353, vel: 128 },
  attori: {
    z1: { ruolo: 'zero', id: 0, chiavi: [[0, 0, 0, 0], [0.7, -2, 0.5, -1.5], [1.4, -8, -1.5, -5], [2.2, -20, 1.5, -11], [3.2, -38, -0.5, -20]],
      rollio: [[0, 45], [0.4, 6], [0.85, -13], [1.35, 12], [1.85, -15], [2.35, 10], [3.2, -14]],
      pilota: t => (t < 1.42 ? { guarda: [0.85, 0.12, 0.55] } : t < 2.0 ? { guarda: [0.1, -0.25, -1], gesto: ['forza', t - 1.42] } : { guarda: [0.9, 0.1, 0.45], gesto: ['forza', t - 1.42] }) },
    eroe: { ruolo: 'eroe', chiavi: [[0, -112, -8, -3], [1.3, -82, -5, -4], [3.2, -55, -11, -15]], rollio: [[0, 30], [0.6, 0]] },
  },
  camera(t, A, o) {
    const f = liscio(0.15, 1.15, t) * (1 - 0.55 * liscio(2.2, 3.2, t));
    const q0 = [0, 0, 0], q1 = [0, 0, 0];
    A.pa('z1', t - 0.15, q0); A.pa('z1', t - 0.05, q1);
    let fx = q1[0] - q0[0], fz = q1[2] - q0[2]; const l = Math.hypot(fx, fz) || 1; fx /= l; fz /= l;
    const a = mix(5, 4.2, f), s = mix(21, 12, f), h = mix(3.6, 3.1, f);
    o.pos = [(q0[0] + q1[0]) / 2 + fx * a - fz * s, (q0[1] + q1[1]) / 2 + h, (q0[2] + q1[2]) / 2 + fz * a + fx * s];
    const c = A.punto('z1', 0, 0.75, -1.1);
    o.mira = mix3(A.p('z1'), c, 0.25 + 0.75 * f);
    o.su = A.inclina(o.pos, o.mira, -2);
    o.fov = mix(40, A.stretto() ? 14.5 : 12.5, f); o.vento = 0.6; o.mano = 0.4; o.vicino = 1;
    return o;
  },
  eventi: [
    { t: 0, fai: 'colpito', su: 'z1', salute: 45 },
    { t: 1.2, fai: 'spara', durata: 0.55, forza: 1 },
    { t: 1.34, fai: 'colpito', su: 'z1', salute: 35 },
    { t: 1.5, fai: 'colpito', su: 'z1', salute: 22 },
    { t: 1.9, fai: 'colpito', su: 'z1', salute: 12 },
    { t: 2.6, fai: 'segnale', nome: 'radio', chi: 'RED TWO', testo: 'Splash one! Good shooting, Leader.' },
  ],
});

// la flotta (2,2 s): picchiata dal sole nella contraerea; poi l'impatto (3 s): le bombe camminano sul ponte
const flotta = (da, a) => ({
  da, a, nome: 'flotta', mira: null, soggetto: 'flotta',
  luogo: sulPonte,
  attori: {
    eroe: { ruolo: 'eroe', chiavi: [[0, -560, -40, 270], [1.0, -350, -18, 180], [2.2, -140, 0, 102]] },
    g1: { ruolo: 'gregario', modello: 'f6f', id: 1, chiavi: [[0, -582, -18, 266], [1.0, -372, 4, 177], [2.2, -163, 22, 100]] },
    g2: { ruolo: 'gregario', modello: 'f6f', id: 2, chiavi: [[0, -588, -65, 264], [1.0, -378, -43, 176], [2.2, -168, -25, 98]] },
    g3: { ruolo: 'gregario', modello: 'f6f', id: 3, chiavi: [[0, -610, -90, 260], [1.0, -400, -68, 172], [2.2, -191, -50, 94]] },
  },
  camera(t, A, o) {
    o.pos = A.stretto() ? A.fermo(235, 220, 9) : A.fermo(120, 285, 9);
    const f = liscio(0, 2.2, t);
    o.mira = A.stretto() ? mix3(A.fermo(32, 0, 42), A.p('eroe'), 0.05 + 0.06 * f) : mix3(A.fermo(8, 0, 46), A.p('eroe'), 0.06 + 0.09 * f);
    o.su = A.inclina(o.pos, o.mira, 1.5);
    o.fov = mix(43, 41, f); o.vento = 0; o.mano = 0.3;
    return o;
  },
  eventi: [
    { t: 0, fai: 'danni', flottiglia: 0, nave: 1, indice: 0, quanti: 40 },
    { t: 0, fai: 'contraerea', flottiglia: 0, verso: ['eroe', 'g1', 'g2', 'g3'], durata: 2.2, ogni: 0.025, sparsa: 70 },
    { t: 0, fai: 'flak', su: 'eroe', durata: 2.2, ogni: 0.12, raggio: 170, minimo: 40, avanti: 0.5 },
    { t: 0.1, fai: 'flak', punto: [-260, 0, 260], durata: 2.1, ogni: 0.16, raggio: 260, minimo: 40 },
    { t: 0.4, fai: 'acqua', punto: [-190, 60, 0] },
    { t: 0.9, fai: 'acqua', punto: [-60, 78, 0] },
    { t: 1.3, fai: 'bombaNave', flottiglia: 0, nave: 2, indice: 3, danni: 60, forza: 1.1 },
    { t: 1.35, fai: 'segnale', nome: 'boato' },
    { t: 1.7, fai: 'acqua', punto: [205, 20, 0] },
  ],
});
const impatto = (da, a) => ({
  da, a, nome: 'impatto', mira: null, soggetto: 'portaerei',
  luogo: sulPonte,
  attori: {
    eroe: { ruolo: 'eroe', chiavi: [[0, 95, 0, 44], [0.7, 200, 122, 24], [1.4, 300, 250, 50]] },
    g1: { ruolo: 'gregario', modello: 'f6f', id: 1, chiavi: [[0, -150, 10, 95], [0.7, 10, 8, 44], [1.4, 165, 60, 42]] },
    g2: { ruolo: 'gregario', modello: 'f6f', id: 2, chiavi: [[0, -330, -25, 150], [1.0, -95, -5, 60], [2.0, 130, 60, 48]] },
  },
  camera(t, A, o) {
    const st = A.stretto();
    o.pos = st ? A.fermo(240, 98, 6) : A.fermo(195, 135, 6);
    const g = liscio(1.5, 2.9, t);
    o.mira = mix3(A.fermo(st ? 42 : 10, 0, PONTE + 6), A.fermo(st ? 25 : -35, 0, PONTE + (st ? 16 : 26)), g);
    o.su = A.inclina(o.pos, o.mira, -2);
    o.fov = mix(38, 41, g); o.vento = 0; o.mano = 0.4;
    return o;
  },
  eventi: [
    { t: 0, fai: 'contraerea', flottiglia: 0, verso: ['eroe', 'g1', 'g2'], durata: 2.2, ogni: 0.05, sparsa: 60 },
    { t: 0.55, fai: 'bombaNave', punto: [-72, 3, 0], quota: PONTE + 1, danni: 70, forza: 1.5 },
    { t: 0.82, fai: 'bombaNave', punto: [-32, -3, 0], quota: PONTE + 1, danni: 85, forza: 1.6 },
    { t: 0.97, fai: 'esplodi', punto: [-92, 4, PONTE + 1], forza: 1.3 },
    { t: 1.17, fai: 'esplodi', punto: [-52, -5, PONTE + 5], forza: 1.4 },
    { t: 1.45, fai: 'bombaNave', punto: [18, 4, 0], quota: PONTE + 1, danni: 95, forza: 1.8 },
    { t: 1.7, fai: 'esplodi', punto: [-36, 6, PONTE + 9], forza: 1.5 },
    { t: 2.05, fai: 'esplodi', punto: [-8, -6, PONTE + 5], forza: 1.4 },
    { t: 2.3, fai: 'esplodi', punto: [-58, 4, PONTE + 15], forza: 2.2 },
    { t: 2.32, fai: 'scossa', forza: 0.4 },
    { t: 1.5, fai: 'segnale', nome: 'boato' },
  ],
});

// la base a terra (5 s): la formazione passa bassa sulla pista del nemico, bombe e scoppi, la camera di fianco
const base = (da, a, scen) => {
  const b = SCENARI[scen];
  return {
    da, a, nome: 'base', soggetto: 'eroe',
    luogo: { x: b.cx, z: b.cz, y: 0, rotta: b.rot, vel: 0 },
    attori: {
      eroe: { ruolo: 'eroe', chiavi: [[0, -700, -20, 90], [2.0, -250, -14, 38], [3.2, 0, -10, 30], [5, 420, -10, 60]] },
      g1: { ruolo: 'gregario', modello: 'f6f', id: 1, chiavi: [[0, -760, 10, 94], [2.0, -310, 10, 40], [3.4, -60, 12, 32], [5, 360, 14, 62]] },
      g2: { ruolo: 'gregario', modello: 'f6f', id: 2, chiavi: [[0, -790, -52, 96], [2.0, -340, -48, 44], [3.6, -90, -46, 34], [5, 330, -48, 64]] },
    },
    // (16/12) i meccanici della base lavorano accanto ai bersagli (braccia avanti) e al primo allarme (1,5 s) corrono via dalle
    // bombe; ingranditi 2,6 volte perché a 100–170 m dalla camera si vedano [DA VERIFICARE a occhio sul filmato vero]
    comparse: tau => [[-70, 8, KAKI], [-30, 14, OLIVA], [10, 6, CREMA], [50, 12, KAKI], [95, 8, OLIVA], [-110, 4, CREMA]].map(([a, s, c], i) =>
      poi(c, i * 1.7, [a, s], 3, 1.5 + i * 0.12, [[1.5 + i * 0.12, a, s], [5.5, a + 6 - i * 4, s + 60 + i * 5]], [0, -1], 2.6, true)(tau)),
    camera(t, A, o) {
      o.pos = A.fermo(40, 170, 16);
      const e = A.p('eroe');
      o.mira = mix3(A.fermo(0, 0, 18), e, 0.5);
      o.su = A.inclina(o.pos, o.mira, 0);
      o.fov = 40; o.vento = 0.1; o.mano = 0.4;
      return o;
    },
    eventi: [
      { t: 0, fai: 'contraereaTerra', verso: ['eroe', 'g1', 'g2'], durata: 4.5, ogni: 0.06, sparsa: 60, raggio: 2200 },
      { t: 0.2, fai: 'flak', su: 'eroe', durata: 4, ogni: 0.2, raggio: 140, minimo: 30, avanti: 0.5 },
      { t: 1.8, fai: 'bombaTerra', punto: [-200, 0, 0], forza: 2.2 }, { t: 1.85, fai: 'segnale', nome: 'boato' },
      { t: 2.4, fai: 'bombaTerra', punto: [-60, 10, 0], forza: 2.4 },
      { t: 2.9, fai: 'bombaTerra', punto: [70, -10, 0], forza: 2.2 },
      { t: 3.4, fai: 'bombaTerra', punto: [190, 20, 0], forza: 2.6 }, { t: 3.5, fai: 'scossa', forza: 0.4 },
    ],
  };
};

// ---- il copione di un'operazione ----
export function copioneOperazione(k, aereo = 'f6f') {
  const giap = aereo === 'a6m' || aereo === 'jfight', mod = aereo === 'a6m' ? 'zero' : aereo;
  const f = giap && FINALE_GIAP[k] ? { ...FILMATI[k], ...FINALE_GIAP[k] } : FILMATI[k], AZ = sole(f.cielo.ora), R = AZ - PI / 2 + 0.12;
  const inq = [];
  let t = 0, navetta = null;
  const metti = (fn, d, ...resto) => { inq.push(fn(t, t + d, ...resto)); t += d; };
  metti((da, a) => mappa(da, a, k, f), 6.5);
  if (f.tipo === 'finale') { metti((da, a) => rotta(da, a, R, f), 5.0); metti((da, a) => atterraggio(da, a, f, giap), 8.6); if (giap) for (const q of inq) for (const at of Object.values(q.attori || {})) if (at.modello === 'f6f') at.modello = mod; return { durata: t, cinema: true, cielo: f.cielo, inquadrature: inq }; }
  navetta = giap ? null : { da: t };   // il decollo dalla catapulta comincia qui (filmati.js: navetta e vapore)
  metti((da, a) => decolloNave(da, a, f, giap), 5.5);
  metti((da, a) => rotta(da, a, R, f), 5.0);
  if (f.tipo === 'caccia' || f.tipo === 'tutto') { metti((da, a) => zeri(da, a, AZ, f.cielo.ora > 20), 3.4); metti(colpito, 3.2); }
  if (f.tipo === 'flotta' || f.tipo === 'tutto') { metti(flotta, 2.2); metti(impatto, 3.0); }
  if (f.tipo === 'base') metti((da, a) => base(da, a, 1), 5.0);
  if (giap) for (const q of inq) for (const at of Object.values(q.attori || {})) if (at.modello === 'f6f') at.modello = mod;   // i gregari volano l'aereo del giocatore
  return { durata: t, cinema: true, cielo: f.cielo, inquadrature: inq, navetta, fleet: f.tipo === 'flotta' || f.tipo === 'tutto' };
}
// per la regia, che chiede alla flotta dov'è (sullaFlotta serve solo ai copioni che la usano: qui basta sulPonte)
export { sullaFlotta };

// (16/12) la corsa della catapulta, con la stessa legge del decollo (decolloNave): ferma 1,3 s, poi +30 m/s² per 1,9 s (sim/pista.js)
// fino a 57 m dal centro. Torna dove sta la navetta (metri verso prua, a destra) τ secondi dopo l'inizio del decollo, o null se non c'è
export const CATAPULTA = { fermo: 1.3, corsa: 1.87, accel: 15, da: 5, fine: 3.7 };
export function navettaA(tau) {
  if (tau < 0 || tau > CATAPULTA.fine) return null;
  const u = Math.min(Math.max(tau - CATAPULTA.fermo, 0), CATAPULTA.corsa);
  const avanti = CATAPULTA.da + CATAPULTA.accel * u * u;
  return [avanti, -10 - (avanti - 5) * 8 / 119];
}
