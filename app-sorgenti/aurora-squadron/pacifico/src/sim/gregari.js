// Aurora Squadron: Pacific 1942 — i gregari (16/12, fase B2, W9, regole 28).
//
// Red Two e Red Three: caccia americani che volano con il giocatore nelle missioni della campagna. Due nel capitolo I,
// uno nel II, nessuno nel III (e nessuno nel Dogfight e nel volo libero: lì il cielo è come prima).
// Sono aerei della battaglia (s.stormo, squadra USA, modello P-51, flag `gregario`): la grafica li disegna già, con
// tettuccio di vetro e pilota vivo quando sono vicini, e quando cadono cadono come ogni altro aereo (battaglia.js).
// Un solo pulsante (tasto T, Y/B del gamepad) cambia l'ordine, a giro, e la radio risponde:
//   COVER   (di partenza) restano in formazione dietro, e coprono la coda: attaccano lo Zero più vicino al giocatore
//   ATTACK  vanno loro a caccia dello Zero più vicino a loro (entro 3,5 km)
//   FORM UP  in formazione stretta sul giocatore, senza sparare
// Possono essere abbattuti (gli Zero che li hanno davanti sparano, i cannoni in coda dei G3M pure, vedi battaglia.js).
// I loro abbattimenti NON danno punti: stanno in `s.abbattutiGregari`, non in `s.abbattuti` (che fa i punti e i
// potenziamenti delle armi); contano solo per l'obiettivo «tutti gli Zero giù» della missione.
// Tutto qui è deterministico (casuale con seme, niente Math.sin ecc.) e senza gregari non cambia nemmeno un bit:
// i campi nuovi dell'impronta entrano solo se `s.nGregari` è diverso da zero (vedi improntaGregari).

import { clamp } from './numeri.js';
import { quotaSolida, AREA } from './mondo.js';
import { GIAPPONE, USA } from '../squadre.js';
import { MODELLO_GREGARIO } from '../lato.js';
import { casuale, gira, danneggia, FASE, STATO, NEMICI, GIRA_CACCIA } from './nemici.js';

// (16/12) tre ordini in più, in coda al giro del pulsante: TARGET attacca lo Zero che hai davanti al muso, BREAK rompe
// la formazione (largo, cacciano per conto loro), HOME torna alla pista senza combattere
export const ORDINE = { COVER: 0, ATTACK: 1, FORM: 2, TARGET: 3, BREAK: 4, HOME: 5 };
export const NOMI_ORDINE = ['COVER', 'ATTACK', 'FORM UP', 'MY TARGET', 'BREAK', 'GO HOME'];
// gregari per capitolo della campagna (adattato alle nove missioni di oggi)
export const GREGARI_CAPITOLO = { 1: 2, 2: 1, 3: 0 };

export const GREGARI = {
  modello: 4,              // 'p51' in MODELLI_BATTAGLIA (battaglia.js); (51) di norma lo stesso aereo del giocatore (lato.js)
  salute: 130,             // più di un Zero della battaglia (80): abbattibili, ma non al primo sguardo
  vel: 92, velMin: 62, velMax: 140, virata: 0.62,           // m/s, rad/s
  // il posto in formazione, rispetto al giocatore (metri: dietro, di lato); k = 0 a destra, k = 1 a sinistra
  posto: { COVER: [200, 135], FORM: [-6, 20], BREAK: [250, 600] },
  quotaDa: -12,            // un filo sotto il giocatore
  portata: 520, mira: 0.975, cadenza: 6, probabilita: 0.2, danno: 10, raffica: 14, pausa: 55,
  cerca: 3500,             // ATTACK: entro quanto cercano uno Zero (m)
  copre: 900,              // COVER: attaccano gli Zero entro questa distanza dal giocatore
  coda: 1300,              // (16/12) COVER: chi ha il giocatore in coda (muso verso di lui, entro questa distanza) ha la precedenza
  pausaRadio: 720,         // passi tra una chiamata alla radio e l'altra (coda libera, nemico avvistato)
  zeroPortata: 520, zeroMira: 0.96, zeroCadenza: 7, zeroProbabilita: 0.2, zeroDanno: 10,   // gli Zero contro i gregari
  inVolo: 150,             // passo della prima frase della radio (Red Two e Red Three in ala)
  // (18/12) separazione: un P-51 ha l'apertura di 11,3 m, quindi a meno di ~12 m fra i centri i modelli si toccano («due aerei uno
  // dentro l'altro», Davide). Fuori dalla formazione stretta (FORM UP sta a 21 m) nessuno entra nei 18 m dal giocatore o dall'altro gregario.
  distSicura: 22,          // sotto questa distanza (prevista al punto di massimo avvicinamento) si sterza via
  evitaTempo: 3,           // secondi guardati avanti: a 90 m/s e 0,62 rad/s di virata servono quasi 2 s per spostarsi di 15 m
  evitaForza: 12,           // peso della sterzata via contro la direzione voluta (che ha lunghezza 1): a 12 m comanda lei
  evitaMargine: 0.6, evitaChiusuraMax: 160,   // più ci si avvicina in fretta, più largo il margine (+0,6 m per ogni m/s: a 150 m/s +90 m)
  evitaVirata: 0.45,       // virata in più (fino a +45%, come lo Zero che schiva) quando la sterzata via è al massimo
  evitaVel: 16,            // m/s in più o in meno chiesti alla velocità quando la sterzata è al massimo: sotto di lui non si scende in un attimo, si scivola avanti o indietro
};

// ---- nascita: dalla partita nuova, dopo la battaglia (battaglia.js: creaBattaglia) ----
export function creaGregari(s) {
  s.gregariRadioFino = 0;
  s.ordine = ORDINE.COVER; s.ordineTasto = 0; s.nGregari = 0; s.gregariVivi = 0; s.abbattutiGregari = 0; s.gregariPersi = 0;
  const n = s.mis ? (GREGARI_CAPITOLO[s.mis.def.capitolo] | 0) : s.scuola ? s.scuola.gregari : 0;   // (C) la lezione dei gregari ne vuole due
  if (!n) return;
  for (let k = 0; k < n; k++) nuovoGregario(s, k);
  s.gregariVivi = s.nGregari;
}

// un gregario nuovo in formazione col giocatore, al posto k (0 a destra, 1 a sinistra, poi più dietro)
function nuovoGregario(s, k) {
  const dx = s.dir[0], dz = s.dir[2], l = Math.sqrt(dx * dx + dz * dz) || 1, fx = dx / l, fz = dz / l;
  const [dietro, lato] = GREGARI.posto.FORM, sg = k % 2 ? -1 : 1;
  // (rx, rz) = a destra del giocatore, orizzontale
  const x = s.pos[0] - fx * dietro * (1 + k * 0.4) - fz * lato * sg, z = s.pos[2] - fz * dietro * (1 + k * 0.4) + fx * lato * sg;
  s.stormo.push({
    id: s.prossimoStormo++, squadra: USA, m: MODELLO_GREGARIO[s.aereo] ?? GREGARI.modello, ruolo: 0, x, y: s.pos[1] + GREGARI.quotaDa, z,
    ox: x, oy: s.pos[1] + GREGARI.quotaDa, oz: z, fx, fy: 0, fz, vel: s.vel, bancata: 0,
    salute: GREGARI.salute, saluteMax: GREGARI.salute, scudo: 0, scudoMax: 0, vivo: 1, bersaglio: -1, prossimo: 0,
    obiettivo: 0, lato: k % 2 ? -1 : 1, colpitoAl: -1, sciolta: 0,
    gregario: 1, posto: k, missione: 1,     // `missione`: se cade non torna come rinforzo (vedi passoBattaglia)
    raffica: 0,
  });
  s.nGregari++;
}
// (SURVIVAL, potenziamento) un gregario in più, mai più di due in volo insieme; false se ce ne sono già due
export function aggiungiGregario(s) {
  if ((s.gregariVivi | 0) >= 2) return false;
  nuovoGregario(s, (s.nGregari | 0) % 2);
  s.gregariVivi = (s.gregariVivi | 0) + 1;
  return true;
}

// ---- il pulsante: da volo.js ogni passo (vale il fronte, come il carrello) ----
export function leggiOrdine(s, premuto) {
  const prima = s.ordineTasto;
  s.ordineTasto = premuto ? 1 : 0;
  if (!premuto || prima || !s.gregariVivi) return;
  s.ordine = (s.ordine + 1) % NOMI_ORDINE.length;
  s.eventi.push('ordine');
}

// ---- un passo di un gregario (chiamata da passoBattaglia al posto di pilota) ----
const _D = [0, 0, 0];
export function pilotaGregario(s, a) {
  const G = GREGARI, dt = 1 / 60, D = _D;
  // il bersaglio (uno Zero della lista di nemici.js) si riguarda ogni mezzo secondo, sfasato per aereo
  let b = null;
  if (a.bersaglio >= 0) for (const z of s.zeri) if (z.id === a.bersaglio && z.vivo) { b = z; break; }
  if ((s.passo + a.id) % 30 === 0 || (a.bersaglio >= 0 && !b)) {
    const prima = a.bersaglio;
    b = scegliZero(s, a);
    a.bersaglio = b ? b.id : -1;
    // (16/12) la chiamata alla radio: il gregario che prende di mira chi ha il giocatore in coda lo avverte; chi vede un
    // nemico dopo un po' senza bersagli lo segnala. Una chiamata ogni `pausaRadio` passi per tutti
    if (b && b.id !== prima && s.passo >= s.gregariRadioFino) {
      s.gregariRadioFino = s.passo + G.pausaRadio;
      s.eventi.push(sullaCoda(s, b) ? 'gregarioCoda' : 'gregarioAvvista');
    }
  }
  const px = s.pos[0], py = s.pos[1], pz = s.pos[2];
  let vVoluta, dist = 0, allineato = 0;
  if (b) {
    // all'attacco: con l'anticipo, e da vicino si passa sopra invece di speronare
    const dx = b.x - a.x, dy = b.y - a.y, dz = b.z - a.z;
    dist = Math.sqrt(dx * dx + dy * dy + dz * dz) || 1;
    const t = dist < 600 ? dist / NEMICI.velColpoZero : 0;
    D[0] = dx + b.fx * b.vel * t; D[1] = dy + b.fy * b.vel * t + 4.9 * t * t; D[2] = dz + b.fz * b.vel * t;
    allineato = (a.fx * dx + a.fy * dy + a.fz * dz) / dist;
    if (dist < 70 && allineato > 0.4) D[1] += 50 * a.lato;
    vVoluta = dist > 800 ? NEMICI.velFuga : NEMICI.velZero;
  } else {
    // in formazione: al posto suo rispetto al giocatore (dietro e di lato, nella direzione in cui vola), un filo in basso
    const hx = s.dir[0], hz = s.dir[2], hl = Math.sqrt(hx * hx + hz * hz) || 1, fx = hx / hl, fz = hz / hl;
    const [dietro, lato] = s.ordine === ORDINE.FORM ? G.posto.FORM : s.ordine === ORDINE.BREAK ? G.posto.BREAK : G.posto.COVER, sg = a.posto ? -1 : 1;
    // il posto (nessun anticipo: tenuto con l anticipo i gregari si fermano davanti al posto)
    let tx = px - fx * dietro - fz * lato * sg, tz = pz - fz * dietro + fx * lato * sg;
    let ty = py + G.quotaDa + (s.ordine === ORDINE.BREAK ? (a.posto ? -120 : 120) : 0);
    // GO HOME: la pista nostra più vicina al centro (la prima), a 600 m
    if (s.ordine === ORDINE.HOME) { const P = s.terreno.piste[0]; tx = (P.ax + P.bx) / 2; tz = (P.az + P.bz) / 2; ty = 600; }
    D[0] = tx - a.x; D[1] = (ty - a.y) * 0.8; D[2] = tz - a.z;
    const d = Math.sqrt(D[0] * D[0] + D[1] * D[1] + D[2] * D[2]);
    // la velocità del giocatore, più o meno secondo la distanza dal posto (in coda si accelera, sopra al posto si frena)
    const avanti = (a.x - tx) * fx + (a.z - tz) * fz;
    vVoluta = s.ordine === ORDINE.HOME ? (d > 700 ? G.velMax - 10 : G.velMin + 15) : s.vel - clamp(avanti * 0.4, -25, 25) + (d > 400 ? 20 : 0);
    // il posto non è davanti al muso (l'ha superato, o il giocatore ha virato): si rallenta per poter girare stretto,
    // altrimenti tira dritto lontano e per tornare ci mette mezzo minuto
    if (d > 30 && (a.fx * D[0] + a.fy * D[1] + a.fz * D[2]) / d < 0.5) vVoluta = Math.min(vVoluta, G.velMin + 8);
    if (d < 25 && s.ordine !== ORDINE.HOME) { D[0] = s.dir[0]; D[1] = s.dir[1]; D[2] = s.dir[2]; }   // al posto: stesso muso del giocatore
    else if (s.ordine === ORDINE.HOME && d < 500) { D[0] = a.fz * 0.7 + (tx - a.x) * 0.002; D[2] = -a.fx * 0.7 + (tz - a.z) * 0.002; D[1] = (ty - a.y) * 0.002; }   // sopra la pista: gira in tondo
  }
  // sicurezza: suolo davanti, tetto, confine dell'arena e dell'area (come gli altri aerei della battaglia)
  const avantiSuolo = Math.max(quotaSolida(s.terreno, a.x + a.fx * a.vel * 2.5, a.z + a.fz * a.vel * 2.5), quotaSolida(s.terreno, a.x, a.z));
  const lD = Math.sqrt(D[0] * D[0] + D[1] * D[1] + D[2] * D[2]) || 1;
  D[0] /= lD; D[1] /= lD; D[2] /= lD;
  const sep = separaGregario(s, a, D);   // (18/12) mai dentro il giocatore né dentro l'altro gregario, anche all'attacco
  vVoluta += sep.dv;
  if (a.y - avantiSuolo < 110) D[1] = Math.max(D[1], (110 - (a.y - avantiSuolo)) / 60);
  const A = s.arena;
  if (a.y > (A ? A.tetto - 150 : 2000)) D[1] = Math.min(D[1], -0.2);
  const ax = a.x - AREA.cx, az = a.z - AREA.cz, da = Math.sqrt(ax * ax + az * az);
  if (da > AREA.raggio - 300) { const f = clamp((da - AREA.raggio + 300) / 300, 0, 2); D[0] -= ax / da * f; D[2] -= az / da * f; }
  if (A) {
    const rx = a.x - A.cx, rz = a.z - A.cz, dr = Math.sqrt(rx * rx + rz * rz);
    if (dr > A.raggio) { const f = clamp((dr - A.raggio) / 300, 0, 2); D[0] -= rx / dr * f; D[2] -= rz / dr * f; }
  }
  gira(a, D, G.virata * (1 + G.evitaVirata * sep.u), dt, GIRA_CACCIA);
  const costo = a.carico > 1.5 ? (a.carico - 1.5) * 0.9 : 0;
  a.vel += ((vVoluta - a.vel) * 0.8 - 9.8 * a.fy * 0.6 - costo) * dt;
  a.vel = clamp(a.vel, G.velMin, G.velMax);
  a.x += a.fx * a.vel * dt; a.y += a.fy * a.vel * dt; a.z += a.fz * a.vel * dt;
  if (A) {
    const rx = a.x - A.cx, rz = a.z - A.cz, dr = Math.sqrt(rx * rx + rz * rz), m = A.raggio + A.muro;
    if (dr > m) { a.x = A.cx + rx * m / dr; a.z = A.cz + rz * m / dr; }
  }

  // fuoco: raffiche corte quando lo Zero è davanti al muso; colpisce a probabilità (come i caccia blu della battaglia)
  if (b && s.ordine !== ORDINE.FORM && dist < G.portata && allineato > G.mira && s.passo >= a.prossimo) {
    a.prossimo = s.passo + G.cadenza;
    a.raffica++;
    if (a.raffica >= G.raffica) { a.raffica = 0; a.prossimo = s.passo + G.pausa; }
    s.lampi.push({ tipo: 'raffica', x: a.x + a.fx * 6, y: a.y + a.fy * 6, z: a.z + a.fz * 6, fx: a.fx, fy: a.fy, fz: a.fz, sq: USA });
    if (casuale(s) < G.probabilita) ferisciZero(s, b, a);
  }
  // l'urto col suolo o col mare
  if (a.y <= quotaSolida(s.terreno, a.x, a.z) + 2) abbattiGregario(s, a, true);
}

// (18/12) la separazione: dove sarò, rispetto a un altro aereo, quando saremo più vicini nei prossimi `evitaTempo` secondi
// (tutti e due a velocità e rotta costanti)? Se è sotto `distSicura` si somma alla direzione voluta (di lunghezza 1) una sterzata
// via da quel punto, tanto più forte quanto più vicino: da lontano la sterzata è lieve (basta un filo), da vicino comanda lei.
// Vale per il giocatore e per l'altro gregario, in formazione e all'attacco (due gregari sullo stesso Zero non si attraversano più).
// Niente casualità: se i centri coincidono si va da un lato scelto da `lato` (±1, diverso per i due gregari).
const _S = { u: 0, dv: 0 };
function evitaUno(a, ox, oy, oz, ovx, ovy, ovz, D) {
  const G = GREGARI;
  const rx = a.x - ox, ry = a.y - oy, rz = a.z - oz;                                           // io rispetto all'altro
  const wx = a.fx * a.vel - ovx, wy = a.fy * a.vel - ovy, wz = a.fz * a.vel - ovz;             // la mia velocità rispetto alla sua
  const w2 = wx * wx + wy * wy + wz * wz;
  const t = w2 > 1 ? clamp(-(rx * wx + ry * wy + rz * wz) / w2, 0, G.evitaTempo) : 0;          // istante del massimo avvicinamento
  let cx = rx + wx * t, cy = ry + wy * t, cz = rz + wz * t;
  let d = Math.sqrt(cx * cx + cy * cy + cz * cz);
  // il margine cresce con la velocità con cui ci si avvicina: da fermi l'altro non può spostarsi di molto, a 150 m/s sì
  const chiusura = -(rx * wx + ry * wy + rz * wz) / (Math.sqrt(rx * rx + ry * ry + rz * rz) || 1);
  const sicura = G.distSicura + clamp(chiusura, 0, G.evitaChiusuraMax) * G.evitaMargine;
  if (d >= sicura) return;
  // la direzione di fuga: lontano dal punto di massimo avvicinamento. Se quel punto è quasi sul mio (sotto 8 m) la sua direzione è
  // un caso (cambia a ogni passo e il gregario si dimena): si sceglie allora il lato, uguale passo dopo passo, perpendicolare alla
  // velocità relativa (a destra del proprio muso se è il posto 0, a sinistra se è il posto 1: i due gregari si aprono in due versi)
  let ex = cx, ey = cy, ez = cz;
  const m = d < 8 ? d / 8 : 1;
  if (m < 1) {
    let lx = -a.fz * a.lato, ly = 0.25, lz = a.fx * a.lato;
    if (w2 > 1) { const pw = (lx * wx + ly * wy + lz * wz) / w2; lx -= wx * pw; ly -= wy * pw; lz -= wz * pw; }
    const ll = Math.sqrt(lx * lx + ly * ly + lz * lz) || 1, c0 = d || 1;
    ex = cx / c0 * m + lx / ll * (1 - m); ey = cy / c0 * m + ly / ll * (1 - m); ez = cz / c0 * m + lz / ll * (1 - m);
  } else { ex /= d; ey /= d; ez /= d; }
  const f = (sicura - d) / sicura, k = G.evitaForza * f;
  D[0] += ex * k; D[1] += ey * k; D[2] += ez * k;
  // anche la velocità: se l'altro mi sta davanti rallento, se mi sta dietro accelero; quasi in colonna (sotto o sopra) chi è il posto 0
  // e il giocatore si fanno avanti, il posto 1 resta indietro (i gregari stanno comunque un po' più avanti del giocatore)
  const lungo = rx * a.fx + ry * a.fy + rz * a.fz;
  _S.dv += G.evitaVel * f * (lungo > 3 ? 1 : lungo < -3 ? -1 : a.posto ? -1 : 1);
  if (f > _S.u) _S.u = f;
}
// aggiorna D (direzione voluta) e restituisce l'urgenza (0 nulla, 1 al massimo, per stringere la virata) e la correzione di velocità
function separaGregario(s, a, D) {
  _S.u = 0; _S.dv = 0;
  evitaUno(a, s.pos[0], s.pos[1], s.pos[2], s.dir[0] * s.vel, s.dir[1] * s.vel, s.dir[2] * s.vel, D);
  for (const n of s.stormo) if (n !== a && n.gregario && n.vivo) evitaUno(a, n.x, n.y, n.z, n.fx * n.vel, n.fy * n.vel, n.fz * n.vel, D);
  return _S;
}

// lo Zero da attaccare, secondo l'ordine: COVER lo Zero più vicino al giocatore (entro `copre`), ATTACK il più vicino
// a lui (entro `cerca`), FORM UP nessuno. Si guardano solo gli Zero vivi che combattono (non chi cade).
// il bersaglio del giocatore: lo Zero più in linea col suo muso, entro 3500 m (dot > 0.9)
function zeroDavanti(s) {
  let meglio = null, dm = 0.9;
  for (const z of s.zeri) {
    if (!z.vivo || z.stato === STATO.CADE || z.stato === STATO.FUGGE) continue;
    const dx = z.x - s.pos[0], dy = z.y - s.pos[1], dz = z.z - s.pos[2], d2 = dx * dx + dy * dy + dz * dz;
    if (d2 > 3500 * 3500) continue;
    const al = (s.dir[0] * dx + s.dir[1] * dy + s.dir[2] * dz) / (Math.sqrt(d2) || 1);
    if (al > dm) { dm = al; meglio = z; }
  }
  return meglio;
}

// uno Zero che sta inseguendo il giocatore: ce l'ha davanti al muso e vicino (cioè il giocatore ce l'ha in coda)
function sullaCoda(s, z) {
  if (z.stato !== STATO.INSEGUE) return false;
  const dx = s.pos[0] - z.x, dy = s.pos[1] - z.y, dz = s.pos[2] - z.z, d2 = dx * dx + dy * dy + dz * dz;
  if (d2 > GREGARI.coda * GREGARI.coda) return false;
  return (z.fx * dx + z.fy * dy + z.fz * dz) / (Math.sqrt(d2) || 1) > 0.9;
}

function scegliZero(s, a) {
  if (s.ordine === ORDINE.FORM || s.ordine === ORDINE.HOME) return null;
  const G = GREGARI, cop = s.ordine === ORDINE.COVER;
  if (s.ordine === ORDINE.TARGET) return zeroDavanti(s);
  // BREAK: ognuno caccia per conto suo, ma solo vicino a sé (900 m)
  const brk = s.ordine === ORDINE.BREAK;
  const cx = cop ? s.pos[0] : a.x, cy = cop ? s.pos[1] : a.y, cz = cop ? s.pos[2] : a.z;
  let meglio = null, dm = (cop ? G.coda : brk ? 900 : G.cerca) ** 2;
  for (const z of s.zeri) {
    if (!z.vivo || z.stato === STATO.CADE || z.stato === STATO.FUGGE) continue;
    const dx = z.x - cx, dy = z.y - cy, dz = z.z - cz;
    let d2 = dx * dx + dy * dy + dz * dz;
    // COVER (16/12): chi ha il giocatore in coda vale come se fosse molto più vicino (precedenza); gli altri entro `copre`
    if (cop) { if (sullaCoda(s, z)) d2 *= 0.1; else if (d2 > G.copre * G.copre) continue; }
    if (d2 < dm) { dm = d2; meglio = z; }
  }
  return meglio;
}

// un colpo di un gregario a uno Zero: prima lo scudo, poi la salute. Se cade, non fa punti (vedi in cima)
export function ferisciZero(s, z, a) {
  danneggia(z, GREGARI.danno); z.colpitoAl = s.passo;
  s.lampi.push({ tipo: 'scintille', x: z.x, y: z.y, z: z.z });
  if (z.salute <= 0) {
    z.lato = casuale(s) < 0.5 ? -1 : 1;
    z.vivo = 0; z.stato = STATO.CADE; z.abbattutoAl = s.passo;
    s.abbattutiGregari++; a.abb = (a.abb | 0) + 1;   // (16/12) gli abbattimenti del singolo pilota: fuori dall'impronta
    s.eventi.push('gregarioSplash');
    s.lampi.push({ tipo: 'zeroColpito', x: z.x, y: z.y, z: z.z });
    a.bersaglio = -1;
  } else if (z.stato === STATO.INSEGUE && casuale(s) < 0.15) {
    // lo Zero che ha un caccia alle spalle ci pensa: ogni tanto lascia il giocatore e schiva
    z.stato = STATO.SCHIVA; z.timer = s.passo + 70; z.lato = casuale(s) < 0.5 ? -1 : 1;
  }
}

// gli Zero contro i gregari: chi sta attaccando (non in tregua) e ha un gregario davanti al muso, a portata, spara
// (colpi finti, a probabilità: i colpi veri sono solo contro il giocatore). Una volta ogni `zeroCadenza` passi per Zero.
export function zeriControGregari(s) {
  const G = GREGARI;
  if (!s.gregariVivi || s.fase !== FASE.ATTACCO || s.passo < NEMICI.dogfight.tregua) return;
  for (const z of s.zeri) {
    if (!z.vivo || z.stato !== STATO.INSEGUE || (s.passo + z.id) % G.zeroCadenza) continue;
    for (const a of s.stormo) {
      if (!a.gregario || !a.vivo) continue;
      const dx = a.x - z.x, dy = a.y - z.y, dz = a.z - z.z, d2 = dx * dx + dy * dy + dz * dz;
      if (d2 > G.zeroPortata * G.zeroPortata) continue;
      const d = Math.sqrt(d2) || 1;
      if ((z.fx * dx + z.fy * dy + z.fz * dz) / d < G.zeroMira) continue;
      s.lampi.push({ tipo: 'raffica', x: z.x + z.fx * 5, y: z.y + z.fy * 5, z: z.z + z.fz * 5, fx: z.fx, fy: z.fy, fz: z.fz, sq: GIAPPONE });
      if (casuale(s) < G.zeroProbabilita) ferisciGregario(s, a, G.zeroDanno);
      break;
    }
  }
}

// uno Zero che ha scelto questo gregario come bersaglio spara: raffica finta e colpo a probabilità (la dispersione dell'abilità
// del pilota la allarga: il novellino non arriva qui, ma il normale sì)
export function zeroSparaGregario(s, z, a, disp) {
  s.lampi.push({ tipo: 'raffica', x: z.x + z.fx * 5, y: z.y + z.fy * 5, z: z.z + z.fz * 5, fx: z.fx, fy: z.fy, fz: z.fz, sq: GIAPPONE });
  if (casuale(s) < GREGARI.zeroProbabilita * 2 / disp) ferisciGregario(s, a, GREGARI.zeroDanno);
}

// colpito da chiunque (gli Zero qui sopra, i cannoni in coda dei G3M in battaglia.js: ferisciAereo fa lo stesso lavoro)
export function ferisciGregario(s, a, danno) {
  if (!a.vivo) return;
  a.salute -= danno; a.colpitoAl = s.passo;
  s.lampi.push({ tipo: 'colpoAereo', x: a.x, y: a.y, z: a.z });
  if (a.salute <= 0) abbattiGregario(s, a, false);
}

export function abbattiGregario(s, a, aTerra) {
  if (!a.vivo) return;
  a.vivo = 0;
  s.persiBlu++; s.gregariPersi++;
  s.eventi.push('gregarioAbbattuto');
  if (aTerra) { s.lampi.push({ tipo: 'esplosione', x: a.x, y: Math.max(1, a.y), z: a.z, aereo: 1, fx: a.fx, fz: a.fz }); a.y = -50; }
  else s.lampi.push({ tipo: 'zeroColpito', x: a.x, y: a.y, z: a.z });
}

// da passoBattaglia a ogni passo, dopo che gli aerei si sono mossi: conta i vivi (per il pulsante e la radio)
export function contaGregari(s) {
  if (!s.nGregari) return;
  let v = 0;
  for (const a of s.stormo) if (a.gregario && a.vivo) v++;
  s.gregariVivi = v;
  if (s.passo === GREGARI.inVolo) s.eventi.push('gregariInVolo');
}

// per l'impronta: solo se la missione ha gregari
export function improntaGregari(s, v) {
  if (!s.nGregari) return;
  v.push(s.ordine, s.abbattutiGregari, s.gregariPersi, s.gregariVivi);
}
