// Aurora Squadron: Pacific 1942 — scheda del SBD DAUNTLESS (16/12, creata da strumenti/aereo-nuovo/nuovo-aereo.mjs). Tutto quello che
// il gioco sa di questo aereo, tranne i numeri della simulazione (sim/aerei-dati.js). Come si completa: AGGIUNGERE-UN-AEREO.md;
// cosa deve consegnare Davide: strumenti/aereo-nuovo/SCHEDA-MODELLO.md.
// Modello di Davide (Meshy, «Dauntless Scout», CC BY 4.0), preparato il 16/12 con prepara-caccia.mjs e cuoci-dettagli.mjs.
// Misure in metri prese sul file preparato (muso −z, y in alto, origine sull'asse dell'elica a metà lunghezza).
export default {
  id: 'sbd',
  catalogo: { nome: 'SBD DAUNTLESS', breve: 'SBD', tipo: 'punti', punti: 18000, pronto: true,   // [DA VERIFICARE] punti con Davide
    testo: 'The dive-bomber that won Midway: rugged and slow, hits hard on the dive and takes a beating.' },
  sigla: 'SBD',
  modello: { file: new URL('../modelli/giocatore-sbd.glb', import.meta.url).href, costruttore: 'caccia' },
  // il modello di Meshy vola col carrello chiuso (solo il ruotino di coda, tolto): gambe e ruote sono costruite a codice
  // (strumenti/carrello-sbd-a-codice.mjs) [DA VERIFICARE] la forma vera
  carrello: new URL('../modelli/carrello-sbd.glb', import.meta.url).href,
  // dove si appendono bombe, grappoli e razzi sotto le ali (grafica/ordigni.js, montaCarico): ventre dell'ala misurato sul file
  // (x 2: −0,79 … x 5: −0,51), mezza corda a z −1,9; stazioni a occhio [DA VERIFICARE] con le foto da sotto
  carico: { z: -1.63, zr: -1.66, ala: [[2.5, -0.74], [3, -0.64], [4, -0.52], [4.5, -0.45], [5, -0.38], [5.5, -0.33]], stazioni: { bombe: [2.7, 3.42, 4.14], grappolo: [4.14, 3.42], razzi: [5.3, 5.03, 4.76, 4.49, 4.22, 3.95, 3.68, 3.41] } },
  // (17/12, Atlante) proporzioni: il file aveva ala corta e fusoliera lunga (12,2 m su 11,2 di apertura; il Dauntless vero 10,1 su 12,65):
  // apertura ×1,13, lunghezza ×0,826 (src/forma-aerei.js: i numeri di questa scheda sono PRIMA di questo, il registro li porta al nuovo)
  forma: { x: 1.13, z: 0.826 },
  sagoma: { giro: 0 },
  // [DA VERIFICARE] cabina SEGNAPOSTO: è quella del P-47 (p47.webp, copiata): quadranti e scritte del P-47, non del Dauntless.
  // Senza Blender non si è potuta rifare (strumenti/cabine/cabina.py)
  cabina: new URL('../grafica/cabine/sbd.webp', import.meta.url).href,
  occhi: [0, 1.1, -2.65],
  attacchi: { dorso: [0.45, 2.0, 1.9], ala: [-3.3, 0.1, -1.2], muso: [0, 1.45, -4.3], coda: [0, 3.3, 7.8] },
  // le canne: la mitragliatrice sopra il cofano, a destra del tettuccio (x 0,36, y 1,02, punta a z −3,55) e la sua gemella a sinistra
  bocche: [[0.36, 1.02, -3.55], [-0.36, 1.02, -3.55]],
  // il file ha le pale ferme (tolte, girano quelle di caccia.js): disco a z −5,75, tre pale di 1,9 m (punte a 1,86-1,95)
  eliche: [{ x: 0, z: -5.78, pale: 3, raggio: 1.55, verso: 1 }],
  // abitacolo biposto: il vetro va dal parabrezza (z −3,25) alla fine del posto del mitragliere (z +0,2); il pilota siede davanti
  tettuccio: { da: -3.25, arco: -2.86, a: 0.2, bordo: [[-3.26, 0.9], [-3.0, 0.78], [-2.7, 0.66], [-2.0, 0.64], [-1.0, 0.65], [-0.2, 0.69], [0.22, 0.82]],
    xmax: 0.62, alto: 1.5, archi: [-2.84, -2.35, -1.78, -1.0, -0.25], pilotaZ: -2.45, pilotaScala: 1.15, palpebra: 0.85, telaio: '#2f3a33' },
  // come si prepara il modello dal file di Meshy (strumenti/prepara-caccia.mjs spiega ogni campo; misure del 16/12 sul file posato):
  // apertura scelta 11,2 m (il file ha l'ala corta: la lunghezza che ne esce è 12,2 m; quella vera sarebbe 12,65 e 10,1 m);
  // muso già dritto; asse dell'elica a y −0,28; il carrello è chiuso, via solo il ruotino di coda; pale ferme via
  preparazione: { misura: 11.2, beccheggio: 0, dischi: [[0, -0.28, -5.75]], carrello: [{ x: [0, 0.3], z: [5.0, 5.8], sotto: -0.8 }], sotto: [],
    pale: [[-5.95, -5.62, 0.32, 2.6], [-5.62, -5.55, 0.32, 0.7]] },
  // lo stesso aereo nella battaglia (grafica/flotta.js, modello 'sbd': l'SBD-3 di Sketchfab che lì è già nemico e parcheggiato)
  battaglia: { modello: 'sbd', carrello: [], elica: null },
  suonoMotore: 'radiale',   // radiale Wright R-1820 (src/audio/gioco.js, MOTORE)
  // regola PERMANENTE di Davide (4/12): tettuccio di vetro trasparente col pilota dentro (grafica/tettuccio.js, grafica/pilota-vivo.js)
  vetro: { trasparente: true, pilota: true },
  crediti: { file: ['carrello-sbd.glb', 'giocatore-sbd.glb', 'aereo-sbd.glb', 'sbd.webp'], menu: 'SBD' },
};
