// Aurora Squadron: Pacific 1942 — i piloti vivi (13/12, W5a). Solo grafica: qui si usa Math liberamente.
//
// Davide (12/12): «i modellini dei piloti che sono all'interno degli aerei non si muovono, invece li devi animare, si
// deve capire. All'interno dei nemici … non ci sono i piloti, quindi devi aggiungere i piloti, anche quelli devono
// essere animati» (il 9/12 li voleva fermi: vale questa). Due piloti fatti con Meshy, uno americano e uno giapponese,
// seduti e con lo scheletro (strumenti/prepara-pilota-rig.py): 4.200 triangoli, 13 ossa, l'origine al centro della
// testa, il muso verso −z. Una geometria e un materiale per tipo, condivisi; ogni aereo ha le sue ossa.
//
// Niente animazioni registrate: si muovono da quello che fa l'aereo e da quello che c'è intorno.
//   testa     guarda il nemico vicino (o dove lo manda la regia), se no dove va la virata; ogni tanto un'occhiata attorno,
//             alle spalle o agli strumenti. Una molla smorzata: gli occhi arrivano svelti, il busto dietro
//   busto     si piega contro la virata e aiuta a girarsi per guardare indietro; con tanti g la testa va giù
//   mani      la destra sulla cloche (±6 cm, segue i comandi), la sinistra sulla manetta. Le braccia seguono le mani
//             (due ossa, spalla e gomito: braccio())
//   gesti     la regia può chiedere un gesto: saluto, segnale, indica, forza (GESTI)
// Lo scheletro sta nel riferimento dell'aereo, non nel mondo (bindMode 'detached'): a chilometri dall'origine i numeri a
// 32 bit del telefono farebbero tremare il pilota di qualche millimetro.

import * as THREE from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import { cachePulita } from './cache-vecchia.js';   // (18/12) i modelli aspettano che la memoria vecchia del browser sia pulita
import { ridotta } from './riduci.js';
import { GRADI as GRADI_CARRIERA } from '../onori.js';
import { FORME_INSEGNA } from '../medaglie-svg.js';
import { creaVolto } from './volto-pilota.js';

// ---- (16/12, carriera) il grado sul giubbotto: una toppa di cuoio cucita sul petto, con l'insegna del grado della carriera
// (barretta, foglia, aquila). Una sola texture per tutti i posti del pilota del giocatore: impostaGrado() la ridisegna.
let gradoOra = 0, toppaTex = null;
function disegnaToppa() {
  if (!toppaTex) return;
  const c = toppaTex.image, x = c.getContext('2d'), g = GRADI_CARRIERA[gradoOra] || GRADI_CARRIERA[0];
  x.clearRect(0, 0, 128, 128);
  x.fillStyle = '#3d2c1f'; x.beginPath(); x.roundRect(6, 6, 116, 116, 14); x.fill();
  x.strokeStyle = '#c9b88a'; x.lineWidth = 4; x.setLineDash([9, 6]); x.beginPath(); x.roundRect(14, 14, 100, 100, 9); x.stroke(); x.setLineDash([]);
  x.save(); x.translate(14, 14); x.scale(4.1, 4.1);
  const f = x.createLinearGradient(0, 0, 24, 24); f.addColorStop(0, g.colore[0]); f.addColorStop(1, g.colore[1]);
  x.fillStyle = f; x.strokeStyle = '#111'; x.lineWidth = 0.7; x.lineJoin = 'round';
  const p = new Path2D(FORME_INSEGNA[g.insegna]); x.fill(p); x.stroke(p);
  x.restore();
  toppaTex.needsUpdate = true;
}
export function impostaGrado(i) { gradoOra = i | 0; disegnaToppa(); }
// la toppa del posto: un quadratino sul petto, a sinistra di chi lo porta, seguito dall'osso del petto
function creaToppa(dati, ossa) {
  if (typeof document === 'undefined') return null;
  if (!toppaTex) { const c = document.createElement('canvas'); c.width = c.height = 128; toppaTex = new THREE.CanvasTexture(c); toppaTex.colorSpace = THREE.SRGBColorSpace; disegnaToppa(); }
  // il davanti del petto: l'osso «Petto» sta a metà del tronco, il petto vero è più su (verso il collo). Si cerca il vertice
  // più avanti (−z) sul lato sinistro del pilota (−x) a quell'altezza, fuori dalle braccia e dalle mani, che stanno più basse
  const P = dati.geometria.attributes.position, pe = dati.posti.Petto, yT = pe.y + 0.13, xT = -0.085;
  let zMin = Infinity;
  for (let i = 0; i < P.count; i++) {
    if (Math.abs(P.getY(i) - yT) < 0.04 && Math.abs(P.getX(i) - xT) < 0.03 && P.getZ(i) < zMin) zMin = P.getZ(i);
  }
  if (!Number.isFinite(zMin)) return null;
  const m = new THREE.Mesh(new THREE.PlaneGeometry(0.06, 0.06), new THREE.MeshStandardMaterial({ map: toppaTex, transparent: true, roughness: 0.85, metalness: 0, polygonOffset: true, polygonOffsetFactor: -2, polygonOffsetUnits: -2 }));
  m.name = 'GradoGiubbotto';
  m.matrixAutoUpdate = false;
  const base = new THREE.Matrix4().makeRotationY(Math.PI).setPosition(xT - pe.x, yT - pe.y, zMin - 0.004 - pe.z);
  return { mesh: m, segui: () => { m.matrix.multiplyMatrices(ossa.Petto.matrixWorld, base); m.matrixWorldNeedsUpdate = true; } };
}


const FILE = {
  usa: new URL('../modelli/pilota-usa.glb', import.meta.url).href,
  giap: new URL('../modelli/pilota-giap.glb', import.meta.url).href,
};
// le ossa e il loro genitore (sempre scritto prima)
const PADRE = { Bacino: null, Colonna: 'Bacino', Petto: 'Colonna', Collo: 'Petto', Testa: 'Collo',
  SpallaSx: 'Petto', BraccioSx: 'SpallaSx', AvambraccioSx: 'BraccioSx', ManoSx: 'AvambraccioSx',
  SpallaDx: 'Petto', BraccioDx: 'SpallaDx', AvambraccioDx: 'BraccioDx', ManoDx: 'AvambraccioDx',
  // (16/12) le dita: tre ossa in catena per le quattro dita che si chiudono insieme e una per il pollice. Non stanno nel file di
  // Meshy: le fa sostituisciMani() insieme al guanto, e i loro punti sono quelli del guanto
  DitaASx: 'ManoSx', DitaBSx: 'DitaASx', DitaCSx: 'DitaBSx', PolliceSx: 'ManoSx',
  DitaADx: 'ManoDx', DitaBDx: 'DitaADx', DitaCDx: 'DitaBDx', PolliceDx: 'ManoDx' };
const NOMI = Object.keys(PADRE);
const GRADI = Math.PI / 180;
const { clamp, lerp, smoothstep } = THREE.MathUtils;

// ---------------------------------------------------------------- il file, una volta per tipo

// (16/12) colori nei vertici: la pelle di Meshy (americano) è grigio-verde, la testa prende una tinta calda; sotto la mascella
// e sul collo un'ombra che scende (la luce del vetro non arriva sotto il mento). Solo i punti pesati sulle ossa Testa e Collo
function coloriPelle(P, I, W, tipo) {
  const n = P.length / 3, C = new Float32Array(n * 3).fill(1), iT = NOMI.indexOf('Testa'), iC = NOMI.indexOf('Collo');
  const caldo = tipo === 'usa' ? [1.1, 0.97, 0.84] : [1.02, 0.99, 0.97];
  for (let i = 0; i < n; i++) {
    let wT = 0, wC = 0;
    for (let k = 0; k < 4; k++) { const o = I[i * 4 + k], w = W[i * 4 + k]; if (o === iT) wT += w; else if (o === iC) wC += w; }
    const y = P[i * 3 + 1];
    // sotto il mento (y ≈ −0.257 in questo riferimento) l'ombra cresce fino a −0.33
    const ombra = 1 - 0.38 * smoothstep(-y, 0.245, 0.34) * (wT + wC);
    for (let c = 0; c < 3; c++) C[i * 3 + c] = (1 + (caldo[c] - 1) * wT) * ombra;
  }
  return C;
}

const caricati = {};
// { geometria, materiale, posti: { osso: Vector3 } } o null se il file non arriva (la volta dopo riprova)
export function caricaPilota(tipo = 'usa') {
  return caricati[tipo] || (caricati[tipo] = cachePulita.then(() => new GLTFLoader().loadAsync(FILE[tipo])).then(gltf => {
    let m = null;
    gltf.scene.updateMatrixWorld(true);
    gltf.scene.traverse(o => { if (o.isSkinnedMesh && !m) m = o; });
    const sorgente = m.geometry, pos = sorgente.attributes.position, nor = sorgente.attributes.normal, v = new THREE.Vector3();
    // il file è quantizzato e le sue ossa hanno ognuna il suo verso: posizioni e normali si scrivono in metri nella posa
    // seduta, e lo scheletro si rifà con le ossa tutte dritte (un giro attorno a y è un giro a sinistra dell'aereo)
    const g = new THREE.BufferGeometry(), P = new Float32Array(pos.count * 3), N = new Float32Array(pos.count * 3);
    const nm = new THREE.Matrix3(), m4 = new THREE.Matrix4(), q = new THREE.Vector3();
    m.skeleton.update();
    for (let i = 0; i < pos.count; i++) {
      v.fromBufferAttribute(pos, i); m.applyBoneTransform(i, v); v.applyMatrix4(m.matrixWorld).toArray(P, i * 3);
      // la normale: con l'osso che pesa di più (nella posa di partenza sono tutti d'accordo)
      m4.fromArray(m.skeleton.boneMatrices, sorgente.attributes.skinIndex.getX(i) * 16).multiply(m.bindMatrix).premultiply(m.bindMatrixInverse).premultiply(m.matrixWorld);
      q.fromBufferAttribute(nor, i).applyMatrix3(nm.getNormalMatrix(m4)).normalize().toArray(N, i * 3);
    }
    const posti = Object.fromEntries(m.skeleton.bones.map(b => [b.name, b.getWorldPosition(new THREE.Vector3())]));
    const uv = sorgente.attributes.uv, U0 = new Float32Array(uv.count * 2);
    for (let i = 0; i < uv.count; i++) { U0[i * 2] = uv.getX(i); U0[i * 2 + 1] = uv.getY(i); }
    // i numeri delle ossa del file nell'ordine di NOMI
    const ordine = m.skeleton.bones.map(b => NOMI.indexOf(b.name)), si = sorgente.attributes.skinIndex, sw = sorgente.attributes.skinWeight;
    const I0 = new Uint16Array(pos.count * 4), W0 = new Float32Array(pos.count * 4);
    for (let i = 0; i < pos.count; i++) for (let k = 0; k < 4; k++) { I0[i * 4 + k] = Math.max(0, ordine[si.getComponent(i, k)]); W0[i * 4 + k] = sw.getComponent(i, k); }
    // (16/12) le mani nuove (vedi mani()): via i guanti di Meshy, al loro posto un guanto con le dita
    const { P: P1, N: N1, U, I, W, indice, asse } = sostituisciMani(P, N, U0, I0, W0, sorgente.index.array, posti);
    g.setAttribute('position', new THREE.BufferAttribute(P1, 3));
    g.setAttribute('normal', new THREE.BufferAttribute(N1, 3));
    g.setAttribute('uv', new THREE.BufferAttribute(U, 2));
    g.setAttribute('skinIndex', new THREE.BufferAttribute(I, 4));
    g.setAttribute('skinWeight', new THREE.BufferAttribute(W, 4));
    g.setIndex(new THREE.BufferAttribute(indice, 1));
    g.setAttribute('color', new THREE.BufferAttribute(coloriPelle(P1, I, W, tipo), 3));
    g.boundingSphere = new THREE.Sphere(new THREE.Vector3(0, -0.35, -0.1), 1.1);   // con le braccia in fuori
    const forme = misuraArti(P1, I, W, posti);
    const materiale = m.material;
    materiale.metalness = 0; materiale.roughness = 0.82; materiale.name = 'PilotaMeshy';
    materiale.vertexColors = true;   // (16/12) tinta calda della pelle e ombra sotto la mascella (coloriPelle)
    // (16/12) sul telefono le texture del pilota si riducono prima della scheda (grafica/riduci.js)
    if (materiale.map) materiale.map = ridotta(materiale.map, 'colore');
    if (materiale.normalMap) materiale.normalMap = ridotta(materiale.normalMap, 'normali');
    if (materiale.map) materiale.map.anisotropy = 4;
    // (13/12) la tuta giapponese è scura e sotto le centine dello Zero diventava una sagoma nera: il cielo che entra dal
    // vetro, che qui non si calcola, è questo poco di luce propria coi colori della stoffa
    if (tipo === 'giap' && materiale.map) { materiale.color.setScalar(1.6); materiale.emissive.setScalar(0.3); materiale.emissiveMap = materiale.map; }
    sorgente.dispose();
    return { tipo, geometria: g, materiale, posti, forme, asse };
  }).catch(e => {
    console.warn(`[pilota] il pilota ${tipo} non si carica`, e);
    delete caricati[tipo];
    return null;
  }));
}

// (16/12) Davide: «il pilota americano ha le mani troppo grosse e fatte male». I guanti di Meshy erano blocchi lunghi quanto la
// testa. Qui, per ogni mano, si tolgono i triangoli che pesano tutti sull'osso della mano e al loro posto si costruisce un guanto
// con le misure di un uomo (18 cm dal polso alla punta, 8,5 cm di larghezza): polsino, palmo, quattro dita in tre pezzi curvate
// verso il palmo e il pollice. Il verso (dita, palmo, lato del pollice) si ricava dalla mano di Meshy. Tutto pesa sull'osso della
// mano e prende il colore del guanto originale (una UV presa dal suo palmo)
function sostituisciMani(P, N, U, I, W, indice, posti) {
  const n0 = P.length / 3, asse = {}, extra = { P: [], N: [], U: [], I: [], W: [], T: [] };
  const toglie = new Uint8Array(n0);
  for (const l of ['Sx', 'Dx']) {
    const k = NOMI.indexOf('Mano' + l), w0 = posti['Mano' + l], H = [];
    for (let i = 0; i < n0; i++) { let w = 0; for (let j = 0; j < 4; j++) if (I[i * 4 + j] === k) w += W[i * 4 + j]; if (w > 0.5) H.push(i); }
    if (H.length < 30) continue;
    const pt = i => new THREE.Vector3().fromArray(P, i * 3);
    // asse delle dita: dal polso alla punta (il punto più lontano)
    let tip = pt(H[0]), dm = 0;
    for (const i of H) { const q = pt(i), d2 = q.distanceToSquared(w0); if (d2 > dm) { dm = d2; tip = q; } }
    const d = tip.clone().sub(w0).normalize(), c = new THREE.Vector3();
    for (const i of H) c.add(pt(i)); c.divideScalar(H.length);
    // il palmo guarda dove le dita si chiudono: scarto delle punte dall'asse; se la mano è aperta, il lato più sottile
    const lungo = Math.sqrt(dm), punte = H.filter(i => pt(i).sub(w0).dot(d) > lungo * 0.6), o = new THREE.Vector3();
    for (const i of punte) o.add(pt(i)); o.divideScalar(punte.length || 1).sub(w0).addScaledVector(d, -o.dot(d));
    let n = o.sub(d.clone().multiplyScalar(o.dot(d)));
    if (n.lengthSq() < 1e-6) n.set(0, 1, 0);
    n.sub(d.clone().multiplyScalar(n.dot(d))).normalize();
    let s = new THREE.Vector3().crossVectors(d, n).normalize();
    // il pollice: il punto più laterale della mano (senza il polsino) dice da che parte sta
    let latMax = 0, latSegno = 1;
    for (const i of H) { const r = pt(i).sub(w0); const u = r.dot(d); if (u < lungo * 0.15) continue; const x = r.dot(s); if (Math.abs(x) > latMax) { latMax = Math.abs(x); latSegno = Math.sign(x); } }
    // il colore: una UV dal palmo (il punto più vicino al centro)
    let uvRif = H[0], dc = Infinity;
    for (const i of H) { const q = pt(i).distanceToSquared(c); if (q < dc) { dc = q; uvRif = i; } }
    const uvx = U[uvRif * 2], uvy = U[uvRif * 2 + 1];
    for (const i of H) toglie[i] = 1;
    // il guanto, nel riferimento (u dita, v palmo, w lato), poi nel mondo
    const M = new THREE.Matrix4().makeBasis(d, n, s).setPosition(w0), pezzi = [];
    const ov = (u, v, w, rx, ry, rz, seg = 8, an = 6, o = k) => pezzi.push(Object.assign(new THREE.SphereGeometry(1, seg, an).scale(rx, ry, rz).translate(u, v, w), { osso: o }));
    const seg = (a, b, r0, r1, o = k) => {   // un tubo da a a b ([u, v, w])
      const ab = new THREE.Vector3(b[0] - a[0], b[1] - a[1], b[2] - a[2]), g = new THREE.CylinderGeometry(r1, r0, ab.length(), 7, 1);
      g.applyQuaternion(new THREE.Quaternion().setFromUnitVectors(new THREE.Vector3(0, 1, 0), ab.clone().normalize()));
      g.translate((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2); g.osso = o; pezzi.push(g);
    };
    seg([-0.045, 0, 0], [0.03, 0, 0], 0.043, 0.04);                         // polsino
    ov(0.065, 0, 0, 0.045, 0.018, 0.043, 9, 6);                                 // palmo
    const LUN = [[0.034, 0.027, 0.021], [0.038, 0.03, 0.023], [0.035, 0.028, 0.021], [0.028, 0.022, 0.018]], RAD = [0.0105, 0.0105, 0.0098, 0.0088];
    const oss = ['DitaA', 'DitaB', 'DitaC'].map(nm => NOMI.indexOf(nm + l)), polOs = NOMI.indexOf('Pollice' + l), giunti = [[], [], []];
    for (let f = 0; f < 4; f++) {
      let a = [0.1, 0, (f - 1.5) * 0.02 * -latSegno], th = 0.15;
      for (let k2 = 0; k2 < 3; k2++) {
        giunti[k2].push(a);
        th += [0.45, 0.8, 0.7][k2];
        const b = [a[0] + Math.cos(th) * LUN[f][k2], a[1] + Math.sin(th) * LUN[f][k2], a[2]];
        seg(a, b, RAD[f] * (1 - k2 * 0.08), RAD[f] * (1 - (k2 + 1) * 0.08), oss[k2]); ov(b[0], b[1], b[2], RAD[f] * 0.88, RAD[f] * 0.88, RAD[f] * 0.88, 5, 4, oss[k2]); a = b;
      }
    }
    // i perni delle ossa (nel mondo): la media dei giunti delle quattro dita, e il pollice alla sua radice
    const pernoDi = a => new THREE.Vector3(a[0], a[1], a[2]).applyMatrix4(M);
    giunti.forEach((gg, k2) => { posti[['DitaA', 'DitaB', 'DitaC'][k2] + l] = pernoDi([0, 1, 2].map(c => gg.reduce((t, a) => t + a[c], 0) / gg.length)); });
    // il pollice: dal lato, due pezzi che vanno avanti e un po' verso il palmo
    const t0 = [0.04, 0.004, 0.043 * latSegno], t1 = [0.072, 0.016, 0.052 * latSegno], t2 = [0.096, 0.03, 0.05 * latSegno];
    posti['Pollice' + l] = pernoDi(t0); asse[l] = s.clone();
    seg(t0, t1, 0.0125, 0.0115, polOs); ov(t1[0], t1[1], t1[2], 0.0115, 0.0115, 0.0115, 5, 4, polOs); seg(t1, t2, 0.0115, 0.0098, polOs); ov(t2[0], t2[1], t2[2], 0.0098, 0.0098, 0.0098, 5, 4, polOs);
    for (const gg of pezzi) {
      gg.applyMatrix4(M); const pp = gg.attributes.position, nn = gg.attributes.normal, ix = gg.index.array, base = extra.P.length / 3;
      const nm = new THREE.Matrix3().getNormalMatrix(M), vv = new THREE.Vector3();
      for (let i = 0; i < pp.count; i++) {
        extra.P.push(pp.getX(i), pp.getY(i), pp.getZ(i));
        vv.set(nn.getX(i), nn.getY(i), nn.getZ(i)).normalize(); extra.N.push(vv.x, vv.y, vv.z);   // già girate da applyMatrix4
        extra.U.push(uvx, uvy); extra.I.push(gg.osso ?? k, 0, 0, 0); extra.W.push(1, 0, 0, 0);
      }
      for (let i = 0; i < ix.length; i++) extra.T.push(base + ix[i]);
    }
  }
  const nE = extra.P.length / 3, nT = n0 + nE;
  const out = { P: new Float32Array(nT * 3), N: new Float32Array(nT * 3), U: new Float32Array(nT * 2), I: new Uint16Array(nT * 4), W: new Float32Array(nT * 4) };
  out.P.set(P); out.N.set(N); out.U.set(U); out.I.set(I); out.W.set(W);
  out.P.set(extra.P, n0 * 3); out.N.set(extra.N, n0 * 3); out.U.set(extra.U, n0 * 2); out.I.set(extra.I, n0 * 4); out.W.set(extra.W, n0 * 4);
  const T = [];
  for (let i = 0; i < indice.length; i += 3) if (!(toglie[indice[i]] && toglie[indice[i + 1]] && toglie[indice[i + 2]])) T.push(indice[i], indice[i + 1], indice[i + 2]);
  for (const t of extra.T) T.push(n0 + t);
  out.indice = Uint32Array.from(T); out.asse = asse;
  return out;
}

// (15/12) Quanto sono grossi braccia e mani, per la gabbia del vetro (più sotto): per ogni lato il raggio del braccio e
// dell'avambraccio attorno al loro osso (quello che lascia fuori un vertice su cinque: le spalline e le pieghe della tuta
// non contano), e la mano come un cilindro dal polso alla punta delle dita (la punta: il vertice più lontano dal polso).
// P: le posizioni in metri nella posa seduta; I, W: ossa (nell'ordine di NOMI) e pesi, quattro per vertice
function misuraArti(P, I, W, posti) {
  const liste = NOMI.map(() => []);
  for (let i = 0; i < P.length / 3; i++) {
    let kb = 0, wb = 0;
    for (let k = 0; k < 4; k++) if (W[i * 4 + k] > wb) { wb = W[i * 4 + k]; kb = I[i * 4 + k]; }
    if (wb >= 0.5) liste[kb].push(i);
  }
  for (const l of ['Sx', 'Dx']) for (const nm of ['DitaA', 'DitaB', 'DitaC', 'Pollice']) liste[NOMI.indexOf('Mano' + l)].push(...liste[NOMI.indexOf(nm + l)]);
  // il raggio attorno al segmento a→b, contando i vertici dell'osso n fra il 20% del segmento e la fine
  const raggio = (n, a, b) => {
    const ab = new THREE.Vector3().subVectors(b, a), L2 = ab.lengthSq(), v = new THREE.Vector3(), d = [];
    for (const i of liste[NOMI.indexOf(n)]) {
      v.fromArray(P, i * 3).sub(a);
      const t = v.dot(ab) / L2;
      if (t >= 0.2 && t <= 1.05) d.push(v.addScaledVector(ab, -clamp(t, 0, 1)).length());
    }
    d.sort((x, y) => x - y);
    return d.length ? d[Math.floor(d.length * 0.8)] : 0.07;
  };
  return Object.fromEntries(['Sx', 'Dx'].map(l => {
    const s = posti['Braccio' + l], g = posti['Avambraccio' + l], m = posti['Mano' + l], v = new THREE.Vector3();
    const punta = new THREE.Vector3();
    for (const i of liste[NOMI.indexOf('Mano' + l)]) if (v.fromArray(P, i * 3).sub(m).lengthSq() > punta.lengthSq()) punta.copy(v);
    return [l, { braccio: raggio('Braccio' + l, s, g), avambraccio: raggio('Avambraccio' + l, g, m),
      mano: raggio('Mano' + l, m, punta.clone().add(m)), punta }];
  }));
}

// ---------------------------------------------------------------- la gabbia del vetro

// (15/12) Davide (14/12): «I piloti dei P-51 nel video iniziale per alzare la mano … tira il braccio dentro alla canopy
// quindi sembra irreale». Le mani dei gesti andavano dove diceva la tabella, e il gomito dove lo porta la spalla: nel
// trailer la mano che indica usciva di 15 cm dal parabrezza e l'avambraccio del saluto di 6 cm dal fianco del tettuccio.
// Ora ogni pilota conosce la forma del suo vetro e ci tiene dentro mano e gomito (creaPilota, tieniDentro e braccio()).
//
// La forma si legge dai triangoli del vetro, una volta per tipo di aereo, su tre griglie di 1,5 cm nel riferimento della
// testa (x destra, y su, −z avanti): andando in fuori di lato (x), in su (y) o in avanti (z), dove si tocca il vetro. Da
// lì aria(x, y, z): quanti metri ci sono fra il punto e il vetro (negativo: il punto è fuori). Le tre distanze si
// mettono insieme come per un piano (1/d² = 1/dx² + 1/dy² + 1/dz²): sul vetro curvo sbaglia per difetto, mai per eccesso.
// Sotto il bordo della cabina il vetro non c'è: lì conta solo di non uscire dai fianchi della fusoliera.
const PASSO = 0.015, X0 = -0.5, Y0 = -0.75, Z0 = -0.95, NX = 67, NY = 74, NZ = 97;   // fino a x 0,5, y 0,35, z 0,5

// geometria: quella del vetro; m4: dal riferimento del vetro a quello della testa del pilota. Torna { aria(x, y, z) }
export function gabbiaVetro(geometria, m4) {
  const pos = geometria.attributes.position, indice = geometria.index;
  const P = new Float32Array(pos.count * 3), v = new THREE.Vector3();
  for (let i = 0; i < pos.count; i++) v.fromBufferAttribute(pos, i).applyMatrix4(m4).toArray(P, i * 3);
  // WR, WL: la mezza larghezza a destra e a sinistra per (z, y); ALTO: la cima per (z, x); AVANTI: il vetro davanti per (x, y)
  const WR = new Float32Array(NZ * NY).fill(Infinity), WL = new Float32Array(NZ * NY).fill(Infinity);
  const ALTO = new Float32Array(NZ * NX).fill(Infinity), AVANTI = new Float32Array(NX * NY).fill(-Infinity);
  // il triangolo proiettato sul piano (u, v): per ogni punto della griglia che copre, il valore della terza coordinata
  const stendi = (au, av, aw, bu, bv, bw, cu, cv, cw, U0, V0, NU, NV, scrivi) => {
    const det = (bv - cv) * (au - cu) + (cu - bu) * (av - cv);
    if (Math.abs(det) < 1e-10) return;
    const iu0 = Math.max(0, Math.ceil((Math.min(au, bu, cu) - U0) / PASSO)), iu1 = Math.min(NU - 1, Math.floor((Math.max(au, bu, cu) - U0) / PASSO));
    const iv0 = Math.max(0, Math.ceil((Math.min(av, bv, cv) - V0) / PASSO)), iv1 = Math.min(NV - 1, Math.floor((Math.max(av, bv, cv) - V0) / PASSO));
    for (let iu = iu0; iu <= iu1; iu++) for (let iv = iv0; iv <= iv1; iv++) {
      const u = U0 + iu * PASSO, w = V0 + iv * PASSO;
      const l1 = ((bv - cv) * (u - cu) + (cu - bu) * (w - cv)) / det, l2 = ((cv - av) * (u - cu) + (au - cu) * (w - cv)) / det, l3 = 1 - l1 - l2;
      if (l1 >= -1e-6 && l2 >= -1e-6 && l3 >= -1e-6) scrivi(iu, iv, l1 * aw + l2 * bw + l3 * cw);
    }
  };
  const lato = (iz, iy, x) => { const k = iz * NY + iy; if (x >= 0) WR[k] = Math.min(WR[k], x); else WL[k] = Math.min(WL[k], -x); };
  const cima = (iz, ix, y) => { const k = iz * NX + ix; ALTO[k] = Math.min(ALTO[k], y); };
  const davanti = (ix, iy, z) => { const k = ix * NY + iy; if (z < -0.02) AVANTI[k] = Math.max(AVANTI[k], z); };
  const n = indice ? indice.count : pos.count;
  for (let t = 0; t < n; t += 3) {
    const a = (indice ? indice.getX(t) : t) * 3, b = (indice ? indice.getX(t + 1) : t + 1) * 3, c = (indice ? indice.getX(t + 2) : t + 2) * 3;
    stendi(P[a + 2], P[a + 1], P[a], P[b + 2], P[b + 1], P[b], P[c + 2], P[c + 1], P[c], Z0, Y0, NZ, NY, lato);
    stendi(P[a + 2], P[a], P[a + 1], P[b + 2], P[b], P[b + 1], P[c + 2], P[c], P[c + 1], Z0, X0, NZ, NX, cima);
    stendi(P[a], P[a + 1], P[a + 2], P[b], P[b + 1], P[b + 2], P[c], P[c + 1], P[c + 2], X0, Y0, NX, NY, davanti);
  }
  // Una fila della griglia vale solo fra il primo e l'ultimo punto che tocca il vetro (i buchi in mezzo, triangoli più
  // grandi della griglia, si riempiono fra i vicini). Fuori non vale (NaN): sopra la cima non c'è un «di lato», oltre i
  // fianchi non c'è un «sopra». Solo la larghezza scende uguale sotto il bordo. Torna il primo punto toccato (−1: nessuno)
  const riempi = (A, base, quanti, giu) => {
    let lo = -1, hi = -1;
    for (let i = 0; i < quanti; i++) if (Number.isFinite(A[base + i])) { if (lo < 0) lo = i; hi = i; }
    if (lo < 0) { A.fill(NaN, base, base + quanti); return -1; }
    for (let i = lo + 1, ultimo = lo; i <= hi; i++) if (Number.isFinite(A[base + i])) {
      for (let j = ultimo + 1; j < i; j++) A[base + j] = A[base + ultimo] + (A[base + i] - A[base + ultimo]) * (j - ultimo) / (i - ultimo);
      ultimo = i;
    }
    A.fill(giu ? A[base + lo] : NaN, base, base + lo);
    A.fill(NaN, base + hi + 1, base + quanti);
    return lo;
  };
  // FONDO: dove comincia il vetro (y) per ogni z; SOTTO: la mezza larghezza lì, a destra e a sinistra
  const FONDO = new Float32Array(NZ), SOTTO_R = new Float32Array(NZ), SOTTO_L = new Float32Array(NZ);
  for (let iz = 0; iz < NZ; iz++) {
    const lo = Math.max(riempi(WR, iz * NY, NY, true), riempi(WL, iz * NY, NY, true));
    FONDO[iz] = lo < 0 ? -Infinity : Y0 + lo * PASSO;
    SOTTO_R[iz] = lo < 0 ? 0 : WR[iz * NY + lo]; SOTTO_L[iz] = lo < 0 ? 0 : WL[iz * NY + lo];
    riempi(ALTO, iz * NX, NX, false);
  }
  for (let ix = 0; ix < NX; ix++) riempi(AVANTI, ix * NY, NY, false);

  // lettura bilineare di A (NU × NV) in (fu, fv), indici frazionari tenuti dentro la griglia (NaN se un angolo non vale)
  const leggi = (A, NU, NV, fu, fv) => {
    fu = clamp(fu, 0, NU - 1.001); fv = clamp(fv, 0, NV - 1.001);
    const iu = Math.floor(fu), iv = Math.floor(fv), du = fu - iu, dv = fv - iv, k = iu * NV + iv;
    return (A[k] * (1 - dv) + A[k + 1] * dv) * (1 - du) + (A[k + NV] * (1 - dv) + A[k + NV + 1] * dv) * du;
  };
  function aria(x, y, z) {
    const fz = (z - Z0) / PASSO, fy = (y - Y0) / PASSO, fx = (x - X0) / PASSO, ax = Math.abs(x);
    const iz = clamp(Math.round(fz), 0, NZ - 1);
    // sotto il bordo: dentro la fusoliera, che lì è più larga del vetro (9 cm: i gomiti della posa seduta, sulla cloche e
    // sulla manetta, stanno dentro con il margine; così la posa di sempre non cambia)
    if (y < FONDO[iz] - 0.03) return Math.min(0.5, (x >= 0 ? SOTTO_R : SOTTO_L)[iz] + 0.09 - ax);
    const dx = leggi(x >= 0 ? WR : WL, NZ, NY, fz, fy) - ax, dy = leggi(ALTO, NZ, NX, fz, fx) - y, dz = z - leggi(AVANTI, NX, NY, fx, fy);
    // fuori: la distanza dal lato che sfora di meno (la sua pendenza riporta il punto dentro per la via più corta)
    let fuori = -Infinity, somma = 0;
    if (dx <= 0) fuori = dx; else if (dx > 0) somma += 1 / (dx * dx);
    if (dy <= 0) fuori = Math.max(fuori, dy); else if (dy > 0) somma += 1 / (dy * dy);
    if (dz <= 0) fuori = Math.max(fuori, dz); else if (dz > 0) somma += 1 / (dz * dz);
    if (fuori > -Infinity) return fuori;
    // nessun vetro attorno (oltre i fianchi e sopra la cima insieme, o davanti al parabrezza): fuori, verso la testa
    if (somma === 0) return -0.02 - 0.3 * Math.hypot(x, y + 0.15, z + 0.15);
    return 1 / Math.sqrt(somma);
  }
  return { aria };
}

// la gabbia del vetro accanto al posto del pilota (tettuccio.js: 'PostoPilota' e 'Vetro' nello stesso gruppo), una volta
// per tipo di aereo (i cloni hanno la stessa geometria del vetro)
const gabbie = new WeakMap();
function gabbiaDelPosto(posto) {
  const vetro = posto.parent && posto.parent.getObjectByName('Vetro');
  if (!vetro || !vetro.geometry) return null;
  let g = gabbie.get(vetro.geometry);
  if (!g) {
    posto.updateMatrix(); vetro.updateMatrix();
    g = gabbiaVetro(vetro.geometry, new THREE.Matrix4().copy(posto.matrix).invert().multiply(vetro.matrix));
    gabbie.set(vetro.geometry, g);
  }
  return g;
}

// ---------------------------------------------------------------- i gesti

// Ogni gesto dura `durata` secondi; mano: 'Sx' (sinistra), 'Dx' o 'due'. via(u) dà, per u da 0 a durata, dove va la mano (metri
// dal centro della testa; z negativa = avanti), come gira (r: gradi x, y, z; o punta: dove vanno le dita) e quanto pesa
// (0..1: parte e torna sui comandi). gomito: da che parte lo si vuole (un verso). Dentro il tettuccio c'è poco spazio
// (15/12): mano e gomito li tiene dentro la gabbia del vetro, qui i gesti sono già pensati stretti, come in una cabina vera
const sali = (u, a, b, c, d) => smoothstep(u, a, b) * (1 - smoothstep(u, c, d));
export const GESTI = {
  // la mano destra alla tempia, poi il colpo secco in avanti (testa: il punto gira con la testa). Il gomito resta davanti
  // al petto: in fuori toccherebbe il vetro
  saluto: { durata: 1.5, mano: 'Dx', testa: true, gomito: [0.35, -0.55, -0.75], via: u => {
    const f = smoothstep(u, 0.85, 1.0);
    return { p: [lerp(0.12, 0.16, f), lerp(0.04, 0.0, f), lerp(-0.12, -0.29, f)], r: [lerp(70, 45, f), 0, lerp(50, 15, f)], k: sali(u, 0, 0.3, 1.1, 1.5) };
  } },
  // il segnale al gregario: la mano destra aperta davanti alla spalla, due colpi in avanti («andiamo»). Sta davanti al
  // petto e non alla faccia: chi guarda da destra deve vedere in faccia il pilota
  segnale: { durata: 1.7, mano: 'Dx', gomito: [0.3, -1, 0.1], via: u => {
    const c = 0.5 - 0.5 * Math.cos(clamp((u - 0.4) / 0.4, 0, 2) * 2 * Math.PI);
    return { p: [0.19, -0.15 - 0.02 * c, -0.29 - 0.1 * c], r: [lerp(75, 35, c), 0, -10], k: sali(u, 0, 0.3, 1.3, 1.7) };
  } },
  // «là, alle undici»: la mano sinistra su davanti al mento, le dita in avanti, in alto e a sinistra (verso il vetro,
  // senza toccarlo), con un piccolo colpo per farlo vedere. Il polso sta dove le dita restano dentro il vetro da sole:
  // più in alto il vetro lo spingeva giù a ogni colpo e la mano tremava di 5-9 cm (15/12)
  indica: { durata: 1.5, mano: 'Sx', gomito: [-0.2, -1, 0.2], via: u => ({
    p: [-0.09, -0.12 + 0.007 * Math.sin(u * 12) * sali(u, 0.25, 0.4, 0.9, 1.1), -0.2], punta: [-0.4, 0.6, -0.7], k: sali(u, 0, 0.25, 1.1, 1.5) }) },
  // tutte e due le mani sulla cloche, tirando (chi è colpito e lotta coi comandi)
  forza: { durata: Infinity, mano: 'due', via: (u, lato) => ({ p: [0.05 * lato + 0.03 + 0.012 * Math.sin(u * 17), -0.5 + 0.01 * Math.sin(u * 23), -0.2 + 0.03 * Math.sin(u * 5)], r: [0, 0, 8 * lato], k: smoothstep(u, 0, 0.25) }) },
};

// ---------------------------------------------------------------- un pilota

const caso = n => { const s = Math.sin(n * 127.1) * 43758.5453; return s - Math.floor(s); };
const vA = new THREE.Vector3(), vB = new THREE.Vector3(), vC = new THREE.Vector3(), vD = new THREE.Vector3();
const vE = new THREE.Vector3(), vF = new THREE.Vector3(), vH = new THREE.Vector3();
// la gabbia: quanto resta lontano dal vetro (m) e i giri del gomito che si provano (da 15° a 180°, dalle due parti)
const MARGINE = 0.015;
const LATI = ['Sx', 'Dx'], USCITA = 0.4;   // i due bracci; quanto ci mette un gesto interrotto a tornare sui comandi (s)
const GIRI = [...Array.from({ length: 11 }, (_, k) => (k + 1) * 15).flatMap(g => [-g, g]), 180].map(g => g * GRADI);
const q0 = new THREE.Quaternion(), q1 = new THREE.Quaternion(), q2 = new THREE.Quaternion(), qm = new THREE.Quaternion();
const eu = new THREE.Euler(0, 0, 0, 'YXZ'), SU = new THREE.Vector3(0, 1, 0);

// Una molla smorzata al punto giusto (w: quanto è svelta, rad/s) che non salta mai, anche a fotogrammi lunghi
function molla(o, k, meta, w, dt) {
  const vk = 'v' + k, x = o[k] - meta, e = Math.exp(-w * dt), a = (o[vk] + w * x) * dt;
  o[vk] = (o[vk] - w * a) * e; o[k] = meta + (x + a) * e;
}

// dati: quelli di caricaPilota. Torna { maglia, muovi, ossa, stato } (ossa e stato servono alle prove): la maglia si mette nel gruppo dell'aereo col centro della testa
// nell'origine. muovi(dt, stato), a ogni fotogramma in cui si vede:
//   t        un orologio (s)
//   guarda   dove guardare nel riferimento dell'aereo (Vector3, x destra, y su, −z avanti) o null
//   rol      lo stick a destra/sinistra (−1..1), bec il muso che sale (rad/s), g il fattore di carico (1 = dritto)
//   gas      0..1
//   gesto    { nome, u } o null (GESTI)
//   fermo    vero: mani e dita FERME (18/12, Davide, trailer: «il pilota non muove le mani o le dita»). Niente stick che segue i
//            comandi, niente manetta, niente gesti, dita sempre nella stessa posa e senza il tremito. Testa e busto restano vivi
//   parla    vero mentre parla alla radio: la testa fa piccoli cenni (la bocca vera sta nel volto, volto-pilota.js)
//   gabbia   (facoltativa) gabbiaVetro() del suo tettuccio, o una funzione che la fa la prima volta che serve (al primo
//            gesto: chi non fa gesti, come il pilota dell'aereo del giocatore in partita, non la costruisce mai):
//            mani e gomiti restano dentro il vetro
export function creaPilota(dati, seme = 0, gabbia = null) {
  let vetro = typeof gabbia === 'function' ? undefined : gabbia;   // la gabbia, quando c'è
  const conGabbia = () => (vetro === undefined ? (vetro = gabbia() || null) : vetro);
  const ossa = NOMI.map(n => { const b = new THREE.Bone(); b.name = n; return b; }), per = Object.fromEntries(ossa.map(b => [b.name, b]));
  for (const n of NOMI) {
    const p = PADRE[n], b = per[n];
    b.position.copy(dati.posti[n]);
    if (p) { b.position.sub(dati.posti[p]); per[p].add(b); }
  }
  const fermo = Object.fromEntries(NOMI.map(n => [n, per[n].position.clone()]));
  const radice = per.Bacino;
  const inverse = NOMI.map(n => new THREE.Matrix4().makeTranslation(-dati.posti[n].x, -dati.posti[n].y, -dati.posti[n].z));
  const maglia = new THREE.SkinnedMesh(dati.geometria, dati.materiale);
  maglia.name = 'PilotaVivo';
  maglia.bindMode = THREE.DetachedBindMode;
  radice.updateMatrixWorld(true);
  maglia.bind(new THREE.Skeleton(ossa, inverse), new THREE.Matrix4());
  maglia.boundingSphere = dati.geometria.boundingSphere;
  // (16/12) il volto vivo: riflessi negli occhi, battito delle ciglia, bocca che parla alla radio (volto-pilota.js)
  const volto = creaVolto(dati.tipo, seme);
  maglia.add(volto.oggetto);

  // misure delle braccia nella posa seduta
  const arti = Object.fromEntries(['Sx', 'Dx'].map(l => {
    const s = dati.posti['Braccio' + l], g = dati.posti['Avambraccio' + l], m = dati.posti['Mano' + l];
    return [l, { l1: s.distanceTo(g), l2: g.distanceTo(m), d1: g.clone().sub(s).normalize(), d2: m.clone().sub(g).normalize(), gomito: g, mano: m }];
  }));
  // lo stato delle molle: testa (giro e su/giù), busto (giro, piega di lato, avanti), mani
  const S = { testaG: 0, vtestaG: 0, testaS: 0, vtestaS: 0, bustoG: 0, vbustoG: 0, bustoL: 0, vbustoL: 0, bustoA: 0, vbustoA: 0,
    dxX: 0, vdxX: 0, dxZ: 0, vdxZ: 0, sxZ: 0, vsxZ: 0, g: 1, vg: 0, fiSx: 0, vfiSx: 0, fiDx: 0, vfiDx: 0, diSx: 0, vdiSx: 0, diDx: 0, vdiDx: 0, tdi: 0, parla: 0, vparla: 0 };
  let nato = false, scatta = false;

  // il braccio l (Sx, Dx) con la mano in T (nel riferimento della testa) girata di qMano. Il busto è già girato (qP).
  // pref, kp: dove il gesto vorrebbe il gomito (verso nel riferimento della testa) e quanto (0..1)
  // kg: quanto pesa un gesto su questo braccio (0 = mano sui comandi). La gabbia del vetro lavora solo nei gesti:
  // nel volo normale la posa resta quella di sempre (il gomito sinistro sta sul bordo della cabina, dove il vetro non c'è più)
  function braccio(l, T, qMano, qP, pref, kp, kg, dt) {
    const a = arti[l], su = per['Braccio' + l], giu = per['Avambraccio' + l], mano = per['Mano' + l];
    const cg = (kg > 0 || S['fi' + l] !== 0) && conGabbia();
    if (cg && kg > 0) tieniDentro(T, qMano, dati.forme[l]);
    const spalla = vA.setFromMatrixPosition(su.matrixWorld);
    const dir = vB.subVectors(T, spalla), d0 = dir.length(); dir.divideScalar(d0 || 1);
    const d = clamp(d0, Math.abs(a.l1 - a.l2) + 0.02, (a.l1 + a.l2) * 0.998);
    // il gomito: dal lato dove sta nella posa seduta (in basso e in fuori), girato col busto, o dove lo vuole il gesto
    const polo = vC.copy(a.gomito).sub(dati.posti['Braccio' + l]).applyQuaternion(qP).normalize();
    if (pref && kp > 0) polo.lerp(vE.fromArray(pref).normalize(), kp);
    polo.addScaledVector(dir, -polo.dot(dir)); if (polo.lengthSq() < 1e-6) polo.set(0, -1, 0); polo.normalize();
    const x = (a.l1 * a.l1 - a.l2 * a.l2 + d * d) / (2 * d), h = Math.sqrt(Math.max(0, a.l1 * a.l1 - x * x));
    // dentro il vetro: se il gomito o un pezzo del braccio esce, il gomito gira attorno alla linea spalla-mano fin dove
    // sta dentro (il giro più piccolo; molla: non scatta)
    if (cg) {
      const fi0 = kg > 0 ? sceltaGiro(l, spalla, dir, d, x, h, polo) : 0;
      // la molla è svelta se il gomito di adesso esce dal vetro (un gesto rapido), calma se no; finito il gesto torna a 0
      if (scatta) S['fi' + l] = fi0;
      else molla(S, 'fi' + l, fi0, kg > 0 && ariaBraccio(l, spalla, dir, d, x, h, polo, S['fi' + l]) < -0.01 ? 30 : 10, dt);
      if (kg === 0 && Math.abs(S['fi' + l]) < 1e-3 && Math.abs(S['vfi' + l]) < 1e-3) S['fi' + l] = S['vfi' + l] = 0;
      const fi = S['fi' + l];
      if (fi !== 0) { vE.crossVectors(dir, polo); polo.multiplyScalar(Math.cos(fi)).addScaledVector(vE, Math.sin(fi)); }
    }
    const gomito = vD.copy(dir).multiplyScalar(x).addScaledVector(polo, h);          // dalla spalla
    const avanti = dir.multiplyScalar(d).sub(gomito).normalize();                      // dal gomito alla mano
    gomito.normalize();
    // braccio: il giro più corto che porta il suo verso di riposo sul gomito; avambraccio e mano uguale, in catena
    q1.setFromUnitVectors(polo.copy(a.d1).applyQuaternion(qP), gomito).multiply(qP);
    su.quaternion.copy(q0.copy(qP).invert()).multiply(q1);
    q2.setFromUnitVectors(polo.copy(a.d2).applyQuaternion(q1), avanti).multiply(q1);
    giu.quaternion.copy(q0.copy(q1).invert()).multiply(q2);
    mano.quaternion.copy(q0.copy(q2).invert()).multiply(qMano);
    // le dita: strette sul comando, un poco di più sotto i g; nei gesti la mano si apre (kg). Le tre ossa girano attorno all'asse
    // del lato della mano, in catena; il pollice segue un po' meno
    molla(S, 'di' + l, clamp((S.g - 1) * 0.05, 0, 0.3) - 0.85 * clamp(kg, 0, 1), 14, dt);
    if (maniFerme) { S['di' + l] = 0; S['vdi' + l] = 0; }   // (18/12) dita ferme: sempre la posa di riposo, nessuna molla che oscilla
    const ax = dati.asse && dati.asse[l];
    if (ax) {
      const c = S['di' + l] + (maniFerme ? 0 : 0.04 * Math.sin(S.tdi * 1.3 + (l === 'Dx' ? 0 : 2)));
      for (const [nm, f] of [['DitaA', 1], ['DitaB', 1.1], ['DitaC', 0.8], ['Pollice', 0.7]]) per[nm + l].quaternion.setFromAxisAngle(ax, c * f);
    }
  }

  // quanto spazio resta fra il vetro e la mano (la mano come un cilindro dal polso alla punta delle dita), in metri
  function ariaMano(T, punta, f) {
    let peggio = Infinity;
    for (let k = 0; k < 3; k++) {
      const s = k * 0.5, r = k === 2 ? f.mano * 0.7 : f.mano;
      const d = vetro.aria(T.x + punta.x * s, T.y + punta.y * s, T.z + punta.z * s) - r - MARGINE;
      if (d < peggio) { peggio = d; vH.set(T.x + punta.x * s, T.y + punta.y * s, T.z + punta.z * s); }
    }
    return peggio;
  }
  // la mano che uscirebbe dal vetro si sposta dentro (lungo la pendenza di aria(), al più quattro passi)
  function tieniDentro(T, qMano, f) {
    const punta = vF.copy(f.punta).applyQuaternion(qMano);
    for (let it = 0; it < 4; it++) {
      const peggio = ariaMano(T, punta, f);
      if (peggio >= 0) return;
      const e = 0.01, g = vetro.aria;
      const gx = g(vH.x + e, vH.y, vH.z) - g(vH.x - e, vH.y, vH.z), gy = g(vH.x, vH.y + e, vH.z) - g(vH.x, vH.y - e, vH.z), gz = g(vH.x, vH.y, vH.z + e) - g(vH.x, vH.y, vH.z - e);
      const gl = Math.hypot(gx, gy, gz) / (2 * e);
      if (gl < 1e-4) return;
      const passo = -peggio / Math.max(gl, 0.5) + 0.002, k = passo / (gl * 2 * e);
      T.x += gx * k; T.y += gy * k; T.z += gz * k;
    }
  }
  // quanto spazio resta attorno al braccio col gomito girato di fi: braccio a metà e al gomito, avambraccio a 0,4 e 0,75
  function ariaBraccio(l, spalla, dir, d, x, h, polo, fi) {
    const f = dati.forme[l], c = Math.cos(fi) * h, s = Math.sin(fi) * h;
    vE.crossVectors(dir, polo);
    const ex = spalla.x + dir.x * x + polo.x * c + vE.x * s, ey = spalla.y + dir.y * x + polo.y * c + vE.y * s, ez = spalla.z + dir.z * x + polo.z * c + vE.z * s;
    const mx = spalla.x + dir.x * d, my = spalla.y + dir.y * d, mz = spalla.z + dir.z * d, g = vetro.aria;
    return Math.min(
      g(spalla.x + (ex - spalla.x) * 0.55, spalla.y + (ey - spalla.y) * 0.55, spalla.z + (ez - spalla.z) * 0.55) - f.braccio,
      g(ex, ey, ez) - Math.max(f.braccio, f.avambraccio),
      g(ex + (mx - ex) * 0.4, ey + (my - ey) * 0.4, ez + (mz - ez) * 0.4) - f.avambraccio,
      g(ex + (mx - ex) * 0.75, ey + (my - ey) * 0.75, ez + (mz - ez) * 0.75) - f.avambraccio) - MARGINE;
  }
  // il giro del gomito: 0 se il braccio sta dentro, se no il più piccolo che lo tiene dentro (vicino a quello di prima),
  // se no quello che esce meno
  function sceltaGiro(l, spalla, dir, d, x, h, polo) {
    if (ariaBraccio(l, spalla, dir, d, x, h, polo, 0) >= 0) return 0;
    const prima = S['fi' + l];
    let meglio = 0, costo = Infinity, alto = 0, migliore = -Infinity;
    for (const fi of GIRI) {
      const a = ariaBraccio(l, spalla, dir, d, x, h, polo, fi);
      if (a > migliore) { migliore = a; alto = fi; }
      const c = Math.abs(fi) + 0.5 * Math.abs(fi - prima);
      if (a >= 0 && c < costo) { costo = c; meglio = fi; }
    }
    return costo < Infinity ? meglio : alto;
  }

  const meta = { Sx: new THREE.Vector3(), Dx: new THREE.Vector3() }, giro = { Sx: new THREE.Quaternion(), Dx: new THREE.Quaternion() };
  const pref = { Sx: null, Dx: null }, kp = { Sx: 0, Dx: 0 }, kg = { Sx: 0, Dx: 0 };
  // il gesto di ogni braccio: quale, a che punto (u) e da quanto è stato interrotto (via, s)
  const gesti = { Sx: { ge: null, u: 0, via: 0 }, Dx: { ge: null, u: 0, via: 0 } };
  let maniFerme = false;   // vedi `fermo` in muovi: letto da braccio() per le dita
  function muovi(dt, st = {}) {
    dt = clamp(dt || 0, 0, 0.1);
    maniFerme = !!st.fermo;
    const t = (st.t || 0) + seme * 17.3, rol = clamp(st.rol || 0, -1, 1), bec = clamp(st.bec || 0, -1.5, 1.5), gas = clamp(st.gas ?? 0.6, 0, 1);
    // ---- dove guarda ----
    let G = 0, A = 0, svelto = 9;
    if (st.guarda) {
      const p = st.guarda, l = Math.hypot(p.x, p.y, p.z) || 1;
      G = Math.atan2(-p.x, -p.z); A = Math.asin(clamp(p.y / l, -1, 1));
      // proprio dietro: si gira dal lato dove sta già guardando, senza scattare da una spalla all'altra
      if (Math.abs(G) > 2.6 && S.testaG * G < 0) G = Math.sign(S.testaG) * 2.6;
    } else {
      // dove va l'aereo, e ogni 5 secondi circa un'occhiata: a destra, a sinistra, alle spalle o agli strumenti
      G = -rol * 0.65; A = clamp(bec * 0.35, -0.25, 0.45);
      const ciclo = 5.2, n = Math.floor(t / ciclo), u = t - n * ciclo, c = caso(n + seme * 31), inizio = 0.6 + caso(n * 3.7 + seme) * 2.2;
      const k = sali(u, inizio, inizio + 0.25, inizio + 1.25, inizio + 1.6);
      const [og, oa] = c < 0.3 ? [1.25, 0.18] : c < 0.6 ? [-1.25, 0.18] : c < 0.75 ? [2.1, 0.1] : c < 0.9 ? [-2.1, 0.1] : [0.1, -0.55];
      G = lerp(G, og, k); A = lerp(A, oa, k); svelto = 7;
    }
    const gc = clamp(st.g ?? 1, -1.5, 7);
    G = clamp(G, -135 * GRADI, 135 * GRADI); A = clamp(A, -38 * GRADI, 52 * GRADI);
    // il primo fotogramma è già nella posa giusta
    scatta = !nato;
    if (!nato) { nato = true; S.testaG = G; S.testaS = A; S.g = gc; }
    molla(S, 'testaG', G, svelto, dt); molla(S, 'testaS', A, svelto, dt); molla(S, 'g', gc, 5, dt); S.tdi += dt;
    // oltre i 55° il busto gira con la testa (guardare alle sei)
    const oltre = Math.sign(S.testaG) * Math.max(0, Math.abs(S.testaG) - 55 * GRADI);
    molla(S, 'bustoG', clamp(oltre * 0.6, -0.8, 0.8), 6, dt);
    // il corpo resta indietro: nella virata che comincia va verso l'esterno, coi g si schiaccia in avanti
    molla(S, 'bustoL', clamp(rol * 0.16, -0.16, 0.16), 4.5, dt);
    molla(S, 'bustoA', clamp((S.g - 1) * 0.022, -0.06, 0.12) + Math.min(0.14, Math.abs(oltre) * 0.2), 5, dt);
    // (17/12) quando parla alla radio (trailer) la testa fa piccoli cenni al ritmo delle sillabe, circa 1°: le mani non si muovono
    molla(S, 'parla', st.parla ? 1 : 0, 14, dt);
    const cenno = S.parla * 0.018 * Math.sin(t * 11 + 2.2 * Math.sin(t * 3.1)) * (0.6 + 0.4 * Math.sin(t * 5.3 + 1));
    const respiro = Math.sin(t * 1.9) * 0.012, vibra = Math.sin(t * 31 + seme) * 0.0016 * (1 + Math.max(0, S.g - 2));
    // ---- busto ----
    per.Colonna.quaternion.setFromEuler(eu.set(-S.bustoA * 0.5, S.bustoG * 0.4, S.bustoL * 0.5));
    per.Petto.quaternion.setFromEuler(eu.set(-S.bustoA * 0.5 + respiro, S.bustoG * 0.6, S.bustoL * 0.5));
    // ---- collo e testa: quello che manca al giro, con la testa giù sotto i g ----
    const restaG = clamp(S.testaG - S.bustoG, -82 * GRADI, 82 * GRADI), peso = clamp((S.g - 1.5) * 4, 0, 18) * GRADI;
    per.Collo.position.copy(fermo.Collo); per.Collo.position.y += vibra - clamp((S.g - 1) * 0.004, 0, 0.02);
    per.Collo.quaternion.setFromEuler(eu.set(S.testaS * 0.35 - peso * 0.6 + S.bustoA * 0.6, restaG * 0.38, -S.bustoL * 0.5));
    // girando la testa di lato la si inclina un poco, come fa chiunque guardi sopra la spalla
    per.Testa.quaternion.setFromEuler(eu.set(S.testaS * 0.65 - peso * 0.4 + S.bustoA * 0.4 + cenno, restaG * 0.62, -S.bustoL * 0.4 - restaG * 0.1));
    radice.updateMatrixWorld(true);
    per.Petto.getWorldQuaternion(qm);
    // ---- le mani sui comandi ----
    molla(S, 'dxX', rol * 0.06, 12, dt); molla(S, 'dxZ', clamp(bec * 0.05 + (S.g - 1) * 0.008, -0.06, 0.06), 12, dt); molla(S, 'sxZ', -(gas - 0.6) * 0.1, 5, dt);
    // (18/12, Davide) mani ferme: la destra non segue lo stick, la sinistra non segue la manetta, nessun gesto: le mani restano
    // dove le ha messe la posa seduta, qualunque cosa faccia l'aereo
    if (maniFerme) { S.dxX = S.dxZ = S.sxZ = 0; S.vdxX = S.vdxZ = S.vsxZ = 0; gesti.Sx.ge = gesti.Dx.ge = null; }
    meta.Dx.copy(arti.Dx.mano); meta.Dx.x += S.dxX; meta.Dx.z += S.dxZ; meta.Dx.y -= Math.abs(S.dxX) * 0.2;
    meta.Sx.copy(arti.Sx.mano); meta.Sx.z += S.sxZ;
    giro.Dx.setFromEuler(eu.set(S.dxZ * 4, 0, -S.dxX * 5)); giro.Sx.identity();
    // i gesti, braccio per braccio. Un gesto interrotto (la regia ne chiede un altro, o nessuno, prima che finisca) non
    // sparisce di colpo: il suo braccio torna sui comandi in USCITA secondi dalla posa in cui era (15/12: nel primo
    // piano del pilota, a 8,75 s, «indica» lasciava il posto a «segnale» e la mano sinistra saltava di 44 cm in 1/30 s)
    const ge = !maniFerme && st.gesto && GESTI[st.gesto.nome], u = st.gesto ? st.gesto.u : 0, vale = ge && u >= 0 && u < ge.durata;
    pref.Sx = pref.Dx = null; kp.Sx = kp.Dx = kg.Sx = kg.Dx = 0;
    for (const l of LATI) {
      const g = gesti[l];
      if (vale && (ge.mano === 'due' || ge.mano === l)) { g.ge = ge; g.u = u; g.via = 0; }
      else if (g.ge) { g.via += dt; if (g.via >= USCITA) g.ge = null; }
      if (!g.ge) continue;
      const m = g.ge.via(g.u, l === 'Dx' ? 1 : -1), k = m.k * (1 - smoothstep(g.via, 0, USCITA));
      if (!(k > 0)) continue;
      // il punto gira con la testa, ma al più di 50°: più indietro la mano finirebbe dietro la spalla
      vA.set(...m.p); if (g.ge.testa) vA.applyAxisAngle(SU, clamp(S.testaG * 0.85, -50 * GRADI, 50 * GRADI));
      meta[l].lerp(vA, k);
      if (m.punta) q0.setFromUnitVectors(vE.copy(dati.forme[l].punta).normalize(), vF.fromArray(m.punta).normalize());
      else q0.setFromEuler(eu.set(m.r[0] * GRADI, m.r[1] * GRADI, m.r[2] * GRADI));
      giro[l].slerp(q0, k); kg[l] = k;
      if (g.ge.gomito) { pref[l] = g.ge.gomito; kp[l] = k; }
    }
    braccio('Dx', meta.Dx, giro.Dx, qm, pref.Dx, kp.Dx, kg.Dx, dt); braccio('Sx', meta.Sx, giro.Sx, qm, pref.Sx, kp.Sx, kg.Sx, dt);
    radice.updateMatrixWorld(true);
    volto.segui(per.Testa.matrixWorld); volto.aggiorna(dt, t, st.parla ? 1 : 0);
  }
  muovi(0, {});
  nato = false;
  return { maglia, muovi, ossa: per, stato: S };
}

// ---------------------------------------------------------------- dove guarda chi vola

const vN = new THREE.Vector3(), qI = new THREE.Quaternion();
// il nemico più vicino entro `raggio` metri fra due elenchi di aerei della simulazione: il punto nel mondo, o null
export function nemicoVicino(elenchi, x, y, z, squadra, raggio, out) {
  let meglio = raggio * raggio, trovato = false;
  for (const l of elenchi) if (l) for (const a of l) {
    if (!a.vivo || a.squadra === squadra) continue;
    const dx = a.x - x, dy = a.y - y, dz = a.z - z, d2 = dx * dx + dy * dy + dz * dz;
    if (d2 < meglio && d2 > 25) { meglio = d2; out.set(a.x, a.y, a.z); trovato = true; }
  }
  return trovato ? out : null;
}
// un punto del mondo visto dal pilota di un aereo in (x, y, z) con l'assetto q: la direzione nel riferimento dell'aereo
export function daBordo(punto, x, y, z, q, out = vN) {
  return out.set(punto.x - x, punto.y - y, punto.z - z).applyQuaternion(qI.copy(q).invert());
}

// il pilota del proprio aereo: si siede nel gruppo 'PostoPilota' del clone (grafica/tettuccio.js) e si muove dallo stato del
// volo s (sim/volo.js). Torna muovi(dt, s), o null se il posto o il file non ci sono.
// s.pilota: gli ordini della regia (apertura/regia.js), vedi ordine()
const qA = new THREE.Quaternion(), vP = new THREE.Vector3(), vG = new THREE.Vector3();
export function siediPilota(clone, dati, squadra) {
  const posto = clone.getObjectByName('PostoPilota');
  if (!posto || !dati) return null;
  const p = creaPilota(dati, 0.37, () => gabbiaDelPosto(posto)), g = carico();
  posto.add(p.maglia);
  const toppa = creaToppa(dati, p.ossa);
  if (toppa) posto.add(toppa.mesh);
  let t = 0;
  return (dt, s) => {
    t += dt;
    if (!s || !s.q) { p.muovi(dt, { t }); if (toppa) toppa.segui(); return; }
    qA.set(s.q[1], s.q[2], s.q[3], s.q[0]);
    p.muovi(dt, { t, rol: s.rol || 0, bec: s.wP || 0, g: s.dir ? g(dt, s.dir[0], s.dir[1], s.dir[2], s.vel || 100) : 1, gas: s.gas, gesto: s.pilota && s.pilota.gesto, parla: s.pilota && s.pilota.parla, fermo: !!(s.pilota && s.pilota.fermo),
      guarda: ordine(s.pilota, s, s.pos[0], s.pos[1], s.pos[2], qA, s.squadra ?? squadra) });
    if (toppa) toppa.segui();
  };
}
// dove guarda: { verso: [x, y, z] } nel riferimento dell'aereo o { guarda: { x, y, z } } nel mondo, se lo dice la regia;
// { verso: null } = da solo; senza ordini il nemico vicino (entro 1,3 km), se no null (le occhiate di creaPilota)
export function ordine(o, s, x, y, z, q, squadra) {
  if (o && o.verso !== undefined) return o.verso ? vG.set(o.verso[0], o.verso[1], o.verso[2]) : null;
  const b = o && o.guarda ? o.guarda : nemicoVicino([s.zeri, s.stormo], x, y, z, squadra, 1300, vP);
  return b ? daBordo(b, x, y, z, q, vG) : null;
}
// i g di un aereo: quanto gira la direzione di volo in un secondo per la velocità, più il peso; lisciati su un quarto di s
export function carico() {
  let px = 0, py = 0, pz = 0, prima = false, g = 1;
  return (dt, x, y, z, vel) => {
    if (dt > 0) {
      if (prima) g += (Math.min(7, 1 + Math.hypot(x - px, y - py, z - pz) / dt * vel / 9.81) - g) * Math.min(1, dt * 4);
      px = x; py = y; pz = z; prima = true;
    }
    return g;
  };
}
