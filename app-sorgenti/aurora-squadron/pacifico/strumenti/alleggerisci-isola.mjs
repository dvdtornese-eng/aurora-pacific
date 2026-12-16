// Aurora Squadron: Pacific 1942 — alleggerisce il modello 3D di un'isola (rilievo vero scaricato da Sketchfab) per il
// telefono e ne ricava la «mappa delle quote» per la simulazione.
// A differenza di alleggerisci-modello.mjs qui la texture RESTA (ridotta a 1024 px, JPEG): un terreno visto da vicino
// ha bisogno del dettaglio del colore, i colori nei vertici sarebbero a chiazze.
//
// Esce:
//   uscita.glb   una maglia, un materiale con la sola texture del colore, triangoli ridotti a TRIANGOLI
//   uscita.json  la griglia delle quote (N × N celle sopra il rettangolo dell'isola, in decimetri, la quota più alta
//                di ogni cella): la legge sim/rilievi.js, così l'aereo tocca il monte dove si vede il monte, anche
//                prima che il modello arrivi e su qualsiasi dispositivo (numeri fissi, niente three.js)
//
// Non fa parte della build: si usa a mano, una volta (stesse librerie di alleggerisci-modello.mjs):
//   NODE_PATH=/tmp/gltf/node_modules node alleggerisci-isola.mjs originale.glb uscita TRIANGOLI [lato griglia, 64] [nodi,da,togliere]
// SCIOLTO=1 lascia muovere anche i bordi (i rilievi divisi in tanti pezzi non scendono altrimenti), ERRORE=0.01 ne
// accetta di più.
// Le misure restano quelle del file (i rilievi di qshiro sono in metri veri); la scala e la posizione nel mondo le
// decide sim/rilievi.js.

import { createRequire } from 'node:module';
import { join as unisci } from 'node:path';
import { writeFileSync } from 'node:fs';

const richiedi = createRequire(unisci(process.env.NODE_PATH || process.cwd(), 'x.js'));
const { NodeIO, getBounds } = richiedi('@gltf-transform/core');
const { ALL_EXTENSIONS } = richiedi('@gltf-transform/extensions');
const { prune, dedup, weld, flatten, join, simplify, quantize } = richiedi('@gltf-transform/functions');
const { MeshoptSimplifier } = richiedi('meshoptimizer');
const sharp = richiedi('sharp');

const [entrata, uscita, quantiTxt, latoTxt = '64', toglieTxt = ''] = process.argv.slice(2);
if (!entrata || !uscita || !quantiTxt) { console.error('uso: node alleggerisci-isola.mjs originale.glb uscita TRIANGOLI [lato] [nodi,da,togliere]'); process.exit(1); }
const voluti = Number(quantiTxt), N = Number(latoTxt);
const toglie = new Set(toglieTxt.split(',').filter(Boolean));

await MeshoptSimplifier.ready;
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
const doc = await io.read(entrata);
const r = doc.getRoot();
for (const n of r.listNodes()) if (toglie.has(n.getName())) { const giu = []; n.traverse(x => giu.push(x)); giu.reverse().forEach(x => x.dispose()); }
r.listAnimations().forEach(a => a.dispose());

// un solo materiale: la texture del colore del primo materiale che ne ha una, ridotta a 1024 px
const conTex = r.listMaterials().find(m => m.getBaseColorTexture());
const unico = doc.createMaterial('isola').setRoughnessFactor(1).setMetallicFactor(0).setBaseColorFactor([1, 1, 1, 1]);
if (conTex) {
  const t = conTex.getBaseColorTexture();
  const jpeg = await sharp(Buffer.from(t.getImage())).resize(1024, 1024, { fit: 'inside', withoutEnlargement: true }).jpeg({ quality: 82, mozjpeg: true }).toBuffer();
  unico.setBaseColorTexture(doc.createTexture('colore').setImage(new Uint8Array(jpeg)).setMimeType('image/jpeg'));
}
for (const m of r.listMeshes()) for (const p of m.listPrimitives()) {
  if (!p.getAttribute('POSITION') || p.getMode() !== 4) { p.dispose(); continue; }
  for (const s of p.listSemantics()) if (s !== 'POSITION' && s !== 'TEXCOORD_0') p.setAttribute(s, null);
  p.setMaterial(unico);
}
for (const m of r.listMaterials()) if (m !== unico) m.dispose();
await doc.transform(prune(), flatten(), join({ keepNamed: false }), weld(), dedup(), prune());

const conta = () => r.listMeshes().flatMap(m => m.listPrimitives()).reduce((s, p) => s + (p.getIndices() ? p.getIndices().getCount() : p.getAttribute('POSITION').getCount()) / 3, 0);
const prima = conta();
if (prima > voluti) await doc.transform(simplify({ simplifier: MeshoptSimplifier, ratio: voluti / prima, error: Number(process.env.ERRORE || 0.004), lockBorder: !process.env.SCIOLTO }));
// un rilievo fatto di tanti pezzi con le cuciture delle texture non scende abbastanza: semplificazione «grossolana»
// di meshoptimizer (unisce vertici vicini senza guardare i pezzi), che sul terreno visto dall'aereo non si nota
if (conta() > voluti * 1.15 && !process.env.SENZA_GROSSOLANA) {
  for (const p of r.listMeshes().flatMap(m => m.listPrimitives())) {
    const idx = p.getIndices(), pos = p.getAttribute('POSITION');
    const P = new Float32Array(pos.getCount() * 3), t = [0, 0, 0];
    for (let i = 0; i < pos.getCount(); i++) { pos.getElement(i, t); P.set(t, i * 3); }
    const nuovi = MeshoptSimplifier.simplifySloppy(new Uint32Array(idx.getArray()), P, 3, null, voluti * 3, 1)[0];
    idx.setArray(pos.getCount() > 65535 ? new Uint32Array(nuovi) : new Uint16Array(nuovi));
  }
  await doc.transform(prune());
}

// ---- griglia delle quote: per ogni cella la quota più alta dei triangoli che la toccano (coordinate del mondo del file)
const b = getBounds(r.getDefaultScene() || r.listScenes()[0]);
const x0 = b.min[0], z0 = b.min[2], dx = (b.max[0] - x0) / N, dz = (b.max[2] - z0) / N;
const H = new Float64Array((N + 1) * (N + 1)).fill(-1e9);
const nodo = r.listNodes().find(n => n.getMesh());
const M = nodo.getWorldMatrix();
const mondo = (v) => [M[0] * v[0] + M[4] * v[1] + M[8] * v[2] + M[12], M[1] * v[0] + M[5] * v[1] + M[9] * v[2] + M[13], M[2] * v[0] + M[6] * v[1] + M[10] * v[2] + M[14]];
for (const p of nodo.getMesh().listPrimitives()) {
  const pos = p.getAttribute('POSITION'), idx = p.getIndices().getArray(), t = [0, 0, 0];
  const V = []; for (let i = 0; i < pos.getCount(); i++) { pos.getElement(i, t); V.push(mondo(t)); }
  // i vertici della griglia (nodi, non celle) dentro ogni triangolo prendono la quota interpolata; più i vertici stessi
  const metti = (gx, gz, y) => { if (gx < 0 || gz < 0 || gx > N || gz > N) return; const k = gz * (N + 1) + gx; if (y > H[k]) H[k] = y; };
  for (const v of V) metti(Math.round((v[0] - x0) / dx), Math.round((v[2] - z0) / dz), v[1]);
  for (let i = 0; i < idx.length; i += 3) {
    const a = V[idx[i]], c = V[idx[i + 1]], d = V[idx[i + 2]];
    const gx0 = Math.ceil((Math.min(a[0], c[0], d[0]) - x0) / dx), gx1 = Math.floor((Math.max(a[0], c[0], d[0]) - x0) / dx);
    const gz0 = Math.ceil((Math.min(a[2], c[2], d[2]) - z0) / dz), gz1 = Math.floor((Math.max(a[2], c[2], d[2]) - z0) / dz);
    const den = (c[2] - d[2]) * (a[0] - d[0]) + (d[0] - c[0]) * (a[2] - d[2]);
    if (Math.abs(den) < 1e-9) continue;
    for (let gz = gz0; gz <= gz1; gz++) for (let gx = gx0; gx <= gx1; gx++) {
      const px = x0 + gx * dx, pz = z0 + gz * dz;
      const l1 = ((c[2] - d[2]) * (px - d[0]) + (d[0] - c[0]) * (pz - d[2])) / den;
      const l2 = ((d[2] - a[2]) * (px - d[0]) + (a[0] - d[0]) * (pz - d[2])) / den;
      const l3 = 1 - l1 - l2;
      if (l1 < -1e-6 || l2 < -1e-6 || l3 < -1e-6) continue;
      metti(gx, gz, l1 * a[1] + l2 * c[1] + l3 * d[1]);
    }
  }
}
// nodi senza triangoli (fuori dall'isola): fondo del modello
for (let k = 0; k < H.length; k++) if (H[k] < -1e8) H[k] = b.min[1];
writeFileSync(uscita + '.json', JSON.stringify({ x0: +x0.toFixed(2), z0: +z0.toFixed(2), x1: +b.max[0].toFixed(2), z1: +b.max[2].toFixed(2), n: N,
  y0: +b.min[1].toFixed(2), y1: +b.max[1].toFixed(2), dm: Array.from(H, h => Math.round(h * 10)) }));

await doc.transform(prune(), quantize({ quantizePosition: 16, quantizeTexcoord: 14 }));
await io.write(uscita + '.glb', doc);
console.log(uscita, 'triangoli', Math.round(prima), '→', Math.round(conta()), 'quote', N + 1, '×', N + 1, 'da', b.min[1].toFixed(1), 'a', b.max[1].toFixed(1));
