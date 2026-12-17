// Aurora Squadron: Pacific 1942 — la «vita» in volo degli aerei del trailer (17/12). Davide: «gli aerei sembrano immobili».
// Prima c'erano solo onde lentissime (periodi da 4 a 27 s): in un'inquadratura di 2-3 secondi l'aereo non si muoveva.
// Ora a quelle si sommano onde di 2-6 s (le correzioni vere di un pilota in formazione: ali che ondeggiano, muso che dondola,
// l'aereo che sale e scende sull'aria mossa). Niente scossette rapide (10/12: «meno robotizzato»): periodi mai sotto 2,5 s.
// Pura (niente three.js) così la prova la misura da sola: strumenti/prova-regressioni.mjs, punto 12.
export const VITA = { rollio: 3, turbo: 0.35, beccheggio: 1.2, imbardata: 0.8, su: 1, lato: 0.8,
  // le onde medie: gradi e metri a vita 1
  rollioM: 4.5, beccheggioM: 1.8, imbardataM: 1.2, suM: 1.4, latoM: 1.1 };
// un'onda lenta fra −1 e 1: due seni con frequenze che non si ripetono (f in radianti al secondo), niente armoniche alte
export const onde2 = (t, f, s) => (Math.sin(t * f + s) + 0.5 * Math.sin(t * f * 1.73 + s * 2.1)) / 1.5;
// la posa viva al tempo tt (s) per un attore con seme s e vita k: rollio, beccheggio, imbardata in gradi, su e lato in metri
export function vitaPosa(tt, s, k = 1, out = {}) {
  out.rol = k * (VITA.rollio * onde2(tt, 0.42, s) + VITA.turbo * onde2(tt, 1.6, s + 1.3) + VITA.rollioM * onde2(tt, 1.5, s + 0.7));
  out.bec = k * (VITA.beccheggio * onde2(tt, 0.36, s + 2.6) + VITA.beccheggioM * onde2(tt, 1.45, s + 4.1));
  out.imb = k * (VITA.imbardata * onde2(tt, 0.31, s + 3.9) + VITA.imbardataM * onde2(tt, 1.2, s + 1.9));
  out.su = k * (VITA.su * onde2(tt, 0.27, s + 5.2) + VITA.suM * onde2(tt, 1.1, s + 6.1));
  out.lato = k * (VITA.lato * onde2(tt, 0.23, s + 6.5) + VITA.latoM * onde2(tt, 0.95, s + 2.2));
  return out;
}
