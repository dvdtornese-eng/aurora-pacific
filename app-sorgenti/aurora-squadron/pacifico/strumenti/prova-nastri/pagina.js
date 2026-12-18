// La pagina della prova delle scie (strumenti/prova-nastri.mjs): cielo, mare finto, qualche aereo a scatole che vira,
// fuma, cade, e razzi. Usa grafica/effetti.js così com'è, prima e dopo i nastri (16/12): stesse traiettorie, stesso tempo.
import * as THREE from 'three';
import * as EFFETTI from '../../src/grafica/effetti.js';
const { creaEffetti } = EFFETTI;
import { geometriaScia, materialeScia, stendiScia } from '../../src/grafica/traccianti.js';

const canvas = document.getElementById('c');
const renderer = new THREE.WebGLRenderer({ canvas, antialias: true, preserveDrawingBuffer: true });
renderer.setPixelRatio(1);
renderer.setSize(innerWidth, innerHeight, false);
const scena = new THREE.Scene();
scena.background = new THREE.Color('#8fb6d8');
scena.fog = new THREE.FogExp2(new THREE.Color('#bcd3e4'), 0.00012);
const camera = new THREE.PerspectiveCamera(60, innerWidth / innerHeight, 0.5, 20000);
const SOLE = new THREE.Vector3(0.4, 0.8, 0.3).normalize();
scena.add(new THREE.HemisphereLight('#dfefff', '#38506a', 1.4));
const luce = new THREE.DirectionalLight('#fff4e0', 2.2); luce.position.copy(SOLE).multiplyScalar(100); scena.add(luce);
const mare = new THREE.Mesh(new THREE.PlaneGeometry(40000, 40000), new THREE.MeshLambertMaterial({ color: '#1f4f6e' }));
mare.rotation.x = -Math.PI / 2; scena.add(mare);
const eff = creaEffetti(scena, { ombre: 2048, piante: 2000 }, SOLE, 1, camera);

// un aereo a scatole: fusoliera lungo −z, ali larghe 12 m
function aereo(colore) {
  const g = new THREE.Group(), m = new THREE.MeshLambertMaterial({ color: colore });
  g.add(new THREE.Mesh(new THREE.BoxGeometry(1.2, 1.2, 9), m));
  const ala = new THREE.Mesh(new THREE.BoxGeometry(12, 0.25, 2), m); ala.position.z = -0.5; g.add(ala);
  const coda = new THREE.Mesh(new THREE.BoxGeometry(4, 0.2, 1.2), m); coda.position.z = 4; g.add(coda);
  scena.add(g); return g;
}
const vista = { camera, perPixel: 0 };
let tempo = 0, attori = [];
const q = new THREE.Quaternion(), v = new THREE.Vector3(), su = new THREE.Vector3(), m4 = new THREE.Matrix4();

// posa un aereo lungo la direzione f con la «su» u, nella posizione p
function posa(g, p, f, u) {
  m4.lookAt(new THREE.Vector3(), f.clone().negate(), u); g.quaternion.setFromRotationMatrix(m4); g.position.copy(p);
  g.updateMatrixWorld();
}
const PUNTA = [new THREE.Vector3(-6, 0, -0.5), new THREE.Vector3(6, 0, -0.5)];

const SCENE = {
  // uno Zero in virata stretta (raggio 260 m a 150 m/s, quasi 9 g) che entra e esce dalla virata; la camera di lato e dietro
  virata(t0) {
    const g = aereo('#c9c4a8'), chi = [{}, {}];
    const c = new THREE.Vector3(0, 900, 0), R = 260, V = 150;
    camera.position.set(-60, 990, -40);
    return (t, dt) => {
      const a = t * V / R, p = new THREE.Vector3(c.x + Math.cos(a) * R, c.y + Math.sin(t * 0.6) * 25, c.z + Math.sin(a) * R);
      const f = new THREE.Vector3(-Math.sin(a), 0, Math.cos(a));
      const verso = c.clone().sub(p).setY(0).normalize();
      const u = new THREE.Vector3(0, 1, 0).multiplyScalar(0.18).add(verso).normalize();
      posa(g, p, f, u);
      // la virata si allenta tra 3,2 e 4 s (la scia si assottiglia e sparisce)
      const forza = t < 3.2 ? 1 : Math.max(0, 1 - (t - 3.2) / 0.8);
      if (forza > 0.03) PUNTA.forEach((pt, k) => { v.copy(pt).applyMatrix4(g.matrixWorld); eff.condensa(v.x, v.y, v.z, chi[k], forza); });
      else { chi[0] = {}; chi[1] = {}; }
      // la camera dentro la virata, poco più in alto: guarda un po' dietro l'aereo, così si vede la scia che curva
      camera.lookAt(p.clone().addScaledVector(f, -70));
    };
  },
  // la virata vista da dietro, come nella camera del gioco (inseguimento a 40 m)
  dietro(t0) {
    const g = aereo('#c9c4a8'), chi = [{}, {}];
    const c = new THREE.Vector3(0, 900, 0), R = 260, V = 150;
    return (t, dt) => {
      const a = t * V / R, p = new THREE.Vector3(c.x + Math.cos(a) * R, c.y, c.z + Math.sin(a) * R);
      const f = new THREE.Vector3(-Math.sin(a), 0, Math.cos(a));
      const verso = c.clone().sub(p).setY(0).normalize();
      const u = new THREE.Vector3(0, 1, 0).multiplyScalar(0.18).add(verso).normalize();
      posa(g, p, f, u);
      PUNTA.forEach((pt, k) => { v.copy(pt).applyMatrix4(g.matrixWorld); eff.condensa(v.x, v.y, v.z, chi[k], 1); });
      const a2 = a - 0.16, pc = new THREE.Vector3(c.x + Math.cos(a2) * R, c.y, c.z + Math.sin(a2) * R).addScaledVector(u, 7);
      camera.position.copy(pc); camera.up.copy(u); camera.lookAt(p.clone().addScaledVector(f, 60));
    };
  },
  // uno colpito che fuma (grigio, poi nero) e uno che cade in fiamme, che si incrociano davanti alla camera
  fumo(t0) {
    const g1 = aereo('#c9c4a8'), g2 = aereo('#c9c4a8'), a1 = {}, a2 = {};
    camera.position.set(0, 830, 260); camera.lookAt(0, 815, 0);
    return (t, dt) => {
      const p1 = new THREE.Vector3(-500 + t * 140, 830 + Math.sin(t) * 10, -60), f1 = new THREE.Vector3(1, 0, 0);
      posa(g1, p1, f1, new THREE.Vector3(0, 1, 0));
      eff.fumata(p1.x - 3, p1.y, p1.z, a1, t < 2 ? 1 : 1.5, t < 2 ? 0.3 : 1);
      const p2 = new THREE.Vector3(450 - t * 120, 900 - t * t * 9, 80 - t * 15), f2 = new THREE.Vector3(-120, -t * 18, -15).normalize();
      posa(g2, p2, f2, new THREE.Vector3(0.3, 1, 0).normalize());
      eff.scia(p2.x - f2.x * 3, p2.y - f2.y * 3, p2.z - f2.z * 3, 1, a2);
    };
  },
  // razzi: due coppie che partono da sotto le ali verso il mare, viste di lato
  razzi(t0) {
    const razzi = [];
    camera.position.set(200, 470, 230); camera.lookAt(170, 400, 0);
    let fuoco = 0, fumoTra = 0;
    return (t, dt) => {
      if (fuoco < 4 && t > fuoco * 0.25) {
        const lato = fuoco % 2 ? 1 : -1;
        razzi.push({ x: 3 * lato, y: 500, z: fuoco * 2, vx: 230, vy: -110, vz: 0, o: {} }); fuoco++;
      }
      fumoTra -= dt;
      for (const r of razzi) {
        r.vy -= 4 * dt; r.x += r.vx * dt; r.y += r.vy * dt; r.z += r.vz * dt;
        if (r.y < 30) continue;
        if (eff.nastro) eff.nastro(r.o, r.x, r.y, r.z, 'razzo');
        else if (fumoTra <= 0) eff.fumo.lancia(r.x, r.y, r.z, (Math.random() - 0.5) * 0.8, 0.4 + Math.random() * 0.6, (Math.random() - 0.5) * 0.8,
          0.35, 1.7, 1.5 + Math.random() * 0.6, eff.COL.fumoChiaro, eff.COL.fumoGrigio, 0.55, 0, 0.4);
      }
      if (fumoTra <= 0) fumoTra = 0.028;
    };
  },
  // uno scoppio in aria: i detriti che volano via col loro fumo
  scoppio(t0) {
    camera.position.set(0, 604, 90); camera.lookAt(0, 602, 0);
    let fatto = false;
    return () => { if (!fatto) { fatto = true; eff.esplodi(0, 600, 0, 1.2, false); } };
  },

  // (17/12) un duello visto da dietro: uno Zero a 180 m, i traccianti del giocatore (due scie per ala) che lo prendono,
  // colpi con lampo e scintille sulle ali, fumo che parte; di lato la raffica sul mare
  sparo(t0) {
    const g = aereo('#c9c4a8'), geo = geometriaScia(), mat = materialeScia(1.4), colpi = [], a1 = {};
    const mesh = () => { const m = new THREE.Mesh(geo, mat); m.matrixAutoUpdate = false; m.frustumCulled = false; scena.add(m); return m; };
    camera.position.set(0, 900, 0); camera.up.set(0, 1, 0);
    let t1 = 0, ncolpi = 0;
    const perPixel = () => 2 * Math.tan(camera.fov * Math.PI / 360) / innerHeight;
    return (t, dt) => {
      const zz = new THREE.Vector3(14 * Math.sin(t * 0.7), 903 + 4 * Math.sin(t * 1.3), -190 + 6 * Math.sin(t));
      posa(g, zz, new THREE.Vector3(0.12, 0, -1).normalize(), new THREE.Vector3(Math.sin(t * 0.7) * 0.4, 1, 0).normalize());
      camera.lookAt(0, 902, -100);
      t1 -= dt;
      if (t1 <= 0) { t1 = 0.05;
        for (const lx of [-3.6, 3.6, -2.6, 2.6]) colpi.push({ m: mesh(), x: lx, y: 898.5, z: -4, vx: -lx * 0.02, vy: 0.4, vz: -870, t: 0 }); }
      for (let i = colpi.length - 1; i >= 0; i--) {
        const c = colpi[i]; c.t += dt; c.x += c.vx * dt; c.y += c.vy * dt; c.z += c.vz * dt;
        const bersaglio = c.z < zz.z + 4;
        if (bersaglio || c.t > 0.5) { scena.remove(c.m); colpi.splice(i, 1);
          if (bersaglio && Math.random() < 0.5) { eff.colpo(zz.x + (Math.random() - 0.5) * 10, zz.y + (Math.random() - 0.5), zz.z + 4, 'aereo'); ncolpi++; if (ncolpi > 6) eff.fumata(zz.x - 3, zz.y, zz.z, a1, 1.2, 0.6); }
          continue; }
        stendiScia(c.m.matrix, c.x, c.y, c.z, c.vx, c.vy, c.vz, camera.position, perPixel(), 3.2, 0.05, 40);
      }
    };
  },
  // la raffica sul mare da bassa quota: getti d'acqua e schiuma, camera dietro le traiettorie
  mare(t0) {
    camera.position.set(0, 60, 0); camera.lookAt(0, 20, -300);
    let t1 = 0;
    return (t, dt) => {
      t1 -= dt;
      if (t1 <= 0) { t1 = 0.045; const z = -150 - t * 70 - Math.random() * 20; eff.colpo((Math.random() - 0.5) * 6 + Math.sin(t) * 10, 0, z, 'mare'); }
    };
  },
  // la contraerea: cinque scoppi di flak davanti (da 150 m), camera ferma
  flak(t0) {
    camera.position.set(0, 900, 0); camera.lookAt(0, 905, -400);
    let n = 0;
    return (t) => { if (t > n * 0.35 && n < 5) { eff.flak(-60 + n * 40, 905 + (n % 2) * 25, -150 - n * 40); n++; } };
  },
  // un aereo che cade in mare: tuffo, getti, schiuma
  tuffo(t0) {
    camera.position.set(30, 8, 80); camera.lookAt(0, 12, 0);
    let fatto = false;
    return () => { if (!fatto) { fatto = true; eff.tuffo(0, 0, 1.3, 0, -1); } };
  },
  // (18/12) un relitto che brucia: fuoco e colonna di fumo a nastro, camera bassa a 80 m
  relitto(t0) {
    camera.position.set(30, 14, 70); camera.lookAt(0, 22, 0);
    let fatto = false;
    return () => { if (!fatto) { fatto = true; eff.schianto(0, 2, 0, 1.4, 1, 0, false); } eff.rogo(0, 2, 0, 1, false); };
  },
  // (18/12) una nave grossa in fiamme vista da 280 m: quattro incendi sul ponte, le colonne si piegano col vento (gli alisei)
  nave(t0) {
    if (EFFETTI.VENTO_ARIA) { EFFETTI.VENTO_ARIA.x = -3.2; EFFETTI.VENTO_ARIA.z = 2.2; }
    camera.position.set(230, 35, -150); camera.lookAt(0, 70, 0);
    return (t) => { for (const x of [-60, -20, 25, 70]) if (Math.random() < 0.5) eff.rogo(x, 14, 0, 1.4, true); };
  },
  // (18/12) un siluro nella fiancata: la colonna d'acqua stretta e alta (prima: la colonna di una bomba)
  siluro(t0) {
    camera.position.set(110, 22, 150); camera.lookAt(0, 30, 0);
    let fatto = false;
    return () => { if (!fatto) { fatto = true; if (eff.siluro) eff.siluro(0, 0); else eff.colonna(0, 0, 1.6); } };
  },
  // (18/12) due bombardieri a 1500 m: le scie bianche lunghe dalle estremità delle ali (solo dopo)
  alta(t0) {
    const g1 = aereo('#6f7a5c'), g2 = aereo('#6f7a5c'), c1 = [{}, {}], c2 = [{}, {}];
    g1.scale.setScalar(2.2); g2.scale.setScalar(2.2);
    camera.position.set(-120, 1480, 160); camera.lookAt(-300, 1500, -80);
    return (t) => {
      const f = new THREE.Vector3(1, 0, 0);
      [[g1, c1, 0], [g2, c2, 70]].forEach(([g, c, dz]) => {
        posa(g, new THREE.Vector3(-1500 + t * 75, 1500, -dz), f, new THREE.Vector3(0, 1, 0));
        PUNTA.forEach((pt, k) => { v.copy(pt).multiplyScalar(2.2).applyMatrix4(g.matrixWorld); if (eff.condensaAlta) eff.condensaAlta(v.x, v.y, v.z, c[k], 1); });
      });
    };
  },
  // le gomme sulla pista: due ruote che toccano e strisciano (solo dopo: prima erano sbuffi di rullaggio.js)
  gomme(t0) {
    camera.position.set(-30, 6, 40); camera.lookAt(10, 1, 0);
    const a = {}, b = {};
    return (t) => {
      const x = -40 + t * 55 - t * t * 4;
      if (t < 1.4) {
        if (eff.nastro) { eff.nastro(a, x, 0.35, -1.9, 'gomma', 1, 1); eff.nastro(b, x, 0.35, 1.9, 'gomma', 1, 1); }
        else for (const z of [-1.9, 1.9]) eff.fumo.lancia(x, 0.2, z, 1.5, 0.7, 0, 0.6, 2.8, 2, eff.COL.fumoChiaro, eff.COL.fumoGrigio, 0.6, -0.12, 0.9);
      }
    };
  },
};

let passo = null;
window.prova = {
  pronta: true, _eff: eff, _T: THREE, _cam: camera, _scena: scena,
  scena(nome) { passo = SCENE[nome](0); tempo = 0; },
  // avanza di n passi da 1/60 s senza disegnare
  avanza(n) {
    for (let i = 0; i < n; i++) {
      const dt = 1 / 60; tempo += dt;
      passo(tempo, dt);
      camera.updateMatrixWorld();
      vista.perPixel = 2 * Math.tan(camera.fov * Math.PI / 360) / innerHeight;
      eff.aggiorna(dt, vista);
    }
  },
  disegna() { renderer.render(scena, camera); return canvas.toDataURL('image/jpeg', 0.9); },
  quanti: () => `${eff.quanti()} (punti dei nastri ${eff.nastri ? eff.nastri.quanti() : '-'}, camera ${camera.position.toArray().map(Math.round)})`,
};
