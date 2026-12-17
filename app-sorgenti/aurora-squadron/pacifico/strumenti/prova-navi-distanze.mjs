// Prova: le navi non si compenetrano mai (17/12, Davide: «alcune navi si intersecavano e andavano insieme»).
// Ogni scafo è una capsula (segmento lungo la prua, mezza larghezza LARGHEZZA); per ogni scenario/teatro (seme 1..12), nel volo
// libero e nel Dogfight (arena), per 30 minuti di gioco, nessuna coppia di navi vive deve avere le capsule a meno di MARGINE.
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-navi-distanze.mjs
import { nuovaPartita } from '../src/sim/volo.js';
import { muoviNavi, TIPI_NAVE } from '../src/sim/navi.js';
const LARGHEZZA = [16, 12, 7, 9], MARGINE = 20;   // m: portaerei, incrociatore, cacciatorpediniere, trasporto; spazio libero tra gli scafi
let errori = 0, peggio = 1e9, righe = [];
function segmenti(n) { const h = TIPI_NAVE[n.tipo].lungo / 2; return [n.x - n.fx * h, n.z - n.fz * h, n.x + n.fx * h, n.z + n.fz * h]; }
function dSeg(a, b) {   // distanza minima tra due segmenti 2D
  const p = (x, z, s) => { const dx = s[2] - s[0], dz = s[3] - s[1], l = dx * dx + dz * dz || 1; let t = ((x - s[0]) * dx + (z - s[1]) * dz) / l; t = Math.max(0, Math.min(1, t)); return Math.hypot(x - s[0] - t * dx, z - s[1] - t * dz); };
  const inter = (() => { const d = (a[2] - a[0]) * (b[3] - b[1]) - (a[3] - a[1]) * (b[2] - b[0]); if (!d) return false; const t = ((b[0] - a[0]) * (b[3] - b[1]) - (b[1] - a[1]) * (b[2] - b[0])) / d, u = ((b[0] - a[0]) * (a[3] - a[1]) - (b[1] - a[1]) * (a[2] - a[0])) / d; return t >= 0 && t <= 1 && u >= 0 && u <= 1; })();
  return inter ? 0 : Math.min(p(a[0], a[1], b), p(a[2], a[3], b), p(b[0], b[1], a), p(b[2], b[3], a));
}
// casi: quieto (rotta sola), assedio (il giocatore vicino: il comandante stringe le scorte), bombe (zig-zag ovunque), feriti (navi che rallentano)
// RAPIDA=1 (la build): due teatri, pochi minuti, solo i casi con manovre; senza, tutti i 12 teatri
const RAPIDA = !!process.env.RAPIDA;
for (const seme of RAPIDA ? [1, 6] : [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]) for (const modo of RAPIDA ? ['esplora'] : ['esplora', 'dogfight']) for (const caso of RAPIDA ? ['assedio', 'feriti'] : ['quieto', 'assedio', 'bombe', 'feriti']) {
  const s = nuovaPartita(seme, modo);
  let min = 1e9, chi = '';
  if (caso === 'feriti') s.navi.forEach((n, k) => { if (k % 3 === 0) { n.salute *= 0.3; n.scudo = 0; } });
  for (let i = 0; i < 60 * (RAPIDA ? 240 : caso === 'quieto' ? 1800 : 900); i++) {
    s.passo = i; s.fermoFino = caso === 'assedio' ? -1 : 1e9; s.pos[0] = 99999; s.pos[1] = 300; s.pos[2] = 0; s.ordigni = []; s.cadute = [];
    if (caso === 'assedio') { const n = s.navi[0]; s.pos[0] = n.x; s.pos[2] = n.z; }
    if (caso === 'bombe' && (i >> 10) % 2 === 0) for (const n of s.navi) s.ordigni.push({ x: n.x + 150, y: 400, z: n.z, vx: 0, vy: -20, vz: 0 });
    muoviNavi(s);
    if (i % 20) continue;
    const v = s.navi.filter(n => n.vivo && !n.dorm);
    for (let a = 0; a < v.length; a++) { const A = segmenti(v[a]); for (let b = a + 1; b < v.length; b++) {
      const d = dSeg(A, segmenti(v[b])) - LARGHEZZA[v[a].tipo] - LARGHEZZA[v[b].tipo];
      if (d < min) { min = d; chi = `${i / 60 | 0}s ${v[a].tipo}@f${v[a].flottiglia} / ${v[b].tipo}@f${v[b].flottiglia}`; } } }
  }
  peggio = Math.min(peggio, min);
  if (min < MARGINE) { errori++; righe.push(`  MALE seme ${seme} ${modo} ${caso}: scafi a ${min.toFixed(0)} m (${chi})`); }
}
console.log(righe.join('\n') || '  ok: nessuna coppia di scafi a meno di ' + MARGINE + ' m');
console.log('  distanza minima tra scafi su tutti i casi: ' + peggio.toFixed(0) + ' m');
if (errori) { console.error(errori + ' casi con navi troppo vicine'); process.exit(1); }
