// Prova da riga di comando delle manovre delle navi (regole 43): zig-zag evasivo con una bomba in arrivo, ritorno al posto,
// cannoni di bordo sul mare contro chi vola basso, determinismo, niente cambi dove non c'è minaccia.
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-navi-manovre.mjs
import { nuovaPartita, passo, improntaStato } from '../src/sim/volo.js';
import { TIPI_NAVE } from '../src/sim/navi.js';

let errori = 0;
const ok = (c, msg) => { if (!c) { console.error('  ✗ ' + msg); errori++; } else console.log('  ✓ ' + msg); };
const F = 8 | 0;
const cac = s => s.navi.findIndex(n => n.tipo === 2 && n.squadra === 0 && n.vivo);

console.log('zig-zag');
{
  const a = nuovaPartita(1), b = nuovaPartita(1);
  const k = cac(a), n = a.navi[k], m = b.navi[k];
  let maxRot = 0, maxDev = 0, cambi = 0, ultimo = 0;
  for (let i = 0; i < 60 * 120; i++) {
    for (const s of [a, b]) { s.pos[1] = 1200; s.pos[0] = 30000; s.pos[2] = 30000; s.invulnerabileFino = 1e9; }
    // una bomba finta in discesa sopra la nave (solo nella prima metà), solo in `a`
    if (i === 60) a.ordigni.push({ t: 0, x: n.x + 200, y: 800, z: n.z, vx: 0, vy: -1, vz: 0, fine: 1e9 });
    if (i < 60 * 40 && i > 60) { const o = a.ordigni[a.ordigni.length - 1]; if (o && o.y < 700) { o.y = 800; o.vy = -1; o.x = n.x + 200; o.z = n.z; } }
    if (i === 60 * 40) a.ordigni.length = 0;
    passo(a, { sx: 0, sy: 0, b: F }); passo(b, { sx: 0, sy: 0, b: F });
    maxRot = Math.max(maxRot, Math.abs(n.rot)); maxDev = Math.max(maxDev, Math.abs(n.dev));
    const sg = Math.sign(n.rot); if (sg && ultimo && sg !== ultimo) cambi++; if (sg) ultimo = sg;
    a.eventi.length = 0; a.lampi.length = 0; b.eventi.length = 0; b.lampi.length = 0;
  }
  console.log(`  cacciatorpediniere: rotazione max ${maxRot.toFixed(2)} rad, scarto max ${maxDev.toFixed(1)} m, inversioni ${cambi}`);
  ok(maxRot > 0.2 && maxRot <= 0.43, 'la prua gira di oltre 11° e mai oltre 24°');
  ok(cambi >= 1 && maxDev > 3 && maxDev < 70, 'zig-zag vero: inversioni e scarto laterale contenuto');
  ok(Math.abs(n.dev) < 1 && Math.abs(n.rot) < 0.02, `a fine allarme torna al posto (scarto ${n.dev.toFixed(2)} m, rot ${n.rot.toFixed(3)})`);
  ok(m.dev === 0 && m.rot === 0, 'senza minaccia la nave non manovra');
  const d = Math.hypot(n.fx, n.fz); ok(Math.abs(d - 1) < 1e-6, 'la prua resta un vettore unitario');
}

console.log('cannoni di bordo sul mare');
{
  const run = () => {
    const s = nuovaPartita(1), ev = { cannone: 0, colonne: 0 };
    const n = s.navi.find(x => x.tipo === 1 && x.squadra === 0);
    for (let i = 0; i < 60 * 40; i++) {
      s.pos[0] = n.x + 800; s.pos[2] = n.z; s.pos[1] = 60; s.invulnerabileFino = 1e9;
      passo(s, { sx: 0, sy: 0, b: F });
      for (const e of s.eventi) if (e === 'cannone') ev.cannone++;
      for (const l of s.lampi) if (l.tipo === 'colonnaMare') ev.colonne++;
      s.eventi.length = 0; s.lampi.length = 0;
    }
    return [ev, improntaStato(s)];
  };
  const [a, ia] = run(), [b, ib] = run();
  console.log('  ', JSON.stringify(a));
  ok(a.cannone >= 3 && a.colonne >= 3, 'chi vola basso vicino a una nave prende colpi che cadono in mare');
  ok(ia === ib, 'stessa partita, stessa impronta');
}

console.log('in alto, nessun colpo sul mare');
{
  const s = nuovaPartita(1), n = s.navi.find(x => x.tipo === 1 && x.squadra === 0); let c = 0;
  for (let i = 0; i < 60 * 30; i++) {
    s.pos[0] = n.x + 800; s.pos[2] = n.z; s.pos[1] = 900; s.invulnerabileFino = 1e9;
    passo(s, { sx: 0, sy: 0, b: F });
    for (const l of s.lampi) if (l.tipo === 'colonnaMare') c++;
    s.eventi.length = 0; s.lampi.length = 0;
  }
  ok(c === 0, 'a 900 m niente colonne d\'acqua');
}
console.log(errori ? `\n${errori} errori` : '\ntutto bene');
process.exit(errori ? 1 : 0);
