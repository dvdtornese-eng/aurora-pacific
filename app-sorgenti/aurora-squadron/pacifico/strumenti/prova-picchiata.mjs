// Prova della difesa della flotta giapponese (regole 125): con l'A6M ai siluranti americani si aggiungono gli SBD in picchiata,
// insieme, come a Midway; con l'aereo americano non cambia niente. Senza il giocatore (sta lontano e invulnerabile).
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-picchiata.mjs
import { nuovaPartita, passo, improntaStato } from '../src/sim/volo.js';
import { MISSIONI } from '../src/sim/missioni.js';
let errori = 0;
const ok = (c, msg) => { if (!c) { console.error('  ✗ ' + msg); errori++; } else console.log('  ✓ ' + msg); };
const id = MISSIONI.find(m => m.eventi.some(e => e.tipo === 'flotta')).id;
function gira(aereo) {
  const s = nuovaPartita(7, 'dogfight', { missione: id, aereo }), b = nuovaPartita(7, 'dogfight', { missione: id, aereo });
  let nPic = 0, minY = 1e9, sganciate = 0, primoPic = -1, primoSil = -1, ymin = 1e9, danni = 0;
  for (let i = 0; i < 60 * 200 && s.finitoAl < 0; i++) {
    for (const x of [s, b]) { x.pos[1] = 1200; x.pos[0] = 6000; x.pos[2] = 6000; x.invulnerabileFino = 1e9; }
    passo(s, { sx: 0, sy: 0, b: 8 }); passo(b, { sx: 0, sy: 0, b: 8 });
    const pic = s.stormo.filter(a => a.picchia && a.vivo);
    nPic = Math.max(nPic, s.stormo.filter(a => a.picchia).length);
    if (pic.length && primoPic < 0) primoPic = s.passo / 60;
    if (s.siluri.length && primoSil < 0) primoSil = s.passo / 60;
    for (const a of pic) if (a.pic && !a.aCasa) ymin = Math.min(ymin, a.y);
    for (const e of s.eventi) if (e === 'bomba') sganciate++;
    s.eventi.length = 0; s.lampi.length = 0; b.eventi.length = 0; b.lampi.length = 0;
  }
  return { s, b, nPic, primoPic, primoSil, ymin, saluteNave: s.nave.salute, coerente: improntaStato(s) === improntaStato(b) };
}
const g = gira('a6m'), u = gira('p51');
console.log(`a6m: picchiatori ${g.nPic}, il primo a ${g.primoPic.toFixed(0)} s, i siluri a ${g.primoSil.toFixed(0)} s, quota minima in picchiata ${g.ymin.toFixed(0)} m, nave ${g.saluteNave.toFixed(0)}%`);
ok(g.nPic >= 2, 'dalla parte giapponese arrivano gli SBD in picchiata');
ok(g.primoSil > 0 && g.primoPic > 0 && Math.abs(g.primoPic - g.primoSil) < 60, 'insieme ai siluranti (entro un minuto)');
ok(g.ymin < 600, 'puntano giù fino a bassa quota');
ok(g.saluteNave < 100, 'la nave senza difesa viene colpita');
ok(g.coerente, 'stessa partita, stessa impronta');
ok(u.nPic === 0, 'con un aereo americano non ci sono picchiatori');
process.exit(errori ? 1 : 0);
