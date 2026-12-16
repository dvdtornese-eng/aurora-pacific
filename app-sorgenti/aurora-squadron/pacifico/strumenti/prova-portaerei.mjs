// Prova della portaerei americana (regole 36), senza browser:
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-portaerei.mjs
// Un pilota automatico a copione fa avvicinamenti al ponte angolato (pista 4): il carrello esce da solo, il segnalatore (LSO) parla,
// il tocco sul ponte, il cavo d'arresto ferma l'aereo in pochi metri, il riarmo dopo 5 s, la catapulta e il decollo dalla prua, il
// bolter (tocco oltre l'ultimo cavo: si riparte), lo schianto contro la poppa troppo bassi, e lo stesso volo due volte, stessa impronta.
// Esce con codice 1 se un controllo fallisce.
import { nuovaPartita, passo, improntaStato, TASTO } from '../src/sim/volo.js';
import { PISTA, lungoPista } from '../src/sim/pista.js';
import { quotaSuolo, PORTAEREI, posaPortaerei, quotaPonte, velVerticalePonte } from '../src/sim/mondo.js';
import { AEREI } from '../src/sim/aerei-dati.js';
import { GIAPPONESI } from '../src/lato.js';
// FORZA_GIAP=1: il P-51 vola dal ponte giapponese (per provare il ponte con un aereo che sa appontare)
if (process.env.FORZA_GIAP) GIAPPONESI.push('p51');
if (process.env.FORZA_USA) GIAPPONESI.length = 0;   // l'aereo giapponese sul ponte americano (confronto)
import { atan2, cos, sen, clamp } from '../src/sim/numeri.js';
// (16/12) la nave ora si tiene lontana dalla costa: dalla partenza di Midway ha Sand Island a ovest, a 800 m. Le prove di appontaggio partono
// da mare aperto a nord, così la rotta della nave non dipende dalla costa (la costa ha la sua prova, la 10)
const nuovaAperta = (...a) => { const s = nuovaPartita(...a); s.rotta.x = -1900; s.rotta.z = -3400; posaPortaerei(s.rotta, s.terreno); return s; };

const RUOTE = AEREI[process.env.AEREO || 'p51'].ruote;
let errori = 0;
const ok = (cond, msg) => { if (!cond) { console.error('  MALE: ' + msg); errori++; } else console.log('  ok: ' + msg); };
const pista = s => { const p = s.terreno.piste[4], dx = p.bx - p.ax, dz = p.bz - p.az, L = Math.sqrt(dx * dx + dz * dz); return { p, L, ux: dx / L, uz: dz / L }; };
function metti(s, x, y, z, ux, uz, vel) {
  const a = atan2(-ux, -uz);
  s.pos = [x, y, z]; s.q = [cos(a / 2), 0, sen(a / 2), 0]; s.qv = s.q.slice(); s.rol = 0; s.dir = [ux, 0, uz]; s.vel = vel; s.invulnerabileFino = 1e9;
}
const vai = (s, cmd) => { s.eventi.length = 0; passo(s, cmd); return s.eventi.slice(); };
// avvicinamento: pendenza tan verso un punto di tocco `oltre` metri dopo il bordo di poppa, quota rispetto al PONTE
function avvicina(s, g0, pend, oltre) {
  const g = pista(s);   // (regole 38) la nave gira: la pista si rilegge a ogni passo
  const d = (g.p.ax - s.pos[0]) * g.ux + (g.p.az - s.pos[2]) * g.uz;
  const lat = -(s.pos[0] - g.p.ax) * g.uz + (s.pos[2] - g.p.az) * g.ux;
  const hc = s.pos[1] - (g.p.quota + RUOTE);
  // sul ponte non si richiama: si tiene la linea fino al tocco (a 60 m/s sono 3,7 m/s di discesa, sotto i 6 dei tocchi duri)
  const voluta = clamp(-pend + (pend * (d + oltre) - hc) / 120, -0.14, 0.04);
  // rotta voluta: verso la linea (lat positivo = a sinistra: serve rotta positiva), poi lo stick segue l'errore di rotta
  const rot = (s.dir[0] * g.uz - s.dir[2] * g.ux), voluta2 = clamp(0.012 * lat, -0.12, 0.12);
  return { sx: clamp(Math.round(150 * (rot - voluta2)), -60, 60), sy: clamp(Math.round(100 * (voluta - s.dir[1])), -100, 100), b: process.env.FRENA ? TASTO.FRENO : 0 };
}
function parti(dist, lat, oltre) {
  const s = nuovaAperta(1, 'esplora', { aereo: process.env.AEREO || 'p51' }), g = pista(s);
  metti(s, g.p.ax - g.ux * dist - g.uz * lat, g.p.quota + RUOTE + 0.0612 * (dist + oltre) + 4, g.p.az - g.uz * dist + g.ux * lat, g.ux, g.uz, 62);
  s.salute = 40; s.guastoDeciso = 1;   // (regole 65) i guasti da danno si provano a parte
  return { s, g };
}

console.log('1. il ponte è solido e la pista angolata sta sul ponte');
{
  const s = nuovaAperta(1, 'esplora', { aereo: process.env.AEREO || 'p51' }), g = pista(s), m = s.terreno;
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
  const { s, g } = parti(1400, opzioni.lat || 0, oltre, opzioni.vento);
  if (opzioni.guasto) { s.guasto = opzioni.guasto; if (opzioni.guasto === 2) s.carrello = 0; }
  const tutti = []; let toccato = -1, cavoPasso = -1, fermo = -1, xCavo = 0, vCavo = 0;
  for (let i = 0; i < 4500; i++) {
    const c = s.rulla ? { sx: 0, sy: 0, b: opzioni.turbo && s.vel > 5 ? TASTO.TURBO : 0 } : avvicina(s, g, 0.0612, oltre);
    const ev = vai(s, c); for (const e of ev) tutti.push(e);
    if (process.env.DBG && opzioni.guasto && ev.length) console.log('   ', i, ev.join(' '), s.vel.toFixed(1), s.rulla, s.cavo, lungoPista(pista(s).p, s.pos[0], s.pos[2])[0].toFixed(0), s.hR.toFixed(2));
    if (ev.includes('atterra') || ev.includes('atterraggioDuro')) toccato = i;
    if (ev.includes('cavo')) { cavoPasso = i; { const h = pista(s); xCavo = (s.pos[0] - h.p.ax) * h.ux + (s.pos[2] - h.p.az) * h.uz; } vCavo = s.vel; }
    if (s.rulla && s.vel === 0 && fermo < 0) fermo = i;
    if (ev.includes('schianto') || ev.includes('riarmato') || (opzioni.fermaA && toccato >= 0 && i - toccato > opzioni.fermaA)) break;
  }
  return { s, g, tutti, toccato, cavoPasso, fermo, xCavo, vCavo };
}

{
  const r = appontaggio('al cavo 3', 66);
  const { s, tutti } = r, g = pista(s);
  ok(tutti.includes('carrello'), 'il carrello esce da solo sulla linea del ponte');
  ok(tutti.includes('lsoVista'), 'il segnalatore dice «Roger ball» alla prima vista');
  ok(tutti.includes('lsoTaglia'), 'il segnalatore dice «Cut» sul bordo di poppa');
  ok(r.toccato >= 0 && !tutti.includes('schianto'), `tocco sul ponte senza schianto (eventi: ${[...new Set(tutti)].join(' ')})`);
  ok(tutti.includes('cavo'), 'il gancio prende un cavo');
  const sul = (s.pos[0] - g.p.ax) * g.ux + (s.pos[2] - g.p.az) * g.uz;
  ok(s.rulla === 1 && s.vel < 1, `l'aereo si ferma sul ponte (vel ${s.vel.toFixed(1)})`);
  ok(r.vCavo > 28, `il cavo lo prende a ${r.vCavo.toFixed(0)} m/s`);
  ok(sul < g.L - 20 && sul > 20, `fermo a ${sul.toFixed(0)} m dal bordo, la pista è lunga ${g.L.toFixed(0)} m`);
  ok(tutti.includes('riarmato'), 'dopo 5 s fermo sul ponte: riarmato e col pieno');
  ok(s.atterraggi === 1 && s.atterraggiNemici === 0, 'conta come atterraggio sulla pista nostra');
  // la catapulta e il decollo dalla prua
  const ev2 = [];
  let staccato = false, vmax = 0, cata = false;
  for (let i = 0; i < 1200 && !s.schianti; i++) {
    const ev = vai(s, { sx: 0, sy: s.vel >= PISTA.velStacco ? 60 : 0, b: TASTO.TURBO }); for (const e of ev) ev2.push(e);
    vmax = Math.max(vmax, s.vel);
    if (ev.includes('catapulta')) cata = true;
    if (ev.includes('decollo')) staccato = true;
    if (!s.rulla && s.pos[1] - quotaSuolo(s.terreno, s.pos[0], s.pos[2]) > 30) break;
  }
  const senzaCata = !!s.terreno.piste[s.pistaTerra]?.senzaCata || ['a6m','jfight'].includes(process.env.AEREO) || process.env.FORZA_GIAP;
  if (!senzaCata) { const o = ev2.filter(e => /^cata[123]$|^catapulta$/.test(e)).join(' '); ok(o === 'cata3 cata2 cata1 catapulta', 'conto alla rovescia dell\'ufficiale di lancio prima del via (' + o + ')'); }
  ok(senzaCata ? !cata : cata, senzaCata ? 'ponte giapponese: niente catapulta, corsa libera' : 'la catapulta lancia da fermi');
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
  console.log('7. mare mosso: il ponte beccheggia e alza, e il pilota automatico appontta lo stesso');
  const s = nuovaAperta(1); s.vento = { vx: 9, vz: 0, forza: 9 };
  let bmax = 0, amax = 0, rmax = 0, dq = 0, q0 = null;
  for (let i = 0; i < 60 * 30; i++) { s.pos[0] = PORTAEREI.x + 1500; s.pos[1] = 400; s.pos[2] = PORTAEREI.z; s.invulnerabileFino = 1e9; vai(s, { sx: 0, sy: 0, b: 0 });
    bmax = Math.max(bmax, Math.abs(PORTAEREI.beccheggio)); amax = Math.max(amax, Math.abs(PORTAEREI.alza)); rmax = Math.max(rmax, Math.abs(PORTAEREI.rollio)); }
  ok(bmax > 0.02 && bmax < 0.04, `beccheggio massimo ${(bmax * 57.3).toFixed(2)}°`);
  ok(rmax > 0.025 && rmax < 0.045, `rollio massimo ${(rmax * 57.3).toFixed(2)}°`);
  { // la velocità verticale del ponte torna con la differenza delle quote
    const X = -10, Z = 30, h0 = quotaPonte(Z, X), v = velVerticalePonte(X, Z); vai(s, { sx: 0, sy: 0, b: 0 });
    const dv = (quotaPonte(Z, X) - h0) * 60; ok(Math.abs(dv - v) < 0.05, `velocità verticale del ponte ${v.toFixed(3)} m/s (differenza ${dv.toFixed(3)})`); }
  ok(amax > 0.8 && amax < 1.3, `alzata massima ${amax.toFixed(2)} m`);
  const p = s.terreno.piste[4]; ok(Math.abs(p.quota - quotaPonte((PORTAEREI.pista.a[1] + PORTAEREI.pista.b[1]) / 2, (PORTAEREI.pista.a[0] + PORTAEREI.pista.b[0]) / 2)) < 1e-9, 'la quota della pista segue il ponte');
  const r = appontaggio('mare forza 9', 66, { vento: { vx: 9, vz: 0, forza: 9 } });
  ok(r.tutti.includes('cavo') && !r.tutti.includes('schianto'), `con mare forza 9 si prende un cavo senza schianto (${[...new Set(r.tutti)].join(' ')})`);
}
{
  console.log('8. guasti: gancio o carrello che non scendono, barricata');
  for (const guasto of [1, 2]) {
    const r = appontaggio('guasto ' + guasto, 66, { guasto });
    const ev = new Set(r.tutti);
    ok(ev.has('barricata') && !ev.has('schianto') && !ev.has('bolter'), `guasto ${guasto}: la barricata ferma l'aereo (${[...ev].filter(e => /barric|ventre|guasto|cavo|schianto|bolter/.test(e)).join(' ')})`);
    ok(r.s.rulla && r.s.vel === 0 || r.s.salute > 0, `guasto ${guasto}: fermo sul ponte, salute ${r.s.salute}`);
    ok(guasto === 1 || ev.has('ventre'), guasto === 2 ? 'sul ventre (carrello su)' : 'col carrello giù');
  }
  // senza guasto la barricata non c'è e il cavo lavora: già provato sopra. La decisione del guasto è deterministica
  const f = () => { const s = nuovaPartita(1); s.salute = 30; for (let i = 0; i < 5; i++) vai(s, { sx: 0, sy: 0, b: 0 }); return [s.guasto | 0, s.guastoDeciso | 0]; };
  ok(f().join() === f().join() && f()[1] === 1, `il guasto da danno si decide una volta e allo stesso modo (guasto ${f()[0]})`);
}
{
  console.log('9. il traffico attorno alla portaerei (solo grafica): un giro unico, senza comparse');
  const { creaTraffico } = await import('../src/grafica/traffico-ponte.js');
  for (const giap of [false, true]) {
    const tr = creaTraffico({ giap }), s = nuovaPartita(1); s.pos = [PORTAEREI.x + 9000, 3000, PORTAEREI.z]; s.rulla = 0;
    let prima = null, salti = 0, maxD = 0, nVisti = 0, volo = 0;
    const dt = 0.25, giri = 2;
    for (let tmp = 0; tmp < tr.giro * giri; tmp += dt) {
      const r = tr.aggiorna(s, tmp, 3), ora = new Map(r.map(a => [a.id, [a.x, a.y, a.z, a.y - PORTAEREI.quota]]));
      nVisti = Math.max(nVisti, r.length);
      if (prima) for (const [id, q] of ora) { const o = prima.get(id); if (!o) continue; const d = Math.hypot(q[0] - o[0], q[1] - o[1], q[2] - o[2]); if (o[3] > 5 && q[3] > 5) { maxD = Math.max(maxD, d / dt); if (d / dt > 110) salti++; } }
      prima = ora;
    }
    ok(salti === 0, `${giap ? 'portaerei giapponese' : 'portaerei americana'}: in volo nessun salto (velocità massima ${maxD.toFixed(0)} m/s, nessuno sopra 110)`);
    ok(nVisti === 3, 'tre aerei sul giro');
    // in volo: quota e distanza dalla nave sensate lungo il giro
    let hMax = 0, dMax = 0;
    for (let tmp = 0; tmp < tr.giro; tmp += 1) for (const a of tr.aggiorna(s, tmp, 3)) { hMax = Math.max(hMax, a.y - PORTAEREI.quota); dMax = Math.max(dMax, Math.hypot(a.x - PORTAEREI.x, a.z - PORTAEREI.z)); }
    ok(hMax > 300 && hMax < 420 && dMax > 1800 && dMax < 5500, `quota massima ${hMax.toFixed(0)} m, distanza massima dalla nave ${dMax.toFixed(0)} m`);
  }
  const tr = creaTraffico(), s = nuovaPartita(1); s.rulla = 0;
  // il tocco: l'aereo che arriva sta sul cavo 3 a quota del ponte
  s.pos = [PORTAEREI.x + 9000, 3000, PORTAEREI.z];
  let tocco = null;
  for (let tmp = 0; tmp < tr.giro; tmp += 0.05) for (const a of tr.aggiorna(s, tmp, 3)) { const q = a.y - PORTAEREI.quota; if (q < 2.6 && q > 2.3 && !tocco && tmp > 20) tocco = [a.x, a.z, tmp]; }
  const { naveInMondo } = await import('../src/sim/mondo.js'), [px, pz] = naveInMondo(PORTAEREI.pista.a[0] + (PORTAEREI.pista.b[0] - PORTAEREI.pista.a[0]) * 66 / 187, PORTAEREI.pista.a[1] + (PORTAEREI.pista.b[1] - PORTAEREI.pista.a[1]) * 66 / 187);
  ok(tocco && Math.hypot(tocco[0] - px, tocco[1] - pz) < 25, `chi arriva tocca vicino al cavo 3 (a ${tocco ? Math.hypot(tocco[0] - px, tocco[1] - pz).toFixed(0) : '?'} m)`);
  // chi gioca arriva in finale: chi era già sceso finisce, gli altri aspettano in volo (nessuna sparizione), nessuno sul ponte
  const [bx, bz] = naveInMondo(PORTAEREI.pista.a[0] - 0.1 * 187 * (PORTAEREI.pista.b[0] - PORTAEREI.pista.a[0]) / 187 * 20, PORTAEREI.pista.a[1] - 0.1 * 187 * (PORTAEREI.pista.b[1] - PORTAEREI.pista.a[1]) / 187 * 20);
  const tr2 = creaTraffico(), s2 = nuovaPartita(1); s2.rulla = 0; s2.pos = [PORTAEREI.x + 9000, 3000, PORTAEREI.z];
  let tmp = 0, prima = null, spariti = 0, salti = 0, aspetta = 0, vicini = 0, conta = 0, minVisti = 3;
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
    const tr3 = creaTraffico(), s3 = nuovaPartita(1); s3.rulla = 0; s3.pos = [PORTAEREI.x + 9000, 3000, PORTAEREI.z];
    const [tx, tz] = naveInMondo(PORTAEREI.pista.a[0] + (PORTAEREI.pista.b[0] - PORTAEREI.pista.a[0]) * 66 / 187, PORTAEREI.pista.a[1] + (PORTAEREI.pista.b[1] - PORTAEREI.pista.a[1]) * 66 / 187);
    let u = 0, messo = null, quotaSopra = 1e9, prima = null, salti = 0, fine = 0;
    for (; u < 400; u += 0.25) {
      const r = tr3.aggiorna(s3, u, 3);
      if (!messo) {
        const a = r.find(x => { const dd = Math.hypot(x.x - tx, x.z - tz), q = x.y - PORTAEREI.quota; return dd > 700 && dd < 1100 && q > 40 && q < 90 && ((tx - x.x) * x.fx + (tz - x.z) * x.fz) / dd > 0.9; });
        if (a) { const dd = Math.hypot(a.x - tx, a.z - tz), ex = (tx - a.x) / dd, ez = (tz - a.z) / dd; s3.pos = [a.x - ex * 600, a.y, a.z - ez * 600]; messo = a.id; }
      } else {
        const a = r.find(x => x.id === messo);
        if (a) {
          if (fine < 160 && Math.hypot(a.x - tx, a.z - tz) < 150) quotaSopra = Math.min(quotaSopra, a.y - PORTAEREI.quota);
          if (prima && Math.hypot(a.x - prima[0], a.y - prima[1], a.z - prima[2]) / 0.25 > 110) salti++;
          prima = [a.x, a.y, a.z]; fine++;
        } else prima = null;
        if (fine > 60 && (!a)) break;
      }
    }
    ok(messo !== null, 'un aereo in finale trovato per la prova del wave off');
    ok(quotaSopra > 35 && salti === 0, 'wave off: sorvola il ponte a ' + quotaSopra.toFixed(0) + ' m, senza salti (' + salti + ')');
  }
  // il giocatore se ne va: chi aspettava riprende a scendere e tocca
  s2.pos = [PORTAEREI.x + 9000, 3000, PORTAEREI.z];
  let tocchi = 0, q0 = null;
  for (const fine = tmp + 300; tmp < fine; tmp += 0.25) for (const a of tr2.aggiorna(s2, tmp, 3)) { const q = a.y - PORTAEREI.quota; if (q < 2.6 && q > 2.3 && (!q0 || tmp - q0 > 20)) { tocchi++; q0 = tmp; } }
  ok(tocchi >= 2, 'liberata la zona, gli aerei in attesa scendono e toccano (' + tocchi + ' atterraggi in 300 s)');
}
{
  console.log('10. la costa: la nave non va mai sopra terra (tutti i teatri e gli scenari, vento da lati diversi, giocatore vicino e lontano)');
  const { semeTeatro, quotaSuolo, naveIniziale, avanzaNave, posaPortaerei, ventoDi, naveInMondo } = await import('../src/sim/mondo.js');
  let peggio = -99, dove = '', mondi = 0, senza = 0;
  for (const [t, sc, semeV, vicino] of [0, 1, 2].flatMap(t => [1, 2, 3, 4].map(sc => [t, sc, 2 + sc * 5 + t, (sc + t) % 2 === 0]))) {
    const s = nuovaPartita(semeTeatro(sc, t), 'esplora'), nv = naveIniziale(), vento = ventoDi(semeV);
    const terra = (x, z) => quotaSuolo(s.terreno, x, z) > 0.1;
    for (let i = 0; i < 60 * 1500; i++) {
      avanzaNave(nv, vento, vicino ? { x: nv.x + 6000, y: 100, z: nv.z } : { x: 1e6, y: 3000, z: 1e6 }, 1 / 60, 0, terra);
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
if (errori) { console.error(`${errori} controlli falliti`); process.exit(1); }
console.log('tutto ok');
