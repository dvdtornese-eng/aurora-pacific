// Prova del carrello e dell'atterraggio (B1 del piano master, regole 27), senza browser:
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-atterraggio.mjs
// Un pilota automatico a copione (nessun caso: solo comandi interi) fa avvicinamenti alla pista 0 di Eastern Island e si
// controllano: il carrello esce da solo sulla linea, il tocco buono, quello duro, lo schianto per allineamento, per discesa e
// a carrello su, la corsa e la frenata, il riarmo dopo 5 s, lo stacco e il carrello che rientra, l'uscita di pista di corsa, e
// che due volte lo stesso volo diano la stessa impronta. Esce con codice 1 se un controllo fallisce.
import { nuovaPartita, passo, improntaStato, TASTO } from '../src/sim/volo.js';
import { PISTA, ASSETTO } from '../src/sim/pista.js';
import { AEREI } from '../src/sim/aerei-dati.js';
const RUOTE = AEREI.p51.ruote;   // le ruote del P-51D: l'aereo a terra sta a questa quota sul suolo
import { atan2, cos, sen, clamp } from '../src/sim/numeri.js';

let errori = 0;
const ok = (cond, msg) => { if (!cond) { console.error('  MALE: ' + msg); errori++; } else console.log('  ok: ' + msg); };

// pista 0: da a a b, versore u
function pista0(s) {
  const p = s.terreno.piste[0], dx = p.bx - p.ax, dz = p.bz - p.az, L = Math.sqrt(dx * dx + dz * dz);
  return { p, L, ux: dx / L, uz: dz / L };
}
// mette l'aereo in un punto, con la rotta (ux, uz), a quota y e velocità vel; il giocatore non si può ferire
function metti(s, x, y, z, ux, uz, vel) {
  const a = atan2(-ux, -uz);
  s.pos = [x, y, z]; s.q = [cos(a / 2), 0, sen(a / 2), 0]; s.qv = s.q.slice(); s.rol = 0; s.dir = [ux, 0, uz]; s.vel = vel;
  s.invulnerabileFino = 1e9;
}
// un passo con i comandi dati; ritorna gli eventi del passo (e li svuota)
function vai(s, cmd) { s.eventi.length = 0; passo(s, cmd); return s.eventi.slice(); }

// il pilota automatico dell'avvicinamento: tiene la rotta lungo l'asse e scende su una pendenza (tan) verso un punto di
// tocco `oltre` metri dopo la soglia; sotto 6 m dalle ruote richiama (discesa lenta). Torna il comando del passo
function avvicina(s, g, pend, oltre, freno) {
  const d = (g.p.ax - s.pos[0]) * g.ux + (g.p.az - s.pos[2]) * g.uz;       // metri alla soglia (negativo dopo)
  const lat = -(s.pos[0] - g.p.ax) * g.uz + (s.pos[2] - g.p.az) * g.ux;    // positivo = a destra dell'asse
  const hc = s.pos[1] - (s.suolo + RUOTE);                         // quota sulle ruote
  const voluta = hc < 6 ? -clamp(hc * 0.008, 0.012, 0.05)                   // richiamata
    : clamp((Math.max(0, pend * (d + oltre)) - hc) / 120, -0.14, 0.04);    // sulla pendenza
  const sy = clamp(Math.round(100 * (voluta - s.dir[1])), -100, 100);
  const sx = -clamp(Math.round(lat * 0.1), -25, 25);
  return { sx, sy, b: freno ? TASTO.FRENO : 0 };
}

// vola finché la condizione sulla lista di eventi di un passo non si avvera (o per al più `max` passi): ritorna {eventi, passi}
function fino(s, cmdDi, haFinito, max) {
  const tutti = [];
  for (let i = 0; i < max; i++) {
    const ev = vai(s, cmdDi(i));
    for (const e of ev) tutti.push(e);
    if (haFinito(ev)) return { eventi: tutti, passi: i + 1, finito: true };
  }
  return { eventi: tutti, passi: max, finito: false };
}

// ---- 1. il giro completo: avvicinamento, tocco, frenata, riarmo, stacco, carrello su ----
function giroCompleto() {
  const s = nuovaPartita(1);
  const g = pista0(s);
  // 1400 m prima della soglia, in asse, a 95 m dalle ruote, 70 m/s
  metti(s, g.p.ax - g.ux * 1400, 2.2 + RUOTE + 95, g.p.az - g.uz * 1400, g.ux, g.uz, 70);
  s.salute = 40;
  console.log('Giro completo (pista 0, avvicinamento a 3,5°)');
  const quote = { giu: -1, passiGiu: -1 };
  let passi = 0, distGiu = 0;
  const prima = fino(s, () => avvicina(s, g, 0.061, 150, true), ev => {
    passi++;
    if (ev.includes('carrello') && quote.giu < 0) { quote.giu = s.pos[1]; quote.passiGiu = passi; distGiu = (g.p.ax - s.pos[0]) * g.ux + (g.p.az - s.pos[2]) * g.uz; }
    return ev.includes('atterra') || ev.includes('atterraggioDuro') || ev.includes('schianto');
  }, 4000);
  ok(quote.giu >= 0, `il carrello esce da solo prima del tocco (a ${Math.round(distGiu)} m dalla soglia, ${quote.giu >= 0 ? Math.round(quote.giu - 3.7) : '-'} m sulle ruote)`);
  ok(distGiu <= PISTA.avvicinamento + 1, `esce dentro 1,5 km dalla soglia (${Math.round(distGiu)} m)`);
  ok(prima.eventi.includes('atterra'), `tocco buono (eventi: ${[...new Set(prima.eventi)].join(', ')})`);
  ok(s.rulla === 1 && s.pistaTerra === 0, 'rulla sulla pista 0');
  ok(s.atterraggi === 1 && s.atterraggiDuri === 0, 'un atterraggio contato');
  ok(s.salute >= 40, `un tocco buono non costa salute (${s.salute})`);
  const velTocco = s.vel;
  ok(velTocco > 40 && velTocco < 75, `velocità al tocco ${velTocco.toFixed(1)} m/s`);
  // frenata
  const ferma = fino(s, () => ({ sx: 0, sy: 0, b: TASTO.FRENO }), () => s.vel < 0.5, 1500);
  ok(ferma.finito, `si ferma col freno in ${(ferma.passi / 60).toFixed(1)} s`);
  ok(s.rulla === 1 && s.schianti === 0, 'ancora a terra, nessuno schianto');
  // riarmo: 5 s fermi
  const riar = fino(s, () => ({ sx: 0, sy: 0, b: 0 }), ev => ev.includes('riarmato'), 600);
  ok(riar.finito && riar.passi >= PISTA.riarmoPassi - 5 && riar.passi <= PISTA.riarmoPassi + 5, `riarmato dopo ${(riar.passi / 60).toFixed(1)} s fermi`);
  ok(s.salute === 100, `salute di nuovo piena (${s.salute})`);
  // il carrello non si può togliere a terra
  vai(s, { sx: 0, sy: 0, b: TASTO.CARRELLO }); vai(s, { sx: 0, sy: 0, b: 0 });
  ok(s.carrello === 1 && s.rulla === 1, 'a terra il tasto del carrello non fa nulla');
  // stacco: turbo, a 38 m/s tira
  let ha = 0;
  const staccato = fino(s, () => ({ sx: 0, sy: s.vel >= PISTA.velStacco ? 60 : 0, b: TASTO.TURBO }), ev => { ha += ev.includes('decollo') ? 1 : 0; return ev.includes('decollo'); }, 1500);
  ok(staccato.finito, `si stacca dopo ${(staccato.passi / 60).toFixed(1)} s a ${s.vel.toFixed(1)} m/s (con lo stick tirato da ${PISTA.velStacco} m/s)`);
  ok(s.rulla === 0 && s.carrello === 1, 'in aria, carrello ancora giù');
  const sale = fino(s, () => ({ sx: 0, sy: 35, b: TASTO.TURBO }), ev => ev.includes('carrello'), 1800);
  ok(sale.finito && s.carrello === 0, `il carrello rientra da solo a ${(s.pos[1] - s.suolo).toFixed(0)} m sulle ruote`);
  ok((s.pos[1] - s.suolo) > PISTA.quotaRientra - 5, 'rientra oltre i 60 m');
  ok(s.schianti === 0, 'nessuno schianto in tutto il giro');
  return improntaStato(s);
}

// ---- 2. i casi sbagliati ----
function caso(nome, preparaEVola, controllo) {
  const s = nuovaPartita(1), g = pista0(s);
  console.log(nome);
  const ev = preparaEVola(s, g);
  controllo(s, ev);
}

// un tocco di prova: parte `x` m dopo la soglia (60 m prima, in realtà), a `h` m dalle ruote, con la rotta ruotata di
// `gradi`, e la traiettoria tenuta a una discesa fissa di `scarto` m/s fino al tocco (il passo ne conserva il 77%, quindi
// si compensa); ritorna gli eventi fino al tocco o allo schianto
function tocco(s, g, { x = 0, h = 8, vel = 62, scarto = 0, gradi = 0, lato = 0, carrello = true, passi = 400, spingi = true, ruote = RUOTE }) {
  const a = gradi * 0.017453292519943295;
  const dux = g.ux * cos(a) - g.uz * sen(a), duz = g.uz * cos(a) + g.ux * sen(a);
  metti(s, g.p.ax + g.ux * x - dux * 60 - g.uz * lato, 2.2 + ruote + h, g.p.az + g.uz * x - duz * 60 + g.ux * lato, dux, duz, vel);
  if (carrello) s.carrello = 1; else { s.carrello = 0; s.carrelloMan = 1; }
  const tutti = [];
  const q0 = s.q.slice();
  for (let i = 0; i < passi; i++) {
    const dy = -scarto / vel / 0.76667, lh = Math.sqrt(1 - dy * dy);
    s.dir[0] = dux * lh; s.dir[1] = dy; s.dir[2] = duz * lh;
    // (regole 32) «spingi»: lo stick in avanti (−35) spegne l'effetto suolo e la richiamata, e il muso si rimette dritto a ogni
    // passo: è il modo di arrivare sulla pista con la discesa voluta (senza, l'effetto suolo la ammorbidisce)
    if (spingi) { s.q = q0.slice(); s.qv = q0.slice(); s.wP = 0; }
    for (const e of vai(s, { sx: 0, sy: spingi ? -35 : 0, b: 0 })) tutti.push(e);
    if (tutti.includes('atterra') || tutti.includes('atterraggioDuro') || tutti.includes('schianto')) break;
  }
  return tutti;
}

// ---- 3. (regole 32) la fisica vera: rimbalzo, corsa senza comandi, decollo graduale, ogni aereo ----
function fisica() {
  console.log('Rimbalzo: tocco a 2,5 m/s, muso dritto, poi nessun comando');
  for (const [discesa, hMin, hMax] of [[1.5, 0.0, 0.25], [2.5, 0.03, 0.45], [5, 0.1, 0.9]]) {
    const s = nuovaPartita(1), g = pista0(s);
    const ev = tocco(s, g, { x: 300, h: 6, vel: 52, scarto: discesa });
    ok(ev.includes('atterra') || ev.includes('atterraggioDuro'), `tocco a ${discesa} m/s: ${[...new Set(ev)].filter(e => /atterr/.test(e)).join(', ')}`);
    let hMax0 = 0, compr = 0, ritocchi = 0, salti = 0;
    for (let i = 0; i < 240; i++) {
      const e = vai(s, { sx: 0, sy: 0, b: 0 });
      if (e.includes('ritocco')) ritocchi++;
      if (s.hR > hMax0) hMax0 = s.hR;
      if (s.hR < compr) compr = s.hR;
      if (s.rulla === 0) salti++;
    }
    ok(hMax0 >= hMin && hMax0 <= hMax, `  rimbalzo alto ${hMax0.toFixed(2)} m (atteso ${hMin}–${hMax}), gambe compresse fino a ${(-compr * 100).toFixed(0)} cm, ${ritocchi} ritocchi`);
    ok(salti === 0 && s.schianti === 0, '  resta a terra (nessun ritorno in volo, nessuno schianto)');
  }

  console.log('Corsa senza comandi dopo il tocco: rallenta da sola, coda giù, si ferma sulla pista');
  {
    const s = nuovaPartita(1), g = pista0(s);
    tocco(s, g, { x: 250, h: 5, vel: 52, scarto: 2 });
    const v0 = s.vel, A = ASSETTO.p51;
    let t = 0, fiMin = 9, d = 0;
    const p0 = s.pos.slice();
    while (s.vel > 0.5 && t < 3600) { vai(s, { sx: 0, sy: 0, b: 0 }); t++; fiMin = Math.min(fiMin, s.fiR); }
    d = Math.hypot(s.pos[0] - p0[0], s.pos[2] - p0[2]);
    ok(s.rulla === 1 && s.schianti === 0 && s.vel <= 0.5, `da ${v0.toFixed(0)} m/s si ferma da sola in ${(t / 60).toFixed(1)} s e ${d.toFixed(0)} m`);
    ok(t / 60 > 8 && t / 60 < 24, '  una corsa credibile (tra 8 e 24 s)');
    ok(fiMin < A.corsa + 0.02, `  in corsa sulle due ruote, coda alzata (assetto ${fiMin.toFixed(3)})`);
    ok(Math.abs(s.fiR - A.riposo) < 0.005, `  fermo con la coda giù (assetto ${s.fiR.toFixed(3)}, a riposo ${A.riposo})`);
  }

  // (18/12, P-47D RAZORBACK) il tocco e la corsa di OGNI aereo con le sue ruote (aerei-dati.js `ruote`) e il suo assetto (pista.js ASSETTO):
  // dopo la frenata l'aereo sta fermo a terra con la coda giù (assetto di riposo) e le gambe appena compresse, mai affondato o in aria
  console.log('Tocco, corsa e fermo di ogni aereo con carrello (coda giù a riposo, ruote sulla pista)');
  for (const id of ['p51', 'f4u', 'p38', 'p47', 'p47d']) {
    const s = nuovaPartita(1, 'esplora', { aereo: id }), g = pista0(s), R = AEREI[id].ruote, A = ASSETTO[id];
    tocco(s, g, { x: 250, h: 5, vel: 52, scarto: 2, ruote: R });
    let t = 0;
    while (s.vel > 0.5 && t < 3600) { vai(s, { sx: 0, sy: 0, b: 0 }); t++; }
    for (let i = 0; i < 360; i++) vai(s, { sx: 0, sy: 0, b: 0 });   // 6 s di sosta: l'assetto si assesta
    ok(s.rulla === 1 && s.schianti === 0 && s.vel <= 0.5, `${id}: tocco, corsa e fermo in ${(t / 60).toFixed(1)} s, a terra e senza schianti`);
    ok(Math.abs(s.fiR - A.riposo) < 0.005, `  fermo con la coda giù: assetto ${s.fiR.toFixed(3)} (a riposo ${A.riposo})`);
    ok(s.hR <= 0.02 && s.hR > -0.1, `  le ruote stanno sulla pista: quota sulle ruote a riposo ${s.hR.toFixed(3)} m (gambe appena compresse)`);
  }

  console.log('Decollo: da fermi col turbo, stick tirato da 38 m/s');
  for (const id of ['p51', 'f4u', 'p38', 'p47', 'p47d']) {
    const s = nuovaPartita(1, 'esplora', { aereo: id }), g = pista0(s);
    const R = AEREI[id].ruote;
    metti(s, g.p.ax + g.ux * 40, 2.2 + R, g.p.az + g.uz * 40, g.ux, g.uz, 0);
    s.carrello = 1; s.rulla = 1; s.pistaTerra = 0; s.fiR = (ASSETTO[id]).riposo; s.hR = -0.06;
    let staccoT = -1, vStacco = 0, codaSu = -1, salto = 0, yPrima = s.pos[1], musoMax = 0, salitaMax = 0;
    for (let i = 0; i < 60 * 30; i++) {
      const e = vai(s, { sx: 0, sy: s.rulla && s.vel >= PISTA.velStacco ? 80 : (s.rulla ? 0 : 30), b: TASTO.TURBO });
      if (codaSu < 0 && s.rulla && s.fiR < ASSETTO[id].riposo - 0.05) codaSu = s.vel;
      if (e.includes('decollo')) { staccoT = i; vStacco = s.vel; }
      if (i > 0) salto = Math.max(salto, Math.abs(s.pos[1] - yPrima - s.dir[1] * s.vel / 60));
      yPrima = s.pos[1];
      if (staccoT >= 0 && i - staccoT < 360) { musoMax = Math.max(musoMax, s.q ? (2 * (s.q[1] * s.q[0] + s.q[2] * s.q[3])) : 0); salitaMax = Math.max(salitaMax, s.dir[1]); }
      if (staccoT >= 0 && i - staccoT > 420) break;
    }
    ok(staccoT > 0, `${id}: si stacca dopo ${(staccoT / 60).toFixed(1)} s a ${vStacco.toFixed(1)} m/s${codaSu > 0 ? `, coda su a ${codaSu.toFixed(0)} m/s` : ' (triciclo)'}`);
    ok(salto < 0.5, `  nessun salto: al più ${salto.toFixed(2)} m in un passo`);
    ok(salitaMax < 0.5, `  salita dolce nei primi 6 s: pendenza massima ${(Math.asin(Math.min(1, salitaMax)) * 57.3).toFixed(0)}° (mai in verticale)`);
    ok(s.schianti === 0, '  nessuno schianto');
  }
}

function tutto() {
  fisica();
  const imp1 = giroCompleto();
  const imp2 = giroCompleto();
  ok(imp1 === imp2, `due volte lo stesso volo, stessa impronta (${imp1})`);

  caso('Tocco duro (7 m/s di discesa)', (s, g) => tocco(s, g, { x: 300, h: 30, scarto: 7 }), (s, ev) => {
    ok(ev.includes('atterraggioDuro'), `atterraggio duro (eventi: ${[...new Set(ev)].join(', ')})`);
    ok(s.salute === 100 - PISTA.dannoDuro, `costa ${PISTA.dannoDuro} di salute (${s.salute})`);
    ok(s.rulla === 1 && s.schianti === 0, 'ma non uccide e non schianta');
    ok(s.atterraggiDuri === 1, 'contato come duro');
  });
  caso('Tocco troppo duro (13 m/s di discesa)', (s, g) => tocco(s, g, { x: 300, h: 30, scarto: 13 }), (s, ev) => {
    ok(ev.includes('schianto') && s.rulla === 0, 'schianto');
  });
  caso('Fuori allineamento (60°)', (s, g) => tocco(s, g, { x: 300, h: 8, gradi: 60, scarto: 2 }), (s, ev) => {
    ok(ev.includes('schianto') && s.rulla === 0, 'schianto per rotta storta');
  });
  caso('Carrello su sulla pista', (s, g) => tocco(s, g, { x: 300, h: 8, scarto: 2, carrello: false }), (s, ev) => {
    ok(ev.includes('schianto') && !ev.includes('atterra'), 'a carrello su è lo schianto di sempre');
  });
  caso('Carrello giù ma sull\'erba (a 120 m dall\'asse della pista)', (s, g) => tocco(s, g, { x: 300, h: 8, lato: 120, scarto: 2 }),
    (s, ev) => ok(ev.includes('schianto') && !ev.includes('atterra'), 'fuori pista è uno schianto'));
  caso('Uscita dal capo della pista di corsa', (s, g) => {
    // a terra a 40 m/s con la pista che finisce: si va dritti oltre il capo b
    metti(s, g.p.bx - g.ux * 60, 2.2 + RUOTE, g.p.bz - g.uz * 60, g.ux, g.uz, 40);
    s.carrello = 1; s.rulla = 1; s.pistaTerra = 0;
    const tutti = [];
    for (let i = 0; i < 600; i++) { for (const e of vai(s, { sx: 0, sy: 0, b: 0 })) tutti.push(e); if (tutti.includes('schianto') || tutti.includes('decollo')) break; }
    return tutti;
  }, (s, ev) => ok(ev.includes('schianto') || ev.includes('decollo'), 'in fondo alla pista si stacca o si schianta, non resta bloccato'));
  caso('Ripartenza dopo lo schianto a terra', (s, g) => {
    metti(s, g.p.bx - g.ux * 30, 2.2 + RUOTE, g.p.bz - g.uz * 30, g.ux, g.uz, 40);
    s.carrello = 1; s.rulla = 1; s.pistaTerra = 0;
    // senza gas né freno, a 40 m/s si arriva al capo a ~33 m/s: uscire dalla zona a più di 20 m/s è uno schianto
    for (let i = 0; i < 400 && !s.schianti; i++) vai(s, { sx: 0, sy: 0, b: 0 });
    for (let i = 0; i < 200; i++) vai(s, { sx: 0, sy: 0, b: 0 });
    return [];
  }, s => ok(s.rulla === 0 && s.carrello === 0, `dopo lo schianto si riparte in aria, carrello su (schianti ${s.schianti}, quota ${Math.round(s.pos[1])} m)`));

  caso('Niente carrello in volo normale: giro a 80 m sopra la pista, veloci, senza freno', (s, g) => {
    metti(s, g.p.ax - g.ux * 1000, 2.2 + 80, g.p.az - g.uz * 1000, g.ux, g.uz, 82);
    const tutti = [];
    for (let i = 0; i < 1500; i++) { s.dir[1] = 0; for (const e of vai(s, { sx: 0, sy: 0, b: TASTO.TURBO })) tutti.push(e); }
    return tutti;
  }, (s, ev) => ok(!ev.includes('carrello') && s.carrello === 0, 'il carrello non esce da solo se si è veloci e senza freno'));
  caso('Niente carrello lontano dalla linea (di traverso alla pista, col freno, a 60 m)', (s, g) => {
    metti(s, g.p.ax + g.ux * 300 - g.uz * 600, 2.2 + 60, g.p.az + g.uz * 300 + g.ux * 600, g.uz, -g.ux, 60);
    const tutti = [];
    for (let i = 0; i < 200; i++) { s.dir[1] = -0.05; for (const e of vai(s, { sx: 0, sy: 0, b: TASTO.FRENO })) tutti.push(e); }
    return tutti;
  }, (s, ev) => ok(!ev.includes('carrello') && s.carrello === 0, 'di traverso non vale la linea'));
  caso('Il tasto G: giù a mano, su a mano, e a mano resta', (s, g) => {
    metti(s, g.p.ax - g.uz * 700, 400, g.p.az + g.ux * 700, g.uz, -g.ux, 80);
    const ev = [];
    for (const e of vai(s, { sx: 0, sy: 0, b: TASTO.CARRELLO })) ev.push(e);
    ok(s.carrello === 1, 'G lo abbassa');
    for (const e of vai(s, { sx: 0, sy: 0, b: TASTO.CARRELLO })) ev.push(e);
    ok(s.carrello === 1, 'tenere G premuto non lo alterna (conta il fronte)');
    vai(s, { sx: 0, sy: 0, b: 0 });
    for (const e of vai(s, { sx: 0, sy: 0, b: TASTO.CARRELLO })) ev.push(e);
    ok(s.carrello === 0, 'G di nuovo lo alza');
    return ev;
  }, () => {});
}
tutto();

if (errori) { console.error(`prova-atterraggio: ${errori} controlli falliti`); process.exit(1); }
console.log('prova-atterraggio: tutto in regola');
