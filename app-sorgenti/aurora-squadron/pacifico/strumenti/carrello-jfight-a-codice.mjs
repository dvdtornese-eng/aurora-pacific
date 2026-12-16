// Aurora Pacific — il carrello del JAPANESE FIGHTER costruito a codice (16/12). Il modello di Meshy vola già col carrello
// chiuso: non c'è niente da staccare con prepara-carrello.mjs, quindi gambe e ruote si disegnano qui (forme semplici,
// colori nei vertici) e si scrivono in src/modelli/carrello-jfight.glb, con la stessa struttura degli altri: un nodo per
// gamba col perno in cima e in extras.giro di quanto gira (radianti) per stare dentro. [DA VERIFICARE] la forma vera.
//   NODE_PATH=/tmp/gltf/node_modules node strumenti/carrello-jfight-a-codice.mjs src/modelli/carrello-jfight.glb
import { createRequire } from 'node:module';
import { join } from 'node:path';
const richiedi = createRequire(join(process.env.NODE_PATH || process.cwd(), 'x.js'));
const { NodeIO, Document } = richiedi('@gltf-transform/core');
const { ALL_EXTENSIONS } = richiedi('@gltf-transform/extensions');
const { quantize } = richiedi('@gltf-transform/functions');
const Q = Math.PI / 2;
const uscita = process.argv[2];

// metri, riferimento del gioco (muso −z, origine sull'asse dell'elica). Ruote principali sotto le ali a x ±2.0, z −0.9 (dietro i carenaggi delle armi);
// il fondo delle ruote a y −2.1 (`ruote` in sim/aerei-dati.js); ruotino di coda con il fondo a y −1.15 (muso alto a terra)
const PERNI = [
  { nome: 'Sinistra', perno: [-2.0, -0.75, -0.9], giro: [0, 0, Q], gamba: 1.0, raggio: 0.35, largo: 0.22 },
  { nome: 'Destra', perno: [2.0, -0.75, -0.9], giro: [0, 0, -Q], gamba: 1.0, raggio: 0.35, largo: 0.22 },
  { nome: 'Coda', perno: [0, -0.3, 3.75], giro: [Q, 0, 0], gamba: 0.7, raggio: 0.15, largo: 0.1 },
];
const GRIGIO = [0.3, 0.31, 0.33], NERO = [0.02, 0.02, 0.02], CERCHIO = [0.2, 0.21, 0.2];

// scatola e cilindro (asse x) come liste di triangoli con colore per vertice
function scatola(P, C, T, [cx, cy, cz], [sx, sy, sz], col) {
  const v = [];
  for (const i of [-1, 1]) for (const j of [-1, 1]) for (const k of [-1, 1]) v.push([cx + i * sx / 2, cy + j * sy / 2, cz + k * sz / 2]);
  const f = [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]];
  for (const q of f) { const b = P.length / 3; for (const n of q) { P.push(...v[n]); C.push(...col); } T.push(b, b + 1, b + 2, b, b + 2, b + 3); }
}
function cilindro(P, C, T, [cx, cy, cz], r, largo, col, N = 14) {
  const b = P.length / 3;
  for (let i = 0; i < N; i++) for (const x of [-largo / 2, largo / 2]) { const a = i / N * Math.PI * 2; P.push(cx + x, cy + Math.cos(a) * r, cz + Math.sin(a) * r); C.push(...col); }
  for (let i = 0; i < N; i++) { const a = b + 2 * i, c = b + 2 * ((i + 1) % N); T.push(a, c, a + 1, a + 1, c, c + 1); T.push(a, a + 1, c, c, a + 1, c + 1); }
  // i due fianchi della ruota (senza, la ruota si vede vuota): un ventaglio di triangoli per lato
  for (const [lato, x] of [[0, -largo / 2], [1, largo / 2]]) {
    const m = P.length / 3; P.push(cx + x, cy, cz); C.push(...col);
    for (let i = 0; i < N; i++) { const a = b + 2 * i + lato, c = b + 2 * ((i + 1) % N) + lato; T.push(m, a, c); T.push(m, c, a); }
  }
}

const doc = new Document(), buffer = doc.createBuffer(), scena = doc.createScene('carrello');
const materiale = doc.createMaterial('carrello').setRoughnessFactor(0.6).setMetallicFactor(0.3).setDoubleSided(true);
const acc = (tipo, dati) => doc.createAccessor().setType(tipo).setArray(dati).setBuffer(buffer);
for (const g of PERNI) {
  const P = [], C = [], T = [];
  scatola(P, C, T, [0, -g.gamba / 2, 0], [0.1, g.gamba, 0.14], GRIGIO);   // la gamba
  cilindro(P, C, T, [0, -g.gamba, 0], g.raggio, g.largo, NERO);            // la ruota
  cilindro(P, C, T, [0, -g.gamba, 0], g.raggio * 0.45, g.largo + 0.02, CERCHIO);   // il mozzo
  const maglia = doc.createMesh(g.nome).addPrimitive(doc.createPrimitive().setMaterial(materiale)
    .setIndices(acc('SCALAR', new Uint32Array(T))).setAttribute('POSITION', acc('VEC3', new Float32Array(P)))
    .setAttribute('COLOR_0', acc('VEC3', new Float32Array(C))));
  scena.addChild(doc.createNode('Carrello' + g.nome).setTranslation(g.perno).setExtras({ giro: g.giro }).addChild(doc.createNode().setMesh(maglia)));
}
await doc.transform(quantize());
await new NodeIO().registerExtensions(ALL_EXTENSIONS).write(uscita, doc);
console.log('scritto', uscita);
