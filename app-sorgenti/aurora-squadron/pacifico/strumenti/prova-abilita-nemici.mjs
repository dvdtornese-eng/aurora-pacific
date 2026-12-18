// Prova da riga di comando dei PILOTI NEMICI PIÙ FURBI (16/12, rientra 18/12, voce IA, seconda parte): l'abilità di ogni Zero (novellino, normale,
// veterano), i gregari come bersagli, il rientro dei danneggiati, la virata che si indurisce oltre i 105 m/s (punto debole dello Zero) e la
// contraerea che prevede chi vola dritto. Simulazione pura, deterministica, in pochi secondi.
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-abilita-nemici.mjs
import { nuovaPartita, passo, TASTO } from '../src/sim/volo.js';
import { aggiungiGregario } from '../src/sim/gregari.js';
import { STATO, NEMICI, LIVELLI, zeroScuola } from '../src/sim/nemici.js';

let errori = 0;
const ok = (c, msg) => { if (!c) { console.error('  ✗ ' + msg); errori++; } else console.log('  ✓ ' + msg); };
const F = TASTO.FACILE;
const cmd = d => ({ sx: 0, sy: 0, b: F | (d ? TASTO.DIFFICILE : 0) });   // il livello dei nemici viene dal bit DIFFICILE del comando, ogni passo

// una partita di Dogfight portata al primo Zero in scena (il giocatore non muore: si prova il nemico, non la sua salute)
function conZero(seme, difficile = false, max = 60 * 40) {
  const s = nuovaPartita(seme, 'dogfight');
  for (let i = 0; i < max && !s.zeri.some(z => z.vivo); i++) { s.invulnerabileFino = 1e9; passo(s, cmd(difficile)); s.eventi.length = 0; s.lampi.length = 0; }
  return s;
}
// nel Dogfight i gregari non nascono da soli (sono un potenziamento o una missione): se ne aggiunge uno
const gregarioVivo = s => { if (!s.gregariVivi) aggiungiGregario(s); return s.stormo.find(a => a.gregario && a.vivo); };

console.log('l\'abilità dei piloti dell\'ondata');
{
  const conta = difficile => { const c = [0, 0, 0]; let senza = 0, tot = 0; const ev = {};
    for (let seme = 1; seme <= 40; seme++) {
      const s = nuovaPartita(seme, 'dogfight');
      for (let i = 0; i < 60 * 40 && !s.zeri.some(z => z.vivo); i++) { s.invulnerabileFino = 1e9; passo(s, cmd(difficile)); for (const e of s.eventi) ev[e] = (ev[e] | 0) + 1; s.eventi.length = 0; s.lampi.length = 0; }
      for (const z of s.zeri) { tot++; if (z.abilita === undefined) senza++; else c[z.abilita]++; }
    }
    return { c, senza, tot, ev };
  };
  const facile = conta(false), duro = conta(true);
  console.log('  facile', JSON.stringify(facile), '\n  difficile', JSON.stringify(duro));
  ok(facile.senza === 0 && duro.senza === 0, 'ogni Zero dell\'ondata ha la sua abilità (0 novellino, 1 normale, 2 veterano)');
  ok(facile.c[0] > 0 && duro.c[2] > 0, 'si vedono novellini nel livello facile e veterani nel difficile');
  ok(facile.c[0] / facile.tot > duro.c[0] / duro.tot && duro.c[2] / duro.tot > facile.c[2] / facile.tot, 'più novellini nel facile, più veterani nel difficile');
  ok(LIVELLI.every(l => Array.isArray(l.abilita) && l.abilita[0] + l.abilita[1] <= 1), 'le probabilità di ogni livello stanno in un solo tiro (novellini + veterani ≤ 1)');
  ok((facile.ev.ondataNovellini | 0) + (duro.ev.ondataVeterani | 0) > 0, 'la radio annuncia l\'ondata di novellini o di veterani (eventi ondataNovellini / ondataVeterani)');
}

console.log('la scuola di volo resta com\'era');
{
  const s = nuovaPartita(5, 'dogfight', { scuola: 1 });
  let strani = 0, n = 0; const chi = {};
  zeroScuola(s, s.pos[0] + 900, s.pos[1], s.pos[2], -1, 0, false);   // uno Zero della lezione, non docile: se ci fosse un'abilità a caso, qui si vedrebbe
  for (let i = 0; i < 60 * 60; i++) { s.invulnerabileFino = 1e9; passo(s, { sx: 0, sy: 0, b: F }); for (const z of s.zeri) { n++; const m = [z.abilita === 0 && 'novellino', z.abilita === 2 && 'veterano', z.vitt >= 0 && 'vittima', z.rientro && 'rientro'].filter(Boolean); if (m.length) { strani++; for (const k of m) chi[k] = (chi[k] | 0) + 1; } } s.eventi.length = 0; s.lampi.length = 0; }
  ok(!!s.scuola && n > 100 && strani === 0, `nella scuola nessuno Zero ha un'abilità, sceglie un gregario o rientra (${n} fotogrammi di Zero guardati; ${JSON.stringify(chi)})`);
}

console.log('i gregari come bersagli');
{
  // lo Zero è all'inseguimento a 1,5 km dal giocatore e a 250 m da un gregario: il normale cambia bersaglio, il novellino mai, il veterano sì anche da più lontano
  const prova = (abilita, ferito = false, distGreg = 250) => {
    const s = conZero(7); const z = s.zeri.find(q => q.vivo), g = gregarioVivo(s);
    for (const o of s.zeri) if (o !== z) o.vivo = 0;   // uno Zero solo: in coppia i ruoli (esca, cacciatore) hanno la precedenza
    if (!g) return null;
    if (ferito) g.salute = g.saluteMax * 0.4;
    const dxp = s.pos[0] - z.x, dzp = s.pos[2] - z.z;
    z.abilita = abilita; z.stato = STATO.INSEGUE; z.ruolo = 0; z.vitt = -1; z.asso = 0;
    g.x = z.x + 40 * (dzp > 0 ? 1 : -1); g.z = z.z + distGreg; g.y = z.y;   // il gregario sta a `distGreg` metri dallo Zero
    s.pos[0] = z.x + 1500; s.pos[2] = z.z; s.pos[1] = z.y;
    s.invulnerabileFino = 1e9;
    const ev = []; for (let i = 0; i < 20; i++) { passo(s, { sx: 0, sy: 0, b: F }); ev.push(...s.eventi); s.eventi.length = 0; s.lampi.length = 0; if (z.vitt >= 0) break; }
    return { vitt: z.vitt, id: g.id, ev };
  };
  const norm = prova(1), nov = prova(0), vet = prova(2, false, 1100), vetFerito = prova(2, true, 1550);
  console.log('  ', JSON.stringify({ norm, nov, vet, vetFerito }));
  ok(norm && norm.vitt === norm.id, 'lo Zero normale a 1,5 km dal giocatore e 250 m da un gregario attacca il gregario');
  ok(nov && nov.vitt === -1, 'il novellino non cambia mai bersaglio: guarda solo il giocatore');
  ok(norm && norm.ev.includes('gregarioAttaccato'), 'la radio dei gregari lo dice (evento gregarioAttaccato)');
  ok(vet && vet.vitt === vet.id, 'il veterano sceglie un gregario anche a 1,1 km (soglia 0,85 della distanza dal giocatore)');
  ok(vetFerito && vetFerito.vitt === vetFerito.id, 'e un gregario già ferito quasi sempre (soglia 1,1: anche più lontano del giocatore)');
}

console.log('i danneggiati rientrano alla base');
{
  const s = conZero(11); const z = s.zeri.find(q => q.vivo);
  z.abilita = 1; z.stato = STATO.INSEGUE; z.ruolo = 0; z.asso = 0; z.salute = 1; z.fuggito = 0; z.rientro = 0;
  const ev = [];
  for (let i = 0; i < 600 && !z.rientro; i++) { s.invulnerabileFino = 1e9; passo(s, { sx: 0, sy: 0, b: F }); ev.push(...s.eventi); s.eventi.length = 0; s.lampi.length = 0; }
  ok(z.rientro === 1 && z.stato === STATO.FUGGE, 'uno Zero molto danneggiato non torna all\'attacco: rientra (z.rientro, stato FUGGE)');
  ok(ev.includes('zeroRientro'), 'la radio lo dice (evento zeroRientro)');
  const B = s.arena || s.terreno.base, d0 = Math.hypot(B.cx - z.x, B.cz - z.z);
  for (let i = 0; i < 900 && z.vivo; i++) { s.invulnerabileFino = 1e9; passo(s, { sx: 0, sy: 0, b: F }); s.eventi.length = 0; s.lampi.length = 0; }
  const d1 = Math.hypot(B.cx - z.x, B.cz - z.z);
  ok(!z.vivo || d1 < Math.max(d0, 900) , `e si avvicina alla base (da ${d0.toFixed(0)} a ${d1.toFixed(0)} m dal centro)`);
}

console.log('il punto debole dello Zero: la virata si indurisce oltre i 105 m/s');
{
  ok(NEMICI.velDura > NEMICI.velZero && NEMICI.velDura < NEMICI.velFuga, `velDura (${NEMICI.velDura}) sta tra la velocità di crociera (${NEMICI.velZero}) e quella di fuga (${NEMICI.velFuga}): il volo normale non cambia`);
  // due Zero identici, uno a 92 m/s e uno a 140: dopo mezzo secondo di virata il lento ha girato più del veloce
  const gira = vel => {
    const s = conZero(13); const z = s.zeri.find(q => q.vivo);
    z.abilita = 1; z.asso = 0; z.stato = STATO.INSEGUE; z.ruolo = 0; z.x = s.pos[0]; z.z = s.pos[2] - 700; z.y = s.pos[1];
    z.fx = 1; z.fy = 0; z.fz = 0;   // vola di traverso rispetto al giocatore: deve girarsi di 90°
    const f0 = [z.fx, z.fz];
    for (let i = 0; i < 30; i++) { s.invulnerabileFino = 1e9; z.vel = vel; passo(s, { sx: 0, sy: 0, b: F }); s.eventi.length = 0; s.lampi.length = 0; }
    return Math.acos(Math.max(-1, Math.min(1, (z.fx * f0[0] + z.fz * f0[1]) / (Math.hypot(z.fx, z.fz) || 1))));
  };
  const lento = gira(92), veloce = gira(140);
  console.log('  angolo girato in 0,5 s: a 92 m/s', lento.toFixed(3), 'rad, a 140 m/s', veloce.toFixed(3), 'rad');
  ok(veloce < lento * 0.8, 'a 140 m/s lo Zero gira meno di quanto gira a 92 (virata ridotta di quasi la metà)');
}

console.log('la contraerea prevede chi vola dritto');
{
  const dritto = zig => {
    const s = nuovaPartita(3, 'esplora'); let max = 0;
    for (let i = 0; i < 60 * 25; i++) { s.invulnerabileFino = 1e9; passo(s, { sx: zig ? (Math.floor(i / 20) % 2 ? 100 : -100) : 0, sy: 0, b: F }); max = Math.max(max, s.dritto | 0); s.eventi.length = 0; s.lampi.length = 0; }
    return max;
  };
  const d = dritto(false), z = dritto(true);
  console.log('  s.dritto massimo: dritto', d, 'a zigzag', z);
  ok(d > 180, `chi vola dritto da più di 3 s è «dritto» per le batterie (${d} > 180 passi)`);
  ok(z < 120, `chi fa zigzag no (${z} < 120)`);
}

console.log(errori ? `\n${errori} controlli falliti` : '\ntutto bene');
process.exit(errori ? 1 : 0);
