// Aurora Squadron: Pacific 1942 — la profondità di campo della modalità foto (18/12). Solo grafica, solo allo scatto: il volo non cambia
// e dal vivo non costa niente (la profondità del gioco si butta appena disegnata, vedi grafica/schermo.js).
//
// Come funziona, in tre passi:
//   1. catturaProfondita(): subito dopo il fotogramma vero si disegna la scena una volta sola in una piccola immagine (circa 700 px sul
//      lato lungo) con un materiale che scrive la distanza dalla camera (MeshDepthMaterial, profondità impacchettata in quattro byte).
//      Si leggono i pixel e si torna alla distanza in metri. Se qualcosa non va (scheda, memoria) torna null e la foto esce senza sfocatura.
//   2. cerchio(): la distanza di ogni punto dal piano di messa a fuoco (la distanza della camera dal proprio aereo) dà quanto sfocare, da 0
//      (a fuoco) a 1 (sfocato del tutto). L'aereo intero resta a fuoco (tolleranza), cielo e mare lontani no.
//   3. sfoca(): due copie sfocate dell'immagine (raggio piccolo e grande), fatte PESANDO ogni pixel col suo grado di sfocatura: i pixel a
//      fuoco (l'aereo) quasi non contano, così il suo colore non sbava sullo sfondo (niente alone scuro attorno all'aereo). Ogni pixel
//      della foto pesca tra nitido, copia media e copia grande secondo il proprio grado. Il grado si «erode» di una cella: i bordi
//      dell'aereo restano netti.
// Le funzioni di calcolo sono pure (provate in Node: strumenti/prova-foto-fuoco.mjs); solo catturaProfondita() parla con la scheda
// (provata col browser: strumenti/prova-foto-browser.mjs misura che lo sfondo diventa più morbido e l'aereo no).
import * as THREE from 'three';

export const FUOCO = {
  minima: 7,        // m: metà lunghezza dell'aereo più grosso, sempre a fuoco anche con la camera vicinissima
  tolleranza: 0.16, // della distanza di fuoco: più lontano si sta, più profondo è il campo a fuoco
  curva: 0.5,       // quanto in fretta cresce la sfocatura fuori dal campo (della distanza di fuoco)
  raggio: 0.014,    // raggio della copia grande, in frazione dell'altezza della foto
  lato: 700,        // px sul lato lungo della mappa di profondità
  pezzoMax: 6,      // m: raggio massimo di un pezzo trasparente che conta come solido (elica, tettuccio)
  pezzoVicino: 200, // m: e distanza massima dalla camera
  pezzoAngolo: 0.12, // e raggio/distanza massimo (circa 7°): più grande copre troppo sfondo, che deve restare sfocato
};

const sfumato = (a, b, x) => { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t); };

/** Da quattro byte (R, G, B, A come li scrive MeshDepthMaterial con RGBADepthPacking) alla profondità 0..1 della scheda (stessa formula di three:
 *  unpackRGBAToDepth, UnpackFactors4). */
export function decodificaProfondita(r, g, b, a) {
  const D = 255 / 256;
  return D * (r / 255) + (D / 256) * (g / 255) + (D / 65536) * (b / 255) + (1 / 16777216) * (a / 255);
}
/** Dalla profondità 0..1 della scheda alla distanza lungo l'asse della camera, in metri (prospettiva: near e far della camera). */
export function distanzaDaProfondita(d, near, far) {
  const x = Math.min(1, Math.max(0, d));
  return (near * far) / (far - x * (far - near));
}
/** Quanto sfocare un punto a distanza `dist` con il fuoco a `fuoco` (metri): 0 = nitido, 1 = sfocato del tutto. `forza` da 0 a 1. */
export function cerchio(dist, fuoco, forza = 1) {
  const fuori = Math.abs(dist - fuoco) - Math.max(FUOCO.minima, fuoco * FUOCO.tolleranza);
  if (fuori <= 0) return 0;
  return Math.min(1, (1 - Math.exp(-fuori / (fuoco * FUOCO.curva + 3))) * forza);
}

// il minimo su 3×3 (a due passate): il grado di sfocatura non invade i bordi dell'aereo
function erosione(a, w, h) {
  const t = new Float32Array(a.length), o = new Float32Array(a.length);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { const i = y * w + x; t[i] = Math.min(a[i], x > 0 ? a[i - 1] : a[i], x < w - 1 ? a[i + 1] : a[i]); }
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { const i = y * w + x; o[i] = Math.min(t[i], y > 0 ? t[i - w] : t[i], y < h - 1 ? t[i + w] : t[i]); }
  return o;
}
// sfocatura a scatola, in un piano, con somma scorrevole (i bordi si ripetono); due passate (triangolo) per asse
function scatola(p, w, h, r, passate = 2) {
  const t = new Float32Array(p.length), k = 1 / (2 * r + 1);
  for (let n = 0; n < passate; n++) {
    for (let y = 0; y < h; y++) {   // in orizzontale: p → t
      const b = y * w; let s = p[b] * (r + 1);
      for (let x = 1; x <= r; x++) s += p[b + Math.min(w - 1, x)];
      for (let x = 0; x < w; x++) { t[b + x] = s * k; s += p[b + Math.min(w - 1, x + r + 1)] - p[b + Math.max(0, x - r)]; }
    }
    for (let x = 0; x < w; x++) {   // in verticale: t → p
      let s = t[x] * (r + 1);
      for (let y = 1; y <= r; y++) s += t[Math.min(h - 1, y) * w + x];
      for (let y = 0; y < h; y++) { p[y * w + x] = s * k; s += t[Math.min(h - 1, y + r + 1) * w + x] - t[Math.max(0, y - r) * w + x]; }
    }
  }
}

/** La profondità di campo sulla foto: `rgba` (Uint8ClampedArray, w×h, si cambia sul posto), `mappa` = { sw, sh, dist } (distanze in metri,
 *  la prima riga in alto), `fuoco` in metri. Torna { stato, nitidi, sfocati } (stato: 'ok' o il motivo per cui non si è fatto niente). */
export function sfoca(rgba, w, h, mappa, { fuoco, forza = 1 } = {}) {
  const { sw, sh, dist } = mappa || {};
  if (!dist || !(sw > 1) || !(sh > 1) || dist.length < sw * sh || !(fuoco > 0) || !(forza > 0)) return { stato: 'dati mancanti', nitidi: 0, sfocati: 0 };
  const n = sw * sh, coc = new Float32Array(n);
  let nitide = 0, sfocate = 0;
  for (let i = 0; i < n; i++) { const c = cerchio(dist[i], fuoco, forza); coc[i] = c; if (c < 0.05) nitide++; if (c > 0.5) sfocate++; }
  if (!nitide) return { stato: 'nessuna zona a fuoco', nitidi: 0, sfocati: sfocate / n };
  if (!sfocate && !coc.some(c => c > 0.15)) return { stato: 'tutto a fuoco', nitidi: nitide / n, sfocati: 0 };
  const cocE = erosione(coc, sw, sh);

  // 1. l'immagine ridotta alla misura della mappa, pesata col grado di sfocatura (i pixel a fuoco pesano poco: niente sbavature)
  const sx = w / sw, sy = h / sh, passo = Math.max(1, Math.round(Math.min(sx, sy) / 2));
  const R = new Float32Array(n), G = new Float32Array(n), B = new Float32Array(n), W = new Float32Array(n);
  for (let j = 0; j < sh; j++) {
    const y0 = Math.floor(j * sy), y1 = Math.max(y0 + 1, Math.min(h, Math.floor((j + 1) * sy)));
    for (let i = 0; i < sw; i++) {
      const x0 = Math.floor(i * sx), x1 = Math.max(x0 + 1, Math.min(w, Math.floor((i + 1) * sx)));
      let r = 0, g = 0, b = 0, c = 0;
      for (let y = y0; y < y1; y += passo) for (let x = x0; x < x1; x += passo) { const k = (y * w + x) * 4; r += rgba[k]; g += rgba[k + 1]; b += rgba[k + 2]; c++; }
      const idx = j * sw + i, peso = 0.03 + coc[idx];
      R[idx] = (r / c) * peso; G[idx] = (g / c) * peso; B[idx] = (b / c) * peso; W[idx] = peso;
    }
  }
  // 2. due copie sfocate: raggio piccolo (A) e grande (B), pesate
  const rB = Math.max(2, Math.round(sh * FUOCO.raggio)), rA = Math.max(1, Math.round(rB * 0.4));
  const copia = r => {
    const p = [Float32Array.from(R), Float32Array.from(G), Float32Array.from(B), Float32Array.from(W)];
    for (const q of p) scatola(q, sw, sh, r);
    const o = new Float32Array(n * 3);
    for (let i = 0; i < n; i++) { const d = p[3][i] || 1; o[i * 3] = p[0][i] / d; o[i * 3 + 1] = p[1][i] / d; o[i * 3 + 2] = p[2][i] / d; }
    return o;
  };
  const A = copia(rA), Bg = copia(rB);

  // 3. ogni pixel della foto: nitido, copia A o copia B secondo il suo grado (interpolando tra le celle vicine)
  const i0 = new Int32Array(w), i1 = new Int32Array(w), fx = new Float32Array(w);
  for (let x = 0; x < w; x++) { const u = Math.min(sw - 1, Math.max(0, (x + 0.5) / sx - 0.5)), a = Math.floor(u); i0[x] = a; i1[x] = Math.min(sw - 1, a + 1); fx[x] = u - a; }
  for (let y = 0; y < h; y++) {
    const v = Math.min(sh - 1, Math.max(0, (y + 0.5) / sy - 0.5)), j0 = Math.floor(v), j1 = Math.min(sh - 1, j0 + 1), fy = v - j0, ra = j0 * sw, rb = j1 * sw;
    for (let x = 0; x < w; x++) {
      const a = i0[x], b = i1[x], f = fx[x];
      const c = (cocE[ra + a] * (1 - f) + cocE[ra + b] * f) * (1 - fy) + (cocE[rb + a] * (1 - f) + cocE[rb + b] * f) * fy;
      if (c < 0.004) continue;
      const t1 = sfumato(0, 0.55, c), t2 = sfumato(0.45, 1, c), k = (y * w + x) * 4;
      const p00 = (ra + a) * 3, p01 = (ra + b) * 3, p10 = (rb + a) * 3, p11 = (rb + b) * 3, w00 = (1 - f) * (1 - fy), w01 = f * (1 - fy), w10 = (1 - f) * fy, w11 = f * fy;
      for (let ch = 0; ch < 3; ch++) {
        const va = A[p00 + ch] * w00 + A[p01 + ch] * w01 + A[p10 + ch] * w10 + A[p11 + ch] * w11;
        const vb = Bg[p00 + ch] * w00 + Bg[p01 + ch] * w01 + Bg[p10 + ch] * w10 + Bg[p11 + ch] * w11;
        const medio = rgba[k + ch] * (1 - t1) + va * t1;
        rgba[k + ch] = medio * (1 - t2) + vb * t2;
      }
    }
  }
  return { stato: 'ok', nitidi: nitide / n, sfocati: sfocate / n };
}

/** La mappa delle distanze, dalla scheda: { sw, sh, dist (metri, prima riga in alto) } o null. `w` e `h` sono i pixel della foto.
 *  Si disegna la scena in un'immagine piccola e si rimette tutto com'era (immagine di arrivo, ombre, sfondo, nebbia, colore di pulizia). */
export function catturaProfondita({ renderer, grafo, camera, w, h }) {
  if (!renderer || !grafo || !camera || !(w > 0) || !(h > 0)) return null;
  const passo = Math.max(2, Math.round(Math.max(w, h) / FUOCO.lato));
  const sw = Math.max(16, Math.ceil(w / passo)), sh = Math.max(16, Math.ceil(h / passo));
  const nascosti = [], centro = new THREE.Vector3();
  // un pezzo trasparente e piccolo vicino alla camera (il disco dell'elica, il tettuccio) fa parte dell'aereo: conta come solido. Quelli grandi o
  // lontani (nuvole, risacca, strade, scie, bagliori) no: nel disegno vero non scrivono profondità e qui nemmeno. Anche il disco dell'elica visto
  // da vicinissimo (copre una bella fetta dell'inquadratura) no: dietro il disco si vede lo sfondo, e lo sfondo deve restare sfocato
  const pezzoVicino = o => {
    const g = o.geometry; if (!g || o.isInstancedMesh) return false;
    if (!g.boundingSphere) g.computeBoundingSphere();
    const s = g.boundingSphere; if (!s) return false;
    o.updateWorldMatrix(true, false);
    const k = Math.max(o.matrixWorld.getMaxScaleOnAxis(), 1e-6);
    const r = s.radius * k, d = centro.copy(s.center).applyMatrix4(o.matrixWorld).distanceTo(camera.position);
    return r < FUOCO.pezzoMax && d < FUOCO.pezzoVicino && r / Math.max(0.1, d) < FUOCO.pezzoAngolo;
  };
  grafo.traverseVisible(o => {   // ciò che nel disegno vero non scrive profondità (particelle, sprite, linee, aloni) non la scrive nemmeno qui
    const m = o.material, tutti = m ? [].concat(m) : [];
    if (o.isPoints || o.isSprite || o.isLine || (tutti.length && tutti.every(x => x.depthWrite === false) && !pezzoVicino(o))) nascosti.push(o);
  });
  const sal = {
    rt: renderer.getRenderTarget(), autoUp: renderer.shadowMap.autoUpdate, serve: renderer.shadowMap.needsUpdate, autoClear: renderer.autoClear,
    colore: renderer.getClearColor(new THREE.Color()), alfa: renderer.getClearAlpha(), sfondo: grafo.background, nebbia: grafo.fog, sopra: grafo.overrideMaterial,
  };
  let rt = null, mat = null;
  try {
    rt = new THREE.WebGLRenderTarget(sw, sh, { type: THREE.UnsignedByteType, format: THREE.RGBAFormat, depthBuffer: true, stencilBuffer: false });
    mat = new THREE.MeshDepthMaterial({ depthPacking: THREE.RGBADepthPacking, side: THREE.DoubleSide });
    for (const o of nascosti) o.visible = false;
    renderer.shadowMap.autoUpdate = false; renderer.shadowMap.needsUpdate = false;
    grafo.background = null; grafo.fog = null; grafo.overrideMaterial = mat;
    renderer.autoClear = true; renderer.setClearColor(0xffffff, 1);   // il cielo (niente da disegnare) = profondità 1, il più lontano
    renderer.setRenderTarget(rt);
    renderer.clear();
    renderer.render(grafo, camera);
    const byte = new Uint8Array(sw * sh * 4);
    renderer.readRenderTargetPixels(rt, 0, 0, sw, sh, byte);
    const near = camera.near, far = camera.far, dist = new Float32Array(sw * sh);
    for (let y = 0; y < sh; y++) {   // la lettura parte dal basso: si rigira
      const dall = (sh - 1 - y) * sw * 4;
      for (let x = 0; x < sw; x++) { const k = dall + x * 4; dist[y * sw + x] = distanzaDaProfondita(decodificaProfondita(byte[k], byte[k + 1], byte[k + 2], byte[k + 3]), near, far); }
    }
    return { sw, sh, dist };
  } catch { return null; } finally {
    for (const o of nascosti) o.visible = true;
    grafo.overrideMaterial = sal.sopra; grafo.background = sal.sfondo; grafo.fog = sal.nebbia;
    renderer.setRenderTarget(sal.rt); renderer.setClearColor(sal.colore, sal.alfa); renderer.autoClear = sal.autoClear;
    renderer.shadowMap.autoUpdate = sal.autoUp; renderer.shadowMap.needsUpdate = sal.serve;
    renderer.info.reset();
    if (mat) mat.dispose(); if (rt) rt.dispose();
  }
}
