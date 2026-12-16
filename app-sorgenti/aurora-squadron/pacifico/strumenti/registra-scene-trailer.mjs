// Registra una scena del trailer di gameplay (v2): un volo di MISSIONE giocato da un pilota automatico, con i «momenti» annotati
// come fa il gioco (main.js segnaMomento). Serve a filma-trailer.mjs. Non fa parte del gioco.
//   node strumenti/registra-scene-trailer.mjs <missione> <modo: caccia|bombe> [semi=6] [passi=9000] > /tmp/trailer2/scena.json
//   modo bombe: il bot dell'attacco alle portaerei (stessa logica di prova-finale-browser.mjs, ma senza teletrasporto: il registro si rivede).
import { nuovaPartita, passo, improntaStato } from '../src/sim/volo.js';
import { nuovoRegistro, annota } from '../src/registro.js';
import { creaPilota, ABILITA } from './pilota-auto.mjs';
import { MISSIONE } from '../src/sim/missioni.js';
import { TEATRI } from '../src/sim/mondo.js';
const [MIS, MODO = 'caccia'] = process.argv.slice(2);
const N = +process.argv[4] || 6, PASSI = +process.argv[5] || 9000, SEME0 = +process.argv[6] || 1;
const PESO = { 3: 4, 2: 3, 1: 2, 4: 1 };
const cl = (v, a, z) => Math.min(z, Math.max(a, v));
const norm = v => { const l = Math.hypot(v[0], v[1], v[2]) || 1; return [v[0] / l, v[1] / l, v[2] / l]; };
const cr = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];

// il bombardiere automatico: sceglie la nave grossa più vicina, passate a 250 m, bombe in anticipo, poi razzi
function creaBombardiere() {
  const ap = { passi: 0, modo: 'fuori', nave: null };
  return s => {
    ap.passi++;
    if (MODO === 'sbarco' && !(s.ord && s.ord.b + s.ord.g + s.ord.r > 0)) return null;   // finite le armi: si torna a cacciare gli Zero
    const bersagli = MODO === 'sbarco' ? (s.batterieCosta || []) : s.navi;
    if (!ap.nave || !ap.nave.vivo) { ap.nave = null; let m0 = 1e18; for (const x of bersagli) if (x.vivo && (MODO === 'sbarco' || (x.squadra === 0 && (MODO === 'navi' || x.tipo === 0)))) { const d = (x.x - s.pos[0]) ** 2 + (x.z - s.pos[2]) ** 2; if (d < m0) { m0 = d; ap.nave = x; } } }
    const n0 = ap.nave; if (!n0) return null;
    const Tl = Math.sqrt(2 * Math.max(s.pos[1] - 8, 1) / 9.8), vs = n0.vel || 7;
    const n = { x: n0.x + (n0.fx || 0) * vs * Tl, z: n0.z + (n0.fz || 0) * vs * Tl };
    const dh = Math.hypot(n.x - s.pos[0], n.z - s.pos[2]), ant = s.vel * Tl, quota = cl(250 + (dh - ant - 400) * 0.45, 250, 1500);
    if (dh < ant - 100 && ap.modo === 'dentro') ap.modo = 'fuori'; else if (dh > ant + 450 && ap.modo === 'fuori') ap.modo = 'dentro';
    let mx = n.x, mz = n.z;
    if (ap.modo === 'fuori') { const ux = (s.pos[0] - n.x) / (dh || 1), uz = (s.pos[2] - n.z) / (dh || 1); mx = n.x + ux * (ant + 900); mz = n.z + uz * (ant + 900); }
    const F = norm(s.dir), R = norm(cr(F, [0, 1, 0]));
    const d = norm([mx - s.pos[0], quota - s.pos[1], mz - s.pos[2]]);
    const r = d[0] * R[0] + d[1] * R[1] + d[2] * R[2], f = d[0] * F[0] + d[1] * F[1] + d[2] * F[2];
    const sx = f < 0 && Math.abs(r) < 0.2 ? 100 : cl(Math.round(r * 260), -100, 100);
    const sy = cl(Math.round(100 * (cl((quota - s.pos[1]) / 500, -0.4, 0.25) - s.dir[1])), -100, 100);
    const h = s.pos[1] - 8; let b = 0;
    if (s.ord && f > 0.95 && Math.abs(r) < 0.06 && ap.modo === 'dentro' && Math.abs(dh - ant) < 18 && h < 340 && h > 60 && ap.passi % 45 === 0) {
      if (s.ord.b > 0) b = 4096; else if (s.ord.r > 0) b = 16384;
    }
    return { sx, sy, b: b | (s.vel < 95 ? 2 : 0) };
  };
}

// la scorta ai mezzi da sbarco: in orbita bassa (80 m) attorno ai mezzi vivi, per riprenderli da vicino; se uno Zero è a meno di 700 m si combatte
function creaScorta() {
  let th = 0;
  return s => {
    const v = (s.sbarchi || []).filter(m => m.vivo && !m.sbarcato); if (!v.length) return null;
    for (const z of s.zeri || []) if (z.vivo && (z.x - s.pos[0]) ** 2 + (z.y - s.pos[1]) ** 2 + (z.z - s.pos[2]) ** 2 < 700 * 700) return null;
    let cx = 0, cz = 0; for (const m of v) { cx += m.x; cz += m.z; } cx /= v.length; cz /= v.length;
    th += 0.0035;
    const mx = cx + 420 * Math.cos(th), mz = cz + 420 * Math.sin(th), quota = 90;
    const F = norm(s.dir), R = norm(cr(F, [0, 1, 0])), d = norm([mx - s.pos[0], quota - s.pos[1], mz - s.pos[2]]);
    const r = d[0] * R[0] + d[1] * R[1] + d[2] * R[2], f = d[0] * F[0] + d[1] * F[1] + d[2] * F[2];
    const sx = f < 0 && Math.abs(r) < 0.2 ? 100 : cl(Math.round(r * 220), -100, 100);
    const sy = cl(Math.round(100 * (cl((quota - s.pos[1]) / 400, -0.3, 0.2) - s.dir[1])), -100, 100);
    return { sx, sy, b: s.vel < 80 ? 2 : 0 };
  };
}
const voli = [];
for (let seme = SEME0; seme < SEME0 + N; seme++) {
  const s = nuovaPartita(seme, 'dogfight', { missione: MIS, aereo: 'p51' });
  // come nuovoVolo() del gioco: il cielo della missione (o del teatro) e il seme del tempo, che la simulazione legge (turbolenza, vento)
  s.semeMeteo = 1; s.cielo = MISSIONE[MIS].cielo || TEATRI[s.terreno.teatro].cielo;
  const caccia = creaPilota(ABILITA.bravo, seme), scorta = MODO === 'scorta' ? creaScorta() : null, bomb = (MODO === 'bombe' || MODO === 'navi' || MODO === 'sbarco') ? creaBombardiere() : null;
  const reg = nuovoRegistro(seme); reg.modalita = 'dogfight'; reg.aereo = 'p51'; reg.missione = MIS; reg.meteo = 1; reg.momenti = [];
  let ultimoVicino = -1e9, i = 0;
  let fineDa = -1;   // dopo la vittoria si continua un po': l'affondamento e i fumi si vedono dopo, non nel momento del colpo
  for (; i < PASSI; i++) {
    if ((s.esito || s.finitoAl >= 0) && fineDa < 0) fineDa = i; if (fineDa >= 0 && i - fineDa > (+process.env.EXTRA || 1200)) break;
    const c = (scorta && scorta(s)) || (bomb && bomb(s)) || caccia(s); annota(reg, c); passo(s, c);
    if (process.env.DBG && i % 300 === 0) console.error(i, s.pos.map(Math.round).join(","), Math.round(s.vel), "salute", Math.round(s.salute), "ord", JSON.stringify(s.ord), "navi", s.navi.filter(n => n.vivo && n.squadra === 0 && n.tipo === 0).map(n => Math.round(n.salute) + "/" + n.saluteMax).join(" "));
    for (const e of s.eventi) { const t = e === 'abbattuto' ? 1 : e === 'affondata' ? 2 : e === 'affondataPortaerei' ? 3 : 0; if (t) reg.momenti.push([s.passo, t]); }
    s.eventi.length = 0; s.lampi.length = 0;
    if ((i & 7) === 0 && s.passo - ultimoVicino >= 480) for (const z of s.zeri || []) if (z.vivo && (z.x - s.pos[0]) ** 2 + (z.y - s.pos[1]) ** 2 + (z.z - s.pos[2]) ** 2 < 4900) { ultimoVicino = s.passo; reg.momenti.push([s.passo, 4]); break; }
  }
  reg.impronta = improntaStato(s);
  const forza = reg.momenti.reduce((n, m) => n + PESO[m[1]], 0);
  console.error(`${MIS} seme ${seme}: ${reg.passi} passi, ${reg.momenti.length} momenti (${reg.momenti.map(m => m[1]).join('')}), forza ${forza}, esito ${s.esito}, salute ${Math.round(s.salute)}, portaerei ${s.portaereiGiu || 0}, sbarcati ${s.sbarcati || 0}/${(s.sbarchi || []).length}, batterie giù ${s.batterieGiu || 0}`);
  voli.push({ forza, reg });
}
voli.sort((a, b) => b.forza - a.forza);
process.stdout.write(JSON.stringify(voli.slice(0, 2).map(v => v.reg)));
