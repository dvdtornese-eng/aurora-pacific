// Aurora Squadron: Pacific 1942 — l'aereo del giocatore: il P-51D «Lil Abner» fatto da Davide con Meshy (credito
// «Model created with Meshy», CC BY 4.0, in CREDITS.md e nel menu), preparato con strumenti/prepara-p51.mjs: circa
// 20.000 triangoli, texture WebP (colore 2048 px, metallo e rilievi 1024 px), vertici quantizzati; niente compressione
// meshopt perché vorrebbe WebAssembly, che la CSP del sito non permette.
//
// caricaMustang() carica il file una volta sola e restituisce ogni volta un CLONE pronto da mettere in scena: misure vere
// (11,28 m di apertura), muso verso −z, y in alto, origine sull'asse dell'elica a metà lunghezza (come il Wildcat
// provvisorio fatto in codice in scena.js, così le due versioni sono intercambiabili).
//
// Il file di Meshy è un guscio solo, senza pezzi con un nome: quello che si muove o si nasconde lo fa questo file.
//   elica      ogiva rossa e quattro pale nere con le punte gialle, fatte qui (nel file erano ferme e sono state tolte):
//              girano attorno a z. Dentro, `pale` (le sole pale: dal muso si nascondono, l'ogiva resta)
//   tettuccio  quello del file (dipinto, opaco e basso) si toglie; al suo posto grafica/tettuccio.js fa parabrezza e
//              bolla di vetro con il telaio, la cabina e il pilota dentro
//   superfici  alettoni, flap, equilibratori e timone, staccati dal guscio da grafica/superfici.js: si muovono con i
//              comandi (muovi, in pezzi())
//   occhi, attacchi, bocche  dove stanno gli occhi del pilota, le camere delle altre visuali e le canne delle armi
//
// Dalla cabina l'aereo non si disegna (6/12): in basso c'è solo l'immagine del collimatore col suo supporto
// (grafica/cabine.js, la disegna hud.js). Gli occhi stanno a 0,66 m sopra l'asse dell'elica, sopra il muso, come in un
// P-51D vero: da lì partono la camera della visuale COCKPIT e la linea di mira.

import * as THREE from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import { cachePulita } from './cache-vecchia.js';   // (18/12) i modelli aspettano che la memoria vecchia del browser sia pulita
import { creaTettuccio, giraTesta } from './tettuccio.js';
import { caricaPilota, siediPilota } from './pilota-vivo.js';
import { USA } from '../squadre.js';
import { creaSuperfici, collegaSuperfici } from './superfici.js';
import { STRATO_OMBRE } from './ritaglio.js';
import { SCHEDA } from '../aerei/index.js';
import { caricaCarrello, collegaCarrello } from './carrello.js';
import { ridotta } from './riduci.js';

// le misure stanno nella scheda dell'aereo (src/aerei/p51.js, 12/12 W1: registro degli aerei), con le loro spiegazioni
const P51 = SCHEDA.p51;
const FILE = P51.modello.file;
const v3 = ([x, y, z]) => new THREE.Vector3(x, y, z);

const FACCIA = P51.elica.faccia;    // la faccia della cappottatura, dove poggia l'ogiva
const DISCO = P51.elica.disco;      // le pale girano davanti alla base dell'ogiva
const RAGGIO = P51.elica.raggio;    // raggio dell'elica
const OGIVA = P51.elica.ogiva;      // distanza dalla base (verso avanti) → raggio

// dove si attacca la camera nelle visuali da fuori (scena.js, VISTE)
export const ATTACCHI = Object.fromEntries(Object.entries(P51.attacchi).map(([nome, p]) => [nome, v3(p)]));
// gli occhi del pilota nella visuale COCKPIT
export const OCCHI = v3(P51.occhi);
// le canne delle armi dell'ala destra (la sinistra è uguale con x negativa)
const BOCCHE = P51.bocche.map(v3);

let caricamento = null, datiPilota = null;   // datiPilota: il pilota di Meshy (pilota-vivo.js, caricaPilota), o null

// pilota: c'è il pilota di Meshy? (se no, quello fatto col codice)
function prepara(gltf, pilota) {
  const radice = gltf.scene;
  const tutto = new THREE.Group();
  tutto.name = 'Mustang';
  tutto.add(radice);
  tutto.updateMatrixWorld(true);

  let corpo = null;
  radice.traverse(o => { if (o.isMesh && !corpo) corpo = o; });
  // il metallo naturale del Lil Abner riflette il cielo (la mappa d'ambiente la mette scena.js)
  corpo.material.envMapIntensity = 1;
  // (16/12) sul telefono le texture del corpo (colore 2048, metallo e rilievi 1024) si riducono prima della scheda
  { const mt = corpo.material;
    if (mt.map) mt.map = ridotta(mt.map, 'eroe');
    for (const k of ['normalMap', 'roughnessMap', 'metalnessMap']) if (mt[k]) mt[k] = ridotta(mt[k], 'eroeNormali'); }
  corpo.name = 'Corpo';
  inMetri(corpo, tutto);
  tutto.add(sagomaOmbra(corpo, 0.2));   // prima di separare il tettuccio: la sagoma lo comprende
  // (4/12) il tettuccio di vetro con il pilota dentro (grafica/tettuccio.js): toglie dal guscio i triangoli del tettuccio
  tutto.add(creaTettuccio(corpo, pilota));
  // (4/12) alettoni, flap, equilibratori e timone staccati dal guscio, ognuno sul suo perno (grafica/superfici.js)
  tutto.add(creaSuperfici(corpo));

  // ---- l'elica ----
  const elica = new THREE.Group(); elica.name = 'Elica';
  elica.position.set(0, 0, FACCIA);
  const ogiva = new THREE.Mesh(new THREE.LatheGeometry(OGIVA.map(([h, r]) => new THREE.Vector2(r, h)), 28).rotateX(-Math.PI / 2),
    new THREE.MeshStandardMaterial({ color: '#b3191b', roughness: 0.4, metalness: 0.25 }));
  elica.add(ogiva);
  const pale = new THREE.Group(); pale.name = 'Pale';
  pale.position.z = -DISCO;
  const pala = geometriaPala(), nera = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.55, metalness: 0.2 });
  const n = P51.elica.pale;
  for (let k = 0; k < n; k++) { const p = new THREE.Mesh(pala, nera); p.rotation.z = Math.PI / 4 + k * (2 * Math.PI / n); pale.add(p); }
  elica.add(pale);
  tutto.add(elica);
  // dietro l'ogiva la cappottatura del file è aperta (l'ogiva vera era saldata lì) e lascerebbe vedere dentro il
  // guscio: un tappo scuro, che sotto l'ogiva fa da presa d'aria
  const forma = new THREE.Shape();
  forma.absarc(0, 0, 0.46, 0, Math.PI, false);
  forma.absellipse(0, 0, 0.46, 0.66, Math.PI, Math.PI * 2, false);
  const tappo = new THREE.Mesh(new THREE.ShapeGeometry(forma, 16), new THREE.MeshStandardMaterial({ color: '#17191a', roughness: 0.9, metalness: 0.2, side: THREE.DoubleSide }));
  tappo.position.z = FACCIA - 0.005;
  tutto.add(tappo);

  tutto.userData.occhi = OCCHI;
  tutto.userData.attacchi = ATTACCHI;
  tutto.userData.bocche = BOCCHE;
  tutto.userData.raggioElica = RAGGIO;
  if (typeof location !== 'undefined' && location.search.includes('debug')) window.__mustang = tutto;   // per le prove
  return tutto;
}

// (2/12, punto 5 delle tecniche da grande studio) la sagoma per l'ombra: lo stesso guscio con i vertici raccolti in celle
// di `passo` metri (ogni cella diventa un vertice, i triangoli che si schiacciano spariscono), circa 3.500 triangoli
// invece di 20.000. La vede solo la luce (strato delle ombre, grafica/ritaglio.js): quando un punto della mappa delle
// ombre è più grande di 10 cm (aereo non radente) l'ombra fatta dalla sagoma non si distingue da quella del modello,
// e scena.js (aggiornaOmbra) fa fare l'ombra a lei invece che al guscio pieno. L'aereo non riceve ombre, così la
// sagoma non può macchiarlo
export function sagomaOmbra(corpo, passo) {
  const g = corpo.geometry, pos = g.attributes.position, indici = g.index.array, m = corpo.matrixWorld;
  const v = new THREE.Vector3(), celle = new Map(), dove = new Int32Array(pos.count), somma = [];
  for (let i = 0; i < pos.count; i++) {
    // i vertici del file sono quantizzati: si passa dalla matrice del corpo (il gruppo intero sta nell'origine)
    v.fromBufferAttribute(pos, i).applyMatrix4(m);
    const k = Math.round(v.x / passo) + ',' + Math.round(v.y / passo) + ',' + Math.round(v.z / passo);
    let c = celle.get(k);
    if (c === undefined) { c = celle.size; celle.set(k, c); somma.push(0, 0, 0, 0); }
    somma[c * 4] += v.x; somma[c * 4 + 1] += v.y; somma[c * 4 + 2] += v.z; somma[c * 4 + 3]++;
    dove[i] = c;
  }
  // ogni cella al centro dei suoi vertici; i triangoli doppi (sopra e sotto di un'ala sottile) una volta sola
  const p = new Float32Array(celle.size * 3);
  for (let c = 0; c < celle.size; c++) for (let k = 0; k < 3; k++) p[c * 3 + k] = somma[c * 4 + k] / somma[c * 4 + 3];
  const tri = [], visti = new Set();
  for (let t = 0; t < indici.length; t += 3) {
    const a = dove[indici[t]], b = dove[indici[t + 1]], c = dove[indici[t + 2]];
    if (a === b || b === c || a === c) continue;
    const chiave = [a, b, c].sort((x, y) => x - y).join(',');
    if (visti.has(chiave)) continue;
    visti.add(chiave);
    tri.push(a, b, c);
  }
  const geo = new THREE.BufferGeometry();
  geo.setAttribute('position', new THREE.BufferAttribute(p, 3));
  geo.setIndex(tri);
  // a due facce: chiusa o no, la luce trova sempre una faccia; mai disegnata a colori (solo strato delle ombre)
  const sagoma = new THREE.Mesh(geo, new THREE.MeshBasicMaterial({ side: THREE.DoubleSide }));
  sagoma.name = 'SagomaOmbra';
  sagoma.layers.set(STRATO_OMBRE);
  sagoma.castShadow = false;
  return sagoma;
}

// chi fa l'ombra dell'aereo: la sagoma leggera (`leggera` vero) o il guscio pieno col tettuccio. Solo con le ombre accese
export function ombraLeggera(aereo, leggera) {
  const u = aereo.userData;
  if (!u.sagoma) return;
  u.sagoma.castShadow = leggera;
  u.corpo.castShadow = !leggera;
  for (const p of [u.tettuccio, u.mobili]) if (p) p.traverse(o => { if (o.isMesh && !o.userData.senzaOmbra) o.castShadow = !leggera; });
}

// Il file ha i vertici quantizzati (numeri interi, con la scala e lo spostamento nella matrice del nodo). Qui diventano
// metri nel riferimento dell'aereo (Float32) e il corpo passa sotto il gruppo con la matrice identità: così il tettuccio
// e le superfici mobili si tagliano e si muovono con misure vere. Costa poco: circa 12.000 vertici, una volta sola
export function inMetri(corpo, tutto) {
  tutto.updateMatrixWorld(true);
  const m = corpo.matrixWorld, nm = new THREE.Matrix3().getNormalMatrix(m), g = corpo.geometry, ng = new THREE.BufferGeometry();
  const v = new THREE.Vector3();
  for (const [nome, a] of Object.entries(g.attributes)) {
    const k = a.itemSize, arr = new Float32Array(a.count * k);
    for (let i = 0; i < a.count; i++) {
      if (nome === 'position') v.fromBufferAttribute(a, i).applyMatrix4(m).toArray(arr, i * 3);
      else if (nome === 'normal') v.fromBufferAttribute(a, i).applyMatrix3(nm).normalize().toArray(arr, i * 3);
      else for (let c = 0; c < k; c++) arr[i * k + c] = a.getComponent(i, c);
    }
    ng.setAttribute(nome, new THREE.BufferAttribute(arr, k));
  }
  ng.setIndex(Array.from(g.index.array));
  ng.computeBoundingBox(); ng.computeBoundingSphere();
  corpo.geometry = ng;
  corpo.removeFromParent();
  corpo.position.set(0, 0, 0); corpo.quaternion.identity(); corpo.scale.set(1, 1, 1);
  tutto.add(corpo);
  tutto.updateMatrixWorld(true);
}

// una pala vista di fronte (x lungo la corda, y dal mozzo alla punta), spessa 3 cm, svergolata: vicino al mozzo è
// girata di più rispetto al disco, verso la punta quasi piatta. Nera con la punta gialla
export function geometriaPala() {
  const R = [0.2, 0.36, 0.6, 0.9, 1.2, 1.45, 1.51, 1.53, 1.6, 1.66];
  const C = [0.11, 0.2, 0.26, 0.27, 0.26, 0.23, 0.22, 0.21, 0.19, 0.15];
  const s = new THREE.Shape();
  s.moveTo(-C[0] * 0.4, R[0]);
  for (let i = 1; i < R.length; i++) s.lineTo(-C[i] * 0.4, R[i]);          // bordo d'attacco: 40% della corda davanti
  s.quadraticCurveTo(0.01, RAGGIO + 0.03, C[R.length - 1] * 0.6, R[R.length - 1]);   // la punta tonda
  for (let i = R.length - 2; i >= 0; i--) s.lineTo(C[i] * 0.6, R[i]);
  s.closePath();
  const g = new THREE.ExtrudeGeometry(s, { depth: 0.03, bevelEnabled: false, curveSegments: 4 }).translate(0, 0, -0.015);
  const p = g.attributes.position, v = new THREE.Vector3(), colori = new Float32Array(p.count * 3);
  const nero = new THREE.Color('#141414'), giallo = new THREE.Color('#e8b81c');
  for (let i = 0; i < p.count; i++) {
    v.fromBufferAttribute(p, i);
    const a = THREE.MathUtils.lerp(0.95, 0.3, THREE.MathUtils.clamp((v.y - 0.2) / 1.45, 0, 1));   // il passo, in radianti
    const co = Math.cos(a), si = Math.sin(a);
    p.setXYZ(i, v.x * co - v.z * si, v.y, v.x * si + v.z * co);
    const k = v.y > 1.52 ? giallo : nero;
    colori[i * 3] = k.r; colori[i * 3 + 1] = k.g; colori[i * 3 + 2] = k.b;
  }
  g.setAttribute('color', new THREE.BufferAttribute(colori, 3));
  g.computeVertexNormals();
  return g;
}

// collega nel clone i pezzi che si muovono
function pezzi(clone) {
  const u = clone.userData;
  u.elica = clone.getObjectByName('Elica');
  u.pale = clone.getObjectByName('Pale');
  u.tettuccio = clone.getObjectByName('Tettuccio');
  u.corpo = clone.getObjectByName('Corpo');
  u.sagoma = clone.getObjectByName('SagomaOmbra');
  u.mobili = clone.getObjectByName('Superfici');
  u.testa = clone.getObjectByName('TestaPilota');
  // muovi(dt, s, pxm): le superfici seguono i comandi (s, lo stato del volo; null = ferme; pxm i pixel per metro
  // dell'aereo sullo schermo, piccolo = si piegano di più) e il pilota si guarda intorno (pilota-vivo.js)
  const superfici = collegaSuperfici(clone), pilota = siediPilota(clone, datiPilota, USA);
  const carrello = collegaCarrello(clone);
  u.muovi = (dt, s, pxm) => {
    if (superfici) superfici(dt, s, pxm);
    if (carrello) carrello(dt, s);
    if (pilota) pilota(dt, s);
    else if (u.testa && s) giraTesta(u.testa, dt, s.rol || 0, s.wP || 0);
  };
  // clone() copia userData come JSON: tornano oggetti semplici
  u.occhi = new THREE.Vector3().copy(u.occhi);
  u.bocche = u.bocche.map(b => new THREE.Vector3().copy(b));
  u.attacchi = Object.fromEntries(Object.entries(u.attacchi).map(([k, v]) => [k, new THREE.Vector3().copy(v)]));
  return clone;
}

export function caricaMustang() {
  if (!caricamento) {
    caricamento = Promise.all([cachePulita.then(() => new GLTFLoader().loadAsync(FILE)), caricaPilota(), caricaCarrello(P51.carrello)]).then(([g, pilota, gambe]) => {
      datiPilota = pilota;
      const m = prepara(g, pilota);
      if (gambe) m.add(gambe);
      return m;
    });
    caricamento.catch(() => { caricamento = null; });   // se fallisce, la prossima chiamata riprova
  }
  // clone: geometrie e materiali sono condivisi (un solo caricamento in memoria)
  return caricamento.then(m => pezzi(m.clone(true)));
}
