// La parte di strumenti/foto-a6m46.mjs che gira nella pagina (servita da Vite coi moduli veri del gioco): l'A6M ZERO TSU-46 da vicino.
import * as THREE from 'three';
import { caricaCaccia } from '../src/grafica/caccia.js';

// viste: [posizione della camera], [punto guardato], fov
const VISTE = {
  'tettuccio-3q': [[-2.2, 1.9, -3.4], [0, 0.7, -1.3], 35],
  'tettuccio-fianco': [[4.5, 0.9, -1.3], [0, 0.65, -1.3], 30],
  'tettuccio-davanti': [[0.4, 1.3, -6.5], [0, 0.7, -2], 35],
  'tettuccio-sopra': [[0, 4.2, -1.3], [0, 0.7, -1.3], 25],
  'muso-3q': [[-3.4, 1.0, -8.0], [0, 0.2, -4.5], 35],
  'muso-davanti': [[0, 0.3, -11], [0, 0.3, -4.5], 30],
  'coda-sx': [[-5, 1.4, 5.8], [0, 0.6, 4.2], 32],
  'coda-dx': [[5, 1.4, 5.8], [0, 0.6, 4.2], 32],
  'sotto-3q': [[-4.5, -5, -6], [0, -0.3, -1.5], 45],
  'carrello-3q': [[-4.5, -1.5, -7.5], [-1.2, -1.2, -3.2], 38],
  'carrello-fianco': [[6, -1.3, -3.5], [1.7, -1.3, -3.5], 38],
  'coda-ruotino': [[3.5, -1.0, 7.5], [0, -0.9, 4.7], 28],
  'fianco-dx': [[14, 1.5, 0], [0, 0.3, 0], 30],
  'tre4': [[10, 5, -11], [0, 0, 0], 38],
};

export async function fotografa(base, lato, carrello, quali, id = 'a6m46', nascondi = []) {
  const r = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true });
  r.setPixelRatio(1); r.setSize(lato, lato); r.setClearColor(0x7f9fb8, 1);
  r.outputColorSpace = THREE.SRGBColorSpace;
  const m = await caricaCaccia(id);
  const scena = new THREE.Scene();
  scena.add(new THREE.HemisphereLight(0xcfe3ff, 0x4a5a40, 1.3));
  const sole = new THREE.DirectionalLight(0xffffff, 2.6); sole.position.set(30, 50, -20); scena.add(sole);
  const sole2 = new THREE.DirectionalLight(0xffffff, 0.9); sole2.position.set(-30, 10, 30); scena.add(sole2);
  scena.add(m);
  const u = m.userData;
  // il carrello (si disegna solo se s.carrello): si porta giù in 3 secondi di tempo finto
  if (carrello) for (let i = 0; i < 40; i++) u.muovi(0.1, { carrello: 1 });
  if (nascondi.length) m.traverse(o => { if (nascondi.includes(o.name)) o.visible = false; });
  m.updateMatrixWorld(true);
  const foto = {};
  for (const [nome, [pos, mira, fov]] of Object.entries(VISTE)) {
    if (quali && !quali.includes(nome)) continue;
    const cam = new THREE.PerspectiveCamera(fov, 1, 0.1, 200);
    cam.position.set(...pos); cam.lookAt(...mira);
    r.render(scena, cam);
    foto[nome] = r.domElement.toDataURL('image/png');
  }
  r.dispose();
  return { foto, dati: { occhi: u.occhi, attacchi: u.attacchi, bocche: u.bocche, raggioElica: u.raggioElica, apertura: u.apertura } };
}
