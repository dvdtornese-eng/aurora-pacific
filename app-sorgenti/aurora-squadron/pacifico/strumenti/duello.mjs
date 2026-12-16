// Misura del pilota automatico nel combattimento aereo: `node duello.mjs MISSIONE [abilita=bravo] [voli=4] [secondi=180] [opzioni JSON]`.
// Per ogni volo: Zero abbattuti, danno fatto agli Zero (scudo+salute persi, in punti), danno preso, colpi sparati e a segno.
import { nuovaPartita, passo, assi, TASTO } from '../src/sim/volo.js';
import { creaPilota, abilita } from './pilota-auto.mjs';
const [id = 'hornets', AB = 'bravo', N = 4, T = 180, OP = '{}'] = process.argv.slice(2);
let tot = { mir: 0, abb: 0, dan: 0, presi: 0, sp: 0, morti: 0, esiti: 0 };
for (let seme = 1; seme <= +N; seme++) {
  const s = nuovaPartita(1, 'dogfight', { missione: id }), p = creaPilota(abilita(AB, JSON.parse(OP).caccia), seme, { terreno: true, ...JSON.parse(OP) });
  let sp = 0, morti = 0, sal0 = 100, mir = 0, dan = 0; const prima = new Map();
  for (let k = 0; k < +T * 60 && !s.esito; k++) {
    if (s.cartucce === 0 && !(s.rearm > 0)) s.rearm = s.passo + 2400; if (s.rearm > 0 && s.passo >= s.rearm) { s.cartucce = 480; s.rearm = -1; }
    const c = p(s); if ((c.b & TASTO.FUOCO) && s.passo >= s.prossimoColpo) sp++;
    { const { F } = assi(s); let b = 1e9; for (const z of s.zeri) if (z.vivo && z.stato !== 3 && z.stato !== 4) { const dx = z.x - s.pos[0], dy = z.y - s.pos[1], dz = z.z - s.pos[2], d = Math.hypot(dx, dy, dz), co = (dx * F[0] + dy * F[1] + dz * F[2]) / d; if (co > 0 && d < 600) b = Math.min(b, d * Math.sqrt(Math.max(0, 1 - co * co))); } if (b < 10) mir++; }
    passo(s, c);
    for (const z of s.zeri) { const v = z.salute + z.scudo, q = prima.get(z); if (q !== undefined && v < q) dan += q - v; prima.set(z, v); } if (s.eventi.includes('abbattuto') || s.salute > sal0 + 30) morti++; sal0 = s.salute; s.eventi.length = 0; s.lampi.length = 0;
  }
  sp = s.spari;
  tot.mir += mir; tot.abb += s.abbattuti; tot.dan += dan; tot.sp += sp; tot.esiti += s.esito === 1 ? 1 : 0; tot.morti += morti;
  console.log(`seme ${seme}: abbattuti ${s.abbattuti}/${s.zeriTotali} danno ${Math.round(dan)} sparati ${sp} esito ${s.esito} t ${Math.round(s.passo / 60)} salute ${Math.round(s.salute)} morti ${morti} inMira ${(mir / 60).toFixed(1)}s`);
}
console.log(`MEDIA abbattuti ${(tot.abb / +N).toFixed(1)} danno ${Math.round(tot.dan / +N)} sparati ${Math.round(tot.sp / +N)} (danno/sparo ${(tot.dan / Math.max(1, tot.sp)).toFixed(2)}; cartucce ${'finali'}) esiti ${tot.esiti}/${N} inMira ${(tot.mir / 60 / +N).toFixed(1)}s`);
