// Aurora Squadron: Pacific 1942 — scheda del G4M «BETTY» (18/12), id `g3m` (il nome del file e del modello in battaglia, dal 25/11:
// lì è il bombardiere bimotore giapponese). Modello di Meshy (l'«Emerald Warbird» di Davide, dipinto «G4M2e»: è un G4M, non un G3M
// «Nell»: apertura 24,9 m e lunghezza 20,0 m contro i 25,0 e 16,5 m del G3M) [DA VERIFICARE]. Preparato con prepara-caccia.mjs
// (file già leggero, ~5.000 triangoli: niente semplificazione) e togli-isole.mjs; il carrello è a parte (prepara-carrello.mjs,
// ALLINEA=Destra:0.151 perché le ruote del file erano 15 cm sfalsate). Muso −z, y in alto, origine sull'asse delle eliche a metà
// lunghezza. Il bombardiere vola come un aereo del giocatore (costruttore `caccia`) ma ha DUE motori: due eliche, una per gondola.
// Il pilota è uno solo (la serra di vetro ne ha due, il secondo non c'è) [DA VERIFICARE].
export default {
  id: 'g3m',
  catalogo: { nome: 'G4M BETTY', breve: 'G4M', tipo: 'punti', punti: 20000, pronto: true,   // [DA VERIFICARE] punti con Davide
    testo: 'The Betty: the long-range twin-engine bomber of the Japanese Navy. Big and slow to turn, thin armor, a heavy load of bombs.' },
  sigla: 'G4M',
  modello: { file: new URL('../modelli/giocatore-g3m.glb', import.meta.url).href, costruttore: 'caccia' },
  // il carrello che esce e rientra (grafica/carrello.js, prepara-carrello.mjs): due principali sotto le gondole, ruotino di coda
  carrello: new URL('../modelli/carrello-g3m.glb', import.meta.url).href,
  // dove si appendono bombe e razzi sotto le ali (grafica/ordigni.js, montaCarico): fuori dalle gondole (che arrivano a x 4,4); la linea del
  // ventre dell'ala (diedro) è letta sulle viste ortogonali del modello, la stiva delle bombe del G4M non si vede [DA VERIFICARE a vista]
  carico: { z: -1.2, zr: -1.5, ala: [[4.8, -0.2], [5.6, -0.17], [6.4, -0.13], [7.2, -0.08], [8.0, -0.02], [8.8, 0.05]],
    stazioni: { bombe: [5.0, 5.7, 6.4], grappolo: [6.4, 5.7], razzi: [8.8, 8.5, 8.2, 7.9, 7.6, 7.3, 7.0, 6.7] } },
  sagoma: { giro: 0 },
  cabina: new URL('../grafica/cabine/g3m.webp', import.meta.url).href,
  occhi: [0, 1.55, -5.35],   // il pilota sotto la serra di vetro, davanti alla torretta dorsale
  attacchi: { dorso: [0.45, 2.7, 2.5], ala: [-6.4, 1.3, -2.0], muso: [0, 2.2, -6.2], coda: [0, 4.2, 13.0] },   // (18/12) ala 0,8 m sopra il dorso dell'ala (prima sul dorso: la camera tagliava l'ala), muso sopra la serra perché si veda il lungo muso; controllo: strumenti/controlla-visuali.mjs [DA VERIFICARE a occhio]
  // la mitragliatrice da 7,7 mm del muso (il cannone da 20 mm sta in coda): le canne sono nella punta del vetro, vicino all'asse
  bocche: [[0.10, 0.5, -10.3], [-0.10, 0.5, -10.3]],
  // due eliche a tre pale, una per gondola, in versi opposti (Mitsubishi Kasei, radiale a 14 cilindri; il piano sta davanti al labbro della cappottatura)
  eliche: [{ x: 3.32, z: -6.6, pale: 3, raggio: 1.75, verso: 1 }, { x: -3.32, z: -6.6, pale: 3, raggio: 1.75, verso: -1 }],
  // il vetro del pilota: dal parabrezza (z −6,75) a dietro i sedili (z −4,0); il telaio è quello del file (serra di Meshy), il vetro ci si stende sopra
  tettuccio: { da: -6.75, arco: -6.2, a: -4.0, bordo: [[-6.77, 1.30], [-6.45, 1.18], [-6.0, 1.12], [-5.0, 1.12], [-4.2, 1.12], [-3.98, 1.12]],
    xmax: 0.8, alto: 2.0, telaioFile: true, liscia: 0, archi: [], pilotaZ: -5.2, pilotaScala: 1.1, palpebra: 1.3, telaio: '#2f3d2a' },
  // come si prepara il modello dal file di Meshy (strumenti/prepara-caccia.mjs spiega ogni campo); misure 18/12:
  // nella POSA apertura vera (25 m: il file è già a 25,0), dischi, carrello (le scatole sono quelle della battaglia, grafica/carrelli.js);
  // nel riferimento del GIOCO `sotto` toglie i resti delle gambe sotto le gondole e `pale` le pale ferme del file
  preparazione: { misura: 25, beccheggio: 0, dischi: [[3.32, -0.37, -6.6], [-3.32, -0.37, -6.6]], carrello: [],
    sotto: [{ x: [2.5, 4.5], z: [-4.2, -2.5], y: -1.05 }, { x: [2.5, 4.5], z: [-5.2, -3.3], y: -1.2, punta: true }],
    pale: [[-6.95, -6.1, 0.35, 2.3]] },
  // lo stesso aereo nella battaglia (grafica/flotta.js, modello 'g3m', in FLOTTA dal 25/11): il suo carrello e le sue pale restano come sono
  battaglia: { modello: 'g3m', carrello: [], elica: null },
  // radiale a 14 cilindri: l'anello registrato «radiale» (src/audio/gioco.js, MOTORE, deve dire lo stesso)
  suonoMotore: 'radiale',
  // regola di Davide (4/12): tettuccio di vetro trasparente col pilota dentro (grafica/tettuccio.js, creaTettuccioDalFile)
  vetro: { trasparente: true, pilota: true },
  crediti: { file: ['carrello-g3m.glb', 'giocatore-g3m.glb', 'aereo-g3m.glb', 'g3m.webp'], menu: 'G4M Betty' },
};
