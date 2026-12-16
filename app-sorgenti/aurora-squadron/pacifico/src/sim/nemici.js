// Aurora Squadron: Pacific 1942 — i nemici: caccia Zero guidati da un'intelligenza semplice, contraerea e aerei
// parcheggiati sulla base nemica. Stesse regole di volo.js: niente three.js, niente tempo del browser, niente
// Math.random, niente trigonometria di Math. Il caso viene da un generatore con seme che vive DENTRO lo stato
// (s.caso), così entra nell'impronta e il replay lo ritrova identico.
//
// Lo Zero non usa i quaternioni come l'aereo del giocatore: ha un vettore "avanti" (fx, fy, fz) che a ogni passo si
// gira verso la direzione voluta, al massimo di `virata` radianti al secondo. L'inclinazione delle ali (bancata) è
// solo per la grafica, ma si calcola qui perché dipende dalla virata.
//
// Comportamento (una macchina a stati, decisa ogni 6 passi, sterzata a ogni passo):
//   PATTUGLIA  gira sopra la base, o in largo attorno al giocatore aspettando il suo turno; attaccano al massimo
//              `attaccanti` Zero alla volta, così il cielo è pieno ma non si viene abbattuti in pochi secondi
//   INSEGUE    cerca di mettersi in coda al giocatore; da vicino mira davanti a lui (con l'anticipo) e spara a raffiche
//   SCHIVA     se si accorge di avere il giocatore in coda, una virata stretta da un lato a caso, poi torna all'attacco
//   FUGGE      danneggiato: picchiata lontano dal giocatore, poi torna all'attacco (si fugge una volta sola)
//   CADE       abbattuto: muso giù e fumo finché non tocca il mare o il suolo
//
// A terra, oltre agli aerei parcheggiati e alla contraerea, girano camion e jeep lungo le strade della base (percorsi
// chiusi): si muovono a velocità costante, accelerano quando il giocatore passa basso vicino a loro e si possono
// distruggere. Contano insieme agli aerei parcheggiati nel contatore GROUND.

import { clamp, sen, cos, atan2, PI, DUE_PI } from './numeri.js';
import { quotaSolida, quotaSuolo, AREA } from './mondo.js';
import { GIAPPONE, USA, amica } from '../squadre.js';
import { accendiFuoco } from './emergenza.js';
import { zeroSparaGregario } from './gregari.js';
import { creaNavi, muoviNavi, TIPI_NAVE } from './navi.js';
import { creaSbarco, muoviSbarco, improntaSbarco } from './sbarco.js';
import { creaSommergibili, muoviSommergibili, improntaSommergibili } from './sommergibili.js';
import { programma, cielo, buio, direzioneSoleVett } from './sole.js';

export const STATO = { PATTUGLIA: 0, INSEGUE: 1, SCHIVA: 2, FUGGE: 3, CADE: 4 };

// ---- «difficoltà adattiva»: tutti gli Zero seguono insieme un ciclo di fasi ----
//   ATTACCO  breve: chi è di turno attacca e spara (il tempo conta dal primo contatto, non da quando decollano)
//   CALMA    minuti senza sparare: tornano in formazione sopra la loro base, il giocatore esplora
//   ORBITA   gli girano attorno a 300-500 m senza sparare, finché il giocatore non ne colpisce uno
// Colpire uno Zero in CALMA o in ORBITA fa ripartire l'ATTACCO (se dall'ultimo è passato il tempo minimo).
export const FASE = { ATTACCO: 0, CALMA: 1, ORBITA: 2 };
// passi (60 al secondo). facile = predefinito; difficile si sceglie nel menu (bit DIFFICILE del comando)
export const LIVELLI = [
  { // facile: colpiscono poco, non abbattono mai (la salute non scende sotto saluteMin), tanta calma
    attacco: [360, 480], calma: [7200, 14400], orbitaMax: 0, minTra: 1200, attaccanti: 2,
    dispersione: 0.07, mira: 0.98, raffica: 18, danno: 1, saluteMin: 40, grazia: 300, ricarica: 1,
    // (16/12, «nemici più furbi») anticipo: quanta della correzione di mira (velocità del giocatore e caduta del colpo)
    // usano gli Zero e la contraerea; coppia: di quanti metri si allarga il secondo attaccante; fuga: sotto che parte
    // di salute si ritirano, con che probabilità a ogni decisione; immelmann: probabilità del mezzo looping nella schivata; concentra: quanto le batterie
    // puntano allo stesso punto vicino all'aereo (fuoco concentrato, il punto cambia ogni 1,5 s).
    // Al livello difficile la mira corregge anche il tempo di volo (Zero e contraerea)
    anticipo: 0.5, concentra: 0, coppia: 90, fuga: 0.3, fugaProb: 0.25, immelmann: 0,
    abilita: [0.5, 0.1],   // (16/12) probabilità che un Zero sia novellino / veterano (il resto: pilota normale)
  },
  { // difficile: attacchi più lunghi e frequenti, più precisi; si può essere abbattuti ma c'è sempre respiro
    attacco: [600, 900], calma: [1800, 3600], orbitaMax: 1200, minTra: 600, attaccanti: 3,
    dispersione: 0.05, mira: 0.975, raffica: 30, danno: 2, saluteMin: 0, grazia: 90, ricarica: 0,
    anticipo: 1, concentra: 0.7, coppia: 220, fuga: 0.4, fugaProb: 0.5, immelmann: 0.2,
    abilita: [0.15, 0.35],
  },
];
// (16/12) gli assi nemici (finali delle operazioni, vedi missioni-dati.js `asso`): scudo e salute doppi (lanciaOndata) e
// tattiche più dure. Moltiplicatori su vel/virata/portata/dispersione; reazione: tempo prima della prima raffica;
// mira: di quanto si allarga il cono di fuoco; immelmann: probabilità minima del mezzo looping. Non fuggono mai.
const ASSO = { vel: 1.1, virata: 1.2, portata: 1.3, dispersione: 0.7, mira: 0.01, reazione: 0.4, immelmann: 0.35 };
// (16/12) la coppia: con due Zero all'attacco uno fa da ESCA (viene dritto addosso al giocatore, per prendersi la sua
// attenzione) e l'altro da CACCIATORE: sale dalla parte del sole (s.sole, la stessa direzione che disegna la grafica:
// sim/sole.js, dall'ora e dal seme del cielo che main.js mette in `s.cielo` e `s.semeMeteo`) e si tuffa quando l'esca è
// vicina. Di notte, o con il sole troppo basso, niente sole: l'attacco in coppia è quello di lato.
// Se uno dei due è colpito chiama aiuto alla radio e l'altro attacca subito.
const COPPIA = { sole: 1200, esca: 800, attesa: 600, avanti: 5 };
// (16/12) l'abilità del pilota (z.abilita: 0 novellino, 1 normale, 2 veterano; chi non l'ha conta come normale). Moltiplicatori:
// reazione = tempo prima della prima raffica; disp = dispersione; schiva = probabilità di schivare; anticipo = correzione
// di mira; vel e virata; fuga = soglia di salute sotto cui torna alla base; imm = probabilità del mezzo looping.
// Il novellino ogni tanto sbaglia (manda la mira di lato 2,5 s) e non cambia mai bersaglio; il veterano arriva dall'alto,
// usa di più la verticale, cambia bersaglio (un gregario più vicino o ferito) e in svantaggio scappa in picchiata.
const ABIL = [
  { reazione: 1.8, disp: 2.4, schiva: 0.3, anticipo: 0.5, vel: 0.94, virata: 0.85, fuga: 1.3, imm: 0, portata: 0.9, cono: -0.004, raffica: 1.3, pausa: 1.3, cad: 1.2 },
  { reazione: 1, disp: 1, schiva: 1, anticipo: 1, vel: 1, virata: 1, fuga: 1, imm: 1, portata: 1, cono: 0, raffica: 1, pausa: 1, cad: 1 },
  { reazione: 0.6, disp: 0.5, schiva: 1.5, anticipo: 1, vel: 1.03, virata: 1.1, fuga: 0.9, imm: 2, portata: 1.2, cono: 0.012, raffica: 1, pausa: 0.3, mira: 0.985, cad: 0.4 },
];
const abil = z => ABIL[z.abilita === undefined ? 1 : z.abilita];
const _VP = [0, 0, 0], _VV = [0, 0, 0];
export const livello = s => LIVELLI[s.difficile ? 1 : 0];

export const NEMICI = {
  ondate: [6, 8, 10],          // quanti Zero per ondata: la successiva parte quando nessuno della precedente combatte più
  primaOndata: 300,            // passo della prima ondata (5 s)
  pausaOndata: 240,            // passi tra un'ondata e l'altra (4 s)
  attaccanti: 2,               // quanti Zero possono attaccare il giocatore insieme; gli altri gli girano attorno
  tregua: 900,                 // passi iniziali (15 s) in cui nessuno spara: il tempo di prendere la mano
  reazione: [80, 150],         // passi tra l'inizio di un attacco e la prima raffica (tempo di reazione del pilota)
  velZero: 92, velDura: 105, velFuga: 118, velSchiva: 84, virataZero: 0.72,  // m/s, rad/s
  saluteZero: 170, raggioZero: 8,   // 24/11: più duri (prima 100)   // il danno dei colpi del giocatore sta in POTENZIAMENTI (volo.js)
  // scudo (23/11, Davide: «prima distruggi lo scudo e poi la vita»): i colpi del giocatore lo consumano prima della
  // salute. Sopra ogni nemico la barra arancio è lo scudo, quella rossa la vita (disegnate in main.js).
  scudoZero: 110, scudoParcheggiato: 25, scudoContraerea: 50, scudoMezzi: [20, 10],
  // 27/11: i colpi degli Zero a 870 m/s come quelli del giocatore, e cadono (vedi muoviColpiNemici)
  cadenzaZero: 6, raffica: 30, pausaRaffica: 110, velColpoZero: 870, vitaColpoZero: 70, dispersioneZero: 0.065,
  portataZero: 480, mira: 0.986,                // fuoco solo da vicino e col giocatore ben davanti al muso
  dannoZero: 1, raggioGiocatore: 5.5,
  saluteGiocatore: 100, invulnerabile: 360,    // passi senza danni dopo essere ricomparsi (6 s)
  // a terra
  saluteParcheggiato: 50, raggioParcheggiato: 9,
  saluteContraerea: 100, raggioContraerea: 6,
  // mezzi a terra: tipo 0 camion, 1 jeep (m/s; di corsa quando il giocatore è basso e vicino)
  mezzi: [{ salute: 50, vel: 9, corsa: 15, raggio: 5.5 }, { salute: 25, vel: 13, corsa: 21, raggio: 4.5 }],
  // contraerea leggera (25 mm, traccianti) e pesante (scoppi a tempo)
  leggera: { portata: 1100, quotaMax: 550, cadenza: 10, raffica: 24, pausa: 130, vel: 700, vita: 120, dispersione: 0.055, danno: 2 },
  // l'inferno di fuoco (Davide 24/11): a meno di `inferno` metri da una flotta o dall'aeroporto nemico le mitragliere
  // sparano più spesso, più lontano e più in alto, con pause brevi. Come sempre i traccianti non fanno danno.
  inferno: 2400,
  leggeraInferno: { portata: 1700, quotaMax: 1200, cadenza: 6, raffica: 36, pausa: 40, vel: 760, vita: 110, dispersione: 0.08, danno: 0 },
  maxTraccianti: 420,          // oltre questo numero di traccianti in volo la contraerea aspetta (telefoni)
  // sbarramento: scoppi nel cielo vicino al nemico (vedi sbarramento()): ogni quanti passi, lontano/vicino
  sbarramento: { pieno: 2500, portata: 6000, ogniVicino: 3, ogni: 9, ogniLontano: 30, raggioBase: 1100, raggioNave: 650,
    quotaMin: 380, quotaMax: 1700, min: 140, max: 520 },
  quotaPesante: 380,           // 24/11: la contraerea pesante non spara a chi vola sotto, e i suoi scoppi stanno sopra
  pesante: { portata: 3400, quotaMax: 3200, cadenza: 75, salva: 3, vel: 620, errore: 45, avantiMin: 5, avantiMax: 45, raggio: 28, danno: 10 },
  // Dogfight (2/12, Davide: «pochi aerei avversari, senza bombardieri… l'aereo avversario un po' più vicino, è tutto più
  // guidato»): ondate piccole che nascono dentro l'arena, una tregua corta, la calma breve e sopra l'arena (non sopra la
  // loro base), poi di nuovo all'attacco senza aspettare; chi aspetta il turno gira più stretto attorno al giocatore.
  // Niente contraerea e niente bersagli a terra. I livelli (facile, difficile) restano quelli di LIVELLI.
  //   calma: passi [min, max] per livello (facile, difficile) · giro: raggio di chi aspetta il turno (+ passoGiro per id)
  dogfight: { ondate: [2, 3, 4], primaOndata: 150, pausaOndata: 300, tregua: 420, calma: [[480, 900], [240, 480]],
    giro: 480, passoGiro: 70, quotaCalma: 900, sopra: 120 },
};
// la tregua iniziale (nessuno spara) della modalità in corso
const treguaDi = s => (s.arena ? NEMICI.dogfight.tregua : NEMICI.tregua);

// ---- caso con seme, dentro lo stato (mulberry32) ----
export function casuale(s) {
  s.caso = (s.caso + 0x6d2b79f5) >>> 0;
  let t = s.caso;
  t = Math.imul(t ^ (t >>> 15), t | 1);
  t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
  return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
}

// strade: percorsi chiusi, scritti nel mondo (m.strade, vedi mondo.js: la prima è l'anello della base nemica, che si
// sposta con lo scenario; la seconda il giro tra le piste di Eastern Island). Camion e jeep giapponesi sulla base
// nemica, americani su Eastern Island (amici: non si colpiscono e non contano).
// chi gira su quale strada: [strada, tipo (0 camion, 1 jeep), punto di partenza 0..1 lungo il giro, squadra, lato]
// lato 0: il mezzo gira sulla strada; lato ≠ 0: è parcheggiato sul bordo, tanti metri a destra (+) o a sinistra (−).
// Davide (2/12): «maggiori veicoli a terra nelle basi terrestri». Erano due per base, ora la base nemica ne ha cinque
// (una colonna di due camion, due jeep, un camion fermo: i bersagli a terra passano da 6 a 9) e Eastern Island sei.
// [DA VERIFICARE] quanti e dove: inventati per la prova (i punti fermi controllati sulla terra in tutti gli scenari).
const CONVOGLI = [
  [0, 0, 0, GIAPPONE, 0], [0, 0, 0.982, GIAPPONE, 0], [0, 1, 0.5, GIAPPONE, 0], [0, 1, 0.75, GIAPPONE, 0], [0, 0, 0.9, GIAPPONE, 6],
  [1, 1, 0.3, USA, 0], [1, 0, 0.8, USA, 0], [1, 0, 0.82, USA, 0], [1, 1, 0.55, USA, 0], [1, 0, 0.1, USA, -6], [1, 1, 0.65, USA, 6],
];
// in colonna: chi ha davanti un mezzo vivo della stessa strada a meno di TALLONE metri rallenta e lo segue
const TALLONE = 40;

// lunghezza di ogni tratto di una strada (una volta per mondo)
const lunghezzeDi = new WeakMap();
function lunghezze(m) {
  let l = lunghezzeDi.get(m);
  if (!l) { l = m.strade.map(st => st.map((a, i) => { const b = st[(i + 1) % st.length]; const dx = b[0] - a[0], dz = b[1] - a[1]; return Math.sqrt(dx * dx + dz * dz); })); lunghezzeDi.set(m, l); }
  return l;
}

// mette il mezzo nel punto giusto della sua strada (tratto `seg`, `t` metri dall'inizio del tratto); quelli fermi
// stanno `lato` metri di fianco, sul bordo
function piazzaMezzo(s, m) {
  const st = s.terreno.strade[m.strada], a = st[m.seg], b = st[(m.seg + 1) % st.length], L = lunghezze(s.terreno)[m.strada][m.seg];
  const u = m.t / L;
  m.fx = (b[0] - a[0]) / L; m.fz = (b[1] - a[1]) / L;
  m.x = a[0] + (b[0] - a[0]) * u - m.fz * m.lato; m.z = a[1] + (b[1] - a[1]) * u + m.fx * m.lato;
  m.y = quotaSuolo(s.terreno, m.x, m.z) + 1.2;
}
// quanti metri ha fatto il mezzo dall'inizio del giro (per sapere chi ha davanti)
function lungoStrada(s, m) {
  const L = lunghezze(s.terreno)[m.strada];
  let d = m.t;
  for (let i = 0; i < m.seg; i++) d += L[i];
  return d;
}

// ---- creazione: base nemica con aerei parcheggiati e contraerea ----
export function creaNemici(s) {
  const t = s.terreno, pista = t.piste[3];
  // aerei parcheggiati in fila su un lato della pista, muso verso la pista (u: lungo la pista, v: di lato)
  const pl = Math.sqrt((pista.bx - pista.ax) ** 2 + (pista.bz - pista.az) ** 2), ux = (pista.bx - pista.ax) / pl, uz = (pista.bz - pista.az) / pl, vx = -uz, vz = ux;
  s.aTerra = [];
  for (let k = 0; k < 4; k++) {
    const lungo = 120 + k * 130, lato = pista.largo / 2 + 26 + (k % 2) * 6;
    const x = pista.ax + ux * lungo + vx * lato, z = pista.az + uz * lungo + vz * lato;
    s.aTerra.push({ x, y: quotaSuolo(t, x, z) + 1.8, z, salute: NEMICI.saluteParcheggiato, saluteMax: NEMICI.saluteParcheggiato, scudo: NEMICI.scudoParcheggiato, scudoMax: NEMICI.scudoParcheggiato, vivo: 1, distruttoAl: -1, colpitoAl: -1, tipo: k % 3 === 2 ? 1 : 0, squadra: GIAPPONE });
  }
  // aerei americani parcheggiati su Eastern Island, lungo la pista nord (amici: non si colpiscono e non contano).
  // [DA VERIFICARE] posizioni inventate per la prova.
  for (let k = 0; k < 3; k++) {
    const x = -420 + k * 120, z = 230 + k * 8;
    s.aTerra.push({ x, y: quotaSuolo(t, x, z) + 1.8, z, salute: NEMICI.saluteParcheggiato, saluteMax: NEMICI.saluteParcheggiato, scudo: NEMICI.scudoParcheggiato, scudoMax: NEMICI.scudoParcheggiato, vivo: 1, distruttoAl: -1, colpitoAl: -1, tipo: 0, squadra: USA });
  }
  // contraerea: tipo 0 leggera (traccianti), 1 pesante (scoppi). [DA VERIFICARE] posizioni inventate per la prova.
  s.contraerea = t.contraerea.map(([x, z, tipo]) => ({
    x, y: quotaSolida(t, x, z) + 1.5, z, tipo, squadra: GIAPPONE, salute: NEMICI.saluteContraerea, saluteMax: NEMICI.saluteContraerea, scudo: NEMICI.scudoContraerea, scudoMax: NEMICI.scudoContraerea, vivo: 1, distruttoAl: -1, colpitoAl: -1,
    prossimo: 0, raffica: 0, mx: 0, my: 1, mz: 0, sx: 0, sy: 0, sz: 0,   // mx..mz: dove punta la canna; sx..sz: lo scarto
  }));
  // camion e jeep: partono sparsi lungo le loro strade
  s.mezzi = CONVOGLI.map(([strada, tipo, frazione, squadra, lato]) => {
    const L = lunghezze(s.terreno)[strada], tot = L.reduce((a, b) => a + b, 0);
    let t = tot * frazione, seg = 0;
    while (t > L[seg]) { t -= L[seg]; seg++; }
    const m = { strada, tipo, squadra, seg, t, lato, fermo: lato !== 0, x: 0, y: 0, z: 0, ox: 0, oy: 0, oz: 0, fx: 1, fz: 0, vel: lato !== 0 ? 0 : NEMICI.mezzi[tipo].vel, salute: NEMICI.mezzi[tipo].salute, saluteMax: NEMICI.mezzi[tipo].salute, scudo: NEMICI.scudoMezzi[tipo], scudoMax: NEMICI.scudoMezzi[tipo], vivo: 1, distruttoAl: -1, colpitoAl: -1 };
    piazzaMezzo(s, m); m.ox = m.x; m.oy = m.y; m.oz = m.z;
    return m;
  });
  // nel dogfight i bersagli a terra restano dove sono (lontano dall'arena) ma non contano
  s.terraTotale = s.arena && !(s.mis && s.mis.def.attacco) ? 0 : s.aTerra.filter(a => !amica(a.squadra)).length + s.mezzi.filter(m => !amica(m.squadra)).length;
  creaNavi(s);
  creaSommergibili(s);
  creaSbarco(s);
  // fasi: si comincia con un attacco (che però conta solo dal primo contatto e dopo la tregua iniziale)
  s.fase = FASE.ATTACCO; s.faseFino = -1; s.fineAttacco = -100000; s.ingaggio = 0; s.miraZero = 0;
  s.zeri = [];
  // (missioni della campagna, missioni.js) le ondate e la prima ondata (in secondi) sono quelle della missione
  // (C, regole 29) nella scuola di volo gli Zero veri (se la lezione ne ha) e il loro primo arrivo li dice la lezione
  s.ondate = s.scuola ? s.scuola.lez.ondate || [] : s.mis ? s.mis.def.ondate : s.arena ? NEMICI.dogfight.ondate : NEMICI.ondate;
  s.ondata = 0; s.prossimaOndata = s.scuola ? s.scuola.lez.ondata || 0 : s.mis ? Math.round(s.mis.def.primaOndata * 60) : s.arena ? NEMICI.dogfight.primaOndata : NEMICI.primaOndata;
  s.colpiNemici = [];          // traccianti di Zero e contraerea
  s.granate = [];              // granate della contraerea pesante, scoppiano a tempo
  s.lampi = [];                // per la grafica: scoppi, esplosioni (non entrano nell'impronta, la grafica li consuma)
  s.abbattuti = 0; s.distruttiTerra = 0; s.distruttiAerei = 0; s.distruttaContraerea = 0;
  s.zeriTotali = s.ondate.reduce((a, b) => a + b, 0);
  s.ala = [0, 0]; s.colpiPresi = 0; s.motore = 0; s.fuoco = 0; s.spegni = 0; s.salto = null;   // (16/12) danni delle ali del giocatore (ferisci)
  s.salute = NEMICI.saluteGiocatore; s.colpitoAl = -1000; s.invulnerabileFino = 0; s.abbattutoVolte = 0;
}

// fa partire un'ondata: gli Zero arrivano dalla base nemica, in formazione larga, già verso il giocatore
// Nel dogfight nascono dentro l'arena, dalla parte opposta al giocatore (a un paio di chilometri da lui, così li vede
// arrivare), un po' più in alto di lui
function lanciaOndata(s) {
  const n = s.ondate[s.ondata];
  let bx, bz, quota;
  if (s.arena) {
    const A = s.arena;
    let ax = A.cx - s.pos[0], az = A.cz - s.pos[2], la = Math.sqrt(ax * ax + az * az);
    // il giocatore è quasi al centro: nascono davanti a lui
    if (la < 300) { ax = s.dir[0]; az = s.dir[2]; la = Math.sqrt(ax * ax + az * az) || 1; if (la < 0.1) { ax = 0; az = -1; la = 1; } }
    ax /= la; az /= la;
    bx = A.cx + ax * A.raggio * 0.6; bz = A.cz + az * A.raggio * 0.6;
    quota = clamp(s.pos[1] + NEMICI.dogfight.sopra, 350, A.tetto - 400);
  } else {
    const B = s.terreno.base;
    bx = B.cx + B.versoMidwayX * 300; bz = B.cz + B.versoMidwayZ * 300; quota = 650;
  }
  let dx = s.pos[0] - bx, dz = s.pos[2] - bz;
  const l = Math.sqrt(dx * dx + dz * dz) || 1; dx /= l; dz /= l;
  for (let k = 0; k < n; k++) {
    const lato = (k - (n - 1) / 2) * 110;
    s.zeri.push({
      x: bx - dz * lato + dx * 200, y: quota + casuale(s) * (s.arena ? 120 : 250), z: bz + dx * lato + dz * 200,
      ox: 0, oy: 0, oz: 0, fx: dx, fy: 0, fz: dz, vel: NEMICI.velZero, bancata: 0, giro: 0, giroDa: -1000,
      stato: STATO.PATTUGLIA, timer: 0, salute: NEMICI.saluteZero, saluteMax: NEMICI.saluteZero, scudo: NEMICI.scudoZero, scudoMax: NEMICI.scudoZero, vivo: 1, colpitoAl: -1, abbattutoAl: -1,
      prossimoColpo: 0, raffica: 0, lato: 1, id: s.ondata * 10 + k, fuori: 0, fuggito: 0, squadra: GIAPPONE,
      abilita: 1, vitt: -1,
    });
  }
  // (16/12) l'abilità dei piloti dell'ondata: più veterani nel livello difficile e nelle operazioni avanzate
  if (!s.scuola) {   // la scuola di volo resta com'era (niente abilità a caso)
    const op = (s.mis && s.mis.def.operazione) | 0, A = livello(s).abilita;
    const pn = Math.max(0, A[0] - 0.03 * op), pv = A[1] + 0.03 * op;
    let nov = 0, vet = 0;
    for (const z of s.zeri.slice(s.zeri.length - n)) {
      const r = casuale(s);
      z.abilita = r < pn ? 0 : r < pn + pv ? 2 : 1;
      if (z.abilita === 0) nov++; else if (z.abilita === 2) vet++;
    }
    if (vet > nov) s.eventi.push('ondataVeterani'); else if (nov > vet) s.eventi.push('ondataNovellini');
  }
  // (D3, regole 32) l'asso di una missione: nell'ultima ondata il primo Zero ha il doppio di scudo e di salute, ed è annunciato alla radio
  if (s.mis && (s.mis.def.asso || s.mis.assoOnda) && s.ondata === s.ondate.length - 1 && n > 0) {
    const a = s.zeri[s.zeri.length - n];
    a.salute *= 2; a.saluteMax *= 2; a.scudo *= 2; a.scudoMax *= 2; a.asso = 1; a.abilita = 1;
    s.eventi.push('asso');
    // (16/12) il duello: l'asso sfida il giocatore alla radio e la sua scorta (gli altri Zero dell'ondata) si allontana, a
    // girare largo senza sparare, finché l'asso non cade o passano 90 s
    if (n > 1) {
      for (const z of s.zeri.slice(s.zeri.length - n + 1)) z.scorta = 1;
      s.duello = { attivo: 1, fino: s.passo + 5400, sfidaAl: s.passo + 240 };
    }
  }
  s.ondata++;
  s.eventi.push('ondata');
}

// ---- (C, regole 29) lo Zero «docile» della scuola di volo ----
// Un bersaglio per imparare a sparare: vola senza sparare né schivare né inseguire. docile 1 = dritto (resta nell'arena
// girando largo quando si avvicina al bordo); docile 2 = una virata lenta e costante, per imparare a anticipare il tiro.
// Esiste solo nelle partite con `s.scuola`: negli altri voli nessuno Zero ha il campo `docile`, quindi non cambia un bit.
export function zeroScuola(s, x, y, z, fx, fz, docile) {
  const l = Math.sqrt(fx * fx + fz * fz) || 1;
  s.zeri.push({
    x, y, z, ox: x, oy: y, oz: z, fx: fx / l, fy: 0, fz: fz / l, vel: DOCILE.vel, bancata: 0, giro: 0, giroDa: -1000,
    stato: STATO.PATTUGLIA, timer: 0, salute: NEMICI.saluteZero, saluteMax: NEMICI.saluteZero, scudo: NEMICI.scudoZero, scudoMax: NEMICI.scudoZero, vivo: 1, colpitoAl: -1, abbattutoAl: -1,
    prossimoColpo: 0, raffica: 0, lato: s.zeri.length & 1 ? -1 : 1, id: 700 + s.zeri.length, fuori: 0, fuggito: 0, squadra: GIAPPONE,
    docile, quota: y,
  });
  s.zeriTotali++;
}
// (D1, regole 32) un aereo parcheggiato da bombardare nella sessione della scuola (su Spit Island); solo nelle partite con `scuola`
export function bersaglioScuola(s, x, z) {
  s.aTerra.push({ x, y: quotaSuolo(s.terreno, x, z) + 1.8, z, salute: NEMICI.saluteParcheggiato, saluteMax: NEMICI.saluteParcheggiato, scudo: NEMICI.scudoParcheggiato, scudoMax: NEMICI.scudoParcheggiato, vivo: 1, distruttoAl: -1, colpitoAl: -1, tipo: 0, squadra: GIAPPONE, scuola: 1 });
}
const DOCILE = { vel: 62, virata: 0.3, curva: 0.55, bordo: 0.78 };
const _G = [0, 0, 0];
function pilotaDocile(s, z) {
  const dt = 1 / 60, A = s.arena || AREA, D = _G;
  const rx = z.x - A.cx, rz = z.z - A.cz, dr = Math.sqrt(rx * rx + rz * rz);
  D[0] = z.fx; D[1] = (z.quota - z.y) / 600; D[2] = z.fz;
  if (z.docile === 2) { D[0] += -z.fz * DOCILE.curva * z.lato; D[2] += z.fx * DOCILE.curva * z.lato; }
  // verso il bordo dell'arena si torna verso il centro
  if (dr > A.raggio * DOCILE.bordo) { const f = clamp((dr - A.raggio * DOCILE.bordo) / 300, 0, 2); D[0] -= rx / dr * f; D[2] -= rz / dr * f; }
  const lD = Math.sqrt(D[0] * D[0] + D[1] * D[1] + D[2] * D[2]) || 1;
  D[0] /= lD; D[1] /= lD; D[2] /= lD;
  gira(z, D, DOCILE.virata, dt, GIRA_CACCIA);
  z.vel += (DOCILE.vel - z.vel) * 0.8 * dt;
  z.x += z.fx * z.vel * dt; z.y += z.fy * z.vel * dt; z.z += z.fz * z.vel * dt;
}

// ---- un passo dei nemici (dopo il volo del giocatore) ----
// il sole dei nemici: una volta al secondo, dall'ora del cielo del volo (la stessa della grafica)
function aggiornaSole(s) {
  if (!s.progCielo) s.progCielo = programma(s.semeMeteo ?? 1, s.cielo || {});
  const ora = cielo(s.progCielo, s.passo / 60).ora;
  s.sole = direzioneSoleVett(ora, s.sole || [0, 0, 0]);
  s.buio = buio(ora);
  // attacco dal sole solo di giorno e con il sole abbastanza alto da vedercisi dentro (almeno 12° sull'orizzonte)
  s.soleUtile = s.buio < 0.3 && s.sole[1] > 0.2 ? 1 : 0;
  if (s.mis && (s.mis.tema === 'notte' || s.mis.mod === 'notte')) { s.buio = 1; s.soleUtile = 0; }   // (SURVIVAL, ondata di notte) niente sole alle spalle degli Zero
}

export function passoNemici(s, T) {
  if (s.passo % 60 === 0 || !s.sole) aggiornaSole(s);
  aggiornaFase(s);
  aggiornaDuello(s);
  muoviNavi(s);
  muoviSommergibili(s);
  muoviSbarco(s);
  // ondate: la prossima parte quando non resta nessuno Zero che combatte (quelli in fuga o che cadono non contano)
  let inAria = 0;
  for (const z of s.zeri) if ((z.stato !== STATO.FUGGE || z.picchiata) && z.stato !== STATO.CADE) inAria++;
  if (inAria === 0 && s.ondata < s.ondate.length) {
    if (s.prossimaOndata <= 0) s.prossimaOndata = s.passo + (s.arena ? NEMICI.dogfight.pausaOndata : NEMICI.pausaOndata);
    if (s.passo >= s.prossimaOndata) { lanciaOndata(s); s.prossimaOndata = 0; }
  }
  // (16/12) col paracadute aperto, solo nelle difficoltà alte, il pilota è un bersaglio (piccolo): i nemici lo cercano
  const giocatoreVivo = s.passo >= s.fermoFino || pilotaEsposto(s);
  const vg = [s.dir[0] * s.vel, s.dir[1] * s.vel, s.dir[2] * s.vel];   // velocità vera del giocatore
  s.attaccano = 0;
  for (const z of s.zeri) if (z.stato === STATO.INSEGUE || z.stato === STATO.SCHIVA) s.attaccano++;
  // fuori dall'attacco nessuno resta all'inseguimento
  if (s.fase !== FASE.ATTACCO) for (const z of s.zeri) if (z.stato === STATO.INSEGUE) z.stato = STATO.PATTUGLIA;
  let k = 0;
  for (const z of s.zeri) {
    z.ox = z.x; z.oy = z.y; z.oz = z.z;
    if (z.stato === STATO.CADE) { if (cade(s, z)) continue; }
    else pilotaZero(s, z, T, vg, giocatoreVivo);
    s.zeri[k++] = z;
  }
  s.zeri.length = k;
  contraerea(s, vg, giocatoreVivo);
  muoviMezzi(s, giocatoreVivo);
  muoviColpiNemici(s, giocatoreVivo);
}

// camion e jeep avanzano lungo le strade; se il giocatore passa basso entro 1 km, vanno di corsa. Non si passano
// attraverso: chi raggiunge un mezzo più lento gli resta dietro, in colonna (i rottami invece non fermano nessuno).
// Quelli parcheggiati restano dove sono.
function muoviMezzi(s, giocatoreVivo) {
  const dt = 1 / 60, basso = giocatoreVivo && s.pos[1] < 500;
  const inMarcia = s.mezzi.filter(m => m.vivo && !m.fermo), dove = inMarcia.map(m => lungoStrada(s, m));
  for (const m of s.mezzi) {
    m.ox = m.x; m.oy = m.y; m.oz = m.z;
    if (!m.vivo || m.fermo) continue;
    const T = NEMICI.mezzi[m.tipo];
    const dx = s.pos[0] - m.x, dz = s.pos[2] - m.z;
    let voluta = basso && dx * dx + dz * dz < 1000 * 1000 ? T.corsa : T.vel;
    // il mezzo vivo più vicino davanti sulla stessa strada: sotto TALLONE metri si va alla sua velocità, sotto metà si frena
    const i = inMarcia.indexOf(m), giro = lunghezze(s.terreno)[m.strada].reduce((a, b) => a + b, 0);
    let davanti = null, varco = Infinity;
    for (let k = 0; k < inMarcia.length; k++) {
      const o = inMarcia[k];
      if (k === i || o.strada !== m.strada) continue;
      let g = dove[k] - dove[i]; if (g <= 0) g += giro;
      if (g < varco) { varco = g; davanti = o; }
    }
    if (davanti && varco < TALLONE) voluta = Math.min(voluta, davanti.vel * clamp((varco - TALLONE / 2) / (TALLONE / 2), 0, 1));
    m.vel += clamp(voluta - m.vel, -4 * dt, 4 * dt);       // accelera e frena dolcemente
    m.t += m.vel * dt;
    const L = lunghezze(s.terreno)[m.strada];
    while (m.t > L[m.seg]) { m.t -= L[m.seg]; m.seg = (m.seg + 1) % L.length; }
    piazzaMezzo(s, m);
  }
}

const _D = [0, 0, 0];

// il ciclo delle fasi (vedi FASE)
// il duello con l'asso (vedi lanciaOndata): la sfida alla radio dopo 4 s; finisce con l'asso o dopo 90 s e la scorta torna
function aggiornaDuello(s) {
  const D = s.duello;
  if (!D || !D.attivo) return;
  if (D.sfidaAl > 0 && s.passo >= D.sfidaAl) { D.sfidaAl = 0; s.eventi.push('assoSfida'); }
  let vivo = false;
  for (const z of s.zeri) if (z.asso && z.vivo && z.stato !== STATO.CADE) { vivo = true; break; }
  if (!vivo || s.passo >= D.fino) { D.attivo = 0; for (const z of s.zeri) z.scorta = 0; }
}
const inDuello = (s, z) => z.scorta && s.duello && s.duello.attivo;

function iniziaAttacco(s) { s.fase = FASE.ATTACCO; s.faseFino = -1; s.eventi.push('attacco'); }
function aggiornaFase(s) {
  const L = livello(s);
  if (s.fase === FASE.ATTACCO && s.faseFino >= 0 && s.passo >= s.faseFino) {
    s.fase = FASE.CALMA; s.fineAttacco = s.passo;
    const C = s.arena ? NEMICI.dogfight.calma[s.difficile ? 1 : 0] : L.calma;
    s.faseFino = s.passo + C[0] + Math.floor(casuale(s) * (C[1] - C[0]));
    s.eventi.push('calma');
  } else if (s.fase === FASE.CALMA && s.passo >= s.faseFino && s.arena) iniziaAttacco(s);   // dogfight: subito di nuovo
  else if (s.fase === FASE.CALMA && s.passo >= s.faseFino) {
    s.fase = FASE.ORBITA; s.faseFino = L.orbitaMax ? s.passo + L.orbitaMax : -1;
    s.eventi.push('orbita');
  } else if (s.fase === FASE.ORBITA && s.faseFino >= 0 && s.passo >= s.faseFino) iniziaAttacco(s);
  // il giocatore ha colpito uno Zero: si difendono (ma mai due attacchi troppo vicini)
  if (s.ingaggio && s.fase !== FASE.ATTACCO && s.passo - s.fineAttacco >= L.minTra) iniziaAttacco(s);
  s.ingaggio = 0;
  // nel livello facile, quando non attaccano, l'aereo si rimette in sesto piano piano (1 punto al secondo)
  if (L.ricarica && s.fase !== FASE.ATTACCO && s.passo % 60 === 0 && s.salute > 0 && s.salute < NEMICI.saluteGiocatore) s.salute++;
}

// le schivate (2/12): al posto della piroetta e delle forbici ogni 50 passi, le difese che si insegnavano ai piloti.
//   VIRATA   break: virata stretta quasi in piano verso il lato da cui arriva il giocatore (chi gli vira contro lo
//            costringe a passare oltre); ogni tanto, dopo 2,5 s, la inverte (forbici)
//   SPLIT    split-S: si rovescia e tira giù, esce dalla parte opposta più in basso (solo con 600 m d'aria sotto)
//   SPIRALE  spirale in salita: cambia velocità con quota, il giocatore che lo segue rallenta
//   IMMELMANN mezzo looping verso l'alto e mezzo tonneau: esce nella direzione opposta, più in alto e più lento
//            (solo al livello che la usa, con aria sopra e sotto)
//   FORBICI  (16/12) scissors: inverte la virata ogni 1,25 s con la velocità calata, perché chi lo segue gli scorra davanti
//   SOLE     (16/12) rottura verso il sole: sale e punta il sole (s.sole), così il giocatore in coda lo perde nell'abbaglio;
//            solo di giorno (s.soleUtile) e se lo Zero sta già verso il sole rispetto al giocatore
const MOSSA = { VIRATA: 0, SPLIT: 1, SPIRALE: 2, IMMELMANN: 3, FORBICI: 4, SOLE: 5 };
function iniziaSchivata(s, z, ux, uz) {
  z.stato = STATO.SCHIVA;
  z.timer = s.passo + 150 + Math.floor(casuale(s) * 120);
  // da che parte sta il giocatore (destra positiva): si vira verso di lui, una volta su quattro dall'altra parte
  const lato = ux * -z.fz + uz * z.fx >= 0 ? 1 : -1;
  z.lato = casuale(s) < 0.25 ? -lato : lato;
  z.giroDa = s.passo;
  const alto = z.y - quotaSolida(s.terreno, z.x, z.z), r = casuale(s);
  const ab = z.asso ? 2 : z.abilita === undefined ? 1 : z.abilita;
  // verso il sole: il sole dev'essere dalla parte dello Zero rispetto al giocatore (ux, uz va dallo Zero al giocatore)
  const soleOk = !s.scuola && s.soleUtile && s.sole && -(ux * s.sole[0] + uz * s.sole[2]) > -0.3 && alto > 250;
  if (s.scuola) z.mossa = alto > 600 && r < 0.25 ? MOSSA.SPLIT : r < 0.45 ? MOSSA.SPIRALE : MOSSA.VIRATA;   // la scuola di volo resta com'era
  else if (ab === 2) z.mossa = soleOk && r < 0.3 ? MOSSA.SOLE : alto > 900 && r < 0.55 ? MOSSA.SPLIT : r < 0.75 ? MOSSA.FORBICI : MOSSA.VIRATA;   // il veterano le conosce tutte
  else if (ab === 0) z.mossa = r < 0.35 ? MOSSA.SPIRALE : MOSSA.VIRATA;   // il novellino: virata e basta
  else z.mossa = alto > 600 && r < 0.25 ? MOSSA.SPLIT : r < 0.45 ? MOSSA.SPIRALE : soleOk && r < 0.55 ? MOSSA.SOLE : r < 0.7 ? MOSSA.FORBICI : MOSSA.VIRATA;
  if (z.mossa === MOSSA.SOLE && s.passo >= (s.soleMossaFino | 0)) { s.soleMossaFino = s.passo + 1500; s.eventi.push('zeroSole'); }
  // Immelmann: nel livello che la usa, con 350 m d'aria sotto e almeno 700 m al soffitto, una volta su cinque
  const I = z.asso ? Math.max(ASSO.immelmann, livello(s).immelmann) : livello(s).immelmann * abil(z).imm, tetto = s.arena ? s.arena.tetto : 2400;
  if (I && alto > 350 && z.y < tetto - 700 && casuale(s) < I) {
    z.mossa = MOSSA.IMMELMANN; z.imm = 0;
    const l = Math.sqrt(z.fx * z.fx + z.fz * z.fz) || 1; z.hx = z.fx / l; z.hz = z.fz / l;   // la rotta di partenza
    z.timer = s.passo + 270;                                  // il giro completo dura 4-5 s
  }
}
// vicino al suolo le ali tornano su in fretta e si tira di più (si rischia la pelle, non la grazia)
const GIRA_EMERGENZA = { rollio: 2.2, bancaMax: PI, timone: 0.4 };

// (16/12) il bersaglio di uno Zero all'inseguimento: il novellino non cambia mai (guarda solo il giocatore); il normale passa a
// un gregario che gli è molto più vicino del giocatore (meno di 0,55 volte la distanza); il veterano anche a uno più lontano
// (0,85) e, se il gregario è già ferito, quasi sempre. Dura 8 s, o finché il giocatore non gli si mette in coda a meno di 500 m.
function scegliVittima(s, z, vit, distG, T) {
  if (z.abilita === 0 || !s.gregariVivi) { z.vitt = -1; return; }
  if (vit) {
    const gx = s.pos[0] - z.x, gy = s.pos[1] - z.y, gz = s.pos[2] - z.z, gd = Math.sqrt(gx * gx + gy * gy + gz * gz) || 1;
    if (s.passo > z.vittFino || (gd < 500 && -(T[0] * gx + T[1] * gy + T[2] * gz) / gd > 0.9)) z.vitt = -1;
    return;
  }
  const dxg = s.pos[0] - z.x, dyg = s.pos[1] - z.y, dzg = s.pos[2] - z.z, dg = Math.sqrt(dxg * dxg + dyg * dyg + dzg * dzg) || 1;
  let meglio = null, dm = 1e18;
  for (const a of s.stormo) {
    if (!a.gregario || !a.vivo) continue;
    const ex = a.x - z.x, ey = a.y - z.y, ez = a.z - z.z, d2 = ex * ex + ey * ey + ez * ez, d = Math.sqrt(d2);
    const soglia = z.abilita === 2 ? (a.salute < a.saluteMax * 0.6 ? 1.1 : 0.85) : 0.55;
    if (d < dg * soglia && d2 < dm) { dm = d2; meglio = a; }
  }
  if (meglio) {
    z.vitt = meglio.id; z.vittFino = s.passo + 480;
    if (s.passo >= (s.vittimaFino | 0)) { s.vittimaFino = s.passo + 900; s.eventi.push('gregarioAttaccato'); }
  }
}

function pilotaZero(s, z, T, vg, giocatoreVivo) {
  if (z.docile) { pilotaDocile(s, z); return; }   // il bersaglio della scuola di volo (zeroScuola)
  const N = NEMICI, dt = 1 / 60, AB = abil(z);
  // (16/12) il bersaglio: di solito il giocatore (P, vg), ma un Zero che ha scelto un gregario (z.vitt) punta a lui
  let P = s.pos, vit = null;
  if (z.vitt >= 0) {
    if (z.stato === STATO.INSEGUE) for (const a of s.stormo) if (a.id === z.vitt) { vit = a; break; }
    if (vit && vit.vivo) { P = _VP; P[0] = vit.x; P[1] = vit.y; P[2] = vit.z; vg = _VV; vg[0] = vit.fx * vit.vel; vg[1] = vit.fy * vit.vel; vg[2] = vit.fz * vit.vel; }
    else { z.vitt = -1; vit = null; }
  }
  const dx = P[0] - z.x, dy = P[1] - z.y, dz = P[2] - z.z;
  const dist = Math.sqrt(dx * dx + dy * dy + dz * dz) || 1;
  const ux = dx / dist, uy = dy / dist, uz = dz / dist;          // dallo Zero verso il giocatore
  const allineato = z.fx * ux + z.fy * uy + z.fz * uz;           // 1: il giocatore è davanti al muso
  // il giocatore ha lo Zero davanti al muso? (cioè ce l'ha in coda)
  // (24/11, Davide: «più difficili da abbattere, più piroette») lo sentono prima, e anche quando li si colpisce
  const minacciato = giocatoreVivo && !vit && dist < 1000 && -(T[0] * ux + T[1] * uy + T[2] * uz) > 0.93;
  const colpito = s.passo - z.colpitoAl < 40;

  // decisioni, ogni 6 passi (sfasate tra gli Zero)
  if ((s.passo + z.id) % 6 === 0) {
    // (16/12) due veterani all'inseguimento si coordinano (z.coordinata): il cacciatore si tuffa prima (esca a 1,4 volte la distanza)
    // e la tenaglia si allarga di più (1,6 volte)
    z.coordinata = 0;
    if (z.stato === STATO.INSEGUE && z.abilita === 2 && !z.asso && !s.scuola) for (const o of s.zeri) if (o !== z && o.vivo && o.stato === STATO.INSEGUE && o.abilita === 2 && !o.asso) { z.coordinata = 1; break; }
    // la coppia: il compagno è l'altro Zero all'inseguimento entro 2,5 km; l'id più basso fa l'esca
    if (z.stato !== STATO.INSEGUE) { z.ruolo = 0; z.tuffo = 0; z.vitt = -1; }
    else if (livello(s).coppia && !s.scuola && !z.asso && s.soleUtile) {
      let c = null, dc = 2500 * 2500;
      for (const o of s.zeri) if (o !== z && o.vivo && o.stato === STATO.INSEGUE && !o.asso) { const d2 = (o.x - z.x) ** 2 + (o.y - z.y) ** 2 + (o.z - z.z) ** 2; if (d2 < dc) { dc = d2; c = o; } }
      const nuovo = c && !z.ruolo;
      z.ruolo = c ? (z.id < c.id ? 1 : 2) : 0; z.compagno = c ? c.id : -1;
      if (nuovo) { z.ruoloDa = s.passo; z.tuffo = 0; if (s.passo >= (s.coppiaFino | 0)) { s.coppiaFino = s.passo + 900; s.eventi.push('zeroCoppia'); } }
      if (z.ruolo === 2 && !z.tuffo && c) {
        // il cacciatore si tuffa: l'esca è vicina al giocatore, o è stata colpita, o ha aspettato abbastanza
        const ex = P[0] - c.x, ey = P[1] - c.y, ez = P[2] - c.z;
        const px = P[0] - z.x, py = P[1] - z.y, pz = P[2] - z.z;
        // ... o il cacciatore ha già la quota (200 m sopra) ed è a meno di 1,8 km
        const incima = py < -200 && px * px + py * py + pz * pz < 1800 * 1800;
        if (ex * ex + ey * ey + ez * ez < (COPPIA.esca * (z.coordinata ? 1.4 : 1)) ** 2 || incima || s.passo - z.ruoloDa > COPPIA.attesa) z.tuffo = 1;
      }
      if (colpito && c && s.passo >= (s.aiutoFino | 0)) {   // sotto attacco: chiama aiuto, il compagno attacca subito
        s.aiutoFino = s.passo + 600; s.eventi.push('zeroAiuto');
        c.tuffo = 1; c.prossimoColpo = Math.min(c.prossimoColpo, s.passo + 10);
      }
    }
    if (z.stato === STATO.INSEGUE && !z.ruolo && !z.asso && !s.scuola) scegliVittima(s, z, vit, dist, T);
    if (z.stato === STATO.INSEGUE && z.abilita === 0 && !vit && casuale(s) < 0.012) { z.errore = s.passo + 150; z.erLato = casuale(s) < 0.5 ? -1 : 1; }   // il novellino sbaglia mira
    if (inDuello(s, z)) { if (z.stato === STATO.INSEGUE) z.stato = STATO.PATTUGLIA; }   // la scorta lascia il duello all'asso
    else if (z.stato === STATO.PATTUGLIA && s.fase === FASE.ATTACCO && giocatoreVivo && dist < 4500 && (z.asso || s.attaccano < livello(s).attaccanti)) {
      z.stato = STATO.INSEGUE; s.attaccano++;
      // il pilota ci mette un attimo a prendere la mira: niente colpi per un po'
      const [r0, r1] = NEMICI.reazione, rz = z.asso ? ASSO.reazione : AB.reazione;   // l'asso ci mette meno a prendere la mira
      z.prossimoColpo = Math.max(z.prossimoColpo, s.passo + Math.floor((r0 + casuale(s) * (r1 - r0)) * rz));
    }
    else if (z.stato === STATO.INSEGUE) {
      if (!giocatoreVivo) z.stato = STATO.PATTUGLIA;
      else if (s.scuola && !z.asso && z.salute <= N.saluteZero * livello(s).fuga && !z.fuggito && casuale(s) < livello(s).fugaProb) { z.stato = STATO.FUGGE; z.fuggito = 1; z.timer = s.passo + 300 + Math.floor(casuale(s) * 120); }
      else if (!s.scuola && !z.asso && !z.rientro && z.salute <= N.saluteZero * livello(s).fuga * AB.fuga && casuale(s) < livello(s).fugaProb) {
        // (16/12) danneggiato: non torna più all'attacco, rientra alla base (z.rientro), in picchiata finché il giocatore è alle costole
        z.stato = STATO.FUGGE; z.fuggito = 1; z.rientro = 1; z.vitt = -1; z.timer = s.passo + 1e9; s.eventi.push('zeroRientro');
      }
      else if (z.abilita === 2 && !z.asso && minacciato && s.passo >= (z.picchiataFino | 0) && (z.salute + z.scudo <= (z.saluteMax + z.scudoMax) * 0.6 || (s.gregariVivi && s.attaccano <= 1)) && casuale(s) < 0.5) {
        // il veterano in svantaggio (ferito, o solo contro il giocatore e i suoi gregari) rompe lo scontro in picchiata
        z.stato = STATO.FUGGE; z.picchiata = 1; z.timer = s.passo + 360; z.picchiataFino = s.passo + 1500;
      }
      else if ((minacciato || colpito) && casuale(s) < (colpito ? 0.6 : 0.45) * AB.schiva + (z.asso ? 0.25 : 0)) iniziaSchivata(s, z, ux, uz);
    } else if (z.stato === STATO.SCHIVA && s.passo >= z.timer) z.stato = giocatoreVivo ? STATO.INSEGUE : STATO.PATTUGLIA;
    else if (z.stato === STATO.FUGGE && s.passo >= z.timer) { z.stato = STATO.PATTUGLIA; z.picchiata = 0; }   // torna in fila per attaccare
  }

  // direzione voluta
  let vVoluta = N.velZero;
  const D = _D;
  const Rx = -z.fz, Rz = z.fx, lR = Math.sqrt(Rx * Rx + Rz * Rz) || 1;   // destra dello Zero, orizzontale
  const orbita = s.fase === FASE.ORBITA && giocatoreVivo && dist < 7000;
  const scorta = inDuello(s, z) && giocatoreVivo && dist < 7000;
  if (z.stato === STATO.PATTUGLIA && (orbita || scorta || (s.fase === FASE.ATTACCO && giocatoreVivo && dist < 4500))) {
    // ATTACCO, in attesa del proprio turno: largo giro attorno al giocatore a 900-1300 m, un po' più in alto.
    // ORBITA: gli ronzano attorno a 300-500 m, senza sparare
    const rx = -dx, rz = -dz, lr = Math.sqrt(rx * rx + rz * rz) || 1;
    const G = NEMICI.dogfight, raggio = scorta ? 2200 + (z.id % 5) * 100 : orbita ? 300 + (z.id % 5) * 50 : s.arena ? G.giro + (z.id % 5) * G.passoGiro : 900 + (z.id % 5) * 100, verso = z.id & 1 ? 1 : -1;
    const fuori = clamp((lr - raggio) / 300, -1, 1);
    D[0] = (-rz / lr) * verso - (rx / lr) * fuori; D[1] = (P[1] + 180 - z.y) / 400; D[2] = (rx / lr) * verso - (rz / lr) * fuori;
  } else if (z.stato === STATO.PATTUGLIA) {
    // CALMA (o giocatore giù): cerchio largo sopra la loro base, a 750 m, in formazione (nel dogfight sopra l'arena)
    const centro = s.arena || s.terreno.base, alto = s.arena ? NEMICI.dogfight.quotaCalma : 750;
    const cx = centro.cx - z.x, cz = centro.cz - z.z, lc = Math.sqrt(cx * cx + cz * cz) || 1;
    const tg = lc > 900 ? 0.2 : 1;                  // lontano: punta alla base; vicino: gira intorno
    D[0] = cx / lc * (1 - tg) + (-cz / lc) * tg; D[1] = (alto - z.y) / 600; D[2] = cz / lc * (1 - tg) + (cx / lc) * tg;
  } else if (z.stato === STATO.INSEGUE) {
    // da lontano: punta a un punto dietro il giocatore (per mettersi in coda); da vicino: mira con l'anticipo
    let px, py, pz;
    const Lv = livello(s);
    if (z.ruolo === 1 && dist > 650) {
      // esca: dritto addosso al giocatore, un filo più in basso, col suo anticipo
      const t = dist / 120;
      px = P[0] + vg[0] * t; py = P[1] + vg[1] * t - 30; pz = P[2] + vg[2] * t;
    } else if (z.ruolo === 2 && !z.tuffo) {
      // cacciatore, in attesa: sale al punto sopra il giocatore dalla parte del sole
      // (davanti al giocatore di qualche secondo di volo, altrimenti non lo raggiunge mai)
      px = P[0] + s.sole[0] * COPPIA.sole + vg[0] * COPPIA.avanti; pz = P[2] + s.sole[2] * COPPIA.sole + vg[2] * COPPIA.avanti;
      py = Math.min(P[1] + s.sole[1] * COPPIA.sole, s.arena ? s.arena.tetto - 250 : 2200);
    } else if (z.ruolo === 2 && dist > 650) {
      // cacciatore in picchiata: intercetta il giocatore (nessun giro dietro)
      const t = dist / 130;
      px = P[0] + vg[0] * t; py = P[1] + vg[1] * t; pz = P[2] + vg[2] * t;
    } else if (dist > 650) {
      const dietro = clamp(dist * 0.25, 60, 220);
      px = P[0] - T[0] * dietro; py = P[1] - T[1] * dietro + (z.abilita === 2 && dist > 900 ? 250 : 0); pz = P[2] - T[2] * dietro;   // il veterano arriva dall'alto
      // in coppia: con un altro Zero all'attacco il secondo (id dispari) arriva di lato e più in alto, l'altro in coda:
      // il giocatore non può fuggire a tutti e due. Più si è vicini meno ci si allarga (da 650 m si mira dritto).
      if (s.attaccano >= 2 && Lv.coppia && !s.scuola) {   // la scuola di volo resta prevedibile: niente accerchiamenti
        const lat = (z.id & 1 ? 1 : -1) * Lv.coppia * (z.coordinata ? 1.6 : 1) * clamp((dist - 650) / 350, 0, 1);
        const rl = Math.sqrt(T[0] * T[0] + T[2] * T[2]) || 1;
        px += -T[2] / rl * lat; pz += T[0] / rl * lat; py += (z.id & 1) * Lv.coppia * 0.3;
      }
    } else {
      // il colpo arriva dopo tVolo secondi e cade: si punta un po' più in alto (metà di g·t², cioè 4,9·t²).
      // Al livello difficile il tempo di volo si corregge sul punto dove sarà il giocatore (non dove è adesso);
      // al livello facile si corregge solo in parte (Lv.anticipo) e i colpi finiscono dietro
      let tVolo = dist / N.velColpoZero;
      if (Lv.anticipo >= 1 || z.asso) {
        const ex = dx + vg[0] * tVolo, ey = dy + vg[1] * tVolo, ez = dz + vg[2] * tVolo;
        tVolo = Math.sqrt(ex * ex + ey * ey + ez * ez) / N.velColpoZero;
      }
      const a = z.asso ? 1 : Lv.anticipo * AB.anticipo;   // l'asso anticipa sempre al massimo
      px = P[0] + vg[0] * tVolo * a; py = P[1] + vg[1] * tVolo * a + 4.9 * tVolo * tVolo * a; pz = P[2] + vg[2] * tVolo * a;
    }
    if (z.errore > s.passo) { px += -uz * z.erLato * 250; pz += ux * z.erLato * 250; }   // il novellino sbaglia la mira
    D[0] = px - z.x; D[1] = py - z.y; D[2] = pz - z.z;
    z.allMira = (z.fx * D[0] + z.fy * D[1] + z.fz * D[2]) / (Math.sqrt(D[0] * D[0] + D[1] * D[1] + D[2] * D[2]) || 1);   // quanto il muso è sul punto di mira (con l'anticipo)
    // troppo vicino e di fronte: passa oltre invece di speronare
    if (dist < 70 && allineato > 0.5) { D[1] += 60; }
    vVoluta = dist > 900 || (z.ruolo === 2 && !z.tuffo) ? N.velFuga : N.velZero * (z.asso ? ASSO.vel : AB.vel);
    // primo contatto: da qui conta la durata dell'attacco
    if (dist < 900 && s.fase === FASE.ATTACCO && s.faseFino < 0 && s.passo >= treguaDi(s)) {
      const L = livello(s);
      s.faseFino = s.passo + L.attacco[0] + Math.floor(casuale(s) * (L.attacco[1] - L.attacco[0]));
    }
  } else if (z.stato === STATO.SCHIVA) {
    // le manovre di difesa vere (vedi iniziaSchivata). Le ali hanno il loro tempo per girare (gira): un cambio di lato
    // dura un secondo buono, non un lampo
    const alto = z.y - quotaSolida(s.terreno, z.x, z.z);
    if (z.mossa === MOSSA.IMMELMANN && z.imm === 0 && (z.vel < 62 || z.y > (s.arena ? s.arena.tetto - 250 : 2200))) z.mossa = MOSSA.VIRATA;   // senza fiato o al soffitto: niente looping
    if (z.mossa === MOSSA.SPLIT && (z.fy < -0.55 || alto < 600)) z.mossa = MOSSA.VIRATA;     // giù abbastanza: si riprende
    if (z.mossa === MOSSA.SPIRALE && (z.vel < 70 || z.y > (s.arena ? s.arena.tetto - 250 : 2200))) z.mossa = MOSSA.VIRATA;
    if (z.mossa === MOSSA.IMMELMANN) {
      // fase 0: tira su fino alla verticale; fase 1: dalla cima si rovescia e riparte nella direzione opposta
      if (z.imm === 0 && z.fy > 0.9) z.imm = 1;
      if (z.imm === 1 && z.fx * -z.hx + z.fz * -z.hz > 0.85) z.mossa = MOSSA.VIRATA;
    }
    if (z.mossa === MOSSA.IMMELMANN) {
      if (z.imm === 0) { D[0] = z.hx * 0.3; D[1] = 1; D[2] = z.hz * 0.3; }
      else { D[0] = -z.hx; D[1] = 0.1; D[2] = -z.hz; }
    } else if (z.mossa === MOSSA.SPLIT) {
      // split-S: si rovescia e tira verso il basso, il muso passa per la verticale e torna indietro più in basso
      D[0] = -z.fx * 0.25; D[1] = -1; D[2] = -z.fz * 0.25;
    } else if (z.mossa === MOSSA.SPIRALE) {
      // spirale in salita: virata larga e cabrata, scambia velocità con quota
      D[0] = z.fx * 0.45 + Rx / lR * z.lato * 0.7; D[1] = 0.6; D[2] = z.fz * 0.45 + Rz / lR * z.lato * 0.7;
    } else if (z.mossa === MOSSA.FORBICI) {
      // scissors: un secondo e un quarto da un lato, poi dall'altro, quasi in piano
      const fase = Math.floor((s.passo - z.giroDa) / 75) % 2 ? -1 : 1;
      D[0] = z.fx * 0.1 + Rx / lR * z.lato * fase; D[1] = 0.05; D[2] = z.fz * 0.1 + Rz / lR * z.lato * fase;
    } else if (z.mossa === MOSSA.SOLE) {
      // rottura verso il sole: sale (almeno 0,2 di pendenza) puntando la direzione del sole
      const hl = Math.sqrt(s.sole[0] * s.sole[0] + s.sole[2] * s.sole[2]) || 1;
      D[0] = s.sole[0] / hl; D[1] = Math.max(0.2, s.sole[1]); D[2] = s.sole[2] / hl;
    } else {
      // virata stretta (break) verso un lato, quasi in piano; dopo 2,5 s può invertirla (forbici), di rado
      if (s.passo - z.giroDa >= 150 && (s.passo + z.id) % 30 === 0 && casuale(s) < 0.35) { z.lato = -z.lato; z.giroDa = s.passo; }
      D[0] = z.fx * 0.15 + Rx / lR * z.lato; D[1] = 0.08; D[2] = z.fz * 0.15 + Rz / lR * z.lato;
    }
    vVoluta = z.mossa === MOSSA.FORBICI ? N.velSchiva * 0.85 : N.velSchiva;
  } else if (z.rientro) {
    // (16/12) rientro alla base (o al centro dell'arena): dritto, in picchiata se il giocatore è vicino, poi in cerchio a 750 m
    const B = s.arena || s.terreno.base, bx = B.cx - z.x, bz = B.cz - z.z, lb = Math.sqrt(bx * bx + bz * bz) || 1;
    const tg = lb > 700 ? 0 : 1, fondo = quotaSolida(s.terreno, z.x, z.z) + 150;
    D[0] = bx / lb * (1 - tg) + (-bz / lb) * tg; D[2] = bz / lb * (1 - tg) + (bx / lb) * tg;
    D[1] = giocatoreVivo && dist < 1500 && z.y > fondo + 200 ? -0.5 : (750 - z.y) / 600;
    vVoluta = N.velFuga;
  } else {
    // fuga: lontano dal giocatore e in picchiata fino a 150 m (il veterano più ripido e più veloce)
    const fondo = quotaSolida(s.terreno, z.x, z.z) + 150;
    D[0] = -ux; D[1] = z.picchiata ? (z.y > fondo + 800 ? -0.7 : 0.15) : z.y > fondo ? -0.5 : 0.1; D[2] = -uz;   // la picchiata del veterano si raddrizza a 950 m dal suolo (a 150 m/s ci vogliono ~400 m per tirare su)
    vVoluta = z.picchiata ? 135 : N.velFuga;
  }

  // sicurezza: suolo davanti (2,5 s) e confine dell'area hanno la precedenza
  const avanti = Math.max(quotaSolida(s.terreno, z.x + z.fx * z.vel * 2.5, z.z + z.fz * z.vel * 2.5), quotaSolida(s.terreno, z.x, z.z));
  const libero = z.y - avanti;
  const lD = Math.sqrt(D[0] * D[0] + D[1] * D[1] + D[2] * D[2]) || 1;
  D[0] /= lD; D[1] /= lD; D[2] /= lD;
  // (16/12) il margine cresce con la picchiata (3,5 s di discesa): le manovre difensive non finiscono più in mare
  const margine = 120 + Math.max(0, -z.fy) * z.vel * 3.5;
  if (libero < margine) { D[1] = Math.max(D[1], (margine - libero) / 60); }
  if (z.y > (s.arena ? s.arena.tetto - 150 : 2400)) D[1] = Math.min(D[1], -0.2);
  const ax = z.x - AREA.cx, az = z.z - AREA.cz, da = Math.sqrt(ax * ax + az * az);
  if (da > AREA.raggio - 200) { const f = clamp((da - AREA.raggio + 200) / 300, 0, 2); D[0] -= ax / da * f; D[2] -= az / da * f; }
  // dogfight: anche gli Zero restano nell'arena (appena fuori dal bordo tornano dentro)
  if (s.arena) {
    const A = s.arena, rx = z.x - A.cx, rz = z.z - A.cz, dr = Math.sqrt(rx * rx + rz * rz);
    if (dr > A.raggio + 150) { const f = clamp((dr - A.raggio - 150) / 300, 0, 2); D[0] -= rx / dr * f; D[2] -= rz / dr * f; }
  }

  // (2/12) via il tonneau di 40 passi a ogni schivata (la piroetta di cui parlava Davide): ora la virata e le ali le
  // fa gira, con i tempi di un aereo vero. Nelle schivate si tira un quarto in più, non la metà
  // (regole N) il punto debole dello Zero: oltre `velDura` m/s i comandi si induriscono e la virata cala fino al 45% in meno
  // (a `velDura` + 35 m/s). Chi lo insegue in picchiata o in velocità lo gira attorno; i veterani lo sanno e non tirano a quella velocità
  const dura = s.scuola ? 1 : 1 - 0.45 * clamp((z.vel - NEMICI.velDura) / 35, 0, 1);
  gira(z, D, N.virataZero * dura * (z.stato === STATO.SCHIVA ? 1.25 : 1) * (z.asso ? ASSO.virata : AB.virata), dt, libero < 90 ? GIRA_EMERGENZA : GIRA_CACCIA);

  // velocità come per il giocatore: si rallenta in salita e si accelera in picchiata; e le virate strette costano
  // (oltre 1,5 g, 0,9 m/s² per ogni g in più)
  const costo = z.carico > 1.5 ? (z.carico - 1.5) * 0.9 : 0;
  z.vel += ((vVoluta - z.vel) * 0.8 - 9.8 * z.fy * 0.6 - costo) * dt;
  z.vel = clamp(z.vel, 55, 150);
  z.x += z.fx * z.vel * dt; z.y += z.fy * z.vel * dt; z.z += z.fz * z.vel * dt;
  // muro dell'area
  const bx = z.x - AREA.cx, bz = z.z - AREA.cz, db = Math.sqrt(bx * bx + bz * bz);
  if (db > AREA.muro) { z.x = AREA.cx + bx * AREA.muro / db; z.z = AREA.cz + bz * AREA.muro / db; }
  if (s.arena) {
    const A = s.arena, rx = z.x - A.cx, rz = z.z - A.cz, dr = Math.sqrt(rx * rx + rz * rz), m = A.raggio + A.muro;
    if (dr > m) { z.x = A.cx + rx * m / dr; z.z = A.cz + rz * m / dr; }
  }

  // fuoco: a raffiche, solo con il giocatore davanti al muso e abbastanza vicino
  const L = livello(s);
  if (z.stato === STATO.INSEGUE && !(z.ruolo === 2 && !z.tuffo) && s.fase === FASE.ATTACCO && giocatoreVivo && s.passo >= treguaDi(s) && dist < N.portataZero * (z.asso ? ASSO.portata : AB.portata) && (z.abilita === 2 && !z.asso ? z.allMira > AB.mira : allineato > L.mira - (z.asso ? ASSO.mira : AB.cono)) && s.passo >= z.prossimoColpo) {
    z.prossimoColpo = s.passo + Math.max(2, Math.round(N.cadenzaZero * AB.cad));
    z.raffica++;
    if (z.raffica >= L.raffica / N.cadenzaZero * AB.raffica) { z.raffica = 0; z.prossimoColpo = s.passo + Math.floor(N.pausaRaffica * AB.pausa); }
    if (vit) zeroSparaGregario(s, z, vit, AB.disp);   // contro un gregario: colpi finti a probabilità (i veri sono solo per il giocatore)
    else {
      spara(s, z.x + z.fx * 5, z.y + z.fy * 5, z.z + z.fz * 5, z.fx, z.fy, z.fz, N.velColpoZero, L.dispersione * (z.asso ? ASSO.dispersione : AB.disp), N.vitaColpoZero, L.danno, 0);
      s.eventi.push('sparoNemico');
    }
  }

  // urto col suolo
  if (z.y <= quotaSolida(s.terreno, z.x, z.z) + 2) abbatti(s, z, true);
}

// Le virate da pilota (2/12, Davide: «il nemico non deve fare quelle piroette rapide che sono irreali, deve fare reali
// movimenti da dogfighting»). Prima il muso girava dritto verso D a `virata` rad/s e le ali si piegavano solo da vedere,
// in un decimo di secondo: cambi di lato a scatti, più il tonneau di 40 passi a ogni schivata. Un aereo vero invece
// inclina le ali (con un limite di rollio) e tira la cloche: è la portanza a portarlo lungo la curva. Per invertire la
// virata deve passare per le ali livellate; per scendere in fretta si rovescia e tira (split-S). Qui, a ogni passo:
//   1. la curva voluta: verso D, al massimo `virata` rad/s (meno se D è quasi davanti: la mira si prende con calma);
//   2. la bancata che serve: la portanza deve dare la spinta verso il centro della curva e reggere il peso,
//      φ = atan2(parte di lato, parte in su + g·cos(beccheggio)), entro bancaMax;
//   3. le ali vanno verso quella bancata a `rollio` rad/s al massimo, per la via più corta;
//   4. si tira lungo l'asse delle ali di adesso quanto serve (con le ali storte si tira meno, si spinge al massimo
//      di mezzo g): la portanza meno il peso piega la traiettoria. In più un filo di pedaliera per la mira fine.
// `bancata` resta nella misura che legge la grafica (angolo = bancata × 1,25, positiva = ala destra giù), ma ora va
// oltre ±1: rovesciati è ±π/1,25. `carico`: i g tirati (la velocità ne paga il costo, vedi pilotaZero).
export const GIRA_CACCIA = { rollio: 1.5, bancaMax: PI, timone: 0.3 };
export const GIRA_BOMBARDIERE = { rollio: 0.45, bancaMax: 0.55, timone: 0.04 };
const GRAV = 9.8, MIRA_K = 3;
// un angolo riportato tra −π e π
const avvolgi = a => a - DUE_PI * Math.floor((a + PI) / DUE_PI);
export const bancataVera = b => avvolgi(b * 1.25) / 1.25;
export function gira(z, D, virata, dt, o = GIRA_CACCIA) {
  const v = z.vel > 30 ? z.vel : 30;
  // assi ad ali livellate: R a destra, orizzontale; U sopra, perpendicolare al muso (U = R × avanti)
  let Rx = -z.fz, Rz = z.fx;
  const cosB = Math.sqrt(Rx * Rx + Rz * Rz);       // coseno del beccheggio
  if (cosB < 1e-4) { Rx = 1; Rz = 0; } else { Rx /= cosB; Rz /= cosB; }
  const Ux = -Rz * z.fy, Uy = Rz * z.fx - Rx * z.fz, Uz = Rx * z.fy;
  // 1. la curva voluta
  const c = z.fx * D[0] + z.fy * D[1] + z.fz * D[2];
  let px = D[0] - z.fx * c, py = D[1] - z.fy * c, pz = D[2] - z.fz * c;
  let lp = Math.sqrt(px * px + py * py + pz * pz);
  let omega;
  if (lp < 1e-6) {
    if (c > 0) { px = Ux; py = Uy; pz = Uz; lp = 1; omega = 0; }    // già dritto: si tiene il volo
    else { px = Ux; py = Uy; pz = Uz; lp = 1; omega = virata; }      // esattamente dietro: si tira su (un mezzo giro)
  } else {
    const ang = atan2(lp, c);
    omega = ang * MIRA_K < virata ? ang * MIRA_K : virata;
  }
  px /= lp; py /= lp; pz /= lp;
  // 2. la bancata che serve (la portanza voluta, perpendicolare al muso: verso la curva più il peso da reggere)
  const ax = px * v * omega + Ux * GRAV * cosB, ay = py * v * omega + Uy * GRAV * cosB, az = pz * v * omega + Uz * GRAV * cosB;
  const aLat = ax * Rx + az * Rz, aSu = ax * Ux + ay * Uy + az * Uz;
  let voluta = atan2(aLat, aSu);
  if (voluta > o.bancaMax) voluta = o.bancaMax; else if (voluta < -o.bancaMax) voluta = -o.bancaMax;
  // 3. le ali, al massimo a `rollio` rad/s
  let phi = avvolgi(z.bancata * 1.25);
  const dPhi = avvolgi(voluta - phi), maxR = o.rollio * dt;
  phi = avvolgi(phi + (dPhi > maxR ? maxR : dPhi < -maxR ? -maxR : dPhi));
  z.bancata = phi / 1.25;
  // 4. si tira lungo l'asse delle ali (L), al più quanto basta alla virata più stretta
  const sp = sen(phi), cp = cos(phi);
  const Lx = Rx * sp + Ux * cp, Ly = Uy * cp, Lz = Rz * sp + Uz * cp;
  let tiro = ax * Lx + ay * Ly + az * Lz;
  const tiroMax = v * virata + GRAV;
  if (tiro > tiroMax) tiro = tiroMax; else if (tiro < -0.5 * GRAV) tiro = -0.5 * GRAV;
  z.carico = tiro / GRAV;
  // la portanza meno il peso (la parte perpendicolare al muso: −g·cosB lungo U) piega il muso
  const k = dt / v;
  z.fx += (Lx * tiro - Ux * GRAV * cosB) * k;
  z.fy += (Ly * tiro - Uy * GRAV * cosB) * k;
  z.fz += (Lz * tiro - Uz * GRAV * cosB) * k;
  let l = Math.sqrt(z.fx * z.fx + z.fy * z.fy + z.fz * z.fz);
  z.fx /= l; z.fy /= l; z.fz /= l;
  // un filo di pedaliera e di cloche per la mira fine, quando D è a pochi gradi
  const c2 = z.fx * D[0] + z.fy * D[1] + z.fz * D[2];
  if (c2 > 0.97) {
    let qx = D[0] - z.fx * c2, qy = D[1] - z.fy * c2, qz = D[2] - z.fz * c2;
    const lq = Math.sqrt(qx * qx + qy * qy + qz * qz);
    if (lq > 1e-6) {
      const passo = o.timone * dt < lq ? o.timone * dt : lq;
      z.fx += qx / lq * passo; z.fy += qy / lq * passo; z.fz += qz / lq * passo;
      l = Math.sqrt(z.fx * z.fx + z.fy * z.fy + z.fz * z.fz);
      z.fx /= l; z.fy /= l; z.fz /= l;
    }
  }
}

function abbatti(s, z, aTerra) {
  if (z.stato === STATO.CADE) return;
  if (z.asso) s.eventi.push('assoAbbattuto');
  z.vivo = 0; z.stato = STATO.CADE; z.abbattutoAl = s.passo;
  s.abbattuti++;
  s.eventi.push('abbattuto');
  if (aTerra) { s.lampi.push({ tipo: 'esplosione', x: z.x, y: Math.max(1, z.y), z: z.z, aereo: 1, fx: z.fx, fz: z.fz }); z.y = -50; }
  else s.lampi.push({ tipo: 'zeroColpito', x: z.x, y: z.y, z: z.z });
}

// lo Zero abbattuto: il muso scende, la velocità cresce, si schianta. true = da togliere
function cade(s, z) {
  if (z.y < -10) return true;
  const dt = 1 / 60;
  z.fy = Math.max(-0.9, z.fy - 0.5 * dt);
  // dritto in su (era in cabrata quando è stato colpito): senza un filo di orizzontale non girerebbe mai giù
  if (z.fx * z.fx + z.fz * z.fz < 0.04) z.fx += 0.2 * (z.lato || 1);
  const l = Math.sqrt(z.fx * z.fx + z.fy * z.fy + z.fz * z.fz); z.fx /= l; z.fy /= l; z.fz /= l;
  z.bancata = bancataVera(z.bancata + 0.8 * dt * (z.lato || 1));   // si avvita (anche da rovesciato: niente scatti)
  z.vel = Math.min(170, z.vel + 6 * dt);
  z.x += z.fx * z.vel * dt; z.y += z.fy * z.vel * dt; z.z += z.fz * z.vel * dt;
  if (z.y <= quotaSolida(s.terreno, z.x, z.z) + 1) {
    // aereo: 1 (e il verso fx, fz) dice alla grafica che è un aereo: in mare spruzzi invece del fuoco
    s.lampi.push({ tipo: 'esplosione', x: z.x, y: Math.max(1, z.y), z: z.z, aereo: 1, fx: z.fx, fz: z.fz });
    s.eventi.push('impatto');
    return true;
  }
  return false;
}

// un tracciante nemico, con un po' di dispersione (casuale con seme). Lo usano anche i mitraglieri dei bombardieri
// (sim/battaglia.js)
export function spara(s, x, y, z, fx, fy, fz, v, disp, vita, danno, tipo) {
  if (tipo === 1 && s.colpiNemici.length >= NEMICI.maxTraccianti) return;
  const ex = (casuale(s) - 0.5) * 2 * disp, ey = (casuale(s) - 0.5) * 2 * disp, ez = (casuale(s) - 0.5) * 2 * disp;
  let dx = fx + ex, dy = fy + ey, dz = fz + ez;
  const l = Math.sqrt(dx * dx + dy * dy + dz * dz); dx /= l; dy /= l; dz /= l;
  s.colpiNemici.push({ x, y, z, vx: dx * v, vy: dy * v, vz: dz * v, fine: s.passo + vita, danno, tipo });
}

// un colpo che non viene dalle mitragliatrici (razzo, D1): danno allo Zero come in colpoContro, con scintille in (x, y, z)
export function feriscoZero(s, z, danno, x, y, zz) {
  danneggia(z, danno); z.colpitoAl = s.passo; s.ingaggio = 1;
  s.eventi.push('centro');
  s.lampi.push({ tipo: 'scintille', x, y, z: zz });
  if (z.salute <= 0) { z.lato = casuale(s) < 0.5 ? -1 : 1; abbatti(s, z, false); }
}

// ---- contraerea: solo disturbo (dall'operazione 3, nelle missioni d'attacco, fa anche danno: D4) ----
// La contraerea (a terra e sui cacciatorpediniere) non fa mai danno: spara VICINO al giocatore per creare confusione.
// La leggera mira a un punto spostato di 18-45 m dall'aereo (cambia a ogni raffica), la pesante fa scoppiare le
// granate a 20-80 m: lo scoppio scuote l'aereo e lo schermo, ma non toglie salute.
function contraerea(s, vg, giocatoreVivo) {
  // (16/12) s.dritto: da quanti passi (fino a 600) il giocatore vola dritto (la rotta cambia meno di 4° in mezzo secondo): le
  // batterie lo vedono e sparano più spesso e meglio; ogni virata azzera in fretta (−90 ogni mezzo secondo)
  if (s.passo % 30 === 0) {
    const r = s.drittoRif;
    s.dritto = r && s.dir[0] * r[0] + s.dir[1] * r[1] + s.dir[2] * r[2] > 0.9976 ? Math.min((s.dritto | 0) + 30, 600) : Math.max(0, (s.dritto | 0) - 90);
    s.drittoRif = [s.dir[0], s.dir[1], s.dir[2]];
    // (regole 92) chi picchia (muso giù di più di 17°, ancora sopra i 60 m) ha una rotta prevedibile: le navi lo prendono di mira tutte insieme
    s.picchia = s.dir[1] < -0.3 && s.pos[1] > 60 ? 1 : 0;
  }
  // dogfight: niente contraerea (né a terra né sulle navi), solo il duello. Fanno eccezione le missioni d'attacco (D1, regole 31):
  // lì c'è, e dall'operazione 3 fa anche danno (s.flakDanno, vedi sparaDisturbo e lo scoppio delle granate)
  if (s.arena && !(s.mis && s.mis.def.attacco)) return;
  const N = NEMICI;
  const pezzi = s.contraerea;
  // fuoco concentrato (livello difficile): un solo scarto comune a tutte le batterie, rinnovato ogni 90 passi
  if (livello(s).concentra && (!s.flakCom || s.passo % 90 === 0)) {
    s.flakCom = s.flakCom || [0, 0, 0];
    const g = { sx: 0, sy: 0, sz: 0 }; scarto(s, g, s.flakDanno ? 3 : 18, s.flakDanno ? 16 : 45);
    s.flakCom[0] = g.sx; s.flakCom[1] = g.sy; s.flakCom[2] = g.sz;
  }
  // l'aeroporto nemico: vicino a lui le mitragliere sparano a raffica quasi continua (l'inferno di fuoco, 24/11)
  const B = s.terreno.base, px = s.pos[0], pz = s.pos[2];
  const sopraBase = (B.cx - px) * (B.cx - px) + (B.cz - pz) * (B.cz - pz) < N.inferno * N.inferno;
  for (const g of pezzi) {
    if (!g.vivo) continue;
    sparaDisturbo(s, g, g.tipo === 0 ? (sopraBase ? N.leggeraInferno : N.leggera) : N.pesante, g.tipo, vg, giocatoreVivo);
  }
  // navi nemiche: ogni nave ha le sue armi (navi.js); a meno di N.inferno metri dalla flotta il cielo si riempie
  let flotta = Infinity;
  for (const n of s.navi) if (n.vivo && !amica(n.squadra)) flotta = Math.min(flotta, (n.x - px) * (n.x - px) + (n.z - pz) * (n.z - pz));
  const inferno = flotta < N.inferno * N.inferno;
  for (const n of s.navi) {
    if (amica(n.squadra) || !n.vivo) continue;
    const nascosta = cortinaSu(s, n);   // dentro la cortina di un cacciatorpediniere (anche la sua) si mira male
    for (const g of n.armi) {
      g.x = n.x + n.fx * g.lungo; g.z = n.z + n.fz * g.lungo;
      g.picchia = s.picchia ? 1 : 0; g.nascosta = nascosta;
      if (g.tipo && s.pos[1] < N.quotaPesante) { sparaSulMare(s, g, vg, giocatoreVivo); continue; }   // (43) chi vola basso prende i cannoni di bordo a colonne d'acqua
      sparaDisturbo(s, g, g.tipo ? N.pesante : inferno ? N.leggeraInferno : N.leggera, g.tipo, vg, giocatoreVivo);
    }
  }
  sbarramento(s, vg, giocatoreVivo);
  // granate che scoppiano: niente danno, solo scossa se vicine
  let k = 0;
  for (const gr of s.granate) {
    if (s.passo < gr.quando) { s.granate[k++] = gr; continue; }
    if (gr.mare) { s.lampi.push({ tipo: 'colonnaMare', x: gr.x, y: 0, z: gr.z, g: gr.g }); continue; }   // (43) colpo di nave caduto in mare
    s.lampi.push({ tipo: 'flak', x: gr.x, y: gr.y, z: gr.z });
    const dx = s.pos[0] - gr.x, dy = s.pos[1] - gr.y, dz = s.pos[2] - gr.z;
    const d2 = dx * dx + dy * dy + dz * dz;
    if (d2 < 160 * 160 && s.passo >= s.fermoFino) s.eventi.push('flakVicino');
    // (D4, regole 31) nelle missioni d'attacco dall'operazione 3 lo scoppio fa male, ma solo a chi sta sopra i 380 m
    // (la pesante non spara a chi vola basso) e a meno di `raggio` metri dallo scoppio
    if (s.flakDanno && giocatoreVivo && s.pos[1] >= N.quotaPesante && d2 < N.pesante.raggio * N.pesante.raggio) ferisci(s, N.pesante.danno * flakFattore(s));
  }
  s.granate.length = k;
}

// Lo sbarramento (23/11, rifatto il 24/11). Davide: «i colpi di artiglieria sono in alto, e soprattutto concentrati
// sopra l'aeroporto avversario e sopra le flottiglie». Il cielo sopra la base nemica e sopra le navi nemiche si
// riempie di scoppi tra 380 e 1700 m, che ci sia o no il giocatore; se lui ci vola dentro (abbastanza alto) una parte
// degli scoppi gli arriva vicino. Mai sotto i 380 m, mai a meno di 140 m dall'aereo; come tutta la contraerea, niente danno.
function sbarramento(s, vg, giocatoreVivo) {
  if (s.passo < NEMICI.tregua) return;
  const S = NEMICI.sbarramento, px = s.pos[0], pz = s.pos[2];
  // le zone: la base (finché ha cannoni) e ogni nave nemica a galla
  let base = 0, navi = 0;
  for (const g of s.contraerea) if (g.vivo) { base = 1; break; }
  for (const n of s.navi) if (n.vivo && !amica(n.squadra)) navi++;
  if (!base && !navi) return;
  // più fitto quando il giocatore è vicino a una zona (gli scoppi lontani oltre 7 km non si disegnano nemmeno)
  const B = s.terreno.base;
  let vicino = (B.cx - px) * (B.cx - px) + (B.cz - pz) * (B.cz - pz);
  for (const n of s.navi) if (n.vivo && !amica(n.squadra)) vicino = Math.min(vicino, (n.x - px) * (n.x - px) + (n.z - pz) * (n.z - pz));
  vicino = Math.sqrt(vicino);
  const ogni = vicino < S.pieno ? S.ogniVicino : vicino < S.portata ? S.ogni : S.ogniLontano;
  if (s.passo % ogni) return;
  // la zona: metà delle volte la base, l'altra metà una nave a caso
  let cx, cz, r;
  if (base && (!navi || casuale(s) < 0.5)) { cx = B.cx; cz = B.cz; r = S.raggioBase; }
  else {
    let k = Math.floor(casuale(s) * navi);
    for (const n of s.navi) if (n.vivo && !amica(n.squadra) && k-- === 0) { cx = n.x; cz = n.z; break; }
    r = S.raggioNave;
  }
  let gx = cx + (casuale(s) - 0.5) * 2 * r, gz = cz + (casuale(s) - 0.5) * 2 * r;
  let gy = S.quotaMin + casuale(s) * (S.quotaMax - S.quotaMin);
  // il giocatore vola dentro la zona, ad alta quota: uno scoppio su tre gli arriva intorno (sulla sua rotta)
  const dentro = (px - cx) * (px - cx) + (pz - cz) * (pz - cz) < r * r * 2.2;
  if (giocatoreVivo && dentro && s.pos[1] > S.quotaMin - 60 && casuale(s) < (s.dritto > 120 ? 0.6 : 0.35)) {
    const lv = Math.sqrt(vg[0] * vg[0] + vg[1] * vg[1] + vg[2] * vg[2]) || 1;
    let x = casuale(s) - 0.5, y = casuale(s) - 0.5, z = casuale(s) - 0.5;
    const l = Math.sqrt(x * x + y * y + z * z) || 1, d = S.min + casuale(s) * (S.max - S.min), avanti = casuale(s) * 300;
    gx = px + x / l * d + vg[0] / lv * avanti; gy = s.pos[1] + y / l * d + (s.dritto > 120 ? vg[1] / lv * avanti : 0); gz = pz + z / l * d + vg[2] / lv * avanti;   // volando dritto lo scoppio è alla quota prevista
  }
  if (gy < S.quotaMin) gy = S.quotaMin;
  s.granate.push({ x: gx, y: gy, z: gz, quando: s.passo + 1 });
}

// il danno di un tracciante della contraerea leggera quando fa danno (D4): quanto un colpo di Zero e mezzo
const N_DANNO_LEGGERA = 1.5;
// (SURVIVAL, regole 83) la contraerea fa più danno a ogni ondata (missioni.js, lanciaOnda): 1 in tutte le altre partite
const flakFattore = s => (s.mis && s.mis.flakFattore) || 1;

// una postazione (o una nave) che spara vicino al giocatore; g: x, y, z, prossimo, raffica, mx..mz (canna), sx..sz (scarto)
// (regole 92) una nave sta dentro la cortina se un cacciatorpediniere che la sta stendendo è a meno di 450 m
function cortinaSu(s, n) {
  for (const m of s.navi) {
    if (!m.fumo || !m.vivo || amica(m.squadra) !== amica(n.squadra)) continue;
    const dx = m.x - n.x, dz = m.z - n.z;
    if (dx * dx + dz * dz < 450 * 450) return 1;
  }
  return 0;
}

function sparaDisturbo(s, g, R, tipo, vg, giocatoreVivo) {
  if (!giocatoreVivo || s.passo < NEMICI.tregua) return;
  const dx = s.pos[0] - g.x, dy = s.pos[1] - g.y, dz = s.pos[2] - g.z;
  const oriz = Math.sqrt(dx * dx + dz * dz), dist = Math.sqrt(dx * dx + dy * dy + dz * dz) || 1;
  if (oriz > R.portata || s.pos[1] > R.quotaMax || dy < 15) return;
  // punto previsto (anticipo al primo ordine) più lo scarto della raffica in corso
  // (16/12) il livello difficile corregge il tempo di volo sul punto previsto e la caduta del tracciante; il facile
  // anticipa solo a metà (Lv.anticipo), come gli Zero
  const Lv = livello(s), dr = s.dritto | 0, pic = g.picchia | 0;
  let a = dr > 180 ? Math.max(Lv.anticipo, 0.85) : Lv.anticipo;   // chi vola dritto è previsto meglio
  if (pic) a = Math.max(a, 0.95);                                  // (91) e chi picchia ancora di più
  let kd = 1 - (Lv.anticipo >= 1 ? 0.5 : 0.25) * Math.min(1, dr / 360);                             // e preso a cadenza più alta
  if (pic) kd *= 0.7;
  if (g.nascosta) kd *= 1.5;                                       // (91) nella cortina si spara più piano
  const sc = (pic ? 0.6 : 1) * (g.nascosta ? 2 : 1);               // e lo scarto della salva: più stretto sul picchiatore, più largo nel fumo
  let tVolo = dist / R.vel;
  if (a >= 1) {
    const ex = dx + vg[0] * tVolo, ey = dy + vg[1] * tVolo, ez = dz + vg[2] * tVolo;
    tVolo = Math.sqrt(ex * ex + ey * ey + ez * ez) / R.vel;
  }
  const px = dx + vg[0] * tVolo * a + g.sx, py = dy + vg[1] * tVolo * a + (tipo === 0 ? 4.9 * tVolo * tVolo * a : 0) + g.sy, pz = dz + vg[2] * tVolo * a + g.sz;
  const lp = Math.sqrt(px * px + py * py + pz * pz) || 1;
  g.mx = px / lp; g.my = py / lp; g.mz = pz / lp;
  if (s.passo < g.prossimo) return;
  if (tipo === 0) {
    if (g.raffica === 0) { scarto(s, g, (s.flakDanno ? 3 : 18) * sc, (s.flakDanno ? 16 : 45) * sc); concentra(s, g); }   // nuova raffica: nuovo punto accanto all'aereo (D4: più vicino)
    g.prossimo = s.passo + Math.max(2, Math.round(R.cadenza * kd));
    if (++g.raffica >= R.raffica / R.cadenza) { g.raffica = 0; g.prossimo = s.passo + R.pausa + Math.floor(casuale(s) * 40); }
    spara(s, g.x + g.mx * 3, g.y + 1.5 + g.my * 3, g.z + g.mz * 3, g.mx, g.my, g.mz, R.vel, R.dispersione, R.vita, s.flakDanno ? N_DANNO_LEGGERA * flakFattore(s) : 0, 1);
    s.eventi.push('contraerea');
  } else {
    // (24/11) scoppi solo in alto: chi vola basso non lo prende di mira la pesante (resta la leggera, a traccianti)
    if (s.pos[1] < NEMICI.quotaPesante) return;
    g.prossimo = s.passo + Math.round(R.cadenza * kd) + Math.floor(casuale(s) * 30);
    // granata a tempo: scoppia a 20-80 m dal punto dove sarà l'aereo
    // (23/11) una salva di R.salva granate: la prima a 20-80 m, le altre più larghe, scaglionate di qualche passo
    for (let k = 0; k < R.salva; k++) {
      scarto(s, g, (k ? 60 : 20) * sc, (k ? 220 : 80) * sc);
      if (!k) concentra(s, g);
      s.granate.push({ x: g.x + dx + vg[0] * tVolo * a + g.sx, y: Math.max(NEMICI.quotaPesante, g.y + dy + vg[1] * tVolo * a + g.sy), z: g.z + dz + vg[2] * tVolo * a + g.sz, quando: s.passo + Math.max(20, Math.floor(tVolo * 60)) + k * 7 });
    }
    // (16/12) se il giocatore vola dritto da più di 3 s, una granata in più un secondo più avanti sulla sua rotta, alla quota che avrà
    if (dr > 180) {
      const t2 = tVolo + 1;
      s.granate.push({ x: g.x + dx + vg[0] * t2, y: Math.max(NEMICI.quotaPesante, g.y + dy + vg[1] * t2), z: g.z + dz + vg[2] * t2, quando: s.passo + Math.max(20, Math.floor(t2 * 60)) + 4 });
    }
    g.sx = g.sy = g.sz = 0;
    s.eventi.push('cannone');
  }
}

// (regole 43, 16/12) i cannoni grossi delle navi contro chi vola basso sul mare (sotto la quota della pesante, che là
// non spara scoppi): un colpo ogni 3,5-6,5 s dal pezzo verso il punto d'acqua dove sarà l'aereo; cade a 25-110 m dal
// punto e alza una colonna d'acqua (il colpo mancato). Niente danno, come la contraerea di prima dell'operazione 3.
function sparaSulMare(s, g, vg, giocatoreVivo) {
  if (!giocatoreVivo || s.passo < NEMICI.tregua || s.passo < g.prossimo) return;
  const dx = s.pos[0] - g.x, dz = s.pos[2] - g.z, oriz = Math.sqrt(dx * dx + dz * dz);
  if (oriz > 2600 || oriz < 150 || s.pos[1] > 140) return;
  g.prossimo = s.passo + 210 + Math.floor(casuale(s) * 180);
  const tVolo = oriz / 600, ang = casuale(s) * 6.283185307179586, r = 25 + casuale(s) * 85;
  s.granate.push({ mare: 1, g: 0.8 + casuale(s) * 0.5, x: s.pos[0] + vg[0] * tVolo * 0.6 + cos(ang) * r, y: 0, z: s.pos[2] + vg[2] * tVolo * 0.6 + sen(ang) * r,
    quando: s.passo + Math.max(20, Math.floor(tVolo * 60)) });
  s.lampi.push({ tipo: 'bocca', x: g.x, y: g.y + 4, z: g.z });
  s.eventi.push('cannone');
}

// fuoco concentrato: lo scarto della postazione si avvicina a quello comune a tutte (s.flakCom), così gli scoppi e i
// traccianti delle batterie finiscono nella stessa zona invece di sparpagliarsi
function concentra(s, g) {
  const c = livello(s).concentra; if (!c || !s.flakCom) return;
  g.sx += (s.flakCom[0] - g.sx) * c; g.sy += (s.flakCom[1] - g.sy) * c; g.sz += (s.flakCom[2] - g.sz) * c;
}

// uno scarto casuale (con seme) lungo tra `min` e `max` metri, in una direzione qualunque
function scarto(s, g, min, max) {
  let x = casuale(s) - 0.5, y = casuale(s) - 0.5, z = casuale(s) - 0.5;
  const l = Math.sqrt(x * x + y * y + z * z) || 1, d = min + casuale(s) * (max - min);
  g.sx = x / l * d; g.sy = y / l * d; g.sz = z / l * d;
}

// traccianti nemici: avanzano, colpiscono il giocatore o finiscono a terra
function muoviColpiNemici(s, giocatoreVivo) {
  const dt = 1 / 60, r2 = s.salto ? 6.25 : NEMICI.raggioGiocatore * NEMICI.raggioGiocatore;   // il pilota è piccolo: 2,5 m
  let k = 0;
  for (const c of s.colpiNemici) {
    if (s.passo > c.fine) continue;
    const ex = c.vx * dt, ey = c.vy * dt, ez = c.vz * dt;
    if (giocatoreVivo && c.danno > 0) {     // i colpi della contraerea (danno 0) passano senza fare niente
      const ox = s.pos[0] - c.x, oy = s.pos[1] - c.y, oz = s.pos[2] - c.z;
      if (Math.abs(ox) < 40 && Math.abs(oy) < 40 && Math.abs(oz) < 40) {
        const u = clamp((ox * ex + oy * ey + oz * ez) / (ex * ex + ey * ey + ez * ez), 0, 1);
        const qx = ox - ex * u, qy = oy - ey * u, qz = oz - ez * u;
        if (qx * qx + qy * qy + qz * qz < r2) {
          // (16/12) da che lato è passato il colpo: il segno di (colpo − aereo) lungo l'ala destra (il lato lo usano ferisci e i danni all'ala)
          const w = s.q[0], x = s.q[1], y = s.q[2], z = s.q[3];
          const lato = -(qx * (1 - 2 * (y * y + z * z)) + qy * 2 * (x * y + w * z) + qz * 2 * (x * z - w * y));
          ferisci(s, c.danno, lato > 0.5 ? 1 : lato < -0.5 ? -1 : 0);
          continue;
        }
      }
    }
    c.vy -= 9.8 * dt;                  // caduta vera (9,8 m/s²), come i colpi del giocatore
    c.x += ex; c.y += ey; c.z += ez;
    if (c.y < quotaSolida(s.terreno, c.x, c.z)) continue;
    s.colpiNemici[k++] = c;
  }
  s.colpiNemici.length = k;
}

// il giocatore viene colpito
// lato: +1 colpo dalla parte dell'ala destra, −1 sinistra, 0 al centro o senza direzione (scoppio): l'ala toccata si danneggia
// il pilota che scende col paracadute aperto (solo nelle difficoltà alte) si può colpire: un colpo e non si salva
export const pilotaEsposto = s => !!(s.salto && s.difficile && s.salto.aperto && !s.salto.fine);
export function ferisci(s, danno, lato = 0) {
  if (pilotaEsposto(s)) {
    s.salute = 0; s.salto.fine = s.passo; s.salto.morto = 1;
    s.fermoFino = s.passo + 120;
    s.lampi.push({ tipo: 'esplosione', x: s.salto.x, y: s.salto.y, z: s.salto.z });
    s.eventi.push('pilotaColpito');
    return;
  }
  if (s.passo < s.invulnerabileFino || s.passo < s.fermoFino) return;
  const L = livello(s);
  // facile: la salute non scende mai sotto saluteMin (non si viene abbattuti); dopo ogni colpo, qualche secondo di grazia
  // la corazza dell'aereo del giocatore (AEREI in volo.js; 1 per il P-51D)
  const prima = s.salute;
  s.salute = Math.max(L.saluteMin, s.salute - danno * (s.corazza || 1));
  // (16/12) danni all'ala: 0..1 per ala, sale con la salute persa (50 punti su un'ala sola = ala fuori uso); al centro si alternano
  s.colpiPresi++;
  const ia = lato > 0 ? 1 : lato < 0 ? 0 : s.colpiPresi & 1;
  s.ala[ia] = Math.min(1, s.ala[ia] + (prima - s.salute) / 50);
  // (16/12) il primo colpo sotto il 72% guasta il motore: 1 = perdita di glicole (fumo bianco, tira meno), 2 = olio (fumo nero, perde colpi)
  if (!s.motore && s.salute < 72 && s.salute > 0) s.motore = (s.colpiPresi & 1) ? 1 : 2;
  s.invulnerabileFino = s.passo + L.grazia;
  s.colpitoAl = s.passo;
  s.eventi.push('colpito');
  // (16/12) sotto il 30% un colpo può dare fuoco al motore (non nel facile, dove non si scende sotto saluteMin): si spegne picchiando
  if (s.salute < 30 && !s.fuoco && L.saluteMin === 0 && s.salute > 0) accendiFuoco(s);
  if (s.salute <= 0) abbattiGiocatore(s);
}

// il giocatore è abbattuto: scoppia in aria e ricompare dopo 2 secondi (anche per il fuoco al motore, emergenza.js)
export function abbattiGiocatore(s) {
  s.salute = 0;
  s.fuoco = 0;
  s.abbattutoVolte++;
  s.fermoFino = s.passo + 120;
  s.lampi.push({ tipo: 'esplosione', x: s.pos[0], y: s.pos[1], z: s.pos[2] });
  s.eventi.push('abbattutoIo');
}

// un colpo del giocatore su un bersaglio: prima consuma lo scudo, quello che avanza va sulla salute
export function danneggia(t, danno) {
  if (t.scudo > 0) {
    t.scudo -= danno;
    if (t.scudo >= 0) return;
    danno = -t.scudo; t.scudo = 0;
  }
  t.salute -= danno;
}

// ---- i colpi del giocatore contro i nemici: chiamata da volo.js per ogni tratto di colpo ----
// restituisce true se il colpo si è fermato su qualcosa
export function colpoContro(s, c, ex, ey, ez) {
  const ll = ex * ex + ey * ey + ez * ez;
  const prova = (t, raggio) => {
    const ox = t.x - c.x, oy = t.y - c.y, oz = t.z - c.z;
    if (Math.abs(ox) > 60 || Math.abs(oy) > 60 || Math.abs(oz) > 60) return false;
    const u = clamp((ox * ex + oy * ey + oz * ez) / ll, 0, 1);
    const qx = ox - ex * u, qy = oy - ey * u, qz = oz - ez * u;
    return qx * qx + qy * qy + qz * qz < raggio * raggio;
  };
  for (const z of s.zeri) {
    if (!z.vivo || !prova(z, NEMICI.raggioZero)) continue;
    danneggia(z, c.danno); z.colpitoAl = s.passo; s.ingaggio = 1;
    s.eventi.push('centro');
    s.lampi.push({ tipo: 'scintille', x: c.x + ex, y: c.y + ey, z: c.z + ez });
    if (z.salute <= 0) { z.lato = casuale(s) < 0.5 ? -1 : 1; abbatti(s, z, false); }
    else if (z.stato === STATO.INSEGUE && casuale(s) < 0.25) { z.stato = STATO.SCHIVA; z.timer = s.passo + 70; z.lato = casuale(s) < 0.5 ? -1 : 1; }
    return true;
  }
  for (const a of s.aTerra) {
    if (!a.vivo || amica(a.squadra) || !prova(a, NEMICI.raggioParcheggiato)) continue;
    danneggia(a, c.danno * (s.dannoTerra || 1)); a.colpitoAl = s.passo;
    s.eventi.push('centro');
    s.lampi.push({ tipo: 'scintille', x: c.x + ex, y: c.y + ey, z: c.z + ez });
    if (a.salute <= 0) { a.vivo = 0; a.distruttoAl = s.passo; s.distruttiTerra++; s.distruttiAerei = (s.distruttiAerei | 0) + 1; s.eventi.push('distrutto'); s.lampi.push({ tipo: 'esplosione', x: a.x, y: a.y, z: a.z }); }
    return true;
  }
  for (const m of s.mezzi) {
    if (!m.vivo || amica(m.squadra) || !prova(m, NEMICI.mezzi[m.tipo].raggio)) continue;
    danneggia(m, c.danno * (s.dannoTerra || 1)); m.colpitoAl = s.passo;
    s.eventi.push('centro');
    s.lampi.push({ tipo: 'scintille', x: c.x + ex, y: c.y + ey, z: c.z + ez });
    if (m.salute <= 0) { m.vivo = 0; m.distruttoAl = s.passo; s.distruttiTerra++; s.eventi.push('distrutto'); s.lampi.push({ tipo: 'esplosione', x: m.x, y: m.y, z: m.z }); }
    return true;
  }
  // navi nemiche: il colpo sullo scafo o sul ponte fa scintille e fumo; la grafica fuma di più con i colpi presi
  // (n.danni). Dal 23/11 hanno scudo e salute: finite tutte e due, la nave affonda (vedi navi.js)
  const px = c.x + ex, py = c.y + ey, pz = c.z + ez;
  if (py < 30) for (const n of s.navi) {
    if (amica(n.squadra) || !n.vivo) continue;
    const ox = px - n.x, oz = pz - n.z, L = TIPI_NAVE[n.tipo].lungo / 2;
    const lungo = ox * n.fx + oz * n.fz, lato = ox * n.fz - oz * n.fx;
    if (lungo < -L || lungo > L || lato < -L * 0.11 || lato > L * 0.11 || py < 0) continue;
    n.danni++;
    n.colpiPeso = (n.colpiPeso || 0) + c.danno; n.colpiLungo = (n.colpiLungo || 0) + c.danno * lungo / L;   // dove arrivano i colpi (-1 poppa … +1 prua): solo la grafica lo legge
    danneggia(n, c.danno * (s.dannoTerra || 1));
    s.eventi.push('centro');
    s.lampi.push({ tipo: 'scintille', x: px, y: py, z: pz, nave: 1 });
    if (n.salute <= 0) affonda(s, n);
    return true;
  }
  for (const g of s.contraerea) {
    if (!g.vivo || !prova(g, NEMICI.raggioContraerea)) continue;
    danneggia(g, c.danno * (s.dannoTerra || 1)); g.colpitoAl = s.passo;
    s.eventi.push('centro');
    s.lampi.push({ tipo: 'scintille', x: c.x + ex, y: c.y + ey, z: c.z + ez });
    if (g.salute <= 0) { g.vivo = 0; g.distruttoAl = s.passo; s.distruttaContraerea++; s.eventi.push('distrutto'); s.lampi.push({ tipo: 'esplosione', x: g.x, y: g.y, z: g.z }); }
    return true;
  }
  return false;
}

// una nave nemica finita: grande esplosione e affonda in mezzo minuto (la grafica la piega e la tira giù)
// daB17 (25/11): affondata dalle bombe dei B-17 americani (sim/battaglia.js), non dal giocatore: solo la radio
export function affonda(s, n, daB17 = false) {
  n.vivo = 0; n.salute = 0; n.affondataAl = s.passo;
  s.naviAffondate++;
  if (!daB17 && n.tipo === 0) s.portaereiGiu = (s.portaereiGiu | 0) + 1;   // (D3, regole 32) le portaerei affondate dal giocatore
  if (daB17) s.eventi.push('affondataB17');
  else s.eventi.push('distrutto', n.tipo === 0 ? 'affondataPortaerei' : 'affondata');
  const T = TIPI_NAVE[n.tipo];
  for (let k = -1; k <= 1; k++) s.lampi.push({ tipo: 'esplosione', x: n.x + n.fx * T.lungo * 0.3 * k, y: 8, z: n.z + n.fz * T.lungo * 0.3 * k });
}

// ---- il bersaglio "nel mirino" per l'aiuto alla mira e il fuoco automatico ----
// Per gli Zero si mira al punto d'anticipo (dove sarà quando arrivano i colpi), per i bersagli a terra al centro.
// Scrive in `out` il punto da colpire e restituisce la distanza, o 0 se non c'è niente nel mirino.
export function inMira(s, F, vColpo, out) {
  let meglio = 0, mD = 0, zero = 0;
  const prova = (x, y, z, vx, vy, vz, cono, portata, eZero = 0) => {
    let dx = x - s.pos[0], dy = y - s.pos[1], dz = z - s.pos[2];
    let d = Math.sqrt(dx * dx + dy * dy + dz * dz);
    if (d > portata || d < 1) return;
    const t = d / vColpo;
    dx += vx * t; dy += vy * t; dz += vz * t;
    d = Math.sqrt(dx * dx + dy * dy + dz * dz);
    const c = (dx * F[0] + dy * F[1] + dz * F[2]) / d;
    if (c > cono && (meglio === 0 || c > meglio)) { meglio = c; mD = d; zero = eZero; out[0] = s.pos[0] + dx; out[1] = s.pos[1] + dy; out[2] = s.pos[2] + dz; }
  };
  for (const z of s.zeri) if (z.vivo) prova(z.x, z.y, z.z, z.fx * z.vel, z.fy * z.vel, z.fz * z.vel, 0.985, 750, 1);
  for (const a of s.aTerra) if (a.vivo && !amica(a.squadra)) prova(a.x, a.y, a.z, 0, 0, 0, 0.985, 700);
  for (const m of s.mezzi) if (m.vivo && !amica(m.squadra)) prova(m.x, m.y, m.z, m.fx * m.vel, 0, m.fz * m.vel, 0.985, 700);
  for (const g of s.contraerea) if (g.vivo) prova(g.x, g.y, g.z, 0, 0, 0, 0.985, 700);
  // gli aerei rossi della battaglia (battaglia.js): sempre in guerra, il fuoco automatico li può attaccare
  if (s.stormo) for (const a of s.stormo) if (a.vivo && !amica(a.squadra)) prova(a.x, a.y, a.z, a.fx * a.vel, a.fy * a.vel, a.fz * a.vel, 0.985, 750);
  s.miraZero = zero;     // il fuoco automatico non attacca uno Zero quando sono calmi (lo decide il giocatore)
  return meglio > 0 ? mD : 0;
}

// il giocatore ha fatto una manovra evasiva: chi gli stava sparando perde la mira per un po'
export function perdiAggancio(s) {
  for (const z of s.zeri) if (z.stato === STATO.INSEGUE) { z.prossimoColpo = Math.max(z.prossimoColpo, s.passo + 75); z.raffica = 0; }
  for (const g of s.contraerea) g.prossimo = Math.max(g.prossimo, s.passo + 45);
}

// numeri dei nemici per l'impronta
export function improntaNemici(s, v) {
  v.push(s.fase, s.faseFino, s.fineAttacco, s.difficile);
  improntaSommergibili(s, v);
  improntaSbarco(s, v);
  for (const n of s.navi) { v.push(n.x, n.z, n.prossimo, n.raffica, n.danni, n.salute, n.scudo, n.vivo, n.dev, n.rot, n.k || 1); for (const g of n.armi) v.push(g.prossimo, g.raffica); }
  v.push(s.caso, s.salute, s.abbattuti, s.distruttiTerra, s.distruttaContraerea, s.ondata, s.prossimaOndata, s.abbattutoVolte, s.zeri.length, s.colpiNemici.length, s.granate.length);
  for (const z of s.zeri) v.push(z.x, z.y, z.z, z.fx, z.fy, z.fz, z.vel, z.stato, z.salute, z.scudo);
  for (const a of s.aTerra) v.push(a.salute, a.scudo);
  for (const g of s.contraerea) v.push(g.salute, g.scudo, g.prossimo);
  for (const m of s.mezzi) v.push(m.x, m.z, m.vel, m.salute, m.scudo);
  for (const c of s.colpiNemici) v.push(c.x, c.y, c.z);
}
