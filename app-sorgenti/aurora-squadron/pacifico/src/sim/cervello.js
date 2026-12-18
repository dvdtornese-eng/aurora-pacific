// Aurora Squadron: Pacific 1942 — il cervello degli aerei guidati dal computer (18/12, regole 121).
//
// Davide (18/12): «nel gioco quasi in tutti i tipi di partire gli avversari giocano con i carrelli abbassati: devi prevedere una
// sorta di cervello per gli avversari che siano autonomi e possano capire da soli con il codice che gli dai questo tipo di cose».
// Prima ogni aereo della battaglia sapeva solo «dove andare»: il carrello non esisteva nella simulazione, e quando un modello
// aveva le ruote nel file (P-38, B-25) volava con le ruote fuori. Ora ogni aereo ha una testa (`a.cv`) che a ogni passo
//   1. SENTE: quota sul suolo, velocità, distanza dalla pista, benzina, munizioni, salute, se è stato colpito;
//   2. DECIDE un intento: CROCIERA, ATTACCO, DIFESA, FUGA, RIENTRO, ATTERRAGGIO, DECOLLO;
//   3. ne ricava da solo le AZIONI: carrello (su sopra 60 m e 52 m/s, giù solo in finale o a terra), flap, manetta.
// Nessuna di queste regole nomina un aereo: valgono per qualsiasi modello e per qualsiasi pista nuova.
//
// Chi si guida da solo (`cv.guida`): un caccia o un bombardiere della battaglia che resta senza benzina o munizioni, o che è
// troppo malconcio, torna alla sua pista, fa il circuito e ATTERRA (la sostituzione decolla dopo un po'); i rinforzi DECOLLANO
// dal campo (se la pista è libera, altrimenti nascono in volo come prima); i bombardieri e le scorte che tornano dall'incursione
// e i B-17 atterrano alla loro base invece di sparire a mezz'aria. Chi è nel copione di una missione (incursione, scorta, siluro,
// cacciatore) o è un gregario non cambia rotta: ne eredita solo il carrello, sempre su in volo. Nessuna regola qui usa il caso
// (`casuale`): le differenze fra un pilota e l'altro vengono da un'impronta dell'id, così il resto della partita resta com'era.
//
// Come il resto di sim/: niente three.js, solo la matematica di numeri.js; tutto entra nell'impronta (improntaCervello).

import { clamp, hash2, sen, cos } from './numeri.js';
import { PISTA } from './pista.js';
import { quotaSuolo, AREA } from './mondo.js';
import { GIAPPONE } from '../squadre.js';

export const INTENTO = { CROCIERA: 0, ATTACCO: 1, DIFESA: 2, FUGA: 3, RIENTRO: 4, ATTERRAGGIO: 5, DECOLLO: 6 };
export const NOMI_INTENTO = ['CROCIERA', 'ATTACCO', 'DIFESA', 'FUGA', 'RIENTRO', 'ATTERRAGGIO', 'DECOLLO'];
const I = INTENTO;

export const CERVELLO = {
  // il carrello: le stesse soglie del giocatore (PISTA in pista.js), così un aereo del computer e uno del giocatore si comportano uguale
  carrelloGiu: PISTA.quotaEsce,        // m sul suolo: sotto, in finale, il carrello esce
  carrelloSu: PISTA.quotaRientra,      // m sul suolo: sopra, in salita, il carrello rientra
  avvicinamento: PISTA.avvicinamento,  // m dalla soglia: da qui in poi può uscire
  velSu: 52,                           // m/s: sotto questa velocità il carrello non rientra (l'aereo è ancora lento)
  velGiuMax: 80,                       // m/s: sopra, il carrello non esce (si romperebbe)
  isteresi: 10,                        // m (e 10 m/s): una volta fuori il carrello non rientra per un soffio
  tCarrello: 1.6, tFlap: 2.5,          // s: quanto ci mettono a muoversi (come il carrello del giocatore, grafica/carrello.js)
  flapDecollo: 0.35, flapAvvicinamento: 0.5, flapFinale: 1, quotaFinale: 120,
  // la benzina e le munizioni (da 0 a 1); il pilota parte con un po' meno del pieno, diverso da un aereo all'altro (impronta dell'id)
  autonomia: 800,                      // s di volo a mezza manetta dal pieno al vuoto
  rientraCarb: 0.15, rientraMun: 0.12, // sotto questi livelli torna a casa
  costoRaffica: 1 / 300,               // munizioni per ogni raffica
  // la salute: un caccia di battaglia (70) dopo due colpi (20 = 0,29) se ne va solo se è un po' prudente (soglia da 0,22 a 0,34)
  fugaBase: 0.22, fugaCoraggio: 0.2, fugaPassi: 360,
  difesaPassi: 90, scartoPassi: 20,    // dopo un colpo schiva per 1,5 s, da un verso e poi dall'altro ogni 20 passi
  // il circuito: il punto d'ingresso sta 4,5 km prima della soglia sul prolungamento della pista, a quota di discesa a 3,5°
  fix: 4500, tocco: 120,               // m: il punto d'ingresso; il punto di tocco dopo la soglia (le piste di base sono corte: 640 m)
  virataBombardiere: 0.1, bancaBombardiere: 0.65,   // rad/s e rad: la virata e la bancata (37°) di un bombardiere guidato; con la virata di prima (0,38) la sua bancata (31°) non reggeva e saliva a spirale (gira in nemici.js)
  velRientro: [78, 72], velFinale: [66, 64],   // m/s per ruolo (caccia, bombardiere)
  discesaMax: -0.15, saliteMax: 0.06,  // pendenza massima della discesa (8,5°) e della salita verso il punto d'ingresso
  localizzatore: 0.0035, interceptMax: 0.785, guadagnoQuota: 0.0015,   // rad per metro di errore laterale; angolo massimo d'intercetta (45°); pendenza per metro di errore di quota
  fixExtraMax: 5000,                   // m: di quanto al massimo si allunga la finale per un aereo troppo alto
  cono: 0.08,                          // pendenza del cono di discesa verso il punto d'ingresso (4,6°)
  salita: 0.3, quotaSalita: 220,       // dopo il decollo: pendenza e quota sul suolo a cui il decollo è finito
  accelerazione: 5.2, velStacco: 61,   // m/s²: la corsa di decollo; m/s: velocità di stacco (la volante parte da 60)
  freno: PISTA.freno * 0.5,            // m/s²: in rullaggio il pilota frena a metà del freno del giocatore
  velFermo: 9,                         // m/s: sotto, l'aereo lascia la pista (rullaggio fino all'hangar, non si vede)
  giriMax: 3,                          // riattaccate prima di rinunciare (l'aereo esce di scena come prima)
};

// ---- le decisioni pure: solo numeri in ingresso, un numero in uscita (le prova strumenti/prova-cervello.mjs) ----

// il carrello che l'aereo vuole: 1 giù, 0 su. `giu` = com'è adesso (per l'isteresi)
export function carrelloVoluto(intento, terra, agl, vel, dPista, giu) {
  if (terra) return 1;
  const C = CERVELLO, k = giu ? C.isteresi : 0;
  if (intento === I.ATTERRAGGIO) return agl <= C.carrelloGiu + k && dPista <= C.avvicinamento + 20 * k && vel <= C.velGiuMax + k ? 1 : 0;
  if (intento === I.DECOLLO) return agl <= C.carrelloSu + k || vel <= C.velSu ? 1 : 0;
  return 0;
}

// i flap: solo col carrello fuori; più in finale che in avvicinamento, un po' al decollo
export function flapVoluti(intento, carrello, agl) {
  const C = CERVELLO;
  if (carrello < 0.5) return 0;
  if (intento === I.DECOLLO) return C.flapDecollo;
  return agl <= C.quotaFinale ? C.flapFinale : C.flapAvvicinamento;
}

// la manetta (0..1): a terra tutta al decollo e al minimo in rullaggio, in volo quanto serve a tenere la velocità voluta
export function manettaVoluta(terra, rullo, vel, vVoluta) {
  if (terra) return rullo ? 0.05 : 1;
  return clamp(0.62 + (vVoluta - vel) * 0.05, 0.2, 1);
}

// sotto questa frazione di salute il pilota rompe il combattimento: più coraggio (da 0,4 a 1) = soglia più bassa
export function sogliaFuga(coraggio) { return CERVELLO.fugaBase + CERVELLO.fugaCoraggio * (1 - coraggio); }

// il carrello di un aereo del computer (anche senza cervello: uno Zero, un gregario): sempre su
export function carrelloDi(a) { return a.cv ? a.cv.car : 0; }

// l'intento di uno Zero di nemici.js, dal suo stato (PATTUGLIA 0, INSEGUE 1, SCHIVA 2, FUGGE 3, CADE 4): resta sempre in volo, carrello su
export function intentoZero(stato) { return stato === 1 ? I.ATTACCO : stato === 2 ? I.DIFESA : stato === 3 ? I.FUGA : I.CROCIERA; }

// ---- le piste: la soglia e il verso d'atterraggio di ognuna, decisi dal solo terreno ----
// Gli aerei giapponesi usano la pista della loro base, quelli americani le tre di Eastern Island (mai il ponte della portaerei).
// Si entra dal lato rivolto verso la battaglia: la soglia di una pista di Midway è il capo più vicino alla base nemica, quella della
// base nemica il capo più vicino a Midway. Quindi chi torna da una missione arriva già dalla parte giusta.
// MA il terreno decide: dove un monte sta sulla linea di discesa (a 3,5° da 4,5 km) o sulla salita dopo lo stacco (la pista della base
// nemica del teatro «giungla» ha un colle di 97 m 500 m prima della soglia) quel verso non si usa: si prende l'altro, e se nessuno dei
// due è libero la pista non esiste per il cervello (gli aerei di quella squadra nascono in volo e non atterrano, come prima).
const LIBERO_SOTTO = 12;   // m: quanto il terreno deve stare sotto la linea di discesa o di salita
const SALITA_MEDIA = 0.25; // pendenza media dopo lo stacco (la salita vera è 0,3: si controlla con un po' di scarto)
const STACCO_A = 15 + 61 * 61 / (2 * 5.2);   // m dalla soglia: dove si stacca (partenza + velStacco² / 2a)
// quanto la linea di discesa sta sopra il terreno nel punto peggiore, meno LIBERO_SOTTO (≥ 0 = libera): da 4,5 km a 150 m dalla
// soglia, sull'asse e 70 m di lato per parte
export function margineFinale(terreno, g) {
  let m = 1e9;
  for (let t = -C_FIX; t <= -150; t += 25) for (const e of [-70, 0, 70]) {
    const linea = g.q + PISTA.altRuote + PISTA.pendenza * (CERVELLO.tocco - t);
    m = Math.min(m, linea - quotaSuolo(terreno, g.tx + g.ux * t - g.uz * e, g.tz + g.uz * t + g.ux * e) - LIBERO_SOTTO);
  }
  return m;
}
// lo stesso per la salita: dalla fine della pista a 3 km oltre
export function margineSalita(terreno, g) {
  let m = 1e9;
  for (let t = g.L; t <= g.L + 3000; t += 25) for (const e of [-60, 0, 60]) {
    const linea = g.q + SALITA_MEDIA * (t - STACCO_A);
    m = Math.min(m, linea - quotaSuolo(terreno, g.tx + g.ux * t - g.uz * e, g.tz + g.uz * t + g.ux * e) - LIBERO_SOTTO);
  }
  return m;
}
// fin dove si può allungare la finale per un aereo troppo alto (fixExtraMax oltre i 4,5 km): finché la linea di discesa sta sopra il terreno
function fixMassimo(terreno, g) {
  const C = CERVELLO;
  let fine = C.fix;
  for (let d = C.fix + 25; d <= C.fix + C.fixExtraMax; d += 25) {
    const linea = g.q + PISTA.altRuote + PISTA.pendenza * (C.tocco + d);
    for (const e of [-70, 0, 70]) if (linea - quotaSuolo(terreno, g.tx - g.ux * d - g.uz * e, g.tz - g.uz * d + g.ux * e) - LIBERO_SOTTO < 0) return fine;
    fine = d;
  }
  return fine;
}
const C_FIX = CERVELLO.fix;
const CACHE = new WeakMap();
export function pisteDi(s) {
  const piste = s.terreno.piste;
  let c = CACHE.get(piste);
  if (c) return c;
  const amiche = [], nemiche = [], partenzeAmiche = [], partenzeNemiche = [], inutili = [], geo = {}, dec = {};
  const candidate = [];
  piste.forEach((p, i) => { if (!p.ponte) candidate.push(i); });
  let mx = 0, mz = 0, na = 0;
  for (const i of candidate) if (piste[i].amica) { mx += (piste[i].ax + piste[i].bx) / 2; mz += (piste[i].az + piste[i].bz) / 2; na++; }
  if (na) { mx /= na; mz /= na; }
  const B = s.terreno.base;
  // la pista i con la soglia al capo b (inverso) o al capo a, coi margini del terreno di finale e di salita
  const fai = (i, inverso) => {
    const p = piste[i], dx = p.bx - p.ax, dz = p.bz - p.az, L = Math.sqrt(dx * dx + dz * dz) || 1;
    const ux = (inverso ? -dx : dx) / L, uz = (inverso ? -dz : dz) / L, tx = inverso ? p.bx : p.ax, tz = inverso ? p.bz : p.az;
    const g = { i, tx, tz, ux, uz, L, largo: p.largo, q: quotaSuolo(s.terreno, tx + ux * 200, tz + uz * 200), inutile: 0 };
    g.mFin = margineFinale(s.terreno, g); g.mSal = margineSalita(s.terreno, g); g.fixMax = fixMassimo(s.terreno, g);
    return g;
  };
  for (const i of candidate) {
    const p = piste[i], rx = p.amica ? B.cx : mx, rz = p.amica ? B.cz : mz;
    const da = (p.ax - rx) * (p.ax - rx) + (p.az - rz) * (p.az - rz), db = (p.bx - rx) * (p.bx - rx) + (p.bz - rz) * (p.bz - rz);
    const A = fai(i, db < da), A2 = fai(i, !(db < da));   // A: guarda la battaglia, A2: il verso opposto
    // si atterra dal verso preferito se la finale è libera, altrimenti dall'altro; si decolla nello stesso verso se la salita è libera,
    // altrimenti nell'altro (come al vento: i due versi possono essere opposti)
    const atterra = A.mFin >= 0 ? A : A2.mFin >= 0 ? A2 : null;
    const decolla = atterra && atterra.mSal >= 0 ? atterra : A.mSal >= 0 ? A : A2.mSal >= 0 ? A2 : null;
    geo[i] = atterra || A; if (!atterra) geo[i].inutile = 1;
    dec[i] = decolla || geo[i];
    if (atterra) (p.amica ? amiche : nemiche).push(i); else inutili.push(i);
    if (decolla) (p.amica ? partenzeAmiche : partenzeNemiche).push(i);
  }
  c = { amiche, nemiche, partenzeAmiche, partenzeNemiche, inutili, geo, dec };
  CACHE.set(piste, c);
  return c;
}
// la geometria che l'aereo sta usando: la pista del decollo (verso della salita libera) o quella dell'atterraggio. Una riattaccata
// (`riat`) è un decollo dalla pista d'atterraggio
function geoDi(s, cv) { const P = pisteDi(s); return cv.int === I.DECOLLO && !cv.riat ? P.dec[cv.pista] : P.geo[cv.pista]; }
const pisteDellaSquadra = (s, sq) => (sq === GIAPPONE ? pisteDi(s).nemiche : pisteDi(s).amiche);
const partenzeDellaSquadra = (s, sq) => (sq === GIAPPONE ? pisteDi(s).partenzeNemiche : pisteDi(s).partenzeAmiche);

// la pista della sua squadra col punto d'ingresso più vicino all'aereo; −1 se non c'è o se è più lontana di `raggio` m
export function pistaVicina(s, a, raggio) {
  const P = pisteDi(s), C = CERVELLO;
  let meglio = -1, dm = raggio * raggio;
  for (const i of pisteDellaSquadra(s, a.squadra)) {
    const g = P.geo[i], fx = g.tx - g.ux * C.fix, fz = g.tz - g.uz * C.fix, d2 = (fx - a.x) * (fx - a.x) + (fz - a.z) * (fz - a.z);
    if (d2 < dm) { dm = d2; meglio = i; }
  }
  return meglio;
}

// ---- lo stato di ogni aereo ----
function nuovoCervello(a) {
  const h1 = hash2(a.id, a.squadra, 101), h2 = hash2(a.id, a.squadra, 202);
  const copione = !!(a.incursione || a.contro || a.sorvolo || a.scorta || a.siluro || a.missione || a.cacciatore);
  return {
    int: I.CROCIERA, car: 0, flap: 0, man: 0.62,
    carb: 0.45 + 0.55 * h1, mun: 1, cor: 0.4 + 0.6 * h2,
    agl: -1, dPista: 1e9, terra: 0, rullo: 0, pista: -1,
    guida: 0, libero: 0, vita: copione ? 0 : 1, risorse: copione ? 0 : 1,
    fixD: 4500, provato: 0, riat: 0, giri: 0, fugaFino: 0, rientrato: 0,
  };
}
export function cervelloDi(a) { return a.cv || (a.cv = nuovoCervello(a)); }

// a ogni passo, prima che l'aereo si muova: sente, decide, agisce (carrello, flap, manetta, benzina)
export function osserva(s, a) {
  const cv = cervelloDi(a), C = CERVELLO, dt = 1 / 60;
  // 1. sensori
  if (cv.terra) cv.agl = 0;
  else if (cv.guida && cv.pista >= 0) cv.agl = a.y - geoDi(s, cv).q;
  else if (cv.agl < 0 || ((s.passo + a.id) & 3) === 0) cv.agl = a.y - quotaSuolo(s.terreno, a.x, a.z);   // il suolo cambia piano: ogni 4 passi bastano
  if (cv.pista >= 0) { const g = geoDi(s, cv); cv.dPista = Math.sqrt((a.x - g.tx) * (a.x - g.tx) + (a.z - g.tz) * (a.z - g.tz)); }
  if (cv.risorse) cv.carb = Math.max(0, cv.carb - dt * (0.35 + 0.65 * cv.man) / C.autonomia);
  // 2. intento (chi è già guidato lo cambia la guida stessa, qui sotto)
  if (!cv.guida) {
    if (cv.vita && a.vivo) {
      const frac = a.salute / (a.saluteMax || 1);
      if (frac <= sogliaFuga(cv.cor)) iniziaRientro(s, a, true);
      else if (cv.risorse && (cv.carb <= C.rientraCarb || cv.mun <= C.rientraMun)) iniziaRientro(s, a, false);
    }
    if (!cv.guida) {
      const colpito = a.colpitoAl >= 0 && s.passo - a.colpitoAl < C.difesaPassi;
      cv.int = colpito ? I.DIFESA : a.aCasa ? I.RIENTRO : a.bersaglio >= 0 || a.sganciate ? I.ATTACCO : I.CROCIERA;
    }
  }
  // 3. azioni: il carrello e i flap si muovono alla loro velocità
  const vuoleCar = carrelloVoluto(cv.int, cv.terra, cv.agl, a.vel, cv.dPista, cv.car > 0.5);
  cv.car = clamp(cv.car + (vuoleCar ? dt / C.tCarrello : -dt / C.tCarrello), 0, 1);
  const vuoleFlap = flapVoluti(cv.int, cv.car, cv.agl);
  cv.flap = clamp(cv.flap + (vuoleFlap > cv.flap ? dt / C.tFlap : -dt / C.tFlap), 0, 1);
  if (cv.flap > vuoleFlap && cv.flap - vuoleFlap < dt / C.tFlap) cv.flap = vuoleFlap;
  return cv;
}

// l'aereo spara una raffica: costa munizioni (i gregari e i copioni non le consumano)
export function spendi(a) { if (a.cv && a.cv.risorse) a.cv.mun = Math.max(0, a.cv.mun - CERVELLO.costoRaffica); }

// ---- il rientro, il circuito, l'atterraggio ----
// parte il rientro: sceglie la pista e si mette in rotta verso il punto d'ingresso
function iniziaRientro(s, a, fuga) {
  const cv = a.cv, i = pistaVicina(s, a, 1e9);
  if (i < 0) return false;
  cv.pista = i; fissaIngresso(s, a); cv.guida = 1; cv.libero = 0; cv.int = fuga ? I.FUGA : I.RIENTRO; cv.fugaFino = s.passo + CERVELLO.fugaPassi;
  return true;
}

// dove sta il punto d'ingresso: a CERVELLO.fix dalla soglia, più in là se l'aereo è troppo in alto per scendere sulla linea (a 8,5° al
// massimo, mentre la linea scende di 3,5°): così arriva in finale già alla quota giusta, senza girare a vuoto
function fissaIngresso(s, a) {
  const cv = a.cv, C = CERVELLO, g = pisteDi(s).geo[cv.pista];
  const troppo = a.y - (g.q + PISTA.altRuote + PISTA.pendenza * (C.fix + C.tocco - 0) + 100);
  cv.fixD = Math.min(C.fix + (troppo > 0 ? Math.min(troppo / (-C.discesaMax - PISTA.pendenza) * 0.9, C.fixExtraMax) : 0), g.fixMax);   // mai oltre dove la finale resta sopra il terreno
  // il punto d'ingresso resta dentro l'area di gioco (oltre, il confine rimanderebbe l'aereo indietro e non arriverebbe mai)
  const lim = AREA.raggio - 700;
  while (cv.fixD > C.fix) {
    const ax = g.tx - g.ux * cv.fixD - AREA.cx, az = g.tz - g.uz * cv.fixD - AREA.cz;
    if (ax * ax + az * az <= lim * lim) break;
    cv.fixD -= 250;
  }
  if (cv.fixD < C.fix) cv.fixD = C.fix;
}

// per i bombardieri e le scorte dei copioni, che tornano alla base: se hanno una pista amica a portata atterrano, altrimenti il
// copione li fa uscire di scena com'era (false). Si decide una volta sola per aereo. `raggio`: distanza massima dal punto d'ingresso
export function rientra(s, a, raggio) {
  const cv = cervelloDi(a);
  if (cv.guida) return true;
  if (cv.provato) return false;
  cv.provato = 1;
  const i = pistaVicina(s, a, raggio);
  if (i < 0) return false;
  cv.pista = i; fissaIngresso(s, a); cv.guida = 1; cv.libero = 0; cv.int = I.RIENTRO;
  return true;
}

// se il punto da raggiungere è alle spalle o di lato, si gira in piano da un lato (a 180° dal bersaglio `gira` farebbe una cabrata a
// cappio): la direzione voluta prende una spinta di lato che svanisce quando il punto è entro 60° dal muso
function inPiano(a, D) {
  const hf = Math.sqrt(a.fx * a.fx + a.fz * a.fz) || 1, dh = Math.sqrt(D[0] * D[0] + D[2] * D[2]) || 1;
  const c = (a.fx * D[0] + a.fz * D[2]) / (hf * dh);
  if (c >= 0.85) return;
  D[1] = clamp(D[1], -0.05, 0.05);   // finché vira non si picchia né si cabra: in virata con la bancata un comando di quota si accumula e l'aereo si avvita
  if (c >= 0.5) return;
  // verso la parte da cui il punto è più vicino (se è proprio dietro, da quella dell'aereo: lato fisso)
  const croce = (a.fx * D[2] - a.fz * D[0]) / (hf * dh), verso = croce > 0.05 ? 1 : croce < -0.05 ? -1 : a.lato;
  const k = (0.5 - c) * dh / hf * verso;
  D[0] += -a.fz * k; D[2] += a.fx * k; D[1] = 0;
}

// guida di un aereo che ha preso il comando il cervello: scrive la direzione voluta in D e torna la velocità voluta
export function guida(s, a, D) {
  const cv = a.cv, C = CERVELLO, g = geoDi(s, cv), P = PISTA;
  const rx = a.x - g.tx, rz = a.z - g.tz, t = rx * g.ux + rz * g.uz, e = -rx * g.uz + rz * g.ux;
  const hf = Math.sqrt(a.fx * a.fx + a.fz * a.fz) || 1, allinea = (a.fx * g.ux + a.fz * g.uz) / hf;
  const rol = a.ruolo;
  const qTocco = C.tocco, quota = g.q + P.altRuote;
  const quotaLinea = tc => (tc >= qTocco ? P.altRuote - 0.6 : P.altRuote + P.pendenza * (qTocco - tc));   // m sul suolo della linea di discesa
  if (cv.int === I.DECOLLO) {
    // in salita sull'asse della pista, carrello e flap che rientrano, finché ha preso quota
    cv.libero = 1;
    D[0] = g.ux; D[1] = C.salita; D[2] = g.uz;
    if (cv.agl >= C.quotaSalita) {
      cv.libero = 0;
      if (cv.riat) { cv.int = I.RIENTRO; cv.riat = 0; } else { cv.guida = 0; cv.int = I.CROCIERA; cv.pista = -1; }
    }
    return C.velRientro[rol] + 4;
  }
  if (cv.int === I.RIENTRO || cv.int === I.FUGA) {
    if (cv.int === I.FUGA && s.passo >= cv.fugaFino) cv.int = I.RIENTRO;
    // al punto d'ingresso: sul prolungamento della pista, 3,5 km prima della soglia, alla quota della linea di discesa
    const fx = g.tx - g.ux * cv.fixD, fz = g.tz - g.uz * cv.fixD, fq = g.q + quotaLinea(-cv.fixD);
    const dx = fx - a.x, dz = fz - a.z, dd = Math.sqrt(dx * dx + dz * dz) || 1;
    // la quota: resta dov'è finché non incontra il cono di discesa (4,6°) che finisce nel punto d'ingresso, poi lo segue
    const cono = fq + C.cono * dd;
    const sopra = a.y - cono, sotto = fq - a.y;   // sopra il cono si scende, sotto la quota del punto d'ingresso si sale, in mezzo si resta
    D[0] = dx / dd; D[2] = dz / dd; D[1] = sopra > 0 ? clamp(-sopra / 600, C.discesaMax, 0) : sotto > 0 ? clamp(sotto / 400, 0, C.saliteMax) : 0;
    if (dd < 500 || (t < -cv.fixD + 800 && Math.abs(e) < 250 && allinea > 0.85)) { cv.int = I.ATTERRAGGIO; cv.libero = 1; }
    inPiano(a, D);
    return (cv.int === I.FUGA ? 1.25 : 1) * C.velRientro[rol];
  }
  // ATTERRAGGIO: finale sul prolungamento della pista, sulla linea di discesa a 3,5°; a due passi dalla soglia si decide se si può posare
  cv.libero = 1;
  const agl = a.y - g.q;
  const riattacca = () => {
    cv.giri++;
    if (cv.giri > C.giriMax) { cv.guida = 0; cv.libero = 0; cv.int = I.CROCIERA; cv.pista = -1; a.via = 1; return; }   // rinuncia: esce di scena come prima
    cv.riat = 1; cv.int = I.DECOLLO; cv.libero = 1; fissaIngresso(s, a);
  };
  if (t > -400) {
    if (Math.abs(e) > g.largo / 2 + 45 || allinea < 0.92 || agl > quotaLinea(t) + 80 || t > qTocco + 300 && agl > 4) { riattacca(); D[0] = g.ux; D[1] = C.salita; D[2] = g.uz; return C.velRientro[rol]; }
  }
  if (t > -2500 && t < -150 && agl < quotaLinea(t) * 0.5 - 5) { riattacca(); D[0] = g.ux; D[1] = C.salita; D[2] = g.uz; return C.velRientro[rol]; }   // troppo basso lontano dalla pista
  // la guida laterale: il muso voluto è l'asse della pista girato verso la linea di un angolo che cresce con la distanza da lei (al massimo
  // 45°), come il localizzatore di un vero ILS: l'aereo la raggiunge di lato e si raddrizza prima di arrivarci, senza girarle attorno
  const lx = -g.uz, lz = g.ux, alfa = Math.min(Math.abs(e) * C.localizzatore, C.interceptMax), sa = sen(alfa), ca = cos(alfa), sg = e > 0 ? -1 : 1;
  D[0] = g.ux * ca + lx * sa * sg; D[2] = g.uz * ca + lz * sa * sg;
  // la guida verticale: la linea di discesa a 3,5°, corretta in proporzione all'errore di quota
  const hp = quotaLinea(t);
  D[1] = clamp(-P.pendenza + (hp - agl) * C.guadagnoQuota, C.discesaMax, C.saliteMax);
  inPiano(a, D);
  if (agl < 12) D[1] = clamp(-(agl - (P.altRuote - 0.3)) / 40, -0.07, 0.02);   // la richiamata: l'ultima parte della discesa si addolcisce
  // il tocco: ruote giù sulla pista, entro il corridoio e ben allineato → a terra
  if (agl <= P.altRuote + 0.4 && t >= -30 && t <= g.L - 60 && Math.abs(e) <= g.largo / 2 + 14 && allinea >= 0.85) {
    cv.terra = 1; cv.rullo = 1; cv.libero = 1;
    a.fx = g.ux; a.fy = 0; a.fz = g.uz; a.bancata = 0; a.y = quota;
  }
  return C.velFinale[rol];
}

// a terra (corsa di decollo o di atterraggio): lungo l'asse della pista, la quota segue il suolo. Torna true se l'aereo è a terra
export function passoTerra(s, a) {
  const cv = a.cv, C = CERVELLO, g = geoDi(s, cv), dt = 1 / 60;
  if (cv.rullo) {
    a.vel -= (PISTA.attrito + PISTA.frenoAuto + C.freno + PISTA.resistenza * a.vel) * dt;
    if (a.vel <= C.velFermo) { a.via = 1; cv.rientrato = 1; cv.terra = 0; return; }
  } else {
    a.vel += C.accelerazione * dt;
  }
  a.x += g.ux * a.vel * dt; a.z += g.uz * a.vel * dt;
  a.y = quotaSuolo(s.terreno, a.x, a.z) + PISTA.altRuote;
  a.fx = g.ux; a.fy = 0; a.fz = g.uz; a.bancata = 0;
  cv.agl = 0; cv.man = manettaVoluta(1, cv.rullo, a.vel, 0);
  if (!cv.rullo) {
    const t = (a.x - g.tx) * g.ux + (a.z - g.tz) * g.uz;
    if (a.vel >= C.velStacco || t > g.L - 40) { cv.terra = 0; a.fy = 0.06; a.vel = Math.max(a.vel, 60); cv.libero = 1; }   // stacco: si sale sull'asse
  }
}

// un rinforzo che decolla dal suo campo, se c'è una pista libera della sua squadra (nessun altro a terra su quella pista);
// altrimenti false e l'aereo nasce in volo, come prima. `a` è appena nato e non è ancora in s.stormo
export function decolla(s, a, altri) {
  for (const i of partenzeDellaSquadra(s, a.squadra)) {
    let libera = true;
    for (const b of altri) if (b.cv && b.cv.terra && b.cv.pista === i) { libera = false; break; }
    if (!libera) continue;
    const g = pisteDi(s).dec[i], cv = cervelloDi(a);
    cv.pista = i; cv.guida = 1; cv.libero = 1; cv.terra = 1; cv.rullo = 0; cv.int = I.DECOLLO; cv.car = 1; cv.flap = CERVELLO.flapDecollo;
    a.x = g.tx + g.ux * 15; a.z = g.tz + g.uz * 15; a.y = quotaSuolo(s.terreno, a.x, a.z) + PISTA.altRuote;
    a.ox = a.x; a.oy = a.y; a.oz = a.z; a.fx = g.ux; a.fy = 0; a.fz = g.uz; a.vel = 0; a.bancata = 0;
    return true;
  }
  return false;
}

// i numeri del cervello per l'impronta (sempre lo stesso numero di valori)
export function improntaCervello(a, v) {
  const c = a.cv;
  if (!c) { v.push(0, 0, 0, 0, 0, 0, 0, 0); return; }
  v.push(c.int, c.car, c.flap, c.carb, c.mun, c.terra, c.pista, c.giri);
}
