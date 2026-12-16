// Aurora Squadron: Pacific 1942 — le piante a ciuffi (pacifico/ALBERI.md). Nato il 15/12 per la prova (§5): due varianti
// di piante.glb da mettere accanto alle piante di allora (Meshy) e far scegliere a Davide, stile «realistico morbido».
//   V1 (strada A): l'albero è island_tree_01 di Poly Haven (CC0, 3,7 milioni di poligoni): il legno ridotto, le foglie vere
//      fotografate a ciuffi; il cespuglio ha la struttura di EZ-Tree con gli stessi ciuffi. Una palma CC0 non c'è: resta
//      quella di allora (Meshy). La roccia resta quella di oggi;
//   V2 (strade B + D): Casuarina e naupaka con i rami di EZ-Tree (MIT) e i ciuffi disegnati qui (aghi, rosette), la palma
//      da cocco fatta da questo strumento (tronco piegato ad anelli, 19 fronde, noci). La roccia resta quella di oggi.
//   MISTO (scelto da Davide il 15/12, sono le piante del gioco): albero e cespuglio di V1, palma di V2 col tronco più
//      grosso e più chiaro, roccia di Meshy. Scrive direttamente src/modelli/piante.glb.
// Le foglie sono «cartoncini a ciuffo», come negli alberi dei giochi grandi: le foglie vicine si raggruppano (k-medie) e
// ogni gruppo diventa tre fogli incrociati (uno quasi steso, due in piedi) con la foto di un ciuffo, trasparente intorno.
// Le normali dei fogli sono «a palla» (quasi quelle di una sfera intorno alla chioma: luce morbida, niente fogli che
// si accendono e si spengono girando), l'ombra dentro la chioma sta nei colori dei vertici, e l'attributo _VENTO dice
// quanto ogni vertice si muove col vento (x: tutta la pianta, cresce con l'altezza; y: il fremito delle foglie).
// Un'immagine sola per specie (1024 × 1024 WebP con trasparenza): ciuffi e corteccia insieme, così ogni specie resta
// una maglia e un materiale (le chiamate di disegno restano quelle di oggi). Il materiale è alphaMode MASK: il gioco lo
// riconosce da lì (grafica/piante.js) e usa le foglie con vento e luce passante; le specie opache restano come oggi.
//
// Non fa parte della build. Si usa a mano (Playwright col suo Chromium e Vite del repository; librerie glTF a parte):
//   NODE_PATH=/tmp/gltf/node_modules node app-sorgenti/aurora-squadron/pacifico/strumenti/prepara-alberi.mjs misto|v1|v2 \
//     [--fonti=/tmp/alberi] [--anteprime=cartella]
// Fonti (--fonti): ph/t01_1k.gltf + ph/t01.bin + ph/t01_leaves_diff_2k.jpg + ph/t01_leaves_alpha_2k.png +
// ph/t01_branches_diff_2k.jpg (Poly Haven island_tree_01, https://polyhaven.com/a/island_tree_01) e il pacchetto npm
// @dgreenheck/ez-tree 1.1.0 scompattato in npm/ez/package. Esce src/modelli/piante.glb (misto) o piante-v1.glb / piante-v2.glb.
// Parte da piante.glb com'è (ne tiene le specie che non rifà, oggi la roccia): rifatto il misto, v1 avrebbe la palma nuova
// e non più quella di Meshy (che resta nella storia di git, prima del commit del misto).
import { createRequire } from 'node:module';
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { createServer } from 'vite';

const qui = dirname(fileURLToPath(import.meta.url));
const gioco = resolve(qui, '..');
const require = createRequire(import.meta.url);
const { chromium } = require('playwright');
const NM = (process.env.NODE_PATH || '/tmp/gltf/node_modules').split(':')[0];
const richiedi = createRequire(join(NM, 'x.js'));
const { NodeIO } = richiedi('@gltf-transform/core');
const { ALL_EXTENSIONS, EXTTextureWebP } = richiedi('@gltf-transform/extensions');
const { MeshoptSimplifier } = richiedi('meshoptimizer');
const sharp = richiedi('sharp');

const variante = process.argv[2];
if (!['misto', 'v1', 'v2'].includes(variante)) { console.error('uso: node prepara-alberi.mjs misto|v1|v2 [--fonti=…] [--anteprime=…]'); process.exit(1); }
// albero e cespuglio di Poly Haven (v1 e misto) o di EZ-Tree (v2); la palma nuova (v2 e misto)
const ALBERO_PH = variante !== 'v2', PALMA_NUOVA = variante !== 'v1';
const opz = Object.fromEntries(process.argv.slice(3).filter(a => a.startsWith('--')).map(a => { const [k, v] = a.slice(2).split('='); return [k, v ?? true]; }));
const FONTI = resolve(opz.fonti || '/tmp/alberi');
const USCITA = resolve(gioco, variante === 'misto' ? 'src/modelli/piante.glb' : `src/modelli/piante-${variante}.glb`);
const OGGI = resolve(gioco, 'src/modelli/piante.glb');
await MeshoptSimplifier.ready;

// ---------------------------------------------------------------- piccoli aiuti
function casuale(seme) {
  let a = seme >>> 0;
  return () => { a = (a + 0x6D2B79F5) >>> 0; let t = a; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
}
const add = (a, b) => [a[0] + b[0], a[1] + b[1], a[2] + b[2]];
const sub = (a, b) => [a[0] - b[0], a[1] - b[1], a[2] - b[2]];
const mul = (a, k) => [a[0] * k, a[1] * k, a[2] * k];
const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
const norm = a => { const l = Math.hypot(a[0], a[1], a[2]) || 1; return [a[0] / l, a[1] / l, a[2] / l]; };
const mix = (a, b, t) => [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t];
const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x));
const liscio = (a, b, x) => { const t = clamp((x - a) / (b - a)); return t * t * (3 - 2 * t); };
const SU = [0, 1, 0];

// una maglia in costruzione: posizioni, normali, UV, colori (ombra dentro la pianta), vento
const nuova = () => ({ pos: [], nor: [], uv: [], col: [], ven: [], idx: [] });
function vertice(m, p, n, uv, c, v) {
  m.pos.push(...p); m.nor.push(...n); m.uv.push(...uv); m.col.push(...c); m.ven.push(...v);
  return m.pos.length / 3 - 1;
}
const triangoli = m => m.idx.length / 3;

// ---------------------------------------------------------------- l'immagine: dove sta cosa
// 1024 × 1024: righe 0-2 dodici caselle di foglie da 256, riga 3 la corteccia. Le palme hanno un'altra pianta (sotto)
const LATO = 1024, T = 256;
const casella = k => ({ x: (k % 4) * T, y: Math.floor(k / 4) * T, w: T, h: T });
const CORTECCIA = { x: 0, y: 3 * T, w: LATO, h: T };
const PALMA = { frondaA: { x: 0, y: 0, w: LATO, h: T }, frondaB: { x: 0, y: T, w: LATO, h: T }, secca: { x: 0, y: 2 * T, w: LATO, h: T },
  tronco: { x: 0, y: 3 * T, w: 768, h: T }, cocco: { x: 768, y: 3 * T, w: 256, h: T } };
// UV di un punto (u, v da 0 a 1) di un riquadro, col margine di 6 px dei disegni (v verso il basso, come glTF)
const uvIn = (r, u, v) => [(r.x + 6 + u * (r.w - 12)) / LATO, (r.y + 6 + v * (r.h - 12)) / LATO];

// ---------------------------------------------------------------- k-medie (le foglie in ciuffi)
function kmedie(P, K, seme, giri = 12) {
  const n = P.length / 3, caso = casuale(seme), C = new Float64Array(K * 3), D = new Float64Array(n).fill(Infinity);
  const d2 = (i, k) => { const x = P[i * 3] - C[k * 3], y = P[i * 3 + 1] - C[k * 3 + 1], z = P[i * 3 + 2] - C[k * 3 + 2]; return x * x + y * y + z * z; };
  let i0 = Math.floor(caso() * n);
  C.set([P[i0 * 3], P[i0 * 3 + 1], P[i0 * 3 + 2]], 0);
  for (let k = 1; k < K; k++) {   // k-medie++: i centri nuovi lontano dai vecchi
    let somma = 0;
    for (let i = 0; i < n; i++) { const d = d2(i, k - 1); if (d < D[i]) D[i] = d; somma += D[i]; }
    let r = caso() * somma, i = 0;
    for (; i < n - 1; i++) { r -= D[i]; if (r <= 0) break; }
    C.set([P[i * 3], P[i * 3 + 1], P[i * 3 + 2]], k * 3);
  }
  const A = new Int32Array(n), S = new Float64Array(K * 3), N = new Int32Array(K);
  for (let g = 0; g < giri; g++) {
    S.fill(0); N.fill(0);
    for (let i = 0; i < n; i++) {
      let mk = 0, md = Infinity;
      for (let k = 0; k < K; k++) { const d = d2(i, k); if (d < md) { md = d; mk = k; } }
      A[i] = mk; N[mk]++; S[mk * 3] += P[i * 3]; S[mk * 3 + 1] += P[i * 3 + 1]; S[mk * 3 + 2] += P[i * 3 + 2];
    }
    for (let k = 0; k < K; k++) if (N[k]) for (let c = 0; c < 3; c++) C[k * 3 + c] = S[k * 3 + c] / N[k];
  }
  const rms = new Float64Array(K);
  for (let i = 0; i < n; i++) rms[A[i]] += d2(i, A[i]);
  const gruppi = [];
  for (let k = 0; k < K; k++) if (N[k]) gruppi.push({ c: [C[k * 3], C[k * 3 + 1], C[k * 3 + 2]], n: N[k], rms: Math.sqrt(rms[k] / N[k]) });
  return gruppi;
}

// ---------------------------------------------------------------- i ciuffi di foglie su cartoncino
// gruppi: dalle k-medie (in metri). o: { H, tLato: [caselle per i fogli in piedi], tSopra: [per quello steso], piu
// (metri in più del raggio: la mezza foglia), pende (i ciuffi pendono: fogli in piedi un po' più giù e più alti),
// fogli (2 o 3), rMin, scala (il raggio del foglio per lo scarto dal centro del gruppo, di serie 1,3), seme }
function ciuffi(m, gruppi, o) {
  const caso = casuale(o.seme);
  // la chioma: un ellissoide intorno ai centri dei ciuffi
  const peso = gruppi.reduce((a, g) => a + g.n, 0);
  const cc = gruppi.reduce((a, g) => add(a, mul(g.c, g.n / peso)), [0, 0, 0]);
  const cr = [0.5, 0.5, 0.5];
  for (const g of gruppi) {
    const r = g.rms * (o.scala || 1.3) + o.piu;
    cr[0] = Math.max(cr[0], Math.hypot(g.c[0] - cc[0], g.c[2] - cc[2]) + r * 0.6);
    cr[1] = Math.max(cr[1], Math.abs(g.c[1] - cc[1]) + r * 0.6);
  }
  cr[2] = cr[0];
  const foglio = (centro, n, su, w, h, rett, specchia, tinta) => {
    n = norm(n);
    su = norm(sub(su, mul(n, dot(su, n))));
    const dx = norm(cross(su, n));
    const fuori = norm([(centro[0] - cc[0]) / cr[0], (centro[1] - cc[1]) / cr[1], (centro[2] - cc[2]) / cr[2]]);
    const nf = dot(n, fuori) >= 0 ? n : mul(n, -1);
    const vv = [];
    for (const [a, b] of [[-1, 1], [1, 1], [1, -1], [-1, -1]]) {
      const p = add(add(centro, mul(dx, a * w / 2)), mul(su, b * h / 2));
      const q = [(p[0] - cc[0]) / cr[0], (p[1] - cc[1]) / cr[1], (p[2] - cc[2]) / cr[2]];
      const e = Math.hypot(...q);
      // normale «a palla» e ombra dentro la chioma (più chiaro in cima)
      const nb = norm(mix(nf, norm(q), 0.75));
      let ao = (0.5 + 0.5 * liscio(0.2, 1.05, e)) * (0.92 + 0.12 * clamp(q[1], -1, 1));
      const c = [ao * tinta[0], ao * tinta[1], ao * tinta[2]];
      const u = specchia ? (a < 0 ? 1 : 0) : (a < 0 ? 0 : 1), v = b > 0 ? 0 : 1;
      vv.push(vertice(m, p, nb, uvIn(rett, u, v), c, [Math.pow(clamp(p[1] / o.H), 1.5), 1]));
    }
    m.idx.push(vv[0], vv[3], vv[2], vv[0], vv[2], vv[1]);
  };
  for (const g of gruppi) {
    const r = Math.max(o.rMin || 0.3, g.rms * (o.scala || 1.3) + o.piu);
    let fh = [g.c[0] - cc[0], 0, g.c[2] - cc[2]];
    if (Math.hypot(fh[0], fh[2]) < 0.05) { const a = caso() * 6.283; fh = [Math.cos(a), 0, Math.sin(a)]; }
    fh = norm(fh);
    const fuori = norm(sub(g.c, cc));
    // ogni ciuffo un poco più giallo o più blu, un poco più chiaro o più scuro
    const j = (caso() - 0.5) * 0.14, l = 1 + (caso() - 0.5) * 0.14;
    const tinta = [l * (1 + j), l, l * (1 - j * 0.8)];
    // il foglio quasi steso, girato a caso
    const ns = norm(add(add(SU, mul(fuori, 0.5)), [(caso() - 0.5) * 0.3, 0, (caso() - 0.5) * 0.3]));
    const a = caso() * 6.283;
    foglio(g.c, ns, [Math.cos(a), 0, Math.sin(a)], 2 * r, 2 * r, casella(o.tSopra[Math.floor(caso() * o.tSopra.length)]), caso() < 0.5, tinta);
    // i fogli in piedi, incrociati intorno alla direzione verso fuori
    const base = Math.atan2(fh[2], fh[0]);
    const quanti = (o.fogli || 3) - 1;
    for (let s = 0; s < quanti; s++) {
      const ang = base + (quanti === 1 ? 0 : (s ? 1 : -1) * Math.PI / 4) + (caso() - 0.5) * 0.4;
      const nv = norm([Math.cos(ang), 0.12, Math.sin(ang)]);
      const centro = o.pende ? add(g.c, [0, -r * 0.25, 0]) : g.c;
      foglio(centro, nv, SU, 2 * r, 2 * r * (o.pende ? 1.25 : 1), casella(o.tLato[Math.floor(caso() * o.tLato.length)]), caso() < 0.5, tinta);
    }
  }
  return { cc, cr };
}

// ---------------------------------------------------------------- il legno
// w: { pos, nor, idx, liv? } già in metri. voluti: triangoli. Si saldano i vertici (le cuciture delle UV di EZ-Tree e di
// Poly Haven), si riduce, e ogni vertice prende UV nella corteccia, ombra e vento
function salda(w) {
  const chiave = new Map(), pos = [], nor = [], liv = [], idx = [];
  const q = x => Math.round(x * 1e4);
  const rim = new Int32Array(w.pos.length / 3).fill(-1);
  for (const i of w.idx) {
    if (rim[i] < 0) {
      const k = `${q(w.pos[i * 3])},${q(w.pos[i * 3 + 1])},${q(w.pos[i * 3 + 2])}`;
      let j = chiave.get(k);
      if (j === undefined) { j = pos.length / 3; chiave.set(k, j); pos.push(w.pos[i * 3], w.pos[i * 3 + 1], w.pos[i * 3 + 2]); nor.push(w.nor[i * 3], w.nor[i * 3 + 1], w.nor[i * 3 + 2]); liv.push(w.liv ? w.liv[i] : 0); }
      rim[i] = j;
    }
    idx.push(rim[i]);
  }
  // via i triangoli rimasti senza area
  const pulito = [];
  for (let t = 0; t < idx.length; t += 3) if (idx[t] !== idx[t + 1] && idx[t + 1] !== idx[t + 2] && idx[t] !== idx[t + 2]) pulito.push(idx[t], idx[t + 1], idx[t + 2]);
  return { pos: Float32Array.from(pos), nor, liv, idx: Uint32Array.from(pulito) };
}
function riduci(w, voluti) {
  if (voluti * 3 >= w.idx.length) return w.idx;
  let migliore = w.idx;
  for (const e of [0.01, 0.03, 0.06, 0.1, 0.2]) {
    const [r] = MeshoptSimplifier.simplify(w.idx, w.pos, 3, voluti * 3, e, []);
    if (r.length) migliore = r;
    if (r.length / 3 <= voluti * 1.2) break;
  }
  return migliore;
}
function legno(m, w, voluti, H, tinte = [0.85, 0.66]) {
  const s = salda(w), idx = riduci(s, voluti), mappa = new Map();
  for (const i of idx) {
    let j = mappa.get(i);
    if (j === undefined) {
      const p = [s.pos[i * 3], s.pos[i * 3 + 1], s.pos[i * 3 + 2]], n = norm([s.nor[i * 3], s.nor[i * 3 + 1], s.nor[i * 3 + 2]]);
      // la corteccia gira intorno al ramo seguendo la normale (seno: niente cucitura), sale con l'altezza
      const u = 0.5 + 0.48 * Math.sin(Math.atan2(n[2], n[0])), v = clamp(p[1] / H, 0, 1);
      const scuro = s.liv[i] ? tinte[1] : tinte[0] * (0.75 + 0.25 * clamp(p[1] / 2));
      j = vertice(m, p, n, uvIn(CORTECCIA, u, v), [scuro, scuro, scuro], [Math.pow(clamp(p[1] / H), 1.5), 0]);
      mappa.set(i, j);
    }
    m.idx.push(j);
  }
}

// ---------------------------------------------------------------- la palma da cocco (V2)
// tronco piegato ad anelli, una corona di fronde a mezza V (le foglioline scendono dai due lati della nervatura), fronde
// giovani dritte e fronde secche pendenti, qualche noce. Alta 9,5 m come quella di oggi
function palma(media) {
  const m = nuova(), caso = casuale(media ? 77 : 7), H = 9.5;
  const alto = 8.4, piega = 1.5;
  const asse = t => [piega * Math.pow(t, 1.7), alto * t, 0];
  const S = media ? 5 : 10, G = media ? 5 : 7;
  for (let i = 0; i <= S; i++) {
    const t = i / S, c = asse(t), dir = norm(sub(asse(Math.min(1, t + 0.01)), asse(Math.max(0, t - 0.01))));
    // (15/12, scelta del misto) il tronco più grosso: 0,24 m sembrava un palo visto dalla cinepresa di gioco
    const r = 0.34 * (1 + 0.45 * Math.pow(1 - t, 8)) * (1 - 0.22 * t);
    const lato = norm(cross(dir, [0, 0, 1])), avanti = norm(cross(lato, dir));
    for (let g = 0; g <= G; g++) {
      const a = g / G * Math.PI * 2, n = add(mul(lato, Math.cos(a)), mul(avanti, Math.sin(a)));
      vertice(m, add(c, mul(n, r)), n, uvIn(PALMA.tronco, t, 0.5 + 0.48 * Math.sin(a)), [1, 1, 1], [Math.pow(c[1] / H, 1.5), 0]);
    }
  }
  for (let i = 0; i < S; i++) for (let g = 0; g < G; g++) {
    const a = i * (G + 1) + g, b = a + G + 1;
    m.idx.push(a, b, a + 1, a + 1, b, b + 1);
  }
  const cima = asse(1), cc = add(cima, [0, -0.2, 0]);
  // le fronde: (angolo d'alzata, lunghezza, quale disegno). Un giro di fronde ogni 137,5° (come crescono davvero)
  const fronde = [];
  const nVerdi = media ? 9 : 13, nGiovani = media ? 0 : 3, nSecche = media ? 0 : 3;
  for (let k = 0; k < nVerdi; k++) fronde.push({ alza: 12 + caso() * 28 - (k % 3) * 9, L: 4.3 + caso() * 0.9, r: caso() < 0.5 ? PALMA.frondaA : PALMA.frondaB, chin: 0.55 });
  for (let k = 0; k < nGiovani; k++) fronde.push({ alza: 55 + caso() * 15, L: 2.8 + caso() * 0.6, r: PALMA.frondaA, chin: 0.25 });
  for (let k = 0; k < nSecche; k++) fronde.push({ alza: -55 - caso() * 20, L: 3.2 + caso() * 0.5, r: PALMA.secca, chin: 0.2 });
  const passi = media ? 3 : 6;
  fronde.forEach((f, k) => {
    const az = k * 2.39996 + caso() * 0.3, oriz = [Math.cos(az), 0, Math.sin(az)], al = f.alza * Math.PI / 180;
    const larga = (media ? 1.05 : 0.95) * (f.L / 4.6);
    // la nervatura: parte con l'alzata e si piega giù col peso
    const punto = s => add(cima, add(mul(oriz, Math.cos(al) * s * f.L), [0, Math.sin(al) * s * f.L - f.chin * Math.pow(s * f.L, 2) / f.L, 0]));
    for (const lato of [-1, 1]) {
      const vv = [];
      for (let i = 0; i <= passi; i++) {
        const s = i / passi, p = punto(s), tg = norm(sub(punto(Math.min(1, s + 0.02)), punto(Math.max(0, s - 0.02))));
        const fianco = mul(norm(cross(tg, SU)), lato);
        const w = larga * Math.pow(Math.sin(Math.PI * Math.min(1, s * 1.05 + 0.02)), 0.55);
        // a mezza V: le foglioline vanno di fianco e un po' giù
        const fuori = add(p, add(mul(fianco, w * 0.88), [0, -w * 0.45, 0]));
        const nl = norm(add(cross(tg, sub(fuori, p)), [0, 0.0001, 0]));
        const ns = dot(nl, SU) >= 0 ? nl : mul(nl, -1);
        for (const [q, v] of [[p, 0], [fuori, 1]]) {
          const nb = norm(mix(ns, norm(sub(q, cc)), 0.55));
          const ao = (0.62 + 0.38 * s) * (f.r === PALMA.secca ? 0.9 : 1);
          vv.push(vertice(m, q, nb, uvIn(f.r, s, v), [ao, ao, ao], [Math.pow(clamp(q[1] / H), 1.5), 0.3 + 0.7 * s]));
        }
      }
      for (let i = 0; i < passi; i++) { const a = vv[i * 2], b = vv[i * 2 + 1], c = vv[i * 2 + 2], d = vv[i * 2 + 3]; m.idx.push(a, c, b, b, c, d); }
    }
  });
  if (!media) {   // le noci: icosaedri piccoli sotto la corona
    const t = (1 + Math.sqrt(5)) / 2;
    const V = [[-1, t, 0], [1, t, 0], [-1, -t, 0], [1, -t, 0], [0, -1, t], [0, 1, t], [0, -1, -t], [0, 1, -t], [t, 0, -1], [t, 0, 1], [-t, 0, -1], [-t, 0, 1]].map(norm);
    const F = [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]];
    for (let k = 0; k < 5; k++) {
      const a = k * 1.3 + caso(), c = add(cima, [Math.cos(a) * 0.4, -0.45 - caso() * 0.2, Math.sin(a) * 0.4]);
      const base = m.pos.length / 3;
      for (const v of V) vertice(m, add(c, mul(v, 0.14)), v, uvIn(PALMA.cocco, 0.5, 0.5), [0.8, 0.8, 0.8], [Math.pow(c[1] / H, 1.5), 0.1]);
      for (const f of F) m.idx.push(base + f[0], base + f[1], base + f[2]);
    }
  }
  return m;
}

// ---------------------------------------------------------------- l'immagine: dal browser a WebP
// il colore sotto il trasparente si allarga dai pixel pieni (le immagini rimpicciolite e il filtro non fanno bordi neri)
function allarga(rgba) {
  const n = LATO * LATO, pieno = new Uint8Array(n);
  for (let i = 0; i < n; i++) pieno[i] = rgba[i * 4 + 3] >= 128 ? 1 : 0;
  let medio = [0, 0, 0], q = 0;
  for (let i = 0; i < n; i++) if (pieno[i]) { medio[0] += rgba[i * 4]; medio[1] += rgba[i * 4 + 1]; medio[2] += rgba[i * 4 + 2]; q++; }
  medio = medio.map(c => c / Math.max(1, q));
  for (let giro = 0; giro < 12; giro++) {
    const nuovi = [];
    for (let y = 0; y < LATO; y++) for (let x = 0; x < LATO; x++) {
      const i = y * LATO + x;
      if (pieno[i]) continue;
      let r = 0, g = 0, b = 0, c = 0;
      for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
        const xx = x + dx, yy = y + dy;
        if (xx < 0 || yy < 0 || xx >= LATO || yy >= LATO) continue;
        const j = yy * LATO + xx;
        if (pieno[j]) { r += rgba[j * 4]; g += rgba[j * 4 + 1]; b += rgba[j * 4 + 2]; c++; }
      }
      if (c) nuovi.push(i, r / c, g / c, b / c);
    }
    for (let k = 0; k < nuovi.length; k += 4) { const i = nuovi[k]; rgba[i * 4] = nuovi[k + 1]; rgba[i * 4 + 1] = nuovi[k + 2]; rgba[i * 4 + 2] = nuovi[k + 3]; pieno[i] = 1; }
  }
  for (let i = 0; i < n; i++) if (!pieno[i]) { rgba[i * 4] = medio[0]; rgba[i * 4 + 1] = medio[1]; rgba[i * 4 + 2] = medio[2]; }
}
// il colore medio (lineare) dei pixel pieni di alcuni riquadri: fa da fondo alle sagome lontane
const lin = c => (c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4));
function medioDi(rgba, riquadri, scuro = 0.8) {
  const s = [0, 0, 0];
  let q = 0;
  for (const r of riquadri) for (let y = r.y; y < r.y + r.h; y += 2) for (let x = r.x; x < r.x + r.w; x += 2) {
    const i = (y * LATO + x) * 4;
    if (rgba[i + 3] < 128) continue;
    for (let c = 0; c < 3; c++) s[c] += lin(rgba[i + c] / 255);
    q++;
  }
  return s.map(c => +(c / Math.max(1, q) * scuro).toFixed(4));
}

// ---------------------------------------------------------------- il browser
const server = await createServer({ root: gioco, configFile: false, logLevel: 'error', optimizeDeps: { noDiscovery: true, include: [] },
  server: { port: 0, host: '127.0.0.1', fs: { allow: [resolve(gioco, '../../..'), FONTI] } },
  // EZ-Tree sta fuori dal repository: il suo `three` è quello del gioco (un modulo solo)
  resolve: { alias: [{ find: /^three$/, replacement: require.resolve('three').replace(/three\.cjs$/, 'three.module.js') }] } });
await server.listen();
const base = server.resolvedUrls.local[0];
const browser = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
const pagina = await browser.newPage({ viewport: { width: 512, height: 512 } });
const errori = [];
pagina.on('pageerror', e => errori.push(String(e)));
// i file delle fonti, serviti alla pagina sotto /__fonti/
await pagina.route('**/__fonti/**', (rotta, rich) => {
  const nome = decodeURIComponent(new URL(rich.url()).pathname.split('/__fonti/')[1]);
  try { rotta.fulfill({ body: readFileSync(join(FONTI, nome)) }); } catch { rotta.fulfill({ status: 404, body: '' }); }
});
await pagina.goto(`${base}index.html`, { waitUntil: 'commit' });
await pagina.setContent('<!doctype html><body></body>');
const MODULO = `${base}strumenti/prepara-alberi-pagina.js`;
const EZ = `${base}@fs${join(FONTI, 'npm/ez/package/src/lib/tree.js')}`;
const inPagina = (fn, arg) => pagina.evaluate(async ({ MODULO, fn, arg }) => (await import(MODULO))[fn](...arg), { MODULO, fn, arg });

// ---------------------------------------------------------------- le specie
// EZ-Tree: rami in metri (alto H, oppure largo × alto per i cespugli) e i centri delle foglie
async function daEZ(opzioni, misure) {
  const r = await inPagina('rami', [EZ, opzioni]);
  const fogliaMezza = (opzioni.leaves.size || 1) / 2;
  const centri = [];
  for (let i = 0; i < r.foglie.length; i += 6) centri.push(r.foglie[i] + r.foglie[i + 3] * fogliaMezza, r.foglie[i + 1] + r.foglie[i + 4] * fogliaMezza, r.foglie[i + 2] + r.foglie[i + 5] * fogliaMezza);
  let mn = [1e9, 1e9, 1e9], mx = [-1e9, -1e9, -1e9];
  for (const A of [r.pos, centri]) for (let i = 0; i < A.length; i += 3) for (let c = 0; c < 3; c++) { mn[c] = Math.min(mn[c], A[i + c]); mx[c] = Math.max(mx[c], A[i + c]); }
  const ky = misure.H / (mx[1] - Math.min(0, mn[1]));
  const kx = misure.largo ? misure.largo / Math.max(mx[0] - mn[0], mx[2] - mn[2]) : ky;
  const sc = (A, i) => [A[i] * kx, A[i + 1] * ky, A[i + 2] * kx];
  const pos = [], fog = [];
  for (let i = 0; i < r.pos.length; i += 3) pos.push(...sc(r.pos, i));
  for (let i = 0; i < centri.length; i += 3) fog.push(...sc(centri, i));
  return { legno: { pos, nor: r.nor, idx: r.idx, liv: r.liv }, foglie: Float32Array.from(fog), piu: fogliaMezza * kx * 0.6, nFoglie: centri.length / 3 };
}

// Poly Haven island_tree_01: tronco (primitiva 0), foglie (1), rami (2). Alto ~5 m: si porta a H
const ph = JSON.parse(readFileSync(join(FONTI, 'ph/t01_1k.gltf'), 'utf8'));
function accessorio(k) { const a = ph.accessors[k], v = ph.bufferViews[a.bufferView]; return { offset: (v.byteOffset || 0) + (a.byteOffset || 0), count: a.count, tipo: a.componentType }; }
const PRIM = ph.meshes[0].primitives.map(p => ({ pos: accessorio(p.attributes.POSITION), nor: accessorio(p.attributes.NORMAL), uv: accessorio(p.attributes.TEXCOORD_0), idx: accessorio(p.indices) }));
let BIN = null;
function primitivaPH(k) {
  BIN ||= readFileSync(join(FONTI, 'ph/t01.bin'));
  const p = PRIM[k], ab = BIN.buffer.slice(BIN.byteOffset, BIN.byteOffset + BIN.byteLength);
  const I = p.idx.tipo === 5125 ? Uint32Array : Uint16Array;
  return { pos: new Float32Array(ab, p.pos.offset, p.pos.count * 3), nor: new Float32Array(ab, p.nor.offset, p.pos.count * 3), idx: new I(ab, p.idx.offset, p.idx.count) };
}
const PH_FOGLIE = { bin: '/__fonti/ph/t01.bin', diff: '/__fonti/ph/t01_leaves_diff_2k.jpg', alfa: '/__fonti/ph/t01_leaves_alpha_2k.png', ...PRIM[1] };

// le caselle di foglie Poly Haven: 12 ciuffi veri, otto visti di lato e quattro dall'alto
function caselleFoglieph(gruppiPH) {
  const ordinati = [...gruppiPH].sort((a, b) => a.rms - b.rms);
  const scelti = [];
  for (let k = 0; k < 12; k++) scelti.push(ordinati[Math.floor(ordinati.length * (0.3 + 0.5 * k / 11))]);
  return scelti.map((g, k) => {
    const fuori = norm([g.c[0], 0, g.c[2]]);
    return { ...casella(k), tipo: 'ph', centro: g.c, raggio: g.rms * 1.3,
      vista: k < 8 ? norm(add(fuori, [0, 0.15, 0])) : [0, 1, 0], su: k < 8 ? SU : [0, 0, -1] };
  });
}

const specie = {};   // nome → { vicina, media, rgba, colore }
const caso = casuale(4242);
const H_ALBERO = 11, H_PALMA = 9.5;
const CESPUGLIO = { H: 1.7, largo: 2.8 };
// i cespugli: la struttura del bush_2 di EZ-Tree, più basso e largo (naupaka: un cuscino tondo di rametti)
const EZ_CESPUGLIO = { seed: 3131, type: 'deciduous',
  bark: { type: 'oak', tint: 0xffffff, flatShading: false, textured: false, textureScale: { x: 1, y: 1 } },
  branch: { levels: 2, angle: { 1: 48, 2: 35, 3: 60 }, children: { 0: 11, 1: 3, 2: 2 }, force: { direction: { x: 0, y: 1, z: 0 }, strength: -0.015 },
    gnarliness: { 0: 0.02, 1: 0.12, 2: 0.08, 3: 0.09 }, length: { 0: 0.1, 1: 12, 2: 6.5, 3: 4.6 }, radius: { 0: 0.5, 1: 0.6, 2: 0.7, 3: 0.7 },
    sections: { 0: 3, 1: 4, 2: 5, 3: 10 }, segments: { 0: 4, 1: 4, 2: 3, 3: 3 }, start: { 1: 0.5, 2: 0.45, 3: 0 },
    taper: { 0: 0.7, 1: 0.7, 2: 0.7, 3: 0.7 }, twist: { 0: 0, 1: 0, 2: 0, 3: 0 } },
  leaves: { type: 'oak', billboard: 'single', angle: 50, count: 9, start: 0.2, size: 2.6, sizeVariance: 0.4, tint: 0xffffff, alphaTest: 0.5 },
  trellis: { enabled: false } };
// Casuarina equisetifolia (ironwood, «pino australiano»): tronco dritto, rami lunghi e aperti, ciuffi di aghi che pendono
const EZ_CASUARINA = { seed: Number(opz['seme-albero'] ?? 5521), type: 'deciduous',
  bark: { type: 'oak', tint: 0xffffff, flatShading: false, textured: false, textureScale: { x: 1, y: 1 } },
  branch: { levels: 3, angle: { 1: 58, 2: 45, 3: 35 }, children: { 0: 13, 1: 4, 2: 3 }, force: { direction: { x: 0, y: 1, z: 0 }, strength: -0.012 },
    gnarliness: { 0: 0.04, 1: 0.16, 2: 0.14, 3: 0.08 }, length: { 0: 36, 1: 14, 2: 6, 3: 2.6 }, radius: { 0: 1.3, 1: 0.45, 2: 0.6, 3: 0.6 },
    sections: { 0: 10, 1: 6, 2: 4, 3: 3 }, segments: { 0: 7, 1: 5, 2: 3, 3: 3 }, start: { 1: 0.32, 2: 0.3, 3: 0.2 },
    taper: { 0: 0.75, 1: 0.7, 2: 0.7, 3: 0.7 }, twist: { 0: 0, 1: 0, 2: 0, 3: 0 } },
  leaves: { type: 'pine', billboard: 'single', angle: 35, count: 7, start: 0.1, size: 2.2, sizeVariance: 0.35, tint: 0xffffff, alphaTest: 0.5 },
  trellis: { enabled: false } };

async function costruisciAlbero() {
  if (ALBERO_PH) {
    // il legno: tronco intero e i rami più grossi (i rametti sottili, con gli spigoli corti, restano fuori)
    const tr = primitivaPH(0), ra = primitivaPH(2), fo = primitivaPH(1);
    let mx = 0;
    for (let i = 1; i < fo.pos.length; i += 3) mx = Math.max(mx, fo.pos[i]);
    const k = H_ALBERO / mx;
    const scala = A => Array.from(A, v => v * k);
    const spessi = [];
    for (let t = 0; t < ra.idx.length; t += 3) {
      const [a, b, c] = [ra.idx[t], ra.idx[t + 1], ra.idx[t + 2]];
      const e = (i, j) => Math.hypot(ra.pos[i * 3] - ra.pos[j * 3], ra.pos[i * 3 + 1] - ra.pos[j * 3 + 1], ra.pos[i * 3 + 2] - ra.pos[j * 3 + 2]);
      if (Math.min(e(a, b), e(b, c), e(c, a)) > 0.012) spessi.push(a, b, c);
    }
    const nTr = tr.pos.length / 3;
    const legnoPH = (conRami) => ({ pos: [...scala(tr.pos), ...(conRami ? scala(ra.pos) : [])], nor: [...tr.nor, ...(conRami ? ra.nor : [])],
      idx: [...tr.idx, ...(conRami ? spessi.map(i => i + nTr) : [])], liv: [...new Array(nTr).fill(0), ...(conRami ? new Array(ra.pos.length / 3).fill(1) : [])] });
    // le foglie: un punto ogni 6 triangoli (il centro), in metri
    const punti = [];
    for (let t = 0; t < fo.idx.length; t += 18) {
      const [a, b, c] = [fo.idx[t], fo.idx[t + 1], fo.idx[t + 2]];
      for (let q = 0; q < 3; q++) punti.push((fo.pos[a * 3 + q] + fo.pos[b * 3 + q] + fo.pos[c * 3 + q]) / 3 * k);
    }
    const P = Float32Array.from(punti);
    const vicina = nuova(), media = nuova();
    legno(vicina, legnoPH(true), 520, H_ALBERO, [0.8, 0.62]);
    legno(media, legnoPH(false), 110, H_ALBERO, [0.8, 0.62]);
    const gV = kmedie(P, 95, 11), gM = kmedie(P, 32, 12);
    const tutte = [...Array(12).keys()];
    ciuffi(vicina, gV, { H: H_ALBERO, tLato: tutte.slice(0, 8), tSopra: tutte.slice(8), piu: 0.15, scala: 1.5, seme: 21 });
    ciuffi(media, gM, { H: H_ALBERO, tLato: tutte.slice(0, 8), tSopra: tutte.slice(8), piu: 0.2, scala: 1.4, seme: 22 });
    // le caselle: ciuffi delle k-medie, riportati alle misure di Poly Haven
    const gPH = gV.map(g => ({ c: mul(g.c, 1 / k), rms: g.rms / k, n: g.n }));
    const pezzi = [...caselleFoglieph(gPH), { ...CORTECCIA, tipo: 'corteccia', url: '/__fonti/ph/t01_branches_diff_2k.jpg', tinta: [0.85, 0.8, 0.75] }];
    return { vicina, media, atl: { lato: LATO, seme: 5, ph: PH_FOGLIE, pezzi }, foglieRiq: tutte.map(casella), caselleVicina: gPH };
  }
  const ez = await daEZ(EZ_CASUARINA, { H: H_ALBERO });
  const vicina = nuova(), media = nuova();
  legno(vicina, ez.legno, 560, H_ALBERO, [0.95, 0.82]);
  const grossi = { ...ez.legno, idx: [] };
  for (let t = 0; t < ez.legno.idx.length; t += 3) if (ez.legno.liv[ez.legno.idx[t]] <= 1) grossi.idx.push(ez.legno.idx[t], ez.legno.idx[t + 1], ez.legno.idx[t + 2]);
  legno(media, grossi, 120, H_ALBERO, [0.95, 0.82]);
  const tutte = [...Array(12).keys()];
  console.log(`casuarina: ${ez.nFoglie} foglie di EZ-Tree`);
  ciuffi(vicina, kmedie(ez.foglie, Math.min(110, Math.floor(ez.nFoglie / 3)), 31), { H: H_ALBERO, tLato: tutte, tSopra: tutte, piu: ez.piu, pende: true, scala: 1.8, seme: 41 });
  ciuffi(media, kmedie(ez.foglie, 36, 32), { H: H_ALBERO, tLato: tutte, tSopra: tutte, piu: ez.piu, pende: true, scala: 1.6, seme: 42 });
  const pezzi = [...tutte.map(k => ({ ...casella(k), tipo: 'casuarina' })), { ...CORTECCIA, tipo: 'corteccia', url: '/__fonti/ph/t01_branches_diff_2k.jpg', tinta: [1, 0.96, 0.9] }];
  return { vicina, media, atl: { lato: LATO, seme: 9, pezzi }, foglieRiq: tutte.map(casella) };
}

// i punti delle foglie di un cespuglio: un cuscino tondo (mezzo ellissoide un po' bitorzoluto), più fitto verso fuori.
// Le foglie di EZ-Tree in un cespuglio stanno solo in punta ai rami: veniva un anello di ciuffi col buco in mezzo
function cuscino(largo, H, n, seme) {
  const caso = casuale(seme), P = [], R = largo / 2 * 0.78;
  while (P.length < n * 3) {
    const d = norm([caso() * 2 - 1, caso() * 1.2 - 0.2, caso() * 2 - 1]);
    const th = Math.atan2(d[2], d[0]);
    const f = (0.3 + 0.7 * Math.sqrt(caso())) * (1 + 0.14 * Math.sin(3 * th + 1.3) + 0.08 * Math.sin(5 * th));
    P.push(d[0] * R * f, H * 0.14 + Math.max(0, d[1]) * H * 0.72 * f, d[2] * R * f);
  }
  return Float32Array.from(P);
}
async function costruisciCespuglio(caselleV1) {
  const ez = await daEZ(EZ_CESPUGLIO, CESPUGLIO);
  const vicina = nuova(), media = nuova();
  legno(vicina, ez.legno, 120, CESPUGLIO.H, [0.6, 0.55]);
  const tutte = [...Array(12).keys()];
  const punti = cuscino(CESPUGLIO.largo, CESPUGLIO.H, 3000, 71);
  ciuffi(vicina, kmedie(punti, 44, 51), { H: CESPUGLIO.H, tLato: tutte, tSopra: tutte, piu: 0.12, rMin: 0.3, scala: 1.6, seme: 61 });
  ciuffi(media, kmedie(punti, 12, 52), { H: CESPUGLIO.H, tLato: tutte, tSopra: tutte, piu: 0.12, rMin: 0.4, scala: 1.4, seme: 62 });
  const pezzi = ALBERO_PH ? caselleFoglieph(caselleV1) : tutte.map(k => ({ ...casella(k), tipo: 'naupaka' }));
  pezzi.push({ ...CORTECCIA, tipo: 'corteccia', url: '/__fonti/ph/t01_branches_diff_2k.jpg', tinta: [0.7, 0.66, 0.6] });
  return { vicina, media, atl: { lato: LATO, seme: 13, ph: ALBERO_PH ? PH_FOGLIE : undefined, pezzi }, foglieRiq: tutte.map(casella) };
}

function costruisciPalma() {
  const pezzi = [
    { ...PALMA.frondaA, tipo: 'fronda' }, { ...PALMA.frondaB, tipo: 'fronda' }, { ...PALMA.secca, tipo: 'fronda', secca: true },
    { ...PALMA.tronco, tipo: 'tronco' }, { ...PALMA.cocco, tipo: 'tinta', colore: 'hsl(48, 38%, 30%)' },
  ];
  return { vicina: palma(false), media: palma(true), atl: { lato: LATO, seme: 17, pezzi }, foglieRiq: [PALMA.frondaA, PALMA.frondaB] };
}

const albero = await costruisciAlbero();
specie.albero = albero;
specie.cesp = await costruisciCespuglio(albero.caselleVicina);
if (PALMA_NUOVA) specie.palma = costruisciPalma();
for (const [nome, s] of Object.entries(specie)) {
  const { rgba } = await inPagina('atlante', [s.atl]);
  s.rgba = Buffer.from(rgba, 'base64');
  s.colore = medioDi(s.rgba, s.foglieRiq);
  allarga(s.rgba);
  s.webp = await sharp(s.rgba, { raw: { width: LATO, height: LATO, channels: 4 } }).webp({ quality: 88, alphaQuality: 100, exact: true, effort: 6 }).toBuffer();
  console.log(`${nome}: vicina ${triangoli(s.vicina)} triangoli, media ${triangoli(s.media)}, immagine ${(s.webp.length / 1024).toFixed(0)} kB, colore ${s.colore}`);
}
if (opz.anteprime) {
  mkdirSync(opz.anteprime, { recursive: true });
  for (const [nome, s] of Object.entries(specie)) {
    writeFileSync(join(opz.anteprime, `${variante}-${nome}.png`), await sharp(s.rgba, { raw: { width: LATO, height: LATO, channels: 4 } }).png().toBuffer());
    const foto = await inPagina('anteprima', [{ nome, vicina: s.vicina, media: s.media, png: (await sharp(s.rgba, { raw: { width: LATO, height: LATO, channels: 4 } }).png().toBuffer()).toString('base64') }]);
    writeFileSync(join(opz.anteprime, `${variante}-${nome}-foto.jpg`), Buffer.from(foto, 'base64'));
  }
}
await browser.close();
await server.close();
if (errori.length) { console.error('errori nella pagina:', errori); process.exit(1); }

// ---------------------------------------------------------------- il GLB: le specie nuove + quelle di oggi
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
const doc = await io.read(OGGI);
doc.createExtension(EXTTextureWebP).setRequired(true);
const root = doc.getRoot(), buf = root.listBuffers()[0], scena = root.listScenes()[0];
const acc = (arr, tipo) => doc.createAccessor().setArray(arr).setType(tipo).setBuffer(buf);
for (const [nome, s] of Object.entries(specie)) {
  // via la specie di oggi (nodi, maglie e materiale), dentro la nuova
  for (const n of root.listNodes()) if (n.getName() === nome || n.getName() === nome + '-media') { n.getMesh()?.dispose(); n.dispose(); }
  for (const m of root.listMaterials()) if (m.getName() === nome) { m.getBaseColorTexture()?.dispose(); m.dispose(); }
  const tex = doc.createTexture(nome).setImage(s.webp).setMimeType('image/webp');
  const mat = doc.createMaterial(nome).setBaseColorTexture(tex).setMetallicFactor(0).setRoughnessFactor(1)
    .setAlphaMode('MASK').setAlphaCutoff(0.5).setDoubleSided(true);
  for (const [k, g] of [['', s.vicina], ['-media', s.media]]) {
    const n = g.pos.length / 3;
    const prim = doc.createPrimitive()
      .setAttribute('POSITION', acc(Float32Array.from(g.pos), 'VEC3'))
      .setAttribute('NORMAL', acc(Float32Array.from(g.nor), 'VEC3'))
      .setAttribute('TEXCOORD_0', acc(Float32Array.from(g.uv), 'VEC2'))
      .setAttribute('COLOR_0', acc(Float32Array.from(g.col), 'VEC3'))
      .setAttribute('_VENTO', acc(Float32Array.from(g.ven), 'VEC2'))
      .setIndices(acc(n > 65535 ? Uint32Array.from(g.idx) : Uint16Array.from(g.idx), 'SCALAR')).setMaterial(mat);
    scena.addChild(doc.createNode(nome + k).setMesh(doc.createMesh(nome + k).addPrimitive(prim).setExtras({ colore: s.colore })));
  }
}
await io.write(USCITA, doc);
console.log(`scritto ${USCITA}: ${(readFileSync(USCITA).length / 1024).toFixed(0)} kB`);
