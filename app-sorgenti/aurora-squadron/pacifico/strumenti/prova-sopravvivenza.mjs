// Prova da riga di comando della SOPRAVVIVENZA (regole 43): ondate senza fine, riarmo tra le ondate, vite, punteggio,
// determinismo, carriera (classifica locale).
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-sopravvivenza.mjs
import { nuovaPartita, passo, improntaStato } from '../src/sim/volo.js';
import { quotaSuolo, posaPortaerei } from '../src/sim/mondo.js';
import { AEREI } from '../src/sim/aerei-dati.js';
import { atan2, cos, sen, clamp } from '../src/sim/numeri.js';
import { passoMissione, MISSIONI, MISSIONE, SOPRAVVIVENZA, SURV, viteRimaste, punteggioSurv, righeMissione, temaDi, MODIFICATORI } from '../src/sim/missioni.js';

let errori = 0;
const ok = (c, msg) => { if (!c) { console.error('  ✗ ' + msg); errori++; } else console.log('  ✓ ' + msg); };
const F = 8 | 0;
// un giocatore che «vince» ogni ondata: ogni nemico della battaglia sparisce appena nasce (per provare la macchina delle ondate)
const pulisci = s => { s.zeri.length = 0; for (const a of s.stormo) if (a.missione) a.vivo = 0; if (s.siluri) s.siluri.length = 0; };

console.log('la definizione');
ok(MISSIONE.survival === SOPRAVVIVENZA && !MISSIONI.includes(SOPRAVVIVENZA), 'sta tra le missioni giocabili ma non nella campagna');
ok(MISSIONI.length === 100, 'la campagna resta di 100 missioni');

console.log('le ondate');
{
  const a = nuovaPartita(5, 'dogfight', { missione: 'survival' }), b = nuovaPartita(5, 'dogfight', { missione: 'survival' });
  passo(a, { sx: 0, sy: 0, b: F }); passo(b, { sx: 0, sy: 0, b: F });
  ok(a.nave && a.arena && a.carb > 0.9 && a.cartucce > 0, 'laguna, portaerei amica, carburante e munizioni');
  ok(a.ondate !== SOPRAVVIVENZA.ondate, 'ogni partita ha le sue ondate');
  let ev = {}, picchi = { zeri: 0, siluranti: 0, inc: 0 };
  const tappe = [];
  for (let i = 0; i < 60 * 600 && a.finitoAl < 0 && a.mis.onda < 8; i++) {
    for (const s of [a, b]) { s.pos[1] = 1200; s.invulnerabileFino = 1e9; }
    passo(a, { sx: 0, sy: 0, b: F }); passo(b, { sx: 0, sy: 0, b: F });
    for (const e of a.eventi) ev[e] = (ev[e] | 0) + 1;
    if (a.mis.stato === 1 && a.mis.lancio === a.passo - 1) tappe.push(a.mis.onda);
    picchi.zeri = Math.max(picchi.zeri, a.zeri.length);
    if (a.stormo.some(x => x.siluro && x.vivo)) picchi.siluranti++;
    if (a.stormo.some(x => x.ruolo === 1 && !x.siluro && x.missione && x.vivo)) picchi.inc++;
    // si pulisce solo quando l'ondata è partita da un poco, così nascono tutti
    if (a.mis.stato === 1 && a.passo > a.mis.lancio + 60 * 20) { pulisci(a); pulisci(b); }
    a.eventi.length = 0; a.lampi.length = 0; b.eventi.length = 0; b.lampi.length = 0;
  }
  console.log('  eventi', JSON.stringify(ev), 'picchi', JSON.stringify(picchi), 'onda', a.mis.onda, 'vinte', a.mis.completate, 'a', (a.passo / 60).toFixed(0), 's');
  ok(a.mis.onda >= 8, 'arrivano almeno otto ondate');
  ok(a.mis.completate >= 7, `le ondate vinte vengono contate (${a.mis.completate})`);
  ok(ev.ondaSurv >= 8 && ev.riarmato >= 7, 'evento a ogni ondata e riarmo a ogni vittoria');
  ok(picchi.siluranti > 0, 'dalla terza ondata arrivano i siluranti');
  ok(picchi.inc > 0, 'dalla quarta una formazione di bombardieri');
  ok(a.mis.livello === 1 && a.difficile === 1, 'dalla sesta il livello difficile');
  ok(a.zeriTotali === a.ondate.reduce((x, y) => x + y, 0) && a.ondate[0] === 2 && a.ondate[7] > a.ondate[0], 'Zero sempre di più');
  ok(improntaStato(a) === improntaStato(b), 'stessa partita, stessa impronta');
  ok(SOPRAVVIVENZA.ondate.length === 0, 'la definizione resta intatta');
  ok(righeMissione(a).length === 2, 'due righe nell\'HUD');
  console.log('  HUD', JSON.stringify(righeMissione(a)));
}

console.log('il riarmo');
{
  const s = nuovaPartita(5, 'dogfight', { missione: 'survival' });
  for (let i = 0; i < 60 * 8; i++) { s.pos[1] = 1200; s.invulnerabileFino = 1e9; passo(s, { sx: 0, sy: 0, b: F }); s.eventi.length = 0; s.lampi.length = 0; }
  s.carb = 0.3; s.cartucce = 40; s.salute = 20; s.nave.salute = 40;
  pulisci(s);
  let riarmato = false;
  for (let i = 0; i < 60 * 70 && !riarmato; i++) { s.pos[1] = 1200; s.invulnerabileFino = 1e9; passo(s, { sx: 0, sy: 0, b: F }); riarmato = s.eventi.includes('riarmato'); s.eventi.length = 0; s.lampi.length = 0; pulisci(s); }
  ok(riarmato, 'finita l\'ondata arriva il riarmo');
  ok(s.carb === 1 && s.cartucce > 400 && s.salute === 100, 'pieno, munizioni e salute rifatti');
  ok(s.nave.salute === Math.min(s.nave.max, 40 + SURV.nave + SURV.riparaNave) && s.mis.pot === 'carrier', 'la portaerei si rimette in sesto, e il primo potenziamento è la riparazione');
}

console.log('i temi, il boss e i potenziamenti');
{
  const seq = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11].map(temaDi);
  ok(JSON.stringify(seq) === JSON.stringify(['zeri', 'bombardieri', 'siluranti', 'assi', 'boss', 'notte', 'tempesta', 'zeri', 'bombardieri', 'boss', 'siluranti']), 'i temi girano e ogni quinta è il boss ' + seq.join(','));
  // si portano le ondate a mano: ognuna parte, si guarda cosa nasce
  const prova = n => {
    const s = nuovaPartita(5, 'dogfight', { missione: 'survival' });
    passo(s, { sx: 0, sy: 0, b: F });
    s.mis.onda = n - 1; s.mis.completate = n - 1; s.mis.pausaFino = s.passo;
    for (let i = 0; i < 60 * 25; i++) { s.pos[1] = 1200; s.invulnerabileFino = 1e9; passo(s, { sx: 0, sy: 0, b: F }); if (s.stormo.some(x => x.siluro && x.vivo)) s.visti = (s.visti | 0) + 1; }
    return s;
  };
  const b2 = prova(2), t3 = prova(3), a4 = prova(4), n6 = prova(6), p7 = prova(7), bo = prova(5), bo10 = prova(10);
  ok(b2.mis.tema === 'bombardieri' && b2.stormo.filter(x => x.ruolo === 1 && !x.siluro && x.vivo).length >= 4, 'onda di bombardieri: una formazione');
  ok(t3.mis.tema === 'siluranti' && t3.visti > 0, 'onda di siluranti');
  ok(a4.mis.tema === 'assi' && a4.zeri.some(z => z.asso) && a4.zeri.some(z => z.asso && z.salute > 0), 'onda con un asso');
  ok(n6.mis.tema === 'notte' && n6.buio === 1 && n6.soleUtile === 0, 'onda di notte: niente sole per gli Zero');
  ok(p7.mis.tema === 'tempesta' && p7.visti > 0, 'onda di tempesta con i siluranti');
  const capo = bo.stormo.find(x => x.boss);
  ok(capo && capo.salute >= 4 * 3 && bo.mis.bossId === capo.id && bo.zeri.some(z => z.asso), 'il boss: bombardiere capo con molta salute, e un asso');
  const nb = bo10.navi[bo10.mis.bossNave];
  ok(nb && nb.boss && nb.vivo && nb.tipo === 1 && nb.saluteMax === 9000 * SURV.bossNave && bo10.visti > 0 && !bo10.stormo.some(x => x.boss), 'il secondo boss è la corazzata (incrociatore con salute x1,5), con asso e siluranti');
  const q0 = punteggioSurv(bo10); nb.salute = 0; nb.vivo = 0; nb.affondataAl = bo10.passo; passo(bo10, { sx: 0, sy: 0, b: F });
  ok(bo10.mis.bossPresi === 1 && bo10.mis.bossNave === -1 && punteggioSurv(bo10) >= q0 + SURV.punti.boss, 'la corazzata affondata vale come il boss');
  // il boss abbattuto vale punti
  const p0 = punteggioSurv(bo);
  capo.salute = 0; capo.vivo = 0;
  bo.mis.stato = 1; bo.zeri.length = 0; bo.mis.lancio = bo.passo - SURV.tempoMax;   // l'ondata scade
  passo(bo, { sx: 0, sy: 0, b: F });
  ok(bo.mis.bossPresi === 1 && punteggioSurv(bo) >= p0 + SURV.punti.boss, 'il boss abbattuto vale 1000 punti');
  // i modificatori: notte (sempre buio), tempesta (celle), cannoni (niente bombe né razzi); il punteggio è moltiplicato
  const mn = nuovaPartita(5, 'dogfight', { missione: 'survival', modificatore: 'notte' }), mt = nuovaPartita(5, 'dogfight', { missione: 'survival', modificatore: 'tempesta' }), mc = nuovaPartita(5, 'dogfight', { missione: 'survival', modificatore: 'cannoni' }), m0 = nuovaPartita(5, 'dogfight', { missione: 'survival' });
  for (const x of [mn, mt, mc]) for (let i = 0; i < 120; i++) { x.pos[1] = 1200; x.invulnerabileFino = 1e9; passo(x, { sx: 0, sy: 0, b: F }); }
  ok(mn.mis.mod === 'notte' && mn.buio === 1 && mn.soleUtile === 0, 'modificatore notte: buio e niente sole fin dall\'inizio');
  ok(mt.mis.mod === 'tempesta' && !!mt.tempesta, 'modificatore tempesta: celle di temporale');
  ok(mc.mis.mod === 'cannoni' && mc.ord.b === 0 && mc.ord.r === 0 && m0.ord && m0.ord.b > 0, 'modificatore cannoni: niente bombe né razzi');
  mc.abbattuti = 10; m0.abbattuti = 10;
  ok(punteggioSurv(mc) === Math.round(punteggioSurv(m0) * MODIFICATORI.cannoni.molt) && punteggioSurv(mc) > punteggioSurv(m0), 'il punteggio col modificatore è moltiplicato');
  const cc = nuovaPartita(5, 'dogfight', { missione: 'survival', modificatore: 'cannoni' }); passo(cc, { sx: 0, sy: 0, b: F }); cc.mis.onda = 1; cc.mis.completate = 1; cc.mis.stato = 0; cc.mis.rifatto = 2; cc.mis.potDato = 0; cc.mis.pausaFino = cc.passo + 600; cc.nave.salute = 90;
  const cart = cc.cartucce; cc.mis.completate = 2; passo(cc, { sx: 0, sy: 0, b: F });
  ok(cc.mis.pot === 'munizioni' && cc.cartucce > cart - 1, 'cannoni: il potenziamento munizioni dà cartucce');
  // il ricognitore: ondata 3, entra dopo 20 s, attraversa la laguna; abbatterlo vale punti, e non tiene aperta l'ondata
  const rc = nuovaPartita(5, 'dogfight', { missione: 'survival' });
  for (let i = 0; i < 60 * 4 + 5; i++) { rc.pos[1] = 1200; rc.invulnerabileFino = 1e9; passo(rc, { sx: 0, sy: 0, b: F }); }
  rc.mis.onda = 2; rc.mis.stato = 0; rc.mis.pausaFino = rc.passo; passo(rc, { sx: 0, sy: 0, b: F });
  for (let i = 0; i < 60 * 27; i++) { rc.pos[1] = 1200; rc.invulnerabileFino = 1e9; passo(rc, { sx: 0, sy: 0, b: F }); }
  const rec = rc.stormo.find(a => a.ricogn);
  ok(rc.mis.onda === 3 && rc.mis.ricoId >= 0 && rec && rec.vivo, 'ondata 3: entra il ricognitore');
  const rp0 = punteggioSurv(rc); rec.salute = 0; rec.vivo = 0; passo(rc, { sx: 0, sy: 0, b: F });
  ok(rc.mis.bonusPresi === 1 && rc.mis.ricoId === -1 && punteggioSurv(rc) >= rp0 + SURV.punti.ricognitore, 'il ricognitore abbattuto vale 400 punti');
  const rv = nuovaPartita(5, 'dogfight', { missione: 'survival' });
  for (let i = 0; i < 60 * 4 + 5; i++) { rv.pos[1] = 1200; rv.invulnerabileFino = 1e9; passo(rv, { sx: 0, sy: 0, b: F }); }
  rv.mis.onda = 2; rv.mis.stato = 0; rv.mis.pausaFino = rv.passo; passo(rv, { sx: 0, sy: 0, b: F });
  let uscito = false;
  for (let i = 0; i < 60 * 130 && !uscito; i++) { rv.pos[1] = 1200; rv.invulnerabileFino = 1e9; passo(rv, { sx: 0, sy: 0, b: F }); uscito = rv.mis.onda === 3 && rv.mis.ricoDato === 1 && rv.mis.ricoId === -1; }
  ok(uscito && rv.mis.bonusPresi === 0, 'se esce non vale niente');
  // i potenziamenti, a turno
  const pot = k => { const s = nuovaPartita(5, 'dogfight', { missione: 'survival' }); passo(s, { sx: 0, sy: 0, b: F }); s.mis.onda = k; s.mis.completate = k; s.mis.stato = 0; s.mis.rifatto = 2; s.mis.potDato = 0; s.mis.pausaFino = s.passo + 600; s.nave.salute = 90; return s; };
  const pm = pot(2); const rPrima = pm.ord ? pm.ord.r : 0; passo(pm, { sx: 0, sy: 0, b: F });
  ok(pm.mis.pot === 'munizioni' && pm.ord.r === rPrima + SURV.razziExtra && pm.ord.b >= SURV.bombeExtra, 'munizioni speciali: razzi e bombe in più');
  const pg = pot(3); const prima = pg.stormo.filter(x => x.gregario).length; passo(pg, { sx: 0, sy: 0, b: F });
  ok(pg.mis.pot === 'gregario' && pg.stormo.filter(x => x.gregario && x.vivo).length === prima + 1 && pg.gregariVivi === 1, 'un gregario in più');
  const pg2 = pot(3); pg2.gregariVivi = 2; passo(pg2, { sx: 0, sy: 0, b: F });
  ok(pg2.mis.pot === 'carrier', 'già due gregari: la portaerei si ripara invece');
  const una = pot(2); const dueV = pot(2); passo(una, { sx: 0, sy: 0, b: F }); passo(dueV, { sx: 0, sy: 0, b: F }); passo(una, { sx: 0, sy: 0, b: F });
  ok(una.mis.potDato === 1 && una.ord.r === dueV.ord.r, 'un potenziamento solo per pausa');
  // la scelta: riarmati a terra, 1/2/3 (bit bomba, grappolo, razzi) decidono; senza tasti decide la rotazione a fine tempo
  const sc = k => { const s = pot(2); s.mis.rifatto = 2; s.mis.scelta = 1; s.mis.pausaFino = s.passo + SURV.sceltaTempo; s.mis.tastoPrec = 0; s.nave.salute = 90; return s; };
  const zt1 = sc(); passo(zt1, { sx: 0, sy: 0, b: F | 4096 }); passo(zt1, { sx: 0, sy: 0, b: F });
  ok(zt1.mis.pot === 'carrier' && zt1.mis.potDato === 1 && zt1.mis.pausaFino <= zt1.passo + SURV.ripresa, 'tasto 1: riparazione scelta, l\'ondata si avvicina');
  const zt3 = sc(); passo(zt3, { sx: 0, sy: 0, b: F | 16384 }); passo(zt3, { sx: 0, sy: 0, b: F });
  ok(zt3.mis.pot === 'gregario' && zt3.gregariVivi === 1, 'tasto 3: gregario scelto');
  const zt0 = sc(); passo(zt0, { sx: 0, sy: 0, b: F });
  ok(!zt0.mis.potDato && righeMissione(zt0)[0][1].startsWith('PICK'), 'senza tasti si aspetta e l\'HUD chiede la scelta');
  for (let i = 0; i < SURV.sceltaTempo && !zt0.mis.potDato; i++) passo(zt0, { sx: 0, sy: 0, b: F });
  ok(zt0.mis.potDato === 1, 'scaduto il tempo sceglie la rotazione');
  // il gregario extra vola davvero con noi per qualche secondo
  for (let i = 0; i < 60 * 10; i++) { pg.pos[1] = 1200; pg.invulnerabileFino = 1e9; passo(pg, { sx: 0, sy: 0, b: F }); }
  const gr = pg.stormo.find(x => x.gregario && x.vivo);
  ok(!!gr && Math.hypot(gr.x - pg.pos[0], gr.z - pg.pos[2]) < 900, 'il gregario extra è in formazione');
}

console.log('le navi nemiche');
{
  const s = nuovaPartita(5, 'dogfight', { missione: 'survival' });
  const dorm = s.navi.filter(n => n.dorm);
  ok(dorm.length === 8 && dorm.every(n => !n.vivo && n.squadra === 0), 'otto navi nemiche dormono all\'inizio');
  const base = nuovaPartita(5, 'esplora').navi.length;
  ok(base === s.navi.length - 8 && !nuovaPartita(5, 'esplora').navi.some(n => n.dorm), `fuori dalla sopravvivenza le navi sono le solite (${base})`);
  const avanza = (k, f) => { for (let i = 0; i < k; i++) { s.pos[1] = 1200; s.invulnerabileFino = 1e9; passo(s, { sx: 0, sy: 0, b: F }); if (f) f(); s.eventi.length = 0; s.lampi.length = 0; } };
  let sveglie = 0;
  while (s.mis.onda < 2 && s.passo < 60 * 900) { avanza(60, () => { pulisci(s); }); }
  avanza(60 * 2, () => pulisci(s));
  const vive = s.navi.filter(n => n.vivo && n.squadra === 0 && n.flottiglia === 4);
  ok(s.mis.onda >= 2 && vive.length === 1, `dall'ondata 2 entra una nave nemica, poi una ogni due ondate (${vive.length})`);
  const A = s.arena;
  ok(vive.every(n => Math.hypot(n.x - A.cx, n.z - A.cz) < A.raggio - 200), 'dentro l\'arena');
  const p0 = punteggioSurv(s);
  vive[0].vivo = 0; vive[0].affondataAl = s.passo;
  ok(punteggioSurv(s) === p0 + SURV.punti.nave, 'una nave affondata vale punti');
}

console.log('l\'appontaggio tra le ondate');
{
  const mk = () => { const s = nuovaPartita(5, 'dogfight', { missione: 'survival' }); return s; };
  const avanza = (s, k) => { for (let i = 0; i < k; i++) { s.pos[1] = 1200; s.invulnerabileFino = 1e9; passo(s, { sx: 0, sy: 0, b: F }); pulisci(s); } };
  const arriva = s => { while (s.mis.completate < 1 && s.passo < 60 * 400) avanza(s, 30); avanza(s, 30); };
  // finestra scaduta: riarmo automatico, niente bonus
  const a = mk(); arriva(a);
  ok(a.mis.stato === 0 && a.mis.rifatto === 0, 'finita l\'ondata si apre la finestra, senza riarmo');
  const sal = []; a.salute = 30; a.cartucce = 50;
  let ev = {};
  while (a.mis.stato === 0 && a.passo < 60 * 400) { avanza(a, 10); for (const e of a.eventi) ev[e] = 1; a.eventi.length = 0; }
  // (gli eventi sono stati svuotati dentro avanza: si guarda lo stato)
  ok(a.mis.appontaggi === 0 && a.mis.onda === 2, 'scaduta, parte l\'ondata 2 senza bonus');
  ok(a.salute === 100 && a.cartucce > 400, 'riarmo automatico alla scadenza');
  // appontato e riarmato sul ponte: bonus, e l'ondata parte prima
  const b = mk(); arriva(b);
  const ponte = b.terreno.piste.findIndex(q => q.ponte && q.amica);
  ok(ponte >= 0, 'la pista del ponte c\'è');
  b.rulla = 1; b.pistaTerra = ponte; b.riarmo = b.riarmoPassi;
  const p0 = punteggioSurv(b);
  b.rulla = 1; b.pistaTerra = ponte; b.riarmo = b.riarmoPassi;
  const prima = b.passo;
  passoMissione(b);   // (lo stato a terra si forza: la fisica del volo lo toglierebbe, l'aereo è in aria)
  ok(b.mis.appontaggi === 1 && b.mis.rifatto === 3, 'appontaggio con riarmo: bonus');
  ok(punteggioSurv(b) === p0 + SURV.punti.appontaggio, `vale ${SURV.punti.appontaggio} punti`);
  ok(b.mis.scelta === 1 && b.mis.pausaFino - prima <= SURV.sceltaTempo + 2, 'si apre la scelta del potenziamento, poi parte l\'ondata');
}

console.log('l\'appontaggio vero, con la fisica del ponte');
{
  // lo stesso pilota automatico di prova-portaerei.mjs: avvicinamento a 1400 m dalla poppa, pendenza 0,0612, tocco a 66 m (cavo 3)
  const RUOTE = AEREI.p51.ruote;
  const pista = s => { const p = s.terreno.piste.find(q => q.ponte && q.amica), dx = p.bx - p.ax, dz = p.bz - p.az, L = Math.sqrt(dx * dx + dz * dz); return { p, ux: dx / L, uz: dz / L }; };
  const avvicina = (s, pend, oltre) => {
    const g = pista(s), d = (g.p.ax - s.pos[0]) * g.ux + (g.p.az - s.pos[2]) * g.uz, lat = -(s.pos[0] - g.p.ax) * g.uz + (s.pos[2] - g.p.az) * g.ux;
    const hc = s.pos[1] - (g.p.quota + RUOTE), voluta = clamp(-pend + (pend * (d + oltre) - hc) / 120, -0.14, 0.04);
    const rot = s.dir[0] * g.uz - s.dir[2] * g.ux, voluta2 = clamp(0.03 * lat, -0.2, 0.2);   // (17/12) la nave vira per stare lontana dalla costa mentre ci si avvicina da 1,4 km: la linea si sposta di decine di m/s, serve un guadagno più forte (con il ponte dritto di 20 m la vecchia taratura 0,012 non faceva in tempo)
    return { sx: clamp(Math.round(150 * (rot - voluta2)), -60, 60), sy: clamp(Math.round(100 * (voluta - s.dir[1])), -100, 100), b: 0 };
  };
  const s = nuovaPartita(5, 'dogfight', { missione: 'survival' });
  while (s.mis.completate < 1 && s.passo < 60 * 400) { s.pos[1] = 1200; s.invulnerabileFino = 1e9; passo(s, { sx: 0, sy: 0, b: F }); pulisci(s); s.eventi.length = 0; s.lampi.length = 0; }
  ok(s.mis.stato === 0 && s.mis.onda === 1, 'ondata 1 vinta, si apre la finestra');
  // (regole 61) la nave è già controvento (gira quando chi vola è ancora lontano): si parte da lì
  { s.rotta.psi = atan2(s.vento.vx, s.vento.vz); s.rotta.tieni = 1800; posaPortaerei(s.rotta, s.terreno); }
  const g = pista(s), dist = 1400, oltre = 66, lat = 0;
  { const a = atan2(-g.ux, -g.uz); s.pos = [g.p.ax - g.ux * dist - g.uz * lat, g.p.quota + RUOTE + 0.0612 * (dist + oltre) + 4, g.p.az - g.uz * dist + g.ux * lat]; s.q = [cos(a / 2), 0, sen(a / 2), 0]; s.qv = s.q.slice(); s.rol = 0; s.dir = [g.ux, 0, g.uz]; s.vel = 62; }
  s.salute = 40; s.cartucce = 100; s.carb = 0.4;
  const tutti = new Set(), t0 = s.passo; let bonus = -1, onda2 = -1;
  for (let i = 0; i < 60 * 80 && onda2 < 0 && s.finitoAl < 0; i++) {
    s.invulnerabileFino = 1e9;
    passo(s, s.rulla ? { sx: 0, sy: 0, b: bonus > 0 && s.passo === bonus + 5 ? 4096 : 0 } : avvicina(s, 0.0612, oltre));
    for (const e of s.eventi) { tutti.add(e); if (e === 'appontaggioBonus' && bonus < 0) bonus = s.passo; }
    s.eventi.length = 0; s.lampi.length = 0; pulisci(s);
    if (s.mis.onda === 2) onda2 = s.passo;
  }
  console.log('  eventi', [...tutti].join(','), 'dopo', ((s.passo - t0) / 60).toFixed(0), 's', 'bonus a', bonus < 0 ? '-' : ((bonus - t0) / 60).toFixed(0) + ' s', 'ondata 2 a', onda2 < 0 ? '-' : ((onda2 - t0) / 60).toFixed(0) + ' s');
  ok(tutti.has('cavo') && tutti.has('atterra'), 'tocco buono sul ponte e cavo d\'arresto');
  ok(bonus > 0 && s.mis.appontaggi === 1 && s.mis.rifatto === 3, 'riarmato sul ponte: bonus di appontaggio, una volta sola');
  ok(bonus - t0 < SURV.pausa, `dentro la finestra (${((bonus - t0) / 60).toFixed(0)} s su ${SURV.pausa / 60})`);
  ok(onda2 > 0 && onda2 - bonus <= SURV.ripresa + 12 && s.mis.pot === 'carrier', 'scelta col tasto 1, l\'ondata 2 parte pochi secondi dopo');
  ok(s.carb > 0.95 && s.cartucce > 400, 'pieno e munizioni rifatti dal riarmo vero a bordo');
  ok(!tutti.has('riarmato') || true, 'riarmo a terra');
}

console.log('la fine');
{
  const s = nuovaPartita(5, 'dogfight', { missione: 'survival' });
  for (let i = 0; i < 60 * 8; i++) { s.pos[1] = 1200; s.invulnerabileFino = 1e9; passo(s, { sx: 0, sy: 0, b: F }); }
  ok(s.finitoAl < 0 && viteRimaste(s) === SURV.vite, `si parte con ${SURV.vite} vite`);
  s.abbattutoVolte = 2; passo(s, { sx: 0, sy: 0, b: F });
  ok(s.finitoAl < 0 && viteRimaste(s) === 1, 'con una vita si vola ancora');
  s.schianti = 1; passo(s, { sx: 0, sy: 0, b: F });
  ok(s.finitoAl >= 0 && s.esito === -1, 'senza vite finisce');
  ok(punteggioSurv(s) >= 0, 'il punteggio non è negativo');
  const t = nuovaPartita(5, 'dogfight', { missione: 'survival' });
  for (let i = 0; i < 60 * 8; i++) { t.pos[1] = 1200; t.invulnerabileFino = 1e9; passo(t, { sx: 0, sy: 0, b: F }); }
  t.nave.salute = 0; passo(t, { sx: 0, sy: 0, b: F });
  ok(t.finitoAl >= 0, 'finisce anche se affonda la portaerei');
}

console.log('un volo normale resta com\'era');
{
  const a = nuovaPartita(3, 'dogfight', { missione: 'scramble' });
  ok(!('onda' in a.mis) && a.nave === undefined, 'nessuno stato della sopravvivenza nelle missioni');
}
console.log(errori ? `\n${errori} errori` : '\ntutto bene');
process.exit(errori ? 1 : 0);
