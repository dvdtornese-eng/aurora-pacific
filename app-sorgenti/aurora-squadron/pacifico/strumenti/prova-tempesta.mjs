// Prova da riga di comando dei TEMPORALI nella simulazione (16/12, rientra 18/12, voce ME, regole 136): le missioni col cielo da tempesta (`cielo.livello` 3) hanno tre celle di
// temporale dentro l'arena (`celleTempesta`) e, dentro e intorno a una cella, l'aria sale e scende e spinge di lato (`raffica`): l'aereo ne è portato, con una spinta che
// dipende solo dal passo (deterministica). Le altre missioni non hanno celle e volano come prima. Simulazione pura.
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-tempesta.mjs
import { nuovaPartita, passo, improntaStato } from '../src/sim/volo.js';
import { celleTempesta, raffica, ARENA } from '../src/sim/mondo.js';
import { MISSIONI } from '../src/sim/missioni.js';

let errori = 0;
const ok = (c, msg) => { if (!c) { console.error('  ✗ ' + msg); errori++; } else console.log('  ✓ ' + msg); };

// 1. le celle: tre, dentro l'arena, del raggio giusto, sempre le stesse per lo stesso seme e diverse per un altro
{
  const a = celleTempesta(7, ARENA), b = celleTempesta(7, ARENA), c = celleTempesta(8, ARENA);
  ok(a.length === 3 && a.every(k => k.r >= 650 && k.r <= 1050), 'tre celle, raggio tra 650 e 1050 m');
  ok(a.every(k => Math.hypot(k.x - ARENA.cx, k.z - ARENA.cz) <= ARENA.raggio * 0.7 + 1), 'i centri stanno dentro l\'arena (entro il 70% del raggio)');
  ok(JSON.stringify(a) === JSON.stringify(b) && JSON.stringify(a) !== JSON.stringify(c), 'stesso seme, stesse celle; seme diverso, celle diverse');
}

// 2. la raffica: nulla lontano dalle celle, piena al centro, solo funzione del passo (deterministica), limitata
{
  const c = celleTempesta(7, ARENA)[0], celle = [c];
  const fuori = raffica(celle, c.x + c.r * 1.7, c.z, 600); const k0 = fuori.k, v0 = Math.abs(fuori.vy) + Math.abs(fuori.vx) + Math.abs(fuori.vz);
  const dentro = raffica(celle, c.x, c.z, 600); const k1 = dentro.k;
  ok(k0 === 0 && v0 === 0, 'oltre 1,6 raggi dal centro l\'aria è ferma (k 0, raffica 0)');
  ok(k1 === 1, 'al centro della cella k vale 1');
  let max = 0, a = [];
  for (let n = 0; n < 3000; n++) { const r = raffica(celle, c.x, c.z, n); max = Math.max(max, Math.abs(r.vy), Math.hypot(r.vx, r.vz)); if (n < 5) a.push(r.vy.toFixed(6)); }
  const b = []; for (let n = 0; n < 5; n++) b.push(raffica(celle, c.x, c.z, n).vy.toFixed(6));
  ok(max > 4 && max < 10.1, `la raffica su-giù arriva a qualche m/s e non oltre 10 (massimo ${max.toFixed(1)} m/s)`);
  ok(a.join() === b.join(), 'la raffica dipende solo dal passo: due letture, stessi numeri');
  // k scende piano dal centro: a mezzo raggio è 1, a 1,6 raggi è 0, in mezzo è tra 0 e 1
  const km = raffica(celle, c.x + c.r * 1.05, c.z, 10).k;
  ok(km > 0 && km < 1, `tra mezzo raggio e 1,6 raggi la spinta sfuma (k ${km.toFixed(2)} a 1,05 raggi)`);
}

// 3. le missioni: chi ha il cielo da tempesta ha le celle, gli altri no
{
  const tempesta = MISSIONI.filter(m => m.cielo && m.cielo.livello >= 3), calme = MISSIONI.filter(m => !m.cielo || m.cielo.livello < 3);
  ok(tempesta.length > 0 && calme.length > 0, `ci sono missioni da tempesta (${tempesta.length}) e missioni senza`);
  const t = nuovaPartita(1, 'esplora', { missione: tempesta[0].id }), c = nuovaPartita(1, 'esplora', { missione: calme[0].id });
  ok(t.tempesta && t.tempesta.length === 3 && t.turb === 0, `${tempesta[0].id}: tre celle e turbolenza a zero all'inizio`);
  ok(c.tempesta === null, `${calme[0].id}: nessuna cella`);
  // nelle operazioni pari, dalla terza, anche il posto 3 è un temporale del mattino
  const pari = MISSIONI.filter((m, i) => i >= 20 && i % 10 === 3 && (Math.floor(i / 10) + 1) % 2 === 0);
  ok(pari.length > 0 && pari.every(m => m.cielo && m.cielo.livello >= 3 && m.cielo.ora === 9.5), `le missioni al posto 3 delle operazioni pari dalla terza hanno il temporale del mattino (${pari.map(m => m.id).join(', ')})`);
}

// 4. il volo: dentro la cella l'aereo è portato, e due voli uguali danno lo stesso risultato; fuori dalla cella non cambia nulla
{
  const id = MISSIONI.find(m => m.cielo && m.cielo.livello >= 3).id;
  const vola = (dentro, passi = 600) => {
    const s = nuovaPartita(1, 'esplora', { missione: id }); s.invulnerabileFino = 1e9;
    const c = s.tempesta[0];
    s.pos[0] = dentro ? c.x : c.x + c.r * 3; s.pos[2] = dentro ? c.z : c.z + c.r * 3; s.pos[1] = 500; s.vel = 80; s.dir[0] = 1; s.dir[1] = 0; s.dir[2] = 0;
    let turbMax = 0, y0 = s.pos[1], yMax = 0;
    for (let i = 0; i < passi; i++) { passo(s, { sx: 0, sy: 0, b: 0 }); turbMax = Math.max(turbMax, s.turb); yMax = Math.max(yMax, Math.abs(s.pos[1] - y0)); }
    return { s, turbMax, yMax, imp: improntaStato(s) };
  };
  const a = vola(true), b = vola(true), f = vola(false);
  ok(a.turbMax > 0.5, `dentro la cella la turbolenza sale (${a.turbMax.toFixed(2)})`);
  ok(a.yMax > 3, `dentro la cella la quota si sposta di qualche metro (${a.yMax.toFixed(1)} m in 10 s)`);
  ok(f.turbMax === 0 && f.s.turb === 0, 'lontano dalle celle turbolenza zero');
  ok(a.imp === b.imp, 'due voli uguali nella stessa cella finiscono nello stesso stato (deterministica)');
  ok(a.imp !== f.imp, 'dentro e fuori dalla cella il risultato è diverso (la turbolenza fa parte della simulazione: per questo c\'è una versione delle regole)');
}

console.log(errori ? `\n${errori} controlli falliti` : '\ntutto ok');
process.exit(errori ? 1 : 0);
