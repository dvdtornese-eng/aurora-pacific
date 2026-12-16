// Aurora Squadron: Pacific 1942 — prepara le nuvole di Davide (modelli Meshy) per il gioco (6/12, rifatte il 7/12).
// Davide 6/12: «stessa cosa per le nuvole» (dopo le piante: le nuvole erano grappoli di palline, quadrati rivolti alla
// camera con un cerchio sfumato). Davide 7/12: «le nuvole stonano rispetto il resto dello scenario, cerca di farle
// meno complesse, più soffici e leggere come poligoni»: le forme di Meshy, con tutti i loro riccioli, sembravano
// popcorn bianco incollato sul cielo. Ora di ogni forma resta solo l'andamento grosso.
//
// Primo passo, dai due modelli Meshy alle forme «larghezza 1» (com'era il 6/12):
//   - «Dreamlit Clouds»: quattro cumuli gonfi, se ne prendono tre (più dodici nuvolette minuscole, che si lasciano);
//   - «Violet Thunderclouds»: tre cumuli a banco, lunghi e bassi, ma fatti a metà (un bassorilievo, il retro è piatto):
//     se ne prendono due, si toglie il retro e si specchia la metà davanti, così la nuvola è intera da ogni lato;
//   - ogni forma: lato lungo lungo x, centro in x/z nell'origine, base a y = 0 e piatta (sotto il 12 % dell'altezza i
//     punti salgono sul piano della base, come i cumuli degli alisei), larghezza 1.
// Le cinque forme di questo passo sono anche in strumenti/nuvole-originali/forme-meshy.glb (il nuvole.glb del 6/12):
// dando quel file al posto della cartella dei modelli Meshy si riparte da lì, senza gli originali.
//
// Secondo passo (7/12), la forma si ammorbidisce:
//   - si riempie una griglia (PASSO) con «dentro / fuori» e se ne riempiono le valli strette (CHIUDI: si gonfia e si
//     sgonfia dello stesso tanto; la base resta dov'è). Senza, tra due rigonfiamenti vicini il bordo sfumato del
//     gioco lasciava vedere il mare attraverso la nuvola;
//   - si sfoca (SFOCA, in larghezze della nuvola) e si prende la superficie dove il valore sfocato vale ISO: i riccioli
//     più piccoli della sfocatura spariscono, i rigonfiamenti grossi restano, lo spigolo della base piatta si arrotonda;
//   - due livelli di dettaglio molto più leggeri di prima: «vicina» (VICINA triangoli) e «lontana» (LONTANA), che
//     nasce da una sfocatura più larga (SFOCA_LONTANA) e poi si riallarga alle misure della vicina: con pochi
//     triangoli viene tonda, non a spigoli;
//   - le normali non vengono dai triangoli ma dalla pendenza della griglia sfocata: la luce gira morbida anche sulla
//     forma lontana, che ha pochi triangoli;
//   - niente texture: la luce la fa lo shader del gioco. In ogni vertice due numeri nell'attributo `_NUV`: quanto è
//     aperto (1 sui rigonfiamenti, meno nelle pieghe: dalla griglia sfocata più larga, appena fuori dalla superficie)
//     e a che altezza della nuvola sta (0 alla base, 1 in cima);
//   - negli extras della forma vicina: `sfere` (x, y, z, raggio, in unità della forma), poche sfere dentro la nuvola per
//     sapere quando la camera ci entra (il vetro che si fa bianco), e `alto`, l'altezza della forma.
// Le misure scelte il 7/12 guardando le foto nel gioco: CHIUDI 0,05, SFOCA 0,03, SFOCA_LONTANA 0,05, ISO 0,42, 320 e 80
// triangoli. Si possono provare altre misure dalle variabili d'ambiente con lo stesso nome (CHIUDI=0.08 …).
// Tutto finisce in src/modelli/nuvole.glb, una maglia per nome: nuvola-0, nuvola-0-lontana, nuvola-1, …
//
// Non fa parte della build: si usa a mano, quando cambia un modello (librerie in una cartella a parte, vedi
// alleggerisci-modello.mjs):
//   NODE_PATH=/tmp/gltf/node_modules node strumenti/prepara-nuvole.mjs strumenti/nuvole-originali/forme-meshy.glb src/modelli/nuvole.glb
//   NODE_PATH=/tmp/gltf/node_modules node strumenti/prepara-nuvole.mjs CARTELLA_DEI_GLB_MESHY src/modelli/nuvole.glb
// I nomi dei file Meshy sono in FORME qui sotto. Niente compressione meshopt né Draco.

import { createRequire } from 'node:module';
import { join as unisci } from 'node:path';

const NM = process.env.NODE_PATH || process.cwd();
const richiedi = createRequire(unisci(NM, 'x.js'));
const { NodeIO, Document } = richiedi('@gltf-transform/core');
const { MeshoptSimplifier } = richiedi('meshoptimizer');
const T3 = richiedi('three');
const { MeshBVH } = richiedi('three-mesh-bvh');

const [cartella, uscita] = process.argv.slice(2);
if (!cartella || !uscita) { console.error('uso: node prepara-nuvole.mjs CARTELLA_MESHY uscita.glb'); process.exit(1); }

const DREAM = 'Meshy_AI_Dreamlit_Clouds_20261115_texture.glb', VIOLA = 'Meshy_AI_Violet_Thunderclouds_20261103_generate.glb';
// pezzo: quale pezzo staccato del modello (dal più grande); specchia: il retro è piatto, si completa a specchio.
// Cinque forme bastano (girate e scalate a caso ogni nuvola è diversa): ognuna costa due chiamate per livello nel
// gioco. Lasciate fuori il terzo banco di «Violet» (gemello del secondo) e il quarto cumulo di «Dreamlit» (del terzo)
const FORME = [
  { file: VIOLA, pezzo: 0, specchia: true },
  { file: VIOLA, pezzo: 1, specchia: true },
  { file: DREAM, pezzo: 0 },
  { file: DREAM, pezzo: 1 },
  { file: DREAM, pezzo: 2 },
];
const BASE = 0.12;          // primo passo: sotto questa frazione dell'altezza la nuvola è tagliata piatta
// secondo passo (7/12): la griglia, la sfocatura e i triangoli. Le misure sono in larghezze della nuvola
const PASSO = 1 / 80;       // lato di una casella della griglia
const SFOCA = +(process.env.SFOCA || 0.03);       // la sfocatura che toglie i riccioli (un cumulo di 600 m: 18 m)
// la forma lontana nasce da una sfocatura più larga: restano solo i rigonfiamenti che si leggono da lontano, e con
// pochi triangoli viene tonda invece che a spigoli (ridurre la forma vicina a un quarto dava dei «pezzi di carta»)
const SFOCA_LONTANA = +(process.env.SFOCA_LONTANA || 0.05);
const ISO = +(process.env.ISO || 0.42);           // sotto 0,5 la forma resta un poco più gonfia (la sfocatura la asciuga)
// prima della sfocatura le valli tra un rigonfiamento e l'altro si riempiono (una «chiusura»: la forma si gonfia di
// questo tanto e poi si sgonfia): restano pochi rigonfiamenti larghi, e il bordo che si dirada non buca la nuvola
const CHIUDI = +(process.env.CHIUDI ?? 0.05);
const SFOCA_LUCE = 1.6;     // normali e pieghe si leggono da una griglia sfocata ancora (× SFOCA): la luce gira più piano
const VICINA = +(process.env.VICINA || 320), LONTANA = +(process.env.LONTANA || 80);   // triangoli dei due livelli

await MeshoptSimplifier.ready;
const io = new NodeIO();

// la maglia di un modello (una primitiva), solo le posizioni, indici saldati per posizione (via le cuciture delle UV)
const cache = new Map();
async function leggi(file) {
  if (cache.has(file)) return cache.get(file);
  const doc = await io.read(unisci(cartella, file));
  const prim = doc.getRoot().listMeshes()[0].listPrimitives()[0];
  const P = prim.getAttribute('POSITION').getArray(), I = prim.getIndices().getArray();
  const m = salda(Float32Array.from(P), Uint32Array.from(I));
  cache.set(file, m);
  return m;
}

function salda(P, I) {
  const chiave = new Map(), pos = [], rimappa = new Int32Array(P.length / 3).fill(-1), idx = [];
  const q = x => Math.round(x * 1e4);
  for (let i = 0; i < P.length / 3; i++) {
    const k = `${q(P[i * 3])},${q(P[i * 3 + 1])},${q(P[i * 3 + 2])}`;
    let j = chiave.get(k);
    if (j === undefined) { j = pos.length / 3; chiave.set(k, j); pos.push(P[i * 3], P[i * 3 + 1], P[i * 3 + 2]); }
    rimappa[i] = j;
  }
  for (let f = 0; f < I.length; f += 3) {
    const a = rimappa[I[f]], b = rimappa[I[f + 1]], c = rimappa[I[f + 2]];
    if (a !== b && b !== c && a !== c) idx.push(a, b, c);
  }
  return { pos: Float32Array.from(pos), idx: Uint32Array.from(idx) };
}

// i pezzi staccati (unione per vertici in comune), dal più grande
function pezzi(m) {
  const n = m.pos.length / 3, par = Int32Array.from({ length: n }, (_, i) => i);
  const trova = a => { while (par[a] !== a) { par[a] = par[par[a]]; a = par[a]; } return a; };
  for (let f = 0; f < m.idx.length; f += 3) { const a = trova(m.idx[f]); par[trova(m.idx[f + 1])] = a; par[trova(m.idx[f + 2])] = a; }
  const gruppi = new Map();
  for (let f = 0; f < m.idx.length; f += 3) {
    const r = trova(m.idx[f]);
    if (!gruppi.has(r)) gruppi.set(r, []);
    gruppi.get(r).push(m.idx[f], m.idx[f + 1], m.idx[f + 2]);
  }
  return [...gruppi.values()].sort((a, b) => b.length - a.length).map(l => compatta(m.pos, l));
}

// solo i vertici usati, rinumerati
function compatta(P, idx) {
  const mappa = new Map(), pos = [], nuovi = new Uint32Array(idx.length);
  for (let k = 0; k < idx.length; k++) {
    const v = idx[k];
    let j = mappa.get(v);
    if (j === undefined) { j = mappa.size; mappa.set(v, j); pos.push(P[v * 3], P[v * 3 + 1], P[v * 3 + 2]); }
    nuovi[k] = j;
  }
  return { pos: Float32Array.from(pos), idx: nuovi };
}

function riquadro(pos) {
  const mn = [1e9, 1e9, 1e9], mx = [-1e9, -1e9, -1e9];
  for (let i = 0; i < pos.length; i += 3) for (let k = 0; k < 3; k++) { mn[k] = Math.min(mn[k], pos[i + k]); mx[k] = Math.max(mx[k], pos[i + k]); }
  return { mn, mx };
}

// il bassorilievo: il retro piatto (il lato in z con più punti sul piano) si toglie, e la metà davanti si specchia
function specchia(m) {
  const { mn, mx } = riquadro(m.pos), tol = (mx[2] - mn[2]) * 0.01;
  let sotto = 0, sopra = 0;
  for (let i = 2; i < m.pos.length; i += 3) { if (m.pos[i] < mn[2] + tol) sotto++; if (m.pos[i] > mx[2] - tol) sopra++; }
  const piano = sotto >= sopra ? mn[2] : mx[2];
  const sulPiano = v => Math.abs(m.pos[v * 3 + 2] - piano) < tol;
  const idx = [];
  for (let f = 0; f < m.idx.length; f += 3) if (!(sulPiano(m.idx[f]) && sulPiano(m.idx[f + 1]) && sulPiano(m.idx[f + 2]))) idx.push(m.idx[f], m.idx[f + 1], m.idx[f + 2]);
  // i punti del bordo (vicini al piano) vanno sul piano: specchiati restano dove sono e si saldano, niente fessura
  for (let i = 2; i < m.pos.length; i += 3) if (Math.abs(m.pos[i] - piano) < tol) m.pos[i] = piano;
  const n = m.pos.length / 3, pos = new Float32Array(n * 6);
  pos.set(m.pos);
  for (let i = 0; i < n; i++) { pos[(n + i) * 3] = m.pos[i * 3]; pos[(n + i) * 3 + 1] = m.pos[i * 3 + 1]; pos[(n + i) * 3 + 2] = 2 * piano - m.pos[i * 3 + 2]; }
  const tutti = idx.slice();
  for (let f = 0; f < idx.length; f += 3) tutti.push(idx[f] + n, idx[f + 2] + n, idx[f + 1] + n);   // specchio: giro rovesciato
  // i punti sul piano (bordo della metà) si saldano con la loro copia: la nuvola è chiusa
  return salda(pos, Uint32Array.from(tutti));
}

// lato lungo lungo x, centro in x/z a zero, base a y = 0 piatta, larghezza 1
function metti(m) {
  let { mn, mx } = riquadro(m.pos);
  if (mx[2] - mn[2] > mx[0] - mn[0]) for (let i = 0; i < m.pos.length; i += 3) { const x = m.pos[i]; m.pos[i] = m.pos[i + 2]; m.pos[i + 2] = -x; }
  ({ mn, mx } = riquadro(m.pos));
  const largo = mx[0] - mn[0], cx = (mn[0] + mx[0]) / 2, cz = (mn[2] + mx[2]) / 2, taglio = mn[1] + BASE * (mx[1] - mn[1]);
  for (let i = 0; i < m.pos.length; i += 3) {
    m.pos[i] = (m.pos[i] - cx) / largo;
    m.pos[i + 1] = (Math.max(m.pos[i + 1], taglio) - taglio) / largo;
    m.pos[i + 2] = (m.pos[i + 2] - cz) / largo;
  }
  return m;
}

// le forme del primo passo già fatte (strumenti/nuvole-originali/forme-meshy.glb): le maglie «nuvola-N», le vicine
async function leggiForme(file) {
  const doc = await io.read(file), forme = [];
  for (const mesh of doc.getRoot().listMeshes()) {
    const m = /^nuvola-(\d+)$/.exec(mesh.getName());
    if (!m) continue;
    const prim = mesh.listPrimitives()[0];
    forme[+m[1]] = salda(Float32Array.from(prim.getAttribute('POSITION').getArray()), Uint32Array.from(prim.getIndices().getArray()));
  }
  return forme;
}

// riduce fino a `voluti` triangoli, con un errore che cresce a passi
function riduci(m, voluti) {
  if (voluti * 3 >= m.idx.length) return { idx: m.idx, errore: 0 };
  let [idx, errore] = MeshoptSimplifier.simplify(m.idx, m.pos, 3, voluti * 3, 0.005, []);
  for (const e of [0.01, 0.02, 0.035, 0.05, 0.08, 0.12, 0.2]) {
    if (idx.length / 3 <= voluti * 1.1) break;
    const [r, er] = MeshoptSimplifier.simplify(m.idx, m.pos, 3, voluti * 3, e, ['Prune']);
    if (r.length && r.length < idx.length) { idx = r; errore = er; }
  }
  return { idx, errore: errore * MeshoptSimplifier.getScale(m.pos, 3) };
}

function bvhDi(m) {
  const g = new T3.BufferGeometry();
  g.setAttribute('position', new T3.BufferAttribute(Float32Array.from(m.pos), 3));
  g.setIndex(new T3.BufferAttribute(Uint32Array.from(m.idx), 1));
  return new MeshBVH(g);
}

// casuale ripetibile (le stesse nuvole a ogni giro)
function rng(s) { return () => ((s = Math.imul(s ^ (s >>> 15), 0x2c1b3c6d) + 0x6d2b79f5 | 0) >>> 0) / 4294967296; }

// ---- il secondo passo: la forma ammorbidita

// sfocatura gaussiana di una griglia, un asse alla volta (sigma in caselle); fuori dalla griglia c'è zero
function sfoca(F, nx, ny, nz, sigma) {
  const r = Math.ceil(sigma * 3), K = new Float32Array(2 * r + 1);
  let somma = 0;
  for (let i = -r; i <= r; i++) { K[i + r] = Math.exp(-i * i / (2 * sigma * sigma)); somma += K[i + r]; }
  for (let i = 0; i < K.length; i++) K[i] /= somma;
  let A = F;
  for (const [n, salto] of [[nx, 1], [ny, nx], [nz, nx * ny]]) {
    const B = new Float32Array(A.length);
    for (let q = 0; q < A.length; q++) {
      const c = Math.floor(q / salto) % n;
      let v = 0;
      for (let i = -r; i <= r; i++) { const d = c + i; if (d >= 0 && d < n) v += K[i + r] * A[q + i * salto]; }
      B[q] = v;
    }
    A = B;
  }
  return A;
}

// la griglia «dentro / fuori» della forma (raggi lungo x, si contano le pareti attraversate), con un margine attorno
function griglia(m, margine) {
  const { mn, mx } = riquadro(m.pos), bvh = bvhDi(m), raggio = new T3.Ray();
  const o = mn.map(v => v - margine * PASSO);
  const [nx, ny, nz] = [0, 1, 2].map(k => Math.ceil((mx[k] - mn[k]) / PASSO) + 2 * margine + 1);
  const F = new Float32Array(nx * ny * nz);
  for (let k = 0; k < nz; k++) for (let j = 0; j < ny; j++) {
    raggio.origin.set(o[0] - 0.01, o[1] + j * PASSO, o[2] + k * PASSO); raggio.direction.set(1, 0, 0);
    const xs = bvh.raycast(raggio, T3.DoubleSide).map(c => c.point.x).sort((a, b) => a - b);
    // due colpi quasi nello stesso punto sono lo stesso spigolo preso due volte: uno solo
    const pareti = xs.filter((x, i) => !i || x - xs[i - 1] > 1e-6);
    if (pareti.length % 2) continue;   // un raggio radente che ha contato male: la sfocatura copre il buco
    for (let i = 0; i < nx; i++) {
      const x = o[0] + i * PASSO;
      let attraversate = 0; for (const p of pareti) if (p < x) attraversate++;
      if (attraversate % 2) F[(k * ny + j) * nx + i] = 1;
    }
  }
  return { F, nx, ny, nz, o };
}

// la superficie dove la griglia vale `iso` («surface nets»): un punto per ogni casella attraversata, messo in mezzo ai
// punti in cui la superficie taglia i suoi spigoli, e un quadrato per ogni spigolo della griglia che la attraversa
function superficie(F, nx, ny, nz, iso) {
  const id = (i, j, k) => (k * ny + j) * nx + i, cella = new Int32Array(nx * ny * nz).fill(-1), pos = [], idx = [];
  const SPIGOLI = [[0, 1], [2, 3], [4, 5], [6, 7], [0, 2], [1, 3], [4, 6], [5, 7], [0, 4], [1, 5], [2, 6], [3, 7]];
  const v = new Float32Array(8);
  for (let k = 0; k < nz - 1; k++) for (let j = 0; j < ny - 1; j++) for (let i = 0; i < nx - 1; i++) {
    let dentro = 0;
    for (let c = 0; c < 8; c++) { v[c] = F[id(i + (c & 1), j + ((c >> 1) & 1), k + ((c >> 2) & 1))]; if (v[c] > iso) dentro++; }
    if (!dentro || dentro === 8) continue;
    let x = 0, y = 0, z = 0, n = 0;
    for (const [a, b] of SPIGOLI) {
      if ((v[a] > iso) === (v[b] > iso)) continue;
      const t = (iso - v[a]) / (v[b] - v[a]);
      x += (a & 1) + t * ((b & 1) - (a & 1)); y += ((a >> 1) & 1) + t * (((b >> 1) & 1) - ((a >> 1) & 1)); z += ((a >> 2) & 1) + t * (((b >> 2) & 1) - ((a >> 2) & 1));
      n++;
    }
    cella[id(i, j, k)] = pos.length / 3;
    pos.push(i + x / n, j + y / n, k + z / n);
  }
  // per lo spigolo che parte da (i, j, k) lungo l'asse a: le quattro caselle attorno, in giro antiorario visto dalla
  // punta dell'asse; se il dentro è all'inizio dello spigolo il fuori è verso la punta e il giro va bene, altrimenti si rovescia
  const ATTORNO = [
    [[0, -1, -1], [0, 0, -1], [0, 0, 0], [0, -1, 0]],
    [[-1, 0, -1], [-1, 0, 0], [0, 0, 0], [0, 0, -1]],
    [[-1, -1, 0], [0, -1, 0], [0, 0, 0], [-1, 0, 0]],
  ];
  for (let k = 1; k < nz - 1; k++) for (let j = 1; j < ny - 1; j++) for (let i = 1; i < nx - 1; i++) {
    const qui = F[id(i, j, k)] > iso;
    for (let a = 0; a < 3; a++) {
      const la = F[id(i + (a === 0), j + (a === 1), k + (a === 2))] > iso;
      if (qui === la) continue;
      const q = ATTORNO[a].map(([di, dj, dk]) => cella[id(i + di, j + dj, k + dk)]);
      if (q.some(c => c < 0)) continue;
      if (qui) idx.push(q[0], q[1], q[2], q[0], q[2], q[3]); else idx.push(q[0], q[2], q[1], q[0], q[3], q[2]);
    }
  }
  return { pos: Float32Array.from(pos), idx: Uint32Array.from(idx) };
}

// il valore di una griglia in un punto qualunque (in caselle), a media fra gli otto vicini
function leggiGriglia(F, nx, ny, nz, x, y, z) {
  const i = Math.max(0, Math.min(nx - 2, Math.floor(x))), j = Math.max(0, Math.min(ny - 2, Math.floor(y))), k = Math.max(0, Math.min(nz - 2, Math.floor(z)));
  const a = Math.max(0, Math.min(1, x - i)), b = Math.max(0, Math.min(1, y - j)), c = Math.max(0, Math.min(1, z - k));
  const id = (p, q, r) => F[((k + r) * ny + j + q) * nx + i + p];
  const lx = (q, r) => id(0, q, r) * (1 - a) + id(1, q, r) * a;
  return (lx(0, 0) * (1 - b) + lx(1, 0) * b) * (1 - c) + (lx(0, 1) * (1 - b) + lx(1, 1) * b) * c;
}

// volume con segno (positivo se i triangoli guardano fuori)
function volume(m) {
  let v = 0;
  for (let f = 0; f < m.idx.length; f += 3) {
    const [a, b, c] = [m.idx[f] * 3, m.idx[f + 1] * 3, m.idx[f + 2] * 3], P = m.pos;
    v += P[a] * (P[b + 1] * P[c + 2] - P[b + 2] * P[c + 1]) + P[a + 1] * (P[b + 2] * P[c] - P[b] * P[c + 2]) + P[a + 2] * (P[b] * P[c + 1] - P[b + 1] * P[c]);
  }
  return v / 6;
}

// la chiusura della griglia «dentro / fuori»: gonfiata (sfocata, e dentro è tutto ciò che supera 0,2: circa 0,84 sigma
// più larga) e poi sgonfiata dello stesso tanto (sfocata di nuovo, dentro sopra 0,8). Le valli più strette di un paio di
// sigma si riempiono, i bitorzoli più piccoli spariscono, il contorno largo resta dov'era. Si fa sulla forma messa
// allo specchio sotto la base (riga `base` della griglia): così la base resta piatta dov'è e i fianchi non si allargano
// verso il basso
function chiudi(F, nx, ny, nz, base, sigma) {
  const su = ny - base, ny2 = su * 2, G = new Float32Array(nx * ny2 * nz);
  for (let k = 0; k < nz; k++) for (let j = 0; j < su; j++) for (let i = 0; i < nx; i++) {
    const v = F[(k * ny + base + j) * nx + i];
    G[(k * ny2 + su + j) * nx + i] = v; G[(k * ny2 + su - 1 - j) * nx + i] = v;
  }
  const soglia = (A, t) => { const B = new Float32Array(A.length); for (let q = 0; q < A.length; q++) B[q] = A[q] > t ? 1 : 0; return B; };
  const chiusa = soglia(sfoca(soglia(sfoca(G, nx, ny2, nz, sigma), 0.2), nx, ny2, nz, sigma), 0.8);
  const out = new Float32Array(F.length);
  for (let k = 0; k < nz; k++) for (let j = 0; j < su; j++) for (let i = 0; i < nx; i++) out[(k * ny + base + j) * nx + i] = chiusa[(k * ny2 + su + j) * nx + i];
  return out;
}

// dalla forma del primo passo a quelle morbide: { vicina, lontana }, ognuna { forma (la superficie intera, in unità
// della forma nuova: larga 1, centrata, base a y = 0), leggi(x, y, z) (la sua griglia per normali e pieghe), sfocatura }.
// La lontana esce da una sfocatura più larga, che la rimpicciolisce: si riallarga fino al riquadro della vicina, così
// al cambio di livello la nuvola non si restringe
function ammorbidisci(m) {
  // il margine attorno: quanto si allarga la forma chiusa più le code delle sfocature (con meno la cima restava tagliata)
  const sigma = SFOCA / PASSO, sigmaL = SFOCA_LONTANA / PASSO, margine = Math.ceil(sigmaL * SFOCA_LUCE * 3 + CHIUDI / PASSO * 3) + 2;
  const { F: grezza, nx, ny, nz, o } = griglia(m, margine);
  const F = CHIUDI > 0 ? chiudi(grezza, nx, ny, nz, margine, CHIUDI / PASSO) : grezza;
  const S = sfoca(F, nx, ny, nz, sigma);
  // due sfocature di fila valgono una sola con la radice della somma dei quadrati
  const SL = sfoca(S, nx, ny, nz, Math.sqrt(Math.max(sigmaL * sigmaL - sigma * sigma, 0.01)));
  const piuLarga = Math.sqrt(SFOCA_LUCE * SFOCA_LUCE - 1);
  const luce = sfoca(S, nx, ny, nz, sigma * piuLarga), luceL = sfoca(SL, nx, ny, nz, sigmaL * piuLarga);
  const estrai = G => {
    const f = superficie(G, nx, ny, nz, ISO);
    if (volume(f) < 0) throw new Error('superficie rovesciata');
    const p = pezzi(f)[0];   // solo il pezzo più grande (una nuvoletta staccata dalla sfocatura non serve)
    for (let i = 0; i < p.pos.length; i += 3) for (let k = 0; k < 3; k++) p.pos[i + k] = o[k] + p.pos[i + k] * PASSO;
    return p;
  };
  const vicina = estrai(S), lontana = estrai(SL);
  // di nuovo larga 1, centrata, con la base a y = 0: le misure della vicina valgono per tutte e due
  const { mn, mx } = riquadro(vicina.pos), largo = mx[0] - mn[0], c = [(mn[0] + mx[0]) / 2, mn[1], (mn[2] + mx[2]) / 2];
  for (const f of [vicina, lontana]) for (let i = 0; i < f.pos.length; i += 3) for (let k = 0; k < 3; k++) f.pos[i + k] = (f.pos[i + k] - c[k]) / largo;
  // la lontana allargata asse per asse fino al riquadro della vicina (attorno al centro della base)
  // (la sfocatura più larga le alza anche la base: prima la si riporta a y = 0)
  const rv = riquadro(vicina.pos), rl = riquadro(lontana.pos), su = rl.mn[1];
  const k = [0, 1, 2].map(a => (a === 1 ? rv.mx[1] / (rl.mx[1] - su) : (rv.mx[a] - rv.mn[a]) / (rl.mx[a] - rl.mn[a])));
  for (let i = 0; i < lontana.pos.length; i += 3) for (let a = 0; a < 3; a++) lontana.pos[i + a] = (lontana.pos[i + a] - (a === 1 ? su : 0)) * k[a];
  // un punto della forma nuova → caselle della griglia (per la lontana si torna prima alla misura di prima)
  const lettore = (G, kk, alza) => (x, y, z) => leggiGriglia(G, nx, ny, nz,
    (x / kk[0] * largo + c[0] - o[0]) / PASSO, ((y / kk[1] + alza) * largo + c[1] - o[1]) / PASSO, (z / kk[2] * largo + c[2] - o[2]) / PASSO);
  return {
    vicina: { forma: vicina, leggi: lettore(luce, [1, 1, 1], 0), sfocatura: SFOCA },
    lontana: { forma: lontana, leggi: lettore(luceL, k, su), sfocatura: SFOCA_LONTANA, allargata: k },
  };
}

// normale (contro la pendenza della griglia: dal dentro al fuori) e apertura (1 sui rigonfiamenti, verso 0 nelle
// pieghe: quanta nuvola c'è appena fuori dalla superficie, lungo la normale) per ogni vertice
function luceDi(forma, leggi, sfocatura) {
  const n = forma.pos.length / 3, nor = new Float32Array(n * 3), aperto = new Float32Array(n), e = PASSO, fuori = sfocatura * SFOCA_LUCE;
  for (let i = 0; i < n; i++) {
    const [x, y, z] = [forma.pos[i * 3], forma.pos[i * 3 + 1], forma.pos[i * 3 + 2]];
    let gx = leggi(x - e, y, z) - leggi(x + e, y, z), gy = leggi(x, y - e, z) - leggi(x, y + e, z), gz = leggi(x, y, z - e) - leggi(x, y, z + e);
    const l = Math.hypot(gx, gy, gz) || 1;
    gx /= l; gy /= l; gz /= l;
    nor[i * 3] = gx; nor[i * 3 + 1] = gy; nor[i * 3 + 2] = gz;
    // su una parete piana, a una sfocatura di distanza, la griglia vale 0,16: di meno su un rigonfiamento, di più in una piega
    const v = leggi(x + gx * fuori, y + gy * fuori, z + gz * fuori), t = Math.max(0, Math.min(1, (v - 0.14) / (0.42 - 0.14)));
    aperto[i] = 1 - t * t * (3 - 2 * t);
  }
  return { nor, aperto };
}

// poche sfere dentro la nuvola: i punti di una griglia che stanno dentro (raggio lungo x, conta le pareti
// attraversate), la distanza di ognuno dal fuori, poi a ingordo la sfera più grande, i punti che copre si tolgono, finché
// il 90 % è coperto (al più 16 sfere)
function sfere(m, bvh) {
  const { mn, mx } = riquadro(m.pos), passo = 1 / 48;
  const nx = Math.ceil((mx[0] - mn[0]) / passo) + 1, ny = Math.ceil((mx[1] - mn[1]) / passo) + 1, nz = Math.ceil((mx[2] - mn[2]) / passo) + 1;
  const dentro = new Uint8Array(nx * ny * nz), raggio = new T3.Ray();
  for (let k = 0; k < nz; k++) for (let j = 0; j < ny; j++) {
    raggio.origin.set(mn[0] - 0.01, mn[1] + (j + 0.5) * passo, mn[2] + (k + 0.5) * passo); raggio.direction.set(1, 0, 0);
    const xs = bvh.raycast(raggio, T3.DoubleSide).map(c => c.point.x).sort((a, b) => a - b);
    for (let i = 0; i < nx; i++) {
      const x = mn[0] + (i + 0.5) * passo;
      let attraversate = 0; for (const p of xs) if (p < x) attraversate++;
      if (attraversate % 2) dentro[(k * ny + j) * nx + i] = 1;
    }
  }
  // distanza dal fuori (a passi di griglia, due passate a scacchiera: 1 di lato, 1,4 in diagonale)
  const D = new Float32Array(nx * ny * nz).map((_, i) => (dentro[i] ? 1e9 : 0));
  const id = (i, j, k) => (k * ny + j) * nx + i;
  for (const verso of [1, -1]) {
    for (let s = 0; s < D.length; s++) {
      const q = verso > 0 ? s : D.length - 1 - s;
      if (!D[q]) continue;
      const i = q % nx, j = Math.floor(q / nx) % ny, k = Math.floor(q / (nx * ny));
      let d = D[q];
      for (let dk = -1; dk <= 1; dk++) for (let dj = -1; dj <= 1; dj++) for (let di = -1; di <= 1; di++) {
        if (!di && !dj && !dk) continue;
        const a = i + di, b = j + dj, c = k + dk;
        const v = a < 0 || b < 0 || c < 0 || a >= nx || b >= ny || c >= nz ? 0 : D[id(a, b, c)];
        d = Math.min(d, v + Math.hypot(di, dj, dk));
      }
      D[q] = d;
    }
  }
  const tutti = dentro.reduce((s, v) => s + v, 0), coperto = new Uint8Array(D.length), out = [];
  let fatti = 0;
  while (out.length < 64 && fatti < tutti * 0.9) {
    let meglio = -1;
    for (let q = 0; q < D.length; q++) if (dentro[q] && !coperto[q] && (meglio < 0 || D[q] > D[meglio])) meglio = q;
    if (meglio < 0) break;
    const i = meglio % nx, j = Math.floor(meglio / nx) % ny, k = Math.floor(meglio / (nx * ny)), r = D[meglio] * passo;
    if (r < 0.025) break;
    const c = [mn[0] + (i + 0.5) * passo, mn[1] + (j + 0.5) * passo, mn[2] + (k + 0.5) * passo];
    for (let q = 0; q < D.length; q++) {
      if (!dentro[q] || coperto[q]) continue;
      const a = q % nx, b = Math.floor(q / nx) % ny, e = Math.floor(q / (nx * ny));
      if (Math.hypot(mn[0] + (a + 0.5) * passo - c[0], mn[1] + (b + 0.5) * passo - c[1], mn[2] + (e + 0.5) * passo - c[2]) < r * 1.15) { coperto[q] = 1; fatti++; }
    }
    out.push(...c, r);
  }
  return { sfere: out.map(v => +v.toFixed(4)), coperto: fatti / tutti };
}

const daFile = /\.glb$/i.test(cartella) ? await leggiForme(cartella) : null;
const doc = new Document();
const buf = doc.createBuffer();
const scena = doc.createScene('nuvole');
const acc = (arr, tipo) => doc.createAccessor().setArray(arr).setType(tipo).setBuffer(buf);
const rapporto = [`chiusura ${CHIUDI}, sfocatura ${SFOCA} (lontana ${SFOCA_LONTANA}), soglia ${ISO}, griglia 1/${Math.round(1 / PASSO)}`];
for (let f = 0; f < FORME.length; f++) {
  const F = FORME[f];
  let m;
  if (daFile) m = daFile[f];
  else {
    m = pezzi(await leggi(F.file))[F.pezzo];
    if (F.specchia) m = specchia(m);
    m = metti(salda(m.pos, m.idx));
  }
  const prima = m.idx.length / 3;
  const morbide = ammorbidisci(m);
  const fitta = morbide.vicina.forma, fittaLontana = morbide.lontana.forma;
  const { mx } = riquadro(fitta.pos), alto = mx[1];
  const vicina = compatta(fitta.pos, riduci(fitta, VICINA).idx);
  const { sfere: S, coperto } = sfere(vicina, bvhDi(vicina));
  for (const [k, forma] of [vicina, compatta(fittaLontana.pos, riduci(fittaLontana, LONTANA).idx)].entries()) {
    const L = k ? morbide.lontana : morbide.vicina;
    const { nor, aperto } = luceDi(forma, L.leggi, L.sfocatura);
    const nuv = new Float32Array(forma.pos.length / 3 * 2);
    for (let i = 0; i < aperto.length; i++) { nuv[i * 2] = +aperto[i].toFixed(3); nuv[i * 2 + 1] = alto > 0 ? Math.max(0, Math.min(1, forma.pos[i * 3 + 1] / alto)) : 0; }
    const nome = `nuvola-${f}${k ? '-lontana' : ''}`;
    const prim = doc.createPrimitive()
      .setAttribute('POSITION', acc(forma.pos, 'VEC3')).setAttribute('NORMAL', acc(nor, 'VEC3')).setAttribute('_NUV', acc(nuv, 'VEC2'))
      .setIndices(acc(Uint16Array.from(forma.idx), 'SCALAR'));
    const mesh = doc.createMesh(nome).addPrimitive(prim);
    if (!k) mesh.setExtras({ sfere: S, alto: +alto.toFixed(4) });
    scena.addChild(doc.createNode(nome).setMesh(mesh));
    const om = aperto.reduce((s, v) => s + v, 0) / aperto.length, minimo = aperto.reduce((s, v) => Math.min(s, v), 1);
    rapporto.push(`${nome}: ${prima} → ${(k ? fittaLontana : fitta).idx.length / 3} → ${forma.idx.length / 3} triangoli, ${forma.pos.length / 3} vertici, alto ${alto.toFixed(3)}, ` +
      `apertura media ${om.toFixed(2)} (minima ${minimo.toFixed(2)})` + (k ? '' : `, ${S.length / 4} sfere (${(coperto * 100).toFixed(0)} % dentro)`));
  }
}
await io.write(uscita, doc);
console.log(rapporto.join('\n'));
