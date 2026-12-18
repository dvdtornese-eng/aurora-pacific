// Aurora Squadron: Pacific 1942 — controlla le visuali degli aerei del giocatore prima della pubblicazione (18/12, nella build).
//
// Davide (18/12): «I nuovi modelli 3D hanno bisogno di ulteriori affinamenti: spazi vuoti, visuali errate, come visuali di plancia che
// lasciano spazio vuoto sotto la cloche». Cosa è stato trovato e ora si controlla da solo, per ogni aereo del giocatore:
//   cabina      la visuale COCKPIT è un'immagine per aereo (src/grafica/cabine). F6F e B-25 usavano la copia di quella del Corsair e del TBF
//               (segnaposto): ogni aereo deve avere la sua (stesso file = errore; le varianti, `variante` nella scheda, usano quella della
//               base). E sotto la barra restava un muro verde buio e vuoto: nel terzo inferiore dell'immagine i pixel scuri e piatti non
//               possono superare CABINA_VUOTO_MAX (le cabine nuove hanno il vano dei piedi aperto con pedali e pavimento: strumenti/cabine/
//               cabina.py, pedaliera()). Le cabine storiche (CABINE_STORICHE: i primi otto aerei, che a Davide piacciono) non si toccano.
//   camere      dorso, ala, muso e coda sono punti fissi sull'aereo (scheda, `attacchi`) scritti a occhio. Quelli di B-25 e G4M per l'ala stavano
//               DENTRO l'ala (la camera tagliava il corpo: si vedeva un'immagine buia e bucata). Si lanciano raggi dal punto della camera sul
//               modello vero (giocatore-<id>.glb, nel riferimento del gioco): per dorso, ala e coda (che guardano l'aereo da fuori) la superficie
//               più vicina deve stare oltre DISTANZA_MIN; per tutte niente di visibile (facce rivolte alla camera: i materiali hanno una faccia
//               sola) deve cadere davanti al piano vicino della visuale (`vicino` di VISTA in scena.js, letto da lì) nel campo visivo. Il muso
//               sta nel muso per forza (da dentro si vede fuori): lì non conta la distanza.
// Uso: node app-sorgenti/aurora-squadron/pacifico/strumenti/controlla-visuali.mjs [--dettagli]
// Esce con 1 se qualcosa non va. Per fotografare le visuali a mano: strumenti/foto-aereo-vicino.mjs e prova-dispositivi-browser.mjs.
import { readFileSync, existsSync } from 'node:fs';
import { createHash } from 'node:crypto';
import { fileURLToPath } from 'node:url';
import { join } from 'node:path';
import sharp from 'sharp';
import { PAC } from './comune.mjs';
import { AEREI_GIOCO } from '../src/aerei/index.js';

const DETTAGLI = process.argv.includes('--dettagli');
// i primi otto aerei: le loro cabine (a Davide piacciono) restano come sono; ogni aereo aggiunto dopo ha il vano dei piedi in vista
export const CABINE_STORICHE = ['p51', 'f4u', 'p47', 'p38', 'tbf', 'sbd', 'a6m', 'jfight'];
const CABINA_VUOTO_MAX = 0.30;     // quota di pixel scuri e piatti nel 30% più basso dell'immagine (storiche 0,37–0,58, nuove 0,06–0,18)
const DISTANZA_MIN = 0.20;         // m: la camera non può stare a meno di 20 cm da una superficie dell'aereo
const MARGINE_VICINO = 1.5;        // niente a meno di 1,5 volte il piano vicino della visuale nel campo visivo
const ASPETTO = 844 / 390;         // il telefono di lato (il campo più largo)
const VISTE_CAMERA = ['dorso', 'ala', 'muso', 'coda'];

let errori = 0;
const ok = (c, si, d) => { if (!si) { errori++; console.log(`NO  ${c}${d ? '  ' + d : ''}`); } else if (DETTAGLI) console.log(`ok  ${c}${d ? '  ' + d : ''}`); };

// ---- i parametri delle visuali, letti da scena.js (se cambia la forma delle righe ci si ferma e si aggiorna qui) ----
const sorgenteScena = readFileSync(join(PAC, 'src/scena.js'), 'utf8');
const VISTA = {};
for (const m of sorgenteScena.matchAll(/attacco: '(\w+)', giu: ([\d.]+), vicino: ([\d.]+), fov: (\d+)/g)) VISTA[m[1]] = { giu: +m[2], vicino: +m[3], fov: +m[4] };
for (const n of VISTE_CAMERA) if (!VISTA[n]) { console.error(`NO  la visuale «${n}» non si legge più da scena.js (VISTA): aggiorna controlla-visuali.mjs`); process.exit(1); }

// ---- il modello: tutti i triangoli di tutte le maglie, nel riferimento del gioco (la matrice dei nodi già applicata) ----
const TIPI = { 5120: Int8Array, 5121: Uint8Array, 5122: Int16Array, 5123: Uint16Array, 5125: Uint32Array, 5126: Float32Array };
const LEGGI = { 5120: 'getInt8', 5121: 'getUint8', 5122: 'getInt16', 5123: 'getUint16', 5125: 'getUint32', 5126: 'getFloat32' };
const COMPONENTI = { SCALAR: 1, VEC2: 2, VEC3: 3, VEC4: 4 };
const NORMA = { 5120: v => Math.max(v / 127, -1), 5121: v => v / 255, 5122: v => Math.max(v / 32767, -1), 5123: v => v / 65535 };
const I4 = [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1];
const per = (a, b) => { const r = new Array(16).fill(0); for (let i = 0; i < 4; i++) for (let j = 0; j < 4; j++) for (let k = 0; k < 4; k++) r[j * 4 + i] += a[k * 4 + i] * b[j * 4 + k]; return r; };
function matriceNodo(n) {
  if (n.matrix) return n.matrix.slice();
  const [x, y, z, w] = n.rotation || [0, 0, 0, 1], [sx, sy, sz] = n.scale || [1, 1, 1], [tx, ty, tz] = n.translation || [0, 0, 0];
  return [(1 - 2 * (y * y + z * z)) * sx, 2 * (x * y + z * w) * sx, 2 * (x * z - y * w) * sx, 0, 2 * (x * y - z * w) * sy, (1 - 2 * (x * x + z * z)) * sy, 2 * (y * z + x * w) * sy, 0,
    2 * (x * z + y * w) * sz, 2 * (y * z - x * w) * sz, (1 - 2 * (x * x + y * y)) * sz, 0, tx, ty, tz, 1];
}
function triangoli(file) {
  const b = readFileSync(file);
  if (b.readUInt32LE(0) !== 0x46546c67) throw new Error('non è un GLB');
  let o = 12, json = null, bin = null;
  while (o < b.length) {
    const lung = b.readUInt32LE(o), tipo = b.readUInt32LE(o + 4), dati = b.subarray(o + 8, o + 8 + lung);
    if (tipo === 0x4e4f534a) json = JSON.parse(dati.toString('utf8')); else if (tipo === 0x004e4942) bin = dati;
    o += 8 + lung;
  }
  if ((json.extensionsUsed || []).includes('EXT_meshopt_compression')) throw new Error('GLB compresso con meshopt: la build lo comprime dopo, i sorgenti no');
  const dv = new DataView(bin.buffer, bin.byteOffset, bin.byteLength);
  const accessor = i => {
    const a = json.accessors[i], bv = json.bufferViews[a.bufferView], n = COMPONENTI[a.type], T = TIPI[a.componentType];
    const passo = bv.byteStride || T.BYTES_PER_ELEMENT * n, inizio = (bv.byteOffset || 0) + (a.byteOffset || 0);
    const leggi = dv[LEGGI[a.componentType]].bind(dv), norma = a.normalized ? NORMA[a.componentType] : null;
    const out = new Float64Array(a.count * n);
    for (let k = 0; k < a.count; k++) for (let c = 0; c < n; c++) { const v = leggi(inizio + k * passo + c * T.BYTES_PER_ELEMENT, true); out[k * n + c] = norma ? norma(v) : v; }
    return { v: out, n, count: a.count };
  };
  const tri = [];
  const visita = (i, m) => {
    const n = json.nodes[i], mm = per(m, matriceNodo(n));
    if (n.mesh !== undefined) for (const p of json.meshes[n.mesh].primitives) {
      if (p.mode !== undefined && p.mode !== 4) continue;
      const P = accessor(p.attributes.POSITION), ind = p.indices !== undefined ? accessor(p.indices).v : Float64Array.from({ length: P.count }, (_, k) => k);
      const w = k => { const x = P.v[k * P.n], y = P.v[k * P.n + 1], z = P.v[k * P.n + 2]; return [mm[0] * x + mm[4] * y + mm[8] * z + mm[12], mm[1] * x + mm[5] * y + mm[9] * z + mm[13], mm[2] * x + mm[6] * y + mm[10] * z + mm[14]]; };
      const specchio = mm[0] * (mm[5] * mm[10] - mm[6] * mm[9]) - mm[4] * (mm[1] * mm[10] - mm[2] * mm[9]) + mm[8] * (mm[1] * mm[6] - mm[2] * mm[5]) < 0;   // nodo a specchio: il giro dei vertici si inverte
      for (let k = 0; k + 2 < ind.length; k += 3) tri.push(...w(ind[k]), ...w(ind[specchio ? k + 2 : k + 1]), ...w(ind[specchio ? k + 1 : k + 2]));
    }
    for (const f of n.children || []) visita(f, mm);
  };
  for (const r of json.scenes[json.scene || 0].nodes) visita(r, I4);
  return Float32Array.from(tri);
}

// distanza del primo triangolo colpito da un raggio (Möller–Trumbore), Infinity se niente. Con `soloFronte` conta solo le facce
// rivolte verso l'occhio: i materiali sono a una faccia sola, da dentro un corpo chiuso si vede fuori (è il caso del muso)
function colpo(T, o, d, soloFronte = false) {
  let best = Infinity;
  const N = T.length / 9;
  for (let i = 0; i < N; i++) {
    const k = i * 9, ax = T[k], ay = T[k + 1], az = T[k + 2];
    const e1x = T[k + 3] - ax, e1y = T[k + 4] - ay, e1z = T[k + 5] - az, e2x = T[k + 6] - ax, e2y = T[k + 7] - ay, e2z = T[k + 8] - az;
    const px = d[1] * e2z - d[2] * e2y, py = d[2] * e2x - d[0] * e2z, pz = d[0] * e2y - d[1] * e2x;
    const det = e1x * px + e1y * py + e1z * pz; if (Math.abs(det) < 1e-12 || (soloFronte && det < 0)) continue;
    const iv = 1 / det, tx = o[0] - ax, ty = o[1] - ay, tz = o[2] - az;
    const u = (tx * px + ty * py + tz * pz) * iv; if (u < 0 || u > 1) continue;
    const qx = ty * e1z - tz * e1y, qy = tz * e1x - tx * e1z, qz = tx * e1y - ty * e1x;
    const v = (d[0] * qx + d[1] * qy + d[2] * qz) * iv; if (v < 0 || u + v > 1) continue;
    const t = (e2x * qx + e2y * qy + e2z * qz) * iv; if (t > 1e-4 && t < best) best = t;
  }
  return best;
}
const DIREZIONI = []; for (let x = -1; x <= 1; x++) for (let y = -1; y <= 1; y++) for (let z = -1; z <= 1; z++) if (x || y || z) { const l = Math.hypot(x, y, z); DIREZIONI.push([x / l, y / l, z / l]); }

/** Misura una camera: distanza dalla superficie più vicina e quota del campo visivo (griglia di raggi) che cade davanti al piano vicino. */
export function misuraCamera(T, punto, v, aspetto = ASPETTO) {
  let dmin = Infinity;
  for (const d of DIREZIONI) dmin = Math.min(dmin, colpo(T, punto, d));
  const th = Math.tan(v.fov * Math.PI / 360), cg = Math.cos(v.giu), sg = Math.sin(v.giu);
  let tot = 0, davanti = 0;
  for (let gy = -3; gy <= 3; gy++) for (let gx = -6; gx <= 6; gx++) {
    const x = gx / 6 * th * aspetto, y = gy / 3 * th, z = -1;     // nel riferimento della camera (guarda −z, scende di `giu`)
    const yy = y * cg - z * sg, zz = y * sg + z * cg, l = Math.hypot(x, yy, zz), d = [x / l, yy / l, zz / l];
    const prof = colpo(T, punto, d, true) * Math.abs(d[2] * cg + d[1] * sg);
    tot++; if (prof < v.vicino * MARGINE_VICINO) davanti++;
  }
  return { dmin, davanti: davanti / tot };
}

// ---- le cabine ----
const hashDi = f => createHash('sha1').update(readFileSync(f)).digest('hex');
const percorso = u => fileURLToPath(u);
const aerei = AEREI_GIOCO.filter(s => s.pronto !== false && s.catalogo?.pronto !== false);
const hash = new Map();
for (const s of aerei) {
  const f = percorso(s.cabina);
  if (!existsSync(f)) { ok(`${s.id}: l'immagine della cabina c'è`, false, f); continue; }
  hash.set(s.id, hashDi(f));
}
for (const s of aerei) {
  if (!hash.has(s.id)) continue;
  const copie = aerei.filter(a => a.id !== s.id && hash.get(a.id) === hash.get(s.id) && a.variante !== s.id && s.variante !== a.id && (!s.variante || s.variante !== a.variante));
  ok(`${s.id}: la cabina è sua, non una copia di quella di un altro aereo`, !copie.length, `uguale a ${copie.map(a => a.id).join(', ')} (segnaposto: si fa con strumenti/cabine/cabina.py)`);
}
for (const s of aerei) {
  if (!hash.has(s.id) || s.variante) continue;
  if (CABINE_STORICHE.includes(s.id)) { if (DETTAGLI) console.log(`--  ${s.id}: cabina storica, vano dei piedi non controllato`); continue; }
  const { data, info } = await sharp(percorso(s.cabina)).ensureAlpha().resize(990, 833, { fit: 'fill' }).raw().toBuffer({ resolveWithObject: true });
  const W = info.width, H = info.height, luma = new Float32Array(W * H), alfa = new Uint8Array(W * H);
  for (let i = 0; i < W * H; i++) { luma[i] = 0.2126 * data[i * 4] + 0.7152 * data[i * 4 + 1] + 0.0722 * data[i * 4 + 2]; alfa[i] = data[i * 4 + 3]; }
  const y0 = Math.floor(H * 0.70); let scuri = 0;
  for (let y = y0; y < H; y++) for (let x = 0; x < W; x++) {
    const i = y * W + x; if (alfa[i] <= 200) continue;
    const g = Math.abs(luma[i] - (x ? luma[i - 1] : luma[i])) + Math.abs(luma[i] - (y ? luma[i - W] : luma[i]));
    if (luma[i] < 28 && g < 4) scuri++;
  }
  const quota = scuri / ((H - y0) * W);
  ok(`${s.id}: sotto la barra non resta un vano buio e vuoto (pixel scuri e piatti ${(quota * 100).toFixed(0)}% ≤ ${CABINA_VUOTO_MAX * 100}%)`, quota <= CABINA_VUOTO_MAX, 'rifai la cabina con il vano dei piedi in vista (cabina.py, pedaliera())');
}

// ---- le camere ----
for (const s of aerei) {
  const f = percorso(s.modello.file);
  if (!existsSync(f)) continue;     // il file mancante lo dice controlla-aerei
  let T;
  try { T = triangoli(f); } catch (e) { ok(`${s.id}: il modello si legge`, false, e.message); continue; }
  for (const nome of VISTE_CAMERA) {
    const p = s.attacchi?.[nome]; if (!p) { ok(`${s.id}: la camera «${nome}» c'è`, false); continue; }
    const r = misuraCamera(T, p, VISTA[nome]);
    // dorso, ala e coda guardano l'aereo da fuori: non possono stare dentro il corpo. Il muso sta nel muso per forza: lì conta solo che nessuna faccia visibile cada davanti al piano vicino
    const fuori = nome === 'muso' || r.dmin >= DISTANZA_MIN;
    ok(`${s.id}: camera ${nome} libera (${nome === 'muso' ? '' : `superficie più vicina a ${r.dmin.toFixed(2)} m ≥ ${DISTANZA_MIN}, `}davanti al piano vicino ${(r.davanti * 100).toFixed(0)}% = 0)`,
      fuori && r.davanti === 0, `la camera ${nome} (attacchi della scheda src/aerei/${s.id}.js, [${p.join(', ')}]) sta dentro o contro l'aereo: portala fuori`);
  }
}

if (errori) { console.log(`\n${errori} problemi nelle visuali`); process.exit(1); }
console.log(`visuali a posto: ${aerei.length} aerei (cabine proprie e vano dei piedi, camere fuori dal corpo)`);
