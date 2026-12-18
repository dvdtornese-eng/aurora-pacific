// Prova da riga di comando: i B-17 da scortare, SOLI (il giocatore sta lontano e invulnerabile), non arrivano al traguardo (18/12, voce IA).
// Una missione di scorta senza scorta non deve poter essere vinta: se i bombardieri si difendessero troppo bene (fuoco incrociato, formazione)
// o le ondate di Zero fossero troppo poche, il giocatore potrebbe restare a guardare. Si guardano tre missioni e due semi; stessa partita,
// stesso esito (deterministica). Per le missioni di scorta con meno Zero (taratura) la regola resta questa.
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-scorta-sola.mjs
import { nuovaPartita, passo } from '../src/sim/volo.js';
import { MISSIONI } from '../src/sim/missioni.js';

let errori = 0;
const ok = (c, msg) => { if (!c) { console.error('  ✗ ' + msg); errori++; } else console.log('  ✓ ' + msg); };

const scorte = MISSIONI.filter(m => m.eventi.some(e => e.tipo === 'scorta'));
ok(scorte.length >= 3, `ci sono missioni di scorta (${scorte.length})`);
const prova = scorte.filter(m => ['fortress', 'relief', 'lastfortress'].includes(m.id));
ok(prova.length === 3, 'le tre missioni da provare esistono');

function sola(id, seme) {
  const s = nuovaPartita(seme, 'dogfight', { missione: id, aereo: 'p51' });
  for (let i = 0; i < 60 * 400 && s.finitoAl < 0; i++) {
    s.invulnerabileFino = 1e9; s.pos[0] = 9000; s.pos[1] = 1500; s.pos[2] = 9000;   // lontano dalla battaglia, senza sparare
    passo(s, { sx: 0, sy: 0, b: 0 });
    s.eventi.length = 0; s.lampi.length = 0;
  }
  return { esito: s.esito, fine: s.passo / 60 };
}
for (const m of prova) for (const seme of [1, 2]) {
  const r = sola(m.id, seme), r2 = sola(m.id, seme);
  ok(r.esito < 0 && r.fine < 400, `${m.id} (seme ${seme}): i B-17 soli falliscono, a ${r.fine.toFixed(0)} s`);
  ok(r.esito === r2.esito && r.fine === r2.fine, `${m.id} (seme ${seme}): stesso esito alla seconda prova`);
}
console.log(errori ? `\n${errori} controlli falliti` : '\ntutto bene');
process.exit(errori ? 1 : 0);
