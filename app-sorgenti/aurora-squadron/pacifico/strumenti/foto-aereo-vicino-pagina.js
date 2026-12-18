// La parte di strumenti/foto-aereo-vicino.mjs che gira nella pagina (Vite la serve coi moduli veri del gioco).
import * as THREE from 'three';
import { caricaMustang } from '../src/grafica/mustang.js';
import { caricaCaccia } from '../src/grafica/caccia.js';

// le viste: posizione della camera relativa al centro dell'aereo (in metri per un aereo di 12 m d'apertura: si scala con l'apertura vera),
// punto guardato (centro) e campo visivo. `cabina` e `muso` partono dagli occhi del pilota (scheda, `occhi`)
const VISTE = {
  tre4: { pos: [11, 6, 11], mira: [0, 0, 0], fov: 40 },
  fianco: { pos: [16, 2, 0], mira: [0, 0, 0], fov: 40 },
  sopra: { pos: [0.01, 18, 0.5], mira: [0, 0, 0], fov: 40 },
  dietro: { pos: [0, 3, 16], mira: [0, 0, 0], fov: 40 },
  davanti: { pos: [0, 2.5, -16], mira: [0, 0, 0], fov: 40 },
  cabina: { dagliOcchi: [2.6, 1.7, -2.4], mira: [0, -0.1, 0], fov: 38, fisso: true },
  cabinaSopra: { dagliOcchi: [0.01, 3.4, 0.4], mira: [0, -0.2, 0], fov: 38, fisso: true },
};

export async function fotografa(lato, ids, viste) {
  const r = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true });
  r.setPixelRatio(1); r.setSize(lato, lato); r.setClearColor(0x6f8fa8, 1);
  const ris = {};
  for (const id of ids) {
    const m = await (id === 'p51' ? caricaMustang() : caricaCaccia(id));
    const scena = new THREE.Scene();
    scena.add(new THREE.AmbientLight(0xffffff, 0.6));
    const sole = new THREE.DirectionalLight(0xffffff, 2.2); sole.position.set(30, 50, 20); scena.add(sole);
    scena.add(m);
    m.updateMatrixWorld(true);
    const u = m.userData, k = Math.max(1, (u.apertura || 12) / 12), foto = {};
    for (const nome of viste) {
      const v = VISTE[nome];
      if (!v) throw new Error('vista sconosciuta: ' + nome);
      const cam = new THREE.PerspectiveCamera(v.fov, 1, 0.05, 400);
      const o = u.occhi.toArray ? u.occhi.toArray() : u.occhi;
      if (v.dagliOcchi) { cam.position.set(o[0] + v.dagliOcchi[0], o[1] + v.dagliOcchi[1], o[2] + v.dagliOcchi[2]); cam.lookAt(o[0] + v.mira[0], o[1] + v.mira[1], o[2] + v.mira[2]); }
      else { cam.position.set(v.pos[0] * k, v.pos[1] * k, v.pos[2] * k); cam.lookAt(...v.mira); }
      r.render(scena, cam);
      foto[nome] = r.domElement.toDataURL('image/png');
    }
    ris[id] = { foto, apertura: u.apertura, occhi: u.occhi };
  }
  r.dispose();
  return ris;
}
