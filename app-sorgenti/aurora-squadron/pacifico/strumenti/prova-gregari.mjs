// Prova dei gregari (B2, regole 28), senza browser: `node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-gregari.mjs`
// Controlla: quanti gregari per capitolo (2, 1, 0) e nessuno fuori dalle missioni; la formazione che resta attorno al
// giocatore; il pulsante degli ordini (a fronte, COVER → ATTACK → FORM UP); che attaccando abbattano Zero senza dare
// punti (s.abbattuti resta quello del giocatore); che FORM UP non spara; che possano essere abbattuti; che due volte lo
// stesso volo diano la stessa impronta. Esce con codice 1 se un controllo fallisce.
import { nuovaPartita, passo, improntaStato, TASTO } from '../src/sim/volo.js';
import { ORDINE } from '../src/sim/gregari.js';
import { MISSIONI } from '../src/sim/missioni.js';

let errori = 0;
const ok = (c, m) => { if (!c) { console.error('  MALE: ' + m); errori++; } else console.log('  ok: ' + m); };
const gregari = s => s.stormo.filter(a => a.gregario);
const vivi = s => gregari(s).filter(a => a.vivo);

// il giocatore fa un volo calmo (rotta fissa, nessun fuoco); `ordini` = passi in cui si preme il pulsante
function vola(id, passi, ordini = [], extra = null) {
  const s = nuovaPartita(1, 'dogfight', { missione: id });
  s.invulnerabileFino = 1e9;        // il giocatore non si fa male: contano solo i gregari
  const registro = { eventi: [], ordini: [] };
  for (let i = 0; i < passi; i++) {
    const premi = ordini.includes(i);
    passo(s, { sx: 25, sy: 0, b: premi ? TASTO.ORDINE : 0 });   // virata larga: il giocatore resta nell'arena
    for (const e of s.eventi) registro.eventi.push(e);
    s.eventi.length = 0;
    if (extra) extra(s, i);
  }
  return { s, registro };
}

console.log('quanti gregari');
for (const [id, n] of [['scramble', 2], ['bombers', 2], ['fortress', 2], ['twofronts', 2], ['sharpshooter', 2], ['holdtheline', 2], ['hornets', 2], ['lastfortress', 2], ['defender', 2], ['op3m1', 1], ['op3m2', 1]]) {
  const s = nuovaPartita(1, 'dogfight', { missione: id });
  ok(gregari(s).length === n && s.nGregari === n, `${id} (capitolo ${MISSIONI.find(m => m.id === id).capitolo}): ${gregari(s).length} gregari (attesi ${n})`);
}
{
  const a = nuovaPartita(1, 'dogfight'), b = nuovaPartita(1, 'esplora');
  ok(gregari(a).length === 2 && gregari(b).length === 2, 'Dogfight e volo libero: due gregari (17/12, sempre presenti)');
  // (17/12) volano un po' più avanti del giocatore, ai due lati: si vedono sempre
  for (const q of [a, b]) for (const g of gregari(q)) { const av = (g.x - q.pos[0]) * q.dir[0] + (g.z - q.pos[2]) * q.dir[2]; ok(av > 10, `gregario ${g.posto} davanti al giocatore di ${av.toFixed(0)} m`); }
}

console.log('formazione e ordini');
{
  // 40 secondi di volo dritto, prima che arrivi qualsiasi nemico: i gregari restano vicini (COVER di partenza: 200 m dietro)
  const { s, registro } = vola('bombers', 60 * 40);
  const dist = gregari(s).map(a => Math.hypot(a.x - s.pos[0], a.y - s.pos[1], a.z - s.pos[2]));
  ok(vivi(s).length === 2 && dist.every(d => d < 450), `in COVER restano in formazione: distanze ${dist.map(d => Math.round(d)).join(' e ')} m`);
  ok(registro.eventi.includes('gregariInVolo'), 'la radio ha l\'evento di partenza (gregariInVolo)');
  ok(s.ordine === ORDINE.COVER, 'ordine di partenza COVER');
  // FORM UP in mezzo ai nemici: restano stretti attorno al giocatore (non vanno a caccia)
  const f = vola('scramble', 60 * 40, [1, 5]);
  const d2 = gregari(f.s).filter(a => a.vivo).map(a => Math.hypot(a.x - f.s.pos[0], a.y - f.s.pos[1], a.z - f.s.pos[2]));
  ok(f.s.ordine === ORDINE.FORM && d2.length && d2.every(d => d < 450), `FORM UP con gli Zero in volo: distanze ${d2.map(d => Math.round(d)).join(' e ')} m`);
}
{
  // il pulsante: 6 pressioni = giro completo; tenerlo premuto non cambia l'ordine più di una volta (fronte)
  const s = nuovaPartita(1, 'dogfight', { missione: 'scramble' });
  s.invulnerabileFino = 1e9;
  const o = [];
  for (let i = 0; i < 10; i++) { passo(s, { sx: 0, sy: 0, b: TASTO.ORDINE }); o.push(s.ordine); s.eventi.length = 0; }
  ok(o.every(x => x === ORDINE.ATTACK), 'pulsante tenuto premuto 10 passi: un solo cambio (COVER → ATTACK)');
  passo(s, { sx: 0, sy: 0, b: 0 }); passo(s, { sx: 0, sy: 0, b: TASTO.ORDINE });
  ok(s.ordine === ORDINE.FORM, 'seconda pressione: FORM UP');
  for (const [n, nome] of [[ORDINE.TARGET, 'MY TARGET'], [ORDINE.BREAK, 'BREAK'], [ORDINE.HOME, 'GO HOME'], [ORDINE.COVER, 'di nuovo COVER']]) {
    passo(s, { sx: 0, sy: 0, b: 0 }); passo(s, { sx: 0, sy: 0, b: TASTO.ORDINE });
    ok(s.ordine === n, `pressione successiva: ${nome} (giro di sei)`);
  }
  const t = nuovaPartita(1, 'dogfight', { missione: 'op3m1' }); t.gregariVivi = 0;
  passo(t, { sx: 0, sy: 0, b: TASTO.ORDINE });
  ok(t.ordine === ORDINE.COVER && !t.eventi.includes('ordine'), 'senza gregari il pulsante non fa niente');
}

console.log('combattimento');
// il giocatore vola dritto senza sparare; con ATTACK i gregari devono abbattere qualche Zero, senza punti al giocatore
function combatti(ordine, passi = 60 * 150, seme = 1) {
  const presse = ordine === ORDINE.COVER ? [] : ordine === ORDINE.ATTACK ? [1] : [1, 3];
  return vola('scramble', passi, presse.map(p => p * 300));
}
{
  const att = combatti(ORDINE.ATTACK), form = combatti(ORDINE.FORM);
  ok(att.s.abbattutiGregari > 0, `ATTACK: i gregari abbattono Zero (${att.s.abbattutiGregari})`);
  ok(att.s.abbattuti === 0 && att.s.abbattutiBattaglia === 0, 'e il giocatore non ha punti: abbattuti 0 (nessun suo colpo)');
  ok(form.s.abbattutiGregari === 0, 'FORM UP: i gregari non sparano (nessun abbattimento)');
  ok(att.registro.eventi.includes('gregarioSplash'), 'evento gregarioSplash per la radio');
}
{
  // possono essere abbattuti: dopo qualche minuto di combattimento a ATTACK ne cade almeno uno (con molti seme)
  let persi = 0, prove = 0;
  for (const m of ['scramble', 'fortress', 'twofronts']) { const { s } = vola(m, 60 * 240, [60]); prove++; persi += s.gregariPersi; }
  ok(persi > 0, `i gregari si possono abbattere (persi ${persi} in ${prove} voli di 4 minuti in ATTACK)`);
}
{
  // abbattuto davvero (salute azzerata): evento, conteggio, niente rinforzo
  const s = nuovaPartita(1, 'dogfight', { missione: 'scramble' });
  s.invulnerabileFino = 1e9;
  for (let i = 0; i < 30; i++) { passo(s, { sx: 0, sy: 0, b: 0 }); s.eventi.length = 0; }
  const g = gregari(s)[0];
  g.y = -5;   // sotto la quota del suolo: schianto
  passo(s, { sx: 0, sy: 0, b: 0 });
  ok(!g.vivo && s.gregariPersi === 1 && s.eventi.includes('gregarioAbbattuto'), 'un gregario che cade: evento gregarioAbbattuto, persi 1');
  for (let i = 0; i < 60 * 40; i++) { passo(s, { sx: 0, sy: 0, b: 0 }); s.eventi.length = 0; }
  ok(s.rinforzi.length === 0 && gregari(s).filter(a => a.vivo).length === 1 && s.gregariVivi === 1, 'non torna come rinforzo; ne resta 1 vivo');
}

console.log('determinismo');
{
  const a = vola('fortress', 60 * 120, [300, 900, 1500]), b = vola('fortress', 60 * 120, [300, 900, 1500]);
  ok(improntaStato(a.s) === improntaStato(b.s), `due voli uguali, stessa impronta (${improntaStato(a.s)})`);
}
console.log(errori ? `\n${errori} controlli falliti` : '\nok: gregari');
process.exit(errori ? 1 : 0);
