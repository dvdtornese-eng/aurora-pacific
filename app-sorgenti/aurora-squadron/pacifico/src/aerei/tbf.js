// Aurora Squadron: Pacific 1942 — scheda del TBF AVENGER (16/12, creata da strumenti/aereo-nuovo/nuovo-aereo.mjs). Tutto quello che
// il gioco sa di questo aereo, tranne i numeri della simulazione (sim/aerei-dati.js). Come si completa: AGGIUNGERE-UN-AEREO.md;
// cosa deve consegnare Davide: strumenti/aereo-nuovo/SCHEDA-MODELLO.md.
// Modello: Meshy «Grumman TBF Avenger» di Davide (dic 2026, ~615k triangoli, CC BY 4.0), preparato con prepara-caccia.mjs +
// cuoci-dettagli.mjs (16/12). Misure in metri sul file preparato (muso −z, y in alto, origine sull'asse dell'elica a metà lunghezza),
// prese a fette e con viste ortogonali: se Davide rifà il modello vanno rimisurate. Apertura 16,5 m = quella vera del TBF
// (il modello di Meshy è più tozzo: lungo 13,9 m invece di 12,4). Il file ha una sola pala (le altre le fa caccia.js) e la
// spinta dell'elica è orizzontale (beccheggio 0: l'ogiva è dritta).
export default {
  id: 'tbf',
  catalogo: { nome: 'TBF AVENGER', breve: 'TBF', tipo: 'punti', punti: 16000, pronto: true,   // [DA VERIFICARE] punti con Davide
    testo: 'The Avenger: a big, rugged torpedo bomber. Slow and heavy, takes a beating, hits hard.' },
  sigla: 'TBF',
  modello: { file: new URL('../modelli/giocatore-tbf.glb', import.meta.url).href, costruttore: 'caccia' },
  // il carrello che esce e rientra (grafica/carrello.js, fatto con strumenti/prepara-carrello.mjs)
  carrello: new URL('../modelli/carrello-tbf.glb', import.meta.url).href,
  // dove si appendono bombe, grappoli e razzi sotto le ali (grafica/ordigni.js, montaCarico); ventre dell'ala misurato a fette
  carico: { siluro: { y: -1.76, z: 0.8 }, z: -1.7, zr: -1.99, ala: [[3.5, -0.41], [4.5, -0.36], [5.5, -0.22], [6.5, -0.14], [7.5, -0.03], [8, 0.03]], stazioni: { bombe: [3.6, 4.32, 5.04], grappolo: [5.04, 4.32], razzi: [7.6, 7.33, 7.06, 6.79, 6.52, 6.25, 5.98, 5.71] } },
  // (17/12, Atlante) proporzioni: fusoliera lunga 13,9 m (l'Avenger vero 12,2 con 16,5 di apertura): lunghezza ×0,875 (forma.js)
  forma: { z: 0.875 },
  sagoma: { giro: 0 },
  // [DA VERIFICARE] la cabina COCKPIT è un SEGNAPOSTO: copia di p47.webp (radiale monoposto). La cabina vera del TBF si fa con Blender (strumenti/cabine/cabina.py)
  cabina: new URL('../grafica/cabine/tbf.webp', import.meta.url).href,
  occhi: [0, 1.38, -2.85],   // il pilota davanti, sotto il parabrezza
  attacchi: { dorso: [0.45, 3.0, 2.0], ala: [-4.4, 0.3, -1.0], muso: [0, 1.7, -4.3], coda: [0, 3.3, 8.3] },   // [DA VERIFICARE] le camere (si provano con ?debug)
  // le due mitragliere sono nelle ali, vicino alla fusoliera: bordo d'attacco a z −3,4
  bocche: [[2.3, -0.33, -3.5], [2.55, -0.33, -3.48]],
  // pale: tre (Hamilton Standard). Il piano sta appena davanti al labbro della cappottatura (z −6,53)
  eliche: [{ x: 0, z: -6.68, pale: 3, raggio: 1.98, verso: 1 }],
  tettuccio: { da: -3.62, arco: -3.0, a: 0.15, bordo: [[-3.64, 1.08], [-3.5, 0.98], [-3.3, 0.9], [-2.9, 0.84], [-2.0, 0.82], [0.17, 0.8]],
    xmax: 0.62, liscia: 40, assiale: true, tangenti: 0.4, alto: 1.72, archi: [], pilotaZ: -2.6, pilotaScala: 1.2, palpebra: 1.1, telaio: '#3a3f36' },
  // come si prepara il modello dal file di Meshy (strumenti/prepara-caccia.mjs spiega ogni campo)
  // nella POSA: dischi = centro del disco dell'elica; carrello = gambe e ruote sotto le ali e ruotino di coda
  preparazione: { misura: 16.5, beccheggio: 0, dischi: [[0, -0.275, -6.02]],
    carrello: [{ x: [1.2, 3.1], z: [-3.7, -1.6], sotto: -1.05, gambe: -0.55 }, { x: [0, 0.4], z: [3.0, 4.4], sotto: -1.4 }],
    // i monconi delle gambe rimasti sotto le ali
    sotto: [{ x: [1.9, 2.6], z: [-3.6, -1.5], y: -0.5 }],
    // la pala unica del file (r da 1,2: più dentro c'è la cappottatura col mento, che resta)
    pale: [[-6.2, -5.75, 1.2, 3]] },
  // lo stesso aereo nella battaglia (grafica/flotta.js, modello 'tbf'): stesse scatole del carrello, pala ferma
  battaglia: { modello: 'tbf', carrello: [{ x: [1.2, 3.1], z: [-3.7, -1.6], sotto: -1.05, gambe: -0.55 }, { x: [0, 0.4], z: [3.0, 4.4], sotto: -1.4 }],
    elica: { asse: [0, -0.275], z: 0.3, raggio: 1.98, pale: 3, tagli: [[0.8, 1.3, 1.2]] } },
  // radiale Wright R-2600: l'anello registrato «radiale» (src/audio/gioco.js, MOTORE, deve dire lo stesso)
  suonoMotore: 'radiale',
  // regola di Davide (4/12): tettuccio di vetro trasparente col pilota dentro (grafica/tettuccio.js, creaTettuccioDalFile)
  vetro: { trasparente: true, pilota: true },
  crediti: { file: ['carrello-tbf.glb', 'giocatore-tbf.glb', 'aereo-tbf.glb', 'tbf.webp'], menu: 'TBF Avenger' },
};
