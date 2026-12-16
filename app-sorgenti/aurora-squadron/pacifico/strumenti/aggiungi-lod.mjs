// Aurora Squadron: Pacific 1942 — aggiunge a un modello del gioco (già passato da alleggerisci-modello.mjs) una sua
// copia molto più leggera, «da lontano» (LOD): un secondo nodo di nome `lod`, con gli stessi colori e lo STESSO
// materiale (la stessa immagine dell'atlante, nessun byte di texture in più). Il file cresce di poche decine di kB.
//
// Perché (1/12, Davide: «invece del modello 3D che ti ho dato vedo quei modelli a cubi»): da lontano, e quando gli
// aerei vicini sono tanti (le incursioni da 12 G3M), il gioco disegnava le sagome fatte in codice per stare nel tetto
// di triangoli del telefono. Ora usa questa copia: la stessa forma e la stessa livrea, con un decimo dei triangoli.
// Il gioco la legge in grafica/flotta.js (prepara); se un file non ce l'ha, resta la sagoma in codice.
//
// Non fa parte della build: si usa a mano quando cambia un modello, con le stesse librerie di alleggerisci-modello.mjs:
//   NODE_PATH=/tmp/gltf/node_modules node aggiungi-lod.mjs modello.glb TRIANGOLI
// Il file si riscrive al suo posto; se ha già un `lod`, quello vecchio si toglie prima.

import { createRequire } from 'node:module';
import { join as unisci } from 'node:path';

const richiedi = createRequire(unisci(process.env.NODE_PATH || process.cwd(), 'x.js'));
const { NodeIO } = richiedi('@gltf-transform/core');
const { ALL_EXTENSIONS } = richiedi('@gltf-transform/extensions');
const { prune, weld, quantize, dequantize } = richiedi('@gltf-transform/functions');
const { MeshoptSimplifier } = richiedi('meshoptimizer');

const [file, quantiTxt] = process.argv.slice(2);
if (!file || !quantiTxt) { console.error('uso: node aggiungi-lod.mjs modello.glb TRIANGOLI'); process.exit(1); }
const voluti = Number(quantiTxt);

await MeshoptSimplifier.ready;
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
const triangoli = p => (p.getIndices() ? p.getIndices().getCount() : p.getAttribute('POSITION').getCount()) / 3;

// il file da completare (A) e una sua copia da semplificare (B)
const A = await io.read(file), B = await io.read(file);
for (const doc of [A, B]) {
  // via il lod di un passaggio precedente
  for (const n of doc.getRoot().listNodes()) if (n.getName() === 'lod') { n.getMesh()?.dispose(); n.dispose(); }
  await doc.transform(prune());
}
const nodiA = A.getRoot().listNodes().filter(n => n.getMesh()), nodiB = B.getRoot().listNodes().filter(n => n.getMesh());
if (nodiA.length !== 1) { console.error('serve un modello con una sola maglia (passarlo prima da alleggerisci-modello.mjs)'); process.exit(1); }
const primoA = nodiA[0].getMesh().listPrimitives()[0];
const prima = triangoli(primoA);

// B: si toglie la compressione dei numeri, si saldano i vertici uguali e si semplifica fino ai triangoli voluti con
// meshoptimizer «permissivo»: può unire vertici anche lungo i bordi dei riquadri dell'atlante, finché la texture e i
// colori non si spostano troppo (ne pesa l'errore insieme alla forma). Senza, i modelli di Meshy (centinaia di riquadri)
// non scendevano sotto il 90%.
await B.transform(dequantize(), weld());
const nodoB = nodiB[0], pB = nodoB.getMesh().listPrimitives()[0];
const posB = pB.getAttribute('POSITION'), uvB = pB.getAttribute('TEXCOORD_0'), colB = pB.getAttribute('COLOR_0');
const nv = posB.getCount();
const P = new Float32Array(nv * 3), t = [0, 0, 0, 0];
for (let i = 0; i < nv; i++) { posB.getElement(i, t); P[i * 3] = t[0]; P[i * 3 + 1] = t[1]; P[i * 3 + 2] = t[2]; }
// attributi pesati: UV (quanto si sposta la texture) e colore dei vertici
const pesi = [], STRIDE = (uvB ? 2 : 0) + (colB ? 3 : 0);
if (uvB) pesi.push(Number(process.env.PESO_UV || 1), Number(process.env.PESO_UV || 1));
if (colB) pesi.push(0.5, 0.5, 0.5);
const At = new Float32Array(Math.max(1, nv * STRIDE));
for (let i = 0; i < nv; i++) {
  let k = i * STRIDE;
  if (uvB) { uvB.getElement(i, t); At[k++] = t[0]; At[k++] = t[1]; }
  if (colB) { colB.getElement(i, t); At[k++] = t[0]; At[k++] = t[1]; At[k++] = t[2]; }
}
const I = new Uint32Array(pB.getIndices().getArray());

// Le «lastre» restano intere: pezzi staccati dal resto, fatti di pochi triangoli tutti sullo stesso piano (di solito
// un triangolo con il suo rovescio). Per il semplificatore unire due loro vertici non costa nulla (la forma resta sul
// piano), quindi le toglieva per prime: così il B-17 da lontano perdeva la deriva di coda, che nel modello è proprio
// un triangolo doppio (5/12, «ai B-17 lontani manca la coda»). Se ne bloccano i vertici: pochi, e la sagoma resta.
const padre = Int32Array.from({ length: nv }, (_, i) => i);
const radice = i => { while (padre[i] !== i) { padre[i] = padre[padre[i]]; i = padre[i]; } return i; };
for (let k = 0; k < I.length; k += 3) { const a = radice(I[k]); padre[radice(I[k + 1])] = a; padre[radice(I[k + 2])] = a; }
const pezzi = new Map();
for (let k = 0; k < I.length; k += 3) { const r = radice(I[k]); if (!pezzi.has(r)) pezzi.set(r, []); pezzi.get(r).push(k); }
const normale = k => {
  const a = I[k] * 3, b = I[k + 1] * 3, c = I[k + 2] * 3;
  const u = [P[b] - P[a], P[b + 1] - P[a + 1], P[b + 2] - P[a + 2]], v = [P[c] - P[a], P[c + 1] - P[a + 1], P[c + 2] - P[a + 2]];
  const m = [u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0]], l = Math.hypot(...m) || 1;
  return m.map(x => x / l);
};
const bloccati = new Uint8Array(nv);
let lastre = 0;
for (const tri of pezzi.values()) {
  if (tri.length > 8) continue;
  const n0 = normale(tri[0]);
  if (!tri.every(k => { const n1 = normale(k); return Math.abs(n1[0] * n0[0] + n1[1] * n0[1] + n1[2] * n0[2]) > 0.999; })) continue;
  lastre++;
  for (const k of tri) bloccati[I[k]] = bloccati[I[k + 1]] = bloccati[I[k + 2]] = 1;
}

const errore = Number(process.env.ERRORE || 0.05);
const [nuovi, errFatto] = MeshoptSimplifier.simplifyWithAttributes(I, P, 3, STRIDE ? At : new Float32Array(nv), STRIDE || 1, STRIDE ? pesi : [],
  lastre ? bloccati : null, Math.min(I.length, Math.round(voluti) * 3), errore, ['Permissive', 'Prune']);
if (lastre) console.log('lastre tenute intere:', lastre);
pB.getIndices().setArray(nv > 65535 ? new Uint32Array(nuovi) : new Uint16Array(nuovi));
// via i vertici che nessun triangolo usa più
const usati = new Int32Array(nv).fill(-1);
let n = 0;
for (const i of nuovi) if (usati[i] < 0) usati[i] = n++;
for (const s of pB.listSemantics()) {
  const a = pB.getAttribute(s), dim = a.getElementSize(), vecchio = a.getArray();
  const nuovo = new vecchio.constructor(n * dim);
  for (let i = 0; i < nv; i++) if (usati[i] >= 0) for (let c = 0; c < dim; c++) nuovo[usati[i] * dim + c] = vecchio[i * dim + c];
  a.setArray(nuovo);
}
const rifatti = new Uint32Array(nuovi.length);
for (let k = 0; k < nuovi.length; k++) rifatti[k] = usati[nuovi[k]];
pB.getIndices().setArray(n > 65535 ? rifatti : new Uint16Array(rifatti));
await B.transform(prune(), quantize({ quantizeColor: 8, quantizeTexcoord: 14 }));

// gli stessi dati in A: una maglia `lod` con il materiale del modello, su un nodo `lod` con la stessa posizione
// (la compressione dei numeri sposta la scala nel nodo: si copia la matrice del nodo di B)
const lod = A.createPrimitive().setMaterial(primoA.getMaterial()).setMode(pB.getMode());
const buf = A.getRoot().listBuffers()[0];
const copia = acc => A.createAccessor().setType(acc.getType()).setArray(acc.getArray().slice()).setNormalized(acc.getNormalized()).setBuffer(buf);
for (const s of pB.listSemantics()) lod.setAttribute(s, copia(pB.getAttribute(s)));
if (pB.getIndices()) lod.setIndices(copia(pB.getIndices()));
const maglia = A.createMesh('lod').addPrimitive(lod);
const nodo = A.createNode('lod').setMesh(maglia).setMatrix(nodoB.getMatrix());
const genitore = nodiA[0].getParentNode();
if (genitore) genitore.addChild(nodo);
else A.getRoot().listScenes()[0].addChild(nodo);
await io.write(file, A);
console.log(file.split('/').pop(), 'modello', Math.round(prima), 'triangoli, lod', Math.round(triangoli(lod)), `(errore relativo ${errFatto.toFixed(4)})`);
