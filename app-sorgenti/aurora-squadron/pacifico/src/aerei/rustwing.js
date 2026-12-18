// Aurora Squadron: Pacific 1942 — scheda del RUSTWING RELIC (18/12, creata da strumenti/aereo-nuovo/nuovo-aereo.mjs, completata da Icaro).
// Tutto quello che il gioco sa di questo aereo, tranne i numeri della simulazione (sim/aerei-dati.js). Come si completa:
// AGGIUNGERE-UN-AEREO.md; cosa deve consegnare Davide: strumenti/aereo-nuovo/SCHEDA-MODELLO.md.
// AEREO NUOVO: «Rustwing Relic» di Davide (Meshy, originale sul Mac: Meshy_AI_Rustwing_Relic_20261025_texture.glb, materiali in
// materiali-meshy-1812/rustwing-relic.glb sul ramo claude/meshy-caccia-1812). Non è un aereo del gioco già presente: caccia monoposto ad ala bassa
// con motore radiale, tettuccio a serra alto, ruotino di coda, due armi sul cofano, pannelli rivettati arrugginiti con punte alari e pannelli
// arancioni. Somiglia a un caccia d'anteguerra americano (Brewster F2A / Curtiss Hawk 75) ma NON è identificabile con certezza:
// [DA VERIFICARE] tipo reale, apertura e lunghezza vere (misure scelte dal modello, non da un aereo vero). Lato americano come f4u.
// Il file di Meshy ha l'elica a DUE pale (una su, una giù, piano inclinato di 18°), non tre: il gioco ne mette due che girano.
export default {
  id: 'rustwing',
  catalogo: { nome: 'RUSTWING RELIC', breve: 'RELIC', tipo: 'punti', punti: 12000, pronto: true,   // [DA VERIFICARE] punti con Davide
    testo: 'A rusty old radial fighter of unknown make: sturdy, nimble and lightly armed.' },
  sigla: 'RELIC',
  modello: { file: new URL('../modelli/giocatore-rustwing.glb', import.meta.url).href, costruttore: 'caccia' },
  // il carrello che esce e rientra (grafica/carrello.js): ruote e gambe ESTRATTE dal modello di Meshy con strumenti/prepara-carrello-rustwing.mjs
  // (non costruite a codice); i portelli a goccia e la tasca nell'ala restano coperti da una lastra nel modello (strumenti/prepara-rustwing.mjs)
  carrello: new URL('../modelli/carrello-rustwing.glb', import.meta.url).href,
  // dove si appendono bombe, grappoli e razzi sotto le ali (grafica/ordigni.js, montaCarico): ventre dell'ala misurato sul file a metà corda
  // (x 2,5: −0,81 … x 5,3: −0,5), stazioni fra la radice e la punta [DA VERIFICARE] a occhio con le foto da sotto (foto-carichi.mjs)
  carico: { z: -0.9, zr: -1.25, ala: [[2.5, -0.84], [3, -0.79], [3.5, -0.73], [4, -0.67], [4.5, -0.61], [5, -0.55], [5.3, -0.5]], stazioni: { bombe: [2.7, 3.4, 4.1], grappolo: [4.1, 3.4], razzi: [5, 4.75, 4.5, 4.25, 4, 3.75, 3.5, 3.25] } },
  sagoma: { giro: 0 },   // [DA VERIFICARE] gradi per avere il muso in su (strumenti/crea-sagome.mjs): 0 come gli altri
  cabina: new URL('../grafica/cabine/rustwing.webp', import.meta.url).href,
  occhi: [0, 0.98, -0.6],
  attacchi: { dorso: [0.45, 2.0, 1.5], ala: [-3.3, 0.2, -0.8], muso: [0, 1.3, -2.8], coda: [0, 2.6, 6.9] },   // [DA VERIFICARE] con ?debug
  // le due armi sono sul cofano, una per lato (x ±1,17), non nell'ala: punte a z −4,53 (la destra a y 0,03, la sinistra più bassa, a −0,19: il
  // gioco le vuole uguali, quindi la media). Il gioco vuole due punti per lato: uguali [DA VERIFICARE] se sono armi vere o finte
  bocche: [[1.17, -0.08, -4.55], [1.17, -0.08, -4.55]],
  // il file ha l'ogiva ma nessuna pala: due pale che girano (come nel file originale) sull'asse dell'elica, mozzo a z −4,329; raggio 1,85 m
  // (le pale del file sono lunghe 1,91 m dal mozzo, inclinate indietro di 18°)
  eliche: [{ x: 0, z: -4.33, pale: 2, raggio: 1.85, verso: 1 }],
  // il vetro: dal parabrezza (z −1,35) alla fine della serra (z 0,88), cima a y 1,17, bordo a 0,42…0,45 (sale a 0,74 davanti, sotto il
  // parabrezza); archi del telaio ai quattro montanti; il telaio è color sabbia come nel file [DA VERIFICARE] a occhio con le foto
  tettuccio: { da: -1.35, arco: -0.83, a: 0.88,
    bordo: [[-1.37, 0.78], [-1.33, 0.74], [-1.15, 0.62], [-1.0, 0.54], [-0.85, 0.47], [-0.7, 0.43], [0.5, 0.42], [0.8, 0.44], [0.9, 0.48]],
    xmax: 0.5, alto: 1.5, archi: [-1.32, -0.83, -0.1, 0.84], pilotaZ: -0.4, pilotaScala: 1.0, palpebra: 0.72, telaio: '#a58f6c', liscia: 12, tangenti: 0.5 },
  // come si prepara il modello dal file di Meshy (strumenti/prepara-rustwing.mjs: una copia di prepara-caccia.mjs con i tagli misurati su
  // questo file, perché il carrello, i baccelli e le due pale non stanno nelle finestre di prepara-caccia). Apertura scelta 10,7 m (lunghezza
  // che ne esce: 9,56 m) [DA VERIFICARE]; beccheggio 4°; asse dell'elica a y 0,45 nella posa. Il file non ha altro da togliere dalle finestre
  preparazione: { misura: 10.7, beccheggio: 4, dischi: [[0, 0.45, -4.25]], carrello: [], sotto: [], pale: [] },
  // lo stesso aereo nella battaglia (grafica/flotta.js, modello 'rustwing', aereo-rustwing.glb: 6000 triangoli dal modello del giocatore, senza
  // carrello né pale). Il file è già senza carrello: nessuna scatola da togliere; il disco dell'elica va sull'asse (nel modello della battaglia, centrato, l'asse sta a y −0,15; a 0,4 m dal muso)
  battaglia: { modello: 'rustwing', carrello: [], elica: { asse: [0, -0.15], z: 0.4, raggio: 1.85, pale: 2, tagli: [] } },
  suonoMotore: 'radiale',   // src/audio/gioco.js, MOTORE, dice lo stesso
  vetro: { trasparente: true, pilota: true },   // tettuccio di vetro col pilota dentro (grafica/tettuccio.js, pilota-vivo.js)
  crediti: { file: ['giocatore-rustwing.glb', 'carrello-rustwing.glb', 'aereo-rustwing.glb', 'rustwing.webp'], menu: 'Rustwing Relic' },
};
