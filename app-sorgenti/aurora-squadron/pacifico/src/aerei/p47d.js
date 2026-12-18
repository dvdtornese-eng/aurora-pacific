// Aurora Squadron: Pacific 1942 — scheda del P-47D RAZORBACK (18/12, creata da strumenti/aereo-nuovo/nuovo-aereo.mjs, completata da Icaro).
// Tutto quello che il gioco sa di questo aereo, tranne i numeri della simulazione (sim/aerei-dati.js). Come si completa: AGGIUNGERE-UN-AEREO.md;
// cosa deve consegnare Davide: strumenti/aereo-nuovo/SCHEDA-MODELLO.md.
// VARIANTE del P-47 (id `p47`): «Olive Thunderbolt» di Davide (Meshy, originale sul Mac: Meshy_AI_Olive_Thunderbolt_20261116_texture.glb,
// materiali in materiali-meshy-1812/olive-thunderbolt.glb sul ramo claude/meshy-caccia-1812). È un P-47D «razorback» (dorso a lisca dietro
// l'abitacolo, tettuccio a serra con telaio) verde oliva con le strisce d'invasione bianche e nere del D-Day e le stelle USA, quindi lo STESSO
// aereo del P-47 già nell'hangar con un'altra verniciatura: stessi numeri di volo (sim/aerei-dati.js: `...AEREI.p47`), stessi punti per aprirlo,
// stesso motore (radiale R-2800 a quattro pale), la cabina del P-47. Strisce d'invasione = giugno 1944, non Pacifico 1942: sono nel modello di
// Davide e restano [DA VERIFICARE con Davide se le vuole comunque].
// Misure prese il 18/12 sul file di Meshy preparato (muso −z, y in alto, origine sull'asse dell'elica a metà lunghezza, metri). Il modello è
// uniforme (nessuna deformazione): apertura 12,42 m (vera) → lunghezza 11,73 m (vera 11,0 m, +6%) e altezza con le ruote 4,05 m (vera ~4,4 m)
// [DA VERIFICARE: il rapporto lunghezza/apertura del file è 0,94, quello vero del P-47D 0,89].
export default {
  id: 'p47d',
  variante: 'p47',   // (18/12) di quale aereo è una variante: stessi numeri di volo, punti e motore; controlla-aerei.mjs lo verifica
  catalogo: { nome: 'P-47D RAZORBACK', breve: 'P-47D', tipo: 'punti', punti: 15000, pronto: true,   // [DA VERIFICARE con Davide] i punti: come il P-47
    testo: 'The Jug in olive drab and D-Day stripes: the same heavy punch and thick hide as the P-47, in a razorback.' },
  sigla: 'P-47D',
  modello: { file: new URL('../modelli/giocatore-p47d.glb', import.meta.url).href, costruttore: 'caccia' },
  // il carrello che esce e rientra (grafica/carrello.js): estratto dal modello di Meshy (strumenti/prepara-carrello.mjs, poi i portelli interni
  // tolti con strumenti/p47d-filtra-carrello.mjs): due gambe sotto le ali e il ruotino di coda
  carrello: new URL('../modelli/carrello-p47d.glb', import.meta.url).href,
  // dove si appendono bombe, grappoli e razzi sotto le ali (grafica/ordigni.js, montaCarico): le stesse stazioni del P-47; il ventre dell'ala è
  // misurato sul modello (z −1,3…−1,8: la stessa quota a ogni z, il ventre non cambia lungo la corda)
  carico: { z: -1.3, zr: -1.7, ala: [[3, -0.53], [3.5, -0.47], [4, -0.42], [4.5, -0.36], [5, -0.3], [5.5, -0.25], [6, -0.2]], stazioni: { bombe: [3.2, 3.92, 4.64], grappolo: [4.64, 3.92], razzi: [5.85, 5.58, 5.31, 5.04, 4.77, 4.5, 4.23, 3.96] } },
  sagoma: { giro: 0 },
  // la cabina 2D del P-47 (stessa macchina): la visuale COCKPIT è un'immagine fotografata dagli occhi del pilota, non dipende dal tettuccio 3D
  cabina: new URL('../grafica/cabine/p47.webp', import.meta.url).href,
  occhi: [0, 1.07, -0.62],   // 9 cm sopra il centro della testa e 20 cm davanti (come nel P-47: testa 0,83 → occhi 0,92)
  attacchi: { dorso: [0.45, 2.2, 2.2], ala: [-3.3, 0.1, -0.6], muso: [0, 1.2, -3.6], coda: [0, 2.9, 7.5] },
  // le canne sono nel file: le due esterne dell'ala destra, misurate sul modello pieno
  bocche: [[2.709, -0.305, -2.998], [2.871, -0.307, -2.838]],
  // il disco dell'elica: centro dalle punte delle pale (cerchio sui punti), pale a 4, punte a 1,84 m dall'asse
  eliche: [{ x: 0.04, z: -5.3, pale: 4, raggio: 1.84, verso: 1 }],
  // il vetro: windscreen a z −1,47…−0,82, vetro del tettuccio fino al montante a z 0,03 (il dorso a lisca e il finestrino dietro restano del corpo)
  tettuccio: { da: -1.47, arco: -0.82, a: 0.04, bordo: [[-1.49, 0.93], [-1.3, 0.85], [-1.1, 0.81], [-0.82, 0.79], [-0.4, 0.78], [0.06, 0.77]],
    xmax: 0.46, alto: 1.5, archi: [-1.46, -0.82, 0.02], pilotaZ: -0.42, pilotaScala: 1, palpebra: 0.9, telaio: '#4b5136' },
  // come si prepara il modello dal file di Meshy (strumenti/prepara-caccia.mjs, che spiega ogni campo; misure del 18/12):
  // nella POSA misura (apertura vera), beccheggio (misurato sulle punte delle pale e sull'asse della cappottatura: 8,6°, lo stesso angolo che
  // fa toccare le tre ruote nel carrello estratto), dischi, carrello; nel riferimento del GIOCO sotto e pale
  preparazione: {
    misura: 12.42, beccheggio: 8.6, dischi: [[0.04, 0.54, -5.217]],
    carrello: [
      { x: [2.0, 2.95], z: [-3.5, -1.4], sotto: -0.72, gambe: -0.62 },   // gambe, ruote e portello esterno
      { x: [0.71, 1.02], z: [-2.85, -1.7], sotto: -0.88 },               // i portelli interni (lastre sottili ai fianchi della pancia)
      { x: [0, 0.4], z: [3.45, 4.7], sotto: -1.57 },                     // ruotino di coda con la sua forcella (i portelli restano)
    ],
    // niente serbatoi, bombe, piloni né altro appeso: il modello non ne ha (guardato da sotto e di fianco). I bracci della gamba restano nel
    // pozzo dell'ala (tagliarli apriva buchi nella pelle)
    sotto: [],
    // le quattro pale ferme del file (z −5,45…−5,15, raggio fino a 1,85): nel gioco girano quelle di caccia.js; mozzo e ogiva restano
    pale: [[-5.55, -5.14, 0.34, 2.6]],
  },
  // lo stesso aereo nella battaglia (grafica/flotta.js)
  // aereo-p47d.glb = lo stesso modello del giocatore (già senza carrello e senza pale, dritto) ridotto a 6000 triangoli (alleggerisci-modello.mjs, come
  // aereo-jfight.glb): niente da tagliare in volo, quindi `carrello: []` e `tagli: []`; il disco che gira lo mette grafica/elica.js. Riferimento di prepara()
  // (muso −z, centro del riquadro in 0: l'asse dell'elica sta a y −0,284); `z` = metri dal muso al disco
  battaglia: { modello: 'p47d', carrello: [], elica: { asse: [0.04, -0.284], z: 0.55, raggio: 1.84, pale: 4, tagli: [] } },
  suonoMotore: 'radiale',   // radiale Pratt & Whitney R-2800, come il P-47 (src/audio/gioco.js, MOTORE, deve dire lo stesso)
  vetro: { trasparente: true, pilota: true },
  crediti: { file: ['carrello-p47d.glb', 'giocatore-p47d.glb', 'aereo-p47d.glb', 'p47.webp'], menu: 'P-47D' },   // la cabina è quella del P-47 (p47.webp, già in CREDITS.md)
};
