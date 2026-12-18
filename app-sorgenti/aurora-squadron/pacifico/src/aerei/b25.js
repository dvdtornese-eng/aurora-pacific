// Aurora Squadron: Pacific 1942 — scheda del B-25 MITCHELL (18/12). Tutto quello che il gioco sa di questo aereo, tranne i numeri della
// simulazione (sim/aerei-dati.js). Come si completa: AGGIUNGERE-UN-AEREO.md.
// Modello: Meshy «B-25 Mitchell» di Davide (set 2026, ~1,9 milioni di triangoli), preparato con prepara-caccia.mjs (apertura 20,6 m = quella
// vera; il file ha il muso verso −x come gli altri) + cuoci-dettagli.mjs + togli-isole.mjs (18/12). Misure in metri sul file preparato (muso −z,
// y in alto, origine sull'asse delle eliche), prese con viste ortogonali a griglia e a fette: se Davide rifà il modello vanno rimisurate.
// Il bombardiere vola come un aereo del giocatore (stesso costruttore `caccia`) ma ha DUE motori: due eliche, una per gondola. Il carico
// appeso sta sotto le ali FUORI dalle gondole (bombe e razzi come sugli altri aerei, hangar compreso): il ventre dell'ala è misurato sul
// file a z −1,0 (x 4,4…9,4); la stiva delle bombe non si vede [DA VERIFICARE]. Un solo pilota nel tettuccio: il secondo seggiolino e i
// mitraglieri non ci sono [DA VERIFICARE].
export default {
  id: 'b25',
  catalogo: { nome: 'B-25 MITCHELL', breve: 'B-25', tipo: 'punti', punti: 22000, pronto: true,   // [DA VERIFICARE] punti con Davide
    testo: 'The Mitchell: a twin-engine medium bomber. Big, steady and tough, with a nose full of guns. Slow to turn.' },
  sigla: 'B-25',
  modello: { file: new URL('../modelli/giocatore-b25.glb', import.meta.url).href, costruttore: 'caccia' },
  // il carrello che esce e rientra (grafica/carrello.js, fatto con strumenti/prepara-carrello.mjs): due principali sotto le gondole, ruotino davanti
  carrello: new URL('../modelli/carrello-b25.glb', import.meta.url).href,
  sagoma: { giro: 0 },
  // cabina propria del B-25 (strumenti/cabine/cabina.py, b25(): volante a corna, posto di sinistra, vetri del muso, vano dei piedi in vista, 18/12); manca il secondo pilota [DA VERIFICARE con i disegni veri]
  cabina: new URL('../grafica/cabine/b25.webp', import.meta.url).href,
  occhi: [0, 0.98, -4.95],   // il pilota nel tettuccio di vetro, davanti alle gondole
  attacchi: { dorso: [0.45, 2.9, 1.5], ala: [-5.5, 1.3, -0.8], muso: [0, 1.35, -5.4], coda: [0, 4.4, 13.5] },   // (18/12) ala 0,65 m sopra il dorso dell'ala (prima 0,6: DENTRO l'ala), muso più indietro perché si veda la punta; controllo: strumenti/controlla-visuali.mjs [DA VERIFICARE a occhio]
  // otto .50 nel muso (B-25H/J): le canne sono nella punta, vicino all'asse
  bocche: [[0.2, 0.0, -8.3], [0.32, -0.06, -8.28]],
  // due eliche a tre pale (Hamilton Standard), una per gondola, che girano in versi opposti. Il piano sta appena davanti al labbro della cappottatura
  eliche: [{ x: 2.87, z: -4.15, pale: 3, raggio: 1.8, verso: 1 }, { x: -2.87, z: -4.15, pale: 3, raggio: 1.8, verso: -1 }],
  carico: { z: -1.0, zr: -1.3, ala: [[4.4, 0.25], [5.2, 0.28], [6.0, 0.31], [6.8, 0.34], [7.6, 0.38], [8.4, 0.4], [9.4, 0.4]],
    stazioni: { bombe: [4.5, 5.22, 5.94], grappolo: [5.94, 5.22], razzi: [9.4, 9.13, 8.86, 8.59, 8.32, 8.05, 7.78, 7.51] } },   // misurato 18/12, gondola fino a x 3,9 [DA VERIFICARE a vista]
  // il vetro del pilota: dal parabrezza (z −5,66) a dietro il sedile (z −4,0), nel muso tondo; il bordo sta al davanzale dei finestrini (y 0,6)
  tettuccio: { da: -5.66, arco: -4.9, a: -4.0, bordo: [[-5.68, 0.74], [-5.45, 0.66], [-5.2, 0.6], [-4.6, 0.58], [-4.1, 0.6], [-3.98, 0.62]],
    xmax: 0.66, liscia: 40, alto: 1.5, archi: [-5.6, -5.0, -4.5, -4.05], pilotaZ: -4.85, pilotaScala: 1.15, palpebra: 0.62, telaio: '#3a3f36' },
  // come si prepara il modello dal file di Meshy (strumenti/prepara-caccia.mjs spiega ogni campo); misure nella POSA, 18/12:
  // dischi = centro del disco di ogni elica; carrello = gambe e ruote sotto le gondole e il ruotino davanti
  preparazione: { misura: 20.6, beccheggio: 0, dischi: [[2.87, -0.15, -4.15], [-2.87, -0.15, -4.15]],
    carrello: [{ x: [1.9, 3.3], z: [-2.2, -0.1], sotto: -1.1, gambe: -0.45 }, { x: [0, 0.5], z: [-6.6, -5.4], sotto: -1.1, gambe: -0.95 }],
    sotto: [],
    // le pale ferme del file (r da 0,38: dentro c'è l'ogiva col mozzo, che resta)
    pale: [[-4.4, -4.0, 0.38, 2.1]] },
  // lo stesso aereo nella battaglia (grafica/flotta.js, modello 'b25', già in FLOTTA da prima: fermo sulle basi)
  battaglia: { modello: 'b25', carrello: [], elica: null },
  // radiale Wright R-2600: l'anello registrato «radiale» (src/audio/gioco.js, MOTORE, deve dire lo stesso)
  suonoMotore: 'radiale',
  // regola di Davide (4/12): tettuccio di vetro trasparente col pilota dentro (grafica/tettuccio.js, creaTettuccioDalFile)
  vetro: { trasparente: true, pilota: true },
  crediti: { file: ['carrello-b25.glb', 'giocatore-b25.glb', 'aereo-b25.glb', 'b25.webp'], menu: 'B-25' },
};
