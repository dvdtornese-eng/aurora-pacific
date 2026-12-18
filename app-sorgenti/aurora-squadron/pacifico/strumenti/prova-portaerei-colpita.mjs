// Prova da riga di comando della PORTAEREI NEMICA COLPITA (voce PN, 18/12): la sim ricorda DOVE sono arrivati i colpi sullo scafo
// (`colpiPeso`, `colpiLungo`: -1 poppa … +1 prua) e la grafica ne ricava da che parte affonda e dove addensa i fuochi.
// Qui si prova la parte della sim: i colpi (proiettili) a prua e a poppa, la media pesata, che sia solo un appunto per la grafica
// (non entra nell'impronta: nessun VERSIONE_REGOLE nuovo, i replay vecchi restano validi) e che la partita resti deterministica.
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-portaerei-colpita.mjs
import { nuovaPartita, passo, improntaStato } from '../src/sim/volo.js';
import { colpoContro } from '../src/sim/nemici.js';
import { TIPI_NAVE } from '../src/sim/navi.js';
import { amica } from '../src/squadre.js';

let errori = 0;
const ok = (c, msg) => { if (!c) { console.error('  ✗ ' + msg); errori++; } else console.log('  ✓ ' + msg); };
const F = 8 | 0;
const nuova = () => { const s = nuovaPartita(7, 'dogfight', { missione: 'carriergroup' }); for (let i = 0; i < 2; i++) { s.pos[1] = 1200; s.invulnerabileFino = 1e9; passo(s, { sx: 0, sy: 0, b: F }); } return s; };
const portaerei = s => s.navi.find(n => !amica(n.squadra) && n.tipo === 0 && n.vivo);   // quella NEMICA (colpire le amiche non conta)

console.log('i colpi sulla portaerei nemica');
const s = nuova(), n = portaerei(s);
ok(!!n, 'la missione CARRIER GROUP ha una portaerei nemica viva');
const L = TIPI_NAVE[0].lungo / 2;
ok(L > 100, `è una nave lunga (${Math.round(L * 2)} m)`);
ok(n.colpiPeso === undefined && n.colpiLungo === undefined, 'a nave intatta nessun appunto');
// un colpo che cade sul ponte a `u`·L dal centro (u: -1 poppa … +1 prua), da sopra
const colpisci = (s, n, u, danno = 2) => { const x = n.x + n.fx * u * L, z = n.z + n.fz * u * L; return colpoContro(s, { x, y: 18, z, danno }, 0, -1, 0); };
const prima = n.danni | 0;
ok(colpisci(s, n, 0.7) === true && (n.danni | 0) === prima + 1, 'un colpo a prua colpisce lo scafo e conta come danno');
ok(Math.abs(n.colpiLungo / n.colpiPeso - 0.7) < 1e-9, `colpiLungo/colpiPeso = 0,7 dopo un colpo a prua (${(n.colpiLungo / n.colpiPeso).toFixed(3)})`);
for (let i = 0; i < 3; i++) colpisci(s, n, 0.7);
ok(Math.abs(n.colpiLungo / n.colpiPeso - 0.7) < 1e-9, 'quattro colpi a prua: sempre 0,7');
for (let i = 0; i < 4; i++) colpisci(s, n, -0.7);
ok(Math.abs(n.colpiLungo / n.colpiPeso) < 1e-9, 'altrettanti a poppa: la media pesata torna a 0 (affonda a caso, come prima)');
for (let i = 0; i < 8; i++) colpisci(s, n, -0.7);
ok(n.colpiLungo / n.colpiPeso < -0.2, `più colpi a poppa che a prua: la media va a poppa (${(n.colpiLungo / n.colpiPeso).toFixed(2)})`);
const peso = n.colpiPeso;
ok(peso > 0 && Math.abs(peso - 2 * (n.danni | 0)) < 1e-9, `il peso è la somma dei danni dei colpi (${peso})`);
ok(colpoContro(s, { x: n.x + n.fx * (L + 80), y: 18, z: n.z + n.fz * (L + 80), danno: 2 }, 0, -1, 0) === false && n.colpiPeso === peso, 'un colpo oltre la prua non conta');
ok(colpoContro(s, { x: n.x, y: 45, z: n.z, danno: 2 }, 0, -1, 0) === false && n.colpiPeso === peso, 'un colpo troppo alto non conta');

console.log('solo un appunto per la grafica: niente impronta, niente cambio di regole');
const a = nuova(), b = nuova(), na = portaerei(a), nb = portaerei(b);
na.colpiPeso = 100; na.colpiLungo = 100 * 0.9;
const i0 = improntaStato(a), j0 = improntaStato(b);
ok(i0 === j0, 'l\'impronta dello stato non vede `colpiPeso`/`colpiLungo`');
for (let k = 0; k < 120; k++) for (const x of [a, b]) { x.pos[1] = 1200; x.invulnerabileFino = 1e9; passo(x, { sx: 0, sy: 0, b: F }); }
ok(improntaStato(a) === improntaStato(b), 'dopo due secondi di sim le due partite sono ancora identiche (il puntino non cambia la sim)');
ok(na.colpiLungo === 90 && na.colpiPeso === 100, 'e la sim non lo tocca da sola');

console.log(errori ? `\n${errori} controlli falliti` : '\ntutto ok');
process.exit(errori ? 1 : 0);
