// Aurora Squadron: Pacific 1942 — il carrello del giocatore che esce e rientra (N2). Solo grafica: quando serve lo decide
// la simulazione, mettendo `carrello` vero nello stato del volo; qui si muovono le gambe. I pezzi sono quelli del modello
// di Meshy di ogni aereo (strumenti/prepara-carrello.mjs): un nodo per gamba col perno in cima, e in userData.giro di
// quanto gira (radianti) per stare tutto dentro.
import * as THREE from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import { cachePulita } from './cache-vecchia.js';   // (18/12) i modelli aspettano che la memoria vecchia del browser sia pulita

const DURATA = 1.6;   // secondi per uscire o rientrare
const SALITA = 0.25;  // metri di cui sale dentro l'ala mentre gira, così la ruota non resta appesa sotto
// ?carrello nell'indirizzo lo tiene giù: per guardarlo prima che la simulazione lo comandi
const SEMPRE_GIU = typeof location !== 'undefined' && /[?&]carrello\b/.test(location.search);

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
  // (16/12, regole 36) il gancio d'arresto: esce col carrello (per atterrare sulla portaerei), sotto la coda
  const gancio = creaGancio(clone, gruppo);
  let fuori = SEMPRE_GIU ? 1 : 0;   // 0 = dentro (non si disegna), 1 = giù
  // (16/12, regole 32) a terra le gambe (anche il ruotino) si accorciano quanto è compresso
  // l'ammortizzatore (s.hR sotto zero, fino a 32 cm): la ruota resta sulla pista e l'aereo le scende sopra
  let compresso = 0;
  const posa = () => {
    gruppo.visible = fuori > 0;
    gancio.visible = fuori > 0.5;
    for (const gamba of gruppo.children) {
      const [x, y, z] = gamba.userData.giro, dentro = 1 - fuori;
      gamba.rotation.set(x * dentro, y * dentro, z * dentro);
      gamba.position.y = gamba.userData.giu + SALITA * dentro + compresso;
    }
  };
  posa();
  return (dt, s) => {
    const voluto = SEMPRE_GIU || (s && s.carrello) ? 1 : 0;
    const c = s && s.rulla ? Math.min(0.32, Math.max(0, -(s.hR || 0))) : 0;
    if (fuori === voluto && c === compresso) return;
    compresso = c;
    fuori = voluto > fuori ? Math.min(voluto, fuori + dt / DURATA) : Math.max(voluto, fuori - dt / DURATA);
    posa();
  };
}

// un'asta scura con la punta a «V» sotto la coda, in fondo al modello (muso −z, coda +z): la quota e la posizione si leggono dalla scatola
// dell'aereo senza le gambe; punta all'indietro e un po' in giù, lunga un metro
function creaGancio(clone, gambe) {
  const padre = gambe.parent;
  padre.remove(gambe);
  const b = new THREE.Box3().setFromObject(clone);
  padre.add(gambe);
  const g = new THREE.Group(); g.name = 'Gancio';
  const mat = new THREE.MeshLambertMaterial({ color: 0x55595c });
  const asta = new THREE.Mesh(new THREE.BoxGeometry(0.07, 0.07, 1.1), mat); asta.position.z = 0.55; g.add(asta);
  const punta = new THREE.Mesh(new THREE.BoxGeometry(0.2, 0.07, 0.26), mat); punta.position.z = 1.1; g.add(punta);
  g.position.set(0, b.min.y + 0.35, b.max.z - 1.1);
  g.rotation.x = 0.5;
  g.visible = false;
  clone.add(g);
  return g;
}
