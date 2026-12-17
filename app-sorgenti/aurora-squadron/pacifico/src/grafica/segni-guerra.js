// Aurora Squadron: Pacific 1942 — i segni che la guerra lascia a terra (16/12). Davide: «crateri e incendi dopo gli
// attacchi».
//
//  · CRATERI: ogni bomba che cade sulla terra lascia una buca con l'orlo di terra smossa e il bruciato intorno; resta per
//    tutto il volo (fino a 40: i più vecchi lasciano il posto ai nuovi). Una sola chiamata di disegno (InstancedMesh).
//  · BRUCIATO: un edificio che crolla lascia una macchia nera più larga delle macerie e un incendio che dura due minuti
//    (fiamme e una colonna di fumo che si abbassa piano), come i relitti (eff.rogo di grafica/effetti.js).
//  · Gli incendi sono al massimo 10 insieme e da lontano (oltre 4 km) non si accendono: il tetto lo dà la riserva
//    di particelle di effetti.js, non questo file.
// Solo grafica: niente entra nella simulazione, partita e replay non cambiano.

import * as THREE from 'three';
import { quotaSuolo } from '../sim/mondo.js';

const MAX_CRATERI = 40, MAX_ROGHI = 10, DURATA_ROGO = 120, MAX_CHIAZZE = 60;
// (17/12) BRUCIATO a terra dopo ogni scoppio (aerei che si schiantano, mezzi, contraerea, il giocatore): una chiazza nera piatta,
// senza buca, che resta per tutto il volo; una sola chiamata di disegno (InstancedMesh, fino a 60). Quota massima dello scoppio sopra il suolo per lasciarla:
export const ALTEZZA_BRUCIATO = 10;

// un cratere in misura 1: tre anelli (buca, orlo, bruciato che sfuma), colore e alfa per vertice
function formaCratere() {
  const N = 18, v = [], c = [], ind = [];
  const anelli = [   // [raggio, altezza, r, g, b, alfa]
    [0.0, -0.55, 0.10, 0.08, 0.07, 1], [0.45, -0.35, 0.14, 0.11, 0.09, 1], [0.70, 0.30, 0.50, 0.41, 0.30, 1],
    [0.88, 0.06, 0.16, 0.13, 0.10, 0.97], [1.7, 0.0, 0.10, 0.09, 0.08, 0.55], [2.6, 0.0, 0.08, 0.07, 0.06, 0],
  ];
  for (const [r, y, R, G, B, A] of anelli) {
    if (r === 0) { v.push(0, y, 0); c.push(R, G, B, A); continue; }
    for (let k = 0; k < N; k++) {
      const a = k / N * Math.PI * 2, j = 1 + 0.12 * Math.sin(a * 3 + r * 7) + 0.07 * Math.sin(a * 5);   // bordo irregolare
      v.push(Math.cos(a) * r * j, y, Math.sin(a) * r * j); c.push(R, G, B, A);
    }
  }
  for (let k = 0; k < N; k++) ind.push(0, 1 + (k + 1) % N, 1 + k);
  for (let a = 0; a < anelli.length - 2; a++) {
    const o0 = 1 + a * N, o1 = o0 + N;
    for (let k = 0; k < N; k++) { const k2 = (k + 1) % N; ind.push(o0 + k, o0 + k2, o1 + k, o0 + k2, o1 + k2, o1 + k); }
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(v, 3));
  g.setAttribute('color', new THREE.Float32BufferAttribute(c, 4));
  g.setIndex(ind);
  g.computeVertexNormals();
  return g;
}

// una chiazza bruciata in misura 1: disco a bordo irregolare, nero e fitto al centro, che sfuma nel suolo; un po' di cenere chiara in mezzo
function formaChiazza() {
  const N = 20, v = [0, 0, 0], c = [0.04, 0.035, 0.03, 1], ind = [];
  const anelli = [[0.4, 0.05, 0.045, 0.04, 1], [0.75, 0.07, 0.06, 0.05, 0.92], [1.05, 0.09, 0.08, 0.07, 0.6], [1.4, 0.1, 0.09, 0.08, 0]];
  for (const [r, R, G, B, A] of anelli) for (let k = 0; k < N; k++) {
    const a = k / N * Math.PI * 2, j = 1 + 0.22 * Math.sin(a * 3 + r * 5) + 0.12 * Math.sin(a * 7 + 1) + 0.08 * Math.sin(a * 11);
    v.push(Math.cos(a) * r * j, 0, Math.sin(a) * r * j); c.push(R, G, B, A);
  }
  for (let k = 0; k < N; k++) ind.push(0, 1 + (k + 1) % N, 1 + k);
  for (let a = 0; a < anelli.length - 1; a++) {
    const o0 = 1 + a * N, o1 = o0 + N;
    for (let k = 0; k < N; k++) { const k2 = (k + 1) % N; ind.push(o0 + k, o0 + k2, o1 + k, o0 + k2, o1 + k2, o1 + k); }
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(v, 3));
  g.setAttribute('color', new THREE.Float32BufferAttribute(c, 4));
  g.setIndex(ind);
  g.computeVertexNormals();
  return g;
}

// eff: gli effetti (serve solo rogo); mondo: per la quota del suolo
export function creaSegniGuerra(mondo, eff) {
  const mat = new THREE.MeshLambertMaterial({ vertexColors: true, transparent: true, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -5, polygonOffsetUnits: -5 });
  const crateri = new THREE.InstancedMesh(formaCratere(), mat, MAX_CRATERI);
  crateri.count = 0; crateri.frustumCulled = false; crateri.name = 'crateri'; crateri.receiveShadow = true; crateri.userData.senzaOmbra = true;
  const m4 = new THREE.Matrix4(), qq = new THREE.Quaternion(), su = new THREE.Vector3(0, 1, 0), p = new THREE.Vector3(), s = new THREE.Vector3(), col = new THREE.Color(1, 1, 1);
  const chiazze = new THREE.InstancedMesh(formaChiazza(), mat, MAX_CHIAZZE);
  chiazze.count = 0; chiazze.visible = false; chiazze.frustumCulled = false; chiazze.name = 'chiazze'; chiazze.receiveShadow = true; chiazze.userData.senzaOmbra = true;
  let prossimo = 0, prossima = 0;
  const roghi = [];
  let ultimo = 0;

  // un cratere dove cade una bomba (raggio r in metri); solo sulla terra
  function cratere(x, z, r = 8 + Math.random() * 4) {
    const y = quotaSuolo(mondo, x, z);
    if (y < 0.6) return;
    qq.setFromAxisAngle(su, Math.random() * 6.28);
    m4.compose(p.set(x, y + 0.06, z), qq, s.set(r, Math.min(1.8, r / 6), r));
    crateri.setMatrixAt(prossimo, m4);
    prossimo = (prossimo + 1) % MAX_CRATERI;
    crateri.count = Math.min(MAX_CRATERI, crateri.count + 1);
    crateri.instanceMatrix.needsUpdate = true;
    crateri.computeBoundingSphere();
  }
  // lo scoppio di un lampo `l` ({ x, y, z, aereo, fx, fz }) a terra: chiazza bruciata, lunga lungo la rotta se è un aereo che si schianta.
  // Torna true se l'ha lasciata. Niente in acqua (quota < 0,6) né in alto (scoppi in aria, ponte della portaerei)
  function bruciatoAScoppio(l) {
    const y = quotaSuolo(mondo, l.x, l.z);
    if (y < 0.6 || l.y - y > ALTEZZA_BRUCIATO) return false;
    const r = (l.aereo ? 9 : 6) * (0.8 + Math.random() * 0.5), yaw = l.aereo && (l.fx || l.fz) ? Math.atan2(l.fx, l.fz) : Math.random() * 6.28;
    qq.setFromAxisAngle(su, yaw);
    m4.compose(p.set(l.x, y + 0.05, l.z), qq, s.set(r * (l.aereo ? 0.8 : 1), 1, r * (l.aereo ? 1.9 : 1)));
    chiazze.setMatrixAt(prossima, m4);
    prossima = (prossima + 1) % MAX_CHIAZZE;
    chiazze.count = Math.min(MAX_CHIAZZE, chiazze.count + 1); chiazze.visible = true;
    chiazze.instanceMatrix.needsUpdate = true;
    chiazze.computeBoundingSphere();
    return true;
  }
  // un edificio che crolla (e: { x, y, z, r }): macchia nera e incendio
  function bruciato(e) {
    cratere(e.x + (Math.random() - 0.5) * e.r * 0.3, e.z + (Math.random() - 0.5) * e.r * 0.3, Math.max(5, e.r * 0.7));
    if (roghi.length >= MAX_ROGHI) roghi.shift();
    roghi.push({ x: e.x, y: e.y + 1, z: e.z, fino: ultimo + DURATA_ROGO, da: ultimo, forza: Math.min(1.6, 0.7 + e.r * 0.04), r: e.r });
  }
  // un incendio dove si vuole (le bombe: nemici3d.js ne fa uno di 40 s; questo lo allunga)
  function rogo(x, y, z, forza = 1, durata = DURATA_ROGO) {
    if (roghi.length >= MAX_ROGHI) roghi.shift();
    roghi.push({ x, y, z, fino: ultimo + durata, da: ultimo, forza, r: 4 });
  }
  function aggiorna(tempo, dt, camera) {
    ultimo = tempo;
    for (let i = roghi.length - 1; i >= 0; i--) {
      const f = roghi[i];
      if (tempo > f.fino) { roghi.splice(i, 1); continue; }
      f.acc = (f.acc || 0) + dt;
      if (f.acc < 0.32) continue;
      f.acc = 0;
      const dx = f.x - camera.position.x, dz = f.z - camera.position.z;
      if (dx * dx + dz * dz > 4000 * 4000) continue;
      const vita = Math.min(1, (f.fino - tempo) / 30 + 0.25);
      eff.rogo(f.x + (Math.random() - 0.5) * f.r * 0.6, f.y, f.z + (Math.random() - 0.5) * f.r * 0.6, f.forza * vita);
    }
  }
  function svuota() { crateri.count = 0; prossimo = 0; chiazze.count = 0; chiazze.visible = false; prossima = 0; roghi.length = 0; }
  crateri.userData = { ...crateri.userData, cratere, bruciato, bruciatoAScoppio, rogo, aggiorna, svuota, chiazze, quanti: () => ({ crateri: crateri.count, chiazze: chiazze.count, roghi: roghi.length }) };
  void col;
  crateri.add(chiazze);   // figlia dei crateri: sta nella scena e nel gruppo, nessuna chiamata in più da collegare
  return crateri;
}
