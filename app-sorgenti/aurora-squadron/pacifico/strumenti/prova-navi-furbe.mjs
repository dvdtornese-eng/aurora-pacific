// Prova da riga di comando delle NAVI NEMICHE PIÙ FURBE sotto attacco aereo (16/12, rientra 18/12, voce IA, parte C): quando un ordigno sta per cadere
// entro 6 secondi la nave vira più larga e più in fretta, e scarta dal lato opposto all'impatto; il cacciatorpediniere stende la cortina (n.fumo) finché
// dura l'allarme; chi picchia (muso giù oltre 17°) è preso di mira da tutte le armi di bordo; le navi dentro la cortina mirano male. Simulazione pura,
// deterministica. Il fumo visibile (stile `cortina` di grafica/effetti.js) arriva con lo sbarco, non è in questa prova.
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-navi-furbe.mjs
import { nuovaPartita, passo, improntaStato } from '../src/sim/volo.js';
import { amica, GIAPPONE, USA } from '../src/squadre.js';
import { cortinaSu } from '../src/sim/nemici.js';

let errori = 0;
const ok = (c, msg) => { if (!c) { console.error('  ✗ ' + msg); errori++; } else console.log('  ✓ ' + msg); };

// 'carriergroup': la flotta nemica è dentro l'arena, a poche centinaia di metri dal centro
const nuova = () => nuovaPartita(1, 'dogfight', { missione: 'carriergroup', aereo: 'p51' });
const nemiche = s => s.navi.filter(n => n.vivo && !amica(n.squadra));
const cacciatorpediniere = s => nemiche(s).filter(n => n.tipo === 2).sort((a, b) => Math.hypot(a.x - s.arena.cx, a.z - s.arena.cz) - Math.hypot(b.x - s.arena.cx, b.z - s.arena.cz))[0];

// il giocatore sta lontano (e vola dritto, invulnerabile); un ordigno cade sopra la nave scelta: `quanto` = quota e velocità verticale
// (la nave lo vede arrivare tra poco o tra molto) → max |rot| (quanto vira) e quali bandiere si accendono
function volo(quota, vy) {
  const s = nuova(), n = cacciatorpediniere(s), r = { stretta: 0, fumo: 0, rot: 0, fumoDopo: 0, strettaDopo: 0, impronta: null };
  const lontano = () => { s.invulnerabileFino = 1e9; s.pos[0] = s.arena.cx - 1700; s.pos[1] = 1500; s.pos[2] = s.arena.cz; passo(s, { sx: 0, sy: 0, b: 0 }); s.eventi.length = 0; s.lampi.length = 0; };
  s.ordigni.push({ t: 0, x: n.x + 120, y: quota, z: n.z, vx: 0, vy, vz: 0, fine: s.passo + 60 * 40 });
  // i primi 7 secondi: lì si vede la differenza tra l'impatto vicino e quello lontano nel tempo
  for (let i = 0; i < 420; i++) {
    lontano();
    r.stretta = Math.max(r.stretta, n.stretta); r.fumo = Math.max(r.fumo, n.fumo); r.rot = Math.max(r.rot, Math.abs(n.rot));
  }
  // poi 20 secondi senza ordigni (quello vicino è già scoppiato): l'allarme finisce, la nave si rimette in rotta e il fumo si spegne
  s.ordigni.length = 0;
  for (let i = 0; i < 60 * 20; i++) lontano();
  r.fumoDopo = n.fumo; r.strettaDopo = n.stretta; r.impronta = improntaStato(s);
  return r;
}
const vicina = volo(450, -60);     // tocca terra tra circa 5 s: dentro i 6 s → virata stretta
const lontana = volo(1500, -5);    // tra circa 17 s: l'allarme c'è, la virata stretta ancora no
console.log('  vicina', JSON.stringify({ ...vicina, impronta: undefined }), 'lontana', JSON.stringify({ ...lontana, impronta: undefined }));
ok(vicina.stretta === 1, 'con l\'impatto entro 6 secondi la nave stringe la virata');
ok(lontana.stretta === 0, 'con l\'impatto lontano nel tempo (17 s) la virata resta quella larga');
ok(vicina.rot > lontana.rot * 1.3, `la virata stretta gira di più (rot ${vicina.rot.toFixed(3)} contro ${lontana.rot.toFixed(3)} rad)`);
ok(vicina.fumo === 1 && lontana.fumo === 1, 'il cacciatorpediniere stende la cortina durante l\'allarme');
ok(vicina.fumoDopo === 0 && vicina.strettaDopo === 0 && lontana.fumoDopo === 0, 'finito l\'allarme il fumo si spegne e la virata torna larga');
const v2 = volo(450, -60);
ok(v2.impronta === vicina.impronta, 'stessa partita, stessa impronta (deterministica)');

// contraerea: chi picchia viene riconosciuto (s.picchia), le armi di bordo lo sanno; chi vola in piano no
function giu(dir) {
  const s = nuova(), n = cacciatorpediniere(s);
  for (let i = 0; i < 70; i++) {
    s.invulnerabileFino = 1e9; s.pos[0] = n.x + 400; s.pos[1] = 900; s.pos[2] = n.z + 400;
    s.dir[0] = dir[0]; s.dir[1] = dir[1]; s.dir[2] = dir[2];
    passo(s, { sx: 0, sy: 0, b: 0 });
    s.eventi.length = 0; s.lampi.length = 0;
  }
  return { picchia: s.picchia, armi: nemiche(s).flatMap(m => m.armi.map(g => g.picchia)) };
}
const inPicchiata = giu([0.3, -0.6, -0.74]), inPiano = giu([0.3, 0, -0.95]);
ok(inPicchiata.picchia === 1 && inPicchiata.armi.every(g => g === 1), 'chi picchia è preso di mira da tutte le armi di bordo');
ok(inPiano.picchia === 0 && inPiano.armi.every(g => g === 0), 'chi vola in piano non è segnato come picchiatore');

// la cortina: durante l'allarme il cacciatorpediniere fuma e le sue armi (dentro la sua cortina) mirano male; nelle formazioni le navi stanno a più
// di 500 m una dall'altra, quindi di solito la cortina copre solo lui (cortinaSu: il raggio vale 450 m e conta solo una nave della stessa parte)
{
  const s = nuova(), d = cacciatorpediniere(s);
  s.ordigni.push({ t: 0, x: d.x + 120, y: 1500, z: d.z, vx: 0, vy: -5, vz: 0, fine: s.passo + 60 * 40 });
  for (let i = 0; i < 120; i++) { s.invulnerabileFino = 1e9; s.pos[0] = d.x + 600; s.pos[1] = 1000; s.pos[2] = d.z + 600; passo(s, { sx: 0, sy: 0, b: 0 }); s.eventi.length = 0; s.lampi.length = 0; }
  ok(d.fumo === 1, 'il cacciatorpediniere fuma durante l\'allarme');
  ok(d.armi.every(g => g.nascosta === 1), 'le sue armi sono dentro la sua cortina e mirano male');
  const fumanti = nemiche(s).filter(n => n.fumo), fuori = nemiche(s).filter(n => !fumanti.some(m => Math.hypot(n.x - m.x, n.z - m.z) < 450));
  ok(fuori.length > 5 && fuori.every(n => n.armi.every(g => g.nascosta === 0)), `le navi fuori da ogni cortina mirano come prima (${fuori.length} navi)`);
  const fumo = { fumo: 1, vivo: 1, squadra: GIAPPONE, x: 0, z: 0 }, sim = { navi: [fumo] };
  const nave = (x, z, squadra = GIAPPONE) => ({ x, z, squadra });
  ok(cortinaSu(sim, nave(300, 0)) === 1 && cortinaSu(sim, nave(0, 440)) === 1, 'una nave a meno di 450 m dal cacciatorpediniere che fuma è nascosta');
  ok(cortinaSu(sim, nave(500, 0)) === 0, 'a 500 m non lo è');
  ok(cortinaSu(sim, nave(300, 0, USA)) === 0, 'la cortina non copre una nave dell\'altra parte');
  fumo.fumo = 0; ok(cortinaSu(sim, nave(100, 0)) === 0, 'senza fumo non c\'è cortina');
  fumo.fumo = 1; fumo.vivo = 0; ok(cortinaSu(sim, nave(100, 0)) === 0, 'un cacciatorpediniere affondato non fuma più');
}
console.log(errori ? `\n${errori} controlli falliti` : '\ntutto bene');
process.exit(errori ? 1 : 0);
