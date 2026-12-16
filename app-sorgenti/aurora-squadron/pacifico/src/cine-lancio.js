// Aurora Squadron: Pacific 1942 — la ripresa del lancio dalla catapulta (16/12). Quando parte il conto alla rovescia (ultimo richiamo,
// 0,7 s prima del via) la camera lascia l'aereo e si mette sul ponte, di lato, oltre l'ufficiale di lancio che sta in primo piano,
// e segue l'aereo che parte; dopo 3 s torna alla vista normale. Solo grafica: i comandi e il volo non cambiano. Si spegne dalle
// opzioni (o con «movimento ridotto» del sistema). La camera sta ferma nelle coordinate della nave e si porta nel mondo a ogni fotogramma.
import { PORTAEREI, naveInMondo, naveLocale } from './sim/mondo.js';

const DURATA = 3.0;

export function creaCineLancio({ scena }) {
  const menoMoto = matchMedia('(prefers-reduced-motion: reduce)');
  let acceso = true, t0 = null, X = 0, Z = 0, dx = 0, dz = 1;

  function ferma() { if (t0 === null) return; t0 = null; scena.cinepresa(null); }
  return {
    abilita(si) { acceso = !!si; if (!acceso) ferma(); },
    attiva: () => t0 !== null,
    ferma,
    // `partita` fermo sul ponte con il turbo dato; `tempo` secondi del disegno
    avvia(partita, tempo) {
      if (!acceso || menoMoto.matches || t0 !== null || scena.inCinepresa() || PORTAEREI.senzaCata) return;
      const P = PORTAEREI.pista, ang = Math.atan2(P.b[0] - P.a[0], P.b[1] - P.a[1]);
      [X, Z] = naveLocale(partita.pos[0], partita.pos[2]); dx = Math.sin(ang); dz = Math.cos(ang); t0 = tempo;
    },
    // a ogni fotogramma: false quando è finita (la vista normale è già tornata)
    passo(partita, tempo) {
      if (t0 === null) return false;
      const et = tempo - t0;
      if (et > DURATA || partita.salute <= 0) { ferma(); return false; }
      // l'ufficiale sta a 8 m a sinistra e 6 m avanti: la camera 16 m a sinistra, due metri dietro il muso, bassa; dopo il via si sposta un poco avanti
      const lento = Math.min(1, Math.max(0, (et - 0.7) / 2)), avanti = -2 + 7 * lento;
      const [cx, cz] = naveInMondo(X + dx * avanti - dz * 16, Z + dz * avanti + dx * 16), y = PORTAEREI.quota + PORTAEREI.alza;
      scena.cinepresa({ pos: [cx, y + 1.7 + 0.8 * lento, cz], mira: [partita.pos[0], partita.pos[1] + 1.2, partita.pos[2]], fov: 40 - 6 * lento, scossa: et > 0.7 && et < 1.6 ? 0.25 : 0.05 });
      return true;
    },
  };
}
