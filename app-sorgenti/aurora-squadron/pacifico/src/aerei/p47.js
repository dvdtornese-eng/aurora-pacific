// Aurora Squadron: Pacific 1942 — scheda del P-47 THUNDERBOLT (12/12, W1: registro degli aerei). Tutto quello che il gioco
// sa di questo aereo, tranne i numeri della simulazione (sim/aerei-dati.js). Come si aggiunge un aereo:
// AGGIUNGERE-UN-AEREO.md. Fatto da Davide con Meshy, preparato il 6/12 con strumenti/prepara-caccia.mjs e
// cuoci-dettagli.mjs. Misure in metri prese a fette sul file del 6/12: se Davide rifà il modello vanno rimisurate.
export default {
  id: 'p47',
  catalogo: { nome: 'P-47 THUNDERBOLT', breve: 'P-47', tipo: 'punti', punti: 15000, pronto: true,
    testo: 'The Jug: heavy and rugged. The hardest hitter, shrugs off damage, turns the widest.' },
  // (15/12, N5) la sigla corta per il selettore sottile sopra FLY (src/menu): la stessa di catalogo.breve, al massimo
  // 8 caratteri; strumenti/controlla-aerei.mjs ferma la build se manca o se le due non coincidono
  sigla: 'P-47',
  modello: { file: new URL('../modelli/giocatore-p47.glb', import.meta.url).href, costruttore: 'caccia' },
  // il carrello che esce e rientra (grafica/carrello.js, fatto con strumenti/prepara-carrello.mjs)
  carrello: new URL('../modelli/carrello-p47.glb', import.meta.url).href,
  // (16/12) dove si appendono bombe, grappoli e razzi sotto le ali (grafica/ordigni.js, montaCarico); messi a occhio con le foto da sotto
  carico: { z: -1.3, zr: -1.7, ala: [[3, -0.57], [3.5, -0.52], [4, -0.46], [4.5, -0.4], [5, -0.35], [5.5, -0.3], [6, -0.25]], stazioni: { bombe: [3.2, 3.92, 4.64], grappolo: [4.64, 3.92], razzi: [5.85, 5.58, 5.31, 5.04, 4.77, 4.5, 4.23, 3.96] } },
  sagoma: { giro: 0 },
  cabina: new URL('../grafica/cabine/p47.webp', import.meta.url).href,
  occhi: [0, 0.92, -0.95],
  attacchi: { dorso: [0.45, 2.25, 1.62], ala: [-3.3, 0.23, -0.67], muso: [0, 1.35, -2.95], coda: [0, 2.8, 7.3] },
  // le canne sono nel file (sfalsate, misurate sul modello pieno)
  bocche: [[2.73, -0.395, -2.99], [2.91, -0.385, -2.85]],
  eliche: [{ x: -0.03, z: -5.004, pale: 4, raggio: 1.97, verso: 1 }],
  tettuccio: { da: -1.92, arco: -1.24, a: -0.08, bordo: [[-1.94, 0.70], [-1.55, 0.62], [-1.30, 0.50], [-1.20, 0.47], [-0.06, 0.46]],
    xmax: 0.62, alto: 1.2, archi: [-1.905, -1.21, -0.78, -0.40, -0.095], pilotaZ: -0.75, pilotaScala: 1.08, palpebra: 0.68, telaio: '#3d4231' },
  // come si prepara il modello dal file di Meshy (strumenti/prepara-caccia.mjs, che spiega ogni campo; misure del 6/12):
  // nella POSA misura (apertura vera), beccheggio, dischi, carrello; nel riferimento del GIOCO sotto e pale
  preparazione: {
    misura: 12.42, beccheggio: 11.3, dischi: [[-0.03, 0.775, -4.91]], carrello: [],
    // resti delle gambe sotto l'ala (ventre a −0,55…−0,6) e il serbatoio sganciabile sotto la pancia (chiglia a −1,22)
    sotto: [{ x: [2.2, 2.78], z: [-2.75, -1.55], y: -0.62 }, { x: [0, 0.38], z: [-2.25, -0.95], y: -1.24 }],
    // la finestra finisce a z −4,87, sul bordo della cappottatura: il fondo di una pala (z −4,88…−4,80, 34 cm, nero)
    // resta fuori e lo toglie il passo 5 (togli-isole.mjs). Allargarla qui taglierebbe anche il bordo a scacchi
    pale: [[-5.7, -5.13, 0.15, 2.6], [-5.13, -4.87, 0.2, 2.6]],
  },
  // lo stesso aereo nella battaglia (grafica/flotta.js, modello 'p47', che lì fa anche il Wildcat della pattuglia):
  // gambe larghe sotto le ali, ruotino di coda, pale ferme
  battaglia: {
    modello: 'p47',
    carrello: [
      { x: [1.85, 2.8], z: [-3.7, -2.1], sotto: -0.62, gambe: -0.3 },
      { x: [0, 0.4], z: [2.9, 3.95], sotto: -1.78 },
    ],
    elica: { asse: [-0.024, 0.852], z: 0.5, raggio: 2.0, pale: 4, tagli: [[0.17, 0.45, 0.3], [0.45, 0.885, 0.9]] },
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
  crediti: { file: ['carrello-p47.glb', 'giocatore-p47.glb', 'aereo-p47.glb', 'p47.webp'], menu: 'P-47' },
};
