// prova di grafica/occlusione.js: node strumenti/prova-occlusione.mjs
import assert from 'node:assert/strict';
import { RILIEVI, quotaRilievi } from '../src/sim/rilievi.js';
import { nascosta } from '../src/grafica/occlusione.js';

// la cima più alta di un'isola
let cima = { h: 0 };
for (const r of RILIEVI) for (let x = r.wx0; x < r.wx1; x += 60) for (let z = r.wz0; z < r.wz1; z += 60) {
  const h = quotaRilievi(x, z);
  if (h > cima.h) cima = { h, x, z, r };
}
assert(cima.h > 100, 'nessun rilievo alto');
const { x, z, r, h } = cima, prima = r.wx0 - 2000, dopo = r.wx1 + 2000;
assert.equal(nascosta(prima, 20, z, dopo, 5, z, 20), true, 'una nave dietro l\'isola è nascosta');
assert.equal(nascosta(prima, h + 2000, z, dopo, 5, z, 20), false, 'dall\'alto si vede');
assert.equal(nascosta(prima, 20, z, prima + 1500, 5, z, 20), false, 'davanti all\'isola si vede');
assert.equal(nascosta(x, 20, z, x + 500, 5, z, 20), false, 'vicino non si controlla');
console.log(`occlusione: a posto (cima ${Math.round(h)} m)`);
