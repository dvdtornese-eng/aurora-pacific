// Prova delle riprese dal ponte della portaerei (cine-lancio.js), senza browser:
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-cine-lancio.mjs
// Con una cinepresa finta si guarda cosa chiede la ripresa: parte solo se può (opzione accesa, niente «movimento ridotto», nessun'altra
// cinepresa, ponte con catapulta per il lancio), sta vicino all'aereo, guarda l'aereo, dura quanto deve e a fine ripresa spegne la cinepresa.
// Esce con codice 1 se un controllo fallisce.
import { nuovaPartita } from '../src/sim/volo.js';
import { PORTAEREI } from '../src/sim/mondo.js';

let ridotto = false;
globalThis.matchMedia = () => ({ get matches() { return ridotto; } });   // come il vero MediaQueryList: legge il valore di adesso
const { creaCineLancio } = await import('../src/cine-lancio.js');

let errori = 0;
const ok = (cond, msg) => { if (!cond) { console.error('  MALE: ' + msg); errori++; } else console.log('  ok: ' + msg); };
const dist = (a, b) => Math.hypot(a[0] - b[0], a[1] - b[1], a[2] - b[2]);

// una cinepresa finta: ricorda l'ultima richiesta e le spegnimenti
const finta = () => {
  const f = { ultima: null, spenta: 0, occupata: false, richieste: 0 };
  f.scena = { cinepresa: c => { if (c === null) { f.spenta++; f.ultima = null; f.occupata = false; } else { f.ultima = c; f.richieste++; f.occupata = true; } }, inCinepresa: () => f.occupata };
  return f;
};
// l'aereo fermo sul ponte, pronto a partire dalla catapulta
const sulPonte = aereo => { const s = nuovaPartita(1, 'esplora', aereo ? { aereo } : {}); const p = s.terreno.piste[4]; s.pos = [p.ax + (p.bx - p.ax) * 0.1, p.quota + 1.5, p.az + (p.bz - p.az) * 0.1]; s.vel = 0; s.rulla = 1; s.pistaTerra = 4; return s; };

console.log('1. il lancio: parte all\'ultimo richiamo, sta sul ponte vicino all\'aereo, lo guarda, dura 3 s');
{
  const f = finta(), c = creaCineLancio({ scena: f.scena }), s = sulPonte();
  c.avvia(s, 10);
  ok(c.attiva(), 'la ripresa parte');
  ok(c.passo(s, 10.1) === true && f.ultima !== null, 'a ogni fotogramma chiede la cinepresa');
  const q = f.ultima;
  ok(q.pos.every(Number.isFinite) && q.mira.every(Number.isFinite) && q.fov > 30 && q.fov < 60, `posizione e mira valide, fov ${q.fov.toFixed(0)}`);
  ok(dist(q.pos, s.pos) < 25, `la camera sta a ${dist(q.pos, s.pos).toFixed(1)} m dall'aereo (sul ponte, accanto all'ufficiale)`);
  ok(dist(q.mira, s.pos) < 10, `guarda l'aereo (mira a ${dist(q.mira, s.pos).toFixed(1)} m)`);
  ok(q.pos[1] > PORTAEREI.quota && q.pos[1] < PORTAEREI.quota + 6, `all'altezza degli occhi sul ponte (${q.pos[1].toFixed(1)} m)`);
  ok(c.passo(s, 12.9) === true, 'dopo 2,9 s è ancora in corso');
  ok(c.passo(s, 13.2) === false && !c.attiva() && f.spenta === 1, 'dopo 3 s finisce e spegne la cinepresa');
}
console.log('2. il cavo: la ripresa dal bordo che guarda l\'aereo che frena, 2,6 s');
{
  const f = finta(), c = creaCineLancio({ scena: f.scena }), s = sulPonte();
  c.avvia(s, 5, 'cavo');
  ok(c.attiva() && c.passo(s, 5.2) === true && dist(f.ultima.mira, s.pos) < 5, 'guarda l\'aereo');
  ok(c.passo(s, 7.8) === false && f.spenta === 1, 'finisce dopo 2,6 s');
}
console.log('3. quando NON parte');
{
  const s = sulPonte();
  let f = finta(), c = creaCineLancio({ scena: f.scena }); c.abilita(false); c.avvia(s, 1); ok(!c.attiva() && f.richieste === 0, 'opzione spenta');
  f = finta(); c = creaCineLancio({ scena: f.scena }); ridotto = true; c.avvia(s, 1); ridotto = false; ok(!c.attiva(), 'con «movimento ridotto» del sistema');
  f = finta(); c = creaCineLancio({ scena: f.scena }); f.occupata = true; c.avvia(s, 1); ok(!c.attiva(), 'quando un\'altra cinepresa è accesa (kill cam, filmati)');
  f = finta(); c = creaCineLancio({ scena: f.scena }); c.avvia(s, 1); c.avvia(s, 1.1); ok(f.richieste === 0 && c.attiva(), 'una seconda partenza non riavvia la prima');
  f = finta(); c = creaCineLancio({ scena: f.scena }); c.avvia(s, 1); c.passo(s, 1.1); s.salute = 0; ok(c.passo(s, 1.2) === false && f.spenta === 1, 'se l\'aereo muore la ripresa si ferma');
  f = finta(); c = creaCineLancio({ scena: f.scena }); c.avvia(s, 1); c.passo(s, 1.1); c.ferma(); ok(!c.attiva() && f.spenta === 1, 'un tocco la salta (ferma)');
  // il ponte giapponese non ha la catapulta: niente ripresa del lancio, ma quella del cavo sì
  const sg = sulPonte('a6m'); f = finta(); c = creaCineLancio({ scena: f.scena });
  ok(!!PORTAEREI.senzaCata, 'con un aereo giapponese il ponte è quello senza catapulta');
  c.avvia(sg, 1); ok(!c.attiva(), 'ponte giapponese (corsa libera): niente ripresa del lancio');
  c.avvia(sg, 1, 'cavo'); ok(c.attiva(), 'ponte giapponese: la ripresa del cavo c\'è');
}
if (errori) { console.error(`${errori} controlli falliti`); process.exit(1); }
console.log('tutto ok');
