// Aurora Squadron: Pacific 1942 — i rottami con la fisica di Jolt (10/12). Davide: «metti direttamente la fisica di
// jolt dentro e pubblica tutto». Solo grafica, come gli effetti: la simulazione (src/sim) non sa niente di questi pezzi,
// partita e replay restano identici (VERSIONE_REGOLE non cambia). Qui si usa Math.random liberamente.
//
// Cosa si vede:
//  · un aereo abbattuto in volo perde pezzi di lamiera che cadono girando e frenati dall'aria (uno fuma, uno brucia);
//  · l'aereo che si schianta non sparisce più: resta il relitto (lo stesso modello) che rotola, scivola e si ferma.
//    A terra annerisce e brucia, in mare galleggia una decina di secondi e poi va giù;
//  · gli edifici che crollano spargono assi, blocchi di muro e lamiere del tetto;
//  · mezzi, aerei parcheggiati e contraerea distrutti lanciano schegge;
//  · intorno a una nave affondata galleggiano assi, casse e lamiere, poi affondano anche loro;
//  · lo schianto del giocatore: i pezzi del suo aereo.
//
// Jolt (npm jolt-physics 1.1.2, WebAssembly, licenza MIT) si scarica solo quando lo chiede main.js (finito il trailer, o
// al primo volo): mai nella prima schermata. ~0,9 MB compressi. Se non arriva (rete, telefono senza memoria, CSP) non ci
// sono rottami e il gioco resta com'era. Il terreno per Jolt sono tasselli di quote (256 m, un punto ogni 8 m) presi da
// quotaSuolo, fatti a pezzi tra un fotogramma e l'altro quando un rottame ci sta per arrivare sopra; il mare è a quota 0
// e fa galleggiare (ApplyBuoyancyImpulse: Jolt calcola la parte immersa di ogni pezzo).
// La fisica gira a 30 passi al secondo e la grafica interpola tra gli ultimi due. Il numero di pezzi ha un tetto per
// qualità; se un passo costa troppo (misurato), il tetto scende da solo.

import * as THREE from 'three';
import { ConvexGeometry } from 'three/addons/geometries/ConvexGeometry.js';
import { quotaSuolo, LIVELLO_MARE } from '../sim/mondo.js';
import { amica } from '../squadre.js';
import { TIPI_NAVE } from '../sim/navi.js';
import { HZ } from '../sim/volo.js';
import { vesti } from './flotta.js';

const PASSO = 1 / 30;
// tasselli di terreno: LATO metri, CAMPIONI × CAMPIONI quote; sotto FONDO il fondale non serve (lì si affonda e basta)
const LATO = 256, CAMPIONI = 33, FONDO = -20;
// livelli di Jolt: il terreno fermo e i pezzi che si muovono (i pezzi si urtano anche tra loro)
const FERMO = 0, MOBILE = 1;
// ?rottami=0 nell'indirizzo: niente Jolt (per i confronti di costo)
const SPENTO = typeof location !== 'undefined' && new URLSearchParams(location.search).get('rottami') === '0';

const caso = (a, b) => a + Math.random() * (b - a);
const intorno = r => (Math.random() - 0.5) * 2 * r;
const scegli = l => l[(Math.random() * l.length) | 0];
const K = h => new THREE.Color(h);
// i colori dei pezzi (moltiplicano il bianco del materiale): livree, legno, muri, mezzi, navi. Il nero bruciato in tutti
const TINTE = {
  giappone: ['#bdb99c', '#a7a48f', '#4f5b3a', '#55613f', '#1d201f', '#2b2826', '#8f9294'].map(K),
  usa: ['#7d8c99', '#5c5d40', '#a9adb0', '#9a9c9e', '#3a3f44', '#2b2826'].map(K),
  legno: ['#6b5238', '#5a4632', '#7b6446', '#4a3a2a', '#2d2a27'].map(K),
  muro: ['#8d8a82', '#a29b8c', '#6f6a62', '#7a7266', '#2d2a27'].map(K),
  tetto: ['#5a4a3c', '#4a4440', '#3d3a36', '#6e6458'].map(K),
  mezzo: ['#4c5236', '#2f312b', '#3d4038', '#5c5d40', '#2b2826'].map(K),
  nave: ['#5d4a36', '#6d5a3e', '#5b6066', '#3d4146', '#2b2826'].map(K),
};
const SCURO = new THREE.Color(0.3, 0.28, 0.26);   // il relitto bruciato (come gli aerei a terra distrutti, nemici3d.js)

// ---- le forme dei pezzi, in misura 1: la stessa per la grafica (facce piatte) e per Jolt (guscio convesso) ----
function generatore(seme) { return () => ((seme = (seme * 1103515245 + 12345) >>> 0) / 4294967296); }
// una lamiera: pannello sottile largo 2 m, un po' piegato, con gli angoli strappati
function puntiLamiera(seme) {
  const r = generatore(seme), p = [], piega = (r() - 0.5) * 0.5;
  for (const sx of [-1, 1]) for (const sz of [-1, 1]) for (const sy of [-1, 1]) {
    const x = sx * (0.5 + 0.5 * r()), z = sz * (0.28 + 0.27 * r());
    p.push(new THREE.Vector3(x, sy * 0.06 + piega * x * x, z));
  }
  for (let k = 0; k < 4; k++) {
    const x = (r() - 0.5) * 1.8, z = (k % 2 ? 1 : -1) * 0.55 * (0.6 + 0.4 * r());
    p.push(new THREE.Vector3(x, (k < 2 ? 0.06 : -0.06) + piega * x * x, z));
  }
  return p;
}
// un blocco di muro o di cemento: un sasso storto di circa un metro
function puntiBlocco(seme) {
  const r = generatore(seme), p = [];
  for (const sx of [-1, 1]) for (const sy of [-1, 1]) for (const sz of [-1, 1])
    p.push(new THREE.Vector3(sx * (0.3 + 0.2 * r()), sy * (0.22 + 0.18 * r()), sz * (0.3 + 0.2 * r())));
  for (let k = 0; k < 3; k++) p.push(new THREE.Vector3((r() - 0.5) * 1.1, (r() - 0.5) * 0.9, (r() - 0.5) * 1.1));
  return p;
}
const FORME = [
  { nome: 'lamiera', punti: puntiLamiera(11) }, { nome: 'lamiera', punti: puntiLamiera(29) }, { nome: 'lamiera', punti: puntiLamiera(47) },
  { nome: 'blocco', punti: puntiBlocco(5) }, { nome: 'blocco', punti: puntiBlocco(17) },
  { nome: 'asse', scatola: [0.14, 0.06, 1.2] },    // un'asse di 2,4 m
  { nome: 'cassa', scatola: [0.5, 0.5, 0.5] },     // una cassa di un metro
];
const DI = { lamiera: [0, 1, 2], blocco: [3, 4], asse: [5], cassa: [6] };
// le misure (Jolt vuole una forma per misura: si fanno la prima volta che servono)
const MISURE = { lamiera: [0.45, 0.75, 1.2], blocco: [0.5, 0.9, 1.4], asse: [0.8, 1.2, 1.6], cassa: [0.8, 1.1] };
// le direzioni per il guscio dei relitti: il punto più lontano del modello in ognuna (26 punti al massimo)
const DIREZIONI = [];
for (const x of [-1, 0, 1]) for (const y of [-1, 0, 1]) for (const z of [-1, 0, 1]) if (x || y || z) DIREZIONI.push(new THREE.Vector3(x, y, z).normalize());

// scena: la scena di three; q: la qualità (QUALITA in scena.js); eff: gli effetti (grafica/effetti.js);
// fonte: { terreno(): il terreno della partita, relitto(a): { chiave, geometria, materiale, tinta } dell'aereo a (nemici3d) }
export function creaRottami(scena, q, eff, fonte) {
  const TETTO = q.ombre >= 2048 ? 160 : q.ombre ? 100 : 60;      // pezzi insieme, al massimo
  const TANTI = q.ombre >= 2048 ? 1 : q.ombre ? 0.75 : 0.5;     // quanti pezzi per ogni rottura
  const RELITTI = q.ombre >= 2048 ? 8 : q.ombre ? 6 : 4;          // relitti di aerei insieme, al massimo
  const BUDGET = q.ombre >= 2048 ? 2.5 : 2;                        // ms per fotogramma oltre i quali il tetto scende
  let tetto = TETTO;

  // ---- la grafica: un gruppo di istanze per forma (una chiamata di disegno ciascuno), uno per ogni modello di relitto ----
  const mat = vesti(new THREE.MeshLambertMaterial({ color: 0xffffff, flatShading: true }));
  const gruppi = FORME.map(F => {
    let g;
    if (F.scatola) g = new THREE.BoxGeometry(F.scatola[0] * 2, F.scatola[1] * 2, F.scatola[2] * 2);
    else g = new ConvexGeometry(F.punti);
    const im = new THREE.InstancedMesh(g, mat, TETTO);
    im.instanceColor = new THREE.InstancedBufferAttribute(new Float32Array(TETTO * 3), 3);
    im.count = 0; im.visible = false; im.frustumCulled = false;
    if (q.ombre) { im.castShadow = true; im.receiveShadow = true; }
    scena.add(im);
    return { im, n: 0 };
  });
  const relittiG = new Map();   // chiave del modello → { im, n, geometria }
  function gruppoRelitto(R) {
    let g = relittiG.get(R.chiave);
    if (g && g.geometria !== R.geometria) { scena.remove(g.im); g.im.dispose(); g = null; }   // è arrivato il modello vero
    if (!g) {
      const im = new THREE.InstancedMesh(R.geometria, R.materiale, RELITTI);
      im.instanceColor = new THREE.InstancedBufferAttribute(new Float32Array(RELITTI * 3), 3);
      im.count = 0; im.visible = false; im.frustumCulled = false;
      if (q.ombre) { im.castShadow = true; im.receiveShadow = true; }
      scena.add(im);
      g = { im, n: 0, geometria: R.geometria };
      relittiG.set(R.chiave, g);
    }
    return g;
  }

  // ---- Jolt: si carica a richiesta ----
  let stato = SPENTO ? 'spento' : 'fermo';   // fermo → carica → pronto (o 'no' se non è arrivato)
  let J = null, jolt = null, bi = null;
  let rP, qT, vT, wT, sup, su, fermo, gravita;
  const forme = new Map();   // forme di Jolt per forma e misura
  const formeRelitto = new Map();
  function carica() {
    if (stato !== 'fermo') return;
    stato = 'carica';
    const t0 = performance.now();
    Promise.all([import('jolt-physics/wasm'), import('jolt-physics/jolt-physics.wasm.wasm?url')])
      .then(([m, u]) => m.default({ locateFile: () => u.default }))
      .then(Jolt => { avvia(Jolt); stato = 'pronto'; misure.avvio = Math.round(performance.now() - t0); })
      .catch(e => { stato = 'no'; console.warn('rottami: Jolt non è partito, niente rottami', e); });
  }
  function avvia(Jolt) {
    J = Jolt;
    const filtro = new J.ObjectLayerPairFilterTable(2);
    filtro.EnableCollision(FERMO, MOBILE); filtro.EnableCollision(MOBILE, MOBILE);
    const bp = new J.BroadPhaseLayerInterfaceTable(2, 2);
    bp.MapObjectToBroadPhaseLayer(FERMO, new J.BroadPhaseLayer(0));
    bp.MapObjectToBroadPhaseLayer(MOBILE, new J.BroadPhaseLayer(1));
    const st = new J.JoltSettings();
    st.mMaxBodies = 1024; st.mMaxBodyPairs = 4096; st.mMaxContactConstraints = 2048;
    st.mObjectLayerPairFilter = filtro; st.mBroadPhaseLayerInterface = bp;
    st.mObjectVsBroadPhaseLayerFilter = new J.ObjectVsBroadPhaseLayerFilterTable(bp, 2, filtro, 2);
    jolt = new J.JoltInterface(st);
    J.destroy(st);
    bi = jolt.GetPhysicsSystem().GetBodyInterface();
    // vettori di passaggio (Jolt li copia): niente oggetti nuovi a ogni pezzo
    rP = new J.RVec3(0, 0, 0); qT = new J.Quat(0, 0, 0, 1); vT = new J.Vec3(0, 0, 0); wT = new J.Vec3(0, 0, 0);
    sup = new J.RVec3(0, LIVELLO_MARE, 0); su = new J.Vec3(0, 1, 0); fermo = new J.Vec3(0, 0, 0); gravita = new J.Vec3(0, -9.81, 0);
  }

  function formaJolt(i, m) {
    const k = i * 1000 + Math.round(m * 100);
    let f = forme.get(k);
    if (f) return f;
    const F = FORME[i];
    if (F.scatola) {
      vT.Set(F.scatola[0] * m, F.scatola[1] * m, F.scatola[2] * m);
      f = new J.BoxShape(vT, Math.min(0.05, F.scatola[1] * m * 0.5));
    } else {
      const cs = new J.ConvexHullShapeSettings();
      for (const p of F.punti) { vT.Set(p.x * m, p.y * m, p.z * m); cs.mPoints.push_back(vT); }
      cs.mMaxConvexRadius = 0.03;
      const r = cs.Create();
      f = r.IsValid() ? r.Get() : null;
      if (f) f.AddRef();
      J.destroy(cs);
      if (!f) return null;
    }
    if (F.scatola) f.AddRef();
    forme.set(k, f);
    return f;
  }
  // il guscio di un relitto: i punti più lontani del modello in 26 direzioni (un diamante che tiene ali, muso e coda)
  function formaRelitto(geo) {
    let f = formeRelitto.get(geo);
    if (f !== undefined) return f;
    const pos = geo.attributes.position, n = pos.count, passo = Math.max(1, Math.floor(n / 8000));
    const migliore = DIREZIONI.map(() => -Infinity), punti = DIREZIONI.map(() => new THREE.Vector3()), v = new THREE.Vector3();
    for (let i = 0; i < n; i += passo) {
      v.fromBufferAttribute(pos, i);
      for (let k = 0; k < DIREZIONI.length; k++) { const d = v.dot(DIREZIONI[k]); if (d > migliore[k]) { migliore[k] = d; punti[k].copy(v); } }
    }
    const cs = new J.ConvexHullShapeSettings();
    for (const p of punti) { vT.Set(p.x, p.y, p.z); cs.mPoints.push_back(vT); }
    cs.mMaxConvexRadius = 0.1;
    const r = cs.Create();
    f = r.IsValid() ? r.Get() : null;
    if (f) f.AddRef();
    J.destroy(cs);
    formeRelitto.set(geo, f);
    return f;
  }

  // ---- il terreno: tasselli di quote fatti quando servono ----
  const tasselli = new Map(), coda = [];
  let ora = 0;
  const chiaveT = (i, j) => (i + 5000) * 10000 + (j + 5000);
  const quota = (x, z) => quotaSuolo(fonte.terreno(), x, z);
  // il tassello sotto (x, z): subito (lo si costruisce adesso, ~1 ms) o in coda (a pezzi tra un fotogramma e l'altro)
  function tassello(x, z, subito) {
    const i = Math.floor(x / LATO), j = Math.floor(z / LATO), k = chiaveT(i, j);
    let t = tasselli.get(k);
    if (!t) {
      t = { i, j, k, uso: ora, pronto: false, corpo: null, quote: new Float32Array(CAMPIONI * CAMPIONI), riga: 0, max: -Infinity, inCoda: false };
      tasselli.set(k, t);
    }
    t.uso = ora;
    if (!t.pronto) {
      if (subito) costruisci(t, Infinity);
      else if (!t.inCoda) { t.inCoda = true; coda.push(t); }
    }
    return t;
  }
  function costruisci(t, budget) {
    const terreno = fonte.terreno(), t0 = performance.now(), x0 = t.i * LATO, z0 = t.j * LATO, passo = LATO / (CAMPIONI - 1);
    while (t.riga < CAMPIONI) {
      const z = z0 + t.riga * passo, o = t.riga * CAMPIONI;
      for (let a = 0; a < CAMPIONI; a++) {
        const h = Math.max(FONDO, quotaSuolo(terreno, x0 + a * passo, z));
        t.quote[o + a] = h; if (h > t.max) t.max = h;
      }
      t.riga++;
      if (performance.now() - t0 > budget) return false;
    }
    // tutto mare profondo: niente corpo, i pezzi affondano e si tolgono prima di arrivare al fondo
    if (t.max > FONDO + 0.5) {
      const hf = new J.HeightFieldShapeSettings();
      vT.Set(x0, 0, z0); hf.mOffset = vT;
      wT.Set(passo, 1, passo); hf.mScale = wT;
      hf.mSampleCount = CAMPIONI; hf.mBlockSize = 4;
      const N = CAMPIONI * CAMPIONI;
      hf.mHeightSamples.resize(N);
      new Float32Array(J.HEAPF32.buffer, J.getPointer(hf.mHeightSamples.data()), N).set(t.quote);
      const r = hf.Create();
      if (r.IsValid()) {
        rP.Set(0, 0, 0); qT.Set(0, 0, 0, 1);
        const bs = new J.BodyCreationSettings(r.Get(), rP, qT, J.EMotionType_Static, FERMO);
        bs.mFriction = 0.8; bs.mRestitution = 0.1;
        t.corpo = bi.CreateBody(bs);
        bi.AddBody(t.corpo.GetID(), J.EActivation_DontActivate);
        J.destroy(bs);
      }
      J.destroy(hf);
    }
    t.quote = null; t.pronto = true; t.inCoda = false;
    return true;
  }
  function togliTassello(t) {
    if (t.corpo) { const id = t.corpo.GetID(); bi.RemoveBody(id); bi.DestroyBody(id); }
    tasselli.delete(t.k);
  }

  // ---- i pezzi ----
  const pezzi = [];
  const mM = new THREE.Matrix4(), vS = new THREE.Vector3(), vP = new THREE.Vector3(), qR = new THREE.Quaternion(), col = new THREE.Color();
  let relittiVivi = 0;
  // i: forma (FORME) o null per un relitto; o: { tinta, vita, galleggia, affonda, smorza, smorzaGiro, attrito, rimbalzo,
  // fumo, fuoco, rogo, schiuma, gruppo, scala, brucia }
  function pezzo(forma, x, y, z, quat, vx, vy, vz, wx, wy, wz, o) {
    if (!forma) return null;
    rP.Set(x, y, z); qT.Set(quat.x, quat.y, quat.z, quat.w);
    const bs = new J.BodyCreationSettings(forma, rP, qT, J.EMotionType_Dynamic, MOBILE);
    vT.Set(vx, vy, vz); bs.mLinearVelocity = vT;
    wT.Set(wx, wy, wz); bs.mAngularVelocity = wT;
    bs.mFriction = o.attrito ?? 0.6; bs.mRestitution = o.rimbalzo ?? 0.2;
    bs.mLinearDamping = o.smorza ?? 0.1; bs.mAngularDamping = o.smorzaGiro ?? 0.1;
    // (10/12, prova in Node) a 30 passi al secondo una lamiera sottile che cade passa attraverso il terreno: tutti i pezzi
    // usano il controllo continuo (costa solo quando un pezzo si muove più di una frazione della sua misura in un passo)
    bs.mMotionQuality = J.EMotionQuality_LinearCast;
    const corpo = bi.CreateBody(bs);
    J.destroy(bs);
    if (!corpo || !J.getPointer(corpo)) return null;
    bi.AddBody(corpo.GetID(), J.EActivation_Activate);
    const p = {
      corpo, gruppo: o.gruppo, scala: o.scala ?? 1, tinta: o.tinta.clone(), brucia: 0, bruciaFino: o.brucia ?? 0,
      nato: ora, vita: o.vita ?? 40, galleggia: o.galleggia ?? 0.6, affonda: o.affonda ?? 0, raggio: o.raggio ?? 1,
      trascina: o.trascina ?? 0.6, fumo: o.fumo || 0, fuoco: o.fuoco || 0, rogo: o.rogo || 0, schiuma: o.schiuma || 0,
      relitto: !!o.relitto, inAcqua: -1, prossimoFumo: 0, giu: -1,
      p0: new THREE.Vector3(x, y, z), p1: new THREE.Vector3(x, y, z), q0: quat.clone(), q1: quat.clone(),
    };
    pezzi.push(p);
    if (p.relitto) relittiVivi++;
    return p;
  }
  // un pezzo comune: forma per nome, misura a caso tra quelle (o quella data)
  function pezzoDi(nome, x, y, z, vx, vy, vz, giro, o) {
    const i = scegli(DI[nome]), m = o.misura ?? scegli(MISURE[nome]);
    qR.setFromAxisAngle(vS.set(intorno(1), intorno(1), intorno(1)).normalize(), Math.random() * 6.283);
    const F = FORME[i], ext = F.scatola ? Math.max(...F.scatola) : 1;
    return pezzo(formaJolt(i, m), x, y, z, qR, vx, vy, vz, intorno(giro), intorno(giro), intorno(giro),
      { ...o, gruppo: gruppi[i], scala: m, raggio: ext * m });
  }
  // fine di un pezzo: via da Jolt; se è a terra scende sotto il suolo in un paio di secondi (non sparisce di colpo)
  function togli(p, scendendo) {
    if (p.corpo) { const id = p.corpo.GetID(); bi.RemoveBody(id); bi.DestroyBody(id); p.corpo = null; }
    if (p.relitto) { relittiVivi--; p.relitto = false; p.eraRelitto = true; }
    if (scendendo) { p.giu = 0; p.p0.copy(p.p1); p.q0.copy(p.q1); }
    else p.morto = true;
  }
  // c'è troppo: via i più vecchi (non i relitti, se si può)
  function fattiPosto(quanti, relitto) {
    let vivi = 0;
    for (const p of pezzi) if (p.corpo) vivi++;
    let troppi = vivi + quanti - tetto;
    for (let k = 0; troppi > 0 && k < pezzi.length; k++) { const p = pezzi[k]; if (p.corpo && !p.relitto) { togli(p, true); troppi--; } }
    if (relitto && relittiVivi >= RELITTI) for (const p of pezzi) if (p.relitto) { togli(p, true); break; }
  }
  const pronto = () => stato === 'pronto';
  let camX = 0, camY = 0, camZ = 0;
  const lontano = (x, y, z, d) => (x - camX) ** 2 + (y - camY) ** 2 + (z - camZ) ** 2 > d * d;

  // ---- le rotture ----
  // un aereo abbattuto in volo: lamiere che volano via con la sua velocità più uno scatto, frenate dall'aria
  function scoppioAereo(a, r) {
    if (!pronto() || lontano(r.x, r.y, r.z, 2200)) return;
    const pal = amica(a.squadra || 0) ? TINTE.usa : TINTE.giappone, grande = a.ruolo ? 1.4 : 1;
    const n = Math.max(3, Math.round(6 * grande * TANTI));
    fattiPosto(n);
    for (let k = 0; k < n; k++) {
      const d = vS.set(intorno(1), intorno(1) + 0.25, intorno(1)).normalize(), sp = caso(12, 30);
      const m = k < 2 ? MISURE.lamiera[2] * grande : scegli(MISURE.lamiera.slice(0, 2));
      pezzoDi('lamiera', r.x + d.x * 2, r.y + d.y * 1.5, r.z + d.z * 2, r.vx * 0.85 + d.x * sp, r.vy * 0.85 + d.y * sp + 3, r.vz * 0.85 + d.z * sp, 12,
        { misura: m, tinta: scegli(pal), vita: caso(25, 40), galleggia: 0.7, affonda: caso(4, 8), smorza: k < 2 ? 0.2 : 0.35, smorzaGiro: 0.12,
          fumo: k === 0 ? 3.5 : 0, fuoco: k === 1 ? 1.4 : 0 });
    }
  }
  // (16/12) un pezzo che si stacca da un aereo danneggiato ma ancora in volo (a 30%, 55% e 80% di vita persa): una lamiera
  // che cade girando dal lato dell'ala, la prima volta con una scia di fumo, l'ultima con un po' di fuoco
  function pezzoStaccato(a, r, stadio) {
    if (!pronto() || lontano(r.x, r.y, r.z, 1800)) return;
    fattiPosto(1);
    const lato = stadio % 2 ? -1 : 1, grande = a.ruolo ? 1.4 : 1;
    const dx = r.fz * lato, dz = -r.fx * lato, l = Math.hypot(dx, dz) || 1;   // di fianco all'aereo, in orizzontale
    const pal = amica(a.squadra || 0) ? TINTE.usa : TINTE.giappone;
    pezzoDi('lamiera', r.x + dx / l * 3 * grande, r.y, r.z + dz / l * 3 * grande, r.vx * 0.9 + dx / l * 7, r.vy * 0.9 - 1, r.vz * 0.9 + dz / l * 7, 10,
      { misura: scegli(MISURE.lamiera.slice(0, 2)) * grande, tinta: scegli(pal), vita: caso(20, 30), galleggia: 0.7, affonda: caso(4, 8), smorza: 0.3, smorzaGiro: 0.12,
        fumo: stadio === 0 ? 3 : 0, fuoco: stadio === 2 ? 1.2 : 0 });
  }
  // l'aereo che tocca terra o mare: il relitto, cioè il suo modello, che rotola e scivola
  function relitto(a, r) {
    if (!pronto() || lontano(r.x, r.y, r.z, 4500) || !fonte.relitto) return;
    const R = fonte.relitto(a);
    if (!R) return;
    const forma = formaRelitto(R.geometria);
    if (!forma) return;
    const suolo = quota(r.x, r.z), mare = suolo < LIVELLO_MARE + 0.3;
    if (!mare) tassello(r.x, r.z, true);
    fattiPosto(1, true);
    // com'era orientato (come orienta() in nemici3d.js: muso verso −z, bancata × 1,25)
    const f = vP.set(r.fx, r.fy, r.fz).normalize(), dx = new THREE.Vector3().crossVectors(f, vS.set(0, 1, 0));
    if (dx.lengthSq() < 1e-6) dx.set(1, 0, 0); dx.normalize();
    const u = new THREE.Vector3().crossVectors(dx, f);
    mM.makeBasis(dx, u, f.clone().negate());
    qR.setFromRotationMatrix(mM).multiply(new THREE.Quaternion().setFromAxisAngle(vS.set(0, 0, 1), -(r.bancata || 0) * 1.25));
    // lo slancio: un terzo della corsa in orizzontale (in mare meno), un piccolo rimbalzo, e gira sul muso (capottamento)
    const h = mare ? 0.22 : 0.38, giro = caso(1.2, 3) * (Math.random() < 0.5 ? -1 : 1);
    const y = mare ? LIVELLO_MARE + 0.6 : Math.max(r.y, suolo + 2.5);
    pezzo(forma, r.x, y, r.z, qR, r.vx * h, mare ? 1 : caso(3, 7), r.vz * h,
      dx.x * giro + f.x * intorno(1.5), dx.y * giro + caso(-0.6, 0.6), dx.z * giro + f.z * intorno(1.5),
      { gruppo: gruppoRelitto(R), tinta: R.tinta, relitto: true, vita: mare ? 120 : 75, galleggia: mare ? 1.3 : 0.5, affonda: caso(8, 14),
        brucia: mare ? 0.35 : 1, rogo: mare ? 0 : 14, schiuma: mare ? 12 : 0, smorza: 0.08, smorzaGiro: 0.25, attrito: 0.65, rimbalzo: 0.12,
        raggio: 4, trascina: 0.8 });
  }
  // un edificio che crolla (e: { x, y, z, r, h } di grafica/terra.js): assi, blocchi di muro e lamiere del tetto
  function crollo(e) {
    if (!pronto() || lontano(e.x, e.y, e.z, 2000)) return;
    tassello(e.x, e.z, true);
    const n = Math.max(5, Math.min(14, Math.round((4 + e.r * 0.6) * TANTI)));
    fattiPosto(n);
    for (let k = 0; k < n; k++) {
      const a = Math.random() * 6.283, rr = caso(0.2, 0.85) * e.r, s = caso(2, 8);
      const tipo = k % 7 < 3 ? 'asse' : k % 7 < 6 ? 'blocco' : 'lamiera';
      const tinta = scegli(tipo === 'asse' ? TINTE.legno : tipo === 'blocco' ? TINTE.muro : TINTE.tetto);
      pezzoDi(tipo, e.x + Math.cos(a) * rr, e.y + caso(0.3, 1) * e.h + 0.5, e.z + Math.sin(a) * rr, Math.cos(a) * s, caso(1, 6), Math.sin(a) * s, 5,
        { tinta, vita: caso(55, 75), galleggia: tipo === 'asse' ? 2 : 0.4, affonda: caso(20, 30), smorza: 0.05, smorzaGiro: 0.1 });
    }
  }
  // un bersaglio a terra distrutto: schegge che saltano in alto
  function schegge(x, y, z, pal, n, fumo = true) {
    if (!pronto() || lontano(x, y, z, 2000)) return;
    tassello(x, z, true);
    n = Math.max(2, Math.round(n * TANTI));
    fattiPosto(n);
    for (let k = 0; k < n; k++) {
      const a = Math.random() * 6.283, s = caso(4, 12);
      pezzoDi(k % 3 === 2 ? 'blocco' : 'lamiera', x + intorno(1.5), y + caso(1, 2.5), z + intorno(1.5), Math.cos(a) * s, caso(8, 18), Math.sin(a) * s, 10,
        { misura: k % 3 === 2 ? MISURE.blocco[0] : scegli(MISURE.lamiera.slice(0, 2)), tinta: scegli(pal), vita: caso(30, 45),
          galleggia: 0.6, affonda: caso(4, 8), smorza: 0.12, smorzaGiro: 0.1, fumo: fumo && k === 0 ? 2 : 0 });
    }
  }
  // una nave che salta: rottami che galleggiano lungo lo scafo, e qualche lamiera lanciata in alto
  function naufragio(n) {
    if (!pronto() || lontano(n.x, 10, n.z, 3000)) return;
    const L = TIPI_NAVE[n.tipo].lungo, largo = n.tipo === 0 ? 18 : 10;
    const m = Math.round((n.tipo === 0 ? 14 : 10) * TANTI);
    fattiPosto(m + 3);
    for (let k = 0; k < m; k++) {
      const lungo = intorno(L * 0.4), lato = (Math.random() < 0.5 ? -1 : 1) * caso(largo * 0.5, largo), s = caso(3, 9);
      const lx = -n.fz * Math.sign(lato), lz = n.fx * Math.sign(lato);
      const tipo = k % 4 < 2 ? 'asse' : k % 4 === 2 ? 'cassa' : 'lamiera';
      pezzoDi(tipo, n.x + n.fx * lungo - n.fz * lato, caso(2, 8), n.z + n.fz * lungo + n.fx * lato, lx * s, caso(4, 12), lz * s, 4,
        { tinta: scegli(TINTE.nave), vita: 75, galleggia: tipo === 'lamiera' ? 0.85 : tipo === 'cassa' ? 1.8 : 2.2, affonda: caso(35, 55),
          smorza: 0.05, smorzaGiro: 0.1, trascina: 0.9 });
    }
    for (let k = 0; k < 3; k++) {
      const a = Math.random() * 6.283, s = caso(4, 10);
      pezzoDi('lamiera', n.x + intorno(L * 0.3) * n.fx, caso(6, 14), n.z + intorno(L * 0.3) * n.fz, Math.cos(a) * s, caso(20, 30), Math.sin(a) * s, 10,
        { misura: MISURE.lamiera[2], tinta: scegli(TINTE.nave), vita: 40, galleggia: 0.8, affonda: caso(5, 10), smorza: 0.15, fuoco: 1.5 });
    }
  }
  // lo schianto del giocatore: i pezzi del suo aereo, spinti nel verso in cui andava
  function schianto(pos, dir, vel, mare) {
    if (!pronto()) return;
    const d = dir || [0, 0, -1], v = (vel || 60) * 0.3, n = Math.round(10 * TANTI);
    if (!mare) tassello(pos[0], pos[2], true);
    fattiPosto(n);
    for (let k = 0; k < n; k++) {
      const s = caso(8, 25), a = Math.random() * 6.283;
      pezzoDi(k % 4 === 3 ? 'blocco' : 'lamiera', pos[0] + intorno(2), Math.max(pos[1], (mare ? 0 : quota(pos[0], pos[2])) + 1.5), pos[2] + intorno(2),
        d[0] * v + Math.cos(a) * s, caso(6, 16), d[2] * v + Math.sin(a) * s, 12,
        { misura: k % 4 === 3 ? MISURE.blocco[0] : undefined, tinta: scegli(TINTE.usa), vita: caso(35, 50), galleggia: 0.7, affonda: caso(4, 8),
          smorza: 0.1, smorzaGiro: 0.1, fumo: k < 2 ? 2.5 : 0 });
    }
  }

  // ---- chi si rompe: si guardano gli oggetti della partita da un fotogramma all'altro ----
  const aerei = new Map();      // aereo in volo → { vivo, x, y, z, vx, vy, vz, fx, fy, fz, bancata, visto }
  const vivi = new WeakMap();   // bersaglio a terra o nave → era vivo l'ultima volta
  let fotogramma = 0;
  function segui(a) {
    let r = aerei.get(a);
    const sotto = a.y < -40;   // abbattuto a terra: la simulazione lo manda giù di colpo (sim/nemici.js, abbatti)
    if (!r) { r = { vivo: a.vivo, x: a.x, y: a.y, z: a.z, vx: 0, vy: 0, vz: 0, fx: a.fx, fy: a.fy, fz: a.fz, bancata: a.bancata || 0, visto: 0, cade: !a.vivo }; aerei.set(a, r); }
    r.visto = fotogramma;
    if (!sotto) {
      r.vx = (a.x - a.ox) * HZ; r.vy = (a.y - a.oy) * HZ; r.vz = (a.z - a.oz) * HZ;
      if (!(Math.abs(r.vx) + Math.abs(r.vy) + Math.abs(r.vz) < 2000)) r.vx = r.vy = r.vz = 0;   // un salto, non una velocità
      r.x = a.x; r.y = a.y; r.z = a.z; r.fx = a.fx; r.fy = a.fy; r.fz = a.fz; r.bancata = a.bancata || 0;
    }
    if (r.vivo && !a.vivo) { r.vivo = 0; r.cade = true; if (!sotto) scoppioAereo(a, r); }
    // il danno (vita e scudo persi sul totale): a ogni soglia passata un pezzo. Il primo sguardo non stacca niente
    // (un aereo che si vede per la prima volta già malconcio ha già perso i suoi pezzi)
    if (a.vivo && a.saluteMax) {
      const dn = 1 - ((a.salute || 0) + (a.scudo || 0)) / (a.saluteMax + (a.scudoMax || 0));
      const st = dn >= 0.8 ? 3 : dn >= 0.55 ? 2 : dn >= 0.3 ? 1 : 0;
      if (r.stadio === undefined) r.stadio = st;
      else if (st > r.stadio) { for (let k = r.stadio; k < st; k++) pezzoStaccato(a, r, k); r.stadio = st; }
      else r.stadio = st;
    }
  }
  // sparito dalla lista: se cadeva (o era vivo raso terra) ha toccato terra o mare
  function sparito(a, r) {
    const alto = r.y - Math.max(LIVELLO_MARE, quota(r.x, r.z));
    if (r.vivo ? alto > 15 : alto > 80) return;
    if (r.vivo) scoppioAereo(a, r);
    relitto(a, r);
  }
  function rotto(o) {
    const prima = vivi.get(o);
    vivi.set(o, o.vivo);
    return prima !== undefined && prima && !o.vivo;
  }
  function guarda(s) {
    fotogramma++;
    for (const a of s.zeri) segui(a);
    if (s.stormo) for (const a of s.stormo) segui(a);
    for (const [a, r] of aerei) if (r.visto !== fotogramma) { aerei.delete(a); sparito(a, r); }
    if (s.mezzi) for (const m of s.mezzi) if (rotto(m)) schegge(m.x, m.y, m.z, TINTE.mezzo, 6);
    if (s.aTerra) for (const t of s.aTerra) if (rotto(t)) schegge(t.x, t.y - 1, t.z, amica(t.squadra || 0) ? TINTE.usa : TINTE.giappone, 6);
    if (s.contraerea) for (const g of s.contraerea) if (rotto(g)) schegge(g.x, g.y, g.z, TINTE.mezzo, 4, false);
    if (s.navi) for (const n of s.navi) if (rotto(n)) naufragio(n);
  }

  // ---- un passo di Jolt ----
  const misure = { avvio: 0, ms: 0, passi: 0, max: 0 };
  let accumulo = 0, ultimoFumo = 0;
  function passo() {
    for (const p of pezzi) {
      if (!p.corpo) continue;
      const c = p.corpo;
      // in acqua: Jolt spinge su la parte immersa (galleggia > 1 sta a galla, < 1 va giù piano). Dopo `affonda`
      // secondi in acqua la spinta cala fino a 0,3 in 6 s: il pezzo va a fondo
      if (p.p1.y < LIVELLO_MARE + p.raggio) {
        if (p.inAcqua < 0) p.inAcqua = ora;
        const dopo = ora - p.inAcqua - p.affonda;
        const g = dopo <= 0 ? p.galleggia : Math.max(Math.min(0.3, p.galleggia), p.galleggia - (p.galleggia - 0.3) * dopo / 6);
        if (!c.IsActive()) { if (dopo > 0) bi.ActivateBody(c.GetID()); else continue; }
        c.ApplyBuoyancyImpulse(sup, su, g, p.trascina, 0.4, fermo, gravita, PASSO);
      }
    }
    jolt.Step(PASSO, 1);
    for (const p of pezzi) {
      if (!p.corpo) continue;
      const c = p.corpo;
      p.p0.copy(p.p1); p.q0.copy(p.q1);
      if (!c.IsActive()) continue;
      const x = c.GetPosition(); p.p1.set(x.GetX(), x.GetY(), x.GetZ());
      const r = c.GetRotation(); p.q1.set(r.GetX(), r.GetY(), r.GetZ(), r.GetW());
      // il tassello sotto deve esserci prima che il pezzo arrivi: quello di adesso e quello dove sarà tra un secondo e
      // mezzo (un pezzo che scivola oltre il bordo non deve trovare il vuoto)
      if (p.p1.y < 900) {
        tassello(p.p1.x, p.p1.z, false);
        tassello(p.p1.x + (p.p1.x - p.p0.x) * 45, p.p1.z + (p.p1.z - p.p0.z) * 45, false);
      }
    }
  }

  // ---- ogni fotogramma ----
  // s: la partita (null nel trailer e nel menu: si muove quello che c'è, non nasce niente); dt: secondi (0 in pausa);
  // camera: per le distanze; risparmio: il gradino di scena.risparmia (da 2 il tetto si dimezza)
  function aggiorna(s, dt, camera, risparmio = 0) {
    if (camera) { camX = camera.position.x; camY = camera.position.y; camZ = camera.position.z; }
    if (!pronto()) return;
    const t0 = performance.now();
    if (s) guarda(s);
    // i tasselli in coda: un millisecondo per fotogramma al massimo
    while (coda.length) { const t = coda[0]; if (!tasselli.has(t.k)) { coda.shift(); continue; } if (costruisci(t, 1)) coda.shift(); else break; }
    if (dt > 0) {
      accumulo = Math.min(accumulo + dt, PASSO * 3);
      while (accumulo >= PASSO) {
        accumulo -= PASSO; ora += PASSO;
        if (pezzi.length) { passo(); misure.passi++; }
      }
      // le fini: vita finita (a terra scende sotto il suolo), affondato, finito sotto il terreno, troppo lontano
      for (const p of pezzi) {
        if (p.giu >= 0) { p.giu += dt; if (p.giu > 2.5) p.morto = true; continue; }
        if (!p.corpo) continue;
        const y = p.p1.y;
        if (y < LIVELLO_MARE - 6 - p.raggio || y < -400) togli(p, false);
        else if (ora - p.nato > p.vita && p.inAcqua < 0) togli(p, true);
        else if (ora - p.nato > p.vita + 60) togli(p, false);
        else if (lontano(p.p1.x, y, p.p1.z, 7000)) togli(p, false);
      }
      for (let i = pezzi.length - 1; i >= 0; i--) if (pezzi[i].morto) pezzi.splice(i, 1);
      // i tasselli che non servono da un minuto e mezzo
      if (tasselli.size > 24) for (const t of [...tasselli.values()]) if (ora - t.uso > 90 && t.pronto) togliTassello(t);
    }
    disegna(dt);
    // quanto costa: se troppo, meno pezzi (si tolgono i più vecchi); se poco, il tetto torna su piano
    const ms = performance.now() - t0;
    misure.ms = misure.ms * 0.95 + ms * 0.05; misure.max = Math.max(misure.max * 0.995, ms);
    const pieno = risparmio >= 2 ? TETTO >> 1 : TETTO;
    if (misure.ms > BUDGET && tetto > 24) { tetto = Math.max(24, Math.floor(tetto * 0.8)); misure.ms = BUDGET * 0.8; fattiPosto(0); }
    else if (misure.ms < BUDGET * 0.35 && tetto < pieno) tetto++;
    if (tetto > pieno) { tetto = pieno; fattiPosto(0); }
  }

  function disegna(dt) {
    for (const g of gruppi) g.n = 0;
    for (const g of relittiG.values()) g.n = 0;
    const a = Math.min(1, accumulo / PASSO), fuma = ora - ultimoFumo > 0.05;
    if (fuma) ultimoFumo = ora;
    for (const p of pezzi) {
      if (p.morto) continue;
      const g = p.gruppo;
      if (!g || g.n >= g.im.instanceMatrix.count) continue;
      vP.lerpVectors(p.p0, p.p1, a); qR.slerpQuaternions(p.q0, p.q1, a);
      if (p.giu >= 0) vP.y -= p.giu * p.giu * (p.eraRelitto ? 0.6 : 0.5);   // la fine a terra: scende sotto il suolo
      mM.compose(vP, qR, vS.setScalar(p.scala));
      g.im.setMatrixAt(g.n, mM);
      // il relitto annerisce in qualche secondo (a terra del tutto, in mare un poco)
      if (p.bruciaFino > p.brucia) p.brucia = Math.min(p.bruciaFino, p.brucia + dt * 0.25);
      g.im.setColorAt(g.n, p.brucia ? col.copy(p.tinta).lerp(SCURO, p.brucia) : p.tinta);
      g.n++;
      if (!fuma || p.giu >= 0 || !p.corpo || dt <= 0) continue;
      const vita = ora - p.nato;
      // la scia di chi vola via (fumo grigio, o fuoco e fumo nero), finché è in aria
      if ((p.fumo > vita || p.fuoco > vita) && vP.y > LIVELLO_MARE + 2) {
        if (p.fuoco > vita) eff.scia(vP.x, vP.y, vP.z, 0.45, p);
        else eff.fumata(vP.x, vP.y, vP.z, p, 0.55);
      }
      // il relitto a terra brucia, quello in mare fa schiuma finché galleggia
      if (p.rogo > vita && p.inAcqua < 0 && Math.random() < 0.3) eff.rogo(vP.x, vP.y + 0.5, vP.z, 0.65);
      if (p.schiuma > vita && vP.y < LIVELLO_MARE + 1.5 && Math.random() < 0.25) eff.schiuma(vP.x, vP.z, 0.5);
    }
    const chiudi = g => {
      g.im.count = g.n; g.im.visible = g.n > 0;
      if (g.n) { g.im.instanceMatrix.needsUpdate = true; g.im.instanceColor.needsUpdate = true; }
    };
    gruppi.forEach(chiudi);
    relittiG.forEach(chiudi);
  }

  // una partita nuova: via tutto. terraNuova: il terreno è cambiato (i tasselli non valgono più)
  function svuota(terraNuova = true) {
    for (const p of pezzi) if (p.corpo) togli(p, false);
    pezzi.length = 0; relittiVivi = 0; aerei.clear(); accumulo = 0;
    if (terraNuova && bi) { for (const t of [...tasselli.values()]) togliTassello(t); coda.length = 0; }
    disegna(0);
  }

  // per le prove automatiche (main.js, window.__volo.rottami): una rottura dove si vuole. Solo grafica
  // (y mancante: il suolo, o il mare)
  function prova(cosa, x, y, z, s) {
    if (!pronto()) return false;
    if (y === undefined || y === null) y = Math.max(LIVELLO_MARE, quota(x, z));
    const a = (s && (s.zeri[0] || (s.stormo || [])[0])) || { squadra: 0, vivo: 0, fx: 0, fy: -0.4, fz: -1, bancata: 0.4 };
    const r = { x, y, z, vx: 0, vy: -60, vz: -90, fx: 0, fy: -0.5, fz: -0.85, bancata: 0.5, vivo: 0 };
    if (cosa === 'aereo') scoppioAereo(a, { ...r, vy: -20, vz: -110 });
    else if (cosa === 'relitto') relitto(a, r);
    else if (cosa === 'edificio') crollo({ x, y, z, r: 9, h: 8 });
    else if (cosa === 'mezzo') schegge(x, y, z, TINTE.mezzo, 6);
    else if (cosa === 'nave') naufragio({ x, z, fx: 1, fz: 0, tipo: 2 });
    else if (cosa === 'schianto') schianto([x, y, z], [0, 0, -1], 120, quota(x, z) < 0.3);
    return true;
  }
  function info() {
    let attivi = 0, corpi = 0;
    for (const p of pezzi) if (p.corpo) { corpi++; if (p.corpo.IsActive()) attivi++; }
    return { stato, pezzi: corpi, attivi, relitti: relittiVivi, tasselli: tasselli.size, tetto, ms: +misure.ms.toFixed(3), max: +misure.max.toFixed(2), avvio: misure.avvio, passi: misure.passi };
  }

  return { carica, aggiorna, crollo, schianto, svuota, prova, info, pronto };
}
