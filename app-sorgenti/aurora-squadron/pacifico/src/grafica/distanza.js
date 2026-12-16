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

// Mesh a istanze o a punti sparsi (traffico, vita delle basi): si disegnano solo se almeno un loro punto sta entro `raggio`.
// `punti()` torna un array piatto [x,y,z,...]; ogni 8 fotogrammi.
export function creaDistanzaPunti(lista, raggio) {   // lista: [mesh, punti, raggio?]
  let n = 0;
  return {
    aggiorna(camera) {
      if (n++ % 8) return;
      const c = camera.position;
      for (const [m, punti, rag = raggio] of lista) {
        const r2 = rag * rag, a = punti(), passo = a.passo || 3, o = a.inizio || 0;
        let vicino = false;
        for (let i = o; i + 2 < a.length; i += passo) { const dx = a[i] - c.x, dy = a[i + 1] - c.y, dz = a[i + 2] - c.z; if (dx * dx + dy * dy + dz * dz < r2) { vicino = true; break; } }
        m.visible = vicino && m.userData.acceso !== false;
      }
    },
  };
}
