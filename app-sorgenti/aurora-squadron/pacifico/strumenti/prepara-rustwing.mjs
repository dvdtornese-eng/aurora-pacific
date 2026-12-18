// Aurora Squadron: Pacific 1942 — prepara il RUSTWING RELIC (18/12, Icaro, aereo nuovo di Davide fatto con Meshy) dal file originale e scrive
// src/modelli/giocatore-rustwing.glb. È una COPIA di strumenti/prepara-caccia.mjs (stesso uso, stessi passi: posa, carrello via, muso dritto,
// origine sull'asse dell'elica, pale via, riduzione) con una sola differenza: il file di Meshy è UN pezzo solo, con il carrello fuso alle ali
// e alla fusoliera (gamba, ruota, puntone diagonale, portelli a goccia), e le scatole `carrello` di prepara-caccia.mjs non bastano (il
// puntone parte dal ventre della fusoliera: una scatola abbastanza larga taglierebbe anche la pancia). Qui il carrello si riconosce con
// PREDICATI a più condizioni sulla posa (GAMBE, sotto) e si tolgono anche i due baccelli sotto le ali (regola «aerei puliti»).
// Uso (dalla cartella pacifico/, librerie in NODE_PATH):
//   CARRELLO=/tmp/rustwing-car.glb PESANTE=/tmp/rustwing-pesante.glb node strumenti/prepara-rustwing.mjs rustwing originale.glb src/modelli/giocatore-rustwing.glb
//   (CARRELLO=… scrive solo i pezzi del carrello, per prepara-carrello.mjs; SOLO_POSA=1 e MISURA=1 come in prepara-caccia.mjs)
//   CUOCI=4096 LATO=2048 node strumenti/cuoci-dettagli.mjs giocatore-rustwing /tmp/rustwing-pesante.glb src/modelli/giocatore-rustwing.glb
//   node strumenti/togli-isole.mjs src/modelli/giocatore-rustwing.glb --togli
// Le misure dei predicati (metri, nella posa: muso −z, ali lungo x, centro del riquadro in 0, PRIMA di girare il muso) sono misurate a fette
// e con viste della posa a 10,7 m di apertura: se cambia `preparazione.misura` vanno riviste (si scalano con essa).
import { createRequire } from 'node:module';
import { join } from 'node:path';
import { CARRELLI } from '../src/grafica/carrelli.js';
import { AEREI_GIOCO } from '../src/aerei/index.js';
import { raccogliCarrello } from './carrello-tolto.mjs';

const richiedi = createRequire(join(process.env.NODE_PATH || process.cwd(), 'x.js'));
const { NodeIO } = richiedi('@gltf-transform/core');
const { ALL_EXTENSIONS } = richiedi('@gltf-transform/extensions');
const { prune, dedup, weld, simplify, textureCompress, quantize, transformMesh, getBounds } = richiedi('@gltf-transform/functions');
const { MeshoptSimplifier } = richiedi('meshoptimizer');
const sharp = richiedi('sharp');

// Le misure (metri). Nel riferimento della POSA (punto 1: muso −z, centro del riquadro in 0, prima di girare):
//   misura      apertura alare vera
//   beccheggio  di quanto il file sta col muso in su (gradi): i modelli di Meshy con il ruotino di coda stanno posati a
//               terra, a muso alto. Si misura sul piano delle punte delle pale (perpendicolare all'asse dell'elica):
//               il modello si gira di tanto col muso in giù, così l'asse dell'elica è dritto lungo z, come nel P-51D
//   dischi      [x, y, z] il centro del disco di ogni elica (il punto in mezzo alle punte delle pale)
//   carrello    scatole come in carrelli.js (oltre a quelle di carrelli.js per lo stesso nome)
// Nel riferimento del GIOCO (dopo il punto 3: asse dell'elica lungo z a y = 0, centro del riquadro in z = 0):
//   sotto       scatole { x: [|x| da, a], z: [da, a], y } dove toglie i triangoli col centro più in basso di y: i resti
//               del carrello che le scatole della posa non prendono (gambe inclinate, portelli, il serbatoio sotto la pancia)
//   pale        le pale ferme del file da togliere (nel gioco girano quelle di caccia.js): [z0, z1, r0, r1, xmin] toglie
//               i triangoli col centro fra z0 e z1, lontani da r0 a r1 dall'asse di un'elica e (se c'è xmin) con |x| più
//               grande di xmin. Ogive e mozzi restano (sono tondi: fermi o che girano si vedono uguali)
// Le misure del 6/12 (strumenti di prova: punte delle pale, fette a raggi attorno all'asse, viste con la griglia):
//   f4u  pale tre, punte a 1,94-2,0 m; piano delle punte inclinato di 12,4° (anche la corda di ala e piani di coda
//        sta a ~13°); mozzo d'argento r 0,22 e ogiva r 0,13 davanti; faccia della cappottatura a z −4,22 (gioco)
//   p47  pale quattro a X, punte a 1,93-1,97 m; piano delle punte a 11,3°; ogiva lunga r 0,13, mozzo r 0,16-0,19; il
//        labbro della cappottatura arriva a z −4,85 (gioco)
//   p38  due eliche a tre pale, sui travi a x ±2,39; punte a 1,73-1,9 m; posato dritto (triciclo); ogiva verde fino a
//        r 0,3-0,4; la gondola centrale è a 1,9 m dall'asse delle eliche (xmin la protegge)
// (12/12, W1) le misure di ogni aereo stanno nella sua scheda, src/aerei/<id>.js, campo `preparazione`
const CACCIA = Object.fromEntries(AEREI_GIOCO.filter(s => s.preparazione).map(s => [s.id, s.preparazione]));

const [nome, entrata, uscita, quantiTxt = '20000'] = process.argv.slice(2);
const C = CACCIA[nome];
if (!C || !entrata || !uscita) { console.error(`uso: node prepara-caccia.mjs ${Object.keys(CACCIA).join('|')} originale.glb uscita.glb [TRIANGOLI]`); process.exit(1); }
const VOLUTI = Number(quantiTxt);
const VERTICALE = 0.55;   // come carrelli.js: sotto `gambe` si tolgono solo le facce quasi verticali

await MeshoptSimplifier.ready;
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
const doc = await io.read(entrata);
const r = doc.getRoot();
r.listAnimations().forEach(a => a.dispose());
const maglie = r.listMeshes();
if (maglie.length !== 1 || maglie[0].listPrimitives().length !== 1) throw new Error('mi aspettavo una maglia sola (file di Meshy)');
const prim = maglie[0].listPrimitives()[0];
prim.setAttribute('TANGENT', null);
// i nodi senza trasformazioni: la posa la fanno i vertici
const azzera = () => { for (const n of r.listNodes()) { n.setTranslation([0, 0, 0]); n.setRotation([0, 0, 0, 1]); n.setScale([1, 1, 1]); } };


// ---- coperchi: il carrello, i portelli a goccia e i baccelli sono fusi con l'ala e con la fusoliera (nel file Meshy non c'è la lamiera sotto di
// loro): se si tolgono i triangoli resta un buco strappato, nero dentro, con i moncherini degli snodi. Dove si toglie un pezzo si mette un
// COPERCHIO: una lastra di lamiera (una griglia di quadri da ~10 cm) sul ventre, la cui quota si ricava a minimi quadrati dai vertici del
// ventre attorno (y = a + b·|x| + c·z + d·z² + e·|x|·z + f·x², solo vertici che guardano in giù), spostata di 8 mm fuori e più larga del taglio di
// `sporge` (così copre i bordi strappati; `anello(|x|, z)` dice dove stanno i vertici da cui si legge il ventre). Normale del ventre; colore: il vertice del ventre il cui colore è il più vicino al colore medio
// del ventre attorno (UV sue, così il coperchio è di un colore solo, senza rivetti). Quello che sta dietro il coperchio, dentro l'ala, non si vede.
//   togli(ax, y, z, ventre): vero per i triangoli da cancellare (centro del triangolo; `ventre(ax, z)` è la quota della lastra lì)
//   rett: { x: [|x| da, a], z: [da, a] } la lastra (nella posa a `K`), anello(|x|, z, y): i vertici attorno da cui si ricava il ventre
const COPERCHI_COLORE = {};   // riempita da colori(): immagine di Meshy
async function leggiColore(prim) {
  const tex = await sharp(Buffer.from(prim.getMaterial().getBaseColorTexture().getImage()), { limitInputPixels: false }).removeAlpha().raw().toBuffer({ resolveWithObject: true });
  COPERCHI_COLORE.f = (u, v) => { const { width: w, height: h, channels: k } = tex.info; const i = (Math.min(h - 1, Math.floor((v - Math.floor(v)) * h)) * w + Math.min(w - 1, Math.floor((u - Math.floor(u)) * w))) * k; return [tex.data[i], tex.data[i + 1], tex.data[i + 2]]; };
}
function coperchio(prim, { togli: via, rett, anello, margine = 0.04, passo = 0.1, offset = 0.008, sporge = 0.06 }) {
  const P = prim.getAttribute('POSITION'), N = prim.getAttribute('NORMAL'), UV = prim.getAttribute('TEXCOORD_0');
  const pos = P.getArray(), nor = N.getArray(), uv = UV.getArray(), idx = prim.getIndices().getArray();
  const nv = pos.length / 3;
  const [rx0, rx1] = rett.x, [rz0, rz1] = rett.z;
  const nelRett = (ax, z, m) => ax > rx0 - m && ax < rx1 + m && z > rz0 - m && z < rz1 + m;
  // la superficie del ventre attorno
  const righe = [], noti = [], cand = [];
  for (let i = 0; i < nv; i++) {
    const ax = Math.abs(pos[i * 3]), z = pos[i * 3 + 2];
    if (!anello(ax, z, pos[i * 3 + 1]) || nelRett(ax, z, 0.06) || nor[i * 3 + 1] > -0.85) continue;
    righe.push([1, ax, z, z * z, ax * z, ax * ax]); noti.push(pos[i * 3 + 1]); cand.push(i);
  }
  if (righe.length < 12) throw new Error('coperchio: pochi vertici del ventre (' + righe.length + ')');
  const m = 6, A = Array.from({ length: m }, () => new Array(m + 1).fill(0));
  righe.forEach((r, k) => { for (let i = 0; i < m; i++) { for (let j = 0; j < m; j++) A[i][j] += r[i] * r[j]; A[i][m] += r[i] * noti[k]; } });
  for (let i = 0; i < m; i++) { let p = i; for (let r = i + 1; r < m; r++) if (Math.abs(A[r][i]) > Math.abs(A[p][i])) p = r; [A[i], A[p]] = [A[p], A[i]]; for (let r = 0; r < m; r++) if (r !== i) { const f = A[r][i] / A[i][i]; for (let c = i; c <= m; c++) A[r][c] -= f * A[i][c]; } }
  const co = A.map((r, i) => r[m] / r[i]);
  const ventre = (ax, z) => co[0] + co[1] * ax + co[2] * z + co[3] * z * z + co[4] * ax * z + co[5] * ax * ax;
  let sq = 0; righe.forEach((r, k) => { const d = ventre(r[1], r[2]) - noti[k]; sq += d * d; });
  // il colore: fra i vertici del ventre, quello il cui colore è il più vicino alla mediana (la media si sporcherebbe con la ruggine)
  const col = cand.map(i => COPERCHI_COLORE.f(uv[i * 2], uv[i * 2 + 1])), media = [0, 1, 2].map(c => col.map(q => q[c]).sort((a, b) => a - b)[Math.floor(col.length / 2)]);
  let best = 0, bd = 1e9; col.forEach((q, k) => { const d = Math.hypot(q[0] - media[0], q[1] - media[1], q[2] - media[2]); if (d < bd) { bd = d; best = k; } });
  const U = uv[cand[best] * 2], V = uv[cand[best] * 2 + 1];
  // via i triangoli
  const tenuti = []; let tolti = 0;
  for (let t = 0; t < idx.length; t += 3) {
    const g = [0, 1, 2].map(k => idx[t + k] * 3);
    const x = (pos[g[0]] + pos[g[1]] + pos[g[2]]) / 3, y = (pos[g[0] + 1] + pos[g[1] + 1] + pos[g[2] + 1]) / 3, z = (pos[g[0] + 2] + pos[g[1] + 2] + pos[g[2] + 2]) / 3;
    // si cancella solo quello che sta TUTTO dentro la lastra (rettangolo + margine): un triangolo a cavallo del bordo resta, e la lastra lo copre
    const dentro = g.every(o => nelRett(Math.abs(pos[o]), pos[o + 2], margine));
    if (dentro && via(Math.abs(x), y, z, ventre(Math.abs(x), z))) { tolti++; continue; }
    tenuti.push(idx[t], idx[t + 1], idx[t + 2]);
  }
  // la griglia, dai due lati dell'aereo (x e −x)
  const nuovePos = [], nuoveNor = [], nuoveUv = [], nuovaIdx = [];
  const ax0 = Math.max(0, rx0 - margine - sporge), ax1 = rx1 + margine + sporge, z0 = rz0 - margine - sporge, z1 = rz1 + margine + sporge;   // la lastra sporge di `sporge` oltre il taglio
  const nx = Math.max(1, Math.ceil((ax1 - ax0) / passo)), nz = Math.max(1, Math.ceil((z1 - z0) / passo));
  for (const lato of [1, -1]) {
    const base = nv + nuovePos.length / 3;
    for (let j = 0; j <= nz; j++) for (let i = 0; i <= nx; i++) {
      const ax = ax0 + (ax1 - ax0) * i / nx, z = z0 + (z1 - z0) * j / nz;
      const fx = (ventre(ax + 1e-3, z) - ventre(ax, z)) / 1e-3 * lato, fz = (ventre(ax, z + 1e-3) - ventre(ax, z)) / 1e-3, l = Math.hypot(fx, 1, fz);
      nuovePos.push(lato * ax, ventre(ax, z) - offset, z); nuoveNor.push(fx / l, -1 / l, fz / l);
      nuoveUv.push(U, V);
    }
    for (let j = 0; j < nz; j++) for (let i = 0; i < nx; i++) {
      const a = base + j * (nx + 1) + i, b = a + 1, c = a + nx + 1, d = c + 1;
      // verso: la normale geometrica guarda in giù (−y)
      if (lato > 0) nuovaIdx.push(a, b, c, b, d, c); else nuovaIdx.push(a, c, b, b, c, d);
    }
  }
  const uniscifn = (vec, extra) => { const o = new Float32Array(vec.length + extra.length); o.set(vec); o.set(extra, vec.length); return o; };
  P.setArray(uniscifn(pos, nuovePos)); N.setArray(uniscifn(nor, nuoveNor)); UV.setArray(uniscifn(uv, nuoveUv));
  prim.getIndices().setArray(new Uint32Array([...tenuti, ...nuovaIdx.map(v => v)]));
  console.log(`coperchio ${rett.x}×${rett.z}: tolti ${tolti} triangoli, lastra ${nuovaIdx.length / 3} (ventre: ${righe.length} vertici, scarto ${Math.sqrt(sq / righe.length).toFixed(3)} m, colore ${col[best].join(',')} contro mediana ${media.map(v => v.toFixed(0)).join(',')})`);
}

// ---- 1. posa: x' = −z·s, y' = y·s, z' = x·s (muso del file −x → muso del gioco −z), poi il centro del riquadro in 0 ----
let box = getBounds(r.listScenes()[0]);
const s = C.misura / (box.max[2] - box.min[2]);
transformMesh(maglie[0], [0, 0, s, 0, 0, s, 0, 0, -s, 0, 0, 0, 0, 0, 0, 1]);
azzera();
box = getBounds(r.listScenes()[0]);
transformMesh(maglie[0], [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, ...box.min.map((m, k) => -(m + box.max[k]) / 2), 1]);
azzera();
box = getBounds(r.listScenes()[0]);
console.log(`${nome} posato (m): x ${box.min[0].toFixed(2)}…${box.max[0].toFixed(2)}, y ${box.min[1].toFixed(2)}…${box.max[1].toFixed(2)}, z ${box.min[2].toFixed(2)}…${box.max[2].toFixed(2)}`);
if (process.env.SOLO_POSA) { await io.write(uscita, doc); console.log('scritto (solo posa)', uscita); process.exit(0); }

// ---- 2. via il carrello (predicati misurati nella posa a 10,7 m) e i baccelli sotto le ali ----
// Le misure sono nella posa di riferimento a 10,7 m di apertura: k le porta alla `misura` della scheda.
const K = 10.7 / C.misura;
// ax = |x|; tutte le condizioni sono sul centro del triangolo. Il carrello esce e rientra con le sue gambe (prepara-carrello.mjs):
// gamba principale con ruota e puntone, portelli a goccia sotto l'ala, ruotino di coda con la sua gamba.
const GAMBE = [
  // ruota, gamba, snodi e puntone diagonale: tutto sotto l'ala (il fondo dell'ala sta a −0,55…−0,7)
  (ax, y, z) => ax > 0.95 && ax < 1.9 && z > -2.9 && z < -1.6 && y < -0.78,
  // il puntone diagonale: da |x| 0,6, y −0,88 (sotto la pancia) a |x| 1,16, y −1,4, grosso 22 cm, a z −2,5…−2,05
  (ax, y, z) => { if (z < -2.5 || z > -2.05) return false; const dx = 1.16 - 0.6, dy = -1.4 + 0.88, t = Math.max(0, Math.min(1, ((ax - 0.6) * dx + (y + 0.88) * dy) / (dx * dx + dy * dy))); return Math.hypot(ax - 0.6 - t * dx, y + 0.88 - t * dy) < 0.11; },
  // ruotino di coda e la sua gamba, sotto il cono di coda (il ventre sta a −0,8)
  (ax, y, z) => ax < 0.5 && z > 3.5 && z < 4.6 && y < -0.86,
];
const viaCarrello = (x, y, z) => { const ax = Math.abs(x) * K, yy = y * K, zz = z * K; return GAMBE.some(f => f(ax, yy, zz)); };
// l'asticella sotto il ventre della fusoliera (|x| < 0,15, z −1,4…−1,05, y < −1,25): si toglie
const viaAsta = (x, y, z) => { const ax = Math.abs(x) * K, yy = y * K, zz = z * K; return ax < 0.15 && zz > -1.4 && zz < -1.05 && yy < -1.25; };
// I COPERCHI (coperchio, sopra): dove si tolgono pezzi fusi con l'ala o con la fusoliera. Le misure sono nella posa a 10,7 m (K le porta alla
// misura vera): `togli` dice quali triangoli cancellare (|x|, y, z del centro e la quota `v` del ventre lì), `rett` la lastra, `anello` da
// dove si legge il ventre.
const R = v => v / K;
const COPERCHI = [
  // 1. i baccelli rotondi con la bocca aperta sotto le ali (|x| 2,33…2,78, z −1,7…−0,5, appesi 20 cm sotto il ventre): via tutto quello che sta sotto il ventre
  { togli: (ax, y, z, v) => ax > R(2.25) && ax < R(2.95) && z > R(-1.78) && z < R(-0.42) && y < v + R(0.02),
    rett: { x: [R(2.3), R(2.82)], z: [R(-1.74), R(-0.5)] }, anello: (ax, z) => ax > R(2.0) && ax < R(3.2) && z > R(-2.2) && z < R(-0.05), margine: R(0.03) },
  // 2. l'attacco del carrello alla radice dell'ala: la tasca con gli snodi e i due portelli a goccia (x 1,05…1,85, z −2…−0,15): via quello che sta
  // sotto il ventre (i portelli, i moncherini); la tasca resta, dentro l'ala, coperta dalla lastra (via anche quella tagliava il labbro davanti)
  { togli: (ax, y, z, v) => ax > R(1.0) && ax < R(1.9) && z > R(-2.0) && z < R(-0.15) && y < v + R(0.03),
    rett: { x: [R(1.02), R(1.88)], z: [R(-2.0), R(-0.12)] },
    anello: (ax, z) => (ax > R(1.9) && ax < R(2.2) && z > R(-2.0) && z < R(0.1)) || (ax > R(1.0) && ax < R(2.2) && z > R(-0.1) && z < R(0.2)), margine: R(0.04) },
  // 3a. l'attacco del puntone sotto la pancia (|x| 0,5…0,78, z −2,48…−2,08)
  { togli: (ax, y, z, v) => ax > R(0.4) && ax < R(0.9) && z > R(-2.55) && z < R(-2.0) && y < v + R(0.03),
    rett: { x: [R(0.5), R(0.78)], z: [R(-2.48), R(-2.08)] }, anello: (ax, z, y) => ax > R(0.3) && ax < R(1.0) && y < R(-0.6) && ((z > R(-2.9) && z < R(-2.52)) || (z > R(-2.04) && z < R(-1.7))), margine: R(0.03), passo: R(0.06) },
  // 3. l'attacco del ruotino di coda sotto il cono (|x| < 0,18, z 3,8…4,35, ventre a −0,8)
  { togli: (ax, y, z, v) => ax < R(0.15) && z > R(3.7) && z < R(4.45) && y < v + R(0.03),
    rett: { x: [R(-0.02), R(0.11)], z: [R(3.78), R(4.38)] }, anello: (ax, z, y) => ax < R(0.25) && y < R(-0.5) && ((z > R(3.3) && z < R(3.72)) || (z > R(4.42) && z < R(4.75))), margine: R(0.02), passo: R(0.06) },
];
const tolto = process.env.CARRELLO ? raccogliCarrello(prim) : null;   // (N2) per prepara-carrello.mjs
// toglie i triangoli per cui via(x, y, z, ny) è vero (centro e normale del triangolo); torna quanti
function togli(via, raccolta) {
  const pos = prim.getAttribute('POSITION').getArray();
  const vecchi = prim.getIndices().getArray();
  const tenuti = [];
  let tolti = 0;
  for (let t = 0; t < vecchi.length; t += 3) {
    const a = vecchi[t] * 3, b = vecchi[t + 1] * 3, c = vecchi[t + 2] * 3;
    const x = (pos[a] + pos[b] + pos[c]) / 3, y = (pos[a + 1] + pos[b + 1] + pos[c + 1]) / 3, z = (pos[a + 2] + pos[b + 2] + pos[c + 2]) / 3;
    const ux = pos[b] - pos[a], uy = pos[b + 1] - pos[a + 1], uz = pos[b + 2] - pos[a + 2];
    const vx = pos[c] - pos[a], vy = pos[c + 1] - pos[a + 1], vz = pos[c + 2] - pos[a + 2];
    const nx = uy * vz - uz * vy, ny = uz * vx - ux * vz, nz = ux * vy - uy * vx;
    if (via(x, y, z, ny / (Math.hypot(nx, ny, nz) || 1))) { tolti++; raccolta?.aggiungi(vecchi[t], vecchi[t + 1], vecchi[t + 2]); continue; }
    tenuti.push(vecchi[t], vecchi[t + 1], vecchi[t + 2]);
  }
  prim.getIndices().setArray(new Uint32Array(tenuti));
  return tolti;
}
console.log('triangoli tolti (carrello):', togli(viaCarrello, tolto));
console.log('triangoli tolti (asticella sotto il ventre):', togli(viaAsta));
if (!process.env.CARRELLO) { await leggiColore(prim); for (const c of COPERCHI) coperchio(prim, c); }

// ---- 3. muso dritto e origine sull'asse dell'elica ----
// girato attorno a x di −beccheggio (y' = y·cos + z·sin, z' = −y·sin + z·cos: l'asse dell'elica, che sale verso il muso,
// diventa orizzontale), poi spostato: l'asse delle eliche a y = 0, il centro del riquadro in z = 0 (x resta: 0 è il
// mezzo dell'aereo)
const th = C.beccheggio * Math.PI / 180, co = Math.cos(th), si = Math.sin(th);
const dritto = [1, 0, 0, 0, 0, co, -si, 0, 0, si, co, 0, 0, 0, 0, 1];
transformMesh(maglie[0], dritto);
tolto?.muovi(dritto);
azzera();
const dischi = C.dischi.map(([x, y, z]) => [x, y * co + z * si, -y * si + z * co]);
box = getBounds(r.listScenes()[0]);
const dy = -dischi[0][1], dz = -(box.min[2] + box.max[2]) / 2;
const sposta = [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, dy, dz, 1];
transformMesh(maglie[0], sposta);
tolto?.muovi(sposta);
azzera();
for (const d of dischi) { d[1] += dy; d[2] += dz; }
const viaSotto = (x, y, z) => (C.sotto || []).some(b => { const ax = Math.abs(x); return ax >= b.x[0] && ax <= b.x[1] && z >= b.z[0] && z <= b.z[1] && y < b.y; });
console.log('triangoli tolti (resti sotto):', togli(viaSotto, tolto));
if (tolto) { await tolto.scrivi(doc, io, process.env.CARRELLO); process.exit(0); }
console.log('dischi delle eliche nel gioco (m):', dischi.map(d => d.map(v => v.toFixed(3)).join(', ')).join(' | '));
if (process.env.MISURA) { await doc.transform(prune()); await io.write(uscita, doc); console.log('scritto (per misurare, pale ancora su)', uscita); process.exit(0); }

// ---- 3b. via le pale ferme ----
// Le due pale del file (sono DUE, una su e una giù, non tre) hanno il piano inclinato di ~18° e passano davanti e sopra la cappottatura:
// non si tolgono con le finestre di prepara-caccia.mjs. Nel gioco, dopo il passo 3 (muso dritto, asse dell'elica a y 0), alla `misura` di
// riferimento (10,7 m, 4° di beccheggio; K porta alla misura vera):
//   A  tutto davanti alla faccia della cappottatura (z < −4,11), a meno di 0,8 m dall'asse in x, e più fuori dell'OGIVA (il profilo di rotazione
//      del mozzo con la sua calotta, PROFILO_OGIVA, + 3 cm): radici, pala di sotto, pala di sopra fin dove sta davanti. Prima i vertici delle
//      radici che stavano a meno di 35 cm fuori dal profilo si portano sul profilo (le radici sono fuse con la calotta: tolte a sega lasciavano
//      una corona a punte e un grumo), e dopo lo stesso per quelli rimasti
//   B  la pala di sopra sopra la cappottatura: ogni triangolo con un vertice a y > 0,92, |x| < 0,6, z fra −4,5 e −3,5 (il dorso della cappottatura arriva a 0,89)
const PROFILO_OGIVA = [[-4.73, 0.0], [-4.70, 0.09], [-4.65, 0.14], [-4.58, 0.18], [-4.50, 0.215], [-4.42, 0.245], [-4.35, 0.265], [-4.28, 0.255], [-4.11, 0.25]];
const rOgiva = zz => { // raggio del profilo a zz (alla misura di riferimento)
  if (zz <= PROFILO_OGIVA[0][0]) return 0;
  for (let i = 1; i < PROFILO_OGIVA.length; i++) if (zz <= PROFILO_OGIVA[i][0]) {
    const [z0, r0] = PROFILO_OGIVA[i - 1], [z1, r1] = PROFILO_OGIVA[i]; return r0 + (r1 - r0) * (zz - z0) / (z1 - z0); }
  return PROFILO_OGIVA[PROFILO_OGIVA.length - 1][1];
};
// porta sul profilo i vertici della zona dell'ogiva che stanno fra il profilo e `fuori` metri (di riferimento) più in là
function incollaOgiva(fuori, soloUsati) {
  const posA = prim.getAttribute('POSITION'), pos = posA.getArray(), ind = prim.getIndices().getArray();
  const usati = soloUsati ? new Set(ind) : null;
  let n = 0;
  for (let i = 0; i < pos.length / 3; i++) {
    if (usati && !usati.has(i)) continue;
    const zz = pos[i * 3 + 2] * K, x = pos[i * 3] * K, y = pos[i * 3 + 1] * K;
    if (zz >= -4.115 || zz <= -4.74 || Math.abs(x) > 0.8) continue;
    const r = Math.hypot(x, y), rp = rOgiva(zz);
    if (r > rp && r < rp + fuori) { const f = rp / r; pos[i * 3] *= f; pos[i * 3 + 1] *= f; n++; }
  }
  posA.setArray(pos);
  return n;
}
console.log('vertici portati sull\'ogiva (prima):', incollaOgiva(0.35, false));
// B guarda i vertici, non il centro: un triangolo steso dall'incollaggio fra la calotta e la pala (un vertice sul profilo, uno sulla pala) ha
// il centro sotto 0,92 ma la punta alta, e resterebbe come una lama sottile
function togliSeVertice(via) {
  const pos = prim.getAttribute('POSITION').getArray(), vecchi = prim.getIndices().getArray(), tenuti = [];
  let tolti = 0;
  for (let t = 0; t < vecchi.length; t += 3) {
    let v = false;
    for (let k = 0; k < 3 && !v; k++) { const i = vecchi[t + k] * 3; v = via(pos[i] * K, pos[i + 1] * K, pos[i + 2] * K); }
    if (v) tolti++; else tenuti.push(vecchi[t], vecchi[t + 1], vecchi[t + 2]);
  }
  prim.getIndices().setArray(new Uint32Array(tenuti));
  return tolti;
}
console.log('triangoli tolti (pale B, dai vertici):', togliSeVertice((x, y, z) => y > 0.92 && Math.abs(x) < 0.6 && z > -4.5 && z < -3.5));
const viaPale = (x, y, z) => { const ax = Math.abs(x) * K, yy = y * K, zz = z * K;
  return zz < -4.11 && ax < 0.8 && Math.hypot(ax, yy) > rOgiva(zz) + 0.03; };
console.log('triangoli tolti (pale):', togli(viaPale));
console.log('vertici portati sull\'ogiva (dopo):', incollaOgiva(0.8, true));
// e i triangoli stesi fra il mozzo e il bordo della cappottatura (lato oltre 18 cm: restano dalle pale, tirati dall'incollaggio)
{ const pos = prim.getAttribute('POSITION').getArray(), vecchi = prim.getIndices().getArray(), tenuti = []; let tolti = 0;
  for (let t = 0; t < vecchi.length; t += 3) {
    const v = [0, 1, 2].map(k => [pos[vecchi[t + k] * 3] * K, pos[vecchi[t + k] * 3 + 1] * K, pos[vecchi[t + k] * 3 + 2] * K]);
    const c = [0, 1, 2].map(a => (v[0][a] + v[1][a] + v[2][a]) / 3);
    let lungo = false;
    if (c[2] > -4.5 && c[2] < -3.9 && Math.abs(c[0]) < 0.9 && Math.hypot(c[0], c[1]) < 1.1)
      for (let k = 0; k < 3; k++) { const a = v[k], b = v[(k + 1) % 3]; if (Math.hypot(a[0] - b[0], a[1] - b[1], a[2] - b[2]) > 0.18) lungo = true; }
    if (lungo) tolti++; else tenuti.push(vecchi[t], vecchi[t + 1], vecchi[t + 2]);
  }
  prim.getIndices().setArray(new Uint32Array(tenuti));
  console.log('triangoli tolti (stesi fra mozzo e cappottatura):', tolti); }
// La calotta (l'ogiva bianca) ha le radici delle pale fuse dentro: tolte e incollate sul profilo restano buchi e grumi (visti da davanti, con un
// foro nero sul fianco). Si ripara come i coperchi: via la calotta rovinata (vertici tutti davanti a z −4,27 e a meno di 36 cm dall'asse) e al suo
// posto una calotta di rotazione sul PROFILO_OGIVA misurato sul file (stesse misure della calotta vera: punta a z −4,73, raggio 0,265 a z −4,35),
// di un colore solo (il colore dei fianchi della calotta, come per i coperchi), che finisce 7 cm dentro il mozzo. Una pezza sulla pelle del mozzo.
{
  const P = prim.getAttribute('POSITION'), N = prim.getAttribute('NORMAL'), UV = prim.getAttribute('TEXCOORD_0');
  const pos = P.getArray(), nor = N.getArray(), uv = UV.getArray(), idx = prim.getIndices().getArray();
  const nv = pos.length / 3, Rs = v => v / K;
  const nellaCalotta = i => pos[i * 3 + 2] * K < -4.27 && Math.hypot(pos[i * 3], pos[i * 3 + 1]) * K < 0.36;
  // il colore: fra i vertici dei fianchi della calotta (|y| < 12 cm), il più vicino alla mediana
  const cand = [];
  for (const i of new Set(idx)) { const zz = pos[i * 3 + 2] * K, yy = pos[i * 3 + 1] * K, xx = Math.abs(pos[i * 3]) * K;
    if (zz > -4.62 && zz < -4.42 && Math.abs(yy) < 0.12 && xx > 0.15 && xx < 0.3) cand.push(i); }
  if (cand.length < 5) throw new Error('calotta: pochi vertici per il colore (' + cand.length + ')');
  const col = cand.map(i => COPERCHI_COLORE.f(uv[i * 2], uv[i * 2 + 1])), media = [0, 1, 2].map(c => col.map(q => q[c]).sort((a, b) => a - b)[Math.floor(col.length / 2)]);
  let best = 0, bd = 1e9; col.forEach((q, k) => { const d = Math.hypot(q[0] - media[0], q[1] - media[1], q[2] - media[2]); if (d < bd) { bd = d; best = k; } });
  const U = uv[cand[best] * 2], V = uv[cand[best] * 2 + 1];
  const tenuti = []; let tolti = 0;
  for (let t = 0; t < idx.length; t += 3) {
    if (nellaCalotta(idx[t]) && nellaCalotta(idx[t + 1]) && nellaCalotta(idx[t + 2])) { tolti++; continue; }
    tenuti.push(idx[t], idx[t + 1], idx[t + 2]);
  }
  // gli anelli, ogni 3 cm (alla misura di riferimento) dalla punta a z −4,20 (dentro il mozzo, che a z −4,27 ha raggio 0,255)
  const zs = []; for (let zz = -4.73; zz < -4.20; zz += 0.03) zs.push(zz); zs.push(-4.20);
  const SEG = 40, nuovePos = [], nuoveNor = [], nuoveUv = [], nuovaIdx = [];
  zs.forEach((zz, j) => {
    const r0 = rOgiva(zz), r1 = rOgiva(zz + 0.01), pend = (r1 - r0) / 0.01, l = Math.hypot(1, pend);
    const rr = zz < -4.70 ? r0 : Math.max(0, r0 - (zz > -4.35 ? 0.004 : 0));   // in fondo 4 mm sotto la pelle del mozzo
    for (let k = 0; k < SEG; k++) { const a = 2 * Math.PI * k / SEG, c = Math.cos(a), sn = Math.sin(a);
      nuovePos.push(Rs(rr * c), Rs(rr * sn), Rs(zz)); nuoveNor.push(c / l, sn / l, -pend / l); nuoveUv.push(U, V); }
  });
  for (let j = 0; j < zs.length - 1; j++) for (let k = 0; k < SEG; k++) {
    const a = nv + j * SEG + k, b = nv + j * SEG + (k + 1) % SEG, c = nv + (j + 1) * SEG + k, d = nv + (j + 1) * SEG + (k + 1) % SEG;
    nuovaIdx.push(a, c, b, b, c, d);   // verso verificato sotto
  }
  // il verso: la normale geometrica di un triangolo a metà della calotta (il primo anello è solo la punta) contro quella radiale
  { const q0 = 6 * SEG * 6, i0 = nuovaIdx[q0], i1 = nuovaIdx[q0 + 1], i2 = nuovaIdx[q0 + 2], g = i => [nuovePos[(i - nv) * 3], nuovePos[(i - nv) * 3 + 1], nuovePos[(i - nv) * 3 + 2]];
    const A = g(i0), B = g(i1), Cc = g(i2), u = B.map((v, q) => v - A[q]), w = Cc.map((v, q) => v - A[q]);
    const n = [u[1] * w[2] - u[2] * w[1], u[2] * w[0] - u[0] * w[2], u[0] * w[1] - u[1] * w[0]];
    const rad = [A[0], A[1], 0];
    if (n[0] * rad[0] + n[1] * rad[1] < 0) for (let t = 0; t < nuovaIdx.length; t += 3) { const x = nuovaIdx[t + 1]; nuovaIdx[t + 1] = nuovaIdx[t + 2]; nuovaIdx[t + 2] = x; } }
  const uniscifn = (vec, extra) => { const o = new Float32Array(vec.length + extra.length); o.set(vec); o.set(extra, vec.length); return o; };
  P.setArray(uniscifn(pos, nuovePos)); N.setArray(uniscifn(nor, nuoveNor)); UV.setArray(uniscifn(uv, nuoveUv));
  prim.getIndices().setArray(new Uint32Array([...tenuti, ...nuovaIdx]));
  console.log(`calotta nuova: tolti ${tolti} triangoli, messi ${nuovaIdx.length / 3} (colore ${col[best].join(',')})`);
}
await doc.transform(prune());
box = getBounds(r.listScenes()[0]);
console.log('nel gioco (m): apertura', (box.max[0] - box.min[0]).toFixed(2), 'lunghezza', (box.max[2] - box.min[2]).toFixed(2),
  'muso z', box.min[2].toFixed(2), 'coda z', box.max[2].toFixed(2), 'y', box.min[1].toFixed(2), '…', box.max[1].toFixed(2));
if (process.env.PESANTE) { await io.write(process.env.PESANTE, doc); console.log('scritto il modello pieno', process.env.PESANTE); }

// ---- 4. semplifica e texture ----
await doc.transform(weld());
const conta = () => prim.getIndices().getCount() / 3;
await doc.transform(simplify({ simplifier: MeshoptSimplifier, ratio: VOLUTI / conta(), error: 0.02, lockBorder: false }));
console.log('triangoli dopo la semplificazione', conta());
await doc.transform(prune(), dedup(),
  textureCompress({ encoder: sharp, targetFormat: 'webp', resize: [2048, 2048], quality: 82, slots: /^baseColorTexture$/ }),
  textureCompress({ encoder: sharp, targetFormat: 'webp', resize: [1024, 1024], quality: 85, slots: /^(normalTexture|metallicRoughnessTexture|occlusionTexture)$/ }),
  quantize());
await io.write(uscita, doc);
console.log('scritto', uscita, 'triangoli', conta());
