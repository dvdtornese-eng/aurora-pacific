// La parte di strumenti/foto-volo-carrello.mjs che gira nella pagina (servita da Vite coi moduli veri del gioco):
// ogni aereo che vola come nemico o gregario si prende com'è nel gioco (flotta.js → perVolo, la copia SENZA carrello) e si
// fotografa di fianco, di fronte e da sotto. Serve a vedere con gli occhi se in volo resta una ruota.
import * as THREE from 'three';
import { caricaFlotta, materialeModello } from '../src/grafica/flotta.js';
import { perVolo } from '../src/grafica/carrelli.js';

export async function fotografa(lato, nomi, prima, lontano, giu) {
  const flotta = await caricaFlotta();
  const r = new THREE.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true });
  r.setPixelRatio(1); r.setSize(lato, lato); r.setClearColor(0x6f8fa8, 1);
  // direzioni (la distanza segue la grandezza del modello)
  const VISTE = { fianco: [1, 0.04, 0], fronte: [0, 0.04, -1], sotto: [0.01, -1, -0.2], sotto34: [0.55, -0.45, -0.7] };
  const uscita = {};
  for (const nome of nomi) {
    const g0 = flotta[nome], g = lontano && g0 ? g0.userData.lod : g0;
    if (!g) { uscita[nome] = null; continue; }
    const geo = prima ? g : perVolo(g, nome, !!giu);
    const scena = new THREE.Scene();
    scena.add(new THREE.AmbientLight(0xffffff, 0.9));
    const sole = new THREE.DirectionalLight(0xffffff, 2.2); sole.position.set(30, 50, 20); scena.add(sole);
    const sotto = new THREE.DirectionalLight(0xffffff, 1.2); sotto.position.set(-10, -40, 10); scena.add(sotto);
    const mat = materialeModello(g0, 'lambert', null);
    const m = new THREE.Mesh(geo, mat); scena.add(m);
    m.updateMatrixWorld(true);
    const foto = {};
    geo.computeBoundingSphere();
    const R = geo.boundingSphere.radius * 2.6;
    for (const [v, dir] of Object.entries(VISTE)) {
      const pos = dir.map(c => c * R / Math.hypot(...dir));
      const cam = new THREE.PerspectiveCamera(40, 1, 0.1, 300);
      cam.position.set(...pos); cam.up.set(0, v === 'sotto' ? 0 : 1, v === 'sotto' ? -1 : 0); cam.lookAt(0, 0, 0);
      r.render(scena, cam);
      foto[v] = r.domElement.toDataURL('image/png');
    }
    const tri = (geo.index ? geo.index.count : geo.attributes.position.count) / 3;
    const tot = (g.index ? g.index.count : g.attributes.position.count) / 3;
    uscita[nome] = { foto, tri, tot };
  }
  r.dispose();
  return uscita;
}
