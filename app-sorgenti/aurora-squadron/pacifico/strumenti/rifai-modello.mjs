// Aurora Squadron: Pacific 1942 — rifà una nave (o un mezzo) del gioco da un modello «sorgente» pesante: forma leggera
// senza brandelli, texture nuova cotta dalla sorgente con le ombre negli angoli. Scrive un GLB con UNA maglia, UN
// materiale e UN'immagine (JPEG 1024), come vuole il gioco (vedi grafica/flotta.js).
//
// Perché (2/12, Davide: «le navi hanno problemi di poligoni», «texture o materiali per Akagi, Aki e Chungmu»):
// alleggerisci-modello.mjs semplifica la maglia insieme ai suoi colori. Sui modelli fatti di migliaia di pezzi e di
// texture a tessere i vertici non si saldano (ognuno ha il suo colore) e la semplificazione o si ferma (la Iowa restava
// a 32 mila triangoli) o, con GROSSOLANA, strappa i pezzi grandi. Qui si fa come negli studi:
//   1. FORMA     si saldano i vertici guardando solo la posizione, si tolgono i pezzi staccati più piccoli di PEZZI
//                (ringhiere, rivetti, antenne) e si semplifica rispettando la forma, alzando l'errore a giri finché si
//                arriva ai triangoli voluti. Mai la semplificazione «grossolana».
//   2. UV        la maglia leggera si «apre» in un'immagine sola con xatlas (ogni triangolo il suo posto, nessuna
//                ripetizione).
//   3. COTTURA   per ogni punto dell'immagine si cerca il punto più vicino della sorgente (BVH di three-mesh-bvh) e se
//                ne legge il colore: texture × colore del materiale × colore dei vertici. Poi si moltiplica per
//                l'occlusione (quanto cielo vede quel punto: raggi sulla maglia leggera, dai due lati perché il gioco
//                disegna le facce da entrambe le parti) e, per le navi, si dipinge la fascia scura al pelo dell'acqua.
//                Con PONTE=legno (l'Akagi) il ponte di volo diventa di tavole con le righe bianche.
//   4. USCITA    si cuoce a 2048 px, si allargano i bordi delle isole dell'immagine (i filtri non pescano il grigio di
//                fondo) e si riduce a 1024. Niente colori dei vertici (il gioco li mette bianchi da sé: 4 byte a vertice
//                in meno da scaricare); le normali le rifà il gioco (`pieghe`).
//
// Il colore si cuoce già schiarito con la `luce.k` che la nave aveva in FLOTTA (i file vecchi erano scurissimi e il
// gioco li schiariva nello shader): dopo, in FLOTTA, la nave rifatta tiene `luce: { k: 1 }` circa. Lo dice alla fine.
//
// Non fa parte della build: si usa a mano, una volta, quando cambia un modello (librerie in una cartella a parte):
//   mkdir /tmp/gltf && cd /tmp/gltf && npm i @gltf-transform/core@4 @gltf-transform/extensions@4 \
//     @gltf-transform/functions@4 meshoptimizer sharp three three-mesh-bvh xatlas-wasm
//   NODE_PATH=/tmp/gltf/node_modules node rifai-modello.mjs NOME sorgente.glb uscita.glb TRIANGOLI
// NOME è la voce di FLOTTA (akagi, iowa…): da lì si leggono il verso, la lunghezza e il pescaggio (per la linea
// d'acqua) e la vecchia `luce`. Variabili: PEZZI (0.006: frazione del modello sotto cui un pezzo staccato si toglie),
// ERRORE (0.01: errore di partenza), PONTE=legno (con PONTE_SOPRA, vedi sotto), OMBRA (0.5: quanto scuriscono gli angoli), FASCIA (0: niente fascia
// al pelo dell'acqua), CUOCI (2048), LATO (1024), TOGLI (nomi di nodi da togliere, con la virgola), SVELTO=1 (senza
// ombre, per le prove), SOTTILI=0 (canne e alberi semplificati come il resto), DIST (0.035: fin dove guardano le ombre).
// Sulle navi già leggere (Aki, Chungmu: 5–8 mila triangoli) PEZZI=0 e TRIANGOLI sopra quelli della sorgente: si rifà
// solo la texture, perché semplificandole si staccavano alberi e gru.
// Dopo: aggiungi-lod.mjs (la copia da lontano), poi controlla-modelli.mjs e le foto in vetrina.
//
// WebAssembly (xatlas, meshoptimizer) solo qui, sul computer: nel browser il GLB arriva già fatto (la CSP del sito
// non permette WebAssembly).

import { createRequire } from 'node:module';
import { join as unisci } from 'node:path';
import { pathToFileURL } from 'node:url';
import { FLOTTA } from '../src/grafica/flotta.js';

const NM = process.env.NODE_PATH || process.cwd();
const richiedi = createRequire(unisci(NM, 'x.js'));
const { NodeIO, Accessor } = richiedi('@gltf-transform/core');
const { ALL_EXTENSIONS } = richiedi('@gltf-transform/extensions');
const { dequantize, quantize, prune } = richiedi('@gltf-transform/functions');
const { MeshoptSimplifier } = richiedi('meshoptimizer');
const sharp = richiedi('sharp');
const THREE = richiedi('three');
const { MeshBVH } = richiedi('three-mesh-bvh');
const { default: creaXAtlas } = await import(pathToFileURL(unisci(NM, 'xatlas-wasm/dist/index.mjs')).href);

const [nome, entrata, uscita, quantiTxt] = process.argv.slice(2);
const conf = FLOTTA[nome];
if (!conf || !entrata || !uscita || !quantiTxt) {
  console.error('uso: node rifai-modello.mjs NOME(akagi, iowa… di FLOTTA) sorgente.glb uscita.glb TRIANGOLI');
  process.exit(1);
}
const voluti = Number(quantiTxt);
const PEZZI = Number(process.env.PEZZI ?? 0.006);
const OMBRA = Number(process.env.OMBRA ?? 0.5);
const CUOCI = Number(process.env.CUOCI || 2048), LATO = Number(process.env.LATO || 1024);
const toglie = new Set((process.env.TOGLI || '').split(',').filter(Boolean));
const kVecchio = conf.luce?.k ?? 1;
if (conf.luce?.gamma || conf.luce?.fondo) console.warn('attenzione: la luce di', nome, 'ha gamma o fondo: qui si cuoce solo k');

const lin = c => (c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4));
const srgb = c => (c <= 0.0031308 ? c * 12.92 : 1.055 * Math.pow(c, 1 / 2.4) - 0.055);
const LIN8 = Float32Array.from({ length: 256 }, (_, i) => lin(i / 255));

await MeshoptSimplifier.ready;
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
const doc = await io.read(entrata);
await doc.transform(dequantize());
const r = doc.getRoot();
r.listAnimations().forEach(a => a.dispose());

// ======================= 1. la sorgente: tutti i triangoli, in coordinate del mondo =======================
// (come flatten(): ogni nodo con la sua matrice; una maglia usata da più nodi conta più volte). Il `lod` di un file
// del gioco non si guarda. Per ogni vertice: posizione, UV della texture, colore (materiale × vertici, lineare) e il
// «pezzo» da cui viene (la sua texture).
const fonti = [];            // pezzi: { img: {data,w,h} | null, ripete, trasf }
const sPos = [], sUv = [], sCol = [], sPezzo = [], sIdx = [];
let nV = 0, scartati = 0;
const decodificate = new Map();
async function pixel(tex) {
  if (!decodificate.has(tex)) {
    const { data, info } = await sharp(Buffer.from(tex.getImage())).ensureAlpha().raw().toBuffer({ resolveWithObject: true });
    decodificate.set(tex, { data, w: info.width, h: info.height });
  }
  return decodificate.get(tex);
}
const daTogliere = n => { for (let x = n; x; x = x.getParentNode()) if (toglie.has(x.getName()) || x.getName() === 'lod') return true; return false; };
for (const nodo of r.listNodes()) {
  const maglia = nodo.getMesh();
  if (!maglia || daTogliere(nodo)) continue;
  const M = new THREE.Matrix4().fromArray(nodo.getWorldMatrix());
  for (const p of maglia.listPrimitives()) {
    const pos = p.getAttribute('POSITION');
    if (!pos || p.getMode() !== 4) continue;
    const mat = p.getMaterial();
    // il colore sta nella texture «base» o, nei modelli vecchi (specular-glossiness, la Iowa), in quella «diffuse»
    const sg = mat && !mat.getBaseColorTexture() && mat.getExtension('KHR_materials_pbrSpecularGlossiness');
    const fattore = mat ? (sg ? sg.getDiffuseFactor() : mat.getBaseColorFactor()) : [1, 1, 1, 1];
    // vetri e pezzi a buchi (ringhiere, reti): via, come in alleggerisci-modello.mjs
    if (mat && ((mat.getAlphaMode() === 'BLEND' && fattore[3] < 0.6) || mat.getAlphaMode() === 'MASK')) { scartati++; continue; }
    const info = mat && (sg ? sg.getDiffuseTextureInfo() : mat.getBaseColorTextureInfo());
    const tex = mat && (sg ? sg.getDiffuseTexture() : mat.getBaseColorTexture());
    const uv = tex ? p.getAttribute(`TEXCOORD_${info?.getTexCoord() || 0}`) : null;
    const col = p.getAttribute('COLOR_0');
    const tt = info?.getExtension?.('KHR_texture_transform');
    const pezzo = fonti.length;
    fonti.push({ img: tex && uv ? await pixel(tex) : null, trasf: tt ? { o: tt.getOffset(), s: tt.getScale(), r: tt.getRotation() } : null });
    const n = pos.getCount(), v = new THREE.Vector3(), t = [0, 0, 0, 0];
    for (let i = 0; i < n; i++) {
      pos.getElement(i, t); v.set(t[0], t[1], t[2]).applyMatrix4(M); sPos.push(v.x, v.y, v.z);
      if (uv) { uv.getElement(i, t); sUv.push(t[0], t[1]); } else sUv.push(0, 0);
      let c = [1, 1, 1];
      if (col) { t[3] = 1; col.getElement(i, t); c = [t[0], t[1], t[2]]; }
      sCol.push(fattore[0] * c[0], fattore[1] * c[1], fattore[2] * c[2]);
      sPezzo.push(pezzo);
    }
    const idx = p.getIndices(), I = idx ? idx.getArray() : null;
    // una matrice che specchia (scala negativa) rovescia il davanti delle facce: si rimette a posto l'ordine dei
    // vertici, perché la cottura cerca il davanti delle facce
    const specchio = M.determinant() < 0;
    for (let k = 0; k < (I ? I.length : n); k += 3) {
      const a = I ? I[k] : k, b = I ? I[k + 1] : k + 1, c = I ? I[k + 2] : k + 2;
      if (specchio) sIdx.push(nV + a, nV + c, nV + b); else sIdx.push(nV + a, nV + b, nV + c);
    }
    nV += n;
  }
}
const SP = Float32Array.from(sPos), SI = Uint32Array.from(sIdx);
console.log(`sorgente: ${SI.length / 3} triangoli, ${fonti.length} pezzi (${fonti.filter(f => f.img).length} con texture), scartati trasparenti ${scartati}`);

// ingombro e assi: la lunghezza sta lungo x o z secondo il verso di FLOTTA
const lo = [Infinity, Infinity, Infinity], hi = [-Infinity, -Infinity, -Infinity];
for (let i = 0; i < SP.length; i += 3) for (let k = 0; k < 3; k++) { lo[k] = Math.min(lo[k], SP[i + k]); hi[k] = Math.max(hi[k], SP[i + k]); }
const D = Math.hypot(hi[0] - lo[0], hi[1] - lo[1], hi[2] - lo[2]);
const asseL = conf.avanti[1] === 'x' ? 0 : 2, asseT = 2 - asseL;
// come prepara() in grafica/flotta.js: i pezzi d'artiglieria (flak, m71) si misurano sul lato orizzontale più lungo
const L = conf === FLOTTA.flak || conf === FLOTTA.m71 ? Math.max(hi[0] - lo[0], hi[2] - lo[2]) : hi[asseL] - lo[asseL];
const metro = L / conf.misura;            // un metro vero in unità del modello
console.log(`ingombro ${(hi[0] - lo[0]).toFixed(2)} × ${(hi[1] - lo[1]).toFixed(2)} × ${(hi[2] - lo[2]).toFixed(2)}, un metro = ${metro.toPrecision(3)} unità`);

// ======================= 2. la forma leggera =======================
// vertici saldati guardando solo la posizione (al centomillesimo del modello)
const q = D * 1e-5, chiave = new Map(), verso = new Int32Array(nV), lp = [];
for (let i = 0; i < nV; i++) {
  const k = `${Math.round(SP[i * 3] / q)},${Math.round(SP[i * 3 + 1] / q)},${Math.round(SP[i * 3 + 2] / q)}`;
  let j = chiave.get(k);
  if (j === undefined) { j = lp.length / 3; chiave.set(k, j); lp.push(SP[i * 3], SP[i * 3 + 1], SP[i * 3 + 2]); }
  verso[i] = j;
}
const LP = Float32Array.from(lp), nL = LP.length / 3;
let tri = [];
for (let k = 0; k < SI.length; k += 3) {
  const a = verso[SI[k]], b = verso[SI[k + 1]], c = verso[SI[k + 2]];
  if (a !== b && b !== c && a !== c) tri.push(a, b, c);
}
// i pezzi staccati (insiemi di triangoli collegati) più piccoli di PEZZI × il modello: via, sia dalla forma sia dai
// colori (così il ponte non prende il colore di una ringhiera che non c'è più)
const capo = Int32Array.from({ length: nL }, (_, i) => i);
const trova = i => { while (capo[i] !== i) { capo[i] = capo[capo[i]]; i = capo[i]; } return i; };
for (let k = 0; k < tri.length; k += 3) for (const j of [1, 2]) { const a = trova(tri[k]), b = trova(tri[k + j]); if (a !== b) capo[b] = a; }
const ingombro = new Map();
for (let i = 0; i < nL; i++) {
  const c = trova(i);
  let b = ingombro.get(c);
  if (!b) ingombro.set(c, b = [Infinity, Infinity, Infinity, -Infinity, -Infinity, -Infinity]);
  for (let a = 0; a < 3; a++) { b[a] = Math.min(b[a], LP[i * 3 + a]); b[a + 3] = Math.max(b[a + 3], LP[i * 3 + a]); }
}
const tenuto = new Uint8Array(nL);
for (let i = 0; i < nL; i++) { const b = ingombro.get(trova(i)); tenuto[i] = Math.hypot(b[3] - b[0], b[4] - b[1], b[5] - b[2]) >= PEZZI * D ? 1 : 0; }
const tutti = tri.length / 3;
tri = tri.filter((_, k, A) => tenuto[A[k - (k % 3)]]);
console.log(`pezzi staccati ${ingombro.size}: tolti i triangoli di quelli sotto il ${(PEZZI * 100).toFixed(1)}% (${tutti - tri.length / 3} su ${tutti})`);

// le parti lunghe e sottili (le canne dei cannoni, gli alberi): l'errore della semplificazione si misura sul modello
// intero, e un cilindro largo un metro si schiaccia in una riga per pochi decimi di errore. (2/12: la Iowa rifatta aveva
// le torri senza cannoni.) Quelle che si vedono (spesse almeno lo 0,2% del modello, lunghe almeno il 3%, sottili meno
// dell'1,2%: non le ringhiere né i fili) si semplificano da sole con un errore misurato su di loro, poi restano ferme.
const parti = new Map();
for (let k = 0; k < tri.length; k += 3) { const c = trova(tri[k]); if (!parti.has(c)) parti.set(c, []); parti.get(c).push(tri[k], tri[k + 1], tri[k + 2]); }
const sottili = [], resto = [];
for (const [c, I] of parti) {
  const b = ingombro.get(c), e = [b[3] - b[0], b[4] - b[1], b[5] - b[2]].sort((x, y) => y - x);
  if (process.env.SOTTILI !== '0' && e[0] > 0.03 * D && e[1] < 0.012 * D && e[2] > 0.002 * D) sottili.push({ I, e });
  else for (const v of I) resto.push(v);   // (6/12) non push(...I): un pezzo da un milione di indici sfonda la pila
}
// le più «grosse» prima, finché stanno in un quinto dei triangoli
sottili.sort((a, b) => b.e[0] * b.e[1] * b.e[2] - a.e[0] * a.e[1] * a.e[2]);
const fermi = [], blocca = new Uint8Array(nL);
for (const { I, e } of sottili) {
  const [J] = MeshoptSimplifier.simplify(Uint32Array.from(I), LP, 3, 0, e[2] * 0.12, ['ErrorAbsolute', 'Sparse']);
  if (fermi.length + J.length > voluti * 3 * 0.2) { for (const v of I) resto.push(v); continue; }
  for (const i of J) { fermi.push(i); blocca[i] = 1; }
}
console.log(`parti sottili tenute a parte: ${fermi.length / 3} triangoli`);

// semplificazione che rispetta la forma, con l'errore che raddoppia a ogni giro finché i triangoli tornano nel budget
// (le parti sottili ci sono, ferme: contano nel budget ma non si toccano)
let LI = Uint32Array.from([...fermi, ...resto]), errore = Number(process.env.ERRORE || 0.01), fatto = 0;
const vuoto = new Float32Array(nL);
while (LI.length / 3 > voluti * 1.04 && errore < 0.6) {
  [LI, fatto] = MeshoptSimplifier.simplifyWithAttributes(LI, LP, 3, vuoto, 1, [0], blocca, voluti * 3, errore, []);
  errore *= 2;
}
console.log(`forma: ${tri.length / 3} → ${LI.length / 3} triangoli (errore relativo ${fatto.toFixed(4)})`);
// vertici compatti
const nuovo = new Int32Array(nL).fill(-1), cp = [];
for (const i of LI) if (nuovo[i] < 0) { nuovo[i] = cp.length / 3; cp.push(LP[i * 3], LP[i * 3 + 1], LP[i * 3 + 2]); }
const FP = Float32Array.from(cp), FI = LI.map(i => nuovo[i]);

// ======================= 3. le UV con xatlas =======================
const xatlas = await creaXAtlas();
const atlas = xatlas.createAtlas();
const err = atlas.addMesh({ positions: FP, indices: FI });
if (err !== 0) throw new Error('xatlas: ' + xatlas.addMeshErrorString(err));
atlas.generate({ maxIterations: 2 }, { resolution: LATO, padding: 3, texelsPerUnit: 0, bilinear: true, rotateCharts: true });
if (atlas.atlasCount !== 1) throw new Error(`xatlas ha fatto ${atlas.atlasCount} immagini invece di una`);
const am = atlas.getMesh(0), W = atlas.width, H = atlas.height;
const nO = am.vertexCount, OP = new Float32Array(nO * 3), OU = new Float32Array(nO * 2), OI = Uint32Array.from(am.indices);
for (let i = 0; i < nO; i++) {
  const v = am.vertices[i];
  OP.set(FP.subarray(v.xref * 3, v.xref * 3 + 3), i * 3);
  OU[i * 2] = v.uv[0] / W; OU[i * 2 + 1] = v.uv[1] / H;
}
console.log(`uv: ${am.chartCount} isole, ${W}×${H}, uso ${(atlas.getUtilization ? atlas.getUtilization(0) * 100 : NaN).toFixed(0)}%`);
atlas.destroy();

// ======================= 4. la cottura =======================
// la sorgente (solo i triangoli tenuti) in un BVH, per il punto più vicino
const tieniS = [];
for (let k = 0; k < SI.length; k += 3) if (tenuto[verso[SI[k]]] && tenuto[verso[SI[k + 1]]] && tenuto[verso[SI[k + 2]]]) tieniS.push(SI[k], SI[k + 1], SI[k + 2]);
const gS = new THREE.BufferGeometry();
gS.setAttribute('position', new THREE.BufferAttribute(SP, 3));
gS.setIndex(new THREE.BufferAttribute(Uint32Array.from(tieniS), 1));
const bvhS = new MeshBVH(gS);
const IS = gS.index.array;          // il BVH riordina i triangoli: si legge l'indice dopo
const SU = Float32Array.from(sUv), SC = Float32Array.from(sCol), SZ = Int32Array.from(sPezzo);
// la maglia leggera, per l'occlusione
const gL = new THREE.BufferGeometry();
gL.setAttribute('position', new THREE.BufferAttribute(FP.slice(), 3));
gL.setIndex(new THREE.BufferAttribute(FI.slice(), 1));
const bvhL = new MeshBVH(gL);

// i punti dell'immagine: per ogni triangolo, i texel coperti (centro dentro, con un filo di margine)
const R = CUOCI, N = R * R;
const tP = new Float32Array(N * 3), tN = new Float32Array(N * 3), pieno = new Uint8Array(N);
for (let k = 0; k < OI.length; k += 3) {
  const [a, b, c] = [OI[k], OI[k + 1], OI[k + 2]];
  const ax = OU[a * 2] * R, ay = OU[a * 2 + 1] * R, bx = OU[b * 2] * R, by = OU[b * 2 + 1] * R, cx = OU[c * 2] * R, cy = OU[c * 2 + 1] * R;
  const den = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy);
  if (Math.abs(den) < 1e-12) continue;
  // normale della faccia
  const e1 = [0, 1, 2].map(i => OP[b * 3 + i] - OP[a * 3 + i]), e2 = [0, 1, 2].map(i => OP[c * 3 + i] - OP[a * 3 + i]);
  let nx = e1[1] * e2[2] - e1[2] * e2[1], ny = e1[2] * e2[0] - e1[0] * e2[2], nz = e1[0] * e2[1] - e1[1] * e2[0];
  const nl = Math.hypot(nx, ny, nz) || 1; nx /= nl; ny /= nl; nz /= nl;
  const m = 0.75 / Math.max(Math.abs(den) ** 0.5, 1);   // margine in coordinate baricentriche (circa mezzo texel)
  for (let y = Math.max(0, Math.floor(Math.min(ay, by, cy) - 1)); y <= Math.min(R - 1, Math.ceil(Math.max(ay, by, cy) + 1)); y++)
    for (let x = Math.max(0, Math.floor(Math.min(ax, bx, cx) - 1)); x <= Math.min(R - 1, Math.ceil(Math.max(ax, bx, cx) + 1)); x++) {
      const px = x + 0.5, py = y + 0.5;
      let w0 = ((by - cy) * (px - cx) + (cx - bx) * (py - cy)) / den, w1 = ((cy - ay) * (px - cx) + (ax - cx) * (py - cy)) / den, w2 = 1 - w0 - w1;
      const dentro = w0 >= 0 && w1 >= 0 && w2 >= 0;
      if (!dentro && (pieno[y * R + x] || w0 < -m || w1 < -m || w2 < -m)) continue;
      // fuori di poco: si porta sul bordo
      if (!dentro) { w0 = Math.max(0, w0); w1 = Math.max(0, w1); w2 = Math.max(0, w2); const s = w0 + w1 + w2; w0 /= s; w1 /= s; w2 /= s; }
      const j = y * R + x;
      for (let i = 0; i < 3; i++) tP[j * 3 + i] = w0 * OP[a * 3 + i] + w1 * OP[b * 3 + i] + w2 * OP[c * 3 + i];
      tN[j * 3] = nx; tN[j * 3 + 1] = ny; tN[j * 3 + 2] = nz;
      pieno[j] = dentro ? 2 : 1;
    }
}
let quanti = 0; for (let j = 0; j < N; j++) if (pieno[j]) quanti++;
console.log(`cottura ${R}×${R}: ${quanti} texel (${(quanti / N * 100).toFixed(0)}%)`);

// colore della sorgente in un punto: texture (bilineare, ripetuta se serve) × colore, lineare
const tri3 = new THREE.Triangle(), bari = new THREE.Vector3(), punto = new THREE.Vector3(), vicino = {};
function texel(img, u, v, out) {
  const fx = (((u % 1) + 1) % 1) * img.w - 0.5, fy = (((v % 1) + 1) % 1) * img.h - 0.5;
  const x0 = Math.floor(fx), y0 = Math.floor(fy), tx = fx - x0, ty = fy - y0;
  const X = [((x0 % img.w) + img.w) % img.w, (((x0 + 1) % img.w) + img.w) % img.w], Y = [((y0 % img.h) + img.h) % img.h, (((y0 + 1) % img.h) + img.h) % img.h];
  out[0] = out[1] = out[2] = 0;
  for (let yy = 0; yy < 2; yy++) for (let xx = 0; xx < 2; xx++) {
    const w = (xx ? tx : 1 - tx) * (yy ? ty : 1 - ty), o = (Y[yy] * img.w + X[xx]) * 4;
    out[0] += w * LIN8[img.data[o]]; out[1] += w * LIN8[img.data[o + 1]]; out[2] += w * LIN8[img.data[o + 2]];
  }
}
const colore = new Float32Array(N * 3), tc = [0, 0, 0];
const A3 = new THREE.Vector3(), B3 = new THREE.Vector3(), C3 = new THREE.Vector3();
// quale superficie della sorgente «vede» il texel: un raggio che arriva da fuori lungo la normale della maglia leggera
// (prima da un lato, poi dall'altro) e prende la prima faccia che gli mostra il davanti, entro GABBIA. Così una torre
// semplificata prende il colore della sua corazza, non quello dell'interno o del ponte sotto. Se nessun raggio trova
// niente, il punto più vicino.
const maxEstensione = Math.max(hi[0] - lo[0], hi[1] - lo[1], hi[2] - lo[2]);
const GABBIA = Math.max(1.5 * fatto * maxEstensione, 0.5 * metro);
const raggio = new THREE.Ray();
let t0 = Date.now(), daRaggio = 0;
for (let j = 0; j < N; j++) {
  if (!pieno[j]) continue;
  punto.set(tP[j * 3], tP[j * 3 + 1], tP[j * 3 + 2]);
  let colpo = null;
  for (const lato of [1, -1]) {
    raggio.direction.set(-tN[j * 3] * lato, -tN[j * 3 + 1] * lato, -tN[j * 3 + 2] * lato);
    raggio.origin.copy(punto).addScaledVector(raggio.direction, -GABBIA);
    colpo = bvhS.raycastFirst(raggio, THREE.FrontSide, 0, GABBIA * 2);
    if (colpo) break;
  }
  if (colpo) { vicino.faceIndex = colpo.faceIndex; vicino.point = colpo.point; daRaggio++; }
  else bvhS.closestPointToPoint(punto, vicino);
  const f = vicino.faceIndex, a = IS[f * 3], b = IS[f * 3 + 1], c = IS[f * 3 + 2];
  A3.fromArray(SP, a * 3); B3.fromArray(SP, b * 3); C3.fromArray(SP, c * 3);
  tri3.set(A3, B3, C3).getBarycoord(vicino.point, bari);
  if (!isFinite(bari.x)) bari.set(1 / 3, 1 / 3, 1 / 3);
  let rr = bari.x * SC[a * 3] + bari.y * SC[b * 3] + bari.z * SC[c * 3];
  let gg = bari.x * SC[a * 3 + 1] + bari.y * SC[b * 3 + 1] + bari.z * SC[c * 3 + 1];
  let bb = bari.x * SC[a * 3 + 2] + bari.y * SC[b * 3 + 2] + bari.z * SC[c * 3 + 2];
  const fonte = fonti[SZ[a]];
  if (fonte.img) {
    let u = bari.x * SU[a * 2] + bari.y * SU[b * 2] + bari.z * SU[c * 2], v = bari.x * SU[a * 2 + 1] + bari.y * SU[b * 2 + 1] + bari.z * SU[c * 2 + 1];
    if (fonte.trasf) {   // KHR_texture_transform: uv' = spostamento + rotazione(scala × uv)
      const { o, s, r: ang } = fonte.trasf, su = u * s[0], sv = v * s[1], co = Math.cos(ang), si = Math.sin(ang);
      u = o[0] + co * su + si * sv; v = o[1] - si * su + co * sv;
    }
    texel(fonte.img, u, v, tc); rr *= tc[0]; gg *= tc[1]; bb *= tc[2];
  }
  colore[j * 3] = rr * kVecchio; colore[j * 3 + 1] = gg * kVecchio; colore[j * 3 + 2] = bb * kVecchio;
}
console.log(`colori letti dalla sorgente in ${((Date.now() - t0) / 1000).toFixed(0)} s (gabbia ${(GABBIA / metro).toFixed(1)} m, dal raggio il ${(daRaggio / quanti * 100).toFixed(0)}%)`);

// occlusione: quanta parte del cielo vede il punto entro DIST (raggi a coseno, dai due lati, si tiene il lato più
// aperto). Cambia piano: si calcola su un texel ogni 2×2 (il primo pieno del quadratino) e vale per tutti e quattro;
// ogni quadratino ha i suoi raggi girati a caso. SVELTO=1 la salta (prove veloci della forma).
const DIST = Number(process.env.DIST || 0.035) * L, RAGGI = 8;
const ray = new THREE.Ray(), ao = new Float32Array(N).fill(1);
let seme = 12345;
const caso = () => ((seme = (seme * 1664525 + 1013904223) >>> 0) / 4294967296);
const u1 = new THREE.Vector3(), u2 = new THREE.Vector3(), nn = new THREE.Vector3();
t0 = Date.now();
for (let y = 0; y < R && !process.env.SVELTO; y += 2) for (let x = 0; x < R; x += 2) {
  const blocco = [y * R + x, y * R + x + 1, (y + 1) * R + x, (y + 1) * R + x + 1];
  const j = blocco.find(k => pieno[k]);
  if (j === undefined) continue;
  let meglio = 0;
  for (const lato of [1, -1]) {
    nn.set(tN[j * 3] * lato, tN[j * 3 + 1] * lato, tN[j * 3 + 2] * lato);
    u1.set(Math.abs(nn.x) < 0.9 ? 1 : 0, Math.abs(nn.x) < 0.9 ? 0 : 1, 0).cross(nn).normalize();
    u2.crossVectors(nn, u1);
    let liberi = 0;
    const giro = caso() * Math.PI * 2;
    for (let k = 0; k < RAGGI; k++) {
      const s = (k + caso()) / RAGGI, phi = giro + k * 2.39996, rad = Math.sqrt(s), z = Math.sqrt(1 - s);
      ray.direction.set(0, 0, 0).addScaledVector(u1, rad * Math.cos(phi)).addScaledVector(u2, rad * Math.sin(phi)).addScaledVector(nn, z);
      ray.origin.set(tP[j * 3], tP[j * 3 + 1], tP[j * 3 + 2]).addScaledVector(nn, D * 2e-4);
      if (!bvhL.raycastFirst(ray, THREE.DoubleSide, 0, DIST)) liberi++;
    }
    meglio = Math.max(meglio, liberi / RAGGI);
    if (meglio === 1) break;
  }
  for (const k of blocco) ao[k] = meglio;
}
console.log(`occlusione in ${((Date.now() - t0) / 1000).toFixed(0)} s`);

// la linea d'acqua (FLOTTA: il fondo dello scafo sta a `pescaggio` metri sotto il pelo dell'acqua)
const acqua = conf.tipo === 'nave' ? lo[1] + conf.pescaggio * metro : -Infinity;
const FASCIA = process.env.FASCIA === '0' ? 0 : 1;
// il ponte di volo (PONTE=legno): l'altezza con più area rivolta in alto, nella metà alta del modello
let ponte = null;
// PONTE_SOPRA (0.5): da che frazione dell'altezza si cerca il ponte. (6/12) Sulla portaerei di Meshy l'albero dell'isola
// è altissimo: il ponte sta al 38% dell'altezza e nella metà alta si trovava il tetto dell'isola. Lì PONTE_SOPRA=0.25
const PONTE_SOPRA = Number(process.env.PONTE_SOPRA || 0.5);
if (process.env.PONTE === 'legno') {
  const fette = 400, area = new Float64Array(fette), dy = (hi[1] - lo[1]) / fette;
  for (let k = 0; k < FI.length; k += 3) {
    const [a, b, c] = [FI[k], FI[k + 1], FI[k + 2]];
    const e1 = [0, 1, 2].map(i => FP[b * 3 + i] - FP[a * 3 + i]), e2 = [0, 1, 2].map(i => FP[c * 3 + i] - FP[a * 3 + i]);
    const n = [e1[1] * e2[2] - e1[2] * e2[1], e1[2] * e2[0] - e1[0] * e2[2], e1[0] * e2[1] - e1[1] * e2[0]], A = Math.hypot(...n) / 2;
    if (!A || Math.abs(n[1]) / (2 * A) < 0.97) continue;
    const y = (FP[a * 3 + 1] + FP[b * 3 + 1] + FP[c * 3 + 1]) / 3;
    if (y < lo[1] + (hi[1] - lo[1]) * PONTE_SOPRA) continue;
    area[Math.min(fette - 1, Math.floor((y - lo[1]) / dy))] += A;
  }
  const f = area.indexOf(Math.max(...area)), yPonte = lo[1] + (f + 0.5) * dy;
  // il ponte non è in piano (sull'Akagi scende di un paio di metri verso le estremità): la quota si cerca metro per
  // metro lungo la nave, tra 4 m sotto e 2 m sopra la quota più frequente, e si liscia; dove manca si prende dai vicini
  // si contano i texel (sono distribuiti come l'area, e stanno dove stanno: i triangoli lunghi del ponte semplificato
  // cadrebbero tutti nella fetta del loro baricentro) e si prende il livello piano PIÙ ALTO che abbia almeno un terzo
  // dei texel del livello più pieno: sotto il ponte ci sono ballatoi e piattaforme dei cannoni, sopra solo l'isola
  const passi = Math.ceil(conf.misura), mezzi = 24, quota = new Float64Array(passi).fill(NaN);
  const perFetta = Array.from({ length: passi }, () => new Float64Array(mezzi));
  for (let j = 0; j < N; j++) {
    if (!pieno[j] || Math.abs(tN[j * 3 + 1]) < 0.97) continue;
    const h = Math.floor(((tP[j * 3 + 1] - yPonte) / metro + 4) * 4), s = Math.floor((tP[j * 3 + asseL] - lo[asseL]) / metro);
    if (h >= 0 && h < mezzi && s >= 0 && s < passi) perFetta[s][h]++;
  }
  for (let s = 0; s < passi; s++) {
    const m = perFetta[s], massimo = Math.max(...m);
    if (massimo < 30) continue;
    let h = mezzi - 1;
    while (m[h] < massimo / 3) h--;
    quota[s] = yPonte + ((h + 0.5) / 4 - 4) * metro;
  }
  // i buchi (ascensori, isola) presi dal vicino più prossimo, poi una mediana su sette metri
  for (let s = 0; s < passi; s++) if (isNaN(quota[s])) {
    for (let d = 1; d < passi; d++) { const v = [quota[s - d], quota[s + d]].find(x => x !== undefined && !isNaN(x)); if (v !== undefined) { quota[s] = v; break; } }
  }
  const liscia = Float64Array.from(quota, (_, s) => { const v = []; for (let d = -3; d <= 3; d++) if (quota[s + d] !== undefined) v.push(quota[s + d]); return v.sort((p, q) => p - q)[v.length >> 1]; });
  ponte = { quota: liscia, tol: 0.6 * metro, passi };
  const fettaDi = l => Math.max(0, Math.min(passi - 1, Math.floor((l - lo[asseL]) / metro)));
  ponte.fettaDi = fettaDi;
  // il contorno del ponte, fetta per fetta lungo la nave (un metro): dove stanno i bordi
  const bordo = Array.from({ length: passi }, () => [Infinity, -Infinity]);
  let nPonte = 0;
  for (let j = 0; j < N; j++) {
    if (!pieno[j] || Math.abs(tN[j * 3 + 1]) < 0.9) continue;
    const s = fettaDi(tP[j * 3 + asseL]);
    if (Math.abs(tP[j * 3 + 1] - liscia[s]) > ponte.tol) continue;
    const t = tP[j * 3 + asseT];
    bordo[s][0] = Math.min(bordo[s][0], t); bordo[s][1] = Math.max(bordo[s][1], t); nPonte++;
  }
  ponte.bordo = bordo;
  const q = [0, 0.25, 0.5, 0.75, 0.99].map(p => ((liscia[Math.floor(p * passi)] - lo[1]) / metro).toFixed(1));
  const larghe = bordo.filter(([a, b]) => b > a).map(([a, b]) => (b - a) / metro).sort((p, r) => p - r);
  console.log(`ponte di volo: quota dal fondo ${q.join(' / ')} m, ${nPonte} texel, larghezza mediana ${larghe[larghe.length >> 1]?.toFixed(1)} m`);
}
const rumore = (a, b) => { const s = Math.sin(a * 127.1 + b * 311.7) * 43758.5453; return s - Math.floor(s); };
// [DA VERIFICARE] colori: tavole del ponte color teak invecchiato, righe bianche ai bordi e tratteggio al centro
// (lo schema delle portaerei giapponesi del 1942 semplificato); fascia al pelo dell'acqua nera
const LEGNO = [0.36, 0.24, 0.13], BIANCO = [0.75, 0.75, 0.72], NERO = [0.03, 0.03, 0.035];

const img = new Uint8Array(N * 3);
for (let j = 0; j < N; j++) {
  if (!pieno[j]) continue;
  let c = [colore[j * 3], colore[j * 3 + 1], colore[j * 3 + 2]];
  const y = tP[j * 3 + 1];
  const sP = ponte ? ponte.fettaDi(tP[j * 3 + asseL]) : 0;
  if (ponte && Math.abs(tN[j * 3 + 1]) > 0.9 && Math.abs(y - ponte.quota[sP]) < ponte.tol) {
    const l = (tP[j * 3 + asseL] - lo[asseL]) / metro, t = tP[j * 3 + asseT];
    const [b0, b1] = ponte.bordo[sP];
    if (b1 > b0) {
      // tavole: file larghe un metro e venti con la loro sfumatura, e un giunto ogni sei metri sfalsato
      const fila = Math.floor((t - b0) / (1.2 * metro)), giunto = Math.floor(l / 6 + fila * 0.37);
      const v = 0.88 + 0.16 * rumore(fila, giunto) + 0.05 * (rumore(Math.floor(l * 2), fila) - 0.5);
      c = LEGNO.map(x => x * v);
      const dalBordo = Math.min(t - b0, b1 - t) / metro, centro = Math.abs(t - (b0 + b1) / 2) / metro;
      if ((dalBordo > 0.8 && dalBordo < 1.6) || (centro < 0.35 && Math.floor(l / 5) % 2 === 0)) c = BIANCO;
    }
  }
  if (FASCIA && y < acqua + 0.9 * metro && y > acqua - 0.5 * metro && Math.abs(tN[j * 3 + 1]) < 0.8) c = NERO;
  // chiuso da tutte e due le parti (sotto il 10% di cielo): è un punto che non si vede (dentro un volume chiuso),
  // non si scurisce (scurirlo abbasserebbe il chiaro medio che controlla-modelli.mjs misura su tutta la maglia)
  const o = ao[j] < 0.1 ? 0 : OMBRA * (1 - ao[j]);
  for (let i = 0; i < 3; i++) img[j * 3 + i] = Math.round(255 * srgb(Math.min(1, Math.max(0, c[i] * (1 - o)))));
}

// i bordi delle isole: i texel vuoti prendono la media dei vicini pieni, un anello alla volta
const coperto = pieno.slice();
let vuoti = [];
for (let j = 0; j < N; j++) if (!pieno[j]) vuoti.push(j);
for (let giro = 0; giro < 24 && vuoti.length; giro++) {
  const presi = [], resto = [];
  for (const j of vuoti) {
    const x = j % R, y = (j - x) / R;
    let s0 = 0, s1 = 0, s2 = 0, n = 0;
    for (let dy = -1; dy <= 1; dy++) for (let dx = -1; dx <= 1; dx++) {
      const xx = x + dx, yy = y + dy;
      if (xx < 0 || yy < 0 || xx >= R || yy >= R) continue;
      const k = yy * R + xx;
      if (pieno[k]) { s0 += img[k * 3]; s1 += img[k * 3 + 1]; s2 += img[k * 3 + 2]; n++; }
    }
    if (n) presi.push([j, s0 / n, s1 / n, s2 / n]); else resto.push(j);
  }
  for (const [j, a, b, c] of presi) { img[j * 3] = a; img[j * 3 + 1] = b; img[j * 3 + 2] = c; pieno[j] = 1; }
  vuoti = resto;
}
// il fondo che resta: il grigio medio (non si vede, ma comprime meglio)
const media = [0, 0, 0]; let np = 0;
for (let j = 0; j < N; j++) if (pieno[j]) { for (let i = 0; i < 3; i++) media[i] += img[j * 3 + i]; np++; }
for (const j of vuoti) for (let i = 0; i < 3; i++) img[j * 3 + i] = media[i] / np;
const jpeg = await sharp(Buffer.from(img), { raw: { width: R, height: R, channels: 3 } }).resize(LATO, LATO, { kernel: 'lanczos3' })
  .jpeg({ quality: 86, mozjpeg: true }).toBuffer();

// chiaro medio pesato sull'area (come controlla-modelli.mjs, prima della luce di FLOTTA): per scegliere la nuova k
let chiaro = 0, areaTot = 0;
for (let j = 0; j < N; j++) {
  if (coperto[j] !== 2) continue;
  const v = [0, 1, 2].map(i => lin(img[j * 3 + i] / 255));
  chiaro += 0.2126 * v[0] + 0.7152 * v[1] + 0.0722 * v[2]; areaTot++;
}

// ======================= 5. il GLB =======================
const out = new (richiedi('@gltf-transform/core').Document)();
const buf = out.createBuffer();
const prim = out.createPrimitive()
  .setAttribute('POSITION', out.createAccessor().setType(Accessor.Type.VEC3).setArray(OP).setBuffer(buf))
  .setAttribute('TEXCOORD_0', out.createAccessor().setType(Accessor.Type.VEC2).setArray(OU).setBuffer(buf))
  .setIndices(out.createAccessor().setType(Accessor.Type.SCALAR).setArray(nO > 65535 ? OI : Uint16Array.from(OI)).setBuffer(buf))
  .setMaterial(out.createMaterial('modello').setBaseColorFactor([1, 1, 1, 1]).setRoughnessFactor(0.85).setMetallicFactor(0)
    .setBaseColorTexture(out.createTexture('atlante').setImage(new Uint8Array(jpeg)).setMimeType('image/jpeg')));
out.createScene('scena').addChild(out.createNode(nome).setMesh(out.createMesh(nome).addPrimitive(prim)));
await out.transform(prune(), quantize({ quantizeColor: 8, quantizeTexcoord: 14 }));
await new NodeIO().registerExtensions(ALL_EXTENSIONS).write(uscita, out);
console.log(`${uscita}: ${OI.length / 3} triangoli, ${nO} vertici, immagine ${LATO} px ${(jpeg.length / 1024).toFixed(0)} kB`);
console.log(`chiaro medio (lineare, con la k vecchia ${kVecchio} già dentro): ${(chiaro / areaTot).toFixed(3)} → in FLOTTA luce: { k: 1 } (minimo navi 0,25)`);
