// Aurora Squadron: Pacific 1942 — relitti sulla spiaggia e in acqua bassa (16/12): mezzi da sbarco arenati, aerei abbattuti,
// carcasse di nave. Le tracce di una guerra già cominciata, viste da bassa quota.
//
// Tutto in UN SOLO Mesh (una chiamata di disegno): i pezzi si fabbricano una volta, si posano nel mondo (posizione,
// rotta, inclinazione e quanto affondano) e si fondono in una sola geometria con i colori per vertice (ruggine, grigio
// bruciato, verde militare). Pochi pezzi, sempre gli stessi per mondo (caso fisso): ~10-20 relitti, ~2-4 mila triangoli.
// Sono fermi e non si urtano; solo grafica. Sul telefono debole meno relitti.
// [DA VERIFICARE] forme e posti inventati, non da fotografie.

import * as THREE from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';
import { quotaSuolo } from '../sim/mondo.js';
import { puntiCosta } from './risacca.js';
import { vicinoPista } from './terra.js';

function casuale(seme) {
  let a = seme >>> 0;
  return () => { a = (a + 0x6D2B79F5) >>> 0; let t = a; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
}
// una scatola o un cilindro con il colore per vertice, nella posa locale data
const col = (g, hex, v = 1) => {
  const c = new THREE.Color(hex).multiplyScalar(v), n = g.attributes.position.count, a = new Float32Array(n * 3);
  for (let i = 0; i < n; i++) { a[i * 3] = c.r; a[i * 3 + 1] = c.g; a[i * 3 + 2] = c.b; }
  g.setAttribute('color', new THREE.BufferAttribute(a, 3)); g.deleteAttribute('uv');
  return g.index ? g.toNonIndexed() : g;
};
const scatola = (w, h, d, x, y, z, hex, v) => col(new THREE.BoxGeometry(w, h, d).translate(x, y, z), hex, v);
const cilindro = (r, l, x, y, z, hex, v, seg = 8) => col(new THREE.CylinderGeometry(r, r, l, seg).rotateZ(Math.PI / 2).translate(x, y, z), hex, v);

// mezzo da sbarco (tipo LCVP, 11 × 3,3 m): scafo basso, rampa abbassata a prua (+x), timoneria dietro
function mezzoSbarco() {
  return mergeGeometries([
    scatola(8.5, 1.5, 3.3, 0, 0.75, 0, '#5d634a'), scatola(2.4, 1.3, 3.0, 5.2, 0.55, 0, '#565c44'),
    scatola(0.25, 1.6, 3.1, 6.55, 0.9, 0, '#4a4f3c'),                                               // la rampa, caduta in avanti
    scatola(1.8, 1.7, 1.6, -3.0, 2.0, 0, '#6a6f55'), scatola(0.6, 0.15, 3.5, -4.4, 1.2, 0, '#3f4336'),
    scatola(8.2, 0.1, 0.5, 0, 1.55, 1.4, '#7b4a2e', 0.9), scatola(6.0, 0.1, 0.4, -0.5, 1.55, -1.4, '#7b4a2e', 0.8),   // ruggine sui bordi
  ]);
}
// aereo abbattuto: fusoliera, un moncone d'ala, la coda spezzata, il motore annerito
function aereoAbbattuto(nemico) {
  const v = nemico ? '#7e8168' : '#8d9096';
  return mergeGeometries([
    cilindro(0.75, 8.0, 0, 0.9, 0, v, 0.7, 10), cilindro(0.55, 3.4, -5.4, 1.0, 0, v, 0.55, 8), scatola(0.15, 1.8, 0.7, -7.0, 2.0, 0, v, 0.6),
    scatola(1.7, 0.16, 5.6, 0.4, 0.55, 1.9, v, 0.75), scatola(1.4, 0.14, 2.0, -0.1, 0.5, -1.4, v, 0.55),
    cilindro(0.85, 1.6, 4.5, 0.95, 0, '#2d2926', 1, 10), scatola(0.1, 1.9, 0.1, 5.4, 1.0, 0, '#3a3633'),   // motore e l'elica piegata
    cilindro(0.33, 1.0, 0.8, 1.6, 0, '#2b3338', 1, 6),                                                  // l'abitacolo
  ]);
}
// carcassa di nave (40-60 m): uno scafo vero, fatto a sezioni (larga a mezza nave, affilata a prua, la linea del ponte che sale alle
// estremità), arenato: sotto la linea d'acqua nero e viscido, sulla linea d'acqua una fascia di alghe verdi, sopra lamiera a
// macchie di ruggine. A metà il fianco è sfondato: il ponte manca, si vede l'interno scuro e le coste storte; in coda
// sovrastruttura, fumaiolo caduto e un albero piegato. Il colore lo dà ogni vertice (nessuna texture).
function carcassaNave(L, caso) {
  const N = 16, mezza = L / 2, larg = 4.8, linea = 1.9;   // stazioni, mezza lunghezza, mezza larghezza, quota della linea d'acqua
  const colore = (x, y, z) => {
    const n = Math.sin(x * 0.9 + z * 1.3) * 0.5 + Math.sin(x * 2.3 - z * 0.7) * 0.3 + Math.sin(y * 3.1 + x * 0.4) * 0.2;   // macchie, ripetibili
    const c = new THREE.Color();
    if (y < linea - 0.9) return c.set('#2a2b22').multiplyScalar(0.9 + n * 0.1);                    // sotto: nero e fango
    if (y < linea + 0.5) { const t = (y - (linea - 0.9)) / 1.4; return c.set('#2f3a22').lerp(new THREE.Color('#587036'), Math.min(1, t * 1.2 + n * 0.25)); }   // le alghe
    const rug = new THREE.Color('#5a3f30').lerp(new THREE.Color('#9a5a30'), Math.max(0, Math.min(1, 0.5 + n)));    // ruggine a macchie
    return rug.lerp(new THREE.Color('#6d6a5e'), Math.max(0, n - 0.45) * 1.4);                      // lamiera grigia dove la ruggine non c'è
  };
  const prof = [[1, 4.4], [0.97, 3.0], [0.86, 1.8], [0.62, 0.5], [0.3, -0.5], [0, -0.9]];   // mezza sezione: [larghezza relativa, quota]
  const pos = [], cl = [], ind = [];
  const rotto = i => i >= 6 && i <= 10;               // le stazioni dove il ponte è sfondato
  for (let i = 0; i < N; i++) {
    const u = i / (N - 1) * 2 - 1, x = u * mezza;
    const taglia = u > 0 ? 1 - Math.pow(u, 2.6) : 1 - Math.pow(-u, 3.4) * 0.6;
    const b = larg * Math.sqrt(Math.max(taglia, 0.02)), sale = 0.9 * u * u;
    for (const lato of [-1, 1]) for (const [w, y0] of prof) {
      const y = y0 + (y0 > 3 ? sale - (rotto(i) ? 1.6 + 0.5 * Math.sin(i * 5.1) : 0) : y0 > 1 ? sale * 0.4 : 0), z = lato * w * b;
      pos.push(x, y, z); const c = colore(x, y, z); cl.push(c.r, c.g, c.b);
    }
  }
  const M = prof.length * 2, anello = (i, k) => i * M + k;   // per ogni stazione: prima il lato -1 (dal ponte alla chiglia), poi il lato +1
  // l'ordine dei punti di una stazione: lato -1 dal ponte alla chiglia (0..5), lato +1 dal ponte alla chiglia (6..11): si cuce chiglia con chiglia
  const giro = [0, 1, 2, 3, 4, 5, 11, 10, 9, 8, 7, 6];
  for (let i = 0; i < N - 1; i++) for (let k = 0; k < M - 1; k++) {
    const a = anello(i, giro[k]), b = anello(i, giro[k + 1]), c = anello(i + 1, giro[k]), d = anello(i + 1, giro[k + 1]);
    ind.push(a, b, c, b, d, c);
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('color', new THREE.Float32BufferAttribute(cl, 3)); g.setIndex(ind);
  const scafo = g.toNonIndexed(); scafo.computeVertexNormals();
  const p = [scafo,
    scatola(L * 0.3, 0.1, 6.2, L * 0.04, 1.3, 0, '#1c1915'),                                    // l'interno scuro dove il ponte è sfondato
    scatola(L * 0.22, 2.2, 6.0, -L * 0.28, 5.6, 0, '#7a7c70', 0.8), scatola(5.0, 3.0, 4.4, -L * 0.27, 8.0, 0, '#6e7064', 0.7),   // sovrastruttura e plancia (a poppa)
    scatola(1.0, 0.5, 5.5, -L * 0.27, 9.6, 0, '#4a4c44'),                                         // il tetto della plancia
    cilindro(1.4, 5.0, -L * 0.18, 7.8, 2.2, '#3f3a36', 1, 10).rotateZ(1.25),                     // il fumaiolo, caduto di traverso
    scatola(0.35, 13, 0.35, -L * 0.1, 8.5, 0, '#4a3a2e').rotateZ(0.5),                           // un albero piegato
  ];
  for (let i = 0; i < 7; i++) {                           // le coste storte del fianco sfondato
    const x = -L * 0.02 + i * L * 0.035;
    p.push(scatola(0.22, 2.4 + caso() * 1.8, 0.22, x, 3.2 + sale0(x, L), (i % 2 ? 1 : -1) * (3.2 + caso()), '#5b3d2e').rotateZ((caso() - 0.5) * 0.6));
  }
  return mergeGeometries(p);
}
const sale0 = (x, L) => 0.9 * (x / (L / 2)) ** 2;

// mondo: il mondo della partita; q: la qualità. Torna un Mesh (o un gruppo vuoto se non c'è costa)
export function creaRelitti(mondo, q = {}) {
  const caso = casuale(1612 * 11 + mondo.seme), punti = puntiCosta(mondo);
  const gruppo = new THREE.Group(); gruppo.name = 'relitti';
  if (punti.length < 40) return gruppo;
  const tanti = q.piante >= 2000 ? 1 : q.piante >= 1000 ? 0.7 : 0.45;
  const nSbarco = Math.round(Math.min(12, Math.max(4, punti.length / 130)) * tanti), nAerei = Math.round(Math.min(9, Math.max(3, punti.length / 180)) * tanti), nNavi = Math.max(1, Math.round(Math.min(3, punti.length / 500) * tanti));
  const pezzi = [], messi = [], elenco = [];
  const m4 = new THREE.Matrix4(), qq = new THREE.Quaternion(), eu = new THREE.Euler(), pos = new THREE.Vector3(), sc = new THREE.Vector3(1, 1, 1);
  const forme = { sbarco: mezzoSbarco(), usa: aereoAbbattuto(false), giap: aereoAbbattuto(true) };
  // un posto sulla costa: distanza d dalla riva (positiva = in acqua), con la quota nell'intervallo, lontano dagli altri e dalle piste
  function posto(dMin, dMax, yMin, yMax, lontano) {
    for (let t = 0; t < 80; t++) {
      const c = punti[Math.floor(caso() * punti.length)], d = dMin + caso() * (dMax - dMin), x = c.x + c.nx * d, z = c.z + c.nz * d, y = quotaSuolo(mondo, x, z);
      if (y < yMin || y > yMax || vicinoPista(mondo, x, z, 40)) continue;
      if (messi.some(([ox, oz, or]) => (x - ox) ** 2 + (z - oz) ** 2 < (or + lontano) ** 2)) continue;
      messi.push([x, z, lontano]);
      return { x, z, y, ang: Math.atan2(c.nx, c.nz) };   // il verso del mare
    }
    return null;
  }
  // geo: la forma; sprofonda: quanto sta sotto il livello della riva; inclina: [beccheggio, rollio] massimi
  function metti(tipo, geo, p, giro, sprofonda, inclina) {
    elenco.push({ tipo, x: p.x, y: p.y, z: p.z });
    eu.set((caso() - 0.5) * inclina[0], 0, (caso() - 0.5) * inclina[1], 'YXZ'); eu.y = giro;
    qq.setFromEuler(eu);
    m4.compose(pos.set(p.x, Math.max(p.y, -0.2) - sprofonda, p.z), qq, sc);
    pezzi.push(geo.clone().applyMatrix4(m4));
  }
  for (let k = 0; k < nSbarco; k++) {   // mezzi da sbarco: in acqua bassa o sulla sabbia, di traverso alla riva o con la prua verso terra
    const p = posto(-8, 14, -1.3, 2.2, 70); if (!p) continue;
    metti('sbarco', forme.sbarco, p, p.ang + Math.PI * (caso() < 0.6 ? 0.5 : 1.5) + (caso() - 0.5) * 0.7, 0.4 + caso() * 0.5, [0.2, 0.25]);
  }
  for (let k = 0; k < nAerei; k++) {    // aerei abbattuti: sulla sabbia o nel basso fondale
    const p = posto(-14, 9, -1.0, 2.6, 90); if (!p) continue;
    metti('aereo', forme[k % 3 === 0 ? 'giap' : 'usa'], p, caso() * 6.28, 0.2 + caso() * 0.4, [0.3, 0.7]);
  }
  for (let k = 0; k < nNavi; k++) {     // carcasse di nave: più al largo, in 1-3 m d'acqua, parallele alla riva
    const p = posto(18, 55, -3.2, -0.6, 160); if (!p) continue;
    const L = 38 + caso() * 22;
    metti('nave', carcassaNave(L, caso), p, p.ang + Math.PI / 2 + (caso() - 0.5) * 0.5, 1.4 + caso() * 0.8, [0.1, 0.12]);
  }
  if (!pezzi.length) return gruppo;
  const g = mergeGeometries(pezzi);
  g.computeVertexNormals();
  const m = new THREE.Mesh(g, new THREE.MeshLambertMaterial({ vertexColors: true, flatShading: true, side: THREE.DoubleSide }));
  m.name = 'relitti'; m.receiveShadow = true; m.userData.senzaOmbra = true; m.userData.quanti = pezzi.length; m.userData.elenco = elenco;   // l'elenco serve alle foto
  return m;
}
