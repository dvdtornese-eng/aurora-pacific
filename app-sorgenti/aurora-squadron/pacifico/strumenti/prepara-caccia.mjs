// Aurora Squadron: Pacific 1942 — prepara un caccia PILOTABILE (Corsair, P-38, P-47) dal file originale di Meshy fatto
// da Davide e scrive src/modelli/giocatore-NOME.glb, letto da src/grafica/caccia.js. È prepara-p51.mjs per gli altri
// aerei del giocatore: stesse librerie, stessi passi, misure in una tabella (CACCIA, sotto).
//
// Non fa parte della build: si usa a mano, una volta, quando cambia il modello (librerie in una cartella a parte):
//   mkdir /tmp/gltf && cd /tmp/gltf && npm i @gltf-transform/core@4 @gltf-transform/extensions@4 \
//     @gltf-transform/functions@4 meshoptimizer sharp three three-mesh-bvh xatlas-wasm
//   NODE_PATH=/tmp/gltf/node_modules PESANTE=/tmp/f4u-pesante.glb node strumenti/prepara-caccia.mjs f4u originale.glb \
//     src/modelli/giocatore-f4u.glb [TRIANGOLI]
//   NODE_PATH=/tmp/gltf/node_modules CUOCI=4096 LATO=2048 node strumenti/cuoci-dettagli.mjs giocatore-f4u \
//     /tmp/f4u-pesante.glb src/modelli/giocatore-f4u.glb
//   NODE_PATH=/tmp/gltf/node_modules node strumenti/togli-isole.mjs src/modelli/giocatore-f4u.glb --togli
// Con SOLO_POSA=1 scrive in uscita il modello pieno girato e scalato come nella flotta, senza togliere niente; con
// MISURA=1 senza carrello, col muso dritto e l'origine sull'asse dell'elica ma con le pale ancora su: servono a misurare.
//
// Cosa fa, in ordine:
// 1. POSA: lo gira e lo scala come grafica/flotta.js (prepara) fa con lo stesso aereo nemico: muso del file verso −x →
//    muso del gioco verso −z, ali lungo x, apertura vera (misura), centro del riquadro in (0, 0, 0). Così le scatole
//    del carrello di grafica/carrelli.js (misurate su quel modello) valgono anche qui.
// 2. TOGLIE il carrello (le scatole di carrelli.js, più quelle di questa tabella). Meshy dà una maglia sola: i pezzi si
//    trovano per POSIZIONE.
// 3. GIRA il modello col muso in giù di `beccheggio` (i caccia con il ruotino di coda Meshy li fa posati a terra, a muso
//    alto) e lo SPOSTA: l'origine sull'asse dell'elica, a metà lunghezza, come il P-51D (grafica/mustang.js), così
//    camere, visuali e mirino del gioco valgono per tutti gli aerei del giocatore. Toglie i resti del carrello rimasti
//    sotto ali e pancia (scatole `sotto`, misurate qui), poi le pale ferme del file:
//    nel gioco le eliche girano e le fa caccia.js.
// 4. Semplifica fino ai triangoli voluti (20.000 come il P-51D) e scrive le texture; quelle vere le fa poi
//    cuoci-dettagli.mjs dal modello pieno (PESANTE), come per il P-51D.
// 5. (7/12) PEZZI STACCATI: i tagli per posizione dei passi 2 e 3 possono lasciare un resto che non tocca più il corpo
//    (Davide: «il P-47 ha un pezzo di solido nero bloccato vicino all'elica»: il fondo di una pala, appena dietro la
//    finestra di `pale`). Alla fine, dopo cuoci-dettagli.mjs, si passa strumenti/togli-isole.mjs (riga qui sopra), che li
//    elenca e toglie quelli sotto il mezzo metro. Se ci si dimentica, la build si ferma: strumenti/controlla-modelli.mjs
//    non lascia passare un giocatore-*.glb con un pezzo staccato più lungo di 10 cm.
// Il materiale resta a due lati (copre i buchi dove i pezzi tolti erano saldati al guscio).
// Niente compressione meshopt né Draco: per decomprimerle il browser userebbe WebAssembly, che la CSP del sito non permette.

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
//   lunghezza   (facoltativo) lunghezza vera: il modello si stringe lungo il muso fino a questa misura
//   beccheggio  di quanto il file sta col muso in su (gradi): i modelli di Meshy con il ruotino di coda stanno posati a
//               terra, a muso alto. Si misura sul piano delle punte delle pale (perpendicolare all'asse dell'elica):
//               il modello si gira di tanto col muso in giù, così l'asse dell'elica è dritto lungo z, come nel P-51D
//   dischi      [x, y, z] il centro del disco di ogni elica (il punto in mezzo alle punte delle pale)
//   carrello    scatole come in carrelli.js (oltre a quelle di carrelli.js per lo stesso nome)
// Nel riferimento del GIOCO (dopo il punto 3: asse dell'elica lungo z a y = 0, centro del riquadro in z = 0):
//   sotto       scatole { x: [|x| da, a], z: [da, a], y } dove toglie i triangoli col centro più in basso di y: i resti
//               del carrello che le scatole della posa non prendono (gambe inclinate, portelli, il serbatoio sotto la pancia); con
//               `punta: true` conta il vertice più basso del triangolo (le punte sottili sotto una gondola, G4M)
//   pale        le pale ferme del file da togliere (nel gioco girano quelle di caccia.js): [z0, z1, r0, r1, xmin] toglie
//               i triangoli col centro fra z0 e z1, lontani da r0 a r1 dall'asse di un'elica e (se c'è xmin) con |x| più
//               grande di xmin e (se c'è ymax) più in basso di ymax (le punte delle pale che passano sotto la pancia: C-47). Ogive e mozzi restano (sono tondi: fermi o che girano si vedono uguali)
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

// ---- 1. posa: x' = −z·s, y' = y·s, z' = x·s (muso del file −x → muso del gioco −z), poi il centro del riquadro in 0 ----
let box = getBounds(r.listScenes()[0]);
const s = C.misura / (box.max[2] - box.min[2]);
transformMesh(maglie[0], [0, 0, s, 0, 0, s, 0, 0, -s, 0, 0, 0, 0, 0, 0, 1]);
azzera();
box = getBounds(r.listScenes()[0]);
transformMesh(maglie[0], [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, ...box.min.map((m, k) => -(m + box.max[k]) / 2), 1]);
azzera();
box = getBounds(r.listScenes()[0]);
// (18/12, C-47) `lunghezza`: il file di Meshy ha una fusoliera più lunga di quella vera rispetto all'apertura (C-47: 0,80 contro 0,667): si
// stringe lungo l'asse del muso fino alla lunghezza vera. Le eliche e il carrello si misurano dopo, sul modello già stretto
if (C.lunghezza) {
  const f = C.lunghezza / (box.max[2] - box.min[2]);
  transformMesh(maglie[0], [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, f, 0, 0, 0, 0, 1]);
  azzera();
  box = getBounds(r.listScenes()[0]);
  transformMesh(maglie[0], [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, ...box.min.map((m, k) => -(m + box.max[k]) / 2), 1]);
  azzera();
  box = getBounds(r.listScenes()[0]);
  console.log(`lunghezza portata a ${C.lunghezza} m (fattore ${f.toFixed(3)})`);
}
console.log(`${nome} posato (m): x ${box.min[0].toFixed(2)}…${box.max[0].toFixed(2)}, y ${box.min[1].toFixed(2)}…${box.max[1].toFixed(2)}, z ${box.min[2].toFixed(2)}…${box.max[2].toFixed(2)}`);
if (process.env.SOLO_POSA) { await io.write(uscita, doc); console.log('scritto (solo posa)', uscita); process.exit(0); }

// ---- 2. via il carrello (scatole misurate nella posa, come in carrelli.js) ----
const scatole = [...(CARRELLI[nome] || []), ...C.carrello];
function viaCarrello(x, y, z, ny) {
  const ax = Math.abs(x);
  for (const b of scatole) {
    if (ax < b.x[0] || ax > b.x[1] || z < b.z[0] || z > b.z[1]) continue;
    if (y < b.sotto) return true;
    if (b.gambe !== undefined && y < b.gambe && Math.abs(ny) < VERTICALE) return true;
  }
  return false;
}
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
    if (via(x, y, z, ny / (Math.hypot(nx, ny, nz) || 1), Math.min(pos[a + 1], pos[b + 1], pos[c + 1]))) { tolti++; raccolta?.aggiungi(vecchi[t], vecchi[t + 1], vecchi[t + 2]); continue; }
    tenuti.push(vecchi[t], vecchi[t + 1], vecchi[t + 2]);
  }
  prim.getIndices().setArray(new Uint32Array(tenuti));
  return tolti;
}
console.log('triangoli tolti (carrello):', togli(viaCarrello, tolto));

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
// punta: true (18/12, G4M) guarda il vertice più basso del triangolo e non il centro: toglie le punte sottili che la semplificazione lascia sotto una gondola
const viaSotto = (x, y, z, ny, giu) => (C.sotto || []).some(b => { const ax = Math.abs(x); return ax >= b.x[0] && ax <= b.x[1] && z >= b.z[0] && z <= b.z[1] && (b.punta ? giu : y) < b.y; });
console.log('triangoli tolti (resti sotto):', togli(viaSotto, tolto));
if (tolto) { await tolto.scrivi(doc, io, process.env.CARRELLO); process.exit(0); }
console.log('dischi delle eliche nel gioco (m):', dischi.map(d => d.map(v => v.toFixed(3)).join(', ')).join(' | '));
if (process.env.MISURA) { await doc.transform(prune()); await io.write(uscita, doc); console.log('scritto (per misurare, pale ancora su)', uscita); process.exit(0); }

// ---- 3b. via le pale ferme ----
const viaPale = (x, y, z) => C.pale.some(([z0, z1, r0, r1, xmin = 0, ymax = Infinity]) => z > z0 && z < z1 && Math.abs(x) > xmin && y < ymax &&
  dischi.some(d => { const rr = Math.hypot(x - d[0], y - d[1]); return rr > r0 && rr < r1; }));
console.log('triangoli tolti (pale):', togli(viaPale));
await doc.transform(prune());
box = getBounds(r.listScenes()[0]);
console.log('nel gioco (m): apertura', (box.max[0] - box.min[0]).toFixed(2), 'lunghezza', (box.max[2] - box.min[2]).toFixed(2),
  'muso z', box.min[2].toFixed(2), 'coda z', box.max[2].toFixed(2), 'y', box.min[1].toFixed(2), '…', box.max[1].toFixed(2));
if (process.env.PESANTE) { await io.write(process.env.PESANTE, doc); console.log('scritto il modello pieno', process.env.PESANTE); }

// ---- 4. semplifica e texture ----
await doc.transform(weld());
// (18/12) un file senza normali (il G4M, ridotto a mano) si leggerebbe a faccette: si calcolano lisce
if (!prim.getAttribute('NORMAL')) {
  const P = prim.getAttribute('POSITION'), I = prim.getIndices().getArray(), N = new Float32Array(P.getCount() * 3), a = [0, 0, 0], b = [0, 0, 0], c = [0, 0, 0];
  for (let t = 0; t < I.length; t += 3) {
    P.getElement(I[t], a); P.getElement(I[t + 1], b); P.getElement(I[t + 2], c);
    const u = [b[0] - a[0], b[1] - a[1], b[2] - a[2]], v = [c[0] - a[0], c[1] - a[1], c[2] - a[2]];
    const n = [u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0]];   // pesata dall'area
    for (let k = 0; k < 3; k++) for (let j = 0; j < 3; j++) N[I[t + k] * 3 + j] += n[j];
  }
  for (let i = 0; i < N.length; i += 3) { const l = Math.hypot(N[i], N[i + 1], N[i + 2]) || 1; N[i] /= l; N[i + 1] /= l; N[i + 2] /= l; }
  prim.setAttribute('NORMAL', doc.createAccessor().setType('VEC3').setArray(N).setBuffer(r.listBuffers()[0]));
}
const conta = () => prim.getIndices().getCount() / 3;
// (18/12) un file già leggero (il G4M, 7.000 triangoli) non si semplifica: il rapporto deve essere sotto 1
if (conta() > VOLUTI) await doc.transform(simplify({ simplifier: MeshoptSimplifier, ratio: VOLUTI / conta(), error: 0.02, lockBorder: false }));
console.log('triangoli dopo la semplificazione', conta());
await doc.transform(prune(), dedup(),
  textureCompress({ encoder: sharp, targetFormat: 'webp', resize: [2048, 2048], quality: 82, slots: /^baseColorTexture$/ }),
  textureCompress({ encoder: sharp, targetFormat: 'webp', resize: [1024, 1024], quality: 85, slots: /^(normalTexture|metallicRoughnessTexture|occlusionTexture)$/ }),
  quantize());
await io.write(uscita, doc);
console.log('scritto', uscita, 'triangoli', conta());
