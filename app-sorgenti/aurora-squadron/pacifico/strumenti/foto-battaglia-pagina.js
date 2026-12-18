// La parte di strumenti/foto-battaglia.mjs che gira nella pagina: i modelli degli aerei della BATTAGLIA come li vede il gioco
// (grafica/flotta.js prepara + grafica/carrelli.js perVolo: apertura, lunghezza accorciata, carrello e pale tolti), di fianco e dall'alto.
import * as THREE from 'three';
import { FLOTTA, prepara } from '../src/grafica/flotta.js';
import { perVolo } from '../src/grafica/carrelli.js';
import { nuovoLoader } from '../src/grafica/gltf.js';

const LATI = { fianco: [26, 1, 0], sopra: [0.01, 28, 0.5] };
export async function fotografa(nomi, lato) {
  const r = new THREE.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true });
  r.setPixelRatio(1); r.setSize(lato, lato); r.setClearColor(0x6f8fa8, 1);
  const out = {};
  for (const nome of nomi) {
    const c = FLOTTA[nome];
    const gltf = await nuovoLoader().loadAsync(c.f);
    let mat = null; gltf.scene.traverse(o => { if (o.isMesh && !mat) mat = o.material; });
    const g = prepara(gltf, c), v = perVolo(g, nome);
    const scena = new THREE.Scene();
    scena.add(new THREE.AmbientLight(0xffffff, 1.2));
    const sole = new THREE.DirectionalLight(0xffffff, 2.2); sole.position.set(30, 50, 20); scena.add(sole);
    scena.add(new THREE.Mesh(v, mat));
    v.computeBoundingBox();
    const d = v.boundingBox.getSize(new THREE.Vector3());
    out[nome] = { misure: [d.x, d.y, d.z].map(n => +n.toFixed(2)), foto: {} };
    for (const [k, p] of Object.entries(LATI)) {
      const cam = new THREE.PerspectiveCamera(40, 1, 0.1, 300);
      cam.position.set(...p); cam.lookAt(0, 0, 0);
      r.render(scena, cam);
      out[nome].foto[k] = r.domElement.toDataURL('image/png');
    }
  }
  r.dispose();
  return out;
}
