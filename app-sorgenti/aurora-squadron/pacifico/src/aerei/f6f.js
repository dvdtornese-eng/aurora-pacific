// Aurora Squadron: Pacific 1942 — scheda dell'F6F HELLCAT (17/12). Modello NOSTRO costruito in codice con
// strumenti/crea-f6f.mjs (nessuna licenza esterna, nessun download): se cambia una misura si rilancia lo strumento, che
// stampa i numeri da copiare qui. Misure vere: apertura 13,05 m, lunghezza 10,2 m. Muso −z, y in alto, origine sull'asse
// dell'elica a metà lunghezza; niente carrello e niente pale nel file (le pale le fa il gioco, il carrello è a parte).
// Il significato di ogni campo è in grafica/caccia.js e in AGGIUNGERE-UN-AEREO.md.
export default {
  id: 'f6f',
  catalogo: { nome: 'F6F HELLCAT', breve: 'F6F', tipo: 'punti', punti: 3000, pronto: true,
    testo: 'The Navy workhorse. Rugged, steady in the turn and six .50s that finish what they start.' },
  sigla: 'F6F',
  modello: { file: new URL('../modelli/giocatore-f6f.glb', import.meta.url).href, costruttore: 'caccia' },
  carrello: new URL('../modelli/carrello-f6f.glb', import.meta.url).href,
  // carico sotto le ali: la linea del ventre è MISURATA sul modello (foto-carichi.mjs, ventre al 35% di corda), z a metà corda
  carico: { z: -0.75, zr: -1.05, ala: [[2.5, -0.45], [3, -0.415], [3.5, -0.38], [4, -0.35], [4.5, -0.315], [5, -0.28], [5.5, -0.25], [6, -0.21]], stazioni: { bombe: [2.6, 3.3, 4.0], grappolo: [4.0, 3.3], razzi: [5.4, 5.15, 4.9, 4.65, 4.4, 4.15, 3.9, 3.65] } },
  sagoma: { giro: 0 },
  // SEGNAPOSTO [DA VERIFICARE]: copia della cabina del Corsair (resta da rifare, vedi sotto) (CREDITS.md), da rifare con strumenti/cabine/cabina.py
  cabina: new URL('../grafica/cabine/f6f.webp', import.meta.url).href,
  occhi: [0, 1.12, -0.25],
  attacchi: { dorso: [0.45, 2.5, 2.1], ala: [-3.3, 0.15, -1.05], muso: [0, 1.5, -2.4], coda: [0, 3.2, 6.6] },
  // le tre canne per ala sono nel file (bordo d'attacco): le due esterne servono ai lampi
  bocche: [[3.05, -0.30, -1.97], [3.5, -0.28, -1.93]],
  eliche: [{ x: 0, z: -4.75, pale: 3, raggio: 2.0, verso: 1 }],
  tettuccio: { da: -1.30, arco: -0.62, a: 1.62, bordo: [[-1.32, 0.86], [-0.62, 0.89], [0.4, 0.89], [1.64, 0.86]],
    xmax: 0.6, alto: 1.6, archi: [-1.2, -0.62, 0.2, 0.95], pilotaZ: 0.0, pilotaScala: 1.0, palpebra: 0.93, telaio: '#1c2433' },
  // costruito in codice: nessuna preparazione da un file di Meshy (misura = apertura del file)
  preparazione: { misura: 13.05, beccheggio: 0, dischi: [[0, 0, -4.75]], carrello: [], sotto: [], pale: [] },
  // la battaglia: aereo-f6f.glb ha il carrello giù (aerei parcheggiati), da togliere in volo; niente pale nel file
  battaglia: {
    modello: 'f6f',
    carrello: [
      { x: [1.4, 2.2], z: [-1.6, 0.0], sotto: -0.55 },
      { x: [0, 0.35], z: [4.3, 4.95], sotto: -0.15 },
    ],
    // asse a y +0,10 e muso a z −5,12 dopo il centramento del file (strumenti/crea-f6f.mjs); pale a −4,75
    elica: { asse: [0, 0.10], z: 0.37, raggio: 2.0, pale: 3, tagli: [] },
  },
  // radiale Pratt & Whitney R-2800, come il Corsair (src/audio/gioco.js, MOTORE deve dire lo stesso)
  suonoMotore: 'radiale',
  vetro: { trasparente: true, pilota: true },
  crediti: { file: ['carrello-f6f.glb', 'giocatore-f6f.glb', 'aereo-f6f.glb', 'f6f.webp'], menu: 'F6F Hellcat' },
};
