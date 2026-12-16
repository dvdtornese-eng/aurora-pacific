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
// carcassa di nave (40-60 m): scafo di lamiera arrugginita arenato, il fianco rotto con le coste a vista, mezza plancia e un fumaiolo
function carcassaNave(L) {
  const p = [
    scatola(L * 0.5, 4.2, 9.5, -L * 0.25, 2.1, 0, '#5a3f30'), scatola(L * 0.3, 3.0, 9.2, L * 0.15, 1.5, 0.2, '#4f382b'),   // lo scafo in tre sezioni, spezzato a metà
    scatola(L * 0.16, 3.6, 8.2, L * 0.38, 1.8, -0.3, '#5f4231'),
    col(new THREE.ConeGeometry(4.3, 9, 4).rotateY(Math.PI / 4).scale(1, 1, 1).rotateZ(-Math.PI / 2).translate(L * 0.46 + 4.5, 1.5, 0), '#574034'),   // la prua a punta
    scatola(L * 0.3, 2.2, 6.5, -L * 0.12, 5.3, 0, '#737568', 0.75), scatola(5.0, 3.0, 4.6, -L * 0.1, 7.7, 0, '#6e7064', 0.7),   // sovrastruttura e plancia
    cilindro(1.5, 5.0, -L * 0.22, 8.0, 0, '#3f3a36', 1, 10).rotateZ(1.2),                                      // il fumaiolo, caduto di traverso
    scatola(L * 0.4, 0.12, 2.2, -L * 0.2, 4.25, 2.5, '#8a4f2e'), scatola(L * 0.25, 0.12, 1.6, L * 0.1, 3.1, -2.0, '#7b4a2e'),   // chiazze di ruggine sul ponte
  ];
  for (let i = 0; i < 9; i++) p.push(scatola(0.25, 3.6 + (i % 3) * 0.6, 0.25, -L * 0.42 + i * L * 0.09, 4.6 + (i % 2) * 0.3, 4.9, '#5b3d2e'));   // le coste
  return mergeGeometries(p);
}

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
    metti('nave', carcassaNave(L), p, p.ang + Math.PI / 2 + (caso() - 0.5) * 0.5, 1.4 + caso() * 0.8, [0.1, 0.12]);
  }
  if (!pezzi.length) return gruppo;
  const g = mergeGeometries(pezzi);
  g.computeVertexNormals();
  const m = new THREE.Mesh(g, new THREE.MeshLambertMaterial({ vertexColors: true, flatShading: true }));
  m.name = 'relitti'; m.receiveShadow = true; m.userData.senzaOmbra = true; m.userData.quanti = pezzi.length; m.userData.elenco = elenco;   // l'elenco serve alle foto
  return m;
}
