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
  x: -1900, z: -200, psi: Math.PI / 2, quota: 19.5,   // quota: il ponte sta a 25,5 m dalla chiglia (misurato sul modello), meno 6 m di pescaggio
  scafo: { semi: 17, poppa: 124, prua: -116 },          // il ponte pieno: da −116 (a prua scende e si stringe) a 124 m, largo ±17 (si stringe alle estremità)
  isola: { x0: 3, x1: 13, z0: -11, z1: 32, alta: 32 },  // la sovrastruttura a dritta (X 3..13, Z −11..32 alla base), 32 m sopra il ponte
  // il contorno vero del ponte visto dall'alto, misurato sul modello: [Z, X a sinistra, X a dritta]
  profilo: [[-116, -12, 12], [-112, -13.4, 13.4], [-104, -15, 15], [-96, -15.8, 15.8], [-88, -16.5, 16.5], [-80, -17, 17], [80, -16.7, 16.7], [88, -16.3, 16.3], [96, -16, 16], [104, -15.6, 15.6], [112, -15, 15], [120, -13.9, 13.9], [124, -12, 12]],
  pista: { a: [-6, 121], b: [-6, -113], largo: 20 },    // la mezzeria spostata a sinistra di 6 m: l'ala di dritta (anche del TBF, 16,5 m) resta a 0,75 m dall'isola
  cavi: [42, 54, 66, 78],                               // metri dal bordo di poppa lungo la pista
  vx: 0, vz: 0, w: 0,                                   // (regole 38) velocità della nave (m/s) e quanto gira (rad/s), messe da posaPortaerei
};
// (regole 38) la portaerei NAVIGA: un giro largo (raggio 1200 m) a 9 m/s (circa 17 nodi) attorno a un punto nella laguna, verso nord
// (la prua gira a destra); 840 s per un giro. Parte dove stava ferma (x −1900, z −200, prua a
// ovest, quindi si atterra da est, controvento: il vento nel gioco non c'è, ma sul ponte le velocità si sottraggono). La posizione è
// una funzione del tempo di simulazione, così lo stesso volo rifà lo stesso mondo. PORTAEREI.x/z/psi sono sempre quelli dell'ultimo
// `posaPortaerei`: la grafica e la fisica li leggono da lì
export const VEL_NAVE = 9, RAGGIO_NAVE = 1200;
const NAVE0 = { x: PORTAEREI.x, z: PORTAEREI.z, psi: PORTAEREI.psi };
export function posaPortaerei(t) {
  const w = -VEL_NAVE / RAGGIO_NAVE, p = NAVE0.psi + w * t;
  PORTAEREI.psi = p;
  PORTAEREI.x = NAVE0.x + (VEL_NAVE / w) * (cos(p) - cos(NAVE0.psi));
  PORTAEREI.z = NAVE0.z - (VEL_NAVE / w) * (sen(p) - sen(NAVE0.psi));
  PORTAEREI.vx = -VEL_NAVE * sen(p); PORTAEREI.vz = -VEL_NAVE * cos(p); PORTAEREI.w = w;
}
// muove la nave al tempo t e rimette a posto la pista del ponte nel terreno `m`; restituisce la posa di prima
export function muoviPortaerei(m, t) {
  const prima = { x: PORTAEREI.x, z: PORTAEREI.z, psi: PORTAEREI.psi };
  posaPortaerei(t);
  const p = m.piste.find(q => q.ponte);
  if (p) {
    const P = PORTAEREI, [ax, az] = naveInMondo(P.pista.a[0], P.pista.a[1]), [bx, bz] = naveInMondo(P.pista.b[0], P.pista.b[1]);
    p.ax = ax; p.az = az; p.bx = bx; p.bz = bz;
  }
  return prima;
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
  return { ax, az, bx, bz, largo: P.pista.largo, amica: true, ponte: 1, quota: P.quota, cavi: P.cavi, oltreLato: 8 };   // (17/12) il ponte d'epoca è largo ±16 m (con 22 troppo largo, con 4 troppo stretto per il pilota automatico)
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
  posaPortaerei(0);   // ogni mondo nuovo parte con la nave dove stava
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
        const q = P.quota + (X >= i.x0 && X <= i.x1 && Z >= i.z0 && Z <= i.z1 ? i.alta : 0);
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
