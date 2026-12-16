// Prova da riga di comando della difesa della flotta (regole 42): aerosiluranti B5N, G3M in formazione sulla portaerei amica,
// siluri, bombe sullo scafo, cannoni della nave, otto missioni nuove, determinismo.
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-flotta.mjs
import { nuovaPartita, passo, improntaStato } from '../src/sim/volo.js';
import { MISSIONI, MISSIONE, stelleMissione } from '../src/sim/missioni.js';
import { PORTAEREI } from '../src/sim/mondo.js';

let errori = 0;
const ok = (c, msg) => { if (!c) { console.error('  ✗ ' + msg); errori++; } else console.log('  ✓ ' + msg); };
const F = 8 | 0;
const vola = (s, k) => { const ev = {}; for (let i = 0; i < k && s.finitoAl < 0; i++) { s.pos[1] = 1200; s.invulnerabileFino = 1e9; passo(s, { sx: 0, sy: 0, b: F }); for (const e of s.eventi) ev[e] = (ev[e] | 0) + 1; s.eventi.length = 0; s.lampi.length = 0; } return ev; };

console.log('le missioni');
const flotta = MISSIONI.filter(m => m.eventi.some(e => e.tipo === 'flotta'));
ok(flotta.length === 8, `otto missioni di difesa della flotta (${flotta.length})`);
ok(MISSIONI.length === 100, 'la campagna resta di 100 missioni');
ok(flotta.every(m => m.zona.cx === -2000 && m.obiettivi[0].tipo === 'flotta'), 'tutte nella laguna, con l\'obiettivo flotta');
console.log(flotta.map(m => `  ${m.id} ${m.nome} d${m.difficolta}`).join('\n'));

for (const id of [flotta[0].id, flotta.find(m => m.eventi.some(e => e.nave)).id]) {
  console.log('missione ' + id);
  const a = nuovaPartita(7, 'dogfight', { missione: id }), b = nuovaPartita(7, 'dogfight', { missione: id });
  vola(a, 2); vola(b, 2);
  ok(a.nave && a.nave.salute === 100 && a.siluri.length === 0, 'la portaerei amica parte con 100 di scafo');
  let ev = {}, picco = 0, sil = false;
  for (let i = 0; i < 60 * 240 && a.finitoAl < 0; i++) {
    for (const s of [a, b]) { s.pos[1] = 1200; s.pos[0] = 6000; s.pos[2] = 6000; s.invulnerabileFino = 1e9; }
    passo(a, { sx: 0, sy: 0, b: F }); passo(b, { sx: 0, sy: 0, b: F });
    for (const e of a.eventi) ev[e] = (ev[e] | 0) + 1;
    if (a.siluri.length) { sil = true; picco = Math.max(picco, a.siluri.length); }
    a.eventi.length = 0; a.lampi.length = 0; b.eventi.length = 0; b.lampi.length = 0;
  }
  console.log('  eventi:', JSON.stringify(ev), 'scafo', a.nave.salute, 'esito', a.esito, 'a', (a.passo / 60).toFixed(0), 's');
  ok(improntaStato(a) === improntaStato(b), 'stessa partita, stessa impronta');
  ok(ev.siluranti || ev.tenaglia || ev.incursione, 'gli attaccanti arrivano');
  ok(!ev.siluranti || ev.finito || (sil && ev.siluro >= 1), `i siluri entrano in acqua (picco ${picco})`);
  ok(a.nave.salute < 100 || ev.siluro >= 1, 'senza difesa la portaerei viene colpita o almeno attaccata');
}

console.log('un volo che non usa la flotta resta com\'era');
{
  const a = nuovaPartita(3, 'dogfight', { missione: 'scramble' });
  ok(a.nave === undefined && a.siluri === undefined, 'nessuna portaerei da difendere nelle altre missioni');
  const e = vola(a, 600);
  ok(!e.siluro && !e.naveColpita, 'nessun siluro');
}
console.log(errori ? `\n${errori} errori` : '\ntutto bene');
process.exit(errori ? 1 : 0);
