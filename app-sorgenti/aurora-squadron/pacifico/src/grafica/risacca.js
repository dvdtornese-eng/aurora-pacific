// Aurora Squadron: Pacific 1942 — la risacca sulle rive delle isole (16/12). Davide: «spiagge con risacca».
//
// Prima la riva era una linea netta tra sabbia e acqua. Ora lungo ogni costa corre un nastro (una sola chiamata di
// disegno): sabbia bagnata più scura che avanza e si ritira, e l'onda di schiuma che sale sulla spiaggia, si apre in
// merletto e si scioglie, ognuna con la sua fase (la costa non respira a tempo). Non sono puntini: è un nastro continuo,
// come le scie (grafica/nastri.js).
//
// Come si costruisce (una volta per mondo): si cerca la linea dove il suolo passa per quota zero (marching squares su una
// griglia di 12 m dentro il riquadro di ogni isola), per ogni tratto si calcola da che parte sta il mare (il gradiente
// della quota) e si stende una fascia: 30% a terra, 70% in mare. Solo grafica: niente entra nella partita.
// Costo: ~1500 triangoli per Eastern Island, un solo materiale, niente texture (il merletto è rumore in codice).
// Da lontano (oltre 3,5 km) sfuma e sparisce; il vento è lo stesso delle piante (VENTO.tempo di grafica/foglie.js).

import * as THREE from 'three';
import { quotaSuolo } from '../sim/mondo.js';
import { VENTO } from './foglie.js';

const PASSO = 12;        // m, la griglia dove si cerca la costa
const LARGO = 16;        // m, la fascia (30% a terra, 70% in mare)
const QUOTA_ACQUA = 0.1; // la fascia sta appena sopra il mare

const VS = /* glsl */`
attribute float traverso;   // 0 = dentro terra, 1 = al largo
attribute float fase;       // fase propria del tratto di costa (0-1)
varying float vT; varying float vF; varying vec3 vW; varying float vD;
void main() {
  vT = traverso; vF = fase;
  vec4 w = modelMatrix * vec4(position, 1.0);
  vW = w.xyz;
  vec4 mv = viewMatrix * w;
  vD = -mv.z;
  gl_Position = projectionMatrix * mv;
}`;
const FS = /* glsl */`
uniform float tempo; uniform float sole;
varying float vT; varying float vF; varying vec3 vW; varying float vD;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float rumore(vec2 p) {
  vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
  return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void main() {
  // da lontano sfuma (e comunque non si vedrebbe: la foschia se la mangia)
  float lontano = 1.0 - smoothstep(1800.0, 3600.0, vD);
  if (lontano <= 0.0) discard;
  float ciclo = fract(tempo * 0.105 + vF);          // l'onda: nasce al largo (0) e muore sulla sabbia (1)
  float sale = smoothstep(0.0, 0.8, ciclo);
  float fronte = mix(0.95, 0.30, sale);              // dove sta il fronte dell'onda (coordinata traversa)
  float merletto = rumore(vW.xz * 0.42 + vec2(tempo * 0.15, 0.0));
  float fine = rumore(vW.xz * 1.7);
  // la schiuma: la testa dell'onda (sottile, col merletto) e la coda che si scioglie dietro, verso il largo
  float dietro = vT - fronte;                        // > 0 = verso il largo rispetto al fronte
  float testa = smoothstep(0.07, 0.0, abs(dietro)) * (1.0 - ciclo * 0.5);
  float coda = smoothstep(0.0, 0.05, dietro) * smoothstep(0.30, 0.0, dietro) * (1.0 - ciclo) * 0.6;
  float schiuma = (testa + coda) * smoothstep(0.28, 0.72, merletto * 0.7 + fine * 0.5);
  // il filo d'acqua sul bordo: schiuma sottile sempre, dove l'acqua lecca la sabbia
  float riva = smoothstep(0.08, 0.0, abs(vT - 0.30)) * (0.35 + 0.4 * merletto);
  float bordo = smoothstep(0.0, 0.10, vT) * smoothstep(1.0, 0.85, vT);
  float a = clamp(max(schiuma, riva) * bordo, 0.0, 1.0);
  vec3 col = vec3(1.0, 0.99, 0.96) * mix(0.8, 1.0, sole);
  float alfa = a * 0.95 * lontano;
  gl_FragColor = vec4(col, alfa);
}`;

// una isola: cerca i tratti di costa nel suo riquadro
function costa(mondo, box, fuori) {
  const x0 = Math.floor((box.x0 - 40) / PASSO) * PASSO, z0 = Math.floor((box.z0 - 40) / PASSO) * PASSO;
  const nx = Math.ceil((box.x1 + 40 - x0) / PASSO) + 1, nz = Math.ceil((box.z1 + 40 - z0) / PASSO) + 1;
  const h = new Float32Array(nx * nz);
  for (let j = 0; j < nz; j++) for (let i = 0; i < nx; i++) h[j * nx + i] = quotaSuolo(mondo, x0 + i * PASSO, z0 + j * PASSO);
  const pt = (i, j, i2, j2) => {           // il punto dove la quota passa per zero tra due angoli
    const a = h[j * nx + i], b = h[j2 * nx + i2], t = a / (a - b);
    return [x0 + (i + (i2 - i) * t) * PASSO, z0 + (j + (j2 - j) * t) * PASSO];
  };
  for (let j = 0; j < nz - 1; j++) for (let i = 0; i < nx - 1; i++) {
    const c = [h[j * nx + i], h[j * nx + i + 1], h[(j + 1) * nx + i + 1], h[(j + 1) * nx + i]];   // angoli in senso orario
    const s = c.map(v => v > 0);
    if (s[0] === s[1] && s[1] === s[2] && s[2] === s[3]) continue;
    // i bordi che il cambio di segno attraversa
    const bordi = [];
    if (s[0] !== s[1]) bordi.push(pt(i, j, i + 1, j));
    if (s[1] !== s[2]) bordi.push(pt(i + 1, j, i + 1, j + 1));
    if (s[2] !== s[3]) bordi.push(pt(i + 1, j + 1, i, j + 1));
    if (s[3] !== s[0]) bordi.push(pt(i, j + 1, i, j));
    for (let k = 0; k + 1 < bordi.length; k += 2) fuori.push([bordi[k], bordi[k + 1]]);
  }
}

// i tratti di costa di un mondo, cercati una volta sola (li usano anche gli scogli e le palme sulla riva)
const _tratti = new WeakMap();
export function trattiCosta(mondo) {
  let t = _tratti.get(mondo);
  if (!t) { t = []; for (const isola of mondo.isole) if (isola.box) costa(mondo, isola.box, t); _tratti.set(mondo, t); }
  return t;
}
// punti di costa con il verso del mare: [{ x, z, nx, nz }], uno ogni ~12 m (nx, nz = unitario verso il largo)
const _punti = new WeakMap();
export function puntiCosta(mondo) {
  let r = _punti.get(mondo);
  if (r) return r;
  r = trattiCosta(mondo).map(([[ax, az], [bx, bz]]) => {
    const x = (ax + bx) / 2, z = (az + bz) / 2, e = 3;
    const gx = quotaSuolo(mondo, x + e, z) - quotaSuolo(mondo, x - e, z), gz = quotaSuolo(mondo, x, z + e) - quotaSuolo(mondo, x, z - e), l = Math.hypot(gx, gz) || 1;
    return { x, z, nx: -gx / l, nz: -gz / l };
  });
  _punti.set(mondo, r);
  return r;
}

// mondo: il mondo della partita. Torna un Mesh con userData.aggiorna(tempo)
export function creaRisacca(mondo) {
  const tratti = trattiCosta(mondo);
  const gradiente = (x, z) => {
    const e = 3, gx = quotaSuolo(mondo, x + e, z) - quotaSuolo(mondo, x - e, z), gz = quotaSuolo(mondo, x, z + e) - quotaSuolo(mondo, x, z - e);
    const l = Math.hypot(gx, gz) || 1;
    return [-gx / l, -gz / l];             // verso il mare: dove la quota scende
  };
  const pos = [], tra = [], fas = [], ind = [];
  // la fase la dà un rumore lento sulla costa: tratti vicini quasi a tempo, lontani no
  const faseDi = (x, z) => { const a = Math.sin(x * 0.0071 + 1.7) * 43.13 + Math.cos(z * 0.0093 - 0.4) * 37.9; return a - Math.floor(a); };
  for (const [[ax, az], [bx, bz]] of tratti) {
    const base = pos.length / 3;
    for (const [x, z] of [[ax, az], [bx, bz]]) {
      const [nx, nz] = gradiente(x, z);          // il verso del mare in questo punto (così il nastro non si spezza tra un tratto e l'altro)
      for (const t of [0, 0.3, 1]) {
        const X = x + nx * ((t - 0.3) * LARGO), Z = z + nz * ((t - 0.3) * LARGO);
        pos.push(X, Math.max(quotaSuolo(mondo, X, Z), 0) + QUOTA_ACQUA + (t === 0 ? 0.05 : 0), Z); tra.push(t); fas.push(faseDi(x, z));
      }
    }
    ind.push(base, base + 3, base + 1, base + 1, base + 3, base + 4, base + 1, base + 4, base + 2, base + 2, base + 4, base + 5);
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setAttribute('traverso', new THREE.Float32BufferAttribute(tra, 1));
  g.setAttribute('fase', new THREE.Float32BufferAttribute(fas, 1));
  g.setIndex(ind);
  const sole = { value: 1 };
  const mat = new THREE.ShaderMaterial({
    vertexShader: VS, fragmentShader: FS, transparent: true, depthWrite: false, side: THREE.DoubleSide,
    polygonOffset: true, polygonOffsetFactor: -3, polygonOffsetUnits: -3,
    uniforms: { tempo: VENTO.tempo, sole },
  });
  const m = new THREE.Mesh(g, mat);
  m.name = 'risacca'; m.frustumCulled = false; m.renderOrder = 2; m.userData.senzaOmbra = true;
  m.userData.tratti = tratti.length;
  m.userData.sole = v => { sole.value = v; };       // 0 notte … 1 giorno
  return m;
}
