// Prova della portaerei americana (regole 36), senza browser:
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-portaerei.mjs
// Un pilota automatico a copione fa avvicinamenti al ponte angolato (pista 4): il carrello esce da solo, il segnalatore (LSO) parla,
// il tocco sul ponte, il cavo d'arresto ferma l'aereo in pochi metri, il riarmo dopo 5 s, la catapulta e il decollo dalla prua, il
// bolter (tocco oltre l'ultimo cavo: si riparte), lo schianto contro la poppa troppo bassi, e lo stesso volo due volte, stessa impronta.
// Esce con codice 1 se un controllo fallisce.
import { nuovaPartita, passo, improntaStato, TASTO } from '../src/sim/volo.js';
import { PISTA, gancioGiu } from '../src/sim/pista.js';
import { quotaSuolo, PORTAEREI, quotaPonte, velVerticalePonte, naveInMondo, posaPortaerei, semeTeatro, naveIniziale, avanzaNave, ventoDi } from '../src/sim/mondo.js';
import { LEZIONE } from '../src/sim/scuola.js';
import { AEREI } from '../src/sim/aerei-dati.js';
import { atan2, cos, sen, clamp } from '../src/sim/numeri.js';

// (regole 132) la nave ora si tiene lontana dalla costa: dalla partenza di Midway ha Sand Island a ovest, a 800 m. Le prove di appontaggio partono
// da mare aperto a nord, così la rotta della nave non dipende dalla costa (la costa ha la sua prova, la 10)
const nuovaAperta = (...a) => { const s = nuovaPartita(...a); s.rotta.x = -1900; s.rotta.z = -3400; posaPortaerei(s.rotta, s.terreno); return s; };
let RUOTE = AEREI.p51.ruote;   // cambia solo nella prova del B-25 (sotto)
let errori = 0;
const ok = (cond, msg) => { if (!cond) { console.error('  MALE: ' + msg); errori++; } else console.log('  ok: ' + msg); };
const pista = s => { const p = s.terreno.piste[4], dx = p.bx - p.ax, dz = p.bz - p.az, L = Math.sqrt(dx * dx + dz * dz); return { p, L, ux: dx / L, uz: dz / L }; };
function metti(s, x, y, z, ux, uz, vel) {
  const a = atan2(-ux, -uz);
  s.pos = [x, y, z]; s.q = [cos(a / 2), 0, sen(a / 2), 0]; s.qv = s.q.slice(); s.rol = 0; s.dir = [ux, 0, uz]; s.vel = vel; s.invulnerabileFino = 1e9;
}
const vai = (s, cmd) => { s.eventi.length = 0; passo(s, cmd); return s.eventi.slice(); };
let _prec = null;   // (quota del ponte al punto di tocco al passo prima: per la velocità con cui si muove)
// avvicinamento: pendenza tan verso un punto di tocco `oltre` metri dopo il bordo di poppa, quota rispetto al PONTE
function avvicina(s, g0, pend, oltre) {
  const g = pista(s);   // (regole 38) la nave gira: la pista si rilegge a ogni passo
  const d = (g.p.ax - s.pos[0]) * g.ux + (g.p.az - s.pos[2]) * g.uz;
  const lat = -(s.pos[0] - g.p.ax) * g.uz + (s.pos[2] - g.p.az) * g.ux;
  // (regole 130) il pilota mira al punto di tocco, e col mare mosso il ponte lì sale e scende: si mira a dove sarà fra poco (la velocità
  // con cui si muove adesso per i secondi che mancano, al massimo 2,5), come fa chi guarda la palla
  const Zt = PORTAEREI.pista.a[1] + (PORTAEREI.pista.b[1] - PORTAEREI.pista.a[1]) / g.L * oltre;
  const Xt = PORTAEREI.pista.a[0] + (PORTAEREI.pista.b[0] - PORTAEREI.pista.a[0]) / g.L * oltre;   // (regole 131) il ponte ha anche il rollio
  const qp = quotaPonte(Zt, Xt), vPonte = _prec && s.passo > _prec[0] ? (qp - _prec[1]) / ((s.passo - _prec[0]) / 60) : 0;
  _prec = [s.passo, qp];
  const hc = s.pos[1] - (qp + vPonte * Math.min(2.5, Math.max(0, (d + oltre) / s.vel)) + RUOTE);
  // sul ponte non si richiama: si tiene la linea fino al tocco (a 60 m/s sono 3,7 m/s di discesa, sotto i 6 dei tocchi duri)
  // passato il punto di mira non si insegue più il ponte (col mare che scende il pilota non lo bucherebbe di nuovo): si tiene la discesa dell'avvicinamento
  const voluta = d + oltre < 0 ? -pend : clamp(-pend + (pend * (d + oltre) - hc) / 120, -0.14, 0.04);
  // rotta voluta: verso la linea (lat positivo = a sinistra: serve rotta positiva), poi lo stick segue l'errore di rotta
  const rot = (s.dir[0] * g.uz - s.dir[2] * g.ux), voluta2 = clamp(0.012 * lat, -0.12, 0.12);
  return { sx: clamp(Math.round(150 * (rot - voluta2)), -60, 60), sy: clamp(Math.round(100 * (voluta - s.dir[1])), -100, 100), b: 0 };
}
function parti(dist, lat, oltre, aereo, vel = 62, vento = null, faseMare = 0) {
  const s = aereo ? nuovaAperta(1, 'esplora', { aereo }) : nuovaAperta(1), g = pista(s);
  if (vento) s.vento = vento;   // (regole 130) un mare mosso scelto: il vento fa il mare
  _prec = null; s.rotta.t = faseMare;         // e il punto dell'onda in cui arriva l'aereo (secondi dall'inizio della rotta; periodo 8,5 s)
  metti(s, g.p.ax - g.ux * dist - g.uz * lat, g.p.quota + RUOTE + 0.0612 * (dist + oltre) + 4, g.p.az - g.uz * dist + g.ux * lat, g.ux, g.uz, vel);
  s.salute = 40; s.guastoDeciso = 1;   // (regole 131) i guasti da danno si provano a parte (sezione 9)
  return { s, g };
}

console.log('1. il ponte è solido e la pista angolata sta sul ponte');
{
  const s = nuovaAperta(1), g = pista(s), m = s.terreno;
  const cx = (g.p.ax + g.p.bx) / 2, cz = (g.p.az + g.p.bz) / 2;
  ok(Math.abs(quotaSuolo(m, cx, cz) - PORTAEREI.quota) < 0.01, `a metà pista il suolo è a ${PORTAEREI.quota} m`);
  ok(quotaSuolo(m, PORTAEREI.x - 300, PORTAEREI.z) < 0, 'fuori dalla nave è mare');
  ok(s.terreno.piste.length === 5 && g.p.ponte === 1 && g.p.amica, 'cinque piste, la quinta è il ponte e è amica');
  ok(g.L > 170 && g.L < 260, `la pista è lunga ${g.L.toFixed(0)} m`);
  // (regole 38) la nave naviga: dopo 60 s è più in là, di circa 9 m/s, e la pista del ponte l'ha seguita
  const x0 = PORTAEREI.x, z0 = PORTAEREI.z, a0 = [g.p.ax, g.p.az];
  for (let i = 0; i < 3600; i++) passo(s, { sx: 0, sy: 0, b: 0 });
  const dn = Math.hypot(PORTAEREI.x - x0, PORTAEREI.z - z0), dp = Math.hypot(g.p.ax - a0[0], g.p.az - a0[1]);
  ok(dn > 450 && dn < 560, `la nave dopo 60 s ha fatto ${dn.toFixed(0)} m`);
  ok(Math.abs(dn - dp) < 130, 'la pista del ponte segue la nave');
}

function appontaggio(nome, oltre, opzioni = {}) {
  console.log(`2. appontaggio (${nome}), punto di tocco a ${oltre} m dal bordo`);
  const { s, g } = parti(1400, opzioni.lat || 0, oltre, opzioni.aereo, opzioni.vel, opzioni.vento, opzioni.faseMare);
  if (opzioni.guasto) { s.guasto = opzioni.guasto; if (opzioni.guasto === 2) s.carrello = 0; }
  let saluteBarr = -1;
  const tutti = []; let toccato = -1, cavoPasso = -1, fermo = -1, xCavo = 0, vCavo = 0, gAvv = null, gTocco = null;
  for (let i = 0; i < 4500; i++) {
    // dopo un tocco il pilota che è tornato in aria (bolter, tocco senza gancio) riattacca: sale, non continua la discesa dell'avvicinamento
    // (col vento sul ponte il B-25 si stacca dopo 80 passi, e senza questo il copione lo portava in mare: schianto del test, non dell'aereo)
    const c = s.rulla ? { sx: 0, sy: 0, b: opzioni.turbo && s.vel > 5 ? TASTO.TURBO : 0 } : toccato >= 0 && opzioni.turbo ? { sx: 0, sy: 30, b: TASTO.TURBO } : avvicina(s, g, 0.0612, oltre);
    const ev = vai(s, c); for (const e of ev) tutti.push(e);
    if (ev.includes('lsoVista') && gAvv === null) gAvv = gancioGiu(s);   // (regole 118) il gancio scende sulla linea del ponte
    if (ev.includes('barricata')) saluteBarr = s.salute;
    if (ev.includes('atterra') || ev.includes('atterraggioDuro')) { toccato = i; gTocco = gancioGiu(s); }
    if (ev.includes('cavo')) { cavoPasso = i; { const h = pista(s); xCavo = (s.pos[0] - h.p.ax) * h.ux + (s.pos[2] - h.p.az) * h.uz; } vCavo = s.vel; }
    if (s.rulla && s.vel === 0 && fermo < 0) fermo = i;
    if (ev.includes('schianto') || ev.includes('riarmato') || (opzioni.fermaA && toccato >= 0 && i - toccato > opzioni.fermaA)) break;
  }
  return { s, g, tutti, toccato, cavoPasso, fermo, xCavo, vCavo, gAvv, gTocco, saluteBarr };
}

{
  const r = appontaggio('al cavo 3', 66);
  const { s, tutti } = r, g = pista(s);
  ok(tutti.includes('carrello'), 'il carrello esce da solo sulla linea del ponte');
  ok(tutti.includes('lsoVista'), 'il segnalatore dice «Roger ball» alla prima vista');
  ok(tutti.includes('lsoTaglia'), 'il segnalatore dice «Cut» sul bordo di poppa');
  ok(r.toccato >= 0 && !tutti.includes('schianto'), `tocco sul ponte senza schianto (eventi: ${[...new Set(tutti)].join(' ')})`);
  ok(tutti.includes('cavo'), 'il gancio prende un cavo');
  ok(r.gAvv === true && r.gTocco === true && gancioGiu(s) === true, 'il gancio d\'arresto è giù sull\'avvicinamento, al tocco e fermo sul ponte (regole 118)');
  const sul = (s.pos[0] - g.p.ax) * g.ux + (s.pos[2] - g.p.az) * g.uz;
  ok(s.rulla === 1 && s.vel < 1, `l'aereo si ferma sul ponte (vel ${s.vel.toFixed(1)})`);
  ok(r.vCavo > 35, `il cavo lo prende a ${r.vCavo.toFixed(0)} m/s`);
  ok(sul < g.L - 20 && sul > 20, `fermo a ${sul.toFixed(0)} m dal bordo, la pista è lunga ${g.L.toFixed(0)} m`);
  ok(tutti.includes('riarmato'), 'dopo 5 s fermo sul ponte: riarmato e col pieno');
  ok(s.atterraggi === 1 && s.atterraggiNemici === 0, 'conta come atterraggio sulla pista nostra');
  // la catapulta e il decollo dalla prua
  const ev2 = [];
  let staccato = false, vmax = 0, cata = false, gancioSu = true;
  for (let i = 0; i < 1200 && !s.schianti; i++) {
    const ev = vai(s, { sx: 0, sy: s.vel >= PISTA.velStacco ? 60 : 0, b: TASTO.TURBO }); for (const e of ev) ev2.push(e);
    vmax = Math.max(vmax, s.vel);
    if (ev.includes('catapulta')) cata = true;
    if ((s.cata || (!s.rulla && s.dir[1] > 0.15)) && gancioGiu(s)) gancioSu = false;   // dalla catapulta in poi, in salita, il gancio è su
    if (ev.includes('decollo')) staccato = true;
    if (!s.rulla && s.pos[1] - quotaSuolo(s.terreno, s.pos[0], s.pos[2]) > 30) break;
  }
  { const o = ev2.filter(e => /^cata[123]$|^catapulta$/.test(e)).join(' '); ok(o === 'cata3 cata2 cata1 catapulta', 'conto alla rovescia dell\'ufficiale di lancio prima del via (' + o + ')'); }   // (regole 133)
  ok(cata, 'la catapulta lancia da fermi');
  ok(cata && gancioSu, 'il gancio è su appena parte la catapulta e in salita (regole 118)');
  ok(staccato && !s.rulla, `decollo dal ponte (vel max ${vmax.toFixed(0)} m/s)`);
  ok(s.pos[1] > 20 && s.vel > 40 && !ev2.includes('schianto'), `vola via dalla prua, quota ${s.pos[1].toFixed(0)} m, ${s.vel.toFixed(0)} m/s, senza schianto`);
}
{
  const r = appontaggio('lungo, oltre i cavi', 135, { turbo: true, fermaA: 400 });
  console.log('   eventi:', [...new Set(r.tutti)].join(' '));
  ok(r.tutti.includes('bolter'), 'tocco oltre l\'ultimo cavo: bolter');
  ok(!r.tutti.includes('cavo'), 'nessun cavo preso');
}
{
  // (18/12) il B-25 non ha il gancio d'arresto (20,6 m d'ala non stanno tra l'isola e il bordo del ponte): sul ponte non prende il cavo (tocca e riparte) e il gancio non si disegna
  console.log('2b. il B-25 sul ponte: niente gancio, niente cavo');
  const R0 = RUOTE; RUOTE = AEREI.b25.ruote;
  const r = appontaggio('B-25, dove il cavo 3 prenderebbe un caccia', 66, { aereo: 'b25', vel: 50, turbo: true, fermaA: 400 });   // 50 m/s: il bimotore con 62 arriva a 70 e tocca duro (l'avvicinamento è tarato sul P-51D)
  const rp = appontaggio('P-51 (controprova)', 66, { fermaA: 400 });
  RUOTE = R0;
  console.log('   eventi B-25:', [...new Set(r.tutti)].join(' '));
  ok(r.toccato >= 0 && !r.tutti.includes('schianto'), 'il B-25 tocca il ponte senza schianto');
  ok(!r.tutti.includes('cavo') && r.tutti.includes('decollo') && !r.tutti.includes('schianto'), 'senza gancio il cavo non lo prende: tocca e riparte dalla prua (nessuno schianto)');
  ok(r.gAvv === false && r.gTocco === false, 'il gancio non scende né sull\'avvicinamento né al tocco');
  ok(rp.tutti.includes('cavo') && rp.gAvv === true, 'controprova: il P-51D nello stesso avvicinamento prende il cavo e ha il gancio giù');
}
{
  console.log('3. troppo basso: contro la poppa');
  const { s, g } = parti(160, 0, 66);
  s.pos[1] = 12;   // sotto il ponte (25,5)
  const tutti = [];
  for (let i = 0; i < 1500 && !s.schianti; i++) for (const e of vai(s, avvicina(s, g, 0.0612, 66))) tutti.push(e);
  ok(s.schianti >= 1 || tutti.includes('schianto'), 'a 12 m si va a sbattere contro lo scafo (schianto)');
}
{
  console.log('4. lo stesso volo due volte dà la stessa impronta');
  const f = () => { const { s, g } = parti(1400, 0, 66); for (let i = 0; i < 1800; i++) vai(s, s.rulla ? { sx: 0, sy: 0, b: 0 } : avvicina(s, g, 0.0612, 66)); return improntaStato(s); };
  ok(f() === f(), 'impronta uguale');
}
{
  console.log('5. il vento: la nave si mette controvento, la deriva e la velocità sul ponte');
  const s = nuovaAperta(1);
  ok(s.vento && s.vento.forza === 4 && s.vento.vx === 4, `vento di partenza da ovest 4 m/s (${s.vento.vx},${s.vento.vz})`);
  // il giocatore sta vicino alla nave: dopo un po' la prua guarda il vento (da dove soffia)
  s.vento = { vx: 4.2, vz: 4.2, forza: 5.94 };   // soffia verso sudest: viene da nordovest
  s.pos[0] = PORTAEREI.x + 1500; s.pos[2] = PORTAEREI.z; s.pos[1] = 400;
  for (let i = 0; i < 60 * 150; i++) { s.pos[0] = PORTAEREI.x + 1500; s.pos[1] = 400; s.pos[2] = PORTAEREI.z; vai(s, { sx: 0, sy: 0, b: 0 }); }
  const prua = [-sen(PORTAEREI.psi), -cos(PORTAEREI.psi)];
  const contro = -(prua[0] * s.vento.vx + prua[1] * s.vento.vz) / s.vento.forza;
  ok(contro > 0.97, `la prua è controvento (coseno ${contro.toFixed(3)})`);
  // la deriva: in volo l'aereo è portato dal vento
  const t = nuovaAperta(1);
  t.vento = { vx: 0, vz: 10, forza: 10 }; metti(t, 0, 800, 0, 1, 0, 80);
  const z0 = t.pos[2]; for (let i = 0; i < 60; i++) vai(t, { sx: 0, sy: 0, b: 0 });
  ok(t.pos[2] - z0 > 7, `1 s di vento a 10 m/s sposta l'aereo di ${(t.pos[2] - z0).toFixed(1)} m`);
}
{
  console.log('6. la nave è già controvento e ferma sulla rotta quando il giocatore arriva in finale da lontano');
  const s = nuovaAperta(1); s.vento = { vx: 0, vz: -6, forza: 6 };   // dal sud: serve una virata di 90°+
  const A = [PORTAEREI.x, PORTAEREI.z]; let dMin = 1e9, errTardi = 0;
  for (let i = 0; i < 60 * 200; i++) {
    const t = i / 60, d = Math.max(1200, 9500 - 62 * t);   // arriva da est a 62 m/s da 9,5 km
    s.pos[0] = PORTAEREI.x + d; s.pos[1] = 300; s.pos[2] = PORTAEREI.z; s.invulnerabileFino = 1e9; vai(s, { sx: 0, sy: 0, b: 0 });
    const prua = [-sen(PORTAEREI.psi), -cos(PORTAEREI.psi)], c = -(prua[0] * s.vento.vx + prua[1] * s.vento.vz) / s.vento.forza;
    if (d < 4000) errTardi = Math.max(errTardi, Math.acos(Math.min(1, c)));
  }
  ok(errTardi < 0.05, `da 4 km in poi la rotta sbaglia al massimo ${(errTardi * 57.3).toFixed(1)}° dal vento`);
}
{
  // (regole 129) chi gioca per il Giappone parte e appontaggio dalla portaerei GIAPPONESE (modello nave-portaerei-1942): ponte piano largo ±16 m,
  // isola a sinistra, nessuna catapulta (corsa libera sul ponte). La scelta si fa a ogni nuova partita, dall'aereo del giocatore.
  console.log('7. il ponte giapponese: geometria, appontaggio dell\'A6M, decollo a corsa libera, poi di nuovo il ponte americano');
  const R0 = RUOTE; RUOTE = AEREI.a6m.ruote;
  const s0 = nuovaAperta(1, 'esplora', { aereo: 'a6m' }), g0 = pista(s0), cx = (g0.p.ax + g0.p.bx) / 2, cz = (g0.p.az + g0.p.bz) / 2;
  ok(PORTAEREI.scafo.semi === 16 && PORTAEREI.isola.x1 < 0 && g0.p.senzaCata === true, 'il ponte è giapponese: scafo ±16 m, isola a sinistra, niente catapulta');
  ok(Math.abs(quotaSuolo(s0.terreno, cx, cz) - PORTAEREI.quota) < 0.01 && g0.L > 230 && g0.L < 250, `a metà pista il suolo è a ${PORTAEREI.quota} m, la pista è lunga ${g0.L.toFixed(0)} m`);
  const r = appontaggio('A6M sul ponte giapponese, cavo 3', 66, { aereo: 'a6m', vel: 55 });
  const { s, tutti } = r, g = pista(s);
  console.log('   eventi:', [...new Set(tutti)].join(' '));
  ok(r.toccato >= 0 && tutti.includes('cavo') && !tutti.includes('schianto'), 'l\'A6M tocca il ponte giapponese e prende il cavo, senza schianto');
  const sul = (s.pos[0] - g.p.ax) * g.ux + (s.pos[2] - g.p.az) * g.uz;
  ok(s.rulla === 1 && s.vel < 1 && sul > 20 && sul < g.L - 20, `si ferma sul ponte a ${sul.toFixed(0)} m dal bordo (pista ${g.L.toFixed(0)} m)`);
  ok(tutti.includes('riarmato') && s.atterraggi === 1, 'dopo 5 s fermo: riarmato e conta come atterraggio sulla pista nostra');
  // il decollo: niente catapulta, il turbo basta per la corsa libera e l'aereo stacca prima della prua
  const ev2 = []; let staccato = false, cata = false;
  for (let i = 0; i < 1800 && !s.schianti; i++) {
    const ev = vai(s, { sx: 0, sy: s.vel >= PISTA.velStacco ? 60 : 0, b: TASTO.TURBO }); for (const e of ev) ev2.push(e);
    if (ev.includes('catapulta')) cata = true;
    if (ev.includes('decollo')) staccato = true;
    if (!s.rulla && s.pos[1] - quotaSuolo(s.terreno, s.pos[0], s.pos[2]) > 30) break;
  }
  ok(!cata && !s.cata, 'sul ponte giapponese la catapulta non c\'è');
  ok(!ev2.some(e => /^cata[123]$|^catapulta$/.test(e)), 'ponte giapponese: nessun conto alla rovescia (corsa libera)');   // (regole 133)
  ok(staccato && !s.rulla && !ev2.includes('schianto') && s.pos[1] > 20 && s.vel > 35, `corsa libera e decollo dalla prua: quota ${s.pos[1].toFixed(0)} m, ${s.vel.toFixed(0)} m/s, senza schianto`);
  RUOTE = R0;
  const u = nuovaAperta(1);
  ok(PORTAEREI.scafo.semi === 17 && PORTAEREI.isola.x0 > 0 && pista(u).p.senzaCata === false, 'tornando a un aereo americano il ponte è di nuovo quello americano (catapulta, isola a dritta)');
}
{
  // (regole 130) il mare mosso: il vento fa un beccheggio (±1,7° a mare 1) e un'alzata del ponte (±1,2 m, periodo 8,5 s); la quota del suolo sul ponte li segue
  console.log('8. mare mosso: il ponte beccheggia e si alza, e l\'appontaggio riesce lo stesso');
  const s = nuovaAperta(1); s.vento = { vx: 9, vz: 0, forza: 9 };
  let bmax = 0, amax = 0, rmax = 0, dMax = 0;
  for (let i = 0; i < 60 * 30; i++) {
    s.pos[0] = PORTAEREI.x + 1500; s.pos[1] = 400; s.pos[2] = PORTAEREI.z; s.invulnerabileFino = 1e9; vai(s, { sx: 0, sy: 0, b: 0 });
    bmax = Math.max(bmax, Math.abs(PORTAEREI.beccheggio)); amax = Math.max(amax, Math.abs(PORTAEREI.alza)); rmax = Math.max(rmax, Math.abs(PORTAEREI.rollio));
    // il suolo a poppa e a prua dello stesso ponte: la differenza è quella dell'inclinazione (−Z·sen(beccheggio))
    const [px, pz] = naveInMondo(0, 100), [bx, bz] = naveInMondo(0, -100);
    dMax = Math.max(dMax, Math.abs((quotaSuolo(s.terreno, px, pz) - quotaSuolo(s.terreno, bx, bz)) + 200 * Math.sin(PORTAEREI.beccheggio)));
  }
  // (regole 131) il rollio (±2,3° a mare 1, periodo 11 s) e la velocità verticale del ponte, che serve al tocco (la discesa è rispetto al ponte)
  ok(rmax > 0.025 && rmax < 0.045, `rollio massimo ${(rmax * 57.3).toFixed(2)}°`);
  {
    const X = -10, Z = 30, h0 = quotaPonte(Z, X), v = velVerticalePonte(X, Z); vai(s, { sx: 0, sy: 0, b: 0 });
    const dv = (quotaPonte(Z, X) - h0) * 60; ok(Math.abs(dv - v) < 0.05, `velocità verticale del ponte ${v.toFixed(3)} m/s (differenza di quote ${dv.toFixed(3)})`);
  }
  ok(bmax > 0.02 && bmax < 0.04, `beccheggio massimo ${(bmax * 57.3).toFixed(2)}°`);
  ok(amax > 0.8 && amax < 1.3, `alzata massima ${amax.toFixed(2)} m`);
  const p = s.terreno.piste[4]; ok(Math.abs(p.quota - quotaPonte((PORTAEREI.pista.a[1] + PORTAEREI.pista.b[1]) / 2, (PORTAEREI.pista.a[0] + PORTAEREI.pista.b[0]) / 2)) < 1e-9, 'la quota della pista segue il ponte (beccheggio, alzata e rollio)');
  ok(dMax < 0.05, `il suolo del ponte è un piano inclinato: a poppa e a prua la differenza segue il beccheggio (scarto massimo ${dMax.toFixed(3)} m)`);
  const calmo = nuovaAperta(1); calmo.vento = { vx: 0, vz: 0, forza: 0 };
  for (let i = 0; i < 600; i++) { calmo.pos[0] = PORTAEREI.x + 1500; calmo.pos[1] = 400; calmo.pos[2] = PORTAEREI.z; calmo.invulnerabileFino = 1e9; vai(calmo, { sx: 0, sy: 0, b: 0 }); }
  ok(PORTAEREI.beccheggio === 0 && PORTAEREI.alza === 0, 'senza vento il mare è piatto');
  // sei arrivi in punti diversi dell'onda (la rotta parte da 0, 1,4, 2,8 ... 7 s: il periodo è 8,5 s): tutti prendono un cavo senza schianto
  const esiti = [0, 1.4, 2.8, 4.2, 5.6, 7].map(fase => { const r = appontaggio(`mare forza 9, onda a ${fase} s`, 66, { vento: { vx: 9, vz: 0, forza: 9 }, faseMare: fase }); return [fase, r.tutti.includes('cavo'), r.tutti.includes('schianto')]; });
  ok(esiti.every(([, cavo, schianto]) => cavo && !schianto), `con mare forza 9 si prende un cavo senza schianto da ogni fase (${esiti.map(([f, c, x]) => `${f}s:${x ? 'schianto' : c ? 'cavo' : 'niente'}`).join(' ')})`);
  const f = () => { const { s: t, g } = parti(1400, 0, 66, null, 62, { vx: 9, vz: 0, forza: 9 }); for (let i = 0; i < 1800; i++) vai(t, t.rulla ? { sx: 0, sy: 0, b: 0 } : avvicina(t, g, 0.0612, 66)); return improntaStato(t); };
  ok(f() === f(), 'lo stesso volo col mare mosso, due volte: stessa impronta');
}
{
  // (regole 131) un aereo molto danneggiato può tornare con un guasto: gancio che non scende (1) o carrello bloccato su (2); sul ponte
  // si alza la barricata, una rete a PISTA.barricata metri da poppa che ferma l'aereo (gli costa un po' di salute) al posto del cavo
  console.log('9. guasti: gancio o carrello che non scendono, barricata');
  for (const guasto of [1, 2]) {
    const r = appontaggio('guasto ' + guasto, 66, { guasto });
    const ev = new Set(r.tutti);
    ok(ev.has('barricata') && !ev.has('schianto') && !ev.has('bolter'), `guasto ${guasto}: la barricata ferma l'aereo (${[...ev].filter(e => /barric|ventre|guasto|cavo|schianto|bolter/.test(e)).join(' ')})`);
    ok(r.fermo >= 0 && r.s.salute > 0, `guasto ${guasto}: l'aereo si ferma sul ponte e resta vivo`);
    ok(r.saluteBarr > 0 && r.saluteBarr < 40, `guasto ${guasto}: la rete costa salute (da 40 a ${r.saluteBarr.toFixed(0)})`);
    ok(guasto === 1 || ev.has('ventre'), guasto === 2 ? 'carrello su: si atterra sul ventre' : 'col gancio su e il carrello giù: nessun ventre');
  }
  {
    // troppo veloce (oltre PISTA.barricataVel sul ponte) la rete cede: si riparte, nessun fermo. Qui il limite scende a 20 m/s, così il
    // tocco normale (60 m/s circa) è già «troppo veloce»; poi si rimette
    const vMax = PISTA.barricataVel; PISTA.barricataVel = 20;
    const { s, g } = parti(1400, 0, 66, null, 62); s.guasto = 1; let sfonda = false, vai1 = 0;
    for (let i = 0; i < 4500; i++) {
      const ev = vai(s, s.rulla ? { sx: 0, sy: 0, b: 0 } : avvicina(s, g, 0.0612, 66));
      if (ev.includes('barricataSfondata')) sfonda = true;
      if (ev.includes('barricata')) vai1 = 1;
      if (sfonda || ev.includes('schianto')) break;
    }
    PISTA.barricataVel = vMax;
    ok(sfonda && !vai1, 'oltre la velocità massima la rete cede (barricataSfondata)');
  }
  {
    // senza guasto il cavo lavora e la barricata non c'è; la decisione del guasto da danno è deterministica e presa una volta sola
    const r = appontaggio('senza guasto', 66, {}); ok(r.tutti.includes('cavo') && !r.tutti.includes('barricata') && !r.s.guasto, 'senza guasto il cavo lavora e la barricata non c\'è');
    const f = () => { const s = nuovaAperta(1); s.salute = 30; for (let i = 0; i < 5; i++) vai(s, { sx: 0, sy: 0, b: 0 }); return [s.guasto | 0, s.guastoDeciso | 0]; };
    ok(f().join() === f().join() && f()[1] === 1, `il guasto da danno si decide una volta e allo stesso modo (guasto ${f()[0]})`);
    const sc = nuovaAperta(1, 'esplora', { scuola: Object.keys(LEZIONE)[0] }); sc.salute = 30; for (let i = 0; i < 5; i++) vai(sc, { sx: 0, sy: 0, b: 0 });
    ok(!sc.guasto && !sc.guastoDeciso, 'nella scuola non si decide nessun guasto');
    const dg = nuovaAperta(1, 'dogfight'); dg.salute = 30; for (let i = 0; i < 5; i++) vai(dg, { sx: 0, sy: 0, b: 0 });
    ok(!dg.guasto && !dg.guastoDeciso, 'nel Dogfight (niente atterraggio) non si decide nessun guasto');
    const b = nuovaAperta(1, 'esplora', { aereo: 'b25' }); b.salute = 30; for (let i = 0; i < 5; i++) vai(b, { sx: 0, sy: 0, b: 0 });
    ok(!b.guasto, 'il B-25 (senza gancio) non ha il guasto del gancio né la barricata');
  }
}
{
  console.log('10. la costa: la nave non va mai sopra terra (tutti i teatri e gli scenari, vento da lati diversi, giocatore vicino e lontano)');
  let peggio = -99, dove = '', mondi = 0;
  for (const [t, sc, semeV, vicino] of [0, 1, 2].flatMap(t => [1, 2, 3, 4].map(sc => [t, sc, 2 + sc * 5 + t, (sc + t) % 2 === 0]))) {
    const s = nuovaPartita(semeTeatro(sc, t), 'esplora'), nv = naveIniziale(), vento = ventoDi(semeV);
    const terra = (x, z) => quotaSuolo(s.terreno, x, z) > 0.1;
    for (let i = 0; i < 60 * 1500; i++) {
      avanzaNave(nv, vento, vicino ? { x: nv.x + 6000, y: 100, z: nv.z } : { x: 1e6, y: 3000, z: 1e6 }, 1 / 60, terra);
      if (i % 120 === 0) {
        posaPortaerei(nv, s.terreno);
        const pts = []; for (const Z of [-120, -60, 0, 60, 120]) for (const X of [-20, 0, 20]) pts.push(naveInMondo(X, Z));
        const sx = PORTAEREI.x; PORTAEREI.x = 1e7;   // senza lo scafo stesso, che in quotaSuolo conta come ponte
        for (const [x, z] of pts) { const q = quotaSuolo(s.terreno, x, z); if (q > peggio) { peggio = q; dove = `teatro ${t} scenario ${sc} a ${(i / 60) | 0} s`; } }
        PORTAEREI.x = sx;
      }
    }
    mondi++;
  }
  ok(peggio < 0.1, `${mondi} mondi, 25 min ciascuno: il punto più alto sotto lo scafo è ${peggio.toFixed(1)} m (${dove}); sotto 0 = mai su terra emersa. Le secche NON si contano: con fondale sotto 3 m la nave resta intrappolata (la laguna è tutta bassa, 1,8-9 m contro 8 m di pescaggio) e con la cresta a pelo d'acqua (-1,5) cambia la rotta di partenza di Midway`);
}
{
  console.log('11. il traffico attorno alla portaerei (solo grafica, «PO»): un giro unico, sul ponte con le ruote giù, senza comparse né sovrapposizioni');
  const { creaTraffico } = await import('../src/grafica/traffico-ponte.js');
  const { naveLocale } = await import('../src/sim/mondo.js');
  const ferma = () => Object.assign(PORTAEREI, { alza: 0, beccheggio: 0, rollio: 0 });   // mare calmo, salvo dove la prova dice altro
  // (la portaerei giapponese ha un'altra pista: il traffico la legge alla nascita, quindi la partita giapponese va fatta prima)
  for (const giap of [false, true]) {
    const nome = giap ? 'portaerei giapponese' : 'portaerei americana';
    const s = giap ? nuovaAperta(1, 'esplora', { aereo: 'a6m' }) : nuovaAperta(1); ferma();
    const tr = creaTraffico({ giap }); s.pos = [PORTAEREI.x + 9000, 3000, PORTAEREI.z]; s.rulla = 0;
    let prima = null, salti = 0, maxD = 0, nVisti = 0, minDist = 1e9, fuori = 0, sbaglia = 0, aglMale = 0, hMax = 0, dMax = 0, muso = 0, ruoteSu = 0, ruoteGiuAlto = 0;
    const cambi = new Map(), carr = new Map();
    const dt = 0.25;
    for (let tmp = 0; tmp < tr.giro * 3; tmp += dt) {
      const r = tr.aggiorna(s, tmp, 3), ora = new Map(r.map(a => [a.id, [a.x, a.y, a.z, a.y - PORTAEREI.quota, a.fx, a.fz]]));
      nVisti = Math.max(nVisti, r.length);
      for (let i = 0; i < r.length; i++) for (let j = i + 1; j < r.length; j++) {
        const a = r[i], b = r[j];
        if (a.y - PORTAEREI.quota < 15 && b.y - PORTAEREI.quota < 15) minDist = Math.min(minDist, Math.hypot(a.x - b.x, a.y - b.y, a.z - b.z));
      }
      for (const a of r) {
        const h = a.y - PORTAEREI.quota, [X, Z] = naveLocale(a.x, a.z);
        hMax = Math.max(hMax, h); dMax = Math.max(dMax, Math.hypot(a.x - PORTAEREI.x, a.z - PORTAEREI.z));
        if (a.suPonte && !(Math.abs(X) < 19 && Z > -122 && Z < 128) && h > PISTA.altRuote - 1) fuori++;   // a terra, sempre sopra il ponte
        if (a.suPonte && a.cv.car !== 1) ruoteSu++;                                              // sul ponte le ruote sono giù
        if (h > 250 && a.cv.car === 1) ruoteGiuAlto++;                                           // in alto (prima della finale), su
        if (!(a.cv.agl >= PISTA.altRuote)) aglMale++;
        if (carr.has(a.id) && carr.get(a.id) !== a.cv.car) cambi.set(a.id, (cambi.get(a.id) || 0) + 1);
        carr.set(a.id, a.cv.car);
        if (a.visibile === false) sbaglia++;
      }
      if (prima) for (const [id, q] of ora) {
        const o = prima.get(id); if (!o) continue;
        const d = Math.hypot(q[0] - o[0], q[1] - o[1], q[2] - o[2]);
        if (o[3] > 5 && q[3] > 5) { maxD = Math.max(maxD, d / dt); if (d / dt > 110) salti++; }
        if (o[3] < 4 && q[3] < 4 && d / dt > 80) salti++;                                      // sul ponte non si va a più di 80 m/s (la catapulta e il cavo ne fanno meno)
        muso = Math.max(muso, Math.acos(Math.max(-1, Math.min(1, o[4] * q[4] + o[5] * q[5]))));   // quanto gira il muso in un fotogramma
      }
      prima = ora;
    }
    ok(salti === 0, `${nome}: nessun salto (in volo massimo ${maxD.toFixed(0)} m/s, sul ponte sempre sotto 80)`);
    ok(nVisti === 3, `${nome}: tre aerei sul giro`);
    ok(hMax > 300 && hMax < 420 && dMax > 1800 && dMax < 5500, `${nome}: quota massima ${hMax.toFixed(0)} m, distanza massima dalla nave ${dMax.toFixed(0)} m`);
    ok(fuori === 0, `${nome}: a quota del ponte sta sempre sopra il ponte (mai sul mare o sull'isola: ${fuori} fotogrammi fuori)`);
    ok(ruoteSu === 0 && ruoteGiuAlto === 0 && aglMale === 0, `${nome}: ruote giù sul ponte (${ruoteSu} su), su in alto (${ruoteGiuAlto} giù), quota dal suolo sempre ≥ altRuote (${aglMale} male)`);
    ok([...cambi.values()].every(n => n <= 3 * 2 + 1), `${nome}: il carrello cambia al più due volte per giro (massimo ${Math.max(0, ...cambi.values())} in 3 giri)`);
    ok(minDist > 40, `${nome}: due aerei non si avvicinano mai a meno di ${minDist.toFixed(0)} m vicino al ponte (minimo 40)`);
    ok(muso < 0.6, `${nome}: il muso gira al più ${(muso * 57.3).toFixed(0)}° a fotogramma (nella virata sul posto prima della catapulta)`);
  }
  // il resto sulla portaerei americana, mare calmo
  const s0 = nuovaAperta(1); ferma();
  const tr = creaTraffico(), s = nuovaAperta(1); s.rulla = 0;
  const L = Math.hypot(PORTAEREI.pista.b[0] - PORTAEREI.pista.a[0], PORTAEREI.pista.b[1] - PORTAEREI.pista.a[1]);
  const sulCavo = (d) => naveInMondo(PORTAEREI.pista.a[0] + (PORTAEREI.pista.b[0] - PORTAEREI.pista.a[0]) * d / L, PORTAEREI.pista.a[1] + (PORTAEREI.pista.b[1] - PORTAEREI.pista.a[1]) * d / L);
  const [px, pz] = sulCavo(66);
  s.pos = [PORTAEREI.x + 9000, 3000, PORTAEREI.z];
  let tocco = null; const volava = new Map();   // il tocco: il primo fotogramma a terra di chi un attimo prima era in volo
  for (let tmp = 0; tmp < tr.giro * 2; tmp += 0.05) for (const a of tr.aggiorna(s, tmp, 3)) { if (!tocco && a.suPonte && volava.get(a.id)) tocco = [a.x, a.z, tmp]; volava.set(a.id, !a.suPonte); }
  ok(tocco && Math.hypot(tocco[0] - px, tocco[1] - pz) < 25, `chi arriva tocca vicino al cavo 3 (a ${tocco ? Math.hypot(tocco[0] - px, tocco[1] - pz).toFixed(0) : '?'} m)`);
  // dopo il cavo rulla in avanti fino all'ascensore dipinto e scende: nessuno attraversa il ponte in un punto qualsiasi
  {
    const t2 = creaTraffico(); let scesi = 0, ascensore = 0, prec = null;
    for (let tmp = 0; tmp < t2.giro * 2; tmp += 0.25) for (const a of t2.aggiorna(s, tmp, 3)) {
      const h = a.y - PORTAEREI.quota, [X, Z] = naveLocale(a.x, a.z);
      if (h < PISTA.altRuote - 1) { scesi++; if (Math.hypot(X - 7.5, Z + 27) < 2) ascensore++; }
    }
    ok(scesi > 10 && ascensore === scesi, `chi scende sotto coperta lo fa solo all'ascensore dipinto (${ascensore} di ${scesi} fotogrammi sotto il ponte)`);
  }
  // mare mosso: sul ponte l'aereo segue le onde (beccheggio, rollio, alzata) come il ponte (quotaPonte), in volo no
  {
    Object.assign(PORTAEREI, { alza: 0.8, beccheggio: 0.03, rollio: 0.02 });
    const t3 = creaTraffico(); let sulPonte = 0, peggio = 0;
    for (let tmp = 0; tmp < t3.giro; tmp += 0.25) for (const a of t3.aggiorna(s, tmp, 3)) {
      const [X, Z] = naveLocale(a.x, a.z), h = a.y - PORTAEREI.quota;
      if (a.suPonte && Math.hypot(X - 7.5, Z + 27) > 0.5) { sulPonte++;   // (all'ascensore l'aereo scende e risale: lì la quota è un'altra)
        peggio = Math.max(peggio, Math.abs(a.y - (quotaPonte(Z, X) + PISTA.altRuote))); }
    }
    ferma();
    ok(sulPonte > 30 && peggio < 0.1, `mare mosso: sul ponte (${sulPonte} fotogrammi) segue il ponte entro ${peggio.toFixed(3)} m (quotaPonte)`);
  }
  // chi gioca arriva in finale: chi era già sceso finisce, gli altri aspettano in volo (nessuna sparizione), nessuno sul ponte
  const [bx, bz] = sulCavo(-0.1 * L * 20 * (L / L));
  const tr2 = creaTraffico(), s2 = nuovaAperta(1); s2.rulla = 0; s2.pos = [PORTAEREI.x + 9000, 3000, PORTAEREI.z];
  let tmp = 0, prima = null, spariti = 0, salti = 0, aspetta = 0, vicini = 0, conta = 0;
  for (; tmp < tr2.giro; tmp += 0.25) tr2.aggiorna(s2, tmp, 3);       // un giro con il giocatore lontano
  s2.pos = [bx, PORTAEREI.quota + 60, bz];
  const t0 = tmp;
  for (; tmp < t0 + 400; tmp += 0.25) {
    const r = tr2.aggiorna(s2, tmp, 3), ora = new Map(r.map(a => [a.id, [a.x, a.y, a.z, a.y - PORTAEREI.quota]]));
    if (tmp > t0 + 100) {   // dopo che chi era già in discesa ha finito
      conta++;
      for (const a of r) if (a.y - PORTAEREI.quota < 100 && Math.hypot(a.x - PORTAEREI.x, a.z - PORTAEREI.z) < 700) vicini++;
      for (const a of r) if (a.y - PORTAEREI.quota > 250) aspetta++;
    }
    if (prima) for (const [id, q] of ora) { const o = prima.get(id); if (!o) continue; if (Math.hypot(q[0] - o[0], q[1] - o[1], q[2] - o[2]) / 0.25 > 110 && o[3] > 5 && q[3] > 5) salti++; }
    if (prima) for (const [id, o] of prima) if (o[3] > 20 && !ora.has(id)) spariti++;
    prima = ora;
  }
  ok(vicini === 0, 'con il giocatore in finale nessun aereo sul ponte né nell\'ultimo tratto');
  ok(spariti === 0 && aspetta > 0, 'chi non può scendere aspetta in volo e non sparisce mai in aria (' + spariti + ' spariti, ' + aspetta + ' rilievi in attesa)');
  ok(salti === 0, 'nell\'attesa nessun salto');
  // wave off: l'aereo in finale con il giocatore a 600 m dietro, sulla linea, non scende sul ponte: sorvola a quota e si rimette nel giro
  {
    const tr3 = creaTraffico(), s3 = nuovaAperta(1); s3.rulla = 0; s3.pos = [PORTAEREI.x + 9000, 3000, PORTAEREI.z];
    const [tx, tz] = sulCavo(66);
    let u = 0, messo = null, quotaSopra = 1e9, prima = null, salti = 0, fine = 0, ruoteGiu = true;
    for (; u < 400; u += 0.25) {
      const r = tr3.aggiorna(s3, u, 3);
      if (!messo) {
        const a = r.find(x => { const dd = Math.hypot(x.x - tx, x.z - tz), q = x.y - PORTAEREI.quota; return dd > 700 && dd < 1100 && q > 40 && q < 90 && ((tx - x.x) * x.fx + (tz - x.z) * x.fz) / dd > 0.9; });
        if (a) { const dd = Math.hypot(a.x - tx, a.z - tz), ex = (tx - a.x) / dd, ez = (tz - a.z) / dd; s3.pos = [a.x - ex * 600, a.y, a.z - ez * 600]; messo = a.id; }
      } else {
        const a = r.find(x => x.id === messo);
        if (a) {
          if (fine < 160 && Math.hypot(a.x - tx, a.z - tz) < 150) { quotaSopra = Math.min(quotaSopra, a.y - PORTAEREI.quota); if (a.cv.car !== 1) ruoteGiu = false; }
          if (prima && Math.hypot(a.x - prima[0], a.y - prima[1], a.z - prima[2]) / 0.25 > 110) salti++;
          prima = [a.x, a.y, a.z]; fine++;
        } else prima = null;
        if (fine > 60 && (!a)) break;
      }
    }
    ok(messo !== null, 'un aereo in finale trovato per la prova del wave off');
    ok(quotaSopra > 35 && salti === 0, 'wave off: sorvola il ponte a ' + quotaSopra.toFixed(0) + ' m, senza salti (' + salti + ')');
    ok(ruoteGiu, 'wave off: passa sopra il ponte con le ruote ancora giù');
  }
  // il giocatore se ne va: chi aspettava riprende a scendere e tocca
  s2.pos = [PORTAEREI.x + 9000, 3000, PORTAEREI.z];
  let tocchi = 0, q0 = null;
  for (const fine = tmp + 400; tmp < fine; tmp += 0.25) for (const a of tr2.aggiorna(s2, tmp, 3)) { const q = a.y - PORTAEREI.quota; if (Math.abs(q - PISTA.altRuote) < 0.05 && a.cv.car === 1 && Math.hypot(a.x - px, a.z - pz) < 12 && (!q0 || tmp - q0 > 20)) { tocchi++; q0 = tmp; } }
  ok(tocchi >= 2, 'liberata la zona, gli aerei in attesa scendono e toccano (' + tocchi + ' atterraggi in 400 s)');
}
{
  console.log('12. il wave off del segnalatore (LSO) anche col muso storto: fuori asse da vicino lo dice sempre');
  const prova = (lat, storto, vel) => {
    const { s, g } = parti(150, lat, 66, null, vel);
    s.carrello = 1;
    if (storto) metti(s, s.pos[0], s.pos[1], s.pos[2], g.uz, -g.ux, vel);   // muso di traverso: «dal muso quasi lungo la pista» lo escluderebbe
    const ev = new Set(); for (let i = 0; i < 20; i++) for (const e of vai(s, { sx: 0, sy: 0, b: 0 })) ev.add(e);
    return ev;
  };
  ok(prova(45, true, 20).has('lsoRiprova'), 'a 150 m dal bordo, 45 m fuori linea e col muso di traverso: «Wave off!»');
  ok(prova(45, false, 62).has('lsoRiprova'), 'a 150 m, 45 m fuori linea col muso in linea: «Wave off!» (come prima)');
  ok(!prova(0, true, 20).has('lsoRiprova'), 'sulla linea, anche col muso di traverso (a bassa velocità): nessun wave off');
}
if (errori) { console.error(`${errori} controlli falliti`); process.exit(1); }
console.log('tutto ok');
