// Aurora Pacific — prova della camera che insegue (10/12, src/insegui.js). Senza browser: un punto che va dritto a
// 82 m/s e una camera che lo insegue, con fotogrammi regolari e con i fotogrammi lunghi dei primi secondi di volo.
// Si confronta la vecchia lerp con la molla esatta: quanto resta indietro la camera (deve essere sempre lo stesso) e il
// salto più grande fra due fotogrammi. Esce con errore se la molla esatta cambia lo scarto con i fotogrammi lunghi o se a
// 60 al secondo non resta indietro quanto la vecchia.
// Uso: node strumenti/prova-insegui.mjs
import * as THREE from 'three';
import { insegui, kEsatta } from '../src/insegui.js';

const SEGUE = 10.5, V = 82, F = 1 / 60;
const cadenze = {
  '60 al secondo': Array(600).fill(F),
  '30 al secondo': Array(300).fill(2 * F),
  '120 al secondo': Array(1200).fill(F / 2),
  'avvio con fotogrammi lunghi': (() => {
    const a = Array(600).fill(F);
    for (const [i, ms] of [[1, 140], [2, 60], [4, 220], [9, 90], [18, 160], [40, 120], [70, 70], [130, 110], [300, 90]]) a[i] = Math.min(0.1, ms / 1000);
    return a;
  })(),
};
let errori = 0;
for (const [nome, passi] of Object.entries(cadenze)) {
  const r = {};
  for (const modo of ['lerp', 'esatta']) {
    const T = new THREE.Vector3(), x = new THREE.Vector3(), prec = new THREE.Vector3(), tmp = new THREE.Vector3();
    const scarti = [];
    let t = 0;
    for (const dt of passi) {
      T.x += V * dt; t += dt;
      if (modo === 'lerp') x.lerp(T, 1 - Math.exp(-dt * SEGUE));
      else insegui(x, prec, T, kEsatta(SEGUE), dt, tmp);
      if (t >= 1) scarti.push(T.x - x.x);   // dopo il primo secondo (la camera parte attaccata al punto)
    }
    r[modo] = { min: Math.min(...scarti), max: Math.max(...scarti) };
  }
  console.log(`${nome}: camera indietro di ${r.lerp.min.toFixed(2)}..${r.lerp.max.toFixed(2)} m con la lerp, ` +
    `${r.esatta.min.toFixed(2)}..${r.esatta.max.toFixed(2)} m con la molla esatta`);
  const atteso = V / kEsatta(SEGUE);
  if (Math.abs(r.esatta.max - atteso) > 0.02 || Math.abs(r.esatta.min - atteso) > 0.02) { console.log(`  ERRORE: lo scarto esatto deve restare ${atteso.toFixed(2)} m`); errori++; }
  if (nome === '60 al secondo' && Math.abs(r.lerp.max - r.esatta.max) > 0.01) { console.log('  ERRORE: a 60 Hz deve restare indietro quanto la lerp'); errori++; }
}
process.exit(errori ? 1 : 0);
