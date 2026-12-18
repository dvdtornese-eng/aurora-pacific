// Aurora Squadron: Pacific 1942 — le armi d'attacco del giocatore: bombe, bombe a grappolo, razzi (16/12, fase D1, W7, regole 31).
//
// Tre armi in più, oltre alle mitragliatrici, per colpire le navi e ciò che sta a terra:
//   BOMBA     (tasto 1) una bomba che cade con la velocità dell'aereo e scoppia a terra, in mare o sullo scafo di una nave.
//   GRAPPOLO  (tasto 2) una bomba che si apre a `quotaApre` metri dal suolo in tante bombette: poco danno ciascuna, ma su
//                       una zona larga. Fa il suo meglio contro navi e mezzi.
//   RAZZI     (tasto 3) due razzi dalle ali, dritti davanti al muso (cadono appena); scoppiano al contatto con il suolo, con
//                       una nave, o vicino a un aereo nemico (gli Zero e i bombardieri si possono colpire anche con questi).
// Il carico è limitato (ARMI.carico) e si rifà con il riarmo su una pista nostra (evento `riarmato`, volo.js).
// Ci sono dove c'è qualcosa da colpire: nel volo libero, nelle missioni d'attacco e nel passo bombe della scuola; nel Dogfight
// e nelle altre missioni mai (regole 134, CARICHI qui sotto): `s.ord` resta nullo.
//
// Come il resto di sim/: niente three.js, niente Math.random né trigonometria di Math, tutto ciò che decide la partita entra
// nell'impronta, ma SOLO dopo il primo uso (`s.usoArmi`), così i voli che non le usano restano uguali al bit.
//
// I numeri sono di gioco e si regolano qui [DA VERIFICARE: taratura su telefono vero].

import { sen, cos } from './numeri.js';
import { quotaSuolo } from './mondo.js';
import { casuale, danneggia, affonda, feriscoZero } from './nemici.js';
import { feriscoStormo } from './battaglia.js';
import { TIPI_NAVE } from './navi.js';
import { amica, USA } from '../squadre.js';

const DT = 1 / 60;

export const ARMI = {
  carico: { bombe: 4, grappoli: 2, razzi: 8 },
  pausaBomba: 24,     // passi tra due sganci (0,4 s)
  pausaRazzi: 10,     // passi tra due salve
  // la bomba: danno pieno entro un terzo del raggio, poi cala fino a zero al bordo. Una nave colpita sullo scafo prende
  // sempre il danno pieno (un trasporto ne regge 1, un cacciatorpediniere 2, una portaerei 6: vedi TIPI_NAVE)
  bomba: { danno: 3200, raggio: 42 },
  grappolo: { quotaApre: 150, n: 10, spargi: 28, danno: 420, raggio: 14 },
  razzo: { vel: 380, vita: 140, caduta: 3.5, danno: 1100, raggio: 20, aria: 14, dannoAria: 300, lato: 2.6 },
  scafo: 0.11,        // metà larghezza di una nave, in frazioni della lunghezza (come per i colpi)
};
// (regole 135, dalla 100 del 16/12) il siluro Mk 13 del TBF Avenger: si lancia col tasto della bomba, ma solo basso e lento (sopra `quotaMax` metri dal mare
// o sopra `velMax` m/s si rompe all'ingresso in acqua e non corre). In acqua corre dritto a `vel` m/s per `vita` passi
// e, se entra nello scafo di una nave nemica, la colpisce sulla fiancata (danno pieno, sotto la linea di galleggiamento). [DA VERIFICARE]
ARMI.siluro = { quotaMax: 90, velMax: 85, vel: 24, vita: 60 * 75, danno: 6500 };
const TIPO = { BOMBA: 0, GRAPPOLO: 1, BOMBETTA: 2, RAZZO: 3, SILURO: 4 };
export { TIPO as TIPO_ORDIGNO };

// ---- (regole 35, 16/12) l'HANGAR: carico, nastro delle mitragliatrici e pilota, scelti prima del volo ----
// Davide: «nelle missioni libere tipo dogfight deve poter sparare missili [razzi d'epoca], nelle open battle posso mettere
// anche le bombe per le navi: un'area hangar dove in base alla missione scegli armamento, pilota, tipo di munizioni».
// (regole 134, 18/12, Davide: «nel dogfight non ci sono razzi, non ci sono bombe, non c'è niente. Razzi e bombe sono un'eccezionalità: solo in alcune
// partite della campagna dove è previsto») I carichi esistono in UNA sola famiglia, decisa dal tipo di volo (famigliaCarico):
//   attacco  il volo libero (OPEN BATTLE) e le missioni d'attacco (`attacco: true`): bombe, grappoli e razzi
// Il Dogfight e le missioni senza `attacco` volano PULITI, solo mitragliatrici: niente famiglia, niente carico, `s.ord` nullo.
// La scuola ha il suo carico fisso (quello di sempre). Il primo di ogni elenco è quello di prima (nessuna scelta = voli identici).
// vel: quanto il carico frena l'aereo rispetto al carico di partenza della sua famiglia (frazione della velocità; il carico
// pulito, «guns», è più leggero e va un filo più forte). [DA VERIFICARE: taratura su telefono vero]
export const CARICHI = {
  attacco: [
    { id: 'std', nome: 'STANDARD STRIKE', testo: '4 bombs, 2 cluster bombs, 8 rockets', b: 4, g: 2, r: 8, vel: 1 },
    { id: 'heavy', nome: 'HEAVY BOMBS', testo: '6 x 500 lb bombs and 4 rockets: for ships', b: 6, g: 0, r: 4, vel: 0.97 },
    { id: 'cluster', nome: 'CLUSTER RUN', testo: '2 bombs, 4 cluster bombs, 4 rockets: for airfields', b: 2, g: 4, r: 4, vel: 0.99 },
    { id: 'mk13', nome: 'MK 13 TORPEDO', testo: 'TBF Avenger only: 1 torpedo and 4 rockets. Drop it low and slow or it breaks', b: 1, g: 0, r: 4, vel: 0.95, siluro: 1, aereo: 'tbf' },
    { id: 'rockets', nome: 'ROCKET ATTACK', testo: '16 rockets, no bombs', b: 0, g: 0, r: 16, vel: 0.98 },
    { id: 'bombs', nome: 'BOMBS ONLY', testo: '4 bombs and 2 cluster bombs, no rockets', b: 4, g: 2, r: 0, vel: 0.99 },   // (18/12, Davide: «solo razzi, solo bombe o tutte e due»)
    { id: 'guns', nome: 'CLEAN', testo: 'Guns only. Lightest and fastest', b: 0, g: 0, r: 0, vel: 1.03 },
  ],
};
// (18/12, Davide: «gli aerei giocano sempre senza equipaggiamento») il VOLO LIBERO (OPEN BATTLE) ha le stesse voci dell'attacco ma la sua scelta
// nell'hangar (hangar.js, chiave `libero`), che parte da CLEAN; le missioni d'attacco restano sulla chiave `attacco` (partenza STANDARD STRIKE).
// Per la simulazione la famiglia è sempre `attacco`: questa chiave serve solo all'hangar e al menu.
CARICHI.libero = CARICHI.attacco;
// il nastro delle mitragliatrici: danno dei colpi contro gli aerei (aria) e contro navi, mezzi e cannoni (terra), e come si
// vedono (traccia: 1 come sempre, 2 tutti traccianti più vivi, 0 nessuna scia; colore per l'incendiario)
export const NASTRI = [
  { id: 'std', nome: 'STANDARD BELT', testo: 'Ball, armour-piercing and 1 tracer in 5', aria: 1, terra: 1, traccia: 1 },
  { id: 'tracer', nome: 'ALL TRACERS', testo: 'Every round glows: easy to see where they go, a bit less damage', aria: 0.9, terra: 0.9, traccia: 2 },
  { id: 'stealth', nome: 'NO TRACERS', testo: 'Nothing gives you away: more damage, but you aim blind', aria: 1.12, terra: 1.05, traccia: 0 },
  { id: 'api', nome: 'API INCENDIARY', testo: 'Armour-piercing incendiary: wrecks ships and ground targets', aria: 0.95, terra: 1.5, traccia: 3 },
];
// il pilota: ognuno ha un punto forte (nomi inventati)
export const PILOTI = [
  { id: 'tu', nome: 'YOUR PILOT', testo: 'Balanced: no strong point, no weak point', colpi: 1, corazza: 1, raggio: 1, riarmo: 1 },
  { id: 'hale', nome: 'LT. JACK HALE', testo: 'The marksman: +10% gun damage', colpi: 1.1, corazza: 1, raggio: 1, riarmo: 1 },
  { id: 'moreno', nome: 'LT. RAY MORENO', testo: 'The dive bomber: bombs and rockets hit 20% wider', colpi: 1, corazza: 1, raggio: 1.2, riarmo: 1 },
  { id: 'novak', nome: 'CAPT. BEN NOVAK', testo: 'The iron man: takes 20% less damage, rearms in 3 s', colpi: 1, corazza: 0.8, raggio: 1, riarmo: 0.6 },
];
export const trova = (elenco, id) => elenco.find(x => x.id === id) || elenco[0];
// la famiglia del carico per un volo: 'attacco' solo nel volo libero e nelle missioni d'attacco; null dove non c'è nessun carico
// (il Dogfight, le missioni senza `attacco`, la scuola: lì si vola solo con le mitragliatrici)
export function famigliaCarico(def, lezione, arena) {
  if (lezione) return null;
  return (def ? def.attacco : !arena) ? 'attacco' : null;
}

// chi ha le armi d'attacco: il volo libero e le missioni con `attacco` (col carico scelto, di partenza 4/2/8), le lezioni con
// `attacco` (sempre 4/2/8); il Dogfight e le altre missioni mai (regole 134)
// (regole 135) un carico che chiede un aereo (`aereo`) vale solo per lui: per gli altri torna il carico di partenza della famiglia
export function caricoPer(fam, id, aereo) {
  const c = trova(CARICHI[fam], id);
  return c.aereo && c.aereo !== aereo ? CARICHI[fam][0] : c;
}
// i carichi che si possono scegliere con quell'aereo (la lista dell'hangar: il Mk 13 solo per il TBF)
export const caricoDisponibile = (c, aereo) => !c.aereo || c.aereo === aereo;
export function creaArmi(s, def, lezione, scelta, aereo) {
  s.ord = null; s.ordPieno = null; s.ordigni = []; s.mk13 = []; s.usoArmi = 0; s.ordPronto = 0; s.ordTasto = 0; s.siluroCarico = 0;
  s.raggioArmi = 1;
  let pieno = null;
  if (lezione) { if (lezione.attacco) pieno = { b: ARMI.carico.bombe, g: ARMI.carico.grappoli, r: ARMI.carico.razzi }; }
  else {
    const fam = famigliaCarico(def, lezione, s.arena), c = fam ? caricoPer(fam, scelta, aereo) : null;
    if (c && (c.b || c.g || c.r)) pieno = { b: c.b, g: c.g, r: c.r };
    s.siluroCarico = c && c.siluro ? 1 : 0;
  }
  if (pieno) { s.ordPieno = pieno; s.ord = { ...pieno }; }
}
// il carico si rifà (riarmo sulla pista)
export function riarmaArmi(s) {
  if (s.ord) { s.ord.b = s.ordPieno.b; s.ord.g = s.ordPieno.g; s.ord.r = s.ordPieno.r; }
}

// i tre bit dei tasti (TASTO.BOMBA, GRAPPOLO, RAZZI in volo.js) arrivano qui; valgono sul fronte, come il carrello
export function sganciaArmi(s, cmd, bBomba, bGrappolo, bRazzi, T) {
  const premuti = (cmd.b & bBomba ? 1 : 0) | (cmd.b & bGrappolo ? 2 : 0) | (cmd.b & bRazzi ? 4 : 0);
  const nuovi = premuti & ~s.ordTasto;
  s.ordTasto = premuti;
  if (!s.ord || !nuovi || s.carrello || s.passo < s.fermoFino) return;
  const O = s.ord;
  if ((nuovi & 1) && O.b > 0 && s.passo >= s.ordPronto) { O.b--; lascia(s, s.siluroCarico ? TIPO.SILURO : TIPO.BOMBA, O.b); s.eventi.push('bomba'); }
  else if ((nuovi & 2) && O.g > 0 && s.passo >= s.ordPronto) { O.g--; lascia(s, TIPO.GRAPPOLO, O.g); s.eventi.push('bomba'); }
  else if ((nuovi & 4) && O.r >= 2 && s.passo >= s.ordPronto) {
    // due razzi, uno per ala, dritti dove punta il muso (T, già calcolato dal chiamante). Il lato: destra dell'aereo ≈ (−T.z, T.x) in piano
    O.r -= 2;
    const lf = Math.sqrt(T[0] * T[0] + T[2] * T[2]) || 1, rx = -T[2] / lf, rz = T[0] / lf, v = ARMI.razzo.vel + s.vel;
    for (const lato of [-1, 1]) {
      s.ordigni.push({ t: TIPO.RAZZO, pz: O.r + (lato > 0 ? 1 : 0), x: s.pos[0] + rx * ARMI.razzo.lato * lato + T[0] * 4, y: s.pos[1] - 0.6, z: s.pos[2] + rz * ARMI.razzo.lato * lato + T[2] * 4,
        vx: T[0] * v, vy: T[1] * v, vz: T[2] * v, fine: s.passo + ARMI.razzo.vita });
    }
    s.usoArmi += 2; s.ordPronto = s.passo + ARMI.pausaRazzi;
    s.eventi.push('razzi');
  }
}

// la bomba si stacca: ha la velocità vera dell'aereo (direzione di marcia, non del muso) e cade da lì
// pz: l'indice del pezzo appeso che se ne va (la grafica lo fa partire dal suo pilone: non entra nell'impronta, solo grafica)
function lascia(s, t, pz) {
  // il siluro: `rotto` se lo si lascia troppo in alto o troppo veloce (lo si vede solo all'ingresso in acqua)
  const mare = Math.max(quotaSuolo(s.terreno, s.pos[0], s.pos[2]), 0), rotto = t === TIPO.SILURO && (s.pos[1] - mare > ARMI.siluro.quotaMax || s.vel > ARMI.siluro.velMax) ? 1 : 0;
  s.ordigni.push({ t, rotto, pz, x: s.pos[0], y: s.pos[1] - 2.5, z: s.pos[2], vx: s.dir[0] * s.vel, vy: s.dir[1] * s.vel, vz: s.dir[2] * s.vel, fine: s.passo + 60 * 40 });
  s.usoArmi++; s.ordPronto = s.passo + ARMI.pausaBomba;
}

// un passo di tutti gli ordigni in volo
export function passoOrdigni(s) {
  if (s.mk13 && s.mk13.length) passoSiluri(s);
  const L = s.ordigni;
  if (!L.length) return;
  let k = 0;
  for (const o of L) {
    if (s.passo > o.fine) continue;
    const razzo = o.t === TIPO.RAZZO;
    o.vy -= (razzo ? ARMI.razzo.caduta : 9.8) * DT;
    o.x += o.vx * DT; o.y += o.vy * DT; o.z += o.vz * DT;
    const suolo = Math.max(quotaSuolo(s.terreno, o.x, o.z), 0);
    // il grappolo si apre sopra il bersaglio: da qui in poi sono tante bombette
    if (o.t === TIPO.GRAPPOLO && o.vy < 0 && o.y - suolo < ARMI.grappolo.quotaApre) { apriGrappolo(s, o, suolo); continue; }
    if (o.t === TIPO.SILURO && o.y <= suolo) { entraSiluro(s, o, suolo); continue; }
    if (o.y <= suolo) { o.y = suolo; scoppia(s, o); continue; }
    if (razzo && contattoAria(s, o)) continue;
    L[k++] = o;
  }
  // le bombette nate in questo passo sono in fondo alla lista e le si vede nello stesso giro
  L.length = k;
}

// il siluro tocca l'acqua: se è rotto (lanciato alto o veloce) o cade a terra si spegne con uno spruzzo, altrimenti corre
// dritto lungo la direzione orizzontale del lancio
function entraSiluro(s, o, suolo) {
  s.lampi.push({ tipo: 'bombaMare', x: o.x, y: 0, z: o.z, mare: 1 });
  if (o.rotto || suolo > 0.3) { s.eventi.push(o.rotto ? 'siluroRotto' : 'scoppio'); return; }
  const l = Math.sqrt(o.vx * o.vx + o.vz * o.vz) || 1;
  s.mk13.push({ x: o.x, z: o.z, vx: o.vx / l * ARMI.siluro.vel, vz: o.vz / l * ARMI.siluro.vel, fine: s.passo + ARMI.siluro.vita });
  s.eventi.push('siluroInAcqua');
}

// i siluri in acqua: avanzano, e uno che entra nello scafo di una nave nemica scoppia sulla fiancata
function passoSiluri(s) {
  const L = s.mk13; let k = 0;
  for (const q of L) {
    if (s.passo > q.fine) continue;
    q.x += q.vx * DT; q.z += q.vz * DT;
    if (quotaSuolo(s.terreno, q.x, q.z) > 0.3) { s.lampi.push({ tipo: 'bombaMare', x: q.x, y: 0, z: q.z, mare: 1 }); continue; }   // ha preso la spiaggia
    let colpita = false;
    for (const n of s.navi) {
      if (!n.vivo || amica(n.squadra)) continue;
      const Lg = TIPI_NAVE[n.tipo].lungo / 2, W = TIPI_NAVE[n.tipo].lungo * ARMI.scafo;
      const ox = q.x - n.x, oz = q.z - n.z, lungo = ox * n.fx + oz * n.fz, lato = ox * n.fz - oz * n.fx;
      if (Math.abs(lungo) > Lg || Math.abs(lato) > W) continue;
      n.danni += 3; danneggia(n, ARMI.siluro.danno);
      s.eventi.push('centro', 'scoppio'); s.usoArmi++;
      s.lampi.push({ tipo: 'bombaNave', x: q.x, y: 4, z: q.z });
      if (n.salute <= 0) affonda(s, n);
      colpita = true; break;
    }
    if (!colpita) L[k++] = q;
  }
  L.length = k;
}

// le bombette del grappolo: una nuvola intorno al punto d'apertura, ognuna con la sua deriva (caso con seme)
function apriGrappolo(s, o, suolo) {
  const G = ARMI.grappolo;
  s.eventi.push('grappoloAperto');
  s.lampi.push({ tipo: 'grappolo', x: o.x, y: o.y, z: o.z });
  const nuove = [];
  for (let i = 0; i < G.n; i++) {
    const a = casuale(s) * 6.283185307179586, r = Math.sqrt(casuale(s)) * G.spargi;
    nuove.push({ t: TIPO.BOMBETTA, x: o.x, y: o.y, z: o.z, vx: o.vx * 0.6 + sen(a) * r, vy: o.vy * 0.5, vz: o.vz * 0.6 + cos(a) * r, fine: s.passo + 60 * 20 });
  }
  s.ordigni.push(...nuove);
}

// un razzo vicino a un aereo nemico (Zero o aereo della battaglia) scoppia lì
function contattoAria(s, o) {
  const R = ARMI.razzo, r2 = R.aria * R.aria;
  for (const z of s.zeri) {
    if (!z.vivo) continue;
    const dx = z.x - o.x, dy = z.y - o.y, dz = z.z - o.z;
    if (dx * dx + dy * dy + dz * dz < r2) { feriscoZero(s, z, R.dannoAria, o.x, o.y, o.z); scoppiaInAria(s, o); return true; }
  }
  for (const a of s.stormo) {
    if (!a.vivo || a.squadra === USA) continue;
    const dx = a.x - o.x, dy = a.y - o.y, dz = a.z - o.z;
    if (dx * dx + dy * dy + dz * dz < r2) { feriscoStormo(s, a, R.dannoAria, o.x, o.y, o.z); scoppiaInAria(s, o); return true; }
  }
  return false;
}
function scoppiaInAria(s, o) {
  s.eventi.push('scoppio');
  s.lampi.push({ tipo: 'scintille', x: o.x, y: o.y, z: o.z });
  s.lampi.push({ tipo: 'flak', x: o.x, y: o.y, z: o.z });
}

// scoppio a terra o in mare: il raggio e il danno dipendono dall'ordigno
function scoppia(s, o) {
  const A = o.t === TIPO.BOMBA ? ARMI.bomba : o.t === TIPO.RAZZO ? ARMI.razzo : ARMI.grappolo;
  const r = esplodi(s, o.x, o.y, o.z, A.raggio * s.raggioArmi, A.danno);   // (35) il pilota bombardiere allarga il raggio
  s.eventi.push('scoppio');
  const mare = quotaSuolo(s.terreno, o.x, o.z) < 0.3;
  // la grafica: colpo su una nave o un bersaglio a terra = esplosione, altrimenti una colonna d'acqua o una nuvola di polvere
  if (r.nave) s.lampi.push({ tipo: 'bombaNave', x: o.x, y: 10, z: o.z });
  else if (r.terra) s.lampi.push({ tipo: 'esplosione', x: o.x, y: o.y + 1, z: o.z });
  else if (mare) s.lampi.push({ tipo: o.t === TIPO.BOMBETTA ? 'impatto' : 'bombaMare', x: o.x, y: 0, z: o.z, mare: 1 });
  else s.lampi.push({ tipo: 'impatto', x: o.x, y: o.y, z: o.z, mare: 0 });
}

// danno che cala con la distanza: pieno entro un terzo del raggio, zero al bordo
const cala = (d, R, danno) => (d >= R ? 0 : d < R / 3 ? danno : danno * (R - d) / (R - R / 3));

// lo scoppio: colpisce ciò che è nemico e sta nel raggio. Restituisce { nave, terra } (cosa è stato colpito, per la grafica)
function esplodi(s, x, y, z, R, danno) {
  const r = { nave: false, terra: false };
  for (const a of s.aTerra) {
    if (!a.vivo || amica(a.squadra)) continue;
    const dx = a.x - x, dy = a.y - y, dz = a.z - z, d = Math.sqrt(dx * dx + dy * dy + dz * dz), q = cala(d, R, danno);
    if (q <= 0) continue;
    danneggia(a, q); a.colpitoAl = s.passo; r.terra = true;
    if (a.salute <= 0) { a.vivo = 0; a.distruttoAl = s.passo; s.distruttiTerra++; s.distruttiAerei = (s.distruttiAerei | 0) + 1; s.eventi.push('distrutto'); s.lampi.push({ tipo: 'esplosione', x: a.x, y: a.y, z: a.z }); }
  }
  for (const m of s.mezzi) {
    if (!m.vivo || amica(m.squadra)) continue;
    const dx = m.x - x, dy = m.y - y, dz = m.z - z, d = Math.sqrt(dx * dx + dy * dy + dz * dz), q = cala(d, R, danno);
    if (q <= 0) continue;
    danneggia(m, q); m.colpitoAl = s.passo; r.terra = true;
    if (m.salute <= 0) { m.vivo = 0; m.distruttoAl = s.passo; s.distruttiTerra++; s.eventi.push('distrutto'); s.lampi.push({ tipo: 'esplosione', x: m.x, y: m.y, z: m.z }); }
  }
  for (const g of s.contraerea) {
    if (!g.vivo) continue;
    const dx = g.x - x, dy = g.y - y, dz = g.z - z, d = Math.sqrt(dx * dx + dy * dy + dz * dz), q = cala(d, R, danno);
    if (q <= 0) continue;
    danneggia(g, q); g.colpitoAl = s.passo; r.terra = true;
    if (g.salute <= 0) { g.vivo = 0; g.distruttoAl = s.passo; s.distruttaContraerea++; s.eventi.push('distrutto'); s.lampi.push({ tipo: 'esplosione', x: g.x, y: g.y, z: g.z }); }
  }
  // le navi: la distanza si conta dallo scafo (un rettangolo), non dal centro; sullo scafo il danno è pieno
  for (const n of s.navi) {
    if (!n.vivo || amica(n.squadra)) continue;
    const L = TIPI_NAVE[n.tipo].lungo / 2, W = TIPI_NAVE[n.tipo].lungo * ARMI.scafo;
    const ox = x - n.x, oz = z - n.z, lungo = ox * n.fx + oz * n.fz, lato = ox * n.fz - oz * n.fx;
    const dl = Math.max(Math.abs(lungo) - L, 0), dw = Math.max(Math.abs(lato) - W, 0), dy = Math.max(y - 12, 0);
    const d = Math.sqrt(dl * dl + dw * dw + dy * dy), q = dl === 0 && dw === 0 && y < 40 ? danno : cala(d, R, danno);   // sullo scafo: danno pieno
    if (q <= 0) continue;
    n.danni += 2; danneggia(n, q); r.nave = true;
    n.colpiPeso = (n.colpiPeso || 0) + q; n.colpiLungo = (n.colpiLungo || 0) + q * clampLungo(lungo / L);   // dove sono arrivati i colpi sullo scafo (-1 poppa … +1 prua): solo la grafica lo legge
    s.eventi.push('centro');
    if (n.salute <= 0) affonda(s, n);
  }
  return r;
}

const clampLungo = x => x < -1 ? -1 : x > 1 ? 1 : x;

// per l'impronta: solo dopo il primo uso
export function improntaArmi(s, v) {
  if (!s.usoArmi) return;
  v.push(s.usoArmi, s.ord.b, s.ord.g, s.ord.r, s.ordPronto, s.ordigni.length);
  for (const o of s.ordigni) v.push(o.t, o.x, o.y, o.z);
  if (s.mk13 && s.mk13.length) { v.push(s.mk13.length); for (const q of s.mk13) v.push(q.x, q.z); }
}
