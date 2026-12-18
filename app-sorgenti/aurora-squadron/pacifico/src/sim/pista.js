// Aurora Squadron: Pacific 1942 — piste, carrello e atterraggio (B1 del piano master, regole 27).
//
// Solo geometria e numeri, deterministici come il resto di sim/: niente three.js, niente Math.random, nessun tempo
// del browser. Le piste sono quelle di mondo.js (terreno.piste: ognuna è un segmento ax,az → bx,bz con la sua larghezza).
// Qui si risponde a due domande: «sono sulla linea d'avvicinamento di una pista?» (per far uscire il carrello da solo)
// e «le ruote posano su una pista?» (per decidere se è un atterraggio o uno schianto). Come si rulla, si riarma e si
// riparte sta in volo.js (passoRulla), con i numeri di PISTA qui sotto.

// I numeri dell'atterraggio. Tutti da provare in volo (strumenti/prova-atterraggio.mjs e le foto): sono la «sensazione».
export const PISTA = {
  altRuote: 1.5,         // m: quota dell'aereo sul suolo a ruote posate (è la soglia dello schianto di sempre)
  avvicinamento: 1500,   // m: dalla soglia in qua il carrello può uscire da solo (Davide, D6: «sotto circa 1,5 km»)
  corridoio: 40,         // m: tolleranza laterale oltre mezza pista, in soglia (si allarga di 5 m ogni 100 m di distanza)
  allineaLinea: 0.82,    // coseno dell'angolo massimo tra il muso e l'asse della pista perché valga la linea (~35°)
  quotaEsce: 150,        // m sul suolo: sotto questa quota, sulla linea, scendendo e piano, il carrello esce
  quotaRientra: 60,      // m sul suolo: sopra questa quota, in salita, il carrello rientra
  quotaLibera: 200,      // m sul suolo: oltre, lontano dalla linea, la scelta a mano del giocatore torna all'automatico
  tieniMan: 600,         // passi (10 s): per tanto la scelta a mano del giocatore non si tocca
  lentoPer: 0.8,         // frazione della velocità di crociera sotto cui si è «lenti» (o col freno premuto)
  // atterraggio: finestra in cui le ruote possono posare
  allineaTocco: 0.8,     // coseno minimo tra il muso e l'asse della pista (~37°)
  bancataMax: 0.34,      // seno dell'inclinazione laterale massima (~20°)
  muso: [-0.25, 0.36],   // componente verticale del muso: picchiata e cabrata massime al tocco
  discesaDura: 6,        // m/s di discesa: da qui il tocco è duro (costa salute, ma non uccide)
  discesaMax: 10,        // m/s: oltre è uno schianto
  dannoDuro: 30,         // punti di salute persi con un atterraggio duro (non scende mai sotto 1)
  marginePunta: 12,      // m: si può posare appena prima o dopo i capi della pista
  margineLato: 6,        // m oltre il bordo della pista
  // corsa a terra (regole 32: più lunga e più vera; prima 3,5 + 0,05·v da sole, motore 9, freno 14)
  attrito: 1.6,          // m/s²: le gomme rotolano e rallentano da sole
  resistenza: 0.035,     // m/s² per ogni m/s: l'aria (a 50 m/s sono 1,75 m/s²)
  frenoAuto: 1.6,        // m/s²: senza manetta né freno, con la coda giù sotto 36 m/s, il pilota frena da solo (Davide: «in automatico
                         // l'aereo dovrebbe rallentare»): da 50 m/s ci si ferma in circa 14 s e 380 m, come una corsa vera
  motore: 6.5,           // m/s² col turbo premuto (il turbo è anche la manetta a terra): da fermi a 42 m/s in circa 10 s
  freno: 9,              // m/s² col freno premuto, in più
  velStacco: 38,         // m/s: da qui lo stick tirato ruota l'aereo nell'assetto di decollo
  velStaccoAuto: 50,     // m/s: da qui col turbo l'aereo ruota da solo (prima a 62 si staccava di colpo)
  // (regole 32) la verticale a terra: la gamba ammortizzata (molla e smorzatore, per unità di massa), la portanza delle ali che
  // cresce col quadrato della velocità e con l'assetto, e l'assetto stesso (coda giù da fermi, coda su in corsa, ruotato al decollo).
  // Così il tocco fa un piccolo rimbalzo vero, un tocco col muso troppo alto e troppo veloce fa «ballonzolare», e al decollo
  // l'aereo si alza piano da solo quando le ali portano più del peso (niente più salto di tre metri e muso in su)
  g: 9.81,               // m/s²
  molla: 150,            // s⁻²: rigidezza (2 Hz); sotto il peso pieno la gamba scende di 6,5 cm
  smorza: 3.4,           // s⁻¹: lo smorzatore (poco: il rimbalzo dev'essere un rimbalzo), più forte quando si comprime veloce
  smorzaVel: 0.4,       // s⁻¹ in più per ogni m/s di velocità della gamba (un tocco duro non fa un salto enorme)
  corsaGamba: 0.32,      // m: oltre, la gamba è a fine corsa (tonfo secco, la velocità verticale si annulla)
  velPorta: 42,          // m/s: velocità a cui le ali reggono il peso nell'assetto di decollo
  portaMax: 1.6,         // la portanza non supera 1,6 volte il peso
  tieniGiu: 0.6,         // senza manetta il pilota non lascia che le ali reggano più di 0,6 volte il peso: dopo il tocco si resta giù
  vCodaGiu: 22,          // m/s: sotto, la coda (o il muso del P-38) poggia
  vCodaSu: 34,           // m/s: sopra, in corsa la coda si alza e si corre sulle due ruote
  assettoRapido: 2.6,    // 1/s: quanto in fretta l'assetto segue quello voluto
  stickAssetto: 0.12,    // rad di assetto a stick tirato tutto
  quotaVolo: 2.4,        // m sopra le ruote a riposo: oltre si vola di nuovo (decollo o rimbalzo lungo)
  salita: 360,           // passi (6 s) dopo lo stacco in cui la cabrata è dolce e limitata (niente decollo in verticale)
  salitaMuso: [0.12, 0.5],// seno della cabrata massima: allo stacco e alla fine dei 6 s
  // (regole 32) l'avvicinamento con le ruote giù: più lenti (il carrello frena), e a pochi metri dalla pista l'effetto suolo e
  // la richiamata automatica (flare) ammorbidiscono la discesa se lo stick non tira già
  velCarrello: 0.72,     // frazione della crociera voluta col carrello giù (senza turbo): 59 m/s col P-51D
  velCarrelloFreno: 0.92,// frazione della velocità col freno, col carrello giù: 48 m/s
  quotaFlare: 10,        // m sulle ruote: sotto, effetto suolo e richiamata
  discesaFlare: [1.4, 0.6],// discesa massima (m/s) = 1,4 + 0,6 · quota: a 10 m 7,4 m/s, a un metro 2 m/s
  flare: [0.6, 0.25],    // la richiamata automatica porta la discesa a 0,6 + 0,25 · quota m/s (a un metro 0,85 m/s: un tocco morbido)
  posa: 0.4,             // m/s: sopra la pista, sotto quotaPosa, senza manetta né stick tirato si scende almeno così (si posa)
  quotaPosa: 3,          // m sulle ruote
  incidenza: 0.12,       // rad: col carrello giù e lenti il muso sta più alto della traiettoria (si vede, e conta per l'assetto al tocco)
  incidenzaFlare: 0.05,  // rad in più nella richiamata, a terra
  velMaxTerra: 70,       // m/s
  oltrePista: 25,        // m oltre i capi della pista in cui si può ancora rullare
  oltreLato: 14,         // m oltre il bordo della pista (l'erba): uscirne di corsa è uno schianto
  velSchianto: 20,       // m/s: uscendo dalla zona a questa velocità o più, si schianta; sotto, ci si ferma
  riarmoPassi: 300,      // 5 s fermi su una pista nostra: salute piena e «riarmato»
  // (regole 37) la portaerei: gancio d'arresto, cavi, catapulta e segnalatore (LSO)
  gancio: 5,             // m: il gancio sta dietro le ruote principali
  cavoStop: [55, 60, 66, 72], // m: in quanto spazio il cavo 1, 2, 3, 4 ferma l'aereo (decelerazione costante v²/2d: da 50 m/s circa 23 m/s²)
  barricata: 122,        // m dal bordo di poppa (lungo la pista): la rete d'emergenza, alzata quando il gancio o il carrello non vanno
  barricataVel: 80,      // m/s sul ponte: oltre, la rete cede (si va a sbattere o si riparte)
  barricataStop: 45,     // m: in quanto spazio la rete ferma l'aereo (da 70 m/s sono 5,5 g: duro, ma si scende)
  bolterDopo: 6,         // m oltre l'ultimo cavo, senza averlo preso: «bolter», si riparte a tutta manetta
  cata: 30,              // m/s² in più dalla catapulta (si parte da fermi col turbo sul ponte)
  cataVel: 56,           // m/s: velocità di lancio, poi la catapulta molla e restano le ali
  pendenza: 0.0612,      // tan 3,5°: la linea d'discesa verso il punto di tocco (il cavo 3)
  lsoDist: 1500,         // m da poppa: da qui il segnalatore vede l'aereo
  lsoPausa: 150,         // passi (2,5 s) tra due richiami dell'LSO
};

// (regole 32) l'assetto a terra di ogni aereo, in radianti di muso su rispetto al modello: riposo = tutte le ruote a terra
// (misurato sui modelli del carrello: fondo del ruotino rispetto al fondo delle ruote principali e loro distanza), corsa = sulle
// due ruote principali con la coda alzata, ruota = l'assetto di decollo; triciclo = il P-38 col ruotino davanti.
// (18/12, regole 118) `riposo` ora è esattamente l'assetto in cui le TRE ruote toccano la pista, calcolato dai vertici veri dei carrelli
// (tan = dislivello / distanza fra il fondo delle principali e quello del ruotino); strumenti/carrello-controllo.mjs (nella build) lo rimisura e
// ferma la pubblicazione se i numeri e il modello non coincidono: il ruotino non galleggia più (F4U 12 cm, J-Fight 50 cm) e non entra sotto la pista
export const ASSETTO = {
  p51: { riposo: 0.026, corsa: -0.08, ruota: 0.02 },
  f4u: { riposo: 0.249, corsa: 0.06, ruota: 0.17 },
  p38: { riposo: 0.045, corsa: 0.05, ruota: 0.15, triciclo: 1 },
  p47: { riposo: 0.186, corsa: 0.0, ruota: 0.12 },
  tbf: { riposo: 0.045, corsa: 0.0, ruota: 0.1 },   // [DA VERIFICARE] corsa e ruota stimati
};
ASSETTO.sbd = { riposo: 0.191, corsa: 0.0, ruota: 0.12 };   // SBD Dauntless (16/12) [DA VERIFICARE]
ASSETTO.a6m = { riposo: 0.188, corsa: 0.0, ruota: 0.11 };    // A6M Zero (16/12) [DA VERIFICARE]
ASSETTO.jfight = { riposo: 0.202, corsa: 0.0, ruota: 0.11 };   // J-Fight (18/12, regole 118): prima senza riga, col ruotino 0,5 m sopra la pista [DA VERIFICARE] corsa e ruota
ASSETTO.f6f = { riposo: 0.176, corsa: 0.0, ruota: 0.11 };   // F6F Hellcat (18/12, Meshy): riposo misurato sul carrello-f6f.glb, corsa e ruota come l'A6M [DA VERIFICARE]
// B-25 Mitchell (18/12, Meshy): triciclo come il P-38, riposo misurato sul carrello-b25.glb, ruota [DA VERIFICARE]. `senzaGancio`: il bombardiere di terra non ha il gancio
// d'arresto (e con 20,6 m d'ala non sta tra l'isola e il bordo del ponte, 19,5 m): sul ponte non prende i cavi (tocca e riparte dalla prua) e il gancio non si disegna
ASSETTO.b25 = { riposo: -0.005, corsa: 0.0, ruota: 0.12, triciclo: 1, senzaGancio: 1 };
// G4M Betty (18/12, Meshy): ruotino di coda, riposo misurato sul carrello-g3m.glb (4,3°), ruota [DA VERIFICARE]. `senzaGancio`: bombardiere di terra, con 25 m d'ala non sta sul ponte e non ha il gancio d'arresto (come il B-25)
ASSETTO.g3m = { riposo: 0.076, corsa: 0.0, ruota: 0.12, senzaGancio: 1 };
// C-47 Skytrain (18/12, Meshy): ruotino di coda, riposo misurato sul carrello-c47.glb (3,5°), ruota [DA VERIFICARE]. `senzaGancio`: trasporto di terra con 29 m d'ala, non sta sul ponte
ASSETTO.c47 = { riposo: 0.062, corsa: 0.0, ruota: 0.12, senzaGancio: 1 };
ASSETTO.p47d = { riposo: 0.15, corsa: 0.0, ruota: 0.12 };   // P-47D (18/12): riposo misurato (8,6°, tre ruote a −0,2 cm); corsa e ruota = p47 [DA VERIFICARE]
ASSETTO.a6m46 = { riposo: 0.129, corsa: 0.0, ruota: 0.11 };   // A6M-46 (18/12): riposo misurato (7,4°); corsa e ruota = a6m [DA VERIFICARE]
ASSETTO.rustwing = { riposo: 0.193, corsa: 0.0, ruota: 0.11 };   // RUSTWING (18/12): riposo misurato (11,0°); corsa e ruota come l'A6M [DA VERIFICARE]
export const ASSETTO_RISERVA = { riposo: 0.1, corsa: 0.0, ruota: 0.08 };

// (18/12, regole 118) dove stanno le ruote principali sul modello, per l'aereo che a terra ruota attorno al loro asse (grafica/rullaggio.js):
// asse = z delle due ruote principali rispetto all'origine (il muso è −z), largo = x di ognuna. Prima erano numeri a occhio: quello del F4U era
// a −1,8 invece che a −2,51 e l'aereo ruotava attorno a un punto 0,7 m davanti alle sue ruote. Misurati sui vertici da strumenti/carrello-controllo.mjs
// (`--misura`), che nella build ferma la pubblicazione se non coincidono col modello. Un aereo nuovo senza riga usa la riserva.
export const RUOTE_GEO = {
  p51: { asse: -2.81, largo: 1.69 },
  f4u: { asse: -2.51, largo: 1.82 },
  p38: { asse: -1.15, largo: 2.34 },
  p47: { asse: -2.5, largo: 2.35 },
  tbf: { asse: -3.2, largo: 2.16 },
  sbd: { asse: -2.0, largo: 2.0 },
  a6m: { asse: -3.01, largo: 1.11 },
  jfight: { asse: -0.9, largo: 2.0 },
  f6f: { asse: -3.09, largo: 1.7 },   // F6F (18/12): dal carrello di Meshy
  b25: { asse: -1.18, largo: 2.85 },
  g3m: { asse: -3.43, largo: 3.3 },
  c47: { asse: -4.69, largo: 2.75 },   // C-47 (18/12): dal carrello di Meshy, misurato da carrello-controllo.mjs   // G4M (18/12): dal carrello di Meshy, misurato da carrello-controllo.mjs  // B-25 (18/12): dal carrello di Meshy, misurato da carrello-controllo.mjs
  p47d: { asse: -2.48, largo: 2.38 },   // (18/12) misurati sul carrello (carrello-controllo.mjs --misura)
  a6m46: { asse: -3.54, largo: 1.77 },   // (18/12) misurati sul carrello
  rustwing: { asse: -2.12, largo: 1.44 },   // (18/12) misurati sul carrello
};
export const RUOTE_GEO_RISERVA = { asse: -2.4, largo: 1.9 };


// (18/12, regole 118) il gancio d'arresto si vede SOLO per appontare. Davide (18/12): «il carrello posteriore non esisterebbe in quasi tutti i
// modelli»: dietro l'aereo pendeva sempre, a carrello giù, un'asta nera lunga un metro (il gancio), anche su una pista di terra e anche sul P-51,
// sul P-47 e sul P-38, che non l'hanno mai avuto, e dalla camera dietro sembrava un carrello posteriore. Ora scende solo sulla linea
// d'avvicinamento di un ponte di portaerei, o mentre l'aereo rulla su un ponte (finché non parte la catapulta). Pura: la grafica (carrello.js)
// la legge a ogni fotogramma. `s` è lo stato del volo; senza mondo (menu, hangar) o senza carrello giù: gancio su.
export function gancioGiu(s) {
  if (!s || !s.carrello || !s.terreno || !s.terreno.piste) return false;
  if (senzaGancio(s)) return false;   // il B-25 e chi come lui non ha il gancio
  const piste = s.terreno.piste;
  if (s.rulla) { const p = piste[s.pistaTerra]; return !!(p && p.ponte) && !s.cata; }
  if (s.dir[1] > 0.1 && !s.bolter) return false;   // appena decollato dal ponte, in salita, il gancio è già su (dopo un mancato aggancio, bolter, resta giù)
  const lf = Math.sqrt(s.dir[0] * s.dir[0] + s.dir[2] * s.dir[2]);
  if (lf < 0.3) return false;
  const i = lineaPista(piste, s.pos[0], s.pos[2], s.dir[0] / lf, s.dir[2] / lf);
  return i >= 0 && !!piste[i].ponte;
}

// l'aereo del giocatore non ha il gancio d'arresto (ASSETTO.senzaGancio: oggi solo il B-25)
export const senzaGancio = s => !!(s && ASSETTO[s.aereo] && ASSETTO[s.aereo].senzaGancio);

// (regole 32) l'incidenza: col carrello giù e lenti il muso sta più alto della traiettoria, e di più nella richiamata vicino a
// terra (hr = metri sopra le ruote). È deterministica e senza stato: la grafica la disegna, la simulazione la usa al tocco
export function incidenza(carrello, vel, velCrociera, hr) {
  if (!carrello) return 0;
  const lento = Math.min(1, Math.max(0, (velCrociera * 0.9 - vel) / 40));
  const basso = Math.min(1, Math.max(0, 1 - hr / PISTA.quotaFlare));
  return PISTA.incidenza * lento + PISTA.incidenzaFlare * basso * lento;
}

// (regole 37) quanto si è avanti lungo la pista p (m dal capo a, anche negativo) e di lato (m con segno, positivo a sinistra verso b)
export function lungoPista(p, x, z) {
  const r = rif(p, x, z), rx = x - p.ax, rz = z - p.az;
  return [r[3], (-rx * r[2] + rz * r[1]) * -1];
}

// (regole 37) il segnalatore: dove sta l'aereo (x, y, z) rispetto alla linea di discesa verso il punto di tocco della pista del ponte
// `p`. Torna [distanza da poppa (m, positiva prima del bordo), quota sopra la linea (m, positiva = alto), lato (m, positivo = a sinistra
// dell'asse)], oppure null se non è sul ponte lontano da dietro. La linea sale di `pendenza` per ogni metro, dal punto di tocco
// (il terzo cavo). Deterministica e senza stato: la grafica ci disegna la palla e le luci, la simulazione i richiami
const _l = [0, 0, 0];
export function erroreLso(p, x, y, z) {
  const t = lungoPista(p, x, z), r = rif(p, x, z);
  const prima = -t[0];                       // m davanti al bordo di poppa (a)
  if (prima < -r[0] || prima > PISTA.lsoDist * 1.2) return null;
  const tocco = p.cavi ? p.cavi[Math.min(2, p.cavi.length - 1)] : 0;
  _l[0] = prima; _l[1] = (y - p.quota) - PISTA.pendenza * (prima + tocco); _l[2] = t[1];
  return _l;
}

// riferimento della pista p per il punto (x, z): [lunghezza, ux, uz, t, lat]
//   u: versore da a verso b, t: distanza lungo la pista dal capo a, lat: distanza dall'asse (sempre ≥ 0)
const _r = [0, 0, 0, 0, 0];
function rif(p, x, z) {
  const dx = p.bx - p.ax, dz = p.bz - p.az, L = Math.sqrt(dx * dx + dz * dz) || 1;
  const ux = dx / L, uz = dz / L, rx = x - p.ax, rz = z - p.az;
  _r[0] = L; _r[1] = ux; _r[2] = uz; _r[3] = rx * ux + rz * uz; _r[4] = Math.abs(-rx * uz + rz * ux);
  return _r;
}

// la pista sotto il punto (x, z): indice in piste, o −1. `testa` e `lato` sono i metri di tolleranza oltre i capi e
// oltre il bordo
export function sullaPista(piste, x, z, testa, lato) {
  for (let i = 0; i < piste.length; i++) {
    const p = piste[i], r = rif(p, x, z);
    if (r[3] >= -testa && r[3] <= r[0] + testa && r[4] <= p.largo / 2 + lato) return i;
  }
  return -1;
}

// la pista di cui si è sulla linea d'avvicinamento: col muso (fx, fz, orizzontale e di lunghezza 1) quasi lungo l'asse,
// da PISTA.avvicinamento metri prima della soglia (il capo da cui si entra) fino al capo opposto, dentro un corridoio
// che si stringe avvicinandosi. Indice in piste, o −1. Vale in tutti e due i versi della pista.
export function lineaPista(piste, x, z, fx, fz) {
  for (let i = 0; i < piste.length; i++) {
    const p = piste[i], r = rif(p, x, z);
    const d = fx * r[1] + fz * r[2];
    if (Math.abs(d) < PISTA.allineaLinea) continue;
    // distanza dalla soglia di ingresso: positiva prima, negativa sopra la pista
    const prima = d > 0 ? -r[3] : r[3] - r[0];
    if (prima > PISTA.avvicinamento || prima < -r[0]) continue;
    if (r[4] <= p.largo / 2 + PISTA.corridoio + 0.05 * Math.max(0, prima)) return i;
  }
  return -1;
}

// il tocco: le ruote posano su una pista? `muso` è il muso (versore), `dir` la direzione in cui si muove, `vel` la
// velocità, `b` il seno dell'inclinazione laterale. Torna 0 se non è un atterraggio valido (schianto), 1 se è buono,
// 2 se è duro; `esito` riceve [indice pista, discesa m/s]
export function valutaTocco(piste, x, z, muso, dir, vel, b, esito) {
  const i = sullaPista(piste, x, z, PISTA.marginePunta, PISTA.margineLato);
  if (i < 0) return 0;
  const lm = Math.sqrt(muso[0] * muso[0] + muso[2] * muso[2]);
  if (lm < 0.5) return 0;                              // muso quasi verticale
  const r = rif(piste[i], x, z);
  if (Math.abs((muso[0] * r[1] + muso[2] * r[2]) / lm) < PISTA.allineaTocco) return 0;
  if (Math.abs(b) > PISTA.bancataMax) return 0;
  if (muso[1] < PISTA.muso[0] || muso[1] > PISTA.muso[1]) return 0;
  const discesa = Math.max(0, -dir[1] * vel + (piste[i].vy || 0));   // (regole 63) un ponte che sale fa scendere l'aereo più in fretta, rispetto a lui
  if (discesa > PISTA.discesaMax) return 0;
  esito[0] = i; esito[1] = discesa;
  return discesa >= PISTA.discesaDura ? 2 : 1;
}

// la corsa resta dentro la pista (con la fascia d'erba e un po' oltre i capi)?
export function dentroZona(p, x, z) {
  const r = rif(p, x, z);
  return r[3] >= -PISTA.oltrePista && r[3] <= r[0] + PISTA.oltrePista && r[4] <= p.largo / 2 + (p.oltreLato || PISTA.oltreLato);
}
