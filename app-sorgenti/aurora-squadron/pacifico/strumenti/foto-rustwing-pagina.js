// La parte di foto-rustwing.mjs che gira nella pagina (Vite la serve coi moduli veri del gioco: grafica/caccia.js, tettuccio, pilota, eliche,
// carrello). Come foto-aerei-pagina.js ma solo per il RUSTWING e con più inquadrature: intero da sei lati, la serra da vicino, il muso,
// il carrello fuori da sotto e di fianco, il carico sotto le ali.
import * as THREE from 'three';
import { caricaCaccia } from '../src/grafica/caccia.js';
import { caricaFlotta, materialeModello } from '../src/grafica/flotta.js';

// camere [x, y, z, bersaglio x, y, z, campo]: il muso è −z, +x a destra dell'aereo
const VISTE = {
  fianco: [16, 1.5, 0, 0, 0.2, 0, 38],
  tre4: [11, 5, -11, 0, 0, 0, 40],
  dietro: [0, 3, 16, 0, 0.3, 0, 40],
  sopra: [0.01, 18, 0.5, 0, 0, 0, 40],
  sotto: [0.01, -18, 0.5, 0, 0, 0, 40],
  davanti: [0, 1.5, -16, 0, 0.2, 0, 40],
  serra: [2.8, 1.9, -0.6, 0, 0.75, -0.3, 40],       // il tettuccio e il pilota da vicino, di fianco e un po' dall'alto
  serraAvanti: [1.6, 1.5, -3.6, 0, 0.8, -0.3, 40],  // il parabrezza dal davanti
  muso: [-3, 1.4, -8, 0, 0.1, -4.3, 40],            // il cofano, l'ogiva e le pale che girano
  carrelloFianco: [16, -0.4, 0, 0, -0.4, 0, 38],
  carrelloDavanti: [-1.0, -1.2, -11, 0, -0.6, -2, 40],
  carrelloSotto: [-6, -7, -6, 0, -0.6, -0.5, 40],
};
const CON_CARRELLO = ['carrelloFianco', 'carrelloDavanti', 'carrelloSotto'];

export async function fotografa(base, lato, id, solo) {
  const r = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true });
  r.setPixelRatio(1); r.setSize(lato, lato); r.setClearColor(0x6f8fa8, 1);
  const m = await caricaCaccia(id);
  const scena = new THREE.Scene();
  scena.add(new THREE.AmbientLight(0xffffff, 0.7));
  const sole = new THREE.DirectionalLight(0xffffff, 2.4); sole.position.set(30, 50, 20); scena.add(sole);
  scena.add(m);
  m.updateMatrixWorld(true);
  const u = m.userData, foto = {};
  for (const [nome, v] of Object.entries(VISTE)) {
    if (solo && !solo.includes(nome)) continue;
    // il carrello si muove col suo stato (grafica/carrello.js): in tre passi lunghi esce o rientra del tutto
    const giu = CON_CARRELLO.includes(nome);
    for (let k = 0; k < 4; k++) u.muovi(1, { carrello: giu });
    m.updateMatrixWorld(true);
    const cam = new THREE.PerspectiveCamera(v[6], 1, 0.05, 200);
    cam.position.set(v[0], v[1], v[2]); cam.lookAt(v[3], v[4], v[5]);
    r.render(scena, cam);
    foto[nome] = r.domElement.toDataURL('image/png');
  }
  const nomi = []; m.traverse(o => nomi.push(o.name + ':' + o.type));
  r.dispose();
  return { foto, dati: { occhi: u.occhi.toArray(), attacchi: Object.fromEntries(Object.entries(u.attacchi).map(([k, p]) => [k, p.toArray()])),
    bocche: u.bocche.map(b => b.toArray()), raggioElica: u.raggioElica, apertura: u.apertura, nomi } };
}

// il modello della BATTAGLIA (aereo-rustwing.glb, come lo prepara grafica/flotta.js) accanto a quello del giocatore, alla stessa scala: il file giusto,
// il muso dalla stessa parte, la stessa apertura. Stessa camera per tutti e tre: da dietro/sopra e di fianco
export async function fotografaGregario(base, lato, id) {
  const r = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true });
  r.setPixelRatio(1); r.setSize(lato, lato); r.setClearColor(0x6f8fa8, 1);
  const m = await caricaCaccia(id), flotta = await caricaFlotta(), g = flotta[id];
  if (!g) throw new Error('il modello della battaglia ' + id + ' non è arrivato (FLOTTA)');
  const scena = new THREE.Scene();
  scena.add(new THREE.AmbientLight(0xffffff, 0.7));
  const sole = new THREE.DirectionalLight(0xffffff, 2.4); sole.position.set(30, 50, 20); scena.add(sole);
  m.position.x = -7; scena.add(m);
  const b = new THREE.Mesh(g, materialeModello(g, 'lambert', null)); b.position.x = 7; scena.add(b);
  m.updateMatrixWorld(true); b.updateMatrixWorld(true);
  g.computeBoundingBox();
  const dim = g.boundingBox.getSize(new THREE.Vector3());
  const foto = {};
  for (const [nome, v] of Object.entries({ dietro: [0, 4, 22, 0, 0, 0, 40], fianco: [0, 2, -24, 0, 0, 0, 40], sopra: [0.01, 26, 0.5, 0, 0, 0, 40], tre4: [-14, 7, -16, 0, 0, 0, 40] })) {
    const cam = new THREE.PerspectiveCamera(v[6], 1, 0.05, 200);
    cam.position.set(v[0], v[1], v[2]); cam.lookAt(v[3], v[4], v[5]);
    r.render(scena, cam);
    foto[nome] = r.domElement.toDataURL('image/png');
  }
  r.dispose();
  return { foto, dati: { aperturaBattaglia: +dim.x.toFixed(2), lunghezzaBattaglia: +dim.z.toFixed(2), altezzaBattaglia: +dim.y.toFixed(2), muso: +g.userData.muso.toFixed(2), basso: +g.userData.basso.toFixed(2) } };
}
