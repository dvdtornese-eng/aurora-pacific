// Aurora Squadron: Pacific 1942 — «NEW PILOT» (15/12, N1 del PIANO-MASTER, decisione D8 di Davide): il pulsante di prova
// per rifare il primo avvio, come lo vive chi non ha mai giocato: il trailer, il menu con una carriera vuota (2ND
// LIEUTENANT, aerei e missioni coi blocchi veri) e, quando ci sarà (W11, fase C), la proposta della scuola di volo.
//
// Usa un PILOTA DI PROVA (carriera.js, avviaProva): una carriera vuota solo in memoria. Non scrive niente nel
// dispositivo né nell'account, e la carriera vera (questa copia e quella di tornil.it) non si legge né si tocca:
// sincro.js lavora sempre su quella vera (leggiVera / sostituisciVero). Anche l'ultimo volo per REPLAY sta in memoria
// (registro.js). Si può ripremere quante volte si vuole: ogni volta si riparte da zero. Il pilota di prova sparisce
// con BACK TO MY RECORD o ricaricando la pagina.
//
// Si vede solo finché l'interruttore delle prove SBLOCCA_TUTTO è acceso (carriera.js) e sparisce con lui: con
// l'interruttore spento rigaNuovoPilota() non scrive niente e avviaProva() non parte.
//
// Qui solo la riga del foglio del pilota (menu.js la mette in cima) e il suo collegamento; cosa fa il pulsante (il
// trailer, le schede) lo decide main.js: nuovoPilota() e tornaAlMioPilota().
//
// Quando arriva la scuola di volo (W11): la proposta EARN YOUR WINGS si aggancia qui, in main.js nuovoPilota(), dopo il
// trailer (inProva() dice che si sta rifacendo il primo avvio). Non c'è ancora niente da proporre.
import { SBLOCCA_TUTTO, inProva } from './carriera.js';

// il pulsante c'è solo con l'interruttore delle prove acceso
export const nuovoPilotaDisponibile = () => SBLOCCA_TUTTO;

// La riga in cima al foglio del pilota (stesso stile della riga della vista giocatore, stile.css .prova-riga).
// dalMenu: si può partire solo dal menu principale; in pausa o a fine volo si dice dove andare
export function rigaNuovoPilota(dalMenu) {
  if (!SBLOCCA_TUTTO) return '';
  if (inProva()) {
    return `<div class="prova-riga np-riga"><span class="c-prova vera">TEST PILOT · NOTHING IS SAVED</span>`
      + (dalMenu ? '<button type="button" class="vista-btn" data-np="nuovo">NEW PILOT AGAIN</button>' : '')
      + '<button type="button" class="vista-btn" data-np="torna">BACK TO MY RECORD</button></div>'
      + '<p class="nota np-nota">You are playing a throwaway pilot with the real locks. Points, stars and trophies stay in this test only: your real record, here and in your tornil.it account, is untouched.</p>';
  }
  return `<div class="prova-riga np-riga"><span class="c-prova">TEST BUILD</span>`
    + (dalMenu ? '<button type="button" class="vista-btn" data-np="nuovo">NEW PILOT</button>' : '')
    + '</div>'
    + `<p class="nota np-nota">${dalMenu
      ? 'Plays the first start again: the intro, an empty pilot record and the real locks. It uses a throwaway pilot, so nothing is saved and your real record is untouched.'
      : 'To start a new test pilot, go back to the main menu first.'}</p>`;
}

// Collega i due pulsanti di una riga appena scritta nella radice. Dopo ogni pulsante il foglio si richiude o si
// ridisegna da solo (lo fa main.js): qui niente da aggiornare
export function collegaNuovoPilota(radice, { nuovo = () => {}, torna = () => {} } = {}) {
  radice.querySelector('[data-np=nuovo]')?.addEventListener('click', nuovo);
  radice.querySelector('[data-np=torna]')?.addEventListener('click', torna);
}
