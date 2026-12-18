// Aurora Squadron: Pacific 1942 — la camera del trailer e la portaerei (18/12). Controllo in Node, senza browser.
//
// Davide/mondo 3D (18/12): con la portaerei d'epoca il fumaiolo (e l'isola, e i tralicci) possono finire DAVANTI ALLA CAMERA nelle
// inquadrature del trailer con la nave. La regia del trailer gira a vuoto (la stessa di apertura/controllo.js, senza scena né audio) con
// la partita vera di ogni scenario e su cinque schermi (Mac 16:9, iPhone di lato e dritto, iPad di lato e in piedi: fovSchermo e
// stretto() cambiano le camere); a ogni 1/15 s la camera si porta nel riferimento di ogni portaerei, nel punto dove la nave sta in quel
// momento (navigano a 5,5-7 m/s, mentre il riferimento di ogni inquadratura è fissato al suo inizio). Lo scafo vero (i triangoli dei
// .glb letti con @gltf-transform/core: la portaerei del trailer da vicino, quella per telefono e quella leggera del gioco) è una nuvola
// di celle da 1 m; l'isola e il fumaiolo sono le masse connesse sopra il ponte. Regole:
//   1. la camera non attraversa la nave: distanza dallo scafo, lungo tutto il percorso fra un passo e l'altro, mai sotto DISTANZA_MIN;
//   2. niente davanti all'obiettivo: nel terzo centrale del quadro nessuna parte alta della nave (fumaiolo, isola, tralicci) a meno
//      di DAVANTI m;
//   3. niente fette: l'isola e il fumaiolo (masse grosse, a più di TAGLIO_LONTANO m) o stanno interi nel quadro o stanno fuori; tagliati
//      dal bordo per più di MAX_TAGLIO s sono un muro grigio a metà quadro (sul telefono dritto compariva il fumaiolo a sinistra);
//   4. nel colpo («impatto») la portaerei del soggetto sta intera nel quadro (angoli dello scafo dentro il 98%), per tutto il colpo;
//   5. niente bombe né razzi sotto gli aerei del trailer (carichi = Marte: solo nelle missioni di bombardamento).
// Uso: node strumenti/prova-inquadrature-nave.mjs [--verbose]   (esce con 1 se una camera non passa). La build lo esegue attraverso
// strumenti/prova-regressioni.mjs. Con --verbose stampa per ogni inquadratura la distanza minima e quanto del fumaiolo e dell'isola entra.
import path from 'node:path';
import * as THREE from 'three';
import { NodeIO } from '@gltf-transform/core';
import { ALL_EXTENSIONS } from '@gltf-transform/extensions';
import { PAC } from './comune.mjs';

export const DISTANZA_MIN = 2.0, DAVANTI = 30, PONTE = 19.3, SOPRA_PONTE = 2, VICINO_BORDO = 150, MAX_TAGLIO = 0.5, TAGLIO_LONTANO = 40, MARGINE = 0.02;
const V = 1;   // lato delle celle (m)
// gli schermi su cui si prova ogni camera: 16:9 (Mac), iPhone di lato e dritto, iPad di lato e in piedi (fovSchermo e stretto() cambiano la camera)
const SCHERMI = [['16:9', 1280, 720], ['iPhone di lato', 844, 390], ['iPhone dritto', 390, 844], ['iPad di lato', 1024, 768], ['iPad dritto', 768, 1024]];

// ---- lo scafo: i triangoli dei .glb nel riferimento della nave (x dritta, y su dall'acqua, z poppa; la prua sta a −z) ----
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
async function triangoli(file, nodi) {
  const doc = await io.read(path.join(PAC, 'src/modelli', file)), tri = [];
  for (const nodo of doc.getRoot().listNodes()) {
    const m = nodo.getMesh(); if (!m || (nodi && !nodi.includes(m.getName()))) continue;
    const W = nodo.getWorldMatrix();
    for (const p of m.listPrimitives()) {
      const pos = p.getAttribute('POSITION'), idx = p.getIndices(), P = [];
      for (let i = 0; i < pos.getCount(); i++) { const v = pos.getElement(i, []); P.push([W[0] * v[0] + W[4] * v[1] + W[8] * v[2] + W[12], W[1] * v[0] + W[5] * v[1] + W[9] * v[2] + W[13], W[2] * v[0] + W[6] * v[1] + W[10] * v[2] + W[14]]); }
      const n = idx ? idx.getCount() : P.length;
      for (let i = 0; i < n; i += 3) tri.push([P[idx ? idx.getScalar(i) : i], P[idx ? idx.getScalar(i + 1) : i + 1], P[idx ? idx.getScalar(i + 2) : i + 2]]);
    }
  }
  return tri;
}
// la nave leggera del gioco (nave-portaerei-1942.glb) ha la prua a −x e la dritta a −z; flotta.js la mette con la prua a −z, la dritta
// a +x, la chiglia a −11,2 m e il centro sull'asse: stessa nave del trailer da vicino (quota 42,8 m in cima agli alberi)
function comeTrailer(tri) {
  let x0 = Infinity, x1 = -Infinity, z0 = Infinity, z1 = -Infinity, y0 = Infinity;
  for (const t of tri) for (const p of t) { x0 = Math.min(x0, p[0]); x1 = Math.max(x1, p[0]); z0 = Math.min(z0, p[2]); z1 = Math.max(z1, p[2]); y0 = Math.min(y0, p[1]); }
  const cx = (x0 + x1) / 2, cz = (z0 + z1) / 2;
  return tri.map(t => t.map(p => [-(p[2] - cz), p[1] - y0 - 11.2, p[0] - cx]));
}
// le celle occupate (chiave intera): tutte; quelle sopra il ponte ("alte": isola, fumaiolo, tralicci, piattaforme) come punti
// e raggruppate in masse (celle vicine, anche in diagonale)
function celle(tri) {
  const tutte = new Set(), alte = new Set(), K = (i, j, k) => ((i + 512) * 1024 + (j + 512)) * 1024 + (k + 512);
  const metti = (x, y, z) => { const i = Math.floor(x / V), j = Math.floor(y / V), k = Math.floor(z / V), c = K(i, j, k); tutte.add(c); if (y > PONTE + SOPRA_PONTE) alte.add(c); };
  for (const [a, b, c] of tri) {
    const ux = b[0] - a[0], uy = b[1] - a[1], uz = b[2] - a[2], vx = c[0] - a[0], vy = c[1] - a[1], vz = c[2] - a[2];
    const area = Math.hypot(uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx) / 2;
    const n = Math.min(80, Math.max(1, Math.ceil(Math.sqrt(area * 2) / (V * 0.5))));
    for (let i = 0; i <= n; i++) for (let j = 0; j <= n - i; j++) { const s = i / n, t = j / n, w = 1 - s - t; metti(a[0] * w + b[0] * s + c[0] * t, a[1] * w + b[1] * s + c[1] * t, a[2] * w + b[2] * s + c[2] * t); }
  }
  // i punti alti e le masse (componenti connesse a 26 vicini)
  const chiavi = [...alte], indice = new Map(chiavi.map((c, n) => [c, n])), N = chiavi.length;
  const punti = new Float32Array(N * 3), massa = new Int32Array(N).fill(-1);
  chiavi.forEach((c, n) => { const k = c % 1024 - 512, j = Math.floor(c / 1024) % 1024 - 512, i = Math.floor(c / 1048576) - 512; punti[n * 3] = (i + 0.5) * V; punti[n * 3 + 1] = (j + 0.5) * V; punti[n * 3 + 2] = (k + 0.5) * V; });
  const masse = [];
  for (let n0 = 0; n0 < N; n0++) {
    if (massa[n0] >= 0) continue;
    const id = masse.length, pila = [n0], m = { id, n: 0, x0: Infinity, x1: -Infinity, y0: Infinity, y1: -Infinity, z0: Infinity, z1: -Infinity };
    massa[n0] = id;
    while (pila.length) {
      const n = pila.pop(); m.n++;
      const x = punti[n * 3], y = punti[n * 3 + 1], z = punti[n * 3 + 2];
      m.x0 = Math.min(m.x0, x); m.x1 = Math.max(m.x1, x); m.y0 = Math.min(m.y0, y); m.y1 = Math.max(m.y1, y); m.z0 = Math.min(m.z0, z); m.z1 = Math.max(m.z1, z);
      const c = chiavi[n];
      for (let di = -1; di <= 1; di++) for (let dj = -1; dj <= 1; dj++) for (let dk = -1; dk <= 1; dk++) {
        const v = indice.get(c + (di * 1024 + dj) * 1024 + dk); if (v === undefined || massa[v] >= 0) continue;
        massa[v] = id; pila.push(v);
      }
    }
    masse.push(m);
  }
  return { tutte, alte, K, punti, massa, masse, N };
}
export async function scafi() {
  const grande = celle(await triangoli('trailer-portaerei.glb', ['nave', 'ponte']));
  const tel = celle(await triangoli('trailer-portaerei-tel.glb', ['nave', 'ponte']));
  const leggera = celle(comeTrailer(await triangoli('nave-portaerei-1942.glb', ['scafo'])));
  return { 'trailer (PC)': grande, 'trailer (telefono)': tel, 'nave del gioco': leggera };
}

// la distanza dal punto (x, y, z) alla cella occupata più vicina entro R m (Infinity se nessuna)
function distanza(S, x, y, z, R) {
  const i0 = Math.floor(x / V), j0 = Math.floor(y / V), k0 = Math.floor(z / V), r = Math.ceil(R / V);
  let m = Infinity;
  for (let i = i0 - r; i <= i0 + r; i++) for (let j = j0 - r; j <= j0 + r; j++) for (let k = k0 - r; k <= k0 + r; k++) {
    if (!S.tutte.has(S.K(i, j, k))) continue;
    const dx = Math.max(i * V - x, 0, x - (i + 1) * V), dy = Math.max(j * V - y, 0, y - (j + 1) * V), dz = Math.max(k * V - z, 0, z - (k + 1) * V);
    m = Math.min(m, Math.hypot(dx, dy, dz));
  }
  return m;
}

// ---- la regia del trailer, a vuoto (come apertura/controllo.js), una partita per scenario ----
// a ogni passo si registrano la camera E dove stanno le portaerei in quell'istante: le navi navigano (5,5-7 m/s), mentre il
// riferimento di ogni inquadratura (sulPonte) è fissato al suo inizio
export async function percorsi({ W, H, passo = 1 / 15, semi }) {
  const { creaRegia } = await import('../src/apertura/regia.js');
  const { TRAILER } = await import('../src/apertura/copione.js');
  const { nuovaPartita } = await import('../src/sim/volo.js');
  const out = [];
  for (const seme of semi) {
    const partita = Object.create(nuovaPartita(seme, 'dogfight'), { aereo: { value: 'f4u' } });
    let ultima = null;
    const finta = { renderer: { domElement: { clientWidth: W, clientHeight: H } }, sole: () => new THREE.Vector3(0.5, 0.4, 0.2).normalize(),
      cinepresa: c => { ultima = c; }, inCinepresa: () => false, lampi() {}, sparo() {}, cinema() {} };
    const regia = creaRegia({ scena: finta, suoni: null, fonica: null, copione: TRAILER });
    const set = regia.avvia(partita);
    const camera = [];
    for (let k = 0, t = 0; t <= TRAILER.durata; k++) {
      t = k * passo; regia.passo(t, k ? passo : 0);
      const d = regia.copione();
      if (d && ultima) camera.push({ t, inq: regia.inquadratura(), nome: d.nome, pos: [...ultima.pos], mira: [...ultima.mira], su: [...ultima.su], fov: ultima.fov,
        navi: set.navi.filter(n => n.tipo === 0 && Number.isFinite(n.fx) && Number.isFinite(n.fz)).map(n => { const l = Math.hypot(n.fx, n.fz) || 1; return { x: n.x, z: n.z, fx: n.fx / l, fz: n.fz / l, flottiglia: n.flottiglia }; }) });
    }
    regia.ferma();
    // niente bombe né razzi sotto le ali (carichi = Marte: solo nelle missioni di bombardamento): scena.js li mostra solo se la partita ha `ord`
    out.push({ seme, camera, ord: set.ord || null });
  }
  return out;
}

// ---- le misure: una camera nel riferimento della nave ----
const a = new THREE.Vector3(), b = new THREE.Vector3(), d = new THREE.Vector3(), r = new THREE.Vector3(), u = new THREE.Vector3(), q = new THREE.Vector3();
function nelRiferimento(nave, p, out) {
  // avanti = (fx, fz), destra = (−fz, fx): nel file la prua sta a −z e la dritta a +x
  const dx = p[0] - nave.x, dz = p[2] - nave.z;
  out.set(-dx * nave.fz + dz * nave.fx, p[1], -(dx * nave.fx + dz * nave.fz));
  return out;
}
// le parti alte della nave nel quadro: per ogni massa (isola, fumaiolo, traliccio) quanto se ne vede e come sta rispetto ai bordi
// (coordinate del quadro da −1 a 1), e la distanza della parte alta più vicina nel terzo centrale (|x| e |y| entro 1/3)
function davanti(S, nave, c, W, H) {
  const asp = W / H, P = nelRiferimento(nave, c.pos, a), M = nelRiferimento(nave, c.mira, b);
  d.copy(M).sub(P).normalize();
  u.copy(nelRiferimento({ x: 0, z: 0, fx: nave.fx, fz: nave.fz }, [c.su[0], c.su[1], c.su[2]], q));
  r.crossVectors(d, u).normalize(); u.crossVectors(r, d).normalize();
  const tanV = Math.tan(c.fov * Math.PI / 360), tanH = tanV * asp, f = S.punti;
  const m = S.masse.map(() => ({ dentro: 0, davanti: 0, x0: Infinity, x1: -Infinity, y0: Infinity, y1: -Infinity, dmin: Infinity }));
  let centro = Infinity;
  for (let n = 0; n < S.N; n++) {
    const vx = f[n * 3] - P.x, vy = f[n * 3 + 1] - P.y, vz = f[n * 3 + 2] - P.z;
    const z = vx * d.x + vy * d.y + vz * d.z; if (z <= 0.3) continue;
    const e = m[S.massa[n]]; e.davanti++;
    const sx = (vx * r.x + vy * r.y + vz * r.z) / z / tanH, sy = (vx * u.x + vy * u.y + vz * u.z) / z / tanV;
    e.x0 = Math.min(e.x0, sx); e.x1 = Math.max(e.x1, sx); e.y0 = Math.min(e.y0, sy); e.y1 = Math.max(e.y1, sy);
    if (Math.abs(sx) > 1 || Math.abs(sy) > 1) continue;
    e.dentro++;
    const dist = Math.hypot(vx, vy, vz); e.dmin = Math.min(e.dmin, dist);
    if (Math.abs(sx) <= 1 / 3 && Math.abs(sy) <= 1 / 3) centro = Math.min(centro, dist);
  }
  return { centro, m };
}
// gli otto angoli dello scafo (dalla chiglia al ponte, da prua a poppa): tutti dentro il quadro? (la nave intera, per il colpo)
const SCAFO = [-21, 21].flatMap(x => [-5, PONTE].flatMap(y => [-125, 125].map(z => [x, y, z])));
function scafoIntero(nave, c, W, H) {
  const asp = W / H, P = nelRiferimento(nave, c.pos, a), M = nelRiferimento(nave, c.mira, b);
  d.copy(M).sub(P).normalize();
  u.copy(nelRiferimento({ x: 0, z: 0, fx: nave.fx, fz: nave.fz }, [c.su[0], c.su[1], c.su[2]], q));
  r.crossVectors(d, u).normalize(); u.crossVectors(r, d).normalize();
  const tanV = Math.tan(c.fov * Math.PI / 360), tanH = tanV * asp;
  let peggio = 0;
  for (const [x, y, z] of SCAFO) {
    const vx = x - P.x, vy = y - P.y, vz = z - P.z, zz = vx * d.x + vy * d.y + vz * d.z;
    if (zz <= 0.3) return Infinity;
    peggio = Math.max(peggio, Math.abs((vx * r.x + vy * r.y + vz * r.z) / zz / tanH), Math.abs((vx * u.x + vy * u.y + vz * u.z) / zz / tanV));
  }
  return peggio;   // ≤ 1 − MARGINE: tutti gli angoli dentro il quadro
}
// il nome che si dà a una massa: l'isola sta a sinistra (x < 0), il fumaiolo a dritta (x > 0); il resto sono tralicci e piattaforme
export function nomeMassa(m) {
  if (m.n < MASSA_GROSSA) return 'traliccio';
  return (m.x0 + m.x1) / 2 < 0 ? 'isola' : 'fumaiolo';
}
export const MASSA_GROSSA = 100;   // celle: sotto, sono tralicci e piattaforme (un traliccio tagliato dal quadro è normale)

export async function controlla({ verbose = false, semi = null } = {}) {
  const solidi = await scafi();
  const seme = semi || [1, 2];   // il riferimento della nave è lo stesso in ogni scenario; due bastano a vedere che la camera non dipende dal posto
  const risultati = [], gruppi = new Map();
  // i difetti si raggruppano per regola, schermo, scenario, nave e inquadratura: «dal 31,3 al 32,5 s», con il caso peggiore
  const segna = (regola, schermo, seme, nomeS, nome, t, valore, testo) => {
    const k = `${regola}|${schermo}|${seme}|${nomeS}|${nome}`, g = gruppi.get(k);
    if (!g) gruppi.set(k, { regola, schermo, seme, nomeS, nome, da: t, a: t, peggio: valore, testo });
    else { g.a = t; if (valore > g.peggio) { g.peggio = valore; g.testo = testo; } }
  };
  for (const [schermo, W, H] of SCHERMI) {
    for (const run of await percorsi({ W, H, semi: seme })) {
      if (run.ord) segna('5 carichi sotto gli aerei', schermo, run.seme, '-', 'trailer', 0, 1, 'la partita del trailer ha un carico (ord): bombe o razzi sotto le ali degli aerei');
      const prima = new Map();   // la camera del passo prima, per ogni portaerei (indice)
      const tagli = new Map();   // per portaerei, scafo e massa: da quanti passi di fila il quadro la taglia (isola, fumaiolo)
      for (const c of run.camera) {
        c.navi.forEach((nave, ni) => {
          const P = nelRiferimento(nave, c.pos, new THREE.Vector3());
          const fuori = Math.max(Math.abs(P.x) - 21, 0, P.y - 43, -5 - P.y, Math.abs(P.z) - 126) > VICINO_BORDO;
          const pre = prima.get(ni); prima.set(ni, c.pos);
          if (fuori) return;
          const P0 = pre ? nelRiferimento(nave, pre, new THREE.Vector3()) : null;
          for (const [nomeS, S] of Object.entries(solidi)) {
            // 1. il percorso fra due passi, ogni 0,4 m al più
            let dist = distanza(S, P.x, P.y, P.z, 6);
            if (P0 && P0.distanceTo(P) < 120) {
              const passi = Math.min(200, Math.ceil(P.distanceTo(P0) / 0.4));
              for (let s = 1; s < passi; s++) { const f = s / passi; dist = Math.min(dist, distanza(S, P0.x + (P.x - P0.x) * f, P0.y + (P.y - P0.y) * f, P0.z + (P.z - P0.z) * f, 6)); }
            }
            const dv = davanti(S, nave, c, W, H);
            // 4. il colpo (impatto): la nave del soggetto, la prima portaerei della flottiglia 0, intera nel quadro (si è già tagliata a destra, 17/12)
            if (c.nome === 'impatto' && nave.flottiglia === 0 && ni === c.navi.findIndex(n => n.flottiglia === 0)) {
              const peggio = scafoIntero(nave, c, W, H);
              if (peggio > 1 - MARGINE) segna('4 nave tagliata nel colpo', schermo, run.seme, nomeS, c.nome, c.t, peggio, `la portaerei non sta intera nel quadro (l'angolo più lontano arriva a ${peggio.toFixed(2)} del mezzo quadro: il bordo è a 1)`);
            }
            const vis = dv.m.map((e, id) => ({ ...e, id, nome: nomeMassa(S.masse[id]), n: S.masse[id].n })).filter(e => e.dentro > 0);
            risultati.push({ schermo, seme: run.seme, nave: nomeS, t: c.t, inq: c.inq, nome: c.nome, dist, centro: dv.centro, vis });
            const chi = `${schermo} scenario ${run.seme} ${nomeS} t=${c.t.toFixed(2)} (${c.nome})`;
            if (dist < DISTANZA_MIN) segna('1 attraversa la nave', schermo, run.seme, nomeS, c.nome, c.t, DISTANZA_MIN - dist, `camera a ${dist.toFixed(2)} m dallo scafo (minimo ${DISTANZA_MIN} m)`);
            if (dv.centro < DAVANTI) segna('2 davanti all\'obiettivo', schermo, run.seme, nomeS, c.nome, c.t, DAVANTI - dv.centro, `una parte alta della nave (fumaiolo, isola, traliccio) a ${dv.centro.toFixed(1)} m nel terzo centrale del quadro (da tenere libero entro ${DAVANTI} m)`);
            // 3. niente fette: l'isola e il fumaiolo, se non stanno interi nel quadro, stanno fuori; tagliati dal bordo più di MAX_TAGLIO s
            //    (uno sfioramento di un passaggio ravvicinato dura meno) sono un muro grigio a metà quadro (sul telefono dritto, il lato)
            for (const e of vis) {
              const k = `${ni}|${nomeS}|${e.id}`, tagliata = e.n >= MASSA_GROSSA && e.dmin > TAGLIO_LONTANO && e.dentro / e.davanti < 1;
              const t0 = tagli.get(k);
              if (tagliata) { const x = t0 && t0.ultimo === c.t - 1 / 15 ? t0 : { da: c.t, ultimo: c.t, chi, nome: e.nome, percento: 0 }; x.ultimo = c.t; x.percento = Math.round(e.dentro / e.davanti * 100); tagli.set(k, x); if (x.ultimo - x.da >= MAX_TAGLIO) segna('3 fetta di nave', schermo, run.seme, nomeS, c.nome, c.t, 100 - x.percento, `${e.nome} tagliato dal bordo del quadro (se ne vede il ${x.percento}%) da ${x.da.toFixed(1)} s: da tenere intero nel quadro o lasciare fuori`); }
              else if (t0) tagli.delete(k);
            }
          }
        });
      }
    }
  }
  if (verbose) {
    const per = new Map();
    for (const r of risultati) {
      const k = `${r.schermo} | ${r.inq + 1} ${r.nome}`;
      const o = per.get(k) || { dist: Infinity, centro: Infinity, masse: new Map() };
      o.dist = Math.min(o.dist, r.dist); o.centro = Math.min(o.centro, r.centro);
      for (const e of r.vis) { const kk = `${e.nome}#${e.id}(${e.n})`, v = o.masse.get(kk) || { dentro: 0, tot: 0, tagliata: false }; v.dentro = Math.max(v.dentro, e.dentro / e.davanti); v.tot = Math.max(v.tot, e.davanti); v.tagliata ||= (e.x0 < -1 || e.x1 > 1 || e.y0 < -1 || e.y1 > 1); o.masse.set(kk, v); }
      per.set(k, o);
    }
    for (const [k, o] of per) console.log(k.padEnd(34), 'dist.min', o.dist.toFixed(1).padStart(6), ' centro', Number.isFinite(o.centro) ? o.centro.toFixed(0).padStart(4) : '   -', ' ', [...o.masse].filter(([kk]) => !kk.startsWith('traliccio')).map(([kk, v]) => `${kk} ${(v.dentro * 100).toFixed(0)}%${v.tagliata ? ' TAGLIATA' : ''}`).join(', '));
  }
  // lo stesso difetto sui tre modelli di nave conta una volta: si tiene il peggiore
  const unici = new Map();
  for (const g of gruppi.values()) { const k = `${g.regola}|${g.schermo}|${g.seme}|${g.nome}|${g.da.toFixed(1)}`; const o = unici.get(k); if (!o || g.peggio > o.peggio) unici.set(k, g); }
  const difetti = [...unici.values()].sort((x, y) => x.regola.localeCompare(y.regola) || x.da - y.da)
    .map(g => `[${g.regola}] ${g.schermo}, scenario ${g.seme}, «${g.nome}» dal ${g.da.toFixed(1)} al ${g.a.toFixed(1)} s (${g.nomeS}): ${g.testo}`);
  return { difetti, campioni: risultati.length };
}

if (import.meta.url === new URL(process.argv[1], 'file://').href) {
  const { difetti, campioni } = await controlla({ verbose: process.argv.includes('--verbose') });
  for (const x of difetti.slice(0, 60)) console.log('NO  ' + x);
  console.log(difetti.length ? `\n${difetti.length} camere da correggere (${campioni} campioni)` : `\nok  la camera del trailer sta fuori dalla portaerei (${campioni} campioni)`);
  process.exit(difetti.length ? 1 : 0);
}
