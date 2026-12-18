// Aurora Squadron: Pacific 1942 — la regia delle riprese (9/12): il trailer d'apertura e il menu dal vivo.
//
// Davide (9/12): trailer «realizzato utilizzando esclusivamente il motore grafico reale del gioco», «sistema riutilizzabile
// e configurabile». Qui niente video e niente immagini: si muovono i modelli veri del gioco (il proprio aereo, gli aerei
// della battaglia, gli Zero, le navi vere) dentro una copia della partita del menu, e la camera la tiene la cinepresa di
// scena.js. La simulazione non si tocca: la copia (Object.create) ha i suoi elenchi di aerei, colpi e navi, il resto
// (terreno, isole, basi) lo legge dalla partita vera senza cambiarlo.
//
// Un copione (vedi copione.js) è una lista di inquadrature. Ogni inquadratura ha:
//   da, a        quando comincia e finisce (secondi del copione)
//   luogo        il suo riferimento: { x, z, y, rotta, vel } (una retta: l'origine avanza di vel m/s lungo la rotta, in
//                radianti, 0 = verso est) o { tipo: 'cerchio', cx, cz, raggio, y, vel, verso, angolo }; può essere anche
//                una funzione (set) => luogo, calcolata all'inizio dell'inquadratura (per esempio dove sta la portaerei)
//   attori       { nome: { ruolo: 'eroe' | 'gregario' | 'zero', modello, chiavi: [[τ, avanti, destra, su], …],
//                rollio: [[τ, gradi], …], via: τ (da lì non si vede più), id } }. Le chiavi sono nel riferimento
//                del luogo (che si muove): un attore fermo a [0, 0, 0] vola col luogo. Al posto delle chiavi può
//                esserci percorso: (τ, out) => out [avanti, destra, su], per i moti che non finiscono (il menu)
//                (13/12) pilota: (τ, A) => cosa fa il pilota: { guarda: 'nome di un attore' | [x, y, z] (verso dal suo
//                sedile: destra, su, −avanti), gesto: ['saluto' | 'segnale' | 'indica' | 'forza', secondi dall'inizio] };
//                senza, guarda il nemico vicino o si guarda intorno (grafica/pilota-vivo.js)
//   camera       (τ, A, out) => out: { pos, mira, su, fov, vento, mano } (A: vedi aiuti qui sotto); null = la camera la
//                tiene la vetrina del menu. (10/12, giro 3) Due camere attaccate al proprio aereo, disegnate da scena.js
//                con la posa esatta del fotogramma (niente tremolio fra aereo e camera): cabina: true = dagli occhi del
//                pilota (il proprio aereo non si disegna, apertura.js mette sopra l'immagine della cabina) e locale:
//                { da, a } = due punti nel riferimento dell'aereo (metri, x destra, y su, −z il muso), dove sta la
//                camera e dove guarda (il primo piano dell'elica, del pilota). pos resta dove la camera sta davvero
//                (A.punto): serve all'audio. fuoco: 0..1, quanto si sfuoca la periferia del quadro (profondità di campo finta, apertura.js .ap-fuoco). vicino: il piano vicino della camera (m), per le camere a un metro dal vetro
//   eventi       [{ t: τ, fai: 'spara' | 'raffica' | 'colpito' | 'abbatti' | 'esplodi' | 'flak' | 'contraerea' |
//                'bombaNave' | 'acqua' | 'danni' | 'boato' | 'sub' | 'suono' | 'scossa' | 'segnale', … }]
//                'suono' { nome, forza, su | punto, prima, durata, rate, fine }: un suono registrato (apertura/suoni) all'istante
//   ogni         (τ, dt, set, inq, api) facoltativo: chiamata a ogni fotogramma (il menu ci mette i rumori lontani)
//   vita         facoltativo, 1 di solito: quanto gli aerei «vivono» in volo (vedi VITA); 0 = fermi sulle chiavi
//
// (9/12 sera, giro 2) Davide: «gli aerei sembrano tutti fermi nell'aria con la telecamera che gli gira intorno … brevi
// correzioni dell'assetto di volo». Ogni attore ha la sua VITA: piccole correzioni continue di rollio, beccheggio e
// imbardata (1-3°), la turbolenza (scossette rapide più piccole) e un poco di su e giù e di lato, tutte da onde
// sovrapposte con fasi sue (niente caso: due fotogrammi allo stesso istante restano uguali). Il disegno usa la posa
// viva (pr, Fr, bancoR), le camere quella liscia (p, F, banco): così l'aereo si muove DENTRO l'inquadratura invece di
// stare inchiodato al centro mentre la camera lo segue.
// (10/12, giro 3) Il suono non lo fa più il sintetizzatore: tutto passa da apertura/fonica.js (campioni registrati, a
// tempo sull'orologio dell'audio). Ogni evento suona all'istante esatto del copione (anche un attimo prima di quando la
// regia lo disegna: ANTICIPO), i motori seguono gli attori a ogni fotogramma, e i passaggi vicini alla camera la regia
// li trova provando l'inquadratura a vuoto quando comincia (provaPassaggi): la fonica sa in anticipo quando un aereo
// sfiora la camera e ci mette il passaggio registrato col suo massimo in quell'istante.
// τ è il tempo dentro l'inquadratura (0 all'inizio). Tutto si ricalcola dal tempo: due fotogrammi allo stesso istante
// danno la stessa immagine (tranne gli scoppi, che hanno un po' di caso come nel gioco).

import * as THREE from 'three';
import { muoviNavi } from '../sim/navi.js';
import { REGOLE } from '../sim/volo.js';
import { USA, GIAPPONE } from '../squadre.js';
import { quotaSolida } from '../sim/mondo.js';
import { vitaPosa } from './vita.js';
import { modelloAttore } from './modello-attore.js';

const G = 9.81, H_DERIVATA = 1 / 120, H_VIRATA = 0.18;
const VEL_COLPO = 870;
const FERMO = (t, o) => { o[0] = 0; o[1] = 0; o[2] = 0; return o; };
// l'audio degli eventi parte un attimo prima del disegno (s): la fonica lo mette all'istante giusto dell'orologio
// dell'audio invece che col ritardo di un fotogramma
const ANTICIPO = 0.12;
// i passaggi vicini (provaPassaggi): il passo della prova (s), la distanza massima (m), la velocità minima rispetto alla
// camera (m/s; un aereo che la camera segue non «passa»), quanti per inquadratura
const PROVA = 1 / 30, VICINO = 110, VEL_PASSA = 25, PASSAGGI_MAX = 2;
const NESSUNO = [];
// la vita in volo (gradi e metri a vita 1): correzioni del pilota, un poco d'aria mossa, su e giù, di lato: vita.js (pura, la
// misura anche la prova-regressioni). (10/12) niente scossette; (17/12) onde medie sopra le lente, perché in 2-3 s gli aerei si muovano
const GRADI = Math.PI / 180, VP = {};
// (10/12, giro 4) La virata come un aereo vero: prima ci si inclina, poi si gira. Il rollio va verso l'inclinazione della
// virata che sta per venire (ANTICIPO_BANCO s più avanti), come una molla smorzata al punto giusto (BANCO_W rad/s: niente
// rimbalzi, la molla ritarda di 2 / BANCO_W, quanto l'anticipo) e mai più svelto di ROLLIO_MAX (90°/s, un P-51D vero;
// prima si arrivava a 146°/s nella rottura e a 594°/s nell'impatto, dove la curva di una chiave finiva di colpo).
// Le traiettorie: ogni punto del percorso è la media pesata di cinque istanti vicini (LISCIA s l'uno dall'altro, pesi
// 1-4-6-4-1): le chiavi restano dove sono (lo scarto è di pochi centimetri), ma dove la curva cambia di colpo
// (una chiave, la fine delle chiavi) la virata e la cabrata si spalmano su un quarto di secondo invece che in un istante
const BANCO_W = 6, ANTICIPO_BANCO = 2 / BANCO_W, ROLLIO_MAX = 90 * GRADI, LISCIA = 0.06;
const PESI_LISCIA = [1 / 16, 4 / 16, 6 / 16, 4 / 16, 1 / 16];
const PASSO_MOLLA = 1 / 120;
// (10/12, giro 4) le camere del copione come un operatore vero: una molla smorzata (rad/s) sulla posizione e sul punto
// guardato, che conosce la velocità del punto voluto. A velocità costante la camera sta dove dice il copione (nessun
// ritardo: le inquadrature restano quelle), ai cambi (una curva, uno scatto del punto guardato, la fine di una chiave)
// arriva con un attimo di inerzia invece che di colpo. Le camere attaccate al proprio aereo (cabina, locale) no
const CAMERA_W = { pos: 7, mira: 7 };
// un numero fisso per nome (le fasi della vita di ogni attore)
const seme = nome => { let h = 7; for (let i = 0; i < nome.length; i++) h = (h * 31 + nome.charCodeAt(i)) % 9973; return h * 0.6180339; };

// ---------------------------------------------------------------- curve nel tempo

// Una traccia: chiavi [[t, v0, v1, …], …] → valori interpolati (Hermite con tangenti di Catmull-Rom calcolate sul tempo
// vero, così le chiavi non devono essere equidistanti). Prima della prima chiave e dopo l'ultima si prosegue dritti con
// la velocità del bordo (un aereo non si ferma di colpo).
export function traccia(chiavi) {
  const n = chiavi.length, dim = chiavi[0].length - 1;
  const tang = chiavi.map((k, i) => {
    const p = chiavi[Math.max(0, i - 1)], q = chiavi[Math.min(n - 1, i + 1)];
    const dt = q[0] - p[0] || 1;
    return k.slice(1).map((_, j) => (q[j + 1] - p[j + 1]) / dt);
  });
  return function (t, out = new Array(dim)) {
    if (n === 1) { for (let j = 0; j < dim; j++) out[j] = chiavi[0][j + 1]; return out; }
    if (t <= chiavi[0][0]) { const d = t - chiavi[0][0]; for (let j = 0; j < dim; j++) out[j] = chiavi[0][j + 1] + tang[0][j] * d; return out; }
    if (t >= chiavi[n - 1][0]) { const d = t - chiavi[n - 1][0]; for (let j = 0; j < dim; j++) out[j] = chiavi[n - 1][j + 1] + tang[n - 1][j] * d; return out; }
    let i = 0;
    while (t > chiavi[i + 1][0]) i++;
    const a = chiavi[i], b = chiavi[i + 1], h = b[0] - a[0], u = (t - a[0]) / h;
    const u2 = u * u, u3 = u2 * u;
    const h00 = 2 * u3 - 3 * u2 + 1, h10 = u3 - 2 * u2 + u, h01 = -2 * u3 + 3 * u2, h11 = u3 - u2;
    for (let j = 0; j < dim; j++) out[j] = h00 * a[j + 1] + h10 * h * tang[i][j] + h01 * b[j + 1] + h11 * h * tang[i + 1][j];
    return out;
  };
}
export const liscio = (a, b, t) => { const x = Math.max(0, Math.min(1, (t - a) / (b - a))); return x * x * (3 - 2 * x); };
export const mix = (a, b, f) => a + (b - a) * f;
export const mix3 = (p, q, f) => [mix(p[0], q[0], f), mix(p[1], q[1], f), mix(p[2], q[2], f)];

// ---------------------------------------------------------------- il riferimento di un'inquadratura

function riferimento(l) {
  if (l.tipo === 'cerchio') {
    const verso = l.verso || 1;
    return (t, o) => {
      const th = (l.angolo || 0) + verso * l.vel * t / l.raggio;
      o.x = l.cx + Math.cos(th) * l.raggio; o.z = l.cz + Math.sin(th) * l.raggio; o.y = l.y || 0;
      o.dx = -Math.sin(th) * verso; o.dz = Math.cos(th) * verso; o.sx = -o.dz; o.sz = o.dx;
      return o;
    };
  }
  // specchio: destra e sinistra scambiate (il copione sceglie il lato libero dalle navi, vedi copione.js)
  const dx = Math.cos(l.rotta || 0), dz = Math.sin(l.rotta || 0), v = l.vel || 0, k = l.specchio ? -1 : 1;
  return (t, o) => { o.x = l.x + dx * v * t; o.z = l.z + dz * v * t; o.y = l.y || 0; o.dx = dx; o.dz = dz; o.sx = -dz * k; o.sz = dx * k; return o; };
}
// locale (avanti, destra, su) → mondo, col riferimento o ({ x, y, z, dx, dz, sx, sz }): destra (sx, sz) è la rotta
// girata a destra (a sinistra se il luogo è allo specchio)
function aMondo(o, a, s, h, out) {
  out[0] = o.x + o.dx * a + o.sx * s; out[1] = o.y + h; out[2] = o.z + o.dz * a + o.sz * s;
  return out;
}

// ---------------------------------------------------------------- la regia

// scena, suoni: quelli del gioco · fonica: il suono del trailer (apertura/fonica.js; senza, le riprese sono mute tranne i
// rumori lontani del menu) · copione: vedi copione.js · segnale(nome, dati): per l'interfaccia (didascalie, logo)
export function creaRegia({ scena, suoni, fonica = null, copione, segnale = () => {} }) {
  const tmpM = new THREE.Matrix4(), tmpQ = new THREE.Quaternion(), qVolo = new THREE.Quaternion(), qRoll = new THREE.Quaternion(), asseZ = new THREE.Vector3(0, 0, 1);
  const vF = new THREE.Vector3(), vR = new THREE.Vector3(), vU = new THREE.Vector3(), vNeg = new THREE.Vector3(), SU = new THREE.Vector3(0, 1, 0);
  const qPunto = new THREE.Quaternion(), qGiro = new THREE.Quaternion(), vP = new THREE.Vector3();
  let set = null, base = null, passo0 = 0, t = 0, scossa = 0;
  let iInq = -1, inq = null;
  const vista = { pos: [0, 0, 0], mira: [0, 0, 0], su: [0, 1, 0], fov: 40, scossa: 0, vento: 0, mano: 0, cabina: false, locale: null, vicino: 0, fuoco: 0 };
  // le voci che una camera dice solo quando le servono: a ogni fotogramma si rimettono a zero (se no restano accese
  // dall'inquadratura di prima)
  const azzera = o => { o.mano = 0; o.cabina = false; o.locale = null; o.vicino = 0; o.vento = 0; o.fuoco = 0; return o; };
  let stacco = true;
  // la traccia dei suoni del copione (copione.suoni): fuori dalle inquadrature, così un suono che deve partire prima
  // dello stacco (il «prima» di un file) parte in tempo. Ognuno si ordina `anticipo` secondi prima del suo T (1 s se
  // non lo dice): la fonica lo mette all'istante giusto sull'orologio dell'audio
  let cue = [], prossimoCue = 0;
  let processi = [], colpiVivi = [];

  // un attore in volo: lo stato di chi lo disegna (nemici3d.js legge x, y, z, f*, bancata, vivo, salute, squadra, id, m)
  function creaAttore(nome, d) {
    const a = {
      nome, d, pos: d.chiavi ? traccia(d.chiavi) : d.percorso || FERMO, rollio: d.rollio ? traccia(d.rollio) : null,
      p: [0, 0, 0], F: [0, 0, -1], V: 0, banco: 0, presente: true,
      // la posa disegnata, con la vita (vedi vivi): posizione, muso, inclinazione
      pr: [0, 0, 0], Fr: [0, 0, -1], bancoR: 0, seme: seme(nome) + (d.id || 0) * 1.37,
      ogg: { x: 0, y: 0, z: 0, ox: 0, oy: 0, oz: 0, fx: 0, fy: 0, fz: -1, bancata: 0, vivo: 1, salute: 100, saluteMax: 100, squadra: d.ruolo === 'zero' ? GIAPPONE : USA, id: d.id ?? 0, m: modelloAttore(d), ruolo: 0, vel: 0 },
    };
    return a;
  }

  // posizione nel mondo dell'attore all'istante τ dell'inquadratura: la media pesata di cinque istanti vicini (LISCIA,
  // vedi in cima), così una chiave non fa uno spigolo nella velocità
  const oTmp = {}, pL = [0, 0, 0], pW = [0, 0, 0], pS = [0, 0, 0];
  function posto(at, tau, out) {
    let x = 0, y = 0, z = 0;
    for (let k = 0; k < 5; k++) {
      const tk = tau + (k - 2) * LISCIA;
      at.pos(tk, pL);
      aMondo(inq.rif(tk, oTmp), pL[0], pL[1], pL[2], pS);
      const w = PESI_LISCIA[k];
      x += w * pS[0]; y += w * pS[1]; z += w * pS[2];
    }
    out[0] = x; out[1] = y; out[2] = z;
    return out;
  }
  const p0 = [0, 0, 0], p1 = [0, 0, 0];
  // muso e velocità dalla derivata del percorso; la virata (bancata) dal giro della rotta: φ = atan(V ω / g), come un
  // aereo vero in virata corretta, più il rollio scritto nel copione (tonneau, rovesciamenti)
  function muovi(at, tau, dt) {
    posto(at, tau, at.p);
    // (10/12, giro 4) il luogo fermo (il menu, Davide: «tienilo fermo»): l'aereo sta nel cielo col muso lungo la rotta del
    // luogo, l'elica gira come in volo (velFinta), le ali dritte salvo il rollio del copione
    if (inq.luogo.fermo) {
      const o = inq.rif(tau, oTmp);
      at.F[0] = o.dx; at.F[1] = 0; at.F[2] = o.dz; at.V = inq.luogo.velFinta || REGOLE.velCrociera || 100;
      at.banco = at.rollio ? at.rollio(tau, pW)[0] * GRADI : 0; at.vBanco = 0;
      return;
    }
    posto(at, tau - H_DERIVATA, p0); posto(at, tau + H_DERIVATA, p1);
    let fx = p1[0] - p0[0], fy = p1[1] - p0[1], fz = p1[2] - p0[2];
    const l = Math.hypot(fx, fy, fz) || 1;
    at.V = l / (2 * H_DERIVATA);
    at.F[0] = fx / l; at.F[1] = fy / l; at.F[2] = fz / l;
    // la virata che sta per venire: la rotta (in pianta) poco prima e poco dopo l'istante τ + ANTICIPO_BANCO
    const tv = tau + ANTICIPO_BANCO;
    posto(at, tv - H_VIRATA - H_DERIVATA, p0); posto(at, tv - H_VIRATA + H_DERIVATA, p1);
    const r0 = Math.atan2(p1[2] - p0[2], p1[0] - p0[0]);
    posto(at, tv + H_VIRATA - H_DERIVATA, p0); posto(at, tv + H_VIRATA + H_DERIVATA, p1);
    const r1 = Math.atan2(p1[2] - p0[2], p1[0] - p0[0]);
    let dr = r1 - r0; while (dr > Math.PI) dr -= 2 * Math.PI; while (dr < -Math.PI) dr += 2 * Math.PI;
    const omega = dr / (2 * H_VIRATA);
    let voluto = Math.atan(at.V * omega / G);
    voluto = Math.max(-1.35, Math.min(1.35, voluto));
    if (at.rollio) voluto += at.rollio(tv, pW)[0] * GRADI;
    // dt < 0: l'attore entra in scena (le ali già come le vuole la virata); dt = 0: il tempo è fermo (le foto della prova
    // con window.__apertura.fino, o due fotogrammi con lo stesso orario) e la molla resta dov'è invece di ripartire
    if (!(dt >= 0)) { at.banco = voluto; at.vBanco = 0; return; }
    if (dt === 0) return;
    // la molla smorzata al punto giusto, a passetti di PASSO_MOLLA, con la velocità di rollio tenuta sotto ROLLIO_MAX
    const n = Math.min(60, Math.ceil(dt / PASSO_MOLLA)), h = dt / n;
    let b = at.banco, v = at.vBanco || 0;
    for (let i = 0; i < n; i++) {
      v += (BANCO_W * BANCO_W * (voluto - b) - 2 * BANCO_W * v) * h;
      v = Math.max(-ROLLIO_MAX, Math.min(ROLLIO_MAX, v));
      b += v * h;
    }
    at.banco = b; at.vBanco = v;
  }

  // la posa viva (vedi VITA in cima): parte dalla liscia di muovi e ci aggiunge le correzioni del pilota e la turbolenza.
  // tt: il tempo del copione (non dell'inquadratura: lo stesso aereo non «salta» da un'inquadratura all'altra)
  function vivi(at, tt) {
    const k = (at.d.vita ?? inq.d.vita ?? 1);
    if (!k) { at.pr[0] = at.p[0]; at.pr[1] = at.p[1]; at.pr[2] = at.p[2]; at.Fr[0] = at.F[0]; at.Fr[1] = at.F[1]; at.Fr[2] = at.F[2]; at.bancoR = at.banco; return; }
    const s = at.seme;
    const v = vitaPosa(tt, s, 1, VP), rol = v.rol * GRADI * k, bec = v.bec * GRADI * k, imb = v.imb * GRADI * k, su = v.su * k, lato = v.lato * k;
    vF.set(at.F[0], at.F[1], at.F[2]);
    vR.crossVectors(vF, SU); if (vR.lengthSq() < 1e-6) vR.set(1, 0, 0); vR.normalize();
    vU.crossVectors(vR, vF);
    // il muso girato di poco: imbardata attorno al «sopra», beccheggio attorno alla destra (angoli piccoli: basta sommare)
    const fx = vF.x + vR.x * imb + vU.x * bec, fy = vF.y + vR.y * imb + vU.y * bec, fz = vF.z + vR.z * imb + vU.z * bec;
    const l = Math.hypot(fx, fy, fz) || 1;
    at.Fr[0] = fx / l; at.Fr[1] = fy / l; at.Fr[2] = fz / l;
    at.pr[0] = at.p[0] + vU.x * su + vR.x * lato; at.pr[1] = at.p[1] + vU.y * su + vR.y * lato; at.pr[2] = at.p[2] + vU.z * su + vR.z * lato;
    at.bancoR = at.banco + rol;
  }

  // ---- l'inizio di un'inquadratura: il riferimento, gli attori, gli eventi in fila ----
  function entra(i) {
    iInq = i; const d = copione.inquadrature[i];
    let l = typeof d.luogo === 'function' ? d.luogo(set, base) : d.luogo;
    inq = { d, rif: riferimento(l), luogo: l, attori: {}, eventi: (d.eventi || []).slice().sort((a, b) => a.t - b.t), prossimo: 0, prossimoSuono: 0, eroe: null };
    for (const [nome, ad] of Object.entries(d.attori || {})) {
      const at = creaAttore(nome, ad);
      inq.attori[nome] = at;
      if (ad.ruolo === 'eroe') inq.eroe = at;
    }
    // gli aerei dell'inquadratura di prima spariscono (stacco: passo() rifà gli elenchi), le navi restano dove sono
    inq.lista = Object.values(inq.attori);
    processi = processi.filter(p => p.resta);
    for (const at of inq.lista) { at.banco = 0; muovi(at, 0, -1); vivi(at, d.da); }
    if (d.inizio) d.inizio(set, inq, api);
    provaPassaggi();
    stacco = true;
    segnale('inquadratura', { i, nome: d.nome });
  }

  // ---- i passaggi vicini: l'inquadratura girata a vuoto, un passo ogni PROVA secondi, prima di girarla davvero ----
  // Per ogni aereo la distanza dalla camera (dagli occhi del pilota nelle inquadrature dalla cabina) e da che parte sta;
  // i minimi sotto VICINO metri, con l'aereo che corre rispetto alla camera, sono passaggi: la fonica ci mette un
  // passaggio registrato col suo massimo in quell'istante, e l'anello dei motori si fa da parte (at.voli). Le camere del
  // copione sono funzioni del tempo e basta: la prova non cambia niente (gli attori si rimettono a τ = 0 alla fine)
  const camProva = { pos: [0, 0, 0], mira: [0, 0, 0], su: [0, 1, 0], fov: 40 };
  function provaPassaggi() {
    if (!fonica || !fonica.attivo() || !inq.d.camera) return;
    const d = inq.d, fine = Math.min(d.a, copione.durata ?? d.a), durata = fine - d.da;
    if (!(durata > 0.3) || !Number.isFinite(durata)) return;
    const n = Math.ceil(durata / PROVA), L = inq.lista;
    // per ogni attore e ogni passo: distanza, pan e posizione rispetto alla camera
    const dist = L.map(() => new Float32Array(n + 1)), pan = L.map(() => new Float32Array(n + 1)), rel = L.map(() => new Float32Array((n + 1) * 3));
    for (let k = 0; k <= n; k++) {
      const tau = Math.min(durata, k * PROVA);
      L.forEach((at, j) => { if (at.d.via !== undefined && tau >= at.d.via) { dist[j][k] = 1e9; return; } muovi(at, tau, k ? PROVA : -1); vivi(at, d.da + tau); });
      d.camera(tau, A, azzera(camProva));
      const c = camProva.pos;
      let fx = camProva.mira[0] - c[0], fz = camProva.mira[2] - c[2];
      const fl = Math.hypot(fx, fz) || 1; fx /= fl; fz /= fl;
      L.forEach((at, j) => {
        if (dist[j][k] === 1e9) return;
        const rx = at.pr[0] - c[0], ry = at.pr[1] - c[1], rz = at.pr[2] - c[2], r = Math.hypot(rx, ry, rz) || 0.001;
        dist[j][k] = r; pan[j][k] = Math.max(-0.92, Math.min(0.92, (-rx * fz + rz * fx) / r * 1.1));
        rel[j][k * 3] = rx; rel[j][k * 3 + 1] = ry; rel[j][k * 3 + 2] = rz;
      });
    }
    const trovati = [];
    L.forEach((at, j) => {
      at.voli = null;
      const D = dist[j], R = rel[j];
      for (let k = 2; k < n - 1; k++) {
        if (!(D[k] < VICINO && D[k] <= D[k - 1] && D[k] < D[k + 1]) || D[k] < 2) continue;
        const vx = R[(k + 1) * 3] - R[(k - 1) * 3], vy = R[(k + 1) * 3 + 1] - R[(k - 1) * 3 + 1], vz = R[(k + 1) * 3 + 2] - R[(k - 1) * 3 + 2];
        if (Math.hypot(vx, vy, vz) / (2 * PROVA) < VEL_PASSA) continue;
        trovati.push({ j, k, d: D[k] });
      }
    });
    trovati.sort((a, b) => a.d - b.d);
    const scelti = [];
    for (const p of trovati) {
      if (scelti.length >= PASSAGGI_MAX) break;
      if (scelti.some(q => Math.abs(q.k - p.k) * PROVA < 0.5)) continue;
      scelti.push(p);
    }
    const lista = scelti.map(({ j, k, d: dmin }) => {
      const at = L[j], T = d.da + k * PROVA, panA = [];
      for (let q = Math.max(0, k - Math.round(1.6 / PROVA)); q <= Math.min(n, k + Math.round(1.6 / PROVA)); q += 6) if (dist[j][q] < 1e9) panA.push([d.da + q * PROVA, pan[j][q]]);
      if (!panA.length) panA.push([T, pan[j][k]]);
      (at.voli || (at.voli = [])).push([T - 1.2, T + 1.2]);
      return { T, d: dmin, ruolo: at.d.ruolo, panA, fine };
    });
    if (lista.length) fonica.passaggi(lista);
    if (window.__apertura) (window.__apertura.passaggi || (window.__apertura.passaggi = [])).push(...lista.map(p => ({ inq: d.nome, T: +p.T.toFixed(2), d: +p.d.toFixed(1), ruolo: p.ruolo })));
    // gli attori tornano all'inizio dell'inquadratura
    for (const at of L) { at.banco = 0; muovi(at, 0, -1); vivi(at, d.da); }
  }

  // l'assetto disegnato di un attore senza la virata (il muso e il «sopra» del volo); posaEroe ci aggiunge il rollio
  function posaQ(at, q) {
    vF.set(at.Fr[0], at.Fr[1], at.Fr[2]);
    vR.crossVectors(vF, SU); if (vR.lengthSq() < 1e-6) vR.set(1, 0, 0); vR.normalize();
    vU.crossVectors(vR, vF);
    tmpM.makeBasis(vR, vU, vNeg.copy(vF).negate());
    return q.setFromRotationMatrix(tmpM);
  }

  // ---- aiuti per le camere del copione ----
  const A = {
    // un punto del modello dell'attore (metri: x destra, y su, −z il muso, come aereo.occhi in scena.js) nel mondo, con
    // la posa disegnata: dove sta davvero una camera attaccata all'aereo (cabina, locale)
    punto(nome, x, y, z, out = [0, 0, 0]) {
      const at = inq.attori[nome];
      posaQ(at, qPunto).multiply(qGiro.setFromAxisAngle(asseZ, -at.bancoR));
      vP.set(x, y, z).applyQuaternion(qPunto);
      out[0] = at.pr[0] + vP.x; out[1] = at.pr[1] + vP.y; out[2] = at.pr[2] + vP.z;
      return out;
    },
    // dove sta l'attore (mondo)
    p: nome => inq.attori[nome].p,
    // dove stava (o starà) all'istante τ dell'inquadratura: per le camere che lo seguono in ritardo, come un operatore
    pa: (nome, tau, out = [0, 0, 0]) => posto(inq.attori[nome], tau, out),
    // l'altezza del suolo (o del mare) sotto un punto: le camere basse non entrano nelle isole
    suolo: (x, z) => quotaSolida(set.terreno, x, z),
    // un punto nel riferimento dell'attore: avanti lungo il muso (in pianta), destra, su (senza l'inclinazione della virata)
    loc(nome, a, s, h, out = [0, 0, 0]) {
      const at = inq.attori[nome];
      let fx = at.F[0], fz = at.F[2];
      const l = Math.hypot(fx, fz) || 1; fx /= l; fz /= l;
      out[0] = at.p[0] + fx * a - fz * s; out[1] = at.p[1] + h; out[2] = at.p[2] + fz * a + fx * s;
      return out;
    },
    // come loc, ma lungo il muso vero (in cabrata e in picchiata la camera sale e scende con lui)
    muso(nome, a, s, h, out = [0, 0, 0]) {
      const at = inq.attori[nome];
      vF.set(at.F[0], at.F[1], at.F[2]); vR.crossVectors(vF, SU); if (vR.lengthSq() < 1e-6) vR.set(1, 0, 0); vR.normalize(); vU.crossVectors(vR, vF);
      out[0] = at.p[0] + vF.x * a + vR.x * s + vU.x * h; out[1] = at.p[1] + vF.y * a + vR.y * s + vU.y * h; out[2] = at.p[2] + vF.z * a + vR.z * s + vU.z * h;
      return out;
    },
    // lo schermo è stretto (telefono dritto: più alto che largo)? Il campo orizzontale resta ~51°: le inquadrature con
    // due soggetti affiancati si allontanano o mirano diverso (fovSchermo qui sotto)
    stretto() { const c = scena.renderer.domElement; return (c.clientWidth || innerWidth) < (c.clientHeight || innerHeight); },
    // un punto del luogo che si muove con lui, e uno fermo nel mondo (il luogo al suo inizio)
    luogo: (tau, a, s, h, out = [0, 0, 0]) => aMondo(inq.rif(tau, oTmp), a, s, h, out),
    fermo: (a, s, h, out = [0, 0, 0]) => aMondo(inq.rif(0, oTmp), a, s, h, out),
    // il «sopra» della camera inclinato dell'angolo (gradi) attorno alla direzione da pos a mira
    inclina(pos, mira, gradi) {
      vF.set(mira[0] - pos[0], mira[1] - pos[1], mira[2] - pos[2]).normalize();
      vR.crossVectors(vF, SU).normalize(); vU.crossVectors(vR, vF);
      const a = gradi * Math.PI / 180;
      return [vU.x * Math.cos(a) + vR.x * Math.sin(a), vU.y * Math.cos(a) + vR.y * Math.sin(a), vU.z * Math.cos(a) + vR.z * Math.sin(a)];
    },
    banco: nome => inq.attori[nome].banco,
    sole: () => scena.sole(),
  };

  // la distanza dalla camera (le scosse degli scoppi vicini)
  const lontananza = (x, y, z) => Math.hypot(x - vista.pos[0], y - vista.pos[1], z - vista.pos[2]);
  function scuoti(f) { scossa = Math.min(1, Math.max(scossa, f)); }

  // ---- gli eventi ----
  const naviDi = flottiglia => set.navi.filter(n => n.flottiglia === flottiglia && n.vivo);
  function bersaglio(e) {
    if (e.su) { const at = inq.attori[e.su]; return at ? [at.p[0], at.p[1], at.p[2]] : null; }
    if (e.punto) return A.fermo(e.punto[0], e.punto[1], e.punto[2]);
    if (e.nave !== undefined) { const n = nave(e); return n ? [n.x, e.quota ?? 10, n.z] : null; }
    return null;
  }
  // una nave del copione: { flottiglia, tipo, indice } (indice tra quelle di quel tipo)
  function nave(e) {
    const l = set.navi.filter(n => n.flottiglia === (e.flottiglia ?? 0) && n.tipo === (e.nave ?? 0));
    return l[e.indice || 0] || null;
  }
  function fai(e) {
    const p = bersaglio(e);
    switch (e.fai) {
      case 'spara': {
        // il proprio aereo spara per `durata` secondi: colpi veri disegnati dalle bocche (scena.js), lampi alle canne
        processi.push({ tipo: 'spara', fino: e.t + e.durata, ogni: e.ogni || 0.07, conta: 0, verso: e.verso, mira: e.mira });
        break;
      }
      case 'raffica': {
        // un aereo della battaglia spara (traccianti fatti da nemici3d.js); il suono: lontano un crepitio
        processi.push({ tipo: 'raffica', chi: e.chi, verso: e.verso, punto: e.punto, scorre: e.scorre, inizio: e.t, durata: e.durata, fino: e.t + e.durata, ogni: e.ogni || 0.085, conta: 0 });
        break;
      }
      case 'colpito': {
        if (!p) break;
        scena.lampi([{ tipo: 'scintille', x: p[0] + (Math.random() - 0.5) * 3, y: p[1] + (Math.random() - 0.5) * 1.5, z: p[2] + (Math.random() - 0.5) * 3, nave: e.nave !== undefined }]);
        if (e.su && inq.attori[e.su]) inq.attori[e.su].ogg.salute = Math.min(inq.attori[e.su].ogg.salute, e.salute ?? 50);
        break;
      }
      case 'abbatti': {
        const at = inq.attori[e.su]; if (!at) break;
        at.ogg.vivo = 0; at.ogg.salute = 0;
        // muto: l'aereo è già in fiamme quando entra in scena (niente lampo né boato, solo il fuoco e il fumo)
        if (e.muto) break;
        scena.lampi([{ tipo: 'zeroColpito', x: at.p[0], y: at.p[1], z: at.p[2] }]);
        break;
      }
      case 'esplodi': {
        if (!p) break;
        scena.lampi([{ tipo: 'esplosione', x: p[0], y: p[1], z: p[2], aereo: e.aereo ? 1 : 0 }]);
        if (e.su && inq.attori[e.su] && e.via !== false) inq.attori[e.su].presente = false;
        const d = lontananza(p[0], p[1], p[2]);
        if (d < 260) scuoti(0.9 * (1 - d / 260) + 0.1);
        break;
      }
      case 'flak':
        // scoppi della contraerea pesante attorno a un attore (o a un punto) per `durata` secondi
        processi.push({ tipo: 'flak', su: e.su, punto: e.punto, fino: e.t + e.durata, ogni: e.ogni || 0.12, prossimo: e.t, raggio: e.raggio || 90, avanti: e.avanti ?? 0.6, minimo: e.minimo || 25 });
        break;
      case 'contraerea':
        // tutte le navi vive della flottiglia sparano verso gli attori nominati
        processi.push({ tipo: 'contraerea', flottiglia: e.flottiglia ?? 0, verso: e.verso, fino: e.t + e.durata, ogni: e.ogni || 0.05, prossimo: e.t, sparsa: e.sparsa || 60 });
        break;
      case 'bombaNave': {
        if (!p) break;
        const dy = e.quota ?? 8;
        scena.lampi([{ tipo: 'bombaNave', x: p[0] + (e.dx || 0), y: dy, z: p[2] + (e.dz || 0) }, { tipo: 'esplosione', x: p[0] + (e.dx || 0), y: dy + 6, z: p[2] + (e.dz || 0) }]);
        const n = nave(e); if (n) n.danni = Math.max(n.danni, e.danni ?? 30);
        const d = lontananza(p[0], p[1], p[2]);
        if (d < 500) scuoti(0.8 * (1 - d / 500) + 0.15);
        break;
      }
      case 'acqua': {
        if (!p) break;
        scena.lampi([{ tipo: 'bombaMare', x: p[0] + (e.dx || 0), y: 0, z: p[2] + (e.dz || 0) }]);
        break;
      }
      case 'tuffo': {
        // un aereo che finisce in mare: l'acqua (effetti.tuffo), non una palla di fuoco; sparisce
        const at = inq.attori[e.su]; if (!at) break;
        scena.lampi([{ tipo: 'esplosione', x: at.pr[0], y: Math.min(at.pr[1], 2), z: at.pr[2], aereo: e.grande || 1, fx: at.F[0], fz: at.F[2] }]);
        at.presente = false;
        const d = lontananza(at.pr[0], 0, at.pr[2]);
        if (d < 300) scuoti(0.6 * (1 - d / 300) + 0.1);
        break;
      }
      case 'esplodiMezzo': {
        // un carro o un camion della base preso in pieno: salta, resta bruciato e fuma (le copie di avvia, non quelli veri)
        const m = (set._mezzi || [])[e.indice || 0]; if (!m) break;
        m.vivo = 0; m.vel = 0;
        scena.lampi([{ tipo: 'esplosione', x: m.x, y: m.y + 1.5, z: m.z, g: e.forza ?? 1.6 }]);
        const d = lontananza(m.x, m.y, m.z);
        if (d < 300) scuoti(0.8 * (1 - d / 300) + 0.15);
        break;
      }
      case 'bombaTerra': {
        // una bomba a terra (deposito, hangar): lo scoppio grande con la terra che vola e l'incendio che resta.
        // Non il lampo 'bomba' del gioco: quello fa crollare gli edifici veri della partita (scena.lampi)
        if (!p) break;
        const q = quotaSolida(set.terreno, p[0], p[2]);
        scena.lampi([{ tipo: 'esplosione', x: p[0], y: q + 2, z: p[2], g: e.forza ?? 2.2 }]);
        const d = lontananza(p[0], q, p[2]);
        if (d < 500) scuoti(0.9 * (1 - d / 500) + 0.15);
        break;
      }
      case 'contraereaTerra':
        // le mitragliere della base (partita.contraerea, le postazioni giapponesi vive entro `raggio`) sparano agli attori
        processi.push({ tipo: 'contraereaTerra', verso: e.verso, fino: e.t + e.durata, ogni: e.ogni || 0.06, prossimo: e.t, sparsa: e.sparsa || 50, raggio: e.raggio || 1500 });
        break;
      case 'danni': { const n = nave(e); if (n) n.danni = e.quanti ?? 20; break; }
      case 'scossa': scuoti(e.forza ?? 0.6); break;
      case 'segnale': segnale(e.nome, e); break;
      default: break;   // 'boato', 'suono': solo audio (suona)
    }
  }

  // ---- il suono di un evento (fonica.js): all'istante esatto del copione, dove succede ----
  const xyz = p => ({ x: p[0], y: p[1], z: p[2] });
  function suona(e) {
    if (!fonica) return;
    const T = inq.d.da + e.t, at = e.su ? inq.attori[e.su] : null;
    switch (e.fai) {
      case 'spara': {
        // le .50 del proprio aereo: dalla cabina addosso a chi ascolta, da fuori dove sta l'aereo
        const h = inq.eroe;
        fonica.evento('spara', { T, durata: e.durata, ogni: e.ogni || 0.07, forza: e.forza, ...(vista.cabina || !h ? {} : xyz(h.pr)) });
        break;
      }
      case 'raffica': { const c = inq.attori[e.chi]; if (c) fonica.evento('raffica', { T, durata: e.durata, ruolo: c.d.ruolo, ...xyz(c.pr) }); break; }
      case 'colpito': { const p = bersaglio(e); if (p) fonica.evento('colpito', { T, ...xyz(p) }); break; }
      case 'abbatti': if (at && !e.muto) fonica.evento('abbatti', { T, ...xyz(at.pr) }); break;
      case 'esplodi': { const p = bersaglio(e); if (p) fonica.evento('esplodi', { T, forza: e.forza, ...xyz(p) }); break; }
      case 'bombaNave': { const p = bersaglio(e); if (p) fonica.evento('bomba', { T, forza: e.forza, x: p[0] + (e.dx || 0), y: e.quota ?? 8, z: p[2] + (e.dz || 0) }); break; }
      case 'acqua': { const p = bersaglio(e); if (p) fonica.evento('acqua', { T, forza: e.forza, x: p[0] + (e.dx || 0), y: 0, z: p[2] + (e.dz || 0) }); break; }
      case 'tuffo': if (at) fonica.evento('tuffo', { T, forza: e.forza, x: at.pr[0], y: 0, z: at.pr[2] }); break;
      case 'esplodiMezzo': { const m = (set._mezzi || [])[e.indice || 0]; if (m) fonica.evento('esplodi', { T, forza: e.forza ?? 1.2, x: m.x, y: m.y, z: m.z }); break; }
      case 'bombaTerra': { const p = bersaglio(e); if (p) fonica.evento('bomba', { T, forza: e.forza, x: p[0], y: quotaSolida(set.terreno, p[0], p[2]), z: p[2] }); break; }
      case 'boato': fonica.evento('campione', { T, nome: 'boato', forza: e.forza ?? 1 }); break;
      case 'sub': fonica.evento('sub', { T, forza: e.forza, coda: e.coda }); break;
      case 'suono': {
        const p = bersaglio(e);
        fonica.evento('campione', { T, nome: e.nome, forza: e.forza, prima: e.prima, durata: e.durata, rate: e.rate, sfuma: e.sfuma, lp: e.lp, ref: e.ref,
          fineT: e.fine !== undefined ? inq.d.da + e.fine : undefined, ...(p ? xyz(p) : {}) });
        break;
      }
      default: break;
    }
  }

  // un colpo di mitragliera da una nave o da terra: conta per il muro della contraerea (l'anello aa della fonica), e ogni
  // tanto uno si stacca e si sente da solo
  function sparoAA(x, y, z) {
    if (!fonica) return;
    fonica.aa(x, y, z);
    if (Math.random() < 0.08) fonica.evento('crepitio', { T: t, x, y, z });
  }

  // ---- i processi che durano: raffiche, flak, contraerea ----
  const tmpP = [0, 0, 0];
  function processa(tau, dt) {
    for (let i = processi.length - 1; i >= 0; i--) {
      const pr = processi[i];
      if (tau > pr.fino) { processi.splice(i, 1); continue; }
      if (pr.tipo === 'spara') {
        const at = inq.eroe; if (!at) continue;
        // (18/12) `verso: 'nome'`: si spara a quell'attore (con l'anticipo, come un pilota vero) invece che dritti davanti al muso;
        // i colpi che arrivano a segno fanno il loro effetto sul bersaglio (colpoABersaglio)
        const bers = pr.verso && inq.attori[pr.verso] && inq.attori[pr.verso].presente ? inq.attori[pr.verso] : null;
        pr.conta += dt / pr.ogni;
        while (pr.conta >= 1) {
          pr.conta -= 1;
          scuoti(vista.cabina ? 0.12 : 0.07);   // (18/12) il rinculo: un tremito che continua per tutta la raffica (si smorza da solo)
          const e = bers ? 0.0035 : 0.004;
          let fx = at.Fr[0], fy = at.Fr[1], fz = at.Fr[2], tf = 0;
          const lato = colpiVivi.length % 2 ? 1 : -1;
          // dalle ali (la scena li sposta alle bocche vere): tre metri a destra o a sinistra della linea del muso
          vF.set(at.Fr[0], at.Fr[1], at.Fr[2]); vR.crossVectors(vF, SU).normalize();
          const ox = at.pr[0] + vR.x * 3 * lato, oy = at.pr[1], oz = at.pr[2] + vR.z * 3 * lato;
          // mirato: i cannoni sono tarati a convergere sul bersaglio (come le ali di un Corsair vero), le due bocche mirano allo stesso punto
          if (bers) { tf = miraA(at, bers, vM, ox, oy, oz); fx = vM.x; fy = vM.y; fz = vM.z; }
          fx += (Math.random() - 0.5) * e; fy += (Math.random() - 0.5) * e; fz += (Math.random() - 0.5) * e;
          const c = { x: ox, y: oy, z: oz, vx: fx * VEL_COLPO + at.Fr[0] * at.V, vy: fy * VEL_COLPO + at.Fr[1] * at.V, vz: fz * VEL_COLPO + at.Fr[2] * at.V,
            nato: t, fine: 0, danno: 0 };
          // a segno tre colpi su quattro; gli altri passano a pochi metri dal bersaglio (le scie ci vanno accanto)
          if (bers) { c.bersaglio = bers; c.tPresa = tf; c.colpisce = Math.random() < 0.75; }
          c.tocca = bers ? null : contro(c.x, c.y, c.z, c.vx, c.vy, c.vz);
          colpiVivi.push(c);
          scena.sparo();
        }
      } else if (pr.tipo === 'raffica') {
        const at = inq.attori[pr.chi]; if (!at || !at.presente || !at.ogg.vivo) continue;
        pr.conta += dt / pr.ogni;
        while (pr.conta >= 1) {
          pr.conta -= 1;
          let fx = at.Fr[0], fy = at.Fr[1], fz = at.Fr[2];
          let b = null;
          if (pr.verso && inq.attori[pr.verso]) b = inq.attori[pr.verso].p;
          else if (pr.punto) {
            // un punto a terra (mitragliamento): la mira scorre da punto a punto + scorre (metri nel luogo) lungo la raffica
            const f = pr.scorre ? Math.min(1, (tau - pr.inizio) / pr.durata) : 0, q = pr.punto, d = pr.scorre || [0, 0, 0];
            b = A.fermo(q[0] + d[0] * f, q[1] + d[1] * f, q[2] + d[2] * f, tmpP);
            b[1] = quotaSolida(set.terreno, b[0], b[2]) + (q[2] + d[2] * f);
          }
          if (b) {
            const e = 0.012, dx = b[0] - at.pr[0], dy = b[1] - at.pr[1], dz = b[2] - at.pr[2], l = Math.hypot(dx, dy, dz) || 1;
            fx = dx / l + (Math.random() - 0.5) * e; fy = dy / l + (Math.random() - 0.5) * e; fz = dz / l + (Math.random() - 0.5) * e;
          }
          const x = at.pr[0] + fx * 6, y = at.pr[1] + fy * 6, z = at.pr[2] + fz * 6;
          scena.lampi([{ tipo: 'raffica', x, y, z, fx, fy, fz, sq: at.ogg.squadra, terra: false }]);
          // i colpi che arrivano a terra (a 760 m/s, come i traccianti della battaglia): polvere o spruzzi
          if (pr.punto) { const h = contro(x, y, z, fx * 760, fy * 760, fz * 760); if (h) ritarda(h.t, [{ tipo: 'impatto', x: h.x, y: h.y, z: h.z, mare: h.mare }]); }
        }
      } else if (pr.tipo === 'flak') {
        while (tau >= pr.prossimo) {
          pr.prossimo += pr.ogni * (0.6 + Math.random() * 0.8);
          let c;
          if (pr.su && inq.attori[pr.su]) {
            const at = inq.attori[pr.su];
            c = [at.p[0] + at.F[0] * at.V * pr.avanti, at.p[1] + at.F[1] * at.V * pr.avanti, at.p[2] + at.F[2] * at.V * pr.avanti];
          } else if (pr.punto) c = A.fermo(pr.punto[0], pr.punto[1], pr.punto[2], tmpP).slice();
          else continue;
          // un punto a caso nella sfera, ma non addosso all'aereo (minimo)
          let ox, oy, oz, l;
          do { ox = Math.random() * 2 - 1; oy = Math.random() * 2 - 1; oz = Math.random() * 2 - 1; l = Math.hypot(ox, oy, oz); } while (l > 1 || l < 0.05);
          const r = pr.minimo + (pr.raggio - pr.minimo) * Math.cbrt(Math.random());
          const x = c[0] + ox / l * r, y = Math.max(60, c[1] + oy / l * r * 0.7), z = c[2] + oz / l * r;
          scena.lampi([{ tipo: 'flak', x, y, z }]);
          if (fonica) fonica.evento('flak', { T: t, x, y, z });
          const d = lontananza(x, y, z);
          if (d < 140) scuoti(0.55 * (1 - d / 140) + 0.1);
        }
      } else if (pr.tipo === 'contraereaTerra') {
        const bersagli = (pr.verso || []).map(n => inq.attori[n]).filter(at => at && at.presente);
        if (!bersagli.length) continue;
        if (!pr.postazioni) {
          const c = inq.rif(0, oTmp);
          pr.postazioni = (set.contraerea || []).filter(g => g.vivo !== 0 && g.squadra === GIAPPONE && Math.hypot(g.x - c.x, g.z - c.z) < pr.raggio);
        }
        if (!pr.postazioni.length) continue;
        while (tau >= pr.prossimo) {
          pr.prossimo += pr.ogni * (0.5 + Math.random());
          const g = pr.postazioni[Math.floor(Math.random() * pr.postazioni.length)];
          const at = bersagli[Math.floor(Math.random() * bersagli.length)];
          const x = g.x, y = (g.y || quotaSolida(set.terreno, g.x, g.z)) + 3, z = g.z;
          const d0 = Math.hypot(at.p[0] - x, at.p[1] - y, at.p[2] - z), tv = d0 / 760, sp = pr.sparsa * (0.4 + Math.random());
          const bx = at.p[0] + at.F[0] * at.V * tv + (Math.random() - 0.5) * sp, by = at.p[1] + at.F[1] * at.V * tv + (Math.random() - 0.5) * sp, bz = at.p[2] + at.F[2] * at.V * tv + (Math.random() - 0.5) * sp;
          const dx = bx - x, dy = by - y, dz = bz - z, l = Math.hypot(dx, dy, dz) || 1;
          scena.lampi([{ tipo: 'raffica', x, y, z, fx: dx / l, fy: dy / l, fz: dz / l, sq: GIAPPONE, terra: true }]);
          sparoAA(x, y, z);
        }
      } else if (pr.tipo === 'contraerea') {
        // (10/12, giro 5) non più colpi sparsi a caso lungo lo scafo: ogni nave spara dalle sue mitragliere (n.armi di
        // sim/navi.js, sui due fianchi), a FILE. Un flusso è una mitragliera che tiene il dito sul grilletto per mezzo
        // secondo-un secondo e mezzo verso un aereo, con la mira che scorre (la fila di traccianti si piega e cerca
        // l'aereo), poi si ferma; ne restano vivi tanti quanti servono per la stessa cadenza di prima (`ogni`)
        const bersagli = (pr.verso || []).map(n => inq.attori[n]).filter(at => at && at.presente);
        if (!bersagli.length) continue;
        const navi = naviDi(pr.flottiglia);
        if (!navi.length) continue;
        if (!pr.flussi) { pr.flussi = []; pr.quanti = Math.max(2, Math.round(PASSO_FLUSSO / pr.ogni)); }
        while (pr.flussi.length < pr.quanti) pr.flussi.push(nuovoFlusso(pr, navi, bersagli, tau));
        for (let k = pr.flussi.length - 1; k >= 0; k--) {
          const f = pr.flussi[k];
          if (tau > f.fine || !f.nave.vivo || !f.at.presente) { pr.flussi.splice(k, 1); continue; }
          while (tau >= f.prossimo) {
            f.prossimo += f.passo;
            const n = f.nave, at = f.at;
            // la mitragliera: `lungo` metri verso la prua, `lato` metri sul fianco (destra della prua: −fz, fx)
            const x = n.x + n.fx * f.lungo - n.fz * f.lato, y = f.quota, z = n.z + n.fz * f.lungo + n.fx * f.lato;
            const u = Math.min(1, (tau - f.inizio) / (f.fine - f.inizio));
            const d0 = Math.hypot(at.p[0] - x, at.p[1] - y, at.p[2] - z), tv = d0 / 760;
            const bx = at.p[0] + at.F[0] * at.V * tv + f.e0[0] + (f.e1[0] - f.e0[0]) * u;
            const by = at.p[1] + at.F[1] * at.V * tv + f.e0[1] + (f.e1[1] - f.e0[1]) * u;
            const bz = at.p[2] + at.F[2] * at.V * tv + f.e0[2] + (f.e1[2] - f.e0[2]) * u;
            const dx = bx - x, dy = by - y, dz = bz - z, l = Math.hypot(dx, dy, dz) || 1;
            scena.lampi([{ tipo: 'raffica', x, y, z, fx: dx / l, fy: dy / l, fz: dz / l, sq: GIAPPONE, terra: true, bocca: true }]);
            sparoAA(x, y, z);
          }
        }
      }
    }
  }

  // un flusso di contraerea: una mitragliera a caso di una nave a caso verso un aereo a caso. Lo sbaglio di mira va da
  // e0 a e1 (metri, in una sfera di raggio `sparsa`): la fila passa vicino all'aereo, quasi mai addosso
  const PASSO_FLUSSO = 0.11;
  function nuovoFlusso(pr, navi, bersagli, tau) {
    const n = navi[Math.floor(Math.random() * navi.length)], armi = n.armi && n.armi.length ? n.armi : [{ lungo: 0 }];
    const g = armi[Math.floor(Math.random() * armi.length)];
    // (10/12) la portaerei del 1942: ponte largo 28 m, mitragliere nelle gallerie sotto il bordo del ponte (19,3 m)
    const largo = n.tipo === 0 ? 15 : n.tipo === 1 ? 8 : 5.5;
    const sbaglio = () => { const s = pr.sparsa * (0.5 + Math.random() * 0.7); return [(Math.random() - 0.5) * s, (Math.random() - 0.5) * s, (Math.random() - 0.5) * s]; };
    const inizio = tau + Math.random() * 0.25, durata = 0.55 + Math.random() * 0.9;
    return { nave: n, at: bersagli[Math.floor(Math.random() * bersagli.length)], lungo: g.lungo + (Math.random() - 0.5) * 6,
      lato: (Math.random() < 0.5 ? -1 : 1) * largo, quota: n.tipo === 0 ? 17 : n.tipo === 1 ? 12 : 8,
      e0: sbaglio(), e1: sbaglio(), inizio, fine: inizio + durata, prossimo: inizio, passo: PASSO_FLUSSO * (0.85 + Math.random() * 0.3) };
  }

  // dove un colpo (dritto, da x, y, z a velocità v) tocca il suolo o il mare entro 1,4 km: { t, x, y, z, mare } o null.
  // A passi di 12 m, poi l'ultimo tratto diviso a metà (basta per la polvere)
  function contro(x, y, z, vx, vy, vz) {
    if (!set || !set.terreno || vy >= 0) return null;
    const v = Math.hypot(vx, vy, vz) || 1, passo = 12 / v;
    let t0 = 0;
    for (let t1 = passo; t1 * v < 1400; t1 += passo) {
      const px = x + vx * t1, py = y + vy * t1, pz = z + vz * t1;
      if (py > quotaSolida(set.terreno, px, pz)) { t0 = t1; continue; }
      for (let k = 0; k < 4; k++) {
        const tm = (t0 + t1) / 2, mx = x + vx * tm, my = y + vy * tm, mz = z + vz * tm;
        if (my > quotaSolida(set.terreno, mx, mz)) t0 = tm; else t1 = tm;
      }
      const hx = x + vx * t1, hz = z + vz * t1, q = quotaSolida(set.terreno, hx, hz);
      return { t: t1, x: hx, y: q + 0.3, z: hz, mare: q < 0.3 };
    }
    return null;
  }
  // lampi da fare più tardi (i colpi della battaglia che arrivano a terra): [{ t, lampi }], t del copione
  let ritardati = [];
  function ritarda(dopo, lampi) { ritardati.push({ t: t + dopo, lampi }); }
  function ritardatiOra() {
    for (let i = ritardati.length - 1; i >= 0; i--) if (t >= ritardati[i].t) { scena.lampi(ritardati[i].lampi); ritardati.splice(i, 1); }
  }

  // ---- i colpi del proprio aereo: si muovono qui (scena.js li disegna dalle bocche, come in volo) ----
  // (18/12) la direzione (versore, in `out`) con cui un colpo di `da` raggiunge `a` che si muove: la velocità del colpo nel mondo è
  // quella di uscita più quella dell'aereo di chi spara; torna dopo quanti secondi arriva
  const vM = new THREE.Vector3(), vB = new THREE.Vector3();
  function miraA(da, a, out, ox = da.pr[0], oy = da.pr[1], oz = da.pr[2]) {
    const dx = a.pr[0] - ox, dy = a.pr[1] - oy, dz = a.pr[2] - oz, d = Math.hypot(dx, dy, dz) || 1;
    let tf = d / VEL_COLPO;
    for (let k = 0; k < 3; k++) {
      out.set(dx / tf + a.Fr[0] * a.V - da.Fr[0] * da.V, dy / tf + a.Fr[1] * a.V - da.Fr[1] * da.V, dz / tf + a.Fr[2] * a.V - da.Fr[2] * da.V);
      const l = out.length() || 1; out.divideScalar(l); tf = d / Math.max(300, l);
    }
    return tf;
  }
  // un colpo arrivato: un effetto ogni tre (gli altri sono già nella raffica) su un punto del corpo: lungo l'ala o la fusoliera
  let nArrivati = 0;
  function colpoABersaglio(b) {
    if (++nArrivati % 3) return;
    vF.set(b.Fr[0], b.Fr[1], b.Fr[2]); vR.crossVectors(vF, SU).normalize();
    const l = (Math.random() - 0.5) * 2 * (Math.random() < 0.5 ? 4 : 0.8), a = (Math.random() - 0.5) * 5, h = (Math.random() - 0.35) * 1.2;
    scena.lampi([{ tipo: 'colpoAereo', x: b.pr[0] + vR.x * l + vF.x * a, y: b.pr[1] + h + vF.y * a, z: b.pr[2] + vR.z * l + vF.z * a }]);
  }
  let urti = 0;
  function colpi() {
    set.colpi.length = 0; urti = 0;
    const vita = REGOLE.vitaColpo / 60;
    for (let i = colpiVivi.length - 1; i >= 0; i--) {
      const c = colpiVivi[i], eta = t - c.nato;
      if (eta > vita || eta < 0) { colpiVivi.splice(i, 1); continue; }
      if (c.bersaglio && c.colpisce && eta >= c.tPresa) { colpoABersaglio(c.bersaglio); colpiVivi.splice(i, 1); continue; }
      // arrivato al suolo o al mare: la polvere o lo spruzzo, e il colpo finisce lì
      if (c.tocca && eta >= c.tocca.t) {
        if (urti++ < 5) scena.lampi([{ tipo: 'impatto', x: c.tocca.x, y: c.tocca.y, z: c.tocca.z, mare: c.tocca.mare }]);
        colpiVivi.splice(i, 1); continue;
      }
      if (!c.pronto) { c.pronto = true; c.x0 = c.x; c.y0 = c.y; c.z0 = c.z; c.passoNato = set.passo; c.fine = set.passo + REGOLE.vitaColpo; }
      c.x = c.x0 + c.vx * eta; c.y = c.y0 + c.vy * eta; c.z = c.z0 + c.vz * eta;
      set.colpi.push(c);
    }
  }

  // ---- il proprio aereo (scena.js lo disegna da pos, q, vel; le superfici mobili leggono rol, wP, wY) ----
  let bancoPrima = 0;
  function posaEroe(at, dt) {
    if (!at || !at.presente) { set.fermoFino = set.passo + 1; return; }   // nessun eroe: il proprio aereo non si vede
    set.fermoFino = -1;
    set.pos[0] = at.pr[0]; set.pos[1] = at.pr[1]; set.pos[2] = at.pr[2];
    posaQ(at, tmpQ);
    const qv = qVolo.copy(tmpQ);
    qRoll.setFromAxisAngle(asseZ, -at.bancoR);
    tmpQ.multiply(qRoll);
    set.q[0] = tmpQ.w; set.q[1] = tmpQ.x; set.q[2] = tmpQ.y; set.q[3] = tmpQ.z;
    set.qv[0] = qv.w; set.qv[1] = qv.x; set.qv[2] = qv.y; set.qv[3] = qv.z;
    set.vel = at.V; set.dir[0] = at.Fr[0]; set.dir[1] = at.Fr[1]; set.dir[2] = at.Fr[2];
    set.bancata = at.bancoR / 1.25;
    const rol = dt > 0 ? (at.bancoR - bancoPrima) / dt : 0; bancoPrima = at.bancoR;
    set.rol = Math.max(-1, Math.min(1, -rol / 2.5)); set.wP = 0; set.wY = 0;
  }

  // ---- l'avvio: la copia della partita su cui si gira ----
  function avvia(partita) {
    base = partita;
    set = Object.create(partita);
    passo0 = partita.passo || 0;
    set.passo = passo0;
    set.pos = [0, 0, 0]; set.q = [1, 0, 0, 0]; set.qv = [1, 0, 0, 0]; set.dir = [0, 0, -1];
    set.vel = REGOLE.velCrociera || 100; set.fermoFino = -1; set.salute = 100; set.armi = 0; set.miraD = 300;
    set.rol = 0; set.wP = 0; set.wY = 0; set.bancata = 0;
    set.zeri = []; set.stormo = []; set.colpi = []; set.colpiNemici = []; set.eventi = [];
    // le navi: copie, così le loro rotte e i danni del trailer non toccano la partita vera
    set.navi = (partita.navi || []).map(n => ({ ...n, danni: 0 }));
    // (giro 2) anche i mezzi a terra: il trailer ne fa saltare qualcuno (esplodiMezzo), quelli veri restano interi.
    // Camminano dritti col loro passo (la simulazione non gira): da dove stanno, lungo il muso
    set.mezzi = (partita.mezzi || []).map(m => ({ ...m, x0: m.x, z0: m.z }));
    t = 0; scossa = 0; iInq = -1; inq = null; processi = []; colpiVivi = []; ritardati = [];
    cue = (copione.suoni || []).map(c => ({ ...c, via: c.T - (c.anticipo ?? 1) })).sort((a, b) => a.via - b.via); prossimoCue = 0;
    // la post-produzione e i ritocchi da film (scena.cinema): solo per i copioni che lo chiedono (il trailer)
    if (scena.cinema) scena.cinema(copione.cinema ? 1 : 0);
    return set;
  }

  // il fotogramma all'istante tt del copione (secondi); dt: il tempo vero del fotogramma (per gli effetti e le virate)
  function passo(tt, dt) {
    t = tt;
    set.passo = passo0 + Math.floor(t * 60);
    set.eventi.length = 0;
    muoviNavi(set);
    for (const m of set.mezzi) {
      if (!m.vivo || !m.vel) { m.ox = m.x; m.oy = m.y; m.oz = m.z; continue; }
      m.x = m.x0 + m.fx * m.vel * t; m.z = m.z0 + m.fz * m.vel * t; m.ox = m.x; m.oz = m.z; m.oy = m.y;
    }
    // l'inquadratura giusta (anche più d'una se il fotogramma è lungo: gli eventi di quella saltata non si perdono)
    const L = copione.inquadrature;
    while (iInq < L.length - 1 && t >= L[iInq + 1].da) {
      if (inq) {
        while (inq.prossimoSuono < inq.eventi.length) suona(inq.eventi[inq.prossimoSuono++]);   // suoni rimasti indietro
        while (inq.prossimo < inq.eventi.length) fai(inq.eventi[inq.prossimo++]);              // eventi rimasti indietro
      }
      entra(iInq + 1);
    }
    if (!inq) entra(0);
    const tau = t - inq.d.da;
    // gli attori
    for (const at of inq.lista) {
      if (at.d.via !== undefined && tau >= at.d.via) at.presente = false;
      if (at.nascosto) at.presente = false;
      if (!at.presente) continue;
      muovi(at, tau, dt);
      vivi(at, t);
      const o = at.ogg;
      o.x = o.ox = at.pr[0]; o.y = o.oy = at.pr[1]; o.z = o.oz = at.pr[2];
      o.fx = at.Fr[0]; o.fy = at.Fr[1]; o.fz = at.Fr[2]; o.bancata = at.bancoR / 1.25; o.vel = at.V;
    }
    // gli ordini ai piloti (grafica/pilota-vivo.js, ordine): set.pilota per il proprio aereo, ogg.pilota per gli altri
    set.pilota = null;
    for (const at of inq.lista) {
      const o = at.d.pilota ? at.d.pilota(tau, A) : null;
      // (18/12, Davide: «il pilota non muove le mani o le dita») nel trailer (copione.maniFerme) ogni pilota ha mani e dita ferme,
      // anche chi non riceve ordini: `fermo` lo legge pilota-vivo.js (nessuno stick, nessuna manetta, nessun gesto)
      const fermo = !!copione.maniFerme;
      at.ogg.pilota = !o && !fermo ? null : { ...(!o ? {} : Array.isArray(o.guarda) ? { verso: o.guarda } : o.guarda ? { guarda: inq.attori[o.guarda].ogg } : {}), gesto: o && o.gesto && !fermo ? { nome: o.gesto[0], u: o.gesto[1] } : null, parla: !!(o && o.parla), fermo };
      if (at === inq.eroe) set.pilota = at.ogg.pilota;
    }
    // negli elenchi della battaglia solo chi è presente (chi esce di scena sparisce, chi rientra torna: vedi presenza)
    set.zeri.length = 0; set.stormo.length = 0;
    for (const at of inq.lista) if (at.presente) (at.d.ruolo === 'zero' ? set.zeri : at.d.ruolo === 'gregario' ? set.stormo : NESSUNO).push(at.ogg);
    NESSUNO.length = 0;
    // la distanza di convergenza dei colpi: il bersaglio dell'inquadratura, se c'è
    if (inq.d.mira && inq.attori[inq.d.mira] && inq.eroe) {
      const b = inq.attori[inq.d.mira].p, e = inq.eroe.p;
      set.miraD = Math.max(60, Math.hypot(b[0] - e[0], b[1] - e[1], b[2] - e[2]));
    }
    scossa = Math.max(0, scossa - dt * 1.6);
    if (inq.d.ogni) inq.d.ogni(tau, dt, set, inq, api);
    // la camera prima degli eventi: gli eventi sanno dove sta (le scosse degli scoppi vicini, il suono delle .50 dalla
    // cabina) e l'orecchio della fonica sta dove sta lei in questo fotogramma
    let cam = null;
    if (inq.d.camera) { inq.d.camera(tau, A, azzera(vista)); cam = vista; operatore(vista, dt); }
    if (fonica && cam) { fonica.ascolta(t, dt, cam, stacco); stacco = false; }
    while (prossimoCue < cue.length && cue[prossimoCue].via <= t) {
      const c = cue[prossimoCue++];
      if (fonica) fonica.evento('campione', { ...c, T: c.T });
    }
    // gli eventi fino a questo istante (quel che si vede), i loro suoni un attimo prima (ANTICIPO: la fonica li mette
    // all'istante giusto sull'orologio dell'audio), poi i processi
    while (inq.prossimo < inq.eventi.length && inq.eventi[inq.prossimo].t <= tau) fai(inq.eventi[inq.prossimo++]);
    while (inq.prossimoSuono < inq.eventi.length && inq.eventi[inq.prossimoSuono].t <= tau + ANTICIPO) suona(inq.eventi[inq.prossimoSuono++]);
    processa(tau, Math.max(0, dt));
    ritardatiOra();
    colpi();
    posaEroe(inq.eroe, dt);
    // i motori: ogni attore presente, dove sta (la fonica fa da sé i livelli, la distanza e i passaggi già trovati)
    if (fonica) fonica.fotogramma(t, dt, inq.lista, set.navi);
    if (cam) {
      vista.scossa = scossa;
      // mano: il tremolio lento di una camera tenuta a mano (0..1, il copione lo dice per inquadratura; 0 di solito).
      // cabina, locale, vicino: le camere attaccate al proprio aereo (vedi in cima)
      scena.cinepresa({ pos: op.pos, mira: op.mira, su: vista.su, fov: fovSchermo(vista.fov), scossa, vento: vista.vento || 0, mano: vista.mano || 0,
        cabina: !!vista.cabina, locale: vista.locale, vicino: vista.vicino || 0 });
    } else if (scena.inCinepresa()) scena.cinepresa(null);   // la camera torna alla vetrina del menu
    return set;
  }

  // ---- (10/12, giro 4) l'operatore: la camera del copione con un attimo di inerzia (CAMERA_W, vedi in cima) ----
  // Una molla smorzata al punto giusto che insegue il punto voluto conoscendone la velocità (dal fotogramma prima): a
  // velocità costante sta esattamente dove dice il copione, alle curve e agli scatti arriva morbida. A ogni stacco e
  // nelle camere attaccate al proprio aereo (cabina, locale) riparte dal punto voluto
  const op = { pronto: false, inq: -1, pos: [0, 0, 0], vPos: [0, 0, 0], prPos: [0, 0, 0], mira: [0, 0, 0], vMira: [0, 0, 0], prMira: [0, 0, 0] };
  function molla(x, v, prec, meta, W, dt) {
    const n = Math.min(60, Math.ceil(dt / PASSO_MOLLA)), h = dt / n;
    for (let j = 0; j < 3; j++) {
      const vt = (meta[j] - prec[j]) / dt;
      let xx = x[j], vv = v[j];
      for (let i = 1; i <= n; i++) {
        const T = prec[j] + vt * h * i;   // il punto voluto va dritto da dove era a dove è, dentro il fotogramma
        vv += (W * W * (T - xx) + 2 * W * (vt - vv)) * h;
        xx += vv * h;
      }
      x[j] = xx; v[j] = vv; prec[j] = meta[j];
    }
  }
  function operatore(v, dt) {
    const attaccata = v.cabina || v.locale;
    // il tempo fermo (dt = 0, vedi muovi): l'operatore resta dov'è
    if (dt === 0 && !attaccata && op.pronto && op.inq === iInq) return;
    if (attaccata || !op.pronto || op.inq !== iInq || !(dt > 0) || dt > 0.25) {
      for (let j = 0; j < 3; j++) {
        op.pos[j] = op.prPos[j] = v.pos[j]; op.mira[j] = op.prMira[j] = v.mira[j];
        // la velocità di partenza: quella del punto voluto (dal fotogramma prima, se c'è), così non frena all'inizio
        op.vPos[j] = 0; op.vMira[j] = 0;
      }
      op.pronto = !attaccata; op.inq = iInq; op.nuovo = true;
      return;
    }
    // il secondo fotogramma di un'inquadratura: la velocità del punto voluto è nota solo ora, la molla parte con quella
    if (op.nuovo) {
      for (let j = 0; j < 3; j++) { op.vPos[j] = (v.pos[j] - op.prPos[j]) / dt; op.vMira[j] = (v.mira[j] - op.prMira[j]) / dt; }
      op.nuovo = false;
    }
    molla(op.pos, op.vPos, op.prPos, v.pos, CAMERA_W.pos, dt);
    molla(op.mira, op.vMira, op.prMira, v.mira, CAMERA_W.mira, dt);
  }

  // il campo verticale per lo schermo: il copione lo pensa per un 16:9. Sullo schermo stretto (telefono dritto) si allarga
  // quanto basta per tenere almeno il 70% del campo orizzontale; sugli schermi più larghi del 16:9 resta quello
  function fovSchermo(fov) {
    const c = scena.renderer.domElement, asp = (c.clientWidth || innerWidth) / Math.max(1, c.clientHeight || innerHeight);
    if (asp >= 16 / 9 - 0.01) return fov;
    const orizz = 2 * Math.atan(Math.tan(fov * Math.PI / 360) * 16 / 9) * (asp < 1 ? 0.72 : 1);
    return Math.min(92, Math.max(fov, 2 * Math.atan(Math.tan(orizz / 2) / asp) * 180 / Math.PI));
  }

  // (menu) un rumore lontano, fuori campo: un boato o qualche colpo di contraerea pesante, da una parte a caso
  function lontano() {
    const pan = Math.random() * 1.6 - 0.8;
    if (fonica && fonica.lontano(pan)) return;   // i campioni registrati, se ci sono; se no il sintetizzatore del gioco
    if (Math.random() < 0.55) suoni.boato(0.5, 0.9, pan);
    else for (let k = 0; k < 4; k++) suoni.scoppio(0.65, 0.94, pan + (Math.random() - 0.5) * 0.3, k * 0.35 + Math.random() * 0.2);
  }
  // un attore dell'inquadratura in corso fuori scena (si = false) o di nuovo in scena (il menu: i gregari spariscono
  // quando si apre l'hangar)
  function presenza(nome, si) {
    const at = inq && inq.attori[nome]; if (!at) return;
    at.nascosto = !si; if (si) at.presente = true;
  }
  // la fine delle riprese: la camera torna al gioco, gli aerei e i colpi del set spariscono, i processi si fermano
  function ferma() {
    scena.cinepresa(null);
    if (set) { set.zeri.length = 0; set.stormo.length = 0; set.colpi.length = 0; set.eventi.length = 0; }
    processi = []; colpiVivi = []; ritardati = []; inq = null; iInq = -1;
    if (scena.cinema) scena.cinema(0);
  }

  const api = { avvia, passo, ferma, presenza, lontano, set: () => set, t: () => t, inquadratura: () => iInq, durata: copione.durata, scuoti, A, lontananza, cabina: () => !!(inq && vista.cabina && inq.d.camera), fuoco: () => vista.fuoco || 0,
    // (10/12, giro 5) per il controllo delle inquadrature (apertura/controllo.js): gli attori in scena e l'inquadratura
    attori: () => (inq ? inq.lista.filter(at => at.presente) : []), copione: () => (inq ? inq.d : null) };
  return api;
}
