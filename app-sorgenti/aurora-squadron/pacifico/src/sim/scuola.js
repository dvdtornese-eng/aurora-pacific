// Aurora Squadron: Pacific 1942 — la scuola di volo EARN YOUR WINGS (16/12, fase C, W11, regole 29).
//
// (16/12 sera, Davide: «basta fargli fare tutto in una volta, con segnali a schermo chiarissimi, 3D, da rosso a verde»)
// UNA SOLA SESSIONE di volo nell'arena della laguna (nuovaPartita(seme, 'dogfight', { scuola: 1 })): niente punti, niente
// carriera, niente replay (main.js). La sessione è una fila di PASSI (virata a sinistra e a destra, cabrata e picchiata,
// velocità, freno, manovre, tiro, anticipo, Zero veri, bassa quota, bombardieri, gregari, atterraggio, decollo).
// Ogni passo ha: la frase della radio, un titolo e i SEGNI per lo schermo (`segni`: frecce 3D, anelli sui bersagli, tasti,
// ognuno con `ok`: rossi finché il giocatore non fa la cosa, verdi mentre la fa; li disegna scuola-segni.js, leggendo
// segniScuola(s)) e una condizione che la simulazione controlla ogni passo; quando è vera si passa al passo dopo, e finito
// l'ultimo la sessione è riuscita (`s.finitoAl`, `s.esito = 1`, evento 'scuolaFatta').
// (I segni sono un'eccezione voluta, solo per la scuola, alla regola «niente messaggi a schermo» del resto del gioco.)
//
// Le frasi dicono i comandi con dei segnaposto ({boost}, {brake}, {evade}, {fire}, {gear}, {order}, {stick}) che
// l'interfaccia (src/scuola.js) riempie secondo lo strumento che il giocatore sta usando (dito, tastiera, gamepad).
//
// Come il resto di sim/: niente three.js, niente Math.random né trigonometria di Math, tutto ciò che decide la partita entra
// nell'impronta (improntaScuola). I voli senza `s.scuola` non cambiano nemmeno un bit.

import { atan2, PI, DUE_PI } from './numeri.js';
import { ARENA, PISTE_MIDWAY } from './mondo.js';
import { zeroScuola, bersaglioScuola } from './nemici.js';
import { incursioneMissione } from './battaglia.js';

const HZ = 60;
const AVVIO = 90;                  // passi di respiro prima della prima frase (1,5 s)
const IO = 'INSTRUCTOR';

// il verso (rotta) del muso, 0 = verso −z; avanti = (−sen a, −cos a)
const rotta = s => atan2(-s.dir[0], -s.dir[2]);
const avvolgi = a => a - DUE_PI * Math.floor((a + PI) / DUE_PI);
const sulSuolo = s => s.pos[1] - s.suolo;

// un bersaglio davanti al giocatore: `dietro` metri avanti (negativo = dietro), `lato` a destra, stesso verso del giocatore
function davanti(s, avanti, lato, docile) {
  const l = Math.sqrt(s.dir[0] * s.dir[0] + s.dir[2] * s.dir[2]) || 1, fx = s.dir[0] / l, fz = s.dir[2] / l;
  zeroScuola(s, s.pos[0] + fx * avanti - fz * lato, s.pos[1], s.pos[2] + fz * avanti + fx * lato, fx, fz, docile);
}

// i bombardieri della lezione 11 ancora da prendere: in volo e non ancora usciti dall'arena dopo lo sgancio
function bombardieriInGioco(s) {
  const A = s.arena, lontano = (A.raggio + A.rientro) * (A.raggio + A.rientro);
  let n = 0;
  for (const a of s.stormo) {
    if (!a.vivo || !a.missione || a.ruolo !== 1) continue;
    const dx = a.x - A.cx, dz = a.z - A.cz;
    if (a.aCasa && dx * dx + dz * dz > lontano) continue;
    n++;
  }
  return n;
}

// ---- i segni per lo schermo (solo lettura: non cambiano la simulazione) ----
// quanto il muso punta al punto (coseno dell'angolo): 1 = dritto sul punto
function punta(s, x, y, z) {
  const dx = x - s.pos[0], dy = y - s.pos[1], dz = z - s.pos[2], l = Math.sqrt(dx * dx + dy * dy + dz * dz) || 1;
  return (dx * s.dir[0] + dy * s.dir[1] + dz * s.dir[2]) / l;
}
const ALLINEATO = 0.993;   // sotto i 7° dal bersaglio il segno diventa verde
// lo Zero (o il bombardiere) vivo più vicino, o null
function piuVicino(lista, s, ok) {
  let m = null, md = 1e18;
  for (const a of lista) {
    if (!a.vivo || !ok(a)) continue;
    const dx = a.x - s.pos[0], dy = a.y - s.pos[1], dz = a.z - s.pos[2], d = dx * dx + dy * dy + dz * dz;
    if (d < md) { md = d; m = a; }
  }
  return m;
}
const bersaglio = (lista, ok) => s => {
  const z = piuVicino(lista(s), s, ok);
  return z ? [{ t: 'bersaglio', x: z.x, y: z.y, z: z.z, ok: punta(s, z.x, z.y, z.z) > ALLINEATO }] : [];
};
const zeri = bersaglio(s => s.zeri, () => true);
// l'aereo parcheggiato della scuola ancora in piedi più vicino
const bersaglioTerra = s => piuVicino(s.aTerra, s, a => a.scuola);
const bombardieri = bersaglio(s => s.stormo, a => a.missione && a.ruolo === 1);
const tasto = (k, ok) => (s, S) => [{ t: 'tasto', k, ok: !!ok(s, S) }];
const fuoco = s => [...zeri(s), { t: 'tasto', k: 'fire', ok: s.spari > 0 && s.passo - s.prossimoColpo < 15 }];
// la pista: soglia (la fine dove si atterra) e il punto d'avvicinamento a 1,9 km, a 280 m
const PISTA = PISTE_MIDWAY[0];
const AVVICINAMENTO = (() => { const dx = PISTA.bx - PISTA.ax, dz = PISTA.bz - PISTA.az, l = Math.sqrt(dx * dx + dz * dz); return { x: PISTA.ax - dx / l * 1900, z: PISTA.az - dz / l * 1900 }; })();
const metaPista = (s, avvic) => avvic ? { t: 'meta', x: AVVICINAMENTO.x, y: 280, z: AVVICINAMENTO.z } : { t: 'meta', x: PISTA.ax, y: 40, z: PISTA.az };
const lontano = (s, p, r) => { const dx = s.pos[0] - p.x, dz = s.pos[2] - p.z; return dx * dx + dz * dz > r * r; };

const ZERO_QUOTA = 1100;
// La sessione. `start`: dove si parte (metri dal centro dell'arena, e la rotta) e a che quota; `passi`: la fila di
// { radio, titolo, segni, prog, entra, fatto }; la radio dice le stesse cose, coi nomi dei comandi del dispositivo ({stick}...)
export const LEZIONI = [
  {
    id: 1, nome: 'EARN YOUR WINGS', start: { x: 0, z: 800, rotta: 0 }, quota: ZERO_QUOTA, aiuto: 'facile', gregari: 2, attacco: true,
    // gli Zero veri della sessione: arrivano al passo «DOGFIGHT» (nessuno prima: prossimaOndata altissima finché non si entra)
    ondate: [2], ondata: 1e9,
    passi: [
      { radio: [IO, 'Welcome aboard. Steer with {stick}: turn left.'], titolo: 'TURN LEFT',
        segni: (s, S) => [{ t: 'sx', ok: S.dr > 0.002 }], prog: (s, S) => S.a / 1.0,
        fatto: (s, S) => { if (S.dr > 0) S.a += S.dr; return S.a >= 1.0; } },
      { radio: [IO, 'Good. Now turn right.'], titolo: 'TURN RIGHT',
        segni: (s, S) => [{ t: 'dx', ok: S.dr < -0.002 }], prog: (s, S) => S.a / 1.0,
        fatto: (s, S) => { if (S.dr < 0) S.a -= S.dr; return S.a >= 1.0; } },
      { radio: [IO, 'Now pull the nose up and climb.'], titolo: 'NOSE UP',
        entra: (s, S) => { S.b = s.pos[1]; },
        segni: s => [{ t: 'su', ok: s.dir[1] > 0.08 }], prog: (s, S) => (s.pos[1] - S.b) / 120, fatto: (s, S) => s.pos[1] - S.b >= 120 },
      { radio: [IO, 'Now push the nose down and dive.'], titolo: 'NOSE DOWN',
        entra: (s, S) => { S.b = s.pos[1]; },
        segni: s => [{ t: 'giu', ok: s.dir[1] < -0.08 }], prog: (s, S) => (S.b - s.pos[1]) / 100, fatto: (s, S) => S.b - s.pos[1] >= 100 },
      { radio: [IO, 'Hold {boost} to speed up.'], titolo: 'SPEED UP',
        segni: tasto('boost', s => s.vel >= s.P.velTurbo * 0.88), prog: s => s.vel / (s.P.velTurbo * 0.88), fatto: s => s.vel >= s.P.velTurbo * 0.88 },
      { radio: [IO, 'Fast enough. Now hold {brake} to slow down.'], titolo: 'SLOW DOWN',
        segni: tasto('brake', s => s.vel <= s.P.velFreno + 8), prog: s => 1 - (s.vel - s.P.velFreno - 8) / (s.P.velTurbo - s.P.velFreno), fatto: s => s.vel <= s.P.velFreno + 8 },
      { radio: [IO, 'Press {evade} for an evasive move, three times. Nothing can hit you while it lasts.'], titolo: 'EVASIVE MOVE x3',
        entra: (s, S) => { S.b = s.manovre; },
        segni: (s, S) => [{ t: 'tasto', k: 'evade', ok: !!s.manovra }], prog: (s, S) => (s.manovre - S.b) / 3, fatto: (s, S) => s.manovre - S.b >= 3 },
      { radio: [IO, 'Zero ahead. He will not shoot back. Line him up and {fire}.'], titolo: 'SHOOT THE ZERO',
        entra: (s, S) => { S.b = s.abbattuti; davanti(s, 500, 0, 1); },
        segni: fuoco, prog: (s, S) => (s.centrati > 0 ? 0.5 : 0) + (s.abbattuti - S.b) * 0.5, fatto: (s, S) => s.abbattuti - S.b >= 1 },
      { radio: [IO, 'These two are turning. Put the cream line on the red dotted one and {fire}.'], titolo: 'LEAD THE SHOT',
        entra: (s, S) => { S.b = s.abbattuti; davanti(s, 700, -200, 2); davanti(s, 800, 220, 2); },
        segni: fuoco, prog: (s, S) => (s.abbattuti - S.b) / 2, fatto: (s, S) => s.abbattuti - S.b >= 2 },
      { radio: [IO, 'Two Zeros inbound, and they shoot back. Down them both; use {evade} when one is on your tail.'], titolo: 'DOGFIGHT',
        entra: (s, S) => { S.b = s.abbattuti; s.prossimaOndata = s.passo + 4 * HZ; },
        segni: fuoco, prog: (s, S) => (s.abbattuti - S.b) / 2, fatto: (s, S) => s.abbattuti - S.b >= 2 },
      { radio: [IO, 'Over the sea now. Push the nose down and get under 200 metres.'], titolo: 'GO LOW',
        segni: s => [{ t: 'giu', ok: s.dir[1] < -0.05 || sulSuolo(s) < 220 }], prog: s => 1 - (sulSuolo(s) - 200) / 900, fatto: s => sulSuolo(s) < 200 },
      { radio: [IO, 'Stay low for three seconds. Watch the PULL UP warning.'], titolo: 'STAY LOW',
        segni: s => [{ t: 'giu', ok: sulSuolo(s) < 220 }], prog: (s, S) => S.a / (3 * HZ),
        fatto: (s, S) => { S.a = sulSuolo(s) < 220 ? S.a + 1 : 0; return S.a >= 3 * HZ; } },
      { radio: [IO, 'Now climb away! Pull the nose up.'], titolo: 'CLIMB AWAY',
        segni: s => [{ t: 'su', ok: s.dir[1] > 0.08 }], prog: s => sulSuolo(s) / 600, fatto: s => sulSuolo(s) > 600 },
      { radio: [IO, 'Bombers inbound. Find them and break up the formation: two of them.'], titolo: 'STOP THE BOMBERS',
        entra: (s, S) => { S.b = s.giuBombardieri; incursioneMissione(s, { bombardieri: 3, scorta: 0 }); },
        segni: (s, S) => [...bombardieri(s), { t: 'tasto', k: 'fire', ok: s.spari > 0 && s.passo - s.prossimoColpo < 15 }], prog: (s, S) => (s.giuBombardieri - S.b) / 2, fatto: (s, S) => s.giuBombardieri - S.b >= 2 },
      { radio: [IO, 'Red Two and Red Three fly with you. Press {order} until they attack.'], titolo: 'SEND THE WINGMEN',
        entra: (s, S) => { S.b = s.abbattuti + s.abbattutiGregari; davanti(s, 1800, 0, 2); },
        segni: tasto('order', s => s.ordine === 1), prog: s => (s.ordine === 1 ? 1 : 0), fatto: s => s.ordine === 1 },
      // (18/12) entra() azzera S.b: senza questo `entra` il conto partiva da 0 e, con gli Zero già abbattuti nei passi prima, il passo
      // era finito appena si entrava (un fotogramma, frase e segni mai visti). Si conta da qui. Se non resta nessuno Zero da attaccare
      // (preso dal giocatore mentre ordinava) il passo non può restare appeso: passa dopo tre secondi.
      { radio: [IO, 'They are attacking. Let them take the Zero.'], titolo: 'WINGMEN ATTACK',
        entra: (s, S) => { S.b = s.abbattutiGregari + s.abbattuti; },
        segni: zeri, prog: () => 0,
        fatto: (s, S) => s.abbattutiGregari + s.abbattuti - S.b >= 1 || (s.passo - S.da > 3 * HZ && !s.zeri.some(z => z.vivo)) },
      { radio: [IO, 'Call them back: press {order} until they form up on your wing.'], titolo: 'FORM UP',
        segni: tasto('order', s => s.ordine === 2), prog: s => (s.ordine === 2 ? 1 : 0), fatto: s => s.ordine === 2 },
      // (D1, regole 32) le bombe: tre aerei parcheggiati su Spit Island (messi all'avvio, bersaglioScuola); il tasto 1 (BOMB) sgancia
      { radio: [IO, 'Parked aircraft on Spit Island. Fly over them and press {bomb} to drop a bomb.'], titolo: 'BOMB THE TARGETS',
        entra: (s, S) => { if (s.ord && s.ord.b < 3) s.ord.b = 3; S.b = s.distruttiTerra; },
        segni: (s, S) => { const t = bersaglioTerra(s); return [...(t ? [{ t: 'bersaglio', x: t.x, y: t.y, z: t.z, ok: punta(s, t.x, t.y, t.z) > 0.9 }] : []), { t: 'tasto', k: 'bomb', ok: s.ordPronto > s.passo }]; },
        prog: (s, S) => (s.distruttiTerra - S.b) / 2,
        fatto: (s, S) => s.distruttiTerra - S.b >= 2 || (s.usoArmi > 0 && s.ord.b === 0 && !s.ordigni.length) },
      { radio: [IO, 'Now land. Fly through the ring: the runway is behind it.'], titolo: 'FLY TO THE RING',
        segni: s => [{ ...metaPista(s, true), ok: !lontano(s, AVVICINAMENTO, 700) }], prog: s => 0, fatto: s => !lontano(s, AVVICINAMENTO, 450) },
      { radio: [IO, 'Line up with the runway and slow down: {gear} lowers the wheels.'], titolo: 'WHEELS DOWN',
        segni: s => [metaPista(s, false), { t: 'tasto', k: 'gear', ok: s.carrello === 1 }], prog: s => 0, fatto: s => s.carrello === 1 },
      { radio: [IO, 'Wheels down. Ease down and touch the runway nose-up, gently.'], titolo: 'LAND',
        segni: s => [{ ...metaPista(s, false), ok: s.carrello === 1 && sulSuolo(s) < 60 }], prog: s => 0, fatto: s => s.atterraggi >= 1 },
      { radio: [IO, 'Hold {brake} until you stop. The ground crew will rearm you.'], titolo: 'BRAKE TO A STOP',
        segni: tasto('brake', s => s.vel < 3), prog: s => 0, fatto: s => s.eventi.includes('riarmato') },
      { radio: [IO, 'Armed and fuelled. Hold {boost}, pull back and take off.'], titolo: 'TAKE OFF',
        segni: tasto('boost', s => s.rulla && s.vel > 20), prog: s => 0, fatto: s => !s.rulla && sulSuolo(s) > 30 },
    ],
    // se i bombardieri sono passati o abbattuti troppo presto, ne arrivano altri (vedi passoScuola)
    // (regole 32) tre aerei parcheggiati su Spit Island, per il passo delle bombe
    prepara: s => { for (let k = 0; k < 3; k++) bersaglioScuola(s, -1940 + k * 40, 380 + (k - 1) * 22); },
    rilancia: s => { incursioneMissione(s, { bombardieri: 3, scorta: 0 }); },
    // il passo dei bombardieri: da lì in poi vale il rilancio
    passoBombardieri: 13,
    fine: [IO, 'Well flown. You have earned your wings, pilot.'],
  },
];
export const LEZIONE = Object.fromEntries(LEZIONI.map(l => [l.id, l]));
// la lezione dopo quella data (null dopo l'ultima): ora c'è una sola sessione
export const lezioneDopo = id => { const i = LEZIONI.findIndex(l => l.id === id); return i >= 0 ? LEZIONI[i + 1] || null : null; };

// dove si parte: sempre dentro l'arena, col muso verso il centro, tranne l'atterraggio (1,9 km prima della soglia della pista)
export function partenzaScuola(L) {
  if (L.pista !== undefined) {
    const p = PISTE_MIDWAY[L.pista], dx = p.bx - p.ax, dz = p.bz - p.az, l = Math.sqrt(dx * dx + dz * dz), ux = dx / l, uz = dz / l;
    return { x: p.ax - ux * 1900, z: p.az - uz * 1900, rotta: atan2(-ux, -uz) };
  }
  return { x: ARENA.cx + L.start.x, z: ARENA.cz + L.start.z, rotta: L.start.rotta };
}

// lo stato della scuola dentro la partita (s.scuola)
export function creaScuola(L) {
  return { lez: L, id: L.id, p: -1, da: 0, a: 0, b: 0, r: 0, dr: 0, lancio: 0, gregari: L.gregari | 0 };
}

// i bersagli e gli amici della lezione, a partita creata (nuovaPartita)
export function preparaScuola(s) {
  s.scuola.lez.prepara?.(s);
  s.scuola.r = rotta(s);
  if (s.nGregari) s.ordine = 2;   // i gregari partono in formazione stretta, senza sparare: attaccano solo quando glielo si ordina
}

function entra(s, S, p) {
  S.p = p; S.da = s.passo; S.a = 0; S.b = 0;
  S.lez.passi[p].entra?.(s, S);
  s.eventi.push('scuolaPasso');
}

// un passo della scuola (da controllaFine, volo.js): passa al passo dopo quando la condizione è vera
export function passoScuola(s) {
  const S = s.scuola, L = S.lez;
  if (s.finitoAl >= 0 || s.passo < AVVIO) return;
  // di quanto è girato il muso in questo passo (positivo = a sinistra): per le virate dei primi passi e i loro segni
  const r = rotta(s); S.dr = avvolgi(r - S.r); S.r = r;
  if (S.p < 0) { entra(s, S, 0); return; }
  // il passo dei bombardieri: se sono tutti passati, ne arrivano altri (al massimo tre volte)
  if (L.rilancia && S.p === L.passoBombardieri && S.lancio < 3 && s.passo - S.da > 4 * HZ && !bombardieriInGioco(s) && s.giuBombardieri < 2 && s.passo % HZ === 0) { S.lancio++; L.rilancia(s); }
  if (!L.passi[S.p].fatto(s, S)) return;
  if (S.p + 1 < L.passi.length) entra(s, S, S.p + 1);
  else { s.finitoAl = s.passo; s.esito = 1; s.eventi.push('scuolaFatta'); }
}

// i segni da disegnare ora (scuola-segni.js): { titolo, n (il passo), di (quanti), prog (0..1), segni: [{ t, ok, ... }] }
export function segniScuola(s) {
  const S = s.scuola;
  if (!S || S.p < 0) return null;
  const P = S.lez.passi[S.p], p = P.prog ? P.prog(s, S) : 0;
  return { titolo: P.titolo, n: S.p + 1, di: S.lez.passi.length, prog: p < 0 ? 0 : p > 1 ? 1 : p, segni: P.segni(s, S) };
}

// per l'impronta: solo nelle partite della scuola
export function improntaScuola(s, v) {
  const S = s.scuola;
  v.push(S.id, S.p, S.da, S.a, S.b, S.lancio);
}
