// Aurora Squadron: Pacific 1942 — scogli e massi sulla riva (16/12). Davide/coordinatore: «rocce e scogli sulla riva».
//
// Lungo ogni costa (punti di grafica/risacca.js) qualche scoglio mezzo nell'acqua e qualche masso sulla sabbia, a gruppi
// (rumore lento), grandi da 0,5 a 3 m. Una sola chiamata di disegno (InstancedMesh), forma da 20 facce schiacciata e
// storta, colore per tipo di isola: corallo chiaro negli atolli, roccia lavica scura sul vulcano e nella giungla.
// Sul telefono debole la metà. Solo grafica, niente si urta.

import * as THREE from 'three';
import { quotaSuolo } from '../sim/mondo.js';
import { puntiCosta } from './risacca.js';

function casuale(seme) {
  let a = seme >>> 0;
  return () => { a = (a + 0x6D2B79F5) >>> 0; let t = a; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
}

export function creaScogli(mondo, q = {}) {
  const caso = casuale(1612 * 7 + mondo.seme);
  const tanti = q.piante >= 2000 ? 1 : q.piante >= 1000 ? 0.7 : 0.45;
  const MAX = Math.floor(420 * tanti);
  const g = new THREE.IcosahedronGeometry(1, 0), p = g.attributes.position;
  for (let i = 0; i < p.count; i++) {   // ogni vertice un po' spostato (a facce piatte, le facce restano separate: va bene per una roccia)
    const k = 1 + Math.sin(i * 7.3) * 0.18 + Math.sin(i * 3.1) * 0.12;
    p.setXYZ(i, p.getX(i) * k, Math.max(p.getY(i), -0.35) * k * 0.7, p.getZ(i) * k);
  }
  g.computeVertexNormals();
  const mat = new THREE.MeshLambertMaterial({ flatShading: true });
  const im = new THREE.InstancedMesh(g, mat, MAX);
  const m4 = new THREE.Matrix4(), qq = new THREE.Quaternion(), su = new THREE.Vector3(0, 1, 0), pos = new THREE.Vector3(), sc = new THREE.Vector3(), col = new THREE.Color();
  const tipoDi = (x, z) => {   // l'isola più vicina dentro il suo riquadro: corallo o roccia scura
    const i = mondo.isole.find(i => i.box && x >= i.box.x0 && x <= i.box.x1 && z >= i.box.z0 && z <= i.box.z1);
    return i && ((i.nemica && !i.corallo) || i.giungla) ? 'lava' : 'corallo';
  };
  let n = 0;
  for (const c of puntiCosta(mondo)) {
    if (n >= MAX) break;
    // a gruppi: dove il rumore lento è alto, uno scoglio ogni 2-3 punti; altrove raro
    const gruppo = 0.5 + 0.5 * Math.sin(c.x * 0.013 + Math.cos(c.z * 0.009) * 2.1);
    if (caso() > 0.04 + gruppo * gruppo * 0.28) continue;
    const dentro = caso() < 0.65, d = dentro ? 2 + caso() * 9 : -1 - caso() * 5;   // in acqua (verso il largo) o sulla sabbia
    const x = c.x + c.nx * d + (caso() - 0.5) * 6, z = c.z + c.nz * d + (caso() - 0.5) * 6;
    const y = quotaSuolo(mondo, x, z);
    if (y < -1.4 || y > 4) continue;
    const r = 0.5 + Math.pow(caso(), 2.2) * 2.6;
    qq.setFromAxisAngle(su, caso() * 6.28);
    m4.compose(pos.set(x, Math.max(y, -0.3) + r * 0.12, z), qq, sc.set(r * (1 + caso() * 0.6), r * (0.55 + caso() * 0.5), r * (1 + caso() * 0.5)));
    im.setMatrixAt(n, m4);
    const lava = tipoDi(x, z) === 'lava', v = 0.85 + caso() * 0.3;
    im.setColorAt(n, col.set(lava ? '#4b463f' : '#cbc3ac').multiplyScalar(v));
    n++;
  }
  im.count = n;
  im.instanceMatrix.needsUpdate = true; if (im.instanceColor) im.instanceColor.needsUpdate = true;
  im.name = 'scogli'; im.receiveShadow = true; im.userData.senzaOmbra = true; im.userData.quanti = n;
  im.computeBoundingSphere();
  return im;
}
