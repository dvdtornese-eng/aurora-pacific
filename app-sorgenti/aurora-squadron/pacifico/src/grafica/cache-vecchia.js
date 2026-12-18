// Aurora Squadron: Pacific 1942 — toglie dal browser la memoria vecchia (service worker e cache `pacifico-assets` del 16/12).
//
// Il difetto (Davide, 18/12: «vedo i modelli a blocchi tuoi e non più quelli di prima»): il service worker pubblicato il 16/12 sera
// teneva in memoria modelli compressi con meshopt sotto gli STESSI nomi dei modelli di oggi (che non sono compressi e non hanno il
// decoder). Il browser lo teneva attivo anche dopo il ritorno alla versione di prima, serviva i file sbagliati e ogni modello
// falliva: il gioco ripiegava su quelli fatti in codice. Qui si cancella la memoria e si disattiva il vecchio service worker.
// public/sw.js fa lo stesso dall'esterno (il browser lo scarica alla visita); questo è il rimedio dentro la pagina, che
// funziona anche se il browser non rinnova il service worker. Le richieste di modelli aspettano `cachePulita`.

const MEMORIA_VECCHIA = 'pacifico-assets';

export async function pulisciCacheVecchia() {
  try {
    if (typeof navigator !== 'undefined' && navigator.serviceWorker && navigator.serviceWorker.getRegistrations) {
      const cartella = new URL('./', document.baseURI).href;   // la cartella del gioco: quella dello scope del vecchio service worker
      for (const r of await navigator.serviceWorker.getRegistrations()) if (r.scope === cartella) await r.unregister();
    }
    if (typeof caches !== 'undefined') await caches.delete(MEMORIA_VECCHIA);
  } catch (e) { /* niente da pulire, o il browser non lo permette: si gioca lo stesso */ }
}

// parte subito, appena la pagina carica questo modulo; i caricamenti dei modelli aspettano questa promessa
export const cachePulita = pulisciCacheVecchia();

// Un modello che non si legge per colpa di un file vecchio in memoria (compresso, o di un'altra versione): si pulisce di nuovo
export const MODELLO_DI_UN_ALTRA_VERSIONE = /meshopt|draco|compress/i;
