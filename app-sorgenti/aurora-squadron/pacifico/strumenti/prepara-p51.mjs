// Aurora Squadron: Pacific 1942 — prepara l'aereo del GIOCATORE dal P-51D «Lil Abner» fatto da Davide con Meshy
// (file originale «Lil Abner Mustang_Meshy_AI_2026-11-28_0057de.glb», circa 1,1 milioni di triangoli, texture 8K) e
// scrive src/modelli/p51d.glb, letto da src/grafica/mustang.js.
//
// Non fa parte della build: si usa a mano, una volta, quando cambia il modello (librerie in una cartella a parte):
//   mkdir /tmp/gltf && cd /tmp/gltf && npm i @gltf-transform/core@4 @gltf-transform/extensions@4 \
//     @gltf-transform/functions@4 meshoptimizer sharp
//   NODE_PATH=/tmp/gltf/node_modules node prepara-p51.mjs originale.glb ../src/modelli/p51d.glb [TRIANGOLI]
//
// Cosa fa, in ordine:
// 1. Toglie l'elica ferma (ogiva e quattro pale: nel gioco l'elica gira, la disegna mustang.js), il carrello coi
//    portelli e il ruotino di coda (in volo sono retratti). Meshy dà una maglia sola, senza pezzi con un nome: i pezzi
//    si tolgono per POSIZIONE, con le scatole misurate sul file originale (unità del file: muso verso −x, ali lungo z,
//    y in alto, apertura 1,90). Se Davide rifà il modello, le scatole vanno rimisurate.
// 2. Gira e scala il modello come lo vuole il gioco: muso verso −z, ali lungo x, apertura vera 11,28 m, origine
//    sull'asse dell'elica (y = 0) a metà lunghezza (come il Wildcat di prima, così camere e visuali restano a posto).
// 3. Semplifica fino ai triangoli voluti (20.000: il telefono regge circa 250.000 in tutto) tenendo le normali e le UV.
// 4. Texture: colore 2048 px, metallo/ruvidità e rilievi 1024 px, in WebP; vertici quantizzati.
// 5. (2/12 sera) Le texture vere si fanno dopo, con cuoci-dettagli.mjs: la semplificazione tiene le UV di Meshy e
//    lascia triangoli a cavallo delle cuciture (Davide: «riducendo poligoni hai rovinato tutto la texture»). Per quello
//    con PESANTE=file.glb questo script scrive anche il modello pieno (1,1 milioni di triangoli, texture 8K) già senza
//    elica e carrello e già girato e scalato come quello del gioco; poi:
//      NODE_PATH=/tmp/gltf/node_modules CUOCI=4096 LATO=2048 node cuoci-dettagli.mjs p51d pesante.glb ../src/modelli/p51d.glb
// 6. (8/12) Ultimi passi, dalla cartella pacifico/: il taglio del carrello (sotto y −1,41) lasciava sotto ogni ala un
//    moncone scuro di 26 cm (tubo della gamba e portello) che Meshy fa uscire dall'ala senza pelle sopra; lo toglie,
//    con la pelle e il colore rifatti, togli-moncone.mjs. Poi togli-isole.mjs leva i pezzetti rimasti staccati (la
//    build si ferma se ne resta uno più lungo di 10 cm: controlla-modelli.mjs, «staccati»):
//      NODE_PATH=/tmp/gltf/node_modules node strumenti/togli-moncone.mjs src/modelli/p51d.glb --scrivi
//      NODE_PATH=/tmp/gltf/node_modules node strumenti/togli-isole.mjs src/modelli/p51d.glb --togli
// Il materiale resta a due lati come nel file di Meshy (copre i buchi lasciati dai pezzi tolti); dalla cabina
// mustang.js lo passa a un lato solo, altrimenti si vedrebbe la fusoliera da dentro.
// Niente compressione meshopt né Draco: per decomprimerle il browser userebbe WebAssembly, che la CSP del sito
// (script-src 'self') non permette.

import { createRequire } from 'node:module';
import { join } from 'node:path';

import { raccogliCarrello } from './carrello-tolto.mjs';

const richiedi = createRequire(join(process.env.NODE_PATH || process.cwd(), 'x.js'));
const { NodeIO } = richiedi('@gltf-transform/core');
const { ALL_EXTENSIONS } = richiedi('@gltf-transform/extensions');
const { prune, dedup, weld, simplify, textureCompress, quantize, transformMesh, getBounds } = richiedi('@gltf-transform/functions');
const { MeshoptSimplifier } = richiedi('meshoptimizer');
const sharp = richiedi('sharp');

const [entrata, uscita, quantiTxt = '20000'] = process.argv.slice(2);
if (!entrata || !uscita) { console.error('uso: node prepara-p51.mjs originale.glb uscita.glb [TRIANGOLI]'); process.exit(1); }
const VOLUTI = Number(quantiTxt);
const APERTURA = 11.28;            // apertura alare vera del P-51D, in metri

await MeshoptSimplifier.ready;
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
const doc = await io.read(entrata);
const r = doc.getRoot();
r.listAnimations().forEach(a => a.dispose());
const maglie = r.listMeshes();
if (maglie.length !== 1 || maglie[0].listPrimitives().length !== 1) throw new Error('mi aspettavo una maglia sola (file di Meshy)');
const prim = maglie[0].listPrimitives()[0];
prim.setAttribute('TANGENT', null);

// ---- 1. pezzi da togliere, nelle unità del file ----
const pos = prim.getAttribute('POSITION').getArray();
// asse dell'elica: il centro della base dell'ogiva (la punta sta un filo più in alto, a 0,097: l'ogiva di Meshy è storta)
const ASSE_Y = 0.086, ASSE_Z = 0;
// L'elica intera (ogiva e pale) sta davanti a x −0,709, dove comincia la cappottatura: si toglie tutta, la rifà
// mustang.js e la fa girare (togliendo solo le pale, l'ogiva restava coi buchi dove le pale si attaccavano).
// Le gambe del carrello hanno facce quasi verticali (|ny| piccolo): così si tagliano fin sotto la pelle dell'ala senza
// toccare la pelle, che guarda in giù (la pelle sotto l'ala sta a y −0,13…−0,16). Dove un pezzo tolto era saldato alla
// pelle resta un buco (Meshy fa un guscio unico): per questo il materiale resta a due lati (vedi mustang.js).
function via(x, y, z, ny) {
  const raggio = Math.hypot(y - ASSE_Y, z - ASSE_Z), az = Math.abs(z);
  if (x < -0.709) return true;                                                                  // ogiva e pale
  if (x < -0.69 && raggio > 0.15) return true;                                                  // punte delle pale dietro
  // carrello principale: ruote, gambe e portelli stanno tra x −0,50 e −0,33 (i piloni per bombe e serbatoi, più
  // indietro a |z| 0,28…0,31, restano: il P-51D in volo li aveva)
  if (x > -0.50 && x < -0.33 && az > 0.20 && az < 0.34 && y < -0.152) return true;
  if (x > -0.50 && x < -0.33 && az > 0.20 && az < 0.34 && y < -0.135 && Math.abs(ny) < 0.6) return true;   // attacchi delle gambe
  // portelli interni, aperti sotto la pancia davanti al radiatore: una scatola da y −0,25 alla pelle (−0,14…−0,16)
  if (x > -0.48 && x < -0.325 && az < 0.12 && y < -0.155) return true;
  if (x > -0.48 && x < -0.30 && az < 0.12 && y < -0.138 && Math.abs(ny) < 0.6) return true;
  if (x > 0.40 && x < 0.54 && az < 0.05 && y < -0.24) return true;                                // ruotino di coda
  return false;
}
const vecchi = prim.getIndices().getArray();
const tenuti = [];
let tolti = 0;
const tolto = process.env.CARRELLO ? raccogliCarrello(prim) : null;   // (N2) per prepara-carrello.mjs
for (let t = 0; t < vecchi.length; t += 3) {
  const a = vecchi[t] * 3, b = vecchi[t + 1] * 3, c = vecchi[t + 2] * 3;
  const x = (pos[a] + pos[b] + pos[c]) / 3, y = (pos[a + 1] + pos[b + 1] + pos[c + 1]) / 3, z = (pos[a + 2] + pos[b + 2] + pos[c + 2]) / 3;
  // normale della faccia (solo la y, normalizzata)
  const ux = pos[b] - pos[a], uy = pos[b + 1] - pos[a + 1], uz = pos[b + 2] - pos[a + 2];
  const vx = pos[c] - pos[a], vy = pos[c + 1] - pos[a + 1], vz = pos[c + 2] - pos[a + 2];
  const nx = uy * vz - uz * vy, ny = uz * vx - ux * vz, nz = ux * vy - uy * vx;
  const n = ny / (Math.hypot(nx, ny, nz) || 1);
  // (N2) con CARRELLO= la gamba si prende fino alla pelle dell'ala: quel tratto nel modello del gioco lo toglie poi
  // togli-moncone.mjs, e senza, il carrello giù resterebbe staccato dall'ala
  const gamba = tolto && x > -0.50 && x < -0.33 && Math.abs(z) > 0.25 && Math.abs(z) < 0.33 && y >= -0.152 && y < -0.11 && Math.abs(n) < 0.6;
  if (gamba || via(x, y, z, n)) {
    tolti++;
    if (x >= -0.69) tolto?.aggiungi(vecchi[t], vecchi[t + 1], vecchi[t + 2]);   // davanti a −0,69 è l'elica
    continue;
  }
  tenuti.push(vecchi[t], vecchi[t + 1], vecchi[t + 2]);
}
prim.getIndices().setArray(new Uint32Array(tenuti));
console.log('triangoli tolti (elica, carrello):', tolti, 'restano', tenuti.length / 3);

// ---- 2. orientamento e misure: rotazione di −90° attorno a y (x del file → z del gioco, z del file → −x) ----
let box = getBounds(r.listScenes()[0]);
const s = APERTURA / (box.max[2] - box.min[2]);
// matrice colonna per colonna (come glTF): x' = −z·s, y' = y·s, z' = x·s
const giro = [0, 0, s, 0, 0, s, 0, 0, -s, 0, 0, 0, 0, 0, 0, 1];
transformMesh(maglie[0], giro);
tolto?.muovi(giro);
box = getBounds(r.listScenes()[0]);
const sposta = [-(box.min[0] + box.max[0]) / 2, -ASSE_Y * s, -(box.min[2] + box.max[2]) / 2];
const centra = [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, ...sposta, 1];
transformMesh(maglie[0], centra);
tolto?.muovi(centra);
for (const n of r.listNodes()) { n.setTranslation([0, 0, 0]); n.setRotation([0, 0, 0, 1]); n.setScale([1, 1, 1]); }
box = getBounds(r.listScenes()[0]);
console.log('misure (m): apertura', (box.max[0] - box.min[0]).toFixed(2), 'lunghezza', (box.max[2] - box.min[2]).toFixed(2),
  'muso z', box.min[2].toFixed(2), 'coda z', box.max[2].toFixed(2), 'y', box.min[1].toFixed(2), '…', box.max[1].toFixed(2));
if (tolto) { await tolto.scrivi(doc, io, process.env.CARRELLO); process.exit(0); }
// il modello pieno nello spazio del gioco, per cuoci-dettagli.mjs (vedi il punto 5 in cima)
if (process.env.PESANTE) { await io.write(process.env.PESANTE, doc); console.log('scritto il modello pieno', process.env.PESANTE); }

// ---- 3. semplifica: meshoptimizer si ferma ai triangoli voluti (l'errore ammesso è largo apposta) ----
await doc.transform(weld());
const conta = () => prim.getIndices().getCount() / 3;
await doc.transform(simplify({ simplifier: MeshoptSimplifier, ratio: VOLUTI / conta(), error: 0.02, lockBorder: false }));
console.log('triangoli dopo la semplificazione', conta());

// ---- 4. materiale e texture ----
await doc.transform(prune(), dedup(),
  textureCompress({ encoder: sharp, targetFormat: 'webp', resize: [2048, 2048], quality: 82, slots: /^baseColorTexture$/ }),
  textureCompress({ encoder: sharp, targetFormat: 'webp', resize: [1024, 1024], quality: 85, slots: /^(normalTexture|metallicRoughnessTexture|occlusionTexture)$/ }),
  quantize());
await io.write(uscita, doc);
console.log('scritto', uscita, 'triangoli', conta());
