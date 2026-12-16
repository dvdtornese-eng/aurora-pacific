// Aurora Squadron: Pacific 1942 — le immagini della visuale COCKPIT, una per aereo (7/12).
// Storia: il 6/12 Davide voleva una cabina «simil foto 2D, solo fino al supporto dello HUD e al cruscotto che lo regge»
// (una sola immagine, ritagliata da un suo screenshot, velata col colore dell'aereo). Il 7/12: «Per tutti i modelli aerei
// devi prevedere una immagine del cockpit realistica non puoi lasciare sotto il mirino vuoto».
// Ora ogni aereo ha la sua cabina vera, sempre in 2D: il cruscotto con la sua forma e i suoi strumenti, il collimatore
// del suo tempo (K-14 sul P-51D, Mk VIII sul P-47, Mk 8 sul Corsair, L-3 sul P-38), i montanti del parabrezza e il
// muso davanti. Sono fotografie nostre: modelli 3D costruiti e fotografati con Blender da strumenti/cabina.py (i
// quadranti disegnati da strumenti/quadranti.py), nessuna licenza di altri.
//
// Tutte le immagini hanno la stessa geometria: fotografate dagli occhi del pilota con la stessa camera, coprono 54° a
// destra e a sinistra del muso, 46° sopra e 52° sotto. hud.js le disegna con (cx, cy), il punto dove guarda il muso, sul
// punto dello schermo dove guarda il muso, alla scala vera degli angoli: `raggio` è l'anello del collimatore (0,0794 della
// focale) in pixel dell'immagine, l'anello del gioco ha la stessa misura. Misure in pixel, stampate dallo strumento.

import { AEREI_GIOCO } from '../aerei/index.js';

export const CABINA = {
  largo: 2477, alto: 2084, cx: 1238.5, cy: 932.0, raggio: 71.5,
  // l'immagine di ogni aereo pilotabile, per id (scena.cabina2d() dà l'id): sta nella sua scheda (src/aerei/<id>.js,
  // cabina; 12/12 W1). Un aereo senza la sua usa quella del primo aereo (PRIMO, il P-51D)
  url: Object.fromEntries(AEREI_GIOCO.map(s => [s.id, s.cabina])),
};
