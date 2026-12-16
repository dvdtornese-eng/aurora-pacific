// La parte di strumenti/foto-aerei.mjs che gira nella pagina (servita da Vite coi moduli veri del gioco).
import * as THREE from 'three';
import { caricaMustang } from '../src/grafica/mustang.js';
import { caricaCaccia } from '../src/grafica/caccia.js';
import { CATALOGO } from '../src/carriera.js';
import { AEREI } from '../src/sim/volo.js';
import { CARRELLI, ELICHE } from '../src/grafica/carrelli.js';
import { CABINA } from '../src/grafica/cabine.js';

// i numeri a 4 cifre: le foto dicono se è cambiato il disegno, i dati dove
const tondo = o => JSON.parse(JSON.stringify(o, (k, v) => typeof v === 'number' ? +v.toFixed(4) : v));
// i lati delle foto: posizione della camera, che guarda il centro dell'aereo
const LATI = { fianco: [16, 2, 0], tre4: [11, 6, 11], sopra: [0.01, 18, 0.5], dietro: [0, 3, 16] };

export async function fotografa(base, lato) {
  const r = new THREE.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true });
  r.setPixelRatio(1); r.setSize(lato, lato); r.setClearColor(0x6f8fa8, 1);
  const aerei = {};
  for (const a of CATALOGO) {
    const m = await (a.id === 'p51' ? caricaMustang() : caricaCaccia(a.id));
    const scena = new THREE.Scene();
    scena.add(new THREE.AmbientLight(0xffffff, 0.6));
    const sole = new THREE.DirectionalLight(0xffffff, 2.2); sole.position.set(30, 50, 20); scena.add(sole);
    scena.add(m);
    m.updateMatrixWorld(true);
    const u = m.userData, foto = {};
    for (const [nome, pos] of Object.entries(LATI)) {
      const cam = new THREE.PerspectiveCamera(40, 1, 0.1, 200);
      cam.position.set(...pos); cam.lookAt(0, 0, 0);
      r.render(scena, cam);
      foto[nome] = r.domElement.toDataURL('image/png');
    }
    const nomi = []; m.traverse(o => nomi.push(o.name + ':' + o.type));
    aerei[a.id] = { foto, dati: tondo({ occhi: u.occhi, attacchi: u.attacchi, bocche: u.bocche, raggioElica: u.raggioElica,
      apertura: u.apertura, eliche: Array.isArray(u.eliche) ? u.eliche.length : u.eliche, nomi }) };
  }
  r.dispose();
  const url = s => String(s).replace(base, '/');
  const tabelle = tondo({ catalogo: CATALOGO, regole: AEREI, carrelli: CARRELLI, eliche: ELICHE,
    // l'immagine della cabina di ogni aereo, per id (prima del registro la chiave del P-51D era 'p51d')
    cabina: { ...CABINA, url: Object.fromEntries(CATALOGO.map(a => [a.id, url(CABINA.url[a.id] ?? CABINA.url[a.id + 'd'])])) } });
  return { aerei, tabelle };
}
