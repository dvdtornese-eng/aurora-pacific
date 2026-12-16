// Aurora Squadron: Pacific 1942 — l'ultimo passo della portaerei del trailer (grafica/portaerei-eroe.js): dal file di
// strumenti/prepara-portaerei.py (eroe, eroe-tel) a quello del gioco. Gira e sposta la nave com'è nel gioco (prua −z, pelo
// dell'acqua a y = 0, lo stesso punto della versione leggera), stacca il piano del ponte in una maglia `ponte` (la sua
// immagine la disegna grafica/ponte.js) e comprime numeri e immagini. Si usa a mano, come gli altri strumenti:
//   NODE_PATH=/tmp/gltf/node_modules node prepara-eroe.mjs entrata.glb uscita.glb LATO_COLORE LATO_NORMALI
import { createRequire } from 'node:module';
import { join } from 'node:path';

const r = createRequire(join(process.env.NODE_PATH || process.cwd(), 'x.js'));
const { NodeIO } = r('@gltf-transform/core'), { ALL_EXTENSIONS, EXTTextureWebP } = r('@gltf-transform/extensions');
const { dequantize, weld, quantize, prune } = r('@gltf-transform/functions'), sharp = r('sharp');
const [entrata, uscita, latoC, latoN] = process.argv.slice(2);
if (!latoN) { console.error('uso: node prepara-eroe.mjs entrata.glb uscita.glb LATO_COLORE LATO_NORMALI'); process.exit(1); }
const PONTE = 19.3, CX = 0.015, CZ = -0.225;     // il ponte sopra l'acqua e il centro della versione leggera (m)

const io = new NodeIO().registerExtensions(ALL_EXTENSIONS), doc = await io.read(entrata);
await doc.transform(dequantize());
const radice = doc.getRoot(), nodo = radice.listNodes().find(n => n.getMesh()), prim = nodo.getMesh().listPrimitives()[0], M = nodo.getWorldMatrix();
const pos = prim.getAttribute('POSITION'), nor = prim.getAttribute('NORMAL'), uv = prim.getAttribute('TEXCOORD_0'), idx = prim.getIndices().getArray();
const t = [0, 0, 0], mondo = (v, w) => [0, 1, 2].map(k => M[k] * v[0] + M[4 + k] * v[1] + M[8 + k] * v[2] + M[12 + k] * w);
const P = [], N = [];
for (let i = 0; i < pos.getCount(); i++) {
  let [x, y, z] = mondo(pos.getElement(i, t), 1); P.push([-z + CX, y + PONTE, x + CZ]);      // prua −x → −z
  [x, y, z] = mondo(nor.getElement(i, t), 0); const l = Math.hypot(x, y, z) || 1; N.push([-z / l, y / l, x / l]);
}
const pezzi = { nave: [], ponte: [] };
for (let k = 0; k < idx.length; k += 3) {
  const [a, b, c] = [P[idx[k]], P[idx[k + 1]], P[idx[k + 2]]], u = b.map((v, j) => v - a[j]), w = c.map((v, j) => v - a[j]);
  const ny = u[2] * w[0] - u[0] * w[2], l = Math.hypot(u[1] * w[2] - u[2] * w[1], ny, u[0] * w[1] - u[1] * w[0]) || 1, y = (a[1] + b[1] + c[1]) / 3;
  (ny / l > 0.93 && Math.abs(y - PONTE) < 0.15 ? pezzi.ponte : pezzi.nave).push(idx[k], idx[k + 1], idx[k + 2]);
}
const buf = radice.listBuffers()[0], scena = radice.listScenes()[0], mat = prim.getMaterial();
for (const [nome, lista] of Object.entries(pezzi)) {
  const nuovo = new Map(), I = [], p = [], n = [], q = [];
  for (const i of lista) { let j = nuovo.get(i); if (j === undefined) { j = nuovo.size; nuovo.set(i, j); p.push(...P[i]); n.push(...N[i]); q.push(...uv.getElement(i, [0, 0])); } I.push(j); }
  const acc = (tipo, dati) => doc.createAccessor().setType(tipo).setArray(dati).setBuffer(buf);
  const pr = doc.createPrimitive().setIndices(acc('SCALAR', new Uint32Array(I))).setAttribute('POSITION', acc('VEC3', new Float32Array(p))).setAttribute('NORMAL', acc('VEC3', new Float32Array(n)));
  if (nome === 'nave') pr.setAttribute('TEXCOORD_0', acc('VEC2', new Float32Array(q))).setMaterial(mat);     // il ponte le rifà in pianta
  scena.addChild(doc.createNode(nome).setMesh(doc.createMesh(nome).addPrimitive(pr)));
  console.log(nome, I.length / 3, 'triangoli');
}
nodo.dispose();
doc.createExtension(EXTTextureWebP).setRequired(true);
for (const tex of radice.listTextures()) {
  const normali = /normal/i.test(tex.getName());
  tex.setImage(new Uint8Array(await sharp(Buffer.from(tex.getImage())).resize(+(normali ? latoN : latoC)).webp({ quality: normali ? 88 : 84 }).toBuffer())).setMimeType('image/webp');
}
await doc.transform(weld(), quantize({ quantizePosition: 16, quantizeNormal: 10, quantizeTexcoord: 14 }), prune());
await io.write(uscita, doc);
