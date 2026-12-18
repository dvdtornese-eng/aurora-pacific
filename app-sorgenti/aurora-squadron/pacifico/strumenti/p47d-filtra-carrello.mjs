// Aurora Squadron: Pacific 1942 — P-47D RAZORBACK (18/12, Icaro): toglie dal carrello estratto (CARRELLO=... prepara-caccia.mjs)
// i portelli interni (lastre ai fianchi della pancia, |x| fra 0,6 e 1,5): prepara-carrello.mjs prende le gambe per |x| > 0,8 e li
// taglierebbe a metà. Uso (dalla cartella pacifico/):
//   node strumenti/p47d-filtra-carrello.mjs /tmp/p47d-car-pieno.glb /tmp/p47d-car.glb
import { createRequire } from 'node:module';
import { join } from 'node:path';
const richiedi = createRequire(join(process.env.NODE_PATH || process.cwd(), 'x.js'));
const { NodeIO } = richiedi('@gltf-transform/core');
const { ALL_EXTENSIONS } = richiedi('@gltf-transform/extensions');
const [entrata, uscita] = process.argv.slice(2);
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
const doc = await io.read(entrata);
const prim = doc.getRoot().listMeshes()[0].listPrimitives()[0];
const P = prim.getAttribute('POSITION').getArray();
const idx = prim.getIndices().getArray();
const tenuti = [];
for (let t = 0; t < idx.length; t += 3) {
  const x = (P[idx[t] * 3] + P[idx[t + 1] * 3] + P[idx[t + 2] * 3]) / 3;
  if (Math.abs(x) > 0.6 && Math.abs(x) < 1.5) continue;
  tenuti.push(idx[t], idx[t + 1], idx[t + 2]);
}
prim.getIndices().setArray(new Uint32Array(tenuti));
console.log('triangoli', idx.length / 3, '→', tenuti.length / 3);
await io.write(uscita, doc);
