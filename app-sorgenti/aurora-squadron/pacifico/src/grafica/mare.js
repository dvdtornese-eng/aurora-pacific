// Aurora Squadron: Pacific 1942 — il mare.
//
// Com'è fatto (tutto calcolato qui, nessuna texture scaricata):
// - Onde: all'avvio si calcola un pezzo di oceano «vero» (spettro di Phillips con il vento degli alisei, trasformata di
//   Fourier inversa, come nei simulatori d'acqua): 256 × 256 punti che si ripetono senza cuciture, con pendenze e
//   altezza. Lo shader lo legge tre volte a scale e direzioni diverse che scorrono nel tempo: le onde non sono più
//   righe regolari ma un mare mosso che cambia forma. Due onde lunghe (mare lungo) si aggiungono sopra.
// - Colore: l'acqua assorbe prima il rosso, poi il verde (si calcola per ogni canale quanta luce torna dal fondo):
//   così sulla sabbia bassa viene il turchese della laguna e al largo il blu scuro, senza colori dipinti a mano.
//   Sul fondo basso si muovono le caustiche (le reti di luce che fanno le onde).
// - Riflesso: il cielo (lo stesso gradiente dello sfondo, con il bagliore del sole) secondo Fresnel, cioè poco
//   guardando in giù e molto verso l'orizzonte; il riflesso del sole si allarga da lontano, dove le onde piccole
//   non si vedono più ma rendono la superficie più ruvida.
// - Schiuma: la risacca bianca sul bordo esterno della barriera (più forte dal lato degli alisei) e qualche cresta
//   bianca al largo. Sulle spiagge no (vedi sotto).
//
// Il fondale (profondità sotto il pelo dell'acqua) è cotto una volta in una texture dalla stessa funzione della
// simulazione (quotaSuolo), su un riquadro che copre tutte le isole. (2/12) Come fanno gli studi per i terreni, il
// fondale disegnato è «deformato» rispetto a quello della partita (solo in laguna e sulla barriera, lontano dalle
// isole): le teste di corallo della simulazione nascono da un rumore su una griglia di 260 m e dall'alto erano
// rettangoli sfumati, la barriera un cerchio perfetto. Così diventano forme storte, con in più teste piccole sparse,
// il colore del corallo e la risacca. La partita non cambia: sotto l'acqua nessuno ci urta.
//
// (3/12) Isole lontane: fuori dal riquadro del fondale (ATOLLO) il mare era solo oceano profondo, quindi vulcano, Oahu e
// le altre isole sembravano posate su un blu scuro. Una seconda texture (RG8, 1024² o 768²) copre l'insieme delle isole
// di rilievo: per ognuna si calcola la distanza dalla costa (trasformata di distanza a due passate, sulle celle
// emerse di quotaRilievi) e da lì una piattaforma bassa e turchese, larga a macchie e diversa isola per isola
// (PIATTAFORMA), con qualche testa di corallo vicino alla riva. Lo shader prende il fondale più basso tra le due
// texture; la barriera dell'atollo e il suo colore non cambiano.

import { ALONE_SOLE, TETTO_ALONE } from './atmosfera.js';
import { ONDA } from './onda.js';
import * as THREE from 'three';
import { quotaSuolo } from '../sim/mondo.js';
import { RILIEVI, quotaRilievi } from '../sim/rilievi.js';

// (5/12) l'ordine di disegno del mare e del cielo e il bit dello stencil che il mare segna (vedi in fondo a creaMare)
export const ORDINE_MARE = 0.5, ORDINE_CIELO = 0.6, STENCIL_MARE = 2;
// (6/12) il bit dello stencil delle isole: il loro suolo lo segna dove si vede (sopra l'acqua, il resto lo scarta lo
// shader) e il mare, disegnato dopo, salta quei pixel. Così la riva la decide solo l'isola, a quota zero, e non più
// la gara di profondità col mare, che dipende dalla scheda video (vedi in fondo a creaMare).
export const STENCIL_TERRA = 4;
// (16/12) la maglia del mare per le onde vere: anelli attorno al centro (la nave segue la camera a passi di 40 m), uno ogni 28 m fino a
// 700 m e poi sempre più larghi fino a 30 km; 96 spicchi. Circa 10.000 triangoli, fitti solo dove le onde si vedono da vicino.
function anelliMare() {
  const SP = 96, raggi = [0];
  let r = 28;
  while (r < 700) { raggi.push(r); r += 28; }
  while (r < 30000) { raggi.push(r); r *= 1.15; }
  raggi.push(30000);
  const pos = new Float32Array((1 + (raggi.length - 1) * SP) * 3), idx = [];
  let n = 1;
  for (let j = 1; j < raggi.length; j++) for (let i = 0; i < SP; i++) { const a = i / SP * Math.PI * 2; pos[n * 3] = Math.cos(a) * raggi[j]; pos[n * 3 + 2] = Math.sin(a) * raggi[j]; n++; }
  const v = (j, i) => 1 + (j - 1) * SP + (i % SP);
  for (let i = 0; i < SP; i++) idx.push(0, v(1, i + 1), v(1, i));
  for (let j = 1; j < raggi.length - 1; j++) for (let i = 0; i < SP; i++) idx.push(v(j, i), v(j, i + 1), v(j + 1, i), v(j, i + 1), v(j + 1, i + 1), v(j + 1, i));
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.BufferAttribute(pos, 3)); g.setIndex(idx);
  return g;
}

export function segnaTerra(mat) {
  mat.stencilWrite = true; mat.stencilRef = STENCIL_TERRA; mat.stencilWriteMask = STENCIL_TERRA; mat.stencilFuncMask = 0xff;
  mat.stencilFunc = THREE.AlwaysStencilFunc;
  mat.stencilFail = THREE.KeepStencilOp; mat.stencilZFail = THREE.KeepStencilOp; mat.stencilZPass = THREE.ReplaceStencilOp;
  return mat;
}

// ---- numeri casuali solo per la grafica (non entrano nella partita) ----
function casuale(seme) {
  let a = seme >>> 0;
  return () => { a = (a + 0x6D2B79F5) >>> 0; let t = a; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
}

// ---- trasformata di Fourier (radice 2, sul posto) di un vettore complesso ----
function fft1(re, im, n, inversa) {
  for (let i = 1, j = 0; i < n; i++) {
    let bit = n >> 1;
    for (; j & bit; bit >>= 1) j ^= bit;
    j ^= bit;
    if (i < j) { let t = re[i]; re[i] = re[j]; re[j] = t; t = im[i]; im[i] = im[j]; im[j] = t; }
  }
  for (let len = 2; len <= n; len <<= 1) {
    const ang = (inversa ? 2 : -2) * Math.PI / len, wr = Math.cos(ang), wi = Math.sin(ang);
    for (let i = 0; i < n; i += len) {
      let cr = 1, ci = 0;
      for (let k = 0; k < len / 2; k++) {
        const a = i + k, b = a + len / 2;
        const xr = re[b] * cr - im[b] * ci, xi = re[b] * ci + im[b] * cr;
        re[b] = re[a] - xr; im[b] = im[a] - xi; re[a] += xr; im[a] += xi;
        const t = cr * wr - ci * wi; ci = cr * wi + ci * wr; cr = t;
      }
    }
  }
}
function fft2(re, im, n) {
  const r = new Float64Array(n), i = new Float64Array(n);
  for (let y = 0; y < n; y++) {
    for (let x = 0; x < n; x++) { r[x] = re[y * n + x]; i[x] = im[y * n + x]; }
    fft1(r, i, n, true);
    for (let x = 0; x < n; x++) { re[y * n + x] = r[x]; im[y * n + x] = i[x]; }
  }
  for (let x = 0; x < n; x++) {
    for (let y = 0; y < n; y++) { r[y] = re[y * n + x]; i[y] = im[y * n + x]; }
    fft1(r, i, n, true);
    for (let y = 0; y < n; y++) { re[y * n + x] = r[y]; im[y * n + x] = i[y]; }
  }
}

// Un pezzo di oceano largo `lato` metri, ripetibile: R e G le pendenze (x e z), B l'altezza, A il quadrato della
// pendenza (mezza somma dei quadrati di R e G, vedi sotto). Restituisce la texture e il fattore per decodificare le pendenze.
//
// (5/12) Perché il quadrato. Da lontano un pixel copre decine di onde: la mipmap fa la media delle pendenze, la
// media di onde che vanno su e giù è quasi zero e il mare diventa uno specchio liscio che riflette l'orizzonte netto.
// Ma le onde ci sono ancora: sono solo più piccole del pixel. La media dei quadrati (che la mipmap fa nello stesso
// modo, gratis, nella stessa lettura) meno il quadrato della media dice quanto mosso è il mare DENTRO il pixel: lo
// shader lo usa come ruvidità (riflesso del cielo sfumato, Fresnel medio, sole più largo). È il «LEAN mapping»
// (Olano e Baker 2010) ridotto a un numero solo, come nei mari dei giochi grandi.
function cuociOnde(n = 256, lato = 64, vento = 9, dirVento = [-0.6, 0.8]) {
  const g = 9.81, L = vento * vento / g, piccole = L / 600;
  const rnd = casuale(1942), gauss = () => Math.sqrt(-2 * Math.log(rnd() + 1e-9)) * Math.cos(2 * Math.PI * rnd());
  const N = n * n;
  const hr = new Float64Array(N), hi = new Float64Array(N);
  for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) {
    const kx = 2 * Math.PI * (x < n / 2 ? x : x - n) / lato, kz = 2 * Math.PI * (y < n / 2 ? y : y - n) / lato;
    const k2 = kx * kx + kz * kz;
    if (k2 < 1e-8) continue;
    const k = Math.sqrt(k2);
    let allineo = (kx * dirVento[0] + kz * dirVento[1]) / k;
    allineo = allineo < 0 ? allineo * 0.25 : allineo;        // le onde contro vento sono poche
    const phillips = Math.exp(-1 / (k2 * L * L)) / (k2 * k2) * allineo * allineo * Math.exp(-k2 * piccole * piccole);
    const a = Math.sqrt(phillips / 2);
    hr[y * n + x] = gauss() * a; hi[y * n + x] = gauss() * a;
  }
  // pendenze: derivata = i·k·H
  const sxr = new Float64Array(N), sxi = new Float64Array(N), szr = new Float64Array(N), szi = new Float64Array(N);
  for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) {
    const kx = 2 * Math.PI * (x < n / 2 ? x : x - n) / lato, kz = 2 * Math.PI * (y < n / 2 ? y : y - n) / lato, j = y * n + x;
    sxr[j] = -kx * hi[j]; sxi[j] = kx * hr[j]; szr[j] = -kz * hi[j]; szi[j] = kz * hr[j];
  }
  fft2(hr, hi, n); fft2(sxr, sxi, n); fft2(szr, szi, n);
  // le pendenze si salvano in unità di «scarto quadratico medio» (fino a 4 volte): lo shader poi decide quanto
  // è mosso il mare con un numero solo per scala
  let q2 = 0, h0 = Infinity, h1 = -Infinity;
  for (let j = 0; j < N; j++) {
    q2 += (sxr[j] * sxr[j] + szr[j] * szr[j]) / 2;
    h0 = Math.min(h0, hr[j]); h1 = Math.max(h1, hr[j]);
  }
  const rms = Math.sqrt(q2 / N), smax = 4 * rms;
  const taglia = s => Math.max(-1, Math.min(1, s / smax));
  const cod = c => Math.round((c * 0.5 + 0.5) * 255);
  const dati = new Uint8Array(N * 4);
  for (let j = 0; j < N; j++) {
    // il quadrato si fa sulle pendenze già tagliate a ±4 scarti, quelle che lo shader legge: così media dei quadrati
    // e quadrato della media stanno sulla stessa scala e la differenza non va mai sotto zero (a parte l'arrotondamento)
    const cx = taglia(sxr[j]), cz = taglia(szr[j]);
    dati[j * 4] = cod(cx);
    dati[j * 4 + 1] = cod(cz);
    dati[j * 4 + 2] = Math.round((hr[j] - h0) / (h1 - h0) * 255);
    dati[j * 4 + 3] = Math.round((cx * cx + cz * cz) / 2 * 255);
  }
  const t = new THREE.DataTexture(dati, n, n, THREE.RGBAFormat, THREE.UnsignedByteType);
  t.wrapS = t.wrapT = THREE.RepeatWrapping;
  t.magFilter = THREE.LinearFilter; t.minFilter = THREE.LinearMipmapLinearFilter; t.generateMipmaps = true;
  t.anisotropy = 4;
  t.needsUpdate = true;
  return { texture: t, pendenza: 4 };   // pendenze decodificate in unità di scarto quadratico medio
}

// Celle (rumore di Worley, F2 − F1), ripetibili: R per le caustiche e la schiuma, G un rumore morbido per variarle
// (16 grani per lato), B lo stesso rumore più largo (5 grani per lato): una lettura sola dà due scale.
function cuociCelle(n = 256, celle = 8) {
  const rnd = casuale(611);
  const punti = [];
  for (let j = 0; j < celle; j++) for (let i = 0; i < celle; i++) punti.push([(i + rnd()) / celle, (j + rnd()) / celle]);
  const morbido = [], largo = [];
  for (let k = 0; k < 16 * 16; k++) morbido.push(rnd());
  for (let k = 0; k < 5 * 5; k++) largo.push(rnd());
  // rumore morbido ripetibile con g grani per lato
  const soffice = (u, v, g, tab) => {
    const gx = u * g, gy = v * g, x0 = Math.floor(gx), y0 = Math.floor(gy), fx = gx - x0, fy = gy - y0;
    const m = (a, b) => tab[((b + g) % g) * g + (a + g) % g];
    const sx = fx * fx * (3 - 2 * fx), sy = fy * fy * (3 - 2 * fy);
    return (m(x0, y0) * (1 - sx) + m(x0 + 1, y0) * sx) * (1 - sy) + (m(x0, y0 + 1) * (1 - sx) + m(x0 + 1, y0 + 1) * sx) * sy;
  };
  const dati = new Uint8Array(n * n * 4);
  for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) {
    const u = x / n, v = y / n;
    let f1 = 9, f2 = 9;
    const ci = Math.floor(u * celle), cj = Math.floor(v * celle);
    for (let dj = -1; dj <= 1; dj++) for (let di = -1; di <= 1; di++) {
      const ii = (ci + di + celle) % celle, jj = (cj + dj + celle) % celle;
      const p = punti[jj * celle + ii];
      let dx = p[0] - u, dy = p[1] - v;
      dx -= Math.round(dx); dy -= Math.round(dy);
      const d = Math.sqrt(dx * dx + dy * dy) * celle;
      if (d < f1) { f2 = f1; f1 = d; } else if (d < f2) f2 = d;
    }
    const j = (y * n + x) * 4;
    dati[j] = Math.round(Math.min(1, f2 - f1) * 255);
    dati[j + 1] = Math.round(soffice(u, v, 16, morbido) * 255);
    dati[j + 2] = Math.round(soffice(u, v, 5, largo) * 255); dati[j + 3] = 255;
  }
  const t = new THREE.DataTexture(dati, n, n, THREE.RGBAFormat, THREE.UnsignedByteType);
  t.wrapS = t.wrapT = THREE.RepeatWrapping;
  t.magFilter = THREE.LinearFilter; t.minFilter = THREE.LinearMipmapLinearFilter; t.generateMipmaps = true;
  t.needsUpdate = true;
  return t;
}

// ---- rumore morbido solo per il disegno del fondale (la partita usa il suo, in sim/mondo.js) ----
function hashG(i, j, seme) {
  let h = Math.imul(i, 374761393) + Math.imul(j, 668265263) + Math.imul(seme, 1274126177);
  h = Math.imul(h ^ (h >>> 13), 1274126177);
  return ((h ^ (h >>> 16)) >>> 0) / 4294967296;
}
function rumoreG(x, z, seme) {
  const ix = Math.floor(x), iz = Math.floor(z), fx = x - ix, fz = z - iz;
  const sx = fx * fx * (3 - 2 * fx), sz = fz * fz * (3 - 2 * fz);
  const a = hashG(ix, iz, seme), b = hashG(ix + 1, iz, seme), c = hashG(ix, iz + 1, seme), d = hashG(ix + 1, iz + 1, seme);
  return a + (b - a) * sx + (c - a) * sz + (a - b - c + d) * sx * sz;
}
// due ottave, la seconda girata di 30°: le due griglie non si allineano e le forme non vengono squadrate
const fbmG = (x, z, seme) => rumoreG(x, z, seme) * 0.65 + rumoreG(x * 1.73 + z * 1.0, z * 1.73 - x * 1.0, seme + 7) * 0.35;
const liscioG = (a, b, v) => { const t = Math.max(0, Math.min(1, (v - a) / (b - a))); return t * t * (3 - 2 * t); };

// il riquadro del fondale: l'atollo e tutte le isole (anche quelle aggiunte dopo), con 1,5 km di margine
function riquadroFondale(mondo) {
  const A = mondo.atollo;
  // (16/12) senza barriera (teatro della giungla) il riquadro nasce dalle isole
  let x0 = A.assente ? Infinity : A.cx - A.r - 1300, x1 = A.assente ? -Infinity : A.cx + A.r + 1300;
  let z0 = A.assente ? Infinity : A.cz - A.r - 1300, z1 = A.assente ? -Infinity : A.cz + A.r + 1300;
  for (const i of mondo.isole) {
    x0 = Math.min(x0, i.box.x0 - 1500); x1 = Math.max(x1, i.box.x1 + 1500);
    z0 = Math.min(z0, i.box.z0 - 1500); z1 = Math.max(z1, i.box.z1 + 1500);
  }
  // anche i rilievi veri (Aogashima, il vulcano): attorno alla loro riva l'acqua bassa e chiara come per le altre
  for (const r of RILIEVI) {
    if (r.sfondo) continue;   // quelli di sfondo, fuori dall'area di volo, non allargano il riquadro (perderebbe dettaglio)
    x0 = Math.min(x0, r.wx0 - 600); x1 = Math.max(x1, r.wx1 + 600);
    z0 = Math.min(z0, r.wz0 - 600); z1 = Math.max(z1, r.wz1 + 600);
  }
  const lato = Math.max(x1 - x0, z1 - z0);
  return { x0: (x0 + x1 - lato) / 2, z0: (z0 + z1 - lato) / 2, lato, metri: 60 };
}

// la profondità del fondo della partita in (x, z), in metri (0 sulla terra)
const profondita = (mondo, x, z) => profDaQuota(quotaSuolo(mondo, x, z), x, z);
function profDaQuota(y, x, z) {
  let prof = Math.max(0, -y);
  // intorno ai rilievi veri la riva è quella disegnata (strumenti/cuoci-rilievi.mjs, punto 3): la base piatta dei
  // modelli, appena sotto il pelo dell'acqua, scende di 4 m e il fondo cala in fretta (isole vulcaniche, ripide).
  // Senza, intorno a Kauai e Ua Pou si vedeva un grande quadrato di acqua bassa e chiara.
  const yr = quotaRilievi(x, z);
  if (yr > -100 && yr >= y - 0.01) {
    const t = Math.max(0, Math.min(1, yr / 8));
    prof = Math.max(0, -(yr - 4 * (1 - t * t * (3 - 2 * t))) * 4);
  }
  return prof;
}

// R: la profondità (radice: più precisione dove l'acqua è bassa, laguna e barriera, meno nell'oceano);
// G: quanto corallo vivo c'è sul fondo (bruno scuro), il resto è sabbia; B: la risacca sulla barriera
function cuociFondale(mondo, f, n) {
  const dati = new Uint8Array(n * n * 4);
  const anello = { ...mondo, isole: [], piste: [] };   // il fondo della partita senza le isole: solo la barriera
  const A = mondo.atollo;
  const passo = f.lato / (n - 1);
  for (let j = 0; j < n; j++) {
    const z = f.z0 + j * passo;
    for (let i = 0; i < n; i++) {
      const x = f.x0 + i * passo, k = (j * n + i) * 4;
      const dx = x - A.cx, dz = z - A.cz, dist = Math.hypot(dx, dz) || 1, dr = dist - A.r;
      // quanto si deforma il disegno della barriera qui: pieno in laguna e sulla cresta, niente oltre 650 m fuori
      const w = 1 - liscioG(250, 650, dr);
      let prof, cor = 0, ris = 0;
      if (w <= 0) prof = profondita(mondo, x, z);
      else {
        // (2/12) le isole restano esattamente dove sono (la riva e la sabbia intorno sotto la terra disegnata), ma la
        // barriera intorno a loro si deforma come altrove. Prima la deformazione si spegneva a 250-750 m da ogni
        // isola e lì la barriera tornava un arco di cerchio perfetto, una striscia turchese dritta e netta proprio
        // vicino all'isola nemica. Ora si separano: la barriera da sola (il mondo senza isole né piste) si legge nel
        // punto spostato, l'isola nel punto vero, e vince il più alto. `isola` dice dove l'isola sta sopra la
        // barriera: lì niente corallo, teste o risacca nuovi (la riva resta chiara come prima)
        const hTutto = quotaSuolo(mondo, x, z), hAnello = quotaSuolo(anello, x, z);
        const isola = liscioG(0, 1.5, hTutto - hAnello), libero = w * (1 - isola);
        // lo spostamento: forme storte (due scale) e l'anello che entra ed esce fino a 190 m. Il rumore dell'anello
        // si legge lungo un cerchio, così torna uguale dopo un giro intero (niente scalino a ovest)
        const ux = dx / dist, uz = dz / dist;
        const wx = (fbmG(x / 1100, z / 1100, 21) - 0.5) * 340 + (rumoreG(x / 380, z / 380, 23) - 0.5) * 120;
        const wz = (fbmG(x / 1100, z / 1100, 22) - 0.5) * 340 + (rumoreG(x / 380, z / 380, 24) - 0.5) * 120;
        const radiale = (rumoreG(ux * 3 + 50, uz * 3 + 50, 25) - 0.5) * 300 + (rumoreG(ux * 9 + 80, uz * 9 + 80, 26) - 0.5) * 90;
        const sx = x + (wx + ux * radiale) * w, sz = z + (wz + uz * radiale) * w;
        // l'isola conta solo dove sta sopra la barriera: altrove scende di 400 m e non vince mai (senza scalini)
        prof = profDaQuota(Math.max(quotaSuolo(anello, sx, sz), hTutto - 400 * (1 - isola)), x, z);
        const drw = Math.hypot(sx - A.cx, sz - A.cz) - A.r;
        // teste di corallo piccole (40-150 m) sparse in laguna, oltre a quelle grandi della partita
        if (drw < -300) {
          const kk = fbmG((sx * 0.8 + sz * 0.6) / 105, (sz * 0.8 - sx * 0.6) / 105, 27);
          const testa = 9.5 - liscioG(0.62, 0.8, kk) * 7.2;
          if (testa < prof) prof += (testa - prof) * liscioG(-300, -500, drw) * libero;
        }
        // corallo vivo dove il fondo è alto: sulle teste e sulla cresta; sabbia nelle buche
        cor = liscioG(4.5, 1.8, prof) * libero * (drw < -150 ? 0.75 : 0.45);
        // risacca: sul bordo esterno della cresta, dove l'acqua è bassa (nei varchi più fondi no); più forte dal lato
        // da cui arrivano le onde degli alisei (nord-est: x positivo, z negativo)
        if (drw > -90 && drw < 70 && prof < 1.6) {
          const esposto = ux * 0.6 - uz * 0.8;
          ris = liscioG(-90, -25, drw) * (1 - liscioG(25, 70, drw)) * liscioG(1.6, 0.6, prof) * (0.5 + 0.5 * liscioG(-0.6, 0.8, esposto)) * libero;
        }
      }
      dati[k] = Math.round(Math.sqrt(Math.min(1, prof / f.metri)) * 255);
      dati[k + 1] = Math.round(cor * 255);
      dati[k + 2] = Math.round(ris * 255);
      dati[k + 3] = 255;
    }
  }
  const t = new THREE.DataTexture(dati, n, n, THREE.RGBAFormat, THREE.UnsignedByteType);
  // con le mipmap: da lontano si legge la media della zona, non un punto a caso che cambia a ogni movimento
  t.magFilter = THREE.LinearFilter; t.minFilter = THREE.LinearMipmapLinearFilter; t.generateMipmaps = true;
  t.wrapS = t.wrapT = THREE.ClampToEdgeWrapping;
  t.needsUpdate = true;
  return t;
}

// ---- il fondale intorno alle isole lontane (3/12, Davide: «acqua bassa attorno alle isole lontane») ----
// Fuori dal riquadro del fondale il mare era oceano aperto, blu scuro fino alla riva: le isole vere (Kauai, Oahu, Ua Pou,
// il vulcano…) stavano in acqua profonda con un bordo netto, mentre le isole vicine hanno la loro piattaforma turchese.
// Qui si cuoce una seconda texture, più grande e meno fitta, che copre tutti i rilievi: dalla riva (dove la quota letta
// da quotaRilievi passa lo zero, la stessa della terra disegnata) si misura la distanza e da quella si ricava la
// profondità, come le isole vere dell'oceano: una piattaforma bassa e chiara (circa 300 m, 0,3-3 m), poi un pendio fino
// al blu. La larghezza cambia lungo la costa (chiazze di rumore), così l'anello non è una fascia uguale tutto intorno, e
// qua e là spuntano teste di corallo. R: profondità (radice, come il fondale), G: corallo. Il mare prende il più basso
// dei due fondali (il fondale vicino sotto le isole in codice resta com'è).
const LARGHEZZA_PIATTAFORMA = 2400;   // oltre questa distanza dalla riva (metri) il fondo è già profondo
// quanto è larga la piattaforma di ogni isola rispetto alla media: i vulcani ripidi (Aogashima, il vulcano) poco, le isole
// più basse e antiche (Kauai, Oahu) e quella piccola e verde molto
const PIATTAFORMA = { aogashima: 0.7, vulcano: 0.8, uapou: 1, kauai: 1.15, oahu: 1.15, verde: 1.15 };
function riquadroLontano() {
  let x0 = Infinity, x1 = -Infinity, z0 = Infinity, z1 = -Infinity;
  for (const r of RILIEVI) {
    x0 = Math.min(x0, r.wx0 - LARGHEZZA_PIATTAFORMA); x1 = Math.max(x1, r.wx1 + LARGHEZZA_PIATTAFORMA);
    z0 = Math.min(z0, r.wz0 - LARGHEZZA_PIATTAFORMA); z1 = Math.max(z1, r.wz1 + LARGHEZZA_PIATTAFORMA);
  }
  const lato = Math.max(x1 - x0, z1 - z0);
  return { x0: (x0 + x1 - lato) / 2, z0: (z0 + z1 - lato) / 2, lato };
}

function cuociFondaleLontano(f, n, metri) {
  const dati = new Uint8Array(n * n * 2);
  for (let k = 0; k < n * n; k++) dati[k * 2] = 255;   // profondo dappertutto, tranne intorno alle isole
  const passo = f.lato / (n - 1);
  const D1 = 1, D2 = Math.SQRT2;
  for (const r of RILIEVI) {
    // la finestra di texel intorno all'isola (il suo rettangolo più la piattaforma)
    const i0 = Math.max(0, Math.floor((r.wx0 - LARGHEZZA_PIATTAFORMA - f.x0) / passo)), i1 = Math.min(n - 1, Math.ceil((r.wx1 + LARGHEZZA_PIATTAFORMA - f.x0) / passo));
    const j0 = Math.max(0, Math.floor((r.wz0 - LARGHEZZA_PIATTAFORMA - f.z0) / passo)), j1 = Math.min(n - 1, Math.ceil((r.wz1 + LARGHEZZA_PIATTAFORMA - f.z0) / passo));
    const w = i1 - i0 + 1, h = j1 - j0 + 1;
    // distanza dalla terra emersa in texel (due passate, come le mappe di distanza dei motori di terreni)
    const dist = new Float32Array(w * h).fill(1e9);
    for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) {
      if (quotaRilievi(f.x0 + (i0 + i) * passo, f.z0 + (j0 + j) * passo) > 0) dist[j * w + i] = 0;
    }
    for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) {
      const k = j * w + i; let d = dist[k];
      if (i > 0) d = Math.min(d, dist[k - 1] + D1);
      if (j > 0) { d = Math.min(d, dist[k - w] + D1); if (i > 0) d = Math.min(d, dist[k - w - 1] + D2); if (i < w - 1) d = Math.min(d, dist[k - w + 1] + D2); }
      dist[k] = d;
    }
    for (let j = h - 1; j >= 0; j--) for (let i = w - 1; i >= 0; i--) {
      const k = j * w + i; let d = dist[k];
      if (i < w - 1) d = Math.min(d, dist[k + 1] + D1);
      if (j < h - 1) { d = Math.min(d, dist[k + w] + D1); if (i < w - 1) d = Math.min(d, dist[k + w + 1] + D2); if (i > 0) d = Math.min(d, dist[k + w - 1] + D2); }
      dist[k] = d;
    }
    for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) {
      const dm = dist[j * w + i] * passo;
      if (dm <= 0 || dm > LARGHEZZA_PIATTAFORMA) continue;
      const x = f.x0 + (i0 + i) * passo, z = f.z0 + (j0 + j) * passo, k = ((j0 + j) * n + i0 + i) * 2;
      // la larghezza della piattaforma varia lungo la costa (0,55 - 1,3 volte): baie con acqua bassa larga e capi ripidi
      const largo = (0.55 + 0.75 * liscioG(0.25, 0.75, fbmG(x / 1900 + r.x * 0.0007, z / 1900 + r.z * 0.0007, 31))) * (PIATTAFORMA[r.nome] || 1);
      const dd = dm / largo;
      // piattaforma bassa (0,3 → 3,5 m a 560 m), poi il pendio verso il blu, poi il fondo vero. Da 6-8 km, a bassa quota,
      // la fascia si vede di taglio (si accorcia di dieci volte): per leggersi come anello deve essere larga mezzo chilometro
      let prof = 0.3 + 3.2 * liscioG(0, 560, dd) + 12 * liscioG(450, 1100, dd) + 45 * liscioG(950, 1650, dd);
      // sulla piattaforma: dossi e teste di corallo (50-250 m), così il fondo non è un piano che sale uguale
      const dosso = fbmG(x / 120, z / 120, 33);
      if (prof < 9) prof *= 0.7 + 0.6 * dosso;
      const cor = liscioG(4.5, 1.6, prof) * liscioG(40, 140, dm) * 0.7;
      const rr = Math.round(Math.sqrt(Math.min(1, prof / metri)) * 255);
      if (rr < dati[k]) { dati[k] = rr; dati[k + 1] = Math.round(cor * 255); }
    }
  }
  const t = new THREE.DataTexture(dati, n, n, THREE.RGFormat, THREE.UnsignedByteType);
  t.magFilter = THREE.LinearFilter; t.minFilter = THREE.LinearMipmapLinearFilter; t.generateMipmaps = true;
  t.wrapS = t.wrapT = THREE.ClampToEdgeWrapping;
  t.needsUpdate = true;
  return t;
}

// colori: { zenit, cielo, foschia, oceano, sabbia, sole }; soleDir: verso il sole; glslNebbia: la foschia (atmFoschia)
export function creaMare(mondo, q, comuni, colori, soleDir, glslNebbia) {
  const f = riquadroFondale(mondo);
  const fl = riquadroLontano();
  const onde = cuociOnde();
  const scorri = new THREE.Vector4(), scorri2 = new THREE.Vector4();
  const nessunaOmbra = new THREE.DataTexture(new Uint8Array(1), 1, 1, THREE.RedFormat); nessunaOmbra.needsUpdate = true;
  const mat = new THREE.ShaderMaterial({
    uniforms: {
      ...comuni,
      fondale: { value: cuociFondale(mondo, f, q.fondale) },
      riquadro: { value: new THREE.Vector4(f.x0, f.z0, f.lato, f.metri) },
      lontano: { value: cuociFondaleLontano(fl, q.fondale >= 768 ? 1024 : 768, f.metri) },
      riquadroL: { value: new THREE.Vector3(fl.x0, fl.z0, fl.lato) },
      atollo: { value: new THREE.Vector3(mondo.atollo.cx, mondo.atollo.cz, mondo.atollo.r) },
      onde: { value: onde.texture }, pendenza: { value: onde.pendenza },
      celle: { value: cuociCelle() },
      // (16/12, fase E) l'ombra delle nuvole sul mare: vuota finché non arrivano le nuvole vere (userData.ombre)
      ombre: { value: nessunaOmbra }, riquadroO: { value: new THREE.Vector3(0, 0, 1) },
      scorri: { value: scorri }, scorri2: { value: scorri2 }, ora: { value: 0 }, tempesta: { value: 0 },
      colProfondo: { value: new THREE.Color(colori.oceano) }, colSabbia: { value: new THREE.Color(colori.sabbia) },
      zenit: { value: new THREE.Color(colori.zenit) }, cielo: { value: new THREE.Color(colori.cielo) }, orizzonte: { value: new THREE.Color(colori.foschia) },
      soleDir: { value: soleDir }, soleCol: { value: new THREE.Color(colori.sole) },
    },
    vertexShader: `
      // (16/12) onde vere: i vertici si alzano e si abbassano con le stesse due onde lunghe del disegno (fase uguale, direzione e passo
      // uguali); l'ampiezza cresce con la tempesta (livello del mare della simulazione compreso), sparisce con la distanza (la maglia è
      // fitta solo vicino alla camera) e nei bassi fondali (laguna, riva), dove l'acqua resta piatta
      uniform sampler2D fondale; uniform vec4 riquadro; uniform float ora, tempesta;
      varying vec3 vMondo;
      void main() {
        vec4 w = modelMatrix * vec4(position, 1.0);
        float d = length(w.xz - cameraPosition.xz);
        vec2 uvF = (w.xz - riquadro.xy) / riquadro.z;
        float prof = 1000.0;
        if (uvF.x >= 0.0 && uvF.y >= 0.0 && uvF.x <= 1.0 && uvF.y <= 1.0) { float r = texture2D(fondale, uvF).r; prof = r * r * riquadro.w; }
        float a1 = (0.25 + 1.7 * tempesta) * (1.0 - smoothstep(400.0, 1000.0, d));
        float a2 = (0.1 + 0.7 * tempesta) * (1.0 - smoothstep(100.0, 350.0, d));
        float f1 = dot(w.xz, vec2(-0.6, 0.8)) * 0.0475 - ora * 0.68, f2 = dot(w.xz, vec2(-0.83, 0.56)) * 0.071 - ora * 0.83;
        w.y += (a1 * sin(f1) + a2 * sin(f2)) * smoothstep(2.0, 22.0, prof);
        vMondo = w.xyz;
        gl_Position = projectionMatrix * viewMatrix * w;
      }`,
    fragmentShader: `
      precision highp float;
      uniform sampler2D fondale, onde, celle, lontano, ombre; uniform vec3 riquadroO; uniform vec4 riquadro, scorri, scorri2; uniform vec3 atollo, riquadroL; uniform float pendenza, ora, tempesta;
      uniform vec3 colProfondo, colSabbia, zenit, cielo, orizzonte, soleDir, soleCol;
      varying vec3 vMondo;
      ${glslNebbia}

      // il cielo riflesso: lo stesso gradiente dello sfondo, col bagliore intorno al sole. (5/12) sr = quanto si sparpaglia
      // il riflesso dentro il pixel (scarto dell'altezza del raggio riflesso, onde più piccole del pixel): il gradiente e
      // il bagliore si allargano di altrettanto, la luce del bagliore resta la stessa. Con sr = 0 è il cielo di prima.
      vec3 cieloIn(vec3 d, float sr) {
        // (d.y arriva già ripiegato sopra l'orizzonte. Spostare anche la media verso l'alto, come vorrebbe il
        // ripiegamento, nelle foto faceva il mare lontano più blu e più scuro dell'orizzonte di prima: tolto.)
        float h = d.y;
        vec3 c = mix(orizzonte, cielo, smoothstep(-sr, 0.18 + sr, h));
        c = mix(c, zenit, smoothstep(0.15 - sr, 0.9 + sr, h));
        float s = max(dot(d, soleDir), 0.0);
        float e1 = 6.0 / (1.0 + 6.0 * sr * sr), e2 = 90.0 / (1.0 + 90.0 * sr * sr);
        return min(c + soleCol * (pow(s, e1) * ${ALONE_SOLE.largo.toFixed(2)} * e1 / 6.0 + pow(s, e2) * ${ALONE_SOLE.stretto.toFixed(2)} * e2 / 90.0), vec3(${TETTO_ALONE}));
      }
      // pendenze del pezzo di oceano (x, z), altezza e media del quadrato della pendenza, a una scala
      vec4 strato(vec2 uv) { vec4 t = texture2D(onde, uv); return vec4((t.rg * 2.0 - 1.0) * pendenza, t.b, t.a * 2.0 * pendenza * pendenza); }
      // quanto mosso resta dentro il pixel (in «scarti quadratici» della tessera): media dei quadrati meno quadrato della
      // media. kk lo accende solo dove la mipmap media davvero più punti: vicino, tra un punto e l'altro della tessera,
      // la differenza è solo interpolazione e lì il mare deve restare quello di prima.
      float dentroPixel(vec4 s, float kk) { return kk * max(s.w - dot(s.xy, s.xy), 0.0); }
      // (4/12) Letture dentro un «if». La scheda sceglie la mipmap guardando i 4 pixel vicini: le coordinate si calcolano
      // sempre FUORI dall'«if» (così i vicini le hanno), e sul bordo di ogni «if» quello che si legge pesa zero (onde
      // spente, caustiche spente, fondale = oceano aperto). Dire la mipmap a mano (textureGrad) nella prova costava 3 volte
      // tanto tutto il mare, e il risultato era lo stesso.

      void main() {
        vec2 p = vMondo.xz;
        float dist = length(cameraPosition - vMondo);
        vec3 v = (cameraPosition - vMondo) / dist;
        // (4/12) Il mare copre quasi tutto lo schermo: sul telefono è il disegno che costa di più. Quello che da qui non si
        // vede non si legge proprio (gli «if» qui sotto: fondali fuori dal loro riquadro, onde piccole lontane, onde
        // grandi vicine, caustiche al largo). Il risparmio paga la seconda lettura della tessera da 150 m (più sotto):
        // misurato, il mare costa come prima (banco solo-mare in mareAlto, mareBasso, laguna).
        vec2 uvF = (p - riquadro.xy) / riquadro.z;
        // r: profondità (radice), g: corallo, b: risacca (vedi cuociFondale); fuori dal riquadro oceano aperto
        vec4 fT = vec4(1.0, 0.0, 0.0, 1.0);
        if (uvF.x >= 0.0 && uvF.y >= 0.0 && uvF.x <= 1.0 && uvF.y <= 1.0) fT = texture2D(fondale, uvF);
        // il fondale intorno alle isole lontane (seconda texture, vedi cuociFondaleLontano): vale il più basso dei due;
        // le due profondità sono nella stessa scala (radice dei metri / riquadro.w), il minimo si fa sui codici
        vec2 uvL = (p - riquadroL.xy) / riquadroL.z;
        vec2 lon = vec2(1.0, 0.0);
        if (uvL.x >= 0.0 && uvL.y >= 0.0 && uvL.x <= 1.0 && uvL.y <= 1.0) lon = texture2D(lontano, uvL).rg;
        fT.r = min(fT.r, lon.r); fT.g = max(fT.g, lon.g);
        float prof = fT.r * fT.r * riquadro.w;
        // i bordi delle chiazze: il fondale cotto ha un punto ogni 14-29 m e da solo fa macchie morbide; un rumore fine
        // (16 e 52 m, una lettura) sposta il fondo di ±0,8 m dove è basso, e i bordi diventano frastagliati come il
        // corallo vero. Sulla riva (meno di 0,6 m) niente: la spiaggia resta dov'è.
        vec2 fine = texture2D(celle, mat2(0.6, -0.8, 0.8, 0.6) * p / 260.0 + 0.53).gb;
        float fineF = fine.x * 0.45 + fine.y * 0.55;
        prof = max(0.0, prof + (fineF - 0.5) * 1.6 * smoothstep(0.6, 2.5, prof) * (1.0 - smoothstep(9.0, 16.0, prof)));

        // ---- onde: tre letture dello stesso pezzo di oceano, a scale e direzioni diverse, che scorrono ----
        // (il pezzo è largo 64 «metri di disegno»: qui diventa 150 m, 61 m e 23 m; da lontano una quarta a 530 m
        // prende il posto delle piccole, così la tessera di 150 m non si ripete a righe fino all'orizzonte)
        // il mare non è uguale dappertutto (una lettura, due scale): chiazze di vento più calme e lucide (circa 1 km)
        // e le onde lunghe che arrivano a serie (circa 330 m), non righe infinite tutte uguali
        vec2 macro = texture2D(celle, mat2(0.8, 0.6, -0.6, 0.8) * p / 5200.0 + vec2(0.31, 0.77)).gb;
        float calma = smoothstep(0.3, 0.72, macro.y), serie = smoothstep(0.25, 0.75, macro.x);
        // (4/12) La tessera da 150 m è l'onda che si vede di più: da alto si vedeva ripetuta, una griglia regolare di
        // creste bianche ogni 150 m («10.000 blocchi uno dopo l'altro», Davide). Ora sono due letture della stessa
        // tessera, la seconda spostata e girata di 23°, mescolate a chiazze di qualche centinaio di metri (macro). Il mescolamento
        // tiene la stessa «forza» del mare (varianza: le pendenze di un mare vero sono gaussiane, e due mari a metà
        // sommati senza correzione sarebbero più piatti, a macchie): così non si vede dove passa da una all'altra, e la
        // griglia non c'è più. Come la «tessitura stocastica» dei terreni dei giochi, ma con due letture invece di tre.
        // (5/12) Quanto terreno copre un pixel, in metri (il lato lungo: radente all'orizzonte un pixel è lungo decine
        // di metri). Decide quali onde il pixel può ancora disegnare e quali sono ormai più piccole di lui.
        vec2 dpx = dFdx(p), dpy = dFdy(p);
        float impronta = sqrt(max(dot(dpx, dpx), dot(dpy, dpy)));
        float wA = smoothstep(0.2, 0.8, macro.x * 0.6 + macro.y * 0.4);
        vec4 a1 = strato(p / 150.0 + scorri.xy);
        vec4 a2 = strato(mat2(0.92, -0.39, 0.39, 0.92) * p / 150.0 + scorri.xy + vec2(0.37, 0.61));
        float nA = inversesqrt((1.0 - wA) * (1.0 - wA) + wA * wA);
        vec3 a = vec3((a1.xy * (1.0 - wA) + (mat2(0.92, 0.39, -0.39, 0.92) * a2.xy) * wA) * nA,
                      ((a1.z - 0.5) * (1.0 - wA) + (a2.z - 0.5) * wA) * nA + 0.5);
        vec4 b = strato(mat2(0.8, -0.6, 0.6, 0.8) * p / 61.0 + scorri.zw);
        float lontano = smoothstep(600.0, 4500.0, dist), lontano2 = smoothstep(1200.0, 5000.0, dist);
        // le onde piccole da lontano non si leggono (pesano zero), la grande da vicino nemmeno. (5/12) Le piccole (23 m)
        // si spengono anche quando il pixel copre più di 4 punti della loro tessera: lì la mipmap le ha già ridotte a
        // quasi niente, e quello che resta passa nella ruvidità qui sotto. Radenti al mare si risparmia la lettura
        // quasi su tutto lo schermo. Da vicino (sotto i 600 m e con un pixel più piccolo di 36 cm) non cambia niente.
        float wC = (1.0 - lontano) * (1.0 - smoothstep(0.36, 1.4, impronta));
        // quando non si legge vale la sua media: pendenza zero, altezza a metà, quadrato della pendenza 2
        vec4 c3 = vec4(0.0, 0.0, 0.5, 2.0), d4 = vec4(0.0, 0.0, 0.5, 2.0);
        vec2 uvC = mat2(0.28, 0.96, -0.96, 0.28) * p / 23.0 + scorri2.xy, uvD = mat2(-0.53, 0.85, -0.85, -0.53) * p / 530.0 + scorri.wx;
        if (wC > 0.0) c3 = strato(uvC);
        if (lontano2 > 0.0) d4 = strato(uvD);
        // quanto è mosso: pendenza media di ogni scala (il mare vero con 9 m/s di vento sta intorno a 0,15-0,2 in
        // tutto, ma le increspature più piccole da quassù non si vedono); da lontano le onde corte si spengono
        float fA = 0.075 * (1.0 - 0.45 * lontano2), fD = 0.06 * lontano2;
        vec2 g = a.xy * fA + (mat2(0.8, 0.6, -0.6, 0.8) * b.xy) * 0.06
               + (mat2(0.28, -0.96, 0.96, 0.28) * c3.xy) * 0.05 * wC
               + (mat2(-0.53, -0.85, 0.85, -0.53) * d4.xy) * fD;
        // ---- (5/12) le onde più piccole del pixel: non si disegnano, ma rendono il mare ruvido ----
        // s2 = media del quadrato della pendenza che il pixel non mostra (somma sulle scale, ognuna col suo peso).
        // Ogni scala si accende quando il pixel copre da 1 a 3 punti della sua tessera (150 m, 61 m, 23 m, 530 m su 256
        // punti). Le piccole spente (wC) portano qui tutto quello che tolgono al disegno.
        float s2 = fA * fA * dentroPixel(a1, smoothstep(1.0, 3.0, impronta * 1.707)) * (1.0 - wA) * (1.0 - wA) * nA * nA
                 + fA * fA * dentroPixel(a2, smoothstep(1.0, 3.0, impronta * 1.707)) * wA * wA * nA * nA
                 + 0.0036 * dentroPixel(b, smoothstep(1.0, 3.0, impronta * 4.197))
                 + 0.0025 * (dentroPixel(c3, smoothstep(1.0, 3.0, impronta * 11.13)) + (1.0 - wC * wC) * dot(c3.xy, c3.xy))
                 + fD * fD * dentroPixel(d4, smoothstep(1.0, 3.0, impronta * 0.483));
        float forza = mix(1.15, 0.6, calma * (1.0 - 0.6 * tempesta)) * (1.0 + 0.5 * tempesta);   // (16/12) col temporale il mare è più mosso, quasi dappertutto
        g *= forza; s2 *= forza * forza;
        // mare lungo che viene dagli alisei (da nord-est verso sud-ovest), due onde larghe, a serie. (4/12) Le creste non
        // sono più righe dritte all'infinito: la fase si piega di qualche lunghezza d'onda sulle chiazze grandi.
        // (5/12) Sono onde calcolate, non lette da una texture: nessuna mipmap le media. Radenti, a 1,5-3 km un pixel è
        // lungo quanto l'onda (132 m e 88 m) e le creste diventavano un seghettato che scorre. Si spengono quando il pixel
        // supera un sesto della lunghezza d'onda e la loro pendenza passa nella ruvidità.
        float fase1 = dot(p, vec2(-0.6, 0.8)) * 0.0475 - ora * 0.68 + macro.y * 9.0, fase2 = dot(p, vec2(-0.83, 0.56)) * 0.071 - ora * 0.83 + macro.x * 4.0;
        float lunga = mix(0.2, 1.3, serie) * (1.0 - smoothstep(800.0, 3000.0, dist));
        float w1 = 1.0 - smoothstep(20.0, 60.0, impronta), w2 = 1.0 - smoothstep(13.0, 40.0, impronta);
        g += (vec2(-0.6, 0.8) * cos(fase1) * 0.035 * w1 + vec2(-0.83, 0.56) * cos(fase2) * 0.022 * w2) * lunga * (1.0 + 0.9 * tempesta);
        s2 += 0.5 * lunga * lunga * (0.035 * 0.035 * (1.0 - w1 * w1) + 0.022 * 0.022 * (1.0 - w2 * w2));
        // in laguna e sul basso l'acqua è più calma
        float basso = mix(0.3, 1.0, smoothstep(1.5, 20.0, prof));
        g *= basso; s2 *= basso * basso;
        vec3 n = normalize(vec3(-g.x, 1.0, -g.y));
        float altezza = a.z * 0.55 + b.z * 0.3 + mix(0.5, c3.z, wC) * 0.15 + cos(fase1) * 0.1 * w1;

        // ---- riflesso del cielo secondo Fresnel (acqua: 2% guardando giù) ----
        // (5/12) Con le onde più piccole del pixel (s2) il Fresnel è quello MEDIO sulle loro pendenze (Bruneton, Neyret
        // e Holzschuch 2010): radente all'orizzonte un mare mosso riflette meno di uno specchio, e soprattutto non salta
        // da 0,2 a 0,9 tra un pixel e il vicino per una piccola differenza della normale, che era il seghettato del mare
        // lontano. sv = scarto della pendenza lungo lo sguardo. Con s2 = 0 (vicino all'aereo) è la formula di prima.
        // Il 22,7 dell'articolo qui è 4: tarato sulle foto prima/dopo dalla stessa camera. Con 22,7 il mare lontano
        // veniva 10-18 livelli più scuro di prima, con 8 restava una fascia grigia sotto l'orizzonte (5-10 livelli).
        // Il seghettato non dipende da questo numero (lo toglie la pendenza filtrata): decide solo quanto è chiaro.
        vec3 rif = reflect(-v, n);
        rif.y = abs(rif.y);
        float nv = max(dot(n, v), 0.0);
        float sv = sqrt(0.5 * s2);
        float fres = 0.02 + 0.98 * pow(1.0 - nv, 5.0 * exp(-2.69 * sv)) / (1.0 + 4.0 * sv * sqrt(sv));
        // il raggio riflesso gira del doppio della normale: il suo scarto in altezza è 2 sv
        vec3 riflesso = cieloIn(rif, 2.0 * sv);

        // ---- l'acqua vista dentro: luce che torna dal fondo e luce diffusa dall'acqua stessa ----
        // ogni metro d'acqua toglie più rosso che verde e più verde che blu (Jerlov, acque oceaniche limpide)
        vec3 assorbe = vec3(0.34, 0.052, 0.032);
        float cammino = prof * (1.0 + 0.5 / max(nv, 0.3)) + 0.8 * smoothstep(0.0, 0.4, prof);   // anche un velo d'acqua si vede
        vec3 passa = exp(-assorbe * cammino);
        // il fondo: sabbia corallina illuminata dal sole, con le caustiche che si muovono
        float luceSole = max(soleDir.y, 0.0) * 0.9 + 0.6;          // come la sabbia asciutta al sole (sole + cielo)
        float caustiche = 0.0;
        float forzaC = smoothstep(0.3, 2.0, prof) * (1.0 - smoothstep(9.0, 22.0, prof)) * (1.0 - smoothstep(300.0, 2500.0, dist));
        vec2 uc = p / 13.0 + g * 1.8;
        vec2 uc1 = uc + scorri2.zw, uc2 = uc * 0.83 - scorri2.zw * 1.3 + 0.37;
        if (forzaC > 0.0) {
          float k1 = texture2D(celle, uc1).r, k2 = texture2D(celle, uc2).r;
          caustiche = pow(1.0 - min(k1, k2), 7.0) * 0.8 * forzaC;
        }
        float chiazze = texture2D(celle, p / 340.0).g;
        vec3 sabbia = colSabbia * mix(0.8, 1.0, chiazze);           // sabbia bagnata, lo stesso colore della riva
        // il corallo vivo: bruno caldo, a teste con la sabbia in mezzo (il rumore fine le separa). Non troppo scuro:
        // sopra c'è l'acqua bassa e il turchese della laguna deve restare
        float corallo = fT.g * smoothstep(0.4, 0.7, fineF + fT.g * 0.2);
        sabbia = mix(sabbia, colSabbia * vec3(0.5, 0.47, 0.36), corallo * 0.7);
        vec3 fondo = sabbia * luceSole * (1.0 + caustiche * (1.0 - corallo * 0.6));
        // luce diffusa dall'acqua: blu al largo, un po' più chiara sulle creste illuminate
        vec3 diffusa = colProfondo * (0.75 + 0.25 * max(dot(n, soleDir), 0.0)) + vec3(0.0, 0.05, 0.06) * smoothstep(0.55, 0.95, altezza) * max(soleDir.y, 0.0);
        // (16/12) controsole la luce passa attraverso le creste: un verde acqua che si accende solo lì
        float controsole = max(dot(normalize(-v.xz + 1e-5), normalize(soleDir.xz + 1e-5)), 0.0);
        diffusa += vec3(0.0, 0.085, 0.075) * controsole * controsole * controsole * smoothstep(0.45, 0.85, altezza) * (1.0 - lontano);
        vec3 dentro = fondo * passa + diffusa * (1.0 - passa);
        // (16/12) l'ombra delle nuvole: dal punto del mare si risale verso il sole fino alla quota dei cumuli (500 m).
        // Spegne la luce dentro l'acqua e il riflesso del sole, non quello del cielo; col sole coperto sparisce
        vec2 uvO = (p + soleDir.xz * (500.0 / max(soleDir.y, 0.25)) - riquadroO.xy) / riquadroO.z + 0.5;
        float ombra = texture2D(ombre, uvO).r * smoothstep(0.15, 0.7, soleCol.g);
        dentro *= 1.0 - 0.42 * ombra;

        vec3 col = mix(dentro, riflesso * (1.0 - 0.1 * ombra), fres);
        // (5/12) Sull'orizzonte: le ultime file di pixel coprono chilometri di mare ciascuna. Lì il mare si guarda
        // come uno specchio liscio che riflette la foschia (il colore che aveva prima, in media), calcolato solo dalla
        // direzione dello sguardo: nessuna onda, quindi niente seghettato e niente riga scura contro il cielo. Conta
        // solo quando lo sguardo è a meno di 2° sotto l'orizzonte e pesa metà a 1°: a 60 m di quota comincia a 1,7 km
        // e pesa metà a 3,4 km, a 30 m comincia a 860 m, a 300 m a 8,6 km. Lì un pixel copre già decine di metri.
        float verso = 1.0 - smoothstep(0.0, 0.035, v.y);
        if (verso > 0.0) {
          vec3 specchio = mix(dentro, cieloIn(vec3(-v.x, v.y, -v.z), 0.0), 0.02 + 0.98 * pow(1.0 - v.y, 5.0));
          col = mix(col, specchio, verso);
        }

        // ---- il sole sull'acqua: stretto da vicino, largo e tremolante da lontano ----
        vec3 mezzo = normalize(soleDir + v);
        // quanto cambia la normale da un pixel all'altro: se cambia molto, un riflesso stretto accenderebbe pixel
        // sparsi che a ogni movimento si spengono e si riaccendono. Si allarga (Toksvig) e resta fermo.
        // (5/12) Più le onde più piccole del pixel (s2): una macchia di sole larga quanto il mare mosso che il pixel copre
        // (per Blinn-Phong, 1/esponente cresce di metà della varianza della pendenza).
        vec2 dg = fwidth(g);
        float lucido = mix(900.0, 70.0, lontano);
        lucido = lucido / (1.0 + lucido * (dot(dg, dg) * 3.0 + s2 * 0.5));
        col += soleCol * pow(max(dot(n, mezzo), 0.0), lucido) * (lucido + 8.0) / 25.0 * fres * (1.0 - ombra);
        // (16/12) da vicino il sole si rompe in scintille sulle increspature: una lettura, solo dove si vedono
        float vicino = 1.0 - smoothstep(150.0, 1400.0, dist);
        float fascio = pow(max(dot(n, mezzo), 0.0), 40.0) * vicino * (1.0 - ombra);
        vec2 uvS = p / 11.0 + scorri2.zw * 3.0;
        float scintille = smoothstep(0.72, 0.95, texture2D(celle, uvS).r);
        col += soleCol * scintille * fascio * 0.9;

        // ---- la risacca sulla barriera: cotta nel fondale (bordo esterno della cresta, più forte da nord-est). Le onde
        // rompono a righe che entrano verso la laguna (una ogni 57 m, ogni 9 secondi circa), la schiuma è un pizzo che
        // scorre; da lontano resta una riga bianca piena (il pizzo darebbe pixel che tremolano) ----
        if (fT.b > 0.004) {
          float drs = length(p - atollo.xy) - atollo.z;
          float rompe = 0.5 + 0.5 * sin(drs * 0.11 + ora * 0.7);
          // le celle storte dal rumore fine (già letto): dritte facevano una rete a nido d'ape
          float pizzo = texture2D(celle, p / 31.0 + scorri.xy * 5.0 + (fine - 0.5) * 0.35).r;
          // (16/12) la risacca si rompe a tratti lungo la barriera: piena tutto intorno sembrava una strada bianca
          float tratti = 0.12 + 0.88 * smoothstep(0.36, 0.66, fine.x * 0.45 + macro.x * 0.55);
          // (16/12) un fronte che rompe (pieno solo sulla cresta dell'onda) e dietro il merletto sui bordi delle celle: prima
          // il bianco era quasi pieno dappertutto, una fascia a pallini
          float fronte = rompe * rompe * rompe;
          float merletto = smoothstep(0.35, 1.0, 1.0 - pizzo) * smoothstep(0.25, 0.75, fine.y);
          float bianca = fT.b * tratti * mix(merletto * (0.5 + 0.5 * fronte) + fronte * 0.75 + 0.12, 0.8, lontano) * 1.15;
          col = mix(col, vec3(0.93, 0.96, 0.97) * (0.75 + 0.25 * luceSole), clamp(bianca, 0.0, 0.92));
        }

        // ---- schiuma: solo qualche cresta bianca al largo, dove l'acqua è profonda ----
        // Intorno alle isole niente schiuma: la riva è disegnata solo col colore dell'acqua che passa dalla sabbia
        // bagnata al turchese e al blu con la profondità. Righe bianche sovrapposte al bordo della terra non
        // combaciano mai del tutto con la riva e si vedevano come un alone che tremola.
        float mossa = texture2D(celle, p / 41.0 + scorri.xy * 3.0).r;
        float creste = smoothstep(0.80 - 0.16 * tempesta, 0.97 - 0.1 * tempesta, altezza) * smoothstep(0.55 - 0.25 * tempesta, 0.9, 1.0 - mossa) * smoothstep(20.0, 40.0, prof) * (0.7 + 0.6 * tempesta);
        // (16/12) col vento forte la schiuma si stira in strisce lunghe nella direzione del mare (nastri bianchi, non puntini)
        vec2 dv = vec2(-0.6, 0.8), tv = vec2(0.8, 0.6);
        float stri = texture2D(celle, vec2(dot(p, dv) / 1400.0 - ora * 0.012, dot(p, tv) / 60.0)).r;
        stri = smoothstep(0.55, 0.8, stri) * smoothstep(0.3, 0.7, macro.x) * 0.75 * (0.6 + 0.4 * smoothstep(0.4, 0.8, altezza + 0.15 * cos(fase1))) * smoothstep(0.65, 0.9, tempesta) * smoothstep(20.0, 40.0, prof);   // (17/12) solo in vera tempesta: col vento normale erano righe bianche su tutto il mare
        creste = max(creste, stri * 1.1);
        col = mix(col, vec3(0.92, 0.95, 0.95) * (0.75 + 0.25 * luceSole), min(creste * 0.9, 0.95) / (1.0 + dist / (2500.0 + 2500.0 * tempesta)));

        gl_FragColor = vec4(atmFoschia(col, vMondo - cameraPosition, 1.0), 1.0);
        #include <tonemapping_fragment>
        #include <colorspace_fragment>
      }`,
  });
  // Fino al 5/12 il mare si disegnava per primo, subito dopo il cielo, senza usare la profondità dello schermo. Così
  // la terra (che sotto quota zero non si disegna) gli finiva sempre sopra: con la camera sopra l'acqua nulla di
  // emerso può stare dietro il mare. Ancora prima mare e riva se la contendevano pixel per pixel, e dove la
  // profondità è poco precisa (da lontano, in cabina, sui telefoni) la riva sfarfallava: per questo oggi il mare è
  // spinto un filo indietro (polygonOffset qui sotto).
  //
  // (5/12) Prima però si colorava TUTTO il mare, anche sotto le isole, le navi e gli aerei che poi lo coprivano:
  // misurato, sopra la base di Eastern Island metà dei pixel del mare finivano coperti (audit-grafica.mjs, overdraw).
  // Ora si disegna DOPO le cose solide e legge la profondità che hanno lasciato: dove c'è già un'isola o un aereo la
  // scheda salta il pixel prima di farne i conti (il controllo della profondità viene prima dello shader). La terra
  // continua a vincere sempre: il mare è spinto un filo indietro (polygonOffset, proporzionale a quanto è di sbieco),
  // così a pari profondità sulla riva resta la riva, come prima. Il mare non scrive la profondità (scie, schiuma e
  // spruzzi sopra l'acqua restano come prima), ma segna lo stencil (bit 2): il cielo, disegnato dopo, salta i pixel
  // del mare (vedi creaCielo in scena.js). Il bit 1 resta del proprio aereo (vedi marcaStencil).
  //
  // (6/12, Davide dal telefono: «una delle isole tremava su e giù con il mare… sfasamento di posizioni») La spinta qui
  // sotto ogni scheda la applica a modo suo, e la parte «di sbieco» cambia a ogni rollio e beccheggio della camera. Da
  // lontano la profondità dello schermo distingue il mare dalla terra solo oltre qualche decina di centimetri di quota
  // (misurato nel cloud: a 3,5 km da Eastern Island, senza spinta, il mare copriva fino a un terzo dell'isola, col
  // bordo che andava e veniva in volo). Ora il suolo delle isole segna lo stencil (STENCIL_TERRA, vedi segnaTerra) e
  // il mare si disegna solo dove quel bit è spento: la riva è quella dell'isola, a quota zero, su qualunque scheda.
  // La spinta resta per tutto il resto che tocca l'acqua (scafi, spruzzi).
  mat.depthTest = true; mat.depthWrite = false; mat.depthFunc = THREE.LessDepth;
  mat.polygonOffset = true; mat.polygonOffsetFactor = 2; mat.polygonOffsetUnits = 4;
  // scrive il bit del mare (ref & writeMask = 2) e passa solo dove il bit delle isole è spento: (2 & 4) = 0 == (stencil & 4)
  mat.stencilWrite = true; mat.stencilRef = STENCIL_MARE; mat.stencilWriteMask = STENCIL_MARE; mat.stencilFuncMask = STENCIL_TERRA;
  mat.stencilFunc = THREE.EqualStencilFunc;
  mat.stencilFail = THREE.KeepStencilOp; mat.stencilZFail = THREE.KeepStencilOp; mat.stencilZPass = THREE.ReplaceStencilOp;
  const m = new THREE.Mesh(anelliMare(), mat);
  m.renderOrder = ORDINE_MARE;   // dopo le cose solide (0), prima del cielo
  m.frustumCulled = false;
  m.receiveShadow = false;
  // nuovo mondo (un altro scenario): si ricuoce il fondale, il resto del mare resta com'è
  // un altro scenario: prepara() cuoce il fondale nuovo senza toccare quello in uso (si può fare mentre si è nel menu),
  // usa() lo mette al posto del vecchio in un attimo; rifai() fa le due cose insieme
  m.userData.prepara = nuovo => {
    const g = riquadroFondale(nuovo);
    return { g, texture: cuociFondale(nuovo, g, q.fondale) };
  };
  m.userData.usa = pronto => {
    mat.uniforms.fondale.value.dispose();
    mat.uniforms.fondale.value = pronto.texture;
    mat.uniforms.riquadro.value.set(pronto.g.x0, pronto.g.z0, pronto.g.lato, pronto.g.metri);
  };
  m.userData.rifai = nuovo => m.userData.usa(m.userData.prepara(nuovo));
  // o: { texture, x, z, lato } da grafica/nuvole.js (ombreSulMare)
  m.userData.ombre = o => { mat.uniforms.ombre.value = o.texture; mat.uniforms.riquadroO.value.set(o.x, o.z, o.lato); };
  // lo scorrere delle onde: calcolato qui in doppia precisione e ridotto alla parte frazionaria, così non salta mai
  const inizio = performance.now();
  const fr = x => x - Math.floor(x);
  m.onBeforeRender = (rend, sc, cam) => {
    const t = (performance.now() - inizio) / 1000;
    scorri.set(fr(t * -0.0036), fr(t * 0.0048), fr(t * 0.0071), fr(t * -0.0052));
    scorri2.set(fr(t * -0.013), fr(t * 0.0091), fr(t * 0.031), fr(t * 0.017));
    mat.uniforms.ora.value = t % 6283.185307179586;   // multiplo di 2π: le onde lunghe non saltano
    ONDA.ora = mat.uniforms.ora.value; ONDA.tempesta = mat.uniforms.tempesta.value; ONDA.cx = cam.position.x; ONDA.cz = cam.position.z;   // per le navi (onda.js)
  };
  return m;
}
