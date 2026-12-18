// La parte di strumenti/carrello-foto.mjs che gira nella pagina (servita da Vite coi moduli veri del gioco).
// Ogni aereo del giocatore si carica col carrello GIÙ (?carrello nell'indirizzo), si mette nell'assetto di riposo a terra
// (ASSETTO.riposo di sim/pista.js, ruotando attorno all'asse delle ruote principali come fa il gioco: RUOTE_GEO) su un piano, e si misura: quante gambe,
// dove stanno, dove toccano il piano. Le foto: fianco, davanti, sotto, dietro a tre quarti.
import * as THREE from 'three';
import { caricaMustang } from '../src/grafica/mustang.js';
import { caricaCaccia } from '../src/grafica/caccia.js';
import { CATALOGO } from '../src/carriera.js';
import { ASSETTO, ASSETTO_RISERVA, RUOTE_GEO, RUOTE_GEO_RISERVA } from '../src/sim/pista.js';
import { AEREI } from '../src/sim/volo.js';

const tondo = o => JSON.parse(JSON.stringify(o, (k, v) => typeof v === 'number' ? +v.toFixed(3) : v));

// la scatola di una gamba nel riferimento dell'aereo (muso −z, y in alto), con le gambe giù (rotazione 0)
function scatola(clone, gamba) {
  clone.updateMatrixWorld(true);
  const b = new THREE.Box3().setFromObject(gamba, true);
  return { min: b.min.toArray(), max: b.max.toArray(), fondo: b.min.y, x: (b.min.x + b.max.x) / 2, z: (b.min.z + b.max.z) / 2 };
}

export async function fotografa(base, W, H, ids, riposo = {}) {
  const r = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true });
  r.setPixelRatio(1); r.setSize(W, H); r.setClearColor(0x6f8fa8, 1);
  const aerei = {};
  for (const a of CATALOGO) {
    if (ids && !ids.includes(a.id)) continue;
    const m = await (a.id === 'p51' ? caricaMustang() : caricaCaccia(a.id));
    const gruppo = m.getObjectByName('Carrello');
    if (m.userData.muovi) m.userData.muovi(0.016, { carrello: 1, rulla: 0 });
    for (let i = 0; i < 120; i++) m.userData.muovi && m.userData.muovi(0.05, { carrello: 1, rulla: 0 });
    const gambe = gruppo ? gruppo.children.map(g => ({ nome: g.name, ...scatola(m, g) })) : [];
    // le ruote principali sono le due gambe a destra e sinistra (|x| > 0,8), il ruotino quella in mezzeria
    const principali = gambe.filter(g => Math.abs(g.x) > 0.8), centrali = gambe.filter(g => Math.abs(g.x) <= 0.8);
    const A = { ...(ASSETTO[a.id] || ASSETTO_RISERVA), ...(riposo[a.id] != null ? { riposo: riposo[a.id] } : {}) };
    const fondoPrinc = Math.min(...principali.map(g => g.fondo));
    const dati = { id: a.id, gambe, ruote: AEREI[a.id].ruote, riposo: A.riposo, triciclo: !!A.triciclo };
    // il piano a terra: quota del fondo delle ruote principali nel riferimento dell'aereo, con l'assetto di riposo (muso su di `riposo` rad)
    // come in gioco (grafica/rullaggio.js): l'aereo ruota attorno al punto in mezzo alle ruote principali (RUOTE_GEO.asse, fondo delle ruote)
    const G = RUOTE_GEO[a.id] || RUOTE_GEO_RISERVA;
    const pivot = new THREE.Group(); pivot.add(m);
    pivot.position.set(0, fondoPrinc, G.asse); m.position.set(0, -fondoPrinc, -G.asse);
    pivot.rotation.x = A.riposo;
    const scena = new THREE.Scene();
    scena.add(new THREE.AmbientLight(0xffffff, 0.7));
    const sole = new THREE.DirectionalLight(0xffffff, 2.2); sole.position.set(30, 50, 20); scena.add(sole);
    scena.add(pivot);
    pivot.updateMatrixWorld(true);
    // fondo più basso di ogni gamba dopo la rotazione: il piano sta sul più basso
    const fondi = gambe.map(g => new THREE.Box3().setFromObject(gruppo.getObjectByName(g.nome), true).min.y);   // preciso, sui vertici veri: la scatola di una gamba inclinata è più larga e ne abbassa il fondo
    const piano = Math.min(...fondi);
    dati.fondoDopoAssetto = gambe.map((g, i) => ({ nome: g.nome, fondo: +(fondi[i] - piano).toFixed(3) }));
    const suolo = new THREE.Mesh(new THREE.PlaneGeometry(60, 60), new THREE.MeshLambertMaterial({ color: 0x5b6b4a }));
    suolo.rotation.x = -Math.PI / 2; suolo.position.y = piano; scena.add(suolo);
    const foto = {};
    // le viste da vicino: la ruota principale destra e il ruotino (o il muso del P-38), dal punto di contatto
    const mondo = g => new THREE.Box3().setFromObject(gruppo.getObjectByName(g.nome), true);
    const bP = gambe.filter(g => g.x > 0.8).map(mondo)[0] || mondo(gambe[0]), cen = b => b.getCenter(new THREE.Vector3());
    const pieno = gambe.find(g => Math.abs(g.x) <= 0.8), bC = pieno ? mondo(pieno) : null;
    const cP = cen(bP), cC = bC ? cen(bC) : cP;
    const VISTE = { fianco: [[16, -0.2, 0.3], [0, -0.2, 0.3]], davanti: [[0, 0.2, -14], [0, -0.6, 0]], sotto: [[8, -3.6, -9], [0, -1.2, 0.3]], dietro: [[-7, 0.6, 12], [0, -0.7, 0]],
      ruota: [[cP.x + 4.5, cP.y - 0.2, cP.z - 3.2], [cP.x, cP.y + 0.2, cP.z]],
      ruotaLato: [[cP.x + 6, cP.y + 0.3, cP.z], [cP.x, cP.y + 0.3, cP.z]],
      coda: [[cC.x + 4, cC.y - 0.2, cC.z + 3.5], [cC.x, cC.y + 0.2, cC.z]],
      codaLato: [[cC.x + 6, cC.y + 0.4, cC.z - 0.5], [cC.x, cC.y + 0.3, cC.z - 0.5]] };
    for (const [nome, [pos, mira]] of Object.entries(VISTE)) {
      const cam = new THREE.PerspectiveCamera(36, W / H, 0.1, 200);
      cam.position.set(...pos); cam.lookAt(...mira);
      r.render(scena, cam);
      foto[nome] = r.domElement.toDataURL('image/png');
    }
    aerei[a.id] = { dati: tondo(dati), foto };
    pivot.remove(m);
  }
  r.dispose();
  return aerei;
}
