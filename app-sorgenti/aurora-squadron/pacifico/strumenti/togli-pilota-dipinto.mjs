// Aurora Squadron: Pacific 1942 — toglie da un modello del giocatore il pilota che Meshy ha lasciato nel guscio (l'A6M
// ha la cabina aperta fra parabrezza e tettuccio, col pilota seduto dentro): il pilota vero lo mette il gioco
// (grafica/pilota-vivo.js). Toglie i triangoli col centro dentro una scatola, nel riferimento del gioco (metri, muso −z).
// Si usa dopo prepara-caccia.mjs, cuoci-dettagli.mjs e togli-isole.mjs (librerie come gli altri strumenti):
//   NODE_PATH=/tmp/gltf/node_modules node strumenti/togli-pilota-dipinto.mjs modello.glb XMAX Z0 Z1 YMIN
// toglie i triangoli con |x| < XMAX, z fra Z0 e Z1, y sopra YMIN. Il file si riscrive al suo posto.
import { createRequire } from 'node:module';
import { join } from 'node:path';
const richiedi = createRequire(join(process.env.NODE_PATH || process.cwd(), 'x.js'));
const { NodeIO } = richiedi('@gltf-transform/core');
const { ALL_EXTENSIONS } = richiedi('@gltf-transform/extensions');
const { compactPrimitive } = richiedi('@gltf-transform/functions');

const [file, xmax, z0, z1, ymin] = process.argv.slice(2);
if (!file || [xmax, z0, z1, ymin].some(v => !Number.isFinite(Number(v)))) { console.error('uso: node togli-pilota-dipinto.mjs modello.glb XMAX Z0 Z1 YMIN'); process.exit(1); }
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
const doc = await io.read(file);
let tolti = 0;
for (const nodo of doc.getRoot().listNodes()) {
  const maglia = nodo.getMesh();
  if (!maglia) continue;
  const m = nodo.getWorldMatrix();
  for (const p of maglia.listPrimitives()) {
    const P = p.getAttribute('POSITION'), v = [0, 0, 0], I = p.getIndices(), ind = I.getArray();
    const c = i => { P.getElement(i, v); return [m[0] * v[0] + m[4] * v[1] + m[8] * v[2] + m[12], m[1] * v[0] + m[5] * v[1] + m[9] * v[2] + m[13], m[2] * v[0] + m[6] * v[1] + m[10] * v[2] + m[14]]; };
    const tenuti = [];
    for (let t = 0; t < ind.length; t += 3) {
      const a = c(ind[t]), b = c(ind[t + 1]), d = c(ind[t + 2]);
      const x = (a[0] + b[0] + d[0]) / 3, y = (a[1] + b[1] + d[1]) / 3, z = (a[2] + b[2] + d[2]) / 3;
      if (Math.abs(x) < Number(xmax) && z > Number(z0) && z < Number(z1) && y > Number(ymin)) { tolti++; continue; }
      tenuti.push(ind[t], ind[t + 1], ind[t + 2]);
    }
    I.setArray(new ind.constructor(tenuti));
    compactPrimitive(p);
  }
}
await io.write(file, doc);
console.log(`scritto ${file}: ${tolti} triangoli tolti`);
