// La parte di strumenti/foto-carichi.mjs che gira nella pagina: misura le ali di ogni aereo del giocatore a fette e
// fotografa da vicino il carico appeso (bombe, grappoli, razzi). Moduli veri del gioco, un solo three.
import * as THREE from 'three';
import { caricaMustang } from '../src/grafica/mustang.js';
import { caricaCaccia } from '../src/grafica/caccia.js';
import { creaOrdigni } from '../src/grafica/ordigni.js';
import { AEREI_GIOCO } from '../src/aerei/index.js';

// vertici dell'aereo in coordinate dell'aereo (esclusi carico, pilota, eliche)
function vertici(m) {
  m.updateMatrixWorld(true);
  const inv = new THREE.Matrix4().copy(m.matrixWorld).invert(), v = new THREE.Vector3(), out = [];
  m.traverse(o => {
    if (!o.isMesh || o.userData.carico || o.isInstancedMesh) return;
    const p = o.geometry.attributes.position, mm = new THREE.Matrix4().multiplyMatrices(inv, o.matrixWorld);
    for (let i = 0; i < p.count; i++) { v.fromBufferAttribute(p, i).applyMatrix4(mm); out.push(v.x, v.y, v.z); }
  });
  return out;
}
// per ogni x: corda dell'ala (z min, z max) e quota del ventre a diverse z
export function misura(m, xs) {
  const V = vertici(m), r = {};
  for (const x of xs) {
    let zmin = 1e9, zmax = -1e9, ymin = 1e9, ymax = -1e9; const bande = {};
    for (let i = 0; i < V.length; i += 3) if (Math.abs(V[i] - x) < 0.1) {
      zmin = Math.min(zmin, V[i + 2]); zmax = Math.max(zmax, V[i + 2]); ymin = Math.min(ymin, V[i + 1]); ymax = Math.max(ymax, V[i + 1]);
    }
    if (zmax < zmin) { r[x] = null; continue; }
    // ventre al 25/40/55 % di corda
    for (const f of [0.2, 0.35, 0.5, 0.65]) {
      const z = zmin + (zmax - zmin) * f; let y = 1e9;
      for (let i = 0; i < V.length; i += 3) if (Math.abs(V[i] - x) < 0.1 && Math.abs(V[i + 2] - z) < 0.12) y = Math.min(y, V[i + 1]);
      bande[f] = +y.toFixed(3);
    }
    r[x] = { zmin: +zmin.toFixed(3), zmax: +zmax.toFixed(3), ymin: +ymin.toFixed(3), ymax: +ymax.toFixed(3), ventre: bande };
  }
  return r;
}
// profilo del ventre lungo una linea z: per ogni x (passo 0,25) quota più bassa, e dove sta la corda
export function profilo(m, zc) {
  const V = vertici(m), r = [];
  for (let x = 1; x <= 9.001; x += 0.25) {
    let y = 1e9, zmin = 1e9, zmax = -1e9, n = 0;
    for (let i = 0; i < V.length; i += 3) if (Math.abs(V[i] - x) < 0.125) {
      if (Math.abs(V[i + 2] - zc) < 0.3) { y = Math.min(y, V[i + 1]); n++; }
      if (V[i + 1] < 1.6) { zmin = Math.min(zmin, V[i + 2]); zmax = Math.max(zmax, V[i + 2]); }
    }
    r.push([x, n ? +y.toFixed(2) : null, n, +zmin.toFixed(2), +zmax.toFixed(2)]);
  }
  return r;
}
// ingombro delle gambe del carrello (lato destro) di ogni aereo, dal file carrello-<id>.glb
export async function gambe() {
  const { GLTFLoader } = await import('three/examples/jsm/loaders/GLTFLoader.js');
  const out = {};
  for (const s of AEREI_GIOCO) {
    if (!s.carrello) continue;
    const g = await new GLTFLoader().loadAsync(s.carrello);
    g.scene.updateMatrixWorld(true);
    const lista = [];
    g.scene.traverse(o => { if (o.isMesh) { const b = new THREE.Box3().setFromObject(o); if (b.max.x > 0.3) lista.push([o.name, +b.min.x.toFixed(2), +b.max.x.toFixed(2), +b.min.y.toFixed(2), +b.max.y.toFixed(2), +b.min.z.toFixed(2), +b.max.z.toFixed(2)]); } });
    out[s.id] = lista;
  }
  return out;
}
// (regole 100) il ventre della fusoliera sull'asse (|x| < 0,35): per ogni z (passo 0,25) la quota più bassa. Serve al siluro
export function ventreCentrale(m) {
  const v = vertici(m), r = {};
  for (let i = 0; i < v.length; i += 3) {
    if (Math.abs(v[i]) > 0.35) continue;
    const k = (Math.round(v[i + 2] * 4) / 4).toFixed(2);
    if (r[k] === undefined || v[i + 1] < r[k]) r[k] = +v[i + 1].toFixed(3);
  }
  return r;
}
// le viste, in frazioni della dimensione massima dell'aereo (l'aereo sta intero nel quadro, qualunque sia)
const VISTE = {
  sotto: [0.05, -1.05, -0.2], fronte: [0, -0.28, -1.25], tre4: [0.85, -0.45, -0.95], dietro3: [0.85, -0.3, 0.95],
};
export async function lavora(base, lato, ids, opzioni = {}) {
  const r = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true });
  r.setPixelRatio(1); r.setSize(lato, lato); r.setClearColor(0x7da2c0, 1);
  const out = {};
  for (const s of AEREI_GIOCO) {
    if (ids && !ids.includes(s.id)) continue;
    const m = await (s.modello.costruttore === 'mustang' ? caricaMustang() : caricaCaccia(s.id));
    const scena = new THREE.Scene();
    scena.add(new THREE.HemisphereLight(0xcfe0ff, 0x6a6a5a, 1.6));
    const sole = new THREE.DirectionalLight(0xffffff, 2.2); sole.position.set(-20, 30, -10); scena.add(sole);
    const sole2 = new THREE.DirectionalLight(0xffffff, 1.2); sole2.position.set(20, -20, -10); scena.add(sole2);
    scena.add(m);
    const cam = new THREE.PerspectiveCamera(38, 1, 0.1, 200);
    const effetti = new Proxy({}, { get: () => () => {} });
    const ord = creaOrdigni(scena, effetti, cam, m);
    const xs = []; for (let x = 1; x <= 8; x += 0.5) xs.push(x);
    out[s.id] = { carico: s.carico, misure: misura(m, xs), ventreCentrale: ventreCentrale(m), profilo: opzioni.z && opzioni.z[s.id] != null ? profilo(m, opzioni.z[s.id]) : null, foto: {} };
    if (opzioni.misuraSolo) continue;
    ord.montaCarico(s.carico);
    ord.aggiorna({ ord: opzioni.ord || { b: 4, g: 2, r: 8 }, ordigni: [], siluroCarico: opzioni.siluro ? 1 : 0 }, 0, 0.001);
    m.updateMatrixWorld(true);
    const bb = new THREE.Box3().setFromObject(m), c = bb.getCenter(new THREE.Vector3()), D = Math.max(...bb.getSize(new THREE.Vector3()).toArray()) * 0.95;
    for (const [nome, p] of Object.entries(VISTE)) {
      cam.position.set(c.x + p[0] * D, c.y + p[1] * D, c.z + p[2] * D); cam.up.set(0, 1, nome === 'sotto' ? -1 : 0); cam.lookAt(c.x, c.y - 0.2, c.z - 0.3);
      r.render(scena, cam);
      out[s.id].foto[nome] = r.domElement.toDataURL('image/png');
    }
  }
  r.dispose();
  return out;
}
// foto ravvicinate della cabina: il pilota dentro il tettuccio, di fianco, di tre quarti da dietro e dall'alto
export async function pilotaMisure(base, lato, ids) {
  const out = {};
  for (const s of AEREI_GIOCO) {
    const m = await (s.modello.costruttore === 'mustang' ? caricaMustang() : caricaCaccia(s.id));
    m.updateMatrixWorld(true);
    const r = { testa: null, lunghezza: null };
    const inv = new THREE.Matrix4().copy(m.matrixWorld).invert();
    m.traverse(o => {
      if (!o.isMesh) return;
      const b = new THREE.Box3().setFromObject(o).applyMatrix4(inv);
      if (['Vetro', 'Pilota', 'TestaPilota', 'Telaio'].includes(o.name) || o.parent && o.parent.name === 'PostoPilota') r[o.name || o.parent.name] = [b.min.x, b.max.x, b.min.y, b.max.y, b.min.z, b.max.z].map(v => +v.toFixed(2));
    });
    const bb = new THREE.Box3().setFromObject(m); r.aereo = [bb.min.x, bb.max.x, bb.min.y, bb.max.y, bb.min.z, bb.max.z].map(v => +v.toFixed(2));
    let tg = null; m.traverse(o => { if (o.userData && o.userData.testa) tg = o.userData.testa; }); r.testa = tg;
    let nomi = []; m.traverse(o => { if (o.name) nomi.push(o.name); }); r.nomi = nomi.slice(0, 30);
    out[s.id] = r;
  }
  return out;
}
export async function cabine(base, lato, ids) {
  const r = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true });
  r.setPixelRatio(1); r.setSize(lato, lato); r.setClearColor(0x7da2c0, 1);
  const out = {};
  for (const s of AEREI_GIOCO) {
    if (ids && !ids.includes(s.id)) continue;
    const m = await (s.modello.costruttore === 'mustang' ? caricaMustang() : caricaCaccia(s.id));
    const scena = new THREE.Scene();
    scena.add(new THREE.HemisphereLight(0xcfe0ff, 0x6a6a5a, 1.7));
    const sole = new THREE.DirectionalLight(0xffffff, 2.2); sole.position.set(30, 40, -10); scena.add(sole);
    scena.add(m); m.updateMatrixWorld(true);
    const t = m.userData.testa || null, cam = new THREE.PerspectiveCamera(30, 1, 0.05, 100);
    const z = s.tettuccio.pilotaZ, y = (s.occhi ? s.occhi[1] : 1) - 0.1;
    const D = 3.2, foto = {};
    for (const [nome, p] of Object.entries({ fianco: [D, 0.15, 0], dietro3: [D * 0.7, 0.9, D * 0.8], alto: [0.3, D, 0.4], fronte: [0.4, 0.2, -D] })) {
      cam.position.set(p[0], y + p[1], z + p[2]); cam.up.set(0, nome === 'alto' ? 0 : 1, nome === 'alto' ? -1 : 0); cam.lookAt(0, y, z);
      r.render(scena, cam); foto[nome] = r.domElement.toDataURL('image/png');
    }
    out[s.id] = { foto };
  }
  r.dispose();
  return out;
}
