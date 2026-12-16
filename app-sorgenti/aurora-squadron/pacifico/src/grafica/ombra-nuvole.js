// Aurora Squadron: Pacific 1942 — l'ombra dei cumuli sul suolo delle isole (16/12, solo grafica). Il mare la legge già da sé
// (mare.js, userData.ombre); qui la stessa mappa (nuvole.js, ombreSulMare: 512 punti su 24 km) la leggono il suolo (terra.js) e
// i rilievi (rilievi.js). Le uniform sono UN oggetto condiviso (per riferimento): quando le nuvole arrivano scena.js vi mette la
// mappa vera, il meteo vi mette la forza (col sole coperto sparisce), e tutti i materiali che l'hanno la vedono cambiare.
//   regola: dal punto del suolo si risale verso il sole fino alla quota dei cumuli (QUOTA_CUMULI, la stessa del mare) e si
//   legge la mappa lì; sopra quella quota (aerei, cime oltre i cumuli) niente ombra; sfuma negli ultimi 120 m.
import * as THREE from 'three';

export const QUOTA_CUMULI = 500;
const vuota = new THREE.DataTexture(new Uint8Array(1), 1, 1, THREE.RedFormat); vuota.needsUpdate = true;
export const OMBRA = {
  ombraNuv: { value: vuota }, riqOmbra: { value: new THREE.Vector3(0, 0, 1) }, soleOmbra: { value: new THREE.Vector3(0, 1, 0) }, forzaOmbra: { value: 0 },
};
export const OMBRA_DICHIARA = 'uniform sampler2D ombraNuv; uniform vec3 riqOmbra, soleOmbra; uniform float forzaOmbra;';
// il pezzo di shader: wp = posizione nel mondo (vec3); scurisce outgoingLight (i Lambert di three)
export const ombraCodice = wp => `{
  vec2 uvO = (${wp}.xz + soleOmbra.xz * (max(${QUOTA_CUMULI}.0 - ${wp}.y, 0.0) / max(soleOmbra.y, 0.25)) - riqOmbra.xy) / riqOmbra.z + 0.5;
  float omN = texture2D(ombraNuv, uvO).r * forzaOmbra * (1.0 - smoothstep(${QUOTA_CUMULI - 120}.0, ${QUOTA_CUMULI}.0, ${wp}.y));
  outgoingLight *= 1.0 - 0.36 * omN;
}
#include <opaque_fragment>`;
export function applicaOmbra(s, wp) {
  Object.assign(s.uniforms, OMBRA);
  s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\n' + OMBRA_DICHIARA).replace('#include <opaque_fragment>', ombraCodice(wp));
}
