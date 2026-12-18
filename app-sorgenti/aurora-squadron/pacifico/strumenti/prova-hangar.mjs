// Prova dell'hangar (regole 35), senza browser:
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-hangar.mjs
// Controlla: le scelte di partenza danno voli identici a quelli senza scelte; i carichi (nessuno nel Dogfight, regole 134;
// bombe pesanti nel volo libero, la scuola che non cambia); il peso del carico sulla velocità; il nastro (danno contro aerei e
// contro navi); il pilota (corazza, raggio delle bombe, riarmo più svelto); il carburante del volo libero (riserva, secco,
// motore che non tira, pieno sulla pista di Midway, nessun carburante nelle arene); due voli uguali = stessa impronta.
// Esce con codice 1 se un controllo fallisce.
import { nuovaPartita, passo, improntaStato, TASTO, CARBURANTE, MUNIZIONI, HZ, serveBase, baseVicina } from '../src/sim/volo.js';
import { MISSIONI, arenaMissione } from '../src/sim/missioni.js';
import { PORTAEREI } from '../src/sim/mondo.js';
import { CARICHI, NASTRI, PILOTI } from '../src/sim/armi.js';
import { colpoContro } from '../src/sim/nemici.js';
import { PISTA } from '../src/sim/pista.js';
import { AEREI } from '../src/sim/aerei-dati.js';
import { atan2, cos, sen } from '../src/sim/numeri.js';

let errori = 0;
const ok = (cond, msg) => { if (!cond) { console.error('  MALE: ' + msg); errori++; } else console.log('  ok: ' + msg); };
const vai = (s, cmd) => { s.eventi.length = 0; passo(s, cmd); return s.eventi.slice(); };
// un volo a comandi fissi (come prova.mjs, più corto), con le opzioni date
function vola(seme, modo, opz, passi = 3000, extra = 0) {
  const s = nuovaPartita(seme, modo, opz);
  for (let i = 0; i < passi; i++) {
    const sx = ((i * 37) % 201) - 100 > 60 ? 80 : (i % 700 < 200 ? -60 : 10);
    const sy = (i % 500 < 120) ? 70 : (i % 900 < 150 ? -50 : 0);
    vai(s, { sx, sy, b: 8 | 16 | (i % 300 < 80 ? 2 : 0) | (i % 50 < 10 ? 1 : 0) | (i % 600 === 7 ? extra : 0) });
  }
  return s;
}

console.log('1. Le scelte di partenza non cambiano niente');
for (const [modo, opz] of [['esplora', { carico: 'std' }], ['dogfight', { carico: 'guns' }], ['dogfight', { missione: 'scramble', carico: 'guns' }]]) {
  const base = { ...opz }; delete base.carico;
  const a = improntaStato(vola(2, modo, base)), b = improntaStato(vola(2, modo, { ...opz, nastro: 'std', pilota: 'tu' }));
  ok(a === b, `${modo}${opz.missione ? ' ' + opz.missione : ''}: senza scelte ${a}, con le scelte di partenza ${b}`);
}

console.log('2. I carichi');
{
  const d = nuovaPartita(3, 'dogfight', {});
  ok(d.ord === null, 'Dogfight di partenza: niente armi d\'attacco (come prima)');
  // (regole 134, Davide: «nel dogfight non ci sono razzi, non ci sono bombe, non c'è niente») nessun carico nel Dogfight, qualunque cosa si chieda
  const r = nuovaPartita(3, 'dogfight', { carico: 'r8' });
  ok(r.ord === null && r.carico === '' && r.P.velCrociera === d.P.velCrociera, 'Dogfight: nemmeno chiedendo 8 razzi se ne ha (niente armi d\'attacco, nessun peso in più)');
  const b = nuovaPartita(3, 'dogfight', { carico: 'heavy' });
  ok(b.ord === null, 'Dogfight: nemmeno un carico da attacco vale (resta pulito)');
  ok(nuovaPartita(2, 'dogfight', { missione: 'scramble', carico: 'std' }).ord === null, 'missione senza `attacco` (scramble): nessun carico, nemmeno chiedendolo');
  ok(nuovaPartita(2, 'dogfight', { missione: 'convoy' }).ord !== null, 'missione d\'attacco (convoy): il carico c\'è, come prima');
  const h = nuovaPartita(1, 'esplora', { carico: 'heavy' });
  ok(h.ord.b === 6 && h.ord.g === 0 && h.ord.r === 4, 'volo libero HEAVY BOMBS: 6 bombe e 4 razzi');
  const c = nuovaPartita(1, 'esplora', { carico: 'guns' });
  ok(c.ord === null && c.P.velCrociera > nuovaPartita(1).P.velCrociera, 'volo libero pulito: niente bombe, un filo più veloce');
  const sc = nuovaPartita(1, 'dogfight', { scuola: 1, carico: 'heavy', nastro: 'api', pilota: 'novak' });
  ok(sc.nastro === 'std' && sc.pilota === 'tu' && sc.carb < 0, 'la scuola ignora le scelte dell\'hangar e non ha carburante');
  // i tasti dei razzi, delle bombe e dei grappoli nel Dogfight non fanno niente
  const t = nuovaPartita(3, 'dogfight', { carico: 'r4' });
  let razzi = 0;
  for (let i = 0; i < 200; i++) { const e = vai(t, { sx: 0, sy: 0, b: i % 40 === 0 ? (TASTO.RAZZI | TASTO.BOMBA | TASTO.GRAPPOLO) : 0 }); if (e.includes('razzi') || e.includes('bomba')) razzi++; }
  ok(razzi === 0 && t.ord === null && t.ordigni.length === 0, `Dogfight: i tasti di razzi, bombe e grappoli non fanno niente (${razzi} salve, ${t.ordigni.length} ordigni)`);
  // il Dogfight con e senza la richiesta di un carico è lo stesso volo, bit per bit
  ok(improntaStato(vola(3, 'dogfight', { carico: 'r8' }, 3000, TASTO.RAZZI)) === improntaStato(vola(3, 'dogfight', {}, 3000, TASTO.RAZZI)), 'Dogfight: chiedere un carico non cambia il volo (stessa impronta)');
  ok(improntaStato(vola(1, 'esplora', { carico: 'cluster', nastro: 'api', pilota: 'moreno' }, 3000, TASTO.GRAPPOLO)) === improntaStato(vola(1, 'esplora', { carico: 'cluster', nastro: 'api', pilota: 'moreno' }, 3000, TASTO.GRAPPOLO)), 'volo libero con tutte le scelte: due voli uguali, stessa impronta');
}

console.log('3. Il nastro');
{
  // un colpo contro la prima nave nemica: quanto toglie con ogni nastro
  const toglie = nastro => {
    const s = nuovaPartita(1, 'esplora', { nastro });
    const n = s.navi.find(v => v.squadra === 0 && v.vivo), prima = n.salute + n.scudo;
    const c = { x: n.x, y: 20, z: n.z, danno: 10 * s.forza };
    colpoContro(s, c, 0, -15, 0);
    return prima - (n.salute + n.scudo);
  };
  const std = toglie('std'), api = toglie('api'), tr = toglie('tracer');
  ok(Math.abs(api / std - 1.5) < 1e-9, `incendiario contro una nave: ${api} invece di ${std} (×1,5)`);
  ok(tr < std, `tutti traccianti: un po' meno danno (${tr})`);
  const forza = id => nuovaPartita(3, 'dogfight', { nastro: id }).forza;
  ok(forza('stealth') > forza('std') && forza('api') < forza('std'), `contro gli aerei: senza traccianti ${forza('stealth').toFixed(2)}, incendiario ${forza('api').toFixed(2)}, normale ${forza('std')}`);
}

console.log('4. Il pilota');
{
  const n = nuovaPartita(1, 'esplora', { pilota: 'novak' }), t = nuovaPartita(1, 'esplora', {});
  ok(Math.abs(n.corazza - t.corazza * 0.8) < 1e-12 && n.riarmoPassi === 180, `Novak: corazza ${n.corazza}, riarmo in ${n.riarmoPassi / HZ} s`);
  ok(nuovaPartita(1, 'esplora', { pilota: 'hale' }).forza > t.forza, 'Hale: colpi più forti');
  ok(nuovaPartita(1, 'esplora', { pilota: 'moreno' }).raggioArmi === 1.2, 'Moreno: raggio delle bombe ×1,2');
}

console.log('5. Il carburante');
{
  // (regole 127) il Dogfight non prevede l'atterraggio: niente carburante (la pista 0 di Midway sta nell'arena, ma non serve)
  ok(nuovaPartita(3, 'dogfight', {}).carb < 0, 'nel Dogfight niente carburante: non si atterra per fare il pieno');
  ok(nuovaPartita(2, 'dogfight', { missione: 'scramble' }).carb < 0 && nuovaPartita(2, 'dogfight', { missione: 'convoy' }).carb < 0, 'nelle missioni lontane da ogni pista nostra niente carburante');
  // (regole 39) le missioni con la portaerei dentro l'arena hanno il carburante e le munizioni contate
  const conNave = MISSIONI.filter(m => { const A = arenaMissione(m); return Math.hypot(PORTAEREI.x - A.cx, PORTAEREI.z - A.cz) < A.raggio; });
  const mp = nuovaPartita(2, 'dogfight', { missione: conNave[0].id });
  ok(conNave.length > 0 && mp.carb === 1 && mp.cartucce === MUNIZIONI.colpi, `${conNave.length} missioni con la portaerei nell'arena: carburante e ${mp.cartucce} colpi (${conNave[0].id})`);
  ok(nuovaPartita(2, 'dogfight', { missione: 'scramble' }).cartucce < 0, 'senza carburante le munizioni non si contano');
  // crociera dritta in quota: la riserva a 7,5 minuti, il secco a 10
  const s = nuovaPartita(1, 'esplora', {});
  s.invulnerabileFino = 1e9;
  let riserva = -1, secco = -1;
  for (let i = 0; i < CARBURANTE.minuti * 60 * HZ + 120; i++) {
    // gira in tondo dentro l'area, sempre in quota, per non uscire né schiantarsi
    const e = vai(s, { sx: 25, sy: s.pos[1] < 1100 ? 20 : 0, b: 0 });
    if (e.includes('riserva')) riserva = s.passo;
    if (e.includes('secco')) secco = s.passo;
    s.salute = 9999;
  }
  ok(Math.abs(riserva / HZ / 60 - CARBURANTE.minuti * (1 - CARBURANTE.riserva)) < 0.05, `riserva dopo ${(riserva / HZ / 60).toFixed(2)} min di crociera`);
  ok(Math.abs(secco / HZ / 60 - CARBURANTE.minuti) < 0.05 && s.secco === 1, `a secco dopo ${(secco / HZ / 60).toFixed(2)} min`);
  for (let i = 0; i < 600; i++) vai(s, { sx: 25, sy: 0, b: TASTO.TURBO });
  ok(s.vel < s.P.velCrociera * CARBURANTE.seccoVel + 8, `a secco il turbo non tira: ${s.vel.toFixed(1)} m/s (crociera ${s.P.velCrociera})`);
  // il turbo consuma di più
  const t = nuovaPartita(1, 'esplora', {}), c = nuovaPartita(1, 'esplora', {});
  for (let i = 0; i < 600; i++) { vai(t, { sx: 0, sy: 0, b: TASTO.TURBO }); vai(c, { sx: 0, sy: 0, b: 0 }); }
  ok(Math.abs((1 - t.carb) / (1 - c.carb) - CARBURANTE.turbo) < 1e-6, `col turbo si consuma ${((1 - t.carb) / (1 - c.carb)).toFixed(2)} volte tanto`);
  // il pieno: fermi sulla pista 0 di Midway (come strumenti/prova-atterraggio.mjs)
  const p = s.terreno.piste[0], L = Math.hypot(p.bx - p.ax, p.bz - p.az), ux = (p.bx - p.ax) / L, uz = (p.bz - p.az) / L, a = atan2(-ux, -uz);
  s.pos = [p.ax + ux * 300, 2.2 + AEREI.p51.ruote, p.az + uz * 300]; s.q = [cos(a / 2), 0, sen(a / 2), 0]; s.qv = s.q.slice(); s.rol = 0; s.dir = [ux, 0, uz]; s.vel = 0;
  s.carrello = 1; s.rulla = 1; s.pistaTerra = 0; s.hR = -0.06; s.riarmo = 0;
  let pieno = -1;
  for (let i = 0; i < 600 && pieno < 0; i++) if (vai(s, { sx: 0, sy: 0, b: 0 }).includes('riarmato')) pieno = i;
  ok(pieno > 0 && s.carb === 1 && s.secco === 0, `fermi sulla pista: pieno fatto in ${(pieno / HZ).toFixed(1)} s`);
  let su = false;
  for (let i = 0; i < 60 * 30 && !su; i++) { vai(s, { sx: 0, sy: s.rulla && s.vel >= PISTA.velStacco ? 80 : 0, b: TASTO.TURBO }); su = !s.rulla && s.pos[1] > 30; }
  ok(su && s.schianti === 0, 'e si riparte: decollo col pieno');
}

console.log('6. Le munizioni delle mitragliatrici (regole 39)');
{
  const s = nuovaPartita(1, 'esplora', {});
  s.invulnerabileFino = 1e9;
  let poche = -1, vuote = -1, spari = 0;
  for (let i = 0; i < 60 * 60 && vuote < 0; i++) {
    const e = vai(s, { sx: 25, sy: s.pos[1] < 1100 ? 20 : 0, b: TASTO.FUOCO });
    spari += e.filter(x => x === 'sparo').length;
    if (e.includes('munizioni')) poche = spari;
    if (e.includes('winchester')) vuote = spari;
    s.salute = 9999;
  }
  ok(vuote === MUNIZIONI.colpi && poche === MUNIZIONI.colpi * (1 - MUNIZIONI.poche), `avviso dopo ${poche} colpi, «winchester» dopo ${vuote}`);
  let dopo = 0;
  for (let i = 0; i < 300; i++) dopo += vai(s, { sx: 25, sy: 0, b: TASTO.FUOCO }).filter(x => x === 'sparo').length;
  ok(dopo === 0 && serveBase(s), 'a zero il grilletto non spara più e la freccia verde indica la base');
  const b = baseVicina(s, s.pos[0], s.pos[2]);
  ok(b.d < Infinity && s.terreno.piste.some(q => q.amica && (q.ax + q.bx) / 2 === b.x), `la base più vicina è una pista nostra a ${(b.d / 1000).toFixed(1)} km`);
  const p = s.terreno.piste[0], L = Math.hypot(p.bx - p.ax, p.bz - p.az), ux = (p.bx - p.ax) / L, uz = (p.bz - p.az) / L, a = atan2(-ux, -uz);
  s.pos = [p.ax + ux * 300, 2.2 + AEREI.p51.ruote, p.az + uz * 300]; s.q = [cos(a / 2), 0, sen(a / 2), 0]; s.qv = s.q.slice(); s.rol = 0; s.dir = [ux, 0, uz]; s.vel = 0;
  s.carrello = 1; s.rulla = 1; s.pistaTerra = 0; s.hR = -0.06; s.riarmo = 0;
  let fatto = false;
  for (let i = 0; i < 600 && !fatto; i++) fatto = vai(s, { sx: 0, sy: 0, b: 0 }).includes('riarmato');
  ok(fatto && s.cartucce === MUNIZIONI.colpi && !serveBase(s), `fermi sulla pista: mitragliatrici di nuovo a ${s.cartucce} colpi`);
}

console.log('7. Dogfight: munizioni infinite, niente atterraggio (regole 127)');
{
  // ogni aereo del catalogo: nel Dogfight non c'è carburante né conto dei colpi, e la base non viene mai richiesta
  const tutti = Object.keys(AEREI);
  const conConto = tutti.filter(id => { const s = nuovaPartita(1, 'dogfight', { aereo: id }); return s.carb >= 0 || s.cartucce >= 0 || serveBase(s); });
  ok(tutti.length > 0 && conConto.length === 0, `${tutti.length} aerei nel Dogfight: nessuno con carburante, conto dei colpi o richiamo alla base${conConto.length ? ' (' + conConto.join(', ') + ')' : ''}`);
  // il grilletto tenuto premuto per molto più dei 480 colpi del volo libero: non finisce mai e la radio non avvisa
  const s = nuovaPartita(1, 'dogfight', {});
  s.invulnerabileFino = 1e9;
  let spari = 0, avvisi = [];
  for (let i = 0; i < 90 * HZ; i++) {
    const e = vai(s, { sx: 25, sy: s.pos[1] < 1100 ? 20 : 0, b: TASTO.FUOCO });
    spari += e.filter(x => x === 'sparo').length;
    avvisi.push(...e.filter(x => ['munizioni', 'winchester', 'riserva', 'secco'].includes(x)));
    s.salute = 9999;
  }
  ok(spari > MUNIZIONI.colpi * 1.5 && avvisi.length === 0 && s.cartucce === -1 && s.carb === -1, `${spari} colpi sparati (il volo libero ne ha ${MUNIZIONI.colpi}): mai «winchester», mai riserva, ${avvisi.length} avvisi`);
  // senza carichi (regole 134) la base non viene mai richiesta (prima il carico sganciato faceva comparire il cartello «torna a Midway»)
  ok(s.ord === null && !serveBase(s), 'Dogfight senza carichi: nessuna richiesta di atterrare per il riarmo');
  // il volo libero invece conta ancora i colpi (regole 39 non toccate)
  ok(nuovaPartita(1, 'esplora', {}).cartucce === MUNIZIONI.colpi, `volo libero: i ${MUNIZIONI.colpi} colpi restano contati`);
  // una missione, la scuola e la sopravvivenza non cambiano (la scuola e le missioni lontane da una pista nostra non hanno mai avuto il conto)
  ok(nuovaPartita(2, 'dogfight', { missione: 'scramble' }).cartucce < 0 && nuovaPartita(1, 'dogfight', { scuola: 1 }).cartucce < 0, 'missione lontana e scuola: senza conto, come prima');
}

console.log(errori ? `\n${errori} controlli falliti` : '\nok: hangar');
process.exit(errori ? 1 : 0);
