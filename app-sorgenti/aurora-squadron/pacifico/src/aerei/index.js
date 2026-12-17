// Aurora Squadron: Pacific 1942 — il registro degli aerei del giocatore (12/12, piano del grande aggiornamento, W1).
// Ogni aereo pilotabile ha una scheda in questa cartella (un file, src/aerei/<id>.js) e una riga di numeri per la
// simulazione (sim/aerei-dati.js). Da qui leggono tutti: l'hangar e i punti (carriera.js), il caricamento del modello
// (scena.js, grafica/mustang.js, grafica/caccia.js), il tettuccio, le eliche, le canne, la cabina 2D (grafica/cabine.js),
// il carrello e le pale ferme della sua copia nella battaglia (grafica/carrelli.js), le sagome del menu
// (strumenti/crea-sagome.mjs). strumenti/controlla-aerei.mjs (dentro npm run build) ferma la compilazione se a una scheda
// manca qualcosa. Come si aggiunge un aereo: AGGIUNGERE-UN-AEREO.md.
//
// Le schede sono solo dati (niente three.js: si leggono anche da Node). L'ordine di questa lista è l'ordine dell'hangar.
import p51 from './p51.js';
import f4u from './f4u.js';
import p38 from './p38.js';
import p47 from './p47.js';
import tbf from './tbf.js';
import sbd from './sbd.js';
import a6m from './a6m.js';
import jfight from './jfight.js';
import f6f from './f6f.js';
import { conForma } from '../forma-aerei.js';

// (17/12) `forma` di una scheda: i suoi numeri sono nel riferimento della preparazione, qui diventano quelli finali (forma.js)
export const AEREI_GIOCO = [p51, f4u, p38, p47, tbf, sbd, a6m, jfight, f6f].map(conForma);
export const SCHEDA = Object.fromEntries(AEREI_GIOCO.map(s => [s.id, s]));
// l'aereo di riferimento: quello che si ha subito, e quello su cui si ripiega se un altro non si carica
export const PRIMO = 'p51';
// di quanto è stato allargato (x) e allungato (z) ogni aereo rispetto al file preparato; 1 se la scheda non dice niente
export const FORMA = Object.fromEntries(AEREI_GIOCO.map(s => [s.id, { x: (s.forma && s.forma.x) || 1, z: (s.forma && s.forma.z) || 1 }]));
