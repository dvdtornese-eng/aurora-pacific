// Prova del volto vivo del pilota (PI, 16/12, rientra 18/12): senza schermo, con three.js. Il volto sono pochi pezzi sopra la testa di Meshy
// (riflessi negli occhi e sulle lenti, due palpebre, la bocca): qui si misura che le palpebre battano ogni tanto, che la bocca si apra solo
// quando il pilota parla alla radio (e si chiuda subito dopo), che ognuno batta a tempo suo (seme) e che i pezzi fissi siano condivisi.
// Uso: node strumenti/prova-volto.mjs    (è nella build)
import path from 'node:path';
const PAC = path.resolve(import.meta.dirname, '..');
const { creaVolto } = await import(path.join(PAC, 'src/grafica/volto-pilota.js'));
import * as THREE from 'three';

let errori = 0;
const ok = (c, si, d) => { console.log(`${si ? 'ok  ' : 'NO  '} ${c}${d ? '  ' + d : ''}`); if (!si) errori++; };

// le tre parti mobili (palpebra, palpebra, bocca) stanno in una maglia sola, 77 punti l'una (sfera 10 × 6)
const N = 77;
const mobileDi = v => v.oggetto.levels[0].object.children[1];
const spanY = (v, k) => { const P = mobileDi(v).geometry.attributes.position.array; let lo = 1e9, hi = -1e9; for (let i = k * N; i < (k + 1) * N; i++) { lo = Math.min(lo, P[i * 3 + 1]); hi = Math.max(hi, P[i * 3 + 1]); } return hi - lo; };
const bocca = v => spanY(v, 2), palpebra = v => Math.max(spanY(v, 0), spanY(v, 1));
// fa girare il volto per `sec` secondi a 60 passi al secondo con parla(t); torna il massimo di palpebra e bocca e quanti passi con la palpebra chiusa
function gira(v, sec, parla, t0 = 0) {
  let mB = 0, mP = 0, chiusi = 0, ultimaB = 0;
  for (let i = 0; i < sec * 60; i++) { const t = t0 + i / 60; v.aggiorna(1 / 60, t, parla(t)); const b = bocca(v), p = palpebra(v); mB = Math.max(mB, b); mP = Math.max(mP, p); if (p > 0.002) chiusi++; ultimaB = b; }
  return { mB, mP, chiusi, ultimaB };
}

for (const tipo of ['usa', 'giap']) {
  const v = creaVolto(tipo, 3);
  ok(`${tipo}: il volto è un LOD che sparisce oltre 14 m (due chiamate di disegno in meno per ogni pilota lontano)`, v.oggetto instanceof THREE.LOD && v.oggetto.name === 'VoltoPilota' && v.oggetto.levels.length === 2 && v.oggetto.levels[1].distance === 14);
  ok(`${tipo}: all'inizio palpebre e bocca sono a riposo (piatte)`, palpebra(v) < 1e-3 && bocca(v) < 1e-3, `palpebra ${palpebra(v).toExponential(1)} bocca ${bocca(v).toExponential(1)}`);
  const muto = gira(v, 12, () => 0);
  ok(`${tipo}: senza parlare la bocca resta chiusa e le palpebre battono (almeno un battito in 12 s)`, muto.mB < 1e-3 && muto.mP > 0.004 && muto.chiusi > 0, `bocca ${muto.mB.toExponential(1)} palpebra ${muto.mP.toFixed(4)} passi chiusi ${muto.chiusi}`);
  const parla = gira(v, 3, () => 1, 12);
  ok(`${tipo}: alla radio la bocca si apre (a ritmo di sillabe, non resta ferma)`, parla.mB > 0.003, `bocca ${parla.mB.toFixed(4)}`);
  const fine = gira(v, 0.6, () => 0, 15);
  ok(`${tipo}: smesso di parlare la bocca si richiude in meno di 0,6 s`, fine.ultimaB < 1e-3, `bocca ${fine.ultimaB.toExponential(1)}`);
}

// ognuno batte a tempo suo, e due volte lo stesso seme dà lo stesso battito
const batti = seme => { const v = creaVolto('usa', seme); const T = []; let prima = false; for (let i = 0; i < 600; i++) { v.aggiorna(1 / 60, i / 60, 0); const p = palpebra(v) > 0.002; if (p && !prima) T.push(i); prima = p; } return T.join(','); };
ok('il battito dipende dal seme (due piloti non battono insieme) ed è sempre lo stesso per lo stesso seme', batti(1) === batti(1) && batti(1) !== batti(2) && batti(1).length > 0, `seme 1: ${batti(1)} · seme 2: ${batti(2)}`);

// pezzi fissi condivisi fra i piloti dello stesso tipo, materiali propri
const a = creaVolto('usa', 1), b = creaVolto('usa', 2), c = creaVolto('giap', 1);
const fissa = v => v.oggetto.levels[0].object.children[0];
ok('i riflessi (pezzi fissi) hanno la geometria condivisa fra i piloti dello stesso tipo e diversa fra americano e giapponese', fissa(a).geometry === fissa(b).geometry && fissa(a).geometry !== fissa(c).geometry);
// la matrice dell'osso Testa passa al volto
const m = new THREE.Matrix4().makeTranslation(1, 2, 3); a.segui(m);
ok('segui(): il volto prende la matrice dell\'osso Testa', a.oggetto.levels[0].object.matrix.elements[12] === 1 && a.oggetto.levels[0].object.matrix.elements[14] === 3);

console.log(errori ? `\n${errori} controlli falliti` : '\ntutto ok');
process.exit(errori ? 1 : 0);
