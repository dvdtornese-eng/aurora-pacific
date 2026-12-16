// Aurora Squadron: Pacific 1942 — scheda del P-38 LIGHTNING (12/12, W1: registro degli aerei). Tutto quello che il gioco
// sa di questo aereo, tranne i numeri della simulazione (sim/aerei-dati.js). Come si aggiunge un aereo:
// AGGIUNGERE-UN-AEREO.md. Fatto da Davide con Meshy, preparato il 6/12 con strumenti/prepara-caccia.mjs e
// cuoci-dettagli.mjs. Misure in metri prese a fette sul file del 6/12: se Davide rifà il modello vanno rimisurate.
export default {
  id: 'p38',
  catalogo: { nome: 'P-38 LIGHTNING', breve: 'P-38', tipo: 'punti', punti: 8000, pronto: true,
    testo: 'Twin engines and guns in the nose. The fastest of the four and a heavy punch, but wider turns.' },
  // (15/12, N5) la sigla corta per il selettore sottile sopra FLY (src/menu): la stessa di catalogo.breve, al massimo
  // 8 caratteri; strumenti/controlla-aerei.mjs ferma la build se manca o se le due non coincidono
  sigla: 'P-38',
  modello: { file: new URL('../modelli/giocatore-p38.glb', import.meta.url).href, costruttore: 'caccia' },
  // il carrello che esce e rientra (grafica/carrello.js, fatto con strumenti/prepara-carrello.mjs)
  carrello: new URL('../modelli/carrello-p38.glb', import.meta.url).href,
  // (16/12) dove si appendono bombe, grappoli e razzi sotto le ali (grafica/ordigni.js, montaCarico); messi a occhio con le foto da sotto
  carico: { z: -0.88, zr: -1.27, ala: [[3.5, -0.09], [4, -0.04], [4.5, 0], [5, 0.08], [5.5, 0.13], [6, 0.2], [6.5, 0.27], [7, 0.32], [7.5, 0.39], [8, 0.46]], stazioni: { bombe: [4.2, 4.92, 5.64], grappolo: [5.64, 4.92], razzi: [6.84, 6.57, 6.3, 6.03, 5.76, 5.49, 5.22, 4.95] } },
  sagoma: { giro: 0 },
  cabina: new URL('../grafica/cabine/p38.webp', import.meta.url).href,
  occhi: [0, 0.70, -2.2],
  attacchi: { dorso: [0.45, 1.6, 0.34], ala: [-3.7, 0.65, -1.3], muso: [0, 1.1, -4.0], coda: [0, 2.0, 7.7] },
  // le canne non sono nel file: stanno dove stanno quelle vere, nel muso
  bocche: [[0.06, 0.0, -5.9], [0.13, -0.1, -5.88]],
  // due eliche che girano in versi opposti
  eliche: [{ x: 2.39, z: -4.38, pale: 3, raggio: 1.8, verso: 1 }, { x: -2.39, z: -4.38, pale: 3, raggio: 1.8, verso: -1 }],
  // il vetro dietro la testa scende lungo la coda della gondola fino a z −0,95 (a U, visto da sopra)
  tettuccio: { da: -3.15, arco: -2.41, a: -0.95, bordo: [[-3.17, 0.47], [-2.95, 0.40], [-2.7, 0.37], [-2.2, 0.38], [-1.8, 0.39],
    [-1.5, 0.35], [-1.3, 0.32], [-1.1, 0.33], [-0.93, 0.41]],
    xmax: 0.47, alto: 1.0, archi: [-3.135, -2.41, -1.73, -1.40, -1.15], pilotaZ: -2.05, pilotaScala: 1.05, palpebra: 0.47, telaio: '#3f4536' },
  // come si prepara il modello dal file di Meshy (strumenti/prepara-caccia.mjs, che spiega ogni campo; misure del 6/12):
  // nella POSA misura (apertura vera), beccheggio, dischi, carrello; nel riferimento del GIOCO sotto e pale
  preparazione: {
    misura: 15.85, beccheggio: 0, dischi: [[2.39, 0.235, -4.38], [-2.39, 0.235, -4.38]],
    // (nella posa: y del gioco + 0,235) gambe e ruote principali sotto i travi, il ruotino davanti sotto la gondola
    carrello: [{ x: [1.85, 2.95], z: [-2.2, -0.2], sotto: -0.605 }, { x: [0, 0.35], z: [-5.2, -3.6], sotto: -0.715 }],
    sotto: [{ x: [0, 0.35], z: [-1.95, -1.6], y: -1.22 }],   // un pezzetto sotto la gondola (il fondo è a −1,20)
    pale: [[-4.55, -4.36, 0.31, 1.95, 0.65], [-4.36, -4.2, 0.42, 1.95, 0.65]],
  },
  // lo stesso aereo nella battaglia (grafica/flotta.js, modello 'p38'): il suo carrello e le sue pale restano come sono
  battaglia: { modello: 'p38', carrello: [], elica: null },
  // (15/12, N5) il motore che si sente: il TIPO di src/audio/gioco.js (MOTORE), 'merlin' (due anelli registrati, giri
  // bassi e alti, mescolati con la manetta) o 'radiale' (un anello), sui fogli di src/audio/banca-dati.js.
  // Qui: due V-1710 (V12, come il Merlin per l'audio): i due anelli «merlinBasso» e «merlinAlto».
  // controlla-aerei.mjs controlla che la voce esista e che gioco.js suoni lo stesso motore
  suonoMotore: 'merlin',
  // (15/12, N5) regola PERMANENTE di Davide (4/12): visto da fuori l'aereo del giocatore ha il tettuccio di vetro
  // trasparente col pilota dentro. Il vetro lo fa grafica/tettuccio.js (materialeVetro, trasparente), il pilota
  // grafica/pilota-vivo.js; qui si dichiara che questo aereo li ha. Un aereo pronto con false ferma la build
  vetro: { trasparente: true, pilota: true },
  crediti: { file: ['carrello-p38.glb', 'giocatore-p38.glb', 'aereo-p38.glb', 'p38.webp'], menu: 'P-38' },
};
