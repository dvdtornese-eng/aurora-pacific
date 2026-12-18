// Aurora Squadron: Pacific 1942 — l'aereo del giocatore vicino a terra e sulla pista (16/12, regole 32). Solo grafica.
// Davide, dopo aver provato ad atterrare: «deve rimbalzare leggermente», l'aereo mezzo sotto la pista, niente fumo delle
// gomme, «in automatico dovrebbe rallentare, in equilibrio sulle due ruote». Dalle regole 32 il rimbalzo, gli ammortizzatori,
// l'assetto (coda giù, coda su, rotazione) e la portanza stanno nella SIMULAZIONE (sim/volo.js, passoRulla): qui si
// disegnano e basta.
//   · assetto: a terra l'aereo ruota di s.fiR attorno all'asse delle ruote principali (restano sulla pista); in volo col
//     carrello giù e lenti il muso sta più alto della traiettoria (l'incidenza, sim/pista.js), di più nella richiamata;
//     tutto passa da un filtro corto, così al tocco e allo stacco non c'è uno scatto;
//   · la quota (rimbalzo e gambe compresse) è già nella posizione della simulazione; le gambe si accorciano in carrello.js;
//   · al tocco (e a ogni ritocco dopo un rimbalzo) una nuvola di fumo bianco da ogni ruota, grande quanto discesa e
//     velocità, e due segni neri di gomma sulla pista che restano e sbiadiscono in un minuto; poi fumo mentre si frena forte.
import * as THREE from 'three';
import { AEREI } from '../sim/aerei-dati.js';
import { incidenza } from '../sim/pista.js';
import { FORMA } from '../aerei/index.js';
import { REGOLE } from '../sim/volo.js';

// asse = z delle ruote principali rispetto all'origine (il muso è −z), largo = x di ognuna: misurati sui modelli con
// strumenti/prova-atterraggio-browser.mjs misura. Un aereo nuovo senza riga usa la riga di riserva
const GEO = {
  p51: { asse: -2.74, largo: 1.77 },
  f4u: { asse: -1.8, largo: 1.85 },
  p38: { asse: -1.2, largo: 2.35 },
  p47: { asse: -2.4, largo: 2.4 },
  jfight: { asse: -0.9, largo: 2.0 },   // dal carrello a codice (strumenti/carrello-jfight-a-codice.mjs) [DA VERIFICARE]
};
GEO.a6m = { asse: -3.1, largo: 1.1 };   // dal carrello del modello (gambe a x ±1,1, ruote a z −3,1) [DA VERIFICARE con prova-atterraggio-browser.mjs misura]
GEO.sbd = { asse: -2.0, largo: 2.0 };   // stima [DA VERIFICARE]
GEO.tbf = { asse: -3.2, largo: 2.2 };   // dal modello (ruote a z −3,2, x ±2,2) [DA VERIFICARE con prova-atterraggio-browser.mjs misura]
// (17/12) i numeri sopra sono nel riferimento del file preparato: gli aerei con `forma` (src/forma-aerei.js) sono stati allargati/allungati
for (const [id, g] of Object.entries(GEO)) if (FORMA[id]) { g.asse *= FORMA[id].z; g.largo *= FORMA[id].x; }
const RISERVA = { asse: -2.4, largo: 1.9 };
const SEGNI = 16;          // segni di gomma sulla pista al massimo (i più vecchi si riusano)
const VITA_SEGNO = 60;     // secondi per sbiadire

const clamp = (v, a, b) => (v < a ? a : v > b ? b : v);
const caso = (a, b) => a + Math.random() * (b - a);

export function creaRullaggio({ fumo, COL, nastro }, scena) {
  const qFi = new THREE.Quaternion(), qTot = new THREE.Quaternion();
  const v = new THREE.Vector3(), w = new THREE.Vector3(), asseX = new THREE.Vector3(1, 0, 0);
  let fi = 0, toccoVisto = -1, velPrima = 0, eraTerra = false;
  // (16/12, «una linea unica, non sbuffi») il fumo delle gomme che strisciano è un nastro per ruota (grafica/nastri.js):
  // fino a `strisciaFino` dopo il tocco, e finché si frena forte; `striscia` quanto è denso
  const gommaL = {}, gommaR = {};
  let strisciaFino = -1, striscia = 0;

  // i segni di gomma: rettangoli scuri e trasparenti posati sulla pista, lungo la corsa
  const segni = [];
  if (scena) {
    const geo = new THREE.PlaneGeometry(1, 1); geo.rotateX(-Math.PI / 2);
    for (let i = 0; i < SEGNI; i++) {
      const mat = new THREE.MeshBasicMaterial({ color: 0x151312, transparent: true, opacity: 0, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -2, polygonOffsetUnits: -2 });
      const m = new THREE.Mesh(geo, mat); m.visible = false; m.renderOrder = 1; m.frustumCulled = true;
      scena.add(m); segni.push({ m, nato: -1e9, forza: 0 });
    }
  }
  let prossimo = 0, orologio = 0;
  function segno(x, y, z, fx, fz, lungo, forza) {
    if (!segni.length) return;
    const s = segni[prossimo]; prossimo = (prossimo + 1) % segni.length;
    s.m.position.set(x + fx * lungo / 2, y + 0.04, z + fz * lungo / 2);
    s.m.rotation.set(0, Math.atan2(fx, fz), 0);
    s.m.scale.set(0.32, 1, lungo);
    s.m.visible = true; s.nato = orologio; s.forza = forza;
  }

  // fumo e polvere sotto una ruota: x, z del punto, quota del suolo y, velocità di avanzamento dell'aereo (vx, vz)
  function sbuffo(x, y, z, fx, fz, forza, tipo) {
    const r = 0.35 + 0.55 * forza;
    // il fumo resta dove nasce: l'aereo gli scappa davanti (un filo trascinato in avanti, per non fare un muro)
    fumo.lancia(x, y + 0.2, z, fx * 1.5 + caso(-0.6, 0.6), caso(0.3, 1.1), fz * 1.5 + caso(-0.6, 0.6),
      r * 0.7, r * caso(2.6, 3.8), caso(1.4, 2.4), tipo ? COL.polvereChiara : COL.fumoChiaro, tipo ? COL.polvere : COL.fumoGrigio,
      tipo ? 0.45 : 0.6, -0.12, 0.9);
  }

  // gruppo: l'aereo disegnato; s: stato; p, q0: posizione e assetto del fotogramma; dt: secondi
  function posa(gruppo, s, p, q0, dt) {
    orologio += dt;
    for (const sg of segni) if (sg.m.visible) {
      const a = 1 - (orologio - sg.nato) / VITA_SEGNO;
      if (a <= 0) { sg.m.visible = false; continue; }
      sg.m.material.opacity = 0.55 * sg.forza * Math.min(1, a * 3);
    }
    const sc = AEREI[s.aereo] || {}, h = sc.ruote || 1.5, g = GEO[s.aereo] || RISERVA;
    // l'assetto voluto: a terra quello della simulazione, in volo col carrello l'incidenza, altrimenti niente
    let voluto = 0;
    if (s.rulla) voluto = s.fiR || 0;
    else if (s.carrello) voluto = incidenza(1, s.vel, (s.P && s.P.velCrociera) || REGOLE.velCrociera, s.pos[1] - s.suolo - h);
    if (!s.rulla && !s.carrello && Math.abs(fi) < 1e-4) { fi = 0; eraTerra = false; velPrima = s.vel; return; }
    fi += (voluto - fi) * (1 - Math.exp(-dt / 0.07));
    // a terra si ruota attorno all'asse delle ruote principali (il loro punto di contatto resta dov'è); in volo attorno al centro
    qFi.setFromAxisAngle(asseX, fi);
    qTot.copy(q0).multiply(qFi);
    if (s.rulla) {
      v.set(0, -h, g.asse);
      w.copy(v).applyQuaternion(q0);             // dove sono le ruote, senza assetto
      v.applyQuaternion(qTot);                   // dove andrebbero con l'assetto
      gruppo.position.set(p.x + w.x - v.x, p.y + w.y - v.y, p.z + w.z - v.z);
    }
    gruppo.quaternion.copy(qTot);
    if (!s.rulla) { eraTerra = false; velPrima = s.vel; return; }

    // il fumo: al tocco (e a ogni ritocco) una nuvola per ruota e i segni di gomma, poi finché si frena forte
    let fx = s.dir[0], fz = s.dir[2];
    const lf = Math.hypot(fx, fz) || 1; fx /= lf; fz /= lf;
    const ruote = [-1, 1].map(lato => { v.set(lato * g.largo, 0, g.asse).applyQuaternion(q0); return [p.x + v.x, s.suolo, p.z + v.z]; });
    if (s.toccoPasso !== toccoVisto) {
      const primo = !eraTerra || toccoVisto < 0;
      toccoVisto = s.toccoPasso;
      const d = s.toccoDiscesa || 1;
      const forza = clamp((0.45 + 0.14 * d + s.vel / 110) * (primo ? 1 : 0.7), 0.5, 1.7);
      for (const [x, y, z] of ruote) {
        for (let k = 0; k < (primo ? 3 : 2); k++) sbuffo(x + caso(-0.3, 0.3), y, z + caso(-0.3, 0.3), fx * s.vel * 0.12, fz * s.vel * 0.12, forza, 0);
        sbuffo(x, y, z, fx * s.vel * 0.2, fz * s.vel * 0.2, forza * 0.8, 1);
        segno(x, y, z, fx, fz, clamp(3 + d * 1.6 + s.vel / 25, 3, 14), clamp(0.5 + d * 0.15, 0.5, 1));
      }
      strisciaFino = orologio + 0.25 + 0.1 * d; striscia = clamp(forza / 1.2, 0.5, 1);
    } else if (s.vel > 14) {
      // frenata: quanto si perde di velocità nel fotogramma (in m/s²) decide quanto fumano le gomme
      const decel = dt > 0 ? (velPrima - s.vel) / dt : 0;
      if (decel > 4.5) { strisciaFino = Math.max(strisciaFino, orologio + 0.08); striscia = Math.max(0.3, Math.min(1, decel / 10)); }
    }
    // le ruote che strisciano lasciano il nastro di fumo, che resta sulla pista mentre l'aereo va avanti
    if (nastro && orologio < strisciaFino) {
      nastro(gommaL, ruote[0][0], ruote[0][1] + 0.35, ruote[0][2], 'gomma', striscia, 0.6 + 0.5 * striscia);
      nastro(gommaR, ruote[1][0], ruote[1][1] + 0.35, ruote[1][2], 'gomma', striscia, 0.6 + 0.5 * striscia);
    }
    eraTerra = true;
    velPrima = s.vel;
  }
  return { posa };
}
