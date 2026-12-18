// Aurora Squadron: Pacific 1942 — il tettuccio di vetro del P-51D del giocatore, con il pilota dentro. Solo grafica:
// qui si usa Math liberamente.
//
// Davide (4/12): «la canopy non può essere opaca, metallica, deve essere di vetro e si deve vedere il cristiano
// dentro», solo sull'aereo del giocatore («deve essere solo bello l'aereo dell'utente che lo guarda perché ci sta
// giocando»). Nel file di Meshy il tettuccio è dipinto sulla lamiera, opaco, ed è basso e storto: la riduzione dei
// poligoni lo ha riempito di bozzi e lo stesso Meshy lo fa alto la metà di quello vero (il muso arriva quasi in cima).
// Qui si toglie quello del file e se ne fa uno nuovo:
//   taglio    il guscio si taglia lungo il bordo della cabina (BORDO: dove il vetro dipinto del file finisce sulla
//             lamiera, misurato a fette) e davanti e dietro al tettuccio (grafica/taglio.js): sopra il bordo, fra il
//             parabrezza e la fine della bolla, i triangoli del file spariscono. Tutto il vetro dipinto, fino al bordo:
//             una fascia opaca rimasta sotto il vetro nuovo sembrerebbe un secondo tettuccio
//   vetro     parabrezza e bolla fatti qui sulla pianta di quelli del file, più alti come in un P-51D vero (la bolla sta
//             circa 64 cm sopra il bordo), appoggiati proprio sul bordo tagliato (la larghezza si misura lì) e chiusi
//             dietro sulla schiena. Vetro scuro e trasparente, con i
//             riflessi del cielo e il lampo del sole che la trasparenza non attenua, più forti guardando il vetro di
//             taglio come in un vetro vero (Fresnel)
//   telaio    lamiera lucida: l'arco fra parabrezza e bolla (dove il file ha il suo montante), i due montanti del pannello
//             davanti e le guide sul bordo
//   dentro    la vasca scura della cabina, il cruscotto con la palpebra verde oliva e il collimatore, il ripiano dietro il
//             sedile. Il pilota: busto con casco di cuoio e cuffie, occhialoni, maschera dell'ossigeno, sciarpa bianca,
//             giubbotto con il salvagente giallo «Mae West», cinghie del paracadute, braccia, e dietro la piastra
//             corazzata. La testa è un pezzo a parte: si gira un poco verso dove va l'aereo (girandoTesta)
//   pilota    (9/12) Davide ha dato il suo modello fatto con Meshy; (13/12, W5a) ora è vivo: scheletro, sguardo, mani sui
//             comandi e gesti, in grafica/pilota-vivo.js. Qui c'è solo il suo posto (il gruppo 'PostoPilota', col centro
//             della testa nell'origine): ogni clone dell'aereo ci siede il suo (siediPilota). Se il file non arriva resta
//             il pilota fatto col codice, così la cabina non è mai vuota
// Tutto nel gruppo 'Tettuccio'. La visuale dalla cabina non disegna l'aereo (l'immagine del mirino e l'HUD, scena.js
// VISTA.cabina): lì il pilota siamo noi.
// Costo: quattro chiamate di disegno (dentro, pilota, telaio, vetro) e circa 5.000 triangoli, solo per l'aereo del giocatore.

import * as THREE from 'three';
import { tagliaPiano } from './taglio.js';
import { SCHEDA } from '../aerei/index.js';

// il posto del pilota di Meshy: il centro della testa in (x, y, z). Ci si siede grafica/pilota-vivo.js (siediPilota)
function postoPilota(x, y, z) {
  const g = new THREE.Group();
  g.name = 'PostoPilota';
  g.position.set(x, y, z);
  return g;
}

// ---- misure, in metri nel riferimento dell'aereo (muso verso −z, y in alto, origine sull'asse dell'elica) ----
// Le misure del tettuccio del P-51D stanno nella sua scheda (src/aerei/p51.js, tettuccio, con le spiegazioni: 12/12 W1)
const T = SCHEDA.p51.tettuccio;
const DA = T.da;            // dove comincia il parabrezza, sul dorso verde oliva del muso
const ARCO = T.arco;        // l'arco fra parabrezza e bolla
const A = T.a;              // dove finisce la bolla, sulla schiena
const BORDO = T.bordo;      // il bordo della cabina, [z, y]
const CIMA = T.cima;        // la cima del tettuccio, [z, y]
const PILOTA_Z = T.pilotaZ; // la testa del pilota (z), sotto la cima
const PALPEBRA = T.palpebra; // l'altezza della palpebra del cruscotto
const PIANTA = T.pianta;    // la pianta del vetro sul bordo, [z, mezza larghezza]

// una spezzata [z, valore] letta a una z qualsiasi (a tratti dritti)
export function spezzata(tab, z) {
  if (z <= tab[0][0]) return tab[0][1];
  for (let i = 1; i < tab.length; i++) {
    const [z1, y1] = tab[i];
    if (z <= z1) { const [z0, y0] = tab[i - 1]; return y0 + (y1 - y0) * (z - z0) / (z1 - z0); }
  }
  return tab[tab.length - 1][1];
}
const bordo = z => spezzata(BORDO, z);
const pianta = z => spezzata(PIANTA, z);

// ---- il taglio ----
const nelTettuccio = c => Math.abs(c.x) < 0.5 && c.z > DA - 0.02 && c.z < A + 0.02;
// taglia il guscio lungo il bordo e davanti e dietro, toglie quello che sta sopra il bordo, e misura la larghezza del
// bordo tagliato a fette di 5 cm di z: lì si appoggia il tettuccio nuovo
function togliTettuccio(g) {
  const sopra = c => c.y > bordo(c.z) - 0.08;
  // un piano per ogni tratto del bordo: contiene il tratto e l'asse x (taglia solo i triangoli di quel tratto)
  for (let i = 1; i < BORDO.length; i++) {
    const [z0, y0] = BORDO[i - 1], [z1, y1] = BORDO[i];
    const n = new THREE.Vector3(0, z1 - z0, -(y1 - y0)).normalize();
    const piano = new THREE.Plane().setFromNormalAndCoplanarPoint(n, new THREE.Vector3(0, y0, z0));
    tagliaPiano(g, piano, c => nelTettuccio(c) && c.z > z0 - 0.03 && c.z < z1 + 0.03);
  }
  tagliaPiano(g, new THREE.Plane(new THREE.Vector3(0, 0, 1), -DA), c => Math.abs(c.x) < 0.5 && sopra(c));
  tagliaPiano(g, new THREE.Plane(new THREE.Vector3(0, 0, 1), -A), c => Math.abs(c.x) < 0.5 && sopra(c));
  const p = g.attributes.position, idx = g.index.array, resto = [], v = new THREE.Vector3(), c = new THREE.Vector3();
  for (let t = 0; t < idx.length; t += 3) {
    c.set(0, 0, 0);
    for (let k = 0; k < 3; k++) c.add(v.fromBufferAttribute(p, idx[t + k]));
    c.multiplyScalar(1 / 3);
    if (Math.abs(c.x) < 0.5 && c.y > bordo(c.z) && c.z > DA && c.z < A) continue;
    resto.push(idx[t], idx[t + 1], idx[t + 2]);
  }
  g.setIndex(resto);
  // la larghezza: i vertici sul bordo tagliato (y = bordo(z)), la |x| più grande per fetta
  const passo = 0.05, n = Math.round((A - DA) / passo), w = new Array(n + 1).fill(0);
  for (let i = 0; i < p.count; i++) {
    if (Math.abs(p.getY(i) - bordo(p.getZ(i))) > 1e-4) continue;
    const z = p.getZ(i), k = Math.round((z - DA) / passo);
    if (k >= 0 && k <= n && Math.abs(p.getX(i)) < 0.5) w[k] = Math.max(w[k], Math.abs(p.getX(i)));
  }
  // le fette senza vertici prendono il valore fra le vicine
  for (let k = 0; k <= n; k++) if (!w[k]) {
    let a = k - 1, b = k + 1;
    while (a >= 0 && !w[a]) a--;
    while (b <= n && !w[b]) b++;
    w[k] = a < 0 ? w[b] || 0.2 : b > n ? w[a] : w[a] + (w[b] - w[a]) * (k - a) / (b - a);
  }
  // la misura resta fra la pianta (PIANTA) e 12 mm più in fuori, poi una media su cinque fette: il montante del
  // parabrezza del file e due bozzi ai lati della bolla sono più larghi della cabina e farebbero ondeggiare il vetro (la
  // battuta di lamiera sul bordo copre lo spazio che resta fuori), e il bordo del file, fatto di pochi triangoli, balla
  // di qualche centimetro
  const stretta = w.map((x, k) => { const t = pianta(DA + k * passo); return THREE.MathUtils.clamp(x, t, t + 0.012); });
  const liscia = stretta.map((_, k) => { let s = 0; for (let j = -2; j <= 2; j++) s += stretta[THREE.MathUtils.clamp(k + j, 0, n)]; return s / 5; });
  return z => {
    const f = THREE.MathUtils.clamp((z - DA) / passo, 0, n), k = Math.min(n - 1, Math.floor(f));
    return liscia[k] + (liscia[k + 1] - liscia[k]) * (f - k) + 0.006;   // 6 mm fuori: copre il taglio
  };
}

// la cima a una z qualsiasi: dritta sul parabrezza, curva (Catmull-Rom) sulla bolla
function cima(z) {
  if (z <= ARCO) return THREE.MathUtils.lerp(CIMA[0][1], CIMA[1][1], (z - DA) / (ARCO - DA));
  let i = 1;
  while (i < CIMA.length - 2 && z > CIMA[i + 1][0]) i++;
  const p0 = CIMA[Math.max(1, i - 1)], p1 = CIMA[i], p2 = CIMA[i + 1], p3 = CIMA[Math.min(CIMA.length - 1, i + 2)];
  const t = (z - p1[0]) / (p2[0] - p1[0]), t2 = t * t, t3 = t2 * t;
  return 0.5 * (2 * p1[1] + (-p0[1] + p2[1]) * t + (2 * p0[1] - 5 * p1[1] + 4 * p2[1] - p3[1]) * t2 + (-p0[1] + 3 * p1[1] - 3 * p2[1] + p3[1]) * t3);
}

// un punto della sezione: angolo th da 0 (bordo destro) a π (bordo sinistro) passando per la cima. Superellisse
// (esponente n: più alto, più squadrata), con la bolla un po' gonfia sopra il bordo come quella vera.
// Il parabrezza ha n = 3,2 e niente gonfiore; la bolla parte uguale all'arco (niente scalino) e in 40 cm diventa tonda
const forma = z => {
  const f = THREE.MathUtils.smoothstep(z, ARCO, ARCO + 0.4);
  return { n: 3.2 - 0.8 * f, gonfia: 0.045 * f };
};
function punto(z, th, largo) {
  const { n, gonfia } = forma(z), c = Math.cos(th), s = Math.sin(th), e = 2 / n;
  const x = largo(z) * Math.sign(c) * Math.pow(Math.abs(c), e) * (1 + gonfia * 4 * s * (1 - s));
  const b = bordo(z);
  return new THREE.Vector3(x, b + (cima(z) - b) * Math.pow(Math.abs(s), e), z);
}
// un pezzo di tettuccio fra z0 e z1: righe (fette di z) × giri (punti della sezione), con l'indice
function falda(z0, z1, righe, giri, largo, lista) {
  const base = lista.p.length / 3;
  for (let r = 0; r <= righe; r++) {
    const z = z0 + (z1 - z0) * r / righe;
    for (let k = 0; k <= giri; k++) lista.p.push(...punto(z, Math.PI * k / giri, largo).toArray());
  }
  for (let r = 0; r < righe; r++) for (let k = 0; k < giri; k++) {
    const a = base + r * (giri + 1) + k, b = a + giri + 1;
    // la faccia guarda fuori: con z che cresce e th che va da destra a sinistra
    lista.i.push(a, a + 1, b, a + 1, b + 1, b);
  }
}
function geometriaVetro(largo) {
  const lista = { p: [], i: [] };
  falda(DA, ARCO, 6, 22, largo, lista);          // il parabrezza: quasi squadrato
  const g1 = new THREE.BufferGeometry();
  g1.setAttribute('position', new THREE.Float32BufferAttribute(lista.p, 3)); g1.setIndex(lista.i); g1.computeVertexNormals();
  const lista2 = { p: [], i: [] };
  falda(ARCO, A, 26, 22, largo, lista2);         // la bolla
  // il tappo dietro, sulla schiena: un ventaglio dal centro della sezione in A (guarda indietro, +z)
  const giro = [], centro = new THREE.Vector3(0, (bordo(A) + cima(A)) / 2, A), c0 = lista2.p.length / 3;
  for (let k = 0; k <= 22; k++) giro.push(punto(A, Math.PI * k / 22, largo));
  lista2.p.push(...centro.toArray());
  for (const q of giro) lista2.p.push(...q.toArray());
  for (let k = 0; k < 22; k++) lista2.i.push(c0, c0 + 1 + k, c0 + 2 + k);
  lista2.i.push(c0, c0 + 23, c0 + 1);
  const g2 = new THREE.BufferGeometry();
  g2.setAttribute('position', new THREE.Float32BufferAttribute(lista2.p, 3)); g2.setIndex(lista2.i); g2.computeVertexNormals();
  // due pezzi a parte: lo spigolo dell'arco resta vivo (sotto il telaio)
  return unisci([g1.toNonIndexed(), g2.toNonIndexed()], false);
}

// ---- geometrie a colori (senza indice, colore nei vertici) ----
export function colorata(geo, colore, m4 = null) {
  const g = geo.index ? geo.toNonIndexed() : geo;
  if (m4) g.applyMatrix4(m4);
  if (!g.attributes.normal) g.computeVertexNormals();
  const p = g.attributes.position, n = p.count, c = new Float32Array(n * 3), col = new THREE.Color(), v = new THREE.Vector3();
  for (let i = 0; i < n; i++) {
    v.fromBufferAttribute(p, i);
    col.set(typeof colore === 'function' ? colore(v) : colore);
    c[i * 3] = col.r; c[i * 3 + 1] = col.g; c[i * 3 + 2] = col.b;
  }
  g.setAttribute('color', new THREE.BufferAttribute(c, 3));
  if (g.attributes.uv) g.deleteAttribute('uv');
  return g;
}
const mat4 = (x, y, z, sx = 1, sy = 1, sz = 1) => new THREE.Matrix4().makeTranslation(x, y, z).multiply(new THREE.Matrix4().makeScale(sx, sy, sz));
// un cilindro da a a b (raggi ra, rb): braccia, cinghie
function tubo(a, b, ra, rb, colore, giri = 12) {
  const A = new THREE.Vector3(...a), B = new THREE.Vector3(...b), d = new THREE.Vector3().subVectors(B, A);
  const g = new THREE.CylinderGeometry(rb, ra, d.length(), giri, 1, false);
  const q = new THREE.Quaternion().setFromUnitVectors(new THREE.Vector3(0, 1, 0), d.clone().normalize());
  g.applyMatrix4(new THREE.Matrix4().compose(A.clone().add(B).multiplyScalar(0.5), q, new THREE.Vector3(1, 1, 1)));
  return colorata(g, colore);
}
// mette insieme geometrie senza indice (posizione, normale e, se c'è, colore)
export function unisci(lista, colori = true) {
  let n = 0;
  for (const g of lista) n += g.attributes.position.count;
  const P = new Float32Array(n * 3), N = new Float32Array(n * 3), C = colori ? new Float32Array(n * 3) : null;
  let o = 0;
  for (const g of lista) {
    P.set(g.attributes.position.array, o * 3); N.set(g.attributes.normal.array, o * 3);
    if (C) C.set(g.attributes.color.array, o * 3);
    o += g.attributes.position.count;
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.BufferAttribute(P, 3));
  g.setAttribute('normal', new THREE.BufferAttribute(N, 3));
  if (C) g.setAttribute('color', new THREE.BufferAttribute(C, 3));
  return g;
}

// ---- il telaio: tubi lungo l'arco, i montanti del pannello davanti, le guide sul bordo ----
export function lungo(punti, raggio, giri = 6) {
  const g = new THREE.TubeGeometry(new THREE.CatmullRomCurve3(punti), Math.max(8, punti.length * 2), raggio, giri, false);
  return g.toNonIndexed();
}
function geometriaTelaio(largo) {
  const pezzi = [], fuori = (p, d) => p.clone().add(new THREE.Vector3(p.x, p.y - bordo(p.z), 0).normalize().multiplyScalar(d));
  // l'arco: la sezione all'arco, appena fuori dal vetro
  const arco = [];
  for (let k = 0; k <= 16; k++) arco.push(fuori(punto(ARCO, Math.PI * k / 16, largo), 0.006));
  pezzi.push(lungo(arco, 0.02));
  // i montanti fra il pannello blindato davanti e le lastre dei lati
  for (const th of [Math.PI * 0.32, Math.PI * 0.68]) {
    const m = [];
    for (let r = 0; r <= 4; r++) m.push(fuori(punto(DA + (ARCO - DA) * r / 4, th, largo), 0.005));
    pezzi.push(lungo(m, 0.014));
  }
  // la battuta: una striscia di lamiera sul bordo, dal piede del vetro verso fuori fino al bordo della fusoliera (copre
  // lo spazio fra il vetro e il taglio dove il file è più largo)
  const battuta = [];
  for (const l of [1, -1]) for (let r = 0; r < 40; r++) {
    const za = DA + (A - DA) * r / 40, zb = DA + (A - DA) * (r + 1) / 40;
    const a0 = new THREE.Vector3(l * (largo(za) - 0.02), bordo(za) + 0.002, za), b0 = new THREE.Vector3(l * (largo(zb) - 0.02), bordo(zb) + 0.002, zb);
    const a1 = new THREE.Vector3(l * (largo(za) + 0.065), bordo(za) + 0.002, za), b1 = new THREE.Vector3(l * (largo(zb) + 0.065), bordo(zb) + 0.002, zb);
    faccia(battuta, a0, b0, b1, a1, new THREE.Vector3(0, 1, 0));
  }
  const gb = new THREE.BufferGeometry();
  gb.setAttribute('position', new THREE.Float32BufferAttribute(battuta, 3)); gb.computeVertexNormals();
  pezzi.push(gb);
  // le guide su cui scorre la bolla, sul bordo a destra e a sinistra
  for (const l of [1, -1]) {
    const m = [];
    for (let r = 0; r <= 40; r++) { const z = DA + (A - 0.03 - DA) * r / 40; m.push(new THREE.Vector3(l * largo(z), bordo(z) + 0.008, z)); }
    pezzi.push(lungo(m, 0.017));
  }
  return unisci(pezzi, false);
}

// ---- il pilota ----
// Misure di un uomo vero (testa larga 16 cm, spalle 46 cm). Il riferimento: origine al centro della testa, guarda verso
// −z. La testa (casco compreso) è una geometria a parte con l'origine sul collo, per poterla girare
const K = {
  pelle: '#c08d6c', casco: '#4f3421', cuffia: '#2f2117', lenti: '#1d2b33', montatura: '#9a968a', maschera: '#3f4a38',
  sciarpa: '#ebe6d8', giubbotto: '#5a412d', maeWest: '#c79a2a', cinghie: '#8f8466', piastra: '#2b2e2b', guanti: '#3a2a1e',
};
const COLLO = new THREE.Vector3(0, -0.11, 0.015);   // il perno della testa, nel riferimento del pilota
function geometriaTesta() {
  const p = [];
  // il casco di cuoio, con la faccia scoperta davanti e in basso
  p.push(colorata(new THREE.SphereGeometry(0.098, 26, 18), v =>
    (v.z < -0.03 && v.y < 0.035 && v.y > -0.11 && Math.abs(v.x) < 0.072 ? K.pelle : K.casco), mat4(0, 0, 0, 1, 1.12, 1.08)));
  // le cuffie, ai lati
  for (const l of [-1, 1]) p.push(colorata(new THREE.SphereGeometry(0.038, 12, 8), K.cuffia, mat4(l * 0.094, -0.012, 0.008, 0.55, 1, 1)));
  // gli occhialoni alzati sulla fronte, con la cinghia intorno al casco
  for (const l of [-1, 1]) p.push(colorata(new THREE.SphereGeometry(0.03, 12, 8), v => (v.z < -0.108 ? K.lenti : K.montatura), mat4(l * 0.04, 0.056, -0.088, 1, 0.85, 0.55)));
  p.push(colorata(new THREE.TorusGeometry(0.1, 0.008, 6, 28), K.montatura, new THREE.Matrix4().makeRotationX(Math.PI / 2 - 0.35).premultiply(mat4(0, 0.045, 0.004, 1, 1, 1.08))));
  // la maschera dell'ossigeno sulla bocca, con il tubo che scende sul petto
  p.push(colorata(new THREE.SphereGeometry(0.042, 12, 8), K.maschera, mat4(0, -0.06, -0.09, 0.9, 1, 0.8)));
  p.push(tubo([0, -0.09, -0.11], [0.03, -0.2, -0.13], 0.012, 0.012, K.maschera, 8));
  const g = unisci(p);
  g.translate(-COLLO.x, -COLLO.y, -COLLO.z);   // origine sul collo
  return g;
}
function geometriaBusto() {
  const p = [];
  // il collo con la sciarpa bianca, gonfia intorno al collo come un collare
  p.push(colorata(new THREE.CylinderGeometry(0.055, 0.065, 0.12, 14, 1, true), K.sciarpa, mat4(0, -0.13, 0.012)));
  p.push(colorata(new THREE.TorusGeometry(0.068, 0.032, 8, 18), K.sciarpa, new THREE.Matrix4().makeRotationX(Math.PI / 2 - 0.25).premultiply(mat4(0, -0.175, 0.0))));
  // il tronco: un pezzo solo, con le spalle che salgono verso il collo (di lato un dorso dritto e il petto, non due palle).
  // Il giubbotto di cuoio, davanti il salvagente giallo «Mae West»
  const veste = v => (v.z < -0.05 && Math.abs(v.x) < 0.14 && v.y < -0.2 && v.y > -0.5 ? K.maeWest : K.giubbotto);
  p.push(colorata(new THREE.CapsuleGeometry(0.15, 0.3, 8, 18), veste, mat4(0, -0.46, 0.035, 1.45, 1, 0.8)));
  // le cinghie del paracadute sulle spalle
  for (const l of [-1, 1]) p.push(tubo([l * 0.1, -0.2, -0.1], [l * 0.08, -0.55, -0.12], 0.014, 0.014, K.cinghie, 6));
  // le braccia: dalla spalla al gomito lungo il fianco, l'avambraccio avanti verso la cloche e la manetta
  for (const l of [-1, 1]) {
    p.push(colorata(new THREE.SphereGeometry(0.05, 12, 8), K.giubbotto, mat4(l * 0.2, -0.29, 0.02)));
    p.push(tubo([l * 0.2, -0.29, 0.02], [l * 0.22, -0.5, -0.1], 0.046, 0.042, K.giubbotto));
    p.push(colorata(new THREE.SphereGeometry(0.042, 10, 8), K.giubbotto, mat4(l * 0.22, -0.5, -0.1)));
    p.push(tubo([l * 0.22, -0.5, -0.1], [l * 0.12, -0.6, -0.33], 0.04, 0.036, K.giubbotto));
    p.push(colorata(new THREE.SphereGeometry(0.042, 10, 8), K.guanti, mat4(l * 0.11, -0.6, -0.36)));
  }
  p.push(geometriaPiastra());
  return unisci(p);
}
// la piastra corazzata dietro le spalle (con il poggiatesta), più scura del fondo della cabina. Arriva all'altezza
// della nuca: da dietro, dove sta la camera, il casco si vede. indietro: di quanto si sposta verso la coda (il pilota
// di Meshy ha la schiena 16 cm dietro il centro della testa e il casco 13: 3 cm più indietro non lo tocca)
export function geometriaPiastra(indietro = 0) {
  const piastra = new THREE.Shape();
  piastra.moveTo(-0.16, -0.5); piastra.lineTo(0.16, -0.5); piastra.lineTo(0.16, -0.16);
  piastra.quadraticCurveTo(0.15, -0.04, 0, -0.035); piastra.quadraticCurveTo(-0.15, -0.04, -0.16, -0.16); piastra.closePath();
  return unisci([
    colorata(new THREE.ExtrudeGeometry(piastra, { depth: 0.03, bevelEnabled: false, curveSegments: 8 }), K.piastra, mat4(0, 0, 0.15 + indietro)),
    colorata(new THREE.CylinderGeometry(0.065, 0.065, 0.05, 14), K.giubbotto, new THREE.Matrix4().makeRotationX(Math.PI / 2).premultiply(mat4(0, -0.06, 0.125 + indietro))),
  ]);
}
export const PIASTRA_MESHY = 0.03;   // con il pilota di Meshy la piastra va 3 cm più indietro

// ---- dentro: vasca, cruscotto, collimatore, ripiano ----
// un quadrilatero (due triangoli) che guarda verso `verso`
function faccia(lista, a, b, c, d, verso) {
  const n = new THREE.Vector3().subVectors(b, a).cross(new THREE.Vector3().subVectors(c, a));
  for (const q of n.dot(verso) >= 0 ? [a, b, c, a, c, d] : [a, c, b, a, d, c]) lista.push(q.x, q.y, q.z);
}
export function piano(lista, colore) {
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(lista, 3));
  g.computeVertexNormals();
  return colorata(g, colore);
}
// F: le misure della cabina (quelle del P-51D se non si dice altro; gli altri aerei del giocatore, creaTettuccioDalFile)
const CABINA_P51 = { DA, ARCO, A, bordo, giu: Math.min(...BORDO.map(b => b[1])) - 0.55, PALPEBRA };
export function geometriaDentro(largo, zPilota, F = CABINA_P51) {
  const { DA, ARCO, A, bordo, PALPEBRA } = F;
  const P = (x, y, z) => new THREE.Vector3(x, y, z), fette = 14, passo = (A - DA) / fette;
  // la vasca: pareti e fondo, viste da dentro
  // pareti dal bordo in giù (fondo 55 cm sotto il bordo più basso)
  const vasca = [], giu = F.giu;
  for (let k = 0; k < fette; k++) {
    const za = DA + k * passo, zb = za + passo, wa = largo(za) * 0.93, wb = largo(zb) * 0.93;
    const sa = bordo(za) - 0.005, sb = bordo(zb) - 0.005;
    faccia(vasca, P(-wa, sa, za), P(-wb, sb, zb), P(-wb, giu, zb), P(-wa, giu, za), P(1, 0, 0));
    faccia(vasca, P(wa, sa, za), P(wb, sb, zb), P(wb, giu, zb), P(wa, giu, za), P(-1, 0, 0));
    faccia(vasca, P(-wa, giu, za), P(wa, giu, za), P(wb, giu, zb), P(-wb, giu, zb), P(0, 1, 0));
  }
  const pezzi = [piano(vasca, '#22261e')];
  // la palpebra del cruscotto (verde oliva antiriflesso, come quella sul muso) dal parabrezza al cruscotto, appena sotto
  // il dorso del muso: guardando dentro il parabrezza il verde continua
  const palpebra = [], zc = ARCO - 0.02, yc = PALPEBRA;
  for (let k = 0; k < 6; k++) {
    const za = DA + (zc - DA) * k / 6, zb = DA + (zc - DA) * (k + 1) / 6, wa = largo(za) * 0.96, wb = largo(zb) * 0.96;
    faccia(palpebra, P(-wa, yc, za), P(wa, yc, za), P(wb, yc, zb), P(-wb, yc, zb), P(0, 1, 0));
  }
  const wc = largo(zc) * 0.96;
  faccia(palpebra, P(-wc, yc, zc), P(wc, yc, zc), P(wc, yc - 0.035, zc + 0.02), P(-wc, yc - 0.035, zc + 0.02), P(0, 0.5, 1));
  pezzi.push(piano(palpebra, '#3b402f'));
  // il cruscotto, nero, sotto la palpebra
  const cru = [];
  faccia(cru, P(-wc * 0.97, yc - 0.035, zc + 0.02), P(wc * 0.97, yc - 0.035, zc + 0.02), P(wc * 0.97, bordo(zc) - 0.2, zc + 0.02), P(-wc * 0.97, bordo(zc) - 0.2, zc + 0.02), P(0, 0, 1));
  pezzi.push(piano(cru, '#151617'));
  // il collimatore K-14 sulla palpebra, con il suo vetrino
  pezzi.push(colorata(new THREE.BoxGeometry(0.07, 0.085, 0.14), '#1f2122', mat4(0, yc + 0.043, zc - 0.11)));
  pezzi.push(colorata(new THREE.BoxGeometry(0.075, 0.075, 0.004), '#7f9aa6', new THREE.Matrix4().makeRotationX(-0.6).premultiply(mat4(0, yc + 0.12, zc - 0.07))));
  // il ripiano dietro il sedile (la radio sotto), 2 cm sopra il bordo fino alla fine della bolla
  const rip = [], z0 = zPilota + 0.2;
  for (let k = 0; k < 8; k++) {
    const za = z0 + (A - 0.02 - z0) * k / 8, zb = z0 + (A - 0.02 - z0) * (k + 1) / 8, wa = largo(za) * 0.93, wb = largo(zb) * 0.93;
    const ya = bordo(za) + 0.02, yb = bordo(zb) + 0.02;
    faccia(rip, P(-wa, ya, za), P(wa, ya, za), P(wb, yb, zb), P(-wb, yb, zb), P(0, 1, 0));
  }
  pezzi.push(piano(rip, '#2e3229'));
  return pezzi;
}

// ---- il vetro ----
// Colore scuro che lascia passare il resto (a0: quanto copre guardato dritto), riflessi del cielo e del sole sopra,
// senza essere attenuati dalla trasparenza (alfa premoltiplicato: si somma la luce riflessa e si toglie solo quella
// che il vetro ferma). Di taglio riflette e copre di più (Fresnel, approssimazione di Schlick)
const VETRO = { colore: '#1e2c33', a0: 0.16, ruvido: 0.04, riflesso: 1.8 };
const DICH = `uniform float vetroA0, vetroRiflesso;
`;
const CIELO = `#include <lights_fragment_maps>
#if defined( RE_IndirectSpecular )
	radiance *= vetroRiflesso;
#endif`;
const USCITA = `float dotNVab = saturate( dot( geometryNormal, geometryViewDir ) );
float fresnelAb = 0.04 + 0.96 * pow( 1.0 - dotNVab, 5.0 );
vec3 luceAb = totalDiffuse * vetroA0 + totalSpecular;
float coperturaAb = vetroA0 + ( 1.0 - vetroA0 ) * fresnelAb;
coperturaAb = clamp( max( coperturaAb, max( max( luceAb.r, luceAb.g ), luceAb.b ) ), 0.0, 1.0 );
gl_FragColor = vec4( luceAb / max( coperturaAb, 1e-3 ), coperturaAb );`;
const MARCHE = ['#include <lights_fragment_maps>', '#include <opaque_fragment>'];

let cucituraDetta = false;
function cuciVetro(shader) {
  const manca = MARCHE.filter(m => !shader.fragmentShader.includes(m));
  if (manca.length) {
    // senza le righe dove attaccarsi resta un vetro trasparente semplice: lo si dice una volta
    if (!cucituraDetta) { cucituraDetta = true; console.error(`[pacifico] three senza ${manca.join(', ')}: vetro semplice (vedi cuciVetro in grafica/tettuccio.js)`); }
    return;
  }
  Object.assign(shader.uniforms, this.userData.uniformi);
  shader.fragmentShader = DICH + shader.fragmentShader
    .replace('#include <lights_fragment_maps>', CIELO)
    .replace('#include <opaque_fragment>', USCITA);
}
export function materialeVetro() {
  const m = new THREE.MeshStandardMaterial({
    color: VETRO.colore, roughness: VETRO.ruvido, metalness: 0, transparent: true, opacity: 0.35,
    premultipliedAlpha: true, side: THREE.FrontSide, depthWrite: false,
  });
  m.userData.uniformi = { vetroA0: { value: VETRO.a0 }, vetroRiflesso: { value: VETRO.riflesso } };
  m.onBeforeCompile = cuciVetro;
  m.customProgramCacheKey = () => 'aurora-vetro-p51d-2';
  m.name = 'Vetro';
  return m;
}

// ---- tutto insieme ----
// corpo: la maglia del P-51D (geometria già in metri nel riferimento dell'aereo, con l'indice). Toglie dal corpo il
// tettuccio del file e torna il gruppo 'Tettuccio' (dentro, testa del pilota, telaio, vetro). pilota: quello di
// caricaPilota() in pilota-vivo.js (null: il pilota fatto col codice)
export function creaTettuccio(corpo, pilota = null) {
  const largo = togliTettuccio(corpo.geometry);
  const gruppo = new THREE.Group();
  gruppo.name = 'Tettuccio';

  // il pilota: la testa sotto la cima della bolla, con 9 cm d'aria sopra il casco
  const x = 0, z = PILOTA_Z, y = cima(z) - 0.2;
  const fondo = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.85, metalness: 0 });
  fondo.name = 'Pilota';
  const busto = pilota ? geometriaPiastra(PIASTRA_MESHY) : geometriaBusto(); busto.translate(x, y, z);
  const dentro = new THREE.Mesh(unisci([...geometriaDentro(largo, z), busto]), fondo);
  dentro.name = 'Pilota';
  let testa;
  if (pilota) testa = postoPilota(x, y, z);
  else {
    testa = new THREE.Mesh(geometriaTesta(), fondo);
    testa.name = 'TestaPilota';
    testa.position.set(x + COLLO.x, y + COLLO.y, z + COLLO.z);
  }
  const telaio = new THREE.Mesh(geometriaTelaio(largo), new THREE.MeshStandardMaterial({ color: '#b9bdc0', metalness: 0.9, roughness: 0.3 }));
  telaio.name = 'Telaio';
  const vetro = new THREE.Mesh(geometriaVetro(largo), materialeVetro());
  vetro.name = 'Vetro';
  vetro.renderOrder = 1;   // trasparente: dopo il pilota e il corpo
  gruppo.add(dentro, testa, telaio, vetro);
  gruppo.userData.testa = [x, y, z];
  return gruppo;
}

// La testa del pilota guarda un poco dove va l'aereo: gira verso il lato della virata e si alza un poco tirando.
// testa: la mesh 'TestaPilota' del clone; rol: lo stick a destra/sinistra (−1..1), beccheggio: muso su (rad/s)
export function giraTesta(testa, dt, rol, beccheggio) {
  const k = Math.min(1, dt * 3);
  testa.rotation.y += (-rol * 0.55 - testa.rotation.y) * k;
  testa.rotation.x += (THREE.MathUtils.clamp(beccheggio * 0.25, -0.15, 0.3) - testa.rotation.x) * k;
}

// ---- il tettuccio degli altri aerei del giocatore (6/12: Corsair, P-38, P-47, grafica/caccia.js) ----
// Davide (6/12): ogni aereo pilotabile deve avere il tettuccio di vetro con il pilota dentro, come il P-51D. Sui loro
// file il vetro dipinto ha già la forma giusta (non basso e storto come su quello del P-51D): si stacca dal guscio lungo
// il bordo della cabina, come per il P-51D, e diventa lui il vetro. È proprio la forma del file, quindi combacia senza
// fessure con il muso davanti e la schiena dietro. La maglia semplificata è un po' bozzoluta: si liscia (Taubin, che
// non la fa restringere) tenendo fermo il bordo, poi si scosta di 3 mm verso fuori. Il telaio: tubi sulle sezioni del
// vetro (archi) e le guide sul bordo, del colore dell'aereo. Dentro: la vasca, il cruscotto e il collimatore, il pilota
// (lo stesso del P-51D) e una paratia scura dietro di lui (chiude la schiena tagliata).
// M, in metri nel riferimento dell'aereo (misurate a fette sul file, grafica/caccia.js):
//   da, arco, a   dove comincia il parabrezza, l'arco fra parabrezza e tettuccio, dove finisce il vetro
//   bordo         [[z, y]] il bordo della cabina (dove il vetro dipinto finisce sulla lamiera), da da−0,02 a a+0,02
//   xmax, alto    il vetro sta in |x| < xmax e sotto y = alto (sopra passa il filo dell'antenna del Corsair)
//   archi         le z delle sezioni dove va un tubo del telaio
//   pilotaZ, palpebra, telaio   la testa del pilota (z), l'altezza della palpebra del cruscotto, il colore del telaio
//   pilotaScala   (16/12) la taglia del pilota in questa cabina, 1 = quella del P-51D (cabine più larghe: pilota più grande)
//   telaioFile    (18/12, F6F) il file di Meshy ha il suo telaio vero (montanti e finestrini aperti, non un guscio dipinto): resta nel
//                 modello com'è e il vetro non si ricava dai suoi triangoli (verrebbero a pezzi) ma si stende sopra, sull'involucro del
//                 telaio del file (`involucroTelaio`): ogni 6 cm la cima del telaio a quella z, e la pelle di vetro che la segue
// (18/12) il vetro sull'involucro del telaio del file: da `da` ad `a` una fetta ogni ~6 cm; per ogni fetta la quota più alta dei punti del
// file (telaio compreso) a ogni x, tra i due punti del bordo; si lisciano un po' le fette e si fanno i triangoli fra fette vicine.
// Dà le posizioni (P, tre numeri per vertice) e i triangoli (I). Il bordo resta a bordo(z) + 5 mm, come il vetro dal guscio
function involucroTelaio(p, M, bordoM) {
  const N = Math.max(8, Math.round((M.a - M.da) / 0.06)), U = 28, dz = (M.a - M.da) / N * 0.9;
  const punti = [];
  for (let i = 0; i < p.count; i++) {
    const x = p.getX(i), y = p.getY(i), z = p.getZ(i);
    if (Math.abs(x) < M.xmax && y < M.alto && y > bordoM(z) - 0.02 && z > M.da - 0.05 && z < M.a + 0.05) punti.push(x, y, z);
  }
  const larghi = [], cima = [];
  for (let k = 0; k <= N; k++) {
    const z0 = M.da + (M.a - M.da) * k / N;
    const b = bordoM(z0) + 0.005;
    // mezza larghezza sul bordo: il |x| più grande dei punti vicini al bordo, altrimenti quella di scheda
    let w = 0;
    for (let i = 0; i < punti.length; i += 3) if (Math.abs(punti[i + 2] - z0) < dz && punti[i + 1] < b + 0.12) w = Math.max(w, Math.abs(punti[i]));
    w = w > 0.2 ? Math.min(w, M.xmax) : M.xmax * 0.85;
    larghi.push(w);
    // la cima per ogni x
    const riga = new Array(U + 1).fill(-1e9);
    for (let j = 0; j <= U; j++) {
      const x = -w + 2 * w * j / U, d = 2 * w / U * 0.75;
      for (let i = 0; i < punti.length; i += 3) if (Math.abs(punti[i + 2] - z0) < dz && Math.abs(punti[i] - x) < d) riga[j] = Math.max(riga[j], punti[i + 1]);
      riga[j] = riga[j] > -1e9 ? riga[j] + 0.012 : null;
    }
    // i buchi (nessun punto) si riempiono dai vicini; il bordo sta al bordo
    for (let j = 0; j <= U; j++) if (riga[j] === null) {
      let a = j - 1, c = j + 1;
      while (a >= 0 && riga[a] === null) a--;
      while (c <= U && riga[c] === null) c++;
      riga[j] = a < 0 ? (c <= U ? riga[c] : b + 0.3) : c > U ? riga[a] : riga[a] + (riga[c] - riga[a]) * (j - a) / (c - a);
    }
    riga[0] = b; riga[U] = b;
    cima.push(riga);
  }
  // la larghezza sul bordo cambia piano da una fetta all'altra (le guide del telaio la seguono): media su 5 fette, tre volte
  for (let giro = 0; giro < 3; giro++) {
    const l0 = larghi.slice();
    for (let k = 0; k <= N; k++) { let sm = 0, c = 0; for (let d = -2; d <= 2; d++) if (k + d >= 0 && k + d <= N) { sm += l0[k + d]; c++; } larghi[k] = sm / c; }
  }
  // liscia le cime (media su 3 fette e 3 punti, due volte), senza toccare il bordo
  for (let giro = 0; giro < 2; giro++) {
    const n = cima.map(r => r.slice());
    for (let k = 0; k <= N; k++) for (let j = 1; j < U; j++) {
      let sm = 0, c = 0;
      for (let dk = -1; dk <= 1; dk++) for (let dj = -1; dj <= 1; dj++) {
        const kk = k + dk, jj = j + dj;
        if (kk < 0 || kk > N || jj < 0 || jj > U) continue;
        sm += cima[kk][jj]; c++;
      }
      n[k][j] = Math.max(sm / c, bordoM(M.da + (M.a - M.da) * k / N) + 0.01);
    }
    for (let k = 0; k <= N; k++) for (let j = 1; j < U; j++) cima[k][j] = n[k][j];
  }
  const P = [], I = [];
  for (let k = 0; k <= N; k++) for (let j = 0; j <= U; j++) P.push(-larghi[k] + 2 * larghi[k] * j / U, cima[k][j], M.da + (M.a - M.da) * k / N);
  for (let k = 0; k < N; k++) for (let j = 0; j < U; j++) {
    const a = k * (U + 1) + j, b = a + 1, c = a + U + 1, d = c + 1;
    I.push(a, b, c, b, d, c);
  }
  return { P, I };
}

export function creaTettuccioDalFile(corpo, M, pilota = null) {
  const g = corpo.geometry, bordoM = z => spezzata(M.bordo, z);
  const zona = c => Math.abs(c.x) < M.xmax && c.y < M.alto && c.z > M.da - 0.02 && c.z < M.a + 0.02;
  if (!M.telaioFile) {
    for (let i = 1; i < M.bordo.length; i++) {
      const [z0, y0] = M.bordo[i - 1], [z1, y1] = M.bordo[i];
      const n = new THREE.Vector3(0, z1 - z0, -(y1 - y0)).normalize();
      const piano = new THREE.Plane().setFromNormalAndCoplanarPoint(n, new THREE.Vector3(0, y0, z0));
      tagliaPiano(g, piano, c => zona(c) && c.z > z0 - 0.03 && c.z < z1 + 0.03);
    }
    const sopra = c => Math.abs(c.x) < M.xmax && c.y < M.alto && c.y > bordoM(c.z) - 0.08;
    tagliaPiano(g, new THREE.Plane(new THREE.Vector3(0, 0, 1), -M.da), sopra);
    tagliaPiano(g, new THREE.Plane(new THREE.Vector3(0, 0, 1), -M.a), sopra);
  }

  // i triangoli sopra il bordo, fra parabrezza e fine del vetro, escono dal guscio e fanno il vetro
  const p = g.attributes.position, idx = g.index.array, resto = [], presi = [], v = new THREE.Vector3(), c = new THREE.Vector3();
  let I = [], P = [];
  if (M.telaioFile) ({ P, I } = involucroTelaio(p, M, bordoM));   // il telaio del file resta com'è: il vetro si stende sopra
  else {
    for (let t = 0; t < idx.length; t += 3) {
      c.set(0, 0, 0);
      for (let k = 0; k < 3; k++) c.add(v.fromBufferAttribute(p, idx[t + k]));
      c.multiplyScalar(1 / 3);
      const vetro = Math.abs(c.x) < M.xmax && c.y < M.alto && c.y > bordoM(c.z) && c.z > M.da && c.z < M.a;
      (vetro ? presi : resto).push(idx[t], idx[t + 1], idx[t + 2]);
    }
    g.setIndex(resto);

    // una maglia nuova, solo posizioni, coi vertici uguali saldati (il file li raddoppia dove cambiano le uv)
    const chiavi = new Map();
    for (const i of presi) {
      const k = Math.round(p.getX(i) * 1e4) + ',' + Math.round(p.getY(i) * 1e4) + ',' + Math.round(p.getZ(i) * 1e4);
      let j = chiavi.get(k);
      if (j === undefined) { j = P.length / 3; chiavi.set(k, j); P.push(p.getX(i), p.getY(i), p.getZ(i)); }
      I.push(j);
    }
  }
  const nv = P.length / 3, zm = (M.da + M.a) / 2, dentroV = new THREE.Vector3(0, bordoM(zm) - 0.1, zm);
  const tri = [];
  for (let t = 0; t < I.length; t += 3) {
    const [a, b, d] = [I[t], I[t + 1], I[t + 2]];
    if (a === b || b === d || a === d) continue;
    // ogni faccia guarda fuori (il guscio di Meshy è a due lati e non sempre girato bene)
    const A3 = new THREE.Vector3(P[a * 3], P[a * 3 + 1], P[a * 3 + 2]), B3 = new THREE.Vector3(P[b * 3], P[b * 3 + 1], P[b * 3 + 2]), D3 = new THREE.Vector3(P[d * 3], P[d * 3 + 1], P[d * 3 + 2]);
    const n = new THREE.Vector3().subVectors(B3, A3).cross(new THREE.Vector3().subVectors(D3, A3));
    // M.assiale (TBF, 16/12): vetro lungo come tutta la cabina: «fuori» si misura dall'asse alla stessa z del triangolo, non da un punto solo a metà
    const bar = A3.add(B3).add(D3).multiplyScalar(1 / 3);
    const fuori = M.assiale ? bar.sub(new THREE.Vector3(0, bordoM(bar.z) - 0.1, bar.z)) : bar.sub(dentroV);
    // (16/12) M.tangenti: i telai in rilievo del file (A6M) hanno fianchi quasi di taglio, che si girano a caso e fanno schegge scure nel vetro: sotto questo coseno si lasciano fuori
    if (M.tangenti && Math.abs(n.dot(fuori)) < M.tangenti * n.length() * fuori.length()) continue;
    if (n.dot(fuori) >= 0) tri.push(a, b, d); else tri.push(a, d, b);
  }
  // vicini e bordo (spigoli usati da un triangolo solo): il bordo resta fermo, il resto si liscia
  const vicini = Array.from({ length: nv }, () => new Set()), spigoli = new Map();
  for (let t = 0; t < tri.length; t += 3) for (let k = 0; k < 3; k++) {
    const a = tri[t + k], b = tri[t + (k + 1) % 3];
    vicini[a].add(b); vicini[b].add(a);
    const e = a < b ? a * nv + b : b * nv + a;
    spigoli.set(e, (spigoli.get(e) || 0) + 1);
  }
  const fermo = new Uint8Array(nv);
  for (const [e, n] of spigoli) if (n === 1) { fermo[Math.floor(e / nv)] = 1; fermo[e % nv] = 1; }
  for (let giro = 0; giro < 2 * (M.liscia ?? 6); giro++) {
    const f = giro % 2 ? -0.53 : 0.5, nuovo = P.slice();
    for (let i = 0; i < nv; i++) {
      if (fermo[i] || !vicini[i].size) continue;
      let sx = 0, sy = 0, sz = 0;
      for (const j of vicini[i]) { sx += P[j * 3]; sy += P[j * 3 + 1]; sz += P[j * 3 + 2]; }
      const m = vicini[i].size;
      nuovo[i * 3] += f * (sx / m - P[i * 3]); nuovo[i * 3 + 1] += f * (sy / m - P[i * 3 + 1]); nuovo[i * 3 + 2] += f * (sz / m - P[i * 3 + 2]);
    }
    P = nuovo;
  }
  const gv = new THREE.BufferGeometry();
  gv.setAttribute('position', new THREE.Float32BufferAttribute(P, 3));
  gv.setIndex(tri);
  gv.computeVertexNormals();
  const pos = gv.attributes.position, nor = gv.attributes.normal;
  for (let i = 0; i < nv; i++) pos.setXYZ(i, pos.getX(i) + nor.getX(i) * 0.003, pos.getY(i) + nor.getY(i) * 0.003, pos.getZ(i) + nor.getZ(i) * 0.003);

  // la sezione del vetro a una z: i punti dove i triangoli attraversano il piano, da destra a sinistra (angolo attorno
  // al centro del bordo), quelli a meno di 1 cm uno dall'altro una volta sola
  function sezione(z0) {
    const pt = [], q = [new THREE.Vector3(), new THREE.Vector3(), new THREE.Vector3()];
    for (let t = 0; t < tri.length; t += 3) {
      for (let k = 0; k < 3; k++) q[k].fromBufferAttribute(pos, tri[t + k]);
      for (let k = 0; k < 3; k++) {
        const a = q[k], b = q[(k + 1) % 3];
        if ((a.z - z0) * (b.z - z0) >= 0 || a.z === b.z) continue;
        pt.push(a.clone().lerp(b, (z0 - a.z) / (b.z - a.z)));
      }
    }
    const yc = bordoM(z0) - 0.02, ang = q2 => Math.atan2(q2.y - yc, q2.x);
    pt.sort((x, y) => ang(x) - ang(y));
    return pt.filter((q2, i) => i === 0 || q2.distanceTo(pt[i - 1]) > 0.01);
  }
  // la cima del vetro a una z (sopra la testa del pilota)
  function cimaVetro(z0) {
    let y = -1e9;
    for (let i = 0; i < nv; i++) if (Math.abs(pos.getZ(i) - z0) < 0.08 && Math.abs(pos.getX(i)) < 0.15) y = Math.max(y, pos.getY(i));
    return y > -1e9 ? y : bordoM(z0) + 0.4;
  }
  // la mezza larghezza sul bordo, a fette di 4 cm: i vertici del vetro appoggiati sul bordo, la |x| più grande, poi
  // una media su tre fette (il bordo del file è fatto di pochi triangoli)
  const passo = 0.04, nf = Math.max(2, Math.round((M.a - M.da) / passo)), w = new Array(nf + 1).fill(0);
  for (let i = 0; i < nv; i++) {
    const z = pos.getZ(i), k = Math.round((z - M.da) / (M.a - M.da) * nf);
    if (k < 0 || k > nf || pos.getY(i) > bordoM(z) + 0.012) continue;
    w[k] = Math.max(w[k], Math.abs(pos.getX(i)));
  }
  for (let k = 0; k <= nf; k++) if (!w[k]) {
    let a = k - 1, b = k + 1;
    while (a >= 0 && !w[a]) a--;
    while (b <= nf && !w[b]) b++;
    w[k] = a < 0 ? w[b] || 0.3 : b > nf ? w[a] : w[a] + (w[b] - w[a]) * (k - a) / (b - a);
  }
  const wl = w.map((_, k) => (w[Math.max(0, k - 1)] + w[k] + w[Math.min(nf, k + 1)]) / 3);
  const largo = z => {
    const f = THREE.MathUtils.clamp((z - M.da) / (M.a - M.da) * nf, 0, nf), k = Math.min(nf - 1, Math.floor(f));
    return wl[k] + (wl[k + 1] - wl[k]) * (f - k);
  };

  const gruppo = new THREE.Group();
  gruppo.name = 'Tettuccio';
  // il telaio: un tubo su ogni arco, appena fuori dal vetro, e le guide sul bordo a destra e a sinistra
  const pezzi = [];
  for (const za of M.archi) {
    const yc = bordoM(za) - 0.02, s = sezione(za).map(q2 => q2.clone().add(new THREE.Vector3(q2.x, q2.y - yc, 0).normalize().multiplyScalar(0.006)));
    if (s.length >= 3) pezzi.push(lungo(s, M.raggioTelaio ?? 0.016));
  }
  for (const l of [1, -1]) {
    const m = [];
    for (let r = 0; r <= 30; r++) { const z = M.da + 0.01 + (M.a - M.da - 0.02) * r / 30; m.push(new THREE.Vector3(l * (largo(z) + 0.004), bordoM(z) + 0.006, z)); }
    pezzi.push(lungo(m, 0.014));
  }
  const telaio = new THREE.Mesh(unisci(pezzi, false), new THREE.MeshStandardMaterial({ color: M.telaio, metalness: 0.35, roughness: 0.55 }));
  telaio.name = 'Telaio';

  // il pilota sotto la cima del vetro, con 9 cm d'aria sopra il casco (come nel P-51D)
  const z = M.pilotaZ, y = cimaVetro(z) - 0.2;
  const fondo = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.85, metalness: 0 });
  fondo.name = 'Pilota';
  const busto = pilota ? geometriaPiastra(PIASTRA_MESHY) : geometriaBusto(); busto.translate(0, y, z);
  const F = { DA: M.da, ARCO: M.arco, A: M.a, bordo: bordoM, giu: Math.min(...M.bordo.map(b => b[1])) - 0.55, PALPEBRA: M.palpebra };
  // la paratia dietro il pilota: la sezione del vetro poco prima della fine, chiusa sul bordo (vista dalle due parti)
  const paratia = [], zp = M.a - 0.015, sp = sezione(zp), cp = new THREE.Vector3(0, bordoM(zp) - 0.01, zp);
  for (let k = 1; k < sp.length; k++) for (const [a, b] of [[sp[k - 1], sp[k]], [sp[k], sp[k - 1]]]) paratia.push(cp.x, cp.y, cp.z, a.x, a.y, a.z, b.x, b.y, b.z);
  const pezziDentro = [...geometriaDentro(largo, z, F), busto];
  if (paratia.length) pezziDentro.push(piano(paratia, '#2b2e2b'));
  const dentro = new THREE.Mesh(unisci(pezziDentro), fondo);
  dentro.name = 'Pilota';
  let testa;
  // (16/12) pilotaScala: il pilota del gioco è fatto della taglia del P-51D; nelle cabine più larghe (le Meshy dei quattro aerei
  // nuovi) sarebbe sperduto, quindi la scheda ne dà la scala (1 = quella del P-51D). Si scala attorno al centro della testa.
  if (pilota) { testa = postoPilota(0, y, z); testa.scale.setScalar(M.pilotaScala || 1); }
  else {
    testa = new THREE.Mesh(geometriaTesta(), fondo);
    testa.name = 'TestaPilota';
    testa.position.set(COLLO.x, y + COLLO.y, z + COLLO.z);
  }
  const vetro = new THREE.Mesh(gv, materialeVetro());
  vetro.name = 'Vetro';
  vetro.renderOrder = 1;
  gruppo.add(dentro, testa, telaio, vetro);
  gruppo.userData.testa = [0, y, z];
  return gruppo;
}
