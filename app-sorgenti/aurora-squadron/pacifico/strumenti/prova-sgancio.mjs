// Prova da riga di comando dello SGANCIO DAL PILONE (16/12, rientra 18/12, voce AR-2, solo grafica: la sim aggiunge solo `pz` agli ordigni, fuori dall'impronta):
// bomba, grappolo, razzo e siluro nascono dal punto del loro pezzo appeso (non dal centro dell'aereo) e in due secondi e mezzo si ricongiungono al punto
// della simulazione; il razzo ha la vampata nei primi 0,4 s. Si usa la grafica vera (grafica/ordigni.js con three.js) senza schermo: si leggono le
// matrici dei pool. Il Mk 13 e i razzi si provano col TBF, il resto col F4U.
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-sgancio.mjs
import * as THREE from 'three';
import { creaOrdigni } from '../src/grafica/ordigni.js';
import f4u from '../src/aerei/f4u.js';
import tbf from '../src/aerei/tbf.js';
import { TIPO_ORDIGNO } from '../src/sim/armi.js';

let errori = 0;
const ok = (c, msg) => { if (!c) { console.error('  ✗ ' + msg); errori++; } else console.log('  ✓ ' + msg); };

// un aereo finto: un gruppo girato di 40° attorno alla verticale, a 800 m; la camera lontana. `chiamate` conta le cose che la grafica chiede agli effetti
function prepara(scheda) {
  const scena = new THREE.Scene(), camera = new THREE.PerspectiveCamera(60, 1.5, 0.5, 20000), gruppo = new THREE.Group();
  gruppo.position.set(1000, 800, -500); gruppo.rotation.y = 0.7; scena.add(gruppo);
  camera.position.set(1000, 830, -420); camera.updateMatrixWorld(true);
  const chiamate = { rogo: 0, colpo: 0, nastro: 0 };
  const effetti = new Proxy({}, { get: (_, k) => (...a) => { if (k in chiamate) chiamate[k]++; } });
  const ord = creaOrdigni(scena, effetti, camera, gruppo);
  ord.montaCarico(scheda.carico);
  gruppo.updateMatrixWorld(true);
  const pool = () => scena.children.filter(o => o.isInstancedMesh && o.count > 0);
  return { scena, gruppo, ord, chiamate, pool };
}
const pos = (im, i) => new THREE.Vector3().setFromMatrixPosition(new THREE.Matrix4().fromArray(im.instanceMatrix.array, i * 16));
// il punto di un pezzo appeso nel mondo: i pool dei pezzi appesi stanno nel gruppo dell'aereo
const appeso = (g, im, i) => pos(im, i).applyMatrix4(g.matrixWorld);

for (const [nome, scheda, t, pz, carico] of [['bomba (F4U, pezzo 3)', f4u, TIPO_ORDIGNO.BOMBA, 3, { b: 4, g: 2, r: 8 }], ['siluro Mk 13 (TBF, pezzo 0)', tbf, TIPO_ORDIGNO.SILURO, 0, { b: 1, g: 0, r: 4 }]]) {
  const { gruppo, ord, pool } = prepara(scheda);
  // il pezzo appeso che parte: la sua posizione nel mondo prima dello sgancio
  const s0 = { ord: carico, siluroCarico: t === TIPO_ORDIGNO.SILURO ? 1 : 0, ordigni: [] };
  ord.aggiorna(s0, 0.016, 0.001);
  const G = gruppo.children[0], im = t === TIPO_ORDIGNO.SILURO ? G.children.find(c => c.instanceMatrix.count === 1) : G.children[0];   // il Mk 13 è l'unico pezzo con una sola stazione; le bombe sono il primo pool
  const dalPezzo = appeso(gruppo, im, pz);
  // l'ordigno nasce dove lo mette la sim: 2,5 m sotto il centro dell'aereo
  const o = { t, pz, rotto: 0, x: 1000, y: 797.5, z: -500, vx: 40, vy: 0, vz: 0, fine: 1e9 };
  const s = { ord: carico, siluroCarico: s0.siluroCarico, ordigni: [o] };
  ord.aggiorna(s, 0, 0.001);   // dt = 0: la partenza si fissa, il tempo non passa
  const lib = pool()[0];   // nella scena restano solo i pool degli ordigni in volo (i pezzi appesi stanno nel gruppo dell'aereo)
  const p0 = pos(lib, 0);
  ok(p0.distanceTo(dalPezzo) < 0.05, `${nome}: al primo fotogramma l'ordigno sta dove sta il suo pezzo appeso (${p0.distanceTo(dalPezzo).toFixed(3)} m di scarto)`);
  ok(p0.distanceTo(new THREE.Vector3(1000, 797.5, -500)) > 0.3, `${nome}: e non nel punto della simulazione (parte dal pilone, ${p0.distanceTo(new THREE.Vector3(1000, 797.5, -500)).toFixed(2)} m di distanza)`);
  for (let i = 0; i < 20; i++) ord.aggiorna(s, 0.1, 0.001);   // 2 secondi
  const p2 = pos(lib, 0), d2 = Math.hypot(p2.x - 1000, p2.y - 797.5, p2.z + 500);
  ok(d2 < p0.distanceTo(new THREE.Vector3(1000, 797.5, -500)) * 0.3, `${nome}: dopo due secondi la differenza si è quasi sciolta (${d2.toFixed(3)} m)`);
  for (let i = 0; i < 10; i++) ord.aggiorna(s, 0.1, 0.001);   // 3 secondi in tutto
  const p3 = pos(lib, 0);
  ok(Math.hypot(p3.x - 1000, p3.y - 797.5, p3.z + 500) < 1e-6, `${nome}: dopo due secondi e mezzo l'ordigno è dove dice la simulazione`);
}

// il razzo: parte dal pezzo giusto, la vampata c'è nei primi 0,4 s (il punto luminoso più grande) e le chiamate agli effetti sono una sola
{
  const { gruppo, ord, pool, chiamate } = prepara(tbf);
  const carico = { b: 1, g: 0, r: 4 }, o = { t: TIPO_ORDIGNO.RAZZO, pz: 3, x: 1000, y: 799.4, z: -500, vx: 300, vy: 0, vz: 0, fine: 1e9 };
  const s = { ord: carico, ordigni: [o] };
  ord.aggiorna(s, 0, 0.001);
  const scala = im => { const m = new THREE.Matrix4().fromArray(im.instanceMatrix.array, 0), v = new THREE.Vector3(); return v.setFromMatrixScale(m).x; };
  const tutti = pool().filter(c => c.instanceMatrix.count === 16).map(scala).sort((a, b) => a - b);
  const grande0 = tutti[tutti.length - 1];
  for (let i = 0; i < 6; i++) ord.aggiorna(s, 0.1, 0.001);   // 0,6 s
  const grande1 = pool().filter(c => c.instanceMatrix.count === 16).map(scala).sort((a, b) => a - b).pop();
  ok(grande0 > grande1 * 1.5, `razzo: nei primi 0,4 s il punto luminoso è la vampata (${grande0.toFixed(2)} contro ${grande1.toFixed(2)} dopo)`);
  ok(chiamate.colpo === 1 && chiamate.rogo === 1, `razzo: l'accensione chiama gli effetti una volta sola (colpo ${chiamate.colpo}, rogo ${chiamate.rogo})`);
  ok(pool().filter(c => c.instanceMatrix.count === 16).length === 3, 'razzo: sono accesi i tre pool del razzo (corpo, pinne, punto luminoso; MAX.razzo = 16 istanze)');
}

console.log(errori ? `\n${errori} controlli falliti` : '\nsgancio dal pilone: tutto ok');
process.exit(errori ? 1 : 0);
