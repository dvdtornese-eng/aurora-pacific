// (regole 62) la matrice della portaerei nel mondo: posizione e rotta, più il beccheggio e l'alzata del mare mosso (sim/mondo.js),
// attorno al piano del ponte. Tutto ciò che sta sulla nave (scafo, aerei, personale, luci) si posa con questa
import * as THREE from 'three';
import { PORTAEREI } from '../sim/mondo.js';

const _t = new THREE.Matrix4(), _r = new THREE.Matrix4();
export function posaNave(m) {
  const P = PORTAEREI, Q = P.quota;
  m.makeRotationY(P.psi).setPosition(P.x, 0, P.z);
  _t.makeTranslation(0, Q + P.alza, 0); m.multiply(_t);
  _r.makeRotationX(P.beccheggio); m.multiply(_r);
  _r.makeRotationZ(P.rollio); m.multiply(_r);
  _t.makeTranslation(0, -Q, 0); m.multiply(_t);
  return m;
}
