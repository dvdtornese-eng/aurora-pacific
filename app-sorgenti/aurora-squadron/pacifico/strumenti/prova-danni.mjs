// Prova dei danni all'ala del giocatore (16/12): `node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-danni.mjs`
import { nuovaPartita, passo, improntaStato } from '../src/sim/volo.js';
import { ferisci } from '../src/sim/nemici.js';
import { quotaSolida, quotaSuolo } from '../src/sim/mondo.js';

let errori = 0;
const ok = (c, m) => { console.log(`  ${c ? 'ok' : 'ERRORE'}: ${m}`); if (!c) errori++; };
const vola = (s, n) => { for (let i = 0; i < n; i++) { passo(s, { sx: 0, sy: 0, b: 8 }); s.eventi.length = 0; } };
const colpisci = (s, lato, n) => { for (let i = 0; i < n; i++) { s.invulnerabileFino = 0; ferisci(s, 4, lato); } };

const sano = nuovaPartita(1, 'dogfight'); vola(sano, 600);
const colpito = nuovaPartita(1, 'dogfight'); vola(colpito, 60);
colpisci(colpito, 1, 6); vola(colpito, 540);
ok(colpito.ala[1] > 0.3 && colpito.ala[0] === 0, `ala destra danneggiata (${colpito.ala[1].toFixed(2)}), la sinistra no`);
// inclinazione delle ali: componente verticale dell'asse destro dell'aereo (positiva = ala destra giù: qui il segno è invertito)
const incl = s => 2 * (s.qv[1] * s.qv[2] + s.qv[0] * s.qv[3]);
ok(Math.abs(incl(colpito) - incl(sano)) > 0.05, `l'aereo si piega (inclinazione ${incl(colpito).toFixed(3)} contro ${incl(sano).toFixed(3)})`);
const sx = nuovaPartita(1, 'dogfight'); vola(sx, 60); colpisci(sx, -1, 6); vola(sx, 540);
ok(sx.ala[0] > 0.3 && incl(sx) * incl(colpito) < 0, 'ala sinistra: piega dalla parte opposta');
// determinismo e impronta
const a = nuovaPartita(1, 'dogfight'), b = nuovaPartita(1, 'dogfight');
for (const s of [a, b]) { vola(s, 30); colpisci(s, 0, 5); vola(s, 300); }
ok(improntaStato(a) === improntaStato(b), 'due voli uguali, stessa impronta');
ok(improntaStato(a) !== improntaStato(sano), 'i colpi cambiano l\'impronta');
const a0 = nuovaPartita(1, 'dogfight'), a1 = nuovaPartita(1, 'dogfight'); vola(a0, 100); vola(a1, 100);
ok(improntaStato(a0) === improntaStato(a1), 'senza colpi nessun cambiamento');
// scoppio senza lato: si alternano
const c = nuovaPartita(1, 'dogfight'); colpisci(c, 0, 6);
ok(c.ala[0] > 0 && c.ala[1] > 0, 'senza lato i danni si dividono fra le ali');

// ---- fuoco al motore e lancio col paracadute (emergenza.js) ----
import { TASTO } from '../src/sim/volo.js';
const vola2 = (s, n, b = 8, sy = 0) => { for (let i = 0; i < n; i++) { passo(s, { sx: 0, sy, b }); s.eventi.length = 0; } };
const incendia = () => { const s = nuovaPartita(1, 'dogfight'); s.difficile = 1; vola2(s, 30, 8 | 64); s.salute = 36; s.invulnerabileFino = 0; s.pos[1] = 1500; colpisci(s, 1, 2); return s; };
{
  const f = incendia();
  ok(f.fuoco === 1, `un colpo sotto il 30% accende il fuoco (salute ${f.salute.toFixed(1)})`);
  const s0 = f.salute; vola2(f, 120, 8 | 64);
  ok(f.salute < s0 - 1.5, `il fuoco brucia la salute (${s0.toFixed(1)} → ${f.salute.toFixed(1)})`);
  // picchiata: muso giù finché non si spegne
  let spento = false;
  for (let i = 0; i < 1500 && !spento; i++) { passo(f, { sx: 0, sy: f.dir[1] > -0.6 ? -100 : 0, b: 8 | 64 | 2 }); if (!f.fuoco) spento = true; f.eventi.length = 0; f.pos[1] = Math.max(f.pos[1], 900); }
  ok(spento, 'picchiando il fuoco si spegne');
  const facile = nuovaPartita(1, 'dogfight'); vola2(facile, 30, 8); facile.salute = 36; facile.invulnerabileFino = 0; colpisci(facile, 1, 3);
  ok(!facile.fuoco, 'nel facile non c\'è fuoco (la salute non scende sotto il minimo)');
  // senza fare niente: il fuoco uccide
  const m = incendia(); vola2(m, 3000, 8 | 64);
  ok(m.abbattutoVolte >= 1, 'lasciato bruciare, l\'aereo è perso');
}
{
  const s = incendia(); vola2(s, 10, 8 | 64);
  vola2(s, 1, 8 | 64 | TASTO.SALTA);
  ok(s.salto && s.abbattutoVolte === 1 && s.passo < s.fermoFino, 'J col fuoco: lancio, aereo perso');
  let aperto = 0, fine = 0;
  for (let i = 0; i < 6000 && !s.salto.fine; i++) { passo(s, { sx: 0, sy: 0, b: 8 | 64 }); if (s.salto.aperto && !aperto) aperto = i; s.eventi.length = 0; }
  ok(aperto > 30 && s.salto.fine, `si apre il paracadute (dopo ${aperto} passi) e si tocca terra o mare`);
  ok(s.salto.y - 0 < 1, `a terra: quota ${s.salto.y.toFixed(1)}, ${s.salto.mare ? 'in mare' : 'a terra'}`);
  const salvato = s.salto.fine; vola2(s, 320, 8 | 64);
  ok(!s.salto && s.salute === 100 && s.passo > salvato, 'dopo 5 s ricompare in volo, salute piena');
  const a = incendia(), b = incendia();
  for (const z of [a, b]) { vola2(z, 10, 8 | 64); vola2(z, 1, 8 | 64 | TASTO.SALTA); vola2(z, 900, 8 | 64); }
  ok(improntaStato(a) === improntaStato(b), 'lancio: due voli uguali, stessa impronta');
  const basso = incendia(); basso.pos[1] = basso.suolo + 20; basso.pos[1] = 25; vola2(basso, 1, 8 | 64 | TASTO.SALTA);
  ok(!basso.salto, 'troppo vicino al suolo non ci si lancia');
  const sano = nuovaPartita(1, 'dogfight'); vola2(sano, 1, 8 | TASTO.SALTA);
  ok(!sano.salto, 'senza emergenza il tasto non fa niente');
}
// pilota col paracadute aperto: colpibile solo nelle difficoltà alte
{
  const scendi = diff => {
    const b = diff ? 8 | 64 : 8, s = incendia(); s.salute = 10; s.pos[1] = 1500; vola2(s, 10, b); vola2(s, 1, b | TASTO.SALTA);
    for (let i = 0; i < 6000 && !(s.salto && s.salto.aperto); i++) vola2(s, 1, b);
    return s;
  };
  const d = scendi(1), f = scendi(0);
  d.invulnerabileFino = 0; f.invulnerabileFino = 0;
  ferisci(d, 5, 0); ferisci(f, 5, 0);
  ok(d.salto.morto && d.salto.fine && d.salute === 0, 'difficile: un colpo sul pilota col paracadute aperto lo abbatte');
  ok(!f.salto.morto && !f.salto.fine, 'facile: il pilota resta invulnerabile');
  vola2(d, 200, 8 | 64);
  ok(!d.salto && d.salute === 100, 'dopo il colpo ricompare in volo');
}
// motore guasto, comandi più pigri, ammaraggio di fortuna
{
  const sano = nuovaPartita(1, 'dogfight'), glic = nuovaPartita(1, 'dogfight'), olio = nuovaPartita(1, 'dogfight');
  for (const s of [sano, glic, olio]) { vola2(s, 20); s.pos[1] = 1500; }
  glic.motore = 1; glic.salute = 30; olio.motore = 2; olio.salute = 30;
  let tosse = 0, vmin = 1e9; const vg = []; 
  for (let i = 0; i < 1200; i++) { for (const s of [sano, glic, olio]) { passo(s, { sx: 0, sy: 0, b: 8 | 64 | 1 }); } tosse += olio.eventi.filter(e => e === 'tosse').length; vmin = Math.min(vmin, olio.vel); for (const s of [sano, glic, olio]) { s.eventi.length = 0; s.salute = 30; s.pos[1] = 1500; } }
  ok(glic.vel < sano.vel - 5, `glicole: tira meno (${glic.vel.toFixed(0)} contro ${sano.vel.toFixed(0)} m/s col turbo)`);
  ok(tosse >= 3 && vmin < sano.vel - 8, `olio: perde colpi (${tosse} tosse in 20 s, velocità minima ${vmin.toFixed(0)})`);
  const a = nuovaPartita(1, 'dogfight'), b2 = nuovaPartita(1, 'dogfight'); vola2(a, 20); vola2(b2, 20); a.salute = 20; a.invulnerabileFino = 0;
  vola2(a, 40, 8 | 64); vola2(b2, 40, 8 | 64);
  const prima = (s, sy) => { for (let i = 0; i < 30; i++) passo(s, { sx: 0, sy, b: 8 | 64 }); s.eventi.length = 0; return Math.asin(Math.max(-1, Math.min(1, s.dir[1]))); };
  const aa = prima(a, 1) + prima(a, 1), bb = prima(b2, 1) + prima(b2, 1);
  ok(aa < bb * 0.95, `con la cellula malconcia la cabrata è più lenta (${aa.toFixed(3)} contro ${bb.toFixed(3)} rad)`);
  // ammaraggio: si cerca un punto di mare, si mette l'aereo a 1 m dall'acqua, piano e sotto la crociera
  const prova = (malconcio, scendi) => {
    const s = nuovaPartita(1, 'dogfight'); vola2(s, 20);
    let x = 0, z = 0, ok2 = false;
    for (let r = 100; r < 9000 && !ok2; r += 100) for (let k = 0; k < 16 && !ok2; k++) { x = s.pos[0] + Math.cos(k * 0.39) * r; z = s.pos[2] + Math.sin(k * 0.39) * r; if (quotaSuolo(s.terreno, x, z) < -3) ok2 = true; }
    if (!ok2) return null;
    if (malconcio) { s.motore = 1; s.salute = 30; s.invulnerabileFino = 1e9; s.guastoDeciso = 1; }
    s.pos[0] = x; s.pos[2] = z; s.vel = s.P.velCrociera * 0.8;
    // piano: a 1 m dall'acqua a muso livellato; ripido: da 500 m, stick a picchiare
    s.pos[1] = quotaSolida(s.terreno, x, z) + (scendi ? 500 : 1);
    let amm = 0, sch = 0;
    for (let i = 0; i < 5000; i++) { passo(s, { sx: 0, sy: scendi && s.dir[1] > -0.5 ? -1 : 0, b: 8 | 64 }); amm += s.eventi.filter(e => e === 'ammaraggio').length; sch += s.eventi.filter(e => e === 'schianto').length; s.eventi.length = 0; if (amm || sch) break; s.salute = malconcio ? 30 : s.salute; }
    return { amm, sch, s };
  };
  const m1 = prova(true, 0), m2 = prova(false, 0), m3 = prova(true, 1);
  ok(m1 && m1.amm === 1 && m1.sch === 0, 'ammaraggio: aereo malconcio, piano, sul mare: si posa e lo recuperano');
  ok(m2 && m2.sch === 1 && m2.amm === 0, 'aereo sano sul mare: schianto come prima');
  ok(m3 && m3.sch === 1 && m3.amm === 0, 'malconcio ma in picchiata ripida: schianto');
}
process.exit(errori ? 1 : 0);
