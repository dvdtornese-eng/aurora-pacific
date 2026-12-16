// (regole 62) la matrice della portaerei nel mondo: posizione e rotta, più il beccheggio e l'alzata del mare mosso (sim/mondo.js),
// attorno al piano del ponte. Tutto ciò che sta sulla nave (scafo, aerei, personale, luci) si posa con questa
import * as THREE from 'three';
import { PORTAEREI } from '../sim/mondo.js';

const _t = new THREE.Matrix4(), _r = new THREE.Matrix4();
// (16/12) lo sbandamento dopo un siluro (solo grafica, la simulazione non lo sa): uno scossone, poi si piega fino a ~4° verso
// il fianco colpito (lato: +1 o −1 sulla X della nave) e in mezzo minuto si raddrizza (controallagamento)
let colpo = -1e9, fianco = 0;
export function sbanda(lato) { colpo = performance.now(); fianco = lato; }
// radianti, t secondi dopo il colpo (anche per le navi nemiche, nemici3d.js)
export function sbandata(t = (performance.now() - colpo) / 1000, lato = fianco) {
  if (t > 45) return 0;
  return -lato * (0.085 * (1 - Math.exp(-t / 1.2)) * Math.exp(-t / 14) - 0.025 * Math.sin(t * 4) * Math.exp(-t / 1.5));
}
export function posaNave(m) {
  const P = PORTAEREI, Q = P.quota;
  m.makeRotationY(P.psi).setPosition(P.x, 0, P.z);
  _t.makeTranslation(0, Q + P.alza, 0); m.multiply(_t);
  _r.makeRotationX(P.beccheggio); m.multiply(_r);
  _r.makeRotationZ(P.rollio + sbandata()); m.multiply(_r);
  _t.makeTranslation(0, -Q, 0); m.multiply(_t);
  return m;
}
