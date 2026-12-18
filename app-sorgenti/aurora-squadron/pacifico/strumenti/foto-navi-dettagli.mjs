// Foto dei dettagli delle navi SENZA browser (17/12): disegna il modello preparato dal gioco (prepara) con un z-buffer in Node;
// grigio = modello di Meshy, arancio = pezzi aggiunti da grafica/dettagli-navi.js. Tre viste per nave: fianco, pianta, tre quarti.
//   FOTO=/tmp/dett node app-sorgenti/aurora-squadron/pacifico/strumenti/foto-navi-dettagli.mjs [nave ...]
import path from 'node:path'; import fs from 'node:fs';
import sharp from 'sharp';
import { PAC } from './comune.mjs';
const THREE = await import('three');
globalThis.document = { createElement: () => ({ width: 0, height: 0, getContext: () => null, style: {} }) };
const { NodeIO } = await import('@gltf-transform/core');
const { ALL_EXTENSIONS } = await import('@gltf-transform/extensions');
const { FLOTTA, prepara } = await import(path.join(PAC, 'src/grafica/flotta.js'));
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
const OUT = process.env.FOTO || '/tmp/dett'; fs.mkdirSync(OUT, { recursive: true });
// un file → il finto gltf che prepara() si aspetta (scena con le maglie, matrici del mondo, niente texture)
async function leggi(file) {
  const doc = await io.read(path.join(PAC, 'src/modelli', file + '.glb'));
  const radice = new THREE.Group();
  for (const nodo of doc.getRoot().listNodes()) {
    const m = nodo.getMesh(); if (!m) continue;
    for (const p of m.listPrimitives()) {
      const g = new THREE.BufferGeometry();
      for (const [nome, sem] of [['position', 'POSITION'], ['normal', 'NORMAL'], ['uv', 'TEXCOORD_0'], ['color', 'COLOR_0']]) {
        const a = p.getAttribute(sem); if (!a) continue;
        const k = a.getElementSize(), arr = new Float32Array(a.getCount() * k), v = new Array(k);
        for (let i = 0; i < a.getCount(); i++) { a.getElement(i, v); for (let j = 0; j < k; j++) arr[i * k + j] = v[j]; }
        g.setAttribute(nome, new THREE.BufferAttribute(arr, k));
      }
      if (p.getIndices()) g.setIndex(new THREE.BufferAttribute(Uint32Array.from(p.getIndices().getArray()), 1));
      const mesh = new THREE.Mesh(g, new THREE.MeshBasicMaterial());
      mesh.name = nodo.getName() === 'lod' || m.getName() === 'lod' ? 'lod' : nodo.getName();
      mesh.matrix.fromArray(nodo.getWorldMatrix()); mesh.matrix.decompose(mesh.position, mesh.quaternion, mesh.scale);
      radice.add(mesh);
    }
  }
  radice.updateMatrixWorld(true);
  return { scene: radice };
}

// disegno: viste ortografiche o in prospettiva semplice, luce da sopra-sinistra
function disegna(g, vista, W, H) {
  const P = g.attributes.position.array, N = g.attributes.normal.array, I = g.index ? g.index.array : null;
  const nt = (I ? I.length : P.length / 3) / 3, base = g.userData.dettagli ? g.userData.dettagli.base : nt;
  g.computeBoundingBox(); const b = g.boundingBox, cx = (b.min.x + b.max.x) / 2, cz = (b.min.z + b.max.z) / 2, cy = (b.max.y) / 2;
  const L = b.max.z - b.min.z;
  // rotazioni della camera: vista = [yaw, pitch]
  const [yaw, pit] = vista, cyw = Math.cos(yaw), syw = Math.sin(yaw), cp = Math.cos(pit), sp = Math.sin(pit);
  const proietta = (x, y, z) => {
    x -= cx; y -= cy; z -= cz;
    const x1 = x * cyw + z * syw, z1 = -x * syw + z * cyw;
    const y2 = y * cp - z1 * sp, z2 = y * sp + z1 * cp;
    return [x1, y2, z2];
  };
  const sc = vista[2] === 'largo' ? Math.min(W / (L * 1.05), H / (L * 0.6)) : Math.min(W / (L * 1.05), H / (Math.max(b.max.x - b.min.x, b.max.y) * 1.6 + 1));
  const img = new Uint8Array(W * H * 3).fill(232), zb = new Float32Array(W * H).fill(1e9);
  const v = [[0, 0, 0], [0, 0, 0], [0, 0, 0]], n = [0, 0, 0];
  for (let t = 0; t < nt; t++) {
    for (let k = 0; k < 3; k++) { const i = I ? I[t * 3 + k] : t * 3 + k; v[k] = proietta(P[i * 3], P[i * 3 + 1], P[i * 3 + 2]); if (k === 0) n[0] = N[i * 3], n[1] = N[i * 3 + 1], n[2] = N[i * 3 + 2]; }
    const luce = 0.45 + 0.55 * Math.max(0, (-n[0] * 0.4 + n[1] * 0.8 + n[2] * 0.4));
    const col = t >= base ? [235, 120, 40] : [150, 158, 168];
    const X = v.map(p => W / 2 + p[0] * sc), Y = v.map(p => H / 2 - p[1] * sc), Z = v.map(p => p[2]);
    const d = (Y[1] - Y[2]) * (X[0] - X[2]) + (X[2] - X[1]) * (Y[0] - Y[2]); if (Math.abs(d) < 1e-9) continue;
    const x0 = Math.max(0, Math.floor(Math.min(...X))), x1 = Math.min(W - 1, Math.ceil(Math.max(...X))), y0 = Math.max(0, Math.floor(Math.min(...Y))), y1 = Math.min(H - 1, Math.ceil(Math.max(...Y)));
    for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
      const l0 = ((Y[1] - Y[2]) * (x + 0.5 - X[2]) + (X[2] - X[1]) * (y + 0.5 - Y[2])) / d, l1 = ((Y[2] - Y[0]) * (x + 0.5 - X[2]) + (X[0] - X[2]) * (y + 0.5 - Y[2])) / d, l2 = 1 - l0 - l1;
      if (l0 < -0.01 || l1 < -0.01 || l2 < -0.01) continue;
      const z = l0 * Z[0] + l1 * Z[1] + l2 * Z[2], o = y * W + x;
      if (z < zb[o]) { zb[o] = z; img[o * 3] = col[0] * luce; img[o * 3 + 1] = col[1] * luce; img[o * 3 + 2] = col[2] * luce; }
    }
  }
  return img;
}
const nomi = process.argv.slice(2).length ? process.argv.slice(2) : Object.keys(FLOTTA).filter(k => FLOTTA[k].dett);
const W = 1500, H = 300;
for (const nome of nomi) {
  const c = FLOTTA[nome];
  const g = prepara(await leggi(c.f.replace(/^.*\//, '').replace(/\.glb.*$/, '')), c);
  const viste = [[Math.PI / 2, 0, 'fianco'], [Math.PI / 2, -Math.PI / 2, 'pianta'], [Math.PI / 2 - 0.55, -0.5, 'largo']];
  const parti = viste.map(vs => disegna(g, vs, W, H));
  const tot = new Uint8Array(W * H * 3 * parti.length); parti.forEach((p, i) => tot.set(p, i * W * H * 3));
  await sharp(tot, { raw: { width: W, height: H * parti.length, channels: 3 } }).png({ compressionLevel: 3 }).toFile(`${OUT}/${nome}.png`);
  console.log('foto', nome, g.userData.dettagli ? g.userData.dettagli.triangoli : 0, 'triangoli aggiunti');
}
