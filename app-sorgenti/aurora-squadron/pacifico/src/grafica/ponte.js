// Aurora Squadron: Pacific 1942 — il ponte di volo della portaerei giapponese, ridisegnato dritto (9/12).
//
// Davide (9/12, sul trailer): «la texture della portaerei sulla quale l'aereo scendeva a bombardare era una texture
// completamente disallineata e fatta male». Il ponte era dentro l'atlante del modello Meshy (strumenti/rifai-modello.mjs,
// PONTE=legno: le tavole ridipinte a fette di 1 m su un atlante di 1024 px, con le linee bianche storte del file): da
// vicino, in picchiata, le linee andavano a zig-zag e le tavole erano una sabbia.
//
// Qui il ponte si stacca dal resto del modello al caricamento (stessi triangoli, nessun triangolo in più): i triangoli
// piani rivolti in su all'altezza del ponte vanno in un secondo gruppo della geometria, con le coordinate della texture
// rifatte in pianta lungo l'asse della nave (u lungo la nave, v di traverso). Il secondo gruppo ha il suo materiale
// (grafica/flotta.js, materialeModello) con un'immagine disegnata qui, una volta, sulla forma vera del ponte:
//   - tavole di legno lungo la nave, ognuna col suo tono, giunte sfalsate
//   - le linee bianche dei bordi, che seguono il contorno del ponte (anche il ponte angolato del modello)
//   - la linea di mezzeria tratteggiata, le strisce bianche e rosse della poppa
//   - (13/12) i tre ascensori, i cavi d'arresto e le strisciate delle gomme dove si atterra
//   - il segno di riconoscimento in katakana a poppa (ア, l'Akagi, ammiraglia a Midway) e lo hinomaru a prua
// Le InstancedMesh di three disegnano i gruppi con un materiale ciascuno: una chiamata di disegno in più per la
// portaerei giapponese, niente altro.

import * as THREE from 'three';

const CELLA = 0.5;                 // m: la griglia della forma del ponte (per le linee dei bordi)
const LATO = 2048;                 // px: l'immagine lungo la nave (di traverso un quarto); la portaerei del trailer 4096

// i triangoli del ponte: rivolti in su (più di 0.93) e con il centro fra le quote del ponte
function delPonte(P, t, quote, limite = Infinity) {
  if (t >= limite) return false;   // (17/12) i dettagli aggiunti da dettagli-navi.js (in coda alla geometria) non sono ponte
  const a = t * 9;
  const ux = P[a + 3] - P[a], uy = P[a + 4] - P[a + 1], uz = P[a + 5] - P[a + 2];
  const vx = P[a + 6] - P[a], vy = P[a + 7] - P[a + 1], vz = P[a + 8] - P[a + 2];
  const nx = uy * vz - uz * vy, ny = uz * vx - ux * vz, nz = ux * vy - uy * vx, l = Math.hypot(nx, ny, nz);
  if (!l || ny / l < 0.93) return false;
  const y = (P[a + 1] + P[a + 4] + P[a + 7]) / 3;
  return y > quote[0] && y < quote[1];
}

// la forma del ponte, dalla geometria del modello: limiti, griglia dentro/fuori, distanza dal bordo, asse della mezzeria
function misura(g, quote) {
  const P = g.attributes.position.array, n = P.length / 9, lim = g.userData.dettagli ? g.userData.dettagli.base : Infinity;
  let zmin = Infinity, zmax = -Infinity, xmin = Infinity, xmax = -Infinity, quanti = 0;
  for (let t = 0; t < n; t++) {
    if (!delPonte(P, t, quote, lim)) continue;
    quanti++;
    for (let k = 0; k < 3; k++) {
      const x = P[t * 9 + k * 3], z = P[t * 9 + k * 3 + 2];
      if (z < zmin) zmin = z; if (z > zmax) zmax = z; if (x < xmin) xmin = x; if (x > xmax) xmax = x;
    }
  }
  if (quanti < 20) return null;
  const nz = Math.ceil((zmax - zmin) / CELLA), nx = Math.ceil((xmax - xmin) / CELLA);
  const dentro = new Uint8Array(nz * nx);
  // ogni triangolo sulla griglia: le celle col centro dentro
  for (let t = 0; t < n; t++) {
    if (!delPonte(P, t, quote, lim)) continue;
    const a = t * 9, ax = P[a], az = P[a + 2], bx = P[a + 3], bz = P[a + 5], cx = P[a + 6], cz = P[a + 8];
    const d = (bz - cz) * (ax - cx) + (cx - bx) * (az - cz); if (Math.abs(d) < 1e-9) continue;
    const i0 = Math.max(0, Math.floor((Math.min(az, bz, cz) - zmin) / CELLA)), i1 = Math.min(nz - 1, Math.floor((Math.max(az, bz, cz) - zmin) / CELLA));
    const j0 = Math.max(0, Math.floor((Math.min(ax, bx, cx) - xmin) / CELLA)), j1 = Math.min(nx - 1, Math.floor((Math.max(ax, bx, cx) - xmin) / CELLA));
    for (let i = i0; i <= i1; i++) for (let j = j0; j <= j1; j++) {
      const pz = zmin + (i + 0.5) * CELLA, px = xmin + (j + 0.5) * CELLA;
      const l1 = ((bz - cz) * (px - cx) + (cx - bx) * (pz - cz)) / d, l2 = ((cz - az) * (px - cx) + (ax - cx) * (pz - cz)) / d;
      if (l1 >= -1e-4 && l2 >= -1e-4 && l1 + l2 <= 1 + 1e-4) dentro[i * nx + j] = 1;
    }
  }
  // fuori è solo ciò che si raggiunge dal bordo della griglia: i buchi (la base dell'isola) contano come ponte, se no
  // le linee bianche girerebbero attorno all'isola
  const fuori = new Uint8Array(nz * nx), pila = [];
  for (let i = 0; i < nz; i++) for (const j of [0, nx - 1]) pila.push(i * nx + j);
  for (let j = 0; j < nx; j++) for (const i of [0, nz - 1]) pila.push(i * nx + j);
  while (pila.length) {
    const c = pila.pop(); if (fuori[c] || dentro[c]) continue;
    fuori[c] = 1;
    const i = (c / nx) | 0, j = c % nx;
    if (i > 0) pila.push(c - nx); if (i < nz - 1) pila.push(c + nx); if (j > 0) pila.push(c - 1); if (j < nx - 1) pila.push(c + 1);
  }
  // distanza dal bordo (in metri), a smussi 3-4 in due passate
  const D = new Float32Array(nz * nx);
  for (let c = 0; c < D.length; c++) D[c] = fuori[c] ? 0 : 1e6;
  const passa = (i, j, di, dj, w) => {
    const ii = i + di, jj = j + dj; if (ii < 0 || jj < 0 || ii >= nz || jj >= nx) return;
    const c = i * nx + j, v = D[ii * nx + jj] + w; if (v < D[c]) D[c] = v;
  };
  for (let i = 0; i < nz; i++) for (let j = 0; j < nx; j++) { passa(i, j, -1, 0, 3); passa(i, j, 0, -1, 3); passa(i, j, -1, -1, 4); passa(i, j, -1, 1, 4); }
  for (let i = nz - 1; i >= 0; i--) for (let j = nx - 1; j >= 0; j--) { passa(i, j, 1, 0, 3); passa(i, j, 0, 1, 3); passa(i, j, 1, 1, 4); passa(i, j, 1, -1, 4); }
  for (let c = 0; c < D.length; c++) D[c] = D[c] / 3 * CELLA - CELLA / 2;
  // l'asse della mezzeria: il centro del ponte nella metà di prua (dove il ponte angolato non c'è), in media
  let sx = 0, sn = 0;
  for (let i = 0; i < nz * 0.45; i++) {
    let a = -1, b = -1;
    for (let j = 0; j < nx; j++) if (!fuori[i * nx + j]) { if (a < 0) a = j; b = j; }
    if (a >= 0 && b - a > 8) { sx += xmin + (a + b + 1) / 2 * CELLA; sn++; }
  }
  return { zmin, zmax, xmin, xmax, nz, nx, D, asse: sn ? sx / sn : (xmin + xmax) / 2, quote, mappa: null };
}

// la geometria con il ponte nel secondo gruppo e le sue coordinate di texture in pianta
function dividi(g, info) {
  const P = g.attributes.position.array, n = P.length / 9, lim = g.userData.dettagli ? g.userData.dettagli.base : Infinity;
  const ponte = new Uint8Array(n);
  let np = 0;
  for (let t = 0; t < n; t++) if (delPonte(P, t, info.quote, lim)) { ponte[t] = 1; np++; }
  if (!np) return g;
  const ordine = new Uint32Array(n);
  let k = 0;
  for (let t = 0; t < n; t++) if (!ponte[t]) ordine[k++] = t;
  for (let t = 0; t < n; t++) if (ponte[t]) ordine[k++] = t;
  const out = new THREE.BufferGeometry();
  for (const [nome, att] of Object.entries(g.attributes)) {
    const s = att.itemSize, A = att.array, B = new A.constructor(A.length);
    for (let i = 0; i < n; i++) B.set(A.subarray(ordine[i] * 3 * s, ordine[i] * 3 * s + 3 * s), i * 3 * s);
    out.setAttribute(nome, new THREE.BufferAttribute(B, s, att.normalized));
  }
  const uv = out.attributes.uv, Q = out.attributes.position.array, L = info.zmax - info.zmin, Wd = info.xmax - info.xmin;
  if (uv) for (let v = (n - np) * 3; v < n * 3; v++) uv.setXY(v, (Q[v * 3 + 2] - info.zmin) / L, (Q[v * 3] - info.xmin) / Wd);
  out.addGroup(0, (n - np) * 3, 0);
  out.addGroup((n - np) * 3, np * 3, 1);
  Object.assign(out.userData, g.userData);
  out.userData.ponte = info;
  out.computeBoundingBox(); out.computeBoundingSphere();
  return out;
}

// il modello (e la sua copia leggera, con la stessa forma del ponte) col ponte a parte. quote: [da, a] in metri
export function conPonte(g, opz) {
  const info = misura(g, opz.quote);
  if (!info) return g;
  info.stile = opz.stile || 'giap';
  info.lato = opz.lato || LATO;
  const lod = g.userData.lod;
  const out = dividi(g, info);
  if (lod) out.userData.lod = dividi(lod, info);
  return out;
}

// ---- l'immagine del ponte (una volta, nel browser) ----

const hash = (a, b = 0) => { const s = Math.sin(a * 127.1 + b * 311.7) * 43758.5453; return s - Math.floor(s); };

// una macchia morbida fra 0 e 1 (il caso sugli angoli di una griglia, sfumato in mezzo)
const macchia = (a, b) => {
  const i = Math.floor(a), j = Math.floor(b), u = a - i, v = b - j, f = u * u * (3 - 2 * u), g = v * v * (3 - 2 * v);
  return (hash(i, j) * (1 - f) + hash(i + 1, j) * f) * (1 - g) + (hash(i, j + 1) * (1 - f) + hash(i + 1, j + 1) * f) * g;
};

export function texturePonte(info) {
  if (info.mappa) return info.mappa;
  const W = info.lato || LATO, H = W / 4;
  const tela = document.createElement('canvas'); tela.width = W; tela.height = H;
  const ctx = tela.getContext('2d');
  const img = ctx.createImageData(W, H), px = img.data;
  const L = info.zmax - info.zmin, Wd = info.xmax - info.xmin, { nz, nx, D } = info;
  // la distanza dal bordo in un punto (bilineare sulla griglia)
  const dist = (z, x) => {
    const fi = Math.max(0, Math.min(nz - 1.001, (z - info.zmin) / CELLA - 0.5)), fj = Math.max(0, Math.min(nx - 1.001, (x - info.xmin) / CELLA - 0.5));
    const i = fi | 0, j = fj | 0, a = fi - i, b = fj - j, c = i * nx + j;
    return (D[c] * (1 - b) + D[c + 1] * b) * (1 - a) + (D[c + nx] * (1 - b) + D[c + nx + 1] * b) * a;
  };
  // il legno (sRGB): teak schiarito dal sole e dal sale, come nelle foto del 1942
  // (17/12) stile 'usa': il ponte di legno delle portaerei americane del 1942 (Enterprise, Hornet, Yorktown), tinto di grigio-blu scuro
  // (Measure 21: «blu marina»), con il numero di scafo bianco a prua e a poppa; niente segni giapponesi
  const usa = info.stile === 'usa';
  const LEGNO = usa ? [74, 82, 90] : [146, 122, 92], TAVOLA = 0.3, PEZZO = 7.5;
  for (let r = 0; r < H; r++) {
    const x = info.xmin + (r + 0.5) / H * Wd;
    const tav = Math.floor((x - info.asse) / TAVOLA), tono = (hash(tav) - 0.5) * 0.16;
    const sfasa = hash(tav, 1) * PEZZO;
    for (let c = 0; c < W; c++) {
      const z = info.zmin + (c + 0.5) / W * L;
      const pezzo = Math.floor((z + sfasa) / PEZZO), f = (z + sfasa) / PEZZO - pezzo;
      let k = 1 + tono + (hash(tav, pezzo + 3) - 0.5) * 0.1 + (hash(r * 7.3, c * 1.7) - 0.5) * 0.05;
      if (f < 0.012) k *= 0.82;                                     // la giunta fra due tavole
      // (13/12) l'uso: la fascia dove si atterra (il terzo di poppa, in mezzo) annerita dalle gomme e dall'olio, a chiazze
      const lungo = (z - info.zmin) / L, trav = Math.abs(x - info.asse) / 9;
      if (trav < 1) k *= 1 - 0.2 * (1 - trav * trav) * (0.35 + 0.65 * Math.min(1, Math.max(0, (lungo - 0.35) * 2.2))) * (0.55 + 0.9 * macchia(x * 1.1, z * 0.08));
      let R = LEGNO[0] * k, G = LEGNO[1] * k, B = LEGNO[2] * k;
      // la linea bianca del bordo: da 0,35 a 0,9 m dentro il contorno vero
      const d = dist(z, x);
      if (!usa && d > 0.35 && d < 0.9) { const w = 0.92 + (hash(c, r) - 0.5) * 0.06; R = 232 * w; G = 228 * w; B = 214 * w; }
      const o = (r * W + c) * 4;
      px[o] = R; px[o + 1] = G; px[o + 2] = B; px[o + 3] = 255;
    }
  }
  ctx.putImageData(img, 0, 0);
  // i disegni in metri: (lungo la nave, di traverso) → pixel. Il riferimento di chi arriva da poppa: in su = verso prua
  // (z che cala), a destra = x che cresce. Sulla tela z va a destra e x in giù: lo scambio degli assi
  const sz = W / L, sx = H / Wd;
  const metri = (z0, x0) => ctx.setTransform(0, sx, sz, 0, (z0 - info.zmin) * sz, (x0 - info.xmin) * sx);
  const BIANCO = '#e8e4d6', ROSSO = '#b3322a';
  // (13/12) i tre ascensori: quello di prua sull'asse, i due di poppa spostati a dritta (come l'Hiryu) [DA VERIFICARE le
  // misure esatte]. Il pianale col legno di traverso, un filo più scuro, la fessura nera tutt'attorno
  const gh = info.lato > LATO ? 0.18 : 0.26;
  for (const [f, dx, lz, lx] of [[0.27, 0, 13, 14], [0.52, 2.2, 12, 12], [0.765, 2.2, 11.5, 12]]) {
    metri(info.zmin + L * f, info.asse + dx);
    ctx.fillStyle = 'rgba(40,30,20,0.16)'; ctx.fillRect(-lx / 2, -lz / 2, lx, lz);
    ctx.fillStyle = 'rgba(25,18,12,0.22)';
    for (let q = -lz / 2 + 0.6; q < lz / 2; q += 0.6) ctx.fillRect(-lx / 2, q, lx, 0.06);
    ctx.strokeStyle = '#1d1813'; ctx.lineWidth = gh; ctx.strokeRect(-lx / 2, -lz / 2, lx, lz);
  }
  // i cavi d'arresto sul terzo di poppa e il loro segno chiaro
  metri(0, info.asse); ctx.fillStyle = 'rgba(28,26,24,0.75)';
  for (let k = 0; k < 8; k++) ctx.fillRect(-10, info.zmin + L * (0.58 + k * 0.042), 20, gh * 0.6);
  if (usa) {
    // il bordo del ponte: un filo bianco sottile, come le tinte d'epoca; il numero di scafo (6 = Enterprise) in bianco, 11 m, a prua
    // (girato: si legge da chi guarda verso poppa) e a poppa (si legge arrivando); sul ponte di poppa la fascia degli arresti più chiara
    metri(info.zmin + 38, info.asse);
    ctx.fillStyle = BIANCO;
    const sei = (cx, cy, k) => {   // un «6» a tratti dritti: 6 m × 11 m, spessore 1,4 m
      const w = 1.4 * k, A = 3 * k, Bh = 5.5 * k;
      ctx.fillRect(cx - A, cy - Bh, w, 2 * Bh);                 // asta sinistra
      ctx.fillRect(cx - A, cy - Bh, 2 * A, w);                  // sopra
      ctx.fillRect(cx - A, cy - w / 2, 2 * A, w);               // metà
      ctx.fillRect(cx - A, cy + Bh - w, 2 * A, w);              // sotto
      ctx.fillRect(cx + A - w, cy - w / 2, w, Bh + w / 2);      // asta destra in basso
    };
    ctx.save(); ctx.rotate(Math.PI); sei(0, 0, 1); ctx.restore();   // a prua, girato di 180°
    metri(info.zmax - 30, info.asse); sei(0, 0, 1);
    // linee di guida per gli aerei: tre file di strisce bianche corte lungo il ponte a prua (zona di parcheggio)
    metri(0, info.asse); ctx.fillStyle = 'rgba(232,228,214,0.55)';
    for (let z = info.zmin + 60; z < info.zmax - 60; z += 14) ctx.fillRect(-0.12, z, 0.24, 5);
  } else {
  // la mezzeria tratteggiata, sulla parte dritta del ponte, da 18 m dalla prua a 30 m dalla poppa
  metri(0, info.asse); ctx.fillStyle = BIANCO;
  for (let z = info.zmin + 18; z < info.zmax - 30; z += 12) {
    if (Math.abs(z - (info.zmin + 32)) < 9) continue;          // dove c'è lo hinomaru
    ctx.fillRect(-0.25, z, 0.5, 6);                             // (x locale = traverso, y locale = lungo: lo scambio)
  }
  // le strisce bianche e rosse della poppa: gli ultimi 5 m, sbieche
  metri(0, 0);
  for (let x = info.xmin - 10; x < info.xmax + 10; x += 2.4) {
    ctx.fillStyle = ROSSO;
    ctx.beginPath();
    ctx.moveTo(x, info.zmax - 5); ctx.lineTo(x + 1.2, info.zmax - 5); ctx.lineTo(x + 1.2 + 5, info.zmax + 1); ctx.lineTo(x + 5, info.zmax + 1);
    ctx.closePath(); ctx.fill();
  }
  // il segno a poppa: ア (Akagi) in bianco, 9 m, da leggere arrivando da poppa
  metri(info.zmax - 22, info.asse);
  ctx.strokeStyle = BIANCO; ctx.lineWidth = 1.1; ctx.lineCap = 'butt'; ctx.lineJoin = 'miter';
  ctx.beginPath();
  ctx.moveTo(-3.6, -4.2); ctx.lineTo(3.6, -4.2); ctx.quadraticCurveTo(2.6, -1.6, 0.4, -0.6);   // il tratto in alto e la sua coda
  ctx.moveTo(0.2, -2.6); ctx.quadraticCurveTo(0.4, 2.2, -2.6, 4.4);                          // il tratto che scende
  ctx.stroke();
  // lo hinomaru a prua: rosso con l'orlo bianco
  metri(info.zmin + 32, info.asse);
  ctx.fillStyle = BIANCO; ctx.beginPath(); ctx.arc(0, 0, 5.4, 0, Math.PI * 2); ctx.fill();
  ctx.fillStyle = ROSSO; ctx.beginPath(); ctx.arc(0, 0, 4.6, 0, Math.PI * 2); ctx.fill();
  }
  ctx.setTransform(1, 0, 0, 1, 0, 0);
  const tex = new THREE.CanvasTexture(tela);
  tex.colorSpace = THREE.SRGBColorSpace; tex.flipY = false; tex.anisotropy = 4;
  tex.wrapS = tex.wrapT = THREE.ClampToEdgeWrapping;
  info.mappa = tex;
  return tex;
}
