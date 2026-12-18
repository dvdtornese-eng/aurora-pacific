// Aurora Squadron: Pacific 1942 — il carrello che esce e rientra (N2). Dal carrello tolto al modello di Meshy
// (prepara-caccia.mjs o prepara-p51.mjs con CARRELLO=pieno.glb) scrive src/modelli/carrello-ID.glb, letto da
// src/grafica/carrello.js. Non fa parte della build, si usa a mano dalla cartella pacifico/:
//   CARRELLO=/tmp/f4u-car.glb node strumenti/prepara-caccia.mjs f4u originale.glb /tmp/scarto.glb
//   node strumenti/prepara-carrello.mjs f4u /tmp/f4u-car.glb src/modelli/carrello-f4u.glb
// Ogni gamba diventa un nodo col perno in cima (dove esce dall'ala); il colore della texture è copiato nei vertici
// (niente texture: pochi KB per aereo); portelli interni, serbatoi e altri resti si scartano.

import { createRequire } from 'node:module';
import { join } from 'node:path';

const richiedi = createRequire(join(process.env.NODE_PATH || process.cwd(), 'x.js'));
const { NodeIO, Document } = richiedi('@gltf-transform/core');
const { ALL_EXTENSIONS } = richiedi('@gltf-transform/extensions');
const { weld, simplifyPrimitive, quantize } = richiedi('@gltf-transform/functions');
const { MeshoptSimplifier } = richiedi('meshoptimizer');
const sharp = richiedi('sharp');

const [id, entrata, uscita] = process.argv.slice(2);
// verso il rientro delle gambe principali: 'dentro' (verso la fusoliera) o 'dietro' (verso la coda)
const PRINCIPALI = { p51: 'dentro', p47: 'dentro', f4u: 'dietro', p38: 'dietro', a6m: 'dentro', tbf: 'dentro', f6f: 'dietro', b25: 'dietro', g3m: 'dietro', c47: 'dietro' };   // i bimotori: le gambe rientrano indietro, nelle gondole
if (!PRINCIPALI[id] || !entrata || !uscita) { console.error('uso: node prepara-carrello.mjs p51|p47|f4u|p38|a6m|tbf|f6f|b25|g3m|c47 carrello-pieno.glb uscita.glb'); process.exit(1); }
const TRIANGOLI = 1500;   // per gamba
// ALLINEA=Destra:0.15 sposta di quei metri in z (muso −z) la gamba indicata: serve quando le ruote del modello non sono allineate
// (il G4M di Meshy aveva la destra 15 cm più avanti della sinistra: controllo carrello-controllo.mjs, z ≤ 15 cm di differenza)
const ALLINEA = Object.fromEntries((process.env.ALLINEA || '').split(',').filter(Boolean).map(v => { const [n, m] = v.split(':'); return [n, +m]; }));
const Q = Math.PI / 2;

// metri, riferimento del gioco (muso −z, origine sull'asse dell'elica a metà lunghezza). giro = [x, y, z] in radianti a
// carrello tutto dentro
const PEZZI = [
  { nome: 'Sinistra', in: (x) => x < -0.8, giro: PRINCIPALI[id] === 'dentro' ? [0, 0, Q] : [-Q, 0, 0] },
  { nome: 'Destra', in: (x) => x > 0.8, giro: PRINCIPALI[id] === 'dentro' ? [0, 0, -Q] : [-Q, 0, 0] },
  { nome: 'Coda', in: (x, z) => Math.abs(x) < 0.45 && z > 1.5, giro: [Q, 0, 0] },
  { nome: 'Muso', in: (x, z) => Math.abs(x) < 0.45 && z < -2.5, giro: [-Q, 0, 0] },
];

await MeshoptSimplifier.ready;
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
const da = await io.read(entrata);
const prim = da.getRoot().listMeshes()[0].listPrimitives()[0];
const P = prim.getAttribute('POSITION'), N = prim.getAttribute('NORMAL'), UV = prim.getAttribute('TEXCOORD_0');
const indici = prim.getIndices().getArray();
const tex = await sharp(Buffer.from(prim.getMaterial().getBaseColorTexture().getImage()), { limitInputPixels: false })
  .removeAlpha().raw().toBuffer({ resolveWithObject: true });
const lineare = c => (c <= 0.04045 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4);   // glTF: i colori dei vertici sono lineari
function colore(u, v) {
  const { width: w, height: h, channels: k } = tex.info;
  const i = (Math.min(h - 1, Math.floor((v - Math.floor(v)) * h)) * w + Math.min(w - 1, Math.floor((u - Math.floor(u)) * w))) * k;
  return [0, 1, 2].map(c => lineare(tex.data[i + c] / 255));
}

const doc = new Document(), buffer = doc.createBuffer(), scena = doc.createScene('carrello');
const materiale = doc.createMaterial('carrello').setRoughnessFactor(0.6).setMetallicFactor(0.3).setDoubleSided(true);
const accessore = (tipo, dati) => doc.createAccessor().setType(tipo).setArray(dati).setBuffer(buffer);
const centro = t => [0, 1, 2].map(k => (P.getElement(indici[t], [])[k] + P.getElement(indici[t + 1], [])[k] + P.getElement(indici[t + 2], [])[k]) / 3);

for (const pezzo of PEZZI) {
  const nuovi = new Map(), pos = [], nor = [], col = [], tri = [];
  for (let t = 0; t < indici.length; t += 3) {
    const [x, , z] = centro(t);
    if (!pezzo.in(x, z)) continue;
    for (let c = 0; c < 3; c++) {
      const v = indici[t + c];
      if (!nuovi.has(v)) {
        nuovi.set(v, nuovi.size);
        pos.push(...P.getElement(v, [])); nor.push(...N.getElement(v, [])); col.push(...colore(...UV.getElement(v, [])));
      }
      tri.push(nuovi.get(v));
    }
  }
  if (tri.length < 30 || (pezzo.nome === 'Muso' && id !== 'p38' && id !== 'b25')) continue;   // solo il P-38 e il B-25 (triciclo) hanno il ruotino davanti
  // il perno: in cima al pezzo, al centro di quello che sta negli ultimi 8 cm
  let cima = -Infinity;
  for (let i = 1; i < pos.length; i += 3) cima = Math.max(cima, pos[i]);
  let sx = 0, sz = 0, n = 0;
  for (let i = 0; i < pos.length; i += 3) if (pos[i + 1] > cima - 0.08) { sx += pos[i]; sz += pos[i + 2]; n++; }
  const perno = [sx / n, cima, sz / n];
  const posto = [perno[0], perno[1], perno[2] + (ALLINEA[pezzo.nome] || 0)];   // dove sta il nodo (la maglia resta com'è attorno al perno)
  for (let i = 0; i < pos.length; i++) pos[i] -= perno[i % 3];
  const maglia = doc.createMesh(pezzo.nome).addPrimitive(doc.createPrimitive().setMaterial(materiale)
    .setIndices(accessore('SCALAR', new Uint32Array(tri)))
    .setAttribute('POSITION', accessore('VEC3', new Float32Array(pos)))
    .setAttribute('NORMAL', accessore('VEC3', new Float32Array(nor)))
    .setAttribute('COLOR_0', accessore('VEC3', new Float32Array(col))));
  // due nodi: quello col perno gira nel gioco, quello sotto porta la maglia (quantize gli cambia posizione e scala)
  scena.addChild(doc.createNode('Carrello' + pezzo.nome).setTranslation(posto).setExtras({ giro: pezzo.giro })
    .addChild(doc.createNode().setMesh(maglia)));
  console.log(pezzo.nome, 'triangoli', tri.length / 3, 'perno', perno.map(v => v.toFixed(2)).join(' '));
}

await doc.transform(weld());
for (const m of doc.getRoot().listMeshes()) {
  const p = m.listPrimitives()[0], quanti = p.getIndices().getCount() / 3;
  if (quanti > TRIANGOLI) simplifyPrimitive(p, { simplifier: MeshoptSimplifier, ratio: TRIANGOLI / quanti, error: 0.05 });
}
await doc.transform(quantize());
await io.write(uscita, doc);
console.log('scritto', uscita, doc.getRoot().listMeshes().map(m => m.listPrimitives()[0].getIndices().getCount() / 3).join(' + '), 'triangoli');
