// Aurora Squadron: Pacific 1942 — scheda del C-47 SKYTRAIN (18/12). Il trasporto bimotore di Douglas (il DC-3 militare), pilotabile come
// gli altri aerei del giocatore. Modello di Meshy («plane», set 2026) di Davide, preparato con prepara-caccia.mjs: apertura 29,11 m e
// lunghezza 19,43 m VERE (`lunghezza`: il file ha la fusoliera più lunga di quella vera rispetto all'apertura, 0,80 contro 0,667; si
// stringe lungo il muso, ruote ed eliche si misurano dopo). Muso −z, y in alto, origine sull'asse delle eliche a metà lunghezza.
// Il file ha le strisce bianche e nere dello sbarco in Normandia (giugno 1944): nel 1942 non c'erano [DA VERIFICARE se si ridipinge] e il
// «US 36608» sul fianco destro è a specchio. La fusoliera del file è alta 3,4 m (la vera 2,5 m) [DA VERIFICARE].
// Il C-47 vola come un aereo del giocatore (costruttore `caccia`) ma ha DUE motori: due eliche, una per gondola. È disarmato: la
// mitragliatrice è solo simbolica (il gioco vuole una bocca di fuoco). Un solo pilota, al centro [DA VERIFICARE].
export default {
  id: 'c47',
  catalogo: { nome: 'C-47 SKYTRAIN', breve: 'C-47', tipo: 'punti', punti: 18000, pronto: true,   // [DA VERIFICARE] punti con Davide
    testo: 'The Skytrain: the big twin-engine transport. Slow and tough, with only a token machine gun. Fly it carefully.' },
  sigla: 'C-47',
  modello: { file: new URL('../modelli/giocatore-c47.glb', import.meta.url).href, costruttore: 'caccia' },
  // il carrello che esce e rientra (grafica/carrello.js, prepara-carrello.mjs): due principali sotto le gondole, ruotino di coda
  carrello: new URL('../modelli/carrello-c47.glb', import.meta.url).href,
  // dove si appendono bombe e razzi sotto le ali (grafica/ordigni.js): fuori dalle gondole [DA VERIFICARE a vista]. Il C-47 vero non porta
  // carichi: ci sono solo dove una missione o la battaglia libera li prevedono
  carico: { z: -1.0, zr: -1.2, ala: [[4.4, -0.7], [5.4, -0.55], [6.4, -0.43], [7.4, -0.33], [8.4, -0.17], [9.4, -0.04]],
    stazioni: { bombe: [4.6, 5.3, 6.0], grappolo: [6.0, 5.3], razzi: [9.4, 9.1, 8.8, 8.5, 8.2, 7.9, 7.6, 7.3] } },
  sagoma: { giro: 0 },
  cabina: new URL('../grafica/cabine/c47.webp', import.meta.url).href,
  occhi: [0, 2.3, -7.7],   // il pilota sotto il vetro, dietro il parabrezza del muso (y sul riferimento del gioco: l'asse delle eliche sta 1,66 m sopra il fondo del file)
  attacchi: { dorso: [0.45, 3.6, 0.0], ala: [-6.5, 1.0, -0.5], muso: [0, 3.2, -6.8], coda: [0, 5.2, 12.4] },   // (18/12) muso sopra il parabrezza, dietro la punta (prima dentro la punta: non si vedeva niente dell'aereo); controllo: strumenti/controlla-visuali.mjs [DA VERIFICARE a occhio]
  // la mitragliatrice simbolica: due canne appena sopra il muso
  bocche: [[0.12, 0.95, -9.9], [-0.12, 0.95, -9.9]],
  // due eliche a tre pale (Hamilton Standard), una per gondola, in versi opposti; il piano sta davanti al labbro della cappottatura
  eliche: [{ x: 2.96, z: -7.15, pale: 3, raggio: 1.85, verso: 1 }, { x: -2.96, z: -7.15, pale: 3, raggio: 1.85, verso: -1 }],
  // il vetro del pilota: parabrezza e bolla sul muso, davanti all'ala
  tettuccio: { da: -8.55, arco: -7.9, a: -6.7, bordo: [[-8.57, 1.95], [-8.3, 2.0], [-7.9, 2.02], [-7.3, 2.05], [-6.75, 2.08], [-6.68, 2.08]],
    xmax: 0.62, liscia: 40, alto: 3.1, archi: [-8.5, -7.9, -7.3, -6.75], pilotaZ: -7.7, pilotaScala: 1.15, palpebra: 2.2, telaio: '#3a3f36' },
  // come si prepara il modello dal file di Meshy (strumenti/prepara-caccia.mjs spiega ogni campo); misure 18/12 nella POSA:
  // dischi = centro del disco di ogni elica; le scatole del carrello (ruote e gambe sotto le gondole, ruotino di coda) stanno in `battaglia`
  preparazione: { misura: 29.11, lunghezza: 19.43, beccheggio: 0, dischi: [[2.96, -1.66, -7.15], [-2.96, -1.66, -7.15]],
    carrello: [],
    sotto: [],
    pale: [[-7.95, -6.88, 0.6, 2.6, 1.4], [-8.2, -6.6, 1.0, 2.8, 0, -0.85]] },
  // lo stesso aereo nella battaglia (grafica/flotta.js, modello 'c47'): il suo carrello e le sue pale restano come sono
  battaglia: { modello: 'c47', elica: null,
    carrello: [{ x: [2.4, 3.6], z: [-5.4, -3.9], sotto: -2.75, gambe: -2.4 }, { x: [0, 0.45], z: [6.5, 7.6], sotto: -2.1 }] },
  // radiale Pratt & Whitney R-1830: l'anello registrato «radiale» (src/audio/gioco.js, MOTORE, deve dire lo stesso)
  suonoMotore: 'radiale',
  // regola di Davide (4/12): tettuccio di vetro trasparente col pilota dentro (grafica/tettuccio.js)
  vetro: { trasparente: true, pilota: true },
  crediti: { file: ['carrello-c47.glb', 'giocatore-c47.glb', 'aereo-c47.glb', 'c47.webp'], menu: 'C-47 Skytrain' },
};
