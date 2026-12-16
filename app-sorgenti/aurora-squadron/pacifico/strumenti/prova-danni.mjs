// Prova dei danni all'ala del giocatore (16/12): `node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-danni.mjs`
import { nuovaPartita, passo, improntaStato } from '../src/sim/volo.js';
import { ferisci } from '../src/sim/nemici.js';

let errori = 0;
const ok = (c, m) => { console.log(`  ${c ? 'ok' : 'ERRORE'}: ${m}`); if (!c) errori++; };
const vola = (s, n) => { for (let i = 0; i < n; i++) { passo(s, { sx: 0, sy: 0, b: 8 }); s.eventi.length = 0; } };
const colpisci = (s, lato, n) => { for (let i = 0; i < n; i++) { s.invulnerabileFino = 0; ferisci(s, 4, lato); } };

const sano = nuovaPartita(1, 'dogfight'); vola(sano, 600);
const colpito = nuovaPartita(1, 'dogfight'); vola(colpito, 60);
colpisci(colpito, 1, 6); vola(colpito, 540);
ok(colpito.ala[1] > 0.3 && colpito.ala[0] === 0, `ala destra danneggiata (${colpito.ala[1].toFixed(2)}), la sinistra no`);
// inclinazione delle ali: componente verticale dell'asse destro dell'aereo (positiva = ala destra giù: qui il segno è invertito)
const incl = s => 2 * (s.qv[1] * s.qv[2] + s.qv[0] * s.qv[3]);
ok(Math.abs(incl(colpito) - incl(sano)) > 0.05, `l'aereo si piega (inclinazione ${incl(colpito).toFixed(3)} contro ${incl(sano).toFixed(3)})`);
const sx = nuovaPartita(1, 'dogfight'); vola(sx, 60); colpisci(sx, -1, 6); vola(sx, 540);
ok(sx.ala[0] > 0.3 && incl(sx) * incl(colpito) < 0, 'ala sinistra: piega dalla parte opposta');
// determinismo e impronta
const a = nuovaPartita(1, 'dogfight'), b = nuovaPartita(1, 'dogfight');
for (const s of [a, b]) { vola(s, 30); colpisci(s, 0, 5); vola(s, 300); }
ok(improntaStato(a) === improntaStato(b), 'due voli uguali, stessa impronta');
ok(improntaStato(a) !== improntaStato(sano), 'i colpi cambiano l\'impronta');
const a0 = nuovaPartita(1, 'dogfight'), a1 = nuovaPartita(1, 'dogfight'); vola(a0, 100); vola(a1, 100);
ok(improntaStato(a0) === improntaStato(a1), 'senza colpi nessun cambiamento');
// scoppio senza lato: si alternano
const c = nuovaPartita(1, 'dogfight'); colpisci(c, 0, 6);
ok(c.ala[0] > 0 && c.ala[1] > 0, 'senza lato i danni si dividono fra le ali');
process.exit(errori ? 1 : 0);
