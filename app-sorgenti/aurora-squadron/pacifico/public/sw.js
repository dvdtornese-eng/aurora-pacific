// Service worker «spegnitore» (18/12). Non tiene niente in memoria e non intercetta nessuna richiesta.
//
// Perché c'è: la sera del 16/12 il gioco pubblicò un service worker (cache-first, memoria `pacifico-assets`) insieme a modelli
// compressi con meshopt. I modelli compressi avevano lo STESSO nome dei modelli di oggi (Vite calcola l'impronta prima della
// compressione). Il 18/12 il gioco è tornato alla versione senza compressione e senza service worker, ma il browser di chi
// aveva già giocato si tiene il vecchio service worker «per sempre» (il server ora risponde 404 per sw.js, e non basta):
// serviva i modelli compressi vecchi alla pagina nuova, che non sa leggerli («setMeshoptDecoder must be called…»), e il gioco
// ripiegava sui modelli fatti in codice (a blocchi) nel menu e in volo (Davide, 18/12).
// Questo file prende il posto del vecchio sw.js: il browser, alla prossima visita, lo vede diverso, lo installa, e lui svuota
// la memoria, si cancella e ricarica le pagine aperte. strumenti/controlla-glb-dist.mjs (nella build) ferma la pubblicazione se
// qui compare un «fetch» (cioè un service worker che torna a tenere file) o se un modello cambia contenuto sotto lo stesso nome.
self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', e => e.waitUntil((async () => {
  for (const k of await caches.keys()) await caches.delete(k);
  await self.registration.unregister();
  // le pagine aperte con il vecchio service worker hanno già modelli sbagliati in scena: si ricaricano una volta sola
  for (const c of await self.clients.matchAll({ type: 'window' })) { try { await c.navigate(c.url); } catch { /* pagina chiusa */ } }
})()));
