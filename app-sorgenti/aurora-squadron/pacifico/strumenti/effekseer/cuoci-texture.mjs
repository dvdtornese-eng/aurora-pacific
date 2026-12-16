// Le texture degli effetti di Effekseer (12/12, W4a): src/grafica/fx/effetti/tex/*.png. Nessuna fotografia: nascono da
// rumore con seme fisso, quindi rifarle dà lo stesso risultato (come strumenti/cuoci-fiamme.mjs per fiamme.js).
//   node strumenti/effekseer/cuoci-texture.mjs
//
// Sono maschere bianche: il colore lo mette il nodo dell'effetto (nell'editor di Effekseer), così la stessa texture
// fa fuoco, fuliggine o polvere. Il canale A è la densità: con l'«Alpha cutoff» (erosione) dell'editor che sale con
// l'età spariscono prima i bordi e i buchi, come nel fumo vero. Nel grigio dei canali RGB c'è solo l'ombra (il fumo
// illuminato dall'alto, il cuore più caldo del fuoco), in luce lineare: il gioco disegna in lineare (vedi
// src/grafica/fx/effekseer.js). Lati a potenze di 2 (Effekseer altrimenti le ridisegna al caricamento).
//
//   bagliore.png   128   alone morbido (il bagliore del lampo, le braci)
//   lampo.png      256   il lampo del contatto: nucleo con 6 lobi corti e larghi (niente raggi sottili: Davide non vuole
//                        le «stelline»)
//   fuoco.png      512   2 × 2 sbuffi di fuoco da 256 (palla turbolenta, cuore più chiaro)
//   fumo.png       512   2 × 2 sbuffi a cavolfiore da 256, più chiari in alto (il sole)
//   scintilla.png   64   una riga calda lungo Y (Effekseer la allunga nella direzione del moto)
//   anello.png     256   un anello sottile e rotto (l'onda d'urto)
import sharp from 'sharp';
import { mkdirSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const qui = dirname(fileURLToPath(import.meta.url));
const FUORI = resolve(qui, '../../src/grafica/fx/effetti/tex');
mkdirSync(FUORI, { recursive: true });

// ---- rumore (lo stesso di cuoci-fiamme.mjs) ----
function casuale(seme) {
  let a = seme >>> 0;
  return () => { a = (a + 0x6d2b79f5) >>> 0; let t = a; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
}
function perlin(seme) {
  const rnd = casuale(seme), p = new Uint8Array(512), b = [...Array(256).keys()];
  for (let i = 255; i > 0; i--) { const j = Math.floor(rnd() * (i + 1)); [b[i], b[j]] = [b[j], b[i]]; }
  for (let i = 0; i < 512; i++) p[i] = b[i & 255];
  const fade = t => t * t * t * (t * (t * 6 - 15) + 10), lerp = (a, b, t) => a + (b - a) * t;
  const grad = (h, x, y, z) => { h &= 15; const u = h < 8 ? x : y, v = h < 4 ? y : h === 12 || h === 14 ? x : z; return ((h & 1) ? -u : u) + ((h & 2) ? -v : v); };
  return (x, y, z) => {
    const X = Math.floor(x) & 255, Y = Math.floor(y) & 255, Z = Math.floor(z) & 255;
    x -= Math.floor(x); y -= Math.floor(y); z -= Math.floor(z);
    const u = fade(x), v = fade(y), w = fade(z);
    const A = p[X] + Y, AA = p[A] + Z, AB = p[A + 1] + Z, B = p[X + 1] + Y, BA = p[B] + Z, BB = p[B + 1] + Z;
    return lerp(lerp(lerp(grad(p[AA], x, y, z), grad(p[BA], x - 1, y, z), u), lerp(grad(p[AB], x, y - 1, z), grad(p[BB], x - 1, y - 1, z), u), v),
      lerp(lerp(grad(p[AA + 1], x, y, z - 1), grad(p[BA + 1], x - 1, y, z - 1), u), lerp(grad(p[AB + 1], x, y - 1, z - 1), grad(p[BB + 1], x - 1, y - 1, z - 1), u), v), w);
  };
}
function fbm(n, x, y, z, ottave = 5) {
  let s = 0, a = 0.5, f = 1;
  for (let o = 0; o < ottave; o++) { s += a * n(x * f, y * f, z * f); f *= 2.03; a *= 0.5; }
  return 0.5 + s * 0.9;
}
function riccioli(n, x, y, z, ottave = 4) {
  let s = 0, a = 0.5, f = 1, tot = 0;
  for (let o = 0; o < ottave; o++) { s += a * Math.abs(n(x * f, y * f, z * f)); tot += a; f *= 2.01; a *= 0.5; }
  return 1 - s / tot * 1.6;
}
const sat = v => Math.max(0, Math.min(1, v));
const liscio = (a, b, v) => { const t = sat((v - a) / (b - a)); return t * t * (3 - 2 * t); };

// un'immagine lato × lato da celle × celle: f(x, y, cella) con x, y in -1..1 (y in alto) → [grigio, alfa] in 0..1
async function cuoci(nome, lato, celle, f) {
  const px = new Uint8ClampedArray(lato * lato * 4), c = lato / celle;
  for (let j = 0; j < lato; j++) for (let i = 0; i < lato; i++) {
    const ci = Math.floor(i / c), cj = Math.floor(j / c);
    const x = ((i - ci * c + 0.5) / c) * 2 - 1, y = 1 - ((j - cj * c + 0.5) / c) * 2;
    // un bordo vuoto di 3 px per cella: le celle vicine non si toccano nemmeno nelle mipmap
    const bordo = 1 - liscio(1 - 6 / c, 1, Math.max(Math.abs(x), Math.abs(y)));
    const [g, a] = f(x, y, cj * celle + ci);
    const k = (j * lato + i) * 4;
    px[k] = px[k + 1] = px[k + 2] = Math.round(sat(g) * 255);
    px[k + 3] = Math.round(sat(a) * bordo * 255);
  }
  const file = resolve(FUORI, nome);
  const info = await sharp(Buffer.from(px.buffer), { raw: { width: lato, height: lato, channels: 4 } }).png({ compressionLevel: 9, palette: true, quality: 95, effort: 10, dither: 0.5 }).toFile(file);
  console.log(nome.padEnd(14), lato + ' px', (info.size / 1024).toFixed(1) + ' KB');
}

const n1 = perlin(11), n2 = perlin(23), n3 = perlin(37);

// alone: denso al centro, coda lunga (il bagliore sopra la soglia lo allarga ancora la post-produzione)
await cuoci('bagliore.png', 128, 1, (x, y) => {
  const r = Math.hypot(x, y);
  return [1, Math.pow(sat(1 - r), 2.4) * 0.85 + Math.pow(sat(1 - r * 2.2), 2) * 0.15];
});

// lampo: nucleo pieno, 6 lobi corti e larghi che girano un poco col rumore
await cuoci('lampo.png', 256, 1, (x, y) => {
  const r = Math.hypot(x, y), t = Math.atan2(y, x);
  const lobi = Math.pow(Math.abs(Math.cos(3 * t + 0.4 * n1(x * 2, y * 2, 0.5))), 1.2);
  const raggio = 0.5 + 0.22 * lobi + 0.1 * (fbm(n2, x * 3, y * 3, 1.7, 3) - 0.5);
  const a = Math.pow(sat(1 - r / raggio), 1.6);
  const nucleo = Math.pow(sat(1 - r / 0.35), 2);
  return [0.75 + 0.25 * nucleo, sat(a * 0.9 + nucleo)];
});

// fuoco: una palla turbolenta. Densità alta nel cuore, bordo sfrangiato; il grigio è il calore (cuore chiaro)
await cuoci('fuoco.png', 512, 2, (x, y, k) => {
  const z = k * 7.31, r = Math.hypot(x, y);
  const w = fbm(n1, x * 2.2 + k, y * 2.2 - k, z, 5), v = fbm(n2, x * 5 + 3, y * 5, z + 2, 4);
  const d = 1 - r * 1.3 * (1.05 + 0.9 * (w - 0.5) * 2) - 0.12 * (v - 0.5);
  const dens = liscio(0.02, 0.45, d) * (0.55 + 0.45 * liscio(0.25, 0.75, v + 0.2));
  // (12/12, foto) il cuore chiaro piccolo e a chiazze, il bordo scuro: prima il grigio era quasi pieno dappertutto e il
  // fuoco sembrava ovatta arancione (nessun valore: skill effekseer-vfx-web §2.1)
  const calore = Math.pow(liscio(0.15, 0.95, d) * (0.5 + 0.5 * v), 1.4);
  return [0.16 + 0.84 * calore, dens];
});

// fumo: cavolfiore (riccioli), più chiaro in alto e sui riccioli, più scuro sotto
await cuoci('fumo.png', 512, 2, (x, y, k) => {
  const z = k * 5.17 + 40, r = Math.hypot(x, y * 1.05);
  const b = riccioli(n3, x * 2.6 + k * 1.3, y * 2.6, z, 4), w = fbm(n1, x * 1.6, y * 1.6, z + 9, 3);
  const d = 1 - r * 1.3 * (1.0 + 0.75 * (0.5 - b) + 0.5 * (w - 0.5));
  const dens = liscio(0.0, 0.45, d) * (0.5 + 0.5 * sat(b + 0.2));
  const luce = 0.42 + 0.33 * sat(0.5 + y * 0.7) + 0.25 * sat(b);
  return [luce, dens];
});

// scintilla: riga calda lungo Y, più spessa in testa (y alto)
await cuoci('scintilla.png', 64, 1, (x, y) => {
  const testa = 0.5 + 0.5 * y;
  const a = Math.exp(-Math.pow(x / (0.12 + 0.12 * testa), 2)) * liscio(1, 0.55, Math.abs(y)) * (0.4 + 0.6 * testa);
  return [1, a];
});

// anello: sottile, rotto dal rumore (l'onda d'urto si vede solo dove piega la luce)
await cuoci('anello.png', 256, 1, (x, y) => {
  const r = Math.hypot(x, y), t = Math.atan2(y, x);
  const a = Math.exp(-Math.pow((r - 0.78) / 0.07, 2)) * (0.35 + 0.65 * liscio(0.35, 0.7, fbm(n2, Math.cos(t) * 2, Math.sin(t) * 2, 3.3, 3)));
  return [1, a];
});
