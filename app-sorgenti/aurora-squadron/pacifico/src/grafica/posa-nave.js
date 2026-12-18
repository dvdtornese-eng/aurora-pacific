// (regole 130) la matrice della portaerei nel mondo: posizione e rotta, più il beccheggio e l'alzata del mare mosso (sim/mondo.js),
// attorno al piano del ponte. Tutto ciò che sta sulla nave (scafo, aerei, personale, luci, cavi) si posa con questa; le navi di scorta no
// (stanno a centinaia di metri: un beccheggio di 1,7° le alzerebbe di 14 m), seguono solo posizione e rotta (posaRotta).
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
// solo posizione e rotta (senza il mare mosso): per ciò che accompagna la portaerei ma ha il suo scafo, come la scorta
export function posaRotta(m) { return m.makeRotationY(PORTAEREI.psi).setPosition(PORTAEREI.x, 0, PORTAEREI.z); }
