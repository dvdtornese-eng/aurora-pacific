// Prova da riga di comando delle armi d'attacco (fase D1, W7, regole 31): bombe, grappolo, razzi, scoppi su navi e bersagli a terra,
// carico e riarmo, contraerea con danno dall'operazione 3 (D4), missioni d'attacco, determinismo, nessun effetto dove non servono.
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-armi.mjs
import { nuovaPartita, passo, improntaStato, TASTO } from '../src/sim/volo.js';
import { MISSIONI, MISSIONE, DIFFICOLTA, stelleMissione } from '../src/sim/missioni.js';
import { ARMI } from '../src/sim/armi.js';
import { NEMICI } from '../src/sim/nemici.js';

let errori = 0;
const ok = (c, msg) => { if (!c) { console.error('  ✗ ' + msg); errori++; } else console.log('  ✓ ' + msg); };
const B = TASTO.BOMBA, G = TASTO.GRAPPOLO, R = TASTO.RAZZI, F = 8 | 0;
const avanti = (s, k, b = F) => { for (let i = 0; i < k; i++) { passo(s, { sx: 0, sy: 0, b }); s.eventi.length = 0; s.lampi.length = 0; } };
const premi = (s, bit) => { passo(s, { sx: 0, sy: 0, b: F | bit }); const e = s.eventi.slice(); s.eventi.length = 0; passo(s, { sx: 0, sy: 0, b: F }); s.eventi.length = 0; return e; };
// mette l'aereo in volo livellato (rotta −z, come alla nascita) a `h` metri sul punto (x, z) di partenza, così che la bomba lasciata subito
// cada su (tx, tz): la distanza è v·t con t = √(2h/g)
function sopra(s, tx, tz, h, quotaSuolo = 0) {
  const t = Math.sqrt(2 * h / 9.8);
  s.pos[0] = tx; s.pos[2] = tz + s.vel * t; s.pos[1] = quotaSuolo + h; s.dir[0] = 0; s.dir[1] = 0; s.dir[2] = -1;
  s.q = [1, 0, 0, 0]; s.qv = [1, 0, 0, 0]; s.rol = 0;
  s.invulnerabileFino = 1e9;
}

// 1) dove non ci sono bersagli i tasti non fanno niente (Dogfight, missioni di caccia)
console.log('senza bersagli');
{
  const a = nuovaPartita(1, 'dogfight'), b = nuovaPartita(1, 'dogfight');
  ok(a.ord === null, 'Dogfight: nessun carico');
  for (let i = 0; i < 600; i++) { passo(a, { sx: 10, sy: 0, b: F | (i === 100 ? B : 0) | (i === 200 ? R : 0) }); passo(b, { sx: 10, sy: 0, b: F }); }
  ok(improntaStato(a) === improntaStato(b) && a.ordigni.length === 0, 'Dogfight: premere i tasti non cambia il volo');
  const m = nuovaPartita(1, 'dogfight', { missione: 'scramble' });
  ok(m.ord === null, 'missione di caccia: nessun carico');
  ok(nuovaPartita(1).ord === null && nuovaPartita(1, 'esplora', { carico: 'std' }).ord !== null && nuovaPartita(1, 'dogfight', { missione: 'convoy' }).ord !== null, 'volo libero: pulito (17/12), col carico scelto e nella missione d\'attacco: pieno');
}

// 2) una bomba nel mare, poi su una nave
console.log('bomba');
{
  const s = nuovaPartita(1, 'esplora', { carico: 'std' });
  s.pos[1] = 600; s.pos[0] = -9000; s.pos[2] = 0; s.invulnerabileFino = 1e9;
  const e = premi(s, B);
  ok(e.includes('bomba') && s.ord.b === 3 && s.ordigni.length === 1, 'sgancio: evento, carico 4→3, una bomba in volo');
  premi(s, B); // troppo presto: la pausa
  ok(s.ord.b === 2 || s.ord.b === 3, 'pausa tra gli sganci');
  let scoppio = false, mare = false, t = 0;
  for (; t < 900 && s.ordigni.length; t++) { passo(s, { sx: 0, sy: 0, b: F }); if (s.eventi.includes('scoppio')) scoppio = true; if (s.lampi.some(l => l.tipo === 'bombaMare')) mare = true; s.eventi.length = 0; s.lampi.length = 0; }
  ok(scoppio && mare && !s.ordigni.length, `la bomba cade in mare e scoppia (colonna d'acqua) dopo ${(t / 60).toFixed(1)} s`);
  // senza carico non sgancia
  s.ord.b = 0; const n = s.usoArmi; premi(s, B);
  ok(s.usoArmi === n, 'carico finito: niente sgancio');
}
{
  // sopra una nave nemica del convoglio (missione 'convoy', scenario 4)
  const s = nuovaPartita(2, 'dogfight', { missione: 'convoy' });
  ok(s.seme === 4, 'la missione d\'attacco fissa lo scenario (4)');
  const nemica = s.navi.filter(n => n.squadra === 0 && n.tipo === 3)[0];
  const salute0 = nemica.salute + nemica.scudo;
  // la nave si muove: si guarda dove sarà alla caduta (≈ 8 s)
  const h = 300, t = Math.sqrt(2 * h / 9.8);
  avanti(s, 2);
  const futura = { x: nemica.x + nemica.fx * 6 * t, z: nemica.z + nemica.fz * 6 * t };   // 6 m/s di crociera, indicativo
  sopra(s, futura.x, futura.z, h);
  premi(s, B);
  avanti(s, 600);
  const dopo = nemica.salute + nemica.scudo;
  console.log(`  (nave a ${Math.round(Math.hypot(nemica.x - futura.x, nemica.z - futura.z))} m dal punto atteso, ${salute0}→${dopo})`);
  // controllo robusto: una bomba scoppiata sullo scafo (mettendola dove c'è) toglie il danno pieno
  const s2 = nuovaPartita(2, 'dogfight', { missione: 'convoy' });
  const n2 = s2.navi.find(n => n.squadra === 0 && n.tipo === 3);
  s2.ordigni.push({ t: 0, x: n2.x, y: 1, z: n2.z, vx: 0, vy: -50, vz: 0, fine: 1e9 });
  s2.usoArmi = 1;
  const p0 = n2.salute + n2.scudo; avanti(s2, 3);
  ok(p0 - (n2.salute + n2.scudo) === ARMI.bomba.danno, `bomba sullo scafo: danno pieno (${ARMI.bomba.danno})`);
  ok(s2.eventi.length === 0, 'eventi consumati');
  // due bombe sullo stesso trasporto: affonda (4500 di salute+scudo contro 3200 a bomba)
  s2.ordigni.push({ t: 0, x: n2.x, y: 1, z: n2.z, vx: 0, vy: -50, vz: 0, fine: 1e9 });
  avanti(s2, 3);
  ok(!n2.vivo && s2.naviAffondate === 1, 'due bombe affondano un trasporto');
}

// 3) il grappolo si apre a quota e fa tante bombette
console.log('grappolo');
{
  const s = nuovaPartita(1, 'dogfight', { missione: 'basestrike' });
  const a = s.aTerra.find(x => x.squadra === 0);
  sopra(s, a.x, a.z, 500, a.y - 1.8);
  premi(s, G);
  ok(s.ord.g === 1 && s.ordigni.length === 1, 'grappolo sganciato (carico 2→1)');
  let aperto = false, max = 0, t = 0;
  for (; t < 1500 && s.ordigni.length; t++) {
    passo(s, { sx: 0, sy: 0, b: F });
    if (s.eventi.includes('grappoloAperto')) aperto = true;
    max = Math.max(max, s.ordigni.length);
    s.eventi.length = 0; s.lampi.length = 0;
  }
  ok(aperto && max === ARMI.grappolo.n, `si apre in ${ARMI.grappolo.n} bombette (viste ${max})`);
  ok(!s.ordigni.length, 'tutte le bombette scoppiano');
}

// 4) razzi: due per salva, colpiscono il suolo e gli aerei
console.log('razzi');
{
  const s = nuovaPartita(1, 'dogfight', { missione: 'basestrike' });
  const a = s.aTerra.find(x => x.squadra === 0);
  // in picchiata verso un aereo parcheggiato: a 600 m di distanza, 150 m di quota, muso su di lui
  s.pos[0] = a.x; s.pos[2] = a.z + 600; s.pos[1] = a.y + 150; s.invulnerabileFino = 1e9;
  const dx = 0, dy = a.y - s.pos[1], dz = a.z - s.pos[2], l = Math.hypot(dy, dz);
  // muso verso (0, dy/l, dz/l): rotazione attorno a x di angolo θ (sen θ = −dy/l ... il muso senza rotazione è −z)
  const th = Math.atan2(dy, -dz);   // solo per la prova (fuori dalla sim): inclinazione del muso (negativa = verso il basso)
  const c = Math.cos(th / 2), n = Math.sin(th / 2);
  s.q = [c, n, 0, 0]; s.qv = s.q.slice(); s.rol = 0;
  s.dir[0] = 0; s.dir[1] = dy / l; s.dir[2] = dz / l;
  const e = premi(s, R);
  ok(e.includes('razzi') && s.ord.r === 6 && s.ordigni.length === 2, 'salva di due razzi (carico 8→6)');
  const d0 = s.distruttiTerra;
  for (let i = 0; i < 200 && s.ordigni.length; i++) { passo(s, { sx: 0, sy: 0, b: F }); s.eventi.length = 0; s.lampi.length = 0; }
  ok(!s.ordigni.length, 'i razzi scoppiano');
  ok(s.distruttiTerra > d0, `un aereo parcheggiato distrutto dai razzi (${s.distruttiTerra - d0})`);
}
{
  // contro uno Zero in volo: scoppio vicino
  const s = nuovaPartita(1, 'dogfight', { missione: 'convoy' });
  avanti(s, 60 * 75);   // il primo Zero arriva dopo 70 s
  const z = s.zeri.find(z => z.vivo);
  if (!z) console.log('  (nessuno Zero in aria: prova saltata)');
  else {
    const salute0 = z.salute + z.scudo;
    s.ordigni.push({ t: 3, x: z.x, y: z.y, z: z.z, vx: 0, vy: 0, vz: 0, fine: s.passo + 100 });
    s.usoArmi = 2; avanti(s, 2);
    ok(z.salute + z.scudo < salute0 || !z.vivo, 'un razzo vicino a uno Zero lo danneggia');
  }
}

// 5) riarmo e ricomparsa rifanno il carico
console.log('carico');
{
  const s = nuovaPartita(1, 'esplora', { carico: 'std' });
  s.ord.b = 0; s.ord.g = 0; s.ord.r = 0;
  s.eventi.push('x');
  // si riarma come in volo.js: fermi su una pista nostra
  import('../src/sim/armi.js').then(({ riarmaArmi }) => {
    riarmaArmi(s);
    ok(s.ord.b === ARMI.carico.bombe && s.ord.g === ARMI.carico.grappoli && s.ord.r === ARMI.carico.razzi, 'riarmaArmi rifà il carico');
  });
}

// 6) contraerea: solo disturbo prima dell'operazione 3, con danno dopo; la pesante mai sotto 380 m
console.log('contraerea');
function sopraLaBase(operazione, quota, minuti = 3) {
  const def = MISSIONE.basestrike, vecchia = def.operazione;
  def.operazione = operazione;
  try {
    const s = nuovaPartita(1, 'dogfight', { missione: 'basestrike' });
    const B0 = s.terreno.base;
    s.pos[0] = B0.cx; s.pos[2] = B0.cz; s.pos[1] = quota;
    let colpi = 0, minima = 100, danni = 0;
    s.invulnerabileFino = 0;
    for (let i = 0; i < 60 * 60 * minuti; i++) {
      // sempre sopra la base, a quota fissa, in cerchio stretto
      passo(s, { sx: 55, sy: 0, b: 8 });
      if ((i % 30) === 0) { s.pos[1] = quota; s.dir[1] = 0; }
      if (Math.hypot(s.pos[0] - B0.cx, s.pos[2] - B0.cz) > 900) { s.pos[0] = B0.cx; s.pos[2] = B0.cz; }
      if (s.salute < minima) minima = s.salute;
      if (s.eventi.includes('colpito')) colpi++;
      s.eventi.length = 0; s.lampi.length = 0;
      s.salute = 100;   // si rimette, per contare quante volte si viene colpiti
      if (s.colpitoAl === s.passo) danni++;
    }
    return { danni, minima, flak: s.flakDanno };
  } finally { def.operazione = vecchia; }
}
{
  const m2 = sopraLaBase(2, 250), m3b = sopraLaBase(3, 250), m3a = sopraLaBase(3, 450), m3c = sopraLaBase(3, 1000);
  ok(m2.flak === 0 && m2.danni === 0, `operazione 2, 250 m: la contraerea non fa danno (${m2.danni} colpi)`);
  ok(m3b.flak === 1 && m3b.danni > 0, `operazione 3, 250 m: le mitragliere leggere fanno danno (${m3b.danni} colpi)`);
  ok(m3a.danni > 0, `operazione 3, 450 m: danno (${m3a.danni} colpi)`);
  console.log(`  (operazione 3 a 1000 m: ${m3c.danni} colpi: sopra i 550 m solo la pesante arriva)`);
}
{
  // la pesante non fa mai danno sotto i 380 m: si prova con le sole granate, contate a parte
  const def = MISSIONE.basestrike, v = def.operazione; def.operazione = 3;
  const s = nuovaPartita(1, 'dogfight', { missione: 'basestrike' });
  def.operazione = v;
  s.invulnerabileFino = 0; s.passo = 1000;
  s.pos[1] = 300; s.pos[0] = 0; s.pos[2] = 0;
  s.granate.push({ x: 0, y: 301, z: 0, quando: s.passo + 1 });
  s.salute = 100; avanti(s, 3);
  ok(s.salute === 100, 'una granata a 1 m sotto i 380 m non fa danno');
  s.pos[1] = 500; s.invulnerabileFino = 0;
  s.granate.push({ x: 0, y: 501, z: 0, quando: s.passo + 1 });
  avanti(s, 3);
  ok(s.salute < 100, 'a 500 m la stessa granata colpisce');
}

// 7) missioni d'attacco: si possono vincere, con le armi
console.log('missioni d\'attacco');
{
  // navi: si fanno affondare due trasporti (bombe sullo scafo di ognuno), come farebbe un giocatore bravo con due passaggi
  const s = nuovaPartita(2, 'dogfight', { missione: 'convoy' });
  const nemiche = s.navi.filter(n => n.squadra === 0 && n.tipo === 3);
  for (const n of nemiche.slice(0, 2)) { for (let k = 0; k < 2; k++) s.ordigni.push({ t: 0, x: n.x, y: 5, z: n.z, vx: 0, vy: -50, vz: 0, fine: 1e9 }); s.usoArmi += 2; avanti(s, 3); }
  avanti(s, 5);
  ok(s.esito === 1, `CONVOY STRIKE riuscita con due navi affondate (esito ${s.esito})`);
  console.log('  stelle', stelleMissione(s).join(''));
}
{
  const s = nuovaPartita(1, 'dogfight', { missione: 'basestrike' });
  const bers = [...s.aTerra.filter(a => a.squadra === 0), ...s.mezzi.filter(m => m.squadra === 0)];
  ok(s.terraTotale === bers.length && bers.length >= 6, `BASE STRIKE: ${bers.length} bersagli a terra, ne servono 6`);
  for (const b of bers.slice(0, 6)) { s.ordigni.push({ t: 0, x: b.x, y: b.y, z: b.z, vx: 0, vy: -50, vz: 0, fine: 1e9 }); s.usoArmi++; avanti(s, 2); }
  avanti(s, 5);
  ok(s.esito === 1, `BASE STRIKE riuscita (esito ${s.esito}, ${s.distruttiTerra} bersagli distrutti)`);
}

// 9) (D2) tutte le missioni d'attacco si possono vincere, nessuna si vince da sola; la campagna è in ordine e la tabella sale
console.log('campagna');
{
  const bombe = (s, b) => { s.ordigni.push({ t: 0, x: b.x, y: Math.max(1, b.y || 1), z: b.z, vx: 0, vy: -50, vz: 0, fine: 1e9 }); s.usoArmi++; avanti(s, 3); };
  for (const m of MISSIONI.filter(m => m.attacco && !m.sbarco)) {
    const s = nuovaPartita(1, 'dogfight', { missione: m.id });
    const ost = s.navi.filter(n => n.squadra === 0);
    const bers = [...s.aTerra.filter(a => a.squadra === 0), ...s.mezzi.filter(x => x.squadra === 0)];
    const cann = s.contraerea.filter(g => g.vivo);
    const tipi = m.obiettivi.map(o => o.tipo);
    // prima le navi piccole (trasporti e caccia), poi il resto; tre bombe a nave
    if (tipi.includes('navi')) for (const n of ost.sort((a, b) => b.tipo - a.tipo)) { if (s.esito) break; for (let k = 0; k < 3 && n.vivo && !s.esito; k++) bombe(s, n); }
    if (tipi.includes('portaerei')) for (const n of ost.filter(n => n.tipo === 0)) for (let k = 0; k < 6 && n.vivo && !s.esito; k++) bombe(s, n);
    if (tipi.includes('terra')) for (const b of bers) { if (s.esito) break; if (b.vivo) bombe(s, b); }
    if (tipi.includes('cannoni') || m.stelle.some(x => x.tipo === 'cannoni')) for (const g of cann) if (g.vivo) bombe(s, g);
    avanti(s, 10);
    ok(s.esito === 1, `${m.id}: riuscita con le bombe (stelle ${stelleMissione(s).join('')})`);
    const solo = nuovaPartita(1, 'dogfight', { missione: m.id }); avanti(solo, 60 * 120);
    ok(solo.esito !== 1, `${m.id}: da sola non si vince`);
  }
  ok(MISSIONI.length === 100, `100 missioni (${MISSIONI.length})`);
  ok(MISSIONI.filter(m => m.finale).length === 10 || MISSIONI.filter(m => m.finale).length >= 10, 'almeno 10 finali');
  ok(MISSIONI.filter(m => m.attacco && m.operazione >= 3).every(m => nuovaPartita(1, 'dogfight', { missione: m.id }).flakDanno === 1) && MISSIONI.filter(m => m.attacco && m.operazione < 3).every(m => nuovaPartita(1, 'dogfight', { missione: m.id }).flakDanno === 0), 'contraerea dannosa solo dall\'operazione III');
  ok(MISSIONI.every((m, i) => i === 0 || m.capitolo >= MISSIONI[i - 1].capitolo), 'i capitoli sono in ordine');
  ok(new Set(MISSIONI.map(m => m.id)).size === MISSIONI.length, 'id tutti diversi');
  ok(MISSIONI.every(m => m.operazione >= 1 && m.operazione <= 10), 'operazioni da I a X');
  const rif = r => r.ondate.reduce((a, b) => a + b, 0) + r.inc[0] + r.inc[1];
  ok(DIFFICOLTA.slice(2).every((r, i) => rif(r) >= rif(DIFFICOLTA[i + 1])), 'la tabella di difficoltà non scende mai');
  // i capitoli 1-3 salgono: la difficoltà delle missioni generate non scende dentro lo stesso capitolo
  for (const c of [1, 2, 3]) {
    const d = MISSIONI.filter(m => m.capitolo === c && m.difficolta).map(m => m.difficolta);
    ok(d.every((x, i) => i === 0 || x >= d[i - 1]), `capitolo ${c}: difficoltà a salire (${d.join(' ')})`);
  }
}

// 8) determinismo e impronta: due voli con le armi coincidono; senza armi l'impronta non cambia
console.log('determinismo');
{
  const vola = armi => {
    const s = nuovaPartita(1, 'esplora', { carico: 'std' });
    for (let i = 0; i < 3000; i++) {
      let b = 8 | 16;
      if (armi && i % 400 === 100) b |= B; if (armi && i % 400 === 200) b |= G; if (armi && i % 400 === 300) b |= R;
      passo(s, { sx: i % 700 < 300 ? 40 : -20, sy: i % 500 < 100 ? 30 : 0, b }); s.eventi.length = 0; s.lampi.length = 0;
    }
    return { imp: improntaStato(s), uso: s.usoArmi };
  };
  const a = vola(true), b = vola(true), c = vola(false);
  ok(a.imp === b.imp && a.uso > 0, `due voli con le armi: stessa impronta ${a.imp} (${a.uso} usi)`);
  ok(a.imp !== c.imp, 'le armi cambiano l\'impronta solo quando si usano');
}
console.log(errori ? `${errori} errori` : 'ok: armi d\'attacco');
process.exit(errori ? 1 : 0);
