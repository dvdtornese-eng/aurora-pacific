// Aurora Squadron: Pacific 1942 — il controllo delle inquadrature del trailer (10/12, giro 5). Solo per le prove
// (?intro=prova, window.__apertura.controlla): si carica a richiesta e nel gioco non c'è.
//
// Davide 10/12 (analisi del trailer): in 6 inquadrature su 16 il soggetto era minuscolo o fuori dal quadro, e una camera
// finiva dentro il muso di un gregario. Qui la regia del trailer gira «a vuoto» (una regia sua, senza fonica e senza
// effetti: la scena vera non cambia), un passo ogni `passo` secondi, e per ogni istante si proietta sullo schermo di adesso
// (le sue misure: PC o telefono dritto) il soggetto dell'inquadratura e tutti gli attori e le navi:
//   - quanto è grande il soggetto: il lato più lungo del suo riquadro sullo schermo, in frazione del lato corto del quadro
//     (un aereo: le estremità delle ali e muso-coda; una nave: prua, poppa e i fianchi);
//   - se si vede (il centro dentro il quadro, davanti alla camera);
//   - la distanza più corta fra la camera e un aereo (le camere attaccate al proprio aereo non contano lui).
// Il soggetto lo dice l'inquadratura (soggetto: nome di un attore, 'portaerei', 'flotta' o null = il più grande in quadro).

import * as THREE from 'three';
import { creaRegia } from './regia.js';

const AEREO = { ala: 5.7, muso: 4.9, su: 1.8 };
// navi: mezza lunghezza, mezza larghezza, altezza (m), per tipo (sim/navi.js: 250, 190, 115, 130 m)
const NAVE = [[125, 18, 40], [95, 10, 30], [58, 6, 22], [65, 9, 20]];

export function controlla({ scena, partita, copione, passo = 1 / 15, minimo = 0.25 }) {
  let ultima = null;
  const finta = {
    renderer: scena.renderer, sole: () => scena.sole(),
    cinepresa: c => { ultima = c; }, inCinepresa: () => false,
    lampi() {}, sparo() {}, cinema() {},
  };
  const regia = creaRegia({ scena: finta, suoni: null, fonica: null, copione });
  const c = scena.renderer.domElement, W = c.clientWidth || innerWidth, H = c.clientHeight || innerHeight;
  const cam = new THREE.PerspectiveCamera(40, W / H, 0.5, 40000);
  const v = new THREE.Vector3(), F = new THREE.Vector3(), R = new THREE.Vector3(), U = new THREE.Vector3(), SU = new THREE.Vector3(0, 1, 0);

  // il riquadro sullo schermo di una scatola orientata (centro, avanti F, destra R, su U, mezze misure), in coordinate
  // normalizzate (−1..1). Torna null se è tutta dietro la camera
  function riquadro(cx, cy, cz, a, b, h) {
    let x0 = Infinity, x1 = -Infinity, y0 = Infinity, y1 = -Infinity, davanti = 0;
    for (const sa of [-1, 1]) for (const sb of [-1, 1]) for (const sh of [-1, 1]) {
      v.set(cx + F.x * a * sa + R.x * b * sb + U.x * h * sh, cy + F.y * a * sa + R.y * b * sb + U.y * h * sh, cz + F.z * a * sa + R.z * b * sb + U.z * h * sh);
      v.applyMatrix4(cam.matrixWorldInverse);
      if (v.z > -0.5) continue;
      davanti++;
      v.applyMatrix4(cam.projectionMatrix);
      x0 = Math.min(x0, v.x); x1 = Math.max(x1, v.x); y0 = Math.min(y0, v.y); y1 = Math.max(y1, v.y);
    }
    if (!davanti) return null;
    // la parte dentro il quadro: un aereo che esce a metà conta per metà
    const cx0 = Math.max(-1, x0), cx1 = Math.min(1, x1), cy0 = Math.max(-1, y0), cy1 = Math.min(1, y1);
    const dentro = cx1 > cx0 && cy1 > cy0;
    // lato più lungo in frazione del lato corto del quadro (l'altezza sul PC, la larghezza sul telefono dritto)
    const lato = dentro ? Math.max((cx1 - cx0) * W, (cy1 - cy0) * H) / 2 / Math.min(W, H) : 0;
    const centro = [(x0 + x1) / 2, (y0 + y1) / 2];
    return { lato, dentro, centro };
  }

  function misuraAttore(at) {
    F.set(at.Fr[0], at.Fr[1], at.Fr[2]).normalize();
    R.crossVectors(F, SU); if (R.lengthSq() < 1e-6) R.set(1, 0, 0); R.normalize();
    U.crossVectors(R, F);
    // la virata: le ali ruotate attorno al muso
    const b = -at.bancoR, cb = Math.cos(b), sb = Math.sin(b);
    const rx = R.x * cb + U.x * sb, ry = R.y * cb + U.y * sb, rz = R.z * cb + U.z * sb;
    const ux = U.x * cb - R.x * sb, uy = U.y * cb - R.y * sb, uz = U.z * cb - R.z * sb;
    R.set(rx, ry, rz); U.set(ux, uy, uz);
    return riquadro(at.pr[0], at.pr[1], at.pr[2], AEREO.muso, AEREO.ala, AEREO.su);
  }
  function misuraNave(n) {
    const [a, b, h] = NAVE[n.tipo] || NAVE[2];
    F.set(n.fx, 0, n.fz).normalize(); R.crossVectors(F, SU).normalize(); U.set(0, 1, 0);
    return riquadro(n.x, h / 2, n.z, a, b, h / 2);
  }

  const set = regia.avvia(partita);
  const fine = copione.durata ?? 36;
  const per = new Map();
  let t = 0, prima = -1;
  for (let k = 0; t <= fine; k++) {
    t = k * passo;
    regia.passo(t, k ? passo : 0);
    const d = regia.copione();
    if (!d || !ultima) continue;
    const i = regia.inquadratura();
    if (!per.has(i)) per.set(i, { i, nome: d.nome, da: d.da, a: Math.min(d.a, fine), soggetto: d.soggetto ?? null, controllo: d.controllo !== false, n: 0, buoni: 0, visto: 0, lati: [], vicino: Infinity, chi: '' });
    const r = per.get(i);
    cam.position.set(ultima.pos[0], ultima.pos[1], ultima.pos[2]);
    cam.up.set(ultima.su[0], ultima.su[1], ultima.su[2]);
    cam.fov = ultima.fov; cam.aspect = W / H; cam.updateProjectionMatrix();
    cam.lookAt(ultima.mira[0], ultima.mira[1], ultima.mira[2]); cam.updateMatrixWorld();
    // le misure di tutti: aerei e navi della prima flottiglia giapponese entro 6 km
    const cose = [];
    for (const at of regia.attori()) {
      if (ultima.cabina && at.d.ruolo === 'eroe') continue;
      const m = misuraAttore(at);
      const dist = Math.hypot(at.pr[0] - ultima.pos[0], at.pr[1] - ultima.pos[1], at.pr[2] - ultima.pos[2]);
      const attaccata = (ultima.cabina || ultima.locale) && at.d.ruolo === 'eroe';
      if (!attaccata && dist < r.vicino) { r.vicino = dist; r.chi = at.nome; }
      if (m) cose.push({ nome: at.nome, ...m });
    }
    for (const n of set.navi) {
      if (!n.vivo || Math.hypot(n.x - ultima.pos[0], n.z - ultima.pos[2]) > 6000) continue;
      const m = misuraNave(n);
      if (m) cose.push({ nome: n.tipo === 0 ? 'portaerei' : 'nave', flotta: true, ...m });
    }
    let sog;
    if (r.soggetto === 'flotta') {
      const navi = cose.filter(x => x.flotta && x.dentro);
      sog = navi.length ? navi.reduce((a, b) => (a.lato > b.lato ? a : b)) : null;
    } else if (r.soggetto) {
      const l = cose.filter(x => x.nome === r.soggetto && x.dentro);
      sog = l.length ? l.reduce((a, b) => (a.lato > b.lato ? a : b)) : null;
    } else {
      const l = cose.filter(x => x.dentro);
      sog = l.length ? l.reduce((a, b) => (a.lato > b.lato ? a : b)) : null;
    }
    r.n++;
    if (sog) { r.visto++; r.lati.push(sog.lato); if (sog.lato >= minimo) r.buoni++; } else r.lati.push(0);
    prima = i;
  }
  regia.ferma();
  const ris = [...per.values()].map(r => {
    const l = r.lati.slice().sort((a, b) => a - b), med = l.length ? l[Math.floor(l.length / 2)] : 0;
    return { i: r.i + 1, nome: r.nome, da: +r.da.toFixed(2), a: +r.a.toFixed(2), soggetto: r.soggetto || '(il più grande)',
      visto: +(r.visto / Math.max(1, r.n)).toFixed(2), grande: +(r.buoni / Math.max(1, r.n)).toFixed(2),
      mediana: +med.toFixed(3), controllo: r.controllo, vicino: Number.isFinite(r.vicino) ? +r.vicino.toFixed(1) : null, chi: r.chi };
  });
  return { W, H, minimo, passo, inquadrature: ris };
}
