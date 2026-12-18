// Aurora Squadron: Pacific 1942 — raddrizza le scritte del fianco DESTRO del P-51D del giocatore (src/modelli/p51d.glb).
// Si usa a mano, sul file già pronto per il gioco (dopo prepara-p51.mjs, cuoci-dettagli.mjs, togli-moncone.mjs).
//
// Davide (10/12, analisi del trailer): sul fianco destro la scritta del muso si leggeva allo specchio («ЯƎNᗺA LIL»).
// Meshy dipinge il modello simmetrico: il fianco destro è il fianco sinistro visto da dietro al vetro, quindi lì erano
// allo specchio tutte le scritte: «LIL ABNER» con la ragazza, la sigla QP, la L dopo la stella e la matricola 4-13707
// sulla coda. Il fianco sinistro è giusto.
//
// Cosa fa, per ogni scritta (scatola SCRITTE qui sotto, in metri del gioco: muso verso −z, y in alto):
// 1. Ogni punto della texture usato dal fianco destro dentro la scatola (triangoli con la normale verso +x) diventa un
//    punto della superficie (x, y, z). Si guarda il fianco sinistro nel punto (y, z0 + z1 − z), cioè rovesciato da
//    davanti a dietro dentro la scatola: la stessa scritta, che vista da destra si legge diritta.
// 2. Si copia solo l'INCHIOSTRO (il colore della scritta, riconosciuto da `inchiostro`): dove c'era la vecchia scritta
//    allo specchio e ora non c'è più niente, il fondo si rifà con la media del fondo vicino sulla stessa texture
//    (lamiera, o il giallo della coda). Le linee dei pannelli, i rivetti e gli scarichi restano dove sono.
// 3. Si rifà solo l'immagine del colore (JPEG 84, come cuoci-dettagli.mjs). Rilievi e metallo restano.
//
// Dalla cartella pacifico/, con le librerie di alleggerisci-modello.mjs (vedi prepara-p51.mjs):
//   NODE_PATH=/tmp/gltf/node_modules node strumenti/raddrizza-scritte.mjs src/modelli/p51d.glb            (prova)
//   NODE_PATH=/tmp/gltf/node_modules node strumenti/raddrizza-scritte.mjs src/modelli/p51d.glb --scrivi
// La prova scrive in /tmp/raddrizza/ una vista di fianco dei due lati (1 px = 1 cm), prima e dopo.
// Se Davide rifà il modello o la livrea, le scatole vanno rimisurate (la vista di fianco della prova serve a quello).

import { createRequire } from 'node:module';
import { join as unisci, basename } from 'node:path';
import { mkdirSync } from 'node:fs';

const richiedi = createRequire(unisci(process.env.NODE_PATH || process.cwd(), 'x.js'));
const { NodeIO } = richiedi('@gltf-transform/core');
const { ALL_EXTENSIONS } = richiedi('@gltf-transform/extensions');
const sharp = richiedi('sharp');

const [file, opzione] = process.argv.slice(2);
if (!file) { console.error('uso: node raddrizza-scritte.mjs src/modelli/p51d.glb [--scrivi]'); process.exit(1); }

// il colore di una scritta: rosso/bruno per le lettere (sigla e L sono quasi nere ma calde), nero per la matricola
const lum = (r, g, b) => (r + g + b) / 3, sat = (r, g, b) => Math.max(r, g, b) - Math.min(r, g, b);
const APERTURA = 11.28;  // m: l'apertura alare vera del P-51D (i modelli dei gregari sono in altre unità)
const SCRITTE_P51D = [
  // «LIL ABNER» e la ragazza seduta: colori vivi o contorni scuri. Il buco: gli scarichi del motore (scuri, sopra
  // la scritta, fra z −4,4 e −3,2) non si toccano e non si copiano
  { nome: 'muso', z: [-4.40, -2.05], y: [-0.80, 0.15], buco: (y, z) => z < -3.2 && y > -0.075,
    inchiostro: (r, g, b) => sat(r, g, b) > 45 || lum(r, g, b) < 85 },
  // le lettere della sigla sono quasi nere dentro (30, 10, 10) e rosse sul bordo; il blu della fascia della stella no
  { nome: 'sigla QP', z: [-0.56, 0.245], y: [-1.06, -0.44], inchiostro: (r, g, b) => b < r + 10 && (lum(r, g, b) < 110 || (r > b + 25 && lum(r, g, b) < 150)) },
  { nome: 'L', z: [1.78, 2.22], y: [-1.46, -0.84], inchiostro: (r, g, b) => b < r + 10 && (lum(r, g, b) < 110 || (r > b + 25 && lum(r, g, b) < 150)) },
  { nome: 'matricola', z: [3.30, 4.56], y: [-1.0, -0.56], inchiostro: (r, g, b) => lum(r, g, b) < 80 && sat(r, g, b) < 60 },
];
// per ogni file: come girarlo nel riferimento del gioco (asse: dalle coordinate del file a x destra, y su, z verso la
// coda) e le scatole delle scritte in metri veri (la scala viene dall'apertura alare)
const MODELLI = {
  // il Japanese Fighter (16/12): la sigla di coda «3D·1195», bianca su verde scuro, sul fianco destro era allo specchio.
  // Si ricopia l'inchiostro chiaro del fianco sinistro (luminosità sopra 135); la fascia gialla resta fuori dalla scatola
  'giocatore-jfight.glb': { asse: (x, y, z) => [x, y, z], metri: true, scritte: [
    { nome: 'coda', z: [3.1, 4.25], y: [0.88, 1.38], inchiostro: (r, g, b) => lum(r, g, b) > 135 },
  ] },
  // l'F6F Hellcat del giocatore (18/12, Meshy): la matricola «19» bianca sul cofano, sul fianco destro allo specchio («61»).
  // Si ricopia l'inchiostro chiaro del fianco sinistro (bianco su blu mare, luminosità sopra 150)
  'giocatore-f6f.glb': { asse: (x, y, z) => [x, y, z], metri: true, scritte: [
    { nome: 'matricola', z: [-4.55, -3.85], y: [-0.28, 0.32], inchiostro: (r, g, b) => lum(r, g, b) > 150 && sat(r, g, b) < 60 },
  ] },
  // l'F6F Hellcat dei gregari e dei nemici (18/12, Meshy): lo stesso «19» del cofano, sul fianco destro allo specchio. Il file è
  // quello di rifai-modello/alleggerisci-modello, muso verso −x e ali lungo z; la posa è ancora quella a muso alto (nel
  // gioco la raddrizza ASSETTO), quindi la scatola sta a y 0,48 e non a 0,02. `apertura`: i 13,05 m veri dell'F6F
  'aereo-f6f.glb': { asse: (x, y, z) => [-z, y, x], apertura: 13.05, scritte: [
    { nome: 'matricola', z: [-4.62, -3.72], y: [0.04, 0.92], inchiostro: (r, g, b) => lum(r, g, b) > 150 && sat(r, g, b) < 60 },
  ] },
  // l'A6M ZERO TSU-46 (18/12): il codice di coda «ツ-46», giallo su verde scuro, sul fianco destro era allo specchio («64-ツ»). Misurato sul file preparato:
  // le lettere stanno a z 4,10-5,10 e y 0,33-0,71 (stessa posizione sui due fianchi); il giallo è l'inchiostro (la fascia gialla di fusoliera sta più avanti)
  'giocatore-a6m46.glb': { asse: (x, y, z) => [x, y, z], metri: true, scritte: [
    { nome: 'coda «ツ-46»', z: [4.1, 5.15], y: [0.28, 0.76], inchiostro: (r, g, b) => r > 150 && g > 130 && b < 130 },
  ] },
  // il P-51D del giocatore (prepara-p51.mjs): già girato
  'p51d.glb': { asse: (x, y, z) => [x, y, z], scritte: SCRITTE_P51D },
  // il P-51 dei gregari e degli aerei amici (rifai-modello.mjs): muso verso −x, ali lungo z, il fianco giusto a +z
  // (texture di 1024 px: le lettere sono di pochi texel, ma ora si leggono dal verso giusto anche sui gregari)
  'aereo-p51.glb': { asse: (x, y, z) => [-z, y, x], scritte: [
    // qui la scritta rossa è sbiadita dalla texture piccola (rosa, saturazione sotto 45): basta che il rosso prevalga
    { nome: 'muso', z: [-4.02, -2.08], y: [-0.12, 0.45], inchiostro: (r, g, b) => (r > g + 22 && r > b + 22) || sat(r, g, b) > 45 || lum(r, g, b) < 90 },
    { nome: 'sigla QP', z: [-0.14, 0.60], y: [-0.68, 0.06], inchiostro: SCRITTE_P51D[1].inchiostro },
    { nome: 'L', z: [2.13, 2.58], y: [-1.0, -0.28], inchiostro: SCRITTE_P51D[2].inchiostro },
    { nome: 'matricola', z: [3.72, 4.9], y: [-0.48, -0.02], inchiostro: SCRITTE_P51D[3].inchiostro },
  ] },
};
const DILATA = 3;      // px: la vecchia scritta si cancella anche 3 px oltre il bordo (il suo alone, grigio scuro)
const RAGGIO = 10;     // px: dove si cerca il fondo per rifarlo

const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
const doc = await io.read(file);
const cfg = MODELLI[basename(file)];
if (!cfg) throw new Error(`nessuna scatola per ${basename(file)}: vedi MODELLI`);
const C = 3;

// tutti i triangoli del file nel riferimento del gioco (muso verso −z, ali lungo x, y in alto), in metri veri; le
// posizioni sono quantizzate: conta la matrice del nodo. Raggruppati per immagine del colore (una texture si rifà una
// volta sola anche se la usano due maglie, la vicina e la lontana)
const gruppi = new Map();
let xmin = Infinity, xmax = -Infinity;
for (const nodo of doc.getRoot().listNodes()) {
  const maglia = nodo.getMesh(); if (!maglia) continue;
  // (18/12) la copia da lontano (`lod`) ha pochi triangoli enormi: uno che cade nella scatola ridipinge mezza texture (le macchie
  // bianche sulla texture dell'F6F dei gregari). Si cerca e si ridipinge solo con la copia vicina: la texture è la stessa
  if (nodo.getName() === 'lod' || maglia.getName() === 'lod') continue;
  const W = nodo.getWorldMatrix();
  for (const prim of maglia.listPrimitives()) {
    const tex = prim.getMaterial() && prim.getMaterial().getBaseColorTexture(); if (!tex) continue;
    const pos = prim.getAttribute('POSITION'), nor = prim.getAttribute('NORMAL'), uv = prim.getAttribute('TEXCOORD_0');
    const ind = prim.getIndices().getArray(), nv = pos.getCount(), a = [0, 0, 0], v = [];
    for (let i = 0; i < nv; i++) {
      pos.getElement(i, a);
      const w = [0, 1, 2].map(k => W[k] * a[0] + W[4 + k] * a[1] + W[8 + k] * a[2] + W[12 + k]);
      let n = null;
      if (nor) { nor.getElement(i, a); n = cfg.asse(...[0, 1, 2].map(k => W[k] * a[0] + W[4 + k] * a[1] + W[8 + k] * a[2])); }
      const g = cfg.asse(...w); xmin = Math.min(xmin, g[0]); xmax = Math.max(xmax, g[0]);
      uv.getElement(i, a); v.push({ g, n, u: [a[0], a[1]] });
    }
    if (!gruppi.has(tex)) gruppi.set(tex, []);
    gruppi.get(tex).push({ v, ind });
  }
}
const scala = cfg.metri ? 1 : (cfg.apertura || APERTURA) / (xmax - xmin);   // il jfight è già in metri veri

for (const [tex, prims] of gruppi) {
  const { data: prima, info } = await sharp(Buffer.from(tex.getImage())).raw().removeAlpha().toBuffer({ resolveWithObject: true });
  const S = info.width;
  // i vertici di tutte le maglie di questa texture in fila: posizioni (m), normali, UV in pixel
  const nv = prims.reduce((n, p) => n + p.v.length, 0), nt = prims.reduce((n, p) => n + p.ind.length / 3, 0);
  const P = new Float64Array(nv * 3), N = new Float64Array(nv * 3), T = new Float64Array(nv * 2), idx = new Uint32Array(nt * 3);
  let base = 0, ti = 0;
  for (const p of prims) {
    p.v.forEach((q, i) => {
      for (let k = 0; k < 3; k++) P[(base + i) * 3 + k] = q.g[k] * scala;
      T[(base + i) * 2] = q.u[0] * S; T[(base + i) * 2 + 1] = q.u[1] * S;
      if (q.n) { const l = Math.hypot(...q.n) || 1; for (let k = 0; k < 3; k++) N[(base + i) * 3 + k] = q.n[k] / l; }
    });
    for (let k = 0; k < p.ind.length; k++) idx[ti++] = base + p.ind[k];
    base += p.v.length;
  }
  // senza normali nel file (modelli a una faccia): quella del triangolo, dal verso dei vertici
  const nxGeo = new Float64Array(nt);
  for (let t = 0; t < nt; t++) {
    const i0 = idx[t * 3] * 3, i1 = idx[t * 3 + 1] * 3, i2 = idx[t * 3 + 2] * 3;
    const ux = P[i1] - P[i0], uy = P[i1 + 1] - P[i0 + 1], uz = P[i1 + 2] - P[i0 + 2], vx = P[i2] - P[i0], vy = P[i2 + 1] - P[i0 + 1], vz = P[i2 + 2] - P[i0 + 2];
    const gx = uy * vz - uz * vy, gy = uz * vx - ux * vz, gz = ux * vy - uy * vx;
    nxGeo[t] = gx / (Math.hypot(gx, gy, gz) || 1);
  }
  const conNormali = prims.every(p => p.v[0] && p.v[0].n);
  const nx = conNormali ? (t => (N[idx[t * 3] * 3] + N[idx[t * 3 + 1] * 3] + N[idx[t * 3 + 2] * 3]) / 3) : (t => nxGeo[t]);
  await raddrizza({ tex, prima, S, P, T, idx, nt, nx });
}

if (opzione === '--scrivi') {
  await io.write(file, doc);
  console.log(`scritto ${file}`);
}

async function raddrizza({ tex, prima, S, P, T, idx, nt, nx }) {
// i texel di un triangolo, con i pesi; `margine` px oltre i bordi (i bordi delle isole della texture)
function texel(t, margine, fn) {
  const i0 = idx[t * 3], i1 = idx[t * 3 + 1], i2 = idx[t * 3 + 2];
  const ax = T[i0 * 2], ay = T[i0 * 2 + 1], bx = T[i1 * 2], by = T[i1 * 2 + 1], cx = T[i2 * 2], cy = T[i2 * 2 + 1];
  const d = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy); if (Math.abs(d) < 1e-6) return;
  const lab = Math.hypot(bx - ax, by - ay) || 1, lbc = Math.hypot(cx - bx, cy - by) || 1, lca = Math.hypot(ax - cx, ay - cy) || 1, ar = Math.abs(d);
  const x0 = Math.max(0, Math.floor(Math.min(ax, bx, cx) - margine)), x1 = Math.min(S - 1, Math.ceil(Math.max(ax, bx, cx) + margine));
  const y0 = Math.max(0, Math.floor(Math.min(ay, by, cy) - margine)), y1 = Math.min(S - 1, Math.ceil(Math.max(ay, by, cy) + margine));
  for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
    const l0 = ((by - cy) * (x + 0.5 - cx) + (cx - bx) * (y + 0.5 - cy)) / d, l1 = ((cy - ay) * (x + 0.5 - cx) + (ax - cx) * (y + 0.5 - cy)) / d, l2 = 1 - l0 - l1;
    if (l0 * ar / lbc < -margine || l1 * ar / lca < -margine || l2 * ar / lab < -margine) continue;
    fn(x, y, l0, l1, l2, i0, i1, i2);
  }
}
const punto = (l0, l1, l2, i0, i1, i2, k) => l0 * P[i0 * 3 + k] + l1 * P[i1 * 3 + k] + l2 * P[i2 * 3 + k];

// il fianco sinistro (normale verso −x) in pianta (z, y): una griglia di 5 cm coi triangoli che la toccano
const CELLA = 0.05, sx = [];
const griglia = new Map(), chiave = (i, j) => i * 100000 + j;
for (let t = 0; t < nt; t++) {
  if (nx(t) > -0.3) continue;
  const v = [idx[t * 3], idx[t * 3 + 1], idx[t * 3 + 2]];
  const zs = v.map(i => P[i * 3 + 2]), ys = v.map(i => P[i * 3 + 1]);
  for (let i = Math.floor(Math.min(...zs) / CELLA); i <= Math.floor(Math.max(...zs) / CELLA); i++)
    for (let j = Math.floor(Math.min(...ys) / CELLA); j <= Math.floor(Math.max(...ys) / CELLA); j++) {
      const k = chiave(i, j); if (!griglia.has(k)) griglia.set(k, []); griglia.get(k).push(t);
    }
  sx.push(t);
}
// il colore del fianco sinistro nel punto (y, z): il triangolo più esterno (x più piccola) che lo contiene in pianta
const campione = [0, 0, 0];
function sinistra(y, z) {
  const lista = griglia.get(chiave(Math.floor(z / CELLA), Math.floor(y / CELLA))); if (!lista) return null;
  let meglio = null, xm = Infinity;
  for (const t of lista) {
    const i0 = idx[t * 3], i1 = idx[t * 3 + 1], i2 = idx[t * 3 + 2];
    const az = P[i0 * 3 + 2], ay = P[i0 * 3 + 1], bz = P[i1 * 3 + 2], by = P[i1 * 3 + 1], cz = P[i2 * 3 + 2], cy = P[i2 * 3 + 1];
    const d = (by - cy) * (az - cz) + (cz - bz) * (ay - cy); if (Math.abs(d) < 1e-12) continue;
    const l0 = ((by - cy) * (z - cz) + (cz - bz) * (y - cy)) / d, l1 = ((cy - ay) * (z - cz) + (az - cz) * (y - cy)) / d, l2 = 1 - l0 - l1;
    if (l0 < -1e-6 || l1 < -1e-6 || l2 < -1e-6) continue;
    const x = l0 * P[i0 * 3] + l1 * P[i1 * 3] + l2 * P[i2 * 3];
    if (x < xm) { xm = x; meglio = [l0, l1, l2, i0, i1, i2]; }
  }
  if (!meglio) return null;
  const [l0, l1, l2, i0, i1, i2] = meglio;
  bilineare(l0 * T[i0 * 2] + l1 * T[i1 * 2] + l2 * T[i2 * 2], l0 * T[i0 * 2 + 1] + l1 * T[i1 * 2 + 1] + l2 * T[i2 * 2 + 1], campione);
  return campione;
}
function bilineare(u, v, out) {
  const x = Math.min(S - 1.001, Math.max(0, u - 0.5)), y = Math.min(S - 1.001, Math.max(0, v - 0.5));
  const x0 = Math.floor(x), y0 = Math.floor(y), fx = x - x0, fy = y - y0;
  for (let k = 0; k < C; k++) {
    const p00 = prima[(y0 * S + x0) * C + k], p10 = prima[(y0 * S + x0 + 1) * C + k], p01 = prima[((y0 + 1) * S + x0) * C + k], p11 = prima[((y0 + 1) * S + x0 + 1) * C + k];
    out[k] = (p00 * (1 - fx) + p10 * fx) * (1 - fy) + (p01 * (1 - fx) + p11 * fx) * fy;
  }
  return out;
}

const dopo = Buffer.from(prima);
const usato = new Uint8Array(S * S);           // texel usati da qualche triangolo (per il fondo: non pescare fuori isola)
for (let t = 0; t < nt; t++) texel(t, 0, (x, y) => { usato[y * S + x] = 1; });

for (const s of cfg.scritte) {
  // 1. i texel del fianco destro nella scatola: cosa c'era (vecchio inchiostro) e cosa ci va (inchiostro di sinistra)
  const nuovo = new Map(), vecchio = new Set();
  for (let t = 0; t < nt; t++) {
    if (nx(t) < 0.3) continue;
    texel(t, 1.5, (x, y, l0, l1, l2, i0, i1, i2) => {
      const py = punto(l0, l1, l2, i0, i1, i2, 1), pz = punto(l0, l1, l2, i0, i1, i2, 2);
      if (pz < s.z[0] || pz > s.z[1] || py < s.y[0] || py > s.y[1] || (s.buco && s.buco(py, pz))) return;
      const k = y * S + x, o = k * C;
      if (s.inchiostro(prima[o], prima[o + 1], prima[o + 2])) vecchio.add(k);
      const z2 = s.z[0] + s.z[1] - pz;
      if (s.buco && s.buco(py, z2)) return;
      const c = sinistra(py, z2);
      if (c && s.inchiostro(c[0], c[1], c[2])) nuovo.set(k, [c[0], c[1], c[2]]);
    });
  }
  // 2. il vecchio inchiostro, con l'alone, si cancella: il fondo è la media dei texel vicini che non sono scritta
  const cancella = new Set();
  for (const k of vecchio) {
    const x = k % S, y = (k - x) / S;
    for (let dy = -DILATA; dy <= DILATA; dy++) for (let dx = -DILATA; dx <= DILATA; dx++) {
      const xx = x + dx, yy = y + dy; if (xx < 0 || yy < 0 || xx >= S || yy >= S) continue;
      const kk = yy * S + xx; if (usato[kk]) cancella.add(kk);
    }
  }
  let rifatti = 0;
  for (const k of cancella) {
    const x = k % S, y = (k - x) / S; let n = 0; const m = [0, 0, 0];
    for (let r = 3; r <= RAGGIO && n < 12; r += 3) {
      n = 0; m[0] = m[1] = m[2] = 0;
      for (let dy = -r; dy <= r; dy++) for (let dx = -r; dx <= r; dx++) {
        const xx = x + dx, yy = y + dy; if (xx < 0 || yy < 0 || xx >= S || yy >= S) continue;
        const kk = yy * S + xx; if (!usato[kk] || cancella.has(kk)) continue;
        const o = kk * C; m[0] += prima[o]; m[1] += prima[o + 1]; m[2] += prima[o + 2]; n++;
      }
    }
    if (!n) continue;
    const o = k * C; for (let c = 0; c < C; c++) dopo[o + c] = Math.round(m[c] / n);
    rifatti++;
  }
  // 3. la scritta giusta sopra
  for (const [k, c] of nuovo) { const o = k * C; for (let j = 0; j < C; j++) dopo[o + j] = Math.round(c[j]); }
  console.log(`${s.nome.padEnd(10)} vecchia scritta ${String(vecchio.size).padStart(6)} texel, fondo rifatto ${String(rifatti).padStart(6)}, scritta nuova ${String(nuovo.size).padStart(6)}`);
}

// la vista di fianco (1 px = 1 cm, muso a sinistra), per controllare: in alto il lato sinistro, sotto il destro
async function vista(img, nome) {
  // la finestra: tutto l'aereo, 1 px = 1 cm (la quota y della prima riga la scrive la console, per le scatole)
  let ya = Infinity, yb = -Infinity;
  for (let i = 1; i < P.length; i += 3) { ya = Math.min(ya, P[i]); yb = Math.max(yb, P[i]); }
  const Z0 = -4.7, Y1 = Math.ceil(yb * 10) / 10, L = 940, A = Math.ceil((Y1 - ya) * 100) + 2, out = Buffer.alloc(L * A * 2 * 3, 40);
  console.log(`  vista ${nome}: y da ${Y1.toFixed(2)} (prima riga) in giù, ${A} righe per lato`);
  for (const [riga, lato] of [[0, -1], [1, 1]]) {
    const prof = new Float64Array(L * A).fill(-Infinity);
    for (let t = 0; t < nt; t++) {
      if (nx(t) * lato < 0.2) continue;
      texel(t, 0.5, (x, y, l0, l1, l2, i0, i1, i2) => {
        const px = punto(l0, l1, l2, i0, i1, i2, 0) * lato, py = punto(l0, l1, l2, i0, i1, i2, 1), pz = punto(l0, l1, l2, i0, i1, i2, 2);
        // il lato destro si guarda da destra: muso a destra, come lo vede chi gli vola accanto
        const u = Math.round(lato < 0 ? (pz - Z0) * 100 : L - 1 - (pz - Z0) * 100), v = Math.round((Y1 - py) * 100);
        if (u < 0 || v < 0 || u >= L || v >= A) return;
        const k = v * L + u; if (px < prof[k]) return; prof[k] = px;
        const o = (y * S + x) * C, q = ((riga * A + v) * L + u) * 3;
        out[q] = img[o]; out[q + 1] = img[o + 1]; out[q + 2] = img[o + 2];
      });
    }
  }
  mkdirSync('/tmp/raddrizza', { recursive: true });
  await sharp(out, { raw: { width: L, height: A * 2, channels: 3 } }).png().toFile(`/tmp/raddrizza/${nome}.png`);
}
  const nome = `${basename(file, '.glb')}-${S}`;
  await vista(prima, nome + '-prima'); await vista(dopo, nome + '-dopo');
  console.log(`viste di fianco: /tmp/raddrizza/${nome}-prima.png e -dopo.png`);
  const tipo = tex.getMimeType(), crudo = { raw: { width: S, height: S, channels: C } };
  const img = tipo === 'image/jpeg' ? await sharp(dopo, crudo).jpeg({ quality: 84, mozjpeg: true }).toBuffer()
    : await sharp(dopo, crudo).webp({ quality: 85 }).toBuffer();
  tex.setImage(new Uint8Array(img));
  console.log(`  colore ${S} px: ${Math.round(img.length / 1024)} KB`);
}
