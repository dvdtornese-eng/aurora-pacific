// Aurora Squadron: Pacific 1942 — toglie da un'ala quello che resta di una gamba del carrello e rifà la pelle dell'ala
// in quel punto. Si usa a mano, sul file già pronto per il gioco (dopo prepara-p51.mjs / cuoci-dettagli.mjs).
//
// Davide (8/12, sul P-51D del giocatore): «Sì togli». Sotto ogni ala del P-51D, appena dentro le mitragliatrici, era
// rimasto un moncone scuro alto 26 cm: il tubo della gamba e il portello che la copre. prepara-p51.mjs aveva tagliato
// il carrello solo sotto y −1,41 (con un taglio più alto se ne andava anche la pelle dell'ala vicino alla fusoliera),
// e Meshy fa un guscio solo: la gamba esce dall'ala senza pelle sopra. Togliendola e basta resterebbe un buco.
//
// Cosa fa, per ogni ala:
// 1. Il profilo dell'ala in due SEZIONI sane, una per parte del moncone (scatola MONCONI qui sotto, x in metri del
//    gioco): raggi da un punto dentro l'ala (centro) verso il basso e il davanti, ogni mezzo grado. Di ogni punto tiene
//    posizione, normale e coordinate della texture, e divide il profilo nei pezzi della texture (una cucitura è un
//    salto delle coordinate).
// 2. Una PEZZA nuova fra le due sezioni: per ogni pezzo della texture che c'è uguale in tutte e due (la pelle di sotto,
//    spesso anche il bordo d'attacco) punti, normali e coordinate della texture si prendono a metà strada, in
//    proporzione. Un'ala dritta è fatta così (da una sezione all'altra la superficie va in linea retta). Due strisce
//    vicine hanno il bordo in comune (stessi punti), così fra l'una e l'altra non resta una fessura. La pezza sta
//    4 mm fuori dalla pelle vera: dove si sovrappone ai triangoli rimasti li copre, senza tremolii.
// 3. Via i triangoli che stanno tutti sotto la pezza (il moncone, i pezzi di pelle intorno).
// 4. I vertici rimasti fra le due sezioni vicino alla superficie dell'ala (la pelle dei triangoli che escono dalla
//    finestra, e quello che sporge ancora: un pezzetto della gamba che bucava il bordo d'attacco, una staffetta dietro)
//    vanno 2 mm sotto la superficie, con la sua normale: così niente passa sopra la pezza.
// 5. Il COLORE di quel tratto d'ala si rifà. Meshy dipinge la texture guardando il modello da fuori: sulla pelle
//    dietro al moncone ha dipinto anche il moncone (una sua «ombra» grigia e scura). Ogni punto della texture usato
//    da un triangolo fra le due sezioni (pezza, pelle rimasta, pezzetti schiacciati) prende il colore della pelle
//    alle due sezioni, alla stessa altezza del profilo, in proporzione alla distanza (una fascia di 3 cm oltre ogni
//    sezione, mediata). Ai bordi si sfuma nel colore di prima. Lo stesso per le altre due immagini del materiale
//    (metallo/ruvidità e normali). Le immagini si riscrivono come le scrive cuoci-dettagli.mjs (JPEG 84, WebP 85/80).
// I pezzi rimasti staccati li toglie poi strumenti/togli-isole.mjs (--togli): le pezze le riconosce e le lascia
// (isole.mjs, eUnaPezza). Il resto del file non cambia: stessi numeri compressi (KHR_mesh_quantization), stesso
// materiale.
//
// Dalla cartella pacifico/, con le librerie di alleggerisci-modello.mjs:
//   NODE_PATH=/tmp/gltf/node_modules node strumenti/togli-moncone.mjs src/modelli/p51d.glb            (prova, scrive niente)
//   NODE_PATH=/tmp/gltf/node_modules node strumenti/togli-moncone.mjs src/modelli/p51d.glb --scrivi
//   NODE_PATH=/tmp/gltf/node_modules node strumenti/togli-isole.mjs src/modelli/p51d.glb --togli
// Se Davide rifà il modello, le misure di MONCONI vanno rifatte (strumenti/prepara-p51.mjs ha le scatole del carrello).

import { createRequire } from 'node:module';
import { join as unisci, basename } from 'node:path';

const richiedi = createRequire(unisci(process.env.NODE_PATH || process.cwd(), 'x.js'));
const { NodeIO } = richiedi('@gltf-transform/core');
const { ALL_EXTENSIONS } = richiedi('@gltf-transform/extensions');
const { compactPrimitive } = richiedi('@gltf-transform/functions');
const sharp = richiedi('sharp');

// Per ogni file: dove stanno i monconi (metri del gioco: muso verso −z, ala destra verso +x, y in alto).
//   sezioni  |x| delle due sezioni sane, una per parte (il moncone del P-51D va da |x| 1,565 a 1,895)
//   centro   [y, z] del punto dentro l'ala da cui partono i raggi (fra pelle di sopra −0,80 e di sotto −1,10)
//   angoli   da dove a dove guardare: 0° è giù, 90° è avanti (verso il muso), in gradi
//   dietro   l'angolo più indietro della pezza (−30°: la pelle di sotto fino a z ≈ −2,18, dietro i tubicini del moncone)
//   piloni   dietro questa z (verso la coda) sotto l'ala ci sono i piloni delle bombe (P-51D: da z −1,9 a −1,1, fino a
//            60 cm sotto la pelle): lì non si toglie, non si schiaccia e non si ridipinge niente
const MONCONI = {
  'p51d.glb': { sezioni: [1.53, 1.92], centro: [-0.95, -2.30], angoli: [-45, 135], dietro: -30, piloni: -1.95, lati: [-1, 1] },
};

const argomenti = process.argv.slice(2);
const file = argomenti.find(a => !a.startsWith('--'));
const SCRIVI = argomenti.includes('--scrivi');
const conf = file && MONCONI[basename(file)];
if (!conf) { console.error(`uso: node togli-moncone.mjs modello.glb [--scrivi]   (modelli noti: ${Object.keys(MONCONI).join(', ')})`); process.exit(1); }

const FUORI = 0.004;         // la pezza sta 4 mm fuori dalla pelle vera (meno di un pixel anche nel menu)
const GIU = 0.002;           // i vertici rimasti sotto la pezza vanno 2 mm sotto la pelle: 6 mm sotto la pezza
const PASSO = 0.5;           // gradi fra un raggio e l'altro
const SALTO = 0.01;          // un salto più grande nelle coordinate della texture è una cucitura
const MEZZO_PEZZO = 24;      // fino a 12° (24 raggi) di un altro pezzo in mezzo a un pezzo: è lo zig-zag di una cucitura
const PUNTI_SEZIONE = 0.02;  // un punto della pezza ogni 2 cm lungo il profilo
const PUNTI_APERTURA = 0.05; // e ogni 5 cm da una sezione all'altra
const SOPRA = 100;           // una striscia che comincia oltre i 100° è già pelle di sopra: lì il moncone non arriva
const SPORGE = 0.004;        // un vertice più di 4 mm fuori dalla superficie dell'ala si schiaccia
const STORTO = 35;           // e anche uno a meno di 3 cm (PELLE) con la normale girata più di 35° da quella dell'ala
// il colore (passo 5)
const FASCIA = [0, 0.01, 0.02, 0.03];  // dove si legge il colore di una sezione: sulla sezione e 1, 2, 3 cm più in là
const SFUMA_F = 0.08;        // dentro l'8% della distanza fra le sezioni il colore nuovo entra piano piano
const SFUMA_G = 4;           // e così entro 4° dall'inizio e dalla fine del profilo
const SFUMA_Z = 0.02;        // e entro 2 cm dai piloni
const PELLE = 0.03;          // si ridipinge solo la pelle: un punto a più di 3 cm dalla superficie dell'ala è altro
const QUALITA = { colore: 84, metallo: 85, normali: 80 };  // come strumenti/cuoci-dettagli.mjs

const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
const doc = await io.read(file);
const nodi = doc.getRoot().listNodes().filter(n => n.getMesh());
if (nodi.length !== 1 || nodi[0].getMesh().listPrimitives().length !== 1) throw new Error('mi aspettavo una maglia sola');
const nodo = nodi[0], prim = nodo.getMesh().listPrimitives()[0];
const M = nodo.getWorldMatrix();
// solo scala uguale sui tre assi e spostamento (come lo scrive quantize): così le normali non cambiano
const S = M[0];
if ([M[1], M[2], M[4], M[6], M[8], M[9]].some(v => Math.abs(v) > 1e-9) || Math.abs(M[5] - S) > 1e-9 || Math.abs(M[10] - S) > 1e-9) throw new Error('matrice del nodo non è solo scala + spostamento');
const T = [M[12], M[13], M[14]];

const POS = prim.getAttribute('POSITION'), NOR = prim.getAttribute('NORMAL'), UV = prim.getAttribute('TEXCOORD_0');
const nv = POS.getCount();
const pos = new Float64Array(nv * 3), nor = new Float64Array(nv * 3), uv = new Float64Array(nv * 2);
{
  const v = [0, 0, 0], w = [0, 0];
  for (let i = 0; i < nv; i++) {
    POS.getElement(i, v); for (let a = 0; a < 3; a++) pos[i * 3 + a] = v[a] * S + T[a];
    NOR.getElement(i, v); const l = Math.hypot(...v) || 1; for (let a = 0; a < 3; a++) nor[i * 3 + a] = v[a] / l;
    UV.getElement(i, w); uv[i * 2] = w[0]; uv[i * 2 + 1] = w[1];
  }
}
const ind = Array.from(prim.getIndices().getArray());
const nt = ind.length / 3;

const [CY, CZ] = conf.centro;
const rad = g => g * Math.PI / 180;
// direzione del raggio nel piano y-z: 0° giù, 90° avanti (−z)
const dir = g => [0, -Math.cos(rad(g)), -Math.sin(rad(g))];
const angolo = (y, z) => Math.atan2(-(z - CZ), -(y - CY)) * 180 / Math.PI;

// un raggio da (x, CY, CZ) nel piano x = cost. contro i triangoli che passano per quella x
function sezione(x) {
  const lista = [];
  for (let t = 0; t < nt; t++) {
    const a = ind[t * 3], b = ind[t * 3 + 1], c = ind[t * 3 + 2];
    const xa = pos[a * 3], xb = pos[b * 3], xc = pos[c * 3];
    if (Math.min(xa, xb, xc) <= x && Math.max(xa, xb, xc) >= x) lista.push(t);
  }
  const punti = [];
  for (let g = conf.angoli[0]; g <= conf.angoli[1] + 1e-9; g += PASSO) {
    const o = [x, CY, CZ], d = dir(g);
    let meglio = null;
    for (const t of lista) {
      const a = ind[t * 3], b = ind[t * 3 + 1], c = ind[t * 3 + 2];
      const e1 = [0, 1, 2].map(k => pos[b * 3 + k] - pos[a * 3 + k]), e2 = [0, 1, 2].map(k => pos[c * 3 + k] - pos[a * 3 + k]);
      const p = [d[1] * e2[2] - d[2] * e2[1], d[2] * e2[0] - d[0] * e2[2], d[0] * e2[1] - d[1] * e2[0]];
      const det = e1[0] * p[0] + e1[1] * p[1] + e1[2] * p[2];
      if (Math.abs(det) < 1e-14) continue;
      const s = [0, 1, 2].map(k => o[k] - pos[a * 3 + k]);
      const u = (s[0] * p[0] + s[1] * p[1] + s[2] * p[2]) / det; if (u < 0 || u > 1) continue;
      const q = [s[1] * e1[2] - s[2] * e1[1], s[2] * e1[0] - s[0] * e1[2], s[0] * e1[1] - s[1] * e1[0]];
      const v = (d[0] * q[0] + d[1] * q[1] + d[2] * q[2]) / det; if (v < 0 || u + v > 1) continue;
      const r = (e2[0] * q[0] + e2[1] * q[1] + e2[2] * q[2]) / det; if (r <= 1e-6) continue;
      if (!meglio || r < meglio.r) meglio = { r, t, u, v };
    }
    if (!meglio) { punti.push({ g, r: null }); continue; }
    const { r, t, u, v } = meglio, w0 = 1 - u - v;
    const [a, b, c] = [ind[t * 3], ind[t * 3 + 1], ind[t * 3 + 2]];
    const mix = (arr, k, n) => Array.from({ length: n }, (_, j) => w0 * arr[a * k + j] + u * arr[b * k + j] + v * arr[c * k + j]);
    const n = mix(nor, 3, 3), ln = Math.hypot(...n) || 1;
    punti.push({ g, r, p: [x, CY + d[1] * r, CZ + d[2] * r], n: n.map(q => q / ln), uv: mix(uv, 2, 2) });
  }
  // i pezzi della texture lungo il profilo
  let pezzi = [];
  let cur = null;
  for (let i = 0; i < punti.length; i++) {
    const P = punti[i], Q = punti[i - 1];
    const salta = !P.r || !Q || !Q.r || Math.hypot(P.uv[0] - Q.uv[0], P.uv[1] - Q.uv[1]) > SALTO;
    if (salta) { if (cur) pezzi.push(cur); cur = P.r ? { da: i, a: i } : null; }
    else cur.a = i;
  }
  if (cur) pezzi.push(cur);
  // una cucitura che fa zig-zag lascia in mezzo a un pezzo qualche punto di un altro (pochi gradi): se dopo il pezzo
  // riprende, è lo stesso pezzo, e quei punti prendono coordinate della texture a metà strada
  const uniti = [];
  for (const pz of pezzi) {
    // il pezzo lungo più vicino all'indietro, saltando quelli corti in mezzo
    let k = uniti.length - 1;
    while (k >= 0 && uniti[k].a - uniti[k].da < MEZZO_PEZZO && pz.da - uniti[k].a <= MEZZO_PEZZO) k--;
    const prima = uniti[k];
    if (prima) {
      const A = punti[prima.a], B = punti[pz.da], buco = pz.da - prima.a;
      const pieni = punti.slice(prima.a, pz.da + 1).every(P => P.r);
      if (buco <= MEZZO_PEZZO && pieni && Math.hypot(A.uv[0] - B.uv[0], A.uv[1] - B.uv[1]) < 0.03) {
        for (let j = 1; j < buco; j++) { const f = j / buco; punti[prima.a + j].uv = [0, 1].map(q => A.uv[q] * (1 - f) + B.uv[q] * f); }
        prima.a = pz.a;
        uniti.length = k + 1;
        continue;
      }
    }
    uniti.push({ ...pz });
  }
  if (process.env.DEBUG) console.log(`sezione ${x}:`, uniti.map(pz => `${punti[pz.da].g}…${punti[pz.a].g} (${punti[pz.da].uv.map(q => q.toFixed(3))}→${punti[pz.a].uv.map(q => q.toFixed(3))})`).join('  '));
  // i pezzi corti rimasti fra due pezzi diversi non servono (non sono pelle da rifare)
  pezzi = uniti.filter(pz => pz.a - pz.da >= MEZZO_PEZZO);
  return { x, punti, pezzi };
}

// un tratto del profilo [da, a] (indici dei punti) rifatto con n punti a distanze uguali lungo la linea
function ricampiona(sez, da, a, n) {
  const P = sez.punti.slice(da, a + 1), lun = [0];
  for (let i = 1; i < P.length; i++) lun.push(lun[i - 1] + Math.hypot(P[i].p[1] - P[i - 1].p[1], P[i].p[2] - P[i - 1].p[2]));
  const tot = lun[lun.length - 1], fuori = [];
  for (let k = 0; k < n; k++) {
    const l = tot * k / (n - 1);
    let i = 1; while (i < P.length - 1 && lun[i] < l) i++;
    const f = lun[i] === lun[i - 1] ? 0 : Math.min(1, Math.max(0, (l - lun[i - 1]) / (lun[i] - lun[i - 1])));
    const m = (A, B) => A.map((q, j) => q * (1 - f) + B[j] * f);
    fuori.push({ p: m(P[i - 1].p, P[i].p), n: m(P[i - 1].n, P[i].n), uv: m(P[i - 1].uv, P[i].uv), g: P[i - 1].g * (1 - f) + P[i].g * f });
  }
  return { punti: fuori, lunghezza: tot };
}

// la superficie dell'ala fra due sezioni A e B: per una frazione f della distanza (0 in A, 1 in B) e un angolo g, la
// distanza dal centro e la normale, in proporzione; null dove una delle sezioni non trova la pelle
function superficieFra(A, B) {
  return (f, g) => {
    const i = Math.max(0, Math.min(A.punti.length - 1, Math.floor((g - conf.angoli[0]) / PASSO)));
    const j = Math.min(i + 1, A.punti.length - 1);
    const h = Math.max(0, Math.min(1, (g - A.punti[i].g) / PASSO));
    const r = (S2, k) => S2.punti[k].r;
    if ([r(A, i), r(A, j), r(B, i), r(B, j)].some(q => !q)) return null;
    const ra = r(A, i) * (1 - h) + r(A, j) * h, rb = r(B, i) * (1 - h) + r(B, j) * h;
    const n = [0, 1, 2].map(q => (A.punti[i].n[q] * (1 - h) + A.punti[j].n[q] * h) * (1 - f) + (B.punti[i].n[q] * (1 - h) + B.punti[j].n[q] * h) * f);
    return { r: ra * (1 - f) + rb * f, n };
  };
}

const nuoviPos = [], nuoviNor = [], nuoviUv = [], nuoviTri = [];
const via = new Uint8Array(nt);
const spostati = new Map();
const finestre = [];
const indiceDi = (g) => Math.round((g - conf.angoli[0]) / PASSO);

for (const lato of conf.lati) {
  const [xa, xb] = conf.sezioni.map(x => x * lato);
  const A = sezione(xa), B = sezione(xb);
  const nome = lato < 0 ? 'ala sinistra' : 'ala destra';
  const descrivi = (sez, pz) => `${sez.punti[pz.da].g}°…${sez.punti[pz.a].g}° (uv ${sez.punti[pz.da].uv.map(q => q.toFixed(3)).join(' ')})`;
  // il pezzo della pelle di sotto: quello che contiene il raggio a 30° (giù e un po' avanti)
  const di = (sez, g) => sez.pezzi.findIndex(pz => sez.punti[pz.da].g <= g && sez.punti[pz.a].g >= g);
  let ia = di(A, 30), ib = di(B, 30);
  if (ia < 0 || ib < 0) throw new Error(`${nome}: a 30° una delle due sezioni non trova la pelle`);
  const strisce = [];
  for (;;) {
    const pa = A.pezzi[ia], pb = B.pezzi[ib];
    if (!pa || !pb) break;
    if (strisce.length && Math.min(A.punti[pa.da].g, B.punti[pb.da].g) > SOPRA) break;
    // stesso pezzo della texture nelle due sezioni? (le coordinate cambiano poco da una all'altra)
    const vicino = (P, Q) => Math.hypot(P.uv[0] - Q.uv[0], P.uv[1] - Q.uv[1]) < 0.06;
    if (strisce.length && !(vicino(A.punti[pa.da], B.punti[pb.da]) && vicino(A.punti[pa.a], B.punti[pb.a]))) break;
    const pz = [pa, pb].map(p => ({ ...p }));
    // dietro non oltre conf.dietro
    if (!strisce.length) for (const [s, p] of [[A, pz[0]], [B, pz[1]]]) p.da = Math.max(p.da, indiceDi(conf.dietro));
    strisce.push(pz);
    console.log(`${nome}: striscia ${strisce.length}  sezione ${Math.abs(xa)}: ${descrivi(A, pz[0])}  sezione ${Math.abs(xb)}: ${descrivi(B, pz[1])}`);
    ia++; ib++;
  }
  // due strisce di seguito (una finisce al raggio prima di quello dove comincia l'altra) hanno il bordo in comune: a metà
  // fra i due raggi, così fra l'una e l'altra non resta una fessura di mezzo grado
  for (let k = 1; k < strisce.length; k++) for (const [q, sez] of [[0, A], [1, B]]) {
    const fine = strisce[k - 1][q].a, inizio = strisce[k][q].da;
    if (inizio - fine !== 1) continue;
    const m = sez.punti[fine].p.map((v, j) => (v + sez.punti[inizio].p[j]) / 2);
    strisce[k - 1][q].pFine = m; strisce[k][q].pInizio = m;
  }
  // la pezza: per ogni striscia una griglia (lungo il profilo × da una sezione all'altra)
  const K = Math.max(2, Math.ceil(Math.abs(xb - xa) / PUNTI_APERTURA));
  for (const [pa, pb] of strisce) {
    const lunga = Math.max(ricampiona(A, pa.da, pa.a, 2).lunghezza, ricampiona(B, pb.da, pb.a, 2).lunghezza);
    const N = Math.max(2, Math.ceil(lunga / PUNTI_SEZIONE) + 1);
    const ra = ricampiona(A, pa.da, pa.a, N).punti, rb = ricampiona(B, pb.da, pb.a, N).punti;
    for (const [r, p] of [[ra, pa], [rb, pb]]) {
      if (p.pInizio) r[0].p = p.pInizio;
      if (p.pFine) r[N - 1].p = p.pFine;
    }
    const base = nuoviPos.length / 3;
    for (let k = 0; k <= K; k++) {
      const f = k / K;
      for (let i = 0; i < N; i++) {
        const P = ra[i], Q = rb[i];
        const p = P.p.map((q, j) => q * (1 - f) + Q.p[j] * f);
        // FUORI (4 mm) fuori, lungo il raggio dal centro
        const dy = p[1] - CY, dz = p[2] - CZ, l = Math.hypot(dy, dz);
        p[1] += dy / l * FUORI; p[2] += dz / l * FUORI;
        const n = P.n.map((q, j) => q * (1 - f) + Q.n[j] * f), ln = Math.hypot(...n) || 1;
        nuoviPos.push(...p); nuoviNor.push(...n.map(q => q / ln)); nuoviUv.push(...P.uv.map((q, j) => q * (1 - f) + Q.uv[j] * f));
      }
    }
    // giro dei triangoli come la pelle: la normale geometrica verso fuori (verso dove guarda il raggio)
    for (let k = 0; k < K; k++) for (let i = 0; i < N - 1; i++) {
      const a = base + k * N + i, b = a + 1, c = a + N, d = c + 1;
      for (const tri of [[a, b, d], [a, d, c]]) {
        const [p0, p1, p2] = tri.map(v => nuoviPos.slice(v * 3, v * 3 + 3));
        const e1 = p1.map((q, j) => q - p0[j]), e2 = p2.map((q, j) => q - p0[j]);
        const ng = [e1[1] * e2[2] - e1[2] * e2[1], e1[2] * e2[0] - e1[0] * e2[2], e1[0] * e2[1] - e1[1] * e2[0]];
        const fuori = [0, p0[1] - CY, p0[2] - CZ];
        nuoviTri.push(...(ng[1] * fuori[1] + ng[2] * fuori[2] >= 0 ? tri : [tri[0], tri[2], tri[1]]));
      }
    }
  }
  // dove arriva la pezza, per ogni x: angoli da/a fra le due sezioni
  const gDa = (f) => A.punti[strisce[0][0].da].g * (1 - f) + B.punti[strisce[0][1].da].g * f;
  const gA = (f) => A.punti[strisce.at(-1)[0].a].g * (1 - f) + B.punti[strisce.at(-1)[1].a].g * f;
  const fx = x => (x - xa) / (xb - xa);
  const sotto = i => {
    const f = fx(pos[i * 3]);
    if (f < 0.01 || f > 0.99) return false;
    const g = angolo(pos[i * 3 + 1], pos[i * 3 + 2]);
    return g >= gDa(f) + 0.5 && g <= gA(f) - 0.5;
  };
  let quanti = 0;
  for (let t = 0; t < nt; t++) if (!via[t] && sotto(ind[t * 3]) && sotto(ind[t * 3 + 1]) && sotto(ind[t * 3 + 2])) { via[t] = 1; quanti++; }
  // la superficie dell'ala fra le due sezioni (stesso angolo, distanza dal centro in proporzione) e chi ne sporge
  const superficie = superficieFra(A, B);
  const usati = new Set();
  for (let t = 0; t < nt; t++) if (!via[t]) for (let k = 0; k < 3; k++) usati.add(ind[t * 3 + k]);
  // Ogni vertice rimasto fra le sezioni, davanti ai piloni e a meno di 3 cm sotto la superficie va GIU (2 mm) sotto la
  // superficie, con la normale della superficie:
  //   la pelle (a ±4 mm dalla superficie, girata come lei): i suoi triangoli escono dalla finestra fino alla pelle
  //     intorno; lasciati dov'erano, a 1-5 mm sopra la superficie fatta in proporzione, passavano sopra la pezza e si
  //     vedevano come una macchia più chiara (P-51D 8/12); con la normale della superficie la luce corre liscia
  //   il resto (più fuori, poco più dentro, o girato di traverso: la punta della gamba che bucava il bordo d'attacco, la
  //     staffetta dietro il moncone, una scatolina di 4 cm mezza dentro e mezza fuori): schiacciarne solo una parte
  //     lascerebbe facce in piedi fra il vertice spostato e quello no
  // DEBUG=1 conta i triangoli rimasti che passano ancora sopra la pezza.
  let schiacciati = 0, lisciati = 0, fuori = 0, dentro = 0;
  for (const i of usati) {
    const f = fx(pos[i * 3]);
    if (f < 0 || f > 1) continue;
    // dietro a conf.piloni sotto l'ala ci sono i piloni per le bombe, che restano
    if (pos[i * 3 + 2] > conf.piloni) continue;
    const g = angolo(pos[i * 3 + 1], pos[i * 3 + 2]);
    if (g < conf.angoli[0] || g > conf.angoli[1] - PASSO) continue;
    const s = superficie(f, g);
    if (!s) continue;
    const dy = pos[i * 3 + 1] - CY, dz = pos[i * 3 + 2] - CZ, r = Math.hypot(dy, dz);
    const scarto = r - s.r;
    if (scarto < -PELLE) continue;   // ben dentro l'ala: non si vede
    const ls = Math.hypot(...s.n) || 1;
    const storto = Math.acos(Math.max(-1, Math.min(1, (nor[i * 3] * s.n[0] + nor[i * 3 + 1] * s.n[1] + nor[i * 3 + 2] * s.n[2]) / ls))) * 180 / Math.PI;
    const k = (s.r - GIU) / r;
    if (Math.abs(scarto) <= SPORGE && storto <= STORTO) {
      spostati.set(i, { y: CY + dy * k, z: CZ + dz * k, n: s.n });
      lisciati++;
      continue;
    }
    fuori = Math.max(fuori, scarto); dentro = Math.min(dentro, scarto);
    spostati.set(i, { y: CY + dy * k, z: CZ + dz * k, n: s.n });
    schiacciati++;
  }
  console.log(`${nome}: ${quanti} triangoli via, pezza di ${strisce.length} strisce; ${schiacciati} vertici schiacciati sulla superficie (da ${(fuori * 100).toFixed(1)} cm fuori a ${(-dentro * 100).toFixed(1)} cm dentro), ${lisciati} della pelle con la normale della superficie`);
  // controllo: un triangolo rimasto che dentro la finestra passa sopra la pezza si vede al posto suo
  if (process.env.DEBUG) {
    const dopo = (i, a) => { const s = spostati.get(i); return a === 1 && s ? s.y : a === 2 && s ? s.z : pos[i * 3 + a]; };
    const sopra = [];
    for (let t = 0; t < nt; t++) {
      if (via[t]) continue;
      const v = [0, 1, 2].map(k => ind[t * 3 + k]);
      const xs = v.map(i => fx(pos[i * 3]));
      if (Math.max(...xs) < 0 || Math.min(...xs) > 1) continue;
      let peggio = -1, dove = null;
      for (let a = 0; a <= 12; a++) for (let b = 0; a + b <= 12; b++) {
        const w = [a / 12, b / 12, 1 - (a + b) / 12];
        const p = [0, 1, 2].map(q => w[0] * dopo(v[0], q) + w[1] * dopo(v[1], q) + w[2] * dopo(v[2], q));
        const f = fx(p[0]); if (f < 0 || f > 1 || p[2] > conf.piloni) continue;
        const g = angolo(p[1], p[2]); if (g < gDa(f) || g > gA(f)) continue;
        const s = superficie(f, g); if (!s) continue;
        const su = Math.hypot(p[1] - CY, p[2] - CZ) - s.r - FUORI;
        if (su > peggio) { peggio = su; dove = [f.toFixed(2), g.toFixed(1)]; }
      }
      if (peggio > 0) sopra.push([t, peggio, dove]);
    }
    sopra.sort((a, b) => b[1] - a[1]);
    console.log(`${nome}: ${sopra.length} triangoli rimasti passano sopra la pezza; i peggiori:`, sopra.slice(0, 12).map(([t, s, d]) => `${t} ${(s * 1000).toFixed(1)}mm @f${d[0]} g${d[1]}`).join(', '));
  }
  // per il colore (passo 5): le sezioni della fascia oltre A (verso la fusoliera) e oltre B (verso l'estremità)
  finestre.push({ nome, xa, xb, superficie, fasciaA: FASCIA.map(d => d ? sezione(xa - lato * d) : A), fasciaB: FASCIA.map(d => d ? sezione(xb + lato * d) : B) });
}

const restano = [];
for (let t = 0; t < nt; t++) if (!via[t]) restano.push(ind[t * 3], ind[t * 3 + 1], ind[t * 3 + 2]);
const aggiunti = nuoviPos.length / 3;
const tutti = restano.concat(nuoviTri.map(v => v + nv));
console.log(`in tutto: ${nt} → ${tutti.length / 3} triangoli (${nt - restano.length / 3} via, ${nuoviTri.length / 3} della pezza), ${aggiunti} vertici nuovi`);

// ---- passo 5: il colore ----
// tutti i vertici come stanno dopo i passi 1-4 (quelli schiacciati al loro posto nuovo, la pezza in fondo)
const posF = new Float64Array((nv + aggiunti) * 3), uvF = new Float64Array((nv + aggiunti) * 2);
posF.set(pos); uvF.set(uv); posF.set(nuoviPos, nv * 3); uvF.set(nuoviUv, nv * 2);
for (const [i, s] of spostati) { posF[i * 3 + 1] = s.y; posF[i * 3 + 2] = s.z; }
const ntF = tutti.length / 3;

// un'immagine del materiale ridipinta fra le sezioni; torna l'immagine nuova (stesso formato) o null se non cambia
async function ridipingi(tex, quale) {
  const { data, info } = await sharp(Buffer.from(tex.getImage()), { limitInputPixels: false }).raw().toBuffer({ resolveWithObject: true });
  const W = info.width, H = info.height, C = info.channels;
  const prima = Uint8Array.from(data), dopo = data;
  // il colore dell'immagine di prima in un punto della texture (fra i quattro texel vicini)
  const leggi = (u, v) => {
    const x = Math.min(W - 1, Math.max(0, u * W - 0.5)), y = Math.min(H - 1, Math.max(0, v * H - 0.5));
    const x0 = Math.floor(x), y0 = Math.floor(y), x1 = Math.min(W - 1, x0 + 1), y1 = Math.min(H - 1, y0 + 1), fx = x - x0, fy = y - y0;
    const c = new Float64Array(C);
    for (let q = 0; q < C; q++) c[q] = (prima[(y0 * W + x0) * C + q] * (1 - fx) + prima[(y0 * W + x1) * C + q] * fx) * (1 - fy)
      + (prima[(y1 * W + x0) * C + q] * (1 - fx) + prima[(y1 * W + x1) * C + q] * fx) * fy;
    return c;
  };
  // i texel di un triangolo (quelli col centro dentro), con le tre coordinate baricentriche
  const texel = (t, fai) => {
    const v = [tutti[t * 3], tutti[t * 3 + 1], tutti[t * 3 + 2]];
    const [ax, bx, cx] = v.map(i => uvF[i * 2] * W), [ay, by, cy] = v.map(i => uvF[i * 2 + 1] * H);
    const area = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay);
    if (Math.abs(area) < 1e-12) return;
    const x0 = Math.max(0, Math.floor(Math.min(ax, bx, cx))), x1 = Math.min(W - 1, Math.ceil(Math.max(ax, bx, cx)));
    const y0 = Math.max(0, Math.floor(Math.min(ay, by, cy))), y1 = Math.min(H - 1, Math.ceil(Math.max(ay, by, cy)));
    for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
      const px = x + 0.5, py = y + 0.5;
      const w0 = ((bx - px) * (cy - py) - (cx - px) * (by - py)) / area;
      const w1 = ((cx - px) * (ay - py) - (ax - px) * (cy - py)) / area;
      const w2 = 1 - w0 - w1;
      if (w0 >= -1e-9 && w1 >= -1e-9 && w2 >= -1e-9) fai(y * W + x, w0, w1, w2, v);
    }
  };
  // quali texel usa il modello: gli altri sono il bordo vuoto fra i pezzi della texture
  const usato = new Uint8Array(W * H);
  for (let t = 0; t < ntF; t++) texel(t, k => { usato[k] = 1; });
  const dipinto = new Uint8Array(W * H);
  let quanti = 0, cambio = 0;
  for (const fin of finestre) {
    // il colore di ogni raggio delle sezioni della fascia, e la loro media a un angolo
    const colori = fasce => fasce.map(sez => sez.punti.map(P => (P.r ? leggi(P.uv[0], P.uv[1]) : null)));
    const cA = colori(fin.fasciaA), cB = colori(fin.fasciaB);
    const media = (cols, g) => {
      const out = new Float64Array(C); let n = 0;
      const x = (g - conf.angoli[0]) / PASSO, i = Math.max(0, Math.min(cols[0].length - 1, Math.floor(x))), j = Math.min(i + 1, cols[0].length - 1), h = Math.max(0, Math.min(1, x - i));
      for (const c of cols) {
        const a = c[i], b = c[j];
        if (!a && !b) continue;
        for (let q = 0; q < C; q++) out[q] += a && b ? a[q] * (1 - h) + b[q] * h : (a || b)[q];
        n++;
      }
      if (!n) return null;
      for (let q = 0; q < C; q++) out[q] /= n;
      return out;
    };
    const [g0, g1] = conf.angoli, xmin = Math.min(fin.xa, fin.xb), xmax = Math.max(fin.xa, fin.xb);
    for (let t = 0; t < ntF; t++) {
      const v = [tutti[t * 3], tutti[t * 3 + 1], tutti[t * 3 + 2]];
      if (Math.max(...v.map(i => posF[i * 3])) < xmin || Math.min(...v.map(i => posF[i * 3])) > xmax) continue;
      if (Math.min(...v.map(i => posF[i * 3 + 2])) > conf.piloni) continue;
      texel(t, (k, w0, w1, w2) => {
        const P = [0, 1, 2].map(a => w0 * posF[v[0] * 3 + a] + w1 * posF[v[1] * 3 + a] + w2 * posF[v[2] * 3 + a]);
        const f = (P[0] - fin.xa) / (fin.xb - fin.xa);
        if (f <= 0 || f >= 1 || P[2] >= conf.piloni) return;
        const g = angolo(P[1], P[2]);
        if (g <= g0 || g >= g1) return;
        const s = fin.superficie(f, g);
        if (!s || Math.abs(Math.hypot(P[1] - CY, P[2] - CZ) - s.r) > PELLE) return;
        const a = media(cA, g), b = media(cB, g);
        if (!a || !b) return;
        // dentro, il colore nuovo; ai bordi si sfuma in quello di prima. Le normali no: sono girate come i pezzi della
        // texture, e mescolare quelle di due pezzi diversi (il pezzo dietro una cucitura) storce la luce. Lì la pelle
        // diventa liscia (la normale dritta fuori), come è quasi dappertutto intorno.
        const w = Math.max(0, Math.min(1, f / SFUMA_F, (1 - f) / SFUMA_F, (g - g0) / SFUMA_G, (g1 - g) / SFUMA_G, (conf.piloni - P[2]) / SFUMA_Z));
        const c = new Float64Array(C);
        for (let q = 0; q < C; q++) {
          const nuovo = quale === 'normali' ? ([127.5, 127.5, 255][q] ?? prima[k * C + q]) : a[q] * (1 - f) + b[q] * f;
          c[q] = nuovo * w + prima[k * C + q] * (1 - w);
        }
        if (quale === 'normali') {
          // una normale (rosso, verde, blu = x, y, z da 0 a 255) torna lunga 1
          const n = [0, 1, 2].map(q => c[q] / 127.5 - 1), l = Math.hypot(...n) || 1;
          for (let q = 0; q < 3; q++) c[q] = (n[q] / l + 1) * 127.5;
        }
        for (let q = 0; q < C; q++) {
          const nuovo = Math.max(0, Math.min(255, Math.round(c[q])));
          cambio += Math.abs(nuovo - prima[k * C + q]);
          dopo[k * C + q] = nuovo;
        }
        if (!dipinto[k]) { dipinto[k] = 1; quanti++; }
      });
    }
  }
  // il bordo vuoto intorno ai texel ridipinti prende il loro colore (le mipmap e il filtro della scheda video lo leggono),
  // ma solo dove non tocca texel usati e non ridipinti (un altro pezzo della texture lì accanto)
  let riempiti = 0;
  for (let giro = 0; giro < 2; giro++) {
    const nuovi = [];
    for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
      const k = y * W + x;
      if (usato[k] || dipinto[k]) continue;
      const somma = new Float64Array(C); let n = 0, altro = false;
      for (let dy = -1; dy <= 1; dy++) for (let dx = -1; dx <= 1; dx++) {
        const xx = x + dx, yy = y + dy;
        if ((!dx && !dy) || xx < 0 || yy < 0 || xx >= W || yy >= H) continue;
        const j = yy * W + xx;
        if (dipinto[j]) { for (let q = 0; q < C; q++) somma[q] += dopo[j * C + q]; n++; }
        else if (usato[j]) altro = true;
      }
      if (n && !altro) nuovi.push([k, somma.map(q => Math.round(q / n))]);
    }
    for (const [k, c] of nuovi) { for (let q = 0; q < C; q++) dopo[k * C + q] = c[q]; dipinto[k] = 1; riempiti++; }
  }
  console.log(`  ${quale} ${W}×${H}: ${quanti} texel ridipinti (in media ${(cambio / Math.max(1, quanti * C)).toFixed(1)} su 255), ${riempiti} nel bordo vuoto intorno`);
  if (!quanti) return null;
  const crudo = { raw: { width: W, height: H, channels: C } };
  const tipo = tex.getMimeType();
  if (tipo === 'image/jpeg') return sharp(dopo, crudo).jpeg({ quality: QUALITA[quale], mozjpeg: true }).toBuffer();
  if (tipo === 'image/webp') return sharp(dopo, crudo).webp({ quality: QUALITA[quale] }).toBuffer();
  if (tipo === 'image/png') return sharp(dopo, crudo).png().toBuffer();
  throw new Error(`immagine ${quale} in un formato che non so riscrivere: ${tipo}`);
}

const mat = prim.getMaterial();
const immagini = [['colore', mat.getBaseColorTexture()], ['metallo', mat.getMetallicRoughnessTexture()], ['normali', mat.getNormalTexture()]].filter(([, t]) => t);
console.log('colore fra le sezioni:');
const rifatte = [];
for (const [quale, tex] of immagini) rifatte.push([quale, tex, await ridipingi(tex, quale)]);
if (!SCRIVI) { console.log('prova: niente scritto (ripetere con --scrivi)'); process.exit(0); }
for (const [quale, tex, img] of rifatte) if (img) {
  console.log(`  ${quale}: ${(tex.getImage().length / 1024).toFixed(0)} → ${(img.length / 1024).toFixed(0)} KB`);
  tex.setImage(new Uint8Array(img));
}

// i numeri compressi come nel file: posizioni e normali interi a 16 bit (−32767…32767), texture 0…65535
const tipoDi = (acc) => acc.getArray().constructor;
const nuovo = (acc, k, conti) => {
  const arr = new (tipoDi(acc))((nv + aggiunti) * k);
  arr.set(acc.getArray());
  conti(arr);
  acc.setArray(arr);
};
const intero = (q, max) => Math.max(-max, Math.min(max, Math.round(q * max)));
if (!POS.getNormalized() || !NOR.getNormalized() || !UV.getNormalized()) throw new Error('mi aspettavo attributi normalizzati');
nuovo(POS, 3, arr => {
  for (const [i, s] of spostati) { arr[i * 3 + 1] = intero((s.y - T[1]) / S, 32767); arr[i * 3 + 2] = intero((s.z - T[2]) / S, 32767); }
  for (let i = 0; i < aggiunti; i++) for (let a = 0; a < 3; a++) arr[(nv + i) * 3 + a] = intero((nuoviPos[i * 3 + a] - T[a]) / S, 32767);
});
nuovo(NOR, 3, arr => {
  for (const [i, s] of spostati) for (let a = 0; a < 3; a++) arr[i * 3 + a] = intero(s.n[a] / (Math.hypot(...s.n) || 1), 32767);
  for (let i = 0; i < aggiunti; i++) for (let a = 0; a < 3; a++) arr[(nv + i) * 3 + a] = intero(nuoviNor[i * 3 + a], 32767);
});
nuovo(UV, 2, arr => {
  for (let i = 0; i < aggiunti; i++) for (let a = 0; a < 2; a++) arr[(nv + i) * 2 + a] = Math.max(0, Math.min(65535, Math.round(nuoviUv[i * 2 + a] * 65535)));
});
const I = prim.getIndices();
I.setArray(nv + aggiunti > 65535 ? new Uint32Array(tutti) : new (I.getArray().constructor)(tutti));
compactPrimitive(prim);
await io.write(file, doc);
console.log(`scritto ${file}: ${tutti.length / 3} triangoli, ${prim.getAttribute('POSITION').getCount()} vertici`);
