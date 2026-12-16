// Aurora Squadron: Pacific 1942 — alleggerisce un modello scaricato da Sketchfab per il telefono e scrive un GLB con
// UNA sola maglia e UN solo materiale: le texture del modello finiscono in un'unica immagine (atlante, 1024 px; con
// ATLANTE=512 più piccola), poi tutti i pezzi si fondono e si semplificano fino ai triangoli voluti. Così ogni nave o
// aereo è una sola chiamata di disegno (e si può disegnare a istanze) con le sue texture vere, e il file pesa qualche
// centinaio di kB invece di decine di MB. (Prima i colori delle texture si scrivevano solo nei vertici: a macchie.)
//
// Non fa parte della build: si usa a mano, una volta, quando cambia un modello (librerie in una cartella a parte):
//   mkdir /tmp/gltf && cd /tmp/gltf && npm i @gltf-transform/core@4 @gltf-transform/extensions@4 \
//     @gltf-transform/functions@4 meshoptimizer sharp
//   NODE_PATH=/tmp/gltf/node_modules node alleggerisci-modello.mjs originale.glb uscita.glb TRIANGOLI [togli,nodi]
// Con ALLINEA=1 il modello si raddrizza da solo: alcuni file arrivano girati di traverso (l'aereo inclinato di 40°).
// Si cercano gli assi principali della forma (come si distribuiscono i vertici): quello in cui il modello è più sottile
// (per un aereo o una nave è l'alto) va in verticale, quello più lungo (ali o scafo) va lungo x.
// Da che parte guarda il muso lo si decide poi a mano nel gioco (vedi grafica/flotta.js).
//
// Niente compressione meshopt né Draco: per decomprimerle il browser userebbe WebAssembly, che la CSP del sito
// (script-src 'self') non permette.

import { createRequire } from 'node:module';
import { join as unisci } from 'node:path';

const richiedi = createRequire(unisci(process.env.NODE_PATH || process.cwd(), 'x.js'));
const { NodeIO, Accessor } = richiedi('@gltf-transform/core');
const { ALL_EXTENSIONS } = richiedi('@gltf-transform/extensions');
const { prune, dedup, weld, flatten, join, simplify, quantize, clearNodeTransform, transformMesh } = richiedi('@gltf-transform/functions');
const { MeshoptSimplifier } = richiedi('meshoptimizer');
const sharp = richiedi('sharp');

const [entrata, uscita, quantiTxt, toglieTxt = ''] = process.argv.slice(2);
if (!entrata || !uscita || !quantiTxt) { console.error('uso: node alleggerisci-modello.mjs originale.glb uscita.glb TRIANGOLI [nodi,da,togliere]'); process.exit(1); }
const voluti = Number(quantiTxt);
const toglie = new Set(toglieTxt.split(',').filter(Boolean));

await MeshoptSimplifier.ready;
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
const doc = await io.read(entrata);
const r = doc.getRoot();

// pezzi da togliere per nome (vetrine, basi, carrelli) e animazioni
for (const n of r.listNodes()) if (toglie.has(n.getName())) { const giu = []; n.traverse(x => giu.push(x)); giu.reverse().forEach(x => x.dispose()); }
r.listAnimations().forEach(a => a.dispose());

// texture decodificate una volta (RGBA)
const cache = new Map();
async function pixel(tex) {
  if (cache.has(tex)) return cache.get(tex);
  const { data, info } = await sharp(Buffer.from(tex.getImage())).ensureAlpha().raw().toBuffer({ resolveWithObject: true });
  const v = { data, w: info.width, h: info.height };
  cache.set(tex, v);
  return v;
}
const lin = c => (c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4));   // sRGB → lineare (glTF vuole lineare)

// ---- texture: tutte in un'unica immagine (atlante), così il modello resta una maglia sola con un materiale solo ----
// Ogni texture usata va in un riquadro dell'atlante (ridotta se serve, con un bordo copiato per i filtri) e le
// coordinate UV dei pezzi si spostano nel loro riquadro. I pezzi che ripetono la texture (UV fuori da 0..1, tipico
// delle lamiere a tessere) o usano trasformazioni di texture non entrano nell'atlante: per loro il colore della
// texture si legge una volta e va nei vertici, e la UV punta a un angolo bianco dell'atlante.
// Il colore del materiale (e quello dei vertici del file) resta nei vertici: il gioco moltiplica vertici × texture.
const LATO = Number(process.env.ATLANTE || 1024);
const unico = doc.createMaterial('modello').setBaseColorFactor([1, 1, 1, 1]).setRoughnessFactor(0.85).setMetallicFactor(0);
let scartati = 0;
const pezzi = [];
for (const m of r.listMeshes()) for (const p of m.listPrimitives()) {
  const mat = p.getMaterial();
  const pos = p.getAttribute('POSITION');
  if (!pos || p.getMode() !== 4) { p.dispose(); continue; }
  // vetri, pezzi trasparenti e ritagliati (cupole, eliche in movimento, ringhiere): via, nell'atlante sarebbero
  // lastre piene; da lontano non servono
  // (2/12) i modelli col materiale «specular-glossiness» (Sketchfab vecchi, la Iowa) hanno il colore nella texture
  // «diffuse»: senza questo restavano bianchi
  const sg = mat && !mat.getBaseColorTexture() && mat.getExtension('KHR_materials_pbrSpecularGlossiness');
  const fattore = mat ? (sg ? sg.getDiffuseFactor() : mat.getBaseColorFactor()) : [1, 1, 1, 1];
  if (mat && mat.getAlphaMode() === 'BLEND' && fattore[3] < 0.6) { p.dispose(); scartati++; continue; }
  // MASK: ringhiere e reti (trasparenze a buchi). Attenzione: un modello può perdere pezzi grossi (qui o con ERRORE alto):
  // guardare sempre il risultato da più lati. L'Akagi rifatta così aveva lo scafo aperto: resta quella coi colori nei vertici.
  if (mat && mat.getAlphaMode() === 'MASK') { p.dispose(); scartati++; continue; }
  const info = mat && (sg ? sg.getDiffuseTextureInfo() : mat.getBaseColorTextureInfo());
  const tex = mat && (sg ? sg.getDiffuseTexture() : mat.getBaseColorTexture());
  const uv = p.getAttribute('TEXCOORD_0');
  let ripete = false;
  if (tex && uv) {
    const t = [0, 0];
    for (let i = 0; i < uv.getCount() && !ripete; i++) { uv.getElement(i, t); if (t[0] < -0.002 || t[0] > 1.002 || t[1] < -0.002 || t[1] > 1.002) ripete = true; }
    if (info && info.getExtension && info.getExtension('KHR_texture_transform')) ripete = true;
  }
  pezzi.push({ p, mat, fattore, tex: tex && uv ? tex : null, uv, ripete });
}
// riquadri: una texture usata (senza ripetizioni) = un riquadro, grande in proporzione alla texture
const usate = [...new Set(pezzi.filter(x => x.tex && !x.ripete).map(x => x.tex))];
const BORDO = 4;
function impacca(scala) {
  const voci = usate.map(t => { const [w, h] = t.getSize(); return { t, w: Math.max(16, Math.round(w * scala)), h: Math.max(16, Math.round(h * scala)) }; })
    .sort((a, b) => b.h - a.h);
  let x = 0, y = 0, riga = 0;
  // il primo riquadro in alto a sinistra è il bianco (8 px)
  x = 8 + BORDO * 2; riga = 8 + BORDO * 2;
  for (const v of voci) {
    const W = v.w + BORDO * 2, H = v.h + BORDO * 2;
    if (x + W > LATO) { x = 0; y += riga; riga = 0; }
    if (y + H > LATO) return null;
    v.x = x + BORDO; v.y = y + BORDO; x += W; riga = Math.max(riga, H);
  }
  return voci;
}
const area = usate.reduce((a, t) => a + t.getSize()[0] * t.getSize()[1], 0) || 1;
let scala = Math.min(1, Math.sqrt(LATO * LATO * 0.85 / area)), voci = null;
while (!(voci = impacca(scala))) scala *= 0.9;
const dove = new Map(voci.map(v => [v.t, v]));
const strati = [{ input: { create: { width: 8 + BORDO * 2, height: 8 + BORDO * 2, channels: 3, background: '#ffffff' } }, left: 0, top: 0 }];
for (const v of voci) {
  const img = await sharp(Buffer.from(v.t.getImage())).removeAlpha().resize(v.w, v.h, { fit: 'fill' })
    .extend({ top: BORDO, bottom: BORDO, left: BORDO, right: BORDO, extendWith: 'copy' }).png().toBuffer();
  strati.push({ input: img, left: v.x - BORDO, top: v.y - BORDO });
}
const atlante = await sharp({ create: { width: LATO, height: LATO, channels: 3, background: '#808080' } }).composite(strati)
  .jpeg({ quality: 84, mozjpeg: true }).toBuffer();
unico.setBaseColorTexture(doc.createTexture('atlante').setImage(new Uint8Array(atlante)).setMimeType('image/jpeg'));
const BIANCO_UV = [(4 + BORDO) / LATO, (4 + BORDO) / LATO];

for (const { p, fattore: f, tex, uv, ripete } of pezzi) {
  const pos = p.getAttribute('POSITION'), n = pos.getCount();
  const col = new Float32Array(n * 4), nuoveUV = new Float32Array(n * 2);
  const img = tex && ripete ? await pixel(tex) : null;
  const v = tex && !ripete ? dove.get(tex) : null;
  const vecchi = p.getAttribute('COLOR_0');
  const t = [0, 0], c4 = [1, 1, 1, 1];
  for (let i = 0; i < n; i++) {
    let rr = f[0], gg = f[1], bb = f[2];
    if (v) {
      uv.getElement(i, t);
      nuoveUV[i * 2] = (v.x + Math.min(1, Math.max(0, t[0])) * v.w) / LATO;
      nuoveUV[i * 2 + 1] = (v.y + Math.min(1, Math.max(0, t[1])) * v.h) / LATO;
    } else {
      nuoveUV[i * 2] = BIANCO_UV[0]; nuoveUV[i * 2 + 1] = BIANCO_UV[1];
      if (img) {
        uv.getElement(i, t);
        const x = Math.min(img.w - 1, Math.max(0, Math.floor(((t[0] % 1) + 1) % 1 * img.w)));
        const y = Math.min(img.h - 1, Math.max(0, Math.floor(((t[1] % 1) + 1) % 1 * img.h)));
        const k = (y * img.w + x) * 4;
        rr *= lin(img.data[k] / 255); gg *= lin(img.data[k + 1] / 255); bb *= lin(img.data[k + 2] / 255);
      }
    }
    if (vecchi) { vecchi.getElement(i, c4); rr *= c4[0]; gg *= c4[1]; bb *= c4[2]; }
    col[i * 4] = rr; col[i * 4 + 1] = gg; col[i * 4 + 2] = bb; col[i * 4 + 3] = 1;
  }
  // le normali no: il gioco le ricalcola, e tenerle impedirebbe di saldare i vertici (la semplificazione si fermerebbe)
  for (const s of p.listSemantics()) if (s !== 'POSITION') p.setAttribute(s, null);
  p.setAttribute('COLOR_0', doc.createAccessor().setType(Accessor.Type.VEC4).setArray(col).setBuffer(pos.getBuffer()));
  p.setAttribute('TEXCOORD_0', doc.createAccessor().setType(Accessor.Type.VEC2).setArray(nuoveUV).setBuffer(pos.getBuffer()));
  p.setMaterial(unico);
}
for (const t of r.listTextures()) if (t !== unico.getBaseColorTexture()) t.dispose();
console.log('atlante', LATO, 'px:', usate.length, 'texture, scala', scala.toFixed(2), '· pezzi a colori nei vertici', pezzi.filter(x => x.ripete).length);
await doc.transform(prune(), flatten(), join({ keepNamed: false }), weld(), dedup(), prune());
if (process.env.ALLINEA) raddrizza();
if (process.env.PEZZI) togliPezzi(Number(process.env.PEZZI));

// (2/12, Davide: «le navi hanno problemi di poligoni») le navi rifatte da modelli di mezzo milione di triangoli erano a
// brandelli: semplificare tutto insieme (e peggio ancora con GROSSOLANA) consuma i triangoli di migliaia di pezzi
// minuscoli (ringhiere, manichette, rivetti, antenne) e strappa quelli grandi. Con PEZZI=0.008 i pezzi staccati più
// piccoli di quella frazione del modello (la diagonale del loro ingombro) si tolgono PRIMA di semplificare, così i
// triangoli restano allo scafo, alle torri e ai cannoni. «Staccati» guardando solo le posizioni: i vertici saldati
// da weld() restano divisi dove cambia la UV, e lo scafo sembrerebbe fatto di cento pezzi.
function togliPezzi(frazione) {
  for (const p of r.listMeshes().flatMap(m => m.listPrimitives())) {
    const pos = p.getAttribute('POSITION'), N = pos.getCount(), idx = p.getIndices();
    if (!idx) continue;
    const I = idx.getArray(), P = new Float64Array(N * 3), t = [0, 0, 0];
    const lo = [Infinity, Infinity, Infinity], hi = [-Infinity, -Infinity, -Infinity];
    for (let i = 0; i < N; i++) { pos.getElement(i, t); for (let k = 0; k < 3; k++) { P[i * 3 + k] = t[k]; lo[k] = Math.min(lo[k], t[k]); hi[k] = Math.max(hi[k], t[k]); } }
    const D = Math.hypot(hi[0] - lo[0], hi[1] - lo[1], hi[2] - lo[2]), q = D * 1e-5;
    // stesso punto (al centomillesimo del modello) = stesso vertice, qualunque UV abbia
    const chiave = new Map(), uguale = new Int32Array(N);
    for (let i = 0; i < N; i++) {
      const k = `${Math.round(P[i * 3] / q)},${Math.round(P[i * 3 + 1] / q)},${Math.round(P[i * 3 + 2] / q)}`;
      if (!chiave.has(k)) chiave.set(k, i);
      uguale[i] = chiave.get(k);
    }
    const capo = Int32Array.from({ length: N }, (_, i) => i);
    const trova = i => { while (capo[i] !== i) { capo[i] = capo[capo[i]]; i = capo[i]; } return i; };
    const unisci = (a, b) => { a = trova(a); b = trova(b); if (a !== b) capo[b] = a; };
    for (let k = 0; k < I.length; k += 3) { unisci(uguale[I[k]], uguale[I[k + 1]]); unisci(uguale[I[k]], uguale[I[k + 2]]); }
    const ingombro = new Map();
    for (let k = 0; k < I.length; k += 3) {
      const c = trova(uguale[I[k]]);
      let b = ingombro.get(c);
      if (!b) ingombro.set(c, b = [Infinity, Infinity, Infinity, -Infinity, -Infinity, -Infinity]);
      for (let j = 0; j < 3; j++) for (let a = 0; a < 3; a++) { const v = P[I[k + j] * 3 + a]; b[a] = Math.min(b[a], v); b[a + 3] = Math.max(b[a + 3], v); }
    }
    const minimo = frazione * D, tenuti = [];
    let via = 0;
    for (let k = 0; k < I.length; k += 3) {
      const b = ingombro.get(trova(uguale[I[k]]));
      if (Math.hypot(b[3] - b[0], b[4] - b[1], b[5] - b[2]) >= minimo) tenuti.push(I[k], I[k + 1], I[k + 2]); else via++;
    }
    idx.setArray(N > 65535 ? new Uint32Array(tenuti) : new Uint16Array(tenuti));
    console.log(`pezzi staccati: ${ingombro.size}, tolti i triangoli dei più piccoli di ${(frazione * 100).toFixed(1)}% del modello: ${via} su ${I.length / 3}`);
  }
}

// autovettori di una matrice simmetrica 3×3 (metodo di Jacobi): colonne di V, valori in d
function autovettori(A) {
  const a = A.map(r => r.slice()), V = [[1, 0, 0], [0, 1, 0], [0, 0, 1]];
  for (let giro = 0; giro < 50; giro++) for (const [p, q] of [[0, 1], [0, 2], [1, 2]]) {
    if (Math.abs(a[p][q]) < 1e-12) continue;
    const th = (a[q][q] - a[p][p]) / (2 * a[p][q]), t = Math.sign(th || 1) / (Math.abs(th) + Math.sqrt(th * th + 1));
    const c = 1 / Math.sqrt(t * t + 1), sn = t * c;
    for (let k = 0; k < 3; k++) { const x = a[k][p], y = a[k][q]; a[k][p] = c * x - sn * y; a[k][q] = sn * x + c * y; }
    for (let k = 0; k < 3; k++) { const x = a[p][k], y = a[q][k]; a[p][k] = c * x - sn * y; a[q][k] = sn * x + c * y; }
    for (let k = 0; k < 3; k++) { const x = V[k][p], y = V[k][q]; V[k][p] = c * x - sn * y; V[k][q] = sn * x + c * y; }
  }
  return { d: [a[0][0], a[1][1], a[2][2]], V };
}
function raddrizza() {
  for (const n of r.listNodes()) if (n.getMesh()) clearNodeTransform(n);
  const pr = r.listMeshes()[0].listPrimitives()[0], pos = pr.getAttribute('POSITION'), N = pos.getCount(), t = [0, 0, 0];
  const P = new Float64Array(N * 3), m = [0, 0, 0];
  for (let i = 0; i < N; i++) { pos.getElement(i, t); for (let k = 0; k < 3; k++) { P[i * 3 + k] = t[k]; m[k] += t[k] / N; } }
  const C = [[0, 0, 0], [0, 0, 0], [0, 0, 0]];
  for (let i = 0; i < N; i++) for (let a = 0; a < 3; a++) for (let b = 0; b < 3; b++) C[a][b] += (P[i * 3 + a] - m[a]) * (P[i * 3 + b] - m[b]) / N;
  const { d, V } = autovettori(C);
  const ord = [0, 1, 2].sort((x, y) => d[y] - d[x]);       // dal più largo al più sottile
  const col = k => [V[0][k], V[1][k], V[2][k]];
  const e1 = col(ord[0]), e3 = col(ord[2]);
  // il verso dell'alto: quello che tiene la parte più «pesante» del modello in basso è incerto; si tiene l'alto
  // originale quando possibile (stesso segno della y di prima)
  if (e3[1] < 0) e3.forEach((v, k) => e3[k] = -v);
  const e2 = [e3[1] * e1[2] - e3[2] * e1[1], e3[2] * e1[0] - e3[0] * e1[2], e3[0] * e1[1] - e3[1] * e1[0]];
  // nuove coordinate: x lungo e1, y lungo e3 (l'alto), z lungo e2 → matrice di rotazione R (righe = assi nuovi)
  const R = [e1, e3, [-e2[0], -e2[1], -e2[2]]];
  const M = R;
  // glTF vuole la matrice 4×4 per colonne
  const mat = [M[0][0], M[1][0], M[2][0], 0, M[0][1], M[1][1], M[2][1], 0, M[0][2], M[1][2], M[2][2], 0, 0, 0, 0, 1];
  transformMesh(r.listMeshes()[0], mat);
  console.log('raddrizzato sugli assi principali');
}

const conta = () => r.listMeshes().flatMap(m => m.listPrimitives()).reduce((s, p) => s + (p.getIndices() ? p.getIndices().getCount() : p.getAttribute('POSITION').getCount()) / 3, 0);
const prima = conta();
if (prima > voluti) await doc.transform(simplify({ simplifier: MeshoptSimplifier, ratio: voluti / prima, error: Number(process.env.ERRORE || 0.02), lockBorder: false }));
// con PEZZI la semplificazione che rispetta la forma si spinge un po' di più a ogni giro (errore doppio), finché i
// triangoli tornano nel budget: mai la «grossolana», che è quella che fa i brandelli
if (process.env.PEZZI) for (let e = Number(process.env.ERRORE || 0.02) * 2; conta() > voluti * 1.05 && e < 0.5; e *= 2)
  await doc.transform(simplify({ simplifier: MeshoptSimplifier, ratio: voluti / conta(), error: e, lockBorder: false }));
// i modelli fatti di mille pezzi staccati (rivetti, cannoncini, ringhiere) non scendono abbastanza con la
// semplificazione che rispetta la forma: con GROSSOLANA=1 si passa a quella «grossolana» di meshoptimizer, che unisce
// vertici vicini senza guardare i pezzi. Rovina le texture (un triangolo prende pezzi di riquadri diversi): solo a mano.
if (conta() > voluti * 1.15 && process.env.GROSSOLANA) {
  for (const p of r.listMeshes().flatMap(m => m.listPrimitives())) {
    const idx = p.getIndices(), pos = p.getAttribute('POSITION');
    const P = new Float32Array(pos.getCount() * 3), t = [0, 0, 0];
    for (let i = 0; i < pos.getCount(); i++) { pos.getElement(i, t); P.set(t, i * 3); }
    const I = new Uint32Array(idx.getArray());
    const nuovi = MeshoptSimplifier.simplifySloppy(I, P, 3, null, voluti * 3, 1)[0];
    idx.setArray(pos.getCount() > 65535 ? new Uint32Array(nuovi) : new Uint16Array(nuovi));
  }
  await doc.transform(prune());
}
await doc.transform(prune(), quantize({ quantizeColor: 8, quantizeTexcoord: 14 }));
await io.write(uscita, doc);
console.log(uscita, 'triangoli', Math.round(prima), '→', Math.round(conta()), 'maglie', r.listMeshes().length, 'pezzi', r.listMeshes().flatMap(m => m.listPrimitives()).length, 'scartati trasparenti', scartati);
