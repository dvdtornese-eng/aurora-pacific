// Aurora Squadron: Pacific 1942 — A6M ZERO TSU-46: dopo prepara-caccia.mjs (che toglie serbatoio e piastre sotto le ali per posizione, `preparazione.sotto`)
// restano dei resti bassi che sporgono dalla pelle: le due piastre a U sotto le ali (un bordo di 3-8 cm) e il collo del serbatoio, che lascia nel ventre una
// fessura larga 20 cm (z −3,6…−1,4). Si appiattiscono SENZA togliere né aggiungere triangoli:
//   piastre   |x| 1,55-2,3, z −2,85…−1,45: i vertici fra y −0,74 e −0,56 vanno a y −0,63 (la pelle del ventre dell'ala)
//   pancia    |x| ≤ 0,24, z −3,62…−1,3, y fra −0,86 e −0,70: x va a 0, y a −0,775 (il ventre vero): le due sponde della fessura si toccano
// Si usa sui DUE file di prepara-caccia.mjs (il modello pieno PESANTE=… e quello leggero), prima di cuoci-dettagli.mjs; le misure sono nel riferimento del gioco
// (muso −z, origine sull'asse dell'elica) e valgono solo per questo modello. Il file si riscrive al suo posto. Dalla cartella pacifico/:
//   NODE_PATH=/tmp/gltf/node_modules node strumenti/a6m46-appiattisci.mjs /tmp/a6m46/pesante.glb
import { createRequire } from 'node:module';
import { join } from 'node:path';
const richiedi = createRequire(join(process.env.NODE_PATH || process.cwd(), 'x.js'));
const { NodeIO } = richiedi('@gltf-transform/core');
const { ALL_EXTENSIONS } = richiedi('@gltf-transform/extensions');

const file = process.argv[2];
if (!file) { console.error('uso: node a6m46-appiattisci.mjs modello.glb'); process.exit(1); }
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
const doc = await io.read(file);
const nodo = doc.getRoot().listNodes().find(n => n.getMesh());
const m = nodo.getWorldMatrix();
// inversa di una matrice fatta solo di scala e traslazione (come la scrivono quantize e prepara-caccia)
if (Math.abs(m[1]) + Math.abs(m[2]) + Math.abs(m[4]) + Math.abs(m[6]) + Math.abs(m[8]) + Math.abs(m[9]) > 1e-9) throw new Error('il nodo ha una rotazione: non so applicarlo');
const sx = m[0], sy = m[5], sz = m[10], tx = m[12], ty = m[13], tz = m[14];
let piastre = 0, pancia = 0;
for (const p of nodo.getMesh().listPrimitives()) {
  const P = p.getAttribute('POSITION'), v = [0, 0, 0];
  for (let i = 0; i < P.getCount(); i++) {
    P.getElement(i, v);
    let x = v[0] * sx + tx, y = v[1] * sy + ty, z = v[2] * sz + tz, cambia = false;
    const ax = Math.abs(x);
    if (ax >= 1.55 && ax <= 2.3 && z >= -2.85 && z <= -1.45 && y >= -0.74 && y <= -0.56) { y = -0.63; cambia = true; piastre++; }
    else if (ax <= 0.24 && z >= -3.62 && z <= -1.3 && y >= -0.86 && y <= -0.70) { x = 0; y = -0.775; cambia = true; pancia++; }
    if (cambia) P.setElement(i, [(x - tx) / sx, (y - ty) / sy, (z - tz) / sz]);
  }
}
await io.write(file, doc);
console.log(`${file}: ${piastre} vertici delle piastre e ${pancia} della pancia appiattiti`);
