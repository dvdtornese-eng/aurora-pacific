// Prova da riga di comando delle CREPE SUL VETRO e dell'olio del proprio aereo (voce DN, 18/12): a ogni colpo preso (`s.colpiPresi`)
// compare una crepa sul parabrezza (al massimo 6), l'olio resta legato alla salute, e a riparazione fatta tutto sparisce.
// Il disegno vero sta su una tela 2D: qui una tela finta conta i tratti. Solo grafica, la sim non cambia.
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-danni-vetro.mjs
import { creaOlio } from '../src/grafica/danni-aereo.js';

let errori = 0;
const ok = (c, msg) => { if (!c) { console.error('  ✗ ' + msg); errori++; } else console.log('  ✓ ' + msg); };
const tela = () => {
  const t = { width: 0, height: 0, style: { opacity: '0' }, tratti: 0, cancellate: 0 };
  const ctx = new Proxy({}, { get: (_, k) => k === 'stroke' ? () => { t.tratti++; } : k === 'clearRect' ? () => { t.cancellate++; t.tratti = 0; } : /^create.*Gradient$/.test(k) ? () => ({ addColorStop() {} }) : () => {}, set: () => true });
  t.getContext = () => ctx;
  return t;
};
const T = tela(), olio = creaOlio(T), op = () => +T.style.opacity;
let tempo = 0;
const passa = (salute, colpi, forza = 1, sec = 2) => { for (let i = 0; i < sec * 20; i++) { tempo += 0.05; olio.aggiorna(salute, tempo, forza, colpi); } };

console.log('le crepe sul parabrezza');
passa(100, 0);
ok(op() === 0 && T.tratti === 0, 'aereo integro: vetro pulito');
passa(95, 1);
ok(op() > 0 && T.tratti > 0, 'un colpo con poco danno: una crepa sul vetro, senza olio (salute 95)');
const unaCrepa = T.tratti;
passa(95, 4);
ok(T.tratti > unaCrepa, `quattro colpi: più crepe (${unaCrepa} → ${T.tratti} tratti)`);
passa(95, 40);
const tante = T.tratti, MAX = 6 * (8 * 2 + 1);   // 6 crepe, al massimo 8 raggi da 2 tratti e un cerchio ciascuna
ok(tante <= MAX && tante >= 6 * (5 * 2 + 1), `molti colpi: al massimo 6 crepe a vetro (${tante} tratti, tra ${6 * 11} e ${MAX})`);
passa(95, 80);
ok(T.tratti <= MAX, `ancora più colpi: il tetto resta (${T.tratti} tratti)`);
passa(95, 80, 0);
ok(op() === 0, 'con la forza a 0 (dall\'esterno) la tela è trasparente');
passa(95, 80, 1);
ok(op() > 0, 'dalla cabina la forza torna e le crepe si vedono');

console.log('olio e riparazione');
passa(40, 85);
const conOlio = T.tratti;
// stesse crepe (con la salute a 95 non spariscono e i colpi non cambiano), ma l'olio col tempo svanisce: la differenza di tratti è l'olio.
// (Non si confronta con `tante`: le crepe nascono con un numero di raggi a caso, 5-8, e a ogni colpo oltre i 6 la più vecchia cede il posto.)
passa(95, 85, 1, 12);
const soloCrepe = T.tratti;
ok(op() > 0 && soloCrepe >= 6 * (5 * 2 + 1) && conOlio > soloCrepe, `salute bassa: crepe e olio insieme (${conOlio} tratti, di cui ${conOlio - soloCrepe} dell'olio, contro ${soloCrepe} di sole crepe)`);
passa(100, 85, 1, 1);
ok(op() === 0, 'riparato (salute 100): via crepe e olio');
passa(100, 0);
ok(op() === 0, 'e restano via a conta colpi azzerata');
passa(70, 1);
ok(op() > 0, 'dopo la riparazione un colpo nuovo fa una crepa nuova');

console.log(errori ? `\n${errori} controlli falliti` : '\ntutto ok');
process.exit(errori ? 1 : 0);
