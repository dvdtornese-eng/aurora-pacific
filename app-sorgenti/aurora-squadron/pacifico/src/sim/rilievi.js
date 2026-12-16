// Aurora Squadron: Pacific 1942 — i rilievi veri intorno a Midway: isole e un vulcano presi da modelli 3D di terreni
// reali (crediti in CREDITS.md). La grafica disegna i modelli (grafica/rilievi.js); la simulazione ne usa la griglia
// delle quote (rilievi-dati.js, ricavata dagli stessi modelli), così l'aereo urta il monte dove si vede il monte.
// Stesse regole di volo.js: solo + − × ÷, min, max, floor. Niente three.js.
//
// [DA VERIFICARE] Posizioni INVENTATE: Aogashima è un'isola giapponese vera, ma sta a migliaia di km da Midway; il
// vulcano è un terreno inventato. Lo stesso per Ua Pou (Marchesi), Kauai e Oahu (Hawaii) e l'isola verde. Servono come sfondo, monti all'orizzonte (il gioco non è una ricostruzione storica).

import { DATI } from './rilievi-dati.js';

// x, z: dove sta il centro del modello nel mondo; scala; giu: di quanto si abbassa il modello (in metri del file)
// perché i bordi del terreno finiscano sott'acqua (il vulcano è un riquadro di terreno, non un'isola)
export const RILIEVI = [
  // Davide (22/11 sera): le texture da vicino sono pessime, quindi stavano FUORI dall'area di volo, all'orizzonte.
  // Davide (23/11 e 24/11, «devi avvicinarle»): ora stanno DENTRO l'area, grandi e vicine alla base nemica. Intorno a
  // ognuna c'è un muro invisibile (vieto: raggio in metri dal centro, circa 350 m oltre la riva più lontana) che
  // l'aereo non passa a nessuna quota: ci si vola accanto, sopra mai. sfondo: niente fondale cotto intorno.
  { nome: 'aogashima', x: 5200, z: 6300, scala: 1, giu: 6, sfondo: true, vieto: 2250 },      // a sud-est, centro a 8,6 km
  { nome: 'vulcano', x: 3300, z: -8200, scala: 0.6, giu: 330, sfondo: true, vieto: 2650 },   // il vulcano a nord-est, alto un chilometro
  // Davide (25/11, nuovi modelli): altre quattro isole vere, tutte con il loro muro invisibile. Le tre grandi stanno a
  // cavallo del confine (si vedono intere ma metà è oltre il muro), fuori dall'anello della barriera; la piccola è a sud
  // di Midway. Le misure non sono quelle vere: Kauai e Oahu sono rimpicciolite di 12 volte (i rilievi del file sono già
  // esagerati in altezza), Ua Pou e l'isola verde arrivano in unità senza misura e sono state portate in metri a occhio.
  { nome: 'uapou', x: -11500, z: 1500, scala: 0.8, giu: 1.5, sfondo: true, vieto: 3300 },     // ovest: le guglie, quasi 600 m
  { nome: 'kauai', x: -8000, z: 6500, scala: 0.08, giu: 30, sfondo: true, vieto: 2700 },      // sud-ovest
  { nome: 'oahu', x: -2500, z: -11800, scala: 0.08, giu: 30, sfondo: true, vieto: 3650 },     // nord
  { nome: 'verde', x: -4200, z: 4800, scala: 2.5, giu: 0, sfondo: true, vieto: 950 },          // piccola, a sud di Midway
].map(r => {
  const d = DATI[r.nome];
  return { ...r, d, dx: (d.x1 - d.x0) / d.n, dz: (d.z1 - d.z0) / d.n,
    // il rettangolo nel mondo, per scartare in fretta i punti lontani
    wx0: r.x + d.x0 * r.scala, wx1: r.x + d.x1 * r.scala, wz0: r.z + d.z0 * r.scala, wz1: r.z + d.z1 * r.scala };
});

// quota del rilievo più alto nel punto (x, z), o −1000 se non c'è nessun rilievo
export function quotaRilievi(x, z) {
  let h = -1000;
  for (const r of RILIEVI) {
    if (x <= r.wx0 || x >= r.wx1 || z <= r.wz0 || z >= r.wz1) continue;
    const d = r.d, n = d.n;
    const gx = ((x - r.x) / r.scala - d.x0) / r.dx, gz = ((z - r.z) / r.scala - d.z0) / r.dz;
    const ix = Math.min(n - 1, Math.floor(gx)), iz = Math.min(n - 1, Math.floor(gz));
    const fx = gx - ix, fz = gz - iz, k = iz * (n + 1) + ix;
    const a = d.dm[k], b = d.dm[k + 1], c = d.dm[k + n + 1], e = d.dm[k + n + 2];
    const q = (a + (b - a) * fx + (c - a) * fz + (a - b - c + e) * fx * fz) / 10;
    let y = (q - r.giu) * r.scala;
    // verso il bordo del riquadro il fondo scende: il riquadro del vulcano finisce a una decina di metri sott'acqua,
    // e senza questo si vedrebbe un quadrato di acqua bassa (il fondale del mare si cuoce da qui, vedi grafica/mare.js)
    const bordo = Math.min(gx, n - gx, gz, n - gz) / n;
    if (bordo < 0.1) y -= (1 - bordo * 10) * 150;
    if (y > h) h = y;
  }
  return h;
}
