// Registra un appontaggio sulla portaerei americana giocato da un pilota automatico, a partire dal volo libero (nessun teletrasporto:
// il registro si rivede). Serve al trailer di gameplay v2 (filma-trailer.mjs). Non fa parte del gioco.
//   node strumenti/registra-appontaggio-trailer.mjs [seme=1] [passi=9000] > /tmp/trailer2/appontaggio.json
import { nuovaPartita, passo, improntaStato, TASTO } from '../src/sim/volo.js';
import { nuovoRegistro, annota } from '../src/registro.js';
import { AEREI } from '../src/sim/aerei-dati.js';
import { TEATRI, quotaSuolo, PORTAEREI } from '../src/sim/mondo.js';
const seme = +process.argv[2] || 1, PASSI = +process.argv[3] || 9000, RUOTE = AEREI.p51.ruote, OLTRE = 66;
const cl = (v, a, z) => Math.min(z, Math.max(a, v));
const pista = s => { const p = s.terreno.piste[4], dx = p.bx - p.ax, dz = p.bz - p.az, L = Math.sqrt(dx * dx + dz * dz); return { p, L, ux: dx / L, uz: dz / L }; };
const s = nuovaPartita(seme, 'esplora', { aereo: 'p51' });
s.semeMeteo = 1; s.cielo = TEATRI[s.terreno.teatro].cielo;   // come nuovoVolo() del gioco
const reg = nuovoRegistro(seme); reg.meteo = 1; reg.modalita = 'esplora'; reg.aereo = 'p51'; reg.momenti = [];
let fase = 'avvicina', cavo = -1;
for (let i = 0; i < PASSI && s.finitoAl < 0; i++) {
  const g = pista(s);
  const d = (g.p.ax - s.pos[0]) * g.ux + (g.p.az - s.pos[2]) * g.uz;                 // metri alla poppa lungo l'asse
  const lat = -(s.pos[0] - g.p.ax) * g.uz + (s.pos[2] - g.p.az) * g.ux;              // lato rispetto all'asse
  const hc = s.pos[1] - (g.p.quota + RUOTE);
  const rot = s.dir[0] * g.uz - s.dir[2] * g.ux;                                      // rotta rispetto all'asse (sen)
  let c;
  if (s.rulla) c = { sx: 0, sy: 0, b: 0 };
  else if (fase === 'avvicina') {
    // verso un punto 2200 m dietro la poppa sull'asse, a 160 m sul ponte; quando è vicino e allineato si passa alla discesa
    const tx = g.p.ax - g.ux * 6000, tz = g.p.az - g.uz * 6000, ty = g.p.quota + RUOTE + 0.0612 * 6066;
    const dx = tx - s.pos[0], dz = tz - s.pos[2], dist = Math.hypot(dx, dz);
    const F = [s.dir[0], s.dir[2]], hf = Math.hypot(F[0], F[1]) || 1, fx = F[0] / hf, fz = F[1] / hf;
    const r = (dx * -fz + dz * fx) / (dist || 1), f = (dx * fx + dz * fz) / (dist || 1);   // r > 0: a destra? (si prova)
    let sx = cl(Math.round(r * 220), -100, 100); if (f < 0 && Math.abs(r) < 0.3) sx = 100;
    const sy = cl(Math.round(100 * (cl((ty - s.pos[1]) / 400, -0.2, 0.1) - s.dir[1])), -100, 100);
    c = { sx, sy, b: s.vel < 70 ? TASTO.TURBO : 0 };
    if (dist < 600 && d > 5000 && Math.abs(lat) < 500) fase = 'discesa';
  } else {
    const pend = 0.0612;
    const voluta = cl(-pend + (pend * (d + OLTRE) - hc) / 120, -0.14, 0.04);
    const voluta2 = cl(0.012 * lat, -0.12, 0.12);
    c = { sx: cl(Math.round(150 * (rot - voluta2)), -60, 60), sy: cl(Math.round(100 * (voluta - s.dir[1])), -100, 100), b: s.vel < 58 ? TASTO.TURBO : s.vel > (d < 2500 ? 64 : 80) ? TASTO.FRENO : 0 };
  }
  annota(reg, c); passo(s, c);
  for (const e of s.eventi) { if (e === 'cavo') { reg.momenti.push([s.passo, 3]); cavo = s.passo; } else if (e === 'abbattuto') reg.momenti.push([s.passo, 1]); }
  if (process.env.DBG && i % 300 === 0) console.error(i, fase, s.pos.map(Math.round).join(','), Math.round(s.vel), 'd', Math.round(d), 'lat', Math.round(lat), 'hc', Math.round(hc));
  s.eventi.length = 0; s.lampi.length = 0;
  if (cavo >= 0 && s.passo - cavo > 420) break;
  if (s.schianto) break;
}
reg.impronta = improntaStato(s);
// la terra intorno alla nave (anello 250-600 m): se la portaerei passa vicino a un'isola il ponte spunta fra spiaggia e vegetazione
let terra = 0, tot = 0; for (let k = 0; k < 24; k++) for (const r of [250, 400, 600]) { tot++; if (quotaSuolo(s.terreno, PORTAEREI.x + r * Math.cos(k * Math.PI / 12), PORTAEREI.z + r * Math.sin(k * Math.PI / 12)) > -1.5) terra++; }
console.error(`appontaggio seme ${seme}: ${reg.passi} passi, fase ${fase}, cavo ${cavo}, rulla ${s.rulla}, salute ${Math.round(s.salute)}, punti di terra intorno alla nave ${terra}/${tot}`);
process.stdout.write(JSON.stringify([reg]));
