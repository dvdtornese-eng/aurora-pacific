// Aurora Squadron: Pacific 1942 — scheda del A6M ZERO (16/12, creata da strumenti/aereo-nuovo/nuovo-aereo.mjs). Tutto quello che
// il gioco sa di questo aereo, tranne i numeri della simulazione (sim/aerei-dati.js). Come si completa: AGGIUNGERE-UN-AEREO.md;
// cosa deve consegnare Davide: strumenti/aereo-nuovo/SCHEDA-MODELLO.md.
// Giapponese, ma scelto da Davide come aereo pilotabile (16/12). Modello di Meshy (CC BY 4.0, di Davide) preparato il 16/12 con
// strumenti/prepara-caccia.mjs, cuoci-dettagli.mjs, togli-isole.mjs e togli-pilota-dipinto.mjs (il file ha un pilota dipinto
// nella cabina aperta fra parabrezza e tettuccio: si toglie, il pilota lo mette il gioco). Misure in metri prese a fette sul
// file preparato (muso −z, y in alto, origine sull'asse dell'elica a metà lunghezza): se il modello cambia vanno rimisurate.
export default {
  id: 'a6m',
  catalogo: { nome: 'A6M ZERO', breve: 'A6M', tipo: 'punti', punti: 20000, pronto: true,   // [DA VERIFICARE] punti con Davide
    testo: 'The Zero: feather-light and impossibly nimble. Out-turns anything, but one burst and it is gone.' },
  sigla: 'A6M',
  modello: { file: new URL('../modelli/giocatore-a6m.glb', import.meta.url).href, costruttore: 'caccia' },
  // il pilota giapponese (grafica/pilota-vivo.js, FILE.giap; grafica/caccia.js lo legge da qui)
  pilota: 'giap',
  // il carrello che esce e rientra (grafica/carrello.js, fatto con strumenti/prepara-carrello.mjs; le gambe rientrano verso la fusoliera)
  carrello: new URL('../modelli/carrello-a6m.glb', import.meta.url).href,
  // dove si appendono bombe, grappoli e razzi sotto le ali (grafica/ordigni.js, montaCarico): ventre dell'ala misurato a fette
  // (x 2: −0,79, 3: −0,61, 4: −0,43, 5: −0,22), carico a metà corda [DA VERIFICARE a occhio con le foto da sotto]
  carico: { z: -1.41, zr: -1.54, ala: [[2.25, -0.76], [3, -0.62], [4, -0.42], [5, -0.22], [6, -0.03]], stazioni: { bombe: [2.2, 2.92, 3.64], grappolo: [3.64, 2.92], razzi: [5.65, 5.38, 5.11, 4.84, 4.57, 4.3, 4.03, 3.76] } },
  // (17/12, Atlante) proporzioni: fusoliera lunga 10,6 m (lo Zero vero 9,06 con l'ogiva) con 12 m di apertura: lunghezza ×0,852 (forma.js)
  forma: { z: 0.852 },
  sagoma: { giro: 0 },
  // [DA VERIFICARE] cabina: segnaposto, copia di quella del Corsair (un radiale, cabina simile) finché non si costruisce
  // quella dello Zero con Blender (strumenti/cabine/cabina.py)
  cabina: new URL('../grafica/cabine/a6m.webp', import.meta.url).href,
  occhi: [0, 1.1, -1.0],
  attacchi: { dorso: [0.45, 2.1, 1.7], ala: [-3.3, 0.1, -1.2], muso: [0, 1.3, -2.7], coda: [0, 2.7, 7.1] },
  // le canne dei due cannoni da 20 mm nell'ala destra: il bordo d'attacco a x 2,3-2,6 sta a z −2,9, a metà spessore
  bocche: [[2.3, -0.5, -2.9], [2.62, -0.48, -2.9]],
  // quattro pale (così le ha il file di Meshy), punte a 1,88 m dal mozzo; il piano delle pale sta a z −4,86…−5,07
  eliche: [{ x: 0, z: -4.96, pale: 3, raggio: 1.45, verso: 1 }],
  // il vetro: parabrezza (da −2,56 a −2,12), cabina aperta senza vetro fino a −1,43 (dov'era il pilota dipinto), tettuccio
  // lungo fino a z 1,02. Il bordo è la linea dove il vetro dipinto finisce sulla lamiera
  tettuccio: { da: -2.56, arco: -2.12, a: 1.02,
    bordo: [[-2.58, 0.95], [-2.5, 0.94], [-2.26, 0.69], [-2.17, 0.62], [-1.43, 0.62], [0.45, 0.62], [0.6, 0.6], [0.9, 0.68], [1.04, 0.72]],
    xmax: 0.55, alto: 1.5, archi: [-2.14, -1.42, -1.0, -0.6, -0.22, 0.2, 0.52], pilotaZ: -0.78, pilotaScala: 1.12, palpebra: 0.72, telaio: '#b4b8b2', liscia: 12, tangenti: 0.5 },
  // come si prepara il modello dal file di Meshy (strumenti/prepara-caccia.mjs spiega ogni campo)
  preparazione: {
    misura: 12, beccheggio: 10.3, dischi: [[0, 0.56, -4.95]],
    // gambe (con ruote e portelli) sotto le ali, a |x| 0,75-1,6, e il ruotino di coda
    carrello: [{ x: [0.75, 1.6], z: [-3.8, -2.4], sotto: -0.95, gambe: -0.45 }, { x: [0, 0.3], z: [3.4, 4.0], sotto: -1.47 }],
    sotto: [{ x: [0, 0.8], z: [-3.1, -2.4], y: -1.0 }],   // la barra di traversa fra le due gambe
    pale: [[-5.14, -4.83, 0.28, 2.3]],
  },
  // lo stesso aereo nella battaglia: il modello dello Zero che c'è già in grafica/flotta.js (FLOTTA.zero, con le sue scatole
  // del carrello e delle pale ferme in grafica/carrelli.js): niente da rifare
  battaglia: { modello: 'zero', carrello: [], elica: null },
  // radiale Nakajima Sakae: l'anello registrato «radiale» (src/audio/gioco.js, MOTORE deve dire lo stesso)
  suonoMotore: 'radiale',
  // regola permanente di Davide (4/12): tettuccio di vetro trasparente col pilota dentro (grafica/tettuccio.js, pilota-vivo.js)
  vetro: { trasparente: true, pilota: true },
  crediti: { file: ['giocatore-a6m.glb', 'carrello-a6m.glb', 'a6m.webp'], menu: 'A6M' },
};
