// Aurora Squadron: Pacific 1942 — il carrello del giocatore che esce e rientra (N2). Solo grafica: quando serve lo decide
// la simulazione, mettendo `carrello` vero nello stato del volo; qui si muovono le gambe. I pezzi sono quelli del modello
// di Meshy di ogni aereo (strumenti/prepara-carrello.mjs): un nodo per gamba col perno in cima, e in userData.giro di
// quanto gira (radianti) per stare tutto dentro.
import * as THREE from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import { cachePulita } from './cache-vecchia.js';   // (18/12) i modelli aspettano che la memoria vecchia del browser sia pulita
import { gancioGiu } from '../sim/pista.js';   // (18/12, regole 118) il gancio d'arresto scende solo per appontare

const DURATA = 1.6;   // secondi per uscire o rientrare
const SALITA = 0.25;  // metri di cui sale dentro l'ala mentre gira, così la ruota non resta appesa sotto
// ?carrello nell'indirizzo lo tiene giù: per guardarlo prima che la simulazione lo comandi
const SEMPRE_GIU = typeof location !== 'undefined' && /[?&]carrello\b/.test(location.search);
// ?gancio nell'indirizzo tiene giù anche il gancio d'arresto (di base scende solo per appontare, sim/pista.js gancioGiu): per guardarlo e misurarlo
const SEMPRE_GANCIO = typeof location !== 'undefined' && /[?&]gancio\b/.test(location.search);

// il carrello di un aereo, o null se il file non arriva: si vola lo stesso
export function caricaCarrello(file) {
  return cachePulita.then(() => new GLTFLoader().loadAsync(file)).then(g => {
    g.scene.name = 'Carrello';
    for (const gamba of g.scene.children) gamba.userData.giu = gamba.position.y;
    return g.scene;
  }).catch(() => null);
}

// il carrello di un clone dell'aereo: torna la funzione da chiamare a ogni fotogramma (dt, stato del volo), o null
export function collegaCarrello(clone) {
  const gruppo = clone.getObjectByName('Carrello');
  if (!gruppo) return null;
  // (16/12, regole 36) il gancio d'arresto, sotto la coda. (18/12, regole 118) scende SOLO per appontare (sim/pista.js, gancioGiu): prima usciva
  // con ogni carrello, anche su una pista di terra e sugli aerei dell'Esercito, e da dietro sembrava un carrello posteriore che non c'è
  const gancio = creaGancio(clone, gruppo);
  let fuori = SEMPRE_GIU ? 1 : 0;   // 0 = dentro (non si disegna), 1 = giù
  let ganc = SEMPRE_GANCIO ? 1 : 0;    // il gancio: 0 = su (non si disegna), 1 = giù
  // (16/12, regole 32) a terra le gambe (anche il ruotino) si accorciano quanto è compresso
  // l'ammortizzatore (s.hR sotto zero, fino a 32 cm): la ruota resta sulla pista e l'aereo le scende sopra
  let compresso = 0;
  const posa = () => {
    gruppo.visible = fuori > 0;
    gancio.visible = ganc > 0.05;
    gancio.rotation.x = 0.1 + 0.4 * ganc;   // scende dalla coda di mezzo radiante, non compare di colpo
    for (const gamba of gruppo.children) {
      const [x, y, z] = gamba.userData.giro, dentro = 1 - fuori;
      gamba.rotation.set(x * dentro, y * dentro, z * dentro);
      gamba.position.y = gamba.userData.giu + SALITA * dentro + compresso;
    }
  };
  posa();
  return (dt, s) => {
    const voluto = SEMPRE_GIU || (s && s.carrello) ? 1 : 0;
    const vgancio = SEMPRE_GANCIO || gancioGiu(s) ? 1 : 0;
    const c = s && s.rulla ? Math.min(0.32, Math.max(0, -(s.hR || 0))) : 0;
    if (ganc !== vgancio) { ganc = vgancio > ganc ? Math.min(1, ganc + dt / 0.6) : Math.max(0, ganc - dt / 0.6); posa(); }
    if (s && s.subito) { fuori = voluto; posa(); }   // (18/12) nell'hangar 3D l'aereo entra già col carrello giù: niente ruote che escono mentre scorre dentro
    if (fuori === voluto && c === compresso) return;
    compresso = c;
    fuori = voluto > fuori ? Math.min(voluto, fuori + dt / DURATA) : Math.max(voluto, fuori - dt / DURATA);
    posa();
  };
}

const LUNGHEZZA_GANCIO = 1.1;   // metri: dal perno alla punta, dritto verso la coda (poi inclinato verso il basso)

// un'asta scura con una punta sotto la coda (muso −z, coda +z): il perno sta su un vertice vero della pancia vicino alla coda (puntoAttaccoGancio),
// poi l'asta va all'indietro e un po' in giù, lunga un metro
function creaGancio(clone, gambe) {
  const padre = gambe.parent;
  padre.remove(gambe);
  const b = new THREE.Box3().setFromObject(clone);
  // (18/12) il perno si prende da un vertice vero del modello (la pancia sotto la coda, in mezzeria), non dal fondo della scatola: sui
  // velivoli con la coda alta (TBF, SBD) il fondo della scatola è la pancia sotto l'ala e il gancio pendeva a 0,8-0,9 m dalla coda
  clone.updateMatrixWorld(true);
  const inv = new THREE.Matrix4().copy(clone.matrixWorld).invert(), mm = new THREE.Matrix4(), v = new THREE.Vector3();
  const perno = puntoAttaccoGancio(fn => clone.traverse(o => {
    if (!o.isMesh || !o.geometry || !o.geometry.attributes.position) return;
    mm.multiplyMatrices(inv, o.matrixWorld);
    const pos = o.geometry.attributes.position;
    for (let i = 0; i < pos.count; i++) { v.fromBufferAttribute(pos, i).applyMatrix4(mm); fn(v.x, v.y, v.z); }
  }), b.max.z, LUNGHEZZA_GANCIO);
  padre.add(gambe);
  const g = new THREE.Group(); g.name = 'Gancio';
  const mat = new THREE.MeshLambertMaterial({ color: 0x55595c });
  const asta = new THREE.Mesh(new THREE.BoxGeometry(0.07, 0.07, LUNGHEZZA_GANCIO), mat); asta.position.z = LUNGHEZZA_GANCIO / 2; g.add(asta);
  const punta = new THREE.Mesh(new THREE.BoxGeometry(0.2, 0.07, 0.26), mat); punta.position.z = LUNGHEZZA_GANCIO; g.add(punta);
  if (perno) g.position.set(perno[0], perno[1], perno[2]);
  else g.position.set(0, b.min.y + 0.35, b.max.z - LUNGHEZZA_GANCIO);   // modello senza vertici sotto la coda (non dovrebbe succedere)
  g.rotation.x = 0.5;
  g.visible = false;
  clone.add(g);
  return g;
}

// Il punto del modello dove il gancio d'arresto si attacca: il vertice più basso della pancia, in mezzeria (x vicino a 0), a una
// lunghezza di gancio dalla coda (z = maxZ − lungo; la coda è verso +z). `visita(fn)` chiama fn(x, y, z) per ogni vertice del modello nel
// riferimento dell'aereo, senza i pezzi che si muovono (gambe, gancio). Prima una striscia stretta, poi più larga se non c'è niente.
// Torna [x, y, z] (un vertice vero: il gancio sta attaccato per costruzione) o null. Pura: si prova in Node (prova-regressioni).
export function puntoAttaccoGancio(visita, maxZ, lungo = LUNGHEZZA_GANCIO) {
  const zt = maxZ - lungo;
  for (const [mezzeria, finestra] of [[0.12, 0.35], [0.25, 0.6], [0.5, 1.0]]) {
    let migliore = null, my = Infinity;
    visita((x, y, z) => { if (Math.abs(x) <= mezzeria && Math.abs(z - zt) <= finestra && y < my) { my = y; migliore = [x, y, z]; } });
    if (migliore) return migliore;
  }
  return null;
}
