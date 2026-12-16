// Aurora Squadron: Pacific 1942 — cuoce sul modello leggero del gioco i dettagli del modello pesante da cui viene: i
// COLORI e le NORMALI (pannelli, rivetti, i bordi arrotondati che la riduzione ha tagliato) in due texture su UV nuove.
// Zero triangoli in più: la luce si calcola come se la forma fosse quella piena. 2/12, punto 4 delle tecniche da grande
// studio.
//
// Per gli aerei fatti con Meshy (zero, g3m, p51): il modello del gioco viene dall'originale di Meshy ridotto con
// alleggerisci-modello.mjs, che tiene le UV di Meshy. La riduzione però lascia triangoli a cavallo delle cuciture: nella
// texture coprono il nero fra due isole o un'isola di un altro pezzo, e lo stesso pixel serve a due triangoli diversi
// (sullo Zero un triangolo su quattro, il 3% dei pixel). Sono le macchie nere sulle ali e le coccarde «strappate»:
// nessuna cottura le toglie su quelle UV. Si fa come negli studi (riduci → apri le UV → cuoci):
//   1. FORMA    i vertici si saldano guardando solo la posizione (le cuciture vecchie non servono più); il verso dei
//               triangoli si rimette come fa Blender (Ricalcola fuori: lo stesso verso su ogni pezzo collegato, girato
//               verso la superficie pesante) e poi ogni triangolo guarda dalla parte da cui si vede (raggi contro il
//               modello stesso): con DoubleSide three disegna anche il dietro, ma con la normale girata, cioè scuro.
//   2. UV       il modello vicino e la copia da lontano (`lod`) si aprono con xatlas in un'immagine sola, ogni triangolo
//               il suo posto. La copia da lontano entra rimpicciolita (LOD_SCALA): da lontano bastano pochi pixel.
//   3. COTTURA  sul modello come lo prepara il gioco (prepara() di grafica/flotta.js, con le sue normali), per ogni
//               punto dell'immagine si tira un raggio lungo la normale e si prende la superficie pesante girata dalla
//               stessa parte più vicina (BVH di three-mesh-bvh); se non c'è, il punto più vicino (anche un po' girato:
//               le «pinne» ritte alla radice delle ali prendono l'ala che coprono). Lì: il colore della
//               texture di Meshy e la normale «vera» (quella dei vertici più il rilievo della texture di normali di
//               Meshy), scritta nella base che userà la scheda video: three, senza tangenti nel file, la ricava dalle UV
//               (getTangentFrame); il verde come in glTF (GLTFLoader lo gira da sé, normalScale.y = −1).
//   4. USCITA   si cuoce a CUOCI px, si allargano i bordi delle isole (i filtri e le mipmap non pescano il fondo) e si
//               riduce: il colore a LATO in JPEG per tutti e due i modelli, le normali a LATO_N in WebP solo sul modello
//               vicino (la copia da lontano ha un suo materiale senza). Niente colori dei vertici (erano tutti bianchi: il
//               gioco li mette bianchi da sé).
//
// Non fa parte della build: si usa a mano, una volta, quando cambia un modello (librerie come rifai-modello.mjs):
//   NODE_PATH=/tmp/gltf/node_modules node strumenti/cuoci-dettagli.mjs NOME pesante.glb uscita.glb
// NOME è la voce di FLOTTA; il modello leggero è il file di FLOTTA (src/modelli/…), quello di alleggerisci-modello.mjs
// e aggiungi-lod.mjs (rifatto da qui si può ricuocere: le UV si rifanno comunque). Variabili: CUOCI (2048), LATO
// (1024), LATO_N (metà di LATO: a 512 le normali pesano un terzo e non si vede la differenza), QN (80, qualità WebP),
// LONTANO (1% della misura del modello, in metri: fin dove si cerca la superficie pesante), LONTANO_LOD (4%),
// LOD_SCALA (0.35), PNG=prefisso (scrive anche le due texture in PNG), FONTE=1 (per le prove: il colore dice da dove
// viene ogni punto, verde il raggio, giallo il punto più vicino, rosso niente), ESAMINA=1 (conta spigoli aperti, versi
// diversi e triangoli contro il pesante prima e dopo la FORMA), SOLO_FORMA=1 (si ferma dopo le UV).
// WebAssembly (xatlas) solo qui, sul computer: nel browser il GLB arriva già fatto.
// (2/12 sera) Anche il P-51D del GIOCATORE (NOME p51d, grafica/mustang.js, non è in FLOTTA): il suo file sta già nello
// spazio del gioco e il pesante giusto lo scrive prepara-p51.mjs con PESANTE= (senza elica e carrello, girato come il
// leggero), quindi niente posa. mustang.js usa le normali del file: qui si fanno con gli spigoli (40°, come le
// `pieghe` di flotta.js), si cuoce su quelle e si scrivono nel file. Per lui: CUOCI=4096 LATO=2048 (lo si vede da vicino).
// Se il materiale del leggero ha una texture di metallo/ruvidità (il P-51D, alluminio lucido), si cuoce anche quella a
// LATO_N dalla texture del pesante: sulle UV nuove la vecchia non starebbe più al suo posto.
// Dopo: controlla-modelli.mjs e le foto in vetrina.

import { createRequire } from 'node:module';
import { promises as fs } from 'node:fs';
import { join as unisci, basename } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import * as THREE from 'three';
import { toCreasedNormals, mergeVertices } from 'three/addons/utils/BufferGeometryUtils.js';
import { FLOTTA, prepara } from '../src/grafica/flotta.js';
import { AEREI_GIOCO } from '../src/aerei/index.js';

const NM = process.env.NODE_PATH || process.cwd();
const richiedi = createRequire(unisci(NM, 'x.js'));
const { NodeIO } = richiedi('@gltf-transform/core');
const { ALL_EXTENSIONS, EXTTextureWebP } = richiedi('@gltf-transform/extensions');
const { dequantize, quantize, prune } = richiedi('@gltf-transform/functions');
const sharp = richiedi('sharp');
// three-mesh-bvh vuole il suo three (quello della cartella delle librerie): si usa solo per i raggi, con numeri semplici
const T3 = richiedi('three');
const { MeshBVH } = richiedi('three-mesh-bvh');
const { default: creaXAtlas } = await import(pathToFileURL(unisci(NM, 'xatlas-wasm/dist/index.mjs')).href);

const [nome, pesante, uscita] = process.argv.slice(2);
// il P-51D del giocatore: il file letto da grafica/mustang.js, già nello spazio del gioco (apertura 11,28 m)
// (6/12) e gli altri aerei pilotabili della carriera (grafica/caccia.js), preparati con prepara-caccia.mjs (che scrive
// anche il pesante giusto, con PESANTE=): stesso trattamento del P-51D
const GIOCATORE = {
  p51d: { f: new URL('../src/modelli/p51d.glb', import.meta.url).href, tipo: 'aereo', misura: 11.28 },
  // gli altri aerei del giocatore, dal registro (src/aerei/<id>.js: il modello e la sua apertura, preparazione.misura)
  ...Object.fromEntries(AEREI_GIOCO.filter(s => s.preparazione).map(s => [basename(fileURLToPath(s.modello.file), '.glb'),
    { f: s.modello.file, tipo: 'aereo', misura: s.preparazione.misura }])),
};
const giocatore = GIOCATORE[nome] || null;
const conf = giocatore || FLOTTA[nome];
if (!conf || !pesante || !uscita) {
  console.error('uso: node cuoci-dettagli.mjs NOME(zero, g3m, p51… di FLOTTA, o p51d / giocatore-<id>) pesante.glb uscita.glb');
  process.exit(1);
}
// come lo prepara il gioco: flotta.js per la flotta; per il giocatore le maglie così come sono, con le normali con gli
// spigoli (che finiscono nel file) e di nuovo con l'indice (mustang.js separa il tettuccio per triangoli). Posa: nessuna
function preparaGiocatore(gltf) {
  let maglia = null;
  gltf.scene.updateMatrixWorld(true);
  gltf.scene.traverse(o => { if (o.isMesh && !maglia) maglia = o; });
  const g0 = maglia.geometry.clone().applyMatrix4(maglia.matrixWorld);
  const g = mergeVertices(toCreasedNormals(g0, THREE.MathUtils.degToRad(conf.piega || 40)));
  g.computeBoundingBox(); g.computeBoundingSphere();
  g.userData.posa = new THREE.Matrix4();
  return g;
}
const preparaModello = giocatore ? preparaGiocatore : prepara;
const CUOCI = Number(process.env.CUOCI || 2048), LATO = Number(process.env.LATO || 1024);
const LONTANO = Number(process.env.LONTANO || conf.misura * 0.01);
const LONTANO_LOD = Number(process.env.LONTANO_LOD || conf.misura * 0.04);
const LOD_SCALA = Number(process.env.LOD_SCALA || 0.35);
const LATO_N = Number(process.env.LATO_N || LATO / 2), QN = Number(process.env.QN || 80);
const FONTE = process.env.FONTE ? [[230, 40, 40], [40, 200, 40], [250, 230, 40]] : null;
const leggero = fileURLToPath(conf.f);
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
const v3 = () => new THREE.Vector3();

// ======================= 0. il modello leggero com'è =======================
const doc = await io.read(leggero);
await doc.transform(dequantize());
const nodi = doc.getRoot().listNodes().filter(n => n.getMesh());
// prepara() prende come modello la prima maglia della scena che non si chiama `lod`
const nVicino = nodi.find(n => n.getName() !== 'lod'), nLod = nodi.find(n => n.getName() === 'lod') || null;
function leggiMaglia(nodo) {
  const p = nodo.getMesh().listPrimitives()[0], P = Float32Array.from(p.getAttribute('POSITION').getArray());
  const ind = p.getIndices();
  return {
    P, U: Float32Array.from(p.getAttribute('TEXCOORD_0').getArray()),
    I: ind ? Uint32Array.from(ind.getArray()) : Uint32Array.from({ length: P.length / 3 }, (_, i) => i),
    M: new THREE.Matrix4().fromArray(nodo.getWorldMatrix()), nome: nodo.getName(),
  };
}
// una scena come la dà GLTFLoader, per prepara(): Mesh con la geometria del file e un materiale-segnaposto con la mappa
// (serve solo a far copiare le UV)
function scena(maglie) {
  const radice = new THREE.Group();
  for (const m of maglie) {
    const geo = new THREE.BufferGeometry();
    geo.setAttribute('position', new THREE.BufferAttribute(m.P, 3));
    geo.setAttribute('uv', new THREE.BufferAttribute(m.U, 2));
    geo.setIndex(new THREE.BufferAttribute(m.I, 1));
    const mesh = new THREE.Mesh(geo, { map: {} });
    mesh.name = m.nome; mesh.matrixAutoUpdate = false; mesh.matrix.copy(m.M);
    radice.add(mesh);
  }
  return { scene: radice };
}
const vecchie = [leggiMaglia(nVicino), ...(nLod ? [leggiMaglia(nLod)] : [])];
const g0 = preparaModello(scena(vecchie), conf);
const posa = g0.userData.posa;
{
  // la posa deve portare il file esattamente sul modello del gioco: si confrontano i riquadri
  const b = new THREE.Box3(), v = v3(), M = new THREE.Matrix4().multiplyMatrices(posa, vecchie[0].M), P = vecchie[0].P;
  for (let i = 0; i < P.length; i += 3) b.expandByPoint(v.fromArray(P, i).applyMatrix4(M));
  const scarto = Math.max(b.min.distanceTo(g0.boundingBox.min), b.max.distanceTo(g0.boundingBox.max));
  if (scarto > 1e-3) { console.error(`la posa non torna (scarto ${scarto} m): prepara() è cambiata?`); process.exit(1); }
}
console.log(`${nome}: modello leggero ${vecchie[0].I.length / 3} triangoli, copia da lontano ${nLod ? vecchie[1].I.length / 3 : 'nessuna'}`);

// ======================= il modello pesante, portato nello spazio del gioco con la stessa posa =======================
const docA = await io.read(pesante);
await docA.transform(dequantize());
const nodiA = docA.getRoot().listNodes().filter(n => n.getMesh());
if (nodiA.length !== 1 || nodiA[0].getMesh().listPrimitives().length !== 1) {
  console.error('il modello pesante deve avere una maglia sola (quelli di Meshy sono così)');
  process.exit(1);
}
const primA = nodiA[0].getMesh().listPrimitives()[0];
const matA = new THREE.Matrix4().fromArray(nodiA[0].getWorldMatrix()).premultiply(posa);
const nMatA = new THREE.Matrix3().getNormalMatrix(matA);
const PA = Float32Array.from(primA.getAttribute('POSITION').getArray());
const NA = Float32Array.from(primA.getAttribute('NORMAL').getArray());
const UA = Float32Array.from(primA.getAttribute('TEXCOORD_0').getArray());
const IA = primA.getIndices() ? Uint32Array.from(primA.getIndices().getArray()) : Uint32Array.from({ length: PA.length / 3 }, (_, i) => i);
{
  const v = v3();
  for (let i = 0; i < PA.length; i += 3) { v.fromArray(PA, i).applyMatrix4(matA).toArray(PA, i); v.fromArray(NA, i).applyMatrix3(nMatA).normalize().toArray(NA, i); }
}
// le texture di Meshy, decodificate (il colore a 4096: basta per un'immagine da 1024)
async function decodifica(tex, lato) {
  if (!tex) return null;
  let s = sharp(Buffer.from(tex.getImage()), { limitInputPixels: false }).removeAlpha();
  if (lato) s = s.resize(lato, lato, { fit: 'fill' });
  const { data, info } = await s.raw().toBuffer({ resolveWithObject: true });
  return { data, w: info.width, h: info.height };
}
const matMeshy = primA.getMaterial();
const normaliA = await decodifica(matMeshy?.getNormalTexture(), 0);
const coloreA = await decodifica(matMeshy?.getBaseColorTexture(), 4096);
const matLeggero = nVicino.getMesh().listPrimitives()[0].getMaterial();
const texMR = matLeggero?.getMetallicRoughnessTexture() || null;
const mrA = texMR ? await decodifica(matMeshy?.getMetallicRoughnessTexture(), 2048) : null;
if (texMR && !mrA) { console.log('il pesante non ha metallo/ruvidità: sul leggero si toglie la texture'); matLeggero.setMetallicRoughnessTexture(null); }
if (!coloreA) { console.error('il modello pesante non ha la texture del colore'); process.exit(1); }
console.log(`modello pesante ${IA.length / 3} triangoli, normali ${normaliA ? `${normaliA.w}×${normaliA.h}` : 'nessuna texture'}`);

// per i raggi e i punti più vicini
const geoBVH = new T3.BufferGeometry();
geoBVH.setAttribute('position', new T3.BufferAttribute(PA, 3));
geoBVH.setIndex(new T3.BufferAttribute(IA, 1));
const bvh = new MeshBVH(geoBVH);
// la normale dei vertici del pesante nel punto `punto` del triangolo f (bc: le coordinate baricentriche, in uscita)
const normaleAlta = (() => {
  const tri = new T3.Triangle(), a = new T3.Vector3(), b = new T3.Vector3(), c = new T3.Vector3(), nH = new T3.Vector3();
  return (f, punto, bc) => {
    a.fromArray(PA, IA[f * 3] * 3); b.fromArray(PA, IA[f * 3 + 1] * 3); c.fromArray(PA, IA[f * 3 + 2] * 3);
    tri.set(a, b, c).getBarycoord(punto, bc);
    nH.set(0, 0, 0);
    for (let k = 0; k < 3; k++) { const i = IA[f * 3 + k] * 3; nH.x += NA[i] * bc.getComponent(k); nH.y += NA[i + 1] * bc.getComponent(k); nH.z += NA[i + 2] * bc.getComponent(k); }
    return nH;
  };
})();

// ======================= 1. FORMA: vertici saldati, triangoli girati rimessi dritti =======================
// saldati dove la posizione è la stessa (le copie stavano sulle cuciture dell'UV di Meshy); via i triangoli schiacciati
// e quelli ripetuti (stessi tre vertici: con DoubleSide ne basta uno)
function salda(m) {
  const chiavi = new Map(), rif = new Uint32Array(m.P.length / 3), P = [];
  for (let i = 0; i < rif.length; i++) {
    const k = `${m.P[i * 3]},${m.P[i * 3 + 1]},${m.P[i * 3 + 2]}`;
    let j = chiavi.get(k);
    if (j === undefined) { j = P.length / 3; chiavi.set(k, j); P.push(m.P[i * 3], m.P[i * 3 + 1], m.P[i * 3 + 2]); }
    rif[i] = j;
  }
  const I = [], visti = new Set();
  let doppi = 0;
  for (let f = 0; f < m.I.length; f += 3) {
    const a = rif[m.I[f]], b = rif[m.I[f + 1]], c = rif[m.I[f + 2]];
    if (a === b || b === c || a === c) continue;
    const k = [a, b, c].sort((x, y) => x - y).join(',');
    if (visti.has(k)) { doppi++; continue; }
    visti.add(k);
    I.push(a, b, c);
  }
  return { ...m, P: Float32Array.from(P), I: Uint32Array.from(I), vertiPrima: rif.length, doppi };
}
// Prima del resto, il verso come lo rifà Blender (Ricalcola fuori): attraverso ogni spigolo fra due triangoli il verso
// passa dall'uno all'altro (sullo spigolo i due vanno in direzioni opposte); ogni pezzo così collegato poi guarda fuori
// se la sua area, pesata, va con la superficie del modello pesante lì vicino, altrimenti si gira tutto. Un triangolo
// isolato (solo spigoli aperti o di più di due triangoli) resta com'è: lo guarda guarda().
function orienta(m, lontano) {
  const nF = m.I.length / 3, spigoli = new Map();
  for (let t = 0; t < nF; t++) for (let k = 0; k < 3; k++) {
    const a = m.I[t * 3 + k], b = m.I[t * 3 + (k + 1) % 3], key = a < b ? a * 1e7 + b : b * 1e7 + a;
    const l = spigoli.get(key);
    if (l) l.push(t, a < b ? 1 : 0); else spigoli.set(key, [t, a < b ? 1 : 0]);
  }
  const vicini = Array.from({ length: nF }, () => []);
  for (const l of spigoli.values()) {
    if (l.length !== 4) continue;
    const stesso = l[1] === l[3] ? 1 : 0;   // stessa direzione sullo spigolo: uno dei due va girato
    vicini[l[0]].push(l[2], stesso); vicini[l[2]].push(l[0], stesso);
  }
  const giro = new Uint8Array(nF), pezzo = new Int32Array(nF).fill(-1), pezzi = [];
  for (let s = 0; s < nF; s++) {
    if (pezzo[s] >= 0) continue;
    const lista = [s]; pezzo[s] = pezzi.length;
    for (let q = 0; q < lista.length; q++) {
      const t = lista[q], v = vicini[t];
      for (let j = 0; j < v.length; j += 2) {
        const u = v[j];
        if (pezzo[u] >= 0) continue;
        pezzo[u] = pezzi.length; giro[u] = giro[t] ^ v[j + 1]; lista.push(u);
      }
    }
    pezzi.push(lista);
  }
  const MG = new THREE.Matrix4().multiplyMatrices(posa, m.M);
  const a = v3(), b = v3(), c = v3(), nf = v3(), cen = new T3.Vector3(), bc = new T3.Vector3();
  let rovesciati = 0;
  for (const lista of pezzi) {
    if (lista.length < 2) continue;
    let voto = 0;
    for (const t of lista) {
      a.fromArray(m.P, m.I[t * 3] * 3).applyMatrix4(MG); b.fromArray(m.P, m.I[t * 3 + 1] * 3).applyMatrix4(MG); c.fromArray(m.P, m.I[t * 3 + 2] * 3).applyMatrix4(MG);
      cen.set((a.x + b.x + c.x) / 3, (a.y + b.y + c.y) / 3, (a.z + b.z + c.z) / 3);
      nf.subVectors(b, a).cross(c.sub(a));
      const vicino = bvh.closestPointToPoint(cen, {}, 0, lontano);
      if (!vicino) continue;
      const nH = normaleAlta(vicino.faceIndex, vicino.point, bc);
      voto += (nH.x * nf.x + nH.y * nf.y + nH.z * nf.z) * (giro[t] ? -1 : 1);
    }
    if (voto < 0) for (const t of lista) giro[t] ^= 1;
  }
  for (let t = 0; t < nF; t++) {
    if (pezzi[pezzo[t]].length < 2 || !giro[t]) continue;
    const x = m.I[t * 3 + 1]; m.I[t * 3 + 1] = m.I[t * 3 + 2]; m.I[t * 3 + 2] = x;
    rovesciati++;
  }
  return { pezzi: pezzi.filter(l => l.length > 1).length, soli: pezzi.filter(l => l.length === 1).length, rovesciati };
}
// Poi ogni triangolo si gira verso la parte da cui si vede: con DoubleSide three lo disegna anche dal dietro, ma con la
// normale rovesciata (scuro). Dal centro si tirano raggi su tutte e due le facce (48 per parte, sempre gli stessi) contro
// il modello stesso: la faccia davanti deve essere quella da cui più raggi escono all'aperto. Prende le pieghe della
// riduzione (triangoli ripiegati sotto i vicini) e le «pinne» ritte alla radice delle ali, che il verso dei vicini non
// vede. Chi sta dentro (nessun raggio esce) resta com'è.
const SEMISFERA = (() => {
  const n = 48, d = [];
  for (let i = 0; i < n; i++) { const z = (i + 0.5) / n, r = Math.sqrt(1 - z * z), a = i * 2.399963; d.push([r * Math.cos(a), r * Math.sin(a), z]); }
  return d;
})();
function guarda(m) {
  const MG = new THREE.Matrix4().multiplyMatrices(posa, m.M), P = new Float32Array(m.P.length), v = v3();
  for (let i = 0; i < P.length; i += 3) v.fromArray(m.P, i).applyMatrix4(MG).toArray(P, i);
  const geo = new T3.BufferGeometry();
  geo.setAttribute('position', new T3.BufferAttribute(P, 3));
  geo.setIndex(new T3.BufferAttribute(m.I, 1));
  const sua = new MeshBVH(geo), eps = conf.misura * 1e-4, n = SEMISFERA.length;
  const a = new T3.Vector3(), b = new T3.Vector3(), c = new T3.Vector3(), nf = new T3.Vector3(), t1 = new T3.Vector3(), t2 = new T3.Vector3();
  const raggio = new T3.Ray();
  const escono = verso => {
    let k = 0;
    for (const [x, y, z] of SEMISFERA) {
      raggio.direction.set(0, 0, 0).addScaledVector(t1, x).addScaledVector(t2, y).addScaledVector(nf, z * verso);
      raggio.origin.copy(c).addScaledVector(nf, eps * verso);
      if (!sua.raycastFirst(raggio, T3.DoubleSide)) k++;
    }
    return k;
  };
  let girati = 0;
  for (let f = 0; f < m.I.length; f += 3) {
    a.fromArray(P, m.I[f] * 3); b.fromArray(P, m.I[f + 1] * 3); c.fromArray(P, m.I[f + 2] * 3);
    nf.subVectors(b, a).cross(t1.subVectors(c, a));
    if (nf.lengthSq() < 1e-20) continue;
    nf.normalize();
    c.add(a).add(b).divideScalar(3);
    t1.set(Math.abs(nf.x) < 0.9 ? 1 : 0, Math.abs(nf.x) < 0.9 ? 0 : 1, 0).cross(nf).normalize();
    t2.crossVectors(nf, t1);
    const davanti = escono(1), dietro = escono(-1);
    if (dietro >= n * 0.2 && dietro - davanti >= n * 0.15) {
      const x = m.I[f + 1]; m.I[f + 1] = m.I[f + 2]; m.I[f + 2] = x;
      girati++;
    }
  }
  return girati;
}
// per le prove: spigoli aperti (un triangolo solo), spigoli di più di due triangoli, spigoli fra due triangoli girati in
// versi diversi, e triangoli che guardano dalla parte opposta della superficie pesante lì vicino
function esamina(m, lontano) {
  const spigoli = new Map();
  for (let f = 0; f < m.I.length; f += 3) for (let k = 0; k < 3; k++) {
    const a = m.I[f + k], b = m.I[f + (k + 1) % 3], key = a < b ? a * 1e7 + b : b * 1e7 + a;
    const l = spigoli.get(key); if (l) l.push(a < b ? 1 : -1); else spigoli.set(key, [a < b ? 1 : -1]);
  }
  let aperti = 0, multipli = 0, incoerenti = 0;
  for (const l of spigoli.values()) {
    if (l.length === 1) aperti++; else if (l.length > 2) multipli++; else if (l[0] === l[1]) incoerenti++;
  }
  const MG = new THREE.Matrix4().multiplyMatrices(posa, m.M), NG = new THREE.Matrix3().getNormalMatrix(MG);
  const a = v3(), b = v3(), c = v3(), nf = v3(), cen = new T3.Vector3(), bc = new T3.Vector3();
  let contro = 0, controArea = 0, area = 0;
  const lista = [];
  for (let f = 0; f < m.I.length; f += 3) {
    a.fromArray(m.P, m.I[f] * 3).applyMatrix4(MG); b.fromArray(m.P, m.I[f + 1] * 3).applyMatrix4(MG); c.fromArray(m.P, m.I[f + 2] * 3).applyMatrix4(MG);
    cen.set((a.x + b.x + c.x) / 3, (a.y + b.y + c.y) / 3, (a.z + b.z + c.z) / 3);
    nf.subVectors(b, a).cross(c.clone().sub(a));
    const ar = nf.length() / 2; area += ar;
    const vicino = bvh.closestPointToPoint(cen, {}, 0, lontano);
    if (!vicino) continue;
    const nH = normaleAlta(vicino.faceIndex, vicino.point, bc);
    if (nH.dot(nf) < 0) { contro++; controArea += ar; lista.push([f / 3, cen.x.toFixed(2), cen.y.toFixed(2), cen.z.toFixed(2), ar.toExponential(1)]); }
  }
  // contro le normali lisce dei loro vertici: con DoubleSide escono scuri
  const nv = new Float32Array(m.P.length), scuri = [];
  for (let f = 0; f < m.I.length; f += 3) {
    a.fromArray(m.P, m.I[f] * 3); b.fromArray(m.P, m.I[f + 1] * 3); c.fromArray(m.P, m.I[f + 2] * 3);
    nf.subVectors(b, a).cross(c.sub(a));
    for (let k = 0; k < 3; k++) { const i = m.I[f + k] * 3; nv[i] += nf.x; nv[i + 1] += nf.y; nv[i + 2] += nf.z; }
  }
  for (let f = 0; f < m.I.length; f += 3) {
    a.fromArray(m.P, m.I[f] * 3); b.fromArray(m.P, m.I[f + 1] * 3); c.fromArray(m.P, m.I[f + 2] * 3);
    nf.subVectors(b, a).cross(c.clone().sub(a));
    let s = 0;
    for (let k = 0; k < 3; k++) { const i = m.I[f + k] * 3; s += (nv[i] * nf.x + nv[i + 1] * nf.y + nv[i + 2] * nf.z) / (Math.hypot(nv[i], nv[i + 1], nv[i + 2]) || 1); }
    if (s < 0) { a.add(b).add(c).divideScalar(3).applyMatrix4(MG); scuri.push([f / 3, a.x.toFixed(2), a.y.toFixed(2), a.z.toFixed(2), (nf.length() / 2).toExponential(1)]); }
  }
  console.log(`  ${m.nome || 'modello'}: contro le normali dei loro vertici ${scuri.length} triangoli`);
  if (process.env.ELENCO) for (const r of scuri) console.log('    scuro ' + r.join(' '));
  console.log(`  ${m.nome || 'modello'}: spigoli aperti ${aperti}, di più di due triangoli ${multipli}, fra versi diversi ${incoerenti}; contro il pesante ${contro} triangoli (${(controArea / area * 100).toFixed(2)}% dell'area)`);
  if (process.env.ELENCO) for (const r of lista.slice(0, 60)) console.log('    ' + r.join(' '));
}
const forme = vecchie.map(salda);
forme.forEach((m, k) => {
  if (process.env.ESAMINA) esamina(m, k ? LONTANO_LOD : LONTANO);
  const o = process.env.SENZA_ORIENTA ? { pezzi: 0, soli: 0, rovesciati: 0 } : orienta(m, k ? LONTANO_LOD : LONTANO);
  console.log(`verso ${m.nome || 'modello'}: ${o.pezzi} pezzi collegati (+${o.soli} triangoli isolati), ${o.rovesciati} triangoli rigirati`);
  const girati = guarda(m);
  console.log(`forma ${m.nome || 'modello'}: vertici ${m.vertiPrima} → ${m.P.length / 3} saldati, ${m.I.length / 3} triangoli (${m.doppi} ripetuti tolti), ${girati} girati al contrario rimessi dritti`);
  if (process.env.ESAMINA) esamina(m, k ? LONTANO_LOD : LONTANO);
});

// ======================= 2. UV nuove con xatlas =======================
const xatlas = await creaXAtlas();
const atlas = xatlas.createAtlas();
for (const [k, m] of forme.entries()) {
  const err = atlas.addMesh({ positions: k ? m.P.map(x => x * LOD_SCALA) : m.P, indices: m.I });
  if (err !== 0) throw new Error('xatlas: ' + xatlas.addMeshErrorString(err));
}
atlas.generate({ maxIterations: 2 }, { resolution: LATO, padding: 4, texelsPerUnit: 0, bilinear: true, rotateCharts: true });
if (atlas.atlasCount !== 1) throw new Error(`xatlas ha fatto ${atlas.atlasCount} immagini invece di una`);
const W = atlas.width, H = atlas.height;
const nuove = forme.map((m, k) => {
  const am = atlas.getMesh(k), n = am.vertexCount, P = new Float32Array(n * 3), U = new Float32Array(n * 2);
  for (let i = 0; i < n; i++) {
    const v = am.vertices[i];
    P.set(m.P.subarray(v.xref * 3, v.xref * 3 + 3), i * 3);
    U[i * 2] = v.uv[0] / W; U[i * 2 + 1] = v.uv[1] / H;
  }
  return { nome: m.nome, M: m.M, P, U, I: Uint32Array.from(am.indices), isole: am.chartCount };
});
if (process.env.ESAMINA) nuove.forEach((m, k) => {
  // xatlas tiene i triangoli nello stesso ordine: il verso deve essere lo stesso di prima
  const f0 = forme[k], a = v3(), b = v3(), c = v3(), n0 = v3(), n1 = v3();
  let diversi = 0;
  for (let f = 0; f < m.I.length; f += 3) {
    a.fromArray(f0.P, f0.I[f] * 3); b.fromArray(f0.P, f0.I[f + 1] * 3); c.fromArray(f0.P, f0.I[f + 2] * 3);
    n0.subVectors(b, a).cross(c.sub(a));
    a.fromArray(m.P, m.I[f] * 3); b.fromArray(m.P, m.I[f + 1] * 3); c.fromArray(m.P, m.I[f + 2] * 3);
    n1.subVectors(b, a).cross(c.sub(a));
    if (n0.dot(n1) <= 0) diversi++;
  }
  console.log(`  dopo xatlas ${m.nome || 'modello'}: ${m.I.length / 3} triangoli (prima ${f0.I.length / 3}), ${diversi} con il verso cambiato`);
});
console.log(`UV: ${W}×${H}, isole ${nuove.map(m => m.isole).join(' + ')}, vertici ${nuove.map(m => m.P.length / 3).join(' + ')}, uso ${(atlas.getUtilization(0) * 100).toFixed(0)}%`);
atlas.destroy();
if (process.env.SOLO_FORMA) process.exit(0);

// il modello nuovo, come lo prepara il gioco (con le sue normali): è su questo che si cuoce
const g = preparaModello(scena(nuove), conf), gLod = g.userData.lod || null;
{
  const d = Math.max(...g.userData.posa.elements.map((x, i) => Math.abs(x - posa.elements[i])));
  if (d > 1e-4) { console.error(`la posa del modello nuovo è diversa (${d}): il pesante non starebbe al suo posto`); process.exit(1); }
}

// ======================= 3. COTTURA =======================
// la base di three senza tangenti: getTangentFrame (normalmap_pars_fragment) sulla faccia davanti si riduce a
// T = N × (∇u × Nf), B = N × (∇v × Nf), N, con N la normale interpolata, Nf quella del triangolo (dal verso dei vertici),
// ∇u e ∇v il gradiente delle UV sul triangolo; T e B divisi per la più lunga delle due. Sulla faccia dietro (DoubleSide)
// la base è tutta girata.
function gradienti(p0, p1, p2, t0, t1, t2, g, h, nf) {
  const e1 = v3().subVectors(p1, p0), e2 = v3().subVectors(p2, p0);
  nf.crossVectors(e1, e2);
  const A = nf.lengthSq();
  if (A < 1e-20) return false;
  const a = v3().crossVectors(e2, nf), b = v3().crossVectors(nf, e1);
  const du1 = t1.x - t0.x, du2 = t2.x - t0.x, dv1 = t1.y - t0.y, dv2 = t2.y - t0.y;
  g.copy(a).multiplyScalar(du1).addScaledVector(b, du2).divideScalar(A);
  h.copy(a).multiplyScalar(dv1).addScaledVector(b, dv2).divideScalar(A);
  nf.divideScalar(Math.sqrt(A));
  return true;
}
const _q = v3();
function cornice(N, g, h, nf, T, B) {
  T.crossVectors(N, _q.crossVectors(g, nf));
  B.crossVectors(N, _q.crossVectors(h, nf));
  const d = Math.max(T.lengthSq(), B.lengthSq());
  if (d < 1e-30) return false;
  const s = 1 / Math.sqrt(d);
  T.multiplyScalar(s); B.multiplyScalar(s);
  return true;
}

// una texture decodificata, bilineare, nei punti (u, v) di Meshy: valori da 0 a 255
function leggi(img, u, v, out) {
  const { data, w, h } = img;
  const x = u * w - 0.5, y = v * h - 0.5;
  const x0 = Math.floor(x), y0 = Math.floor(y), fx = x - x0, fy = y - y0;
  const px = (i, j) => ((Math.min(h - 1, Math.max(0, j)) * w) + Math.min(w - 1, Math.max(0, i))) * 3;
  const a = px(x0, y0), b = px(x0 + 1, y0), c = px(x0, y0 + 1), d = px(x0 + 1, y0 + 1);
  for (let k = 0; k < 3; k++) out[k] = (data[a + k] * (1 - fx) + data[b + k] * fx) * (1 - fy) + (data[c + k] * (1 - fx) + data[d + k] * fx) * fy;
}

// il modello pesante in un punto: triangolo f, coordinate b0 b1 b2 → normale vera (3) e colore (3, da 0 a 255) in out
const alto = (() => {
  const p = [v3(), v3(), v3()], n = [v3(), v3(), v3()], t = [new THREE.Vector2(), new THREE.Vector2(), new THREE.Vector2()];
  const g = v3(), h = v3(), nf = v3(), N = v3(), T = v3(), B = v3(), m = [0, 0, 0], r = v3();
  let ultimo = -1, valido = false;
  const carica = f => {
    if (f === ultimo) return valido;
    ultimo = f;
    for (let k = 0; k < 3; k++) {
      const i = IA[f * 3 + k];
      p[k].fromArray(PA, i * 3); n[k].fromArray(NA, i * 3); t[k].fromArray(UA, i * 2);
    }
    // la base per leggere la texture di normali di Meshy, con le UV di Meshy (è lì che vive la sua texture)
    valido = gradienti(p[0], p[1], p[2], t[0], t[1], t[2], g, h, nf);
    // il davanti è il lato delle normali del file (se il verso dei vertici è girato, si gira la faccia)
    if (valido && nf.dot(r.copy(n[0]).add(n[1]).add(n[2])) < 0) nf.negate();
    return valido;
  };
  return (f, b0, b1, b2, out) => {
    if (!carica(f)) return false;
    N.copy(n[0]).multiplyScalar(b0).addScaledVector(n[1], b1).addScaledVector(n[2], b2).normalize();
    const u = t[0].x * b0 + t[1].x * b1 + t[2].x * b2, v = t[0].y * b0 + t[1].y * b1 + t[2].y * b2;
    r.copy(N);
    if (normaliA && cornice(N, g, h, nf, T, B)) {
      leggi(normaliA, u, v, m);
      // da 0..255 a −1..1, il verde girato come fa GLTFLoader (in glTF va verso l'alto dell'immagine, le v che calano)
      r.copy(T).multiplyScalar(m[0] / 127.5 - 1).addScaledVector(B, 1 - m[1] / 127.5).addScaledVector(N, m[2] / 127.5 - 1).normalize();
    }
    out[0] = r.x; out[1] = r.y; out[2] = r.z;
    leggi(coloreA, u, v, m);
    out[3] = m[0]; out[4] = m[1]; out[5] = m[2];
    if (mrA) { leggi(mrA, u, v, m); out[6] = m[0]; out[7] = m[1]; out[8] = m[2]; }
    return true;
  };
})();

// dal punto p del modello leggero, con la sua normale N: il raggio parte da fuori (p + N·lontano) e torna indietro;
// vince la superficie pesante girata come il leggero più vicina a p. Se il raggio non trova niente (bordi sottili,
// punte), il punto più vicino girato dalla stessa parte. 1 raggio, 2 punto più vicino, 0 niente
const perRaggio = (() => {
  const raggio = new T3.Ray(), bc = new T3.Vector3(), pp = new T3.Vector3(), trovato = {};
  return (p, N, lontano, out) => {
    raggio.origin.set(p.x + N.x * lontano, p.y + N.y * lontano, p.z + N.z * lontano);
    raggio.direction.set(-N.x, -N.y, -N.z);
    let meglio = null, dMeglio = Infinity;
    for (const x of bvh.raycast(raggio, T3.DoubleSide, 0, lontano * 2)) {
      const d = Math.abs(x.distance - lontano);
      if (d >= dMeglio) continue;
      if (normaleAlta(x.faceIndex, x.point, bc).dot(raggio.direction) > 0) continue;
      meglio = x; dMeglio = d;
    }
    if (meglio) {
      normaleAlta(meglio.faceIndex, meglio.point, bc);
      return alto(meglio.faceIndex, bc.x, bc.y, bc.z, out) ? 1 : 0;
    }
    // (se non trova niente torna null e lascia `trovato` com'era: si guarda il valore restituito)
    // Il punto più vicino va bene anche un po' girato rispetto al leggero: è il caso delle «pinne» che la riduzione
    // lascia ritte dove l'ala entra nella fusoliera (la superficie vera lì è l'ala, di piatto). Girato del tutto no:
    // sarebbe l'altra faccia di un foglio sottile (il dorso dell'ala sotto un punto del ventre)
    const vicino = bvh.closestPointToPoint(pp.set(p.x, p.y, p.z), trovato, 0, lontano);
    if (vicino && normaleAlta(vicino.faceIndex, vicino.point, bc).dot(raggio.direction) < 0.7) {
      return alto(vicino.faceIndex, bc.x, bc.y, bc.z, out) ? 2 : 0;
    }
    return 0;
  };
})();

// ogni punto dell'immagine (centro del pixel) dentro un triangolo in UV: f(q, b0, b1, b2)
function rasterizza(t0, t1, t2, f) {
  const x0 = t0.x * CUOCI, y0 = t0.y * CUOCI, x1 = t1.x * CUOCI, y1 = t1.y * CUOCI, x2 = t2.x * CUOCI, y2 = t2.y * CUOCI;
  const area = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0);
  if (Math.abs(area) < 1e-12) return;
  const minX = Math.max(0, Math.floor(Math.min(x0, x1, x2))), maxX = Math.min(CUOCI - 1, Math.ceil(Math.max(x0, x1, x2)));
  const minY = Math.max(0, Math.floor(Math.min(y0, y1, y2))), maxY = Math.min(CUOCI - 1, Math.ceil(Math.max(y0, y1, y2)));
  const E = -1e-4;
  for (let j = minY; j <= maxY; j++) {
    const py = j + 0.5;
    for (let i = minX; i <= maxX; i++) {
      const px = i + 0.5;
      const b0 = ((x1 - px) * (y2 - py) - (x2 - px) * (y1 - py)) / area;
      const b1 = ((x2 - px) * (y0 - py) - (x0 - px) * (y2 - py)) / area;
      const b2 = 1 - b0 - b1;
      if (b0 < E || b1 < E || b2 < E) continue;
      f(j * CUOCI + i, b0, b1, b2);
    }
  }
}

const NP = CUOCI * CUOCI;
const normali = new Float32Array(NP * 3), colori = new Float32Array(NP * 3);
const fatta = new Uint8Array(NP), colorata = new Uint8Array(NP);
const mr = mrA ? new Float32Array(NP * 3) : null, mrFatta = mrA ? new Uint8Array(NP) : null;
function cuoci(geo, lontano, conNormali) {
  const P = geo.attributes.position, Nb = geo.attributes.normal, U = geo.attributes.uv, I = geo.index;
  const p = [v3(), v3(), v3()], n = [v3(), v3(), v3()], t = [new THREE.Vector2(), new THREE.Vector2(), new THREE.Vector2()];
  const gu = v3(), gv = v3(), nf = v3(), N = v3(), T = v3(), B = v3(), w = v3(), pq = v3(), M = new THREE.Matrix3();
  const qui = new Float32Array(9), conta = { punti: 0, raggio: 0, vicino: 0, niente: 0, dietro: 0, storte: 0 };
  const quanti = (I ? I.count : P.count) / 3;
  for (let f = 0; f < quanti; f++) {
    for (let k = 0; k < 3; k++) {
      const i = I ? I.getX(f * 3 + k) : f * 3 + k;
      p[k].fromBufferAttribute(P, i); n[k].fromBufferAttribute(Nb, i); t[k].fromBufferAttribute(U, i);
    }
    if (!gradienti(p[0], p[1], p[2], t[0], t[1], t[2], gu, gv, nf)) continue;
    rasterizza(t[0], t[1], t[2], (q, b0, b1, b2) => {
      conta.punti++;
      N.copy(n[0]).multiplyScalar(b0).addScaledVector(n[1], b1).addScaledVector(n[2], b2).normalize();
      pq.copy(p[0]).multiplyScalar(b0).addScaledVector(p[1], b1).addScaledVector(p[2], b2);
      const r = perRaggio(pq, N, lontano, qui);
      conta[['niente', 'raggio', 'vicino'][r]]++;
      if (r) {
        colori.set(FONTE ? FONTE[r] : qui.subarray(3, 6), q * 3); colorata[q] = 1;
        if (mr && conNormali) { mr.set(qui.subarray(6, 9), q * 3); mrFatta[q] = 1; }
      } else if (FONTE) {
        colori.set(FONTE[0], q * 3); colorata[q] = 1;
      }
      if (!conNormali) return;
      let x = 0, y = 0, z = 1;
      if (r && cornice(N, gu, gv, nf, T, B)) {
        w.set(qui[0], qui[1], qui[2]);
        // la normale vera può andare contro la faccia (z < 0 nella base): sulle pinne è giusto così, la luce le vede
        // come la superficie che coprono
        if (w.dot(nf) < 0) conta.dietro++;
        M.set(T.x, B.x, N.x, T.y, B.y, N.y, T.z, B.z, N.z);
        if (Math.abs(M.determinant()) > 1e-6) {
          w.applyMatrix3(M.invert()).normalize();
          x = w.x; y = w.y; z = w.z;
          if (z < 0.2) conta.storte++;
        }
      }
      normali[q * 3] = x; normali[q * 3 + 1] = y; normali[q * 3 + 2] = z;
      fatta[q] = 1;
    });
  }
  const cento = k => `${(100 * conta[k] / Math.max(1, conta.punti)).toFixed(1)}%`;
  console.log(`  ${conta.punti} punti: dal raggio ${cento('raggio')}, dal punto più vicino ${cento('vicino')}, senza niente ${cento('niente')}`
    + (conNormali ? `; normali contro la faccia ${cento('dietro')}, molto storte (z < 0,2) ${cento('storte')}` : ''));
}
console.log('cottura del modello vicino (colore e normali):');
cuoci(g, LONTANO, true);
if (gLod) { console.log('cottura della copia da lontano (colore):'); cuoci(gLod, LONTANO_LOD, false); }

// ======================= 4. USCITA =======================
// bordi allargati (i filtri e le mipmap non pescano il fondo), il resto del fondo col colore medio; poi da CUOCI a LATO
function allarga(val, piena, giri) {
  for (let giro = 0; giro < giri; giro++) {
    const nuovi = [];
    for (let j = 0; j < CUOCI; j++) for (let i = 0; i < CUOCI; i++) {
      const q = j * CUOCI + i;
      if (piena[q]) continue;
      let sx = 0, sy = 0, sz = 0, c = 0;
      for (const [di, dj] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
        const ii = i + di, jj = j + dj;
        if (ii < 0 || jj < 0 || ii >= CUOCI || jj >= CUOCI) continue;
        const r = jj * CUOCI + ii;
        if (!piena[r]) continue;
        sx += val[r * 3]; sy += val[r * 3 + 1]; sz += val[r * 3 + 2]; c++;
      }
      if (c) nuovi.push(q, sx / c, sy / c, sz / c);
    }
    for (let k = 0; k < nuovi.length; k += 4) {
      const q = nuovi[k];
      val[q * 3] = nuovi[k + 1]; val[q * 3 + 1] = nuovi[k + 2]; val[q * 3 + 2] = nuovi[k + 3]; piena[q] = 2;
    }
  }
}
allarga(normali, fatta, 16);
allarga(colori, colorata, 16);
if (mr) allarga(mr, mrFatta, 16);
for (const [val, piena] of [[colori, colorata], ...(mr ? [[mr, mrFatta]] : [])]) {
  const media = [0, 0, 0];
  let c = 0;
  for (let q = 0; q < NP; q++) if (piena[q] === 1) { media[0] += val[q * 3]; media[1] += val[q * 3 + 1]; media[2] += val[q * 3 + 2]; c++; }
  for (let k = 0; k < 3; k++) media[k] /= Math.max(1, c);
  for (let q = 0; q < NP; q++) if (!piena[q]) val.set(media, q * 3);
}
// le normali: media nel pixel grande e di nuovo lunghe 1; glTF vuole il verde verso l'alto dell'immagine (y girata).
// Possono stare più piccole del colore (LATO_N): i rilievi fini si vedono solo da vicino
const pxN = Buffer.alloc(LATO_N * LATO_N * 3), pxC = Buffer.alloc(LATO * LATO * 3);
{
  const passo = CUOCI / LATO_N;
  for (let j = 0; j < LATO_N; j++) for (let i = 0; i < LATO_N; i++) {
    let x = 0, y = 0, z = 0;
    for (let bj = 0; bj < passo; bj++) for (let a = 0; a < passo; a++) {
      const q = (j * passo + bj) * CUOCI + i * passo + a;
      if (fatta[q]) { x += normali[q * 3]; y += normali[q * 3 + 1]; z += normali[q * 3 + 2]; } else z += 1;
    }
    const l = Math.hypot(x, y, z) || 1, o = (j * LATO_N + i) * 3;
    pxN[o] = Math.round((x / l * 0.5 + 0.5) * 255);
    pxN[o + 1] = Math.round((-y / l * 0.5 + 0.5) * 255);
    pxN[o + 2] = Math.round((z / l * 0.5 + 0.5) * 255);
  }
}
{
  const passo = CUOCI / LATO, n2 = passo * passo;
  for (let j = 0; j < LATO; j++) for (let i = 0; i < LATO; i++) {
    let r = 0, gg = 0, b = 0;
    for (let bj = 0; bj < passo; bj++) for (let a = 0; a < passo; a++) {
      const q = (j * passo + bj) * CUOCI + i * passo + a;
      r += colori[q * 3]; gg += colori[q * 3 + 1]; b += colori[q * 3 + 2];
    }
    const o = (j * LATO + i) * 3;
    pxC[o] = Math.round(r / n2); pxC[o + 1] = Math.round(gg / n2); pxC[o + 2] = Math.round(b / n2);
  }
}
// metallo/ruvidità (se c'è): media nel pixel grande, alla misura delle normali
const pxMR = mr ? Buffer.alloc(LATO_N * LATO_N * 3) : null;
if (mr) {
  const passo = CUOCI / LATO_N, n2 = passo * passo;
  for (let j = 0; j < LATO_N; j++) for (let i = 0; i < LATO_N; i++) {
    const o = (j * LATO_N + i) * 3;
    for (let k = 0; k < 3; k++) {
      let t = 0;
      for (let bj = 0; bj < passo; bj++) for (let a = 0; a < passo; a++) t += mr[((j * passo + bj) * CUOCI + i * passo + a) * 3 + k];
      pxMR[o + k] = Math.round(t / n2);
    }
  }
}
const crudo = { raw: { width: LATO, height: LATO, channels: 3 } }, crudoN = { raw: { width: LATO_N, height: LATO_N, channels: 3 } };
const webpN = await sharp(pxN, crudoN).webp({ quality: QN }).toBuffer();
const webpMR = pxMR ? await sharp(pxMR, crudoN).webp({ quality: 85 }).toBuffer() : null;
const jpegC = await sharp(pxC, crudo).jpeg({ quality: 84, mozjpeg: true }).toBuffer();
if (process.env.PNG) {
  await sharp(pxN, crudoN).png().toFile(`${process.env.PNG}-normali.png`);
  await sharp(pxC, crudo).png().toFile(`${process.env.PNG}-colore.png`);
}

// ---- il file: le maglie nuove (posizioni e UV, niente colori dei vertici), l'immagine nuova, le normali sul vicino ----
const radice = doc.getRoot(), buf = radice.listBuffers()[0];
const texCol = radice.listMaterials().map(m => m.getBaseColorTexture()).find(Boolean);
texCol.setImage(new Uint8Array(jpegC)).setMimeType('image/jpeg');
doc.createExtension(EXTTextureWebP).setRequired(true);
const texN = doc.createTexture('normali').setImage(new Uint8Array(webpN)).setMimeType('image/webp');
if (webpMR) texMR.setImage(new Uint8Array(webpMR)).setMimeType('image/webp');
[nVicino, nLod].filter(Boolean).forEach((nodo, k) => {
  // il giocatore: la geometria su cui si è cotto (nello spazio del gioco, con le sue normali), nodo senza spostamenti
  const m = giocatore && k === 0 ? { P: g.attributes.position.array, U: g.attributes.uv.array, I: g.index.array } : nuove[k];
  const p = nodo.getMesh().listPrimitives()[0];
  for (const s of p.listSemantics()) p.setAttribute(s, null);
  p.setAttribute('POSITION', doc.createAccessor().setType('VEC3').setArray(m.P).setBuffer(buf));
  p.setAttribute('TEXCOORD_0', doc.createAccessor().setType('VEC2').setArray(m.U).setBuffer(buf));
  if (giocatore && k === 0) {
    p.setAttribute('NORMAL', doc.createAccessor().setType('VEC3').setArray(g.attributes.normal.array).setBuffer(buf));
    nodo.setTranslation([0, 0, 0]).setRotation([0, 0, 0, 1]).setScale([1, 1, 1]);
  }
  p.setIndices(doc.createAccessor().setType('SCALAR').setArray(m.P.length / 3 > 65535 ? m.I : Uint16Array.from(m.I)).setBuffer(buf));
  if (k === 0) {
    // se il materiale è lo stesso della copia da lontano, il modello vicino ne prende uno suo
    const mat = p.getMaterial(), condiviso = mat.listParents().filter(x => x.propertyType === 'Primitive').length > 1;
    const suo = condiviso ? mat.clone().setName('vicino') : mat;
    suo.setNormalTexture(texN).setNormalScale(1);
    p.setMaterial(suo);
  }
});
await doc.transform(prune(), quantize({ quantizeTexcoord: 14 }));
await io.write(uscita, doc);
const { size } = await fs.stat(uscita);
console.log(`scritto ${uscita}: ${(size / 1024).toFixed(0)} KB (colore JPEG ${(jpegC.length / 1024).toFixed(0)} KB, normali ${LATO_N}×${LATO_N} WebP ${(webpN.length / 1024).toFixed(0)} KB`
  + (webpMR ? `, metallo/ruvidità ${(webpMR.length / 1024).toFixed(0)} KB)` : ')'));
