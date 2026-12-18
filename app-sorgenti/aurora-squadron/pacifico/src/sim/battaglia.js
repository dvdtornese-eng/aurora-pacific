// Aurora Squadron: Pacific 1942 — la battaglia intorno al giocatore: decine di aerei che combattono tra loro sopra
// Midway, anche quando il giocatore non c'entra. I giapponesi (rossi) attaccano l'atollo: i bombardieri passano sulle
// piste e sganciano, i caccia li scortano; gli americani (blu) decollano a difenderlo. La contraerea di Midway riempie
// il cielo di scoppi attorno ai rossi, quella giapponese attorno ai blu che si avvicinano alla loro base.
// Chi cade viene sostituito dopo un po': la battaglia non finisce mai e il cielo resta pieno.
//
// Stesse regole di volo.js e nemici.js: niente three.js, niente Math.random né trigonometria di Math; il caso viene
// da s.caso (casuale), tutto entra nell'impronta. I caccia di questa battaglia non cercano il giocatore (lo attaccano gli
// Zero di nemici.js, con le regole del livello scelto): può però abbattere i rossi, e i blu lo aiutano a modo loro.
// Chi gli si avvicina troppo da dietro o di lato, però, trova i mitraglieri dei bombardieri giapponesi (mitraglieri).
// I duelli tra aerei della battaglia non hanno proiettili veri (costerebbero troppo sul telefono): chi ha il nemico
// davanti al muso spara una raffica (un lampo 'raffica' per la grafica) e lo colpisce con una certa probabilità.

import { clamp, sen, cos } from './numeri.js';
import { quotaSolida, AREA, PORTAEREI, naveLocale } from './mondo.js';
import { GIAPPONE, USA } from '../squadre.js';
import { casuale, gira, danneggia, affonda, spara, livello, NEMICI, GIRA_CACCIA, GIRA_BOMBARDIERE, bancataVera } from './nemici.js';
import { TIPI_NAVE } from './navi.js';
import { creaGregari, pilotaGregario, abbattiGregario, zeriControGregari, contaGregari, improntaGregari, ferisciZero } from './gregari.js';
import { POSTI, postoNelMondo, bersaglioDelPosto, postoCheCopre, improntaMitraglieri } from './mitraglieri.js';   // (126) i mitraglieri dei bombardieri
import { INTENTO, CERVELLO, osserva, guida, passoTerra, rientra, decolla, spendi, improntaCervello } from './cervello.js';   // (regole 119) il cervello degli aerei: carrello, rientro, atterraggio, decollo

// i modelli 3D (nomi in grafica/flotta.js) e il ruolo: 0 caccia, 1 bombardiere
// 25/11: i bimotori delle incursioni sono i G3M «Nell» (quelli veri della marina giapponese), con i B5N vanno i D3A
// «Val»; i B-17 americani partono da Midway contro la flotta nemica (vedi contrattacco)
// (18/12) in coda p47d, a6m46 e rustwing (i tre Meshy nuovi: i gregari li vedono col loro modello leggero)
// (51) in coda p38, tbf, sbd e jfight: i gregari volano lo stesso aereo del giocatore (lato.js)
export const MODELLI_BATTAGLIA = ['zero', 'b5n', 'f4f', 'f4u', 'p51', 'g3m', 'd3a', 'b17', 'p38', 'tbf', 'sbd', 'jfight', 'f6f', 'c47', 'p47d', 'a6m46', 'rustwing'];   // 'f6f' (17/12) e 'c47' (18/12), poi 'p47d', 'a6m46', 'rustwing' (18/12) in coda: gli indici degli altri restano
const ROSSI = [[0, 0], [1, 1], [0, 0], [6, 1], [0, 0], [0, 0], [1, 1], [0, 0], [6, 1], [0, 0], [0, 0], [1, 1]];   // [modello, ruolo]
const BLU = [[2, 0], [3, 0], [2, 0], [4, 0], [3, 0], [2, 0], [4, 0], [3, 0]];

export const BATTAGLIA = {
  rinforzo: [420, 720],      // passi prima che un aereo abbattuto venga sostituito (7-12 s)
  vel: [90, 78],             // m/s per ruolo (caccia, bombardiere)
  virata: [0.62, 0.38],      // rad/s
  salute: [70, 80],
  scudo: [30, 40],           // lo consumano solo i colpi del giocatore (vedi danneggia in nemici.js)
  portata: 450, mira: 0.975, cadenza: 14, probabilita: 0.11, danno: 25,
  quotaBomba: 320,           // i bombardieri passano bassi sulle piste
  flak: 7,                   // ogni quanti passi la contraerea di Midway (e della base nemica) fa uno scoppio
  raggio: 8,                 // per i colpi del giocatore
  // incursioni (24/11, Davide: «ogni tanto devono arrivare i bombardieri che provano a bombardare l'aeroporto amico»):
  // una formazione di bombardieri con la scorta parte dalla base nemica, punta su Eastern Island in quota e sgancia
  // Davide (24/11, terzo giro): «veri modelli di bombardieri, tanti, con tanti caccia intorno, e devono bombardare davvero
  // la tua base: si devono vedere esplosioni». Bimotori G3M in V di tre, le V a cuneo, la scorta di Zero sopra e ai lati;
  // sopra Eastern Island ognuno sgancia una fila di bombe, poi torna a casa.
  // 27/11 (piano del sesto giro, approvato): dodici G3M e otto Zero per incursione, in quattro V di tre (prima erano
  // cinquanta). Un caccia americano che li ingaggia rompe la formazione; un bombardiere colpito scarta di lato; i due
  // cannoni in coda al G3M sparano ai caccia americani vicini.
  primaIncursione: 3600,     // 1 minuto dall'inizio
  traIncursioni: [8400, 11400],   // poi ogni 2 min 20 s – 3 min 10 s
  bombardieri: 12, scorta: 8, quotaIncursione: 800, bombe: 4,
  rottura: 150,              // passi in cui la formazione resta rotta dopo un ingaggio
  scarto: 20,                // passi tra un verso e l'altro dello scarto di un bombardiere colpito
  // (126) mitraglieri dei bombardieri contro gli altri aerei (vedi mitraglieriIA): ogni posto spara ogni `cadenzaMitraglieri` passi a chi entra nel
  // suo settore (sim/mitraglieri.js), a probabilità per colpo: `probabilitaG3M` per tutti, `probabilitaB17` per le Fortezze (che hanno più posti
  // e quindi più colpi: prima era una raffica ogni 24 passi con 0,12), `missioni.mitraglieri` per le Fortezze da scortare
  cadenzaMitraglieri: 20, probabilitaG3M: 0.1, probabilitaB17: 0.05,
  // contrattacco (25/11, con i B-17 trovati da Davide): come il 4 giugno 1942, le Fortezze Volanti decollano da Midway
  // e bombardano dall'alto la flotta nemica. Tre pattuglie di tre a V, una nave per pattuglia; ogni B-17 sgancia una
  // fila di bombe che arrivano in mare qualche secondo dopo (dall'alto si sbaglia spesso: colonne d'acqua). Una bomba
  // sullo scafo fa un danno grosso; le navi colpite abbastanza affondano. La contraerea della flotta spara su di loro.
  // (2/12, Davide: «prevedi bombardieri amici anche») il primo arrivava a 2 min 40 s e quasi nessuno lo vedeva:
  // ora le Fortezze decollano dopo 50 s e tornano più spesso
  primoContrattacco: 3000,   // 50 s dall'inizio
  traContrattacchi: [9000, 12000],    // poi ogni 2 min 30 s – 3 min 20 s
  b17: 9, quotaB17: 1300, bombeB17: 8, dannoBomba: 1800, cadutaBomba: 420, sparsoBomba: 70, saluteB17: 220,
  corazzaB17: 0.35,          // le Fortezze Volanti incassavano: i colpi degli Zero e delle navi fanno un terzo del danno
  // (2/12) i mitraglieri dei bombardieri giapponesi contro il giocatore (vedi mitraglieri): portata (m), un colpo ogni
  // `cadenza` passi, `raffica` colpi poi `pausa` passi (più fino a 40 a caso); traccianti veri a `vel` m/s che vivono
  // `vita` passi, dispersione = quella del livello × `dispersione` (mirare da un'arma girevole su un aereo che balla è
  // più difficile). (126) Spara solo il posto (torretta, coda, finestrino…) che ha il giocatore nel suo settore e da dove sta
  // davvero (sim/mitraglieri.js, POSTI): davanti al muso un bombardiere non ha armi. `difesa` (16/12, rientrata il 18/12): la formazione
  // che si stringe, il fuoco incrociato (`portataAiuto`, `vicino`) e gli angoli di tiro da dietro (`coda*`) e dall'alto (`alto*`)
  difesa: { raggio: 2200, stretta: 0.03, fianco: 0.22, dietro: 0.08, virata: 180, velUscita: 62, giocatore: 0.8, vicino: 250, intercettori: 2, portataAiuto: 650, codaCos: -0.6, codaQuota: 0.3, codaDisp: 0.55, codaDanno: 2.2, altoSen: 0.2, altoSalta: 0.55 },
  mitraglieri: { portata: 520, cadenza: 5, raffica: 8, pausa: 75, vel: 760, vita: 80, dispersione: 1.5 },
  // (16/12, regole 42, Davide: nemici nuovi, «aerosiluranti che attaccano la portaerei amica a bassa quota») la portaerei
  // americana può essere attaccata nelle missioni di difesa della flotta (`s.nave`, creata dall'evento 'flotta'): B5N che
  // arrivano a pelo d'acqua (`quota`, m) e a `sgancio` metri lanciano un siluro (`velSiluro` m/s, vive `vitaSiluro` passi)
  // puntato dove sarà la nave; G3M in formazione che la bombardano dall'alto (un'incursione con `nave`). `danno` per
  // siluro e per bomba sullo scafo, su una salute di 100. I cannoni della nave sparano agli attaccanti vicini.
  // (regole 125) bombardieri in picchiata (SBD): arrivano ad alta quota, a `inizio` m dalla nave puntano giù, sganciano a `sgancio` m di quota
  picchiata: { quota: 1700, vel: 72, inizio: 2100, velPic: 108, sgancio: 420, bombe: 2 },
  flotta: { salute: 100, quota: 30, vel: 74, sgancio: 950, velSiluro: 22, vitaSiluro: 3300, dannoSiluro: 34, dannoBomba: 6,
    cannoni: { portata: 1000, cadenza: 8, probabilita: 0.01 } },
  // (2/12) nel dogfight, dove la battaglia di sfondo non c'è: ogni tanto una V di tre B-17 attraversa l'arena in alto,
  // diretta altrove. Amici di passaggio: non combattono, gli Zero non li guardano. Primo passaggio dopo `primo` passi,
  // poi ogni `tra`; entrano e escono a `raggio` metri dal centro dell'arena, passando a `scarto` metri dal centro.
  sorvolo: { primo: 1500, tra: [7800, 9600], quota: 1600, raggio: 5000, scarto: 700, vel: 75 },
  // (6/12) le scorte delle missioni (missioni.js): senza il giocatore i cacciatori devono riuscire ad abbattere i B-17.
  // precisione: probabilità di colpo di un cacciatore (gli altri caccia: probabilita); corazza: il danno che prende un
  // B-17 da scortare; mitraglieri: probabilità di colpo, per colpo, dei suoi mitraglieri (0,03 con una raffica ogni 24 passi; ora ~2,5 posti ogni 20)
  missioni: { precisione: 0.24, corazza: 0.6, mitraglieri: 0.012 },
};
// da dove partono i B-17: la pista di Eastern Island [DA VERIFICARE] punto inventato come gli altri
const PISTA_B17 = [300, 0];
// dove difendono e dove bombardano: Eastern Island e Sand Island [DA VERIFICARE] punti inventati per la prova
export const MIDWAY = { x: -1800, z: 0, r: 3600 };
const OBIETTIVI = [[-300, 100], [200, -200], [600, 300], [-600, 200], [700, -300], [-300, 240], [-4300, -150], [-3800, 100], [-4700, -400]];
// le mitragliere di Midway: da qui partono i traccianti verso i rossi
const POSTAZIONI_MIDWAY = [[-700, 250], [400, -420], [820, 350], [-4000, 300], [-4600, -500]];

export function nuovoAereo(s, squadra, modello, ruolo, x, y, z, fx, fz) {
  const l = Math.sqrt(fx * fx + fz * fz) || 1;
  return {
    id: s.prossimoStormo++, squadra, m: modello, ruolo, x, y, z, ox: x, oy: y, oz: z, fx: fx / l, fy: 0, fz: fz / l,
    vel: BATTAGLIA.vel[ruolo], bancata: 0, salute: BATTAGLIA.salute[ruolo], saluteMax: BATTAGLIA.salute[ruolo], scudo: BATTAGLIA.scudo[ruolo], scudoMax: BATTAGLIA.scudo[ruolo], vivo: 1, bersaglio: -1, prossimo: 0,
    obiettivo: Math.floor(casuale(s) * OBIETTIVI.length), lato: casuale(s) < 0.5 ? -1 : 1, colpitoAl: -1, sciolta: 0,
  };
}

// dove nasce un aereo: i rossi arrivano da est (dalla loro base), i blu decollano da Midway
function nasci(s, squadra, modello, ruolo, vicino) {
  if (squadra === GIAPPONE) {
    const a = casuale(s), d = vicino ? 1200 + casuale(s) * 2200 : 0;
    // lontani: decollano dalla loro base, dalla parte di Midway (la base cambia posto con lo scenario)
    const B = s.terreno.base, via = 600 + (vicino ? 0 : casuale(s) * 900), lato = vicino ? 0 : (casuale(s) - 0.5) * 1600;
    const x = vicino ? MIDWAY.x + 600 + (a - 0.3) * d * 1.6 : B.cx + B.versoMidwayX * via - B.versoMidwayZ * lato;
    const z = vicino ? MIDWAY.z + (casuale(s) - 0.5) * d * 1.4 : B.cz + B.versoMidwayZ * via + B.versoMidwayX * lato;
    return nuovoAereo(s, squadra, modello, ruolo, x, 450 + casuale(s) * 450, z, MIDWAY.x - x, MIDWAY.z - z);
  }
  const x = vicino ? MIDWAY.x + (casuale(s) - 0.5) * 4400 : (casuale(s) < 0.5 ? 0 : -4300) + (casuale(s) - 0.5) * 600;
  const z = vicino ? MIDWAY.z + (casuale(s) - 0.5) * 2400 : (casuale(s) - 0.5) * 500;
  return nuovoAereo(s, squadra, modello, ruolo, x, vicino ? 500 + casuale(s) * 400 : 160, z, casuale(s) - 0.5, casuale(s) - 0.5);
}

export function creaBattaglia(s) {
  s.stormo = []; s.rinforzi = []; s.prossimoStormo = 0; s.abbattutiBattaglia = 0; s.bombe = 0; s.persiBlu = 0;
  s.giuBombardieri = 0;        // bombardieri giapponesi abbattuti dal giocatore (missioni e punti della carriera)
  s.prossimaIncursione = BATTAGLIA.primaIncursione; s.incursioni = 0;
  s.prossimoContrattacco = BATTAGLIA.primoContrattacco; s.contrattacchi = 0; s.cadute = []; s.colpiB17 = 0;
  // dogfight (2/12, Davide: «pochi aerei avversari, senza bombardieri»): la battaglia di sfondo non c'è, né incursioni
  // né contrattacchi (passo 1e9: non arriva mai). Restano solo gli Zero di nemici.js
  // Amici sì: i B-17 di passaggio (vedi sorvolo)
  // Nelle missioni (missioni.js) niente B-17 di passaggio: il cielo lo decidono gli eventi della missione
  s.prossimoSorvolo = s.arena && !s.mis && !s.scuola ? BATTAGLIA.sorvolo.primo : 1e9; s.sorvoli = 0;
  creaGregari(s);              // (B2, regole 28) i gregari del giocatore nelle missioni (gregari.js); senza missione non ce ne sono
  if (s.arena) { s.prossimaIncursione = 1e9; s.prossimoContrattacco = 1e9; return; }
  for (const [m, r] of ROSSI) s.stormo.push(nasci(s, GIAPPONE, m, r, true));
  for (const [m, r] of BLU) s.stormo.push(nasci(s, USA, m, r, true));
}

const _D = [0, 0, 0];
const GIRA_BOMBARDIERE_GUIDATO = { ...GIRA_BOMBARDIERE, bancaMax: CERVELLO.bancaBombardiere };   // (119) un bombardiere che rientra e atterra vira un po' più stretto
// la meta di un bombardiere dell'incursione: un punto di Midway, o la portaerei amica (che si muove) nelle missioni di difesa
const _META = [0, 0];
function metaDi(a) {
  if (!a.nave) return OBIETTIVI[a.obiettivo];
  _META[0] = PORTAEREI.x; _META[1] = PORTAEREI.z;
  return _META;
}

export function passoBattaglia(s) {
  // rinforzi: chi è stato abbattuto torna (dalla sua base) dopo un po'
  let k = 0;
  for (const r of s.rinforzi) {
    if (s.passo >= r.quando) {
      const n = nasci(s, r.squadra, r.m, r.ruolo, false);
      decolla(s, n, s.stormo);   // (119) dal suo campo, se la pista è libera; altrimenti nasce in volo come prima
      s.stormo.push(n);
    }
    else s.rinforzi[k++] = r;
  }
  s.rinforzi.length = k;
  if (s.passo >= s.prossimaIncursione) incursione(s);
  if (s.passo >= s.prossimoContrattacco) contrattacco(s);
  if (s.passo >= s.prossimoSorvolo) sorvolo(s);
  bombeInMare(s);
  if (s.nave) { passoSiluri(s); cannoniNave(s); }

  k = 0;
  for (const a of s.stormo) {
    a.ox = a.x; a.oy = a.y; a.oz = a.z;
    if (a.vivo) {
      if (a.gregario) pilotaGregario(s, a); else pilota(s, a);
      if (a.vivo && !a.via) mitraglieriIA(s, a);   // (126) i mitraglieri dei bombardieri
      if (a.via) {
        // (119) un aereo atterrato (benzina, munizioni o danni) è sostituito dopo un po', come uno abbattuto
        if (a.cv && a.cv.rientrato && !a.incursione && !a.contro && !a.missione) s.rinforzi.push({ squadra: a.squadra, m: a.m, ruolo: a.ruolo, quando: s.passo + BATTAGLIA.rinforzo[1] });
        continue;
      }
    }
    else if (cadi(s, a)) { if (!a.incursione && !a.contro && !a.missione) s.rinforzi.push({ squadra: a.squadra, m: a.m, ruolo: a.ruolo, quando: s.passo + BATTAGLIA.rinforzo[0] + Math.floor(casuale(s) * (BATTAGLIA.rinforzo[1] - BATTAGLIA.rinforzo[0])) }); continue; }
    s.stormo[k++] = a;
  }
  s.stormo.length = k;
  contraereaBattaglia(s);
  if (s.nGregari) { zeriControGregari(s); contaGregari(s); }   // (B2) gli Zero sparano ai gregari; quanti ne restano
}

// un'incursione: i bombardieri in pattuglie di tre a V (capo davanti, gregari dietro ai lati), le pattuglie a cuneo
// dietro la prima; la scorta di Zero un po' sopra, ai lati e dietro. Tutti partono dalla base nemica verso Eastern
// Island; ogni bombardiere tiene il suo posto nella formazione anche sopra l'obiettivo (così le bombe cadono a tappeto).
// Abbattuti non tornano (non sono rinforzi della battaglia); chi sopravvive torna a casa e sparisce sopra la sua base.
function incursione(s) {
  const B = BATTAGLIA, base = s.terreno.base;
  s.prossimaIncursione = s.passo + B.traIncursioni[0] + Math.floor(casuale(s) * (B.traIncursioni[1] - B.traIncursioni[0]));
  s.incursioni++;
  const vx = base.versoMidwayX, vz = base.versoMidwayZ;
  const x0 = base.cx + vx * 900, z0 = base.cz + vz * 900, obiettivo = Math.floor(casuale(s) * 6);
  formazione(s, x0, z0, vx, vz, B.bombardieri, B.scorta, obiettivo);
  s.eventi.push('incursione');
}

// la formazione di un'incursione: `nb` bombardieri e `ns` caccia di scorta, il capo in (x0, z0), la rotta (vx, vz).
// Restituisce gli aerei creati (le missioni li segnano come loro)
function formazione(s, x0, z0, vx, vz, nb, ns, obiettivo, quota = BATTAGLIA.quotaIncursione, serrata = 1) {
  const B = BATTAGLIA, primo = s.prossimoStormo, nuovi = [];
  for (let i = 0; i < nb + ns; i++) {
    const bomb = i < nb, j = bomb ? i : i - nb;
    let dietro, lato, su;
    if (bomb) {
      const v = Math.floor(j / 3), k = j % 3;                    // pattuglia v, posto k (0 capo, 1 destra, 2 sinistra)
      const fila = Math.ceil(v / 2), parte = v === 0 ? 0 : (v & 1 ? 1 : -1);
      dietro = (fila * 150 + (k ? 35 : 0)) * serrata; lato = (parte * fila * 140 + (k === 1 ? 40 : k === 2 ? -40 : 0)) * serrata;
      su = (v % 3) * 18 - (k ? 6 : 0);
    } else {
      // scorta: metà ai due lati del cuneo, metà sopra e dietro
      const lati = j < ns / 2;
      dietro = lati ? 150 + (j % 5) * 200 : 300 + (j % 5) * 220;
      lato = lati ? (j & 1 ? 1 : -1) * (900 + (j % 3) * 120) : ((j % 4) - 1.5) * 260;
      su = lati ? 120 : 260 + (j % 3) * 40;
    }
    const x = x0 - vx * dietro - vz * lato, z = z0 - vz * dietro + vx * lato;
    const a = nuovoAereo(s, GIAPPONE, bomb ? 5 : 0, bomb ? 1 : 0, x, quota + su, z, vx, vz);
    a.incursione = 1; a.obiettivo = obiettivo;
    // il posto nella formazione, rispetto al capo, negli assi della rotta (avanti = verso Midway)
    a.dietro = dietro; a.fianco = lato; a.capo = primo;
    if (bomb) { a.quota = quota + su; a.bombe = B.bombe; a.vel = 72; }
    s.stormo.push(a);
    nuovi.push(a);
  }
  return nuovi;
}

// ---- gli eventi delle missioni (missioni.js), tutti dentro o attorno all'arena del dogfight ----
// gli obiettivi delle incursioni delle missioni: quelli di Eastern Island e di Sand Island che stanno dentro l'arena
// della missione (entro 0,9 del raggio, e ad almeno 400 m dal centro, così la rotta d'entrata ha un verso). Ogni
// missione ha la sua zona (6/12 pom., missioni.js): nell'arena della laguna sono 0, 3, 5 e 7, come prima
function obiettiviMissione(A) {
  const r2 = (A.raggio * 0.9) * (A.raggio * 0.9), l = [];
  for (let i = 0; i < OBIETTIVI.length; i++) {
    const dx = OBIETTIVI[i][0] - A.cx, dz = OBIETTIVI[i][1] - A.cz, d2 = dx * dx + dz * dz;
    if (d2 <= r2 && d2 >= 160000) l.push(i);
  }
  return l.length ? l : [0, 3, 5, 7];
}
// un punto a caso sul cerchio unitario, senza trigonometria (come in sorvolo)
function versoCaso(s) {
  let vx = 0, vz = 0, l = 0;
  for (let k = 0; k < 8 && l < 0.04; k++) { vx = casuale(s) * 2 - 1; vz = casuale(s) * 2 - 1; l = vx * vx + vz * vz; if (l > 1) l = 0; }
  if (l < 0.04) { vx = 1; vz = 0; l = 1; }
  l = Math.sqrt(l);
  return [vx / l, vz / l];
}

// Un'incursione di una missione: la formazione entra dal lato dell'arena opposto all'obiettivo (girata fino a ±30°),
// attraversa la laguna (circa un minuto dentro l'arena prima di arrivare sulle piste), sgancia e prosegue dritta
// fino a uscire. o: { bombardieri, scorta }
export function incursioneMissione(s, o) {
  const A = s.arena, lista = obiettiviMissione(A), obiettivo = lista[Math.floor(casuale(s) * lista.length)];
  const T = o.nave ? [PORTAEREI.x, PORTAEREI.z] : OBIETTIVI[obiettivo];   // (42) 'nave': la meta è la portaerei amica
  let dx = T[0] - A.cx, dz = T[1] - A.cz;
  const l = Math.sqrt(dx * dx + dz * dz) || 1;
  dx /= l; dz /= l;
  const g = (casuale(s) * 2 - 1) * 0.55;          // di quanto si gira la rotta (di lato)
  let vx = dx - dz * g, vz = dz + dx * g;
  const lv = Math.sqrt(vx * vx + vz * vz);
  vx /= lv; vz /= lv;
  const x0 = T[0] - vx * 4400, z0 = T[1] - vz * 4400;
  const nuovi = formazione(s, x0, z0, vx, vz, o.bombardieri, o.scorta, obiettivo, o.quota, o.serrata);   // (42) quota e serrata: bombardieri in alto e stretti
  for (const a of nuovi) { a.missione = 1; a.mvx = vx; a.mvz = vz; a.casaX = T[0] + vx * 4500; a.casaZ = T[1] + vz * 4500; if (o.nave && a.ruolo === 1) a.nave = 1; }
  s.incursioni++;
  s.eventi.push('incursione');
}

// Caccia alle Fortezze: `n` Zero entrano dal bordo dell'arena, da un lato a caso, e inseguono i B-17 da scortare
// (scegliBersaglio sceglie il blu più vicino). Non tornano come rinforzi. o: { n }
export function cacciaMissione(s, o) {
  const A = s.arena, [ux, uz] = versoCaso(s);
  for (let k = 0; k < o.n; k++) {
    const lato = (k - (o.n - 1) / 2) * 120, r = A.raggio + 300;
    const x = A.cx + ux * r - uz * lato, z = A.cz + uz * r + ux * lato;
    const a = nuovoAereo(s, GIAPPONE, 0, 0, x, 1500 + casuale(s) * 200, z, -ux, -uz);
    a.missione = 1; a.cacciatore = 1; a.precisione = BATTAGLIA.missioni.precisione;
    s.stormo.push(a);
  }
  s.eventi.push('cacciatori');
}

// I B-17 da scortare: una V di tre che gira sopra la laguna (raggio 1300 m, 1400 m di quota) per `durata` secondi,
// poi esce dritta. Ognuno ha il suo cerchio (il capo al centro della V, i gregari 55 m dentro e fuori) e la velocità
// in proporzione, così la V resta com'è. o: { durata }
export function scortaMissione(s, o) {
  const A = s.arena, [ux, uz] = versoCaso(s), R = 1300, V = 75;
  // (regole 95) `o.n`: quanti aerei da scortare (di base 3, una V); oltre i tre, una seconda V più indietro
  for (let k = 0; k < (o.n || 3); k++) {
    const r = R + (k % 3 === 1 ? 55 : k % 3 === 2 ? -55 : 0), dietro = (k % 3 ? 45 : 0) + 100 * Math.floor(k / 3);
    // tangente al cerchio nel verso del giro (−uz, ux): i gregari stanno 45 m indietro lungo la tangente
    const x = A.cx + ux * r + uz * dietro, z = A.cz + uz * r - ux * dietro;
    const a = nuovoAereo(s, USA, 7, 1, x, 1400 - (k ? 15 : 0), z, -uz, ux);
    a.missione = 1; a.scorta = 1; a.raggioScorta = r; a.velScorta = V * r / R; a.vel = a.velScorta;
    a.quota = 1400 - (k ? 15 : 0); a.fine = s.passo + o.durata * 60;
    a.salute = a.saluteMax = BATTAGLIA.saluteB17; a.scudo = a.scudoMax = 0;
    s.stormo.push(a);
  }
  s.eventi.push('scorta');
}

// ---- il contrattacco dei B-17 sulla flotta nemica ----
// le navi nemiche ancora a galla, le più grandi per prime (portaerei, incrociatori, poi il resto); la flottiglia delle
// portaerei prima del convoglio
function naviBersaglio(s) {
  const l = [];
  for (const n of s.navi) if (n.vivo && n.squadra === GIAPPONE) l.push(n);
  l.sort((a, b) => (a.flottiglia - b.flottiglia) || (a.tipo === 3 ? 1.5 : a.tipo) - (b.tipo === 3 ? 1.5 : b.tipo) || 0);
  return l;
}

function contrattacco(s) {
  const B = BATTAGLIA;
  s.prossimoContrattacco = s.passo + B.traContrattacchi[0] + Math.floor(casuale(s) * (B.traContrattacchi[1] - B.traContrattacchi[0]));
  const navi = naviBersaglio(s);
  if (!navi.length) return;
  s.contrattacchi++;
  // la rotta: dalla pista verso la prima nave (serve solo a mettere in fila la formazione al decollo)
  const n0 = navi[0], dx = n0.x - PISTA_B17[0], dz = n0.z - PISTA_B17[1], l = Math.sqrt(dx * dx + dz * dz) || 1;
  const vx = dx / l, vz = dz / l;
  for (let j = 0; j < B.b17; j++) {
    const v = Math.floor(j / 3), k = j % 3;
    const dietro = v * 260 + (k ? 45 : 0), lato = (v === 1 ? -320 : v === 2 ? 320 : 0) + (k === 1 ? 55 : k === 2 ? -55 : 0);
    const x = PISTA_B17[0] - vx * dietro - vz * lato, z = PISTA_B17[1] - vz * dietro + vx * lato;
    const a = nuovoAereo(s, USA, 7, 1, x, 500 + v * 30, z, vx, vz);
    a.contro = 1; a.pattuglia = v; a.fianco = k === 1 ? 55 : k === 2 ? -55 : 0; a.dietro = k ? 45 : 0;
    a.quota = B.quotaB17 + v * 40 - (k ? 15 : 0); a.bombe = B.bombeB17; a.vel = 75;
    a.salute = a.saluteMax = B.saluteB17; a.scudo = a.scudoMax = 0;
    s.stormo.push(a);
  }
  s.eventi.push('contrattacco');
}

// ---- i B-17 di passaggio sopra l'arena del dogfight ----
// una V di tre entra a `raggio` metri dal centro dell'arena da una direzione a caso, passa a `scarto` metri dal centro
// e esce dall'altra parte; ognuno vola dritto verso il suo punto d'uscita (spostato del suo posto nella V), così la
// formazione resta com'è partita
function sorvolo(s) {
  const V = BATTAGLIA.sorvolo, A = s.arena;
  s.prossimoSorvolo = s.passo + V.tra[0] + Math.floor(casuale(s) * (V.tra[1] - V.tra[0]));
  s.sorvoli++;
  // direzione di marcia (vx, vz) con un angolo a caso: senza trigonometria, un punto a caso sul cerchio unitario
  let vx = 0, vz = 0, l = 0;
  for (let k = 0; k < 8 && l < 0.04; k++) { vx = casuale(s) * 2 - 1; vz = casuale(s) * 2 - 1; l = vx * vx + vz * vz; if (l > 1) l = 0; }
  if (l < 0.04) { vx = 1; vz = 0; l = 1; }
  l = Math.sqrt(l); vx /= l; vz /= l;
  const scarto = (casuale(s) * 2 - 1) * V.scarto;
  // il capo: entra dietro al centro, esce davanti; il lato (−vz, vx) sposta la linea dal centro
  const ex = A.cx - vx * V.raggio - vz * scarto, ez = A.cz - vz * V.raggio + vx * scarto;
  const ux = A.cx + vx * V.raggio - vz * scarto, uz = A.cz + vz * V.raggio + vx * scarto;
  for (let k = 0; k < 3; k++) {
    const dietro = k ? 50 : 0, lato = k === 1 ? 55 : k === 2 ? -55 : 0;
    const x = ex - vx * dietro - vz * lato, z = ez - vz * dietro + vx * lato;
    const a = nuovoAereo(s, USA, 7, 1, x, V.quota - (k ? 15 : 0), z, vx, vz);
    a.sorvolo = 1; a.quota = V.quota - (k ? 15 : 0); a.vel = V.vel;
    a.tx = ux - vx * dietro - vz * lato; a.tz = uz - vz * dietro + vx * lato;
    a.salute = a.saluteMax = BATTAGLIA.saluteB17; a.scudo = a.scudoMax = 0;
    s.stormo.push(a);
  }
  s.eventi.push('sorvolo');
}

// (SURVIVAL, regole 91) il ricognitore nemico: un solo aereo giapponese attraversa la laguna di lato in lato (come i B-17 di passaggio),
// a 700 m; abbatterlo prima che esca è l'obiettivo bonus dell'ondata. Ritorna l'id
export function ricognitoreMissione(s) {
  const A = s.arena, [vx, vz] = versoCaso(s), scarto = (casuale(s) * 2 - 1) * 600, R = A.raggio + 400;
  const ex = A.cx - vx * R - vz * scarto, ez = A.cz - vz * R + vx * scarto, ux = A.cx + vx * (A.raggio + 1600) - vz * scarto, uz = A.cz + vz * (A.raggio + 1600) + vx * scarto;
  const a = nuovoAereo(s, GIAPPONE, 1, 1, ex, 700, ez, vx, vz);
  a.sorvolo = 1; a.ricogn = 1; a.missione = 1; a.quota = 700; a.vel = 80; a.tx = ux; a.tz = uz;
  a.salute = a.saluteMax = 90; a.scudo = a.scudoMax = 0;
  s.stormo.push(a);
  return a.id;
}

// un B-17: sale in quota verso la nave della sua pattuglia (dove sarà quando arrivano le bombe), sopra sgancia la
// fila di bombe, poi torna a Midway ed esce dalla battaglia
function pilotaB17(s, a, D) {
  const B = BATTAGLIA;
  let tx = PISTA_B17[0], tz = PISTA_B17[1];
  if (!a.aCasa) {
    const navi = naviBersaglio(s);
    if (!navi.length) a.aCasa = 1;
    else {
      const n = navi[a.pattuglia % navi.length], k = B.cadutaBomba;
      // il punto di mira: dove sarà la nave tra cadutaBomba passi, spostato del posto nella pattuglia
      const mx = n.x + (n.x - n.ox) * k, mz = n.z + (n.z - n.oz) * k;
      const ddx = mx - a.x, ddz = mz - a.z, dl = Math.sqrt(ddx * ddx + ddz * ddz) || 1, ux = ddx / dl, uz = ddz / dl;
      tx = mx - uz * a.fianco - ux * a.dietro; tz = mz + ux * a.fianco - uz * a.dietro;
    }
  }
  const dx = tx - a.x, dz = tz - a.z, dO = Math.sqrt(dx * dx + dz * dz) || 1;
  D[0] = dx / dO; D[2] = dz / dO; D[1] = (a.quota - a.y) / 300;
  if (a.aCasa) { if (dO < 600) a.via = 1; return 75; }
  if ((dO < 100 || a.sganciate) && s.passo >= a.prossimo) {
    // la bomba arriva in mare cadutaBomba passi dopo, sotto il punto di sgancio (più o meno: dall'alto si sbaglia)
    const px = a.x + (casuale(s) - 0.5) * 2 * B.sparsoBomba, pz = a.z + (casuale(s) - 0.5) * 2 * B.sparsoBomba;
    s.cadute.push({ x: px, z: pz, quando: s.passo + B.cadutaBomba });
    a.sganciate = (a.sganciate || 0) + 1; a.prossimo = s.passo + 20;
    if (a.sganciate >= a.bombe) a.aCasa = 1;
  }
  return 75;
}

// le bombe dei B-17 che arrivano in mare: sullo scafo di una nave nemica danno ed esplosione, altrimenti una colonna
// d'acqua. La nave finita affonda (non conta per il giocatore: l'hanno affondata i B-17)
function bombeInMare(s) {
  if (!s.cadute.length) return;
  let k = 0;
  for (const c of s.cadute) {
    if (s.passo < c.quando) { s.cadute[k++] = c; continue; }
    let presa = null;
    for (const n of s.navi) {
      if (!n.vivo || n.squadra !== GIAPPONE) continue;
      const ox = c.x - n.x, oz = c.z - n.z, L = TIPI_NAVE[n.tipo].lungo / 2;
      const lungo = ox * n.fx + oz * n.fz, lato = ox * n.fz - oz * n.fx;
      if (lungo >= -L && lungo <= L && lato >= -L * 0.12 && lato <= L * 0.12) { presa = n; break; }
    }
    if (presa) {
      presa.danni += 4; s.colpiB17++;
      danneggia(presa, BATTAGLIA.dannoBomba);
      s.lampi.push({ tipo: 'bombaNave', x: c.x, y: 10, z: c.z });
      if (presa.salute <= 0) affonda(s, presa, true);
    } else s.lampi.push({ tipo: 'bombaMare', x: c.x, y: 0, z: c.z });
  }
  s.cadute.length = k;
}

// il capo dell'incursione (il primo bombardiere ancora in volo), o null
function capoIncursione(s, a) {
  let capo = null;
  for (const b of s.stormo) if (b.vivo && b.incursione && b.ruolo === 1 && b.capo === a.capo) { if (!capo || b.id < capo.id) capo = b; }
  return capo;
}

// il nemico più vicino (aerei della battaglia, della squadra opposta), entro 3,5 km: risponde con il suo id
function scegliBersaglio(s, a) {
  let meglio = -1, dm = 3500 * 3500;
  for (const b of s.stormo) {
    if (!b.vivo || b.squadra === a.squadra) continue;
    // i caccia blu preferiscono i bombardieri (sono loro che fanno danni), i rossi i caccia blu
    const dx = b.x - a.x, dy = b.y - a.y, dz = b.z - a.z;
    const d = (dx * dx + dy * dy + dz * dz) * (a.squadra === USA && b.ruolo === 1 ? 0.6 : b.contro ? 2.5 : 1);
    if (d < dm) { dm = d; meglio = b.id; }
  }
  return meglio;
}

// il nemico più vicino della squadra indicata, entro `raggio` metri (o null)
function piuVicino(s, a, squadra, raggio) {
  let z = null, dm = raggio * raggio;
  for (const b of s.stormo) {
    if (!b.vivo || b.squadra !== squadra) continue;
    const ex = b.x - a.x, ey = b.y - a.y, ez = b.z - a.z, d2 = ex * ex + ey * ey + ez * ez;
    if (d2 < dm) { dm = d2; z = b; }
  }
  return z;
}

// La difesa dei bombardieri (16/12, Davide: «si difendano in modo credibile»): ogni 20 passi si cerca l'attaccante più
// vicino al baricentro della formazione (il giocatore pesa 0,8 sulla distanza: è lui il pericolo). Entro `raggio` la
// formazione si stringe (a.stretta sale piano verso 1) e il fuoco incrociato si concentra su di lui: i cannoni sparano a
// quell'aereo e i mitraglieri al giocatore solo se è lui l'attaccante (o è già a 250 m). id -1 = il giocatore.
function minacciaFormazione(s) {
  const D = BATTAGLIA.difesa;
  if (s.difesa && s.passo - s.difesa.passo < 20) return s.difesa;
  const r = s.difesa = { passo: s.passo, stringi: 0, id: -2 };
  let cx = 0, cy = 0, cz = 0, n = 0;
  for (const b of s.stormo) if (b.vivo && b.squadra === GIAPPONE && b.ruolo === 1 && b.incursione && !b.aCasa) { cx += b.x; cy += b.y; cz += b.z; n++; }
  if (!n) return r;
  cx /= n; cy /= n; cz /= n;
  let dm = D.raggio * D.raggio;
  if (s.pos && s.passo >= s.fermoFino) {
    const dx = s.pos[0] - cx, dy = s.pos[1] - cy, dz = s.pos[2] - cz, d2 = (dx * dx + dy * dy + dz * dz) * D.giocatore * D.giocatore;
    if (d2 < dm) { dm = d2; r.id = -1; }
  }
  for (const b of s.stormo) {
    if (!b.vivo || b.squadra !== USA) continue;
    const dx = b.x - cx, dy = b.y - cy, dz = b.z - cz, d2 = dx * dx + dy * dy + dz * dz;
    if (d2 < dm) { dm = d2; r.id = b.id; }
  }
  r.stringi = r.id !== -2 ? 1 : 0;
  // (16/12) se l'attaccante è il giocatore, le due scorte più vicine a lui rompono per intercettarlo (r.int: gli id)
  if (r.id === -1) {
    const sc = [];
    for (const b of s.stormo) {
      if (!b.vivo || b.squadra !== GIAPPONE || b.ruolo !== 0 || !b.incursione || b.aCasa) continue;
      const dx = b.x - s.pos[0], dy = b.y - s.pos[1], dz = b.z - s.pos[2];
      sc.push([dx * dx + dy * dy + dz * dz, b.id]);
    }
    sc.sort((p, q) => p[0] - q[0]);
    r.int = sc.slice(0, D.intercettori).map(e => e[1]);
    if (r.int.length && s.passo >= (s.scortaFino | 0)) { s.scortaFino = s.passo + 1500; s.eventi.push('scortaRompe'); }
  }
  return r;
}

// (126, 18/12) I mitraglieri dei bombardieri della battaglia, nemici e amici, gregari compresi (Davide: «sparano in direzione avversaria
// se sono vicini»). Ogni posto del modello (torretta, coda, finestrini: sim/mitraglieri.js, POSTI) guarda l'aereo avversario più vicino
// che entra nel suo settore, entro la portata, e ogni `cadenzaMitraglieri` passi (sfasati per posto e per aereo) gli lancia una raffica
// dal suo punto vero (un lampo `raffica` con la bocca accesa) che lo colpisce a probabilità, come i duelli dei caccia della battaglia.
// Prima c'erano i due cannoni in coda del solo G3M e una raffica ogni 24 passi dei B-17, tutti a 360°: ora dal muso un bombardiere non
// ha armi e dalla coda ne ha tre. I gregari bombardieri (TBF, SBD, G4M del giocatore) sparano anche agli Zero di nemici.js.
// Contro il giocatore sparano i colpi veri di `mitraglieri`.
const _pm = { x: 0, y: 0, z: 0, ax: 0, ay: 0, az: 1 };
export function mitraglieriIA(s, a) {
  const posti = POSTI[MODELLI_BATTAGLIA[a.m]];
  if (!posti || a.sorvolo || (a.cv && a.cv.terra)) return;   // i B-17 di passaggio non combattono; a terra nemmeno
  const B = BATTAGLIA, nemica = a.squadra === GIAPPONE ? USA : GIAPPONE;
  const prob = a.scorta ? B.missioni.mitraglieri : a.contro ? B.probabilitaB17 : B.probabilitaG3M;
  for (let i = 0; i < posti.length; i++) {
    if ((s.passo + a.id + i * 5) % B.cadenzaMitraglieri) continue;
    const P = posti[i], m = postoNelMondo(a, P, _pm);
    const zero = a.gregario ? bersaglioDelPosto(s.zeri, -1, m, P) : null;
    let z = zero;
    if (!z && a.squadra === GIAPPONE && a.incursione) {
      // fuoco incrociato (16/12): i posti dell'incursione sparano all'attaccante della formazione, anche un po' più lontano di
      // `portata`, se è nel loro settore; altrimenti a chi è più vicino
      const f = minacciaFormazione(s);
      if (f.id >= 0) for (const b of s.stormo) if (b.id === f.id) { z = bersaglioDelPosto([b], nemica, m, P, B.difesa.portataAiuto); break; }
    }
    if (!z) z = bersaglioDelPosto(s.stormo, nemica, m, P);
    if (!z) continue;
    const ex = z.x - m.x, ey = z.y - m.y, ez = z.z - m.z, l = Math.sqrt(ex * ex + ey * ey + ez * ez) || 1;
    s.lampi.push({ tipo: 'raffica', x: m.x + ex / l * 1.5, y: m.y + ey / l * 1.5, z: m.z + ez / l * 1.5, fx: ex / l, fy: ey / l, fz: ez / l, sq: a.squadra, bocca: 1 });
    if (casuale(s) < prob) { if (zero) ferisciZero(s, zero, a); else ferisciAereo(s, z, B.danno, z.x, z.y, z.z); }
  }
}

// I mitraglieri dei bombardieri giapponesi (2/12, Davide: «i bombardieri nemici non sparano contro il giocatore quando
// si avvicina eppure hanno le mitragliatrici per farlo quindi lo devono fare»). Col giocatore entro la portata e non
// davanti al muso sparano raffiche corte di traccianti veri, con l'anticipo e la caduta come gli Zero: fanno il danno
// del livello, e nel facile la salute non scende sotto il 40% (vedi ferisci in nemici.js). Non nella tregua iniziale,
// non mentre il giocatore è giù. Un G3M in un cuneo di dodici è un vespaio: ci si avvicina dal muso o non troppo.
export function mitraglieri(s, a) {
  const M = BATTAGLIA.mitraglieri;
  if (s.passo < (a.mitraPausa || 0) || s.passo < NEMICI.tregua || s.passo < s.fermoFino || (s.passo + a.id) % M.cadenza) return;
  const posti = POSTI[MODELLI_BATTAGLIA[a.m]];
  if (!posti) return;
  const dx = s.pos[0] - a.x, dy = s.pos[1] - a.y, dz = s.pos[2] - a.z, d2 = dx * dx + dy * dy + dz * dz;
  if (d2 > M.portata * M.portata) { a.mitraColpi = 0; return; }
  const dc = Math.sqrt(d2) || 1;
  // fuoco incrociato: se l'attaccante più vicino alla formazione è un altro aereo, il giocatore (se non è già addosso) non è il bersaglio
  if (minacciaFormazione(s).id >= 0 && dc > BATTAGLIA.difesa.vicino) return;
  // (126) spara il posto che ha il giocatore nel suo settore, da dove sta il posto: davanti al muso non c'è nessuno che possa
  const c = postoCheCopre(a, posti, s.pos[0], s.pos[1], s.pos[2]);
  if (!c) return;
  // gli angoli di tiro (taratura 16/12): da dietro e allo stesso livello (la coda e le torrette) sparano meglio e fanno
  // più male; dall'alto (più di ~20° sopra) l'angolo si chiude e metà delle raffiche non parte
  const cm = (a.fx * dx + a.fy * dy + a.fz * dz) / dc;      // coseno tra il muso e il giocatore: 1 davanti, -1 dietro
  const dif = BATTAGLIA.difesa, coda = cm < dif.codaCos && Math.abs(dy / dc) < dif.codaQuota;
  if (dy / dc > dif.altoSen && casuale(s) < dif.altoSalta) return;
  const ex = s.pos[0] - c.m.x, ey = s.pos[1] - c.m.y, ez = s.pos[2] - c.m.z, d = Math.sqrt(ex * ex + ey * ey + ez * ez) || 1;
  // dove sarà il giocatore quando arriva il colpo, un po' più in alto per la caduta (metà di g·t²)
  const t = d / M.vel, v = s.vel;
  const px = ex + s.dir[0] * v * t, py = ey + s.dir[1] * v * t + 4.9 * t * t, pz = ez + s.dir[2] * v * t;
  const l = Math.sqrt(px * px + py * py + pz * pz) || 1;
  spara(s, c.m.x + ex / d * 1.5, c.m.y + ey / d * 1.5, c.m.z + ez / d * 1.5, px / l, py / l, pz / l, M.vel, livello(s).dispersione * M.dispersione * (coda ? dif.codaDisp : 1), M.vita, livello(s).danno * (coda ? dif.codaDanno : 1), 0);
  s.eventi.push('sparoNemico');
  a.mitraColpi = (a.mitraColpi || 0) + 1;
  if (a.mitraColpi >= M.raffica) { a.mitraColpi = 0; a.mitraPausa = s.passo + M.pausa + Math.floor(casuale(s) * 40); }
}

function pilota(s, a) {
  const B = BATTAGLIA, dt = 1 / 60, D = _D;
  // (119) il cervello: sente (quota, velocità, benzina, munizioni, salute), decide l'intento e ne ricava carrello, flap e manetta.
  // Chi è a terra (corsa di decollo o di atterraggio) è guidato per intero da lui
  const cv = osserva(s, a);
  if (cv.terra) { passoTerra(s, a); return; }
  // i bombardieri e le scorte che tornano dall'incursione e i B-17 atterrano alla loro base, se ne hanno una a portata
  // (le missioni no: la loro taratura conta sul momento in cui escono di scena)
  if (a.aCasa && !cv.guida && (a.incursione || a.contro) && !a.missione) rientra(s, a, 9000);
  if (a.ruolo === 1 && a.squadra === GIAPPONE && !cv.guida) mitraglieri(s, a);
  if ((s.passo + a.id) % 30 === 0 && a.ruolo === 0) a.bersaglio = scegliBersaglio(s, a);
  let b = null;
  if (a.bersaglio >= 0) for (const x of s.stormo) if (x.id === a.bersaglio) { b = x; break; }
  let vVoluta = B.vel[a.ruolo], dist = 0, allineato = 0;
  if (cv.guida) {
    // (119) rientro, circuito, atterraggio e decollo: la direzione e la velocità le decide il cervello (cervello.js)
    vVoluta = guida(s, a, D);
    if (a.via || cv.terra) return;
  } else if (a.contro) {
    vVoluta = pilotaB17(s, a, D);
    if (a.via) return;
  } else if (a.sorvolo) {
    // di passaggio: dritto al punto d'uscita, alla sua quota; arrivato, esce dalla partita
    const dx = a.tx - a.x, dz = a.tz - a.z, dO = Math.sqrt(dx * dx + dz * dz) || 1;
    if (dO < 300) { a.via = 1; return; }
    D[0] = dx / dO; D[2] = dz / dO; D[1] = (a.quota - a.y) / 300;
    vVoluta = a.ricogn ? 80 : BATTAGLIA.sorvolo.vel;
  } else if (a.scorta) {
    // B-17 da scortare (missioni): in cerchio sopra la laguna finché dura la scorta (tangente al cerchio più una
    // correzione verso il suo raggio), poi dritto fuori dall'arena, dove esce dalla partita. I mitraglieri (mitraglieriIA) sparano agli Zero
    const A = s.arena, rx = a.x - A.cx, rz = a.z - A.cz, r = Math.sqrt(rx * rx + rz * rz) || 1;
    if (s.passo >= a.fine) {
      if (r > A.raggio + 1800) { a.via = 1; return; }
      D[0] = a.fx; D[2] = a.fz;
    } else {
      const ux = rx / r, uz = rz / r, k = clamp((a.raggioScorta - r) / 150, -1, 1);
      D[0] = -uz + ux * k; D[2] = ux + uz * k;
    }
    D[1] = (a.quota - a.y) / 300;
    vVoluta = a.velScorta;
  } else if (a.siluro) {
    vVoluta = pilotaSiluro(s, a, D);
    if (a.via) return;
  } else if (a.picchia) {
    vVoluta = pilotaPicchiata(s, a, D);
    if (a.via) return;
  } else if (a.ruolo === 1 && a.incursione) {
    // bombardiere dell'incursione: verso l'obiettivo tenendo il suo posto nella formazione (spostato di lato come nel
    // cuneo, ristretto un po'); sopra sgancia una bomba ogni mezzo secondo, finite le bombe torna alla sua base.
    // Un caccia americano che lo ingaggia rompe la formazione (ognuno va all'obiettivo per conto suo); colpito, scarta
    // di lato a zig-zag. I mitraglieri (mitraglieriIA) sparano ai caccia americani vicini.
    const base = s.terreno.base, tornava = a.aCasa;
    // (missioni) la rotta e il punto d'uscita sono quelli dell'incursione della missione, non della base nemica
    const o = metaDi(a), vx = a.mvx ?? base.versoMidwayX, vz = a.mvz ?? base.versoMidwayZ;
    // formazione che si stringe all'arrivo dell'attaccante; il bombardiere colpito esce dalla formazione (D.virata passi di
    // virata di lato in discesa, poi all'obiettivo da solo, più lento)
    const DF = B.difesa, m = minacciaFormazione(s);
    a.stretta = (a.stretta || 0) + ((a.aCasa || s.scuola ? 0 : m.stringi) - (a.stretta || 0)) * DF.stretta;
    if (a.colpitoAl >= 0 && !a.esce && !a.aCasa && !s.scuola) { a.esce = s.passo + 1; }
    const esce = a.esce && !a.aCasa, virata = esce && s.passo - a.esce < DF.virata;
    const sciolta = s.passo < a.sciolta || esce, colpito = a.colpitoAl >= 0 && s.passo - a.colpitoAl < 60 && !a.aCasa;
    const kf = 0.45 - (0.45 - DF.fianco) * a.stretta, kd = 0.2 - (0.2 - DF.dietro) * a.stretta;
    let tx, tz;
    if (a.aCasa) { tx = (a.casaX ?? base.cx) + vz * a.fianco; tz = (a.casaZ ?? base.cz) - vx * a.fianco; }
    else if (sciolta) { tx = o[0]; tz = o[1]; }
    else { tx = o[0] - vz * a.fianco * kf - vx * a.dietro * kd; tz = o[1] + vx * a.fianco * kf - vz * a.dietro * kd; }
    const dx = tx - a.x, dz = tz - a.z, dO = Math.sqrt(dx * dx + dz * dz) || 1;
    D[0] = dx / dO; D[2] = dz / dO; D[1] = (a.quota - a.y) / 300;
    if (virata) {
      // esce di lato (verso il suo lato della formazione) scendendo, poi punta all'obiettivo da solo
      const hx = D[0], hz = D[2];
      D[0] = hx - hz * a.lato * 0.9; D[2] = hz + hx * a.lato * 0.9; D[1] = a.y > 250 ? -0.12 : 0;
    } else if (colpito) {
      // lo scarto: di lato, da un verso e poi dall'altro ogni B.scarto passi (si parte dal lato dell'aereo)
      const sg = (Math.floor((s.passo - a.colpitoAl) / B.scarto) % 2 ? -1 : 1) * a.lato;
      const hx = D[0], hz = D[2];
      D[0] = hx - hz * sg * 0.9; D[2] = hz + hx * sg * 0.9;
    }
    vVoluta = esce ? DF.velUscita : 72;
    if (!a.aCasa && (dO < 110 || (a.sganciate && s.passo >= a.prossimo))) {
      if (s.passo >= a.prossimo) {
        sgancia(s, a, a.x, a.z);
        a.sganciate = (a.sganciate || 0) + 1; a.prossimo = s.passo + 33;   // una bomba ogni mezzo secondo (circa 36 m)
        if (a.sganciate >= a.bombe) a.aCasa = 1;
      }
    }
    if (tornava && dO < 500) { a.via = 1; return; }   // arrivato: atterra alla sua base (esce dalla battaglia)
  } else if (a.ruolo === 0 && a.incursione && !a.aCasa && s.passo >= NEMICI.tregua && s.passo >= s.fermoFino && (minacciaFormazione(s).int || []).includes(a.id)) {
    // (16/12) scorta che rompe per intercettare il giocatore: dritta su di lui con l'anticipo, e da 450 m spara raffiche vere
    const dx = s.pos[0] - a.x, dy = s.pos[1] - a.y, dz = s.pos[2] - a.z;
    dist = Math.sqrt(dx * dx + dy * dy + dz * dz) || 1;
    const t = dist < 700 ? dist / NEMICI.velColpoZero : dist / 140;
    D[0] = dx + s.dir[0] * s.vel * t; D[1] = dy + s.dir[1] * s.vel * t + 4.9 * t * t; D[2] = dz + s.dir[2] * s.vel * t;
    allineato = (a.fx * dx + a.fy * dy + a.fz * dz) / dist;
    if (dist < 60 && allineato > 0.4) D[1] += 50 * a.lato;     // non lo sperona
    vVoluta = dist > 800 ? B.vel[0] * 1.2 : B.vel[0];
    if (dist < 450 && allineato > NEMICI.mira && s.passo >= (a.mitraPausa || 0)) {
      if ((s.passo + a.id) % NEMICI.cadenzaZero === 0) {
        spara(s, a.x + a.fx * 5, a.y + a.fy * 5, a.z + a.fz * 5, a.fx, a.fy, a.fz, NEMICI.velColpoZero, livello(s).dispersione, NEMICI.vitaColpoZero, livello(s).danno, 0);
        s.eventi.push('sparoNemico');
        a.mitraColpi = (a.mitraColpi || 0) + 1;
        if (a.mitraColpi >= livello(s).raffica / NEMICI.cadenzaZero) { a.mitraColpi = 0; a.mitraPausa = s.passo + NEMICI.pausaRaffica; }
      }
    }
  } else if (a.ruolo === 0 && a.incursione && !(b && b.vivo && b.y > 150)) {
    // scorta: senza un caccia americano da inseguire resta al suo posto intorno al capo dei bombardieri
    const capo = a.aCasa ? null : capoIncursione(s, a);
    if (!capo) {
      // bombardieri finiti: la scorta torna a casa anche lei
      a.aCasa = 1;
      const base = s.terreno.base, dx = (a.casaX ?? base.cx) - a.x, dz = (a.casaZ ?? base.cz) - a.z, dO = Math.sqrt(dx * dx + dz * dz) || 1;
      D[0] = dx / dO; D[2] = dz / dO; D[1] = (800 - a.y) / 400;
      if (dO < 600) { a.via = 1; return; }
    } else {
      const vx = capo.fx, vz = capo.fz;
      const tx = capo.x - vx * (a.dietro - 150) - vz * a.fianco + vx * 120, tz = capo.z - vz * (a.dietro - 150) + vx * a.fianco + vz * 120;
      const ty = capo.y + (a.y > capo.y + 600 ? 0 : 200);
      D[0] = tx - a.x; D[1] = (ty - a.y) * 0.6; D[2] = tz - a.z;
      const dd = Math.sqrt(D[0] * D[0] + D[2] * D[2]);
      vVoluta = dd > 300 ? 100 : capo.vel + 2;
      if (dd < 40) { D[0] = vx; D[2] = vz; D[1] = 0; }
    }
  } else if (a.ruolo === 1) {
    // bombardiere: dritto sull'obiettivo, basso; sopra l'obiettivo sgancia e passa al prossimo
    const o = OBIETTIVI[a.obiettivo];
    const dx = o[0] - a.x, dz = o[1] - a.z, dO = Math.sqrt(dx * dx + dz * dz) || 1;
    D[0] = dx / dO; D[2] = dz / dO; D[1] = ((a.quota || B.quotaBomba) - a.y) / 300;
    if (dO < 90) {
      sgancia(s, a, o[0], o[1]);
      a.obiettivo = (a.obiettivo + 1 + Math.floor(casuale(s) * 3)) % OBIETTIVI.length;
    }
  } else if (b && b.vivo) {
    // caccia: insegue con l'anticipo, da vicino mira dove sarà il bersaglio
    const dx = b.x - a.x, dy = b.y - a.y, dz = b.z - a.z;
    dist = Math.sqrt(dx * dx + dy * dy + dz * dz) || 1;
    const t = dist < 600 ? dist / NEMICI.velColpoZero : 0;
    D[0] = dx + b.fx * b.vel * t; D[1] = dy + b.fy * b.vel * t; D[2] = dz + b.fz * b.vel * t;
    allineato = (a.fx * dx + a.fy * dy + a.fz * dz) / dist;
    if (dist < 60 && allineato > 0.4) D[1] += 50 * a.lato;     // non si speronano
    vVoluta = dist > 800 ? B.vel[0] * 1.2 : B.vel[0];
  } else {
    // niente nemici vicini: i rossi girano larghi su Midway, i blu fanno la guardia sopra le piste
    const cx = MIDWAY.x - a.x, cz = MIDWAY.z - a.z, lc = Math.sqrt(cx * cx + cz * cz) || 1;
    const giro = lc > 2200 ? 0.3 : 1;
    D[0] = cx / lc * (1 - giro) - cz / lc * giro * a.lato; D[1] = (650 - a.y) / 500; D[2] = cz / lc * (1 - giro) + cx / lc * giro * a.lato;
  }
  // (119) DIFESA: un caccia della battaglia colpito da poco schiva, da un verso e poi dall'altro (come lo scarto dei bombardieri)
  if (cv.int === INTENTO.DIFESA && cv.vita) {
    const sg = (Math.floor((s.passo - a.colpitoAl) / CERVELLO.scartoPassi) % 2 ? -1 : 1) * a.lato, hx = D[0], hz = D[2];
    D[0] = hx - hz * sg * 0.9; D[2] = hz + hx * sg * 0.9;
  }
  // sicurezza: suolo davanti, tetto, confine dell'area (non in finale né in salita dalla pista: lì il suolo è la pista, vedi cervello.js)
  const lD = Math.sqrt(D[0] * D[0] + D[1] * D[1] + D[2] * D[2]) || 1;
  if (cv.libero) { D[0] /= lD; D[1] /= lD; D[2] /= lD; }
  else {
    const avanti = Math.max(quotaSolida(s.terreno, a.x + a.fx * a.vel * 2.5, a.z + a.fz * a.vel * 2.5), quotaSolida(s.terreno, a.x, a.z));
    D[0] /= lD; D[1] /= lD; D[2] /= lD;
    const franco = a.siluro || (a.picchia && !a.aCasa) ? 12 : 110;   // gli aerosiluranti volano a pelo d'acqua
    if (a.y - avanti < franco) D[1] = Math.max(D[1], (franco - (a.y - avanti)) / 60);
    if (a.y > 2000) D[1] = Math.min(D[1], -0.2);
    const ax = a.x - AREA.cx, az = a.z - AREA.cz, da = Math.sqrt(ax * ax + az * az);
    if (da > AREA.raggio - 300) { const f = clamp((da - AREA.raggio + 300) / 300, 0, 2); D[0] -= ax / da * f; D[2] -= az / da * f; }
  }
  // (2/12) le virate da pilota di gira: i caccia inclinano e tirano, i bombardieri al massimo di 30° e piano
  gira(a, D, cv.guida && a.ruolo ? CERVELLO.virataBombardiere : B.virata[a.ruolo], dt, a.ruolo ? (cv.guida ? GIRA_BOMBARDIERE_GUIDATO : GIRA_BOMBARDIERE) : GIRA_CACCIA);
  const costo = a.carico > 1.5 ? (a.carico - 1.5) * 0.9 : 0;
  a.vel += ((vVoluta - a.vel) * 0.8 - 9.8 * a.fy * 0.6 - costo) * dt;
  a.vel = clamp(a.vel, 60, 140);
  cv.man = clamp(0.62 + (vVoluta - a.vel) * 0.05, 0.2, 1);   // la manetta che serve a tenere la velocità voluta (cervello.js: manettaVoluta)
  a.x += a.fx * a.vel * dt; a.y += a.fy * a.vel * dt; a.z += a.fz * a.vel * dt;

  // fuoco: raffica quando il nemico è davanti al muso; colpisce con una certa probabilità
  if (!cv.guida && b && b.vivo && dist < B.portata && allineato > B.mira && s.passo >= a.prossimo) {
    a.prossimo = s.passo + B.cadenza + Math.floor(casuale(s) * 10);
    spendi(a);
    s.lampi.push({ tipo: 'raffica', x: a.x + a.fx * 6, y: a.y + a.fy * 6, z: a.z + a.fz * 6, fx: a.fx, fy: a.fy, fz: a.fz, sq: a.squadra });
    if (casuale(s) < (a.precisione || B.probabilita)) ferisciAereo(s, b, B.danno, b.x, b.y, b.z);
  }
  if (!cv.libero && a.y <= quotaSolida(s.terreno, a.x, a.z) + 2) abbattiAereo(s, a, true);
}

// sgancio: la bomba scoppia a terra sotto il bombardiere (la grafica disegna lo scoppio e l'incendio). Gli aerei
// americani parcheggiati vicino al punto vanno a fuoco.
function sgancia(s, a, x, z) {
  const px = x + (casuale(s) - 0.5) * 60, pz = z + (casuale(s) - 0.5) * 60;
  if (a.nave && s.nave) { bombaSullaNave(s, px, pz); return; }
  s.lampi.push({ tipo: 'bomba', x: px, y: quotaSolida(s.terreno, px, pz), z: pz });
  s.eventi.push('bomba');
  s.bombe++;
  for (const t of s.aTerra) {
    if (!t.vivo || t.squadra !== USA) continue;
    const dx = t.x - px, dz = t.z - pz;
    if (dx * dx + dz * dz < 45 * 45) { t.vivo = 0; t.salute = 0; t.distruttoAl = s.passo; s.lampi.push({ tipo: 'esplosione', x: t.x, y: t.y, z: t.z }); }
  }
}

function ferisciAereo(s, b, danno, x, y, z) {
  if (!b.vivo) return;
  if (b.contro) danno *= BATTAGLIA.corazzaB17;
  else if (b.scorta) danno *= BATTAGLIA.missioni.corazza;
  b.salute -= danno; b.colpitoAl = s.passo;
  s.lampi.push({ tipo: 'colpoAereo', x, y, z });
  if (b.salute <= 0) abbattiAereo(s, b, false);
}

function abbattiAereo(s, a, aTerra) {
  if (!a.vivo) return;
  if (a.gregario) { abbattiGregario(s, a, aTerra); return; }   // (B2) i gregari hanno le loro conseguenze (gregari.js)
  a.vivo = 0;
  if (a.squadra === USA) s.persiBlu++;
  if (aTerra) { s.lampi.push({ tipo: 'esplosione', x: a.x, y: Math.max(1, a.y), z: a.z, aereo: a.ruolo ? 1.4 : 1, fx: a.fx, fz: a.fz }); a.y = -50; }
  else s.lampi.push({ tipo: 'zeroColpito', x: a.x, y: a.y, z: a.z });
}

// abbattuto: muso giù, si avvita, cade. true = da togliere
function cadi(s, a) {
  if (a.y < -10) return true;
  const dt = 1 / 60;
  a.fy = Math.max(-0.85, a.fy - 0.45 * dt);
  // dritto in su (era in cabrata quando è stato colpito): senza un filo di orizzontale non girerebbe mai giù
  if (a.fx * a.fx + a.fz * a.fz < 0.04) a.fx += 0.2 * (a.lato || 1);
  const l = Math.sqrt(a.fx * a.fx + a.fy * a.fy + a.fz * a.fz); a.fx /= l; a.fy /= l; a.fz /= l;
  a.bancata = bancataVera(a.bancata + 0.8 * dt * a.lato);   // si avvita, anche da rovesciato senza scatti
  a.vel = Math.min(170, a.vel + 6 * dt);
  a.x += a.fx * a.vel * dt; a.y += a.fy * a.vel * dt; a.z += a.fz * a.vel * dt;
  if (a.y <= quotaSolida(s.terreno, a.x, a.z) + 1) {
    // aereo (grandezza: 1 un caccia, 1.4 un bombardiere) e verso: in mare la grafica fa spruzzi invece del fuoco
    s.lampi.push({ tipo: 'esplosione', x: a.x, y: Math.max(1, a.y), z: a.z, aereo: a.ruolo ? 1.4 : 1, fx: a.fx, fz: a.fz });
    return true;
  }
  return false;
}

// contraerea di Midway contro i rossi vicini, e della base nemica contro i blu: scoppi nel cielo e traccianti
function contraereaBattaglia(s) {
  if (s.passo % BATTAGLIA.flak !== 0 || !s.stormo.length) return;
  const a = s.stormo[Math.floor(casuale(s) * s.stormo.length)];
  if (!a.vivo || a.sorvolo) return;     // i B-17 di passaggio sopra l'arena: nel dogfight la contraerea tace
  const mx = a.x - MIDWAY.x, mz = a.z - MIDWAY.z, vicinoMidway = mx * mx + mz * mz < MIDWAY.r * MIDWAY.r;
  const bx = a.x - s.terreno.base.cx, bz = a.z - s.terreno.base.cz, vicinoBase = bx * bx + bz * bz < 2200 * 2200;
  if (!(a.squadra === GIAPPONE ? vicinoMidway : vicinoBase || (a.contro && vicinoFlotta(s, a)))) return;
  // scoppio a 30-120 m dall'aereo; ogni tanto lo prende
  const ox = (casuale(s) - 0.5) * 180, oy = (casuale(s) - 0.4) * 120, oz = (casuale(s) - 0.5) * 180;
  s.lampi.push({ tipo: 'flak', x: a.x + a.fx * a.vel * 0.8 + ox, y: Math.max(300, a.y + oy), z: a.z + a.fz * a.vel * 0.8 + oz });
  // (missioni) la contraerea si vede ma non abbatte: i bombardieri della missione li deve prendere il giocatore
  if (casuale(s) < 0.05 && !s.mis) ferisciAereo(s, a, 25, a.x, a.y, a.z);
  // traccianti da una postazione di Midway verso un rosso
  if (a.squadra === GIAPPONE && casuale(s) < 0.6) {
    const p = POSTAZIONI_MIDWAY[Math.floor(casuale(s) * POSTAZIONI_MIDWAY.length)];
    const y = quotaSolida(s.terreno, p[0], p[1]) + 2;
    const dx = a.x - p[0] + (casuale(s) - 0.5) * 80, dy = a.y - y + (casuale(s) - 0.5) * 60, dz = a.z - p[1] + (casuale(s) - 0.5) * 80;
    const l = Math.sqrt(dx * dx + dy * dy + dz * dz) || 1;
    s.lampi.push({ tipo: 'raffica', x: p[0], y, z: p[1], fx: dx / l, fy: dy / l, fz: dz / l, sq: USA, terra: 1 });
  }
}

// un B-17 sopra la flotta nemica (entro 2,5 km da una nave a galla): la contraerea delle navi gli spara
function vicinoFlotta(s, a) {
  for (const n of s.navi) {
    if (!n.vivo || n.squadra !== GIAPPONE) continue;
    const dx = n.x - a.x, dz = n.z - a.z;
    if (dx * dx + dz * dz < 2500 * 2500) return true;
  }
  return false;
}

// ---- (regole 42) la flotta amica sotto attacco: la portaerei, i siluri, le bombe e i suoi cannoni ----
// L'evento 'flotta' di una missione la prepara: `s.nave` (salute) e `s.siluri` (quelli in acqua: {x, z, vx, vz, eta}).
export function creaFlotta(s) {
  s.nave = { salute: BATTAGLIA.flotta.salute, max: BATTAGLIA.flotta.salute }; s.siluri = [];
}

// Aerosiluranti B5N di una missione: `o.n` in fila trasversale che entrano dal bordo dell'arena da un lato a caso,
// a pelo d'acqua, dritti verso la portaerei. o: { n }
// (regole 125) a TENAGLIA: da due aerei in su i B5N si dividono in due gruppi che arrivano dalle due prue della portaerei (55° a sinistra
// e a destra della sua rotta) alla stessa distanza e alla stessa velocità, così i siluri partono insieme dai due lati e la nave, che
// può scartare da una parte sola, non li evita tutti. Nella scuola e con un aereo solo resta l'attacco da un lato a caso.
export function siluranteMissione(s, o) {
  const A = s.arena, F = BATTAGLIA.flotta, r = A.raggio + 500;
  const tenaglia = o.n >= 2 && !s.scuola;
  let [ux, uz] = tenaglia ? [0, 0] : versoCaso(s);
  const hx = -sen(PORTAEREI.psi), hz = -cos(PORTAEREI.psi), sx = -hz, sz = hx;   // la rotta della nave e la sua destra
  for (let k = 0; k < o.n; k++) {
    if (tenaglia) { const v = k & 1 ? 1 : -1; ux = hx * 0.574 + sx * 0.819 * v; uz = hz * 0.574 + sz * 0.819 * v; }
    const gr = tenaglia ? k >> 1 : k, ng = tenaglia ? (o.n + 1 - (k & 1)) >> 1 : o.n;   // posto nel suo gruppo e quanti sono
    const lato = (gr - (ng - 1) / 2) * 120, dietro = tenaglia ? 0 : (k & 1) * 70;
    // a tenaglia si parte dalla stessa distanza dalla NAVE (non dal centro dell'arena), così i due gruppi arrivano insieme
    const bx = tenaglia ? PORTAEREI.x : A.cx, bz = tenaglia ? PORTAEREI.z : A.cz, rr = tenaglia ? r + Math.sqrt((PORTAEREI.x - A.cx) ** 2 + (PORTAEREI.z - A.cz) ** 2) : r;
    const x = bx + ux * (rr + dietro) - uz * lato, z = bz + uz * (rr + dietro) + ux * lato;
    const a = nuovoAereo(s, GIAPPONE, 1, 1, x, F.quota + (k & 1) * 8, z, -ux, -uz);
    a.missione = 1; a.siluro = 1; a.incursione = 1; a.capo = -1; a.vel = F.vel;
    a.casaX = A.cx + ux * (A.raggio + 4500); a.casaZ = A.cz + uz * (A.raggio + 4500);
    s.stormo.push(a);
  }
  s.incursioni++;
  s.eventi.push(tenaglia ? 'tenaglia' : 'siluranti');
}

// (regole 125) i bombardieri in picchiata (SBD) sulla portaerei amica, in contemporanea con gli aerosiluranti come a Midway: `n`
// aerei entrano dal bordo dell'arena in alto, a un'altra direzione dei siluranti
export function picchiataMissione(s, o) {
  const A = s.arena, F = BATTAGLIA.picchiata, [ux, uz] = versoCaso(s), r = A.raggio + 600;
  for (let k = 0; k < o.n; k++) {
    const lato = (k - (o.n - 1) / 2) * 90, dietro = k * 55;
    const x = A.cx + ux * (r + dietro) - uz * lato, z = A.cz + uz * (r + dietro) + ux * lato;
    const a = nuovoAereo(s, GIAPPONE, 6, 1, x, F.quota + (k & 1) * 60, z, -ux, -uz);
    a.missione = 1; a.picchia = 1; a.incursione = 1; a.capo = -1; a.vel = F.vel; a.nave = 1;
    a.casaX = A.cx + ux * (A.raggio + 4500); a.casaZ = A.cz + uz * (A.raggio + 4500);
    s.stormo.push(a);
  }
  s.incursioni++;
  s.eventi.push('incursione');
}

// un bombardiere in picchiata: alla quota di arrivo verso la nave; a `inizio` m (in orizzontale) punta il muso giù e accelera, a
// `sgancio` m di quota lascia le bombe sulla nave e rimette il muso su, poi esce dritto verso casa. Restituisce la velocità voluta
function pilotaPicchiata(s, a, D) {
  const F = BATTAGLIA.picchiata, P = PORTAEREI;
  if (a.aCasa) {
    const dx = a.casaX - a.x, dz = a.casaZ - a.z, dO = Math.sqrt(dx * dx + dz * dz) || 1;
    D[0] = dx / dO; D[2] = dz / dO; D[1] = a.y < 450 ? 0.5 : (900 - a.y) / 600;
    const A = s.arena, ex = a.x - A.cx, ez = a.z - A.cz;
    if (ex * ex + ez * ez > (A.raggio + 1800) * (A.raggio + 1800) || dO < 400) a.via = 1;
    return F.velPic;
  }
  const dx = P.x - a.x, dz = P.z - a.z, dO = Math.sqrt(dx * dx + dz * dz) || 1;
  D[0] = dx / dO; D[2] = dz / dO;
  if (!a.pic && dO < F.inizio) a.pic = 1;
  if (!a.pic) { D[1] = (F.quota - a.y) / 300; return F.vel; }
  D[1] = -Math.min(1.6, Math.max(0.15, (a.y - P.quota) / Math.max(dO, 150)));
  if (a.y < F.sgancio || dO < 160) {
    for (let k = 0; k < F.bombe; k++) sgancia(s, a, a.x + (k - 0.5) * 18, a.z);
    a.aCasa = 1;
  }
  return F.velPic;
}

// un aerosilurante: verso la portaerei a pelo d'acqua; a `sgancio` metri, col muso girato verso di lei, lancia il siluro
// e torna a casa dritto. Restituisce la velocità voluta
function pilotaSiluro(s, a, D) {
  const F = BATTAGLIA.flotta, P = PORTAEREI;
  if (a.aCasa) {
    const dx = a.casaX - a.x, dz = a.casaZ - a.z, dO = Math.sqrt(dx * dx + dz * dz) || 1;
    D[0] = dx / dO; D[2] = dz / dO; D[1] = (F.quota + 60 - a.y) / 200;
    const A = s.arena, ex = a.x - A.cx, ez = a.z - A.cz;
    if (ex * ex + ez * ez > (A.raggio + 1800) * (A.raggio + 1800) || dO < 400) a.via = 1;
    return F.vel + 8;
  }
  // dove sarà la nave quando il siluro arriva (due giri di stima)
  const dx0 = P.x - a.x, dz0 = P.z - a.z, d0 = Math.sqrt(dx0 * dx0 + dz0 * dz0) || 1;
  let t = d0 / F.velSiluro, tx = P.x, tz = P.z;
  for (let i = 0; i < 2; i++) {
    tx = P.x + P.vx * t; tz = P.z + P.vz * t;
    const ex = tx - a.x, ez = tz - a.z; t = Math.sqrt(ex * ex + ez * ez) / F.velSiluro;
  }
  // da lontano punta la nave, a tiro il punto dove sarà
  const mx = d0 < F.sgancio + 400 ? tx : P.x, mz = d0 < F.sgancio + 400 ? tz : P.z;
  const ex = mx - a.x, ez = mz - a.z, le = Math.sqrt(ex * ex + ez * ez) || 1;
  D[0] = ex / le; D[2] = ez / le; D[1] = (F.quota - a.y) / 80;
  const allineato = a.fx * ex / le + a.fz * ez / le;
  if (!a.sganciato && ((d0 < F.sgancio && allineato > 0.97) || d0 < 420)) {
    a.sganciato = 1; a.aCasa = 1;
    const l = Math.sqrt((tx - a.x) * (tx - a.x) + (tz - a.z) * (tz - a.z)) || 1;
    const sx = (tx - a.x) / l, sz = (tz - a.z) / l, sp = (casuale(s) - 0.5) * 0.02;   // un filo di dispersione
    s.siluri.push({ x: a.x, z: a.z, vx: (sx - sz * sp) * F.velSiluro, vz: (sz + sx * sp) * F.velSiluro, eta: 0, da: a.id });
    s.eventi.push('siluro');
  }
  return F.vel;
}

// i siluri in acqua: avanzano; uno che entra nello scafo scoppia (danno); uno che non prende niente si esaurisce
function passoSiluri(s) {
  const F = BATTAGLIA.flotta, L = s.siluri;
  if (!L.length) return;
  let k = 0;
  for (const q of L) {
    q.x += q.vx / 60; q.z += q.vz / 60; q.eta++;
    const [X, Z] = naveLocale(q.x, q.z), sc = PORTAEREI.scafo;
    if (s.nave.salute > 0 && X > -sc.semi - 2 && X < sc.semi + 2 && Z > sc.prua && Z < sc.poppa) {
      colpisciNave(s, F.dannoSiluro, q.x, 4, q.z, 2.3);
      continue;
    }
    if (q.eta < F.vitaSiluro) L[k++] = q;
  }
  L.length = k;
}

// una bomba sulla flotta: sullo scafo fa danno e scoppia sul ponte, fuori cade in mare
function bombaSullaNave(s, px, pz) {
  const [X, Z] = naveLocale(px, pz), sc = PORTAEREI.scafo;
  if (s.nave.salute > 0 && X > -sc.semi && X < sc.semi && Z > sc.prua && Z < sc.poppa) colpisciNave(s, BATTAGLIA.flotta.dannoBomba, px, PORTAEREI.quota, pz, 1.6);
  else s.lampi.push({ tipo: 'bombaMare', x: px, y: 0, z: pz });
}

function colpisciNave(s, danno, x, y, z, g) {
  const N = s.nave, prima = N.salute;
  N.salute = Math.max(0, N.salute - danno * (N.fattore || 1));   // (SURVIVAL) fattore < 1: lo scafo regge di più
  s.lampi.push({ tipo: 'bombaNave', x, y, z });
  s.lampi.push({ tipo: 'esplosione', x, y: y + 2, z, g });
  s.eventi.push('naveColpita');
  if (prima > 0 && N.salute <= 0) {
    s.eventi.push('naveAffondata');
    // la nave in fiamme da prua a poppa
    for (const Zs of [-70, -10, 50, 100]) { const [wx, wz] = naveInMondoRapido(Zs); s.lampi.push({ tipo: 'esplosione', x: wx, y: PORTAEREI.quota + 3, z: wz, g: 2 }); }
  }
}

// i cannoni della portaerei: ogni `cadenza` passi una raffica verso l'attaccante giapponese più vicino (entro `portata`);
// ogni tanto lo prende. In missione gli attaccanti li deve fermare soprattutto il giocatore: la nave aiuta, non risolve
function cannoniNave(s) {
  const C = BATTAGLIA.flotta.cannoni;
  if (s.passo % C.cadenza !== 0 || s.nave.salute <= 0) return;
  let z = null, dm = C.portata * C.portata;
  for (const b of s.stormo) {
    if (!b.vivo || b.squadra !== GIAPPONE || !b.missione || b.ruolo !== 1) continue;
    const ex = b.x - PORTAEREI.x, ey = b.y - 30, ez = b.z - PORTAEREI.z, d2 = ex * ex + ey * ey + ez * ez;
    if (d2 < dm) { dm = d2; z = b; }
  }
  if (!z) return;
  // dal ponte (un punto a caso lungo lo scafo) verso l'aereo
  const [gx, gz] = naveInMondoRapido(((s.passo / C.cadenza) % 5 - 2) * 40);
  const ex = z.x - gx, ey = z.y - 28, ez = z.z - gz, l = Math.sqrt(ex * ex + ey * ey + ez * ez) || 1;
  s.lampi.push({ tipo: 'raffica', x: gx, y: 28, z: gz, fx: ex / l, fy: ey / l, fz: ez / l, sq: USA, bocca: 0 });
  if (casuale(s) < C.probabilita) ferisciAereo(s, z, BATTAGLIA.danno, z.x, z.y, z.z);
}
// un punto sull'asse della nave a Z metri da metà scafo, in coordinate del mondo
function naveInMondoRapido(Zs) { return [PORTAEREI.x + Zs * sen(PORTAEREI.psi), PORTAEREI.z + Zs * cos(PORTAEREI.psi)]; }

// ---- i colpi del giocatore contro gli aerei rossi della battaglia (chiamata da volo.js) ----
export function colpoStormo(s, c, ex, ey, ez) {
  const ll = ex * ex + ey * ey + ez * ez, r2 = BATTAGLIA.raggio * BATTAGLIA.raggio;
  for (const a of s.stormo) {
    if (!a.vivo || a.squadra === USA) continue;
    const ox = a.x - c.x, oy = a.y - c.y, oz = a.z - c.z;
    if (Math.abs(ox) > 60 || Math.abs(oy) > 60 || Math.abs(oz) > 60) continue;
    const u = clamp((ox * ex + oy * ey + oz * ez) / ll, 0, 1);
    const qx = ox - ex * u, qy = oy - ey * u, qz = oz - ez * u;
    if (qx * qx + qy * qy + qz * qz >= r2) continue;
    danneggia(a, c.danno); a.colpitoAl = s.passo;
    s.eventi.push('centro');
    s.lampi.push({ tipo: 'scintille', x: c.x + ex, y: c.y + ey, z: c.z + ez });
    if (a.salute <= 0) { abbattiAereo(s, a, false); s.abbattutiBattaglia++; if (a.ruolo === 1) s.giuBombardieri++; s.eventi.push('abbattuto'); }
    return true;
  }
  return false;
}

// un colpo non di mitragliatrice (razzo, D1) contro un aereo rosso della battaglia: come colpoStormo
export function feriscoStormo(s, a, danno, x, y, z) {
  danneggia(a, danno); a.colpitoAl = s.passo;
  s.eventi.push('centro');
  s.lampi.push({ tipo: 'scintille', x, y, z });
  if (a.salute <= 0) { abbattiAereo(s, a, false); s.abbattutiBattaglia++; if (a.ruolo === 1) s.giuBombardieri++; s.eventi.push('abbattuto'); }
}

export function improntaBattaglia(s, v) {
  v.push(s.stormo.length, s.rinforzi.length, s.prossimoStormo, s.abbattutiBattaglia, s.bombe, s.persiBlu, s.prossimaIncursione, s.incursioni);
  v.push(s.prossimoContrattacco, s.contrattacchi, s.cadute.length, s.colpiB17, s.prossimoSorvolo, s.sorvoli);
  for (const c of s.cadute) v.push(c.x, c.z, c.quando);
  for (const a of s.stormo) v.push(a.x, a.y, a.z, a.fx, a.fy, a.fz, a.vel, a.salute, a.scudo, a.bersaglio, a.prossimo, a.obiettivo, a.sganciate || 0, a.aCasa || 0, a.colpitoAl, a.sciolta, a.mitraPausa || 0, a.mitraColpi || 0);
  for (const a of s.stormo) improntaCervello(a, v);   // (119) intento, carrello, flap, benzina, munizioni, pista
  for (const r of s.rinforzi) v.push(r.quando, r.squadra);
  improntaGregari(s, v);   // (B2) solo se la missione ha gregari
  improntaMitraglieri(s, v);   // (126) solo dopo il primo colpo dei mitraglieri del giocatore
  if (s.nave) { v.push(s.nave.salute, s.siluri.length); for (const q of s.siluri) v.push(q.x, q.z); }   // (42) solo nelle missioni di difesa della flotta
}
