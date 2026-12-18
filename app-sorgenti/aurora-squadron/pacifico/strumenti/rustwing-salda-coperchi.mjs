// Aurora Squadron: Pacific 1942 — ultimo passo del RUSTWING RELIC (18/12, Icaro), dopo prepara-rustwing.mjs, cuoci-dettagli.mjs e
// togli-isole.mjs --togli. I COPERCHI messi da prepara-rustwing.mjs (le lastre di lamiera sul ventre dove sono stati tolti baccelli, portelli
// e attacchi del carrello) sono pezzi a parte: strumenti/controlla-modelli.mjs li conta come «pezzi staccati» (più lunghi di 10 cm), e il suo
// riconoscimento delle pezze (strumenti/isole.mjs, eUnaPezza: il bordo dell'isola a meno di 2 cm dalla pelle del corpo) non li prende,
// perché la riduzione a 20.000 triangoli sposta la pelle di qualche centimetro. Qui ogni vertice del BORDO di un coperchio si porta sul
// punto più vicino della pelle del corpo (se sta a meno di 15 cm): il bordo appoggia, il coperchio diventa una pezza vera e la build passa.
// Non fa parte della build: si usa a mano, dalla cartella pacifico/ (librerie come togli-isole.mjs):
//   NODE_PATH=/tmp/gltf/node_modules node strumenti/rustwing-salda-coperchi.mjs src/modelli/giocatore-rustwing.glb
// Il file si riscrive al suo posto; rilanciandolo non cambia più niente.

import { createRequire } from 'node:module';
import { join } from 'node:path';
import { trovaIsole, eUnaPezza, descriviIsola } from './isole.mjs';

const richiedi = createRequire(join(process.env.NODE_PATH || process.cwd(), 'x.js'));
const { NodeIO } = richiedi('@gltf-transform/core');
const { ALL_EXTENSIONS } = richiedi('@gltf-transform/extensions');

const file = process.argv[2];
if (!file) { console.error('uso: node rustwing-salda-coperchi.mjs modello.glb'); process.exit(1); }
const MAX = 0.15;   // m: oltre questa distanza dalla pelle un vertice del bordo non si sposta (si segnala)

// il punto del triangolo abc più vicino a p (Ericson, Real-Time Collision Detection 5.1.5)
function piuVicino(p, a, b, c) {
  const sub = (u, v) => [u[0] - v[0], u[1] - v[1], u[2] - v[2]], dot = (u, v) => u[0] * v[0] + u[1] * v[1] + u[2] * v[2];
  const lungo = (o, u, s) => [o[0] + u[0] * s, o[1] + u[1] * s, o[2] + u[2] * s];
  const ab = sub(b, a), ac = sub(c, a), ap = sub(p, a);
  const d1 = dot(ab, ap), d2 = dot(ac, ap);
  if (d1 <= 0 && d2 <= 0) return a;
  const bp = sub(p, b), d3 = dot(ab, bp), d4 = dot(ac, bp);
  if (d3 >= 0 && d4 <= d3) return b;
  const vc = d1 * d4 - d3 * d2;
  if (vc <= 0 && d1 >= 0 && d3 <= 0) return lungo(a, ab, d1 / (d1 - d3));
  const cp = sub(p, c), d5 = dot(ab, cp), d6 = dot(ac, cp);
  if (d6 >= 0 && d5 <= d6) return c;
  const vb = d5 * d2 - d1 * d6;
  if (vb <= 0 && d2 >= 0 && d6 <= 0) return lungo(a, ac, d2 / (d2 - d6));
  const va = d3 * d6 - d5 * d4;
  if (va <= 0 && d4 - d3 >= 0 && d5 - d6 >= 0) return lungo(b, sub(c, b), (d4 - d3) / ((d4 - d3) + (d5 - d6)));
  const den = 1 / (va + vb + vc), v = vb * den, w = vc * den;
  return [a[0] + ab[0] * v + ac[0] * w, a[1] + ab[1] * v + ac[1] * w, a[2] + ab[2] * v + ac[2] * w];
}
const dist3 = (p, q) => Math.hypot(p[0] - q[0], p[1] - q[1], p[2] - q[2]);

// inversa di una 4×4 per colonne (la matrice del nodo: la quantizzazione dà scala e traslazione)
function inversa(m) {
  const inv = new Array(16);
  inv[0] = m[5] * m[10] * m[15] - m[5] * m[11] * m[14] - m[9] * m[6] * m[15] + m[9] * m[7] * m[14] + m[13] * m[6] * m[11] - m[13] * m[7] * m[10];
  inv[4] = -m[4] * m[10] * m[15] + m[4] * m[11] * m[14] + m[8] * m[6] * m[15] - m[8] * m[7] * m[14] - m[12] * m[6] * m[11] + m[12] * m[7] * m[10];
  inv[8] = m[4] * m[9] * m[15] - m[4] * m[11] * m[13] - m[8] * m[5] * m[15] + m[8] * m[7] * m[13] + m[12] * m[5] * m[11] - m[12] * m[7] * m[9];
  inv[12] = -m[4] * m[9] * m[14] + m[4] * m[10] * m[13] + m[8] * m[5] * m[14] - m[8] * m[6] * m[13] - m[12] * m[5] * m[10] + m[12] * m[6] * m[9];
  inv[1] = -m[1] * m[10] * m[15] + m[1] * m[11] * m[14] + m[9] * m[2] * m[15] - m[9] * m[3] * m[14] - m[13] * m[2] * m[11] + m[13] * m[3] * m[10];
  inv[5] = m[0] * m[10] * m[15] - m[0] * m[11] * m[14] - m[8] * m[2] * m[15] + m[8] * m[3] * m[14] + m[12] * m[2] * m[11] - m[12] * m[3] * m[10];
  inv[9] = -m[0] * m[9] * m[15] + m[0] * m[11] * m[13] + m[8] * m[1] * m[15] - m[8] * m[3] * m[13] - m[12] * m[1] * m[11] + m[12] * m[3] * m[9];
  inv[13] = m[0] * m[9] * m[14] - m[0] * m[10] * m[13] - m[8] * m[1] * m[14] + m[8] * m[2] * m[13] + m[12] * m[1] * m[10] - m[12] * m[2] * m[9];
  inv[2] = m[1] * m[6] * m[15] - m[1] * m[7] * m[14] - m[5] * m[2] * m[15] + m[5] * m[3] * m[14] + m[13] * m[2] * m[7] - m[13] * m[3] * m[6];
  inv[6] = -m[0] * m[6] * m[15] + m[0] * m[7] * m[14] + m[4] * m[2] * m[15] - m[4] * m[3] * m[14] - m[12] * m[2] * m[7] + m[12] * m[3] * m[6];
  inv[10] = m[0] * m[5] * m[15] - m[0] * m[7] * m[13] - m[4] * m[1] * m[15] + m[4] * m[3] * m[13] + m[12] * m[1] * m[7] - m[12] * m[3] * m[5];
  inv[14] = -m[0] * m[5] * m[14] + m[0] * m[6] * m[13] + m[4] * m[1] * m[14] - m[4] * m[2] * m[13] - m[12] * m[1] * m[6] + m[12] * m[2] * m[5];
  inv[3] = -m[1] * m[6] * m[11] + m[1] * m[7] * m[10] + m[5] * m[2] * m[11] - m[5] * m[3] * m[10] - m[9] * m[2] * m[7] + m[9] * m[3] * m[6];
  inv[7] = m[0] * m[6] * m[11] - m[0] * m[7] * m[10] - m[4] * m[2] * m[11] + m[4] * m[3] * m[10] + m[8] * m[2] * m[7] - m[8] * m[3] * m[6];
  inv[11] = -m[0] * m[5] * m[11] + m[0] * m[7] * m[9] + m[4] * m[1] * m[11] - m[4] * m[3] * m[9] - m[8] * m[1] * m[7] + m[8] * m[3] * m[5];
  inv[15] = m[0] * m[5] * m[10] - m[0] * m[6] * m[9] - m[4] * m[1] * m[10] + m[4] * m[2] * m[9] + m[8] * m[1] * m[6] - m[8] * m[2] * m[5];
  const det = m[0] * inv[0] + m[1] * inv[4] + m[2] * inv[8] + m[3] * inv[12];
  return inv.map(v => v / det);
}

const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
const doc = await io.read(file);
let mossi = 0;
const chiaveP = (pos, i) => `${Math.round(pos[i * 3] / 1e-4)},${Math.round(pos[i * 3 + 1] / 1e-4)},${Math.round(pos[i * 3 + 2] / 1e-4)}`;
for (const nodo of doc.getRoot().listNodes()) {
  const maglia = nodo.getMesh();
  if (!maglia) continue;
  const M = nodo.getWorldMatrix(), Mi = inversa(M);
  for (const p of maglia.listPrimitives()) {
    const P = p.getAttribute('POSITION'), nv = P.getCount(), v = [0, 0, 0];
    const pos = new Float64Array(nv * 3);
    for (let i = 0; i < nv; i++) {
      P.getElement(i, v);
      pos[i * 3] = M[0] * v[0] + M[4] * v[1] + M[8] * v[2] + M[12];
      pos[i * 3 + 1] = M[1] * v[0] + M[5] * v[1] + M[9] * v[2] + M[13];
      pos[i * 3 + 2] = M[2] * v[0] + M[6] * v[1] + M[10] * v[2] + M[14];
    }
    const ind = p.getIndices().getArray();
    const isole = trovaIsole(pos, ind);
    const corpo = isole[0];
    console.log(`${isole.length} isole (corpo: ${descriviIsola(corpo)})`);
    // la pelle del corpo in una griglia da 10 cm
    const GR = 0.1, griglia = new Map();
    for (const t of corpo.triangoli) {
      const q = [0, 1, 2].map(k => [pos[ind[t * 3 + k] * 3], pos[ind[t * 3 + k] * 3 + 1], pos[ind[t * 3 + k] * 3 + 2]]);
      const mn = [0, 1, 2].map(a => Math.floor(Math.min(q[0][a], q[1][a], q[2][a]) / GR)), mx = [0, 1, 2].map(a => Math.floor(Math.max(q[0][a], q[1][a], q[2][a]) / GR));
      for (let x = mn[0]; x <= mx[0]; x++) for (let y = mn[1]; y <= mx[1]; y++) for (let z = mn[2]; z <= mx[2]; z++) {
        const k = `${x},${y},${z}`;
        if (!griglia.has(k)) griglia.set(k, []);
        griglia.get(k).push(q);
      }
    }
    const piuVicinoCorpo = pt => {
      let meglio = null, bd = Infinity;
      const cx = Math.floor(pt[0] / GR), cy = Math.floor(pt[1] / GR), cz = Math.floor(pt[2] / GR), r = Math.ceil(MAX / GR);
      for (let x = cx - r; x <= cx + r; x++) for (let y = cy - r; y <= cy + r; y++) for (let z = cz - r; z <= cz + r; z++) {
        for (const q of griglia.get(`${x},${y},${z}`) || []) { const c = piuVicino(pt, q[0], q[1], q[2]), d = dist3(pt, c); if (d < bd) { bd = d; meglio = c; } }
      }
      return [meglio, bd];
    };
    // vertici con la stessa posizione (cuciture delle UV) si muovono insieme
    const stessi = new Map();
    for (let i = 0; i < nv; i++) { const k = chiaveP(pos, i); if (!stessi.has(k)) stessi.set(k, []); stessi.get(k).push(i); }
    let lontani = 0;
    for (const isola of isole.slice(1)) {
      if (eUnaPezza(isola, corpo, pos, ind)) { console.log(`  già pezza: ${descriviIsola(isola)}`); continue; }
      if (isola.diagonale < 0.3) { console.log(`  piccola (${descriviIsola(isola)}): toglierla con togli-isole.mjs --togli`); continue; }
      // il bordo: i lati usati da un triangolo solo dell'isola
      const lati = new Map();
      for (const t of isola.triangoli) for (let k = 0; k < 3; k++) {
        const a = ind[t * 3 + k], b = ind[t * 3 + (k + 1) % 3], ka = chiaveP(pos, a), kb = chiaveP(pos, b);
        const l = ka < kb ? `${ka}|${kb}` : `${kb}|${ka}`;
        const c = lati.get(l);
        lati.set(l, c ? { n: c.n + 1, a, b } : { n: 1, a, b });
      }
      const chiavi = new Set();
      for (const { n, a, b } of lati.values()) if (n === 1) { chiavi.add(chiaveP(pos, a)); chiavi.add(chiaveP(pos, b)); }
      let spostati = 0;
      for (const k of chiavi) {
        const idxs = stessi.get(k), i0 = idxs[0];
        const [c, d] = piuVicinoCorpo([pos[i0 * 3], pos[i0 * 3 + 1], pos[i0 * 3 + 2]]);
        if (!c || d > MAX) { lontani++; continue; }
        for (const i of idxs) { pos[i * 3] = c[0]; pos[i * 3 + 1] = c[1]; pos[i * 3 + 2] = c[2]; }
        spostati++;
      }
      mossi += spostati;
      console.log(`  coperchio ${descriviIsola(isola)}: ${spostati} vertici del bordo sulla pelle`);
    }
    if (lontani) console.log(`  ATTENZIONE: ${lontani} vertici del bordo a più di ${MAX} m dalla pelle, non spostati`);
    // di nuovo nel riferimento del file
    for (let i = 0; i < nv; i++) {
      const x = pos[i * 3], y = pos[i * 3 + 1], z = pos[i * 3 + 2];
      P.setElement(i, [Mi[0] * x + Mi[4] * y + Mi[8] * z + Mi[12], Mi[1] * x + Mi[5] * y + Mi[9] * z + Mi[13], Mi[2] * x + Mi[6] * y + Mi[10] * z + Mi[14]]);
    }
    // controllo sulle posizioni come saranno nel file (rimesse nel riferimento del file e di nuovo fuori)
    const ricalcolate = new Float64Array(nv * 3);
    for (let i = 0; i < nv; i++) {
      P.getElement(i, v);
      ricalcolate[i * 3] = M[0] * v[0] + M[4] * v[1] + M[8] * v[2] + M[12];
      ricalcolate[i * 3 + 1] = M[1] * v[0] + M[5] * v[1] + M[9] * v[2] + M[13];
      ricalcolate[i * 3 + 2] = M[2] * v[0] + M[6] * v[1] + M[10] * v[2] + M[14];
    }
    const dopo = trovaIsole(ricalcolate, ind);
    const restano = dopo.slice(1).filter(i => !eUnaPezza(i, dopo[0], ricalcolate, ind));
    console.log(`dopo: ${dopo.length} isole, ${dopo.length - 1 - restano.length} pezze, ${restano.length} pezzi staccati${restano.length ? ': ' + restano.map(descriviIsola).join('; ') : ''}`);
  }
}
if (mossi) { await io.write(file, doc); console.log(`scritto ${file} (${mossi} vertici spostati)`); }
else console.log('niente da spostare: il file non cambia');
