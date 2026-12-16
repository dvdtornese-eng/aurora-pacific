// Aurora Squadron: Pacific 1942 — oltre una certa distanza le mesh fisse non si disegnano (16/12, fluidità sul telefono).
// Gli edifici e i pezzi minuti delle basi sono una mesh per cella (grafica/terra.js, basi.js): da 500 m di quota se ne vedono
// decine, ognuna una chiamata di disegno, anche a 4-5 chilometri dove un hangar è largo due pixel. Qui ogni mesh sparisce quando
// il punto più vicino della sua sfera sta oltre `raggio` metri dalla camera (nebbia e prospettiva aerea lì già li coprono).
import * as THREE from 'three';

export function creaDistanza(gruppi, raggio) {
  const mesh = [];
  for (const g of gruppi) g.traverse(o => {
    if (!o.isMesh || o.isInstancedMesh || o.userData.condiviso || o.userData.senzaDistanza) return;
    if (!o.geometry.boundingSphere) o.geometry.computeBoundingSphere();
    mesh.push([o, o.geometry.boundingSphere]);
  });
  const c = new THREE.Vector3();
  let n = 0;
  return {
    // ogni 8 fotogrammi basta: la camera si muove poco e il passaggio di una cella è lento
    aggiorna(camera) {
      if (n++ % 8) return;
      for (const [m, s] of mesh) { c.copy(s.center).applyMatrix4(m.matrixWorld); m.visible = camera.position.distanceTo(c) - s.radius < raggio; }
    },
    tutte() { for (const [m] of mesh) m.visible = true; },
    quante: () => mesh.length,
  };
}
