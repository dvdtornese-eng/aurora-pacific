// Aurora Squadron: Pacific 1942 — controlla i modelli veri (src/modelli, elencati in FLOTTA di grafica/flotta.js) prima
// della pubblicazione: se uno è troppo scuro o ha le normali che si annullano, la build si ferma.
//
// Davide (27/11): «tutti i modelli da vicino sono neri o molto scuri». Le cause misurate:
//   chiaro    colore dei vertici × texture (lineare, pesato sull'area dei triangoli): in alcuni modelli è 0,01–0,1.
//             Il gioco lo corregge con `luce: { k, gamma, fondo }` di FLOTTA (colore = k × (fondo + (1 − fondo) ×
//             colore)^gamma), senza toccare i file.
//             Qui si misura il colore corretto e si confronta col minimo per tipo (CHIARO_MINIMO in grafica/flotta.js).
//   normali   le normali rifatte dal gioco (computeVertexNormals) sui vertici saldati: dove si incontrano facce opposte
//             (spigoli vivi, fogli girati al contrario) si annullano e la faccia diventa nera. I modelli con `pieghe: true`
//             si rifanno con gli spigoli (toCreasedNormals); per gli altri qui si conta quanti vertici si annullerebbero.
//
//   shader    la luce dei modelli si attacca a righe degli shader di three (cuci in grafica/flotta.js) e il tetto del
//             bagliore a una riga di postprocessing (tettoBagliore in grafica/schermo.js). Se un aggiornamento delle
//             librerie le cambia, qui ci si ferma: in volo i modelli diventerebbero neri o gli scoppi dei soli.
//   file      un modello di FLOTTA che non c'è più (o non si legge) è un errore col suo nome, non un crash.
//   staccati  (7/12) gli aerei del giocatore (giocatore-*.glb, preparati da strumenti/prepara-caccia.mjs) devono essere
//             un pezzo solo: a quelli di Meshy carrello, serbatoi e pale ferme si tolgono per posizione, e un resto che
//             non tocca più niente rimane sospeso accanto all'aereo. Davide: «il P-47 ha un pezzo di solido nero
//             bloccato vicino all'elica» (il fondo di una pala, 34 cm). Oltre ISOLA_MAX la build si ferma.
//             (8/12) anche il P-51D (p51d.glb). Le pezze (pelle rifatta sopra un buco, appoggiata sul corpo, come
//             quelle dove c'era il moncone sotto le ali del P-51D: strumenti/togli-moncone.mjs) non sono resti.
//
// Uso: node app-sorgenti/aurora-squadron/pacifico/strumenti/controlla-modelli.mjs [--dettagli]
// Legge i GLB da solo (blocco JSON e blocco binario, interi normalizzati, KHR_mesh_quantization) e decodifica
// l'atlante con sharp. Esce con 1 se qualcosa non va.

import { readFileSync, readdirSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join, basename } from 'node:path';
import sharp from 'sharp';
import * as THREE from 'three';
import { createRequire } from 'node:module';
import { LuminanceMaterial, EdgeDetectionMaterial } from 'postprocessing';
import { FLOTTA, CHIARO_MINIMO, COLOR_VERTEX_R187, MARCA_VERTICE, MARCA_COLORE, MARCA_CIELO } from '../src/grafica/flotta.js';
import { RIGA_BAGLIORE, RIGA_SOGLIA, RIGHE_SMAA, LETTURA_BORDI } from '../src/grafica/schermo.js';
import { trovaIsole, descriviIsola, eUnaPezza } from './isole.mjs';

const DETTAGLI = process.argv.includes('--dettagli');
const ANNULLATE_MAX = 0.10;   // oltre il 10% di vertici con la normale annullata serve `pieghe: true`
const ISOLA_MAX = 0.10;       // un pezzo staccato dal corpo più lungo di 10 cm si vede dalla camera che insegue
// gli aerei del giocatore: giocatore-*.glb (strumenti/prepara-caccia.mjs) e il P-51D (p51d.glb, strumenti/prepara-p51.mjs)
const AEREI_GIOCATORE = /^(giocatore-.*|p51d)\.glb$/;
const W = [0.2126, 0.7152, 0.0722];   // luminanza (Rec. 709), sui colori lineari
const lin = c => (c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4));
const LIN8 = Float64Array.from({ length: 256 }, (_, i) => lin(i / 255));

// ---- lettura del GLB ----
const TIPI = { 5120: Int8Array, 5121: Uint8Array, 5122: Int16Array, 5123: Uint16Array, 5125: Uint32Array, 5126: Float32Array };
const LEGGI = { 5120: 'getInt8', 5121: 'getUint8', 5122: 'getInt16', 5123: 'getUint16', 5125: 'getUint32', 5126: 'getFloat32' };
const COMPONENTI = { SCALAR: 1, VEC2: 2, VEC3: 3, VEC4: 4, MAT4: 16 };
// interi normalizzati → 0..1 o −1..1 (come vuole glTF)
const NORMA = { 5120: v => Math.max(v / 127, -1), 5121: v => v / 255, 5122: v => Math.max(v / 32767, -1), 5123: v => v / 65535 };

function leggiGlb(file) {
  const b = readFileSync(file);
  if (b.readUInt32LE(0) !== 0x46546c67) throw new Error('non è un GLB');
  let o = 12, json = null, bin = null;
  while (o < b.length) {
    const lung = b.readUInt32LE(o), tipo = b.readUInt32LE(o + 4), dati = b.subarray(o + 8, o + 8 + lung);
    if (tipo === 0x4e4f534a) json = JSON.parse(dati.toString('utf8'));
    else if (tipo === 0x004e4942) bin = dati;
    o += 8 + lung;
  }
  const dv = new DataView(bin.buffer, bin.byteOffset, bin.byteLength);
  // un accessor in numeri a virgola mobile (interi normalizzati già divisi)
  const accessor = i => {
    const a = json.accessors[i];
    if (a.sparse) throw new Error('accessor sparso non gestito');
    const bv = json.bufferViews[a.bufferView], n = COMPONENTI[a.type], T = TIPI[a.componentType];
    const passo = bv.byteStride || T.BYTES_PER_ELEMENT * n, inizio = (bv.byteOffset || 0) + (a.byteOffset || 0);
    const leggi = dv[LEGGI[a.componentType]].bind(dv), norma = a.normalized ? NORMA[a.componentType] : null;
    const out = new Float64Array(a.count * n);
    for (let k = 0; k < a.count; k++) for (let c = 0; c < n; c++) {
      const v = leggi(inizio + k * passo + c * T.BYTES_PER_ELEMENT, true);
      out[k * n + c] = norma ? norma(v) : v;
    }
    return { v: out, n, count: a.count };
  };
  const vista = i => { const bv = json.bufferViews[i]; return bin.subarray(bv.byteOffset || 0, (bv.byteOffset || 0) + bv.byteLength); };
  return { json, accessor, vista };
}

// matrice di un nodo (TRS o matrix), colonne come glTF
function matriceNodo(n) {
  if (n.matrix) return n.matrix.slice();
  const [x, y, z, w] = n.rotation || [0, 0, 0, 1], [sx, sy, sz] = n.scale || [1, 1, 1], [tx, ty, tz] = n.translation || [0, 0, 0];
  return [
    (1 - 2 * (y * y + z * z)) * sx, 2 * (x * y + z * w) * sx, 2 * (x * z - y * w) * sx, 0,
    2 * (x * y - z * w) * sy, (1 - 2 * (x * x + z * z)) * sy, 2 * (y * z + x * w) * sy, 0,
    2 * (x * z + y * w) * sz, 2 * (y * z - x * w) * sz, (1 - 2 * (x * x + y * y)) * sz, 0,
    tx, ty, tz, 1,
  ];
}
const per = (a, b) => { const r = new Array(16).fill(0); for (let i = 0; i < 4; i++) for (let j = 0; j < 4; j++) for (let k = 0; k < 4; k++) r[j * 4 + i] += a[k * 4 + i] * b[j * 4 + k]; return r; };

// la prima maglia della scena (come prepara() in grafica/flotta.js) con la sua matrice nel mondo
function primaMaglia(json) {
  const scena = json.scenes[json.scene || 0];
  const visita = (i, m) => {
    const n = json.nodes[i], mm = per(m, matriceNodo(n));
    if (n.mesh !== undefined) return { mesh: json.meshes[n.mesh], m: mm };
    for (const f of n.children || []) { const r = visita(f, mm); if (r) return r; }
    return null;
  };
  const I = [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1];
  for (const r of scena.nodes) { const t = visita(r, I); if (t) return t; }
  throw new Error('nessuna maglia');
}

// posizioni dei vertici nel mondo (la matrice del nodo già applicata) e indici dei triangoli di una primitiva
function nelMondo(accessor, p, m) {
  const P = accessor(p.attributes.POSITION), nv = P.count;
  const pos = new Float64Array(nv * 3);
  for (let i = 0; i < nv; i++) {
    const x = P.v[i * P.n], y = P.v[i * P.n + 1], z = P.v[i * P.n + 2];
    pos[i * 3] = m[0] * x + m[4] * y + m[8] * z + m[12];
    pos[i * 3 + 1] = m[1] * x + m[5] * y + m[9] * z + m[13];
    pos[i * 3 + 2] = m[2] * x + m[6] * y + m[10] * z + m[14];
  }
  const ind = p.indices !== undefined ? accessor(p.indices).v : Float64Array.from({ length: nv }, (_, i) => i);
  return { pos, ind, nv };
}

// i pezzi staccati dal corpo di un aereo del giocatore: tutte le isole tranne la più grande, dalla più lunga, senza le
// pezze (pelle rifatta appoggiata sul corpo da strumenti/togli-moncone.mjs: isole.mjs, eUnaPezza)
function staccati(file) {
  const { json, accessor } = leggiGlb(file);
  const { mesh, m } = primaMaglia(json);
  const { pos, ind } = nelMondo(accessor, mesh.primitives[0], m);
  const isole = trovaIsole(pos, ind);
  const pezzi = isole.slice(1).filter(i => !eUnaPezza(i, isole[0], pos, ind)).sort((a, b) => b.diagonale - a.diagonale);
  pezzi.pezze = isole.length - 1 - pezzi.length;
  return pezzi;
}

async function misura(nome, c) {
  const { json, accessor, vista } = leggiGlb(fileURLToPath(c.f));
  const { mesh, m } = primaMaglia(json);
  const p = mesh.primitives[0], att = p.attributes;
  const { pos, ind, nv } = nelMondo(accessor, p, m);
  const col = att.COLOR_0 !== undefined ? accessor(att.COLOR_0) : null;
  const mat = json.materials && json.materials[p.material ?? 0];
  const fattore = (mat && mat.pbrMetallicRoughness && mat.pbrMetallicRoughness.baseColorFactor) || [1, 1, 1, 1];
  const ti = mat && mat.pbrMetallicRoughness && mat.pbrMetallicRoughness.baseColorTexture;
  let tex = null;
  if (ti && att.TEXCOORD_0 !== undefined) {
    const img = json.images[json.textures[ti.index].source];
    const { data, info } = await sharp(vista(img.bufferView)).removeAlpha().raw().toBuffer({ resolveWithObject: true });
    tex = { data, w: info.width, h: info.height, uv: accessor(att.TEXCOORD_0) };
  }
  // la correzione del gioco (vedi vesti() in grafica/flotta.js): k × (fondo + (1 − fondo) × colore)^gamma, per canale
  const { k = 1, gamma = 1, fondo = '#000000' } = c.luce || {};
  const F = [1, 3, 5].map(i => lin(parseInt(fondo.slice(i, i + 2), 16) / 255));
  const corretto = (v, ch) => Math.pow(F[ch] + (1 - F[ch]) * v, gamma);

  // per ogni triangolo: area, colore (vertici × texture al baricentro), normale della faccia per il conto delle annullate
  const nt = ind.length / 3;
  const somma = new Float64Array(nv * 3), lunghe = new Float64Array(nv);
  const lum = [];   // [luminanza corretta, area] per i percentili
  let area = 0, chiaro = 0, crudo = 0;
  for (let t = 0; t < nt; t++) {
    const a = ind[t * 3], b = ind[t * 3 + 1], d = ind[t * 3 + 2];
    const e1x = pos[b * 3] - pos[a * 3], e1y = pos[b * 3 + 1] - pos[a * 3 + 1], e1z = pos[b * 3 + 2] - pos[a * 3 + 2];
    const e2x = pos[d * 3] - pos[a * 3], e2y = pos[d * 3 + 1] - pos[a * 3 + 1], e2z = pos[d * 3 + 2] - pos[a * 3 + 2];
    const nx = e1y * e2z - e1z * e2y, ny = e1z * e2x - e1x * e2z, nz = e1x * e2y - e1y * e2x, l = Math.hypot(nx, ny, nz);
    for (const v of [a, b, d]) { somma[v * 3] += nx; somma[v * 3 + 1] += ny; somma[v * 3 + 2] += nz; lunghe[v] += l; }
    const A = l / 2;
    if (!A) continue;
    let r = fattore[0], g = fattore[1], bb = fattore[2];
    if (col) for (const [ch, i] of [[0, 0], [1, 1], [2, 2]]) {
      const v = (col.v[a * col.n + i] + col.v[b * col.n + i] + col.v[d * col.n + i]) / 3;
      if (ch === 0) r *= v; else if (ch === 1) g *= v; else bb *= v;
    }
    if (tex) {
      const u = (tex.uv.v[a * 2] + tex.uv.v[b * 2] + tex.uv.v[d * 2]) / 3, w = (tex.uv.v[a * 2 + 1] + tex.uv.v[b * 2 + 1] + tex.uv.v[d * 2 + 1]) / 3;
      const x = ((Math.floor((u - Math.floor(u)) * tex.w) % tex.w) + tex.w) % tex.w, y = ((Math.floor((w - Math.floor(w)) * tex.h) % tex.h) + tex.h) % tex.h;
      const o = (y * tex.w + x) * 3;
      r *= LIN8[tex.data[o]]; g *= LIN8[tex.data[o + 1]]; bb *= LIN8[tex.data[o + 2]];
    }
    const L0 = W[0] * r + W[1] * g + W[2] * bb;
    const L1 = k * (W[0] * corretto(r, 0) + W[1] * corretto(g, 1) + W[2] * corretto(bb, 2));
    area += A; crudo += L0 * A; chiaro += L1 * A;
    lum.push([L1, A]);
  }
  // normali annullate: la somma delle facce attorno al vertice è meno del 30% della somma delle loro lunghezze
  let annullate = 0, usati = 0;
  for (let v = 0; v < nv; v++) {
    if (!lunghe[v]) continue;
    usati++;
    if (Math.hypot(somma[v * 3], somma[v * 3 + 1], somma[v * 3 + 2]) < 0.3 * lunghe[v]) annullate++;
  }
  // percentili (pesati sull'area) del colore corretto: il 95° dice se la correzione brucia le parti chiare
  lum.sort((x, y) => x[0] - y[0]);
  const perc = q => { let s = 0; for (const [L, A] of lum) { s += A; if (s >= q * area) return L; } return lum.length ? lum[lum.length - 1][0] : 0; };
  return { nome, tipo: c.tipo, file: basename(fileURLToPath(c.f)), tri: nt, tex: !!tex, crudo: crudo / area, chiaro: chiaro / area,
    p50: perc(0.5), p95: perc(0.95), annullate: usati ? annullate / usati : 0, pieghe: !!c.pieghe, k, gamma, fondo: c.luce && c.luce.fondo };
}

const t0 = performance.now();
let errori = 0;
// ---- gli shader delle librerie: le righe dove si attaccano cuci() e tettoBagliore() ----
const LIBRERIE = 'three è cambiato: aggiorna COLORE_VERTICE e cuci() in grafica/flotta.js';
for (const [nome, sh] of [['lambert', THREE.ShaderLib.lambert], ['standard', THREE.ShaderLib.standard]]) {
  for (const [testo, marca] of [[sh.vertexShader, MARCA_VERTICE], [sh.fragmentShader, MARCA_COLORE], [sh.fragmentShader, MARCA_CIELO]]) {
    if (!testo.includes(marca)) { errori++; console.log(`NO  shader ${nome}: manca ${marca} (${LIBRERIE})`); }
  }
}
if (THREE.ShaderChunk.color_vertex.trim() !== COLOR_VERTEX_R187.trim()) { errori++; console.log(`NO  color_vertex diverso da quello di r187 (${LIBRERIE})`); }
const sogliaPP = new LuminanceMaterial().fragmentShader;
if (!sogliaPP.includes(RIGA_BAGLIORE) || !sogliaPP.includes(RIGA_SOGLIA)) {
  errori++; console.log('NO  postprocessing è cambiato: il tetto del bagliore non trova le sue righe (tettoBagliore in grafica/schermo.js)');
}
// (5/12) l'SMAA nel passaggio degli effetti (smaaInsieme in grafica/schermo.js): senza queste righe il gioco funziona
// lo stesso, ma torna al passaggio in più. Si ferma la compilazione per accorgersene
const testoPP = readFileSync(createRequire(import.meta.url).resolve('postprocessing'), 'utf8');
if (!RIGHE_SMAA.every(r => testoPP.includes(r)) || !new RegExp(LETTURA_BORDI.source).test(new EdgeDetectionMaterial().fragmentShader)) {
  errori++; console.log('NO  postprocessing è cambiato: l\'SMAA non trova le righe da tagliare al bianco (smaaInsieme in grafica/schermo.js)');
}

// ---- i modelli: un file che manca o non si legge è un errore col suo nome ----
const righe = await Promise.all(Object.entries(FLOTTA).map(([nome, c]) => misura(nome, c)
  .catch(e => ({ nome, file: basename(fileURLToPath(c.f)), rotto: e.code === 'ENOENT' ? 'file mancante' : e.message }))));
const f2 = x => x.toFixed(3);
for (const r of righe) {
  if (r.rotto) {
    errori++;
    console.log(`NO  ${r.nome.padEnd(13)} ${r.file}: ${r.rotto} (correggi FLOTTA.${r.nome} in grafica/flotta.js o rimetti il file)`);
    continue;
  }
  const minimo = CHIARO_MINIMO[r.tipo] ?? CHIARO_MINIMO.altro;
  const scuro = r.chiaro < minimo, normali = !r.pieghe && r.annullate > ANNULLATE_MAX;
  if (scuro || normali) errori++;
  if (DETTAGLI || scuro || normali) {
    console.log(`${(scuro || normali) ? 'NO ' : 'ok '} ${r.nome.padEnd(13)} ${r.tipo.padEnd(6)} tri ${String(r.tri).padStart(6)} ${r.tex ? 'atlante' : 'vertici'}`
      + `  chiaro ${f2(r.crudo)} → ${f2(r.chiaro)} (min ${minimo}, p50 ${f2(r.p50)}, p95 ${f2(r.p95)}, k ${r.k}, gamma ${r.gamma}${r.fondo ? ', fondo ' + r.fondo : ''})`
      + `  normali annullate ${(r.annullate * 100).toFixed(1)}%${r.pieghe ? ' (pieghe)' : ''}`);
  }
  if (scuro) console.log(`    ${r.nome}: troppo scuro (${f2(r.chiaro)} < ${minimo}): alzare luce.k o abbassare luce.gamma in FLOTTA`);
  if (normali) console.log(`    ${r.nome}: ${(r.annullate * 100).toFixed(0)}% di normali annullate: in FLOTTA serve pieghe: true`);
}
// un modello nella cartella che FLOTTA non conosce: non è un errore (si può preparare prima di usarlo), ma si dice
const DIR = join(dirname(fileURLToPath(import.meta.url)), '../src/modelli');
const noti = new Set(Object.values(FLOTTA).map(c => basename(fileURLToPath(c.f))));
for (const f of readdirSync(DIR)) if (/^(aereo|nave|terra|edificio)-.*\.glb$/.test(f) && !noti.has(f)) console.log(`    nota: ${f} non è in FLOTTA (non controllato)`);
// ---- gli aerei del giocatore: un pezzo solo ----
let caccia = 0;
for (const f of readdirSync(DIR).filter(f => AEREI_GIOCATORE.test(f)).sort()) {
  caccia++;
  let pezzi;
  try { pezzi = staccati(join(DIR, f)); } catch (e) { errori++; console.log(`NO  ${f}: ${e.message}`); continue; }
  const grossi = pezzi.filter(i => i.diagonale > ISOLA_MAX);
  if (grossi.length) {
    errori++;
    console.log(`NO  ${f}: ${grossi.length === 1 ? 'un pezzo staccato' : grossi.length + ' pezzi staccati'} dal corpo (in volo resta sospeso accanto all'aereo)`);
    for (const i of grossi) console.log(`    ${descriviIsola(i)}`);
    console.log(`    toglierli: NODE_PATH=/tmp/gltf/node_modules node strumenti/togli-isole.mjs src/modelli/${f} --togli`);
  } else if (DETTAGLI) {
    console.log(`ok  ${f.padEnd(22)} un pezzo solo${pezzi.pezze ? ` più ${pezzi.pezze} ${pezzi.pezze === 1 ? 'pezza' : 'pezze'}` : ''}${pezzi.length ? ` (${pezzi.length} briciole sotto i ${ISOLA_MAX * 100} cm, la più lunga ${Math.round(pezzi[0].diagonale * 100)} cm)` : ''}`);
  }
}
const ms = performance.now() - t0;
if (errori) { console.error(`controlla-modelli: ${errori} modelli da sistemare (${ms.toFixed(0)} ms)`); process.exit(1); }
console.log(`controlla-modelli: ${righe.length} modelli a posto, ${caccia} aerei del giocatore in un pezzo solo (${ms.toFixed(0)} ms)`);
