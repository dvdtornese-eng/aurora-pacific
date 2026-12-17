// Aurora Pacific — il sottobosco (16/12, fase E «grafica in volo», regola 15 di REGOLE-GRAFICA.md: «le piante stanno a
// gruppi con il sottobosco»). Solo grafica: la simulazione non lo vede.
//
// Sulle isole, tra gli alberi e sulla sabbia asciutta, ciuffi d'erba e di macchia bassa (scaevola, graminacee: la
// vegetazione vera di Midway). Come si tiene leggero:
//   - nascono per CELLE di 40 m, solo vicino alla camera e solo dove la camera guarda (regola 1), e ogni cella si
//     calcola una volta sola (le posizioni vengono dal seme del mondo: stesso mondo, stessi ciuffi);
//   - tutti in UNA chiamata di disegno (regola 3), 6 triangoli l'uno, con la maschera d'alfa di una texture fatta qui
//     (niente da scaricare: regola 6) e il vento delle piante (foglie.js, regola 15);
//   - con la distanza si rimpiccioliscono fino a sparire (regola 4: mai uno scatto), e la portata dipende dalla
//     qualità: più corta sul telefono. Il tetto di copie è fisso, quando non bastano restano le più vicine.
// Il tempo del vento lo dà scena.js (VENTO.tempo), lo stesso delle piante.
import * as THREE from 'three';
import { quotaSuolo } from '../sim/mondo.js';
import { senzaNave } from './senza-nave.js';
import { VENTO, GLSL_ALFA_LONTANA } from './foglie.js';
import { vicinoPista } from './terra.js';

const CELLA = 40;
// (17/12, Davide: «alcuni pezzi di erba sono più alti degli alberi e degli aerei, e c'è erba sulle portaerei») un ciuffo vero di Midway
// (graminacee, scaevola) è alto da 20 cm a 1,2 m: i ciuffi misuravano fino a 4,7 m d'altezza e 7,6 m di larghezza. Questi tetti li
// controlla strumenti/prova-mondo3d.mjs (nella build): più alti di così un ciuffo non nasce
export const CIUFFO = { altezzaMax: 1.3, larghezzaMax: 2.0 };
// le misure di un ciuffo (larghezza, altezza, profondità in metri) da tre numeri a caso 0..1 e dalla densità del posto 0..1
export function misuraCiuffo(r5, r7, r8, dens) {
  const base = (0.42 + r5 * 0.5) * (0.75 + dens * 0.5);
  return [base * (1.0 + r7 * 0.5), base * (0.55 + r8 * 0.5), base * 1.0];
}
// per qualità: portata (m), passo della griglia dei ciuffi (m), tetto di copie, celle nuove per chiamata
const LIVELLI = {
  alta: { portata: 320, passo: 4.2, tetto: 12000, nuove: 10 },
  media: { portata: 220, passo: 5.4, tetto: 5000, nuove: 6 },
  bassa: { portata: 140, passo: 7.5, tetto: 2000, nuove: 4 },
};

function h2(i, j, s) {
  let h = Math.imul(i, 374761393) + Math.imul(j, 668265263) + Math.imul(s, 2246822519);
  h = Math.imul(h ^ (h >>> 13), 1274126177);
  return ((h ^ (h >>> 16)) >>> 0) / 4294967296;
}
function rumore(x, y, s) {
  const i = Math.floor(x), j = Math.floor(y), fx = x - i, fy = y - j;
  const a = h2(i, j, s), b = h2(i + 1, j, s), c = h2(i, j + 1, s), d = h2(i + 1, j + 1, s);
  const sx = fx * fx * (3 - 2 * fx), sy = fy * fy * (3 - 2 * fy);
  return a + (b - a) * sx + (c - a) * sy + (a - b - c + d) * sx * sy;
}

// la maschera: un ciuffo di fili che si aprono dal piede, chiari in punta e scuri alla base (l'ombra tra i fili)
function texturaCiuffo() {
  const L = 128, cv = document.createElement('canvas'); cv.width = cv.height = L;
  const g = cv.getContext('2d');
  let a = 7;
  const r = () => { a = (a * 1664525 + 1013904223) >>> 0; return a / 4294967296; };
  for (let k = 0; k < 26; k++) {
    const x0 = L * (0.5 + (r() - 0.5) * 0.3), x1 = L * (0.5 + (r() - 0.5) * 0.95), alto = L * (0.5 + r() * 0.48), larg = 4 + r() * 5;
    const piega = (r() - 0.5) * 26;
    const grad = g.createLinearGradient(0, L, 0, L - alto);
    const t = 190 + r() * 60;
    grad.addColorStop(0, `rgb(${t * 0.6}, ${t * 0.68}, ${t * 0.42})`); grad.addColorStop(1, `rgb(${t}, ${t * 0.98}, ${t * 0.8})`);
    g.fillStyle = grad;
    g.beginPath();
    g.moveTo(x0 - larg, L);
    g.quadraticCurveTo((x0 + x1) / 2 - larg * 0.6 + piega, L - alto * 0.55, x1, L - alto);   // la punta
    g.quadraticCurveTo((x0 + x1) / 2 + larg * 0.6 + piega, L - alto * 0.55, x0 + larg, L);
    g.closePath(); g.fill();
  }
  const t = new THREE.CanvasTexture(cv);
  t.colorSpace = THREE.SRGBColorSpace; t.generateMipmaps = true; t.minFilter = THREE.LinearMipmapLinearFilter; t.anisotropy = 2;
  return t;
}

// tre cartoncini incrociati a 60°, base nell'origine, alti 1 e larghi 1
function geometriaCiuffo() {
  const pos = [], uv = [], nor = [], idx = [];
  for (let k = 0; k < 3; k++) {
    const a = k * Math.PI / 3, cx = Math.cos(a) * 0.5, cz = Math.sin(a) * 0.5, b = k * 4;
    pos.push(-cx, 0, -cz, cx, 0, cz, cx, 1, cz, -cx, 1, -cz);
    uv.push(0, 0, 1, 0, 1, 1, 0, 1);
    for (let v = 0; v < 4; v++) nor.push(0, 1, 0);   // luce «a palla»: come l'erba vera, chiara in alto da ogni lato
    idx.push(b, b + 1, b + 2, b, b + 2, b + 3);
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
  g.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3));
  g.setIndex(idx);
  return g;
}

const TINTE = [new THREE.Color('#b9ad63'), new THREE.Color('#8a9a45'), new THREE.Color('#5f7a38'), new THREE.Color('#d0c58a')];   // paglia, erba, macchia, sabbia secca

// q: la qualità di scena.js; livello: 'alta' | 'media' | 'bassa'
export function creaSottobosco(mondo, q, livello = 'media') {
  const cfg = LIVELLI[livello] || LIVELLI.media;
  const mappa = texturaCiuffo();
  const mat = new THREE.MeshLambertMaterial({ map: mappa, alphaTest: 0.5, side: THREE.DoubleSide });
  const R = cfg.portata;
  mat.onBeforeCompile = sh => {
    sh.uniforms.ventoTempo = VENTO.tempo; sh.uniforms.ventoDir = VENTO.dir; sh.uniforms.ventoForza = VENTO.forza;
    sh.uniforms.portata = { value: R };
    sh.vertexShader = sh.vertexShader
      .replace('#include <common>', '#include <common>\nuniform float ventoTempo, portata; uniform vec2 ventoDir; uniform float ventoForza;')
      .replace('#include <begin_vertex>', /* glsl */`#include <begin_vertex>
        {
          vec3 sede = instanceMatrix[3].xyz;
          // da lontano si rimpicciolisce fino a sparire (niente scatti), dal piede
          float dd = distance(sede, cameraPosition);
          transformed *= 1.0 - smoothstep(portata * 0.72, portata, dd);
          // il vento: i fili si piegano e tornano, ognuno con la sua fase; più in cima che al piede
          float fase = dot(sede.xz, vec2(0.37, 0.29));
          float raff = 0.7 + 0.3 * sin(ventoTempo * 0.31 + fase * 0.2);
          float piega = raff * (0.5 + 0.5 * sin(ventoTempo * 1.7 + fase)) + 0.25 * sin(ventoTempo * 4.1 + fase * 2.3 + position.x * 6.0);
          vec3 dirL = normalize(transpose(mat3(instanceMatrix)) * vec3(ventoDir.x, 0.0, ventoDir.y));
          transformed += dirL * (piega * position.y * position.y * 0.22 * ventoForza);
        }`);
    sh.fragmentShader = sh.fragmentShader.replace('#include <map_fragment>', '#include <map_fragment>\n' + GLSL_ALFA_LONTANA);
  };
  mat.customProgramCacheKey = () => 'sottobosco';
  const im = new THREE.InstancedMesh(geometriaCiuffo(), mat, cfg.tetto);
  im.count = 1;   // una copia nulla: il programma si compila col caricamento (regola 8)
  im.frustumCulled = false; im.castShadow = false; im.receiveShadow = !!q.ombre;
  im.instanceMatrix.setUsage(THREE.DynamicDrawUsage);
  im.instanceColor = new THREE.InstancedBufferAttribute(new Float32Array(cfg.tetto * 3), 3);
  im.instanceColor.setUsage(THREE.DynamicDrawUsage);
  const gr = new THREE.Group(); gr.add(im);

  const seme = (mondo.seme | 0) + 9;
  const isole = mondo.isole;
  // i ciuffi di una cella (cache): { n, M (matrici), C (tinte), x, z (centro) } o null se la cella è senza terra
  const celle = new Map();
  const m = new THREE.Matrix4(), qq = new THREE.Quaternion(), asse = new THREE.Vector3(0, 1, 0), pp = new THREE.Vector3(), sc = new THREE.Vector3(), col = new THREE.Color();
  function calcola(ci, cj) {
    const x0 = ci * CELLA, z0 = cj * CELLA;
    const dentro = isole.some(is => x0 < is.box.x1 + 30 && x0 + CELLA > is.box.x0 - 30 && z0 < is.box.z1 + 30 && z0 + CELLA > is.box.z0 - 30);
    if (!dentro) return null;
    const M = [], C = [];
    const passo = cfg.passo, nx = Math.ceil(CELLA / passo);
    // (16/12) le celle si calcolano una volta e restano: se la portaerei passa di qui, in quotaSuolo il suo ponte conta come terra (25 m)
    // e i ciuffi nascerebbero sul ponte, per sempre. Si calcola con la nave spostata lontano (terra vera soltanto)
    return senzaNave(() => {
    for (let a = 0; a < nx; a++) for (let b = 0; b < nx; b++) {
      const gi = ci * nx + a, gj = cj * nx + b;
      const x = x0 + (a + h2(gi, gj, seme)) * passo, z = z0 + (b + h2(gi, gj, seme + 1)) * passo;
      // macchie: il rumore decide dove c'è sottobosco e quanto fitto; fuori dalle macchie solo qualche ciuffo sparso
      const dens = rumore(x / 55, z / 55, seme + 2) * 0.75 + rumore(x / 14, z / 14, seme + 3) * 0.25;
      if (h2(gi, gj, seme + 4) > Math.max(0.12, (dens - 0.3) * 3.2)) continue;
      const y = quotaSuolo(mondo, x, z);
      if (y < 1.5 || vicinoPista(mondo, x, z, 14)) continue;
      const nem = isole.some(is => is.nemica && x > is.box.x0 && x < is.box.x1 && z > is.box.z0 && z < is.box.z1);
      if (nem && y > 60) continue;
      // ciuffi d'erba e macchia bassa in scala vera (vedi CIUFFO): da 15 cm a 1,3 m
      const [sx, sy, sz] = misuraCiuffo(h2(gi, gj, seme + 5), h2(gi, gj, seme + 7), h2(gi, gj, seme + 8), dens);
      qq.setFromAxisAngle(asse, h2(gi, gj, seme + 6) * 6.283);
      m.compose(pp.set(x, y - 0.03, z), qq, sc.set(sx, sy, sz));
      M.push(...m.elements);
      const t = h2(gi, gj, seme + 9) * 0.9, k = y > 3.2 ? 1.2 + t : t;
      col.copy(TINTE[Math.min(3, Math.floor(k))]).lerp(TINTE[Math.min(3, Math.floor(k) + 1)], k % 1).multiplyScalar(1.25 + h2(gi, gj, seme + 10) * 0.5);
      C.push(col.r, col.g, col.b);
    }
      return M.length ? { n: M.length / 16, M: new Float32Array(M), C: new Float32Array(C), x: x0 + CELLA / 2, z: z0 + CELLA / 2 } : null;
    });
  }

  const ultima = new THREE.Vector3(1e9, 1e9, 1e9), ultimoSguardo = new THREE.Vector3(), fwd = new THREE.Vector3(), v = new THREE.Vector3();
  let incompleto = true;
  const lista = [];
  // la camera (o un punto): si rifà l'elenco quando ci si è mossi di 16 m, si è girato di 6° o mancavano celle
  gr.userData.aggiorna = camera => {
    const cam = camera.isCamera ? camera.position : camera;
    if (camera.isCamera) camera.getWorldDirection(fwd); else fwd.set(0, 0, -1);
    const mosso = cam.distanceToSquared(ultima) > 16 * 16, girato = fwd.dot(ultimoSguardo) < 0.9945;
    if (!mosso && !girato && !incompleto) return;
    ultima.copy(cam); ultimoSguardo.copy(fwd);
    const tanV = camera.isCamera ? Math.tan(camera.fov * Math.PI / 360) : 1, asp = camera.isCamera ? camera.aspect : 1;
    const mezza = Math.atan(tanV * Math.sqrt(1 + asp * asp)) + 0.12;   // metà della diagonale dell'inquadratura, con un po' di margine
    const c0 = Math.floor((cam.x - R) / CELLA), c1 = Math.floor((cam.x + R) / CELLA), d0 = Math.floor((cam.z - R) / CELLA), d1 = Math.floor((cam.z + R) / CELLA);
    lista.length = 0; incompleto = false;
    let nuove = cfg.nuove;
    for (let ci = c0; ci <= c1; ci++) for (let cj = d0; cj <= d1; cj++) {
      const cx = (ci + 0.5) * CELLA, cz = (cj + 0.5) * CELLA, dx = cx - cam.x, dz = cz - cam.z, dxz = Math.hypot(dx, dz);
      if (dxz > R + CELLA) continue;
      // dentro l'inquadratura (regola 1), e a poca distanza sempre
      v.set(dx, (cam.y - 0) * -1, dz);
      const d3 = v.length();
      if (dxz > CELLA * 1.5 && v.dot(fwd) / d3 < Math.cos(Math.min(3.0, mezza + Math.asin(Math.min(1, CELLA * 0.8 / d3))))) continue;
      const id = ci * 100003 + cj;
      let ce = celle.get(id);
      if (ce === undefined) {
        if (nuove <= 0) { incompleto = true; continue; }
        nuove--; ce = calcola(ci, cj); celle.set(id, ce);
      }
      if (ce) { ce.d = dxz; lista.push(ce); }
    }
    lista.sort((a, b) => a.d - b.d);   // se non bastano, restano le più vicine
    let k = 0;
    const M = im.instanceMatrix.array, C = im.instanceColor.array;
    for (const ce of lista) {
      const n = Math.min(ce.n, cfg.tetto - k);
      if (n <= 0) break;
      M.set(n === ce.n ? ce.M : ce.M.subarray(0, n * 16), k * 16); C.set(n === ce.n ? ce.C : ce.C.subarray(0, n * 3), k * 3);
      k += n;
    }
    im.count = k; im.visible = k > 0;   // senza ciuffi non si disegna
    for (const a of [im.instanceMatrix, im.instanceColor]) { a.clearUpdateRanges(); if (k) a.addUpdateRange(0, k * a.itemSize); a.needsUpdate = true; }
  };
  gr.userData.quanti = () => im.count;
  return gr;
}
