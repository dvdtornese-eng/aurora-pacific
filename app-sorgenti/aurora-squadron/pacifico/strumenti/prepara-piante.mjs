// Aurora Squadron: Pacific 1942 — prepara le piante e le rocce di Davide (modelli Meshy) per il gioco (6/12).
// Davide: «non posso continuare a vedere quegli alberi fatti di quattro sfere». Da ogni modello Meshy (milioni di
// pixel di texture, migliaia di triangoli, un disco d'erba sotto gli alberi) esce una forma leggera in metri veri:
//   - il disco d'erba sotto gli alberi si toglie (la pianta sta sul suolo dell'isola, non su un piattino);
//   - il piede del tronco va nell'origine, l'altezza diventa quella vera (palma 9,5 m, albero 11 m…);
//   - due livelli di dettaglio: la forma «vicina» (qualche centinaio di triangoli) e la «media» (un quarto), per le
//     piante tra i 70 m e il limite delle sagome (vedi creaPiante in src/grafica/terra.js);
//   - come negli studi (riduci → apri le UV → cuoci, vedi cuoci-dettagli.mjs): le UV di Meshy sono a mille pezzetti e la
//     riduzione le strappa (chiome a strisce, rocce a macchie). Si saldano i vertici guardando solo la posizione, si
//     riduce, si aprono UV nuove con xatlas (le due forme in un'immagine sola, la media più piccola) e per ogni pixel si
//     prende il colore del punto più vicino del modello pieno di Meshy;
//   - la texture del colore a 512 px (JPEG), una per specie: sullo schermo una pianta è piccola;
//   - il colore medio della pianta (quello che si vede da lontano) negli extras: fa da fondo alle sagome.
// Il cespuglio non c'è tra i modelli di Davide: è la chioma dell'albero (i ciuffi tondi), bassa e schiacciata.
// Tutto finisce in un GLB solo, src/modelli/piante.glb, con una maglia per nome: palma, palma-media, albero, …
//
// Non fa parte della build: si usa a mano, una volta, quando cambia un modello (librerie in una cartella a parte, vedi
// alleggerisci-modello.mjs):
//   NODE_PATH=/tmp/gltf/node_modules node strumenti/prepara-piante.mjs CARTELLA_DEI_GLB_MESHY src/modelli/piante.glb
// I nomi dei file Meshy sono in SPECIE qui sotto. Niente compressione meshopt né Draco (la CSP non vuole WebAssembly).

import { createRequire } from 'node:module';
import { join as unisci } from 'node:path';
import { pathToFileURL } from 'node:url';
import * as THREE from 'three';
import { toCreasedNormals, mergeVertices } from 'three/addons/utils/BufferGeometryUtils.js';

const NM = process.env.NODE_PATH || process.cwd();
const richiedi = createRequire(unisci(NM, 'x.js'));
const { NodeIO, Document } = richiedi('@gltf-transform/core');
const { ALL_EXTENSIONS } = richiedi('@gltf-transform/extensions');
const { MeshoptSimplifier } = richiedi('meshoptimizer');
const sharp = richiedi('sharp');
// three-mesh-bvh vuole il suo three (quello della cartella delle librerie): solo per i punti più vicini
const T3 = richiedi('three');
const { MeshBVH } = richiedi('three-mesh-bvh');
const { default: creaXAtlas } = await import(pathToFileURL(unisci(NM, 'xatlas-wasm/dist/index.mjs')).href);

const [cartella, uscita] = process.argv.slice(2);
if (!cartella || !uscita) { console.error('uso: node prepara-piante.mjs CARTELLA_MESHY uscita.glb'); process.exit(1); }

// alto: metri dal piede alla cima (o, per le rocce, il lato lungo: `lungo`). vicino/media: triangoli voluti.
// disco: togli il piattino d'erba sotto il tronco. chioma: tieni solo i triangoli sopra questa frazione dell'altezza
// (il cespuglio), schiaccia: l'altezza diventa questa frazione della larghezza
const SPECIE = [
  { nome: 'palma', file: 'Meshy_AI_Leaning_Palm_Tree_20260329_texture.glb', alto: 9.5, vicino: 700, media: 170 },
  { nome: 'albero', file: 'Meshy_AI_tree_20251011_texture.glb', alto: 11, disco: true, vicino: 900, media: 260, mediaSloppy: true },
  { nome: 'cesp', file: 'Meshy_AI_tree_20251011_texture.glb', chioma: 0.5, largo: 2.8, schiaccia: 0.6, vicino: 320, media: 110, mediaSloppy: true },
  { nome: 'roccia', file: 'Meshy_AI_Low_Poly_Rock_Formation_20261117_texture.glb', lungo: 7, sloppy: true, vicino: 360, media: 90 },
];
const LATO_TEXTURE = 512, CUOCI = 1024, MEDIA_SCALA = 0.5;
// spigoli: sotto questo angolo la luce passa liscia da un triangolo all'altro (rocce più a spigoli)
const PIEGA = { roccia: 40, palma: 60, albero: 70, cesp: 70 };
// i colori di Meshy, aggiustati per l'isola (valori sRGB da 0 a 1). Visti in gioco il 6/12: il tronco della palma è
// arancione da cartone animato (da lontano la palma diventava un bastoncino arancio) e le fronde verde lime; la roccia è
// arenaria rossa, sul vulcano della base nemica sembrava una manciata di puntini rossi. Il tronco va verso il grigio-bruno
// delle palme da cocco, le fronde verso un verde più pieno, la roccia verso una pietra lavica grigia appena calda
const luma = (r, g, b) => 0.2126 * r + 0.7152 * g + 0.0722 * b;
const verso = (c, l, k) => c + (l - c) * k;
const GRADI = {
  palma: (r, g, b) => {
    const l = luma(r, g, b);
    if (r > g && g >= b * 0.9) return [verso(r, l, 0.55) * 0.82, verso(g, l, 0.55) * 0.82, verso(b, l, 0.55) * 0.85];   // tronco
    return [r * 0.78, g * 0.9, b * 0.85];   // fronde
  },
  roccia: (r, g, b) => { const l = luma(r, g, b); return [verso(r, l, 0.72) * 0.78, verso(g, l, 0.72) * 0.78, verso(b, l, 0.72) * 0.8]; },
};
const srgb = c => (c <= 0.0031308 ? c * 12.92 : 1.055 * Math.pow(c, 1 / 2.4) - 0.055);

await MeshoptSimplifier.ready;
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
const lin = c => (c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4));

// la maglia di un modello Meshy (una sola primitiva) in array semplici, con le trasformazioni dei nodi applicate
async function leggi(file) {
  const doc = await io.read(unisci(cartella, file));
  const r = doc.getRoot();
  const nodo = r.listNodes().find(n => n.getMesh());
  const prim = nodo.getMesh().listPrimitives()[0];
  const m = nodo.getWorldMatrix();
  const P = prim.getAttribute('POSITION'), N = prim.getAttribute('NORMAL'), U = prim.getAttribute('TEXCOORD_0');
  const n = P.getCount(), pos = new Float32Array(n * 3), nor = new Float32Array(n * 3), uv = new Float32Array(n * 2);
  const v = [0, 0, 0], w = [0, 0, 0], t = [0, 0];
  for (let i = 0; i < n; i++) {
    P.getElement(i, v); N.getElement(i, w); U.getElement(i, t);
    pos[i * 3] = m[0] * v[0] + m[4] * v[1] + m[8] * v[2] + m[12];
    pos[i * 3 + 1] = m[1] * v[0] + m[5] * v[1] + m[9] * v[2] + m[13];
    pos[i * 3 + 2] = m[2] * v[0] + m[6] * v[1] + m[10] * v[2] + m[14];
    const nx = m[0] * w[0] + m[4] * w[1] + m[8] * w[2], ny = m[1] * w[0] + m[5] * w[1] + m[9] * w[2], nz = m[2] * w[0] + m[6] * w[1] + m[10] * w[2];
    const l = Math.hypot(nx, ny, nz) || 1;
    nor[i * 3] = nx / l; nor[i * 3 + 1] = ny / l; nor[i * 3 + 2] = nz / l;
    uv[i * 2] = t[0]; uv[i * 2 + 1] = t[1];
  }
  const I = prim.getIndices();
  const idx = I ? Uint32Array.from(I.getArray()) : Uint32Array.from({ length: n }, (_, i) => i);
  const tex = prim.getMaterial().getBaseColorTexture();
  return { pos, nor, uv, idx, immagine: Buffer.from(tex.getImage()) };
}

// tiene solo i triangoli per cui `tieni(a, b, c)` (indici dei vertici) è vero
function filtra(m, tieni) {
  const out = [];
  for (let f = 0; f < m.idx.length; f += 3) if (tieni(m.idx[f], m.idx[f + 1], m.idx[f + 2])) out.push(m.idx[f], m.idx[f + 1], m.idx[f + 2]);
  m.idx = Uint32Array.from(out);
}
const Y = (m, i) => m.pos[i * 3 + 1];

// vertici usati, riquadro
function riquadro(m) {
  const mn = [1e9, 1e9, 1e9], mx = [-1e9, -1e9, -1e9];
  for (const i of m.idx) for (let k = 0; k < 3; k++) { mn[k] = Math.min(mn[k], m.pos[i * 3 + k]); mx[k] = Math.max(mx[k], m.pos[i * 3 + k]); }
  return { mn, mx };
}

// il colore medio della pianta come si vede: la texture letta al centro di ogni triangolo, pesata con l'area
async function coloreMedio(m, immagine) {
  const { data, info } = await sharp(immagine).removeAlpha().raw().toBuffer({ resolveWithObject: true });
  const somma = [0, 0, 0]; let peso = 0;
  for (let f = 0; f < m.idx.length; f += 3) {
    const [a, b, c] = [m.idx[f], m.idx[f + 1], m.idx[f + 2]];
    const ab = [0, 1, 2].map(k => m.pos[b * 3 + k] - m.pos[a * 3 + k]), ac = [0, 1, 2].map(k => m.pos[c * 3 + k] - m.pos[a * 3 + k]);
    const area = Math.hypot(ab[1] * ac[2] - ab[2] * ac[1], ab[2] * ac[0] - ab[0] * ac[2], ab[0] * ac[1] - ab[1] * ac[0]) / 2;
    const u = (m.uv[a * 2] + m.uv[b * 2] + m.uv[c * 2]) / 3, v = (m.uv[a * 2 + 1] + m.uv[b * 2 + 1] + m.uv[c * 2 + 1]) / 3;
    const x = Math.min(info.width - 1, Math.max(0, Math.floor((u - Math.floor(u)) * info.width)));
    const y = Math.min(info.height - 1, Math.max(0, Math.floor((v - Math.floor(v)) * info.height)));
    const p = (y * info.width + x) * info.channels;
    for (let k = 0; k < 3; k++) somma[k] += lin(data[p + k] / 255) * area;
    peso += area;
  }
  return somma.map(s => +(s / peso).toFixed(4));
}


// i vertici saldati guardando solo la posizione (le cuciture delle UV di Meshy non servono più): indici sui punti
function salda(m) {
  const chiave = new Map(), pos = [], rimappa = new Int32Array(m.pos.length / 3).fill(-1), idx = [];
  const q = x => Math.round(x * 1e4);
  for (const i of m.idx) {
    if (rimappa[i] >= 0) continue;
    const k = `${q(m.pos[i * 3])},${q(m.pos[i * 3 + 1])},${q(m.pos[i * 3 + 2])}`;
    let j = chiave.get(k);
    if (j === undefined) { j = pos.length / 3; chiave.set(k, j); pos.push(m.pos[i * 3], m.pos[i * 3 + 1], m.pos[i * 3 + 2]); }
    rimappa[i] = j;
  }
  // i triangoli doppi (le due facce di una foglia sottile, una sull'altra) restano una volta sola: il materiale delle
  // palme è a due facce. Due copie nello stesso posto mandano in crisi xatlas e fanno lo «z-fighting»
  const visti = new Set();
  for (let f = 0; f < m.idx.length; f += 3) {
    const a = rimappa[m.idx[f]], b = rimappa[m.idx[f + 1]], c = rimappa[m.idx[f + 2]];
    if (a === b || b === c || a === c) continue;
    const k = [a, b, c].sort((x, y) => x - y).join(',');
    if (visti.has(k)) continue;
    visti.add(k);
    idx.push(a, b, c);
  }
  return { pos: Float32Array.from(pos), idx: Uint32Array.from(idx) };
}

// riduce fino a `voluti` triangoli (solo la forma). Se i pezzi staccati (foglie, ciuffi) non lo lasciano, toglie i più
// piccoli (Prune), con un errore che cresce a passi: con l'errore pieno toglierebbe tutto
function riduci(w, voluti, sloppy = false) {
  if (voluti * 3 >= w.idx.length) return { idx: w.idx, errore: 0 };
  const scala = MeshoptSimplifier.getScale(w.pos, 3);
  // la roccia: migliaia di schegge staccate, la riduzione normale non le può fondere. Si raggruppano i vertici vicini
  // (come una griglia), senza guardare chi è collegato a chi: per una roccia a spigoli va benissimo
  // (il numero voluto è solo indicativo: si chiede di più finché si resta sotto)
  if (sloppy) {
    let meglio = null;
    for (let t = voluti; t < voluti * 30 && t * 3 <= w.idx.length; t = Math.ceil(t * 1.3)) {
      const [r, e] = MeshoptSimplifier.simplifySloppy(w.idx, w.pos, 3, null, t * 3, 1);
      if (r.length / 3 > voluti * 1.15) break;
      meglio = { idx: r, errore: e * scala };
    }
    return meglio;
  }
  let [idx, errore] = MeshoptSimplifier.simplify(w.idx, w.pos, 3, voluti * 3, 1, []);
  for (const e of [0.01, 0.02, 0.035, 0.05, 0.08]) {
    if (idx.length / 3 <= voluti * 1.15) break;
    const [r, er] = MeshoptSimplifier.simplify(w.idx, w.pos, 3, voluti * 3, e, ['Prune']);
    if (r.length && r.length < idx.length) { idx = r; errore = er; }
  }
  return { idx, errore: errore * scala };
}

// solo i vertici usati, rinumerati
function compatta(w, idx) {
  const mappa = new Map(), pos = [], nuovi = new Uint32Array(idx.length);
  idx.forEach((v, k) => {
    let j = mappa.get(v);
    if (j === undefined) { j = mappa.size; mappa.set(v, j); pos.push(w.pos[v * 3], w.pos[v * 3 + 1], w.pos[v * 3 + 2]); }
    nuovi[k] = j;
  });
  return { pos: Float32Array.from(pos), idx: nuovi };
}

// texture decodificata (RGB) e lettura bilineare con UV glTF (v verso il basso dell'immagine)
async function decodifica(immagine) {
  const { data, info } = await sharp(immagine).removeAlpha().raw().toBuffer({ resolveWithObject: true });
  return { data, w: info.width, h: info.height };
}
function leggiTexture(t, u, v, out) {
  u -= Math.floor(u); v -= Math.floor(v);
  const x = u * t.w - 0.5, y = v * t.h - 0.5, x0 = Math.floor(x), y0 = Math.floor(y), fx = x - x0, fy = y - y0;
  for (let k = 0; k < 3; k++) out[k] = 0;
  for (const [dx, dy, p] of [[0, 0, (1 - fx) * (1 - fy)], [1, 0, fx * (1 - fy)], [0, 1, (1 - fx) * fy], [1, 1, fx * fy]]) {
    const xx = Math.min(t.w - 1, Math.max(0, x0 + dx)), yy = Math.min(t.h - 1, Math.max(0, y0 + dy)), o = (yy * t.w + xx) * 3;
    for (let k = 0; k < 3; k++) out[k] += t.data[o + k] * p;
  }
}

// le due forme (vicina e media) con UV nuove in un'immagine sola, le normali con gli spigoli, e il colore cotto dal
// modello pieno `m` (posizioni già in metri, UV e texture di Meshy)
async function cuociSpecie(s, m, forme) {
  const xatlas = await creaXAtlas(), atlas = xatlas.createAtlas();
  forme.forEach((f, k) => {
    const err = atlas.addMesh({ positions: k ? f.pos.map(x => x * MEDIA_SCALA) : f.pos, indices: f.idx });
    if (err !== 0) throw new Error('xatlas: ' + xatlas.addMeshErrorString(err));
  });
  atlas.generate({ maxIterations: 2 }, { resolution: CUOCI, padding: 4, texelsPerUnit: 0, bilinear: true, rotateCharts: true });
  if (atlas.atlasCount !== 1) throw new Error(`xatlas ha fatto ${atlas.atlasCount} immagini invece di una (${atlas.width}×${atlas.height}, pezzi ${atlas.chartCount}, maglie ${atlas.meshCount}; forme ${forme.map(f => `${f.pos.length / 3}v ${f.idx.length / 3}t`)})`);
  const W = atlas.width, H = atlas.height;
  const geos = forme.map((f, k) => {
    const am = atlas.getMesh(k), n = am.vertexCount, P = new Float32Array(n * 3), U = new Float32Array(n * 2);
    for (let i = 0; i < n; i++) {
      const v = am.vertices[i];
      P.set(f.pos.subarray(v.xref * 3, v.xref * 3 + 3), i * 3);
      U[i * 2] = v.uv[0] / W; U[i * 2 + 1] = v.uv[1] / H;
    }
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.BufferAttribute(P, 3));
    g.setAttribute('uv', new THREE.BufferAttribute(U, 2));
    g.setIndex(new THREE.BufferAttribute(Uint32Array.from(am.indices), 1));
    // normali con gli spigoli, poi di nuovo con gli indici (i vertici uguali in tutto si fondono)
    const piega = toCreasedNormals(g, (PIEGA[s.nome] || 60) * Math.PI / 180);
    return mergeVertices(piega, 1e-5);
  });
  atlas.destroy();

  // per i punti più vicini sul modello pieno
  const geoBVH = new T3.BufferGeometry();
  geoBVH.setAttribute('position', new T3.BufferAttribute(m.pos, 3));
  geoBVH.setIndex(new T3.BufferAttribute(m.idx, 1));
  const bvh = new MeshBVH(geoBVH), tex = await decodifica(m.immagine);
  const tri = new T3.Triangle(), a = new T3.Vector3(), b = new T3.Vector3(), c = new T3.Vector3(), bc = new T3.Vector3(), pp = new T3.Vector3();
  const colori = new Float32Array(CUOCI * CUOCI * 3), fatto = new Uint8Array(CUOCI * CUOCI), px = [0, 0, 0], trovato = {};
  let punti = 0;
  geos.forEach(g => {
    const P = g.attributes.position.array, U = g.attributes.uv.array, I = g.index.array;
    for (let f = 0; f < I.length; f += 3) {
      const i0 = I[f], i1 = I[f + 1], i2 = I[f + 2];
      const x0 = U[i0 * 2] * CUOCI, y0 = U[i0 * 2 + 1] * CUOCI, x1 = U[i1 * 2] * CUOCI, y1 = U[i1 * 2 + 1] * CUOCI, x2 = U[i2 * 2] * CUOCI, y2 = U[i2 * 2 + 1] * CUOCI;
      const area = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0);
      if (Math.abs(area) < 1e-12) continue;
      const minX = Math.max(0, Math.floor(Math.min(x0, x1, x2))), maxX = Math.min(CUOCI - 1, Math.ceil(Math.max(x0, x1, x2)));
      const minY = Math.max(0, Math.floor(Math.min(y0, y1, y2))), maxY = Math.min(CUOCI - 1, Math.ceil(Math.max(y0, y1, y2)));
      for (let j = minY; j <= maxY; j++) for (let i = minX; i <= maxX; i++) {
        const qx = i + 0.5, qy = j + 0.5;
        const b0 = ((x1 - qx) * (y2 - qy) - (x2 - qx) * (y1 - qy)) / area, b1 = ((x2 - qx) * (y0 - qy) - (x0 - qx) * (y2 - qy)) / area, b2 = 1 - b0 - b1;
        if (b0 < -1e-4 || b1 < -1e-4 || b2 < -1e-4) continue;
        pp.set(P[i0 * 3] * b0 + P[i1 * 3] * b1 + P[i2 * 3] * b2, P[i0 * 3 + 1] * b0 + P[i1 * 3 + 1] * b1 + P[i2 * 3 + 1] * b2, P[i0 * 3 + 2] * b0 + P[i1 * 3 + 2] * b1 + P[i2 * 3 + 2] * b2);
        const vicino = bvh.closestPointToPoint(pp, trovato);
        if (!vicino) continue;
        const fa = vicino.faceIndex * 3, ia = m.idx[fa], ib = m.idx[fa + 1], ic = m.idx[fa + 2];
        a.fromArray(m.pos, ia * 3); b.fromArray(m.pos, ib * 3); c.fromArray(m.pos, ic * 3);
        tri.set(a, b, c).getBarycoord(vicino.point, bc);
        const u = m.uv[ia * 2] * bc.x + m.uv[ib * 2] * bc.y + m.uv[ic * 2] * bc.z, v = m.uv[ia * 2 + 1] * bc.x + m.uv[ib * 2 + 1] * bc.y + m.uv[ic * 2 + 1] * bc.z;
        leggiTexture(tex, u, v, px);
        const q = j * CUOCI + i;
        colori[q * 3] = px[0]; colori[q * 3 + 1] = px[1]; colori[q * 3 + 2] = px[2]; fatto[q] = 1; punti++;
      }
    }
  });
  // i bordi delle isole si allargano (i filtri e le mipmap non pescano il fondo nero)
  for (let giro = 0; giro < 12; giro++) {
    const nuovi = [];
    for (let j = 0; j < CUOCI; j++) for (let i = 0; i < CUOCI; i++) {
      const q = j * CUOCI + i;
      if (fatto[q]) continue;
      let n = 0, r = 0, g = 0, bb = 0;
      for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
        const x = i + dx, y = j + dy;
        if (x < 0 || y < 0 || x >= CUOCI || y >= CUOCI) continue;
        const o = y * CUOCI + x;
        if (fatto[o] === 1) { n++; r += colori[o * 3]; g += colori[o * 3 + 1]; bb += colori[o * 3 + 2]; }
      }
      if (n) nuovi.push(q, r / n, g / n, bb / n);
    }
    for (let k = 0; k < nuovi.length; k += 4) { const q = nuovi[k]; colori[q * 3] = nuovi[k + 1]; colori[q * 3 + 1] = nuovi[k + 2]; colori[q * 3 + 2] = nuovi[k + 3]; fatto[q] = 2; }
    for (let q = 0; q < fatto.length; q++) if (fatto[q] === 2) fatto[q] = 1;
  }
  // il resto (fuori dalle isole) col colore medio, per le mipmap più piccole
  const medio = [0, 0, 0]; let nm = 0;
  for (let q = 0; q < fatto.length; q++) if (fatto[q]) { for (let k = 0; k < 3; k++) medio[k] += colori[q * 3 + k]; nm++; }
  for (let k = 0; k < 3; k++) medio[k] /= Math.max(1, nm);
  const rgb = Buffer.alloc(CUOCI * CUOCI * 3), grado = GRADI[s.nome];
  for (let q = 0; q < fatto.length; q++) {
    let c = [0, 1, 2].map(k => (fatto[q] ? colori[q * 3 + k] : medio[k]) / 255);
    if (grado) c = grado(...c);
    for (let k = 0; k < 3; k++) rgb[q * 3 + k] = Math.round(Math.min(1, Math.max(0, c[k])) * 255);
  }
  const jpeg = await sharp(rgb, { raw: { width: CUOCI, height: CUOCI, channels: 3 } }).resize(LATO_TEXTURE, LATO_TEXTURE).jpeg({ quality: 86, mozjpeg: true }).toBuffer();
  if (process.env.PNG) await sharp(rgb, { raw: { width: CUOCI, height: CUOCI, channels: 3 } }).png().toFile(`${process.env.PNG}-${s.nome}.png`);
  return { geos, jpeg, punti };
}

const doc = new Document();
const buf = doc.createBuffer();
const scena = doc.createScene('piante');
const rapporto = [];
for (const s of SPECIE.filter(x => !process.env.SOLO || process.env.SOLO.split(',').includes(x.nome))) {
  const m = await leggi(s.file);
  let { mn, mx } = riquadro(m);
  let H = mx[1] - mn[1];
  // il disco d'erba: i triangoli bassi lontani dal tronco. L'asse del tronco: il centro dei vertici tra il 10 e il 20%
  // dell'altezza (lì c'è solo il tronco)
  const asse = (y0, y1) => {
    let sx = 0, sz = 0, n = 0;
    for (let i = 0; i < m.pos.length / 3; i++) { const y = Y(m, i); if (y > y0 && y < y1) { sx += m.pos[i * 3]; sz += m.pos[i * 3 + 2]; n++; } }
    return n ? [sx / n, sz / n] : [(mn[0] + mx[0]) / 2, (mn[2] + mx[2]) / 2];
  };
  if (s.disco) {
    const [ax, az] = asse(mn[1] + 0.1 * H, mn[1] + 0.2 * H);
    const fondo = mn[1] + 0.045 * H, raggio = 0.07 * H;
    filtra(m, (a, b, c) => {
      const cy = (Y(m, a) + Y(m, b) + Y(m, c)) / 3;
      const cx = (m.pos[a * 3] + m.pos[b * 3] + m.pos[c * 3]) / 3 - ax, cz = (m.pos[a * 3 + 2] + m.pos[b * 3 + 2] + m.pos[c * 3 + 2]) / 3 - az;
      return !(cy < fondo && Math.hypot(cx, cz) > raggio);
    });
  }
  if (s.chioma) {
    const taglio = mn[1] + s.chioma * H;
    filtra(m, (a, b, c) => Math.min(Y(m, a), Y(m, b), Y(m, c)) > taglio);
  }
  ({ mn, mx } = riquadro(m));
  H = mx[1] - mn[1];
  // il piede: per alberi e palme il centro del tronco in basso; per cespuglio e roccia il centro del riquadro
  const [px, pz] = s.disco || s.nome === 'palma' ? asse(mn[1], mn[1] + 0.04 * H) : [(mn[0] + mx[0]) / 2, (mn[2] + mx[2]) / 2];
  const largo = Math.max(mx[0] - mn[0], mx[2] - mn[2]);
  const k = s.alto ? s.alto / H : s.lungo ? s.lungo / largo : s.largo / largo;
  const ky = s.schiaccia ? (s.largo * s.schiaccia) / H : k;
  for (let i = 0; i < m.pos.length / 3; i++) {
    m.pos[i * 3] = (m.pos[i * 3] - px) * k;
    m.pos[i * 3 + 1] = (m.pos[i * 3 + 1] - mn[1]) * ky;
    m.pos[i * 3 + 2] = (m.pos[i * 3 + 2] - pz) * k;
    if (ky !== k) {   // schiacciata: le normali si correggono (inversa trasposta)
      const nx = m.nor[i * 3] / k, ny = m.nor[i * 3 + 1] / ky, nz = m.nor[i * 3 + 2] / k, l = Math.hypot(nx, ny, nz) || 1;
      m.nor[i * 3] = nx / l; m.nor[i * 3 + 1] = ny / l; m.nor[i * 3 + 2] = nz / l;
    }
  }
  // forma saldata, le due riduzioni, UV nuove e colore cotto dal modello pieno
  let colore = await coloreMedio(m, m.immagine);
  if (GRADI[s.nome]) colore = GRADI[s.nome](...colore.map(srgb)).map(c => +lin(Math.min(1, Math.max(0, c))).toFixed(4));
  const w = salda(m), prima = m.idx.length / 3;
  const ridotte = [riduci(w, s.vicino, s.sloppy), riduci(w, s.media, s.sloppy || s.mediaSloppy)];
  const { geos, jpeg, punti } = await cuociSpecie(s, m, ridotte.map(r => compatta(w, r.idx)));
  const tex = doc.createTexture(s.nome).setImage(jpeg).setMimeType('image/jpeg');
  const mat = doc.createMaterial(s.nome).setBaseColorTexture(tex).setMetallicFactor(0).setRoughnessFactor(1).setDoubleSided(s.nome === 'palma');
  const acc = (arr, tipo) => doc.createAccessor().setArray(arr).setType(tipo).setBuffer(buf);
  geos.forEach((g, k) => {
    const nome = k ? s.nome + '-media' : s.nome;
    const P = g.attributes.position.array, I = g.index.array;
    const prim = doc.createPrimitive()
      .setAttribute('POSITION', acc(Float32Array.from(P), 'VEC3')).setAttribute('NORMAL', acc(Float32Array.from(g.attributes.normal.array), 'VEC3'))
      .setAttribute('TEXCOORD_0', acc(Float32Array.from(g.attributes.uv.array), 'VEC2'))
      .setIndices(acc(P.length / 3 > 65535 ? Uint32Array.from(I) : Uint16Array.from(I), 'SCALAR')).setMaterial(mat);
    scena.addChild(doc.createNode(nome).setMesh(doc.createMesh(nome).addPrimitive(prim).setExtras({ colore })));
    g.computeBoundingBox();
    const z = g.boundingBox.getSize(new THREE.Vector3());
    rapporto.push(`${nome}: ${prima} → ${I.length / 3} triangoli, ${P.length / 3} vertici, errore ${ridotte[k].errore.toFixed(3)} m, ` +
      `misure ${z.x.toFixed(1)}×${z.y.toFixed(1)}×${z.z.toFixed(1)} m, colore ${colore}`);
  });
  rapporto.push(`  texture ${s.nome}: ${(jpeg.length / 1024).toFixed(0)} kB, ${punti} punti cotti`);
}
await io.write(uscita, doc);
console.log(rapporto.join('\n'));
