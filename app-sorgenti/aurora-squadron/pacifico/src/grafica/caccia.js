// Aurora Squadron: Pacific 1942 — gli altri aerei del giocatore (6/12): F4U Corsair, P-38 Lightning, P-47 Thunderbolt,
// fatti da Davide con Meshy («Model created with Meshy», in CREDITS.md e nel menu) e preparati con
// strumenti/prepara-caccia.mjs e cuoci-dettagli.mjs: circa 20.000 triangoli, texture cotte dal modello pieno, niente
// carrello, pale ferme tolte. Solo grafica: qui si usa Math liberamente.
//
// caricaCaccia(id) è caricaMustang() (grafica/mustang.js) per loro: carica il file una volta sola e torna ogni volta un
// CLONE con lo stesso riferimento (muso −z, y in alto, origine sull'asse dell'elica a metà lunghezza) e lo stesso
// contratto in userData (scena.js, usaModello), così il gioco li tratta come il P-51D. Differenze:
//   tettuccio  il vetro dipinto del file diventa vetro vero, col telaio, il pilota e la cabina dentro
//              (grafica/tettuccio.js, creaTettuccioDalFile: regola di Davide del 4/12 per ogni aereo del giocatore)
//   eliche     fatte qui (le pale del file erano ferme e sono state tolte; ogive e mozzi restano nel file): le pale del
//              P-51D in scala, tre o quattro; il P-38 ne ha due che girano in versi opposti (`eliche`, `pale` sono liste)
//   superfici  alettoni, flap e timone restano nel guscio, fermi (sul P-51D si muovono, grafica/superfici.js)
//   cabina     dalla visuale COCKPIT l'aereo non si disegna: in basso c'è l'immagine del collimatore di ogni aereo
//              (grafica/cabine.js, la disegna hud.js); qui servono solo gli occhi
// Le misure (metri) sono prese a fette sui file del 6/12 e stanno nelle schede (src/aerei/); se Davide rifà un modello
// vanno rimisurate.

import * as THREE from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import { cachePulita } from './cache-vecchia.js';   // (18/12) i modelli aspettano che la memoria vecchia del browser sia pulita
import { creaTettuccioDalFile, giraTesta } from './tettuccio.js';
import { caricaPilota, siediPilota } from './pilota-vivo.js';
import { USA } from '../squadre.js';
import { inMetri, sagomaOmbra, geometriaPala } from './mustang.js';
import { AEREI_GIOCO } from '../aerei/index.js';
import { caricaCarrello, collegaCarrello } from './carrello.js';

// per ogni aereo (dal 12/12 le misure stanno nella sua scheda, src/aerei/<id>.js, costruttore 'caccia'):
//   file       il modello del giocatore (modello.file)
//   eliche     [x, z] del centro del disco (sull'asse, y = 0), pale, raggio, verso (1 = orario visto da dietro)
//   tettuccio  le misure del vetro (vedi creaTettuccioDalFile)
//   occhi      gli occhi nella visuale COCKPIT: sopra il bordo della cabina e almeno 20 cm sopra il muso, un poco
//              davanti alla testa del pilota (chinato sul collimatore, come nel P-51D)
//   attacchi   le camere delle altre visuali (scena.js, VISTE), messe come sul P-51D rispetto a schiena, ala, muso e coda
//   bocche     il centro delle bocche di due armi dell'ala destra (la sinistra è uguale con x negativa): le canne del P-47
//              sono nel file (sfalsate, misurate sul modello pieno); Corsair e P-38 non le hanno, stanno dove stanno
//              quelle vere (Corsair: fuori dalla piega dell'ala; P-38: nel muso)
const CACCIA = Object.fromEntries(AEREI_GIOCO.filter(s => s.modello.costruttore === 'caccia').map(s => [s.id, {
  file: s.modello.file, carrello: s.carrello, eliche: s.eliche, tettuccio: s.tettuccio, occhi: s.occhi, attacchi: s.attacchi, bocche: s.bocche, pilota: s.pilota || 'usa',
}]));
export const CACCIA_PILOTABILI = Object.keys(CACCIA);
const RAGGIO_PALA = 1.70;   // il raggio delle pale di geometriaPala (quelle del P-51D)

const caricamenti = {};
const datiPilota = {};   // il pilota di Meshy per tipo, 'usa' o 'giap' (pilota-vivo.js, caricaPilota; la scheda dice `pilota`), o null

// la pala del P-51D girata a specchio (per l'elica che gira al contrario): x cambia segno, i triangoli si rigirano
function specchiata(g) {
  const s = g.clone();
  s.scale(-1, 1, 1);
  for (const nome of Object.keys(s.attributes)) {
    const a = s.attributes[nome], k = a.itemSize;
    for (let i = 0; i < a.count; i += 3) for (let c = 0; c < k; c++) {
      const t = a.array[(i + 1) * k + c]; a.array[(i + 1) * k + c] = a.array[(i + 2) * k + c]; a.array[(i + 2) * k + c] = t;
    }
  }
  s.computeVertexNormals();
  return s;
}

function prepara(id, gltf, pilota = null) {   // pilota: c'è il pilota di Meshy? (se no, quello fatto col codice)
  const C = CACCIA[id];
  const tutto = new THREE.Group();
  tutto.name = 'Caccia-' + id;
  tutto.add(gltf.scene);
  tutto.updateMatrixWorld(true);
  let corpo = null;
  gltf.scene.traverse(o => { if (o.isMesh && !corpo) corpo = o; });
  corpo.material.envMapIntensity = 1;
  corpo.name = 'Corpo';
  inMetri(corpo, tutto);
  tutto.add(sagomaOmbra(corpo, 0.2));   // prima di staccare il tettuccio: la sagoma lo comprende
  tutto.add(creaTettuccioDalFile(corpo, C.tettuccio, pilota));

  // le eliche: un gruppo per elica sul centro del disco, con dentro le pale (dalla cabina si nascondono)
  const pala = geometriaPala(), nera = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.55, metalness: 0.2 });
  C.eliche.forEach((e, n) => {
    const elica = new THREE.Group(); elica.name = n ? 'Elica' + (n + 1) : 'Elica';
    elica.position.set(e.x, 0, e.z);
    elica.userData.verso = e.verso;
    const pale = new THREE.Group(); pale.name = n ? 'Pale' + (n + 1) : 'Pale';
    const g = (e.verso < 0 ? specchiata(pala) : pala.clone()).scale(e.raggio / RAGGIO_PALA, e.raggio / RAGGIO_PALA, 1);
    for (let k = 0; k < e.pale; k++) { const p = new THREE.Mesh(g, nera); p.rotation.z = Math.PI / 2 + k * Math.PI * 2 / e.pale; pale.add(p); }
    elica.add(pale);
    tutto.add(elica);
  });

  const u = tutto.userData;
  u.id = id;
  u.occhi = new THREE.Vector3(...C.occhi);
  u.attacchi = Object.fromEntries(Object.entries(C.attacchi).map(([k, v]) => [k, new THREE.Vector3(...v)]));
  u.bocche = C.bocche.map(b => new THREE.Vector3(...b));
  u.raggioElica = C.eliche[0].raggio;
  u.eliche = C.eliche.length;
  // l'apertura alare vera del modello (P-51D 11,3 m): la camera da dietro col telefono dritto la tiene nello schermo
  corpo.geometry.computeBoundingBox();
  u.apertura = corpo.geometry.boundingBox.max.x - corpo.geometry.boundingBox.min.x;
  if (typeof location !== 'undefined' && location.search.includes('debug')) window.__caccia = tutto;   // per le prove
  return tutto;
}

// collega nel clone i pezzi che si muovono (come pezzi() in grafica/mustang.js)
function pezzi(clone) {
  const u = clone.userData, n = u.eliche;
  const nomi = (base) => Array.from({ length: n }, (_, k) => clone.getObjectByName(k ? base + (k + 1) : base));
  u.eliche = nomi('Elica');
  u.pale = nomi('Pale');
  u.elica = u.eliche[0];
  u.tettuccio = clone.getObjectByName('Tettuccio');
  u.corpo = clone.getObjectByName('Corpo');
  u.sagoma = clone.getObjectByName('SagomaOmbra');
  u.testa = clone.getObjectByName('TestaPilota');
  u.mobili = null;
  // il pilota si guarda intorno (pilota-vivo.js); le superfici di questi aerei non si muovono
  const pilota = siediPilota(clone, datiPilota[CACCIA[u.id].pilota], USA), carrello = collegaCarrello(clone);
  u.muovi = (dt, s) => { if (carrello) carrello(dt, s); if (pilota) pilota(dt, s); else if (u.testa && s) giraTesta(u.testa, dt, s.rol || 0, s.wP || 0); };
  // clone() copia userData come JSON: tornano oggetti semplici
  u.occhi = new THREE.Vector3().copy(u.occhi);
  u.bocche = u.bocche.map(b => new THREE.Vector3().copy(b));
  u.attacchi = Object.fromEntries(Object.entries(u.attacchi).map(([k, v]) => [k, new THREE.Vector3().copy(v)]));
  return clone;
}

export function caricaCaccia(id) {
  if (!CACCIA[id]) return Promise.reject(new Error('aereo senza modello: ' + id));
  if (!caricamenti[id]) {
    caricamenti[id] = Promise.all([cachePulita.then(() => new GLTFLoader().loadAsync(CACCIA[id].file)), caricaPilota(CACCIA[id].pilota), caricaCarrello(CACCIA[id].carrello)]).then(([g, pilota, gambe]) => {
      datiPilota[CACCIA[id].pilota] = pilota;
      const m = prepara(id, g, pilota);
      if (gambe) m.add(gambe);
      return m;
    });
    caricamenti[id].catch(() => { caricamenti[id] = null; });   // se fallisce, la prossima chiamata riprova
  }
  return caricamenti[id].then(m => pezzi(m.clone(true)));
}
