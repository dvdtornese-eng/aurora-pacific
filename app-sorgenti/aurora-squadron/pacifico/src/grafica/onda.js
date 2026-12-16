// (16/12) l'altezza dell'onda in un punto, la STESSA dello shader del mare (grafica/mare.js, vertexShader): serve a chi galleggia
// (le navi) per salire e scendere con l'acqua. Solo grafica. mare.js riempie ONDA a ogni disegno (tempo, tempesta, camera).
// Non conosce i bassi fondali (là lo shader tiene piatto il mare): chi sta in laguna ha comunque onde piccole (0,25 m).
export const ONDA = { ora: 0, tempesta: 0, cx: 0, cz: 0 };
const sm = (a, b, x) => { const t = Math.max(0, Math.min(1, (x - a) / (b - a))); return t * t * (3 - 2 * t); };
export function altezzaOnda(x, z) {
  const d = Math.hypot(x - ONDA.cx, z - ONDA.cz), k = ONDA.tempesta;
  const a1 = (0.25 + 1.7 * k) * (1 - sm(400, 1000, d)), a2 = (0.1 + 0.7 * k) * (1 - sm(100, 350, d));
  return a1 * Math.sin((-0.6 * x + 0.8 * z) * 0.0475 - ONDA.ora * 0.68) + a2 * Math.sin((-0.83 * x + 0.56 * z) * 0.071 - ONDA.ora * 0.83);
}
