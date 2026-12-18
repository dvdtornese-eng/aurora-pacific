// Aurora Squadron: Pacific 1942 — scheda dell'F6F HELLCAT (18/12). Modello di Davide fatto con Meshy (preview+refine,
// vedi CREDITS.md), preparato con strumenti/prepara-caccia.mjs, cuoci-dettagli.mjs, togli-isole.mjs e raddrizza-scritte.mjs
// (la matricola «19» del fianco destro era allo specchio): nessun pezzo costruito in codice. Misure vere: apertura 13,05 m,
// lunghezza 10,2 m. Muso −z, y in alto, origine sull'asse dell'elica a metà lunghezza; niente carrello e niente pale nel file
// (le pale le fa il gioco, il carrello è a parte). Misure in metri prese sul file preparato: se Davide rifà il modello vanno
// rimisurate. Il significato di ogni campo è in grafica/caccia.js e in AGGIUNGERE-UN-AEREO.md.
export default {
  id: 'f6f',
  catalogo: { nome: 'F6F HELLCAT', breve: 'F6F', tipo: 'punti', punti: 3000, pronto: true,
    testo: 'The Navy workhorse. Rugged, steady in the turn and six .50s that finish what they start.' },
  sigla: 'F6F',
  modello: { file: new URL('../modelli/giocatore-f6f.glb', import.meta.url).href, costruttore: 'caccia' },
  carrello: new URL('../modelli/carrello-f6f.glb', import.meta.url).href,
  // carico sotto le ali: la linea del ventre è MISURATA sul modello (foto-carichi.mjs --misure, fette a x = 2,5…6 m), z poco dietro il primo longherone
  carico: { z: -2.05, zr: -2.2, ala: [[2.5, -0.71], [3, -0.67], [3.5, -0.65], [4, -0.62], [4.5, -0.58], [5, -0.53], [5.5, -0.49], [6, -0.44]], stazioni: { bombe: [2.6, 3.3, 4.0], grappolo: [4.0, 3.3], razzi: [5.4, 5.15, 4.9, 4.65, 4.4, 4.15, 3.9, 3.65] } },
  sagoma: { giro: 0 },
  // cabina propria dell'Hellcat (strumenti/cabine/cabina.py, f6f()): parabrezza piatto blindato, mirino Mk 8, vano dei piedi in vista (18/12); controllo: strumenti/controlla-visuali.mjs [DA VERIFICARE con i disegni veri]
  cabina: new URL('../grafica/cabine/f6f.webp', import.meta.url).href,
  occhi: [0, 1.12, -1.15],
  attacchi: { dorso: [0.45, 2.5, 2.1], ala: [-3.3, 0.15, -2.0], muso: [0, 1.55, -2.7], coda: [0, 3.2, 6.6] },
  // le tre canne per ala sono nel file (davanti al bordo d'attacco, z −3,5): le due esterne servono ai lampi
  bocche: [[2.94, -0.31, -3.52], [3.85, -0.31, -3.52]],
  eliche: [{ x: 0, z: -4.782, pale: 3, raggio: 2.0, verso: 1 }],
  tettuccio: { da: -1.89, arco: -1.50, a: -0.05, bordo: [[-1.91, 0.94], [-1.50, 0.80], [-1.10, 0.74], [-0.70, 0.72], [-0.03, 0.68]],
    xmax: 0.56, alto: 1.5, telaioFile: true, liscia: 0, archi: [], pilotaZ: -0.95, pilotaScala: 1.0, palpebra: 0.92, telaio: '#1c2433' },
  // come si prepara il modello dal file di Meshy (strumenti/prepara-caccia.mjs, che spiega ogni campo; misure del 18/12):
  // nella POSA misura (apertura vera), beccheggio (il file sta col muso alto di 9,7°: ruotino di coda), dischi; le scatole del
  // carrello sono quelle della battaglia (battaglia.carrello); nel riferimento del GIOCO `sotto` toglie il moncone della gamba
  // sotto l'ala e `pale` le tre pale ferme del file (nel gioco girano quelle di caccia.js)
  preparazione: {
    misura: 13.05, beccheggio: 9.7, dischi: [[0, 0.56, -4.74]], carrello: [],
    sotto: [{ x: [1.2, 1.9], z: [-3.1, -2.5], y: -0.80 }],
    pale: [[-4.92, -4.585, 0.32, 2.4]],
  },
  // lo stesso aereo nella battaglia (grafica/flotta.js, modello 'f6f'): aereo-f6f.glb ha il carrello giù e le pale ferme del file,
  // da togliere in volo (grafica/carrelli.js; assetto 9,7° in ASSETTO). Scatole nella posa, come per il Corsair
  battaglia: {
    modello: 'f6f',
    carrello: [
      { x: [1.1, 2.05], z: [-3.95, -2.7], sotto: -0.9, gambe: -0.6 },
      { x: [0, 0.45], z: [2.9, 4.0], sotto: -1.7 },
    ],
    elica: { asse: [0, 0.56], z: 0.36, raggio: 2.0, pale: 3, tagli: [[0.0, 0.72, 1.15], [0.18, 0.43, 0.35]] },
  },
  // radiale Pratt & Whitney R-2800, come il Corsair (src/audio/gioco.js, MOTORE deve dire lo stesso)
  suonoMotore: 'radiale',
  vetro: { trasparente: true, pilota: true },
  crediti: { file: ['carrello-f6f.glb', 'giocatore-f6f.glb', 'aereo-f6f.glb', 'f6f.webp'], menu: 'F6F Hellcat' },
};
