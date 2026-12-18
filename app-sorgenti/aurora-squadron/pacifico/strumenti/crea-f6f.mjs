// Aurora Squadron: Pacific 1942 — il Grumman F6F HELLCAT costruito IN CODICE (17/12): nessun modello scaricato, nessuna
// licenza esterna. Uno strumento a mano (non fa parte della build):
//   node strumenti/crea-f6f.mjs [--foto-atlante=/tmp/f6f-atlante.png]
// scrive in src/modelli/: giocatore-f6f.glb (l'aereo del giocatore, senza carrello e senza pale: le pale le fa il gioco),
// aereo-f6f.glb (la battaglia: carrello giù e una copia leggera `lod`) e carrello-f6f.glb (le gambe che escono e rientrano,
// grafica/carrello.js). E stampa le misure da copiare nella scheda src/aerei/f6f.js.
//
// Come è fatto (stesse convenzioni degli altri aerei: muso −z, y in alto, origine sull'asse dell'elica a metà lunghezza):
//   fusoliera  anelli (sezioni) lungo z: cofano tondo R-2800, spalle, bolla del tettuccio e dorso alto dietro l'abitacolo.
//              La bolla è parte del guscio SOPRA la linea `bordo`: grafica/tettuccio.js la toglie e ci mette il vetro vero.
//   ala        profilo NACA 23015→23009 (spessore 15%→9%), diedro 2,5°, punta tonda, 3 canne .50 per ala.
//   coda       deriva alta, piano orizzontale; poi cofano con labbro e faccia del motore, ogiva, scarichi.
//   texture    un atlante 2048 dipinto da qui con sharp: blu mare lucido (#1f2f4d), pannelli, rivetti, stella e barre bianche
//              (fusoliera e ali), numeri, scarichi anneriti, usura leggera. Rugosità/metallo in una seconda immagine.
//   rifinitura (17/12, seconda passata): fusoliera più stretta del cofano (r 0,81 contro w 0,59), coda grande (deriva 4,05 m da terra,
//              piano 4,96 m), raccordi (fillet) ala-fusoliera, piano-fusoliera e deriva-fusoliera al posto dei pezzi infilati, normal map
//              2048 (solcature dei pannelli, rivetti, grana di lamiera: --foto-normale=file.png la salva) solo nel modello del giocatore,
//              copia leggera da ~1.100 triangoli senza gambe (DETT.bassa), ruota di coda più bassa.
// Misure vere: apertura 13,05 m, lunghezza 10,2 m. Il sorgente dei numeri è qui: se cambia una misura si rilancia lo strumento.

import { writeFileSync, mkdirSync } from 'node:fs';
import { join } from 'node:path';
import * as THREE from 'three';
import { toCreasedNormals, mergeVertices } from 'three/addons/utils/BufferGeometryUtils.js';
import sharp from 'sharp';
import { PAC } from './comune.mjs';

const OPZ = Object.fromEntries(process.argv.slice(2).filter(a => a.startsWith('--')).map(a => { const [k, v] = a.slice(2).split('='); return [k, v ?? true]; }));
const USCITA = join(PAC, 'src/modelli');

// ============================================================ misure (metri)
const SEMI = 6.525;            // mezza apertura: 13,05 m
const X0 = 0.40;               // dove l'ala esce dalla fusoliera (la radice sta dentro)
const ZLE = x => -1.95 + 0.55 * (x - X0) / (SEMI - X0);      // bordo d'attacco dell'ala
const ZTE = x => 1.40 - 1.55 * (x - X0) / (SEMI - X0);       // bordo d'uscita
const YALA = x => -0.42 + Math.tan(2.5 * Math.PI / 180) * (x - X0);   // quota della corda media (diedro 2,5°)
const SPESS = x => 0.15 - 0.06 * (x - X0) / (SEMI - X0);     // spessore relativo
const RIT = 6.05;              // da qui in fuori la punta si arrotonda
const TX = 2.48, TZLE = x => 3.42 + 0.55 * x / TX, TZTE = x => 5.02 - 0.12 * x / TX, TY = 0.20;   // piano orizzontale
const FY0 = 0.45, FY1 = 2.02, FZLE = y => 2.90 + 1.18 * (y - FY0) / (FY1 - FY0), FZTE = y => 5.08 - 0.10 * (y - FY0) / (FY1 - FY0);   // deriva
const BORDO = [[-1.32, 0.86], [-0.62, 0.89], [0.4, 0.89], [1.64, 0.86]];   // il bordo della cabina (come in tettuccio.bordo)
const spezz = (t, z) => { if (z <= t[0][0]) return t[0][1]; for (let i = 1; i < t.length; i++) if (z <= t[i][0]) { const [z0, y0] = t[i - 1], [z1, y1] = t[i]; return y0 + (y1 - y0) * (z - z0) / (z1 - z0); } return t[t.length - 1][1]; };

// livelli di dettaglio: ns campioni per tratto d'anello, sub = stazioni in più fra due, ala = punti per lato lungo la corda, sp = stazioni sull'ala
const DETT = { alta: { ns: 4, sub: 2, ala: 26, sp: 1, lati: 12 }, media: { ns: 3, sub: 1, ala: 16, sp: 1, lati: 8 }, bassa: { ns: 1, sub: 1, ala: 6, sp: 2, lati: 4, lod: true,
    zf: [-4.50, -3.90, -3.40, -2.55, -2.20, -1.32, -1.15, -0.75, -0.25, 0.50, 1.25, 1.64, 2.30, 3.50, 4.60, 5.12],
    xs: [0.40, 0.80, 1.50, 3.50, 5.50, 6.20, 6.47, SEMI], tx: [0.15, 1.0, 2.0, TX], fy: [0, 0.4, 0.8, 1],
    labbro: [[-4.50, 0.765], [-4.595, 0.645], [-4.15, 0.575], [-4.10, 0.32]], ogiva: [[-4.10, 0.32], [-4.75, 0.285], [-5.00, 0.14], [-5.12, 0.012]] } };

// ============================================================ geometria: parti, anelli, loft
const sub3 = (a, b) => [a[0] - b[0], a[1] - b[1], a[2] - b[2]];
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
const media = pts => { const m = [0, 0, 0]; for (const p of pts) { m[0] += p[0]; m[1] += p[1]; m[2] += p[2]; } return m.map(v => v / pts.length); };

class Parte {
  constructor(nome, padre = null) { this.nome = nome; this.padre = padre; this.p = []; this.uv = []; this.i = []; }
  // righe: [{ pts: [[x,y,z]…], uv: [[u,v]…], centro: [x,y,z] }]; ogni faccia guarda lontano dal centro della sua riga
  loft(righe) {
    const base = righe.map(r => { const b = this.p.length / 3; r.pts.forEach((q, k) => { this.p.push(...q); this.uv.push(...r.uv[k]); }); return b; });
    for (let r = 0; r + 1 < righe.length; r++) {
      const A = righe[r], B = righe[r + 1], n = Math.min(A.pts.length, B.pts.length);
      const c = media([A.centro, B.centro]);
      for (let k = 0; k + 1 < n; k++) {
        const a = A.pts[k], b = A.pts[k + 1], cc = B.pts[k + 1], d = B.pts[k];
        const ia = base[r] + k, ib = base[r] + k + 1, ic = base[r + 1] + k + 1, id = base[r + 1] + k;
        const m = media([a, b, cc, d]), out = sub3(m, c);
        for (const [t0, t1, t2] of [[[a, ia], [b, ib], [cc, ic]], [[a, ia], [cc, ic], [d, id]]]) {
          const nrm = cross(sub3(t1[0], t0[0]), sub3(t2[0], t0[0]));
          if (Math.hypot(...nrm) < 1e-9) continue;
          if (dot(nrm, out) >= 0) this.i.push(t0[1], t1[1], t2[1]); else this.i.push(t0[1], t2[1], t1[1]);
        }
      }
    }
  }
  // un ventaglio per chiudere un anello (verso lontano da `da`)
  tappo(pts, uv, da) {
    const c = media(pts), uc = [uv.reduce((s, q) => s + q[0], 0) / uv.length, uv.reduce((s, q) => s + q[1], 0) / uv.length];
    const ic = this.p.length / 3; this.p.push(...c); this.uv.push(...uc);
    const b = this.p.length / 3; pts.forEach((q, k) => { this.p.push(...q); this.uv.push(...uv[k]); });
    for (let k = 0; k + 1 < pts.length; k++) {
      const nrm = cross(sub3(pts[k], c), sub3(pts[k + 1], c));
      if (Math.hypot(...nrm) < 1e-9) continue;
      if (dot(nrm, sub3(c, da)) >= 0) this.i.push(ic, b + k, b + k + 1); else this.i.push(ic, b + k + 1, b + k);
    }
  }
}

// ---- gli anelli della fusoliera: 8 punti di controllo da sotto a sopra (lato destro), specchiati e chiusi in una curva
// Catmull-Rom centripeta; i punti vengono da `st` (un cerchio, o la sezione parametrica con spalla e bolla)
function controllo(st) {
  if (st.r !== undefined) {   // cerchio (cofano, labbro, ogiva): 8 punti sul semicerchio, con il «mento» sotto
    const pts = [];
    for (let k = 0; k < 8; k++) {
      const a = k * Math.PI / 7, x = st.r * Math.sin(a), y = (st.cy || 0) - st.r * Math.cos(a);
      pts.push([x, y - (st.chin || 0) * Math.max(0, 1 - k / 3)]);
    }
    return pts;
  }
  const h = st.ysh - st.yb;
  return [
    [0, st.yb], [0.6 * st.w, st.yb + 0.10 * h], [st.w, st.yb + 0.42 * h], [0.975 * st.w, st.yb + 0.72 * h],
    [st.ws, st.ysh], [st.wc, st.ysh + 0.45 * (st.yc - st.ysh)], [0.5 * st.wc, st.ysh + 0.88 * (st.yc - st.ysh)], [0, st.yc],
  ];
}
// il mezzo anello destro (x ≥ 0) di una stazione a z: da sotto (k = 0) a sopra (k = ultimo), `ns` campioni per tratto
function mezzoAnello(st, z, ns) {
  const c = controllo(st), tutti = [...c, ...c.slice(1, 7).reverse().map(([x, y]) => [-x, y])];
  const curva = new THREE.CatmullRomCurve3(tutti.map(([x, y]) => new THREE.Vector3(x, y, 0)), true, 'centripetal');
  const n = tutti.length * ns, mezzo = [];
  for (let k = 0; k <= 7 * ns; k++) { const q = curva.getPoint(k / n); mezzo.push([Math.max(0, q.x), q.y, z]); }
  mezzo[0][0] = 0; mezzo[mezzo.length - 1][0] = 0;
  return mezzo;
}
// la lunghezza dell'arco da sotto (m) di ogni punto del mezzo anello
function archi(m) { const a = [0]; for (let k = 1; k < m.length; k++) a.push(a[k - 1] + Math.hypot(m[k][0] - m[k - 1][0], m[k][1] - m[k - 1][1])); return a; }

// ---- le stazioni della fusoliera (z, parametri). ysh = spalla (nella cabina: il bordo), yc = cima (nella cabina: la bolla)
const wcDi = ws => 0.92 * ws;
const COFANO = [
  { z: -4.50, r: 0.765 }, { z: -4.30, r: 0.795 }, { z: -3.90, r: 0.808 }, { z: -3.40, r: 0.810, chin: 0.03 },
  { z: -2.95, r: 0.800, chin: 0.08 }, { z: -2.55, r: 0.785, chin: 0.10 },
];
const FUS = [
  { z: -2.20, yb: -0.84, ysh: 0.80, yc: 0.86, w: 0.72, ws: 0.60, wc: 0.46 },
  { z: -1.80, yb: -0.85, ysh: 0.83, yc: 0.90, w: 0.685, ws: 0.58, wc: 0.45 },
  { z: -1.32, yb: -0.86, ysh: 0.86, yc: 0.90, w: 0.63, ws: 0.50, wc: 0.44 },
  { z: -1.15, yb: -0.86, ysh: 0.865, yc: 1.02, w: 0.615, ws: 0.48, wc: 0.43 },
  { z: -0.95, yb: -0.86, ysh: 0.87, yc: 1.16, w: 0.605, ws: 0.47, wc: 0.43 },
  { z: -0.75, yb: -0.86, ysh: 0.88, yc: 1.28, w: 0.6, ws: 0.46, wc: 0.43 },
  { z: -0.55, yb: -0.86, ysh: 0.89, yc: 1.35, w: 0.595, ws: 0.46, wc: 0.43 },
  { z: -0.25, yb: -0.86, ysh: 0.89, yc: 1.41, w: 0.59, ws: 0.46, wc: 0.43 },
  { z: 0.10, yb: -0.86, ysh: 0.89, yc: 1.44, w: 0.585, ws: 0.46, wc: 0.43 },
  { z: 0.50, yb: -0.85, ysh: 0.89, yc: 1.43, w: 0.58, ws: 0.46, wc: 0.43 },
  { z: 0.90, yb: -0.82, ysh: 0.89, yc: 1.37, w: 0.57, ws: 0.46, wc: 0.42 },
  { z: 1.25, yb: -0.78, ysh: 0.875, yc: 1.22, w: 0.55, ws: 0.45, wc: 0.40 },
  { z: 1.50, yb: -0.75, ysh: 0.865, yc: 1.04, w: 0.52, ws: 0.44, wc: 0.38 },
  { z: 1.64, yb: -0.73, ysh: 0.86, yc: 0.94, w: 0.5, ws: 0.43, wc: 0.36 },
  { z: 1.90, yb: -0.70, ysh: 0.86, yc: 0.94, w: 0.46, ws: 0.40, wc: 0.30 },
  { z: 2.30, yb: -0.60, ysh: 0.84, yc: 0.93, w: 0.41, ws: 0.36, wc: 0.27 },
  { z: 2.90, yb: -0.50, ysh: 0.78, yc: 0.86, w: 0.345, ws: 0.31, wc: 0.23 },
  { z: 3.50, yb: -0.40, ysh: 0.68, yc: 0.75, w: 0.285, ws: 0.25, wc: 0.19 },
  { z: 4.10, yb: -0.30, ysh: 0.56, yc: 0.62, w: 0.225, ws: 0.20, wc: 0.15 },
  { z: 4.60, yb: -0.20, ysh: 0.46, yc: 0.52, w: 0.17, ws: 0.155, wc: 0.115 },
  { z: 5.00, yb: -0.10, ysh: 0.36, yc: 0.42, w: 0.115, ws: 0.10, wc: 0.075 },
  { z: 5.12, yb: 0.12, ysh: 0.22, yc: 0.26, w: 0.045, ws: 0.035, wc: 0.025 },
];
for (const s of FUS) if (s.wc === undefined) s.wc = wcDi(s.ws);
// stazioni intermedie (parametri a metà fra due), solo se `sub` > 1 e non dentro la bolla (lì le stazioni sono già fitte)
function stazioniFusoliera(sub, zf) {
  const tutte = [...COFANO, ...FUS];
  if (zf) return tutte.filter(s => zf.includes(s.z));
  if (sub <= 1) return tutte;
  const fuori = [];
  for (let i = 0; i < tutte.length; i++) {
    fuori.push(tutte[i]);
    const a = tutte[i], b = tutte[i + 1];
    if (!b || (a.z > -1.4 && b.z < 1.7) || (a.r !== undefined) !== (b.r !== undefined) && false) continue;
    if (a.r !== undefined && b.r === undefined) continue;
    if (a.r !== undefined) { fuori.push({ z: (a.z + b.z) / 2, r: (a.r + b.r) / 2, chin: ((a.chin || 0) + (b.chin || 0)) / 2 }); continue; }
    const m = { z: (a.z + b.z) / 2 };
    for (const k of ['yb', 'ysh', 'yc', 'w', 'ws', 'wc']) m[k] = (a[k] + b[k]) / 2;
    fuori.push(m);
  }
  return fuori;
}

// ---- l'atlante: dove sta ogni pezzo (pixel). Fusoliera a lunghezza d'arco (200 px/m), ali e coda in pianta (100–120 px/m)
const AT = 2048, PAD = 4, SCF = 198, SCA = 100, SCT = 105, SCD = 150, TXT = TX + 0.05, DTOP = FY1 + 0.03;
const TILE = {
  fusR: { x: 0, y: 0, w: 2048, h: 580 }, fusL: { x: 0, y: 580, w: 2048, h: 580 },
  altD: { x: 0, y: 1160, w: 640, h: 352 }, altS: { x: 640, y: 1160, w: 640, h: 352 },
  derD: { x: 1280, y: 1160, w: 336, h: 260 }, derS: { x: 1616, y: 1160, w: 336, h: 260 },
  bsD: { x: 0, y: 1512, w: 640, h: 352 }, bsS: { x: 640, y: 1512, w: 640, h: 352 },
  ptD: { x: 1280, y: 1512, w: 272, h: 184 }, ptS: { x: 1552, y: 1512, w: 272, h: 184 },
  pbD: { x: 1280, y: 1696, w: 272, h: 184 }, pbS: { x: 1552, y: 1696, w: 272, h: 184 },
  fronte: { x: 1840, y: 1512, w: 208, h: 208 },
};
const SW = ['acciaio', 'alluminio', 'gomma', 'cerchio', 'scarico', 'spinner', 'nero', 'interno', 'portello'];
SW.forEach((n, i) => { TILE['sw_' + n] = { x: 8 + i * 100, y: 1912, w: 92, h: 92 }; });
const uvAt = (px, py) => [px / AT, py / AT];
const uvSw = (n, k = 0.5, j = 0.5) => { const t = TILE['sw_' + n]; return uvAt(t.x + 8 + k * (t.w - 16), t.y + 8 + j * (t.h - 16)); };

// ============================================================ costruzione dell'aereo
function costruisci(nome) {
  const D = DETT[nome], parti = [];
  const nuova = (n, padre) => { const p = new Parte(n, padre); parti.push(p); return p; };

  // ---------------- fusoliera (principale): anello per anello, lato destro e sinistro con la loro porzione d'atlante
  const fus = nuova('fusoliera');
  const stz = stazioniFusoliera(D.sub, D.zf);
  const mezzi = stz.map(s => mezzoAnello(s, s.z, D.ns));
  const arco = mezzi.map(archi);
  const centro = s => [0, ((s.r !== undefined ? (s.cy || 0) - s.r : s.yb) + (s.r !== undefined ? (s.cy || 0) + s.r : s.yc)) / 2, s.z];
  for (const lato of ['D', 'S']) {
    const T = lato === 'D' ? TILE.fusR : TILE.fusL, sg = lato === 'D' ? 1 : -1;
    const righe = stz.map((s, r) => {
      const m = mezzi[r], a = arco[r];
      const pts = m.map(q => [sg * q[0], q[1], q[2]]);
      const uv = m.map((q, k) => {
        const u = lato === 'D' ? T.x + 10 + (5.12 - q[2]) * SCF : T.x + 10 + (q[2] + 5.12) * SCF;
        const v = Math.max(T.y + PAD + 2, T.y + T.h - 8 - a[k] * SCF);
        return uvAt(u, v);
      });
      return { pts, uv, centro: centro(s) };
    });
    fus.loft(righe);
  }
  // la coda chiude sul fondo
  {
    const r = stz[stz.length - 1], m = mezzoAnello(r, r.z, D.ns);
    const pts = [...m, ...m.slice(0, -1).reverse().map(q => [-q[0], q[1], q[2]])];
    fus.tappo(pts, pts.map(() => uvAt(TILE.fusR.x + 20, TILE.fusR.y + 300)), [0, 0, 0]);
  }

  // ---------------- labbro del cofano, faccia del motore, ogiva: anelli tondi con proiezione frontale sul tile `fronte`
  const frontale = (q) => { const T = TILE.fronte, c = T.w / 1.6; return uvAt(T.x + T.w / 2 + q[0] * c, T.y + T.h / 2 - q[1] * c); };
  const anelliTondi = (nomeParte, padre, profilo, uvFn) => {
    const p = nuova(nomeParte, padre);
    for (const lato of [1, -1]) {
      const righe = profilo.map(([z, r]) => {
        const m = mezzoAnello({ r, cy: 0 }, z, D.ns);
        const pts = m.map(q => [lato * q[0], q[1], q[2]]);
        return { pts, uv: pts.map(uvFn), centro: [0, 0, z] };
      });
      p.loft(righe);
    }
    return p;
  };
  anelliTondi('labbro', 'fusoliera', D.labbro || [[-4.50, 0.765], [-4.545, 0.745], [-4.58, 0.705], [-4.595, 0.645], [-4.59, 0.60], [-4.56, 0.585], [-4.40, 0.58], [-4.20, 0.575], [-4.15, 0.575], [-4.15, 0.50], [-4.12, 0.40], [-4.10, 0.32]], frontale);
  anelliTondi('ogiva', 'labbro', D.ogiva || [[-4.10, 0.32], [-4.55, 0.31], [-4.75, 0.285], [-4.90, 0.22], [-5.00, 0.14], [-5.08, 0.06], [-5.12, 0.012]], q => uvSw('spinner', (q[2] + 5.12) / 1.0, 0.5));

  // ---------------- ali: due lofti per lato (sopra e sotto) con pianta in scala 100 px/m
  const profilo = (xc, t, f) => {   // semi-spessore e curvatura (NACA, chiuso al bordo d'uscita)
    const yt = 5 * t * (0.2969 * Math.sqrt(xc) - 0.1260 * xc - 0.3516 * xc * xc + 0.2843 * xc ** 3 - 0.1036 * xc ** 4);
    const p = 0.4, m = 0.02 * f, yc = xc < p ? m / (p * p) * (2 * p * xc - xc * xc) : m / ((1 - p) ** 2) * ((1 - 2 * p) + 2 * p * xc - xc * xc);
    return [yc, yt];
  };
  const NS = D.ala, cosi = Array.from({ length: NS + 1 }, (_, k) => (1 - Math.cos(Math.PI * k / NS)) / 2);
  const xs = D.xs || [0.40, 0.62, 0.80, 1.00, 1.22, 1.50, 2.10, 2.80, 3.50, 4.20, 4.90, 5.50, RIT, 6.20, 6.32, 6.41, 6.47, 6.505, SEMI];
  if (xs[xs.length - 1] !== SEMI) xs.push(SEMI);
  const sezioneAla = (x) => {
    const k = x > RIT ? Math.sqrt(Math.max(0, 1 - ((x - RIT) / (SEMI - RIT)) ** 2)) : 1;
    // raccordo alla radice (fillet): da x = 0,62 a 1,3 l'ala si ispessisce e si allarga, così non esce dalla fusoliera come un pezzo infilato
    const fl = 1 - sm(0.60, 1.30, x), cf = 1 + 0.13 * fl, tf = 1 + 0.38 * fl;
    const le0 = ZLE(x), c0 = (ZTE(x) - le0), le = le0 - 0.05 * fl * c0, c = c0 * cf, cm = le + 0.4 * c, cc = c * k, z0 = cm - 0.4 * cc;
    const alto = [], basso = [];
    for (const xc of cosi) {
      const [yc, yt] = profilo(xc, SPESS(x) * k * tf, 1);
      alto.push([x, YALA(x) + (yc + yt) * cc, z0 + xc * cc]);
      basso.push([x, YALA(x) + (yc - yt) * cc, z0 + xc * cc]);
    }
    return { alto, basso, c: [x, YALA(x), cm] };
  };
  // proiezione in pianta nel tile: lato 'D' (destra) o 'S', superficie 'alt' (sopra) o 'bs' (sotto)
  const uvAla = (q, lato, sup) => {
    const ax = Math.abs(q[0]);
    let T, u;
    if (sup === 'alt') { T = lato === 'D' ? TILE.altD : TILE.altS; u = lato === 'D' ? (ax - 0.38) * SCA : (6.55 - ax) * SCA; }
    else { T = lato === 'D' ? TILE.bsD : TILE.bsS; u = lato === 'D' ? (6.55 - ax) * SCA : (ax - 0.38) * SCA; }
    return uvAt(T.x + PAD + 2 + u, T.y + PAD + 2 + (q[2] + 1.99) * SCA);
  };
  const ala = nuova('ala', 'fusoliera');
  for (const lato of ['D', 'S']) {
    const sg = lato === 'D' ? 1 : -1;
    const sez = xs.map(sezioneAla);
    for (const sup of ['alt', 'bs']) {
      const righe = sez.map(s => {
        const pts = (sup === 'alt' ? s.alto : s.basso).map(q => [sg * q[0], q[1], q[2]]);
        return { pts, uv: pts.map(q => uvAla(q, lato, sup)), centro: [sg * s.c[0], s.c[1], s.c[2]] };
      });
      ala.loft(righe);
    }
  }
  // canne delle mitragliatrici (tre per ala): tubi che sporgono dal bordo d'attacco
  const tubo = (parte, a, b, r0, r1, uvFn, lati = D.lati) => {
    const dir = new THREE.Vector3(...sub3(b, a)).normalize();
    const t0 = Math.abs(dir.y) < 0.9 ? new THREE.Vector3(0, 1, 0) : new THREE.Vector3(1, 0, 0);
    const u = new THREE.Vector3().crossVectors(dir, t0).normalize(), v = new THREE.Vector3().crossVectors(dir, u).normalize();
    const anello = (c, r) => { const pts = []; for (let k = 0; k <= lati; k++) { const g = k * 2 * Math.PI / lati; pts.push([c[0] + r * (Math.cos(g) * u.x + Math.sin(g) * v.x), c[1] + r * (Math.cos(g) * u.y + Math.sin(g) * v.y), c[2] + r * (Math.cos(g) * u.z + Math.sin(g) * v.z)]); } return pts; };
    const pa = anello(a, r0), pb = anello(b, r1);
    parte.loft([{ pts: pa, uv: pa.map(uvFn), centro: a }, { pts: pb, uv: pb.map(uvFn), centro: b }]);
    if (r1 > 0.002) parte.tappo(pb, pb.map(uvFn), a);
  };
  const canne = nome === 'bassa' ? new Parte('x') : nuova('canne', 'ala');
  const BOCCHE = [];
  for (const sg of [1, -1]) for (const [i, x] of [3.05, 3.50, 3.95].entries()) {
    const k = (x - X0) / (SEMI - X0), le = ZLE(x), y = YALA(x) + 0.004;
    tubo(canne, [sg * x, y, le + 0.20], [sg * x, y, le - 0.22], 0.040, 0.028, () => uvSw('acciaio'));
    tubo(canne, [sg * x, y, le - 0.22], [sg * x, y, le - 0.26], 0.028, 0.019, () => uvSw('nero'));
    if (sg === 1 && i < 2) BOCCHE.push([x + 0.45 * (i === 1 ? 0.0 : 0), y, le - 0.26]);
    void k;
  }

  // ---------------- coda: piano orizzontale e deriva
  const uvPiano = (q, lato, sup) => {
    const ax = Math.abs(q[0]);
    let T, u;
    if (sup === 'alt') { T = lato === 'D' ? TILE.ptD : TILE.ptS; u = lato === 'D' ? (ax - 0.1) * SCT : (TXT - ax) * SCT; }
    else { T = lato === 'D' ? TILE.pbD : TILE.pbS; u = lato === 'D' ? (TXT - ax) * SCT : (ax - 0.1) * SCT; }
    return uvAt(T.x + PAD + 2 + u, T.y + PAD + 2 + (q[2] - 3.5) * SCT);
  };
  const piano = nuova('piano', 'fusoliera');
  const txs = D.tx || [0.15, 0.5, 0.9, 1.3, 1.7, 2.0, 2.2, 2.34, 2.42, 2.46, TX];
  const sezPiano = x => {
    const RT = 2.0, k = x > RT ? Math.sqrt(Math.max(0, 1 - ((x - RT) / (TX - RT)) ** 2)) : 1;
    const fl = 1 - sm(0.20, 0.75, x), le = TZLE(x) - 0.06 * fl, c = TZTE(x) - le + 0.04 * fl, cm = le + 0.4 * c, cc = c * k, z0 = cm - 0.4 * cc, t = (0.09 - 0.02 * x / TX) * k * (1 + 0.45 * fl);
    const alto = [], basso = [];
    for (const xc of cosi) { const [, yt] = profilo(xc, t, 0); alto.push([x, TY + yt * cc, z0 + xc * cc]); basso.push([x, TY - yt * cc, z0 + xc * cc]); }
    return { alto, basso, c: [x, TY, cm] };
  };
  for (const lato of ['D', 'S']) {
    const sg = lato === 'D' ? 1 : -1, sez = txs.map(sezPiano);
    for (const sup of ['alt', 'bs']) {
      piano.loft(sez.map(s => {
        const pts = (sup === 'alt' ? s.alto : s.basso).map(q => [sg * q[0], q[1], q[2]]);
        return { pts, uv: pts.map(q => uvPiano(q, lato, sup)), centro: [sg * s.c[0], s.c[1], s.c[2]] };
      }));
    }
  }
  const deriva = nuova('deriva', 'fusoliera');
  const uvDeriva = (q, lato) => {
    const T = lato === 'D' ? TILE.derD : TILE.derS;
    const u = lato === 'D' ? (5.12 - q[2]) * SCD : (q[2] - 2.9) * SCD;
    return uvAt(T.x + PAD + 2 + u, T.y + PAD + 2 + (DTOP - q[1]) * SCD);
  };
  const fys = (D.fy || [0, 0.23, 0.42, 0.58, 0.71, 0.79, 0.85, 0.9, 0.95, 0.98, 1]).map(t => FY0 + t * (FY1 - FY0));
  const sezDeriva = y => {
    const RT = FY0 + 0.74 * (FY1 - FY0), k = y > RT ? Math.sqrt(Math.max(0, 1 - ((y - RT) / (FY1 - RT)) ** 2)) : 1;
    const fl = 1 - sm(0.85, 1.40, y), le = FZLE(y) - 0.10 * fl, c = FZTE(y) - le + 0.03 * fl, cm = le + 0.4 * c, cc = c * k, z0 = cm - 0.4 * cc, t = (0.10 - 0.025 * (y - FY0) / (FY1 - FY0)) * k * (1 + 0.40 * fl);
    const dx = [], sx = [];
    for (const xc of cosi) { const [, yt] = profilo(xc, t, 0); dx.push([yt * cc, y, z0 + xc * cc]); sx.push([-yt * cc, y, z0 + xc * cc]); }
    return { dx, sx, c: [0, y, cm] };
  };
  {
    const sez = fys.map(sezDeriva);
    for (const lato of ['D', 'S']) deriva.loft(sez.map(s => {
      const pts = lato === 'D' ? s.dx : s.sx;
      return { pts, uv: pts.map(q => uvDeriva(q, lato)), centro: s.c };
    }));
  }

  // ---------------- scarichi (tre per lato, sotto il cofano, puntano indietro)
  const scarichi = nome === 'bassa' ? new Parte('x') : nuova('scarichi', 'fusoliera');
  for (const sg of [1, -1]) for (let i = 0; i < 3; i++) {
    const a = [sg * 0.70, -0.30 - 0.04 * i, -2.58 + 0.23 * i], d = new THREE.Vector3(sg * 0.30, -0.12, 0.94).normalize().multiplyScalar(0.34);
    tubo(scarichi, a, [a[0] + d.x, a[1] + d.y, a[2] + d.z], 0.052, 0.040, () => uvSw('scarico'));
    tubo(scarichi, [a[0] + d.x, a[1] + d.y, a[2] + d.z], [a[0] + d.x * 1.12, a[1] + d.y * 1.12, a[2] + d.z * 1.12], 0.040, 0.032, () => uvSw('nero'));
  }
  // presa del carburatore sul mento del cofano (un tubo schiacciato in avanti)
  const mento = nome === 'bassa' ? new Parte('x') : nuova('mento', 'fusoliera');
  tubo(mento, [0, -0.80, -3.95], [0, -0.83, -2.80], 0.06, 0.12, () => uvSw('alluminio'), D.lati);

  // ---------------- carrello giù (solo nella battaglia): gambe, ruote, portelli
  const carrelloGiu = nome === 'bassa' || nome === 'media';
  const gambe = D.lod ? {} : carrello(nuova, tubo, carrelloGiu);   // la copia da lontano non ha gambe (si vedono come puntini)
  if (process.env.CONTA) console.log(nome, parti.map(p => p.nome + ":" + p.i.length / 3).join(" "));
  return { parti, gambe, BOCCHE };
}

// ============================================================ il carrello (gambe + ruote), in coordinate del modello
const HIP = { x: 1.75, y: -0.55, z: -0.85 }, RUOTA = { r: 0.34, l: 0.20 }, CODA = { z: 4.55, y: -0.17 };
function ruota(parte, c, asse, R, L, uvGomma, uvCerchio, lati = 12) {
  // pneumatico: profilo con spalle arrotondate; cerchio: disco sui fianchi
  const prof = [[0.0, R * 0.62], [0.5 * L, R * 0.70], [0.5 * L, R * 0.93], [0.36 * L, R], [-0.36 * L, R], [-0.5 * L, R * 0.93], [-0.5 * L, R * 0.70], [0.0, R * 0.62]].map(([h, r]) => [h, r]);
  const e = new THREE.Vector3(...asse).normalize(), t0 = Math.abs(e.y) < 0.9 ? new THREE.Vector3(0, 1, 0) : new THREE.Vector3(1, 0, 0);
  const u = new THREE.Vector3().crossVectors(e, t0).normalize(), v = new THREE.Vector3().crossVectors(e, u).normalize();
  const righe = prof.map(([h, r], i) => {
    const pts = []; for (let k = 0; k <= lati; k++) { const g = k * 2 * Math.PI / lati; pts.push([c[0] + h * e.x + r * (Math.cos(g) * u.x + Math.sin(g) * v.x), c[1] + h * e.y + r * (Math.cos(g) * u.y + Math.sin(g) * v.y), c[2] + h * e.z + r * (Math.cos(g) * u.z + Math.sin(g) * v.z)]); }
    return { pts, uv: pts.map(() => (i >= 1 && i <= 6 ? uvCerchio : uvGomma)), centro: c };
  });
  // gomma sul battistrada e sulle spalle, cerchio ai lati
  righe.forEach((r, i) => { r.uv = r.pts.map(() => (i === 0 || i === 7 || i === 1 || i === 6 ? uvCerchio : uvGomma)); });
  parte.loft(righe);
}
function carrello(nuova, tubo, giu) {
  const out = {};
  const mk = (nome, padre) => nuova(nome, padre);
  for (const sg of [1, -1]) {
    const lato = sg === 1 ? 'Destra' : 'Sinistra', p = mk('gamba' + lato, 'ala');
    const hx = sg * HIP.x, cy = HIP.y - 1.16, ox = sg * 0.07;   // asse della ruota 1,16 m sotto il perno
    tubo(p, [hx, HIP.y + 0.10, HIP.z], [hx + ox * 0.4, HIP.y - 0.55, HIP.z], 0.075, 0.058, () => uvSw('alluminio'));
    tubo(p, [hx + ox * 0.4, HIP.y - 0.55, HIP.z], [hx + ox, cy, HIP.z], 0.058, 0.048, () => uvSw('acciaio'));
    tubo(p, [hx + ox - sg * 0.02, cy, HIP.z], [hx + ox + sg * 0.12, cy, HIP.z], 0.05, 0.05, () => uvSw('acciaio'));
    // forcella e compasso
    tubo(p, [hx + ox * 0.4, HIP.y - 0.55, HIP.z], [hx + ox + sg * 0.09, HIP.y - 0.85, HIP.z - 0.20], 0.022, 0.022, () => uvSw('acciaio'));
    ruota(p, [hx + ox, cy, HIP.z], [1, 0, 0], RUOTA.r, RUOTA.l, uvSw('gomma'), uvSw('cerchio'));
    // portello del pozzetto sul lato esterno della gamba, color livrea
    const pa = [[hx + sg * 0.11, HIP.y - 0.02, HIP.z - 0.20], [hx + sg * 0.11, HIP.y - 0.02, HIP.z + 0.20], [hx + sg * 0.115, cy + 0.02, HIP.z + 0.17], [hx + sg * 0.115, cy + 0.02, HIP.z - 0.17]];
    const ps = new Parte('x'); void ps;
    p.loft([{ pts: [pa[0], pa[1]], uv: [uvSw('portello'), uvSw('portello')], centro: [hx, HIP.y, HIP.z] }, { pts: [pa[3], pa[2]], uv: [uvSw('portello'), uvSw('portello')], centro: [hx, HIP.y, HIP.z] }]);
    out[lato] = { parte: p, perno: [hx, HIP.y, HIP.z] };
  }
  const pc = mk('gambaCoda', 'fusoliera');
  tubo(pc, [0, CODA.y + 0.05, CODA.z], [0, CODA.y - 1.10, CODA.z + 0.14], 0.045, 0.034, () => uvSw('acciaio'));   // gamba lunga: a terra l'aereo sta quasi in linea di volo, la ruota di coda deve arrivare vicino al suolo
  ruota(pc, [0, CODA.y - 1.23, CODA.z + 0.14], [1, 0, 0], 0.13, 0.08, uvSw('gomma'), uvSw('cerchio'), 10);
  out.Coda = { parte: pc, perno: [0, CODA.y, CODA.z] };
  return out;
}

// ============================================================ geometria three: normali, saldatura, cuciture, bbox
function unisci(parti, { senza = [] } = {}) {
  const usate = parti.filter(p => !senza.includes(p.nome));
  const P = [], UV = [], I = [], scost = {};
  for (const p of usate) { scost[p.nome] = P.length / 3; P.push(...p.p); UV.push(...p.uv); for (const k of p.i) I.push(k + scost[p.nome]); }
  // cuciture: un triangolo nascosto dentro il corpo che lega ogni pezzo al suo padre (il controllo dei pezzi staccati,
  // controlla-modelli.mjs, conta i triangoli attaccati; qui i pezzi sono solidi incastrati uno nell'altro)
  for (const p of usate) {
    if (!p.padre) continue;
    const padre = usate.find(q => q.nome === p.padre);
    if (!padre) continue;
    // i gruppi di triangoli attaccati dentro il pezzo (vertici nello stesso punto contano uno): ognuno si cuce al padre
    const chiave = i => `${Math.round(p.p[i * 3] * 1e4)},${Math.round(p.p[i * 3 + 1] * 1e4)},${Math.round(p.p[i * 3 + 2] * 1e4)}`;
    const capo = new Map(); const trova = k => { while (capo.get(k) !== k) { capo.set(k, capo.get(capo.get(k))); k = capo.get(k); } return k; };
    for (let t = 0; t < p.i.length; t++) { const k = chiave(p.i[t]); if (!capo.has(k)) capo.set(k, k); }
    for (let t = 0; t < p.i.length; t += 3) { const r = trova(chiave(p.i[t])); capo.set(trova(chiave(p.i[t + 1])), r); capo.set(trova(chiave(p.i[t + 2])), r); }
    const gruppi = new Map();
    for (let i = 0; i < p.p.length / 3; i++) { const k = chiave(i); if (!capo.has(k)) continue; const r = trova(k); if (!gruppi.has(r)) gruppi.set(r, []); gruppi.get(r).push(i); }
    const qv = padre.p.length / 3;
    for (const vs of gruppi.values()) {
      let mi = -1, mj = -1, md = Infinity;
      const passo = Math.max(1, Math.floor(vs.length / 200));
      for (let n = 0; n < vs.length; n += passo) { const a = vs[n]; for (let b = 0; b < qv; b++) {
        const dx = p.p[a * 3] - padre.p[b * 3], dy = p.p[a * 3 + 1] - padre.p[b * 3 + 1], dz = p.p[a * 3 + 2] - padre.p[b * 3 + 2], d = dx * dx + dy * dy + dz * dz;
        if (d < md) { md = d; mi = a; mj = b; }
      } }
      let mk = -1, md2 = Infinity;
      for (let b = 0; b < qv; b++) { if (b === mj) continue; const dx = padre.p[b * 3] - padre.p[mj * 3], dy = padre.p[b * 3 + 1] - padre.p[mj * 3 + 1], dz = padre.p[b * 3 + 2] - padre.p[mj * 3 + 2], d = dx * dx + dy * dy + dz * dz; if (d > 1e-8 && d < md2) { md2 = d; mk = b; } }
      I.push(scost[p.nome] + mi, scost[padre.nome] + mj, scost[padre.nome] + mk);
    }
  }
  let g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(P, 3));
  g.setAttribute('uv', new THREE.Float32BufferAttribute(UV, 2));
  g.setIndex(I);
  g = toCreasedNormals(g, THREE.MathUtils.degToRad(55));
  g = mergeVertices(g, 1e-5);
  return g;
}

// ============================================================ scrittore GLB minimo
function scriviGlb(file, { mesh, materiali, immagini, nodi, scena }) {
  const bin = []; let off = 0;
  const viste = [], acc = [];
  const aggiungi = (buf, target) => { const pad = (4 - (off % 4)) % 4; if (pad) { bin.push(Buffer.alloc(pad)); off += pad; } const v = { buffer: 0, byteOffset: off, byteLength: buf.length }; if (target) v.target = target; bin.push(buf); off += buf.length; viste.push(v); return viste.length - 1; };
  const accessore = (arr, tipo, comp, extra = {}) => { const bv = aggiungi(Buffer.from(arr.buffer, arr.byteOffset, arr.byteLength), extra.target); const n = arr.length / ({ SCALAR: 1, VEC2: 2, VEC3: 3 })[tipo]; acc.push({ bufferView: bv, componentType: comp, count: n, type: tipo, ...(extra.minmax || {}) }); return acc.length - 1; };
  const meshes = mesh.map(m => {
    const g = m.geom, pos = g.attributes.position, nor = g.attributes.normal, uv = g.attributes.uv, idx = g.index.array;
    pos.array; const mn = [Infinity, Infinity, Infinity], mx = [-Infinity, -Infinity, -Infinity];
    for (let i = 0; i < pos.count; i++) for (let a = 0; a < 3; a++) { const v = pos.array[i * 3 + a]; if (v < mn[a]) mn[a] = v; if (v > mx[a]) mx[a] = v; }
    const attributes = {
      POSITION: accessore(new Float32Array(pos.array), 'VEC3', 5126, { target: 34962, minmax: { min: mn, max: mx } }),
      NORMAL: accessore(new Float32Array(nor.array), 'VEC3', 5126, { target: 34962 }),
    };
    if (uv) attributes.TEXCOORD_0 = accessore(new Float32Array(uv.array), 'VEC2', 5126, { target: 34962 });
    if (g.attributes.color) attributes.COLOR_0 = accessore(new Float32Array(g.attributes.color.array), 'VEC3', 5126, { target: 34962 });
    const indici = pos.count < 65536 ? new Uint16Array(idx) : new Uint32Array(idx);
    const ia = accessore(indici, 'SCALAR', pos.count < 65536 ? 5123 : 5125, { target: 34963 });
    return { name: m.nome, primitives: [{ attributes, indices: ia, mode: 4, material: m.materiale }] };
  });
  const images = immagini.map(im => ({ name: im.nome, mimeType: im.mime, bufferView: aggiungi(im.buf) }));
  const json = {
    asset: { version: '2.0', generator: 'strumenti/crea-f6f.mjs' },
    scene: 0, scenes: [{ nodes: scena }], nodes: nodi, meshes, materials: materiali,
    ...(images.length ? { images, textures: images.map((_, i) => ({ source: i, sampler: 0 })), samplers: [{ magFilter: 9729, minFilter: 9987, wrapS: 33071, wrapT: 33071 }] } : {}),
    accessors: acc, bufferViews: viste, buffers: [{ byteLength: 0 }],
  };
  const binario = Buffer.concat(bin); const padB = (4 - binario.length % 4) % 4; const binP = Buffer.concat([binario, Buffer.alloc(padB)]);
  json.buffers[0].byteLength = binP.length;
  let js = Buffer.from(JSON.stringify(json)); const padJ = (4 - js.length % 4) % 4; js = Buffer.concat([js, Buffer.alloc(padJ, 0x20)]);
  const tot = 12 + 8 + js.length + 8 + binP.length, head = Buffer.alloc(12);
  head.write('glTF', 0, 'latin1'); head.writeUInt32LE(2, 4); head.writeUInt32LE(tot, 8);
  const c1 = Buffer.alloc(8); c1.writeUInt32LE(js.length, 0); c1.write('JSON', 4, 'latin1');
  const c2 = Buffer.alloc(8); c2.writeUInt32LE(binP.length, 0); c2.write('BIN\0', 4, 'latin1');
  writeFileSync(file, Buffer.concat([head, c1, js, c2, binP]));
  return tot;
}

// ============================================================ la texture (atlante)
const lerp = (a, b, t) => a + (b - a) * t;
const sm = (a, b, x) => { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t); };
function rnd(ix, iy, s) { let h = (Math.imul(ix, 374761393) + Math.imul(iy, 668265263) + Math.imul(s, 982451653)) | 0; h = Math.imul(h ^ (h >>> 13), 1274126177); return ((h ^ (h >>> 16)) >>> 0) / 4294967296; }
function vn(x, y, s) { const ix = Math.floor(x), iy = Math.floor(y), fx = x - ix, fy = y - iy, sx = fx * fx * (3 - 2 * fx), sy = fy * fy * (3 - 2 * fy); return lerp(lerp(rnd(ix, iy, s), rnd(ix + 1, iy, s), sx), lerp(rnd(ix, iy + 1, s), rnd(ix + 1, iy + 1, s), sx), sy); }
function fbm(x, y, s, o = 4) { let a = 0.5, f = 1, t = 0; for (let k = 0; k < o; k++) { t += a * vn(x * f, y * f, s + k * 17); a *= 0.5; f *= 2; } return t / 0.9375; }

const MARE = [31, 47, 77], MARE_CH = [41, 61, 98], GRIGIO = [201, 206, 212], BIANCO = [236, 238, 240], NERO = [22, 24, 28];
const mix = (a, b, t) => [lerp(a[0], b[0], t), lerp(a[1], b[1], t), lerp(a[2], b[2], t)];
const mul = (c, k) => [c[0] * k, c[1] * k, c[2] * k];

// la linea di demarcazione fra blu e grigio (quota y sulla fusoliera, in funzione di z)
const demY = z => -0.30 + 0.035 * Math.sin(z * 1.7 + 0.5) + 0.02 * Math.sin(z * 5.3);
// l'altezza e la larghezza di un anello della fusoliera a una z, a ogni lunghezza d'arco: servono alla texture
function anelloA(z) {
  const tutte = [...COFANO.map(s => s), ...FUS];
  let a = tutte[0], b = tutte[tutte.length - 1];
  for (let i = 1; i < tutte.length; i++) if (z <= tutte[i].z) { a = tutte[i - 1]; b = tutte[i]; break; }
  const f = Math.min(1, Math.max(0, (z - a.z) / ((b.z - a.z) || 1)));
  const ca = controllo(a.r !== undefined && b.r === undefined ? { ...convRaggio(a) } : a), cb = controllo(b.r !== undefined && a.r === undefined ? { ...convRaggio(b) } : b);
  const pts = ca.map((p, k) => [lerp(p[0], cb[k][0], f), lerp(p[1], cb[k][1], f)]);
  const A = [0]; for (let k = 1; k < pts.length; k++) A.push(A[k - 1] + Math.hypot(pts[k][0] - pts[k - 1][0], pts[k][1] - pts[k - 1][1]));
  return { pts, A };
}
function convRaggio(s) { const pts = controllo(s), yb = pts[0][1], yc = pts[7][1]; return { yb, ysh: yc - 0.02, yc, w: s.r, ws: s.r * 0.55, wc: s.r * 0.45 }; }
// da (z, y) alla lunghezza d'arco dal fondo, sul fianco (si cerca il punto del lato con quella quota)
function arcoDi(z, y) {
  const { pts, A } = anelloA(z);
  let best = 0, bd = Infinity;
  for (let k = 0; k <= 5; k++) { const d = Math.abs(pts[k][1] - y); if (d < bd) { bd = d; best = k; } }
  for (let k = 0; k < 5; k++) if ((pts[k][1] - y) * (pts[k + 1][1] - y) <= 0) { const t = (y - pts[k][1]) / ((pts[k + 1][1] - pts[k][1]) || 1); return A[k] + (A[k + 1] - A[k]) * t; }
  return A[best];
}
function altezzaDi(z, a) {   // la quota y a una lunghezza d'arco, e la x
  const { pts, A } = anelloA(z);
  if (a <= 0) return [pts[0][0], pts[0][1]];
  for (let k = 1; k < pts.length; k++) if (a <= A[k]) { const t = (a - A[k - 1]) / ((A[k] - A[k - 1]) || 1); return [lerp(pts[k - 1][0], pts[k][0], t), lerp(pts[k - 1][1], pts[k][1], t)]; }
  return pts[pts.length - 1];
}

// i numeri (cifre a segmenti, stile stencil): x, y = angolo in alto a sinistra, h = altezza
function cifre(testo, x, y, h, colore, op = 1) {
  const S = { 0: 'abcdef', 1: 'bc', 2: 'abdeg', 3: 'abcdg', 4: 'bcfg', 5: 'acdfg', 6: 'acdefg', 7: 'abc', 8: 'abcdefg', 9: 'abcdfg' };
  const w = h * 0.55, t = h * 0.16, gap = h * 0.22;
  let out = '', cx = x;
  for (const ch of String(testo)) {
    const sg = S[ch]; if (!sg) { cx += w; continue; }
    const r = (xx, yy, ww, hh) => `<rect x="${(xx).toFixed(2)}" y="${(yy).toFixed(2)}" width="${ww.toFixed(2)}" height="${hh.toFixed(2)}" fill="${colore}" opacity="${op}"/>`;
    if (sg.includes('a')) out += r(cx, y, w, t);
    if (sg.includes('b')) out += r(cx + w - t, y, t, h / 2 + t / 2);
    if (sg.includes('c')) out += r(cx + w - t, y + h / 2 - t / 2, t, h / 2 + t / 2);
    if (sg.includes('d')) out += r(cx, y + h - t, w, t);
    if (sg.includes('e')) out += r(cx, y + h / 2 - t / 2, t, h / 2 + t / 2);
    if (sg.includes('f')) out += r(cx, y, t, h / 2 + t / 2);
    if (sg.includes('g')) out += r(cx, y + h / 2 - t / 2, w, t);
    cx += w + gap;
  }
  return out;
}
// stella e barre: centro (cx, cy) e diametro d in pixel; il disco blu scuro di bordo, la stella e le barre bianche
function insegna(cx, cy, d, ex = 1, ey = 1) {
  const R = d / 2, Rs = R * 0.86, ri = Rs * 0.382, pts = [];
  for (let k = 0; k < 10; k++) { const a = -Math.PI / 2 + k * Math.PI / 5, r = k % 2 ? ri : Rs; pts.push(`${(cx + r * Math.cos(a)).toFixed(2)},${(cy + r * Math.sin(a)).toFixed(2)}`); }
  const bh = d * 0.25, bl = d * 0.5, blu = '#0d1a33', bianco = '#eceff2', bd = d * 0.03;
  return `<g transform="translate(${cx} ${cy}) scale(${ex} ${ey}) translate(${-cx} ${-cy})">`
    + `<rect x="${cx - R - bl - bd}" y="${cy - bh / 2 - bd}" width="${2 * (R + bl + bd)}" height="${bh + 2 * bd}" fill="${blu}"/>`
    + `<circle cx="${cx}" cy="${cy}" r="${R + bd}" fill="${blu}"/>`
    + `<rect x="${cx - R - bl}" y="${cy - bh / 2}" width="${bl + R * 0.2}" height="${bh}" fill="${bianco}"/>`
    + `<rect x="${cx + R * 0.8}" y="${cy - bh / 2}" width="${bl + R * 0.2}" height="${bh}" fill="${bianco}"/>`
    + `<circle cx="${cx}" cy="${cy}" r="${R}" fill="${blu}"/>`
    + `<polygon points="${pts.join(' ')}" fill="${bianco}"/></g>`;
}

async function dipingi() {
  const buf = new Uint8ClampedArray(AT * AT * 4), mr = new Uint8ClampedArray(AT * AT * 3);
  for (let i = 0; i < AT * AT; i++) { buf[i * 4] = 40; buf[i * 4 + 1] = 44; buf[i * 4 + 2] = 52; buf[i * 4 + 3] = 255; mr[i * 3] = 255; mr[i * 3 + 1] = 120; mr[i * 3 + 2] = 0; }
  // un pixel: colore [r,g,b], rugosità (0-1), metallo (0-1)
  const put = (x, y, c, ro, me) => { const i = y * AT + x; buf[i * 4] = c[0]; buf[i * 4 + 1] = c[1]; buf[i * 4 + 2] = c[2]; mr[i * 3 + 1] = Math.round(Math.min(1, ro) * 255); mr[i * 3 + 2] = Math.round(me * 255); };
  const tile = (T, fn) => {
    for (let py = T.y - PAD; py < T.y + T.h + PAD; py++) for (let px = T.x - PAD; px < T.x + T.w + PAD; px++) {
      if (px < 0 || py < 0 || px >= AT || py >= AT) continue;
      const lx = Math.min(T.w - 1, Math.max(0, px - T.x)), ly = Math.min(T.h - 1, Math.max(0, py - T.y));
      const r = fn(lx, ly); put(px, py, r[0], r[1], r[2]);
    }
  };
  const rugo = (c, base) => base;   // la rugosità vera la mettono le funzioni

  // ---- fusoliera (due fianchi): colore dalla quota vera della pelle
  const colFus = (lato) => (lx, ly) => {
    const T = TILE[lato === 'D' ? 'fusR' : 'fusL'];
    const z = lato === 'D' ? 5.12 - (lx - 10) / SCF : (lx - 10) / SCF - 5.12;
    const a = (T.h - 8 - ly) / SCF;
    const [wx, y] = altezzaDi(Math.min(5.12, Math.max(-4.55, z)), a);
    const n = fbm(lx * 0.012, ly * 0.02, 3), n2 = fbm(lx * 0.06, ly * 0.05, 9);
    const dem = demY(z) + (n - 0.5) * 0.05;
    const bl = sm(-0.012, 0.012, y - dem);
    let c = mix(mix(GRIGIO, BIANCO, n2 * 0.4), mix(MARE, MARE_CH, sm(0.45, 0.95, n) * 0.6), bl);
    c = mul(c, 0.94 + 0.10 * n2);
    // tettuccio-antiriflesso: sul cofano in alto, davanti al parabrezza, una fascia scura opaca
    let ro = lerp(0.52, 0.30, bl);
    if (z > -2.55 && z < -1.30 && y > 0.78) { c = mix(c, [20, 24, 33], 0.85); ro = 0.8; }
    // fumo e olio: sotto il cofano e dietro gli scarichi
    const olio = sm(-0.35, -0.75, y) * sm(-4.5, -3.0, z) * (1 - sm(-2.4, -1.4, z)) * 0.45 * fbm(lx * 0.03, ly * 0.05, 21);
    c = mul(c, 1 - olio * 0.9); ro += olio * 0.3;
    const sc = Math.exp(-(((y + 0.40) / 0.13) ** 2)) * sm(-2.5, -2.3, z) * (1 - sm(-1.7, -0.6, z)) * (0.35 + 0.65 * fbm(lx * 0.05, ly * 0.2, 31));
    c = mix(c, [14, 14, 16], sc * 0.7); ro += sc * 0.3;
    // lamiera scoperta ai bordi (piccole scheggiature chiare)
    const sch = rnd(Math.floor(lx / 3), Math.floor(ly / 3), 77); if (sch > 0.99985 && bl > 0.5) c = mix(c, [150, 156, 165], 0.8);
    void wx;
    return [c, ro, 0];
  };
  tile(TILE.fusR, colFus('D')); tile(TILE.fusL, colFus('S'));

  // ---- ali sopra e sotto (coordinate vere nel tile)
  const colAla = (lato, sup) => (lx, ly) => {
    const ax = sup === 'alt' ? (lato === 'D' ? lx / SCA + 0.38 : 6.55 - lx / SCA) : (lato === 'D' ? 6.55 - lx / SCA : lx / SCA + 0.38);
    const z = ly / SCA - 1.99;
    const n = fbm(lx * 0.015, ly * 0.015, 5), n2 = fbm(lx * 0.08, ly * 0.08, 11);
    const dentro = z > ZLE(Math.min(SEMI, Math.max(X0, ax))) - 0.03 && z < ZTE(Math.min(SEMI, Math.max(X0, ax))) + 0.03 && ax < SEMI + 0.05;
    let c, ro;
    if (sup === 'alt') { c = mix(MARE, MARE_CH, sm(0.4, 0.95, n) * 0.55); ro = 0.30; }
    else { c = mix(GRIGIO, BIANCO, n2 * 0.5); ro = 0.55; }
    c = mul(c, 0.95 + 0.09 * n2);
    if (!dentro) c = mix(c, c, 0);
    // sopra: passerella nera vicino alla fusoliera, bordo d'attacco consumato
    if (sup === 'alt') {
      if (ax > 0.70 && ax < 1.55 && z > -0.45 && z < 0.80) { c = mix(c, [24, 26, 29], 0.62); ro = 0.8; }
      const le = ZLE(Math.min(SEMI, Math.max(X0, ax)));
      const dl = z - le; if (dl >= 0 && dl < 0.05) c = mix(c, [120, 128, 140], (1 - dl / 0.05) * 0.35 * n2);
    }
    // scarico degli scarichi e fumo di bocca sul bordo d'attacco (3 canne)
    return [c, ro, 0];
  };
  tile(TILE.altD, colAla('D', 'alt')); tile(TILE.altS, colAla('S', 'alt')); tile(TILE.bsD, colAla('D', 'bs')); tile(TILE.bsS, colAla('S', 'bs'));
  // ---- piano di coda e deriva
  const colPiano = (lato, sup) => (lx, ly) => {
    const n = fbm(lx * 0.02, ly * 0.02, 41), n2 = fbm(lx * 0.09, ly * 0.09, 43);
    const c = sup === 'alt' ? mix(MARE, MARE_CH, n * 0.5) : mix(GRIGIO, BIANCO, n2 * 0.4);
    return [mul(c, 0.95 + 0.09 * n2), sup === 'alt' ? 0.3 : 0.55, 0];
  };
  tile(TILE.ptD, colPiano('D', 'alt')); tile(TILE.ptS, colPiano('S', 'alt')); tile(TILE.pbD, colPiano('D', 'bs')); tile(TILE.pbS, colPiano('S', 'bs'));
  const colDeriva = (lx, ly) => { const n = fbm(lx * 0.02, ly * 0.02, 47), n2 = fbm(lx * 0.09, ly * 0.09, 49); return [mul(mix(MARE, MARE_CH, n * 0.5), 0.95 + 0.09 * n2), 0.3, 0]; };
  tile(TILE.derD, colDeriva); tile(TILE.derS, colDeriva);

  // ---- il fronte del cofano: faccia del motore (cilindri) e labbro d'alluminio
  tile(TILE.fronte, (lx, ly) => {
    const c = TILE.fronte.w / 2, x = (lx - c) / (c / 0.8) , y = -(ly - c) / (c / 0.8), r = Math.hypot(x, y), a = Math.atan2(y, x);
    if (r > 0.80) return [MARE, 0.3, 0];
    if (r > 0.585) { const g = 0.82 + 0.12 * Math.sin(r * 120) + 0.05 * fbm(lx * 0.2, ly * 0.2, 3); return [mul([196, 200, 205], g), 0.32, 1]; }   // labbro
    if (r > 0.32) { const cil = Math.pow(Math.max(0, Math.cos(a * 9)), 6); const cc = mix([30, 31, 34], [92, 94, 98], cil * sm(0.35, 0.5, r) * (1 - sm(0.52, 0.575, r))); return [mul(cc, 0.8 + 0.3 * fbm(lx * 0.15, ly * 0.15, 5)), 0.5, 0.8]; }
    return [[38, 39, 42], 0.5, 0.8];
  });
  // ---- campioni di materiale per i piccoli pezzi
  const sw = { acciaio: [[96, 99, 104], 0.4, 1], alluminio: [[178, 182, 188], 0.35, 1], gomma: [[24, 24, 26], 0.9, 0], cerchio: [[150, 154, 160], 0.45, 0.8], scarico: [[72, 52, 44], 0.7, 0.6], spinner: [[31, 47, 77], 0.28, 0], nero: [[16, 16, 18], 0.6, 0.4], interno: [[84, 86, 70], 0.75, 0], portello: [[34, 52, 86], 0.3, 0] };
  for (const [n, [c, ro, me]] of Object.entries(sw)) tile(TILE['sw_' + n], (lx, ly) => [mul(c, 0.92 + 0.16 * fbm(lx * 0.3, ly * 0.3, 7)), ro, me]);

  // ---- disegni sopra: pannelli, rivetti, insegne, numeri (SVG alla scala dell'atlante)
  let svg = `<svg xmlns="http://www.w3.org/2000/svg" width="${AT}" height="${AT}" viewBox="0 0 ${AT} ${AT}">`;
  // la mappa delle altezze per la normal map: solcature (linee dei pannelli) e rivetti (puntini in rilievo)
  let gv = '', rv = '';
  const linea = (x1, y1, x2, y2, w = 1.1, col = '#05070c', op = 0.55) => (col !== '#ffffff' ? (w >= 1.0 && op >= 0.35 && Math.hypot(x2 - x1, y2 - y1) > 12 ? (() => { const L = Math.hypot(x2 - x1, y2 - y1), nx = -(y2 - y1) / L * 3.4, ny = (x2 - x1) / L * 3.4; rv += `<line x1="${(x1 + nx).toFixed(1)}" y1="${(y1 + ny).toFixed(1)}" x2="${(x2 + nx).toFixed(1)}" y2="${(y2 + ny).toFixed(1)}" stroke="#fff" stroke-width="2" stroke-dasharray="0.1 5" stroke-linecap="round"/>`; })() : 0, gv += `<line x1="${x1.toFixed(1)}" y1="${y1.toFixed(1)}" x2="${x2.toFixed(1)}" y2="${y2.toFixed(1)}" stroke="#fff" stroke-width="${(w + 0.5).toFixed(2)}" opacity="${Math.min(1, op * 2.2).toFixed(2)}"/>`) : '', `<line x1="${x1.toFixed(1)}" y1="${y1.toFixed(1)}" x2="${x2.toFixed(1)}" y2="${y2.toFixed(1)}" stroke="${col}" stroke-width="${w}" opacity="${op}"/>`);
  const riv = (x1, y1, x2, y2, col = '#0a0d14', op = 0.5) => (rv += `<line x1="${x1.toFixed(1)}" y1="${y1.toFixed(1)}" x2="${x2.toFixed(1)}" y2="${y2.toFixed(1)}" stroke="#fff" stroke-width="2.2" stroke-dasharray="0.1 4.2" stroke-linecap="round"/>`, `<line x1="${x1.toFixed(1)}" y1="${y1.toFixed(1)}" x2="${x2.toFixed(1)}" y2="${y2.toFixed(1)}" stroke="${col}" stroke-width="1.5" stroke-dasharray="0.1 4.2" stroke-linecap="round" opacity="${op}"/>`);
  // coppia linea + rivetti, e un filo chiaro accanto (bordo del pannello)
  const cucitura = (x1, y1, x2, y2, dx = 1) => linea(x1, y1, x2, y2) + linea(x1 + dx, y1, x2 + dx, y2, 0.8, '#ffffff', 0.10) + riv(x1 + 4 * dx, y1, x2 + 4 * dx, y2);

  // fusoliera: u dalla z, v dall'arco; le cuciture verticali sono a z fisse; l'orizzontale a una quota
  for (const lato of ['D', 'S']) {
    const T = lato === 'D' ? TILE.fusR : TILE.fusL;
    const U = z => lato === 'D' ? T.x + 10 + (5.12 - z) * SCF : T.x + 10 + (z + 5.12) * SCF;
    const V = (z, y) => T.y + T.h - 8 - arcoDi(z, y) * SCF;
    const top = z => T.y + T.h - 8 - (anelloA(z).A[7]) * SCF;
    // cuciture verticali (da sotto a sopra), a z fisse
    for (const z of [-4.50, -2.55, -1.32, -0.30, 0.90, 1.64, 2.80, 3.65, 4.40]) {
      const u = U(z); svg += cucitura(u, T.y + T.h - 8, u, Math.max(T.y + 6, top(z)), lato === 'D' ? -1 : 1);
    }
    // fascia dei cowl flap: tante linee fitte attorno al cofano
    for (let k = 0; k < 18; k++) { const z = -2.93 + k * 0.021, u = U(z); svg += linea(u, V(z, -0.55), u, V(z, 0.6), 0.9, '#04060a', 0.45); }
    svg += linea(U(-2.95), V(-2.95, -0.55), U(-2.95), V(-2.95, 0.6), 1.4, '#04060a', 0.6);
    // pannelli lunghi: portello motore alto, linea del dorso, pannello radio
    const yl = 0.35;
    svg += linea(U(-2.2), V(-2.2, yl), U(1.6), V(1.6, yl), 1, '#05070c', 0.35);
    svg += linea(U(-4.2), V(-4.2, 0.12), U(-2.6), V(-2.6, 0.12), 1.1, '#05070c', 0.4);
    svg += linea(U(2.0), V(2.0, -0.20), U(4.5), V(4.5, -0.05), 1, '#05070c', 0.35);
    // presa dell'olio sul fianco del cofano e portello di servizio
    gv += `<rect x="${Math.min(U(-3.9), U(-3.3)).toFixed(1)}" y="${V(-3.6, -0.18).toFixed(1)}" width="${(0.6 * SCF).toFixed(1)}" height="${(0.22 * SCF).toFixed(1)}" fill="none" stroke="#fff" stroke-width="1.8" opacity="0.9"/>`;
    svg += `<rect x="${Math.min(U(-3.9), U(-3.3)).toFixed(1)}" y="${V(-3.6, -0.18).toFixed(1)}" width="${(0.6 * SCF).toFixed(1)}" height="${(0.22 * SCF).toFixed(1)}" fill="none" stroke="#05070c" stroke-width="1.1" opacity="0.5"/>`;
    // il pannello del radiatore dell'olio: nero (presa d'aria) sotto il cofano
    svg += `<ellipse cx="${U(-3.35).toFixed(1)}" cy="${V(-3.35, -0.72).toFixed(1)}" rx="${(0.25 * SCF).toFixed(1)}" ry="${(0.07 * SCF).toFixed(1)}" fill="#0a0b0e" opacity="0.8"/>`;
    // insegna: stella e barre dietro l'abitacolo (diametro 0,78 m)
    {
      const z = 2.35, y = 0.10, d = 0.78 * SCF, cx = U(z), cy = V(z, y);
      svg += insegna(cx, cy, d);
    }
    // numero bianco sul cofano (stencil) e matricola nera in coda
    {
      const hh = 0.34 * SCF;
      const zc = -3.75, cx = U(zc), cy = V(zc, 0.12);
      const w2 = hh * (0.55 * 2 + 0.22 + 0.16) / 2;
      svg += cifre(lato === 'D' ? '27' : '27', cx - w2, cy - hh / 2, hh, '#eceff2', 0.93);
      const zc2 = 3.95; svg += cifre('70143', U(zc2) - 0.28 * SCF * (lato === 'D' ? -0.0 : 1) - 0.1 * SCF, V(zc2, 0.28) - 0.04 * SCF, 0.07 * SCF, '#07090e', 0.8);
    }
    // scritte piccole: NO STEP e frecce ai bordi dell'ala (solo tacche), gradino per salire
    svg += `<rect x="${(U(0.35) - (lato === 'D' ? 0 : 0)).toFixed(1)}" y="${V(0.35, -0.55).toFixed(1)}" width="${(0.12 * SCF).toFixed(1)}" height="${(0.05 * SCF).toFixed(1)}" fill="#0a0c10" opacity="0.7"/>`;
  }
  // ali: sopra
  for (const lato of ['D', 'S']) for (const sup of ['alt', 'bs']) {
    const T = TILE[(sup === 'alt' ? 'alt' : 'bs') + lato];
    const X = ax => lato === 'D' ? (sup === 'alt' ? T.x + PAD + 2 + (ax - 0.38) * SCA : T.x + PAD + 2 + (6.55 - ax) * SCA) : (sup === 'alt' ? T.x + PAD + 2 + (6.55 - ax) * SCA : T.x + PAD + 2 + (ax - 0.38) * SCA);
    const Z = z => T.y + PAD + 2 + (z + 1.99) * SCA;
    const seg = (a1, z1, a2, z2, w, col, op) => linea(X(a1), Z(z1), X(a2), Z(z2), w, col, op);
    const frac = (ax, f) => ZLE(ax) + f * (ZTE(ax) - ZLE(ax));
    // alettone (ax 3.45–6.05) e flap (0.65–3.3) fra il 72% e il bordo d'uscita; piega dell'ala a 3.35
    const cerniera = (a1, a2, f) => seg(a1, frac(a1, f), a2, frac(a2, f), 1.2, '#04060a', 0.6);
    cerniera(0.65, 3.30, 0.70); cerniera(3.45, 6.05, 0.76);
    seg(0.65, frac(0.65, 0.70), 0.65, ZTE(0.65), 1.1, '#04060a', 0.55); seg(3.30, frac(3.30, 0.70), 3.30, ZTE(3.30), 1.1, '#04060a', 0.55);
    seg(3.45, frac(3.45, 0.76), 3.45, ZTE(3.45), 1.1, '#04060a', 0.55); seg(6.05, frac(6.05, 0.76), 6.05, ZTE(6.05), 1.1, '#04060a', 0.55);
    // nervature dei flap e degli alettoni (fitte, chiare e scure)
    for (let a = 0.8; a < 3.3; a += 0.28) svg += seg(a, frac(a, 0.71), a, ZTE(a) - 0.01, 0.8, '#000000', 0.18) + seg(a + 0.013, frac(a, 0.71), a + 0.013, ZTE(a) - 0.01, 0.6, '#ffffff', 0.08);
    for (let a = 3.6; a < 6.0; a += 0.26) svg += seg(a, frac(a, 0.77), a, ZTE(a) - 0.01, 0.8, '#000000', 0.18) + seg(a + 0.013, frac(a, 0.77), a + 0.013, ZTE(a) - 0.01, 0.6, '#ffffff', 0.08);
    // piega dell'ala (cerniera) e pannelli di accesso
    seg(3.35, ZLE(3.35), 3.35, ZTE(3.35), 1.6, '#04060a', 0.65);
    seg(3.37, ZLE(3.37), 3.37, ZTE(3.37), 1, '#ffffff', 0.12);
    svg += riv(X(3.33), Z(ZLE(3.33) + 0.04), X(3.33), Z(ZTE(3.33) - 0.04), '#0a0d14', 0.5);
    seg(0.65, frac(0.65, 0.18), 3.30, frac(3.30, 0.18), 0.9, '#04060a', 0.35);
    seg(0.65, frac(0.65, 0.42), 3.30, frac(3.30, 0.42), 0.9, '#04060a', 0.30);
    seg(3.45, frac(3.45, 0.30), 6.0, frac(6.0, 0.30), 0.9, '#04060a', 0.32);
    // ali sopra: tappi dei serbatoi, vani dei cannoni (3 sportelli con la fascia rossa), luce di via
    if (sup === 'alt') {
      for (const x of [3.05, 3.50, 3.95]) gv += `<rect x="${X(x) - 0.14 * SCA}" y="${Z(ZLE(x) + 0.06)}" width="${0.28 * SCA}" height="${0.34 * SCA}" fill="none" stroke="#fff" stroke-width="1.8" opacity="0.9"/>`;
      for (const x of [3.05, 3.50, 3.95]) svg += `<rect x="${X(x) - 0.14 * SCA}" y="${Z(ZLE(x) + 0.06)}" width="${0.28 * SCA}" height="${0.34 * SCA}" fill="none" stroke="#04060a" stroke-width="1" opacity="0.45"/>`;
      svg += `<circle cx="${X(1.55)}" cy="${Z(-0.4)}" r="${0.10 * SCA}" fill="#10131a" opacity="0.75"/><circle cx="${X(1.55)}" cy="${Z(-0.4)}" r="${0.065 * SCA}" fill="#7a808a" opacity="0.6"/>`;
      svg += `<circle cx="${X(6.30)}" cy="${Z(ZLE(6.30) + 0.25)}" r="3.2" fill="${lato === 'S' ? '#d63a3a' : '#3fbf6a'}" opacity="0.9"/>`;
      // un'insegna sul sopra dell'ala sinistra: stella e barre in pianta (la punta verso il bordo d'attacco)
      if (lato === 'S') svg += insegna(X(4.40), Z(-0.62), 1.02 * SCA);
    } else {
      // sotto: il pozzetto del carrello (scuro, color interno) e l'insegna sulla ala destra
      gv += `<rect x="${Math.min(X(1.15), X(2.45))}" y="${Z(-1.45)}" width="${1.3 * SCA}" height="${1.75 * SCA}" fill="none" stroke="#fff" stroke-width="3" opacity="1"/>`;
      svg += `<rect x="${Math.min(X(1.15), X(2.45))}" y="${Z(-1.45)}" width="${1.3 * SCA}" height="${1.75 * SCA}" fill="#767a50" opacity="0.95"/>`
        + `<rect x="${Math.min(X(1.15), X(2.45)) + 4}" y="${Z(-1.45) + 4}" width="${1.3 * SCA - 8}" height="${1.75 * SCA - 8}" fill="none" stroke="#14161a" stroke-width="1.6" opacity="0.8"/>`;
      for (let k = 0; k < 5; k++) svg += linea(Math.min(X(1.15), X(2.45)) + 4, Z(-1.2) + k * 0.28 * SCA, Math.min(X(1.15), X(2.45)) + 1.3 * SCA - 4, Z(-1.2) + k * 0.28 * SCA, 1, '#101216', 0.6);
      // la presa dell'olio alla radice (bordo d'attacco): due bocche nere
      svg += `<rect x="${X(0.62) - (lato === 'D' ? 0 : -0)}" y="${Z(ZLE(0.7) - 0.0)}" width="0.001" height="0.001" fill="none"/>`;
      if (lato === 'D') svg += insegna(X(4.40), Z(-0.62), 1.02 * SCA);
    }
    // le prese d'aria alla radice dell'ala (sopra, sul bordo d'attacco)
    gv += `<ellipse cx="${X(0.85)}" cy="${Z(ZLE(0.85) + 0.07)}" rx="${0.13 * SCA}" ry="${0.05 * SCA}" fill="none" stroke="#fff" stroke-width="2" opacity="0.9"/>`;
    svg += `<ellipse cx="${X(0.85)}" cy="${Z(ZLE(0.85) + 0.07)}" rx="${0.13 * SCA}" ry="${0.05 * SCA}" fill="#07080b" opacity="${sup === 'alt' ? 0.7 : 0.8}"/>`;
  }
  // piano e deriva: cerniere degli equilibratori e del timone, nervature
  for (const lato of ['D', 'S']) for (const sup of ['pt', 'pb']) {
    const T = TILE[sup + lato];
    const X = ax => lato === 'D' ? (sup === 'pt' ? T.x + PAD + 2 + (ax - 0.1) * SCT : T.x + PAD + 2 + (TXT - ax) * SCT) : (sup === 'pt' ? T.x + PAD + 2 + (TXT - ax) * SCT : T.x + PAD + 2 + (ax - 0.1) * SCT);
    const Z = z => T.y + PAD + 2 + (z - 3.5) * SCT;
    const f = (ax, p) => TZLE(ax) + p * (TZTE(ax) - TZLE(ax));
    svg += linea(X(0.2), Z(f(0.2, 0.62)), X(2.15), Z(f(2.15, 0.62)), 1.2, '#04060a', 0.6);
    for (let a = 0.35; a < 2.1; a += 0.22) svg += linea(X(a), Z(f(a, 0.62)), X(a), Z(TZTE(a) - 0.01), 0.8, '#000', 0.2);
    if (sup === 'pt') svg += `<circle cx="${X(2.15)}" cy="${Z(f(2.15, 0.45))}" r="2.6" fill="${lato === 'S' ? '#d63a3a' : '#3fbf6a'}" opacity="0.8"/>`;
  }
  for (const lato of ['D', 'S']) {
    const T = TILE['der' + lato];
    const X = z => lato === 'D' ? T.x + PAD + 2 + (5.12 - z) * SCD : T.x + PAD + 2 + (z - 2.9) * SCD;
    const Y = y => T.y + PAD + 2 + (DTOP - y) * SCD;
    // timone: cerniera al 68% della corda; nervature; bordo d'attacco dorsale
    svg += linea(X(FZLE(0.45) + 0.68 * (FZTE(0.45) - FZLE(0.45))), Y(0.45), X(FZLE(1.8) + 0.68 * (FZTE(1.8) - FZLE(1.8))), Y(1.8), 1.3, '#04060a', 0.6);
    for (let y = 0.55; y < FY1 - 0.2; y += 0.18) svg += linea(X(FZLE(y) + 0.68 * (FZTE(y) - FZLE(y))), Y(y), X(FZTE(y) - 0.01), Y(y), 0.8, '#000', 0.2);
    svg += linea(X(3.9), Y(0.55), X(4.15), Y(1.5), 0.8, '#04060a', 0.3);
    svg += cifre('70143', lato === 'D' ? X(4.65) : X(3.95), Y(1.28), 0.12 * SCD, '#07090e', 0.8);
    svg += `<rect x="${X(lato === 'D' ? 4.75 : 4.05)}" y="${Y(0.95)}" width="${0.55 * SCD}" height="${0.1 * SCD}" fill="#eceff2" opacity="0.82"/>`;
  }
  svg += '</svg>';
  const rasterBN = async fr => (await sharp(Buffer.from(`<svg xmlns="http://www.w3.org/2000/svg" width="${AT}" height="${AT}" viewBox="0 0 ${AT} ${AT}"><rect width="${AT}" height="${AT}" fill="#000"/>${fr}</svg>`), { density: 72 }).greyscale().blur(0.7).raw().toBuffer());
  const mG = await rasterBN(gv), mR = await rasterBN(rv);
  // altezza = rivetti in rilievo − solcature + una grana finissima di lamiera; poi le normali per differenze finite (convenzione glTF, +Y verso l'alto dell'immagine)
  const H = new Float32Array(AT * AT);
  for (let y = 0; y < AT; y++) for (let x = 0; x < AT; x++) H[y * AT + x] = 0.85 * mR[y * AT + x] / 255 - 1.5 * mG[y * AT + x] / 255 + 0.10 * (fbm(x * 0.12, y * 0.12, 61) - 0.5);
  const nm = new Uint8ClampedArray(AT * AT * 3), FORZA = 2.2;
  for (let y = 0; y < AT; y++) for (let x = 0; x < AT; x++) {
    const xa = Math.max(0, x - 1), xb = Math.min(AT - 1, x + 1), ya = Math.max(0, y - 1), yb = Math.min(AT - 1, y + 1);
    const dx = (H[y * AT + xb] - H[y * AT + xa]) * FORZA, dy = (H[yb * AT + x] - H[ya * AT + x]) * FORZA, l = Math.hypot(dx, dy, 1), i = (y * AT + x) * 3;
    nm[i] = 128 + 127 * (-dx / l); nm[i + 1] = 128 + 127 * (dy / l); nm[i + 2] = 128 + 127 * (1 / l);
  }
  const normaleJpg = await sharp(Buffer.from(nm.buffer), { raw: { width: AT, height: AT, channels: 3 } }).jpeg({ quality: 88, chromaSubsampling: '4:4:4', mozjpeg: true }).toBuffer();
  if (OPZ['foto-normale']) await sharp(Buffer.from(nm.buffer), { raw: { width: AT, height: AT, channels: 3 } }).png().toFile(OPZ['foto-normale']);
  const sv = await sharp(Buffer.from(svg), { density: 72 }).png().toBuffer();
  const base = await sharp(Buffer.from(buf.buffer), { raw: { width: AT, height: AT, channels: 4 } }).composite([{ input: sv }]).removeAlpha().toColourspace('srgb').raw().toBuffer();
  // una passata di invecchiamento: grana fine su tutto (sporco, polvere) e un po' di striature in direzione del volo
  const fin = new Uint8ClampedArray(base.length);
  for (let y = 0; y < AT; y++) for (let x = 0; x < AT; x++) {
    const i = (y * AT + x) * 3, g = 0.965 + 0.07 * rnd(x, y, 5), st = 0.985 + 0.03 * vn(x * 0.02, y * 0.4, 13);
    fin[i] = base[i] * g * st; fin[i + 1] = base[i + 1] * g * st; fin[i + 2] = base[i + 2] * g * st;
  }
  // rugosità: sporco e linee dei pannelli (pixel più scuri del normale) la alzano un poco
  for (let i = 0; i < AT * AT; i++) { const l = (fin[i * 3] + fin[i * 3 + 1] + fin[i * 3 + 2]) / 3; if (l < 30) mr[i * 3 + 1] = Math.min(255, mr[i * 3 + 1] + 40); }
  const colore = await sharp(Buffer.from(fin.buffer), { raw: { width: AT, height: AT, channels: 3 } }).jpeg({ quality: 90, chromaSubsampling: '4:4:4', mozjpeg: true });
  const mrJpg = sharp(Buffer.from(mr.buffer), { raw: { width: AT / 2, height: AT / 2, channels: 3 } });   // placeholder, ridimensionato sotto
  void mrJpg;
  const mrFull = await sharp(Buffer.from(mr.buffer), { raw: { width: AT, height: AT, channels: 3 } }).resize(1024, 1024, { kernel: 'lanczos3' }).jpeg({ quality: 88 }).toBuffer();
  const colJpg = await colore.toBuffer();
  const piccola = await sharp(Buffer.from(fin.buffer), { raw: { width: AT, height: AT, channels: 3 } }).resize(1024, 1024, { kernel: 'lanczos3' }).jpeg({ quality: 86, mozjpeg: true }).toBuffer();
  if (OPZ['foto-atlante']) await sharp(Buffer.from(fin.buffer), { raw: { width: AT, height: AT, channels: 3 } }).png().toFile(OPZ['foto-atlante']);
  return { colJpg, mrFull, piccola, normaleJpg };
}

// ============================================================ uscita
function misure(g) {
  g.computeBoundingBox();
  const b = g.boundingBox; return { min: b.min.toArray().map(v => +v.toFixed(3)), max: b.max.toArray().map(v => +v.toFixed(3)) };
}
const tri = g => g.index.count / 3;

const tex = await dipingi();
mkdirSync(USCITA, { recursive: true });

// 1) giocatore: ricca, senza carrello
const A = costruisci('alta');
const gG = unisci(A.parti, { senza: ['gambaDestra', 'gambaSinistra', 'gambaCoda'] });
{
  const t = scriviGlb(join(USCITA, 'giocatore-f6f.glb'), {
    mesh: [{ nome: 'f6f', geom: gG, materiale: 0 }],
    materiali: [{ name: 'f6f', doubleSided: true, normalTexture: { index: 2, scale: 1 }, pbrMetallicRoughness: { baseColorTexture: { index: 0 }, metallicRoughnessTexture: { index: 1 }, roughnessFactor: 1, metallicFactor: 1 } }],
    immagini: [{ nome: 'atlante', mime: 'image/jpeg', buf: tex.colJpg }, { nome: 'rugosita', mime: 'image/jpeg', buf: tex.mrFull }, { nome: 'normale', mime: 'image/jpeg', buf: tex.normaleJpg }],
    nodi: [{ mesh: 0, name: 'F6F' }], scena: [0],
  });
  console.log(`giocatore-f6f.glb  ${tri(gG)} triangoli, ${(t / 1024).toFixed(0)} KB`, JSON.stringify(misure(gG)));
}
// 2) battaglia: media (carrello giù) + copia leggera
{
  const M = costruisci('media'), L = costruisci('bassa');
  const gM = unisci(M.parti), gL = unisci(L.parti);
  const t = scriviGlb(join(USCITA, 'aereo-f6f.glb'), {
    mesh: [{ nome: 'modello', geom: gM, materiale: 0 }, { nome: 'lod', geom: gL, materiale: 0 }],
    materiali: [{ name: 'f6f', doubleSided: false, pbrMetallicRoughness: { baseColorTexture: { index: 0 }, metallicFactor: 0.15, roughnessFactor: 0.42 } }],
    immagini: [{ nome: 'atlante', mime: 'image/jpeg', buf: tex.piccola }],
    nodi: [{ mesh: 0, name: 'modello' }, { mesh: 1, name: 'lod' }], scena: [0, 1],
  });
  console.log(`aereo-f6f.glb      ${tri(gM)} + ${tri(gL)} (lod) triangoli, ${(t / 1024).toFixed(0)} KB`, JSON.stringify(misure(gM)));
}
// 3) carrello: tre gambe con il perno in cima (nodo con extras.giro e la maglia come figlio col suo scostamento)
{
  const C = costruisci('media');
  const nodi = [], mesh = [], scena = [];
  const giri = { Sinistra: [-Math.PI / 2, 0, 0], Destra: [-Math.PI / 2, 0, 0], Coda: [Math.PI / 2, 0, 0] };
  for (const [nome, { parte, perno }] of Object.entries(C.gambe)) {
    // la maglia della gamba con le coordinate relative al perno, colori nei vertici (niente texture: pochi KB)
    const lin = c => (c <= 0.04045 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4);
    const solo = new Parte(parte.nome); solo.p = parte.p.map((v, i) => v - perno[i % 3]); solo.uv = parte.uv; solo.i = parte.i;
    let g = unisci([solo]);
    // il colore vero di ogni vertice: dal campione dell'atlante alla sua uv (le uv dei campioni sono sempre dentro a un riquadro)
    const col = new Float32Array(g.attributes.position.count * 3), uv = g.attributes.uv;
    const tile = n => TILE['sw_' + n], quale = (u, v) => SW.find(n => { const t = tile(n); return u * AT >= t.x && u * AT <= t.x + t.w && v * AT >= t.y && v * AT <= t.y + t.h; });
    const COL = { acciaio: [96, 99, 104], alluminio: [178, 182, 188], gomma: [24, 24, 26], cerchio: [150, 154, 160], portello: [34, 52, 86], nero: [16, 16, 18] };
    for (let i = 0; i < uv.count; i++) { const c = COL[quale(uv.getX(i), uv.getY(i))] || [80, 80, 80]; for (let k = 0; k < 3; k++) col[i * 3 + k] = lin(c[k] / 255); }
    g.setAttribute('color', new THREE.BufferAttribute(col, 3)); g.deleteAttribute('uv');
    mesh.push({ nome, geom: g, materiale: 0 });
    nodi.push({ name: 'Carrello' + nome, extras: { giro: giri[nome] }, translation: perno, children: [nodi.length + 1] });
    nodi.push({ mesh: mesh.length - 1 });
    scena.push(nodi.length - 2);
  }
  const t = scriviGlb(join(USCITA, 'carrello-f6f.glb'), { mesh, materiali: [{ name: 'carrello', doubleSided: true, pbrMetallicRoughness: { roughnessFactor: 0.6, metallicFactor: 0.3 } }], immagini: [], nodi, scena });
  console.log(`carrello-f6f.glb   ${(t / 1024).toFixed(0)} KB`);
}
console.log('bocche (ala destra):', JSON.stringify(A.BOCCHE.map(b => b.map(v => +v.toFixed(3)))));
console.log('ruote: fondo a y =', (HIP.y - 1.16 - RUOTA.r).toFixed(3));
