// Aurora Pacific — (17/12) piante, erba, scogli, edifici e crateri si posano sul TERRENO, mai sulla portaerei.
// quotaSuolo (sim/mondo.js) conta anche il ponte e l'isola della portaerei amica come terra solida (serve a chi atterra): se il mondo
// si monta mentre la nave è sopra o accanto a un'isola, alberi e ciuffi d'erba nascerebbero sul ponte (Davide, 17/12: «erba sulle
// portaerei»). Qui la nave si sposta lontano per il tempo della posa e poi torna dov'era (anche se la posa fallisce).
import { PORTAEREI } from '../sim/mondo.js';

export function senzaNave(fn) {
  const x = PORTAEREI.x;
  PORTAEREI.x = 1e7;
  try { return fn(); } finally { PORTAEREI.x = x; }
}
