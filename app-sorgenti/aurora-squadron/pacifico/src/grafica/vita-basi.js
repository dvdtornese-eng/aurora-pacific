// Aurora Squadron: Pacific 1942 — vita nelle basi: bandiere che sventolano, fumo dalle cucine e dalle baracche, riflettori di notte (16/12).
//
// Tutto in UNA sola chiamata di disegno (un Mesh unito, fuori dal gruppo `basi` perché il ritaglio non lo riordini) e senza stato:
// ogni vertice porta il suo tipo e la sua fase, e il movimento lo fa il vertex shader dal tempo e dal vento (VENTO, come le foglie).
//   - bandiere: palo + telo a quadretti (sole rosso per il Giappone, righe e riquadro blu per gli Stati Uniti) che ondeggia verso
//     dove soffia il vento; sulle torri di controllo e vicino alla baracca grande di ogni base;
//   - fumo: colonne a due piani incrociati, a nastro, che salgono piegandosi col vento, dalle baracche grandi (cucine) e da qualche capanna;
//   - riflettori: macchie di luce calda sul suolo sotto i fari, gli hangar e le torri; si vedono solo di notte (`buio`).
// Se l'edificio vicino crolla: bandiera e luce spariscono, il fumo diventa nero e fitto (si legge `edifici.userData.edifici[].giu`).
// Solo grafica, non entra nella simulazione. Costo: ~1500 triangoli, un solo materiale.

import * as THREE from 'three';
import { quotaSuolo } from '../sim/mondo.js';
import { piantaBasi } from './basi.js';
import { VENTO } from './foglie.js';
import { GIAPPONE } from '../squadre.js';

const fuori = (x, z, rot, u, v) => [x + u * Math.cos(rot) + v * Math.sin(rot), z - u * Math.sin(rot) + v * Math.cos(rot)];
const ROSSO = new THREE.Color('#b8201c'), BIANCO = new THREE.Color('#ece6d8'), BLU = new THREE.Color('#26407a'), GRIGIO = new THREE.Color('#5d5f5a');

const VERT = /* glsl */`
attribute vec4 dato;      // x: tipo (0 telo, 1 fumo, 2 luce, 3 palo), y: fase, z: u, w: v
attribute vec3 ancora;    // punto fisso nel mondo (cima del palo, base della colonna, centro della luce)
attribute float rotto;
uniform float uT;
uniform vec2 uDir;
varying vec4 vDato;
varying vec3 vCol;
varying float vRotto;
void main() {
  vDato = dato; vCol = color; vRotto = rotto;
  vec3 p = position;
  vec3 vento = vec3(uDir.x, 0.0, uDir.y);
  vec3 lato = vec3(-uDir.y, 0.0, uDir.x);
  float tipo = dato.x;
  if (tipo < 0.5) {            // telo: dal palo verso dove soffia il vento; l'onda cresce con la distanza dal palo
    float u = dato.z, v = dato.w;
    float onda = sin(u * 7.0 - uT * 6.5 + dato.y) * 0.32 * u + sin(u * 13.0 - uT * 9.0 + dato.y * 1.7) * 0.07 * u;
    p = ancora + vento * (u * 3.0 * (1.0 - 0.1 * abs(onda))) + lato * (onda * 1.5) + vec3(0.0, v * 2.0 - 1.0 - abs(onda) * 0.5 - u * u * 0.12, 0.0);
    p = mix(p, ancora, step(0.5, rotto));
  } else if (tipo < 1.5) {     // fumo: sale, si allarga e si piega col vento
    float h = dato.w, s = dato.z;
    float largo = (1.6 + h * 6.5) * (1.0 + rotto * 0.6);
    float ond = sin(h * 5.0 - uT * 0.9 + dato.y) * 0.9 * h + sin(h * 11.0 - uT * 1.7 + dato.y * 2.0) * 0.35 * h;
    vec3 asse = (dato.y < 100.0) ? lato : (dato.y < 300.0 ? vento : normalize(lato + vento));        // i due piani incrociati
    p = ancora + vec3(0.0, h * (30.0 + rotto * 20.0), 0.0) + vento * (h * h * 24.0) + lato * (ond * 3.0) + asse * (s * largo);
  } else if (tipo < 2.5) {     // luce: quadrato steso sul suolo
    p = mix(position, ancora, step(0.5, rotto));
  } else {                     // palo: sopra un crollo si abbassa al piede
    p.y = mix(position.y, ancora.y, step(0.5, rotto));
  }
  gl_Position = projectionMatrix * modelViewMatrix * vec4(p, 1.0);
}`;

const FRAG = /* glsl */`
uniform float uT;
uniform float uBuio;
varying vec4 vDato;
varying vec3 vCol;
varying float vRotto;
void main() {
  float tipo = vDato.x;
  if (tipo < 0.5 || tipo > 2.5) {          // telo e palo: pieni, un po' più scuri di notte
    float lum = 1.0 - 0.65 * uBuio;
    gl_FragColor = vec4(vCol * lum, 1.0);
  } else if (tipo < 1.5) {                 // fumo: morbido ai bordi, più rado in alto, nero e fitto sopra un crollo
    float s = vDato.z, h = vDato.w;
    float striscia = 0.65 + 0.35 * sin(h * 9.0 - uT * 1.3 + vDato.y + s * 3.0);
    float a = (1.0 - s * s) * pow(1.0 - h, 0.85) * smoothstep(0.0, 0.06, h) * striscia * mix(1.25, 1.2, vRotto);
    vec3 c = mix(vec3(0.72, 0.71, 0.68), vec3(0.09, 0.085, 0.08), vRotto) * (1.0 - 0.7 * uBuio);
    gl_FragColor = vec4(c * a, a);          // alfa premoltiplicato
  } else {                                 // luce: alone caldo che conta solo di notte, si somma al suolo
    vec2 d = vec2(vDato.z, vDato.w);
    float r = clamp(1.0 - dot(d, d), 0.0, 1.0);
    float a = r * r * smoothstep(0.03, 0.4, uBuio) * 0.75;
    gl_FragColor = vec4(vec3(1.0, 0.82, 0.5) * a, 0.0);   // alfa 0 con colore: si somma
  }
}`;

export function creaVitaBasi(mondo, partita, q = {}, edifici = null) {
  const debole = !(q.piante >= 1000);
  const P = piantaBasi(mondo, partita);
  const suolo = (x, z) => quotaSuolo(mondo, x, z);
  const pos = [], col = [], dat = [], anc = [], rot = [];
  const lista = [];   // [{da, n, e}]: i vertici di ogni cosa, e l'edificio che la regge
  const edi = (edifici && edifici.userData.edifici) || [];
  const dellEdificio = (x, z) => { let m = null, dm = 1e9; for (const e of edi) { const d = Math.hypot(e.x - x, e.z - z); if (d < e.r + 4 && d < dm) { dm = d; m = e; } } return m; };
  let sem = 0;
  const fase = () => (sem++ * 2.399) % 6.283;

  const vert = (x, y, z, c, tipo, f, u, v, a) => { pos.push(x, y, z); col.push(c.r, c.g, c.b); dat.push(tipo, f, u, v); anc.push(a[0], a[1], a[2]); rot.push(0); };
  const quad = (p0, p1, p2, p3, mk) => { for (const i of [0, 1, 2, 0, 2, 3]) mk([p0, p1, p2, p3][i], i); };
  const cosa = (x, z, e, scrivi) => { const da = pos.length / 3; scrivi(); lista.push({ da, n: pos.length / 3 - da, e }); };

  // ---- la bandiera: palo di 5-8 m e telo 3 x 2 m a 8 x 5 caselle ----
  function bandiera(x, z, y0, alto, sq, e) {
    const f = fase(), top = [x, y0 + alto, z], palo = GRIGIO;
    cosa(x, z, e, () => {
      const w = 0.12, a = [x, y0, z];
      for (const [dx, dz] of [[1, 0], [0, 1]]) {   // palo: due piani incrociati sottili
        const x0 = x - dx * w, x1 = x + dx * w, z0 = z - dz * w, z1 = z + dz * w;
        quad([x0, y0, z0], [x1, y0, z1], [x1, y0 + alto, z1], [x0, y0 + alto, z0], (p) => vert(p[0], p[1], p[2], palo, 3, 0, 0, 0, a));
      }
      const NX = 8, NY = 5;
      for (let i = 0; i < NX; i++) for (let j = 0; j < NY; j++) {
        let c;
        if (sq === GIAPPONE) { const dx = (i + 0.5) / NX - 0.5, dy = (j + 0.5) / NY - 0.5; c = (dx * dx * 1.6 + dy * dy) < 0.075 ? ROSSO : BIANCO; }
        else c = (i < 3 && j >= 2) ? BLU : (j % 2 === 0 ? ROSSO : BIANCO);
        const u0 = i / NX, u1 = (i + 1) / NX, v0 = (j - NY / 2) / NY - 0, v1 = (j + 1 - NY / 2) / NY;   // v: da -0,5 a +0,5 (in alto)
        const V0 = -v0 - 0.0, V1 = -v1;   // la riga 0 in alto
        const co = [[u0, V0], [u1, V0], [u1, V1], [u0, V1]];
        quad(0, 0, 0, 0, (_, k) => { const [u, v] = co[k]; vert(top[0], top[1], top[2], c, 0, f, u, v + 0.0, top); });
      }
    });
  }

  // ---- la colonna di fumo: sei pezzi, due piani incrociati ----
  function fumo(x, z, y0, e, spessa) {
    const f = fase(), a = [x, y0, z], N = 8;
    cosa(x, z, e, () => {
      for (const piano of [0, 200, 400]) for (let k = 0; k < N; k++) {
        const h0 = k / N, h1 = (k + 1) / N;
        const co = [[-1, h0], [1, h0], [1, h1], [-1, h1]];
        quad(0, 0, 0, 0, (_, i) => { const [s, h] = co[i]; vert(x, y0, z, GRIGIO, 1, f + piano + (spessa ? 0 : 0), s, h, a); });
      }
    });
  }

  // ---- la macchia di luce sul suolo ----
  function luce(x, z, r, e) {
    const y = suolo(x, z) + 0.45, a = [x, y, z];
    cosa(x, z, e, () => {
      const co = [[-1, -1], [1, -1], [1, 1], [-1, 1]];
      quad(0, 0, 0, 0, (_, i) => { const [s, t] = co[i]; vert(x + s * r, y, z + t * r, GRIGIO, 2, 0, s, t, a); });
    });
  }

  for (const sq of [...new Set([...P.torri, ...P.baracche].map(e => e.sq))]) {
    // bandiere: sulle torri di controllo e, vicino alla baracca grande, un palo alto
    for (const t of P.torri.filter(t => t.sq === sq && t.alta > 10).slice(0, 2)) bandiera(t.x, t.z, suolo(t.x, t.z) + t.alta + 1.8, 4.5, sq, dellEdificio(t.x, t.z));
    const grandi = P.baracche.filter(c => c.sq === sq && c.w > 20);
    if (grandi[0]) { const c = grandi[0], [bx, bz] = fuori(c.x, c.z, c.rot, 0, c.d * 0.5 + 9); bandiera(bx, bz, suolo(bx, bz), 8, sq, null); }
    // fumo: dai tetti delle baracche grandi (cucine) e da una capanna su tre
    for (const c of grandi.slice(0, debole ? 2 : 3)) { const [fx, fz] = fuori(c.x, c.z, c.rot, c.w * 0.28, 0); fumo(fx, fz, suolo(fx, fz) + 3.6, dellEdificio(c.x, c.z), true); }
    for (const c of P.baracche.filter(c => c.sq === sq && c.w <= 20).filter((_, i) => i % 3 === 1).slice(0, debole ? 1 : 3)) fumo(c.x, c.z, suolo(c.x, c.z) + 3.4, dellEdificio(c.x, c.z), false);
  }
  // riflettori sul suolo: sotto i fari, davanti agli hangar, alle torri e ai serbatoi
  const luci = [];
  for (const f of P.fari) luci.push([f.x, f.z, 9]);
  for (const p of P.piazzole.slice(0, 8)) luci.push([p.x, p.z, 11]);
  for (const t of P.torri.filter(t => t.alta > 10)) luci.push([t.x, t.z, 10]);
  for (const r of P.recinti.slice(0, 3)) luci.push([r.x, r.z, 10]);
  for (const [x, z, r] of luci.slice(0, debole ? 12 : 26)) luce(x, z, r, dellEdificio(x, z));

  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setAttribute('color', new THREE.Float32BufferAttribute(col, 3));
  g.setAttribute('dato', new THREE.Float32BufferAttribute(dat, 4));
  g.setAttribute('ancora', new THREE.Float32BufferAttribute(anc, 3));
  const rottoAttr = new THREE.Float32BufferAttribute(rot, 1);
  g.setAttribute('rotto', rottoAttr);
  const mat = new THREE.ShaderMaterial({
    vertexShader: VERT, fragmentShader: FRAG, vertexColors: true, side: THREE.DoubleSide, transparent: true, depthWrite: false,
    blending: THREE.CustomBlending, blendEquation: THREE.AddEquation, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor,
    uniforms: { uT: VENTO.tempo, uDir: VENTO.dir, uBuio: { value: 0 } },
  });
  const mesh = new THREE.Mesh(g, mat);
  mesh.name = 'vitaBasi'; mesh.frustumCulled = false; mesh.renderOrder = 4;
  mesh.visible = pos.length > 0;
  const stato = lista.map(() => false);
  mesh.userData = {
    elementi: lista.length,
    elenco: lista.map(l => ({ tipo: ['telo', 'fumo', 'luce', 'palo'][dat[l.da * 4]], x: anc[l.da * 3], y: anc[l.da * 3 + 1], z: anc[l.da * 3 + 2] })),   // per le foto
    aggiorna(buio) {
      mat.uniforms.uBuio.value = buio;
      let cambiato = false;
      for (let i = 0; i < lista.length; i++) {
        const giu = !!(lista[i].e && lista[i].e.giu);
        if (giu === stato[i]) continue;
        stato[i] = giu; cambiato = true;
        for (let k = lista[i].da; k < lista[i].da + lista[i].n; k++) rottoAttr.setX(k, giu ? 1 : 0);
      }
      if (cambiato) rottoAttr.needsUpdate = true;
    },
  };
  return mesh;
}
