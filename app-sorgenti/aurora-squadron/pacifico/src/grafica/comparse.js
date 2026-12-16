// Aurora Squadron: Pacific 1942 — le comparse dei filmati (16/12). Solo grafica.
//
// Il personale che il filmato mette in scena: i saluti al pilota sul ponte, chi segnala, chi corre via quando cadono le bombe.
// Sono uomini veri (grafica/uomo.js, leggeri) con il movimento nello shader (`moto`: 0 fermo, 1 cammina, 2 saluta, 3 lavora,
// 4 corre). Una sola chiamata di disegno, al massimo MAX persone. Le posizioni le dà la regia (apertura/regia.js, `comparse`
// nell'inquadratura) a ogni fotogramma: scena.comparse(lista) con { x, y, z, ry, moto, fase, colore, scala }, o null per toglierle.
import * as THREE from 'three';
import { uomoGeometria, materialeUomini } from './uomo.js';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';

const MAX = 10;
export function creaComparse(scena) {
  const mat = materialeUomini();
  const mesh = new THREE.InstancedMesh(uomoGeometria({ tinta: 1, occhialoni: true, leggero: true }), mat, MAX);
  const moto = new THREE.InstancedBufferAttribute(new Float32Array(MAX * 2), 2);
  mesh.geometry.setAttribute('moto', moto);
  mesh.frustumCulled = false; mesh.castShadow = false; mesh.count = 0; mesh.name = 'Comparse';
  mesh.setColorAt(0, new THREE.Color(1, 1, 1));
  scena.add(mesh);
  // la bandierina (sole rosso su bianco, asta di legno) che chi saluta tiene nella mano destra alzata
  const colora = (g, c) => { const n = g.attributes.position.count, col = new Float32Array(n * 3); for (let i = 0; i < n; i++) col.set(c, i * 3); g.setAttribute('color', new THREE.BufferAttribute(col, 3)); g.deleteAttribute('uv'); return g; };
  const bandiera = new THREE.InstancedMesh(mergeGeometries([
    colora(new THREE.BoxGeometry(0.016, 0.62, 0.016).translate(0, 0.22, 0), [0.35, 0.24, 0.14]),
    colora(new THREE.PlaneGeometry(0.4, 0.27).translate(0.2, 0.43, 0), [0.93, 0.93, 0.9]),
    colora(new THREE.CircleGeometry(0.065, 12).translate(0.2, 0.43, 0.003), [0.75, 0.06, 0.08]),
    colora(new THREE.CircleGeometry(0.065, 12).rotateY(Math.PI).translate(0.2, 0.43, -0.003), [0.75, 0.06, 0.08]),
  ]), new THREE.MeshLambertMaterial({ vertexColors: true, side: THREE.DoubleSide }), MAX);
  bandiera.frustumCulled = false; bandiera.castShadow = false; bandiera.count = 0; bandiera.name = 'Bandierine';
  scena.add(bandiera);
  let elenco = [];
  const ob = new THREE.Object3D(), c = new THREE.Color();
  return {
    imposta(lista) {
      const n = lista ? Math.min(MAX, lista.length) : 0;
      mesh.count = n; elenco = lista ? lista.slice(0, n) : [];
      for (let i = 0; i < n; i++) {
        const p = lista[i];
        ob.position.set(p.x, p.y, p.z); ob.rotation.set(0, p.ry, 0); ob.scale.setScalar(p.scala || 1); ob.updateMatrix();
        mesh.setMatrixAt(i, ob.matrix); mesh.setColorAt(i, c.setHex(p.colore ?? 0xffffff));
        moto.setXY(i, p.moto || 0, p.fase || 0);
      }
      if (n) { mesh.instanceMatrix.needsUpdate = true; mesh.instanceColor.needsUpdate = true; moto.needsUpdate = true; }
    },
    aggiorna(tempo) {
      if (mesh.count) mat.userData.tempo.value = tempo;
      // la bandierina segue la mano: stessa formula del braccio alzato nello shader (uomo.js, moto 2: 2,7 + 0,3·sin rad attorno alla spalla destra)
      let k = 0;
      for (const p of elenco) {
        if (!p.bandiera || p.moto !== 2 || k >= MAX) continue;
        const a = 2.7 + 0.3 * Math.sin(tempo * 8 + (p.fase || 0)), ca = Math.cos(a), sa = Math.sin(a), sc = p.scala || 1;
        const hy = 1.385 + ca * -0.6 - sa * -0.055, hz = sa * -0.6 + ca * -0.055;   // la mano, a coordinate dell'uomo
        const cr = Math.cos(p.ry), sr = Math.sin(p.ry), lx = 0.27, lz = hz;           // ruotata attorno a y
        ob.position.set(p.x + (lx * cr + lz * sr) * sc, p.y + hy * sc, p.z + (-lx * sr + lz * cr) * sc);
        ob.rotation.set(0, p.ry + 0.4 * Math.sin(tempo * 6 + (p.fase || 0)), 0.25 * Math.sin(tempo * 8 + (p.fase || 0)));   // l'asta oscilla con il braccio
        ob.scale.setScalar(sc); ob.updateMatrix();
        bandiera.setMatrixAt(k++, ob.matrix);
      }
      bandiera.count = k; if (k) bandiera.instanceMatrix.needsUpdate = true;
    },
  };
}
