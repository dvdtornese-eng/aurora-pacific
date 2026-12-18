// Aurora Squadron: Pacific 1942 — la ripresa del lancio dalla catapulta (16/12). Quando parte il conto alla rovescia (ultimo richiamo,
// 0,7 s prima del via) la camera lascia l'aereo e si mette sul ponte, di lato, oltre l'ufficiale di lancio che sta in primo piano,
// e segue l'aereo che parte; dopo 3 s torna alla vista normale. Solo grafica: i comandi e il volo non cambiano. Si spegne dalle
// opzioni (o con «movimento ridotto» del sistema). La camera sta ferma nelle coordinate della nave e si porta nel mondo a ogni fotogramma.
import { PORTAEREI, naveInMondo, naveLocale } from './sim/mondo.js';

const DURATA = { lancio: 3.0, cavo: 2.6 };

export function creaCineLancio({ scena }) {
  const menoMoto = matchMedia('(prefers-reduced-motion: reduce)');
  let acceso = true, t0 = null, tipo = 'lancio', X = 0, Z = 0, dx = 0, dz = 1;

  function ferma() { if (t0 === null) return; t0 = null; scena.cinepresa(null); }
  return {
    abilita(si) { acceso = !!si; if (!acceso) ferma(); },
    attiva: () => t0 !== null,
    ferma,
    // `partita` sul ponte; `tempo` secondi del disegno; `come`: 'lancio' (ultimo richiamo del conto) o 'cavo' (il gancio ha preso il cavo)
    avvia(partita, tempo, come = 'lancio') {
      if (!acceso || menoMoto.matches || t0 !== null || scena.inCinepresa() || (come === 'lancio' && PORTAEREI.senzaCata)) return;
      const P = PORTAEREI.pista, ang = Math.atan2(P.b[0] - P.a[0], P.b[1] - P.a[1]);
      [X, Z] = naveLocale(partita.pos[0], partita.pos[2]); dx = Math.sin(ang); dz = Math.cos(ang); t0 = tempo; tipo = come;
    },
    // a ogni fotogramma: false quando è finita (la vista normale è già tornata)
    passo(partita, tempo) {
      if (t0 === null) return false;
      const et = tempo - t0;
      if (et > DURATA[tipo] || partita.salute <= 0) { ferma(); return false; }
      const y = PORTAEREI.quota + PORTAEREI.alza;
      if (tipo === 'cavo') {
        // il gancio prende il cavo: la camera sta sul bordo sinistro, davanti al muso, e guarda l'aereo che frena (si ferma, il fumo delle gomme)
        const [cx, cz] = naveInMondo(X + dx * 30 - dz * 20, Z + dz * 30 + dx * 20);
        scena.cinepresa({ pos: [cx, y + 1.6, cz], mira: [partita.pos[0], partita.pos[1] + 1.4, partita.pos[2]], fov: 42 - 6 * Math.min(1, et / 1.5), scossa: et < 0.8 ? 0.3 : 0.05 });
        return true;
      }
      // il lancio: l'ufficiale sta a 6 m avanti e 8 m a sinistra dell'aereo. La camera gli sta 4 m dietro, sulla linea aereo-ufficiale, un po'
      // spostata di lato e all'altezza dei suoi occhi: lui è in primo piano a sinistra, l'aereo dietro. Dopo il via la camera si ferma e
      // guarda l'aereo che parte (si alza un poco)
      const lento = Math.min(1, Math.max(0, (et - 0.7) / 2));
      const [cx, cz] = naveInMondo(X + dx * 6 - dz * 8 + (dx * 6 - dz * 8) * 0.4 + dz * 1.3, Z + dz * 6 + dx * 8 + (dz * 6 + dx * 8) * 0.4 - dx * 1.3);
      const [ox, oz] = naveInMondo(X + dx * 6 - dz * 8, Z + dz * 6 + dx * 8), m = 0.35 * (1 - lento);   // quanto la mira resta sull'ufficiale
      scena.cinepresa({ pos: [cx, y + 1.35 + 1.2 * lento, cz], mira: [partita.pos[0] * (1 - m) + ox * m, y + 1.3 + (partita.pos[1] - y - 1.3) * lento, partita.pos[2] * (1 - m) + oz * m], fov: 52 - 12 * lento, scossa: et > 0.7 && et < 1.6 ? 0.25 : 0.05 });
      return true;
    },
  };
}
