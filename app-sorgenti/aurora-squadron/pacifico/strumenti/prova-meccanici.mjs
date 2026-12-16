// Prova da riga di comando dei meccanici di terra (16/12): stanno attorno agli aerei, corrono al riparo quando il giocatore (o un
// nemico) è entro 900 m, tornano al lavoro 6 s dopo, spariscono se l'aereo è distrutto. Solo la logica (le matrici dell'istanza):
// come si vedono lo dicono le foto.
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-meccanici.mjs
import { nuovaPartita } from '../src/sim/volo.js';
import { creaMeccanici } from '../src/grafica/meccanici-basi.js';
import { GIAPPONE } from '../src/squadre.js';

let errori = 0;
const ok = (c, msg) => { if (!c) { console.error('  ✗ ' + msg); errori++; } else console.log('  ✓ ' + msg); };
const s = nuovaPartita(1, 'dogfight');
const g = creaMeccanici(s.terreno, s, { piante: 2000 });
const im = g.children[0], n = g.userData.quanti();
ok(n > 0 && n % 3 === 0, `${n} meccanici, tre per aereo`);
const pos = i => [im.instanceMatrix.array[i * 16 + 12], im.instanceMatrix.array[i * 16 + 14], im.instanceMatrix.array[i * 16 + 5]];
const moto = () => g.children[0].geometry.getAttribute('moto');
const giap = s.aTerra.findIndex(a => a.squadra === GIAPPONE);
const a = s.aTerra[giap], mi = giap * 3;       // il suo primo meccanico (gli aerei a terra sono in ordine)
const dist = i => { const p = pos(i); return Math.hypot(p[0] - a.x, p[1] - a.z); };
let t = 0;
const gira = (sec, giocatore) => { for (let k = 0; k < sec * 30; k++) { t += 1 / 30; if (giocatore) s.pos = giocatore; g.userData.aggiorna(t, 1 / 30, s); } };
s.rulla = 0;
const lontano = [a.x + 5000, 500, a.z], vicino = [a.x + 300, a.y + 150, a.z];
gira(2, lontano);
const d0 = dist(mi);
ok(d0 > 5 && d0 < 9.5, `a riposo il meccanico sta vicino all'aereo (${d0.toFixed(1)} m)`);
ok(moto().getX(mi) === 3, 'al lavoro: movimento «lavora»');
gira(3, vicino);
ok(moto().getX(mi) === 4 || moto().getX(mi) === 0, 'con il giocatore a 300 m: corre o è al riparo');
gira(6, vicino);
const d1 = dist(mi);
ok(d1 > 12 || d1 < 1, `dopo 9 s di allarme è lontano dall'aereo (${d1.toFixed(1)} m)`);
ok(moto().getX(mi) === 0 && pos(mi)[2] < 0.8, 'al riparo: fermo e abbassato');
gira(40, lontano);   // 6 s di calma e poi 40 m a passo (1,6 m/s)
ok(Math.abs(dist(mi) - d0) < 1.5 && moto().getX(mi) === 3, `finito il pericolo torna al lavoro (${dist(mi).toFixed(1)} m)`);
a.vivo = 0; gira(0.2, lontano);
ok(pos(mi)[2] === 0 || im.instanceMatrix.array[mi * 16] === 0, 'aereo distrutto: niente meccanici');
console.log(errori ? `\n${errori} errori` : '\ntutto ok');
process.exit(errori ? 1 : 0);
