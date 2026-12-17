// Aurora Squadron: Pacific 1942 — simulazione del volo, a passo fisso e deterministica (dal prototipo della Fase 1).
//
// Tutto ciò che decide la partita sta qui: posizione e assetto dell'aereo, velocità, urti col suolo, colpi; i nemici
// (Zero, contraerea, aerei a terra) stanno in nemici.js con le stesse regole.
// Non usa three.js, il tempo del browser né Math.random: dato lo stesso seme e la stessa sequenza di comandi, ogni
// dispositivo (e in futuro il server) arriva allo stesso stato, bit per bit. La grafica legge lo stato e basta.
//
// Un passo dura 1/60 s. Ogni passo riceve un "comando" già ridotto a numeri interi (vedi comandi.js):
//   sx, sy  da −100 a 100  (stick: destra/sinistra, su/giù; su = cabrata, già invertito se il giocatore lo vuole)
//   b       tasti a bit    (FUOCO, TURBO, FRENO) e opzioni (FACILE, AUTOFUOCO), così anche un cambio di opzione
//                          durante il volo resta nella registrazione.
//
// Assi: x a destra, y in alto, z verso chi guarda. L'aereo, senza rotazione, punta verso −z (come in three.js).

import { sen, cos, clamp, rng, impronta, GRADI } from './numeri.js';
import { creaMondo, semeTeatro, quotaSolida, quotaSuolo, AREA, ARENA, PORTAEREI, posaPortaerei, avanzaNave, naveIniziale, ventoDi, vestiPortaerei, celleTempesta, raffica } from './mondo.js';
import { giapponese } from '../lato.js';
import { PISTA, ASSETTO, ASSETTO_RISERVA, incidenza, lineaPista, valutaTocco, dentroZona, sullaPista, lungoPista, erroreLso } from './pista.js';
import { leggiOrdine } from './gregari.js';
import { creaNemici, passoNemici, colpoContro, inMira, improntaNemici, perdiAggancio, NEMICI } from './nemici.js';
import { RILIEVI } from './rilievi.js';
import { creaBattaglia, passoBattaglia, colpoStormo, improntaBattaglia } from './battaglia.js';
import { MISSIONE, MODIFICATORI, creaMissione, passoMissione, improntaMissione, arenaMissione } from './missioni.js';
import { AEREI } from './aerei-dati.js';
import { creaArmi, riarmaArmi, sganciaArmi, passoOrdigni, improntaArmi, CARICHI, NASTRI, PILOTI, trova, famigliaCarico, caricoPer } from './armi.js';
import { LEZIONE, partenzaScuola, creaScuola, preparaScuola, passoScuola, improntaScuola } from './scuola.js';

export const PASSO = 1 / 60;
export const HZ = 60;

// MANOVRA: il pulsante delle acrobazie (vale il fronte: conta solo il passo in cui si preme);
// DIFFICILE: nemici del livello difficile (vedi nemici.js)
import { SALTA as SALTA_BIT, passoEmergenza, passoSalto } from './emergenza.js';
export const TASTO = { FUOCO: 1, TURBO: 2, FRENO: 4, FACILE: 8, AUTOFUOCO: 16, MANOVRA: 32, DIFFICILE: 64, PUNTA: 128, CARRELLO: 1024, ORDINE: 2048, BOMBA: 4096, GRAPPOLO: 8192, RAZZI: 16384, SALTA: SALTA_BIT };
// BOMBA, GRAPPOLO, RAZZI: le armi d'attacco (armi.js, regole 31); valgono il fronte, come il carrello, e solo dove ci sono bersagli
// ORDINE: il pulsante degli ordini ai gregari (T); vale il fronte come il carrello (regole 28, vedi gregari.js)
// PUNTA: il comando viene da mouse o tastiera (resta nella registrazione; l'aiuto alla mira non c'è più per nessuno)
// CARRELLO: il tasto del carrello (G); vale il fronte, come MANOVRA: conta solo il passo in cui si preme (regole 27)

// ---- manovre evasive: partono SOLO dal pulsante (o doppio tocco), mai da sole ----
// Ogni pressione fa la manovra successiva del giro: tonneau, mezzo giro della morte con rovesciata (Immelmann),
// scarto laterale. Per la durata le velocità angolari sono quelle della manovra (niente inerzia: deve essere netta);
// per `invulnerabile` passi i colpi non fanno danno e i nemici perdono la mira; poi `ricarica` passi di attesa.
export const MANOVRE = {
  ricarica: 150,          // 2,5 s dall'inizio di una manovra alla successiva
  invulnerabile: 36,      // 0,6 s
  nomi: ['', 'BARREL ROLL', 'IMMELMANN', 'JINK'],
  durata: [0, 66, 140, 48],
};

// numeri del volo arcade (regolabili: sono la "sensazione" del prototipo)
export const REGOLE = {
  // un caccia imbarcato del 1942: più lento del prototipo (il Wildcat volava sui 500 km/h al massimo)
  velCrociera: 82, velTurbo: 128, velFreno: 52, velMin: 24, velMax: 160,  // m/s
  // energia: il motore tira verso la velocità voluta, la gravità rallenta un po' in salita e accelera in picchiata
  spinta: 0.25,
  // guida diretta per tutti (Davide, 22/11 e 24/11): l'aereo risponde subito, non stalla, resta libero.
  // 2/12 (Davide: «il movimento non è uniforme, non c'è una dinamica di volo»): stessa guida, ma con un po' di fisica vera.
  //   avvio, rilascio  quanto in fretta le velocità angolari raggiungono quelle chieste, in partenza e quando lo stick
  //                    torna al centro (1/s). Prima 20 per tutte: l'aereo partiva e si fermava in un cinquantesimo di
  //                    secondo, a scatti. Ora parte in circa 0,2 s e si ferma in 0,15 s (a stick pieno il muso scivola ancora di una decina di gradi: la mira resta facile)
  //   bancata          lo stesso per l'ala che si piega (solo da vedere): si piega un attimo PRIMA che il muso giri
  //   aderenza         quanto la traiettoria segue il muso (1/s); un filo più lenta, così nelle virate strette scivola un po'
  //   gravita          energia: in salita si perde velocità e in picchiata si guadagna (prima 0,35)
  //   attrito          resistenza indotta: virare e cabrare a fondo costa velocità (m/s² per ogni rad²/s²)
  //   agilita          ogni 100 m/s di velocità in meno la virata e la cabrata guadagnano questa frazione, e viceversa,
  //                    tra i limiti: col freno si gira più stretto, col turbo più largo
  diretto: { avvio: 6, rilascio: 6.5, bancata: 9, bancataRilascio: 6, aderenza: 14, gravita: 0.55, attrito: 2.2, agilita: 0.5, agileMin: 0.62, agileMax: 1.25 },
  rateBeccheggio: 1.3,      // rad/s a stick pieno (su/giù): un giro della morte in meno di 5 s
  virata: 1.2,              // rad/s a stick pieno (destra/sinistra): un giro completo in poco più di 5 s
  quotaSicura: 35,          // m sopra il suolo o il mare: sotto questa quota, scendendo, compare l'avviso PULL UP
  raggioArea: AREA.raggio,  // oltre questa distanza dal centro dell'area l'aereo viene girato indietro
  raggioMuro: AREA.muro,
  tetto: 2600,              // quota massima
  // (4/12 sera, Davide: «la partita di libero… fallo a 1000 metri, 1500 metri») dove si parte e si riparte in OPEN
  // BATTLE ('esplora'), sopra il mare o il suolo. Prima 280 m; il Dogfight ha la sua (ARENA.quota in mondo.js)
  quotaPartenza: 1200,
  // 27/11, Davide: colpi come un .50 Browning, 870 m/s, con la caduta vera (prima 1600 m/s e dritti). Vita di circa 2,7 s: ~2,3 km
  velColpo: 870, vitaColpo: 160,
  caduta: 9.8,              // m/s²: i colpi cadono, quindi la traiettoria è un arco e il tiro lontano va anticipato
};

// Gli aerei del giocatore: i loro fattori (velocità, virata, danno, corazza) stanno in sim/aerei-dati.js (12/12, W1),
// tutto il resto nella loro scheda in src/aerei/. Qui si riesportano per chi li leggeva da volo.js
export { AEREI };
// le regole di volo di un aereo: per il P-51D sono REGOLE stesse (così nulla cambia nei suoi conti)
export function regoleDi(aereo) {
  const f = AEREI[aereo];
  if (!f || aereo === 'p51') return REGOLE;
  return {
    ...REGOLE,
    velCrociera: REGOLE.velCrociera * f.vel, velTurbo: REGOLE.velTurbo * f.vel, velFreno: REGOLE.velFreno * f.vel, velMax: REGOLE.velMax * f.vel,
    rateBeccheggio: REGOLE.rateBeccheggio * f.beccheggio, virata: REGOLE.virata * f.virata,
  };
}

// I potenziamenti delle armi: si guadagnano col punteggio, cioè con gli aerei nemici abbattuti (gli Zero e quelli
// della battaglia). Valgono da subito per i colpi nuovi e durano fino alla fine del volo. Le soglie sono le stesse dei
// traccianti in scena.js (ARMI): più colpi e più forti si vedono anche.
//   da: abbattuti per averlo · danno: per colpo (uno Zero ha 110 di scudo e 170 di salute) · cadenza: passi tra un colpo e l'altro
export const POTENZIAMENTI = [
  // 26/11, Davide: «bastano due colpi e l'aereo è a terra». Prima 25 e 34: uno Zero (110 scudo + 170 salute) cadeva
  // con mezzo secondo di raffica. Ora ci vogliono circa due secondi e mezzo di colpi a segno, le navi 2,5 volte di più
  { da: 0, danno: 10, cadenza: 5 },    // 12 colpi al secondo, uno Zero cade con 28 colpi
  { da: 12, danno: 13, cadenza: 5 },   // colpi più pesanti: ne bastano 22
  { da: 24, danno: 13, cadenza: 4 },   // e più fitti: 15 al secondo
];
export function livelloArmi(s) {
  const n = s.abbattuti + s.abbattutiBattaglia;
  let l = 0;
  for (let i = 1; i < POTENZIAMENTI.length; i++) if (n >= POTENZIAMENTI[i].da) l = i;
  return l;
}

// ---- quaternioni minimi (w, x, y, z) ----
// ruota il vettore v (array di 3) con il quaternione q, scrive in out
function ruota(q, vx, vy, vz, out) {
  const w = q[0], x = q[1], y = q[2], z = q[3];
  const tx = 2 * (y * vz - z * vy), ty = 2 * (z * vx - x * vz), tz = 2 * (x * vy - y * vx);
  out[0] = vx + w * tx + (y * tz - z * ty);
  out[1] = vy + w * ty + (z * tx - x * tz);
  out[2] = vz + w * tz + (x * ty - y * tx);
  return out;
}
function normalizza(q) {
  const l = Math.sqrt(q[0] * q[0] + q[1] * q[1] + q[2] * q[2] + q[3] * q[3]);
  q[0] /= l; q[1] /= l; q[2] /= l; q[3] /= l;
}
// aggiunge una rotazione con velocità angolare (wx, wy, wz) in assi del MONDO per un tempo dt (primo ordine + normalizzazione)
function giraMondo(q, wx, wy, wz, dt) {
  const h = dt / 2, w = q[0], x = q[1], y = q[2], z = q[3];
  q[0] = w + h * (-wx * x - wy * y - wz * z);
  q[1] = x + h * (wx * w + wy * z - wz * y);
  q[2] = y + h * (wy * w + wz * x - wx * z);
  q[3] = z + h * (wz * w + wx * y - wy * x);
  normalizza(q);
}

// quaternione di una sola rotazione attorno all'asse y (rotta)
function qRotta(ang) { return [cos(ang / 2), 0, sen(ang / 2), 0]; }

// punto di partenza (e di ripartenza dopo un abbattimento): sul mare tra Midway e la base nemica, a 3,5 km da lei
// (appena fuori dalla portata della contraerea pesante), col muso verso di lei. Dipende dallo scenario: terreno.partenza
// (vedi mondo.js).

// Le modalità (2/12, Davide): 'esplora' è il volo libero di sempre (tutta l'area, base nemica, flotte, battaglia
// intorno a Midway, bombardieri); 'dogfight' è il duello nell'ARENA sopra la laguna (vedi mondo.js): pochi Zero alla
// volta, niente bombardieri, niente contraerea, niente bersagli a terra. Sul telefono c'è solo il dogfight (main.js).
export const MODALITA = ['dogfight', 'esplora'];

// dove si parte nell'arena: sul bordo, col muso verso il centro. Il punto sul bordo viene dal seme (otto posti), così
// ogni scenario parte da una parte diversa ma lo stesso seme parte sempre dallo stesso punto. A è l'arena: quella del
// Dogfight o quella della missione (missioni.js, arenaMissione: stesse misure, centro nella zona della missione)
function partenzaArena(seme, A) {
  const b = (((seme | 0) * 3) % 8) * 0.7853981633974483;   // 0, 45°, 90°… (rotta: 0 = verso −z)
  // la rotta b porta il muso verso (−sen b, −cos b): partendo da centro + (sen b, cos b)·r si guarda il centro
  return { x: A.cx + sen(b) * A.raggio * 0.75, z: A.cz + cos(b) * A.raggio * 0.75, rotta: b };
}

// ---- creazione della partita ----
// opzioni.missione: l'id di una missione della campagna (missioni.js): si vola nell'arena della sua zona con i nemici e
// gli obiettivi della missione. opzioni.aereo: l'aereo del giocatore (AEREI), di solito 'p51'
export function nuovaPartita(seme = 1, modalita = 'esplora', opzioni = {}) {
  const def = opzioni.missione ? MISSIONE[opzioni.missione] : null;
  // (regole 31) una missione d'attacco si vola in un posto preciso (la base o la flotta di uno scenario): lo scenario lo decide lei
  if (def && def.scenario) seme = semeTeatro(def.scenario, def.teatro | 0);   // (16/12) `teatro` 0 Midway, 1 giungla vulcanica, 2 atollo di corallo
  vestiPortaerei(giapponese(opzioni.aereo));   // (regole 52) il ponte della base amica: americano o giapponese, secondo l'aereo
  const terreno = creaMondo(seme);
  // (C, regole 29) una lezione della scuola di volo: sempre nell'arena della laguna, con la sua partenza (scuola.js)
  const lezione = !def && opzioni.scuola ? LEZIONE[opzioni.scuola] || null : null;
  // (6/12 pom.) ogni missione ha la sua zona del mondo; il Dogfight resta sopra la laguna
  const arena = def ? arenaMissione(def) : modalita === 'dogfight' || lezione ? ARENA : null;
  const partenza = lezione ? partenzaScuola(lezione) : arena ? partenzaArena(seme, arena) : terreno.partenza;
  const aereo = AEREI[opzioni.aereo] ? opzioni.aereo : 'p51', P = regoleDi(aereo);
  const s = {
    seme, terreno, modalita: arena ? 'dogfight' : 'esplora', arena, partenza, rientro: 0,
    aereo, P, forza: AEREI[aereo].danno, corazza: AEREI[aereo].corazza,
    flakDanno: def && def.attacco && (def.operazione >= 3 || def.sopravvivenza) ? 1 : 0,   // (D4, regole 31) contraerea che fa danno: missioni d'attacco dall'operazione 3
    mis: def ? creaMissione(def) : null, esito: 0,   // la missione (missioni.js); esito 1 riuscita, −1 fallita
    scuola: lezione ? creaScuola(lezione) : null,    // (C, regole 29) la lezione della scuola di volo (scuola.js)
    caso: (seme ^ 0x5bd1e995) >>> 0,   // stato del generatore casuale dei nemici (vedi nemici.js)
    passo: 0,
    pos: [partenza.x, 0, partenza.z],   // volo libero: sul mare, già verso la base nemica; dogfight: sul bordo dell'arena
    q: qRotta(partenza.rotta),
    vel: P.velCrociera,
    // stato utile alla grafica e all'interfaccia (deterministico anch'esso)
    bancata: 0,                  // seno dell'inclinazione laterale, −1..1 (positivo = ala destra giù)
    suolo: 0,                    // quota del suolo sotto l'aereo
    avvisoConfine: 0, avvisoSuolo: 0,
    schianti: 0, fermoFino: -1,  // dopo uno schianto l'aereo ricompare dopo un attimo
    colpi: [], prossimoColpo: 0, spari: 0,
    centrati: 0, finitoAl: -1,
    armi: 0,                     // potenziamento delle armi raggiunto (vedi POTENZIAMENTI)
    eventi: [],                  // per suoni e vibrazione: la grafica li consuma, non entrano nell'impronta
    mira: [0, 0, 0], miraD: 0,   // il punto (con l'anticipo) del bersaglio nel mirino, 0 = niente
    // inerzia del volo: velocità angolari attuali (rollio, beccheggio, rotta), direzione in cui si muove davvero
    // l'aereo (resta un po' indietro rispetto al muso), stallo, e per quanti passi lo stick laterale è tenuto a fondo
    wR: 0, wP: 0, wY: 0, dir: [0, 0, -1], stallo: 0, tieni: 0,
    // mezzo tonneau automatico da capovolto (−1 o +1 = verso scelto, 0 = fermo): vedi passo()
    rolAuto: 0,
    // manovra in corso (0 = nessuna, 1 tonneau, 2 Immelmann, 3 scarto), da quale passo, verso (±1), la prossima
    // del giro, da quando se ne può fare un'altra, e il tasto al passo prima (per riconoscere la pressione)
    difficile: def ? def.livello : 0,   // livello dei nemici (dal bit DIFFICILE del comando o dalla missione, vedi nemici.js)
    manovra: 0, manovraDa: 0, manovraLato: 1, manovraProssima: 1, manovraPronta: 0, manovraTasto: 0, manovre: 0,
    // (B1, regole 27) il carrello e la pista: carrello 1 = giù (la grafica lo legge); carrelloMan 1 = l'ha scelto il giocatore
    // col tasto, e fino a che non si allontana in quota non decide l'automatico; rulla 1 = ruote a terra su una pista (pistaTerra
    // è quale); riarmo conta i passi da fermi su una pista nostra; atterraggi, atterraggiDuri e atterraggiNemici sono i conti
    carrello: 0, carrelloMan: 0, carrelloTasto: 0, rulla: 0, pistaTerra: -1, riarmo: 0, atterraggi: 0, atterraggiDuri: 0, atterraggiNemici: 0,
    toccoPasso: 0, toccoDiscesa: 0,   // (28) l'ultimo tocco: il passo e la discesa in m/s (solo grafica)
    // (regole 32) a terra: hR quota sopra le ruote a riposo (negativa = gambe compresse, positiva = in aria in un rimbalzo o allo
    // stacco), vR la sua velocità, fiR l'assetto (rad di muso su: coda giù, coda su, ruotato); salita i passi della cabrata dolce
    // dopo lo stacco
    hR: 0, vR: 0, fiR: 0, salita: 0,
    // (regole 37) la portaerei: cavo = quale cavo d'arresto tiene l'aereo (0 nessuno), cavoFreno la sua frenata in m/s², cata 1 = la catapulta
    // lo sta lanciando; lso* i richiami del segnalatore (solo radio: non contano per l'impronta)
    cavo: 0, cavoFreno: 0, cata: 0, cataConto: 0, bolter: 0, lsoPasso: -1e9, lsoTipo: '',
    // (regole 56) il vento della partita (dove soffia, m/s) e la rotta della portaerei (si mette controvento quando serve)
    vento: lezione ? { vx: 0, vz: 0, forza: 0 } : ventoDi(seme), rotta: naveIniziale(),
    // (regole 62) le celle di temporale delle missioni col cielo da tempesta, e quanto si è dentro una cella (turb 0..1, solo grafica)
    tempesta: def && def.cielo && def.cielo.livello >= 3 && arena ? celleTempesta(seme, arena) : null, turb: 0,   // la scuola di volo è senza vento
  };
  s.pos[1] = lezione ? lezione.quota : arena ? arena.quota : REGOLE.quotaPartenza;
  s.qv = s.q.slice(); s.rol = 0;
  ruota(s.q, 0, 0, -1, s.dir);
  creaNemici(s);
  creaBattaglia(s);
  creaArmi(s, def, lezione, opzioni.carico, opzioni.aereo);
  allestisci(s, def, lezione, opzioni);
  // (regole 107) il modificatore della sopravvivenza: notte (niente sole), tempesta (celle di temporale), cannoni (solo mitragliatrici)
  if (def && def.sopravvivenza && MODIFICATORI[opzioni.modificatore]) {
    const m = s.mis.mod = opzioni.modificatore;
    if (m === 'tempesta' && arena) s.tempesta = celleTempesta(seme, arena);
    if (m === 'cannoni') { s.ord = { b: 0, g: 0, r: 0 }; s.ordPieno = { b: 0, g: 0, r: 0 }; }
  }
  // (regole 34, ritarate nelle 41) nelle missioni «affonda la portaerei» le portaerei nemiche reggono 3 bombe, o 2 bombe e un razzo ben piazzati (7000 in tutto), non di più
  if (def && def.obiettivi && def.obiettivi.some(o => o.tipo === 'portaerei')) for (const n of s.navi) if (n.squadra === 0 && n.tipo === 0) { n.salute = n.saluteMax = 5200; n.scudo = n.scudoMax = 1800; }
  if (lezione) preparaScuola(s);
  return s;
}

// (regole 35) l'hangar: il peso del carico (velocità), il nastro delle mitragliatrici, il pilota e il carburante.
// Con le scelte di partenza (nessuna opzione) ogni numero resta quello di prima, moltiplicato per 1: voli identici al bit.
// Il CARBURANTE c'è nel volo libero e nel Dogfight (dove si arriva alle piste nostre di Midway, vedi pistaInArena): il serbatoio pieno dura
// CARBURANTE.minuti di crociera, il turbo consuma di più; a secco il motore perde colpi e si vola piano (si plana fino a una
// pista). Fermi su una pista nostra il riarmo rifà anche il pieno. Nelle arene (Dogfight, missioni, scuola) non serve.
export const CARBURANTE = { minuti: 10, turbo: 1.8, freno: 0.7, riserva: 0.25, seccoVel: 0.62 };
// (regole 39) le MUNIZIONI delle mitragliatrici: contate solo dove c'è il carburante (si torna a una pista a rifarle). 480 colpi
// sono 40 s di grilletto a 12 colpi al secondo (un Wildcat vero ne aveva una ventina: qui si sta larghi) [DA VERIFICARE]: sotto
// `poche` la radio avvisa, a zero si torna a terra; il riarmo e il ritorno in volo le rifanno.
export const MUNIZIONI = { colpi: 480, poche: 0.2 };
function allestisci(s, def, lezione, o) {
  const fam = famigliaCarico(def, lezione, s.arena);
  s.carico = fam ? caricoPer(fam, o.carico, o.aereo).id : '';
  const peso = fam ? caricoPer(fam, o.carico, o.aereo).vel : 1;
  if (peso !== 1) {
    const P = s.P = { ...s.P };
    P.velCrociera *= peso; P.velTurbo *= peso; P.velFreno *= peso; P.velMax *= peso;
    s.vel = P.velCrociera;
  }
  const n = lezione ? NASTRI[0] : trova(NASTRI, o.nastro), pl = lezione ? PILOTI[0] : trova(PILOTI, o.pilota);
  s.nastro = n.id; s.pilota = pl.id;
  s.forza *= n.aria * pl.colpi;
  s.dannoTerra = n.terra / n.aria;   // i colpi contro navi, mezzi e cannoni (nemici.js): 1 con il nastro normale
  s.corazza *= pl.corazza;
  s.raggioArmi = pl.raggio;
  s.riarmoPassi = Math.round(PISTA.riarmoPassi * pl.riarmo);
  // il carburante: 1 = pieno; −1 = non c'è (arene). carbUsato diventa 1 alla prima riserva (da lì entra nell'impronta: prima non ha cambiato niente)
  // (regole 37) anche nelle arene dove si arriva a una pista nostra: il Dogfight sopra la laguna ha dentro la pista 0 di Eastern
  // Island (così il giro «riserva, atterra, pieno, riparti» c'è anche sul telefono, dove si vola solo il Dogfight).
  // (regole 39) conta anche il ponte della portaerei: le missioni con la portaerei dentro l'arena hanno il carburante;
  // le altre stanno lontane da ogni pista nostra e restano senza
  // (regole 109, 17/12, Davide: «il rifornimento deve cambiare a seconda delle difficoltà») il livello d'aiuto: FACILE niente carburante
  // né munizioni da contare; MEDIO come prima; DIFFICILE il serbatoio dura 7 minuti invece di 10 (s.minutiCarb)
  s.aiuto = o && (o.aiuto === 'facile' || o.aiuto === 'difficile') ? o.aiuto : 'medio';
  s.minutiCarb = s.aiuto === 'difficile' ? 7 : CARBURANTE.minuti;
  s.carb = !lezione && s.aiuto !== 'facile' && (!s.arena || pistaInArena(s.terreno.piste, s.arena)) ? 1 : -1; s.carbUsato = 0; s.secco = 0;
  // (39) le munizioni dove c'è il carburante; −1 = senza conto. cartUsate diventa 1 quando sono poche (da lì nell'impronta)
  s.cartucce = s.carb >= 0 ? MUNIZIONI.colpi : -1; s.cartUsate = 0;
}
// una pista nostra (Midway o il ponte della portaerei) con il centro dentro l'arena
const pistaInArena = (piste, A) => piste.some(p => { if (!p.amica) return false; const x = (p.ax + p.bx) / 2 - A.cx, z = (p.az + p.bz) / 2 - A.cz; return x * x + z * z < A.raggio * A.raggio; });
// (solo per la grafica e l'HUD) serve tornare a una pista nostra: carburante in riserva o carico tutto sganciato
export function serveBase(s) {
  const O = s.ord;
  return s.carb >= 0 && (s.carb <= CARBURANTE.riserva || s.cartucce === 0 || !!(s.ordPieno && O && O.b <= 0 && O.g <= 0 && O.r <= 0));
}
// il centro della pista nostra più vicina a (x, z), con la sua quota (il ponte della portaerei sta a 24 m) e la distanza
export function baseVicina(s, x, z) {
  const b = { x: 0, y: 0, z: 0, d: Infinity };
  for (const q of s.terreno.piste) {
    if (!q.amica) continue;
    const cx = (q.ax + q.bx) / 2, cz = (q.az + q.bz) / 2, d = Math.sqrt((cx - x) * (cx - x) + (cz - z) * (cz - z));
    if (d < b.d) { b.x = cx; b.z = cz; b.y = q.quota || 0; b.d = d; }
  }
  return b;
}
// il riarmo completo: salute, ali, carico, pieno di carburante e mitragliatrici cariche (pista nostra, sopravvivenza)
function riarmoCompleto(s) {
  s.guasto = 0; s.guastoDeciso = 0; s.barricata = 0;
  s.salute = NEMICI.saluteGiocatore; s.ala[0] = s.ala[1] = 0; s.motore = 0; riarmaArmi(s);
  if (s.carb >= 0) { s.carb = 1; s.secco = 0; }
  if (s.cartucce >= 0) s.cartucce = MUNIZIONI.colpi;   // (39) e le mitragliatrici
}
// un passo di consumo (solo dove c'è il carburante): ritorna la velocità voluta, ridotta se si è a secco
function consuma(s, cmd, voluta) {
  if (s.carb < 0) return voluta;
  if (s.carb > 0 && !(s.rulla && s.vel < 1)) {
    const k = (cmd.b & TASTO.TURBO) ? CARBURANTE.turbo : (cmd.b & TASTO.FRENO) ? CARBURANTE.freno : 1;
    const prima = s.carb;
    s.carb = Math.max(0, s.carb - k / ((s.minutiCarb || CARBURANTE.minuti) * 60 * HZ));
    if (prima > CARBURANTE.riserva && s.carb <= CARBURANTE.riserva) { s.carbUsato = 1; s.eventi.push('riserva'); }
    if (s.carb === 0) { s.carbUsato = 1; s.secco = 1; s.eventi.push('secco'); }
  }
  return s.secco ? Math.min(voluta, s.P.velCrociera * CARBURANTE.seccoVel) : voluta;
}

const _F = [0, 0, 0], _U = [0, 0, 0], _R = [0, 0, 0], _T = [0, 0, 0], _A = [0, 0, 0];

// assi dell'aereo nel mondo: avanti, sopra, destra
export function assi(s, F = _F, U = _U, R = _R) {
  ruota(s.q, 0, 0, -1, F); ruota(s.q, 0, 1, 0, U); ruota(s.q, 1, 0, 0, R);
  return { F, U, R };
}
// assi del volo: come assi(), ma senza l'inclinazione grafica della virata (è quella che comandano gli stick)
export function assiVolo(s, F = _F, U = _U, R = _R) {
  const q = s.qv || s.q;
  ruota(q, 0, 0, -1, F); ruota(q, 0, 1, 0, U); ruota(q, 1, 0, 0, R);
  return { F, U, R };
}
// assetto da disegnare = assetto del volo + inclinazione in virata (rotazione attorno al muso: non cambia la direzione)
function componi(s) {
  const a = s.rol * 1.0, c = cos(a / 2), n = -sen(a / 2);   // asse locale (0, 0, −1)
  const v = s.qv, q = s.q;
  q[0] = v[0] * c - v[3] * n; q[1] = v[1] * c + v[2] * n; q[2] = v[2] * c - v[1] * n; q[3] = v[3] * c + v[0] * n;
  s.bancata = sen(a) + 0;
}

// (regole 38, 56) la portaerei naviga: a ogni passo avanza lungo la sua rotta (mondo.js, `avanzaNave`). Un aereo che rulla
// sul ponte (fermo, in corsa, sotto il cavo) si muove con la nave come un corpo solo: posizione e rotta girano con lei
// (regole 65) un aereo molto danneggiato (salute sotto 45) può tornare con un guasto: 1 il gancio non scende (niente cavi), 2 il carrello
// non scende (si atterra sul ventre, tocca() lo permette). Solo dove c'è una portaerei, mai nella scuola; si decide una volta sola
// per vita (il riarmo e la ricomparsa lo azzerano). In tutti e due i casi sul ponte si alza la barricata (passoCavi)
// (regole 65) per il volo il carrello conta come giù anche quando è bloccato su (guasto 2): si scende piano e con l'effetto suolo come sempre,
// solo che le gambe non si vedono e al tocco si va sul ventre
const giu = s => s.carrello || s.guasto === 2;
function guastoDaDanno(s) {
  if (s.guastoDeciso || s.scuola || s.salute >= 45 || s.salute <= 0 || !s.terreno.piste.some(p => p.ponte)) return;
  s.guastoDeciso = 1;
  const r = rng(((s.semeMeteo | 0) * 7919 + s.passo) | 0)();
  const g = r < 0.45 && !s.carrello ? 2 : r < 0.8 ? 1 : 0;
  if (g) { s.guasto = g; s.eventi.push('guasto' + g); }
}
function portaereiAvanti(s) {
  // (regole 62) il vento segue il cielo del volo: main.js mette s.semeMeteo dopo aver creato la partita (la scuola resta senza vento)
  if (s.semeMeteo !== undefined && s.ventoDi !== s.semeMeteo) { s.ventoDi = s.semeMeteo; if (!s.scuola) s.vento = ventoDi(s.semeMeteo); }
  posaPortaerei(s.rotta, s.terreno);                          // la posa di questa partita (altre partite possono aver mosso il globale)
  const prima = { x: PORTAEREI.x, z: PORTAEREI.z, psi: PORTAEREI.psi };
  // (regole 65) il cielo cattivo alza il mare anche senza vento forte: temporale 0,9, pioggia 0,5
  const lc = !s.scuola && s.cielo ? s.cielo.livello | 0 : 0;
  avanzaNave(s.rotta, s.vento, { x: s.pos[0], y: s.pos[1], z: s.pos[2] }, PASSO, lc >= 3 ? 0.9 : lc >= 2 ? 0.5 : 0, (x, z) => quotaSuolo(s.terreno, x, z) > 0.1);   // la costa (terra emersa; le secche non si possono contare, vedi prova-portaerei punto 10): la nave se ne tiene lontana (mondo.js)
  posaPortaerei(s.rotta, s.terreno);
  if (!s.rulla || !s.terreno.piste[s.pistaTerra].ponte) return;
  const dp = PORTAEREI.psi - prima.psi, c0 = cos(prima.psi), n0 = sen(prima.psi);
  const ex = s.pos[0] - prima.x, ez = s.pos[2] - prima.z;
  const X = ex * c0 - ez * n0, Z = ex * n0 + ez * c0;                  // nelle coordinate della nave di prima
  const c1 = cos(PORTAEREI.psi), n1 = sen(PORTAEREI.psi);
  s.pos[0] = PORTAEREI.x + X * c1 + Z * n1; s.pos[2] = PORTAEREI.z - X * n1 + Z * c1;
  const cd = cos(dp), nd = sen(dp), dx = s.dir[0], dz = s.dir[2];       // la rotta gira come la nave
  s.dir[0] = dx * cd + dz * nd; s.dir[2] = dz * cd - dx * nd;
}

// ---- un passo di simulazione ----
export function passo(s, cmd) {
  const P = s.P, dt = PASSO;
  s.passo++;
  portaereiAvanti(s);
  guastoDaDanno(s);
  s.tastiArmi = ((cmd.b & TASTO.BOMBA) ? 1 : 0) | ((cmd.b & TASTO.GRAPPOLO) ? 2 : 0) | ((cmd.b & TASTO.RAZZI) ? 4 : 0);   // (SURVIVAL) la scelta del potenziamento
  leggiOrdine(s, cmd.b & TASTO.ORDINE);   // (B2) cambia l'ordine ai gregari, se ce ne sono
  // le missioni del capitolo III sono sempre al livello difficile
  s.difficile = (cmd.b & TASTO.DIFFICILE) || (s.mis && s.mis.livello) ? 1 : 0;
  if (s.passo <= s.fermoFino) {           // dopo lo schianto: fermo finché non ricompare (i nemici intanto volano)
    if (s.passo === s.fermoFino) ricompari(s);
    passoSalto(s);   // (16/12) il pilota che scende col paracadute
    ruota(s.q, 0, 0, -1, _T);
    s.miraD = 0;
    passoOrdigni(s);
    passoNemici(s, _T);
    passoBattaglia(s);
    controllaFine(s);
    return;
  }
  passoEmergenza(s, cmd);   // (16/12) fuoco al motore e lancio col paracadute
  if (s.salto) return;       // lanciato in questo passo: da qui in poi è «fermo»
  if (s.rulla) { passoRulla(s, cmd); return; }   // ruote a terra su una pista (B1): un'altra fisica, vedi sotto
  const D = P.diretto;   // (24/11, terzo giro) una sola guida per tutti i livelli: diretta, senza stallo né inerzia vera
  const sx = clamp(cmd.sx, -100, 100) / 100, sy = clamp(cmd.sy, -100, 100) / 100;
  // assi del VOLO (s.qv): senza l'inclinazione che si vede in virata, che è solo grafica (vedi sotto)
  const { F, U, R } = assiVolo(s);

  // inclinazione vera delle ali rispetto all'orizzonte (seno), misurata sull'ala destra
  const orizz = Math.sqrt(Math.max(0.0001, 1 - F[1] * F[1]));
  const b = clamp(-R[1] / orizz, -1, 1);

  // quota libera sotto e davanti (si guarda 1,5 s avanti): serve solo all'avviso PULL UP
  const suolo = quotaSolida(s.terreno, s.pos[0], s.pos[2]);
  const avanti = quotaSolida(s.terreno, s.pos[0] + F[0] * s.vel * 1.5, s.pos[2] + F[2] * s.vel * 1.5);
  s.suolo = suolo;
  const libero = s.pos[1] - Math.max(suolo, avanti);
  s.avvisoSuolo = libero < P.quotaSicura * 1.2 && F[1] < 0.2 ? 1 : 0;
  s.stallo = 0;   // lo stallo non c'è più (Davide, 22/11 e 24/11): l'aereo non cade mai da solo
  s.tieni = Math.abs(sx) > 0.9 ? s.tieni + 1 : 0;
  passoCarrello(s, cmd, F);
  passoLso(s);
  if (giu(s)) s.avvisoSuolo = 0;   // carrello giù: si sta atterrando o decollando, PULL UP non serve

  // ---- pulsante delle manovre: alla pressione, se è carico, parte la manovra successiva del giro ----
  const tasto = (cmd.b & TASTO.MANOVRA) ? 1 : 0;
  if (tasto && !s.manovraTasto && !s.manovra && s.passo >= s.manovraPronta) iniziaManovra(s, sx);
  s.manovraTasto = tasto;
  if (s.manovra && s.passo - s.manovraDa >= MANOVRE.durata[s.manovra]) { s.manovra = 0; s.wR = 0; }

  // ---- comandi DIRETTI (Davide, 24/11: «l'aereo si muove dove vuole l'utente, completamente libero») ----
  // Lo stick è una velocità di rotazione sugli assi dell'aereo, uguale su telefono, mouse, tastiera e gamepad:
  //   destra/sinistra = l'aereo gira attorno al proprio "sopra" finché lo stick resta piegato, senza limiti né fine;
  //   su/giù = il muso sale o scende attorno all'ala, senza limiti: tenendo tirato si fa il giro della morte completo.
  // Niente aiuto alla mira, niente aggancio ai nemici, niente muso riportato sull'orizzonte, niente virata che si spegne
  // in verticale, niente stallo, niente virata forzata al confine: con lo stick fermo la direzione non cambia mai.
  // agilità secondo la velocità (da 0,62 col turbo a 1,25 col freno; 1 in crociera): vedi REGOLE.diretto
  // (16/12) un'ala colpita: i comandi rispondono meno (fino a −22% con un'ala fuori uso)
  const dannoAla = s.ala[0] > s.ala[1] ? s.ala[0] : s.ala[1], sbilancio = s.ala[1] - s.ala[0];
  const agile = clamp(1 + D.agilita * (P.velCrociera - s.vel) / P.velCrociera, D.agileMin, D.agileMax) * (1 - 0.22 * dannoAla) * (1 - 0.2 * clamp((65 - s.salute) / 65, 0, 1));   // (16/12) e con la cellula malconcia (sotto il 65%) fino a −20%
  let beccheggio = sy * P.rateBeccheggio * agile;
  // (regole 32) con le ruote giù a pochi metri dalla pista la richiamata (flare) viene da sola se lo stick non tira già, e dopo lo
  // stacco la cabrata è dolce e limitata per qualche secondo: il decollo non va mai in verticale
  if (giu(s)) {
    const hr = s.pos[1] - suolo - quotaRuote(s);
    if (hr < PISTA.quotaFlare && Math.abs(sy) < 0.3 && pistaDiTerra(s, 150, 30) >= 0)
      beccheggio += clamp((-(PISTA.flare[0] + PISTA.flare[1] * Math.max(0, hr)) / s.vel - F[1]) * 3, 0, 0.5) * (1 - hr / PISTA.quotaFlare);
  }
  if (s.salita > 0) {
    s.salita--;
    const fr = 1 - s.salita / PISTA.salita, tetto = PISTA.salitaMuso[0] + (PISTA.salitaMuso[1] - PISTA.salitaMuso[0]) * fr;
    if (beccheggio > 0) beccheggio *= 0.3 + 0.7 * fr;
    if (F[1] > tetto) beccheggio = Math.min(beccheggio, -(F[1] - tetto) * 2.5);
  }
  // Dogfight: oltre il bordo dell'arena lo stick laterale passa piano piano al pilota automatico, che gira verso il
  // centro (vedi rientroArena). Nel volo libero sxV è lo stick e basta
  const sxV = s.arena ? rientroArena(s, sx, F, U) : sx;
  const rotta = -sxV * P.virata * agile;
  // L'unica correzione automatica tocca solo il rollio attorno al muso (quindi MAI la direzione): virando in salita le
  // ali si storcono un po', e a stick su/giù quasi fermo si rimettono dritte, così destra resta destra sullo schermo.
  // Non quasi in verticale: lì decide il giocatore. Da capovolto ci pensa il mezzo tonneau automatico qui sotto.
  // Capovolto con lo stick fermo (27/11, Davide: «non riesco più a uscire da testa in giù», il loop non basta): un mezzo
  // tonneau riporta le ali dritte e il muso resta dov'è, perché il rollio non cambia la direzione. Il verso è quello più
  // corto, scelto una volta sola dal segno di b (inclinazione, positiva = ala destra giù). U[1] va da −1 (capovolto) a +1.
  // Niente trigonometria in più: solo numeri che si ripetono uguali su ogni dispositivo.
  const fermo = Math.abs(sx) < 0.15 && Math.abs(sy) < 0.15;
  if (!s.rolAuto && fermo && !s.manovra && U[1] < -0.4) s.rolAuto = b > 0 ? -1 : 1;
  if (s.rolAuto && (!fermo || s.manovra || U[1] > 0.9)) s.rolAuto = 0;   // stick toccato, manovra o dritto: torna il controllo
  // Il livellamento delle ali (2/12): prima era un interruttore (con lo stick su/giù sotto 0,3, non capovolti e non in
  // verticale) e in volo si sentiva uno scatto di rollio ogni volta che si allentava la cabrata. Ora si spegne piano:
  // con lo stick su/giù fermo (sotto 0,2) è tutto, a 0,55 è zero; fuori dal capovolto da −0,2 a 0,1; verso la verticale
  // da 0,55 a 0,3 (orizz). Più dolce anche la forza: al massimo 1,5 rad/s invece di 2,5.
  let rollio = 0;
  if (s.rolAuto) rollio = s.rolAuto * Math.min(3, 1 + 1.5 * (1 - U[1]));
  else if (!s.manovra) {
    const cedevole = clamp((0.55 - Math.abs(sy)) / 0.35, 0, 1), alto = clamp((U[1] + 0.2) / 0.3, 0, 1), piano = clamp((orizz - 0.3) / 0.25, 0, 1);
    rollio = clamp(-b * 3, -1.5, 1.5) * cedevole * alto * piano;
    rollio += sbilancio * 0.8;   // l'ala danneggiata perde portanza: l'aereo si piega da quella parte (a ali piane resta un lieve sbandamento)
  }

  avvisiConfini(s, P);

  // il bersaglio nel mirino: serve al fuoco automatico e al mirino, NON muove più l'aereo
  const mDist = inMira(s, F, P.velColpo + s.vel, s.mira);
  s.miraD = mDist;
  const mirato = mDist > 0;

  // le velocità angolari vere inseguono quelle chieste: in partenza (avvio) o quando lo stick torna verso il centro
  // (rilascio, un po' più piano). Cambiare verso conta come partenza: l'aereo non si pianta a metà
  const segue = (att, voluta) => att + (voluta - att) * Math.min(1, ((voluta * att >= 0 && Math.abs(voluta) < Math.abs(att)) ? D.rilascio : D.avvio) * dt);
  s.wR = segue(s.wR, rollio);
  s.wP = segue(s.wP, beccheggio);
  s.wY = segue(s.wY, rotta);

  // manovra in corso: le velocità angolari sono quelle della manovra, subito (senza inerzia)
  if (s.manovra) passoManovra(s);

  // applica le rotazioni sugli assi dell'aereo: rollio attorno ad "avanti" (positivo = ala destra giù), beccheggio
  // attorno a "destra" (positivo = muso su), rotta attorno a "sopra" (positivo = verso sinistra)
  // Asse della rotta (26/11, Davide: «l'aereo ha ancora diversi difetti»). Prima girava sempre attorno al "sopra"
  // dell'aereo: virando mentre si tirava su il muso le ali si storcevano fino a mettersi in verticale (misurato: 90° di
  // rollio dopo 10 s di stick in diagonale) e l'orizzonte si piegava. Ora, a ali dritte o quasi, la rotta gira attorno
  // alla verticale del mondo: l'ala destra resta orizzontale e la salita in virata è una spirale pulita. Capovolti o
  // in verticale resta il "sopra" dell'aereo (lì la camera gira con lui e destra deve restare destra sullo schermo).
  // Il passaggio è graduale (U[1] da 0,25 a 0,75), così non ci sono scatti.
  const wv = s.manovra ? 0 : clamp((U[1] - 0.25) * 2, 0, 1);
  let ax0 = U[0] * (1 - wv), ay0 = U[1] * (1 - wv) + wv, az0 = U[2] * (1 - wv);
  const la = Math.sqrt(ax0 * ax0 + ay0 * ay0 + az0 * az0) || 1;
  ax0 /= la; ay0 /= la; az0 /= la;
  giraMondo(s.qv,
    F[0] * s.wR + R[0] * s.wP + ax0 * s.wY,
    F[1] * s.wR + R[1] * s.wP + ay0 * s.wY,
    F[2] * s.wR + R[2] * s.wP + az0 * s.wY, dt);
  // l'inclinazione in virata è solo da vedere: l'aereo si piega fino a 57° dal lato in cui gira, e torna dritto
  // (2/12) si piega un attimo prima che il muso giri (avvio più svelto della virata) e torna dritta con calma
  // (2/12) con il pilota automatico del dogfight l'aereo si piega dal lato in cui lo gira lui (sxV)
  s.rol += (sxV - s.rol) * Math.min(1, ((sxV * s.rol >= 0 && Math.abs(sxV) < Math.abs(s.rol)) ? D.bancataRilascio : D.bancata) * dt);
  componi(s);

  // velocità: turbo e freno; la gravità rallenta in salita e accelera in picchiata (energia)
  let voluta = ((cmd.b & TASTO.TURBO) || s.manovra === 2) ? P.velTurbo : (cmd.b & TASTO.FRENO) ? P.velFreno : P.velCrociera;
  // (regole 32) il carrello giù frena: l'avvicinamento si vola più piano (59 m/s col P-51D, 48 col freno)
  if (giu(s) && voluta < P.velTurbo) {
    voluta *= (cmd.b & TASTO.FRENO) ? PISTA.velCarrelloFreno : PISTA.velCarrello * P.velCrociera / voluta;
    // sopra la pista, a pochi metri, il gas è tolto: si arriva al tocco sui 50 m/s
    if (s.pos[1] - suolo - quotaRuote(s) < PISTA.quotaFlare && sullaPista(s.terreno.piste, s.pos[0], s.pos[2], 150, 30) >= 0) voluta = Math.min(voluta, P.velFreno * PISTA.velCarrelloFreno);
  }
  voluta = consuma(s, cmd, voluta);   // (35) a secco il motore non tira
  // (16/12) il motore guasto: glicole = scalda e tira fino al 30% in meno; olio = perde colpi (mezzo secondo a mezza potenza, sempre più spesso)
  if (s.motore && s.salute > 0) {
    const m = clamp((72 - s.salute) / 72, 0, 1);
    if (s.motore === 1) voluta *= 1 - 0.3 * m;
    else { const per = Math.round(480 - 330 * m); if (s.passo % per === 0) s.eventi.push('tosse'); if (s.passo % per < 36) voluta *= 0.5; }
  }
  ruota(s.q, 0, 0, -1, _T);
  // resistenza indotta: virare e cabrare forte costa velocità (non nelle manovre: sono scatti decisi dal pulsante)
  const sforzo = s.manovra ? 0 : s.wP * s.wP + s.wY * s.wY;
  s.vel += ((voluta - s.vel) * P.spinta - 9.8 * s.dir[1] * D.gravita - D.attrito * sforzo) * dt;
  s.vel = clamp(s.vel, P.velMin, P.velMax);
  // la traiettoria segue il muso con un filo di ritardo (un ventesimo di secondo)
  const ad = Math.min(1, D.aderenza * dt);
  s.dir[0] += (_T[0] - s.dir[0]) * ad; s.dir[1] += (_T[1] - s.dir[1]) * ad; s.dir[2] += (_T[2] - s.dir[2]) * ad;
  const ld = Math.sqrt(s.dir[0] * s.dir[0] + s.dir[1] * s.dir[1] + s.dir[2] * s.dir[2]) || 1;
  s.dir[0] /= ld; s.dir[1] /= ld; s.dir[2] /= ld;
  // (regole 32) l'effetto suolo: con le ruote giù sopra la pista (o 150 m prima) la discesa si ammorbidisce vicino a terra
  if (giu(s) && s.dir[1] < 0 && sy > -0.3) {   // spingendo il muso giù si scende come si vuole (e si può atterrare duro)
    const hr = s.pos[1] - suolo - quotaRuote(s);
    if (hr < PISTA.quotaFlare && pistaDiTerra(s, 150, 30) >= 0) {
      const max = (PISTA.discesaFlare[0] + PISTA.discesaFlare[1] * Math.max(0, hr)) / s.vel;
      if (-s.dir[1] > max) {
        const lo = Math.sqrt((1 - max * max) / (s.dir[0] * s.dir[0] + s.dir[2] * s.dir[2]));
        s.dir[0] *= lo; s.dir[2] *= lo; s.dir[1] = -max;
      }
    }
  }
  // (regole 32) e senza manetta, a pochi metri dalla pista, l'aereo lento non galleggia per sempre: si posa (almeno 0,4 m/s)
  if (giu(s) && !(cmd.b & TASTO.TURBO) && sy < 0.3 && s.dir[1] > -PISTA.posa / s.vel) {
    const hr = s.pos[1] - suolo - quotaRuote(s);
    if (hr < PISTA.quotaPosa && pistaDiTerra(s, 0, 0) >= 0) {
      const m = PISTA.posa / s.vel, lo = Math.sqrt((1 - m * m) / (s.dir[0] * s.dir[0] + s.dir[2] * s.dir[2]));
      s.dir[0] *= lo; s.dir[2] *= lo; s.dir[1] = -m;
    }
  }
  // (regole 56) l'aereo vola dentro l'aria, e l'aria si muove: il vento lo porta (deriva)
  s.pos[0] += (s.dir[0] * s.vel + s.vento.vx) * dt; s.pos[1] += s.dir[1] * s.vel * dt; s.pos[2] += (s.dir[2] * s.vel + s.vento.vz) * dt;

  // (regole 62) turbolenza: dentro e vicino a una cella di temporale l'aria sale e scende e spinge di lato
  if (s.tempesta) {
    const r = raffica(s.tempesta, s.pos[0], s.pos[2], s.passo);
    s.turb = r.k;
    if (r.k > 0) { s.pos[0] += r.vx * dt; s.pos[1] += r.vy * dt; s.pos[2] += r.vz * dt; }
  }

  limiti(s, P);

  spara(s, cmd, mirato, mDist);
  sganciaArmi(s, cmd, TASTO.BOMBA, TASTO.GRAPPOLO, TASTO.RAZZI, _T);
  muoviColpi(s);

  // urto col suolo o con l'acqua: con il carrello giù, su una pista, ben allineati e piano è un atterraggio (B1), il resto
  // è lo schianto di sempre
  const solido = quotaSolida(s.terreno, s.pos[0], s.pos[2]);
  if (s.pos[1] <= solido + (giu(s) ? quotaRuote(s) : PISTA.altRuote) && !tocca(s, b, solido)) { if (!ammaraggio(s, solido)) schianto(s); }
  passoOrdigni(s);
  passoNemici(s, _T);
  passoBattaglia(s);
  controllaFine(s);
}

// ---- pezzi del passo, usati sia in volo sia a terra ----

// confine: solo l'avviso; il muro più avanti ferma l'aereo senza girarlo (prima lo girava da solo e sembrava un blocco)
function avvisiConfini(s, P) {
  const ax = s.pos[0] - AREA.cx, az = s.pos[2] - AREA.cz;
  s.avvisoConfine = ax * ax + az * az > (P.raggioMuro - 400) * (P.raggioMuro - 400) ? 1 : 0;
  if (s.arena) {   // dogfight: l'avviso arriva 250 m prima del bordo dell'arena
    const A = s.arena, rx = s.pos[0] - A.cx, rz = s.pos[2] - A.cz;
    if (rx * rx + rz * rz > (A.raggio - 250) * (A.raggio - 250)) s.avvisoConfine = 1;
  }
  for (const r of RILIEVI) { const rx = s.pos[0] - r.x, rz = s.pos[2] - r.z; if (rx * rx + rz * rz < (r.vieto + 250) * (r.vieto + 250)) s.avvisoConfine = 1; }
}

// i muri: dell'area, delle isole di sfondo, dell'arena; e il tetto
function limiti(s, P) {
  // muro dell'area: non si esce mai
  const bx = s.pos[0] - AREA.cx, bz = s.pos[2] - AREA.cz;
  const d2 = Math.sqrt(bx * bx + bz * bz);
  if (d2 > P.raggioMuro) { s.pos[0] = AREA.cx + bx * P.raggioMuro / d2; s.pos[2] = AREA.cz + bz * P.raggioMuro / d2; }
  // le isole di sfondo (Aogashima e il vulcano): un muro invisibile tutto intorno, a ogni quota (vedi rilievi.js)
  for (const r of RILIEVI) {
    const rx = s.pos[0] - r.x, rz = s.pos[2] - r.z, dr = Math.sqrt(rx * rx + rz * rz);
    if (dr < r.vieto && dr > 1e-6) { s.pos[0] = r.x + rx * r.vieto / dr; s.pos[2] = r.z + rz * r.vieto / dr; }
  }
  // dogfight: il muro dell'arena, oltre la fascia del rientro (di solito non ci si arriva: il rientro gira prima)
  if (s.arena) {
    const A = s.arena, rx = s.pos[0] - A.cx, rz = s.pos[2] - A.cz, dr = Math.sqrt(rx * rx + rz * rz), m = A.raggio + A.muro;
    if (dr > m) { s.pos[0] = A.cx + rx * m / dr; s.pos[2] = A.cz + rz * m / dr; }
  }
  // tetto: come il muro, ferma la quota senza piegare il muso (nel dogfight più basso)
  const tetto = s.arena ? s.arena.tetto : P.tetto;
  if (s.pos[1] > tetto) s.pos[1] = tetto;
}

// fuoco: a mano, oppure da solo quando un bersaglio è nel mirino. _T è il muso (s.q) già calcolato dal chiamante
function spara(s, cmd, mirato, mDist) {
  const P = s.P;
  // il fuoco automatico non spara agli Zero quando sono calmi o gli girano attorno: attaccarli lo decide il giocatore
  const fuoco = (cmd.b & TASTO.FUOCO) || ((cmd.b & TASTO.AUTOFUOCO) && mirato && mDist < 650 && (!s.miraZero || s.fase === 0));
  // potenziamento salito (vedi POTENZIAMENTI): l'interfaccia lo annuncia
  const livello = livelloArmi(s);
  if (livello > s.armi) { s.armi = livello; s.eventi.push('armi'); }
  const arma = POTENZIAMENTI[s.armi];
  if (fuoco && s.passo >= s.prossimoColpo && s.cartucce !== 0) {
    s.prossimoColpo = s.passo + arma.cadenza;
    if (s.cartucce > 0) {   // (39) il conto dei colpi: avviso quando sono poche, «winchester» a zero
      s.cartucce--;
      if (s.cartucce === Math.round(MUNIZIONI.colpi * MUNIZIONI.poche)) { s.cartUsate = 1; s.eventi.push('munizioni'); }
      if (s.cartucce === 0) { s.cartUsate = 1; s.eventi.push('winchester'); }
    }
    const lato = (s.spari & 1) ? 1 : -1;               // a turno dall'ala destra e sinistra (le mitragliatrici del Wildcat sono nelle ali)
    const v = P.velColpo + s.vel;
    // l'ala di quello che si VEDE (con l'inclinazione in virata): prima i colpi partivano da due punti fuori dalle ali
    // quando l'aereo era piegato
    const Ra = ruota(s.q, 1, 0, 0, _A);
    s.colpi.push({
      x: s.pos[0] + Ra[0] * 2.6 * lato + _T[0] * 4, y: s.pos[1] + Ra[1] * 2.6 * lato + _T[1] * 4, z: s.pos[2] + Ra[2] * 2.6 * lato + _T[2] * 4,
      vx: _T[0] * v, vy: _T[1] * v, vz: _T[2] * v, fine: s.passo + P.vitaColpo, danno: arma.danno * s.forza,
    });
    s.spari++;
    s.eventi.push('sparo');
  }
}

// (16/12) l'ammaraggio di fortuna: con l'aereo malconcio (motore guasto, fuoco, secco o salute sotto 50), carrello su, sul mare,
// piano (scendendo meno di 9 gradi) e sotto la crociera, non è uno schianto: si posa sull'acqua e lo recuperano
function ammaraggio(s, solido) {
  if (solido > 0.5 || s.carrello || s.guasto === 2 || s.salute <= 0) return false;
  if (!(s.motore || s.fuoco || s.secco || s.salute < 50)) return false;
  if (s.dir[1] < -0.16 || s.vel > s.P.velCrociera) return false;
  s.fuoco = 0; s.ammaraggi = (s.ammaraggi || 0) + 1;
  s.fermoFino = s.passo + 240;
  s.eventi.push('ammaraggio');
  return true;
}

function schianto(s) {
  s.schianti++;
  s.fermoFino = s.passo + 90;
  s.eventi.push('schianto');
}

// quaternione di sola rotta da una direzione orizzontale (fx, fz) di lunghezza 1, scritto in q: stessa costruzione di
// ricompari(), senza trigonometria (cos a = −fz, sin a = −fx, e da lì il semiangolo)
function qDaDirezione(fx, fz, q) {
  const ca = -fz, sa = -fx;
  const ch = Math.sqrt(Math.max(0, (1 + ca) / 2));
  q[0] = ch; q[1] = 0; q[2] = ch > 1e-6 ? sa / (2 * ch) : 1; q[3] = 0;
  normalizza(q);
}

// ---- carrello, atterraggio, corsa a terra (B1, regole 27) ----
// Il carrello esce da solo quando si è sulla linea d'avvicinamento di una pista (a meno di 1,5 km dalla soglia, ben allineati),
// sotto i 150 m, lenti o col freno e senza salire; rientra da solo salendo oltre i 60 m, o allontanandosi dalla linea oltre i
// 150 m. Il tasto lo inverte e da quel momento comanda il giocatore (carrelloMan = il passo in cui l'ha premuto), finché
// non sono passati 10 s e si è lontani dalla linea oltre i 200 m. Non cambia il volo:
// solo la grafica lo legge (s.carrello), e il tocco con le ruote giù su una pista diventa un atterraggio.
const _E = [0, 0];
// (regole 37) la pista sotto l'aereo che aiuta l'atterraggio (richiamata, effetto suolo, posa): le piste di terra. Sul ponte della
// portaerei non c'è nessun aiuto: si tiene la linea di discesa fino al tocco, e la tiene il pilota
const pistaDiTerra = (s, testa, lato) => { const i = sullaPista(s.terreno.piste, s.pos[0], s.pos[2], testa, lato); return i >= 0 && !s.terreno.piste[i].ponte ? i : -1; };
// (regole 28) quanto stanno sotto l'origine le ruote di questo aereo (sim/aerei-dati.js): prima erano tutti 1,5 m e a terra l'aereo
// restava mezzo sotto la pista. Senza carrello vale ancora la soglia di sempre
const quotaRuote = s => (AEREI[s.aereo] && AEREI[s.aereo].ruote) || PISTA.altRuote;
function passoCarrello(s, cmd, F) {
  const tasto = (cmd.b & TASTO.CARRELLO) ? 1 : 0, premuto = tasto && !s.carrelloTasto;
  s.carrelloTasto = tasto;
  if (premuto && s.guasto === 2 && !s.carrello) { s.eventi.push('guastoCarrello'); return; }   // (regole 65) il carrello non scende
  if (premuto) { s.carrello = s.carrello ? 0 : 1; s.carrelloMan = s.passo; s.eventi.push('carrello'); return; }
  const h = s.pos[1] - s.suolo;
  const lf = Math.sqrt(F[0] * F[0] + F[2] * F[2]);
  const linea = lf > 0.3 ? lineaPista(s.terreno.piste, s.pos[0], s.pos[2], F[0] / lf, F[2] / lf) : -1;
  if (s.carrelloMan) { if (s.passo - s.carrelloMan > PISTA.tieniMan && h > PISTA.quotaLibera && linea < 0) s.carrelloMan = 0; return; }
  if (!s.carrello) {
    const lento = (cmd.b & TASTO.FRENO) || s.vel < s.P.velCrociera * PISTA.lentoPer;
    const scende = s.dir[1] < -0.01 || (h < 40 && s.dir[1] < 0.05);
    if (linea >= 0 && h < PISTA.quotaEsce && lento && scende && s.guasto !== 2) { s.carrello = 1; s.eventi.push('carrello'); }
  } else if ((h > PISTA.quotaRientra && s.dir[1] > 0.03) || (h > PISTA.quotaEsce && linea < 0)) {
    s.carrello = 0; s.eventi.push('carrello');
  }
}

// le ruote toccano: se è un atterraggio buono o duro l'aereo passa a rullare (torna vero), altrimenti è uno schianto.
// `b` è il seno dell'inclinazione laterale, `solido` la quota del suolo sotto l'aereo
function tocca(s, b, solido) {
  if (!s.carrello && s.guasto !== 2) return false;   // (regole 65) col carrello bloccato su si atterra sul ventre
  const k = valutaTocco(s.terreno.piste, s.pos[0], s.pos[2], _T, s.dir, s.vel, b, _E);
  if (!k) return false;
  const i = _E[0];
  // (regole 37) contro la poppa o il fianco dello scafo, sotto il ponte, non è un atterraggio: è uno schianto
  if (s.terreno.piste[i].ponte && s.pos[1] < solido + quotaRuote(s) - 1.2) return false;
  let fx = _T[0], fz = _T[2];
  const lf = Math.sqrt(fx * fx + fz * fz); fx /= lf; fz /= lf;
  const vh = s.vel * Math.sqrt(s.dir[0] * s.dir[0] + s.dir[2] * s.dir[2]);   // a terra conta la sola velocità orizzontale
  s.rulla = 1; s.pistaTerra = i; s.carrelloMan = 0; s.riarmo = 0;
  if (!s.carrello) { s.carrello = 1; s.salute = Math.max(1, s.salute - 20); s.eventi.push('ventre'); }   // (regole 65) sul ventre: la corsa è quella solita, costa 20 di salute
  // (regole 38, 56) a terra conta la velocità rispetto al suolo, o al ponte che si muove: quella dell'aria più il vento, meno la nave
  {
    const hl = Math.sqrt(s.dir[0] * s.dir[0] + s.dir[2] * s.dir[2]) || 1, W = s.vento;
    let gv = vh * (s.dir[0] * fx + s.dir[2] * fz) / hl + (W.vx * fx + W.vz * fz);
    if (s.terreno.piste[i].ponte) gv -= PORTAEREI.vx * fx + PORTAEREI.vz * fz;
    s.vel = Math.max(0, gv);
  }
  s.dir[0] = fx; s.dir[1] = 0; s.dir[2] = fz;
  qDaDirezione(fx, fz, s.q); qDaDirezione(fx, fz, s.qv); s.rol = 0; s.bancata = 0;
  s.wR = 0; s.wP = 0; s.wY = 0; s.manovra = 0; s.rolAuto = 0; s.stallo = 0; s.tieni = 0;
  // (regole 32) le gambe prendono il tocco: la quota sotto le ruote a riposo è la compressione, la discesa la loro velocità, e
  // l'assetto è quello del muso, dentro quello che le ruote permettono (la coda o il ruotino non vanno sotto la pista)
  const A = assettoDi(s);
  s.hR = Math.max(-PISTA.corsaGamba, s.pos[1] - solido - quotaRuote(s)); s.vR = -_E[1];
  s.fiR = clamp(_T[1] + incidenza(1, s.vel, s.P.velCrociera, 0), assettoMin(A), assettoMax(A));
  s.pos[1] = solido + quotaRuote(s) + s.hR;
  s.toccoPasso = s.passo; s.toccoDiscesa = _E[1];   // per la grafica e l'audio: il fumo delle gomme, lo stridio
  if (s.terreno.piste[i].amica) s.atterraggi++; else s.atterraggiNemici++;
  if (s.terreno.piste[i].ponte && s.terreno.piste[i].amica) s.appontaggi = (s.appontaggi | 0) + 1;   // (16/12, carriera) solo un conto per il libretto: non entra nell'impronta
  s.cavo = 0; s.cata = 0; s.lsoTipo = ''; s.bolter = 0;
  if (k === 2) { s.atterraggiDuri++; s.salute = Math.max(1, s.salute - PISTA.dannoDuro); s.eventi.push('atterraggioDuro'); }
  else s.eventi.push('atterra');
  return true;
}

// (regole 32) l'assetto a terra di questo aereo (pista.js) e i suoi limiti con le ruote che toccano: un biciclo non porta la coda
// sotto la pista né il muso oltre la corsa; il P-38 non porta il ruotino davanti sotto la pista
const assettoDi = s => ASSETTO[s.aereo] || ASSETTO_RISERVA;
const assettoMin = A => A.triciclo ? A.riposo : Math.min(A.corsa, A.ruota) - 0.03;
const assettoMax = A => A.triciclo ? A.ruota + 0.04 : A.riposo;

// un passo a terra, sulla pista s.pistaTerra (regole 32). Tre cose insieme:
//   · la verticale: le gambe ammortizzate (molla e smorzatore), il peso e la portanza delle ali. Al tocco le gambe si comprimono
//     e restituiscono un piccolo rimbalzo; se le ali portano ancora (muso alto e veloci) l'aereo si rialza un poco e ricade;
//   · l'assetto: da fermi coda giù (il P-38 sul ruotino), in corsa sopra i 34 m/s la coda si alza e si corre sulle due ruote, e
//     rallentando torna giù da sola; col turbo e lo stick tirato da 38 m/s (o da solo a 50) l'aereo ruota nell'assetto di decollo;
//   · la corsa: gomme e aria rallentano, sotto i 36 m/s senza manetta il pilota frena da solo, il turbo è la manetta, il freno
//     frena; ruote e freni contano quanto peso portano (veloci, con le ali che reggono, frenano poco).
// Quando le ali reggono più del peso le ruote si staccano piano, e oltre 2,4 m si vola: col turbo è un decollo (cabrata dolce per
// 6 s), senza è un rimbalzo lungo e si riatterra. Lo stick laterale sterza; si può sparare. Fermi 5 s su una pista nostra: salute
// piena e «riarmato». Uscire dalla zona della pista di corsa è uno schianto.
function passoRulla(s, cmd) {
  const P = s.P, dt = PASSO, A = assettoDi(s);
  const sx = clamp(cmd.sx, -100, 100) / 100, sy = clamp(cmd.sy, -100, 100) / 100;
  const turbo = (cmd.b & TASTO.TURBO) !== 0, freno = (cmd.b & TASTO.FRENO) !== 0;
  const pista = s.terreno.piste[s.pistaTerra];
  // i fronti dei tasti restano aggiornati: premuti a terra non scattano appena si stacca
  s.carrelloTasto = (cmd.b & TASTO.CARRELLO) ? 1 : 0; s.manovraTasto = (cmd.b & TASTO.MANOVRA) ? 1 : 0;
  let v = s.vel;
  const aTerra = s.hR <= 0.02;
  // sterzo: la rotta (fx, fz) gira di δ = w·dt; stick a destra = rotta in senso orario (in aria, nel rimbalzo, solo il timone)
  const w = -sx * 0.8 * clamp(v / 10, 0.3, 1) / (1 + v / 40) * (aTerra ? 1 : 0.4) * dt;
  const c = cos(w), n = sen(w);
  let fx = s.dir[0] * c + s.dir[2] * n, fz = s.dir[2] * c - s.dir[0] * n;
  const lf = Math.sqrt(fx * fx + fz * fz) || 1; fx /= lf; fz /= lf;
  s.dir[0] = fx; s.dir[1] = 0; s.dir[2] = fz;
  qDaDirezione(fx, fz, s.q); qDaDirezione(fx, fz, s.qv);

  // l'assetto voluto: coda giù da fermi, su in corsa (in mezzo dolce), ruotato per il decollo
  const k = clamp((v - PISTA.vCodaGiu) / (PISTA.vCodaSu - PISTA.vCodaGiu), 0, 1), coda = k * k * (3 - 2 * k);
  let fiT = A.triciclo ? A.riposo : A.riposo + (A.corsa - A.riposo) * coda;
  // (regole 56) le ali sentono la velocità rispetto all'aria: quella al suolo più il vento di prua (sul ponte, quello che passa sul ponte)
  const testa = -((s.vento.vx - (pista.ponte ? PORTAEREI.vx : 0)) * fx + (s.vento.vz - (pista.ponte ? PORTAEREI.vz : 0)) * fz), vA = Math.max(0, v + testa);
  const ruotato = turbo && (vA >= PISTA.velStaccoAuto || (sy > 0.2 && vA >= PISTA.velStacco));
  if (ruotato) fiT = A.ruota + 0.03 * Math.max(0, sy);
  else if (turbo || v < PISTA.vCodaSu) fiT += sy * PISTA.stickAssetto * coda;   // all'atterraggio veloce lo stick non rialza il muso
  // la portanza: col quadrato della velocità e con l'assetto (da zero, 0,1 rad sotto la corsa, a 1 nell'assetto di decollo).
  // Senza manetta il pilota tiene l'aereo giù: non lascia che le ali reggano più di 0,6 volte il peso (un tocco veloce col
  // muso alto non fa ripartire l'aereo: lo abbassa)
  const zero = Math.min(A.corsa, A.riposo) - 0.1, q2 = (vA / PISTA.velPorta) * (vA / PISTA.velPorta);
  if (!turbo && q2 > PISTA.tieniGiu) fiT = Math.min(fiT, zero + PISTA.tieniGiu / q2 * (A.ruota - zero));
  const lo = assettoMin(A), hi = assettoMax(A);
  fiT = clamp(fiT, lo, hi);
  s.fiR += (fiT - s.fiR) * Math.min(1, PISTA.assettoRapido * (fiT < s.fiR && !turbo ? 3 : 1) * dt);
  if (aTerra) s.fiR = clamp(s.fiR, lo, hi);

  const cl = clamp((s.fiR - zero) / (A.ruota - zero), 0, 1.4);
  const porta = Math.min(PISTA.portaMax, q2 * cl);
  // la verticale: peso, portanza, e le gambe se compresse
  let a = PISTA.g * (porta - 1);
  if (s.hR < 0) a += -PISTA.molla * s.hR - (PISTA.smorza + PISTA.smorzaVel * Math.abs(s.vR)) * s.vR;
  const vPrima = s.vR, hPrima = s.hR;
  s.vR += a * dt; s.hR += s.vR * dt;
  if (s.hR < -PISTA.corsaGamba) { s.hR = -PISTA.corsaGamba; if (s.vR < 0) s.vR = 0; }
  // le ruote ritoccano dopo un rimbalzo: per la grafica e l'audio è un altro tocco (fumo, stridio), più leggero
  if (hPrima > 0.02 && s.hR <= 0.02 && vPrima < -0.4) { s.toccoPasso = s.passo; s.toccoDiscesa = -vPrima; s.eventi.push('ritocco'); }

  // la corsa: gomme, aria, freni (gomme e freni quanto peso portano le ruote), manetta
  const peso = aTerra ? Math.max(0, 1 - porta) : 0;
  let acc = v > 0 ? -PISTA.resistenza * v - PISTA.attrito * peso : 0;
  if (turbo) acc += PISTA.motore;
  else if (freno) acc -= PISTA.freno * peso;
  else if (v > 2 && v < PISTA.vCodaSu + 2) acc -= PISTA.frenoAuto * peso;
  // (regole 37) sul ponte: il cavo d'arresto che tiene l'aereo lo frena di colpo; la catapulta lo lancia da fermi col turbo
  if (s.cavo) acc -= s.cavoFreno;
  else if (pista.ponte && aTerra) {
    // (regole 92) il conto alla rovescia: col turbo dato da fermi l'ufficiale di lancio dà tre richiami (uno ogni 0,7 s) e l'aereo resta
    // tenuto; il via parte al terzo, e lasciando il turbo il conto si azzera
    if (!pista.senzaCata && !s.cata && turbo && v < 4 && !freno) {
      s.cataConto++; acc = 0;
      if (s.cataConto === 1) s.eventi.push('cata3'); else if (s.cataConto === 43) s.eventi.push('cata2'); else if (s.cataConto === 85) s.eventi.push('cata1');
      if (s.cataConto >= 127) { s.cata = 1; s.cataConto = 0; s.eventi.push('catapulta'); }
    } else if (!s.cata) s.cataConto = 0;
    if (s.cata) { if (turbo && v < PISTA.cataVel) acc += PISTA.cata; else s.cata = 0; }
  }
  v = clamp(v + acc * dt, 0, PISTA.velMaxTerra);
  if (s.cavo && v < 1) { v = 0; s.cavo = 0; }   // fermo: il cavo si molla
  s.vel = v;
  const px = s.pos[0], pz = s.pos[2];
  s.pos[0] += fx * v * dt; s.pos[2] += fz * v * dt;
  if (pista.cavi) passoCavi(s, pista, px, pz);
  let fuori = false;
  // sul ponte non c'è «fuori pista»: oltre il bordo del ponte il suolo scende di 24 m e l'aereo è in aria (si vola via dalla prua, o si cade in mare)
  if (!pista.ponte && s.hR <= 0.02 && !dentroZona(pista, s.pos[0], s.pos[2])) {
    if (v >= PISTA.velSchianto) fuori = true;              // fuori pista di corsa
    else { s.pos[0] = px; s.pos[2] = pz; s.vel = 0; }      // piano: ci si ferma sul bordo
  }
  limiti(s, P);
  const suoloPrima = s.suolo;
  s.suolo = quotaSolida(s.terreno, s.pos[0], s.pos[2]);
  if (pista.ponte && suoloPrima - s.suolo > 0.5) { s.hR += suoloPrima - s.suolo; s.cavo = 0; }   // l'aereo esce dal ponte: resta alla sua quota
  s.pos[1] = s.suolo + quotaRuote(s) + s.hR;
  s.avvisoSuolo = 0; s.rientro = 0;
  avvisiConfini(s, P);
  ruota(s.q, 0, 0, -1, _T);
  const mDist = inMira(s, _T, P.velColpo + s.vel, s.mira);
  s.miraD = mDist;
  spara(s, cmd, mDist > 0, mDist);
  muoviColpi(s);
  if (fuori) schianto(s);
  else if (s.hR > PISTA.quotaVolo) stacca(s, turbo);
  else if (s.vel < 1 && aTerra && pista.amica) {
    // fermi su una pista nostra: dopo 5 s si riparte come nuovi
    // (35) il riarmo dura riarmoPassi del pilota (5 s, 3 per Novak) e rifà anche il pieno di carburante
    if (s.riarmo < s.riarmoPassi && ++s.riarmo === s.riarmoPassi) {
      riarmoCompleto(s);
      s.eventi.push('riarmato');
    }
  } else if (s.vel >= 5) s.riarmo = 0;
  passoOrdigni(s);
  passoNemici(s, _T);
  passoBattaglia(s);
  controllaFine(s);
}

// (regole 37) i cavi d'arresto del ponte: il gancio sta PISTA.gancio metri dietro l'aereo; se in questo passo oltrepassa un cavo
// (andando verso b) il cavo lo prende e frena l'aereo con decelerazione costante: si ferma in cavoStop[n] metri. Oltre l'ultimo
// cavo senza averlo preso è un «bolter»: a tutta manetta si riparte (la pista sul ponte continua verso la prua)
function passoCavi(s, pista, px, pz) {
  if (s.cavo || s.vel < 8) return;
  const t0 = lungoPista(pista, px, pz)[0] - PISTA.gancio, t1 = lungoPista(pista, s.pos[0], s.pos[2])[0] - PISTA.gancio;
  if (t1 <= t0) return;                                  // non va verso la prua
  // (regole 65) col gancio o il carrello bloccati i cavi non servono: si alza la barricata, una rete a PISTA.barricata metri da poppa
  if (s.guasto) {
    const b0 = lungoPista(pista, px, pz)[0], b1 = lungoPista(pista, s.pos[0], s.pos[2])[0];
    if (!s.barricata && b0 < PISTA.barricata && b1 >= PISTA.barricata) {
      s.barricata = 1;
      if (s.vel <= PISTA.barricataVel) { s.cavo = 9; s.cavoFreno = s.vel * s.vel / (2 * PISTA.barricataStop); s.salute = Math.max(1, s.salute - 8 - Math.max(0, s.vel - 50) * 0.5); s.bolter = 1; s.eventi.push('cavo', 'barricata'); }
      else s.eventi.push('barricataSfondata');
    }
    return;
  }
  if (!s.carrello) return;
  const c = pista.cavi;
  for (let i = 0; i < c.length; i++) {
    if (t0 < c[i] && t1 >= c[i]) {
      s.cavo = i + 1; s.bolter = 1;   // preso: niente bolter, nemmeno quando poi si riparte dal ponte
      s.cavoFreno = s.vel * s.vel / (2 * PISTA.cavoStop[Math.min(i, PISTA.cavoStop.length - 1)]);
      s.eventi.push('cavo', 'cavo' + (i + 1));   // il primo per il suono e la scossa, il secondo per la radio
      return;
    }
  }
  if (t1 > c[c.length - 1] + PISTA.bolterDopo && !s.bolter) { s.bolter = 1; s.eventi.push('bolter'); }
}

// (regole 37) il segnalatore dell'appontaggio (LSO): sulla linea della portaerei, col carrello giù, a meno di 1,5 km da poppa, dice
// com'è l'avvicinamento: alto, basso, lento, fuori linea; «Roger ball» alla prima vista, «Cut» sopra il bordo di poppa, «Wave off» se
// è troppo basso o storto da vicino. Solo parole alla radio (eventi 'lso*'): non cambia il volo. Al massimo uno ogni 2,5 s
function passoLso(s) {
  const i = s.terreno.piste.findIndex(p => p.ponte);
  if (i < 0 || s.rulla) return;
  const p = s.terreno.piste[i];
  const e = giu(s) ? erroreLso(p, s.pos[0], s.pos[1], s.pos[2]) : null;
  if (!e) { s.lsoTipo = ''; s.bolter = 0; return; }
  const prima = e[0], alto = e[1], lato = e[2];
  if (prima < -40 || prima > PISTA.lsoDist) return;
  // dal muso quasi lungo la pista soltanto (la stessa tolleranza della linea d'avvicinamento)
  const lf = Math.sqrt(s.dir[0] * s.dir[0] + s.dir[2] * s.dir[2]);
  // fuori asse da vicino anche col muso storto: wave off alla radio, e le palette (lso.js) sono già sopra la testa
  if (prima > -10 && prima < 200 && Math.abs(lato) > 30 && s.passo - s.lsoPasso >= PISTA.lsoPausa) { s.lsoTipo = 'lsoRiprova'; s.lsoPasso = s.passo; s.eventi.push('lsoRiprova'); return; }
  if (lf < 0.3) return;
  const ux = p.bx - p.ax, uz = p.bz - p.az, L = Math.sqrt(ux * ux + uz * uz);
  if ((s.dir[0] * ux + s.dir[2] * uz) / (lf * L) < PISTA.allineaLinea) return;
  let tipo = '';
  if (prima < 260 && (alto < -9 || Math.abs(lato) > 14)) tipo = 'lsoRiprova';
  else if (prima < 90) tipo = 'lsoTaglia';
  else if (s.lsoTipo === '') tipo = 'lsoVista';
  else if (alto > 12) tipo = 'lsoAlto';
  else if (alto < -8) tipo = 'lsoBasso';
  else if (s.vel < s.P.velFreno * 0.9 && prima < 900) tipo = 'lsoPotenza';
  else if (lato > 14) tipo = 'lsoSinistra';
  else if (lato < -14) tipo = 'lsoDestra';
  else if (prima < 700 && s.lsoTipo !== 'lsoBene' && Math.abs(alto) < 5) tipo = 'lsoBene';
  if (!tipo) return;
  if (tipo === s.lsoTipo && tipo !== 'lsoRiprova') return;                         // lo stesso richiamo non si ripete
  if (s.passo - s.lsoPasso < PISTA.lsoPausa && tipo !== 'lsoRiprova' && tipo !== 'lsoTaglia') return;
  s.lsoTipo = tipo; s.lsoPasso = s.passo;
  s.eventi.push(tipo);
}

// le ruote lasciano la pista (regole 32): si torna a volare senza salti, con la traiettoria della salita che c'era (velocità in
// avanti e in su) e il muso nell'assetto che aveva a terra. Col turbo è un decollo: per 6 s la cabrata resta dolce (s.salita)
function stacca(s, turbo) {
  let v = s.vel, fx = s.dir[0], fz = s.dir[2];
  // (regole 38, 56) dalla pista si parte con la velocità rispetto all'aria: quella al suolo (più la nave, se è il ponte) meno il vento
  {
    const W = s.vento, ponte = s.terreno.piste[s.pistaTerra] && s.terreno.piste[s.pistaTerra].ponte;
    fx = fx * v + (ponte ? PORTAEREI.vx : 0) - W.vx; fz = fz * v + (ponte ? PORTAEREI.vz : 0) - W.vz;
    v = Math.sqrt(fx * fx + fz * fz) || 1; fx /= v; fz /= v;
    s.dir[0] = fx; s.dir[2] = fz; s.vel = v;
  }
  const vt = Math.sqrt(v * v + s.vR * s.vR) || 1;
  s.dir[0] = fx * v / vt; s.dir[1] = s.vR / vt; s.dir[2] = fz * v / vt;
  s.vel = Math.max(vt, s.P.velMin);
  qDaDirezione(fx, fz, _Q);
  const c = cos(s.fiR / 2), n = sen(s.fiR / 2);
  s.qv[0] = _Q[0] * c; s.qv[1] = _Q[0] * n; s.qv[2] = _Q[2] * c; s.qv[3] = -_Q[2] * n;
  normalizza(s.qv);
  s.q[0] = s.qv[0]; s.q[1] = s.qv[1]; s.q[2] = s.qv[2]; s.q[3] = s.qv[3]; s.rol = 0; s.bancata = 0;
  s.rulla = 0; s.hR = 0; s.vR = 0; s.fiR = 0; s.riarmo = 0; s.cavo = 0; s.cata = 0; s.bolter = 0;
  s.wR = 0; s.wP = 0; s.wY = 0;
  if (turbo) { s.salita = PISTA.salita; s.eventi.push('decollo'); }
}
const _Q = [1, 0, 0, 0];

// Dogfight: il rientro nell'arena. Fuori dal raggio la forza sale da 0 a 1 in `rientro` metri; lo stick laterale vero
// pesa (1 − forza), il pilota automatico forza. Il pilota automatico vira verso il centro: tutto da un lato se il
// centro è dietro, in proporzione se è davanti (così si raddrizza da solo). Gira solo la rotta: cabrare, picchiare e
// sparare restano del giocatore. Restituisce lo stick laterale da usare; scrive s.rientro (0..1) per l'interfaccia.
function rientroArena(s, sx, F, U) {
  const A = s.arena, rx = s.pos[0] - A.cx, rz = s.pos[2] - A.cz, d = Math.sqrt(rx * rx + rz * rz);
  // in verticale (muso quasi su o giù) la direzione orizzontale non c'è: il rientro aspetta che il muso torni giù
  const lf = Math.sqrt(F[0] * F[0] + F[2] * F[2]);
  const forza = clamp((d - A.raggio) / A.rientro, 0, 1) * clamp((lf - 0.25) / 0.25, 0, 1);
  s.rientro = forza;
  if (forza <= 0) return sx;
  const fx = F[0] / lf, fz = F[2] / lf, tx = -rx / d, tz = -rz / d;
  // croce > 0: il centro è a sinistra; avanti < 0: il centro è dietro
  const croce = fz * tx - fx * tz, avanti = fx * tx + fz * tz;
  let lato = avanti < 0 ? (croce >= 0 ? 1 : -1) : clamp(croce * 2.5, -1, 1);
  // a testa in giù la rotta gira attorno al «sopra» dell'aereo, che punta in basso: lo stesso stick gira dall'altra parte
  if (U[1] < 0) lato = -lato;
  // stick a destra (sx > 0) gira a destra: per andare a sinistra serve sx negativo
  return sx + (-lato - sx) * forza;
}

// fa partire la manovra successiva del giro; il verso segue lo stick laterale, altrimenti si alterna
function iniziaManovra(s, sx) {
  s.manovra = s.manovraProssima;
  s.manovraProssima = s.manovraProssima % 3 + 1;
  s.manovraDa = s.passo;
  s.manovraLato = sx > 0.2 ? 1 : sx < -0.2 ? -1 : (s.manovre & 1 ? -1 : 1);
  s.manovre++;
  s.manovraPronta = s.passo + MANOVRE.ricarica;
  s.stallo = 0;
  s.invulnerabileFino = Math.max(s.invulnerabileFino, s.passo + MANOVRE.invulnerabile);
  perdiAggancio(s);
  s.eventi.push('manovra');
}

// le velocità angolari di ogni manovra, passo per passo (k = passi dall'inizio)
function passoManovra(s) {
  const k = s.passo - s.manovraDa, L = s.manovraLato;
  if (s.manovra === 1) {
    // tonneau: un giro completo in 1,1 s, col muso un filo in su
    s.wR = L * 2 * 3.141592653589793 / 1.1; s.wP = 0.35; s.wY = 0;
  } else if (s.manovra === 2) {
    // Immelmann: mezzo giro della morte in 1,67 s (si sale e si torna indietro capovolti), poi mezzo tonneau in 0,67 s
    if (k < 100) { s.wR = 0; s.wP = 3.141592653589793 / (100 / 60); s.wY = 0; }
    else { s.wR = L * 3.141592653589793 / (40 / 60); s.wP = 0; s.wY = 0; }
  } else {
    // scarto: ala giù da un lato, cabrata secca (a ali piegate porta il muso di lato, come una vera virata a scatto), ali
    // di nuovo dritte. Prima la virata era una rotta attorno al «sopra» dell'aereo già piegato: il muso finiva giù di
    // trenta gradi e si perdevano 150 m (2/12)
    if (k < 16) { s.wR = L * 4.5; s.wP = 0.3; s.wY = 0; }
    else if (k < 32) { s.wR = 0; s.wP = 2.4; s.wY = 0; }
    else { s.wR = -L * 4.5; s.wP = -0.6; s.wY = 0; }
  }
}

// la missione finisce quando tutti gli Zero sono giù e tutti gli aerei a terra e i mezzi distrutti; nelle missioni
// della campagna lo decidono i loro obiettivi (missioni.js)
function controllaFine(s) {
  if (s.scuola) { passoScuola(s); return; }   // la scuola di volo: la lezione decide da sola quando è finita
  if (s.mis) {
    passoMissione(s);
    if (s.mis.riarma) { s.mis.riarma = 0; riarmoCompleto(s); }   // (16/12) tra le ondate della sopravvivenza: l'equipaggio di coperta riarma
    return;
  }
  if (s.finitoAl < 0 && s.abbattuti >= s.zeriTotali && s.distruttiTerra >= s.terraTotale) { s.finitoAl = s.passo; s.eventi.push('finito'); }
}

function muoviColpi(s) {
  const dt = PASSO, P = REGOLE;
  let k = 0;
  for (const c of s.colpi) {
    if (s.passo > c.fine) continue;
    c.vy -= P.caduta * dt;   // la caduta: la velocità verticale cala a ogni passo, così il tratto del passo segue l'arco
    const ex = c.vx * dt, ey = c.vy * dt, ez = c.vz * dt;
    // distanza minima tra il tratto percorso in questo passo e ogni nemico (vedi nemici.js)
    if (colpoContro(s, c, ex, ey, ez) || colpoStormo(s, c, ex, ey, ez)) { s.centrati++; continue; }
    c.x += ex; c.y += ey; c.z += ez;
    const suolo = quotaSuolo(s.terreno, c.x, c.z);
    if (c.y < Math.max(suolo, 0)) {   // finito nel suolo o in mare: per la grafica uno spruzzo o uno sbuffo di polvere
      s.lampi.push({ tipo: 'impatto', x: c.x, y: Math.max(suolo, 0), z: c.z, mare: suolo < 0.3 ? 1 : 0 });
      continue;
    }
    s.colpi[k++] = c;
  }
  s.colpi.length = k;
}

// dopo uno schianto: si riparte più in alto, dritti, con la stessa rotta
function ricompari(s) {
  // abbattuto dai nemici: si riparte dal punto di partenza, lontano dalla base nemica
  if (s.salute <= 0) { const P = s.partenza; s.pos[0] = P.x; s.pos[2] = P.z; s.q = qRotta(P.rotta); }
  const { F } = assi(s);
  let fx = F[0], fz = F[2];
  const l = Math.sqrt(fx * fx + fz * fz);
  if (l < 1e-6) { fx = 0; fz = -1; } else { fx /= l; fz /= l; }
  // rotta = angolo tale che (0,0,-1) ruotato attorno a y dia (fx, fz): fx = −sin a, fz = −cos a
  // si costruisce il quaternione dal semiangolo senza trigonometria: cos a = −fz, sin a = −fx
  const ca = -fz, sa = -fx;
  const ch = Math.sqrt(Math.max(0, (1 + ca) / 2));
  const sh = ch > 1e-6 ? sa / (2 * ch) : 1;
  s.q = [ch, 0, sh, 0]; normalizza(s.q);
  s.pos[1] = quotaSolida(s.terreno, s.pos[0], s.pos[2]) + (s.arena ? s.arena.quota : REGOLE.quotaPartenza);
  // (26/11) dopo uno schianto contro un'isola si ripartiva con la stessa rotta, dritti contro lo stesso monte, e ci si
  // schiantava di nuovo. Se nei prossimi 1,2 km c'è un rilievo più alto di noi (o il muro), si riparte nel verso opposto
  let contro = false;
  for (let d = 100; d <= 1200 && !contro; d += 100) {
    const x = s.pos[0] + fx * d, z = s.pos[2] + fz * d, ex = x - AREA.cx, ez = z - AREA.cz;
    if (quotaSolida(s.terreno, x, z) > s.pos[1] - 60 || ex * ex + ez * ez > REGOLE.raggioMuro * REGOLE.raggioMuro) contro = true;
  }
  if (contro) s.q = [-sh, 0, ch, 0];   // mezzo giro attorno alla verticale: (w, y) → (−y, w)
  normalizza(s.q);
  s.qv = s.q.slice(); s.rol = 0;
  s.vel = s.P.velCrociera;
  ruota(s.q, 0, 0, -1, s.dir);
  s.wR = 0; s.wP = 0; s.wY = 0; s.stallo = 0; s.tieni = 0; s.manovra = 0; s.rolAuto = 0;
  s.carrello = 0; s.carrelloMan = 0; s.rulla = 0; s.pistaTerra = -1; s.riarmo = 0;   // si riparte in aria, a carrello su
  s.hR = 0; s.vR = 0; s.fiR = 0; s.salita = 0;
  s.colpi.length = 0;
  s.salute = NEMICI.saluteGiocatore; s.ala[0] = s.ala[1] = 0; s.motore = 0; s.fuoco = 0; s.spegni = 0; s.salto = null; s.guasto = 0; s.guastoDeciso = 0; s.barricata = 0;
  riarmaArmi(s);   // (regole 31) chi ricompare riparte con il carico pieno
  if (s.carb >= 0) { s.carb = 1; s.secco = 0; }   // (35) e con il pieno
  if (s.cartucce >= 0) s.cartucce = MUNIZIONI.colpi;   // (39) e le mitragliatrici cariche
  s.invulnerabileFino = s.passo + NEMICI.invulnerabile;
  s.eventi.push('ricompare');
}

// impronta dello stato: due partite con lo stesso seme e gli stessi comandi devono dare lo stesso numero
export function improntaStato(s) {
  const v = [s.passo, s.pos[0], s.pos[1], s.pos[2], s.q[0], s.q[1], s.q[2], s.q[3], s.vel, s.schianti, s.centrati, s.finitoAl, s.spari, s.colpi.length,
    s.dir[0], s.dir[1], s.dir[2], s.qv[0], s.qv[1], s.qv[2], s.qv[3], s.rol, s.wR, s.wP, s.wY, s.stallo, s.tieni, s.manovra, s.manovraDa, s.manovraProssima, s.manovraPronta, s.invulnerabileFino, s.armi, s.rolAuto];
  // carrello e pista: entrano solo dopo il primo carrello giù, così i voli che non atterrano restano identici a prima
  if (s.carrello || s.rulla || s.atterraggi || s.atterraggiDuri || s.atterraggiNemici || s.salita) v.push(s.carrello, s.rulla, s.pistaTerra, s.riarmo, s.atterraggi, s.atterraggiDuri, s.atterraggiNemici, s.toccoPasso, s.hR, s.vR, s.fiR, s.salita);
  if (s.guasto) v.push(s.guasto, s.barricata);
  if (s.cavo || s.cata) v.push(s.cavo, s.cata);   // (36) solo con un cavo o la catapulta in corso
  for (const c of s.colpi) v.push(c.x, c.y, c.z);
  improntaArmi(s, v);   // (31) solo dopo il primo sgancio
  if (s.colpiPresi) v.push(s.colpiPresi, s.ala[0], s.ala[1], s.fuoco, s.spegni, s.motore, s.ammaraggi || 0);
  if (s.salto) v.push(s.salto.x, s.salto.y, s.salto.z, s.salto.aperto, s.salto.fine);   // (16/12) solo dal primo colpo preso
  if (s.carbUsato) v.push(s.carb, s.secco);   // (35) solo dalla prima riserva
  if (s.cartUsate) v.push(s.cartucce);   // (39) solo da quando le munizioni sono poche
  improntaNemici(s, v);
  improntaBattaglia(s, v);
  if (s.mis) improntaMissione(s, v);
  if (s.scuola) improntaScuola(s, v);
  return impronta(v).toString(16).padStart(8, '0');
}

export { AREA };
