// Le texture a fotogrammi del fuoco e del fumo (5/12, giro «Effekseer»): src/grafica/fiamme.webp, usata da
// src/grafica/fiamme.js. Nessuna fotografia: nascono da rumore con seme fisso, quindi rifarle dà lo stesso risultato.
//   node strumenti/cuoci-fiamme.mjs            (scrive src/grafica/fiamme.webp e, per guardarla, /tmp/fiamme-prova.png)
//
// Perché a fotogrammi: uno sbuffo disegnato al volo è una macchia che cresce e sbiadisce tutta insieme. Nei giochi dei
// grandi studi ogni sbuffo è una piccola animazione (un «flipbook»): la palla di fuoco si gonfia in riccioli, i bordi si
// sfrangiano, nascono buchi e alla fine resta un velo. Si cuoce qui una volta, il gioco la legge e basta.
//
// La texture è 1024 × 1024, quattro blocchi da 512:
//   0 in alto a sinistra   fuoco: 16 fotogrammi da 128 px (4 × 4), una palla di fuoco turbolenta che si gonfia e si apre
//   1 in alto a destra     fumo:  16 fotogrammi da 128 px, uno sbuffo a cavolfiore che si allarga e si sfilaccia
//   2 in basso a sinistra  lampo: 4 varianti da 256 px, un nucleo bianco con lobi corti e larghi (niente raggi sottili:
//                          Davide non vuole le «stelline»)
//   3 in basso a destra    0 un punto morbido (scintille, braci), 1-2 lo scoppio nero della contraerea (bordo
//                          strappato), 3 la corona di terra di un colpo al suolo
// I quattro canali non sono colori, sono dati che lo shader legge:
//   R  calore (0 freddo, 1 il bianco del nucleo): lo shader lo moltiplica per la temperatura della particella, che cala
//   G  la normale della superficie, verso destra (0,5 = piatta): il fumo si illumina dal lato del sole vero
//   B  la normale verso l'alto
//   A  densità: quanto copre. Lo shader la usa anche per «erodere»: alzando una soglia con l'età spariscono prima le parti
//      sottili (i bordi, i buchi), come il fumo vero, invece di sbiadire tutto insieme
// In ogni cella resta un bordo vuoto (8 px su 128): le celle vicine non si toccano nemmeno nelle mipmap più piccole.
import sharp from 'sharp';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const qui = dirname(fileURLToPath(import.meta.url));
const FUORI = resolve(qui, '../src/grafica/fiamme.webp');
const LATO = 1024;

// ---- rumore di Perlin in 3D (x, y e il tempo: due fotogrammi vicini sono simili, così si fondono senza scatti) ----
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
// somma di ottave, circa in 0..1 (0,5 in media)
function fbm(n, x, y, z, ottave = 5, guad = 2.03) {
  let s = 0, a = 0.5, f = 1;
  for (let o = 0; o < ottave; o++) { s += a * n(x * f, y * f, z * f); f *= guad; a *= 0.5; }
  return 0.5 + s * 0.9;
}
// «billow»: il valore assoluto del rumore, a riccioli tondi (il cavolfiore del fumo)
function riccioli(n, x, y, z, ottave = 4) {
  let s = 0, a = 0.5, f = 1, tot = 0;
  for (let o = 0; o < ottave; o++) { s += a * Math.abs(n(x * f, y * f, z * f)); tot += a; f *= 2.01; a *= 0.5; }
  return 1 - s / tot * 1.6;   // ~0..1, alto nei riccioli
}
const sat = v => Math.max(0, Math.min(1, v));
const liscio = (a, b, v) => { const t = sat((v - a) / (b - a)); return t * t * (3 - 2 * t); };

const rgba = new Uint8ClampedArray(LATO * LATO * 4);
// scrive una cella: funzione (x, y) in -1..1 (y verso l'alto) → { d: densità, h: calore, s: spessore }. Le normali
// vengono dallo spessore (s; se manca, dalla densità), sfumato un poco: la superficie del fumo è morbida.
// margine: quanto del lato resta vuoto
function cella(ox, oy, lato, f, { margine = 8 / 128, rilievo = 3.2 } = {}) {
  const D = new Float32Array(lato * lato), H = new Float32Array(lato * lato), A = new Float32Array(lato * lato);
  const scala = 1 / (1 - margine * 2);
  for (let j = 0; j < lato; j++) for (let i = 0; i < lato; i++) {
    const x = ((i + 0.5) / lato * 2 - 1) * scala, y = (1 - (j + 0.5) / lato * 2) * scala;
    const r = f(x, y);
    // fuori dal margine niente, con una sfumatura di sicurezza
    const bordo = 1 - liscio(0.93, 1.0, Math.max(Math.abs(x), Math.abs(y)) / scala);
    D[j * lato + i] = sat(r.d) * bordo; H[j * lato + i] = sat(r.h || 0) * bordo; A[j * lato + i] = (r.s ?? sat(r.d)) * bordo;
  }
  // rilievo: la densità sfumata come altezza; normale = −gradiente
  const S = new Float32Array(lato * lato), raggio = Math.max(1, Math.round(lato / 64));
  for (let j = 0; j < lato; j++) for (let i = 0; i < lato; i++) {
    let s = 0, c = 0;
    for (let b = -raggio; b <= raggio; b++) for (let a = -raggio; a <= raggio; a++) {
      const ii = i + a, jj = j + b;
      if (ii < 0 || jj < 0 || ii >= lato || jj >= lato) continue;
      s += A[jj * lato + ii]; c++;
    }
    S[j * lato + i] = s / c;
  }
  const k = rilievo * lato / 128;
  for (let j = 0; j < lato; j++) for (let i = 0; i < lato; i++) {
    const at = (a, b) => S[Math.min(lato - 1, Math.max(0, b)) * lato + Math.min(lato - 1, Math.max(0, a))];
    let nx = -(at(i + 1, j) - at(i - 1, j)) * 0.5 * k, ny = (at(i, j - 1) - at(i, j + 1)) * 0.5 * k;   // ny verso l'alto
    const l = Math.hypot(nx, ny, 1); nx /= l; ny /= l;
    const p = ((oy + j) * LATO + ox + i) * 4, q = j * lato + i;
    rgba[p] = H[q] * 255; rgba[p + 1] = (nx * 0.5 + 0.5) * 255; rgba[p + 2] = (ny * 0.5 + 0.5) * 255; rgba[p + 3] = D[q] * 255;
  }
}

// ---- blocco 0: la palla di fuoco (16 fotogrammi) ----
// t 0 → 1: raggio che cresce in fretta e poi piano (come l'espansione vera), riccioli che salgono e ruotano, calore che
// parte dal centro a sacche turbolente e si ritira verso l'interno; negli ultimi fotogrammi la forma si apre in buchi.
// La densità viene da uno «spessore» (quanto volume c'è dietro quel pixel): fitta al centro, morbida ai bordi, come
// una nuvola vera e non un ritaglio di carta
{
  const n1 = perlin(11), n2 = perlin(12), n3 = perlin(13);
  for (let k = 0; k < 16; k++) {
    const t = k / 15, cresce = 1 - Math.pow(1 - t, 2.2);
    const R = 0.6 + 0.3 * cresce, z = t * 1.6;
    cella((k % 4) * 128, Math.floor(k / 4) * 128, 128, (x, y) => {
      // il fuoco sale: i riccioli scivolano verso l'alto col tempo; distorsione del dominio = forma turbolenta
      const wx = x + 0.22 * (fbm(n2, x * 1.3 + 3.1, y * 1.3 - t * 0.9, z, 2) - 0.5);
      const wy = y + 0.22 * (fbm(n3, x * 1.3 - 1.7, y * 1.3 - t * 0.9, z, 2) - 0.5) - t * 0.06;
      const b = riccioli(n1, wx * 2.1, wy * 2.1 - t * 1.2, z * 1.3, 4);
      const g = fbm(n1, wx * 3.3 + 7, wy * 3.3 - t * 1.5, z * 1.7, 4);
      const rr = Math.hypot(wx, wy * 1.05) / R - (b - 0.5) * 0.42;
      const sp = Math.sqrt(Math.max(0, 1 - rr * rr)) * (0.75 + 0.5 * b);          // spessore: una sfera a riccioli
      let d = 1 - Math.exp(-3.4 * sp * (0.7 + 0.6 * g));
      d *= 1 - liscio(0.35, 1.0, t) * liscio(0.6, 0.3, g) * 0.8;                 // alla fine si apre in buchi
      // calore: nelle sacche più spesse, si ritira verso l'interno col tempo
      const h = liscio(0.4, 1.1, sp * (1.12 - t * 0.5) + (g - 0.5) * 1.2) * d;
      return { d, h, s: sp };
    }, { rilievo: 2.2 });
  }
}

// ---- blocco 1: lo sbuffo di fumo (16 fotogrammi) ----
// tanti gomitoli tondi messi insieme (il cavolfiore), che si allargano e si schiacciano un poco; alla fine si sfilaccia.
// Ogni gomitolo è una sfera: lo spessore sommato dà la densità (bordi morbidi) e le normali (ogni gomitolo prende la
// luce sul suo lato)
{
  const n1 = perlin(21), n2 = perlin(22), rnd = casuale(23);
  const gomitoli = [];
  for (let i = 0; i < 10; i++) {
    const a = rnd() * 6.283, d = i === 0 ? 0 : 0.2 + rnd() * 0.32;
    gomitoli.push({ x: Math.cos(a) * d, y: Math.sin(a) * d * 0.8 + 0.04, r: i === 0 ? 0.52 : 0.24 + rnd() * 0.2, vx: Math.cos(a) * (0.08 + rnd() * 0.1), vy: Math.sin(a) * 0.06 + 0.04 });
  }
  for (let k = 0; k < 16; k++) {
    const t = k / 15, cresce = 1 - Math.pow(1 - t, 1.8), z = t * 1.2;
    cella(512 + (k % 4) * 128, Math.floor(k / 4) * 128, 128, (x, y) => {
      const wx = x + 0.2 * (fbm(n2, x * 1.4 + 5, y * 1.4, z, 3) - 0.5), wy = y + 0.2 * (fbm(n2, x * 1.4 - 4, y * 1.4 + 2, z, 3) - 0.5);
      const b = riccioli(n1, wx * 2.6, wy * 2.6 - t * 0.6, z, 4);
      let sp = 0;
      for (const g of gomitoli) {
        const gx = (g.x + g.vx * cresce) * (0.78 + 0.22 * cresce), gy = (g.y + g.vy * cresce) * (0.78 + 0.22 * cresce);
        const rr = g.r * (0.66 + 0.34 * cresce) * (0.88 + 0.3 * (b - 0.5));
        const q = Math.hypot(wx - gx, wy - gy) / rr;
        sp = Math.max(sp, Math.sqrt(Math.max(0, 1 - q * q)) * rr * 2.2) + Math.sqrt(Math.max(0, 1 - q * q)) * rr * 0.25;
      }
      let d = 1 - Math.exp(-3.6 * sp * (0.65 + 0.6 * b));
      // sfilacciato: verso la fine il rumore scava, piano
      const g2 = fbm(n1, wx * 3 + 9, wy * 3, z * 1.5, 4);
      d *= 1 - liscio(0.4, 1.0, t) * liscio(0.62, 0.3, g2) * 0.75;
      return { d: d * 0.97, h: 0, s: sp };
    }, { rilievo: 2.6 });
  }
}

// ---- blocco 2: il lampo (4 varianti) ----
// nucleo bianco e 5-8 lobi corti e larghi, di lunghezza diversa: una fiammata irregolare, non una stella
{
  const n1 = perlin(31), rnd = casuale(32);
  for (let v = 0; v < 4; v++) {
    const lobi = [], nl = 5 + Math.floor(rnd() * 4), giro = rnd() * 6.283;
    for (let i = 0; i < nl; i++) lobi.push({ a: giro + (i + rnd() * 0.6) / nl * 6.283, l: 0.4 + rnd() * 0.3, w: 0.62 + rnd() * 0.3 });
    cella((v % 2) * 256, 512 + Math.floor(v / 2) * 256, 256, (x, y) => {
      const r = Math.hypot(x, y), a = Math.atan2(y, x);
      let lob = 0;
      for (const l of lobi) {
        let da = a - l.a; da = Math.atan2(Math.sin(da), Math.cos(da));
        const larg = l.w * (1 - r / (l.l + 0.05) * 0.25);
        lob = Math.max(lob, Math.exp(-(da * da) / (larg * larg * 0.5)) * liscio(l.l, l.l * 0.35, r));
      }
      const g = fbm(n1, x * 3 + v * 7, y * 3, v * 1.3, 4);
      const nucleo = Math.exp(-r * r / 0.07);
      const d = sat(Math.max(nucleo, lob * (0.65 + 0.5 * (g - 0.5))) * liscio(0.98, 0.7, r));
      return { d, h: sat(nucleo * 1.0 + lob * 0.62) * d };
    }, { margine: 6 / 256, rilievo: 0 });
  }
}

// ---- blocco 3: punto, scoppi della contraerea, corona di terra ----
{
  // 0: punto morbido con il centro caldo (scintille e braci; si allunga nella direzione del moto)
  cella(512, 512, 256, (x, y) => {
    const r2 = x * x + y * y;
    const d = Math.exp(-r2 / 0.09) * 0.9 + Math.exp(-r2 / 0.012) * 0.1;
    return { d: sat(d * liscio(1, 0.75, Math.sqrt(r2))), h: Math.exp(-r2 / 0.05) };
  }, { margine: 6 / 256, rilievo: 0 });
  // 1-2: lo scoppio della contraerea pesante: una palla scura e densa con il bordo strappato in ciuffi corti
  const n1 = perlin(41);
  for (let v = 0; v < 2; v++) {
    const ox = v === 0 ? 768 : 512, oy = v === 0 ? 512 : 768;
    cella(ox, oy, 256, (x, y) => {
      const wx = x + 0.25 * (fbm(n1, x * 2 + v * 5, y * 2, 0.3 + v, 3) - 0.5), wy = y + 0.25 * (fbm(n1, x * 2 - 3, y * 2 + v * 4, 0.7 + v, 3) - 0.5);
      const r = Math.hypot(wx, wy);
      const fine = fbm(n1, wx * 6 + v * 9, wy * 6, 1.9 + v, 4);
      const b = riccioli(n1, wx * 2.4, wy * 2.4, 2.5 + v, 4);
      const d = liscio(0.0, 0.22, 0.62 - r + (b - 0.5) * 0.45 + (fine - 0.5) * 0.35);
      return { d, h: 0 };
    }, { margine: 8 / 256, rilievo: 3.0 });
  }
  // 3: la corona di terra di un colpo o di una bomba al suolo: getti che salgono a ventaglio da una base larga
  const n2 = perlin(42), rnd = casuale(43), getti = [];
  for (let i = 0; i < 9; i++) getti.push({ a: (rnd() - 0.5) * 1.9, l: 0.5 + rnd() * 0.45, w: 0.05 + rnd() * 0.07 });
  cella(768, 768, 256, (x, y) => {
    const yy = (y + 0.8) / 1.6;                       // 0 alla base, 1 in alto
    let g = 0;
    for (const j of getti) {
      const cx = Math.sin(j.a) * yy * 0.95, larg = j.w * (1 + yy * 1.8);
      if (yy > j.l) continue;
      g = Math.max(g, Math.exp(-((x - cx) ** 2) / (larg * larg)) * liscio(j.l, j.l * 0.6, yy));
    }
    const base = Math.exp(-(x * x) / 0.35) * liscio(0.32, 0.0, yy);
    const fine = fbm(n2, x * 5, y * 5, 0.4, 4);
    const d = sat(Math.max(g, base) * (0.7 + 0.6 * (fine - 0.5)) * liscio(-0.02, 0.06, yy));
    return { d, h: 0 };
  }, { margine: 8 / 256, rilievo: 2.4 });
}

// ---- scrittura ----
// WebP con perdita sui tre canali dei dati (morbidi: la perdita non si vede) e alfa senza perdita (la densità decide
// le forme e l'erosione: lì un errore farebbe righe)
await sharp(Buffer.from(rgba.buffer), { raw: { width: LATO, height: LATO, channels: 4 } })
  .webp({ quality: 88, alphaQuality: 100, smartSubsample: true, effort: 6 }).toFile(FUORI);

// anteprima per guardarla: fuoco con i colori veri, fumo illuminato da in alto a sinistra, su fondo azzurro
const ant = new Uint8ClampedArray(LATO * LATO * 3);
const rampa = h => h > 0.85 ? [255, 244, 214] : h > 0.55 ? [255, 168, 72] : h > 0.3 ? [214, 84, 28] : [90, 30, 12];
for (let j = 0; j < LATO; j++) for (let i = 0; i < LATO; i++) {
  const p = (j * LATO + i) * 4, a = rgba[p + 3] / 255, h = rgba[p] / 255;
  const nx = rgba[p + 1] / 127.5 - 1, ny = rgba[p + 2] / 127.5 - 1;
  const luce = sat(0.55 + 0.6 * (-nx * 0.5 + ny * 0.8));
  const fumo = [70 * (0.5 + luce), 66 * (0.5 + luce), 62 * (0.5 + luce)];
  const c = h > 0.08 ? rampa(h).map((v, q) => v * sat(h * 2.2) + fumo[q] * (1 - sat(h * 2.2))) : fumo;
  const fondo = [143, 182, 220];
  for (let q = 0; q < 3; q++) ant[(j * LATO + i) * 3 + q] = fondo[q] * (1 - a) + c[q] * a;
}
await sharp(Buffer.from(ant.buffer), { raw: { width: LATO, height: LATO, channels: 3 } }).png().toFile('/tmp/fiamme-prova.png');
console.log('scritto', FUORI);
