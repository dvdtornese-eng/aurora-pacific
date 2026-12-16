// Aurora Squadron: Pacific 1942 — le comparse dei filmati (16/12). Solo grafica.
//
// Il personale che il filmato mette in scena: i saluti al pilota sul ponte, chi segnala, chi corre via quando cadono le bombe.
// Sono uomini veri (grafica/uomo.js, leggeri) con il movimento nello shader (`moto`: 0 fermo, 1 cammina, 2 saluta, 3 lavora,
// 4 corre). Una sola chiamata di disegno, al massimo MAX persone. Le posizioni le dà la regia (apertura/regia.js, `comparse`
// nell'inquadratura) a ogni fotogramma: scena.comparse(lista) con { x, y, z, ry, moto, fase, colore, scala }, o null per toglierle.
import * as THREE from 'three';
import { uomoGeometria, materialeUomini } from './uomo.js';

const MAX = 10;
export function creaComparse(scena) {
  const mat = materialeUomini();
  const mesh = new THREE.InstancedMesh(uomoGeometria({ tinta: 1, occhialoni: true, leggero: true }), mat, MAX);
  const moto = new THREE.InstancedBufferAttribute(new Float32Array(MAX * 2), 2);
  mesh.geometry.setAttribute('moto', moto);
  mesh.frustumCulled = false; mesh.castShadow = false; mesh.count = 0; mesh.name = 'Comparse';
  mesh.setColorAt(0, new THREE.Color(1, 1, 1));
  scena.add(mesh);
  const ob = new THREE.Object3D(), c = new THREE.Color();
  return {
    imposta(lista) {
      const n = lista ? Math.min(MAX, lista.length) : 0;
      mesh.count = n;
      for (let i = 0; i < n; i++) {
        const p = lista[i];
        ob.position.set(p.x, p.y, p.z); ob.rotation.set(0, p.ry, 0); ob.scale.setScalar(p.scala || 1); ob.updateMatrix();
        mesh.setMatrixAt(i, ob.matrix); mesh.setColorAt(i, c.setHex(p.colore ?? 0xffffff));
        moto.setXY(i, p.moto || 0, p.fase || 0);
      }
      if (n) { mesh.instanceMatrix.needsUpdate = true; mesh.instanceColor.needsUpdate = true; moto.needsUpdate = true; }
    },
    aggiorna(tempo) { if (mesh.count) mat.userData.tempo.value = tempo; },
  };
}
