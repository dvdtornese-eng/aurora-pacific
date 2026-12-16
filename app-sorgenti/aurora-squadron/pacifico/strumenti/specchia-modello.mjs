// Aurora Squadron: Pacific 1942 — specchia un modello da destra a sinistra (z → −z nel file), con la sua copia `lod`.
//
// Perché (10/12): la portaerei giapponese fatta con Meshy (nave-portaerei-1942.glb, muso verso −x) aveva l'isola a
// dritta e il fumaiolo a sinistra: nessuna portaerei giapponese era così, il fumaiolo stava sempre a dritta. Allo
// specchio il fumaiolo va a dritta e l'isola a sinistra, come sull'Akagi e sull'Hiryu (tutte e due a Midway). Il modello
// non ha scritte o numeri sui fianchi, quindi lo specchio non rovescia niente da leggere.
//
// Cosa fa: in ogni maglia la coordinata z dei punti cambia segno (anche lo spostamento z del nodo) e ogni triangolo
// gira i suoi vertici, così resta visto dal davanti. Coordinate della texture, immagine e materiali restano come sono.
// Le normali non ci sono (il gioco le rifà al caricamento, vedi `pieghe` in grafica/flotta.js); se ci fossero,
// cambierebbero segno anche loro.
//
// Dalla cartella pacifico/, con le librerie di alleggerisci-modello.mjs:
//   NODE_PATH=/tmp/gltf/node_modules node strumenti/specchia-modello.mjs src/modelli/nave-portaerei-1942.glb
// Riscrive il file. Due volte di fila tornano al modello di prima.

import { createRequire } from 'node:module';
import { join as unisci } from 'node:path';

const richiedi = createRequire(unisci(process.env.NODE_PATH || process.cwd(), 'x.js'));
const { NodeIO } = richiedi('@gltf-transform/core');
const { ALL_EXTENSIONS } = richiedi('@gltf-transform/extensions');

const file = process.argv[2];
if (!file) { console.error('uso: node specchia-modello.mjs src/modelli/<nome>.glb'); process.exit(1); }

const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
const doc = await io.read(file);
const root = doc.getRoot();
const fatti = new Set();
const v = [0, 0, 0];

for (const nodo of root.listNodes()) {
  const t = nodo.getTranslation();
  nodo.setTranslation([t[0], t[1], -t[2]]);
  // una rotazione attorno a x o y non cambia sotto lo specchio in z solo se è nulla: i modelli di Meshy non ne hanno
  const r = nodo.getRotation();
  if (Math.abs(r[0]) + Math.abs(r[1]) + Math.abs(r[2]) > 1e-6) throw new Error(`il nodo ${nodo.getName()} è ruotato: va specchiato a mano`);
  const maglia = nodo.getMesh();
  if (!maglia) continue;
  for (const p of maglia.listPrimitives()) {
    for (const nome of ['POSITION', 'NORMAL']) {
      const a = p.getAttribute(nome);
      if (!a || fatti.has(a)) continue;
      fatti.add(a);
      for (let i = 0; i < a.getCount(); i++) { a.getElement(i, v); v[2] = -v[2]; a.setElement(i, v); }
    }
    if (p.getAttribute('TANGENT')) throw new Error('tangenti: non previste');
    const ind = p.getIndices();
    if (!ind) throw new Error('maglia senza indici: non prevista');
    if (fatti.has(ind)) continue;
    fatti.add(ind);
    const arr = ind.getArray();
    for (let k = 0; k + 2 < arr.length; k += 3) { const x = arr[k + 1]; arr[k + 1] = arr[k + 2]; arr[k + 2] = x; }
    ind.setArray(arr);
  }
}
await io.write(file, doc);
console.log('specchiato', file);
