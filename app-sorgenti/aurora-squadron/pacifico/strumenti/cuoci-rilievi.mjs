// Aurora Squadron: Pacific 1942 — «cuoce» i rilievi veri (isole e vulcano) in mappe regolari, come fanno gli studi
// grandi con i terreni: al posto della maglia da fotogrammetria (buchi, lastre piatte, texture stirate sulle pareti)
// una griglia di quote pulita, più una maschera della vegetazione presa dai colori della foto.
//
// Legge i modelli originali in strumenti/rilievi-originali/isola-<nome>.glb (una maglia, quote e coordinate quantizzate, texture JPEG) e scrive:
//   src/modelli/rilievi.bin        per ogni isola, nell'ordine di RILIEVI: quote (Int16, decimetri nel mondo),
//                                  vegetazione (Uint8, 0..255) e occlusione ambientale (Uint8, 255 = cielo libero) dei
//                                  (n + 1) × (n + 1) nodi, riga per riga lungo z
//   src/grafica/rilievi-mappe.js   il rettangolo di ogni mappa nel mondo, n e dove comincia nel file
// Le quote sono già nel mondo (posizione, scala, abbassamento e discesa verso il bordo come sim/rilievi.js): la
// grafica non deve rifare i conti. La simulazione NON cambia: usa ancora la sua griglia (rilievi-dati.js).
// Il file è compresso (gzip): la grafica lo apre con DecompressionStream, che c'è in tutti i browser con WebGL 2.
//
// (2/12) Kauai, Oahu e Ua Pou sono isole vere: al posto della quota del modello (Kauai e Oahu sono una griglia di
// 65 × 65 punti, il dettaglio non c'era) si prende la quota vera dalle «Terrain Tiles» (vedi QUOTA_VERA e CREDITS.md).
// Il lato della mappa è sempre una potenza di 2 (256, 512…): la grafica costruisce la maglia come un albero di
// triangoli che si dividono a metà (grafica/rilievi.js), e l'albero vuole 2^k + 1 nodi per lato.
//
// Non fa parte della build: si usa a mano, una volta, quando cambia un modello o la sua posizione:
//   node strumenti/cuoci-rilievi.mjs
// Per leggere i JPEG usa il Chromium di Playwright (niente librerie da installare). Le mattonelle della quota vera si
// scaricano da internet la prima volta e restano nella cartella temporanea del sistema.

import { readFileSync, writeFileSync, existsSync, mkdirSync } from 'node:fs';
import { createRequire } from 'node:module';
import { inflateSync, gzipSync } from 'node:zlib';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { RILIEVI } from '../src/sim/rilievi.js';

const qui = new URL('..', import.meta.url).pathname;
const PASSO = 13;          // metri tra due nodi della mappa, quando l'isola è piccola
const LATO_MAX = 256;      // nodi per lato al massimo (le isole grandi hanno nodi più radi)
const LATO_VERA = 512;     // per le isole con la quota vera, che ha il dettaglio per riempirli

// ---- la quota vera ----
// «Terrain Tiles» (Mapzen, sul servizio Open Data di Amazon): il mondo a mattonelle di 256 × 256 pixel, la quota in
// metri scritta nei colori (rosso × 256 + verde + blu / 256 − 32768). Per le Hawaii e le Marchesi i dati sono dello
// U.S. Geological Survey (3DEP, SRTM): pubblico dominio, si cita la fonte (CREDITS.md).
// L'allineamento di ogni modello sulla Terra si è trovato una volta (2/12) cercando dove la griglia del modello
// (sim/rilievi-dati.js) somiglia di più alla quota vera: Kauai 0,999, Oahu 0,997, Ua Pou 0,988 (1 = identiche).
//   lon, lat: dove cade il centro del modello; metri: metri veri per unità del modello; k: quanto il modello alza la
//   quota vera (i rilievi sono esagerati); nord: il nord è verso −z; zoom: dettaglio delle mattonelle (11 ≈ 70 m, 12 ≈ 38 m)
const QUOTA_VERA = {
  kauai: { lon: -159.55, lat: 22.0685, metri: 0.9255, k: 2.579, zoom: 11 },
  oahu: { lon: -157.975, lat: 21.4825, metri: 0.93, k: 3.089, zoom: 11 },
  uapou: { lon: -140.07298, lat: -9.40892, metri: 2.319, k: 0.927, zoom: 12 },
};
const CACHE = join(tmpdir(), 'aurora-quota-vera');

// un PNG a 8 bit RGB senza interlacciamento (come sono le mattonelle): solo quello che serve
function leggiPng(b) {
  const w = b.readUInt32BE(16), h = b.readUInt32BE(20);
  if (b[24] !== 8 || b[25] !== 2 || b[28] !== 0) throw new Error('PNG non previsto');
  const idat = [];
  for (let i = 8; i < b.length;) {
    const l = b.readUInt32BE(i), tipo = b.toString('latin1', i + 4, i + 8);
    if (tipo === 'IDAT') idat.push(b.subarray(i + 8, i + 8 + l));
    i += 12 + l;
  }
  const raw = inflateSync(Buffer.concat(idat)), riga = w * 3, out = Buffer.alloc(riga * h);
  for (let y = 0; y < h; y++) {
    const f = raw[y * (riga + 1)], src = raw.subarray(y * (riga + 1) + 1, (y + 1) * (riga + 1));
    for (let x = 0; x < riga; x++) {
      const a = x >= 3 ? out[y * riga + x - 3] : 0, su = y ? out[(y - 1) * riga + x] : 0, c = x >= 3 && y ? out[(y - 1) * riga + x - 3] : 0;
      let v = src[x];
      if (f === 1) v += a; else if (f === 2) v += su; else if (f === 3) v += (a + su) >> 1;
      else if (f === 4) { const p = a + su - c, pa = Math.abs(p - a), pb = Math.abs(p - su), pc = Math.abs(p - c); v += pa <= pb && pa <= pc ? a : pb <= pc ? su : c; }
      out[y * riga + x] = v & 255;
    }
  }
  const q = new Float32Array(w * h);
  for (let k = 0; k < w * h; k++) q[k] = out[k * 3] * 256 + out[k * 3 + 1] + out[k * 3 + 2] / 256 - 32768;
  return q;
}
const mattonelle = new Map();
async function mattonella(z, x, y) {
  const chiave = `${z}/${x}/${y}`;
  if (mattonelle.has(chiave)) return mattonelle.get(chiave);
  mkdirSync(CACHE, { recursive: true });
  const f = join(CACHE, `${z}_${x}_${y}.png`);
  if (!existsSync(f)) {
    const r = await fetch(`https://s3.amazonaws.com/elevation-tiles-prod/terrarium/${chiave}.png`);
    if (!r.ok) throw new Error(`mattonella ${chiave}: ${r.status}`);
    writeFileSync(f, Buffer.from(await r.arrayBuffer()));
  }
  const q = leggiPng(readFileSync(f));
  mattonelle.set(chiave, q);
  return q;
}
// la quota vera (metri) in un punto, con l'interpolazione tra i quattro pixel intorno
async function quotaVera(lon, lat, z) {
  const n = 2 ** z, la = lat * Math.PI / 180;
  const gx = (lon + 180) / 360 * n * 256 - 0.5, gy = (1 - Math.log(Math.tan(la) + 1 / Math.cos(la)) / Math.PI) / 2 * n * 256 - 0.5;
  const ix = Math.floor(gx), iy = Math.floor(gy), fx = gx - ix, fy = gy - iy;
  const px = async (x, y) => (await mattonella(z, Math.floor(x / 256), Math.floor(y / 256)))[(y & 255) * 256 + (x & 255)];
  const a = await px(ix, iy), b = await px(ix + 1, iy), c = await px(ix, iy + 1), d = await px(ix + 1, iy + 1);
  return a + (b - a) * fx + (c - a) * fy + (a - b - c + d) * fx * fy;
}

// ---- lettura del GLB (solo quello che serve: una maglia, quantizzata o no) ----
function leggiGlb(file) {
  const b = readFileSync(file);
  const lj = b.readUInt32LE(12);
  const j = JSON.parse(b.subarray(20, 20 + lj).toString());
  const bin = b.subarray(20 + lj + 8);
  const accessorio = i => {
    const a = j.accessors[i], v = j.bufferViews[a.bufferView];
    const comp = { 5120: 1, 5121: 1, 5122: 2, 5123: 2, 5125: 4, 5126: 4 }[a.componentType];
    const n = { SCALAR: 1, VEC2: 2, VEC3: 3, VEC4: 4 }[a.type];
    const passo = v.byteStride || comp * n, base = (v.byteOffset || 0) + (a.byteOffset || 0);
    const out = new Float64Array(a.count * n);
    for (let k = 0; k < a.count; k++) for (let c = 0; c < n; c++) {
      const o = base + k * passo + c * comp;
      let x;
      switch (a.componentType) {
        case 5120: x = bin.readInt8(o); if (a.normalized) x = Math.max(x / 127, -1); break;
        case 5121: x = bin.readUInt8(o); if (a.normalized) x /= 255; break;
        case 5122: x = bin.readInt16LE(o); if (a.normalized) x = Math.max(x / 32767, -1); break;
        case 5123: x = bin.readUInt16LE(o); if (a.normalized) x /= 65535; break;
        case 5125: x = bin.readUInt32LE(o); break;
        default: x = bin.readFloatLE(o);
      }
      out[k * n + c] = x;
    }
    return out;
  };
  const prim = j.meshes[0].primitives[0];
  const nodo = j.nodes.find(n => n.mesh === 0) || {};
  const pos = accessorio(prim.attributes.POSITION), uv = accessorio(prim.attributes.TEXCOORD_0), ind = accessorio(prim.indices);
  // trasformazione del nodo: scala, rotazione (quaternione), spostamento
  const [qx, qy, qz, qw] = nodo.rotation || [0, 0, 0, 1], s = nodo.scale || [1, 1, 1], t = nodo.translation || [0, 0, 0];
  for (let k = 0; k < pos.length; k += 3) {
    const x = pos[k] * s[0], y = pos[k + 1] * s[1], z = pos[k + 2] * s[2];
    // v' = v + 2w(q×v) + 2 q×(q×v)
    const cx = qy * z - qz * y, cy = qz * x - qx * z, cz = qx * y - qy * x;
    const dx = qy * cz - qz * cy, dy = qz * cx - qx * cz, dz = qx * cy - qy * cx;
    pos[k] = x + 2 * (qw * cx + dx) + t[0];
    pos[k + 1] = y + 2 * (qw * cy + dy) + t[1];
    pos[k + 2] = z + 2 * (qw * cz + dz) + t[2];
  }
  const img = j.images[0], v = j.bufferViews[img.bufferView];
  const jpeg = bin.subarray(v.byteOffset || 0, (v.byteOffset || 0) + v.byteLength);
  return { pos, uv, ind, jpeg, mime: img.mimeType };
}

// ---- i pixel della texture, letti dal browser ----
const { chromium } = createRequire(import.meta.url)('/opt/node-tools/node_modules/playwright/index.js');
const browser = await chromium.launch();
const pagina = await browser.newPage();
async function pixel(jpeg, mime) {
  const dati = await pagina.evaluate(async src => {
    const im = new Image(); im.src = src; await im.decode();
    const c = document.createElement('canvas'); c.width = im.width; c.height = im.height;
    const g = c.getContext('2d'); g.drawImage(im, 0, 0);
    const d = g.getImageData(0, 0, c.width, c.height).data;
    let s = ''; for (let i = 0; i < d.length; i += 8192) s += String.fromCharCode.apply(null, d.subarray(i, i + 8192));
    return { w: c.width, h: c.height, b64: btoa(s) };
  }, `data:${mime};base64,${Buffer.from(jpeg).toString('base64')}`);
  return { w: dati.w, h: dati.h, d: Buffer.from(dati.b64, 'base64') };
}

// ---- ritocchi per isola (vedi i punti 1-4 più sotto) ----
const RITOCCHI = {
  aogashima: { dettaglio: 6 },
  vulcano: { dettaglio: 10, riva: 2 },
  uapou: { dettaglio: 12 },
  kauai: { liscia: 2.6, dettaglio: 30 },
  oahu: { liscia: 2.2, dettaglio: 26 },
  verde: { dettaglio: 5, tondo: 0.44 },
};

// rumore a valori (lo stesso di grafica/terra.js), solo per lo strumento
function h2(i, j, s) {
  let h = Math.imul(i, 374761393) + Math.imul(j, 668265263) + Math.imul(s, 2246822519);
  h = Math.imul(h ^ (h >>> 13), 1274126177);
  return ((h ^ (h >>> 16)) >>> 0) / 4294967296;
}
function valore(x, y, s) {
  const i = Math.floor(x), j = Math.floor(y), fx = x - i, fy = y - j;
  const a = h2(i, j, s), b = h2(i + 1, j, s), c = h2(i, j + 1, s), d = h2(i + 1, j + 1, s);
  const sx = fx * fx * (3 - 2 * fx), sy = fy * fy * (3 - 2 * fy);
  return a + (b - a) * sx + (c - a) * sy + (a - b - c + d) * sx * sy;
}
// sfocatura gaussiana separabile (sigma in nodi)
function sfoca(q, N1, sigma) {
  const r = Math.ceil(sigma * 2.5), w = [];
  let tot = 0; for (let i = -r; i <= r; i++) { const v = Math.exp(-i * i / (2 * sigma * sigma)); w.push(v); tot += v; }
  const tmp = new Float64Array(q.length);
  for (let j = 0; j < N1; j++) for (let i = 0; i < N1; i++) {
    let s = 0; for (let t = -r; t <= r; t++) s += q[j * N1 + Math.min(N1 - 1, Math.max(0, i + t))] * w[t + r]; tmp[j * N1 + i] = s / tot;
  }
  for (let j = 0; j < N1; j++) for (let i = 0; i < N1; i++) {
    let s = 0; for (let t = -r; t <= r; t++) s += tmp[Math.min(N1 - 1, Math.max(0, j + t)) * N1 + i] * w[t + r]; q[j * N1 + i] = s / tot;
  }
}
// riempimento delle depressioni a priorità (Barnes 2014): per ogni nodo la quota minima a cui l'acqua che entra dal
// bordo della mappa lo raggiunge. Nelle conche chiuse è più alta del terreno.
function riempiConche(q, N1) {
  const F = new Float64Array(q.length), fatto = new Uint8Array(q.length);
  const heap = [];
  const su = i => { while (i > 0) { const p = (i - 1) >> 1; if (heap[p][0] <= heap[i][0]) break; [heap[p], heap[i]] = [heap[i], heap[p]]; i = p; } };
  const giu = i => { for (;;) { const a = 2 * i + 1, b = a + 1; let m = i; if (a < heap.length && heap[a][0] < heap[m][0]) m = a; if (b < heap.length && heap[b][0] < heap[m][0]) m = b; if (m === i) break; [heap[m], heap[i]] = [heap[i], heap[m]]; i = m; } };
  const metti = (v, k) => { heap.push([v, k]); su(heap.length - 1); };
  const togli = () => { const t = heap[0], u = heap.pop(); if (heap.length) { heap[0] = u; giu(0); } return t; };
  for (let i = 0; i < N1; i++) for (const k of [i, (N1 - 1) * N1 + i, i * N1, i * N1 + N1 - 1]) if (!fatto[k]) { fatto[k] = 1; F[k] = q[k]; metti(q[k], k); }
  while (heap.length) {
    const [v, k] = togli(), i = k % N1, j = (k - i) / N1;
    for (const [di, dj] of [[-1, 0], [1, 0], [0, -1], [0, 1]]) {
      const i2 = i + di, j2 = j + dj; if (i2 < 0 || j2 < 0 || i2 >= N1 || j2 >= N1) continue;
      const k2 = j2 * N1 + i2; if (fatto[k2]) continue;
      fatto[k2] = 1; F[k2] = Math.max(q[k2], v); metti(F[k2], k2);
    }
  }
  return F;
}

const pezzi = [], mappe = {};
let inizio = 0;
for (const r of RILIEVI) {
  const g = leggiGlb(`${qui}strumenti/rilievi-originali/isola-${r.nome}.glb`);
  const tex = await pixel(g.jpeg, g.mime);
  // nel mondo, come grafica/rilievi.js e sim/rilievi.js
  const nV = g.pos.length / 3, W = new Float64Array(nV * 3);
  for (let k = 0; k < nV; k++) {
    W[k * 3] = r.x + g.pos[k * 3] * r.scala;
    W[k * 3 + 1] = (g.pos[k * 3 + 1] - r.giu) * r.scala;
    W[k * 3 + 2] = r.z + g.pos[k * 3 + 2] * r.scala;
  }
  // il rettangolo: dove il modello sta sopra il mare, con un margine (il resto lo fa il fondale del mare)
  let x0 = 1e9, x1 = -1e9, z0 = 1e9, z1 = -1e9;
  for (let k = 0; k < nV; k++) if (W[k * 3 + 1] > -1) {
    x0 = Math.min(x0, W[k * 3]); x1 = Math.max(x1, W[k * 3]); z0 = Math.min(z0, W[k * 3 + 2]); z1 = Math.max(z1, W[k * 3 + 2]);
  }
  const marg = Math.max(x1 - x0, z1 - z0) * 0.06 + 60;
  x0 = Math.max(r.wx0, x0 - marg); x1 = Math.min(r.wx1, x1 + marg); z0 = Math.max(r.wz0, z0 - marg); z1 = Math.min(r.wz1, z1 + marg);
  // nodi quadrati: lo stesso passo lungo x e z
  const lato = Math.max(x1 - x0, z1 - z0);
  const vera = QUOTA_VERA[r.nome];
  const n = Math.min(vera ? LATO_VERA : LATO_MAX, 2 ** Math.ceil(Math.log2(lato / PASSO)));
  const passo = lato / n;
  const cx = (x0 + x1) / 2, cz = (z0 + z1) / 2;
  x0 = cx - lato / 2; z0 = cz - lato / 2; x1 = x0 + lato; z1 = z0 + lato;
  const N1 = n + 1;
  const quota = new Float64Array(N1 * N1).fill(-1e9), u = new Float64Array(N1 * N1), v = new Float64Array(N1 * N1);
  // ogni triangolo visto dall'alto: per i nodi che copre si tiene la superficie più alta (niente pareti di sotto)
  for (let t = 0; t < g.ind.length; t += 3) {
    const a = g.ind[t], b = g.ind[t + 1], c = g.ind[t + 2];
    const ax = (W[a * 3] - x0) / passo, az = (W[a * 3 + 2] - z0) / passo;
    const bx = (W[b * 3] - x0) / passo, bz = (W[b * 3 + 2] - z0) / passo;
    const qx = (W[c * 3] - x0) / passo, qz = (W[c * 3 + 2] - z0) / passo;
    const den = (bz - qz) * (ax - qx) + (qx - bx) * (az - qz);
    if (Math.abs(den) < 1e-12) continue;
    const i0 = Math.max(0, Math.ceil(Math.min(ax, bx, qx))), i1 = Math.min(n, Math.floor(Math.max(ax, bx, qx)));
    const j0 = Math.max(0, Math.ceil(Math.min(az, bz, qz))), j1 = Math.min(n, Math.floor(Math.max(az, bz, qz)));
    for (let jj = j0; jj <= j1; jj++) for (let ii = i0; ii <= i1; ii++) {
      const l1 = ((bz - qz) * (ii - qx) + (qx - bx) * (jj - qz)) / den;
      const l2 = ((qz - az) * (ii - qx) + (ax - qx) * (jj - qz)) / den;
      const l3 = 1 - l1 - l2;
      if (l1 < -1e-6 || l2 < -1e-6 || l3 < -1e-6) continue;
      const y = l1 * W[a * 3 + 1] + l2 * W[b * 3 + 1] + l3 * W[c * 3 + 1];
      const k = jj * N1 + ii;
      if (y > quota[k]) {
        quota[k] = y;
        u[k] = l1 * g.uv[a * 2] + l2 * g.uv[b * 2] + l3 * g.uv[c * 2];
        v[k] = l1 * g.uv[a * 2 + 1] + l2 * g.uv[b * 2 + 1] + l3 * g.uv[c * 2 + 1];
      }
    }
  }
  // buchi della maglia: si riempiono con la media dei vicini (più volte), fuori dal modello resta fondale
  for (let giro = 0; giro < 6; giro++) {
    const nuova = quota.slice();
    for (let jj = 0; jj < N1; jj++) for (let ii = 0; ii < N1; ii++) {
      const k = jj * N1 + ii; if (quota[k] > -1e8) continue;
      let s = 0, m = 0, su = 0, sv = 0;
      for (const [di, dj] of [[-1, 0], [1, 0], [0, -1], [0, 1]]) {
        const i2 = ii + di, j2 = jj + dj; if (i2 < 0 || j2 < 0 || i2 > n || j2 > n) continue;
        const k2 = j2 * N1 + i2; if (quota[k2] > -1e8) { s += quota[k2]; su += u[k2]; sv += v[k2]; m++; }
      }
      if (m >= 2) { nuova[k] = s / m; u[k] = su / m; v[k] = sv / m; }
    }
    quota.set(nuova);
  }
  // fuori dal modello: fondale
  for (let k = 0; k < N1 * N1; k++) if (quota[k] < -1e8) quota[k] = -40;
  const ritocco = RITOCCHI[r.nome] || {};
  // 1. i modelli fatti da una griglia rada (Kauai e Oahu: 65 × 65 nodi) da vicino sono a faccette piatte: si
  //    ammorbidiscono con una sfocatura grande quanto la loro cella (sulle isole con la quota vera resta solo la costa)
  if (ritocco.liscia) sfoca(quota, N1, ritocco.liscia * n / 256);
  // 1 bis. la quota vera: dentro la costa del modello (la stessa della simulazione e del fondale del mare) si prende
  //    quella vera, con le sue creste e le sue valli; sulla riva si passa piano da una all'altra (primi 8 m di quota)
  if (vera) {
    const mlat = 111132.9 - 559.82 * Math.cos(2 * vera.lat * Math.PI / 180), mlon = 111412.84 * Math.cos(vera.lat * Math.PI / 180);
    for (let jj = 0; jj < N1; jj++) for (let ii = 0; ii < N1; ii++) {
      const k = jj * N1 + ii, mx = (x0 + ii * passo - r.x) / r.scala, mz = (z0 + jj * passo - r.z) / r.scala;
      const e = await quotaVera(vera.lon + mx * vera.metri / mlon, vera.lat - mz * vera.metri / mlat, vera.zoom);
      const yv = (vera.k * Math.max(0, e) - r.giu) * r.scala, ym = quota[k];
      const t = Math.max(0, Math.min(1, Math.min(yv, ym) / 8)), w = t * t * (3 - 2 * t);
      quota[k] = ym + (yv - ym) * w;
    }
  }
  // la discesa verso il bordo del riquadro, come in sim/rilievi.js (così il vulcano finisce in mare)
  const d = r.d;
  for (let jj = 0; jj < N1; jj++) for (let ii = 0; ii < N1; ii++) {
    const X = x0 + ii * passo, Z = z0 + jj * passo;
    const gx = ((X - r.x) / r.scala - d.x0) / r.dx, gz = ((Z - r.z) / r.scala - d.z0) / r.dz;
    const bordo = Math.min(gx, d.n - gx, gz, d.n - gz) / d.n;
    if (bordo < 0.1) quota[jj * N1 + ii] -= (1 - Math.max(0, bordo) * 10) * 150;
  }
  // 2. conche chiuse sotto il livello del mare (la caldera di Aogashima, buchi della maglia): l'acqua non ci arriva,
  //    il mare le mostrerebbe come pozze blu in mezzo al monte. Si alzano verso il punto in cui traboccherebbero
  //    (riempimento delle depressioni «a priorità», come nei programmi di idrologia), lasciando un po' di fondo.
  const pieno = riempiConche(quota, N1);
  for (let k = 0; k < N1 * N1; k++) {
    const F = pieno[k];
    if (F > quota[k] + 0.5 && F > 3) quota[k] = Math.max(quota[k], F - (F - quota[k]) * 0.35, Math.min(F, 4));
  }
  // 3. le lastre piatte appena sopra il mare (la base dei modelli, che sembrava una spiaggia enorme) vanno sott'acqua:
  //    la riva si sposta dove il terreno comincia davvero a salire (sopra i 3 m circa)
  const giuRiva = ritocco.riva ?? 4;
  for (let k = 0; k < N1 * N1; k++) { const y = quota[k], t = Math.max(0, Math.min(1, y / 8)); quota[k] = y - giuRiva * (1 - t * t * (3 - 2 * t)); }
  // 4. dettaglio: creste e canaloni piccoli (rumore «a creste», il più usato per i monti), forte sui fianchi alti e
  //    nullo sulla riva (la costa non cambia). Non sulle isole con la quota vera: lì le creste sono quelle vere
  if (ritocco.dettaglio && !vera) {
    for (let jj = 0; jj < N1; jj++) for (let ii = 0; ii < N1; ii++) {
      const k = jj * N1 + ii, y = quota[k]; if (y < 6) continue;
      const X = x0 + ii * passo, Z = z0 + jj * passo;
      let c = 0, amp = 1, f = 1 / 220, somma = 0;
      for (let o = 0; o < 4; o++) { const nn = valore(X * f, Z * f, 31 + o); c += (1 - Math.abs(nn * 2 - 1)) * amp; somma += amp; amp *= 0.5; f *= 2.1; }
      c = c / somma - 0.55;
      const peso = Math.min(1, (y - 6) / 40) * Math.min(1, y / 150 + 0.25);
      quota[k] = y + c * ritocco.dettaglio * peso;
    }
  }
  // 5. l'isola verde nel modello è tagliata dal bordo del riquadro (una costa dritta): si arrotonda, con la riva
  //    un po' mossa dal rumore
  if (ritocco.tondo) {
    const R = n * ritocco.tondo, c0 = n / 2;
    for (let jj = 0; jj < N1; jj++) for (let ii = 0; ii < N1; ii++) {
      const ang = Math.atan2(jj - c0, ii - c0), mosso = 1 + (valore(Math.cos(ang) * 2.5 + 7, Math.sin(ang) * 2.5 + 7, 5) - 0.5) * 0.25;
      const fuori = Math.hypot(ii - c0, jj - c0) / (R * mosso) - 0.8;
      if (fuori > 0) quota[jj * N1 + ii] -= Math.min(1, fuori / 0.2) ** 2 * 160;
    }
  }
  // occlusione ambientale cotta («a orizzonte»): da ogni nodo si guarda in 8 direzioni quanto il terreno intorno
  // copre il cielo. Le valli e i canaloni restano più scuri, le creste più chiare (la luce del sole la fa il gioco).
  const ao = new Uint8Array(N1 * N1);
  const passi = []; for (let dd = passo * 1.2; dd < 700; dd *= 1.45) passi.push(dd);
  for (let jj = 0; jj < N1; jj++) for (let ii = 0; ii < N1; ii++) {
    const k = jj * N1 + ii, y = quota[k];
    let occ = 0;
    for (let a = 0; a < 8; a++) {
      const dx = Math.cos(a * Math.PI / 4), dz = Math.sin(a * Math.PI / 4);
      let mt = 0;
      for (const dd of passi) {
        const i2 = Math.round(ii + dx * dd / passo), j2 = Math.round(jj + dz * dd / passo);
        if (i2 < 0 || j2 < 0 || i2 > n || j2 > n) break;
        mt = Math.max(mt, (Math.max(quota[j2 * N1 + i2], 0) - Math.max(y, 0)) / dd);
      }
      occ += mt / Math.sqrt(1 + mt * mt);
    }
    ao[k] = Math.round(Math.max(0, Math.min(1, 1 - occ / 8 * 1.3)) * 255);
  }
  // vegetazione dalla foto: quanto il colore è più verde che rosso e blu (come faceva lo shader dei vecchi modelli)
  const veg = new Uint8Array(N1 * N1);
  for (let k = 0; k < N1 * N1; k++) {
    let ver = 0, m = 0;
    // 3 × 3 campioni intorno al punto (la foto ha più dettaglio della mappa: si fa la media)
    for (let a = -1; a <= 1; a++) for (let b = -1; b <= 1; b++) {
      const px = Math.min(tex.w - 1, Math.max(0, Math.floor(((u[k] % 1 + 1) % 1) * tex.w) + a * 2));
      const py = Math.min(tex.h - 1, Math.max(0, Math.floor(((v[k] % 1 + 1) % 1) * tex.h) + b * 2));
      const o = (py * tex.w + px) * 4, R = tex.d[o] / 255, G = tex.d[o + 1] / 255, B = tex.d[o + 2] / 255;
      ver += Math.max(0, Math.min(1, (G - Math.max(R, B)) * 7 + 0.15 - Math.max(0, (R + G + B) / 3 - 0.55) * 2)); m++;
    }
    veg[k] = Math.round(ver / m * 255);
  }
  const q16 = new Int16Array(N1 * N1);
  let sopra = 0, alto = -1e9;
  for (let k = 0; k < N1 * N1; k++) { q16[k] = Math.max(-32000, Math.min(32000, Math.round(quota[k] * 10))); if (quota[k] > 0) sopra++; alto = Math.max(alto, quota[k]); }
  const blocco = Buffer.concat([Buffer.from(q16.buffer), Buffer.from(veg.buffer), Buffer.from(ao.buffer)]);
  const pad = (4 - (blocco.length % 4)) % 4;
  pezzi.push(blocco, Buffer.alloc(pad));
  mappe[r.nome] = { n, x0: +x0.toFixed(2), z0: +z0.toFixed(2), passo: +passo.toFixed(4), inizio };
  inizio += blocco.length + pad;
  console.log(r.nome, `n=${n} passo=${passo.toFixed(1)} m, sopra il mare ${(100 * sopra / (N1 * N1)).toFixed(0)}%, cima ${alto.toFixed(0)} m, ${(blocco.length / 1024).toFixed(0)} kB`);
}
await browser.close();

writeFileSync(`${qui}src/modelli/rilievi.bin`, gzipSync(Buffer.concat(pezzi), { level: 9 }));
writeFileSync(`${qui}src/grafica/rilievi-mappe.js`,
  `// Aurora Squadron: Pacific 1942 — dove stanno nel mondo le mappe dei rilievi (src/modelli/rilievi.bin).\n` +
  `// Scritto da strumenti/cuoci-rilievi.mjs: non si cambia a mano, si rigenera con lo strumento.\n` +
  `// n: celle per lato (i nodi sono n + 1); x0, z0: angolo della mappa; passo: metri tra due nodi; inizio: byte nel file.\n` +
  `export const MAPPE = ${JSON.stringify(mappe)};\n`);
console.log('scritto rilievi.bin', (inizio / 1024).toFixed(0), 'kB, compresso', (readFileSync(`${qui}src/modelli/rilievi.bin`).length / 1024).toFixed(0), 'kB');
