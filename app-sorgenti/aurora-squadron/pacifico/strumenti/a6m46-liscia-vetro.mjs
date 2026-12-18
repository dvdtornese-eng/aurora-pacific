// Aurora Squadron: Pacific 1942 — A6M ZERO TSU-46: la bolla del tettuccio del file è fatta di pochi triangoli lunghi e storti (lato mediano 13 cm, fino a 40 cm)
// e dei telai in rilievo di Meshy restano pieghe: staccata dal guscio da creaTettuccioDalFile (grafica/tettuccio.js) la pelle diventa un vetro con buchi, schegge
// nere e il bordo a denti. Questo passo non aggiunge né toglie triangoli (la maglia, le uv e il collegamento col corpo restano quelli): per i vertici della bolla
//   1. rilassa la posizione sulla pelle (media dei vicini: i triangoli si distribuiscono meglio e le pieghe si distendono)
//   2. e la rimette sulla superficie vera del modello PIENO (PESANTE=… di prepara-caccia.mjs): la distanza dall'asse del tettuccio in ogni punto (z, angolo) si legge
//      dai vertici del modello pieno, tenendo il più lontano per cella e sfumando 5-6 cm (i telai in rilievo e le rughe spariscono, la forma resta)
// Il peso sfuma da 0 sul bordo della zona (il bordo della cabina, l'inizio del parabrezza, la fine del vetro) a 1 a 7 cm di distanza, così il vetro resta attaccato
// al corpo. Le misure sono nel riferimento del gioco (muso −z, origine sull'asse dell'elica) e valgono solo per questo modello. Si usa per ultimo, sul modello
// finito (src/modelli/giocatore-a6m46.glb, dopo cuoci-dettagli, togli-isole e raddrizza-scritte; le uv restano) con il pieno di prepara-caccia.mjs (PESANTE=…, già
// passato da a6m46-appiattisci.mjs) e lo riscrive al suo posto: 463 vertici, spostamento massimo 20 cm lungo la pelle, i triangoli di taglio vanno da 32 a 0.
// Dalla cartella pacifico/:
//   NODE_PATH=/tmp/gltf/node_modules node strumenti/a6m46-liscia-vetro.mjs src/modelli/giocatore-a6m46.glb /tmp/a6m46/pesante.glb [giri]
import { createRequire } from 'node:module';
import { join } from 'node:path';
const richiedi = createRequire(join(process.env.NODE_PATH || process.cwd(), 'x.js'));
const { NodeIO } = richiedi('@gltf-transform/core');
const { ALL_EXTENSIONS } = richiedi('@gltf-transform/extensions');

const [file, pieno, giriArg] = process.argv.slice(2), GIRI = Number(giriArg ?? 40);
if (!file || !pieno) { console.error('uso: node a6m46-liscia-vetro.mjs giocatore-a6m46.glb pesante.glb [giri]'); process.exit(1); }
// il tettuccio di src/aerei/a6m46.js: bordo della cabina, dove comincia il parabrezza (DA) e dove finisce il vetro (A), mezza larghezza (XMAX)
const BORDO = [[-2.66, 0.74], [-2.6, 0.72], [-2.45, 0.66], [-2.25, 0.6], [-2.0, 0.565], [-1.75, 0.535], [-1.5, 0.505], [-1.0, 0.45], [-0.5, 0.41], [-0.1, 0.45], [0.0, 0.47]];
const DA = -2.64, A = -0.1, XMAX = 0.6, FASCIA = 0.07;
const bordo = z => {
  if (z <= BORDO[0][0]) return BORDO[0][1];
  for (let i = 1; i < BORDO.length; i++) if (z <= BORDO[i][0]) { const [a, b] = [BORDO[i - 1], BORDO[i]]; return a[1] + (b[1] - a[1]) * (z - a[0]) / (b[0] - a[0]); }
  return BORDO.at(-1)[1];
};
const asseY = z => bordo(z) - 0.1;      // l'asse del tettuccio: la retta x 0, y bordo − 10 cm, lungo z

const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
// vertici (metri, riferimento del gioco) e indici di un file, con i vertici nello stesso punto contati una volta
function leggi(doc, saldati) {
  const nodo = doc.getRoot().listNodes().find(n => n.getMesh()), m = nodo.getWorldMatrix();
  if (Math.abs(m[1]) + Math.abs(m[2]) + Math.abs(m[4]) + Math.abs(m[6]) + Math.abs(m[8]) + Math.abs(m[9]) > 1e-9) throw new Error('il nodo ha una rotazione: non so applicarlo');
  const prims = nodo.getMesh().listPrimitives(), chiavi = new Map(), P = [], gruppi = [], tri = [];
  for (const p of prims) {
    const att = p.getAttribute('POSITION'), v = [0, 0, 0], mappa = new Int32Array(att.getCount());
    for (let i = 0; i < att.getCount(); i++) {
      att.getElement(i, v);
      const x = v[0] * m[0] + m[12], y = v[1] * m[5] + m[13], z = v[2] * m[10] + m[14];
      const k = saldati ? Math.round(x * 1e4) + ',' + Math.round(y * 1e4) + ',' + Math.round(z * 1e4) : P.length;
      let g = chiavi.get(k);
      if (g === undefined) { g = P.length / 3; chiavi.set(k, g); P.push(x, y, z); gruppi.push([]); }
      mappa[i] = g; gruppi[g].push([att, i]);
    }
    const I = p.getIndices().getArray();
    for (let t = 0; t < I.length; t++) tri.push(mappa[I[t]]);
  }
  return { P, gruppi, tri, scala: [m[0], m[5], m[10]], trasl: [m[12], m[13], m[14]] };
}
const doc = await io.read(file), leg = leggi(doc, true);
const docP = await io.read(pieno), pie = leggi(docP, false);

// ---- la superficie vera: r(z, angolo) dal modello pieno, il più lontano per cella, poi sfumato ----
const Z0 = DA - 0.25, DZ = 0.02, NZ = Math.ceil((0.05 - Z0) / DZ), T0 = -0.15, DT = 0.03, NT = Math.ceil((Math.PI + 0.15 - T0) / DT);
const R = new Float64Array(NZ * NT).fill(NaN);
for (let i = 0; i < pie.P.length / 3; i++) {
  const x = pie.P[i * 3], y = pie.P[i * 3 + 1], z = pie.P[i * 3 + 2];
  if (z < Z0 || z > 0.05 || Math.abs(x) > 0.8 || y < bordo(z) - 0.12 || y > 1.3) continue;
  const yc = asseY(z), r = Math.hypot(x, y - yc), t = Math.atan2(y - yc, x);
  const cz = Math.floor((z - Z0) / DZ), ct = Math.floor((t - T0) / DT);
  if (ct < 0 || ct >= NT) continue;
  const k = cz * NT + ct;
  if (!(R[k] >= r)) R[k] = r;
}
// celle vuote: media dei vicini, più volte
for (let giro = 0; giro < 60; giro++) {
  const nuovo = Float64Array.from(R); let vuote = 0;
  for (let cz = 0; cz < NZ; cz++) for (let ct = 0; ct < NT; ct++) {
    if (!Number.isNaN(R[cz * NT + ct])) continue;
    let s = 0, n = 0;
    for (const [dz, dt] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const a = cz + dz, b = ct + dt; if (a >= 0 && a < NZ && b >= 0 && b < NT && !Number.isNaN(R[a * NT + b])) { s += R[a * NT + b]; n++; } }
    if (n) nuovo[cz * NT + ct] = s / n; else vuote++;
  }
  R.set(nuovo); if (!vuote) break;
}
// sfumatura gaussiana separabile: 2,5 celle in z (5 cm) e 3 celle in angolo (circa 5 cm a 50 cm di raggio)
function sfuma(src, sz, st) {
  const kern = (s) => { const n = Math.ceil(3 * s), k = []; let tot = 0; for (let i = -n; i <= n; i++) { const w = Math.exp(-i * i / (2 * s * s)); k.push(w); tot += w; } return [n, k.map(w => w / tot)]; };
  const [nz, kz] = kern(sz), [nt, kt] = kern(st), mid = new Float64Array(src.length), out = new Float64Array(src.length);
  for (let cz = 0; cz < NZ; cz++) for (let ct = 0; ct < NT; ct++) { let s = 0; for (let i = -nz; i <= nz; i++) s += kz[i + nz] * src[Math.min(NZ - 1, Math.max(0, cz + i)) * NT + ct]; mid[cz * NT + ct] = s; }
  for (let cz = 0; cz < NZ; cz++) for (let ct = 0; ct < NT; ct++) { let s = 0; for (let i = -nt; i <= nt; i++) s += kt[i + nt] * mid[cz * NT + Math.min(NT - 1, Math.max(0, ct + i))]; out[cz * NT + ct] = s; }
  return out;
}
const Rs = sfuma(R, 2.5, 3);
const campo = (z, t) => {
  const fz = Math.min(NZ - 1.001, Math.max(0, (z - Z0) / DZ - 0.5)), ft = Math.min(NT - 1.001, Math.max(0, (t - T0) / DT - 0.5));
  const a = Math.floor(fz), b = Math.floor(ft), u = fz - a, w = ft - b;
  return (Rs[a * NT + b] * (1 - w) + Rs[a * NT + b + 1] * w) * (1 - u) + (Rs[(a + 1) * NT + b] * (1 - w) + Rs[(a + 1) * NT + b + 1] * w) * u;
};

// ---- i vertici da muovere e il peso (0 sul bordo della zona) ----
const n = leg.P.length / 3, P = leg.P, vicini = Array.from({ length: n }, () => new Set());
for (let t = 0; t < leg.tri.length; t += 3) for (let k = 0; k < 3; k++) { const a = leg.tri[t + k], b = leg.tri[t + (k + 1) % 3]; if (a !== b) { vicini[a].add(b); vicini[b].add(a); } }
const W = new Float64Array(n), mobili = [];
for (let i = 0; i < n; i++) {
  const x = P[i * 3], y = P[i * 3 + 1], z = P[i * 3 + 2];
  if (Math.abs(x) > XMAX + 0.1 || z <= DA || z >= A || y <= bordo(z)) continue;
  const w = Math.min((y - bordo(z)) / FASCIA, (z - DA) / FASCIA, (A - z) / FASCIA);
  W[i] = Math.min(1, w); mobili.push(i);
}
// quanti triangoli della bolla guardano dentro (girati) o di taglio, prima e dopo
function conta() {
  let storti = 0, taglio = 0, tot = 0;
  for (let t = 0; t < leg.tri.length; t += 3) {
    const [a, b, d] = [leg.tri[t], leg.tri[t + 1], leg.tri[t + 2]];
    const c = [0, 1, 2].map(k => (P[a * 3 + k] + P[b * 3 + k] + P[d * 3 + k]) / 3);
    if (!(Math.abs(c[0]) < XMAX && c[1] < 1.2 && c[1] > bordo(c[2]) && c[2] > DA && c[2] < A)) continue;
    tot++;
    const u = [0, 1, 2].map(k => P[b * 3 + k] - P[a * 3 + k]), v = [0, 1, 2].map(k => P[d * 3 + k] - P[a * 3 + k]);
    const nn = [u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0]], ln = Math.hypot(...nn) || 1e-9;
    const f = [c[0], c[1] - asseY(c[2]), 0], lf = Math.hypot(...f);
    const co = Math.abs(nn[0] * f[0] + nn[1] * f[1]) / (ln * lf);
    if (co < 0.2) taglio++;
  }
  return `${tot} triangoli, ${taglio} di taglio (|cos| < 0,2 col fuori)`;
}
console.log('prima:', conta());
for (let giro = 0; giro < GIRI; giro++) {
  const nuovo = P.slice();
  for (const i of mobili) {
    let sx = 0, sy = 0, sz = 0; const m = vicini[i].size;
    for (const j of vicini[i]) { sx += P[j * 3]; sy += P[j * 3 + 1]; sz += P[j * 3 + 2]; }
    // rilassa (metà strada verso la media dei vicini), poi rimette sulla superficie vera: z resta quella rilassata, angolo e raggio dal campo
    const x = P[i * 3] + 0.5 * W[i] * (sx / m - P[i * 3]), y = P[i * 3 + 1] + 0.5 * W[i] * (sy / m - P[i * 3 + 1]), z = P[i * 3 + 2] + 0.5 * W[i] * (sz / m - P[i * 3 + 2]);
    const yc = asseY(z), t = Math.atan2(y - yc, x), r0 = Math.hypot(x, y - yc), r = r0 + W[i] * (campo(z, t) - r0);
    nuovo[i * 3] = r * Math.cos(t); nuovo[i * 3 + 1] = yc + r * Math.sin(t); nuovo[i * 3 + 2] = z;
  }
  P.splice(0, P.length, ...nuovo);
}
console.log('dopo: ', conta());
let massimo = 0;
const ORIG = leggi(await io.read(file), true).P;
for (const i of mobili) {
  massimo = Math.max(massimo, Math.hypot(P[i * 3] - ORIG[i * 3], P[i * 3 + 1] - ORIG[i * 3 + 1], P[i * 3 + 2] - ORIG[i * 3 + 2]));
  for (const [att, idx] of leg.gruppi[i]) att.setElement(idx, [(P[i * 3] - leg.trasl[0]) / leg.scala[0], (P[i * 3 + 1] - leg.trasl[1]) / leg.scala[1], (P[i * 3 + 2] - leg.trasl[2]) / leg.scala[2]]);
}
await io.write(file, doc);
console.log(`${file}: ${mobili.length} vertici della bolla rilassati e rimessi sulla pelle del modello pieno (spostamento massimo ${(massimo * 100).toFixed(1)} cm)`);
