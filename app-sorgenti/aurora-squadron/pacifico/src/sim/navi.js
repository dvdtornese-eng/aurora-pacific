// Aurora Squadron: Pacific 1942 — le flottiglie: gruppi di navi in formazione che girano sul mare.
//
// Stesse regole di volo.js (niente three.js, niente Math.random né trigonometria di Math): la posizione di ogni nave
// è una funzione del passo, così non serve salvarla e il replay la ritrova uguale.
// Davide (24/11, terzo giro): «le navi devono essere in assetto da flotta reale, più distanti, più allineate». Ogni
// flottiglia è una formazione rigida come quelle vere: le portaerei al centro affiancate, gli incrociatori davanti e
// dietro, i cacciatorpediniere in un anello di scorta largo un chilometro; i trasporti in due colonne. Il centro della
// formazione gira lentamente su un cerchio largo e tutte le navi tengono il loro posto, con la prua nella rotta.
//
// [DA VERIFICARE] Composizione e rotte INVENTATE per la prova: il 4 giugno 1942 le portaerei giapponesi erano a
// nord-ovest di Midway, molto più lontano dell'area di gioco. Qui servono vicine per vederle.

import { sen, cos, clamp } from './numeri.js';
import { GIAPPONE, USA, amica } from '../squadre.js';

// tipi di nave: lunghezza (m, per la grafica e i segnalini), contraerea (solo i cacciatorpediniere)
export const NAVE = { PORTAEREI: 0, INCROCIATORE: 1, CACCIA: 2, TRASPORTO: 3 };
// salute e scudo (23/11): quanto serve per affondarla coi colpi del giocatore (un colpo toglie 10-13)
export const TIPI_NAVE = [
  // 24/11 Davide: «le navi non possono essere distrutte così facilmente, deve volerci molto tempo»: dieci volte tanto
  { nome: 'carrier', lungo: 250, salute: 14000, scudo: 5000 },
  { nome: 'cruiser', lungo: 190, salute: 9000, scudo: 3000 },
  { nome: 'destroyer', lungo: 115, contraerea: true, salute: 4500, scudo: 1500 },
  { nome: 'transport', lungo: 130, salute: 3500, scudo: 1000 },
];

// [tipo di arma (0 leggera, 1 pesante), posto lungo lo scafo (frazione della lunghezza)] per tipo di nave
const ARMI_NAVE = [
  [[0, 0.35], [0, -0.1], [0, -0.38], [1, 0.15], [1, -0.25]],   // portaerei
  [[0, 0.3], [0, -0.3], [1, 0.2], [1, -0.2]],                   // incrociatore
  [[0, 0.25], [0, -0.25]],                                       // cacciatorpediniere
  [[0, 0]],                                                      // trasporto
];

// cx, cz, r: la rotta del centro (cerchio); verso: 1 antiorario visto dall'alto, −1 orario; vel in m/s (7 m/s ≈ 14 nodi)
// navi: [tipo, avanti (m, lungo la rotta), destra (m)] nella formazione.
// (6/12, Davide: «alcune navi si muovono di lato invece che andare avanti dritte») la formazione girava come un pezzo
// unico attorno al centro della rotta, ma ogni nave teneva la prua della formazione: chi stava avanti o indietro
// scivolava di lato fino a 68° (i cacciatorpediniere della pattuglia nel dogfight di 47°), e un paio stavano fermi nel
// centro del cerchio. Ora ogni nave gira sul SUO cerchio, con la prua sulla tangente (vedi postoNave): `avanti` è il
// tratto di rotta davanti al centro della formazione, `destra` sposta la nave su un cerchio più largo o più stretto.
// Il raggio della rotta supera il lato interno della formazione di almeno 300 m (RAGGIO_MINIMO, più o meno il cerchio
// di evoluzione di un cacciatorpediniere): anche le navi dal lato interno girano su un cerchio vero e non su sé stesse.
const { PORTAEREI: P, INCROCIATORE: I, CACCIA: C, TRASPORTO: T } = NAVE;
export const FLOTTIGLIE = [
  // gruppo di portaerei giapponese: due portaerei affiancate, incrociatori in testa e in coda, otto cacciatorpediniere
  // (6/12) raggio 1000 → 1350: il cacciatorpediniere a 950 m dal lato interno gira a 400 m dal centro, non a 50
  { squadra: GIAPPONE, cx: 6750, cz: 1000, r: 1350, verso: 1, vel: 7, inizio: 0.4,
    navi: [[P, 0, -380], [P, 0, 380], [I, 700, 0], [I, -700, 0], [C, 1000, -600], [C, 1000, 600], [C, 0, -950], [C, 0, 950],
      [C, -1000, -600], [C, -1000, 600], [C, 1350, 0], [C, -1350, 0]] },
  // convoglio di trasporti giapponese: due colonne di tre, scortate ai lati, in testa e in coda
  // (6/12) raggio 800 → 1100: la scorta del lato interno stava ferma nel centro del cerchio (ora gira a 300 m); non di
  // più, se no nello scenario 4 la scorta esterna passa sulla barriera
  { squadra: GIAPPONE, cx: 6000, cz: -4000, r: 1100, verso: -1, vel: 5.5, inizio: 2.2,
    navi: [[T, 450, -260], [T, 450, 260], [T, 0, -260], [T, 0, 260], [T, -450, -260], [T, -450, 260],
      [C, 950, 0], [C, 0, -800], [C, 0, 800], [C, -950, 0]] },
  // gruppo americano a sud di Midway (amico: non si colpisce)
  // (6/12) raggio 700 → 1100, come sopra
  { squadra: USA, cx: -1500, cz: 6200, r: 1100, verso: -1, vel: 7, inizio: 4.1,
    navi: [[P, 0, 0], [I, 600, 0], [I, -600, 0], [C, 0, -700], [C, 0, 700], [C, 900, 0]] },
  // Davide (2/12): «prevedi navi amiche anche». Il gruppo qui sopra sta a 7 km dalla laguna e non lo vedeva nessuno:
  // una pattuglia americana in fila (un incrociatore tra due cacciatorpediniere) gira appena fuori dalla barriera a sud,
  // a 3-4 km dall'arena del dogfight, l'unica modalità sui telefoni. Amica come l'altra.
  // (3/12) Nel dogfight, però, a 3-4 km stava oltre il muro dell'arena e si vedeva solo dal bordo: lì la stessa
  // pattuglia gira DENTRO l'arena (`arena`), nella laguna a nord di Spit Island, tra Sand Island ed Eastern Island,
  // a meno di 1,4 km dal centro: il duello si combatte sopra le navi. La laguna è bassa (8-9 m, teste di corallo fino a
  // 2 m): niente isole né piattaforme sotto la rotta in nessuno scenario (lo controlla prova.mjs)
  { squadra: USA, cx: -1500, cz: 3300, r: 450, verso: 1, vel: 6, inizio: 1.3, arena: { cx: -2300, cz: -1300, r: 450 },
    navi: [[I, 0, 0], [C, 480, 0], [C, -480, 0]] },
  // (16/12, SURVIVAL) la squadra nemica che entra nella laguna dalle ondate alte (missioni.js, svegliaNavi): otto navi in un
  // anello nella laguna a sud (acqua bassa e libera in tutti e quattro gli scenari, a più di 300 m dalla rotta della portaerei
  // amica e lontano dalla pattuglia americana). Esistono solo nella sopravvivenza (`solo`), ferme «a dormire» (non vive, non
  // si vedono) finché l'ondata non le sveglia. Il passo lungo la rotta è 2πr/8 ≈ 390 m
  // (16/12, collaudo) anello spostato da (−2100, 600) r 500 a (−1350, −1250) r 350: nei teatri nuovi la laguna a sud ha secche da
  // −1,4 m e la rotta passava sopra (prova.mjs, dogfight); qui il fondale peggiore è −2,0 m in tutti gli scenari 1-8, a 280 m dalla
  // rotta della portaerei amica e a 950 m dal centro della pattuglia americana. Passo lungo la rotta 2π·350/8 ≈ 275 m
  { squadra: GIAPPONE, solo: 'surv', cx: -1350, cz: -1250, r: 350, verso: 1, vel: 6, inizio: 0.7, arena: { cx: -1350, cz: -1250, r: 350 },
    navi: [[C, 0, 0], [C, 275, 0], [I, 550, 0], [C, 825, 0], [C, 1100, 0], [I, 1375, 0], [C, 1650, 0], [C, 1925, 0]] },
];
// le rotte del dogfight: la flottiglia con le sue misure `arena` al posto di quelle del volo libero
const IN_ARENA = FLOTTIGLIE.map(f => (f.arena ? { ...f, ...f.arena } : null));

// la flottiglia i nel mondo m: le giapponesi girano dove dice lo scenario (m.flotte), le altre restano dove sono;
// nel dogfight (arena vero) chi ha una rotta `arena` gira lì
const spostate = new WeakMap();
export function flottiglia(m, i, arena = false) {
  if (arena && IN_ARENA[i]) return IN_ARENA[i];
  const f = FLOTTIGLIE[i], c = m && m.flotte && f.squadra === GIAPPONE ? m.flotte[i] : null;
  if (!c) return f;
  let l = spostate.get(m);
  if (!l) { l = []; spostate.set(m, l); }
  return l[i] || (l[i] = { ...f, cx: c[0], cz: c[1] });
}

export function creaNavi(s) {
  s.navi = [];
  FLOTTIGLIE.forEach((f, i) => {
    if (f.solo && !(s.mis && s.mis.def.sopravvivenza)) return;   // la squadra della sopravvivenza esiste solo lì
    for (const [tipo, avanti, destra] of f.navi) {
      s.navi.push({ dorm: f.solo ? 1 : 0, flottiglia: i, tipo, avanti, destra, squadra: f.squadra, x: 0, z: 0, ox: 0, oz: 0, fx: 0, fz: -1,
        prossimo: 0, raffica: 0, mx: 0, my: 1, mz: 0, sx: 0, sy: 0, sz: 0, danni: 0,
        ritardo: 0, dev: 0, rot: 0, zigFino: -1, zigVerso: 1, zigProssimo: 0, stretta: 0, fumo: 0, pettina: 0,
        vivo: f.solo ? 0 : 1, affondataAl: f.solo ? -1e9 : -1, salute: TIPI_NAVE[tipo].salute, saluteMax: TIPI_NAVE[tipo].salute, scudo: TIPI_NAVE[tipo].scudo, scudoMax: TIPI_NAVE[tipo].scudo });
    }
  });
  // le armi di ogni nave (24/11, «se ti avvicini si scatena un inferno di fuoco»): mitragliere leggere a traccianti e,
  // su portaerei e incrociatori, cannoni a scoppio; lungo: dove stanno sullo scafo (m dalla metà verso la prua)
  for (const n of s.navi) {
    const L = TIPI_NAVE[n.tipo].lungo, armi = ARMI_NAVE[n.tipo];
    n.armi = armi.map(([tipo, k]) => ({ tipo, lungo: k * L, x: n.x, y: tipo ? 12 : 8, z: n.z, prossimo: 0, raffica: 0, mx: 0, my: 1, mz: 0, sx: 0, sy: 0, sz: 0 }));
  }
  s.naviAffondate = 0;
  muoviNavi(s);
  for (const n of s.navi) { n.ox = n.x; n.oz = n.z; }
}

// (16/12, sbarco) una nave americana che non sta in nessuna flottiglia: la posizione la decide chi la crea (sim/sbarco.js)
export function aggiungiNaveFissa(s, tipo) {
  const n = { dorm: 0, fisso: 1, flottiglia: -1, tipo, avanti: 0, destra: 0, squadra: USA, x: 0, z: 0, ox: 0, oz: 0, fx: 0, fz: -1,
    prossimo: 0, raffica: 0, mx: 0, my: 1, mz: 0, sx: 0, sy: 0, sz: 0, danni: 0,
    ritardo: 0, dev: 0, rot: 0, zigFino: -1, zigVerso: 1, zigProssimo: 0, stretta: 0, fumo: 0, pettina: 0,
    vivo: 1, affondataAl: -1, salute: TIPI_NAVE[tipo].salute, saluteMax: TIPI_NAVE[tipo].salute, scudo: TIPI_NAVE[tipo].scudo, scudoMax: TIPI_NAVE[tipo].scudo };
  const L = TIPI_NAVE[tipo].lungo;
  n.armi = ARMI_NAVE[tipo].map(([a, k]) => ({ tipo: a, lungo: k * L, x: 0, y: a ? 12 : 8, z: 0, prossimo: 0, raffica: 0, mx: 0, my: 1, mz: 0, sx: 0, sy: 0, sz: 0 }));
  s.navi.push(n);
  return n;
}

// (16/12, SURVIVAL) sveglia fino a k navi nemiche addormentate: entrano nella laguna al loro posto sulla rotta, a scafo pieno.
// Ritorna quante ne ha svegliate
export function svegliaNavi(s, k, tipo = -1) {
  let fatte = 0;
  for (const n of s.navi) {
    if (fatte >= k) break;
    if (!n.dorm || (tipo >= 0 && n.tipo !== tipo)) continue;
    const f = flottiglia(s.terreno, n.flottiglia, !!s.arena);
    n.ritardo = 0; n.dorm = 0; n.vivo = 1; n.affondataAl = -1; n.salute = n.saluteMax; n.scudo = n.scudoMax;
    postoNave(f, n.avanti, n.destra, angoloRotta(f, s.passo / 60), n);
    n.ox = n.x; n.oz = n.z;
    for (const a of n.armi) { a.x = n.x; a.z = n.z; }
    fatte++;
  }
  return fatte;
}

// il lato interno della formazione resta almeno a tanto dal centro della rotta (lo controlla prova.mjs)
export const RAGGIO_MINIMO = 300;

// angolo del centro della formazione sulla rotta dopo t secondi
export const angoloRotta = (f, t) => f.inizio + f.verso * f.vel * t / f.r;

// dove sta e dove guarda la nave (avanti, destra) della flottiglia f quando il centro della formazione è all'angolo a.
// La nave gira sul suo cerchio, attorno allo stesso centro: raggio r − verso·destra (destra = la rotta girata di 90°,
// verso l'interno nei giri antiorari, verso l'esterno negli orari), `avanti` metri di rotta davanti al centro della
// formazione. La prua sta sulla tangente del suo cerchio: va sempre avanti dritta, mai di lato.
export function postoNave(f, avanti, destra, a, out = {}) {
  const R = f.r - f.verso * destra, b = a + f.verso * avanti / f.r;
  const cb = cos(b), sb = sen(b);
  out.x = f.cx + cb * R; out.z = f.cz + sb * R;
  out.fx = -sb * f.verso; out.fz = cb * f.verso;
  return out;
}

// ---- (regole 43, 16/12) le manovre evasive: ogni nave tiene la sua posto nella formazione, ma se una bomba o un razzo
// sta per cadere vicino si mette a zig-zag (la prua gira a destra e a sinistra, con la rotazione che ha una nave vera),
// poi torna al suo posto. `dev` = quanto si è spostata di lato rispetto al posto in formazione (m), `rot` = quanto la prua
// è girata rispetto alla rotta (rad). Lo spostamento di lato è velocità × sen(rot): la nave va davvero dove guarda.
// Solo ordigni del giocatore e bombe dei B-17 (s.cadute): le navi della scuola di volo non manovrano (bersagli docili).
const EVASIVA = [
  // portaerei, incrociatore, cacciatorpediniere, trasporto: angolo massimo (rad), rotazione (rad/s), mezzo periodo (s)
  { amp: 0.2, vira: 0.03, semi: 12 }, { amp: 0.3, vira: 0.05, semi: 9 }, { amp: 0.42, vira: 0.1, semi: 6 }, { amp: 0.26, vira: 0.04, semi: 10 },
];
// (regole 92) virata stretta: se l'impatto previsto è entro `stretta` secondi la nave gira più larga e più in fretta, e
// scarta dal lato opposto a dove cadrà l'ordigno; i cacciatorpediniere stendono la cortina di fumo finché dura l'allarme
const STRETTA = { secondi: 6, amp: 1.5, vira: 1.7 };
const RAGGIO_ALLARME = 1100, QUOTA_ALLARME = 1600, DURATA_ALLARME = 360, DEV_MAX = 70;
const DT_N = 1 / 60;

// c'è qualcosa che sta per cadere entro RAGGIO_ALLARME da (x, z)? (ordigni del giocatore in discesa, bombe dei B-17)
// Ritorna null, oppure { t, ix, iz }: tra quanti secondi (t) e dove (ix, iz) cade la minaccia più vicina nel tempo
function minaccia(s, x, z, giapponese) {
  const R2 = RAGGIO_ALLARME * RAGGIO_ALLARME;
  let m = null;
  if (s.ordigni) for (const o of s.ordigni) {
    if (o.vy >= 0 || o.y > QUOTA_ALLARME) continue;
    const dx = o.x - x, dz = o.z - z;
    if (dx * dx + dz * dz < R2) {
      // caduta libera: y + vy·t − 4,9·t² = 0
      const t = (o.vy + Math.sqrt(o.vy * o.vy + 19.6 * Math.max(0, o.y))) / 9.8;
      if (!m || t < m.t) m = { t, ix: o.x + (o.vx || 0) * t, iz: o.z + (o.vz || 0) * t };
    }
  }
  if (giapponese && s.cadute) for (const c of s.cadute) {
    const dx = c.x - x, dz = c.z - z;
    if (dx * dx + dz * dz < R2 && c.quando - s.passo < 360) {
      const t = Math.max(0, (c.quando - s.passo) / 60);
      if (!m || t < m.t) m = { t, ix: c.x, iz: c.z };
    }
  }
  // (regole 100) i siluri del giocatore in acqua: se passano a meno di 260 m dalla nave (o la prendono) entro 45 s è una minaccia
  // che ha la precedenza, e la nave «pettina» la scia (si mette parallela alla sua rotta) invece di scartare
  if (s.mk13 && s.mk13.length) for (const q of s.mk13) {
    const rx = x - q.x, rz = z - q.z, v2 = q.vx * q.vx + q.vz * q.vz;
    if (rx * rx + rz * rz > 1500 * 1500 || v2 < 1) continue;
    const pr = rx * q.vx + rz * q.vz, tc = pr / v2;
    if (tc < 0 || tc > 45 || rx * rx + rz * rz - pr * pr / v2 > 260 * 260) continue;
    if (!m || !m.siluro || tc < m.t) { const l = Math.sqrt(v2); m = { t: tc, ix: q.x + q.vx * tc, iz: q.z + q.vz * tc, siluro: 1, tx: q.vx / l, tz: q.vz / l }; }
  }
  return m;
}

// posizione di ogni nave al passo attuale: il centro della formazione sulla sua rotta, la nave al suo posto
// (regole 98) il comandante di flotta: quando il giocatore attacca (è entro RAGGIO_COMANDO dal gruppo, o una nave del gruppo è già
// in allarme) i cacciatorpediniere e gli incrociatori si stringono attorno alla portaerei fino al 60% della distanza di formazione
// (in circa 30 s); finito il pericolo (e dopo 20 s di calma) tornano al posto. Le portaerei non si muovono dal loro posto.
const COMANDO = { raggio: 3200, min: 0.6, passo: 0.0002 };
function comandante(s) {
  const att = {};
  const R2 = COMANDO.raggio * COMANDO.raggio;
  for (const n of s.navi) {
    if (!n.vivo || n.fisso || n.dorm || amica(n.squadra)) continue;
    const dx = n.x - s.pos[0], dz = n.z - s.pos[2];
    if (s.passo >= s.fermoFino && dx * dx + dz * dz < R2 || s.passo < n.zigFino) att[n.flottiglia] = s.passo;
  }
  for (const n of s.navi) {
    if (n.fisso || n.tipo === 0 || amica(n.squadra) || s.scuola) continue;
    if (att[n.flottiglia] !== undefined) n.allarmeCmd = s.passo;
    const stringi = s.passo - (n.allarmeCmd === undefined ? -1e9 : n.allarmeCmd) < 1200;
    const meta = stringi ? COMANDO.min : 1;
    const k0 = n.k === undefined ? 1 : n.k;
    n.k = k0 + Math.max(-COMANDO.passo, Math.min(COMANDO.passo, meta - k0));
    n.kMuove = n.k !== k0 ? 1 : 0;
  }
}

export function muoviNavi(s) {
  muoviNaviRotta(s);
  separaNavi(s);
}
function muoviNaviRotta(s) {
  const t = s.passo / 60;
  comandante(s);
  for (const n of s.navi) {
    if (n.fisso) continue;   // (regole 72) le navi dello sbarco le muove sim/sbarco.js
    const f = flottiglia(s.terreno, n.flottiglia, !!s.arena);
    n.ox = n.x; n.oz = n.z;
    if (!n.vivo) continue;   // affondata: resta dove è andata giù
    const pfx = n.fx, pfz = n.fz;
    postoNave(f, n.avanti * (n.k === undefined ? 1 : n.k), n.destra * (n.k === undefined ? 1 : n.k), angoloRotta(f, t), n);
    if (n.kMuove) {
      // (98) mentre si stringe o si allarga la nave va davvero dove guarda: la prua segue il moto (virando piano, 10% a passo)
      const vx = n.x - n.ox, vz = n.z - n.oz, lv = Math.sqrt(vx * vx + vz * vz) || 1;
      const ax = n.kPrima ? pfx : n.fx, az = n.kPrima ? pfz : n.fz;   // dalla tangente al primo passo
      const bx = ax * 0.9 + vx / lv * 0.1, bz = az * 0.9 + vz / lv * 0.1, lb = Math.sqrt(bx * bx + bz * bz) || 1;
      n.fx = bx / lb; n.fz = bz / lb;
    }
    n.kPrima = n.kMuove;
    // (regole 72) una nave danneggiata rallenta: perde fino al 70% della velocità man mano che salute e scudo calano e resta
    // indietro rispetto alla formazione (al massimo 900 m). Integra a ogni passo; senza danni non cambia nulla
    const dm = 1 - Math.max(0, (n.salute + n.scudo) / ((n.saluteMax + n.scudoMax) || 1));
    if (dm > 0.15) n.ritardo = Math.min(900, (n.ritardo || 0) + f.vel * 0.7 * Math.min(1, (dm - 0.15) / 0.6) * DT_N);
    if (n.ritardo) { n.x -= n.fx * n.ritardo; n.z -= n.fz * n.ritardo; }
    // manovra evasiva: allarme se qualcosa sta per cadere vicino (e la nave è dell'altra parte rispetto a chi lo sgancia)
    const E = EVASIVA[n.tipo];
    const mn = !s.scuola && !amica(n.squadra) ? minaccia(s, n.x, n.z, n.squadra === GIAPPONE) : null;
    if (mn) {
      if (s.passo >= n.zigFino) { n.zigVerso = (n.avanti + n.destra) < 0 ? -1 : 1; n.zigProssimo = s.passo + Math.floor(E.semi * 30); }
      n.zigFino = s.passo + DURATA_ALLARME;
      if (mn.t < STRETTA.secondi) {
        // l'impatto è a destra (lato positivo = (fz, −fx)) o a sinistra: la nave scarta dall'altra parte, e subito
        const lato = (mn.ix - n.x) * n.fz - (mn.iz - n.z) * n.fx;
        if (!n.stretta) { n.zigVerso = lato > 0 ? -1 : 1; n.zigProssimo = s.passo + Math.floor(E.semi * 60); }
        n.stretta = 1;
      }
      if (n.tipo === 2) n.fumo = 1;   // il cacciatorpediniere stende la cortina
      if (mn.siluro) { n.pettina = 1; n.tdx = mn.tx; n.tdz = mn.tz; } else n.pettina = 0;
    } else { n.pettina = 0; if (s.passo >= n.zigFino) { n.stretta = 0; n.fumo = 0; } }
    let bersaglio;
    if (s.passo < n.zigFino) {
      if (s.passo >= n.zigProssimo) { n.zigVerso = -n.zigVerso; n.zigProssimo = s.passo + Math.floor(E.semi * 60); }
      bersaglio = n.zigVerso * E.amp * (n.stretta ? STRETTA.amp : 1);
      // (99) pettina la scia: la prua va parallela al siluro (seno dell'angolo, fino a ~70°); se il siluro viene dritto contro la prua sceglie un lato
      if (n.pettina) { const sn = n.tdx * n.fz - n.tdz * n.fx; bersaglio = clamp(sn * 1.4, -1.2, 1.2); if (Math.abs(bersaglio) < 0.05) bersaglio = n.zigVerso * 0.3; }
    } else if (n.dev !== 0 || n.rot !== 0) {
      // fine dell'allarme: torna al posto (regolatore con un po' di smorzamento: non oscilla)
      const vDev = f.vel * sen(n.rot);
      bersaglio = -clamp(0.05 * n.dev + 0.35 * vDev, -E.amp, E.amp);
      if (Math.abs(n.dev) < 0.3 && Math.abs(n.rot) < 0.01) { n.dev = 0; n.rot = 0; bersaglio = 0; }
    } else continue;
    const passo = E.vira * (n.stretta || n.pettina ? STRETTA.vira : 1) * DT_N;
    n.rot += clamp(bersaglio - n.rot, -passo, passo);
    n.dev = clamp(n.dev + f.vel * sen(n.rot) * DT_N, -DEV_MAX * (n.pettina ? 2.5 : 1), DEV_MAX * (n.pettina ? 2.5 : 1));
    // di lato rispetto alla rotta (n.fz, −n.fx) e la prua girata di `rot`
    const bx = n.fx, bz = n.fz, c = cos(n.rot), q = sen(n.rot);
    n.x += bz * n.dev; n.z -= bx * n.dev;
    n.fx = bx * c + bz * q; n.fz = bz * c - bx * q;
  }
}

// ---- (regole 109, 17/12, Davide: «alcune navi si intersecavano e andavano insieme, una incrociata all'altra») ----
// La rotta e la formazione bastano a tenere le navi separate, ma una nave ferita rimane indietro fino a 900 m e attraversava
// quelle dietro di lei, e lo zig-zag o la formazione stretta del comandante possono avvicinare gli scafi. Dopo il movimento di
// ogni passo gli scafi (capsule: la linea di prua con la mezza larghezza) che si avvicinano a meno di SEPARA m vengono spinti
// in direzioni opposte, ognuno per metà del difetto (una nave ferma dello sbarco non si sposta: si sposta l'altra). Lo
// spostamento non si accumula (le posizioni si ricalcolano dalla rotta a ogni passo), quindi chi sorpassa scarta di lato e
// poi torna. La prua resta quella della rotta.
export const SEPARA = 34, LARGHEZZA_NAVE = [16, 12, 7, 9];
const _P = [0, 0];
function puntoVicino(ax, az, bx, bz, cx, cz, dx, dz, out) {   // punti più vicini dei segmenti AB e CD → out = [px, pz, qx, qz]
  const ux = bx - ax, uz = bz - az, vx = dx - cx, vz = dz - cz, wx = ax - cx, wz = az - cz;
  const a = ux * ux + uz * uz, b = ux * vx + uz * vz, c = vx * vx + vz * vz, d = ux * wx + uz * wz, e = vx * wx + vz * wz;
  const D = a * c - b * b;
  let sN, sD = D, tN, tD = c;
  if (D < 1e-9) { sN = 0; sD = 1; tN = e; tD = c; }
  else { sN = b * e - c * d; tN = a * e - b * d; if (sN < 0) { sN = 0; tN = e; tD = c; } else if (sN > sD) { sN = sD; tN = e + b; tD = c; } }
  if (tN < 0) { tN = 0; if (-d < 0) sN = 0; else if (-d > a) sN = sD; else { sN = -d; sD = a; } }
  else if (tN > tD) { tN = tD; if (-d + b < 0) sN = 0; else if (-d + b > a) sN = sD; else { sN = -d + b; sD = a; } }
  const sc = Math.abs(sN) < 1e-9 ? 0 : sN / sD, tc = Math.abs(tN) < 1e-9 ? 0 : tN / tD;
  out[0] = ax + ux * sc; out[1] = az + uz * sc; out[2] = cx + vx * tc; out[3] = cz + vz * tc;
  return out;
}
const _Q = [0, 0, 0, 0];
export function separaNavi(s) {
  const v = s.navi;
  for (let giro = 0; giro < 3; giro++) {
    let mosso = false;
    for (let i = 0; i < v.length; i++) {
      const A = v[i]; if (!A.vivo || A.dorm) continue;
      const hA = TIPI_NAVE[A.tipo].lungo / 2;
      for (let j = i + 1; j < v.length; j++) {
        const B = v[j]; if (!B.vivo || B.dorm) continue;
        const hB = TIPI_NAVE[B.tipo].lungo / 2, lim = hA + hB + SEPARA + 40;
        if (Math.abs(A.x - B.x) > lim || Math.abs(A.z - B.z) > lim) continue;
        puntoVicino(A.x - A.fx * hA, A.z - A.fz * hA, A.x + A.fx * hA, A.z + A.fz * hA, B.x - B.fx * hB, B.z - B.fz * hB, B.x + B.fx * hB, B.z + B.fz * hB, _Q);
        let dx = _Q[0] - _Q[2], dz = _Q[1] - _Q[3];
        const d = Math.sqrt(dx * dx + dz * dz), voluta = LARGHEZZA_NAVE[A.tipo] + LARGHEZZA_NAVE[B.tipo] + SEPARA;
        if (d >= voluta) continue;
        if (d < 1e-3) { dx = -A.fz; dz = A.fx; } else { dx /= d; dz /= d; }   // da B verso A (se coincidono: di lato rispetto alla prua di A)
        const manca = voluta - d, kA = B.fisso ? 1 : A.fisso ? 0 : 0.5;
        if (!A.fisso) { A.x += dx * manca * kA; A.z += dz * manca * kA; }
        if (!B.fisso) { B.x -= dx * manca * (1 - kA); B.z -= dz * manca * (1 - kA); }
        mosso = true;
      }
    }
    if (!mosso) break;
  }
}

export const quotaNave = 0;
export { USA };

// (SURVIVAL, regole 90) la «corazzata» del boss: un incrociatore nemico della squadra della laguna (dormiente, se no uno già in acqua) con salute e scudo
// moltiplicati; ha le sue armi pesanti e conta come boss (musica, punti). Ritorna l'indice in s.navi, o -1
export function nominaCorazzata(s, mult) {
  svegliaNavi(s, 1, NAVE.INCROCIATORE);
  let i = s.navi.findIndex(n => n.boss && n.vivo);
  if (i < 0) i = s.navi.findIndex(n => n.tipo === NAVE.INCROCIATORE && n.vivo && !n.dorm && !n.boss && FLOTTIGLIE[n.flottiglia] && FLOTTIGLIE[n.flottiglia].solo === 'surv');
  if (i < 0) return -1;
  const n = s.navi[i];
  n.boss = 1; n.salute *= mult; n.saluteMax *= mult; n.scudo *= mult; n.scudoMax *= mult;
  return i;
}
