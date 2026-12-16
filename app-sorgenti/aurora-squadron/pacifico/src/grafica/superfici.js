// Aurora Squadron: Pacific 1942 — le superfici mobili del P-51D del giocatore: alettoni, flap, equilibratori e timone.
// Solo grafica: qui si usa Math liberamente (la simulazione non sa niente di queste parti).
//
// (4/12, Davide: «quando io mi muovo si muovano gli alettoni, i flap e il timone, se no l'aereo sembra un blocco di
// cemento che gira in aria».) Il file di Meshy è un guscio unico: ogni superficie si stacca dal guscio tagliandolo lungo
// la sua cerniera e ai due capi (grafica/taglio.js), e diventa una maglia a parte appesa a un perno sulla cerniera. Lo
// stesso materiale del guscio: costa una chiamata di disegno in più per superficie (sette), niente texture nuove.
//
// Le cerniere sono misurate sul modello (sezioni vere della maglia e viste dall'alto e di lato, 4/12), nel riferimento
// dell'aereo in metri (muso verso −z, ala destra verso +x, y in alto; vedi mustang.js, inMetri). Qui il lato destro;
// il sinistro è lo specchio (x → −x).
//   alettone      da x 3,46 a 5,36, a poco più di un quarto della corda dell'ala dal bordo d'uscita (corda 31-39 cm).
//                 (5/12) Prima seguiva la riga scura dipinta sull'ala, a 19 cm dal bordo (il 14% della corda): sul
//                 telefono, con la camera di dietro, erano 3 pixel e piegato si spostava di uno. Nel guscio non c'è
//                 uno scalino: la cerniera è misurata sulle sezioni dell'ala (x 3,9 · 4,4 · 4,9 · 5,36), perno a metà
//                 spessore. La riga dipinta resta sul pezzo, come una lamiera
//   flap          dallo scalino sul dorso dell'ala (x 0,66–3,46, con la sua parete di fianco) al bordo d'uscita. Nel modello sono già un po' giù
//                 (circa 10° più dell'ala, e più indietro): quella è la posizione di riposo, da lì scendono fino a 30°.
//                 Perno appena sotto il dorso, così scendendo il dorso resta unito e il bordo davanti entra nell'ala
//   equilibratore la riga dipinta sul piano di coda, da x 0,285 alla punta. Perno a metà spessore
//   timone      tutta la parte gialla dietro la deriva, dalla cima della deriva al fondo della coda. Perno a metà
//
// Ogni superficie: A e B, due punti della cerniera (da dentro verso fuori; per il timone dal basso verso l'alto), che
// sono anche l'asse attorno a cui gira; `x` i due capi lungo l'apertura (dove si taglia di fianco); `scatola` i limiti
// del pezzo, così il taglio non tocca altro. Il pezzo è la parte del guscio dietro il piano della cerniera.
const ALA = [
  { nome: 'Alettone', A: [3.46, -0.895, -1.364], B: [5.36, -0.673, -1.48], x: [3.46, 5.36], scatola: { y: [-1.1, -0.5], z: [-1.6, -0.8] } },
  { nome: 'Flap', A: [0.66, -1.20, -0.955], B: [3.46, -0.876, -1.276], x: [0.66, 3.46], scatola: { y: [-1.65, -0.6], z: [-1.4, 0.05] } },
  { nome: 'Equilibratore', A: [0.285, -1.11, 3.375], B: [1.95, -1.063, 3.228], x: [0.285, 2.4], scatola: { y: [-1.35, -0.85], z: [3.0, 4.1] } },
];
const TIMONE = { nome: 'Timone', A: [0, -1.744, 3.79], B: [0, 0.45, 4.16], larga: 0.25, scatola: { y: [-1.85, 0.7], z: [3.5, 4.8] } };

// quanto si piegano, in radianti (giù = bordo d'uscita in basso; per il timone, a destra).
// (5/12, Davide dal telefono: «gli alettoni e il timone non si muovono».) Si muovevano, ma troppo poco per vederli: la
// camera di dietro sta a 20-25 m e sul telefono l'aereo è largo un quarto dello schermo (circa 15 pixel per metro),
// così 17° su un alettone di 19 cm spostavano il bordo d'uscita di un pixel. Ora la corsa è più ampia di quella vera
// e i comandi piccoli la usano quasi tutta (vedi curva in voluti).
// CORSA vale quando l'aereo è grande sullo schermo (PC, tablet, cabina, vista dall'ala); quando è piccolo (telefono,
// camera di dietro) la corsa cresce fino a CORSA_PICCOLO: alettoni 49°, equilibratori e timone 46°. Il passaggio va
// con i pixel per metro dell'aereo sullo schermo (pxm, da scena.js): da PXM_GRANDE in su CORSA, da PXM_PICCOLO in giù
// CORSA_PICCOLO. Così sul telefono il timone si sposta di 6-8 pixel e gli alettoni di 4-5, e da vicino non sembrano rotti
export const CORSA = { alettone: 0.6, flap: 0.52, equilibratore: 0.56, timone: 0.56 };
export const CORSA_PICCOLO = { alettone: 0.85, flap: 0.52, equilibratore: 0.8, timone: 0.8 };
const PXM_GRANDE = 34, PXM_PICCOLO = 20;
// la corsa per un aereo largo pxm pixel per metro sullo schermo (0 o niente: CORSA)
export function corsaPer(pxm, out = {}) {
  const t = pxm > 0 ? Math.min(1, Math.max(0, (PXM_GRANDE - pxm) / (PXM_GRANDE - PXM_PICCOLO))) : 0;
  for (const k in CORSA) out[k] = CORSA[k] + (CORSA_PICCOLO[k] - CORSA[k]) * t;
  return out;
}

import * as THREE from 'three';
import { tagliaPiano } from './taglio.js';

const v3 = a => new THREE.Vector3().fromArray(a);
const specchio = a => [-a[0], a[1], a[2]];

// le superfici con tutto quello che serve per tagliarle: lato +1 (destra) o −1 (sinistra), il piano della cerniera
// (normale verso il pezzo, cioè indietro) e il controllo «questo punto è del pezzo?»
function definizioni() {
  const out = [];
  for (const d of ALA) for (const lato of [1, -1]) {
    const A = v3(lato > 0 ? d.A : specchio(d.A)), B = v3(lato > 0 ? d.B : specchio(d.B));
    // piano verticale che contiene la cerniera: la normale è orizzontale, perpendicolare alla cerniera, verso la coda
    const n = new THREE.Vector3().subVectors(B, A).cross(new THREE.Vector3(0, 1, 0)).normalize();
    if (n.z < 0) n.negate();
    const x0 = Math.min(...d.x.map(x => x * lato)), x1 = Math.max(...d.x.map(x => x * lato));
    out.push({ ...d, tipo: d.nome.toLowerCase(), lato, A, B, piano: new THREE.Plane().setFromNormalAndCoplanarPoint(n, A), x0, x1 });
  }
  const A = v3(TIMONE.A), B = v3(TIMONE.B);
  const n = new THREE.Vector3().subVectors(B, A).cross(new THREE.Vector3(1, 0, 0)).normalize();
  if (n.z < 0) n.negate();
  out.push({ ...TIMONE, tipo: 'timone', lato: 1, A, B, piano: new THREE.Plane().setFromNormalAndCoplanarPoint(n, A), x0: -TIMONE.larga, x1: TIMONE.larga });
  return out;
}

const nellaScatola = (d, c, m = 0) => c.y > d.scatola.y[0] - m && c.y < d.scatola.y[1] + m && c.z > d.scatola.z[0] - m && c.z < d.scatola.z[1] + m;
// il centro c di un triangolo è del pezzo d?
const delPezzo = (d, c) => c.x > d.x0 && c.x < d.x1 && nellaScatola(d, c) && d.piano.distanceToPoint(c) > 0;

// Stacca le superfici dal guscio del corpo (la sua geometria cambia sul posto) e le torna in un gruppo 'Superfici':
// dentro, per ognuna, un perno sulla cerniera (userData: tipo, lato, asse) con la maglia del pezzo.
export function creaSuperfici(corpo) {
  const g = corpo.geometry, defs = definizioni();
  // 1. i tagli: lungo la cerniera (solo tra i due capi, un po' più larghi) e ai due capi (solo dietro la cerniera)
  for (const d of defs) {
    tagliaPiano(g, d.piano, c => c.x > d.x0 - 0.05 && c.x < d.x1 + 0.05 && nellaScatola(d, c, 0.05));
    if (d.tipo === 'timone') continue;
    for (const x of [d.x0, d.x1]) {
      if (d.tipo === 'equilibratore' && Math.abs(x) > 2) continue;   // la punta del piano di coda va tutta con lui
      tagliaPiano(g, new THREE.Plane(new THREE.Vector3(1, 0, 0), -x), c => nellaScatola(d, c, 0.05) && d.piano.distanceToPoint(c) > -0.05);
    }
  }
  // 2. ogni triangolo al suo pezzo, o al guscio
  const pos = g.attributes.position, idx = g.index.array, resto = [], pezzi = defs.map(() => []);
  const c = new THREE.Vector3(), v = new THREE.Vector3();
  for (let t = 0; t < idx.length; t += 3) {
    c.set(0, 0, 0);
    for (let k = 0; k < 3; k++) c.add(v.fromBufferAttribute(pos, idx[t + k]));
    c.multiplyScalar(1 / 3);
    const i = defs.findIndex(d => delPezzo(d, c));
    (i < 0 ? resto : pezzi[i]).push(idx[t], idx[t + 1], idx[t + 2]);
  }
  g.setIndex(resto);
  g.computeBoundingSphere();
  // 3. le maglie: i vertici dei suoi triangoli, spostati perché il perno (il punto A della cerniera) sia l'origine
  const gruppo = new THREE.Group();
  gruppo.name = 'Superfici';
  // (5/12) le fessure scure delle cerniere, una maglia sola ferma col guscio (vedi fessure)
  gruppo.add(fessure(g, resto, defs));
  defs.forEach((d, i) => {
    const geo = sottoGeometria(g, pezzi[i], d.A);
    const pezzo = new THREE.Mesh(geo, corpo.material);
    pezzo.name = d.nome + (d.lato > 0 ? 'D' : 'S');
    const perno = new THREE.Group();
    perno.name = 'Perno' + pezzo.name;
    perno.position.copy(d.A);
    // clone() copia userData come JSON: solo numeri e testo
    perno.userData.superficie = { tipo: d.tipo, lato: d.lato, asse: new THREE.Vector3().subVectors(d.B, d.A).normalize().toArray() };
    perno.add(pezzo);
    gruppo.add(perno);
  });
  return gruppo;
}

// (5/12) Le fessure delle cerniere. Il guscio di Meshy è vuoto dentro: piegando una superficie, nello spiraglio tra
// l'ala e il pezzo si vedeva l'interno del guscio, argento come fuori, e da lontano l'alettone piegato si confondeva con
// l'ala. Sugli aerei veri lo spiraglio della cerniera è una riga scura, ed è quella che da lontano fa vedere che la
// superficie si è mossa. Qui la parte ferma si chiude, sul piano della cerniera, con una lamina scura: a riposo sta
// dentro l'ala (non si vede), piegando il pezzo appare nello spiraglio. Una maglia sola per tutte (una chiamata di
// disegno), ferma col guscio, senza ombra.
// La lamina di una superficie: i lati dei triangoli del guscio fermo che stanno sul piano della cerniera (li ha fatti il
// taglio) sono il contorno della sezione; quelli del dorso e quelli del ventre (per il timone: fianco destro e sinistro)
// si riconoscono dalla normale. A stazioni regolari lungo la cerniera si prende il punto del dorso e quello del ventre e
// si uniscono a strisce, un poco rientrati (5%) perché la lamina non sbuchi dalla pelle.
const STAZIONI = 14, RIENTRO = 0.05;
function fessure(g, resto, defs) {
  const pos = g.attributes.position, nor = g.attributes.normal, vertici = [];
  if (!nor) return new THREE.Group();   // senza normali non si sa qual è il dorso: niente fessure (non succede col P-51D)
  const p = [new THREE.Vector3(), new THREE.Vector3(), new THREE.Vector3()], n = new THREE.Vector3(), m = new THREE.Vector3();
  for (const d of defs) {
    const dir = new THREE.Vector3().subVectors(d.B, d.A).normalize();
    const sopra = [], sotto = [];   // segmenti: { t0, t1, a, b } con t la posizione lungo la cerniera
    for (let t = 0; t < resto.length; t += 3) {
      for (let k = 0; k < 3; k++) p[k].fromBufferAttribute(pos, resto[t + k]);
      for (let k = 0; k < 3; k++) {
        const a = p[k], b = p[(k + 1) % 3];
        if (Math.abs(d.piano.distanceToPoint(a)) > 1e-4 || Math.abs(d.piano.distanceToPoint(b)) > 1e-4) continue;
        m.addVectors(a, b).multiplyScalar(0.5);
        if (!nellaScatola(d, m)) continue;
        if (d.tipo !== 'timone' && (m.x < d.x0 - 0.005 || m.x > d.x1 + 0.005)) continue;
        if (d.tipo === 'timone' && Math.abs(m.x) > d.larga) continue;
        // la normale del guscio sui due capi del lato: in su (o a destra, per il timone) è il dorso
        n.fromBufferAttribute(nor, resto[t + k]).add(m.fromBufferAttribute(nor, resto[t + (k + 1) % 3]));
        const su = d.tipo === 'timone' ? n.x > 0 : n.y > 0;
        const ta = m.subVectors(a, d.A).dot(dir), tb = m.subVectors(b, d.A).dot(dir);
        (su ? sopra : sotto).push({ t0: Math.min(ta, tb), t1: Math.max(ta, tb), a: ta <= tb ? a.clone() : b.clone(), b: ta <= tb ? b.clone() : a.clone() });
      }
    }
    if (!sopra.length || !sotto.length) continue;
    // il punto del contorno alla stazione t: se più segmenti la coprono (pelli doppie del file) il più vicino alla
    // cerniera, così la lamina resta dentro tutte e due
    const punto = (lista, t) => {
      let meglio = null, dist = Infinity;
      for (const s of lista) {
        if (t < s.t0 - 1e-6 || t > s.t1 + 1e-6) continue;
        const q = s.t1 - s.t0 > 1e-9 ? new THREE.Vector3().lerpVectors(s.a, s.b, (t - s.t0) / (s.t1 - s.t0)) : s.a.clone();
        const dd = q.distanceTo(new THREE.Vector3().copy(dir).multiplyScalar(t).add(d.A));
        if (dd < dist) { dist = dd; meglio = q; }
      }
      return meglio;
    };
    const da = Math.max(Math.min(...sopra.map(s => s.t0)), Math.min(...sotto.map(s => s.t0)));
    const a = Math.min(Math.max(...sopra.map(s => s.t1)), Math.max(...sotto.map(s => s.t1)));
    let prima = null;
    for (let i = 0; i <= STAZIONI; i++) {
      const t = da + (a - da) * i / STAZIONI, su = punto(sopra, t), giu = punto(sotto, t);
      // il dorso deve stare sopra il ventre (per il timone: il fianco destro a destra), se no a quella stazione si è
      // preso un pezzo di pelle interna del file: lì niente lamina
      const spessore = su && giu ? (d.tipo === 'timone' ? su.x - giu.x : su.y - giu.y) : 0;
      const ora = spessore > 0.004 ? [su.clone().lerp(giu, RIENTRO), giu.clone().lerp(su, RIENTRO)] : null;
      if (ora && prima) vertici.push(...prima[0].toArray(), ...ora[0].toArray(), ...ora[1].toArray(), ...prima[0].toArray(), ...ora[1].toArray(), ...prima[1].toArray());
      prima = ora;
    }
  }
  const geo = new THREE.BufferGeometry();
  geo.setAttribute('position', new THREE.BufferAttribute(new Float32Array(vertici), 3));
  geo.computeBoundingSphere();
  const lamina = new THREE.Mesh(geo, new THREE.MeshBasicMaterial({ color: '#0b0c0d', side: THREE.DoubleSide }));
  lamina.name = 'Fessure';
  lamina.userData.senzaOmbra = true;   // ombraLeggera (mustang.js) la lascia senza ombra
  return lamina;
}

// una geometria nuova con i soli triangoli `tri` di g (indici di g), con tutti gli attributi e le posizioni meno `o`
function sottoGeometria(g, tri, o) {
  const mappa = new Map(), nomi = Object.keys(g.attributes), dati = nomi.map(() => []), indice = [];
  for (const i of tri) {
    let j = mappa.get(i);
    if (j === undefined) {
      j = mappa.size; mappa.set(i, j);
      nomi.forEach((n, k) => { const a = g.attributes[n]; for (let q = 0; q < a.itemSize; q++) dati[k].push(a.getComponent(i, q)); });
    }
    indice.push(j);
  }
  const geo = new THREE.BufferGeometry();
  nomi.forEach((n, k) => {
    const arr = new Float32Array(dati[k]);
    if (n === 'position') for (let q = 0; q < arr.length; q += 3) { arr[q] -= o.x; arr[q + 1] -= o.y; arr[q + 2] -= o.z; }
    geo.setAttribute(n, new THREE.BufferAttribute(arr, g.attributes[n].itemSize));
  });
  geo.setIndex(indice);
  geo.computeBoundingSphere();
  return geo;
}

// Gli angoli voluti dai comandi (s è lo stato del volo, sim/volo.js), in radianti con il bordo d'uscita in giù:
//   alettoni   lo stick a destra o sinistra (s.rol, già un po' smussato dalla simulazione) e il rollio vero (s.wR: il
//              livellamento delle ali e le manovre): destro su e sinistro giù per girare a destra
//   equilibr.  la velocità di beccheggio (s.wP, segue lo stick su/giù): muso su = bordo d'uscita su; virando si tira
//              un po' (come un pilota vero in virata)
//   timone     la velocità di rotta (s.wY, positiva verso sinistra): virando a destra il bordo d'uscita va a destra
//   flap       giù quando si rallenta (col freno, sotto la crociera) e un poco tirando forte, come in combattimento
const VEL_CROCIERA = 82, VEL_FRENO = 52;
const lim = (x, a = -1, b = 1) => Math.min(b, Math.max(a, x));
// (5/12) la curva dei comandi. Sul telefono lo stick del pollice è già dolce (metà corsa del pollice = 0,3 di stick) e
// col vecchio calcolo metà pollice piegava alettoni e timone di 5°, gli equilibratori di 7°: fermi, a vederli da dietro.
// 1 − (1 − |x|)³ dà due terzi della corsa a 0,3 di stick, più della metà a 0,25 e un quarto a 0,1; in fondo arriva
// piatta alla corsa piena. I valori della simulazione sono già smussati e i perni inseguono come un servo: niente scatti
const curva = x => { x = lim(x); const r = 1 - Math.abs(x); return Math.sign(x) * (1 - r * r * r); };
// vRol è la velocità con cui cambia s.rol (rad/s, la misura collegaSuperfici): (5/12) gli alettoni la anticipano, come
// su un aereo vero, dove si piegano per far girare l'aereo e tornano verso il centro quando l'inclinazione è presa.
// Così si vedono scattare prima che l'aereo si pieghi (a metà pollice quasi tutta la corsa) e al rilascio scattano
// dall'altra parte: sul telefono, con l'aereo che si inclina tutto insieme, un alettone fermo e piegato si perde
export function voluti(s, out, corsa = CORSA, vRol = 0) {
  // gli alettoni: l'inclinazione voluta (s.rol va dove sta lo stick), quanto in fretta cambia e le rotazioni veloci
  // delle acrobazie
  const al = curva(0.7 * (s.rol || 0) + 0.25 * vRol + 0.3 * (s.wR || 0));
  const eq = curva((s.wP || 0) / 1.3 + 0.12 * Math.abs(s.rol || 0));
  out.alettone = -al * corsa.alettone;                         // lato destro; il sinistro ha il segno opposto
  out.equilibratore = -eq * corsa.equilibratore;
  // la velocità di rotta arriva a circa 1 con lo stick in fondo: lì il timone è tutto piegato
  out.timone = curva(-(s.wY || 0)) * corsa.timone;
  out.flap = lim((VEL_CROCIERA - (s.vel || VEL_CROCIERA)) / (VEL_CROCIERA - VEL_FRENO), 0, 1) * corsa.flap
    + lim(((s.wP || 0) - 0.7) / 0.6, 0, 1) * 0.25 * corsa.flap;
  return out;
}

// Collega nel clone i perni delle superfici e torna la funzione che li muove: muovi(dt, s, pxm) con s lo stato del volo
// (o null: tutto fermo al riposo, per esempio nel menu) e pxm i pixel per metro dell'aereo sullo schermo (vedi corsaPer). Le superfici inseguono l'angolo voluto come un servo (i flap
// piano, come quelli veri)
export function collegaSuperfici(clone) {
  const perni = [];
  clone.traverse(o => { if (o.userData.superficie) perni.push({ o, ...o.userData.superficie, asse: new THREE.Vector3().fromArray(o.userData.superficie.asse), ang: 0 }); });
  if (!perni.length) return null;
  const voluto = {}, corsa = {};
  // la velocità di s.rol, smussata: la simulazione va a passi fissi e il disegno no, così un fotogramma vede zero passi
  // e il successivo due
  let rolPrima = null, vRol = 0;
  return (dt, s, pxm) => {
    if (s) {
      const r = s.rol || 0;
      if (rolPrima !== null && dt > 0) vRol += (lim((r - rolPrima) / dt, -12, 12) - vRol) * Math.min(1, dt * 20);
      rolPrima = r;
      voluti(s, voluto, corsaPer(pxm, corsa), vRol);
    } else {
      rolPrima = null; vRol = 0;
      Object.assign(voluto, { alettone: 0, flap: 0, equilibratore: 0, timone: 0 });
    }
    for (const p of perni) {
      // il lato sinistro ha l'asse specchiato (verso −x): lo stesso angolo «giù» chiede il segno opposto; gli alettoni
      // poi vanno al contrario tra loro, gli altri insieme
      let a = voluto[p.tipo];
      if (p.tipo !== 'timone') a *= p.lato;
      if (p.tipo === 'alettone') a *= p.lato;
      const k = Math.min(1, dt * (p.tipo === 'flap' ? 2 : 14));
      p.ang += (a - p.ang) * k;
      p.o.quaternion.setFromAxisAngle(p.asse, p.ang);
    }
  };
}
