// Aurora Squadron: Pacific 1942 — i mitraglieri dei bombardieri (18/12, regole 126).
//
// Davide: «per gli aerei grandi che hanno le mitragliatrici sono quelle a sparare in automatico contro gli aerei quando si
// avvicinano, mentre il giocatore non spara la mitragliatrice ma attiva solo i mitraglieri, che sparano in direzione
// avversaria se sono vicini». Quindi su un bombardiere ogni arma di difesa è un POSTO (torretta sul dorso, cannone in coda,
// finestrini o ventre): sta in un punto del modello, copre un SETTORE (un cono attorno al suo asse) e spara da solo al nemico
// più vicino che ci entra, entro `portata` metri, con l'anticipo e la caduta del colpo. Fuori dal settore tace: dal muso un
// bombardiere è indifeso, dalla coda no.
//   - il GIOCATORE: sul B-25 e sul G4M il tasto di fuoco non spara in avanti, attiva i posti (`SOLO`); sul TBF e sull'SBD,
//     che hanno anche le armi nel muso, spara in avanti e attiva il mitragliere (sim/volo.js, spara)
//   - il GIOCATORE AL POSTO (126): con la visuale MITRAGLIERE (main.js, il pulsante VIEW) si siede a uno dei posti, mira con lo stick e
//     spara con il fuoco da quella canna; l'aereo vola dritto da solo (volo.js, passo) e gli altri posti tacciono
//   - il COMPUTER (sim/battaglia.js, mitraglieriIA): ogni bombardiere della battaglia, nemico o amico, gregari compresi, spara
//     dai suoi posti a chi entra nel settore; contro il giocatore i colpi sono veri (`mitraglieri`), contro gli altri aerei
//     un lampo e una probabilità, come prima
//
// Come il resto di sim/: niente three.js, niente Math.random né trigonometria di Math (il caso viene da `casuale`, con seme);
// tutto ciò che decide la partita entra nell'impronta (improntaMitraglieri), ma solo dopo il primo colpo, così i voli degli
// altri aerei restano uguali al bit. I numeri sono di gioco [DA VERIFICARE con Davide: posizioni sui modelli e taratura].
//
// Le posizioni sono nel riferimento del modello (come `bocche` nella scheda dell'aereo): muso −z, y in alto, x a destra,
// origine sull'asse delle eliche a metà lunghezza.

import { casuale } from './nemici.js';
import { GIAPPONE } from '../squadre.js';
import { sen, cos, clamp } from './numeri.js';

const unit = (x, y, z) => { const l = Math.sqrt(x * x + y * y + z * z) || 1; return [x / l, y / l, z / l]; };
// un posto: `nome` com'è scritto sullo schermo (in inglese, si traduce da sé), `pos` dove sta la canna, `asse` il centro del settore, `cos` il coseno del suo semiangolo (0 = un emisfero intero,
// 0,75 = un cono di 41°), `canne` quante (i colpi escono a turno), `cadenza` passi tra un colpo e l'altro del posto,
// `vista` dove guarda chi si siede lì (di solito l'asse; la torretta dorsale guarda indietro, dall'alto sull'orizzonte),
// `danno` rispetto a una .50 del muso (0,9: un affusto girevole su un aereo che balla è meno preciso e pesante del colpo fisso; un cannone
// da 20 mm ne vale più di due, una 7,7 mm poco più della metà), `disp` dispersione in radianti
const posto = (nome, pos, asse, cos, o = {}) => ({
  nome, pos, asse: unit(asse[0], asse[1], asse[2]), vista: unit(...(o.vista || asse)), cos, canne: o.canne || 2, cadenza: o.cadenza || 6, danno: o.danno ?? 0.9,
  disp: o.disp ?? 0.03, portata: o.portata || 480,
});

export const POSTI = {
  // B-25 Mitchell (J): torretta dorsale a due .50 dietro l'abitacolo, mitragliere di coda, due .50 ai finestrini della vita
  b25: [
    posto('DORSAL TURRET', [0, 1.9, -0.5], [0, 1, 0.35], 0.15, { vista: [0, 0.2, 1] }),
    posto('TAIL GUN', [0, 1.0, 8.2], [0, 0.05, 1], 0.74),
    posto('LEFT WAIST GUN', [-1.0, 0.55, 3.2], [-1, -0.1, 0.55], 0.5, { canne: 1, cadenza: 9 }),
    posto('RIGHT WAIST GUN', [1.0, 0.55, 3.2], [1, -0.1, 0.55], 0.5, { canne: 1, cadenza: 9 }),
  ],
  // G4M Betty: torretta dorsale con un cannone da 20 mm, cannone da 20 mm in coda, due mitragliatrici da 7,7 mm ai finestrini
  g3m: [
    posto('DORSAL TURRET', [0, 1.85, 1.2], [0, 1, 0.35], 0.15, { canne: 1, cadenza: 11, danno: 2.1, vista: [0, 0.2, 1] }),
    posto('TAIL CANNON', [0, 0.3, 10.0], [0, 0.05, 1], 0.74, { canne: 1, cadenza: 11, danno: 2.1 }),
    posto('LEFT WINDOW GUN', [-1.1, 0.6, 3.6], [-1, -0.1, 0.55], 0.5, { canne: 1, cadenza: 9, danno: 0.6 }),
    posto('RIGHT WINDOW GUN', [1.1, 0.6, 3.6], [1, -0.1, 0.55], 0.5, { canne: 1, cadenza: 9, danno: 0.6 }),
  ],
  // TBF Avenger: torretta dorsale (una .50) e mitragliatrice ventrale (una .30) che copre sotto la coda
  tbf: [
    posto('DORSAL TURRET', [0, 1.75, 1.1], [0, 1, 0.35], 0.15, { canne: 1, cadenza: 8, vista: [0, 0.2, 1] }),
    posto('VENTRAL GUN', [0, -1.75, 2.9], [0, -1, 0.7], 0.5, { canne: 1, cadenza: 10, danno: 0.6 }),
  ],
  // SBD Dauntless: il mitragliere dietro il pilota, due .30 su un affusto girevole
  sbd: [
    posto('REAR GUN', [0, 1.35, 0.6], [0, 0.35, 1], 0.25, { canne: 2, cadenza: 8, danno: 0.6 }),
  ],
  // B-17 (solo nella battaglia): torretta dorsale, sfera ventrale, coda, due finestrini alla vita
  b17: [
    posto('DORSAL TURRET', [0, 1.9, -3.5], [0, 1, 0.2], 0.1, { vista: [0, 0.2, 1] }),
    posto('BALL TURRET', [0, -1.4, 0.5], [0, -1, 0.3], 0.1),
    posto('TAIL GUN', [0, 0.9, 10.5], [0, 0.05, 1], 0.74),
    posto('LEFT WAIST GUN', [-1.2, 0.3, 3.5], [-1, 0, 0.4], 0.5, { canne: 1 }),
    posto('RIGHT WAIST GUN', [1.2, 0.3, 3.5], [1, 0, 0.4], 0.5, { canne: 1 }),
  ],
  // B5N «Kate» e D3A «Val»: una mitragliatrice da 7,7 mm dietro il pilota (nessun'altra arma di difesa)
  b5n: [posto('REAR GUN', [0, 0.9, 1.0], [0, 0.25, 1], 0.2, { canne: 1, cadenza: 9, danno: 0.6, disp: 0.028 })],
  d3a: [posto('REAR GUN', [0, 0.9, 1.0], [0, 0.25, 1], 0.2, { canne: 1, cadenza: 9, danno: 0.6, disp: 0.028 })],
};
// i due bombardieri dove il tasto di fuoco NON spara in avanti: solo i mitraglieri (Davide). Gli altri (TBF, SBD) hanno
// anche le armi nel muso, che restano
export const SOLO = new Set(['b25', 'g3m']);
// chi ha i mitraglieri: serve all'hangar, alla radio e alle prove
export const hannoMitraglieri = id => !!POSTI[id];

// ---- geometria ----
// il vettore locale (muso −z) ruotato dal quaternione q (w, x, y, z) del giocatore
function ruotaQ(q, vx, vy, vz, out) {
  const w = q[0], x = q[1], y = q[2], z = q[3];
  const tx = 2 * (y * vz - z * vy), ty = 2 * (z * vx - x * vz), tz = 2 * (x * vy - y * vx);
  out[0] = vx + w * tx + (y * tz - z * ty);
  out[1] = vy + w * ty + (z * tx - x * tz);
  out[2] = vz + w * tz + (x * ty - y * tx);
  return out;
}
const _p = [0, 0, 0], _a = [0, 0, 0], _r = [0, 0, 0];

// Il telaio di un aereo della battaglia (nessun quaternione, solo il muso): destra, su e avanti nel mondo. Con il muso quasi verticale
// (cade o si impenna) la destra non è definita e si tiene l'ultima buona. La bancata si ignora: per un settore va bene.
function telaio(a, T) {
  // destra = avanti × su(0,1,0) = (−fz, 0, fx); su = destra × avanti
  let rx = -a.fz, rz = a.fx;
  const l = Math.sqrt(rx * rx + rz * rz);
  if (l < 0.05) { rx = T.rx; rz = T.rz; } else { rx /= l; rz /= l; }
  T.rx = rx; T.rz = rz;
  T.ux = -rz * a.fy; T.uy = rz * a.fx - rx * a.fz; T.uz = rx * a.fy;
  T.fx = a.fx; T.fy = a.fy; T.fz = a.fz;
  return T;
}
const _T = { rx: 1, rz: 0, ux: 0, uy: 1, uz: 0, fx: 0, fy: 0, fz: -1 };

// ---- il tiro: il versore che porta il colpo sul bersaglio ----
// Il colpo parte dal posto con la velocità di bocca `vc` PIÙ quella dell'aereo che spara (`va`). Il bersaglio (t, velocità `vt`)
// si sposta mentre il colpo vola, e il colpo cade: si cerca il tempo di volo con tre iterazioni (la chiusura dipende dalla
// direzione, da una coda il colpo sale verso un nemico che arriva, quindi non basta distanza/vc), poi la direzione
// d/t − va + metà caduta verso l'alto. Scrive in out il versore e restituisce il tempo di volo (s).
export function versoreDiTiro(mx, my, mz, tx, ty, tz, vtx, vty, vtz, vax, vay, vaz, vc, caduta, out) {
  let t = 0.3;
  for (let k = 0; k < 4; k++) {
    const px = tx + vtx * t - mx, py = ty + vty * t - my, pz = tz + vtz * t - mz, d = Math.sqrt(px * px + py * py + pz * pz) || 1;
    const chiude = vc + (px * vax + py * vay + pz * vaz) / d;   // quanto si avvicina il colpo lungo la linea di mira (la velocità dell'aereo conta solo lungo di essa)
    t = d / Math.max(200, chiude);
  }
  const wx = (tx + vtx * t - mx) / t - vax, wy = (ty + vty * t - my) / t - vay + 0.5 * caduta * t, wz = (tz + vtz * t - mz) / t - vaz;
  const l = Math.sqrt(wx * wx + wy * wy + wz * wz) || 1;
  out[0] = wx / l; out[1] = wy / l; out[2] = wz / l;
  return t;
}

// ---- il GIOCATORE ----
// Chiamata da volo.js (spara) a ogni passo. `attivo`: il tasto di fuoco (o il fuoco automatico) è premuto. `ctx`: i numeri di volo
// ({ vc: velocità di bocca, vita, caduta, danno: di una .50 col potenziamento, il nastro e il pilota, muni: { colpi, poche },
// fuoco: il tasto è premuto, auto: l'opzione del fuoco automatico }).
// Ogni posto guarda il nemico più vicino dentro il suo settore e spara. Restituisce true se il tasto NON deve far sparare in avanti.
export function mitraglieriGiocatore(s, attivo, ctx) {
  const posti = POSTI[s.aereo];
  if (!posti) return false;
  if (s.posto > 0) return fuocoAlPosto(s, posti, ctx);   // (126) seduto a un posto: spara solo quello, dove si mira
  const solo = SOLO.has(s.aereo);
  if (!attivo || s.cartucce === 0 || s.passo < s.fermoFino) return solo;
  if (!s.mitr) s.mitr = posti.map(() => ({ pronto: 0, n: 0 }));
  let sparato = false;
  for (let i = 0; i < posti.length; i++) {
    const P = posti[i], st = s.mitr[i];
    if (s.passo < st.pronto) continue;
    ruotaQ(s.q, P.pos[0], P.pos[1], P.pos[2], _p);
    ruotaQ(s.q, P.asse[0], P.asse[1], P.asse[2], _a);
    const mx = s.pos[0] + _p[0], my = s.pos[1] + _p[1], mz = s.pos[2] + _p[2];
    const z = nemicoNelSettore(s, mx, my, mz, _a, P.cos, P.portata);
    if (!z) continue;
    if (s.cartucce === 0) break;
    emetti(s, ctx, i, P, st, mx, my, mz, tiroSu(s, ctx, mx, my, mz, z));
    sparato = true;
  }
  if (sparato) s.eventi.push('sparoMitr');   // uno solo per passo: il suono e le luci non si moltiplicano con i posti
  return solo;
}

// il versore che porta il colpo dal punto (mx, my, mz) sul nemico `z`, con anticipo e caduta (scrive in _v)
const _v = [0, 0, 0];
function tiroSu(s, ctx, mx, my, mz, z) {
  versoreDiTiro(mx, my, mz, z.x, z.y, z.z, z.fx * z.vel, z.fy * z.vel, z.fz * z.vel, s.dir[0] * s.vel, s.dir[1] * s.vel, s.dir[2] * s.vel, ctx.vc, ctx.caduta, _v);
  return _v;
}

// un colpo dal posto i: esce dalla canna (a turno dalle due, ±22 cm), con la dispersione di un'arma girevole su un aereo che balla
// (stessa con cui sbagliano i mitraglieri nemici, con seme). `v` è il versore del tiro
function emetti(s, ctx, i, P, st, mx, my, mz, v) {
  st.pronto = s.passo + P.cadenza;
  ruotaQ(s.q, 1, 0, 0, _r);   // la destra dell'aereo nel mondo (per le due canne)
  const lato = P.canne > 1 ? ((st.n & 1) ? 0.22 : -0.22) : 0;
  const ox = mx + _r[0] * lato, oy = my + _r[1] * lato, oz = mz + _r[2] * lato;
  const e = P.disp;
  let dx = v[0] + (casuale(s) - 0.5) * 2 * e, dy = v[1] + (casuale(s) - 0.5) * 2 * e, dz = v[2] + (casuale(s) - 0.5) * 2 * e;
  const l = Math.sqrt(dx * dx + dy * dy + dz * dz) || 1; dx /= l; dy /= l; dz /= l;
  s.colpi.push({
    x: ox, y: oy, z: oz, vx: dx * ctx.vc + s.dir[0] * s.vel, vy: dy * ctx.vc + s.dir[1] * s.vel, vz: dz * ctx.vc + s.dir[2] * s.vel,
    fine: s.passo + ctx.vita, danno: ctx.danno * P.danno, mitr: i + 1,
  });
  // un colpo di due costa una cartuccia: i mitraglieri consumano meno delle armi del muso (due canne, mezza cadenza ciascuna)
  if (st.n++ % 2 === 0 && s.cartucce > 0) {
    s.cartucce--;
    if (s.cartucce === Math.round(ctx.muni.colpi * ctx.muni.poche)) { s.cartUsate = 1; s.eventi.push('munizioni'); }
    if (s.cartucce === 0) { s.cartUsate = 1; s.eventi.push('winchester'); }
  }
  s.mitrUso = (s.mitrUso | 0) + 1;
}

// ---- il GIOCATORE AL POSTO (126) ----
// Davide: «nei bombardieri per sparare prevedi la possibilità di cambiare visuale ed essere uno dei mitraglieri, di volta in volta
// le diverse mitragliatrici, e sparare ai nemici da lì». Il posto arriva nel comando (tre bit di `cmd.b` da POSTO_BIT: 0 al comando,
// k = il k-esimo posto di POSTI), quindi sta nella registrazione. Seduti al posto:
//   - lo stick non pilota: muove la MIRA della canna (una velocità, come lo stick del volo) dentro il settore del posto; l'aereo vola
//     dritto da solo (volo.js) e se il suolo si avvicina tira su piano
//   - il fuoco spara SOLO da quel posto, lungo la mira, con un aiuto se un nemico è entro ~10° dalla mira (anticipo e caduta come
//     per i mitraglieri automatici); col fuoco automatico dell'opzione spara da sola quando un nemico è lì
//   - gli altri posti tacciono, le armi del muso pure
// La mira è un versore nel riferimento dell'aereo (muso −z, y in alto), `s.mitrAim`: a destra/sinistra gira attorno a y, su/giù
// alza o abbassa; il «sopra» della camera resta quello dell'aereo (scena.js), quindi niente rollio. Senza trigonometria di Math.
export const POSTO_BIT = 15, POSTO_MASCHERA = 7;
const PASSO = 1 / 60, RATE_MIRA = 1.7, AIUTO_COS = 0.985, TETTO_Y = 0.995;

// il posto del comando (0 se l'aereo non ne ha o il numero non c'è)
export function postoDelComando(s, cmd) {
  const posti = POSTI[s.aereo];
  if (!posti) return 0;
  const k = (cmd.b >> POSTO_BIT) & POSTO_MASCHERA;
  return k > 0 && k <= posti.length ? k : 0;
}

// a ogni passo di volo con `s.posto` = k (0 = al comando): aggiorna la mira con lo stick
export function miraPosto(s, cmd, k) {
  if (!k) { if (s.mitrPosto) { s.mitrPosto = 0; s.mitrBers = 0; } return; }
  const P = POSTI[s.aereo][k - 1];
  if (s.mitrPosto !== k || !s.mitrAim) { s.mitrPosto = k; s.mitrAim = [P.vista[0], P.vista[1], P.vista[2]]; s.mitrBers = 0; s.postoUsato = 1; }
  const A = s.mitrAim;
  const sx = clamp(cmd.sx, -100, 100) / 100, sy = clamp(cmd.sy, -100, 100) / 100;
  let x = A[0], y = A[1], z = A[2];
  if (sx) {   // a destra: la mira gira attorno a y (visto dall'alto, in senso orario)
    const w = sx * RATE_MIRA * PASSO, c = cos(w), n = sen(w);
    const nx = x * c - z * n, nz = x * n + z * c; x = nx; z = nz;
  }
  if (sy) {   // su: lo stesso passo d'angolo (in y il seno è il coseno dell'elevazione)
    y = clamp(y + sy * RATE_MIRA * PASSO * Math.sqrt(Math.max(0.0001, 1 - y * y)), -TETTO_Y, TETTO_Y);
    const h = Math.sqrt(x * x + z * z) || 1, k2 = Math.sqrt(1 - y * y) / h; x *= k2; z *= k2;
  }
  // dentro il settore del posto: fuori dal cono la mira si ferma sul bordo
  const a = P.asse, d = x * a[0] + y * a[1] + z * a[2];
  if (d < P.cos) {
    let px = x - a[0] * d, py = y - a[1] * d, pz = z - a[2] * d;
    const pl = Math.sqrt(px * px + py * py + pz * pz);
    const sn = Math.sqrt(1 - P.cos * P.cos);
    if (pl < 1e-6) { x = a[0]; y = a[1]; z = a[2]; }
    else { x = a[0] * P.cos + px / pl * sn; y = a[1] * P.cos + py / pl * sn; z = a[2] * P.cos + pz / pl * sn; }
  }
  A[0] = x; A[1] = y; A[2] = z;
}

// il fuoco del posto a cui si è seduti: restituisce sempre true (le armi del muso non sparano)
function fuocoAlPosto(s, posti, ctx) {
  const i = s.posto - 1, P = posti[i];
  if (!s.mitr) s.mitr = posti.map(() => ({ pronto: 0, n: 0 }));
  const st = s.mitr[i], A = s.mitrAim;
  if (!A) return true;
  ruotaQ(s.q, P.pos[0], P.pos[1], P.pos[2], _p);
  ruotaQ(s.q, A[0], A[1], A[2], _a);
  const mx = s.pos[0] + _p[0], my = s.pos[1] + _p[1], mz = s.pos[2] + _p[2];
  const z = nemicoNelSettore(s, mx, my, mz, _a, AIUTO_COS, P.portata);
  s.mitrBers = z ? Math.sqrt((z.x - mx) ** 2 + (z.y - my) ** 2 + (z.z - mz) ** 2) : 0;
  if (!(ctx.fuoco || (ctx.auto && z)) || s.cartucce === 0 || s.passo < s.fermoFino || s.passo < st.pronto) return true;
  emetti(s, ctx, i, P, st, mx, my, mz, z ? tiroSu(s, ctx, mx, my, mz, z) : _a);
  s.eventi.push('sparoMitr');
  return true;
}

// il nemico più vicino (aerei della battaglia rossi e Zero di nemici.js) dentro il settore di un posto: asse `ax` nel mondo
function nemicoNelSettore(s, mx, my, mz, ax, cosMin, portata) {
  let meglio = null, dm = portata * portata;
  const prova = z => {
    const ex = z.x - mx, ey = z.y - my, ez = z.z - mz, d2 = ex * ex + ey * ey + ez * ez;
    if (d2 >= dm || d2 < 1) return;
    if ((ex * ax[0] + ey * ax[1] + ez * ax[2]) / Math.sqrt(d2) < cosMin) return;
    dm = d2; meglio = z;
  };
  for (const z of s.zeri) if (z.vivo) prova(z);
  for (const a of s.stormo) if (a.vivo && a.squadra === GIAPPONE) prova(a);
  return meglio;
}

// ---- il COMPUTER ----
// Un bombardiere della battaglia (a: x y z, fx fy fz, m) guarda dai suoi posti: restituisce, per il posto i, il suo punto nel mondo e
// il suo asse, nello stesso `out` { x, y, z, ax, ay, az } (riusato). Il telaio ignora la bancata: per un settore va bene.
export function postoNelMondo(a, P, out) {
  const T = telaio(a, _T), [lx, ly, lz] = P.pos, [bx, by, bz] = P.asse;
  out.x = a.x + T.rx * lx + T.ux * ly - T.fx * lz;
  out.y = a.y + 0 + T.uy * ly - T.fy * lz;
  out.z = a.z + T.rz * lx + T.uz * ly - T.fz * lz;
  out.ax = T.rx * bx + T.ux * by - T.fx * bz;
  out.ay = T.uy * by - T.fy * bz;
  out.az = T.rz * bx + T.uz * by - T.fz * bz;
  return out;
}

// il nemico più vicino di una lista, della squadra `squadra`, dentro il settore del posto `P` di un aereo `a`; `lista` può essere s.stormo
// o s.zeri; `portata` (facoltativa) sostituisce quella del posto. Restituisce l'aereo o null. Usa postoNelMondo (il chiamante lo ha già calcolato in `m`).
export function bersaglioDelPosto(lista, squadra, m, P, portata) {
  const por = portata || P.portata;
  let meglio = null, dm = por * por;
  for (const z of lista) {
    if (!z.vivo || (squadra >= 0 && z.squadra !== squadra)) continue;
    const ex = z.x - m.x, ey = z.y - m.y, ez = z.z - m.z, d2 = ex * ex + ey * ey + ez * ez;
    if (d2 >= dm || d2 < 1) continue;
    if ((ex * m.ax + ey * m.ay + ez * m.az) / Math.sqrt(d2) < P.cos) continue;
    dm = d2; meglio = z;
  }
  return meglio;
}

// Il posto di `a` che copre meglio il punto (px, py, pz) entro la sua portata (o null): quello col settore più centrato sul bersaglio (da dietro
// la coda e non la torretta, che pure lo vede). Serve ai mitraglieri nemici contro il giocatore.
const _m = { x: 0, y: 0, z: 0, ax: 0, ay: 0, az: 1 };
export function postoCheCopre(a, posti, px, py, pz) {
  let meglio = null, cm = -2;
  for (const P of posti) {
    const m = postoNelMondo(a, P, _m), ex = px - m.x, ey = py - m.y, ez = pz - m.z, d2 = ex * ex + ey * ey + ez * ez;
    if (d2 > P.portata * P.portata || d2 < 1) continue;
    const c = (ex * m.ax + ey * m.ay + ez * m.az) / Math.sqrt(d2);
    if (c >= P.cos && c - P.cos > cm) { cm = c - P.cos; meglio = { P, m: { x: m.x, y: m.y, z: m.z } }; }
  }
  return meglio;
}

// per l'impronta: solo dopo il primo colpo
export function improntaMitraglieri(s, v) {
  if (s.postoUsato) { v.push(s.posto | 0); if (s.mitrAim) v.push(s.mitrAim[0], s.mitrAim[1], s.mitrAim[2]); }   // (126) dal primo posto occupato
  if (!s.mitrUso) return;
  v.push(s.mitrUso);
  for (const st of s.mitr) v.push(st.pronto, st.n);
}
