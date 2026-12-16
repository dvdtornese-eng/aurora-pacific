// Aurora Squadron: Pacific 1942 — scheda dell'F4U CORSAIR (12/12, W1: registro degli aerei). Tutto quello che il gioco sa
// di questo aereo, tranne i numeri della simulazione (sim/aerei-dati.js). Come si aggiunge un aereo: AGGIUNGERE-UN-AEREO.md.
// Fatto da Davide con Meshy, preparato il 6/12 con strumenti/prepara-caccia.mjs e cuoci-dettagli.mjs. Misure in metri
// prese a fette sul file del 6/12 (muso −z, y in alto, origine sull'asse dell'elica a metà lunghezza): se Davide rifà
// il modello vanno rimisurate. Il significato di ogni campo è spiegato in grafica/caccia.js e in AGGIUNGERE-UN-AEREO.md.
export default {
  id: 'f4u',
  catalogo: { nome: 'F4U CORSAIR', breve: 'F4U', tipo: 'punti', punti: 3000, pronto: true,
    testo: 'The bent-wing bird. Turns a little tighter, hits a little harder and takes hits a little better.' },
  // (15/12, N5) la sigla corta per il selettore sottile sopra FLY (src/menu): la stessa di catalogo.breve, al massimo
  // 8 caratteri; strumenti/controlla-aerei.mjs ferma la build se manca o se le due non coincidono
  sigla: 'F4U',
  modello: { file: new URL('../modelli/giocatore-f4u.glb', import.meta.url).href, costruttore: 'caccia' },
  // il carrello che esce e rientra (grafica/carrello.js, fatto con strumenti/prepara-carrello.mjs)
  carrello: new URL('../modelli/carrello-f4u.glb', import.meta.url).href,
  // (16/12) dove si appendono bombe, grappoli e razzi sotto le ali (grafica/ordigni.js, montaCarico); messi a occhio con le foto da sotto
  carico: { z: -1.43, zr: -1.64, ala: [[3, -0.65], [3.5, -0.57], [4, -0.44], [4.5, -0.36], [5, -0.28], [5.5, -0.18], [6, -0.05]], stazioni: { bombe: [3.1, 3.82, 4.54], grappolo: [4.54, 3.82], razzi: [5.95, 5.68, 5.41, 5.14, 4.87, 4.6, 4.33, 4.06] } },
  sagoma: { giro: 0 },
  cabina: new URL('../grafica/cabine/f4u.webp', import.meta.url).href,
  occhi: [0, 1.0, -0.24],
  attacchi: { dorso: [0.45, 2.5, 2.1], ala: [-3.3, 0.15, -1.05], muso: [0, 1.44, -2.32], coda: [0, 3.2, 6.6] },
  // le canne non sono nel file: stanno dove stanno quelle vere, fuori dalla piega dell'ala
  bocche: [[3.05, -0.47, -2.70], [3.45, -0.41, -2.67]],
  eliche: [{ x: 0, z: -4.462, pale: 3, raggio: 2.0, verso: 1 }],
  tettuccio: { da: -0.80, arco: -0.30, a: 0.40, bordo: [[-0.82, 0.86], [-0.34, 0.815], [0.0, 0.805], [0.42, 0.815]],
    xmax: 0.5, alto: 1.4, archi: [-0.785, -0.30, 0.05, 0.385], pilotaZ: -0.05, pilotaScala: 1.0, palpebra: 0.84, telaio: '#1c2433' },
  // come si prepara il modello dal file di Meshy (strumenti/prepara-caccia.mjs, che spiega ogni campo; misure del 6/12):
  // nella POSA misura (apertura vera), beccheggio, dischi, carrello; nel riferimento del GIOCO sotto e pale
  preparazione: {
    misura: 12.5, beccheggio: 12.4, dischi: [[0, 0.327, -4.403]], carrello: [],
    // gambe inclinate in avanti e portelli sotto l'ala a gabbiano (il ventre dell'ala è a −0,75…−0,82)
    sotto: [{ x: [1.02, 1.98], z: [-2.98, -0.5], y: -0.85 }, { x: [2.02, 2.7], z: [-2.35, -0.9], y: -0.83 }],
    pale: [[-5.0, -4.24, 0.235, 2.6]],
  },
  // lo stesso aereo nella battaglia (grafica/flotta.js, modello 'f4u'): carrello ed elica ferma da togliere in volo
  battaglia: {
    modello: 'f4u',
    // (6/12) ruote e gambe nella stessa scatola di prima, più i portelli interni aperti dietro le ruote (l'ala lì sotto
    // sta a −1,32 m e guarda in giù: resta)
    carrello: [
      { x: [1.25, 2.35], z: [-4.0, -2.5], sotto: -1.25, gambe: -0.88 }, // sotto la piega dell'ala a gabbiano
      { x: [0.95, 1.6], z: [-2.5, -1.0], sotto: -1.45, gambe: -1.05 },  // portelli interni
      { x: [0, 0.35], z: [2.2, 3.9], sotto: -1.62 },
    ],
    elica: { asse: [-0.002, 0.405], z: 0.5, raggio: 1.98, pale: 3, tagli: [[0.13, 0.55, 0.3], [0.55, 0.92, 0.86]] },
  },
  // (15/12, N5) il motore che si sente: il TIPO di src/audio/gioco.js (MOTORE), 'merlin' (due anelli registrati, giri
  // bassi e alti, mescolati con la manetta) o 'radiale' (un anello), sui fogli di src/audio/banca-dati.js.
  // Qui: radiale Pratt & Whitney R-2800: l'anello registrato «radiale».
  // controlla-aerei.mjs controlla che la voce esista e che gioco.js suoni lo stesso motore
  suonoMotore: 'radiale',
  // (15/12, N5) regola PERMANENTE di Davide (4/12): visto da fuori l'aereo del giocatore ha il tettuccio di vetro
  // trasparente col pilota dentro. Il vetro lo fa grafica/tettuccio.js (materialeVetro, trasparente), il pilota
  // grafica/pilota-vivo.js; qui si dichiara che questo aereo li ha. Un aereo pronto con false ferma la build
  vetro: { trasparente: true, pilota: true },
  crediti: { file: ['carrello-f4u.glb', 'giocatore-f4u.glb', 'aereo-f4u.glb', 'f4u.webp'], menu: 'F4U Corsair' },
};
