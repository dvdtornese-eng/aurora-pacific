// Le due trame del menu (4/12): lamiera.webp (grana di metallo con graffi, in grigio: sta sopra un colore con
// background-blend-mode) e ruggine.webp (chiazze di ruggine e usura, con trasparenza). Tutte e due si ripetono senza
// giunture. Nessuna fotografia: nascono da rumore con seme fisso, quindi rifarle dà lo stesso risultato.
//   node strumenti/crea-lamiera.mjs        (scrive in src/menu/)
import sharp from 'sharp';
import { mkdirSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const qui = dirname(fileURLToPath(import.meta.url));
const fuori = resolve(qui, '../src/menu');
mkdirSync(fuori, { recursive: true });

// generatore casuale con seme (mulberry32)
function casuale(seme) {
  let a = seme >>> 0;
  return () => { a = (a + 0x6d2b79f5) >>> 0; let t = a; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
}
// rumore di valore che si ripete: reticolo n×n, interpolazione dolce, a più ottave
function rumore(lato, celle, rnd) {
  const r = new Float32Array(celle * celle);
  for (let i = 0; i < r.length; i++) r[i] = rnd();
  const dolce = t => t * t * (3 - 2 * t);
  const out = new Float32Array(lato * lato);
  for (let y = 0; y < lato; y++) for (let x = 0; x < lato; x++) {
    const fx = x / lato * celle, fy = y / lato * celle;
    const x0 = Math.floor(fx), y0 = Math.floor(fy), tx = dolce(fx - x0), ty = dolce(fy - y0);
    const a = r[(y0 % celle) * celle + (x0 % celle)], b = r[(y0 % celle) * celle + ((x0 + 1) % celle)];
    const c = r[((y0 + 1) % celle) * celle + (x0 % celle)], d = r[((y0 + 1) % celle) * celle + ((x0 + 1) % celle)];
    out[y * lato + x] = (a + (b - a) * tx) + ((c + (d - c) * tx) - (a + (b - a) * tx)) * ty;
  }
  return out;
}
function fbm(lato, base, ottave, rnd) {
  const out = new Float32Array(lato * lato);
  let amp = 1, somma = 0;
  for (let o = 0; o < ottave; o++) {
    const n = rumore(lato, base << o, rnd);
    for (let i = 0; i < out.length; i++) out[i] += n[i] * amp;
    somma += amp; amp *= 0.5;
  }
  for (let i = 0; i < out.length; i++) out[i] /= somma;
  return out;
}

// ---- lamiera: grigio medio, venature orizzontali (metallo spazzolato), grana fine e qualche graffio ----
{
  const L = 256, rnd = casuale(1942);
  const macchie = fbm(L, 3, 4, rnd);
  const grana = fbm(L, 64, 2, rnd);
  const venature = new Float32Array(L);               // una riga ha una luminosità sua: la spazzolatura
  for (let y = 0; y < L; y++) venature[y] = rnd();
  const px = new Uint8Array(L * L);
  for (let y = 0; y < L; y++) for (let x = 0; x < L; x++) {
    const i = y * L + x;
    px[i] = 128 + (macchie[i] - 0.5) * 46 + (grana[i] - 0.5) * 34 + (venature[y] - 0.5) * 16;
  }
  // graffi: tratti sottili, chiari o scuri, che escono da un lato e rientrano dall'altro
  for (let k = 0; k < 46; k++) {
    let x = rnd() * L, y = rnd() * L; const a = (rnd() - 0.5) * 0.7 + (rnd() < 0.5 ? 0 : Math.PI / 2), lung = 8 + rnd() * 40;
    const chiaro = rnd() < 0.55, forza = 18 + rnd() * 34;
    for (let s = 0; s < lung; s++) {
      x += Math.cos(a); y += Math.sin(a);
      const i = (((Math.round(y) % L) + L) % L) * L + (((Math.round(x) % L) + L) % L);
      px[i] = Math.max(0, Math.min(255, px[i] + (chiaro ? forza : -forza)));
    }
  }
  await sharp(Buffer.from(px), { raw: { width: L, height: L, channels: 1 } }).webp({ quality: 72 }).toFile(resolve(fuori, 'lamiera.webp'));
}

// ---- ruggine: chiazze arancio-bruno dove il rumore supera una soglia, con bordo morbido; il resto trasparente ----
{
  const L = 256, rnd = casuale(1943);
  const grosse = fbm(L, 3, 4, rnd), fini = fbm(L, 32, 3, rnd);
  const rgba = new Uint8Array(L * L * 4);
  for (let i = 0; i < L * L; i++) {
    const v = grosse[i] * 0.72 + fini[i] * 0.28;
    const t = Math.max(0, Math.min(1, (v - 0.56) / 0.16));          // 0 fuori dalla chiazza, 1 al centro
    const caldo = fini[i];                                           // dentro la chiazza il colore cambia da bruno a arancio
    rgba[i * 4] = 120 + caldo * 100; rgba[i * 4 + 1] = 52 + caldo * 40; rgba[i * 4 + 2] = 22 + caldo * 14;
    rgba[i * 4 + 3] = Math.round(t * (150 + fini[i] * 90));
  }
  await sharp(Buffer.from(rgba), { raw: { width: L, height: L, channels: 4 } }).webp({ quality: 70, alphaQuality: 70 }).toFile(resolve(fuori, 'ruggine.webp'));
}
console.log('trame scritte in', fuori);
