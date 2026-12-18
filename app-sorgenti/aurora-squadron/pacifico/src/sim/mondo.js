// Aurora Squadron: Pacific 1942 — il mondo della prova: l'atollo di Midway (Eastern Island, Sand Island, Spit Island,
// la laguna e la barriera corallina).
//
// La quota del suolo e del fondale è una FUNZIONE (non una griglia): per ogni punto (x, z) si calcola la distanza dalle
// coste delle isole e dall'anello della barriera e se ne ricava l'altezza. La usano la simulazione (urti) e la grafica
// (la mesh delle isole e il colore dell'acqua campionano la stessa funzione), così l'aereo tocca terra dove si vede terra.
// Solo + − × ÷, Math.sqrt, min, max, floor e il rumore di numeri.js: lo stesso risultato su ogni dispositivo.
//
// Unità: metri. x verso est, z verso sud (il nord è −z, dove punta l'aereo senza rotazione), y la quota; il mare è y = 0.
// Origine: il centro di Eastern Island.
//
// [DA VERIFICARE] Forme, misure e posizioni sono APPROSSIMATE, disegnate a mano per la prova (Eastern Island di circa
// 1,8 × 1,1 km a triangolo, Sand Island più grande a ovest, l'anello della barriera di circa 10 km). Le tre piste a
// triangolo di Eastern Island seguono l'idea del campo del 1942, non le misure vere. Prima della Fase 4 (mondo aperto)
// le coste vanno ridisegnate da una carta vera (USGS o una foto del 1942 di pubblico dominio) e le misure controllate.

import { hash2, clamp, sen, cos, rng, atan2 } from './numeri.js';
import { quotaRilievi } from './rilievi.js';

export const LIVELLO_MARE = 0;

// ---- isole: poligoni (x, z a coppie), in senso orario visto dall'alto ----
const EASTERN = [
  -1050, 100, -800, -60, -450, -230, -100, -380, 300, -520, 600, -610, 760, -560, 820, -300,
  860, 0, 880, 300, 830, 520, 600, 580, 250, 520, -150, 420, -550, 290, -850, 190,
];

// Sand Island: un'ellisse storta, con la costa mossa da piccole rientranze fisse
function poligonoSand() {
  const cx = -4300, cz = -150, rx = 1650, rz = 950, n = 28;
  const mosse = rng(1942);
  const p = [];
  for (let k = 0; k < n; k++) {
    const a = (k / n) * 6.283185307179586;
    const r = 0.9 + mosse() * 0.16;
    // leggera rotazione dell'ellisse (circa 12°): x' = x cos − z sen
    const ex = cos(a) * rx * r, ez = sen(a) * rz * r;
    p.push(cx + ex * 0.978 - ez * 0.208, cz + ex * 0.208 + ez * 0.978);
  }
  return p;
}
function poligonoTondo(cx, cz, r, n) {
  const p = [];
  for (let k = 0; k < n; k++) { const a = (k / n) * 6.283185307179586; p.push(cx + cos(a) * r, cz + sen(a) * r * 0.7); }
  return p;
}

// ---- piste di Eastern Island (linea centrale e larghezza) ----
// [DA VERIFICARE] lunghezze e larghezze vere delle piste del 1942
export const PISTE_MIDWAY = [
  { ax: -800, az: 110, bx: 650, bz: -470, largo: 46, amica: true },
  { ax: -560, az: 235, bx: 780, bz: 380, largo: 46, amica: true },
  { ax: 690, az: -470, bx: 730, bz: 460, largo: 40, amica: true },
];

// ---- (regole 37, rifatta 17/12 regole 110, di nuovo 18/12 regole 119) la portaerei americana, ferma nella laguna a ovest di Eastern Island: una base in più ----
// (18/12, Davide: «li genero io su Meshy») è il suo modello di Meshy di una portaerei del 1942 (grafica/flotta.js, `portaerei`, 249 m, prua verso −z,
// linea d'acqua a y = 0, specchiato: l'isola a DRITTA come Enterprise, Hornet e Yorktown): ponte dritto blu scuro a 19,5 m, quattro ascensori
// dipinti, catapulta a prua. Le misure sono prese dal modello (strumenti/misura-portaerei.mjs), in coordinate della nave (X a dritta, Z verso poppa,
// origine al centro): ponte largo ±17,2 m, da −116 a +124; isola X 3..13, Z −11..32 (la base), alta 32 m sopra il ponte. `psi` gira la nave attorno a y
// (x' = X cos + Z sen, z' = −X sen + Z cos): con π/2 la prua guarda a ovest (−x) e si atterra da est, sopra Eastern Island.
// [DA VERIFICARE] cavi, pista e catapulta a occhio come per la giapponese.
export const PORTAEREI = {
  x: -1900, z: -200, psi: Math.PI / 2, quota: 19.5, beccheggio: 0, alza: 0, rollio: 0, vAlza: 0, vBecc: 0, vRoll: 0,   // quota: il ponte sta a 25,5 m dalla chiglia (misurato sul modello), meno 6 m di pescaggio
  scafo: { semi: 17, poppa: 124, prua: -116 },          // il ponte pieno: da −116 (a prua scende e si stringe) a 124 m, largo ±17 (si stringe alle estremità)
  isola: { x0: 3, x1: 13, z0: -11, z1: 32, alta: 32 },  // la sovrastruttura a dritta (X 3..13, Z −11..32 alla base), 32 m sopra il ponte
  // il contorno vero del ponte visto dall'alto, misurato sul modello: [Z, X a sinistra, X a dritta]
  profilo: [[-116, -12, 12], [-112, -13.4, 13.4], [-104, -15, 15], [-96, -15.8, 15.8], [-88, -16.5, 16.5], [-80, -17, 17], [80, -16.7, 16.7], [88, -16.3, 16.3], [96, -16, 16], [104, -15.6, 15.6], [112, -15, 15], [120, -13.9, 13.9], [124, -12, 12]],
  pista: { a: [-6, 121], b: [-6, -113], largo: 20 },    // la mezzeria spostata a sinistra di 6 m: l'ala di dritta (anche del TBF, 16,5 m) resta a 0,75 m dall'isola
  cavi: [42, 54, 66, 78],                               // metri dal bordo di poppa lungo la pista
  vx: 0, vz: 0, w: 0,                                   // (regole 38) velocità della nave (m/s) e quanto gira (rad/s), messe da posaPortaerei
};
// (regole 129) la portaerei GIAPPONESE (modello nave-portaerei-1942, una Hiryu: grafica/flotta.js `portaereiGiap`) come base amica di chi
// pilota un aereo giapponese (lato.js). Misure prese sui triangoli del modello già alla sua misura di gioco (249 m, linea d'acqua a y = 0):
// ponte di volo piano e DRITTO (niente ponte angolato) a 19,5 m, da Z −124 a 123,7, largo ±16 (si stringe alle estremità), isola a sinistra
// (X −20..−12, Z −6..18, in cima a 43 m: 24 m sopra il ponte). La pista d'appontaggio è la mezzeria spostata a dritta di 2 m perché le ali
// restino lontane dall'isola; i cavi sono gli stessi quattro a 42, 54, 66, 78 m da poppa. [DA VERIFICARE] cavi e pista a occhio come per l'americana.
// Le portaerei giapponesi non avevano catapulte: `senzaCata` = si decolla con la corsa libera sul ponte (volo.js passoRulla).
const GEOM_USA = { quota: PORTAEREI.quota, scafo: PORTAEREI.scafo, isola: PORTAEREI.isola, profilo: PORTAEREI.profilo, pista: PORTAEREI.pista, cavi: PORTAEREI.cavi, senzaCata: 0 };
const GEOM_GIAP = {
  quota: 19.5,
  scafo: { semi: 16, poppa: 123, prua: -124 },
  isola: { x0: -20, x1: -12, z0: -6, z1: 18, alta: 24 },
  profilo: [[-124, -8, 8], [-116, -11, 11], [-104, -14, 14], [-80, -15, 15], [-56, -16, 15], [-24, -16, 16], [16, -16, 16], [40, -15, 15], [80, -15, 15], [96, -13, 13], [112, -11, 11], [123, -8, 8]],
  pista: { a: [2, 121], b: [2, -121], largo: 20 },
  cavi: [42, 54, 66, 78],
  senzaCata: 1,
};
// da chiamare PRIMA di creare il mondo (creaMondo legge la pista del ponte): `giap` = il giocatore è dalla parte del Giappone
export function vestiPortaerei(giap) { Object.assign(PORTAEREI, giap ? GEOM_GIAP : GEOM_USA); }
// (regole 38, 56) la portaerei NAVIGA a 9 m/s (circa 17 nodi). Di solito fa un giro largo (raggio 1200 m, verso nord, la prua gira a
// destra) attorno a un punto della laguna; quando il giocatore le si avvicina (meno di 3,5 km e sotto i 900 m sul ponte) o parte dal
// ponte, si mette CONTROVENTO (con una virata di 1,1°/s al massimo) e ci resta 30 s dopo che lui se ne è andato. Poi torna sulla sua
// pista circolare di 1200 m attorno a un punto della laguna (si piega verso l'interno se è fuori, verso l'esterno se è dentro). La posa (x, z, psi) è un piccolo stato della partita (`s.rotta`, naveIniziale),
// non una funzione del tempo: un volo uguale rifà la stessa rotta. PORTAEREI.x/z/psi sono sempre quelli dell'ultimo `posaPortaerei`:
// la grafica e la fisica li leggono da lì
export const VEL_NAVE = 9, OMEGA_GIRO = 9 / 1200, OMEGA_MAX = 0.03, TIENI_VENTO = 1800;
const CASA = { x: -1900, z: -1400, raggio: 1200 };
const NAVE0 = { x: PORTAEREI.x, z: PORTAEREI.z, psi: PORTAEREI.psi };
export const naveIniziale = () => ({ x: NAVE0.x, z: NAVE0.z, psi: NAVE0.psi, w: 0, tieni: 0, t: 0, mare: 0, n: 0, evita: 0, evitaT: 0 });
// (regole 130) il mare mosso: dal vento (forza/10, 0 nella scuola) viene un beccheggio (±1,7° a mare 1, periodo 8,5 s) e un'alzata del ponte
// (±1,2 m, stesso periodo, sfasata): il ponte è un piano che si alza e si inclina attorno a Z = 0. Dipendono solo dal tempo della rotta (`nv.t`),
// perciò la stessa partita dà lo stesso mare. La grafica li legge da PORTAEREI.beccheggio e .alza (grafica/posa-nave.js)
export const quotaPonte = (Z, X = 0) => PORTAEREI.quota + PORTAEREI.alza - Z * sen(PORTAEREI.beccheggio) + X * sen(PORTAEREI.rollio);
// (regole 131) quanto sale il ponte nel punto (X, Z), m/s: serve al tocco (la discesa dell'aereo è rispetto al ponte)
export const velVerticalePonte = (X, Z) => PORTAEREI.vAlza - Z * cos(PORTAEREI.beccheggio) * PORTAEREI.vBecc + X * cos(PORTAEREI.rollio) * PORTAEREI.vRoll;
// il rollio (±2,3° a mare 1, periodo 11 s) si somma al beccheggio e all'alzata (8,5 s)
const moto = nv => {
  const w = 2 * Math.PI / 8.5, wr = 2 * Math.PI / 11, f = w * nv.t, fr = wr * nv.t + 0.7, P = PORTAEREI;
  P.beccheggio = nv.mare * 0.03 * sen(f); P.vBecc = nv.mare * 0.03 * w * cos(f);
  P.alza = nv.mare * 1.2 * sen(f + 1.3); P.vAlza = nv.mare * 1.2 * w * cos(f + 1.3);
  P.rollio = nv.mare * 0.04 * sen(fr); P.vRoll = nv.mare * 0.04 * wr * cos(fr);
};
const giraAttorno = a => { while (a > Math.PI) a -= 2 * Math.PI; while (a < -Math.PI) a += 2 * Math.PI; return a; };
// (regole 56) il vento di una partita: `vx, vz` dove soffia (m/s), `forza`. Il seme 1 (il predefinito) è un vento da ovest di 4 m/s;
// gli altri semi lo cambiano di direzione (da ovest, tra sudovest e nordovest) e di forza (3-9 m/s). Soffia sempre da ovest-ish:
// la portaerei va verso ovest, lontano dall'atollo
export function ventoDi(seme) {
  if ((seme | 0) === 1) return { vx: 4, vz: 0, forza: 4 };
  const h = k => { const x = Math.sin(((seme | 0) + k) * 12.9898) * 43758.5453; return x - Math.floor(x); };
  const a = (h(1) - 0.5) * (140 * Math.PI / 180), forza = 3 + 6 * h(2);
  return { vx: forza * cos(a), vz: forza * sen(a), forza };
}
// (regole 136) le celle di temporale di una missione col cielo da tempesta (`cielo.livello` 3): tre nuclei dentro l'arena,
// scelti dal seme (posto e raggio 650-1050 m). Dentro e intorno a una cella l'aria è mossa: raffica() dà la spinta.
export function celleTempesta(seme, arena) {
  const h = k => { const x = Math.sin(((seme | 0) + 31 * k) * 78.233) * 43758.5453; return x - Math.floor(x); };
  return [0, 1, 2].map(i => {
    const a = (i / 3 + h(i) * 0.3) * 2 * Math.PI, d = arena.raggio * (0.15 + 0.55 * h(i + 7));
    return { x: arena.cx + Math.cos(a) * d, z: arena.cz + Math.sin(a) * d, r: 650 + 400 * h(i + 13) };
  });
}
// la spinta dell'aria al passo `n` nel punto (x, z): k 0..1 (quanto si è dentro una cella), poi velocità m/s di raffica
// (su-giù forte, di lato più piano). Solo seni del passo: deterministica, niente numeri a caso.
const _raf = { k: 0, vx: 0, vy: 0, vz: 0 };
export function raffica(celle, x, z, n) {
  let k = 0;
  for (const c of celle) {
    const d = Math.hypot(x - c.x, z - c.z) / c.r, f = d >= 1.6 ? 0 : d <= 0.5 ? 1 : (1.6 - d) / 1.1;
    if (f > k) k = f;
  }
  k = k * k * (3 - 2 * k);
  const t = n / 60;
  _raf.k = k;
  _raf.vy = k * (5.5 * Math.sin(t * 0.55) + 3 * Math.sin(t * 1.9 + 1.3) + 1.5 * Math.sin(t * 5.3));
  _raf.vx = k * 2.4 * Math.sin(t * 1.3 + 1); _raf.vz = k * 2.4 * Math.sin(t * 1.1 + 2);
  return _raf;
}
export function posaPortaerei(nv, m) {
  PORTAEREI.x = nv.x; PORTAEREI.z = nv.z; PORTAEREI.psi = nv.psi; PORTAEREI.w = nv.w; moto(nv);
  PORTAEREI.vx = -VEL_NAVE * sen(nv.psi); PORTAEREI.vz = -VEL_NAVE * cos(nv.psi);
  const p = m && m.piste.find(q => q.ponte);
  if (p) {
    const P = PORTAEREI, [ax, az] = naveInMondo(P.pista.a[0], P.pista.a[1]), [bx, bz] = naveInMondo(P.pista.b[0], P.pista.b[1]);
    p.ax = ax; p.az = az; p.bx = bx; p.bz = bz;
    const xm = (P.pista.a[0] + P.pista.b[0]) / 2, zm = (P.pista.a[1] + P.pista.b[1]) / 2;
    p.quota = quotaPonte(zm, xm); p.vy = velVerticalePonte(xm, zm);   // (regole 130, 131) la pista sale e scende, si inclina e ha la sua velocità verticale
  }
}
// un passo di dt secondi della rotta `nv`; `g` = {x, y, z} del giocatore
// (regole 132, 16/12 «tutti i teatri») la costa: `terra(x, z)` dice se un punto è terra emersa. Ogni 6 passi la nave guarda avanti lungo la rotta
// (150..1150 m, tre punti di fianco fino a ±110 m); se trova terra vira dalla parte con più mare (alla virata massima, raggio 300 m) e tiene quella
// virata finché davanti il mare è libero (almeno 8 s): ha la precedenza sul controvento e sul giro attorno a casa. Vale per ogni teatro e scenario.
// Le secche NON contano come terra: la laguna ha fondali di 1,8-9 m contro 8 m di pescaggio e la nave vi resterebbe intrappolata
const LIBERO = 1100;   // m di mare libero davanti per dirsi al sicuro
const DIST_COSTA = [150, 250, 350, 450, 550, 650, 750, 850, 950, 1050, 1150], LATI_COSTA = [0, -55, 55, -110, 110];
function liberoAvanti(nv, psi, terra) {
  const fx = -sen(psi), fz = -cos(psi), lx = -fz, lz = fx;
  for (const d of DIST_COSTA) for (const s of LATI_COSTA) if (terra(nv.x + fx * d + lx * s, nv.z + fz * d + lz * s)) return d;
  return Infinity;
}
export function avanzaNave(nv, vento, g, dt, terra = null) {
  // il giro controvento parte presto (da 10 km, sotto i 1500 m): a 1,7°/s una virata di 150° dura 90 s, un aereo a 60 m/s ne fa 5,4 km;
  // in finale (entro 4 km) la nave tiene la rotta qualunque cosa faccia il giro attorno a casa
  const dG = Math.hypot(g.x - nv.x, g.z - nv.z), vicino = dG < 10000 && g.y < PORTAEREI.quota + 1500;
  if (vicino) nv.tieni = TIENI_VENTO; else if (nv.tieni > 0) nv.tieni--;
  const rx = nv.x - CASA.x, rz = nv.z - CASA.z, dCasa = Math.hypot(rx, rz);
  let w;
  if (nv.tieni > 0 && vento.forza > 0.5 && (dCasa < CASA.raggio + 1500 || dG < 4000)) w = giraAttorno(Math.atan2(vento.vx, vento.vz) - nv.psi) / dt;
  else {
    // la pista circolare attorno al punto di casa: rotta voluta = la tangente (in senso orario visto dall'alto), piegata verso
    // l'interno se la nave è più fuori del raggio e verso l'esterno se è più dentro; la virata segue con un anticipo (il giro di regime)
    const th = Math.atan2(rz, rx), beta = Math.max(-1, Math.min(1, (dCasa - CASA.raggio) / 500)) * 0.8;
    const fx = -sen(th) * cos(beta) - cos(th) * sen(beta), fz = cos(th) * cos(beta) - sen(th) * sen(beta);
    w = -OMEGA_GIRO + 0.2 * giraAttorno(Math.atan2(-fx, -fz) - nv.psi);
  }
  if (terra) {
    nv.n = (nv.n | 0) + 1;
    if (nv.n % 6 === 0) {
      const c0 = liberoAvanti(nv, nv.psi, terra);
      // si sceglie una nuova rotta se è la prima volta, se la scelta è scaduta o se la terra è vicina (sotto 450 m davanti)
      if (c0 < LIBERO && (!nv.evita || nv.evitaT <= 0 || c0 < 450)) {
        // la rotta libera più vicina a quella attuale (a destra o a sinistra, a passi di 0,2 rad); se non ce n'è, la più libera
        let mig = 0, migC = c0;
        for (let k = 1; k <= 16 && migC < LIBERO; k++) for (const sg of [1, -1]) { const c = liberoAvanti(nv, nv.psi + sg * 0.2 * k, terra); if (c > migC) { migC = c; mig = sg * 0.2 * k; } }
        nv.evita = 1; nv.obj = nv.psi + mig; nv.evitaT = 180;
      } else if (nv.evita && nv.evitaT <= 0 && c0 >= LIBERO) nv.evita = 0;
    }
    if (nv.evita) { w = giraAttorno(nv.obj - nv.psi) * 0.5 / dt * Math.min(1, dt * 12); nv.evitaT--; }
  }
  w = Math.max(-OMEGA_MAX, Math.min(OMEGA_MAX, w));
  nv.w = w; nv.psi += w * dt; nv.t += dt; nv.mare = Math.min(1, vento.forza / 10);
  nv.x += -VEL_NAVE * sen(nv.psi) * dt; nv.z += -VEL_NAVE * cos(nv.psi) * dt;
}
// (regole 38) il punto (X, Z) della nave sta dentro il contorno dello scafo visto dall'alto? (interpolazione di `profilo`)
export function dentroScafo(X, Z) {
  const f = PORTAEREI.profilo;
  if (Z < f[0][0] || Z > f[f.length - 1][0]) return false;
  let i = 1; while (i < f.length - 1 && f[i][0] < Z) i++;
  const a = f[i - 1], b = f[i], k = (Z - a[0]) / (b[0] - a[0] || 1);
  return X >= a[1] + (b[1] - a[1]) * k && X <= a[2] + (b[2] - a[2]) * k;
}
// da coordinate nave (X, Z) a mondo (x, z) e ritorno
export function naveInMondo(X, Z) {
  const c = cos(PORTAEREI.psi), s = sen(PORTAEREI.psi);
  return [PORTAEREI.x + X * c + Z * s, PORTAEREI.z - X * s + Z * c];
}
// il contrario: da mondo (x, z) a coordinate della nave [X, Z] (X a dritta, Z verso poppa). Per i siluri e le bombe sulla flotta
export function naveLocale(x, z) {
  const c = cos(PORTAEREI.psi), s = sen(PORTAEREI.psi), ex = x - PORTAEREI.x, ez = z - PORTAEREI.z;
  return [ex * c - ez * s, ex * s + ez * c];
}
function pistaPortaerei() {
  const P = PORTAEREI, [ax, az] = naveInMondo(P.pista.a[0], P.pista.a[1]), [bx, bz] = naveInMondo(P.pista.b[0], P.pista.b[1]);
  return { ax, az, bx, bz, largo: P.pista.largo, amica: true, ponte: 1, quota: P.quota, cavi: P.cavi, oltreLato: 8, senzaCata: !!P.senzaCata };   // (17/12) il ponte d'epoca è largo ±16 m (con 22 troppo largo, con 4 troppo stretto per il pilota automatico)
}

// ---- la base nemica: un'isola vulcanica INVENTATA a est dell'atollo ----
// PROVVISORIA (21/11/2026): il piano prevede isole vulcaniche prese da rilievi veri del Pacifico; per la prova del
// combattimento serve subito un posto dove mettere la contraerea e gli aerei parcheggiati, e Midway era americana.
// Pianura a ovest con la pista, un cono vulcanico a est.
//
// SCENARI (Davide 22/11: «non sempre le stesse isole nello stesso posto, isole con gli aeroporti leggermente diverse»):
// la base è descritta nel suo riferimento (x lungo la pista, z di lato, origine al centro dell'isola) e ogni scenario
// la mette in un posto diverso, girata, con un'isola di forma e misura diverse, il vulcano più alto o più basso e la
// pista più lunga o più corta. Lo scenario viene dal seme della partita (vedi scenario()): stesso seme, stesso mondo.
// Tutti i posti stanno fuori dall'anello dell'atollo, dentro l'area di volo, lontani da Eastern Island.
export const SCENARI = [
  { nome: 'East Island',      cx: 2650, cz: -1480, rot: 0,     rx: 980,  rz: 560, forma: 1943, monte: { x: 570, z: -60, r: 430, h: 165 }, pista: [-570, 110, 50], flotte: [[6750, 1000], [6000, -4000]] },
  { nome: 'Northeast Island', cx: 3700, cz: -3500, rot: 0.62,  rx: 1080, rz: 620, forma: 2101, monte: { x: 600, z: 80, r: 470, h: 210 },  pista: [-650, 150, -20], flotte: [[3750, 1250], [7500, -2000]] },
  { nome: 'Southeast Island', cx: 3200, cz: 2500,  rot: -0.85, rx: 940,  rz: 600, forma: 3307, monte: { x: 560, z: -40, r: 380, h: 130 }, pista: [-560, 80, 70], flotte: [[4750, -2250], [7250, 2250]] },
  { nome: 'Far East Island',  cx: 4700, cz: -300,  rot: 1.45,  rx: 1020, rz: 540, forma: 4409, monte: { x: 580, z: 30, r: 450, h: 240 },  pista: [-600, 130, 30], flotte: [[6250, -4000], [1750, 2750]] },
];
// flotte: i centri delle rotte delle due flottiglie giapponesi (vedi navi.js), lontani dall'isola dello scenario
// il seme sceglie lo scenario: 1 → il primo (quello di sempre), 2 → il secondo…
export const scenario = seme => SCENARI[(((seme | 0) - 1) % SCENARI.length + SCENARI.length) % SCENARI.length];

// dal riferimento della base al mondo: girata di rot attorno al centro, poi spostata
function aMondo(b, lx, lz) {
  const c = cos(b.rot), sn = sen(b.rot);
  return [b.cx + lx * c - lz * sn, b.cz + lx * sn + lz * c];
}
function creaBase(b) {
  const p = [], mosse = rng(b.forma), n = 30;
  for (let k = 0; k < n; k++) {
    const a = (k / n) * 6.283185307179586, r = 0.88 + mosse() * 0.18;
    p.push(...aMondo(b, cos(a) * b.rx * r, sen(a) * b.rz * r));
  }
  const [mx, mz] = aMondo(b, b.monte.x, b.monte.z);
  // la pista: da pista[0] a pista[1] lungo x, a pista[2] di lato (nel riferimento della base)
  const [ax, az] = aMondo(b, b.pista[0], b.pista[2]), [bx, bz] = aMondo(b, b.pista[1], b.pista[2]);
  return {
    poligono: p, monte: { x: mx, z: mz, r: b.monte.r, h: b.monte.h },
    pista: { ax, az, bx, bz, largo: 40 },
    // strada ad anello intorno alla pista (prima era il rettangolo 1900..2800 × −1520..−1330)
    strada: [[-750, -40], [150, -40], [150, 150], [-750, 150]].map(([x, z]) => aMondo(b, x, z)),
    // contraerea: tipo 0 leggera, 1 pesante [DA VERIFICARE] posti inventati per la prova
    contraerea: [[-350, 190, 0], [-90, -160, 1], [200, 150, 0], [-500, -220, 1],
      // Davide (23/11): «molta più contraerea». Altre cinque postazioni intorno alla pista
      [-650, -250, 1], [250, -280, 1], [-150, 330, 0], [-800, 260, 0], [-300, -330, 1]].map(([x, z, t]) => [...aMondo(b, x, z), t]),
  };
}

// ---- l'atollo: anello della barriera corallina ----
export const ATOLLO = { cx: -3000, cz: -2800, r: 5300 };

// ---- (16/12) i TEATRI: lo stesso gioco in posti diversi del Pacifico ----
// Il seme della partita porta anche il teatro: i semi 1..4 sono gli scenari della base nemica a Midway (come sempre), 5..8 gli
// stessi quattro scenari nella giungla vulcanica, 9..12 sull'atollo di corallo. Le piste, la laguna del Dogfight, le flotte e la
// base nemica stanno negli STESSI punti in ogni teatro (così missioni, arena, scuola e battaglia non cambiano): cambiano le isole,
// la barriera, il colore del suolo, le piante e il cielo di partenza. I voli di Midway restano identici a prima.
//   atollo   la barriera corallina (cx, cz, r; `assente: true` = oceano aperto, nessun teatro oggi lo usa)
//   cielo    l'ora e la foschia di partenza del volo libero (il tempo, la pioggia e i fulmini restano quelli del seme)
// [DA VERIFICARE] forme, quote e posti sono INVENTATI, ispirati alla geografia delle Salomone (isola vulcanica con giungla) e
// delle Gilbert/Marshall (atollo con laguna e motu); non sono carte vere.
// la giungla ha una laguna piccola e chiusa attorno all'arena del Dogfight (le isole amiche stanno sulla sua cresta)
const ATOLLO_GIUNGLA = { cx: -2000, cz: -700, r: 3000 };
// la barriera passa per Eastern Island e Sand Island (che stanno sulla cresta, come i motu veri) e racchiude la laguna del Dogfight
const ATOLLO_CORALLO = { cx: -2000, cz: -3600, r: 4118 };
// l'isola amica della giungla: contiene il triangolo delle piste e si allunga a nord, dove sale il monte (fuori dalle piste)
const EASTERN_GIUNGLA = [
  -1150, 60, -1000, -250, -700, -600, -350, -1000, 50, -1500, 450, -1800, 850, -1750, 1100, -1400, 1050, -900, 980, -500,
  900, -100, 900, 300, 830, 520, 600, 580, 250, 520, -150, 420, -550, 290, -850, 190,
];
export const TEATRI = [
  { id: 0, nome: 'MIDWAY', atollo: ATOLLO, cielo: null },
  { id: 1, nome: 'JUNGLE VOLCANO', atollo: ATOLLO_GIUNGLA, cielo: { ora: 7.4, foschia: 1.5 } },
  { id: 2, nome: 'CORAL ATOLL', atollo: ATOLLO_CORALLO, cielo: { ora: 12.4, foschia: 0.85 } },
];
export const teatroDi = seme => Math.max(0, Math.floor(((seme | 0) - 1) / SCENARI.length)) % TEATRI.length;
// il seme del teatro `t` con lo scenario `scen` (1..4)
export const semeTeatro = (scen, t) => scen + SCENARI.length * t;

// i motu della barriera corallina: isolotti bassi lungo la cresta, fuori dalla parte con le isole della base amica
function motuAtollo(a) {
  const mosse = rng(1944), out = [];
  const N = 13, da = 150, a1 = 390;   // gradi: l'arco sud (40°..140°) è occupato da Eastern, Spit e Sand Island
  for (let k = 0; k < N; k++) {
    const ang = (da + (a1 - da) * (k + 0.2 + mosse() * 0.6) / N) * 0.017453292519943295;
    const r = a.r + (mosse() - 0.5) * 120, cx = a.cx + cos(ang) * r, cz = a.cz + sen(ang) * r;
    const lungo = 130 + mosse() * 330, largo = 45 + mosse() * 70, n = 12, p = [];
    for (let j = 0; j < n; j++) {
      const t = (j / n) * 6.283185307179586, ex = cos(t) * lungo * (0.82 + mosse() * 0.3), ez = sen(t) * largo * (0.82 + mosse() * 0.3);
      // lungo la tangente della barriera: x' = ex·(−sen) + ez·cos con l'angolo della cresta
      p.push(cx + ex * -sen(ang) + ez * cos(ang), cz + ex * cos(ang) + ez * sen(ang));
    }
    out.push({ nome: `Motu ${k + 1}`, p, alta: 1.7 + mosse() * 0.6, motu: true });
  }
  return out;
}

// area di volo della prova: un cerchio che tiene dentro le isole, la barriera, la base nemica e i rilievi veri
// (21/11/2026 allargata per la base nemica; 22/11 molto di più; la sera del 22/11 Aogashima e il vulcano sono andati
// fuori, oltre il muro: si vedono all'orizzonte ma non ci si arriva)
export const AREA = { cx: 0, cz: -500, raggio: 9200, muro: 9800 };

// arena del Dogfight (2/12, Davide: «una modalità ristretta, pochi aerei avversari, senza bombardieri; quando il
// giocatore si allontana rientra nel box»): un cerchio sopra la laguna di Midway, tra Eastern Island e Sand Island,
// lontano dalla base nemica e dalle flotte (lì non spara nessuna contraerea). Oltre `raggio` l'aereo viene girato
// verso il centro piano piano (pieno a raggio + `rientro`), a raggio + `muro` si ferma come al muro dell'area.
//   quota: dove si parte e si riparte · tetto: quota massima (più bassa del volo libero, il duello resta vicino)
// (4/12 sera, Davide: «parti quasi ai limiti di altezza, così è tutto più facile»: si partiva a 700 m, i 2300 piedi
// che segna l'altimetro della cabina. Ora 1500 m, 300 sotto il tetto: c'è quota da spendere in picchiata e il mare è
// lontano; il tetto resta 1800 così gli Zero restano vicini)
export const ARENA = { cx: -2000, cz: -700, raggio: 2200, rientro: 550, muro: 900, quota: 1500, tetto: 1800 };

// distanza con segno da un poligono (negativa dentro): versione con sole radici quadrate
function distanzaPoligono(p, x, z) {
  const n = p.length / 2;
  let d = Infinity, s = 1;
  for (let i = 0, j = n - 1; i < n; j = i, i++) {
    const xi = p[2 * i], zi = p[2 * i + 1], xj = p[2 * j], zj = p[2 * j + 1];
    const ex = xj - xi, ez = zj - zi, wx = x - xi, wz = z - zi;
    const t = clamp((wx * ex + wz * ez) / (ex * ex + ez * ez), 0, 1);
    const bx = wx - ex * t, bz = wz - ez * t;
    const dd = bx * bx + bz * bz;
    if (dd < d) d = dd;
    const c1 = z >= zi, c2 = z < zj, c3 = ex * wz > ez * wx;
    if ((c1 && c2 && c3) || (!c1 && !c2 && !c3)) s = -s;
  }
  return s * Math.sqrt(d);
}

// distanza (senza segno) da un segmento
function distanzaSegmento(x, z, ax, az, bx, bz) {
  const ex = bx - ax, ez = bz - az, wx = x - ax, wz = z - az;
  const t = clamp((wx * ex + wz * ez) / (ex * ex + ez * ez), 0, 1);
  const dx = wx - ex * t, dz = wz - ez * t;
  return Math.sqrt(dx * dx + dz * dz);
}

// rumore "a valori" morbido (come nel prototipo)
function rumore(x, z, seme) {
  const ix = Math.floor(x), iz = Math.floor(z);
  const fx = x - ix, fz = z - iz;
  const sx = fx * fx * (3 - 2 * fx), sz = fz * fz * (3 - 2 * fz);
  const a = hash2(ix, iz, seme), b = hash2(ix + 1, iz, seme);
  const c = hash2(ix, iz + 1, seme), d = hash2(ix + 1, iz + 1, seme);
  return a + (b - a) * sx + (c - a) * sz + (a - b - c + d) * sx * sz;
}
const liscio = (a, b, v) => { const t = clamp((v - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); };

// oltre questa distanza dalla costa la piattaforma di un'isola è più profonda della laguna e non conta più
const MARGINE_ISOLA = 650;

export function creaMondo(seme = 1) {
  const sc = scenario(seme), teatro = TEATRI[teatroDi(seme)], base = creaBase(sc);
  const giungla = teatro.id === 1, corallo = teatro.id === 2;
  // la base nemica del teatro: sulla giungla il vulcano è più alto, sull'atollo è una cresta bassa di corallo
  const monteNemico = giungla ? { ...base.monte, h: base.monte.h * 1.25 } : corallo ? { ...base.monte, h: 34, r: base.monte.r * 0.7 } : base.monte;
  const isole = [
    giungla ? { nome: 'Eastern Island', p: EASTERN_GIUNGLA, alta: 4.4, giungla: true, monte: { x: 450, z: -1250, r: 760, h: 235 }, etichetta: 'JUNGLE I.' }
      : { nome: 'Eastern Island', p: EASTERN, alta: 3.4 },
    giungla ? { nome: 'Sand Island', p: poligonoSand(), alta: 4.2, giungla: true, monte: { x: -4350, z: -150, r: 1000, h: 165 }, etichetta: 'HILL I.' }
      : { nome: 'Sand Island', p: poligonoSand(), alta: 3.8 },
    { nome: 'Spit Island', p: poligonoTondo(-1900, 380, 120, 10), alta: 1.6 },
    { nome: 'Base nemica', p: base.poligono, alta: 3.2, monte: monteNemico, nemica: true, corallo },
    ...(corallo ? motuAtollo(teatro.atollo) : []),
  ];
  for (const i of isole) {
    let x0 = Infinity, x1 = -Infinity, z0 = Infinity, z1 = -Infinity;
    for (let k = 0; k < i.p.length; k += 2) { x0 = Math.min(x0, i.p[k]); x1 = Math.max(x1, i.p[k]); z0 = Math.min(z0, i.p[k + 1]); z1 = Math.max(z1, i.p[k + 1]); }
    i.box = { x0, x1, z0, z1 };
  }
  posaPortaerei(naveIniziale());   // ogni mondo nuovo parte con la nave dove stava
  const piste = [...PISTE_MIDWAY, base.pista, pistaPortaerei()];   // la quinta (indice 4) è la portaerei
  // il riquadro della pista nemica, per spianarla in quotaSuolo senza guardare tutte le piste ovunque
  const pn = base.pista, mb = pn.largo / 2 + 30;
  const boxPista = { x0: Math.min(pn.ax, pn.bx) - mb, x1: Math.max(pn.ax, pn.bx) + mb, z0: Math.min(pn.az, pn.bz) - mb, z1: Math.max(pn.az, pn.bz) + mb };
  // strade dei mezzi: l'anello della base nemica e il giro tra le piste di Eastern Island [DA VERIFICARE] inventate
  const strade = [base.strada, [[-300, -50], [400, -250], [550, 250], [0, 250]]];
  // partenza: sul mare, a 3,5 km dalla base verso Midway (girati di 18° come nella prova di sempre), muso verso la base.
  // rotta: angolo attorno a y, 0 = nord (−z), negativo = verso est
  const dx = -sc.cx, dz = -sc.cz, dl = Math.sqrt(dx * dx + dz * dz), g = -0.31, cg = cos(g), sg = sen(g);
  const ux = (dx * cg - dz * sg) / dl, uz = (dx * sg + dz * cg) / dl;
  const px = sc.cx + ux * 3500, pz = sc.cz + uz * 3500;
  const partenza = { x: px, z: pz, rotta: atan2(ux, uz) };
  return { seme, teatro: teatro.id, atollo: teatro.atollo, scenario: sc.nome, base: { cx: sc.cx, cz: sc.cz, versoMidwayX: dx / dl, versoMidwayZ: dz / dl }, isole, piste, boxPista, strade, contraerea: base.contraerea, partenza, flotte: sc.flotte };
}

// quota del suolo (o del fondale, negativa) nel punto (x, z)
export function quotaSuolo(m, x, z) {
  // fondale di base: oceano profondo fuori dall'anello, cresta della barriera, laguna dentro
  const A = m.atollo, dx = x - A.cx, dz = z - A.cz;
  const dr = Math.sqrt(dx * dx + dz * dz) - A.r;   // > 0 fuori dall'atollo
  const n1 = rumore(x / 260, z / 260, m.seme + 11);
  let h;
  if (dr > 0) h = Math.max(-0.4 - dr * 0.22, -320);      // fuori: il fondo scende ripido
  else {
    // dentro: dalla cresta (−0,4 m) alla laguna (−9 m), con teste di corallo sparse
    const laguna = -9 + liscio(0.62, 0.9, n1) * 7.2;
    h = Math.max(-0.4 + dr * 0.035, laguna);
  }
  // la cresta non è uniforme: varchi più profondi e tratti quasi affioranti
  if (dr > -260 && dr < 120) h += (rumore(x / 140, z / 140, m.seme + 12) - 0.5) * 1.1;

  // isole: spiaggia, dune basse, piattaforma sabbiosa intorno
  for (const i of m.isole) {
    const b = i.box;
    if (x < b.x0 - MARGINE_ISOLA || x > b.x1 + MARGINE_ISOLA || z < b.z0 - MARGINE_ISOLA || z > b.z1 + MARGINE_ISOLA) continue;
    const d = distanzaPoligono(i.p, x, z);
    let hi;
    if (d >= 0) {
      // in acqua: la sabbia scende piano, poi il bordo della piattaforma precipita nell'oceano. Deve arrivare al fondo
      // PRIMA del margine del riquadro: prima si fermava a −9 m e oltre il margine l'oceano saltava a −320 m, e dal
      // cielo si vedeva un quadrato turchese netto. Il bordo è mosso dal rumore, così non ricalca la forma dell'isola.
      const de = d + (rumore(x / 310, z / 310, m.seme + 16) - 0.5) * 180;
      hi = -0.05 - d * 0.014 - liscio(100, 560, de) * 520;
    }
    else {
      const dentro = -d;
      const duna = rumore(x / 95, z / 95, m.seme + 13) * 0.75 + rumore(x / 33, z / 33, m.seme + 14) * 0.25;
      // dune e dossi più marcati (22/11): da 1,6 a 3,4 m di variazione, perché l'isola non sembri una tavola
      hi = liscio(0, 22, dentro) * 1.0 + liscio(15, 140, dentro) * (i.alta - 1.4 + duna * 3.4 + rumore(x / 14, z / 14, m.seme + 17) * 0.5);
      if (i.monte) {
        // cono vulcanico: pendii che si addolciscono in basso, cima arrotondata, fianchi segnati dal rumore
        const mx = x - i.monte.x, mz = z - i.monte.z, dm = Math.sqrt(mx * mx + mz * mz) / i.monte.r;
        if (dm < 1) {
          const f = (1 - dm) * (1 - dm) * (1 + dm * 0.6);
          hi += i.monte.h * f * (0.82 + rumore(x / 60, z / 60, m.seme + 15) * 0.36) * liscio(0, 60, dentro);
        }
      }
    }
    if (hi > h) h = hi;
  }
  // i rilievi veri (isole e vulcano presi da modelli 3D, vedi rilievi.js)
  const hr = quotaRilievi(x, z);
  if (hr > h) h = hr;
  // (regole 37) la portaerei: il ponte pieno e l'isola sono solidi, dalla loro quota (il resto del mare resta com'era)
  {
    const P = PORTAEREI, ex = x - P.x, ez = z - P.z;
    if (ex * ex + ez * ez < 20000) {
      const c = cos(P.psi), sn = sen(P.psi), X = ex * c - ez * sn, Z = ex * sn + ez * c;
      if (dentroScafo(X, Z)) {
        const i = P.isola;
        const q = quotaPonte(Z, X) + (X >= i.x0 && X <= i.x1 && Z >= i.z0 && Z <= i.z1 ? i.alta : 0);
        if (q > h) h = q;
      }
    }
  }
  // le piste sono spianate a 2,2 m (la grafica ci appoggia sopra l'asfalto)
  const bp = m.boxPista;
  if ((z > -700 && z < 650 && x > -900 && x < 950) || (x > bp.x0 && x < bp.x1 && z > bp.z0 && z < bp.z1)) {
    for (const p of m.piste) {
      if (p.ponte) continue;   // il ponte della portaerei sta sopra il mare: niente terra spianata
      const ds = distanzaSegmento(x, z, p.ax, p.az, p.bx, p.bz);
      const bordo = p.largo / 2 + 18;
      if (ds < bordo) { const t = liscio(p.largo / 2, bordo, ds); h = 2.2 + (h - 2.2) * t; }
    }
  }
  return h;
}

// quota "solida": il suolo o il pelo dell'acqua, il più alto dei due
export const quotaSolida = (m, x, z) => Math.max(quotaSuolo(m, x, z), LIVELLO_MARE);
