// Aurora Squadron: Pacific 1942 — la scuola di volo EARN YOUR WINGS, lato interfaccia (16/12, fase C, W11).
// Le lezioni e le loro regole stanno nella simulazione (sim/scuola.js); qui: quali lezioni sono fatte (su questo dispositivo, o
// solo in memoria col pilota di prova di NEW PILOT), le frasi della radio coi nomi dei comandi giusti per chi sta giocando
// (dito, mouse, tastiera, gamepad), e la proposta che compare dopo il trailer a chi non l'ha mai vista.
//
// La carriera vera (punti, gradi, trofei, account) non si tocca: la scuola non dà punti. Si ricorda solo quali lezioni
// sono fatte, in `aurora-pacifico:scuola`, su questo dispositivo [DA VERIFICARE: se un giorno deve seguire l'account].
import { inProva } from './carriera.js';
import { LEZIONI } from './sim/scuola.js';

const CHIAVE = 'aurora-pacifico:scuola2';   // la sessione unica (16/12 sera): le lezioni separate della mattina non contano più
let prova = null;   // col pilota di prova (NEW PILOT) i progressi stanno solo in memoria e spariscono con lui
const vuoto = () => ({ fatte: [], visto: false });

function leggi() {
  if (inProva()) return prova || (prova = vuoto());
  try {
    const d = JSON.parse(localStorage.getItem(CHIAVE) || 'null');
    return d && Array.isArray(d.fatte) ? { fatte: d.fatte.filter(Number.isInteger), visto: !!d.visto } : vuoto();
  } catch { return vuoto(); }
}
function scrivi(d) {
  if (inProva()) { prova = d; return; }
  try { localStorage.setItem(CHIAVE, JSON.stringify(d)); } catch { /* memoria piena o privata: pazienza */ }
}
// NEW PILOT e BACK TO MY RECORD: il pilota di prova riparte da zero
export const azzeraProvaScuola = () => { prova = null; };

export const lezioniFatte = () => leggi().fatte;
export const lezioneFatta = id => leggi().fatte.includes(id);
export function segnaLezione(id) { const d = leggi(); if (!d.fatte.includes(id)) { d.fatte.push(id); d.visto = true; scrivi(d); } }
// «visto»: la proposta è già stata fatta (o la scuola è già stata iniziata): non si ripete a ogni avvio
export const scuolaVista = () => leggi().visto;
export function segnaVista() { const d = leggi(); if (!d.visto) { d.visto = true; scrivi(d); } }
export const alaGuadagnate = () => LEZIONI.every(l => leggi().fatte.includes(l.id));
// la prossima lezione da fare (la prima non fatta), o la prima se sono tutte fatte
export function prossimaLezione() { const f = leggi().fatte; return LEZIONI.find(l => !f.includes(l.id)) || LEZIONI[0]; }

// ---- le frasi coi comandi giusti ----
const COMANDI = {
  tocco: { stick: 'your left thumb', boost: 'BOOST', brake: 'BRAKE', evade: 'EVADE', fire: 'FIRE', gear: 'GEAR', order: 'the order button', bomb: 'BOMB' },
  mouse: { stick: 'the mouse', boost: 'Shift', brake: 'Ctrl', evade: 'right-click', fire: 'click', gear: 'G', order: 'T', bomb: '1' },
  tastiera: { stick: 'the arrow keys', boost: 'Shift', brake: 'Ctrl', evade: 'E', fire: 'Space', gear: 'G', order: 'T', bomb: '1' },
  gamepad: { stick: 'the left stick', boost: 'RT', brake: 'LT', evade: 'X', fire: 'A', gear: 'Y', order: 'B', bomb: 'D-pad up' },
};
// dispositivo: 'tocco' | 'mouse' | 'tastiera' | 'gamepad' | 'nessuno' (non ha ancora toccato niente); telefono: lo schermo è un telefono
export function frase(testo, dispositivo, telefono) {
  const d = COMANDI[dispositivo] || (telefono ? COMANDI.tocco : COMANDI.mouse);
  return testo.replace(/\{(\w+)\}/g, (_, k) => d[k] ?? k);
}
