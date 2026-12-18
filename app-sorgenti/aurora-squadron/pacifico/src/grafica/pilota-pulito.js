// Aurora Squadron: Pacific 1942 — colori «puliti» del pilota (17/12). La texture di Meshy ha il corpo spezzato in centinaia di
// isolette (cuoio, stoffa e crema una accanto all'altra): sul giubbotto sembra una mimetica a puntini. Qui, una volta per tipo,
// si legge il colore di ogni vertice dalla sua isoletta, lo si sfuma lungo la superficie (punti uniti per posizione) e lo
// shader (pilota-dettaglio.js) lo usa al posto del colore a puntini sul corpo; testa, collo e mani restano come sono.
// Dà { colore: Float32Array(n*3, lineare), peso: Float32Array(n) } oppure null (niente canvas: prove a nodo).
const aLineare = v => Math.pow(v / 255, 2.2);

export function coloriPuliti(P, U, I, W, indice, img, esclusi, cella = 0.03) {
  if (typeof document === 'undefined' || !img) return null;
  const w = img.width, h = img.height, cv = document.createElement('canvas'); cv.width = w; cv.height = h;
  const cx = cv.getContext('2d', { willReadFrequently: true }); cx.drawImage(img, 0, 0);
  const px = cx.getImageData(0, 0, w, h).data, n = P.length / 3;
  const C = new Float32Array(n * 3), K = new Float32Array(n);
  const campione = (u, v, out) => {
    const x = Math.min(w - 1, Math.max(0, (u * w) | 0)), y = Math.min(h - 1, Math.max(0, (v * h) | 0)), o = (y * w + x) * 4;
    out[0] = px[o]; out[1] = px[o + 1]; out[2] = px[o + 2]; return px[o + 3] > 8 && (px[o] + px[o + 1] + px[o + 2]) > 36;
  };
  const s = [0, 0, 0];
  for (let t = 0; t < indice.length; t += 3) {
    const a = indice[t], b = indice[t + 1], c = indice[t + 2];
    const cu = (U[a * 2] + U[b * 2] + U[c * 2]) / 3, cv2 = (U[a * 2 + 1] + U[b * 2 + 1] + U[c * 2 + 1]) / 3;
    for (const i of [a, b, c]) {
      if (campione(U[i * 2] * 0.45 + cu * 0.55, U[i * 2 + 1] * 0.45 + cv2 * 0.55, s)) {
        C[i * 3] += aLineare(s[0]); C[i * 3 + 1] += aLineare(s[1]); C[i * 3 + 2] += aLineare(s[2]); K[i]++;
      }
    }
  }
  // sfumatura nello spazio: le isolette di Meshy sono pezzi staccati, non basta la rete dei triangoli. Si fa la media dei
  // colori in una griglia di cubetti (3 cm) e poi sui 27 cubetti attorno a ciascuno
  const L = cella, cub = new Map(), id = (x, y, z) => x + ',' + y + ',' + z;
  const ix = i => [Math.floor(P[i * 3] / L), Math.floor(P[i * 3 + 1] / L), Math.floor(P[i * 3 + 2] / L)];
  for (let i = 0; i < n; i++) if (K[i]) {
    const [x, y, z] = ix(i), k = id(x, y, z); let c = cub.get(k); if (!c) cub.set(k, c = [0, 0, 0, 0]);
    c[0] += C[i * 3] / K[i]; c[1] += C[i * 3 + 1] / K[i]; c[2] += C[i * 3 + 2] / K[i]; c[3]++;
  }
  const cur = new Float32Array(n * 3), kk = new Uint8Array(n);
  for (let i = 0; i < n; i++) {
    const [x, y, z] = ix(i); let r = 0, g = 0, b = 0, w = 0;
    for (let dx = -1; dx <= 1; dx++) for (let dy = -1; dy <= 1; dy++) for (let dz = -1; dz <= 1; dz++) {
      const c = cub.get(id(x + dx, y + dy, z + dz)); if (!c) continue;
      const q = c[3] / (1 + Math.abs(dx) + Math.abs(dy) + Math.abs(dz)); r += c[0] / c[3] * q; g += c[1] / c[3] * q; b += c[2] / c[3] * q; w += q;
    }
    if (w) { cur[i * 3] = r / w; cur[i * 3 + 1] = g / w; cur[i * 3 + 2] = b / w; kk[i] = 1; }
  }
  const colore = new Float32Array(n * 3), peso = new Float32Array(n);
  for (let i = 0; i < n; i++) {
    if (!kk[i]) continue;
    let e = 0; for (let k = 0; k < 4; k++) if (esclusi.has(I[i * 4 + k])) e += W[i * 4 + k];
    peso[i] = 1 - Math.min(1, e * 3);
    // la media vicino al collo si tinge di pelle: il corpo è una stoffa kaki e un cuoio scuro, non carne (si tiene la luminosità)
    const r = cur[i * 3], g = cur[i * 3 + 1], b = cur[i * 3 + 2], lum0 = r * 0.3 + g * 0.55 + b * 0.15, lum = 0.03 + 0.34 * lum0;   // il crema si abbassa a kaki, il cuoio resta scuro
    colore[i * 3] = r * 0.2 + lum * 1.10 * 0.8; colore[i * 3 + 1] = g * 0.2 + lum * 1.0 * 0.8; colore[i * 3 + 2] = b * 0.2 + lum * 0.80 * 0.8;
  }
  return { colore, peso };
}
