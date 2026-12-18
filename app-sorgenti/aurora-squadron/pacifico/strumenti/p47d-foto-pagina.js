// La parte di strumenti/p47d-foto.mjs che gira nella pagina (servita da Vite coi moduli veri del gioco). P-47D RAZORBACK, 18/12, Icaro.
import * as THREE from 'three';
import { caricaCaccia } from '../src/grafica/caccia.js';
import { SCHEDA } from '../src/aerei/index.js';
import { VISTA } from '../src/scena.js';
import { CABINA } from '../src/grafica/cabine.js';

export async function foto(base, lato, quali, ID = 'p47d') {
  const r = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true });
  r.setPixelRatio(1); r.setSize(lato, lato); r.setClearColor(0x7da2c0, 1);
  const out = {};
  const scheda = SCHEDA[ID];
  const m = await caricaCaccia(ID);
  const scena = new THREE.Scene();
  scena.add(new THREE.HemisphereLight(0xcfe0ff, 0x6a6a5a, 1.7));
  const sole = new THREE.DirectionalLight(0xffffff, 2.2); sole.position.set(30, 40, -10); scena.add(sole);
  scena.add(m); m.updateMatrixWorld(true);
  const u = m.userData;
  const cam = new THREE.PerspectiveCamera(35, 1, 0.05, 200);
  const scatta = (nome, pos, mira, su = [0, 1, 0], fov = 35) => {
    cam.fov = fov; cam.updateProjectionMatrix(); cam.position.set(...pos); cam.up.set(...su); cam.lookAt(...mira);
    r.render(scena, cam); out[nome] = r.domElement.toDataURL('image/png');
  };
  const giu = (stato) => { u.muovi(10, { carrello: stato }); m.updateMatrixWorld(true); };
  // aereo da fuori, carrello su e giù
  const viste = {
    'fianco': [[18, 1, 0], [0, 0, 0]], 'tre4-davanti': [[11, 3, -12], [0, 0, 0]], 'tre4-dietro': [[-11, 4, 12], [0, 0, 0]],
    'sopra': [[0.01, 18, 0.3], [0, 0, 0], [0, 0, -1]], 'sotto': [[0.01, -18, 0.3], [0, 0, 0], [0, 0, 1]], 'davanti': [[0, 1.5, -18], [0, 0, 0]], 'dietro': [[0, 2, 18], [0, 0, 0]],
  };
  if (quali.includes('fuori')) {
    giu(false);
    for (const [n, v] of Object.entries(viste)) scatta('su-' + n, v[0], v[1], v[2]);
    giu(true);
    for (const [n, v] of Object.entries(viste)) scatta('giu-' + n, v[0], v[1], v[2]);
    // ravvicinate delle gambe
    scatta('giu-gamba-dx', [5.5, -0.3, -2.5], [2.4, -1.2, -2.4], [0, 1, 0], 30);
    scatta('giu-gamba-sx', [-5.5, -0.3, -2.5], [-2.4, -1.2, -2.4], [0, 1, 0], 30);
    scatta('giu-coda', [2.5, 0.2, 6.5], [0, -0.6, 4], [0, 1, 0], 30);
    scatta('giu-fronte-basso', [0, -0.5, -8.5], [0, -0.7, -3], [0, 1, 0], 40);
    scatta('su-sotto-pozzi', [0, -4.5, -3.5], [0, -0.8, -2.2], [0, 0, -1], 45);
  }
  // la cabina da vicino: il pilota dentro il tettuccio
  if (quali.includes('cabina')) {
    giu(false);
    const z = scheda.tettuccio.pilotaZ, y = scheda.occhi[1] - 0.1, D = 3.2;
    for (const [nome, p] of Object.entries({ fianco: [D, 0.15, 0], 'fianco-sx': [-D, 0.15, 0], dietro3: [D * 0.7, 0.9, D * 0.8], alto: [0.3, D, 0.4], fronte: [0.4, 0.2, -D], 'fronte-alto': [1.2, 1.4, -D * 0.8] })) {
      scatta('cab-' + nome, [p[0], y + p[1], z + p[2]], [0, y, z], [0, nome === 'alto' ? 0 : 1, nome === 'alto' ? -1 : 0], 30);
    }
  }
  // le camere delle visuali (attacchi) con l'aereo in scena
  if (quali.includes('attacchi')) {
    giu(false);
    for (const k of ['dorso', 'ala', 'muso', 'coda']) {
      const v = VISTA[k], p = u.attacchi[k];
      const f = new THREE.Vector3(0, -Math.sin(v.giu), -Math.cos(v.giu)); if (k === 'coda') f.set(0, -0.1, -1);   // la coda guarda avanti come le altre? (scena.js)
      cam.near = v.vicino; cam.updateProjectionMatrix();
      scatta('att-' + k, [p.x, p.y, p.z], [p.x + f.x * 10, p.y + f.y * 10, p.z + f.z * 10], [0, 1, 0], v.fov);
    }
  }
  r.dispose();
  return out;
}

// dove sta la testa del pilota (centro) e gli occhi nella scheda, per p47 e p47d
export async function dati(base) {
  const out = {};
  for (const id of ['p47', 'p47d']) {
    const m = await caricaCaccia(id);
    let tg = null; m.traverse(o => { if (o.userData && o.userData.testa) tg = o.userData.testa; });
    const b = new THREE.Box3().setFromObject(m);
    out[id] = { testa: tg, occhi: SCHEDA[id].occhi, pilotaZ: SCHEDA[id].tettuccio.pilotaZ, scatola: [b.min.x, b.max.x, b.min.y, b.max.y, b.min.z, b.max.z].map(v => +v.toFixed(2)) };
  }
  return out;
}

// il modello della battaglia (aereo-p47d.glb) come lo prepara il gioco: parcheggiato (col carrello) e in volo (senza carrello e pale ferme, raddrizzato),
// col disco dell'elica dove lo mette puntoElica. Serve una riga p47d in FLOTTA (grafica/flotta.js) e in ASSETTO (grafica/carrelli.js).
export async function battaglia(base, lato) {
  const { FLOTTA, prepara, materialeModello } = await import('../src/grafica/flotta.js');
  const { perVolo, puntoElica, ELICHE } = await import('../src/grafica/carrelli.js');
  const { GLTFLoader } = await import('three/addons/loaders/GLTFLoader.js');
  const gltf = await new GLTFLoader().loadAsync(FLOTTA.p47d.f);
  const g = prepara(gltf, FLOTTA.p47d);
  const r = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true });
  r.setPixelRatio(1); r.setSize(lato, lato); r.setClearColor(0x7da2c0, 1);
  const out = {}, info = {};
  const mat = materialeModello(g, 'lambert', null);
  const volo = perVolo(g, 'p47d');
  const e = ELICHE.p47d, p = puntoElica('p47d', g.userData.muso);
  info.muso = g.userData.muso; info.basso = g.userData.basso; info.disco = p; info.eliche = e;
  const scatola = (geo) => { geo.computeBoundingBox(); const b = geo.boundingBox; return [b.min.x, b.max.x, b.min.y, b.max.y, b.min.z, b.max.z].map(v => +v.toFixed(3)); };
  info.scatolaPiena = scatola(g); info.scatolaVolo = scatola(volo);
  const prova = (nome, geo, conDisco) => {
    const scena = new THREE.Scene();
    scena.add(new THREE.HemisphereLight(0xcfe0ff, 0x6a6a5a, 1.7));
    const sole = new THREE.DirectionalLight(0xffffff, 2.2); sole.position.set(30, 40, -10); scena.add(sole);
    scena.add(new THREE.Mesh(geo, mat));
    if (conDisco) {
      const anello = new THREE.Mesh(new THREE.RingGeometry(e.raggio - 0.03, e.raggio, 48), new THREE.MeshBasicMaterial({ color: 0xff3030, side: THREE.DoubleSide }));
      anello.position.set(p[0], p[1], p[2]); scena.add(anello);
    }
    const cam = new THREE.PerspectiveCamera(35, 1, 0.1, 200);
    for (const [v, pos, su] of [['fianco', [18, 1, 0], [0, 1, 0]], ['tre4', [11, 3, -12], [0, 1, 0]], ['sotto', [0.01, -18, 0.3], [0, 0, 1]], ['davanti', [0, 1.5, -18], [0, 1, 0]], ['dietro', [-8, 4, 12], [0, 1, 0]]]) {
      cam.position.set(...pos); cam.up.set(...su); cam.lookAt(0, 0, 0); r.render(scena, cam); out[`${nome}-${v}`] = r.domElement.toDataURL('image/png');
    }
  };
  prova('bat-piena', g, false);
  prova('bat-volo', volo, true);
  r.dispose();
  return { out, info };
}
