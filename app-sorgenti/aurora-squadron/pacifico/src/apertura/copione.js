// Aurora Squadron: Pacific 1942 — i copioni delle riprese (9/12): il trailer d'apertura, il menu dal vivo e lo sfondo
// del caricamento. Li gira apertura/regia.js con i modelli veri del gioco (vedi lì il formato di un'inquadratura).
//
// Il trailer (giro 3, 10/12: vedi TRAILER) è montato sulla sua musica (dal 23/12 «Five Armies» di Kevin MacLeod,
// src/musica/apertura-macleod.mp3, 38,3 s): sui colpi dell'orchestra cambiano le sequenze, sul colpo a 32,57 s entra il titolo. Le
// inquadrature sono pensate col sole del pomeriggio (ORA, cielo sereno): la formazione ha il sole a destra (la camera
// a destra la vede illuminata), gli Zero escono dal sole, l'attacco alla flotta viene «dal sole» e il titolo guarda
// verso il sole, con le navi in controluce.
//
// Coordinate: +x est, −z nord (sim/mondo.js). Le chiavi degli attori e le camere sono nel riferimento del luogo:
// [avanti, destra, su] in metri, τ in secondi dall'inizio dell'inquadratura.

import * as THREE from 'three';
import { direzioneSole } from '../grafica/meteo.js';
import { liscio, mix, mix3 } from './regia.js';

export const ORA = 16.6;                 // le 16:36: sole basso (26°) a ovest-nordovest, luce calda ma ancora piena
export const CIELO = { livello: 0, ora: ORA };
export const DURATA = 36.0;             // da qui le immagini del trailer sfumano nel menu dal vivo (la musica sfuma con loro)
export const COLPO_MUSICA = 32.57;       // il colpo dell'orchestra: entra il titolo
export const MUSICA_TRAILER = new URL('../musica/apertura-macleod.mp3', import.meta.url).href;
// (10/12) l'arco della musica (moltiplica il suo volume, [istante s, quanto]): ferma fino alla flotta, poi sale lungo
// contraerea e picchiata; sull'impatto il taglio di «Epic 3» respira (~7 dB più piano, 29,5-32,5 s) e l'arco lo fa
// gonfiare fino al colpo invece di calare; un attimo prima del colpo (già il punto più forte del brano) torna a 1.
// Davide: la musica cresce e ha il picco sull'attacco alla flotta
export const ARCO_MUSICA = [[0, 1], [24.0, 1], [27.7, 1.15], [29.5, 1.3], [32.4, 1.8], [COLPO_MUSICA - 0.05, 1]];
// (10/12, giro 5) la dinamica di tutto il trailer (musica ed effetti, fonica.js), un guadagno nel tempo. Davide
// (analisi): «molto elementare»; misurato sul giro 3 il mix stava fermo fra −13 e −9 LUFS dal sesto secondo alla fine
// (3,9 LU di escursione) e il titolo non era più forte del resto. Ora quattro gradini: l'oceano e la squadriglia piano,
// la cabina ancora più raccolta, il duello pieno, l'attacco alla flotta al massimo; poi mezzo secondo di silenzio
// (dal fumo dell'impatto al colpo del titolo) e il titolo che entra di colpo. Obiettivo misurato con ebur128 sul mix
// renderizzato: circa −14 LUFS integrati, almeno 7 LU di escursione, picchi sotto −1 dBFS
export const SILENZIO = [COLPO_MUSICA - 0.49, COLPO_MUSICA - 0.03];
export const ARCO_MIX = [[0, 0.6], [6.0, 0.6], [6.3, 0.58], [9.3, 0.5], [10.6, 0.5], [10.9, 0.8], [20.9, 0.8], [21.1, 0.68],
  [23.9, 0.68], [24.1, 0.8], [27.6, 0.8], [27.8, 0.86], [SILENZIO[0] - 0.06, 0.86], [SILENZIO[0], 0.03], [SILENZIO[1], 0.03],
  [COLPO_MUSICA, 0.9], [DURATA + 2, 0.9]];

// dove sta il sole, in pianta (radianti: 0 = est, come la rotta di un luogo)
const SOLE = direzioneSole(ORA, new THREE.Vector3());
const AZ = Math.atan2(SOLE.z, SOLE.x);
const PI = Math.PI;

// ---------------------------------------------------------------- la flotta: dove girare senza finire dentro una nave

// La flotta giapponese cambia posto con lo scenario (sim/mondo.js, flotte) e le navi stanno sparse su quasi 3 km: il
// riferimento delle inquadrature sulla flotta parte dalla prima portaerei e guarda via dal sole, ma si gira un poco (e
// se serve si mette allo specchio) finché le camere basse e la strada bassa del proprio aereo non stanno lontane dalle
// altre navi. Si sceglie una volta per trailer (resta sulla copia della partita)
const PROVE = [0, 0.3, -0.3, 0.6, -0.6, 0.9, -0.9, 1.2, -1.2];
// punti bassi da tenere liberi [avanti, destra, distanza minima]: le camere della flotta (12), dell'impatto (15) e del
// titolo (16) e la cabrata dopo il ponte. (13/12) La 12 e la 15 ora stanno nel riferimento della nave (sulPonte): i loro
// punti restano qui perché il titolo non cambi posto
const LIBERI = [[150, 470, 230], [370, 60, 200], [440, -40, 200], [130, 0, 170], [230, 10, 170], [330, 25, 170]];
function scegliFlotta(set) {
  if (set._flotta) return set._flotta;
  const navi = set.navi.filter(n => n.vivo);
  const p = navi.find(n => n.flottiglia === 0 && n.tipo === 0) || navi[0] || { x: 6750, z: 1000 };
  let meglio = null, punti = -Infinity;
  for (const specchio of [false, true]) for (const d of PROVE) {
    const r = AZ + PI + d, dx = Math.cos(r), dz = Math.sin(r), k = specchio ? -1 : 1;
    let peggio = Infinity;
    for (const [a, s, minimo] of LIBERI) {
      const x = p.x + dx * a - dz * s * k, z = p.z + dz * a + dx * s * k;
      for (const n of navi) if (n !== p) peggio = Math.min(peggio, Math.hypot(n.x - x, n.z - z) - minimo);
    }
    // meglio poco girati: ogni radiante costa 60 m di margine
    const v = Math.min(peggio, 0) * 10 + Math.min(peggio, 120) - Math.abs(d) * 60;
    if (v > punti) { punti = v; meglio = { x: p.x, z: p.z, y: 0, rotta: r, vel: 0, specchio }; }
  }
  return (set._flotta = meglio);
}
export const sullaFlotta = set => scegliFlotta(set);
// la picchiata (14) corre lungo il ponte della portaerei, da poppa a prua: il riferimento è la nave con la sua rotta vera
// (quello di sullaFlotta guarda dal sole, e lì il ponte sta di sbieco: l'aereo gli passava di fianco, la camera nell'isola)
// (10/12) il ponte di volo della portaerei giapponese, in metri sopra l'acqua: la nave del 1942 fatta con Meshy
// (grafica/flotta.js, portaereiGiap: 28,6 m dal fondo, 9,3 m di pescaggio). Era 25,4 con la portaerei di prima:
// le quote vicine al ponte (camera della contraerea, colpi, esplosioni) si scrivono da qui
export const PONTE = 19.3;
export function sulPonte(set) {
  const p = set.navi.find(n => n.vivo && n.flottiglia === 0 && n.tipo === 0);
  if (!p || !Number.isFinite(p.fx) || !Number.isFinite(p.fz)) return scegliFlotta(set);
  return { x: p.x, z: p.z, y: 0, rotta: Math.atan2(p.fz, p.fx), vel: 0, specchio: false };
}

// ---------------------------------------------------------------- camere

// una camera che insegue con ritardo, come un operatore: il punto (avanti, destra, su) attorno a dove l'attore era
// `ritardo` secondi fa, col muso di allora. Quando l'aereo scarta o sale, si sposta nel quadro prima che la camera lo
// riprenda (con loc o muso l'aereo resta inchiodato al centro)
const q0 = [0, 0, 0], q1 = [0, 0, 0];
function dietro(A, nome, t, ritardo, a, s, h, out = [0, 0, 0]) {
  A.pa(nome, t - ritardo - 0.05, q0); A.pa(nome, t - ritardo + 0.05, q1);
  let fx = q1[0] - q0[0], fz = q1[2] - q0[2];
  const l = Math.hypot(fx, fz) || 1; fx /= l; fz /= l;
  out[0] = (q0[0] + q1[0]) / 2 + fx * a - fz * s; out[1] = (q0[1] + q1[1]) / 2 + h; out[2] = (q0[2] + q1[2]) / 2 + fz * a + fx * s;
  return out;
}

// (10/12, giro 5) lo zoom dell'operatore col teleobiettivo: il campo verticale (gradi) che tiene l'aereo `nome` grande
// `quota` del quadro (apertura alare 11,4 m), fra `min` e `max`. Davide (analisi del trailer): soggetti minuscoli in 6
// inquadrature su 16; da lontano l'operatore stringe, mentre l'aereo arriva allarga
// Sul telefono dritto la regia allarga il campo verticale (fovSchermo in regia.js) e il lato corto è la larghezza: lì
// l'aereo si tiene grande in proporzione alla larghezza (quota × 1,7, il minimo un po' più stretto)
export function zoom(A, pos, nome, quota, min, max) {
  const p = A.p(nome), d = Math.hypot(p[0] - pos[0], p[1] - pos[1], p[2] - pos[2]) || 1;
  const q = A.stretto() ? quota * 1.7 : quota, m = A.stretto() ? min * 0.7 : min;
  return Math.max(m, Math.min(max, 2 * Math.atan(5.7 / d) * 180 / PI / q));
}

// ---------------------------------------------------------------- manovre

// Una virata o una picchiata che entra come la fa un pilota (Davide 10/12: «inerzia, inclinazioni corrette, niente virate
// istantanee»): l'accelerazione cresce da 0 a 2k m/s² in r secondi e poi resta. Torna di quanti metri l'aereo si è
// spostato di lato (o in giù) u secondi dopo l'inizio. Con k = 15 a 125 m/s la virata arriva a 72° (atan(2k/g), la
// regia inclina l'aereo da sola dalla curva della strada)
function spinta(u, k, r) {
  if (u <= 0) return 0;
  if (u < r) return k * u * u * u / (3 * r);
  const v = u - r;
  return 2 * k * (r * r / 6 + r * v / 2 + v * v / 2);
}
// un aereo in formazione (a, s, h nel luogo) che da t0 vira (k > 0 a destra) e scende (giu): un percorso per la regia
const manovra = (a, s, h, t0, k, giu, r = 0.5) => (t, o) => {
  const u = t - t0;
  o[0] = a; o[1] = s + spinta(u, k, r); o[2] = h - spinta(u, giu, r * 1.2);
  return o;
};

// ---------------------------------------------------------------- il trailer

// (10/12, giro 3) Davide, «INTRO TRAILER AAA»: 30-40 s, cinque sequenze (atmosfera, la squadriglia con l'elica, il
// pilota e la cabina, il duello con un nemico coerente e danni progressivi, l'attacco alla flotta con la contraerea,
// la chiusura nel menu), ritmo che cresce, ogni inquadratura con un soggetto e una camera motivata, niente acrobazie
// ripetute né aerei che girano su se stessi cadendo, una squadriglia = un modello e una livrea (P-51D americani; Zero
// verdi A6M, gli id 0, 3, 6 che nemici3d.js veste col modello verde), il suono registrato al centro.
// Musica: src/musica/apertura-macleod.mp3 (38,3 s, «Five Armies», da strumenti/musiche-libere.py): attacco calmo,
// brano pieno da 9,3 s, il colpo forte a 32,57 (il titolo). I tempi delle inquadrature restano quelli di prima.
// Le inquadrature: 1 l'oceano · 2 la squadriglia · 3 l'elica · 4 il pilota · 5 la cabina · 6 la rottura · 7 dal sole ·
// 8 la virata · 9 il mirino · 10 i cannoni (18/12) · 10b lo Zero colpito · 11 in mare · 12 la flotta · 13 la contraerea · 14 la picchiata ·
// 15 l'impatto · 16 il titolo.
const R_FORM = AZ - PI / 2 + 0.12, V_FORM = 125;
// la formazione (rotta verso sud-sudovest, il sole a destra, 170 m sulla laguna) all'istante T del trailer: il luogo di
// ogni inquadratura che la segue parte da dove la formazione è in quel momento (all'inizio della 2 sta in −2350, −3350)
const formazione = T => ({ x: -2350 + Math.cos(R_FORM) * V_FORM * (T - 3.1), z: -3350 + Math.sin(R_FORM) * V_FORM * (T - 3.1), y: 170, rotta: R_FORM, vel: V_FORM });
// i posti nella formazione (a, s, h): il capo, il gregario a destra, la seconda coppia a sinistra, la seconda sezione
const POSTI = { eroe: [0, 0, 0], g1: [-15, 19, -1.4], g2: [-17, -23, -1], g3: [-33, -45, -2.6], g4: [-130, 46, 9], g5: [-148, 72, 7] };
export const inFormazione = (nomi = Object.keys(POSTI)) => Object.fromEntries(nomi.map((n, i) => [n,
  n === 'eroe' ? { ruolo: 'eroe', chiavi: [[0, ...POSTI.eroe]] } : { ruolo: 'gregario', modello: 'f4u', id: i, chiavi: [[0, ...POSTI[n]]] }]));
// il duello: una virata a destra larga 727 m a 140 m/s (70° di inclinazione) sulla laguna, poco a nord di Sand Island
// (giro 5) il gancio: il punto della laguna dove stava la camera della prima inquadratura (820 m davanti alla formazione
// all'inizio, 95 a destra), fermo, col muso della formazione
const GANCIO = (() => { const f = formazione(0), c = Math.cos(R_FORM), sn = Math.sin(R_FORM); return { x: f.x + c * 820 - sn * 95, z: f.z + sn * 820 + c * 95, y: 0, rotta: R_FORM, vel: 0 }; })();
const DUELLO = { tipo: 'cerchio', cx: -3650, cz: -2150, raggio: 727, y: 380, vel: 140, verso: 1, angolo: 0 };
const angoloDuello = T => DUELLO.vel * (T - 14) / DUELLO.raggio;

export const TRAILER = {
  durata: DURATA,
  cinema: true,
  maniFerme: true,   // (18/12, Davide) nessun pilota muove le mani o le dita: vedi regia.js e pilota-vivo.js (`fermo`)
  // la colonna dei suoni a tempo (regia.js): non appartengono a un'inquadratura e si danno alla fonica un poco prima,
  // così anche quelli a cavallo di uno stacco partono interi. T: l'istante del trailer del loro «colpo»
  suoni: [
    { T: 6.06, nome: 'giri', forza: 0.8, lp: 9000 },                        // il motore che sale di giri sul primo colpo
    // (giro 5) le voci radio (Kokoro, strumenti/voci-trailer.py; T = quando comincia a parlare): il capo avvista gli
    // Zero sul primo piano del pilota, il gregario chiama la rottura, conferma l'abbattimento, il capo porta tutti
    // sulla portaerei mentre lo Zero cade in mare. Prima qui c'era solo il fruscio della radio in cabina (9,45 s)
    { T: 7.75, nome: 'voce1', forza: 1.15, pan: 0.08 },    // «Bandits, eleven o'clock high, out of the sun!»
    { T: 10.55, nome: 'voce2', forza: 1.2, pan: -0.14 },   // «Break, break! Here they come!»
    { T: 19.0, nome: 'voce3', forza: 1.2, pan: -0.14 },    // «Got him! He's going down!»
    { T: 22.2, nome: 'voce4', forza: 1.35, pan: 0.08 },    // «Enemy carrier, dead ahead. All Mustangs, follow me down!»
    { T: 12.07, nome: 'picchiata', forza: 0.6, durata: 2.2, sfuma: 0.7 },   // gli Zero in picchiata dal sole
  ],
  inquadrature: [
    // 1 · 0–3,1 s — il gancio (giro 5, Davide: «molto elementare»; prima: tre secondi di puntini lontani). La camera a
    // pelo d'acqua nella laguna col teleobiettivo: il capo arriva dritto verso di lei a 12 m sul mare, a 140 m/s, il
    // gregario dietro; l'operatore lo tiene grande (zoom) e allarga mentre arriva, fino a quando gli passa accanto.
    // Il sole alle spalle a destra della camera: l'aereo illuminato di fronte
    {
      da: 0, a: 3.1, nome: 'gancio', soggetto: 'eroe',
      luogo: GANCIO,
      attori: {
        eroe: { ruolo: 'eroe', chiavi: [[0, -440, -15, 12], [3.1, -10, -14, 9]], pilota: () => ({ guarda: [0.22, -0.06, -1] }) },
        g1: { ruolo: 'gregario', modello: 'f4u', id: 1, chiavi: [[0, -500, 8, 14], [3.1, -66, 6, 11]] },
        g2: { ruolo: 'gregario', modello: 'f4u', id: 2, chiavi: [[0, -520, -40, 15], [3.1, -88, -38, 12]] },
      },
      camera(t, A, o) {
        // (17/12, Davide: «gli aerei sembrano immobili») la camera non sta inchiodata: scivola di lato (−7 m) e sale un poco
        // mentre l'aereo arriva, così lo sfondo scorre (parallasse) e le righe del vento crescono con la velocità
        const f = liscio(0, 3.1, t);
        o.pos = A.fermo(0, mix(0, -7, f), mix(2.2, 4, f));
        const e = A.p('eroe');
        o.mira = [e[0], e[1] + 1.2, e[2]];
        o.su = A.inclina(o.pos, o.mira, -0.6 - 2.5 * f);
        o.fov = zoom(A, o.pos, 'eroe', 0.42, 6, 58); o.vento = mix(0.2, 0.7, f); o.mano = 0.7;
        return o;
      },
      eventi: [
        { t: 0.3, fai: 'segnale', nome: 'didascalia', testo: 'MIDWAY ATOLL · JUNE 1942', durata: 2.6 },
      ],
    },

    // 2 · 3,1–6,06 s — la squadriglia: la camera vola a destra della formazione, le viene incontro e la passa (il
    // gregario le sfila a una dozzina di metri: il passaggio registrato), girandosi a seguirla
    {
      da: 3.1, a: 6.06, nome: 'squadriglia', soggetto: 'eroe',
      luogo: formazione(3.1),
      attori: {
        ...inFormazione(),
        // il capo si gira verso il gregario e lo saluta; il gregario guarda il capo
        eroe: { ruolo: 'eroe', chiavi: [[0, 0, 0, 0], [1.5, 1.5, 0.6, 1.1], [2.96, 3, 0, 0.2]], pilota: t => ({ guarda: t < 2.4 ? 'g1' : [0, 0, -1] }) },
        g1: { ruolo: 'gregario', modello: 'f4u', id: 1, chiavi: [[0, -15, 19, -1.4], [1.45, -14, 19.8, -0.4], [2.96, -15.5, 19, -1.6]], pilota: t => ({ guarda: t < 1.9 ? 'eroe' : [0.3, 0.3, -1] }) },
        g2: { ruolo: 'gregario', modello: 'f4u', id: 2, chiavi: [[0, -17, -23, -1], [1.6, -16, -22.4, -2], [2.96, -17.4, -23, -0.8]] },
        g3: { ruolo: 'gregario', modello: 'f4u', id: 3, chiavi: [[0, -33, -45, -2.6], [1.35, -34, -44.4, -1.7], [2.96, -32.4, -45.5, -2.8]] },
      },
      camera(t, A, o) {
        const f = liscio(0, 2.96, t);
        // (giro 5) 42-46 m a destra invece di 24-30: prima la camera finiva a 6 m dal muso del gregario (sembrava uno scontro)
        o.pos = A.luogo(t, mix(70, -34, f), mix(46, 42, f), mix(-3, 4, f));
        o.mira = mix3(A.luogo(t, -14, 6, -1), A.p('eroe'), 0.6);
        o.su = A.inclina(o.pos, o.mira, mix(-4, 3, f));
        o.fov = mix(30, 36, f); o.vento = 0.35; o.mano = 0.25;
        return o;
      },
    },

    // 3 · 6,06–7,6 s — l'elica, sul primo colpo dell'orchestra: la camera attaccata al muso, a destra (dal lato del
    // sole), scivola piano verso il disco dell'elica e l'ogiva; dietro, la seconda coppia. Il motore sale di giri
    {
      da: 6.06, a: 7.6, nome: 'elica', soggetto: 'eroe', controllo: false,
      luogo: formazione(6.06),
      attori: inFormazione(['eroe', 'g1', 'g2', 'g3']),
      camera(t, A, o) {
        const f = liscio(0, 1.54, t);
        const da = mix3([4.3, 0.55, -8.7], [3.1, 0.85, -7.3], f), a = [0, 0.25, -3.7];
        o.locale = { da, a };
        o.pos = A.punto('eroe', da[0], da[1], da[2]); o.mira = A.punto('eroe', a[0], a[1], a[2]);
        o.fov = 40; o.vento = 0.6;
        o.fuoco = 0.85;   // (16/12) la periferia sfuocata: il fuoco è sul muso
        return o;
      },
    },

    // 4 · 7,6–9,65 s — il pilota (13/12, W5c: rifatta). La camera attaccata all'aereo, davanti a destra del vetro, si stringe su
    // di lui: guarda gli Zero in alto a sinistra («Bandits, eleven o'clock high»), poi si gira verso il gregario (e verso la
    // camera) e parla alla radio. (17/12, Davide) Le mani restano ferme: gira un po' la testa e muove un po' la bocca. (18/12) La
    // camera era misurata sul P-51D (pilota a z −0,86, occhi a y 0,66); sul Corsair la testa sta 34 cm più su e 81 cm più indietro.
    // Dietro di lui, oltre il vetro, la seconda coppia
    {
      da: 7.6, a: 9.65, nome: 'pilota', soggetto: 'eroe', controllo: false,
      luogo: formazione(7.6),
      attori: {
        ...inFormazione(['eroe', 'g1', 'g2', 'g3']),
        eroe: { ruolo: 'eroe', chiavi: [[0, ...POSTI.eroe]], pilota: t => (t < 0.12 ? { guarda: [0, -0.1, -1] }
          : t < 1.12 ? { guarda: [-0.62, 0.5, -1], parla: t > 0.15 } : { guarda: [1, -0.04, -0.42], parla: t < 1.9 }) },   // (17/12) il pilota non muove le mani: guarda e parla alla radio (voce1)
      },
      camera(t, A, o) {
        const f = liscio(0, 2.05, t);
        const S = [0, 0.34, 0.81];   // lo scarto del Corsair dal P-51D (aerei/f4u.js: occhi y 1,0, pilotaZ −0,05; aerei/p51.js: 0,66 e −0,86)
        // la mira sulla testa del pilota (y 1,0, z −0,05): sul Corsair, che sta alto sulla fusoliera, la mira del P-51D lo lasciava a ridosso del bordo alto
        const da = mix3([2.35 + S[0], 0.92 + S[1], -2.45 + S[2]], [1.72 + S[0], 0.72 + S[1], -1.95 + S[2]], f), a = [0, 0.96, -0.1];
        o.locale = { da, a };
        o.pos = A.punto('eroe', da[0], da[1], da[2]); o.mira = A.punto('eroe', a[0], a[1], a[2]);
        o.fov = A.stretto() ? 26 : 28; o.vento = 0.5; o.vicino = 0.3;   // (18/12) obiettivo più stretto: sul Corsair la testa è più piccola nel quadro (33°/30° la lasciavano a metà)
        o.fuoco = 0.9;   // (16/12) il fuoco sul pilota, il resto cade
        return o;
      },
    },

    // 5 · 9,65–10,75 s — la cabina: dagli occhi del pilota (l'immagine della cabina del Corsair sopra, apertura.js: apertura/cabina-f4u.webp,
    // la foto di f4u.webp senza le lancette dipinte: gli strumenti sono vivi come nella cabina del P-51D), davanti
    // in basso a sinistra la seconda sezione in una virata dolce. La radio in cuffia
    {
      da: 9.65, a: 10.75, nome: 'cabina', soggetto: 'g4', controllo: false,
      luogo: formazione(9.65),
      attori: {
        eroe: { ruolo: 'eroe', chiavi: [[0, 0, 0, 0]] },
        g4: { ruolo: 'gregario', modello: 'f4u', id: 4, percorso: manovra(66, -20, -6, 0.1, -3.5, 1.2, 0.7) },
        g5: { ruolo: 'gregario', modello: 'f4u', id: 5, percorso: manovra(84, -38, -7.5, 0.25, -3.5, 1.2, 0.7) },
      },
      camera(t, A, o) {
        o.cabina = true;
        o.pos = A.punto('eroe', 0, 0.66, -1.05); o.mira = A.punto('eroe', 0, 0.6, -60);
        o.fov = 60; o.vento = 0.3;
        o.fuoco = 0.7;   // (16/12) la periferia dolce: il fuoco è sugli strumenti
        return o;
      },
    },

    // 6 · 10,75–12,07 s — la rottura: «banditi nel sole». La camera vola dietro a sinistra della prima sezione, che rompe
    // la formazione verso il sole uno dopo l'altro (il capo, poi il gregario, poi la seconda coppia): ognuno entra in
    // virata in mezzo secondo e scende
    {
      da: 10.75, a: 12.07, nome: 'rottura', soggetto: 'eroe',
      luogo: formazione(10.75),
      attori: {
        eroe: { ruolo: 'eroe', percorso: manovra(0, 0, 0, 0.15, 15, 3) },
        g1: { ruolo: 'gregario', modello: 'f4u', id: 1, percorso: manovra(-15, 19, -1.4, 0.32, 15, 3) },
        g2: { ruolo: 'gregario', modello: 'f4u', id: 2, percorso: manovra(-17, -23, -1, 0.52, 15, 3) },
        g3: { ruolo: 'gregario', modello: 'f4u', id: 3, percorso: manovra(-33, -45, -2.6, 0.72, 15, 3) },
      },
      camera(t, A, o) {
        const f = liscio(0.2, 1.32, t);
        // (giro 5) 30 m più vicina: il capo che rompe per primo è il soggetto, non un puntino in mezzo agli altri
        // (17/12) la camera avanza e si abbassa verso la rottura: un passaggio ravvicinato, non un punto di vista fermo
        const g = liscio(0, 1.32, t);
        o.pos = A.luogo(t, mix(-62, -34, g), mix(-31, -21, g), mix(8.5, 4.5, g));
        o.mira = mix3(A.luogo(t, 30, 4, -3), A.p('eroe'), 0.6 * f);
        o.su = A.inclina(o.pos, o.mira, mix(0, 6, f));
        o.fov = 34; o.vento = 0.5; o.mano = 0.35;
        return o;
      },
    },

    // 7 · 12,07–14,0 s — dal sole, sul colpo dell'orchestra: la camera guarda il sole basso; tre Zero verdi della stessa
    // sezione escono dal riverbero uno dopo l'altro in picchiata e le sfrecciano accanto (i passaggi registrati)
    {
      da: 12.07, a: 14.0, nome: 'dal sole', soggetto: 'z1',
      luogo: { x: -3400, z: -1700, y: 420, rotta: AZ, vel: 0 },
      attori: {
        z1: { ruolo: 'zero', id: 0, chiavi: [[0, 215, 2, 112], [1.3, 0, 18, 8], [1.93, -104, 26, -40]], rollio: [[0, 0], [1.0, 8], [1.93, 18]], pilota: () => ({ guarda: [-0.3, -0.25, -1] }) },
        z2: { ruolo: 'zero', id: 3, chiavi: [[0.25, 215, -16, 118], [1.55, 0, -14, 15], [2.18, -104, -10, -32]], rollio: [[0, 0], [1.2, -6], [2.18, -12]], pilota: () => ({ guarda: [-0.3, -0.25, -1] }) },
        z3: { ruolo: 'zero', id: 6, chiavi: [[0.45, 215, 22, 105], [1.75, 0, 40, -6], [2.38, -104, 52, -50]], rollio: [[0, 0], [1.4, 10], [2.38, 22]], pilota: () => ({ guarda: [-0.3, -0.25, -1] }) },
      },
      camera(t, A, o) {
        o.pos = A.fermo(0, 0, 0);
        // (giro 5) prima la camera restava sul cielo vuoto mentre gli Zero uscivano: ora l'operatore aggancia il primo e lo
        // segue fino a quando gli passa accanto (lo zoom lo tiene grande mentre esce dal riverbero)
        const f = liscio(0, 0.7, t);
        o.mira = A.p('z1');
        o.su = A.inclina(o.pos, o.mira, mix(0, -5, f));
        o.fov = zoom(A, o.pos, 'z1', 0.4, 10, 52); o.vento = 0.2; o.mano = 0.5;
        o.fuoco = 0.4;   // (16/12) il sole in controluce, bordi morbidi
        return o;
      },
      eventi: [
        { t: 1.25, fai: 'scossa', forza: 0.35 },
      ],
    },

    // 8 · 14,0–16,0 s — la virata: il capo in virata stretta a destra (70°), uno Zero gli sta in coda a 70 m e spara col
    // cannoncino, i traccianti gli passano dietro. La camera vola dentro la virata, 58 m verso il centro e sopra, all'altezza
    // della metà della coppia: li vede tutti e due dal dorso (le ali inclinate verso di lei), inclinata con loro. Sul
    // telefono dritto (campo orizzontale ~51° invece di ~74°) a 58 m la coppia non ci stava: lì la camera si allontana
    {
      da: 14.0, a: 16.0, nome: 'virata', mira: null, soggetto: 'z1',
      luogo: { ...DUELLO, angolo: angoloDuello(14) },
      attori: {
        eroe: { ruolo: 'eroe', chiavi: [[0, 0, 0, 0]] },
        z1: { ruolo: 'zero', id: 0, chiavi: [[0, -74, -5, 3], [1.0, -68, -4, 2], [2.0, -63, -5, 2.5]], pilota: t => ({ guarda: t < 1.5 ? 'eroe' : [0.2, 0.5, -1] }) },
        z2: { ruolo: 'zero', id: 3, chiavi: [[0, -230, -40, 26], [2.0, -215, -34, 20]] },
      },
      camera(t, A, o) {
        // (giro 5) Davide: non si capiva chi spara a chi. Ora la camera sta in coda allo Zero, sopra e appena fuori, e guarda
        // avanti lungo la virata: lo Zero grande in primo piano, il P-51 davanti a lui, i traccianti che vanno da uno
        // all'altro. Si inclina con la virata (la direzione dello schermo resta: da destra… avanti, sempre in profondità)
        const f = liscio(0, 2.0, t);
        // (13/12) più vicina, 15 m dietro la coda: sotto il vetro si vede il pilota dello Zero che segue il P-51 con la testa
        o.pos = A.luogo(t, mix(-92, -83, f), -4, 6);
        o.mira = mix3(A.p('z1'), A.p('eroe'), 0.62);
        o.su = A.inclina(o.pos, o.mira, -A.banco('z1') * 57.3 * 0.75);
        o.fov = A.stretto() ? 44 : 36; o.vento = 0.6; o.mano = 0.35;
        return o;
      },
      eventi: [
        { t: 0.4, fai: 'raffica', chi: 'z1', verso: 'eroe', durata: 0.7, ogni: 0.075 },
        { t: 1.35, fai: 'raffica', chi: 'z1', verso: 'eroe', durata: 0.5, ogni: 0.075 },
      ],
    },

    // 9 · 16,0–18,06 s — il mirino: dalla cabina, ancora in virata (l'orizzonte storto di 70°): il capo ha rovesciato la
    // situazione e ha lo Zero davanti, sopra il muso nel cerchio del collimatore. Spara: i colpi vanno davvero allo Zero e ci
    // arrivano (scintille, fumo grigio che cresce coi colpi: ferito, non ancora in fiamme)
    // (18/12, Davide: «gli spari devono essere più fighi») la raffica parte prima (0,55 s) e dura di più, più fitta (una scia ogni
    // 0,05 s): una cascata di traccianti nel mirino, e a ogni colpo a segno il lampo caldo e la raggiera di scintille
    {
      da: 16.0, a: 18.06, nome: 'mirino', mira: 'z1', soggetto: 'z1',
      luogo: { ...DUELLO, angolo: angoloDuello(16) },
      attori: {
        eroe: { ruolo: 'eroe', chiavi: [[0, 0, 0, 0]] },
        // (giro 5) a 48-40 m invece di 128-112: prima nel collimatore era un punto
        z1: { ruolo: 'zero', id: 0, chiavi: [[0, 48, 1.5, 1.2], [2.06, 40, 1, 0.8]], rollio: [[0, 0], [1.6, 0], [2.06, -6]] },
      },
      camera(t, A, o) {
        o.cabina = true;
        o.pos = A.punto('eroe', 0, 0.66, -1.05); o.mira = A.punto('eroe', 0, 0.6, -60);
        o.fov = 60; o.vento = 0.4;
        return o;
      },
      eventi: [
        { t: 0.55, fai: 'spara', durata: 1.4, ogni: 0.05, forza: 1.2, verso: 'z1' },
        { t: 0.85, fai: 'colpito', su: 'z1', salute: 86 },
        { t: 1.15, fai: 'colpito', su: 'z1', salute: 72 },
        { t: 1.45, fai: 'colpito', su: 'z1', salute: 60 },
        { t: 1.75, fai: 'colpito', su: 'z1', salute: 52 },
      ],
    },

    // 10 · 18,06–19,56 s — i cannoni (18/12, Davide: «il video deve essere fatto con F4U che spara contro un aereo giapponese… gli spari
    // devono essere più fighi»). Sul colpo pieno dell'orchestra la camera esce dalla cabina e vola dietro la semiala destra del Corsair:
    // l'ala in primo piano, le canne che sparano (lampi grandi, bossoli d'ottone che restano indietro), le scie dei traccianti che vanno
    // allo Zero davanti, i colpi a segno (lampo, scintille, lamiera), il fumo che si fa nero. In fondo il serbatoio prende fuoco.
    // La stessa strada dell'inquadratura dopo: lo Zero esce dalla virata e si raddrizza
    {
      da: 18.06, a: 19.56, nome: 'cannoni', mira: 'z1', soggetto: 'z1',
      luogo: { x: -3219, z: -1564, y: 383, rotta: 2.353, vel: 128 },
      attori: {
        z1: { ruolo: 'zero', id: 0, chiavi: [[0, 0, 0, 0], [0.7, -2, 0.5, -1.5], [1.5, -8.6, -1.6, -5.4]],
          rollio: [[0, 45], [0.4, 6], [0.85, -13], [1.35, 12], [1.5, 10]], pilota: () => ({ guarda: 'eroe' }) },
        eroe: { ruolo: 'eroe', chiavi: [[0, -46, -3.5, -1.5], [1.5, -38, -3, -3]], rollio: [[0, 30], [0.6, 0]] },
      },
      camera(t, A, o) {
        // dietro la punta dell'ala destra (a 8 m dall'asse, 1,5 sopra, 6 m dietro il baricentro) e poi più dentro: guarda avanti lungo il
        // muso e a poco a poco si gira sullo Zero. Sul telefono dritto (campo orizzontale stretto) lo Zero sta più al centro
        const f = liscio(0, 1.5, t);
        o.pos = A.punto('eroe', mix(6.9, 5.5, f), mix(1.6, 1.1, f), mix(7.6, 4.4, f));
        o.mira = mix3(A.punto('eroe', A.stretto() ? 0.6 : -1.2, 0.3, -48), A.p('z1'), 0.3 + 0.7 * f);
        o.su = A.inclina(o.pos, o.mira, 0);
        o.fov = A.stretto() ? 46 : 40; o.vento = 0.8; o.mano = 0.7; o.vicino = 0.25;
        return o;
      },
      eventi: [
        { t: 0.02, fai: 'spara', durata: 1.4, ogni: 0.05, forza: 1.4, verso: 'z1' },
        { t: 0.3, fai: 'colpito', su: 'z1', salute: 66 },
        { t: 0.7, fai: 'colpito', su: 'z1', salute: 52 },
        { t: 1.05, fai: 'colpito', su: 'z1', salute: 40 },
        { t: 1.4, fai: 'abbatti', su: 'z1' },
      ],
    },

    // 10b · 19,56–21,0 s — lo Zero colpito: la camera gli vola a fianco (dal lato del sole). Il motore tossisce, il pilota si volta
    // dietro la spalla a cercare chi gli spara; il capo dietro di lui spara ancora e i colpi gli arrivano addosso a pochi metri dalla camera.
    // Il fuoco continua da prima dello stacco (abbatti muto)
    {
      da: 19.56, a: 21.0, nome: 'colpito', mira: 'z1', soggetto: 'z1',
      luogo: { x: -3219, z: -1564, y: 383, rotta: 2.353, vel: 128 },
      attori: {
        z1: { ruolo: 'zero', id: 0, chiavi: [[0, -9.5, -1.1, -5.8], [0.7, -20, 1.5, -11], [1.44, -36, -0.5, -19]],
          rollio: [[0, 7], [0.35, -15], [0.85, 10], [1.44, -14]],
          // (13/12, W5c) il pilota si volta dietro la spalla destra a cercare chi gli spara (verso la camera, la faccia si vede), al
          // colpo si gira di scatto davanti, poi si volta ancora (18/12: mani e dita ferme, niente cloche a due mani)
          pilota: t => (t < 0.5 ? { guarda: [0.1, -0.25, -1] } : { guarda: [0.9, 0.1, 0.45] }) },
        eroe: { ruolo: 'eroe', chiavi: [[0, -50, -5, -4], [1.44, -40, -9, -12]], rollio: [[0, 0]] },
      },
      camera(t, A, o) {
        // (13/12, W5c) dal fianco destro, il lato del sole: stringe sulla cabina, dove il pilota si volta; poi riallarga mentre perde quota
        const f = (0.85 + 0.15 * liscio(0, 0.5, t)) * (1 - 0.55 * liscio(0.5, 1.44, t));
        o.pos = dietro(A, 'z1', t, 0.1, mix(5, 4.2, f), mix(21, 12, f), mix(3.6, 3.1, f));   // mai a meno di 10 m: si stringe con l'obiettivo
        const c = A.punto('z1', 0, 0.75, -1.1);
        o.mira = mix3(A.p('z1'), c, 0.25 + 0.75 * f);
        o.su = A.inclina(o.pos, o.mira, -2);
        o.fov = mix(40, A.stretto() ? 14.5 : 12.5, f); o.vento = 0.6; o.mano = 0.4; o.vicino = 1;
        return o;
      },
      eventi: [
        { t: 0, fai: 'abbatti', su: 'z1', muto: true },
        { t: 0, fai: 'suono', nome: 'tossisce', su: 'z1', forza: 1.1, durata: 1.2, sfuma: 0.3 },
        { t: 0.15, fai: 'spara', durata: 0.9, ogni: 0.05, forza: 1.2, verso: 'z1' },
        { t: 0.35, fai: 'colpito', su: 'z1', salute: 20 },
        { t: 0.7, fai: 'colpito', su: 'z1', salute: 12 },
      ],
    },

    // 11 · 21,0–24,02 s — in mare: la camera a pelo d'acqua nella laguna, il sole alle spalle. Lo Zero in fiamme scende
    // planando da sinistra, ondeggiando, e tocca il mare (la colonna d'acqua); il capo e il gregario passano sopra la
    // camera e vanno verso di lei
    {
      // il soggetto passa dallo Zero (fino al mare) ai P-51 che passano sopra: si misura il più grande in quadro
      da: 21.0, a: 24.02, nome: 'in mare', mira: null, soggetto: null,
      luogo: { x: -3150, z: -1650, y: 0, rotta: AZ + PI + 0.25, vel: 0 },
      attori: {
        zc: { ruolo: 'zero', id: 0, chiavi: [[0, 330, -150, 70], [1.0, 250, -66, 36], [1.9, 175, 10, 0]], rollio: [[0, -10], [0.8, 7], [1.5, -12], [1.9, -20]] },
        eroe: { ruolo: 'eroe', chiavi: [[0, -300, 35, 70], [2.4, 0, 12, 40], [3.02, 80, 4, 44]] },
        g1: { ruolo: 'gregario', modello: 'f4u', id: 1, chiavi: [[0, -340, 70, 80], [2.4, -40, 50, 48], [3.02, 40, 44, 50]] },
      },
      camera(t, A, o) {
        o.pos = A.fermo(0, 0, 2.6);
        // (giro 5) l'inquadratura tenuta: il teleobiettivo segue lo Zero che plana in fiamme fino al mare, poi resta sulla
        // colonna d'acqua e allarga mentre i P-51 passano sopra
        const f = liscio(1.5, 2.0, t), g = liscio(1.9, 2.9, t);
        o.mira = mix3(A.p('zc'), A.fermo(185, 8, 12), f);
        o.su = A.inclina(o.pos, o.mira, 0.5);
        o.fov = mix(zoom(A, o.pos, 'zc', 0.3, 12, 40), 40, g); o.vento = 0; o.mano = 0.5;
        return o;
      },
      eventi: [
        { t: 0, fai: 'abbatti', su: 'zc', muto: true },
        { t: 1.9, fai: 'tuffo', su: 'zc', grande: 1.8 },
      ],
    },

    // 12 · 24,02–26,0 s — la flotta: camera bassa sull'acqua, di fianco. La formazione scende in picchiata da sinistra,
    // uscendo dal sole; suona l'allarme, le navi rispondono con le mitragliere, la contraerea pesante scoppia intorno, le
    // prime bombe in acqua, un cacciatorpediniere colpito
    {
      da: 24.02, a: 26.0, nome: 'flotta', mira: null, soggetto: 'flotta',
      // (13/12) nel riferimento della nave: da dritta il sole sta alle spalle della camera e la portaerei nuova si vede (prima
      // la si riprendeva dal lato in ombra: una sagoma nera)
      luogo: sulPonte,
      attori: {
        eroe: { ruolo: 'eroe', chiavi: [[0, -560, -40, 270], [1.0, -350, -18, 180], [2.1, -140, 0, 102]] },
        g1: { ruolo: 'gregario', modello: 'f4u', id: 1, chiavi: [[0, -582, -18, 266], [1.0, -372, 4, 177], [2.1, -163, 22, 100]] },
        g2: { ruolo: 'gregario', modello: 'f4u', id: 2, chiavi: [[0, -588, -65, 264], [1.0, -378, -43, 176], [2.1, -168, -25, 98]] },
        g3: { ruolo: 'gregario', modello: 'f4u', id: 3, chiavi: [[0, -610, -90, 260], [1.0, -400, -68, 172], [2.1, -191, -50, 94]] },
        g4: { ruolo: 'gregario', modello: 'f4u', id: 4, chiavi: [[0, -720, 30, 330], [1.0, -520, 46, 242], [2.1, -315, 60, 154]] },
        g5: { ruolo: 'gregario', modello: 'f4u', id: 5, chiavi: [[0, -750, 10, 338], [1.0, -548, 24, 250], [2.1, -343, 36, 160]] },
      },
      camera(t, A, o) {
        // (13/12) la portaerei nuova regge da vicino: 270 m di fianco invece di 470
        // sul telefono dritto più verso prua: di scorcio la nave ci sta tutta
        const f = liscio(0, 1.98, t);
        // (17/12) la camera si avvicina alla nave e sale mentre la squadriglia scende: dolly lento, non un punto fisso
        o.pos = A.stretto() ? A.fermo(mix(235, 205, f), mix(220, 196, f), mix(9, 15, f)) : A.fermo(mix(120, 88, f), mix(285, 255, f), mix(9, 16, f));
        // sul telefono dritto il campo orizzontale è stretto: la mira resta più verso la portaerei (all'origine del luogo),
        // la formazione che scende da sopra ci sta lo stesso (il campo verticale lì è largo)
        // (giro 5) prima la portaerei stava tagliata sul bordo sinistro: ora la mira parte da lei e scivola appena verso la
        // formazione che scende
        o.mira = A.stretto() ? mix3(A.fermo(32, 0, 42), A.p('eroe'), 0.05 + 0.06 * f) : mix3(A.fermo(8, 0, 46), A.p('eroe'), 0.06 + 0.09 * f);
        o.su = A.inclina(o.pos, o.mira, 1.5);
        o.fov = mix(43, 41, f); o.vento = 0.35; o.mano = 0.3;
        return o;
      },
      eventi: [
        { t: 0, fai: 'danni', flottiglia: 0, nave: 1, indice: 0, quanti: 40 },
        { t: 0, fai: 'danni', flottiglia: 0, nave: 2, indice: 2, quanti: 25 },
        { t: 0, fai: 'suono', nome: 'sirena', flottiglia: 0, nave: 0, indice: 0, quota: 24, forza: 1.6, ref: 260, lp: 7000 },
        { t: 0, fai: 'contraerea', flottiglia: 0, verso: ['eroe', 'g1', 'g2', 'g3', 'g4'], durata: 1.98, ogni: 0.025, sparsa: 70 },
        { t: 0, fai: 'flak', su: 'eroe', durata: 1.98, ogni: 0.12, raggio: 170, minimo: 40, avanti: 0.5 },
        { t: 0.1, fai: 'flak', punto: [-260, 0, 260], durata: 1.9, ogni: 0.16, raggio: 260, minimo: 40 },
        { t: 0.2, fai: 'segnale', nome: 'didascalia', testo: 'ENEMY CARRIER GROUP', durata: 1.7 },
        { t: 0.4, fai: 'acqua', punto: [-190, 60, 0] },
        { t: 0.85, fai: 'acqua', punto: [-60, 78, 0] },
        { t: 1.15, fai: 'bombaNave', flottiglia: 0, nave: 2, indice: 3, danni: 60, forza: 1.1 },
        { t: 1.4, fai: 'acqua', punto: [40, 66, 0] },
        { t: 1.6, fai: 'acqua', punto: [205, 20, 0] },
      ],
    },

    // 13 · 26,0–27,7 s — la contraerea: dal ponte della portaerei, col teleobiettivo verso poppa, i P-51 che arrivano
    // attraverso il muro dei traccianti e degli scoppi neri
    {
      // (giro 5) prima: cielo, una nuvola e il fianco grigio della nave, gli aerei invisibili. Ora un teleobiettivo
      // sul ponte, a prua, 3 m sopra il legno (PONTE), che guarda verso poppa: il ponte in basso che
      // fugge verso la poppa, sopra la poppa i P-51 che arrivano in picchiata leggera contro l'obiettivo e crescono
      // (da 630 m a 220 m), la contraerea che sale loro incontro. Un aereo che scende ripido non ci sta: il ponte
      // uscirebbe dal basso del quadro (era il difetto del primo tentativo)
      da: 26.0, a: 27.7, nome: 'contraerea', mira: null, soggetto: 'eroe', controllo: false,
      luogo: sulPonte,
      attori: {
        eroe: { ruolo: 'eroe', chiavi: [[0, -520, 4, 120], [1.7, -120, 2, 45]] },
        g1: { ruolo: 'gregario', modello: 'f4u', id: 1, chiavi: [[0, -560, 34, 132], [1.7, -170, 28, 56]] },
        g2: { ruolo: 'gregario', modello: 'f4u', id: 2, chiavi: [[0, -590, -30, 140], [1.7, -205, -24, 64]] },
      },
      camera(t, A, o) {
        // (10/12) con la portaerei del 1942 l'isola sta a sinistra (destra negativa) e il fumaiolo a dritta: dalla camera
        // di prima (62 m, 10 m a sinistra) l'isola copriva un terzo del quadro. Ora la camera sta quasi a prua (115 m),
        // sull'asse: isola e fumaiolo restano piccoli ai due lati del quadro, il ponte fugge verso poppa in mezzo.
        // Sul telefono dritto si vede più ponte in basso: a 115 m il cerchio rosso della prua prendeva un quarto del
        // quadro, da 92 m resta dietro la camera. (18/12) Sul telefono dritto con l'obiettivo a 16° il fumaiolo (a sinistra) e l'isola (a destra)
        // venivano tagliati dai bordi per tutta l'inquadratura: ora campo 24° e camera a 98 m, tutti e due interi (prova-inquadrature-nave.mjs)
        o.pos = A.fermo(A.stretto() ? 98 : 115, 0, PONTE + 3);
        // sul telefono in verticale fovSchermo allarga il campo in altezza: si mira più in alto, se no il ponte prende
        // mezzo quadro, e si stringe l'obiettivo (in larghezza restano 20°)
        o.mira = mix3(A.fermo(-300, 0, A.stretto() ? 106 : 40), A.p('eroe'), 0.5);
        o.su = A.inclina(o.pos, o.mira, 2);
        o.fov = A.stretto() ? 24 : mix(23, 21, liscio(0, 1.7, t)); o.vento = 0; o.mano = 0.6;
        o.fuoco = 0.55;   // (16/12) teleobiettivo: profondità di campo corta
        return o;
      },
      eventi: [
        { t: 0, fai: 'contraerea', flottiglia: 0, verso: ['eroe', 'g1', 'g2'], durata: 1.7, ogni: 0.018, sparsa: 40 },
        { t: 0, fai: 'flak', su: 'eroe', durata: 1.7, ogni: 0.13, raggio: 150, minimo: 40, avanti: 0.45 },
        { t: 0.15, fai: 'flak', su: 'g2', durata: 1.5, ogni: 0.2, raggio: 160, minimo: 40, avanti: 0.45 },
        { t: 1.05, fai: 'acqua', punto: [-150, 45, 0], forza: 1.1 },
        { t: 1.1, fai: 'scossa', forza: 0.45 },
      ],
    },

    // 14 · 27,7–29,62 s — la picchiata: camera dietro la coda, il ponte della portaerei che si avvicina, la raffica sul
    // ponte, la contraerea vicinissima, poi la cabrata a pelo d'acqua
    {
      da: 27.7, a: 29.62, nome: 'picchiata', mira: null, soggetto: 'eroe',
      luogo: sulPonte,
      attori: {
        // in pianta dritto sull'asse del ponte (a 20 m sull'acqua): a 250 m/s anche 8 m di scarto laterale fanno una virata
        // di 70° (φ = atan(Vω/g)); il punto più basso è 14 m sopra il ponte, sotto la cima dell'isola che sta di lato
        eroe: { ruolo: 'eroe', chiavi: [[0, -345, 0, 225], [0.4, -260, 0, 165], [1.2, -95, 0, 50], [1.65, 10, 0, 34], [2.0, 100, 0, 46]], rollio: [[0, -3], [0.4, 4], [1.2, -3], [2.0, 0]] },
        g1: { ruolo: 'gregario', modello: 'f4u', id: 1, chiavi: [[0, -390, 28, 235], [0.4, -300, 30, 175], [1.2, -140, 34, 60], [2.0, 40, 40, 45]] },
      },
      camera(t, A, o) {
        o.pos = dietro(A, 'eroe', t, 0.06, -4, 1.2, 3.6);
        o.mira = A.muso('eroe', 80, 0, -2.2);
        if (o.pos[1] < 6) o.pos[1] = 6;
        o.su = A.inclina(o.pos, o.mira, -A.banco('eroe') * 57.3 * 0.4);
        o.fov = 46; o.vento = 1; o.mano = 0.3;
        return o;
      },
      eventi: [
        { t: 0, fai: 'contraerea', flottiglia: 0, verso: ['eroe', 'g1'], durata: 1.92, ogni: 0.025, sparsa: 45 },
        { t: 0, fai: 'flak', su: 'eroe', durata: 1.4, ogni: 0.13, raggio: 75, minimo: 20, avanti: 0.4 },
        // (13/12, W5c) la raffica cammina sul ponte da poppa a prua, in mezzo agli aerei parcheggiati, che saltano uno
        // dopo l'altro (grafica/portaerei-eroe.js: i colpi vicini li incendiano)
        { t: 0.34, fai: 'spara', durata: 1.0, forza: 1 },
        ...[[0.54, -104, 3], [0.61, -94, -4], [0.68, -84, 4], [0.75, -74, -5], [0.82, -66, 5], [0.89, -57, -5], [0.96, -50, 5], [1.03, -41, 4], [1.1, -33, -4], [1.18, -20, 1], [1.26, -6, -1]]
          .map(([t, a, d]) => ({ t, fai: 'colpito', punto: [a, d, PONTE + 0.5], nave: 0 })),
        { t: 1.35, fai: 'scossa', forza: 0.5 },
      ],
    },

    // 15 · 29,62–32,57 s — l'impatto (13/12, W5c: rifatta): camera a pelo d'acqua al mascone di dritta della portaerei, col
    // sole alle spalle: la nave nuova riempie mezzo quadro, illuminata. Il capo esce dalla prua e passa sopra la camera;
    // dietro di lui le bombe dei gregari camminano sul ponte da poppa, gli aerei parcheggiati saltano, poi le esplosioni
    // dentro la nave. La musica si apre in un tappeto morbido: si sentono le esplosioni
    {
      da: 29.62, a: COLPO_MUSICA, nome: 'impatto', mira: null, soggetto: 'portaerei',
      luogo: sulPonte,
      attori: {
        eroe: { ruolo: 'eroe', chiavi: [[0, 95, 0, 44], [0.7, 200, 122, 24], [1.4, 300, 250, 50]] },
        g1: { ruolo: 'gregario', modello: 'f4u', id: 1, chiavi: [[0, -150, 10, 95], [0.7, 10, 8, 44], [1.4, 165, 60, 42]] },
        g2: { ruolo: 'gregario', modello: 'f4u', id: 2, chiavi: [[0, -330, -25, 150], [1.0, -95, -5, 60], [2.0, 130, 60, 48]] },
        g3: { ruolo: 'gregario', modello: 'f4u', id: 3, chiavi: [[0.9, -420, 25, 170], [2.0, -170, 8, 66], [2.95, 50, 0, 50]] },
      },
      camera(t, A, o) {
        const st = A.stretto();      // sul telefono dritto più verso prua, come nella 12
        // (18/12) la nave resta INTERA nel quadro per tutto il colpo, su ogni schermo (controllo: strumenti/prova-inquadrature-nave.mjs,
        // regola 4). Prima la camera stava a 135 m e girava verso poppa mentre la nave avanzava di 22 m (7,5 m/s): la prua usciva dal
        // quadro (fino a 1,4 volte il mezzo quadro, con la portaerei tagliata a destra). Ora è più indietro (150 m, campo da 44° a 47°),
        // e la mira non scivola più verso poppa: segue la nave che avanza (da 20 a 25 m verso prua) e sale appena sul fumo
        const h = liscio(0, 2.95, t);
        o.pos = st ? A.fermo(mix(250, 262, h), mix(98, 90, h), 6) : A.fermo(mix(180, 185, h), 150, mix(6, 7, h));
        const g = liscio(1.7, 2.95, t);
        o.mira = mix3(A.fermo(st ? 42 : 20, 0, PONTE + 6), A.fermo(st ? 55 : 25, 0, PONTE + (st ? 16 : 20)), g);
        o.su = A.inclina(o.pos, o.mira, -2);
        o.fov = st ? mix(38, 46, g) : mix(44, 47, g); o.vento = 0; o.mano = 0.4;
        return o;
      },
      eventi: [
        // (giro 5) tutto finisce prima del silenzio che precede il titolo (ARCO_MIX, da 32,08 s)
        { t: 0, fai: 'contraerea', flottiglia: 0, verso: ['eroe', 'g1', 'g2', 'g3'], durata: 2.4, ogni: 0.05, sparsa: 60 },
        { t: 0.55, fai: 'bombaNave', punto: [-72, 3, 0], quota: PONTE + 1, danni: 70, forza: 1.5 },
        { t: 0.82, fai: 'bombaNave', punto: [-32, -3, 0], quota: PONTE + 1, danni: 85, forza: 1.6 },
        { t: 0.97, fai: 'esplodi', punto: [-92, 4, PONTE + 1], forza: 1.3 },
        { t: 1.17, fai: 'esplodi', punto: [-52, -5, PONTE + 5], forza: 1.4 },
        { t: 1.45, fai: 'bombaNave', punto: [18, 4, 0], quota: PONTE + 1, danni: 95, forza: 1.8 },
        { t: 1.7, fai: 'esplodi', punto: [-36, 6, PONTE + 9], forza: 1.5 },
        { t: 2.05, fai: 'esplodi', punto: [-8, -6, PONTE + 5], forza: 1.4 },
        { t: 2.15, fai: 'bombaNave', flottiglia: 0, nave: 1, indice: 0, danni: 80, forza: 1.3 },
        { t: 2.3, fai: 'esplodi', punto: [-58, 4, PONTE + 15], forza: 2.2 },
        { t: 2.32, fai: 'scossa', forza: 0.4 },
      ],
    },

    // 16 · 32,57–37 s — il titolo: sul colpo dell'orchestra, la formazione risale dalla flotta in fiamme verso la camera
    // e le passa sopra; la camera guarda il sole basso, le navi in controluce. Da 33,9 s il titolo va al suo posto nel
    // menu; a 36 s le immagini sfumano nel menu dal vivo
    {
      da: COLPO_MUSICA, a: DURATA + 1, nome: 'titolo', mira: null, soggetto: 'portaerei',
      luogo: sullaFlotta,
      attori: {
        // (giro 5) Davide: nel titolo nessun aereo. Ora la formazione esce dal fumo della portaerei e passa sopra la camera
        // (30 m) mentre il titolo si posa, poi sale verso il sole
        eroe: { ruolo: 'eroe', chiavi: [[0, 300, -26, 40], [1.0, 440, -34, 44], [2.0, 580, -40, 75], [4.5, 900, -40, 170]] },
        g1: { ruolo: 'gregario', modello: 'f4u', id: 1, chiavi: [[0, 280, -6, 42], [1.0, 420, -14, 46], [2.0, 560, -20, 77], [4.5, 880, -20, 172]] },
        g2: { ruolo: 'gregario', modello: 'f4u', id: 2, chiavi: [[0, 276, -50, 41], [1.0, 416, -58, 45], [2.0, 556, -64, 76], [4.5, 876, -64, 171]] },
        g3: { ruolo: 'gregario', modello: 'f4u', id: 3, chiavi: [[0, 250, -70, 39], [1.0, 390, -78, 43], [2.0, 530, -84, 74], [4.5, 850, -84, 169]] },
      },
      camera(t, A, o) {
        o.pos = A.fermo(440, -40, 16);
        // guarda la portaerei in fiamme verso il sole, un poco in su: la nave nel terzo basso, il titolo nel cielo sopra
        // di lei, la formazione che sale dalla nave verso la camera
        const f = liscio(0, 2.4, t);
        o.mira = mix3(A.fermo(0, -10, 92), A.p('eroe'), 0.12 * f);
        o.su = A.inclina(o.pos, o.mira, 0);
        o.fov = mix(40, 44, f); o.vento = 0; o.mano = 0.2;
        return o;
      },
      eventi: [
        { t: 0, fai: 'segnale', nome: 'logo' },
        { t: 0, fai: 'sub', forza: 0.55, coda: 1.6 },       // (giro 5) il colpo del titolo, dopo il silenzio, si sente nel petto
        { t: 0, fai: 'danni', flottiglia: 0, nave: 0, indice: 0, quanti: 90 },
        { t: 0.1, fai: 'esplodi', punto: [-30, 10, PONTE + 5], forza: 1.2 },
        { t: 0.9, fai: 'esplodi', punto: [25, -15, PONTE - 1], forza: 0.9 },
        { t: 1.3, fai: 'segnale', nome: 'menu' },
        { t: 2.2, fai: 'esplodi', punto: [-5, 0, PONTE + 11], forza: 1 },
      ],
    },
  ],
};


// ---------------------------------------------------------------- il menu dal vivo

// Dietro il menu il proprio aereo, coi due gregari dietro, sopra la laguna di Midway a 480 m. La camera è la vetrina del
// menu (scena.js): qui camera: null. Ogni tanto, lontano, un boato o la contraerea della base nemica.
// (10/12, giro 4) Davide: «il video dell'aereo che sta in vetrina nel menu principale è un movimento veramente surreale,
// forse è meglio se lo tieni fermo». Prima volava in un giro largo (inclinato di 23° per tutto il tempo) con la camera
// che gli girava attorno e la turbolenza: ora sta fermo nel cielo dove cominciava quel giro (luogo fermo, regia.js),
// col muso lungo la stessa rotta. Gira l'elica; la vita è al 15% (un dondolio lentissimo, meno di mezzo grado), e la
// camera non gira più attorno: una panoramica lentissima avanti e indietro (VETRINA in scena.js)
export const MENU_POSTO = { x: -3930, z: 602, y: 480, rotta: -2.5124, vel: 0, fermo: true, velFinta: 104 };
const VITA_MENU = 0.15;
export const MENU = {
  durata: Infinity,
  inquadrature: [{
    da: 0, a: Infinity, nome: 'menu',
    luogo: MENU_POSTO,
    vita: VITA_MENU,
    attori: {
      eroe: { ruolo: 'eroe' },
      g1: { ruolo: 'gregario', modello: 'f4u', id: 1, chiavi: [[0, -42, 36, -5]] },
      g2: { ruolo: 'gregario', modello: 'f4u', id: 2, chiavi: [[0, -78, -46, -10]] },
    },
    camera: null,
    inizio(set) { set._lontano = 6 + Math.random() * 8; },
    // un rumore lontano ogni 14-30 s: un boato o un po' di contraerea
    ogni(t, dt, set, inq, api) {
      if (t < set._lontano) return;
      set._lontano = t + 14 + Math.random() * 16;
      api.lontano();
    },
  }],
};

// ---------------------------------------------------------------- lo sfondo del caricamento

// Il Pacifico visto dall'alto: la laguna di Midway da 2,2 km, la camera dritta verso il basso che scivola piano verso
// est (il nord in alto). Nessun aereo (il proprio non si vede): le sagome che passano sono disegnate sopra (apertura.js)
export const CARICAMENTO = {
  durata: Infinity,
  inquadrature: [{
    da: 0, a: Infinity, nome: 'caricamento',
    luogo: { x: -3600, z: -1900, y: 0, rotta: 0, vel: 14 },
    attori: {},
    camera(t, A, o) {
      o.pos = A.luogo(t, 0, 0, 2200);
      o.mira = A.luogo(t, 0, 0.01, 0);
      o.su = [0, 0, -1];
      o.fov = 48; o.vento = 0;
      return o;
    },
  }],
};
