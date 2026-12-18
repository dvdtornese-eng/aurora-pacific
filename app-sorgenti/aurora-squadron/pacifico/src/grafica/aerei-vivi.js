// Aurora Squadron: Pacific 1942 — gli aerei della battaglia visti da vicino, col pilota dentro (13/12, W5a). Solo grafica.
//
// Davide (12/12): «all'interno dei nemici dell'animazione iniziale non ci sono i piloti, quindi devi aggiungere i piloti,
// anche quelli devono essere animati». Gli aerei della battaglia (nemici3d.js) sono istanze di un guscio solo, col
// tettuccio dipinto e opaco. Quelli abbastanza vicini da vederci dentro si disegnano invece con un aereo «vivo»: lo stesso
// guscio senza il tettuccio dipinto, un tettuccio di vetro col telaio, la cabina e il pilota con lo scheletro
// (grafica/pilota-vivo.js). Ce ne sono pochi (PC 6, telefono 3), passano da un aereo all'altro seguendo chi è più vicino.
//   zero, zero2   il pilota giapponese; il tettuccio a serra dello Zero (il file verde ce l'ha aperto a metà: si richiude)
//   p51           il pilota americano (i gregari)
// Misure in metri sulla copia per il volo (grafica/carrelli.js, perVolo: già raddrizzata), prese di fianco e da sopra:
//   da, a       dove comincia il parabrezza e dove finisce il vetro (z) · arco: l'arco fra parabrezza e tettuccio
//   bordo       [z, y] il bordo della cabina: quello che sta sopra, nella larghezza xmax e sotto alto, si toglie dal guscio
//   cima        [z, y] il profilo del vetro · pianta: [z, mezza larghezza] sul bordo · quadro: 2 = tondo, 4 = squadrato
//   archi, correnti   le centine del telaio (z) e i correnti per il lungo (gradi dal bordo destro, 90 = in cima)
//   pilotaZ, palpebra, telaio   come in tettuccio.js (creaTettuccioDalFile)

import * as THREE from 'three';
import { tagliaPiano } from './taglio.js';
import { spezzata, colorata, unisci, lungo, piano, geometriaDentro, geometriaPiastra, materialeVetro, PIASTRA_MESHY } from './tettuccio.js';
import { caricaPilota, creaPilota, ordine, carico, gabbiaVetro } from './pilota-vivo.js';

export const VIVI = {
  zero: { pilota: 'giap', da: -2.5, arco: -1.72, a: -0.06, xmax: 0.46, alto: 1.25,
    bordo: [[-2.52, 0.72], [-2.3, 0.64], [-2.0, 0.575], [-1.67, 0.54], [-0.9, 0.5], [-0.04, 0.515]],
    cima: [[-2.5, 0.745], [-1.97, 1.09], [-1.6, 1.14], [-1.15, 1.15], [-0.75, 1.11], [-0.4, 1.05], [-0.06, 0.96]],
    pianta: [[-2.5, 0.12], [-2.3, 0.26], [-2.0, 0.36], [-1.7, 0.378], [-1.0, 0.372], [-0.5, 0.378], [-0.06, 0.37]],
    quadro: 2.5, archi: [-1.97, -1.72, -1.36, -0.94, -0.5, -0.09], correnti: [42, 138], pilotaZ: -1.12, palpebra: 0.7, telaio: '#2c4632' },
  zero2: { pilota: 'giap', da: -1.96, arco: -1.53, a: 0.3, xmax: 0.46, alto: 1.1,
    bordo: [[-1.98, 0.6], [-1.85, 0.53], [-1.5, 0.51], [0.0, 0.51], [0.32, 0.58]],
    cima: [[-1.96, 0.72], [-1.7, 0.965], [-1.5, 1.03], [-1.15, 1.06], [-0.7, 1.02], [-0.35, 0.93], [0.0, 0.81], [0.3, 0.645]],
    pianta: [[-1.96, 0.2], [-1.85, 0.33], [-1.5, 0.37], [-1.1, 0.38], [-0.35, 0.34], [0.03, 0.32], [0.3, 0.2]],
    quadro: 2.5, archi: [-1.7, -1.53, -1.15, -0.72, -0.36, 0.0], correnti: [42, 138], pilotaZ: -1.0, palpebra: 0.66, telaio: '#b9bab0' },
  p51: { pilota: 'usa', da: -1.44, arco: -0.97, a: 0.73, xmax: 0.45, alto: 1.1,
    bordo: [[-1.46, 0.46], [-1.25, 0.32], [-1.0, 0.28], [-0.96, 0.28], [-0.9, 0.365], [0.0, 0.415], [0.75, 0.465]],
    cima: [[-1.44, 0.49], [-0.97, 0.8], [-0.7, 0.88], [-0.42, 0.9], [-0.1, 0.865], [0.22, 0.765], [0.5, 0.63], [0.73, 0.49]],
    pianta: [[-1.44, 0.19], [-1.25, 0.31], [-1.0, 0.35], [-0.5, 0.352], [0.0, 0.335], [0.43, 0.285], [0.65, 0.19], [0.73, 0.12]],
    quadro: 2.3, archi: [-0.97], correnti: [], montanti: [62, 118], pilotaZ: -0.5, palpebra: 0.44, telaio: '#b9bdc0' },
};
// quanto dev'essere grande sullo schermo il pilota (pixel) perché valga la pena di vederlo, e la distanza massima (m): nel
// trailer il teleobiettivo avvicina
const PIXEL = 9, LONTANO = { gioco: 150, trailer: 320 };

// ---------------------------------------------------------------- il tettuccio

// la cima: punti lisciati con una curva (dritta sul parabrezza, dalla prima chiave alla seconda)
function profilo(tab) {
  return z => {
    let i = 0;
    while (i < tab.length - 2 && z > tab[i + 1][0]) i++;
    const p1 = tab[i], p2 = tab[i + 1], p0 = tab[Math.max(0, i - 1)], p3 = tab[Math.min(tab.length - 1, i + 2)], h = p2[0] - p1[0];
    const u = THREE.MathUtils.clamp((z - p1[0]) / h, 0, 1);
    if (i === 0) return p1[1] + (p2[1] - p1[1]) * u;
    const m1 = (p2[1] - p0[1]) / (p2[0] - p0[0]) * h, m2 = (p3[1] - p1[1]) / (p3[0] - p1[0]) * h, u2 = u * u, u3 = u2 * u;
    return (2 * u3 - 3 * u2 + 1) * p1[1] + (u3 - 2 * u2 + u) * m1 + (-2 * u3 + 3 * u2) * p2[1] + (u3 - u2) * m2;
  };
}

// corpo: la geometria per il volo (con l'indice). Torna { corpo, dentro, vetro, testa } (geometrie nuove; corpo senza il
// tettuccio dipinto), tutto nel riferimento dell'aereo
function scoperchia(origine, M) {
  const corpo = origine.clone();
  if (!corpo.index) corpo.setIndex(Array.from({ length: corpo.attributes.position.count }, (_, i) => i));
  const bordo = z => spezzata(M.bordo, z), cima = profilo(M.cima), largo = z => spezzata(M.pianta, z);
  const zona = c => Math.abs(c.x) < M.xmax && c.y < M.alto && c.z > M.da - 0.02 && c.z < M.a + 0.02, n = new THREE.Vector3();
  for (let i = 1; i < M.bordo.length; i++) {
    const [z0, y0] = M.bordo[i - 1], [z1, y1] = M.bordo[i];
    tagliaPiano(corpo, new THREE.Plane().setFromNormalAndCoplanarPoint(n.set(0, z1 - z0, -(y1 - y0)).normalize(), new THREE.Vector3(0, y0, z0)),
      c => zona(c) && c.z > z0 - 0.03 && c.z < z1 + 0.03);
  }
  const sopra = c => Math.abs(c.x) < M.xmax && c.y < M.alto && c.y > bordo(c.z) - 0.08;
  for (const z of [M.da, M.a]) tagliaPiano(corpo, new THREE.Plane(new THREE.Vector3(0, 0, 1), -z), sopra);
  const p = corpo.attributes.position, idx = corpo.index.array, resto = [], v = new THREE.Vector3(), c = new THREE.Vector3();
  for (let t = 0; t < idx.length; t += 3) {
    c.set(0, 0, 0);
    for (let k = 0; k < 3; k++) c.add(v.fromBufferAttribute(p, idx[t + k]));
    c.multiplyScalar(1 / 3);
    // l'antenna che spunta dal vetro resta (sottile, in mezzo, sopra la cima)
    if (zona(c) && c.y > bordo(c.z) && c.z > M.da && c.z < M.a && !(Math.abs(c.x) < 0.06 && c.y > cima(c.z) + 0.02)) continue;
    resto.push(idx[t], idx[t + 1], idx[t + 2]);
  }
  corpo.setIndex(resto);
  corpo.computeBoundingSphere();

  // un punto del vetro: th da 0 (bordo destro) a π (bordo sinistro) passando per la cima, superellisse (M.quadro)
  const punto = (z, th, fuori = 0) => {
    const b = bordo(z) - 0.004, co = Math.cos(th), si = Math.sin(th), e = 2 / M.quadro;
    return new THREE.Vector3((largo(z) + 0.008 + fuori) * Math.sign(co) * Math.pow(Math.abs(co), e), b + (cima(z) + fuori - b) * Math.pow(Math.abs(si), e), z);
  };
  const vetroP = [], vetroI = [], GIRI = 16;
  // parabrezza e tettuccio a parte: lo spigolo dell'arco resta vivo
  for (const [z0, z1, righe] of [[M.da, M.arco, 4], [M.arco, M.a, 14]]) {
    const base = vetroP.length / 3;
    for (let r = 0; r <= righe; r++) for (let k = 0; k <= GIRI; k++) vetroP.push(...punto(z0 + (z1 - z0) * r / righe, Math.PI * k / GIRI).toArray());
    for (let r = 0; r < righe; r++) for (let k = 0; k < GIRI; k++) {
      const a = base + r * (GIRI + 1) + k, b = a + GIRI + 1;
      vetroI.push(a, a + 1, b, a + 1, b + 1, b);
    }
  }
  const vetro = new THREE.BufferGeometry();
  vetro.setAttribute('position', new THREE.Float32BufferAttribute(vetroP, 3)); vetro.setIndex(vetroI); vetro.computeVertexNormals();

  // dentro e telaio in una geometria sola, a colori: una chiamata di disegno
  const zt = M.pilotaZ, testa = [0, cima(zt) - 0.2, zt], pezzi = [];
  const tubo = (punti, r) => pezzi.push(colorata(lungo(punti, r, 5), M.telaio));
  for (const z of M.archi) tubo(Array.from({ length: 13 }, (_, k) => punto(z, Math.PI * k / 12, 0.004)), 0.014);
  const fila = (z0, z1, f, passi = 12) => Array.from({ length: passi + 1 }, (_, k) => f(z0 + (z1 - z0) * k / passi));
  for (const g of M.correnti) tubo(fila(M.arco, M.a, z => punto(z, g * Math.PI / 180, 0.004)), 0.01);
  for (const g of M.montanti || M.correnti) tubo(fila(M.da, M.arco, z => punto(z, g * Math.PI / 180, 0.004), 4), 0.011);
  for (const l of [0, Math.PI]) tubo(fila(M.da, M.a, z => punto(z, l, 0.003)), 0.013);
  const F = { DA: M.da, ARCO: M.arco, A: M.a, bordo, giu: Math.min(...M.bordo.map(b => b[1])) - 0.55, PALPEBRA: M.palpebra };
  pezzi.push(...geometriaDentro(largo, zt, F), geometriaPiastra(PIASTRA_MESHY).translate(...testa));
  // la paratia in fondo, dove il vetro finisce sulla schiena: un ventaglio visto dalle due parti
  const fondo = [], zp = M.a - 0.02, q = [new THREE.Vector3(0, bordo(zp) - 0.02, zp)];
  for (let k = 0; k < 12; k++) for (const [a, b] of [[k, k + 1], [k + 1, k]]) for (const w of [q[0], punto(zp, Math.PI * a / 12, -0.006), punto(zp, Math.PI * b / 12, -0.006)]) fondo.push(w.x, w.y, w.z);
  pezzi.push(piano(fondo, '#23282a'));
  return { corpo, dentro: unisci(pezzi), vetro, testa };
}

// ---------------------------------------------------------------- gli aerei vivi

// q: la qualità (scena.js). nemici3d.js chiama modello() quando arriva un aereo, poi a ogni fotogramma scegli() e disegna().
// compila: (gruppo) → promessa (scena.js), prepara i programmi di un gruppo prima che si veda
export function creaAereiVivi(scena, q, compila = null) {
  const POSTI = q.ombre >= 2048 ? 6 : 3;
  const tipi = {}, vivi = [];        // tipi: nome → { corpo, dentro, vetro, testa, dati }, vivi: gli aerei pronti
  const matDentro = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.8, metalness: 0.05, side: THREE.DoubleSide, emissive: 0x1c2220 });
  let matVetro = null, orologio = 0;
  const bianco = new THREE.Color(1, 1, 1), qA = new THREE.Quaternion(), vS = new THREE.Vector3(), vT = new THREE.Vector3(), mI = new THREE.Matrix4();

  // il modello per il volo è arrivato (nemici3d.js): si prepara il suo tettuccio quando c'è anche il pilota
  function modello(nome, geometria, materiale) {
    const M = VIVI[nome];
    if (!M) return;
    caricaPilota(M.pilota).then(dati => {
      if (!dati) return;
      if (!matVetro) matVetro = materialeVetro();
      const s = scoperchia(geometria, M);
      // (15/12) la forma del vetro attorno alla testa: il pilota ci tiene dentro mani e gomiti (pilota-vivo.js)
      const gabbia = gabbiaVetro(s.vetro, new THREE.Matrix4().makeTranslation(-s.testa[0], -s.testa[1], -s.testa[2]));
      tipi[nome] = { ...s, materiale, dati, gabbia };
      // (15/12) il primo aereo vivo di ogni tipo si fa subito, nascosto, e se ne compilano i programmi: nel trailer il primo
      // Zero vicino (12,1 s) compilava lo shader del pilota a metà ripresa (uno scatto). Le texture no (sarebbero quelle di
      // tutti gli aerei, anche di quelli che non si vedranno): quelle del trailer salgono al suo via (gruppi, per
      // scena.preparaTrailer), le altre quando l'aereo si vede. Resta fra i vivi e serve al primo che si avvicina (scegli)
      if (compila) compila(nuovo(nome).gruppo);
    }).catch(e => console.warn('[aerei-vivi]', nome, e));
  }

  function nuovo(nome) {
    const T = tipi[nome], gruppo = new THREE.Group();
    // il corpo è un'istanza sola: stesso materiale e stesso programma degli altri aerei, con la tinta della squadra
    const corpo = new THREE.InstancedMesh(T.corpo, T.materiale, 1);
    corpo.setMatrixAt(0, mI); corpo.setColorAt(0, bianco);
    corpo.castShadow = !!q.ombre;
    const pilota = creaPilota(T.dati, Math.random(), T.gabbia);
    pilota.maglia.position.set(...T.testa);
    const vetro = new THREE.Mesh(T.vetro, matVetro); vetro.renderOrder = 1;
    gruppo.add(corpo, new THREE.Mesh(T.dentro, matDentro), pilota.maglia, vetro);
    gruppo.matrixAutoUpdate = false; gruppo.visible = false;
    scena.add(gruppo);
    const v = { nome, gruppo, corpo, pilota, g: null, aereo: null, banco: 0 };
    vivi.push(v);
    return v;
  }

  // a ogni fotogramma: chi si disegna vivo. fila: gli aerei dal più vicino ({ a, v, d2 }, v l'indice in `nomi`)
  const scelti = new Map();          // aereo → il suo posto
  function scegli(fila, nomi, perPixel, trailer, dt) {
    orologio += dt; scelti.clear();
    const lim = Math.min(trailer ? LONTANO.trailer : LONTANO.gioco, 0.9 / (PIXEL * Math.max(1e-6, perPixel)));
    for (const e of fila) {
      if (scelti.size >= POSTI || e.d2 > lim * lim) break;
      if (tipi[nomi[e.v]]) scelti.set(e.a, nomi[e.v]);
    }
    // chi c'era resta al suo posto (il pilota non riparte da capo), gli altri posti si liberano
    for (const v of vivi) if (v.aereo && scelti.get(v.aereo) === v.nome) scelti.set(v.aereo, v); else v.aereo = null;
    for (const [a, nome] of scelti) if (typeof nome === 'string') {
      const v = vivi.find(x => !x.aereo && x.nome === nome) || nuovo(nome);
      v.aereo = a; v.g = carico(); v.banco = a.bancata || 0;
      scelti.set(a, v);
    }
    for (const v of vivi) v.gruppo.visible = !!v.aereo;
  }

  // l'aereo a con la sua matrice nel mondo e la tinta della squadra: vero se lo disegna un aereo vivo
  function disegna(a, matrice, tinta, dt, s) {
    const v = scelti.get(a);
    if (!v) return false;
    v.gruppo.matrix.copy(matrice); v.gruppo.matrixWorldNeedsUpdate = true;
    v.corpo.setColorAt(0, tinta); v.corpo.instanceColor.needsUpdate = true;
    matrice.decompose(vT, qA, vS);
    // lo stick di lato: quanto svelto rolla (gli aerei della battaglia non hanno comandi)
    const rol = dt > 0 ? THREE.MathUtils.clamp((a.bancata - v.banco) * 1.25 / dt / 1.6, -1, 1) : 0; v.banco = a.bancata || 0;
    const o = a.pilota || null, cade = !a.vivo;
    v.pilota.muovi(dt, { t: orologio + (a.id || 0) * 3.1, rol, g: v.g(dt, a.fx, a.fy, a.fz, a.vel || 110),
      fermo: !!(o && o.fermo), parla: o && o.parla, gesto: (o && o.gesto) || (cade && !(o && o.fermo) ? { nome: 'forza', u: orologio + 1 } : null), guarda: ordine(o, s, vT.x, vT.y, vT.z, qA, a.squadra || 0) });
    return true;
  }
  // gruppi(nomi): gli aerei vivi pronti di quei tipi (nascosti finché non servono), per scena.preparaTrailer
  return { modello, scegli, disegna, quanti: () => scelti.size, gruppi: nomi => vivi.filter(v => nomi.includes(v.nome)).map(v => v.gruppo) };
}
