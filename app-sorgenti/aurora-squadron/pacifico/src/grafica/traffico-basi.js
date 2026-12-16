// Aurora Squadron: Pacific 1942 — soldati che camminano e camion e jeep che girano nelle basi (16/12).
//
// Davide (16/12, «swarm»): le basi devono avere gente e mezzi in movimento. Attenzione, il 2/12 aveva detto «non serve che
// metti gli umani» (erano 24 mila triangoli, vedi basi.js): qui sono omini da ~70 triangoli l'uno, al massimo 60 in tutto
// (la metà sul telefono debole), in una sola chiamata di disegno. Se non piacciono: `?gente=0` nell'indirizzo li toglie.
//
// Solo grafica, decorativi: non sono bersagli e non entrano nella simulazione (i convogli veri sono in sim/nemici.js).
// Nessuno stato: la posizione di ognuno è una funzione del tempo (avanti e indietro lungo un percorso), quindi niente da
// salvare o azzerare a ogni volo. I percorsi sono le strade delle basi (piantaBasi, grafica/basi.js): i soldati sul bordo,
// i mezzi in corsia sull'anello. Ogni fotogramma si riscrivono ~70 matrici: costo trascurabile.

import * as THREE from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';
import { quotaSuolo } from '../sim/mondo.js';
import { piantaBasi } from './basi.js';
import { GIAPPONE } from '../squadre.js';

const SPENTO = typeof location !== 'undefined' && new URLSearchParams(location.search).get('gente') === '0';

function casuale(seme) {
  let a = seme >>> 0;
  return () => { a = (a + 0x6D2B79F5) >>> 0; let t = a; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
}
const caja = (w, h, d, x, y, z, hex) => {
  const g = new THREE.BoxGeometry(w, h, d).translate(x, y, z), c = new THREE.Color(hex), n = g.attributes.position.count, a = new Float32Array(n * 3);
  for (let i = 0; i < n; i++) { a[i * 3] = c.r; a[i * 3 + 1] = c.g; a[i * 3 + 2] = c.b; }
  g.setAttribute('color', new THREE.BufferAttribute(a, 3)); g.deleteAttribute('uv');
  return g;
};
const ruota = (x, z) => { const g = new THREE.CylinderGeometry(0.45, 0.45, 0.35, 8).rotateX(Math.PI / 2).translate(x, 0.45, z), n = g.attributes.position.count, a = new Float32Array(n * 3).fill(0.09); g.setAttribute('color', new THREE.BufferAttribute(a, 3)); g.deleteAttribute('uv'); return g; };

// il soldato (guarda +x): gambe, giubba, testa, elmetto e fucile a tracolla; il colore della giubba lo dà l'istanza
const soldato = () => mergeGeometries([
  caja(0.2, 0.8, 0.2, 0, 0.4, -0.13, '#4a4a3a'), caja(0.2, 0.8, 0.2, 0, 0.4, 0.13, '#4a4a3a'),
  caja(0.28, 0.62, 0.46, 0, 1.1, 0, '#ffffff'), caja(0.22, 0.22, 0.22, 0, 1.55, 0, '#c8a07c'), caja(0.28, 0.1, 0.3, 0, 1.7, 0, '#55583f'),
  caja(0.9, 0.06, 0.06, 0.1, 1.05, 0.26, '#2a2622'),
]);
const camion = () => mergeGeometries([
  caja(4.8, 0.7, 2.2, 0, 0.95, 0, '#3f4332'), caja(1.5, 1.3, 2.1, 1.65, 1.95, 0, '#ffffff'), caja(3.1, 1.5, 2.1, -0.75, 2.05, 0, '#6a6a4c'),
  caja(0.05, 0.5, 1.6, 2.42, 2.2, 0, '#26333a'), ruota(1.5, 1.1), ruota(1.5, -1.1), ruota(-1.5, 1.1), ruota(-1.5, -1.1),
]);
const jeep = () => mergeGeometries([
  caja(3.2, 0.7, 1.6, 0, 0.8, 0, '#ffffff'), caja(1.0, 0.5, 1.5, 1.0, 1.4, 0, '#ffffff'), caja(0.05, 0.7, 1.3, 0.55, 1.75, 0, '#26333a'),
  caja(0.5, 0.5, 1.4, -1.1, 1.3, 0, '#3a3d2e'), ruota(1.05, 0.8), ruota(1.05, -0.8), ruota(-1.05, 0.8), ruota(-1.05, -0.8),
]);

// un percorso a tratti: [[x, z]…] con le lunghezze cumulate; dà il punto e la direzione a distanza d (tenendo il bordo di lato)
function percorso(punti, chiuso) {
  const p = chiuso ? [...punti, punti[0]] : punti, cum = [0];
  for (let i = 1; i < p.length; i++) cum.push(cum[i - 1] + Math.hypot(p[i][0] - p[i - 1][0], p[i][1] - p[i - 1][1]));
  const L = cum[cum.length - 1];
  return {
    L,
    a(d, lato, out) {
      let i = 1; while (i < cum.length - 1 && cum[i] < d) i++;
      const [ax, az] = p[i - 1], [bx, bz] = p[i], l = Math.hypot(bx - ax, bz - az) || 1, t = Math.max(0, Math.min(1, (d - cum[i - 1]) / l));
      const dx = (bx - ax) / l, dz = (bz - az) / l;
      out.x = ax + (bx - ax) * t - dz * lato; out.z = az + (bz - az) * t + dx * lato; out.dx = dx; out.dz = dz;
    },
  };
}

// mondo, partita come creaBasi; q: la qualità. Torna un Group con userData.aggiorna(tempo)
export function creaTraffico(mondo, partita, q = {}) {
  const gruppo = new THREE.Group(); gruppo.name = 'traffico';
  const aggiorna0 = { aggiorna() {} };
  if (SPENTO) { gruppo.userData = aggiorna0; return gruppo; }
  const P = piantaBasi(mondo, partita), caso = casuale(1612 * 3 + mondo.seme);
  const tanti = q.piante >= 2000 ? 1 : q.piante >= 1000 ? 0.75 : 0.5;
  const soldati = [], mezzi = [];
  for (const s of P.strade) {
    const lungo = percorso(s.punti, false);
    if (s.largo >= 7) {                                        // l'anello: tre soldati sul bordo e due mezzi in corsia, per base
      const chiuso = percorso(s.punti.slice(0, -1), true);
      for (let k = 0; k < Math.round(3 * tanti) + 1; k++) soldati.push({ p: chiuso, v: 1.2 + caso() * 0.5, o: caso() * chiuso.L * 2, lato: 5 + caso() * 1.5, sq: s.sq, giro: true });
      for (let k = 0; k < 2; k++) mezzi.push({ p: chiuso, v: 6 + caso() * 3, o: (k + caso() * 0.4) * chiuso.L / 2, lato: 2.6, sq: s.sq, tipo: k % 2, giro: true });
    } else if (lungo.L > 30) {                                 // un raccordo: uno o due soldati che vanno e vengono
      for (let k = 0; k < (caso() < 0.5 ? 2 : 1); k++) soldati.push({ p: lungo, v: 1.1 + caso() * 0.5, o: caso() * lungo.L * 2, lato: 3.4 + caso(), sq: s.sq, giro: false });
    }
  }
  const MAXS = q.piante >= 2000 ? 60 : q.piante >= 1000 ? 45 : 30;
  soldati.length = Math.min(soldati.length, MAXS);
  const mat = new THREE.MeshLambertMaterial({ vertexColors: true });
  const fatte = (geo, lista) => {
    if (!lista.length) return null;
    const im = new THREE.InstancedMesh(geo, mat, lista.length);
    im.instanceColor = new THREE.InstancedBufferAttribute(new Float32Array(lista.length * 3).fill(1), 3);
    lista.forEach((e, i) => im.setColorAt(i, new THREE.Color(e.sq === GIAPPONE ? '#8a7f4c' : '#76804f').offsetHSL(0, 0, (caso() - 0.5) * 0.08)));
    im.frustumCulled = false; im.userData.senzaOmbra = false; gruppo.add(im);
    return im;
  };
  const imS = fatte(soldato(), soldati);
  const camioni = mezzi.filter(m => m.tipo === 0), jeeps = mezzi.filter(m => m.tipo === 1);
  const imC = fatte(camion(), camioni), imJ = fatte(jeep(), jeeps);
  // i mezzi: tinta propria (il verde di sempre per gli americani, sabbia scura per i giapponesi)
  for (const [im, l] of [[imC, camioni], [imJ, jeeps]]) if (im) l.forEach((e, i) => im.setColorAt(i, new THREE.Color(e.sq === GIAPPONE ? '#9b9262' : '#9aa377')));
  const m4 = new THREE.Matrix4(), qq = new THREE.Quaternion(), su = new THREE.Vector3(0, 1, 0), pos = new THREE.Vector3(), esc = new THREE.Vector3(1, 1, 1), o = { x: 0, z: 0, dx: 1, dz: 0 };
  // il ping-pong: avanti e indietro lungo il percorso (due volte la lunghezza per il giro completo)
  const lungo = (e, t) => { const d = (e.o + t * e.v) % (e.p.L * 2); return d > e.p.L ? e.p.L * 2 - d : d; };
  const posa = (im, i, e, t, passo, alzo, scala) => {
    const d = e.giro ? (e.o + t * e.v) % e.p.L : lungo(e, t);
    const verso = e.giro ? 1 : ((e.o + t * e.v) % (e.p.L * 2) > e.p.L ? -1 : 1);
    e.p.a(d, e.lato * (e.giro || verso > 0 ? 1 : -1), o);
    const y = quotaSuolo(mondo, o.x, o.z) + alzo + (passo ? Math.abs(Math.sin(t * e.v * 3.4 + e.o)) * 0.06 : 0);
    qq.setFromAxisAngle(su, -Math.atan2(o.dz * verso, o.dx * verso));
    m4.compose(pos.set(o.x, y, o.z), qq, esc.set(scala, scala, scala));
    im.setMatrixAt(i, m4);
  };
  gruppo.userData = {
    quanti: () => ({ soldati: soldati.length, camion: camioni.length, jeep: jeeps.length }),
    aggiorna(t) {
      if (imS) { soldati.forEach((e, i) => posa(imS, i, e, t, true, 0, 1)); imS.instanceMatrix.needsUpdate = true; }
      if (imC) { camioni.forEach((e, i) => posa(imC, i, e, t, false, 0, 1)); imC.instanceMatrix.needsUpdate = true; }
      if (imJ) { jeeps.forEach((e, i) => posa(imJ, i, e, t, false, 0, 1)); imJ.instanceMatrix.needsUpdate = true; }
    },
  };
  gruppo.userData.aggiorna(0);
  return gruppo;
}
