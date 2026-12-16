// (16/12, W13.2, regola 1 di REGOLE-GRAFICA.md) Occlusione dietro le isole con la mappa delle altezze, senza chiedere
// niente alla scheda grafica: si cammina lungo lo sguardo e si guarda se il terreno gli passa sopra. Solo le isole
// alte (rilievi) coprono qualcosa: l'atollo è piatto.
import { RILIEVI, quotaRilievi } from '../sim/rilievi.js';

const VICINO = 1200;      // sotto questa distanza non si controlla: un errore si vedrebbe, e si risparmia poco
const MARGINE = 25;       // metri di terreno in più sopra lo sguardo: la maglia da lontano ha qualche metro di errore
const PASSO = 90;         // metri fra due controlli lungo lo sguardo

// la retta (in pianta) attraversa il rettangolo dell'isola? Restituisce il tratto [da, a] in 0..1, o null
function tratto(r, cx, cz, dx, dz) {
  let da = 0, a = 1;
  for (const [o, d, min, max] of [[cx, dx, r.wx0, r.wx1], [cz, dz, r.wz0, r.wz1]]) {
    if (Math.abs(d) < 1e-6) { if (o < min || o > max) return null; continue; }
    const t0 = (min - o) / d, t1 = (max - o) / d;
    da = Math.max(da, Math.min(t0, t1)); a = Math.min(a, Math.max(t0, t1));
    if (da >= a) return null;
  }
  return [da, a];
}

// il terreno copre il punto (x, y, z) visto da (cx, cy, cz)?
function coperto(cx, cy, cz, x, y, z) {
  const dx = x - cx, dy = y - cy, dz = z - cz, lungo = Math.hypot(dx, dz);
  for (const r of RILIEVI) {
    const t = tratto(r, cx, cz, dx, dz);
    if (!t) continue;
    for (let s = t[0] + PASSO / lungo / 2; s < t[1]; s += PASSO / lungo) {
      if (quotaRilievi(cx + dx * s, cz + dz * s) > cy + dy * s + MARGINE) return true;
    }
  }
  return false;
}

// la sfera (x, y, z, r) è tutta nascosta: la cima e i due fianchi
export function nascosta(cx, cy, cz, x, y, z, r) {
  const dx = x - cx, dz = z - cz, d = Math.hypot(dx, dz);
  if (d < VICINO) return false;
  const lx = -dz / d * r, lz = dx / d * r;
  return coperto(cx, cy, cz, x, y + r, z) && coperto(cx, cy, cz, x + lx, y + r, z + lz) && coperto(cx, cy, cz, x - lx, y + r, z - lz);
}
