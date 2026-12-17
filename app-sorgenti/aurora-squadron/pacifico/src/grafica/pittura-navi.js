// Aurora Squadron: Pacific 1942 — la vernice delle navi (17/12, mondo 3D).
// L'atlante del Trento (incrociatore giapponese nel gioco) arriva con le strisce rosse e bianche di riconoscimento sui
// ponti, un uso della marina italiana: su una nave giapponese del 1942 sono sbagliate. Qui si ridipingono una volta,
// col canvas, prima che la texture arrivi alla scheda: tavolato di legno al posto delle strisce, e il grigio più verde
// dei cantieri di Kure. L'originale non si tocca. `PITTURE` dice cosa fa ogni pittura (il controllo lo legge).
import * as THREE from 'three';

export const PITTURE = {
  // rosso e crema delle strisce → tavolato (legno chiaro, con un po' di vena); grigio azzurro → grigio Kure
  kure: { strisce: true, grigio: [0.965, 1.0, 0.915] },
  // (17/12, Davide: «niente navi moderne») il cacciatorpediniere americano arrivava con una mimetica a pixel «digitale», del tutto
  // moderna. Nel 1942 era una tinta unica: Measure 21 (Navy Blue 5-N, blu scuro) o 22 (blu-grigio 5-N). Qui ogni colore non rosso
  // (il rosso resta: è la carena sotto la linea d'acqua) diventa quella tinta unica, tenendo le ombre cotte nell'atlante
  measure22: { unica: [58, 78, 104] },
};

const fatte = new WeakMap();
const rosso = (r, g, b) => r > 140 && g < 120 && b < 120 && r - g > 60;
const crema = (r, g, b) => r > 190 && g > 180 && b > 150 && r - b < 70;

// i pixel (RGBA) di un atlante, ridipinti sul posto con le regole di una pittura; si usa anche nei controlli (Node, senza canvas)
export function applicaPittura(p, W, regole) {
  for (let i = 0; i < p.length; i += 4) {
    const r = p[i], g = p[i + 1], b = p[i + 2];
    if (regole.unica) {
      if (rosso(r, g, b)) continue;
      const L = (r * 0.3 + g * 0.59 + b * 0.11) / 255, k = 0.74 + 0.5 * L;   // poco contrasto: le ombre cotte restano appena, il colore è uno (la mimetica a pixel non si vede più)
      p[i] = Math.min(255, regole.unica[0] * k); p[i + 1] = Math.min(255, regole.unica[1] * k); p[i + 2] = Math.min(255, regole.unica[2] * k);
    } else if (regole.strisce && (rosso(r, g, b) || crema(r, g, b))) {
      const k = i >> 2, vena = 0.92 + 0.08 * Math.sin((k % W) * 0.9 + Math.sin(Math.floor(k / W) * 0.13) * 3);   // assi lungo la nave
      p[i] = 156 * vena; p[i + 1] = 128 * vena; p[i + 2] = 90 * vena;
    } else if (regole.grigio && Math.max(r, g, b) - Math.min(r, g, b) < 60) {
      p[i] = r * regole.grigio[0]; p[i + 1] = g * regole.grigio[1]; p[i + 2] = b * regole.grigio[2];
    }
  }
}

export function ripitturata(tex, nome) {
  const regole = nome && PITTURE[nome];
  const im = tex && tex.image;
  if (!regole || !im || !im.width || typeof document === 'undefined') return tex;
  if (fatte.has(tex)) return fatte.get(tex);
  const c = document.createElement('canvas');
  c.width = im.width; c.height = im.height;
  const x = c.getContext('2d', { willReadFrequently: true });
  x.drawImage(im, 0, 0);
  const d = x.getImageData(0, 0, c.width, c.height);
  applicaPittura(d.data, c.width, regole);
  x.putImageData(d, 0, 0);
  const t = new THREE.CanvasTexture(c);
  t.flipY = tex.flipY; t.colorSpace = tex.colorSpace; t.wrapS = tex.wrapS; t.wrapT = tex.wrapT; t.channel = tex.channel;
  t.anisotropy = tex.anisotropy; t.name = tex.name; t.offset.copy(tex.offset); t.repeat.copy(tex.repeat); t.userData = tex.userData;
  fatte.set(tex, t);
  return t;
}
