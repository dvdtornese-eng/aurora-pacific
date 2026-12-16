// Aurora Squadron: Pacific 1942 — il cielo di una partita: ORA DEL GIORNO, TEMPO e DIREZIONE DEL SOLE (16/12).
// Una sola fonte per la grafica (grafica/meteo.js) e per la simulazione (i nemici che attaccano dal sole, nemici.js):
// stesso seme, stessa ora, stesso sole. Niente seno e coseno qui (la simulazione non li può usare: vedi prova.mjs): la
// direzione del sole è una tabella calcolata una volta dalla vecchia formula di meteo.js (sorge a est-nordest, a
// mezzogiorno è alto verso sud, tramonta a ovest-nordovest; 9° all'alba e al tramonto, mai oltre 72°), un punto ogni
// mezz'ora tra le 6 e le 18, interpolata e normalizzata.
import { rng } from './numeri.js';

const ORA_MIN = 7, ORA_MAX = 17.5, SECONDI_ORA = 75, PASSAGGIO = 25;
export const liscio = (a, b, x) => { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t); };
// la luna: sempre nello stesso punto del cielo (est-sudest, alta 38°); la direzione del «sole» ci va quando fa buio
const LUNA = (() => { const x = 0.62, y = 0.62, z = 0.48, l = Math.sqrt(x * x + y * y + z * z); return [x / l, y / l, z / l]; })();
const TAVOLA = [[0.9335, 0.1478, -0.3267], [0.9323, 0.2085, -0.2956], [0.9121, 0.3184, -0.2581], [0.8514, 0.4808, -0.2098], [0.7568, 0.6349, -0.1556], [0.6338, 0.7670, -0.1003], [0.4975, 0.8661, -0.0497], [0.3662, 0.9305, -0.0089], [0.2533, 0.9672, 0.0210], [0.1638, 0.9856, 0.0415], [0.0959, 0.9938, 0.0559], [0.0438, 0.9967, 0.0679], [0.0000, 0.9967, 0.0810], [-0.0438, 0.9967, 0.0679], [-0.0959, 0.9938, 0.0559], [-0.1638, 0.9856, 0.0415], [-0.2533, 0.9672, 0.0210], [-0.3662, 0.9305, -0.0089], [-0.4975, 0.8661, -0.0497], [-0.6338, 0.7670, -0.1003], [-0.7568, 0.6349, -0.1556], [-0.8514, 0.4808, -0.2098], [-0.9121, 0.3184, -0.2581], [-0.9189, 0.2658, -0.2914], [-0.9337, 0.1480, -0.3262]];

// il programma di una partita: ora di partenza e i tratti di tempo, tutto dal seme.
// (2/12) Davide: «piove sempre ... la pioggia arriva e va via dopo poco ... ci deve essere quasi sempre il sole». Prima il
// tempo saliva o scendeva di un gradino ogni 60-130 s (una passeggiata a caso: metà del volo sotto le nuvole o la
// pioggia). Ora il sereno è la regola e dura 2-4 minuti; poi passa qualcosa e se ne va:
//   velato     qualche nuvola (livello 0,7: il sole passa ancora) per 40-70 s                       metà delle volte
//   scroscio   nuvoloso 35-45 s, pioggia 30-45 s, nuvoloso 30 s: piove sì e no un minuto             un terzo
//   temporale  come lo scroscio, col temporale in mezzo                                              il resto
// e si torna al sereno. Il cambio sfuma negli ultimi PASSAGGIO secondi di ogni tratto (vedi cielo). Si parte col
// sereno quattro volte su cinque, altrimenti velato. Nel livello difficile, quando il tempo cambia, compaiono anche le
// nuvole in mezzo, alla quota dove si combatte (vedi NUVOLE_MEZZO in scena.js).
export const VELATO = 0.7;
export function programma(seme, forza = {}) {
  const caso = rng((seme ^ 0x2c1b3c6d) >>> 0);
  const ora0 = forza.ora ?? (ORA_MIN + caso() * 5);
  const tratti = [];
  let t = 0;
  const tratto = (liv, lungo) => { tratti.push({ da: t, a: t + lungo, liv }); t += lungo; };
  if (forza.livello != null) {
    tratto(forza.livello, 1e9);   // tempo fissato dalla prova (?meteo=): resta quello
    return { ora0, tratti, fisso: forza.ora != null, foschia: forza.foschia, fx: forza.fx };
  }
  if (caso() < 0.2) tratto(VELATO, 40 + caso() * 30);
  while (t < 4 * 3600) {
    tratto(0, 120 + caso() * 120);                       // il sereno
    const r = caso();
    if (r < 0.5) tratto(VELATO, 40 + caso() * 30);       // qualche nuvola
    else {
      tratto(1, 35 + caso() * 10);                       // si copre
      tratto(r < 0.85 ? 2 : 3, 30 + caso() * 15);        // piove (o il temporale)
      tratto(1, 30);                                     // smette
    }
  }
  return { ora0, tratti, fisso: forza.ora != null, foschia: forza.foschia, fx: forza.fx };
}

// livello (0..3, con le sfumature) e ora all'istante t (secondi di partita)
export function cielo(prog, t) {
  const ora = prog.fisso ? prog.ora0 : Math.min(ORA_MAX, prog.ora0 + t / SECONDI_ORA);
  const tr = prog.tratti;
  let i = 0;
  while (i < tr.length - 1 && t >= tr[i].a) i++;
  let livello = tr[i].liv;
  // negli ultimi PASSAGGIO secondi di un tratto si sfuma verso il prossimo
  const prossimo = tr[i + 1];
  if (prossimo) livello += (prossimo.liv - tr[i].liv) * liscio(tr[i].a - PASSAGGIO, tr[i].a, t);
  return { ora, livello };
}

// 0 di giorno, 1 di notte: il sole tramonta tra le 18:00 e le 19:30 e sorge tra le 4:45 e le 6
export function buio(ora) { return ora >= 12 ? liscio(18.0, 19.5, ora) : 1 - liscio(4.75, 6.0, ora); }

// direzione del sole (vettore unitario: +x est, −z nord, +y in alto) all'ora data; di notte ci va la luna. Scrive in `out`
export function direzioneSoleVett(ora, out = [0, 0, 0]) {
  const o = Math.min(18, Math.max(6, ora)), f = (o - 6) * 2, i = Math.min(23, Math.floor(f)), u = f - i, A = TAVOLA[i], B = TAVOLA[i + 1];
  let x = A[0] + (B[0] - A[0]) * u, y = A[1] + (B[1] - A[1]) * u, z = A[2] + (B[2] - A[2]) * u;
  let l = Math.sqrt(x * x + y * y + z * z) || 1; x /= l; y /= l; z /= l;
  const b = buio(ora);
  if (b > 0) { const k = liscio(0, 1, b); x += (LUNA[0] - x) * k; y += (LUNA[1] - y) * k; z += (LUNA[2] - z) * k; l = Math.sqrt(x * x + y * y + z * z) || 1; x /= l; y /= l; z /= l; }
  out[0] = x; out[1] = y; out[2] = z; return out;
}
