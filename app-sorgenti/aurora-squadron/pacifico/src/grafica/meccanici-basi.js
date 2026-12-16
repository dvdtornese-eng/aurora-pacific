// Aurora Squadron: Pacific 1942 — i meccanici attorno agli aerei parcheggiati delle basi (16/12).
//
// Davide (16/12, «swarm»): le basi devono avere gente viva. Soldati e mezzi che girano li fa traffico-basi.js; qui, per ogni
// aereo a terra (fino a un massimo), tre uomini veri (grafica/uomo.js, versione leggera) al lavoro:
//   · uno a sinistra dell'ala e uno a destra, con le braccia avanti, che caricano le bombe dal carrello che sta lì accanto
//     (due bombe su un carrello a quattro ruote, un fusto di carburante);
//   · uno in coda col tubo della benzina che viene da un fusto.
// Quando un aereo nemico (dell'altra squadra, o il giocatore per le basi giapponesi) è entro 900 m dalla base corrono al riparo più vicino (un bunker della pianta,
// altrimenti a 30 m dall'aereo), si fermano abbassati finché il pericolo non è passato da 6 s, poi tornano al lavoro.
// Un aereo distrutto (vivo 0) non ha più meccanici. Solo grafica: niente di questo entra nella partita.
//
// Costo: una sola chiamata di disegno per i meccanici (InstancedMesh, ~260 triangoli l'uno) e una per carrelli, bombe, fusti e
// tubi (geometria unita, in coordinate del mondo). Il movimento delle braccia e delle gambe sta nello shader (uomo.js).
// `?gente=0` li toglie, come per i soldati.

import * as THREE from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';
import { quotaSuolo } from '../sim/mondo.js';
import { piantaBasi } from './basi.js';
import { GIAPPONE } from '../squadre.js';
import { uomoGeometria, materialeUomini } from './uomo.js';

const SPENTO = typeof location !== 'undefined' && new URLSearchParams(location.search).get('gente') === '0';
const RAGGIO_ALLARME = 900, DOPO_ALLARME = 6, CORSA = 7;

const colorato = (g, hex) => {
  const c = new THREE.Color(hex), n = g.attributes.position.count, a = new Float32Array(n * 3);
  for (let i = 0; i < n; i++) { a[i * 3] = c.r; a[i * 3 + 1] = c.g; a[i * 3 + 2] = c.b; }
  g.setAttribute('color', new THREE.BufferAttribute(a, 3)); g.deleteAttribute('uv');
  return g;
};

// un carrello per le bombe, lungo l'asse x, col centro a terra in (0,0,0): pianale, quattro ruote, timone e due bombe
function carrello(giap) {
  const bomba = z => [colorato(new THREE.CylinderGeometry(0.14, 0.14, 0.9, 7).rotateZ(Math.PI / 2).translate(0, 0.62, z), giap ? '#5b5e5a' : '#5d6340'),
    colorato(new THREE.ConeGeometry(0.14, 0.22, 7).rotateZ(-Math.PI / 2).translate(0.56, 0.62, z), giap ? '#5b5e5a' : '#5d6340')];
  const ruota = (x, z) => colorato(new THREE.CylinderGeometry(0.2, 0.2, 0.1, 8).rotateX(Math.PI / 2).translate(x, 0.2, z), '#1c1c1c');
  return [colorato(new THREE.BoxGeometry(1.7, 0.12, 0.9).translate(0, 0.36, 0), '#3b3b34'), ruota(-0.6, 0.5), ruota(-0.6, -0.5), ruota(0.6, 0.5), ruota(0.6, -0.5),
    colorato(new THREE.BoxGeometry(0.9, 0.05, 0.06).translate(1.3, 0.3, 0), '#2a2a26'), ...bomba(-0.2), ...bomba(0.2)];
}
const fusto = (x, z, giap) => [colorato(new THREE.CylinderGeometry(0.28, 0.28, 0.85, 8).translate(x, 0.43, z), giap ? '#6f5a2e' : '#5e6b3a'),
  colorato(new THREE.CylinderGeometry(0.29, 0.29, 0.04, 8).translate(x, 0.74, z), '#303030')];
// il tubo della benzina: una fila di cilindretti scuri da a a b, appoggiati a terra con un po' di onda
function tubo(a, b, y) {
  const out = [], n = 9;
  for (let i = 0; i < n; i++) {
    const t0 = i / n, t1 = (i + 1) / n, ax = a[0] + (b[0] - a[0]) * t0, az = a[1] + (b[1] - a[1]) * t0, bx = a[0] + (b[0] - a[0]) * t1, bz = a[1] + (b[1] - a[1]) * t1;
    const l = Math.hypot(bx - ax, bz - az) + 0.02, g = new THREE.CylinderGeometry(0.045, 0.045, l, 5).rotateZ(Math.PI / 2);
    g.rotateY(-Math.atan2(bz - az, bx - ax)); g.translate((ax + bx) / 2, y(ax, az) + 0.06, (az + bz) / 2 + Math.sin(i * 1.7) * 0.15);
    out.push(colorato(g, '#1f1f1c'));
  }
  return out;
}

// mondo, partita come creaBasi; q: la qualità. Torna un Group con userData.aggiorna(tempo, dt, s)
export function creaMeccanici(mondo, partita, q = {}) {
  const gruppo = new THREE.Group(); gruppo.name = 'meccanici';
  gruppo.userData = { aggiorna() {}, quanti: () => 0 };
  if (SPENTO) return gruppo;
  const P = piantaBasi(mondo, partita);
  const MAX = q.piante >= 2000 ? 24 : q.piante >= 1000 ? 12 : 8;   // aerei seguiti (tre uomini l'uno)
  const suolo = (x, z) => quotaSuolo(mondo, x, z);
  const lavoro = [], fisse = [];
  partita.aTerra.slice(0, MAX).forEach((a, ia) => {
    const giap = a.squadra === GIAPPONE, verso = (ia % 2) ? 1 : -1;
    // il riparo: il bunker più vicino della sua base (entro 220 m), se no 30 m più in là, sempre dalla parte lontana dalla pista
    let rif = null, dm = 220 * 220;
    for (const b of P.bunker) { const d2 = (b.x - a.x) ** 2 + (b.z - a.z) ** 2; if (d2 < dm) { dm = d2; rif = b; } }
    const base = rif ? { x: rif.x, z: rif.z } : { x: a.x + 30, z: a.z + 30 };
    // tre posti: ala sinistra (guarda a destra), ala destra con il carrello, coda col tubo
    const posti = [[-7.4 * verso, 0.8, 0], [7.4 * verso, 0.2, 0], [0.6, 7.4, 1]];
    posti.forEach(([dx, dz, coda], k) => lavoro.push({ a, x0: a.x + dx, z0: a.z + dz, x: a.x + dx, z: a.z + dz, base: { x: base.x + (k - 1) * 1.4, z: base.z + (k % 2) * 1.2 }, fase: ia * 1.3 + k * 2.1, calma: 99, ia, mira: k === 1 ? { x: a.x + 9.6 * verso, z: a.z + 0.2 } : { x: a.x, z: a.z } }));
    // il carrello e il suo fusto, subito oltre il meccanico di destra; il fusto e il tubo alla coda
    const cx = a.x + 9.6 * verso, cz = a.z + 0.2;
    for (const g of carrello(giap)) { g.rotateY(0.2 * ia); g.translate(cx, suolo(cx, cz), cz); fisse.push(g); }
    for (const g of fusto(a.x + 3.2, a.z + 9.4, giap)) { g.translate(0, suolo(a.x + 3.2, a.z + 9.4), 0); fisse.push(g); }
    fisse.push(...tubo([a.x + 3.2, a.z + 9.2], [a.x + 1.1, a.z + 7.6], suolo));
  });
  if (!lavoro.length) return gruppo;
  const uomo = uomoGeometria({ tinta: 1, pantaloni: [0.3, 0.3, 0.24], leggero: true, senzaVolto: true });
  const mat = materialeUomini();
  const im = new THREE.InstancedMesh(uomo, mat, lavoro.length);
  const moto = new THREE.InstancedBufferAttribute(new Float32Array(lavoro.length * 2), 2); uomo.setAttribute('moto', moto);
  const col = new THREE.Color();
  lavoro.forEach((e, i) => im.setColorAt(i, col.set(e.a.squadra === GIAPPONE ? '#8a7f4c' : '#6f7a58').offsetHSL(0, 0, ((i * 37) % 11 - 5) * 0.012)));
  im.frustumCulled = false; im.castShadow = false; gruppo.add(im);
  const statici = new THREE.Mesh(mergeGeometries(fisse), new THREE.MeshLambertMaterial({ vertexColors: true }));
  statici.frustumCulled = false; statici.castShadow = false; gruppo.add(statici);
  const m4 = new THREE.Matrix4(), qq = new THREE.Quaternion(), su = new THREE.Vector3(0, 1, 0), pos = new THREE.Vector3(), esc = new THREE.Vector3();
  const nascosto = new THREE.Matrix4().makeScale(0, 0, 0);
  // c'è un aereo dell'altra squadra, vivo, entro RAGGIO_ALLARME dall'aereo a terra?
  const pericolo = (s, a) => {
    // il giocatore è americano: un pericolo per le basi giapponesi (e basta che sia volo, non fermo sul ponte)
    if (a.squadra === GIAPPONE && s.pos && !s.rulla) { const dx = s.pos[0] - a.x, dz = s.pos[2] - a.z; if (dx * dx + dz * dz < RAGGIO_ALLARME * RAGGIO_ALLARME) return true; }
    for (const l of [s.zeri, s.stormo]) if (l) for (const n of l) {
      if (!n.vivo || n.squadra === a.squadra) continue;
      const dx = n.x - a.x, dz = n.z - a.z;
      if (dx * dx + dz * dz < RAGGIO_ALLARME * RAGGIO_ALLARME) return true;
    }
    return false;
  };
  const allarmi = new Map();
  gruppo.userData = {
    quanti: () => lavoro.length,
    aggiorna(t, dt, s) {
      mat.userData.tempo.value = t;
      dt = Math.min(0.1, Math.max(0, dt || 0));
      if (s && s.aTerra) {
        allarmi.clear();
        for (const e of lavoro) {
          const viva = (s.aTerra[e.ia] || e.a).vivo;
          if (!viva) { e.morto = true; continue; }
          e.morto = false;
          if (!allarmi.has(e.a)) allarmi.set(e.a, pericolo(s, e.a));
          if (allarmi.get(e.a)) e.calma = 0; else e.calma += dt;
        }
      }
      lavoro.forEach((e, i) => {
        if (e.morto) { im.setMatrixAt(i, nascosto); return; }
        const fuga = e.calma < DOPO_ALLARME;
        const tx = fuga ? e.base.x : e.x0, tz = fuga ? e.base.z : e.z0, dx = tx - e.x, dz = tz - e.z, d = Math.hypot(dx, dz);
        let mx = 0, yaw;
        if (d > 0.4) {                          // in marcia: corre se è un allarme, altrimenti cammina
          const v = (fuga ? CORSA : 1.6) * dt, k = Math.min(1, v / d);
          e.x += dx * k; e.z += dz * k; mx = fuga ? 4 : 1; yaw = Math.atan2(-dx, -dz); e.yaw = yaw;
        } else if (fuga) { mx = 0; yaw = e.yaw ?? 0; }        // al riparo: fermo, abbassato
        else { mx = 3; yaw = Math.atan2(e.x - e.mira.x, e.z - e.mira.z); e.yaw = yaw; }   // al lavoro, rivolto all'aereo (o al carrello)
        moto.setXY(i, mx, e.fase);
        const accucciato = fuga && d <= 0.4;
        qq.setFromAxisAngle(su, yaw);
        m4.compose(pos.set(e.x, suolo(e.x, e.z), e.z), qq, esc.set(1, accucciato ? 0.62 : 1, 1));
        im.setMatrixAt(i, m4);
      });
      im.instanceMatrix.needsUpdate = true; moto.needsUpdate = true;
    },
  };
  gruppo.userData.aggiorna(0, 0, null);
  return gruppo;
}
