// Prova da riga di comando della DIFESA DEI BOMBARDIERI NEMICI (16/12, rientra 18/12, voce IA): la formazione G3M si stringe quando arriva un
// attaccante, il fuoco incrociato si concentra su di lui, il bombardiere colpito esce di formazione, le scorte più vicine al giocatore rompono per
// intercettarlo (una sola volta ogni 25 s). Un pilota automatico (pilota-auto.mjs) attacca la missione BOMBERS INBOUND, deterministica.
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-difesa-bombardieri.mjs
import { nuovaPartita, passo, improntaStato } from '../src/sim/volo.js';
import { BATTAGLIA } from '../src/sim/battaglia.js';
import { GIAPPONE } from '../src/squadre.js';
import { creaPilota, ABILITA } from './pilota-auto.mjs';

let errori = 0;
const ok = (c, msg) => { if (!c) { console.error('  ✗ ' + msg); errori++; } else console.log('  ✓ ' + msg); };

// un volo: il pilota automatico attacca i bombardieri per `secondi`; si raccolgono i fatti della difesa
function volo(seme, secondi) {
  const s = nuovaPartita(seme, 'dogfight', { missione: 'bombers' }), pilota = creaPilota(ABILITA.bravo, 1);
  const r = { strettaMax: 0, strettaPrima: null, usciti: new Set(), scorte: 0, int: 0, nan: false, vicinoMin: Infinity, bomb: 0 };
  for (let i = 0; i < 60 * secondi && s.finitoAl < 0; i++) {
    s.invulnerabileFino = 1e9;   // il pilota non muore: si prova la difesa, non la sua salute
    passo(s, pilota(s));
    for (const e of s.eventi) if (e === 'scortaRompe') r.scorte++;
    s.eventi.length = 0; s.lampi.length = 0;
    if (i % 10) continue;
    const g3m = s.stormo.filter(b => b.vivo && b.squadra === GIAPPONE && b.ruolo === 1 && b.incursione && !b.aCasa);
    if (g3m.length) {
      r.bomb = Math.max(r.bomb, g3m.length);
      if (r.strettaPrima === null) r.strettaPrima = g3m.reduce((m, b) => Math.max(m, b.stretta || 0), 0);
      for (const b of g3m) {
        r.strettaMax = Math.max(r.strettaMax, b.stretta || 0);
        if (b.esce) r.usciti.add(b.id);
        if (![b.x, b.y, b.z].every(Number.isFinite)) r.nan = true;
        const dx = b.x - s.pos[0], dy = b.y - s.pos[1], dz = b.z - s.pos[2];
        r.vicinoMin = Math.min(r.vicinoMin, Math.hypot(dx, dy, dz));
      }
    }
    if (s.difesa && s.difesa.int && s.difesa.int.length) r.int = Math.max(r.int, s.difesa.int.length);
  }
  r.impronta = improntaStato(s); r.passi = s.passo;
  return r;
}

console.log('la difesa nella missione BOMBERS INBOUND (pilota automatico che attacca)');
const D = BATTAGLIA.difesa;
ok(D && D.raggio > 0 && D.stretta > 0 && D.stretta < 1 && D.fianco < 0.45 && D.dietro < 0.2 && D.intercettori >= 1, 'i parametri della difesa ci sono e stringono (fianco < 0,45, dietro < 0,2 come nel volo normale)');
const a = volo(3, 160), b = volo(3, 160);
console.log('  ', JSON.stringify({ ...a, usciti: [...a.usciti].length, impronta: undefined }));
ok(a.bomb >= 4, `la formazione arriva (${a.bomb} bombardieri in volo)`);
ok(a.strettaPrima === 0, 'prima che l\'attaccante arrivi la formazione è larga (stretta 0)');
ok(a.strettaMax > 0.5, `all'arrivo dell'attaccante la formazione si stringe (stretta massima ${a.strettaMax.toFixed(2)})`);
ok(a.usciti.size >= 1, `un bombardiere colpito esce di formazione (${a.usciti.size} usciti)`);
ok(a.int >= 1 && a.scorte >= 1, `le scorte rompono per intercettare il giocatore (${a.int} intercettori, evento ${a.scorte} volte)`);
ok(a.scorte <= Math.ceil(160 / 25), `la radio delle scorte non si ripete: al massimo una volta ogni 25 s (${a.scorte} in 160 s)`);
ok(!a.nan, 'nessuna posizione non finita');
ok(a.impronta === b.impronta && a.passi === b.passi, 'stessa partita, stesso stato: la difesa è deterministica (nessun Math.random)');

console.log(errori ? `\n${errori} controlli falliti` : '\ntutto bene');
process.exit(errori ? 1 : 0);
