// Aurora Squadron: Pacific 1942 — scheda del A6M ZERO TSU-46 (18/12). Tutto quello che il gioco sa di questo aereo, tranne i numeri della
// simulazione (sim/aerei-dati.js). Come si completa: AGGIUNGERE-UN-AEREO.md; cosa deve consegnare Davide: strumenti/aereo-nuovo/SCHEDA-MODELLO.md.
// VARIANTE dello Zero (id `a6m`): «Zero Top Down View» di Davide (Meshy, originale sul Mac: Meshy_AI_Mitsubishi_A6M_Zero_Top_Down_View_20260512_texture.glb,
// materiali in materiali-meshy-1812/zero-top-down.glb sul ramo claude/meshy-caccia-1812). È un Mitsubishi A6M Zero verde con hinomaru rossi su ali e
// fusoliera, striscia gialla di riconoscimento sul bordo d'attacco e sulla fusoliera e codice di coda «ツ-46» (TSU-46) [DA VERIFICARE la versione: A6M2
// modello 21 o A6M3 modello 22; punte alari tonde, quindi ala lunga di 12 m], quindi lo STESSO aereo dell'A6M già nell'hangar con un altro modello e
// un'altra verniciatura: stessi numeri di volo (`...AEREI.a6m`), stessi punti, dal lato giapponese come lui (lato.js GIAPPONESI); la cabina è quella dell'A6M.
//
// Come è stato preparato il modello (strumenti/, dalla cartella pacifico/, librerie in /tmp/gltf/node_modules; misure del 18/12 sul file posato):
//   1. a6m46-togli-pale.mjs    /tmp/grezzi/zero-top-down.glb → senza-pale.glb: via le tre pale brune ferme PER COLORE (la cappottatura arriva fra le pale)
//   2. prepara-caccia.mjs      a6m46 senza-pale.glb → giocatore-a6m46.glb (PESANTE=pesante.glb, CARRELLO=car.glb): posa, carrello e serbatoio via, 20.000 triangoli
//   3. a6m46-appiattisci.mjs   sul pesante e sul leggero: spiana i bordi delle piastre sotto le ali e chiude la fessura lasciata nel ventre dal collo del serbatoio
//   4. cuoci-dettagli.mjs      giocatore-a6m46.glb pesante.glb (CUOCI=4096 LATO=2048): texture vere
//   5. togli-isole.mjs         --togli --sotto 1.5: via i pezzi staccati (il filo dell'antenna, le due carenature sul cofano, resti del carrello)
//   6. raddrizza-scritte.mjs   --scrivi: il codice di coda «ツ-46» sul lato destro non è a specchio
//   7. a6m46-liscia-vetro.mjs  rilassa la pelle del tettuccio e la rimette sul modello pieno (senza, il vetro staccato dal guscio ha buchi e schegge nere)
//   8. a6m46-prepara-carrello.mjs  le gambe e il ruotino (copia di prepara-carrello.mjs con a6m46 fra le gambe «dentro» e un filtro z < −3 sulle principali)
//   9. alleggerisci-modello.mjs giocatore-a6m46.glb aereo-a6m46.glb 6000: il modello leggero dei gregari e della battaglia
// Cosa c'era nel file e non c'è più (regola «aerei puliti»): il serbatoio sganciabile sotto la pancia (330 l?) [DA VERIFICARE], due piastre a U sotto le ali
// (a |x| 1,7-2,1, accanto alle gambe), le tre pale ferme, il carrello. Restano l'ogiva bianca (nel file è unita al muso) e l'antenna a pennone sul dorso;
// le pale che girano sono quelle del gioco (grafica/caccia.js: tre, nere con la punta gialla). Non ha pilota dipinto: la cabina è vuota (il pilota lo mette il gioco).
// PROPORZIONI [DA VERIFICARE]: il modello di Meshy è lungo 11,09 m con l'apertura portata a 12,0 m (lunghezza/apertura 0,92; l'A6M2 vero 9,06/12,0 = 0,755:
// fusoliera lunga ~22% più del vero, difetto che ha anche il giocatore-a6m.glb vecchio, 10,8 m); altezza 3,4 m a ruote giù (vera 3,05); gambe lunghe 1,4 m
// sotto il ventre (come l'A6M vecchio); elica di 1,7 m di raggio (vera ~1,45). Si tengono uniformi (misura 12 come l'A6M) in modo che le due varianti
// abbiano la stessa taglia; per correggere la lunghezza servirebbe `forma: {x, z}` e un file riscritto (non c'è ancora nel registro).
export default {
  id: 'a6m46',
  variante: 'a6m',   // (18/12) di quale aereo è una variante: stessi numeri di volo, punti e motore; controlla-aerei.mjs lo verifica
  catalogo: { nome: 'A6M ZERO TSU-46', breve: 'A6M-46', tipo: 'punti', punti: 20000, pronto: true,   // [DA VERIFICARE] punti con Davide (come l'A6M)
    testo: 'The Zero in green with the TSU-46 tail code: the same feather-light agility as the A6M, a different airframe.' },
  sigla: 'A6M-46',
  modello: { file: new URL('../modelli/giocatore-a6m46.glb', import.meta.url).href, costruttore: 'caccia' },
  pilota: 'giap',
  // le gambe e il ruotino di coda, estratti dal modello (strumenti/prepara-carrello.mjs): due principali a x ±1,77 sotto le ali, ruotino in fondo alla coda
  carrello: new URL('../modelli/carrello-a6m46.glb', import.meta.url).href,
  // dove si appendono bombe, grappoli e razzi sotto le ali (grafica/ordigni.js, montaCarico): ventre dell'ala misurato sul file a z −2,1 (a metà corda; il
  // bordo d'attacco sta a −3,45 e il d'uscita a −0,76 per x 3); stazioni come l'A6M, fuori dal pozzo delle gambe (|x| fino a 2,2) [DA VERIFICARE a occhio con le foto da sotto]
  carico: { z: -2.1, zr: -2.23, ala: [[2.25, -0.65], [3, -0.575], [4, -0.497], [5, -0.412], [6, -0.312]], stazioni: { bombe: [2.2, 2.92, 3.64], grappolo: [3.64, 2.92], razzi: [5.65, 5.38, 5.11, 4.84, 4.57, 4.3, 4.03, 3.76] } },
  sagoma: { giro: 0 },
  // la cabina è quella dell'A6M (le varianti riusano quella dell'aereo base): occhi e vetro sono misurati su questo modello, la foto deve combaciare col vetro
  cabina: new URL('../grafica/cabine/a6m.webp', import.meta.url).href,
  occhi: [0, 0.95, -1.5],
  attacchi: { dorso: [0.45, 2.1, 1.7], ala: [-3.3, 0.1, -1.2], muso: [0, 1.3, -2.7], coda: [0, 2.7, 7.2] },
  // le canne dei due cannoni da 20 mm nell'ala destra (nel file non ci sono: il bordo d'attacco a x 2,3-2,6 sta a z −3,45, a metà spessore)
  bocche: [[2.3, -0.42, -3.45], [2.62, -0.42, -3.45]],
  // tre pale brune nel file (punte a 1,7 m dall'asse, il modello pieno le ha a 120°), tolte per colore; il disco sta davanti alla faccia della cappottatura (z −4,95)
  eliche: [{ x: 0, z: -4.99, pale: 3, raggio: 1.7, verso: 1 }],
  // il vetro: parabrezza (da −2,64 a −2,18), tettuccio a serra lungo fino a z −0,1. Il bordo è la linea dove il vetro dipinto finisce sulla lamiera (misurato su
  // una vista di fianco con la maschera verde/non verde: sale verso il muso, y 0,41 a z −0,5 e 0,72 al parabrezza)
  tettuccio: { da: -2.64, arco: -2.18, a: -0.1,
    bordo: [[-2.66, 0.74], [-2.6, 0.72], [-2.45, 0.66], [-2.25, 0.6], [-2.0, 0.565], [-1.75, 0.535], [-1.5, 0.505], [-1.0, 0.45], [-0.5, 0.41], [-0.1, 0.45], [0.0, 0.47]],
    xmax: 0.6, alto: 1.2, archi: [-2.16, -1.7, -1.4, -1.05, -0.75, -0.45, -0.2], pilotaZ: -1.22, pilotaScala: 1.0, palpebra: 0.68, telaio: '#46563f', liscia: 2, tangenti: 0.2, assiale: true },
  // come si prepara il modello dal file di Meshy (strumenti/prepara-caccia.mjs spiega ogni campo; misure del 18/12 sul file posato)
  preparazione: {
    // beccheggio 0: piano delle pale e linea superiore della cappottatura sono orizzontali (nel file l'aereo sta a ruote giù a muso livellato, ruotino di coda corto)
    misura: 12, beccheggio: 0, dischi: [[0, 0.32, -4.93]],
    // gambe e ruote sotto le ali (|x| 1,57-1,95, z −3,97…−3,15) e il ruotino di coda (z 4,46-4,85)
    carrello: [{ x: [1.3, 2.3], z: [-4.1, -3.0], sotto: -0.72, gambe: -0.35 }, { x: [0, 0.4], z: [4.4, 5.0], sotto: -0.72 }],
    // il serbatoio sganciabile sotto la pancia (z −3,6…−1,1; il ventre vero sta a y −0,45 → −0,57 verso la coda) e le due piastre a U sotto le ali
    sotto: [{ x: [0, 0.4], z: [-3.65, -1.4], y: -0.8 }, { x: [0, 0.4], z: [-1.4, -1.0], y: -0.92 }, { x: [1.6, 2.3], z: [-2.8, -1.5], y: -0.67 }],
    pale: [],   // le pale si tolgono per colore (strumenti/a6m46-togli-pale.mjs), non per posizione
  },
  // lo stesso aereo nella battaglia (grafica/flotta.js): modello leggero ridotto da giocatore-a6m46.glb (alleggerisci-modello.mjs, 6000 triangoli), già senza
  // carrello né pale. Il modello non ha le pale: quando entra in FLOTTA il disco che gira dovrebbe stare sull'asse (x 0, y 0, 0,55 m dietro la punta dell'ogiva),
  // cioè  elica: { asse: [0, 0], z: 0.55, raggio: 1.7, pale: 3, tagli: [] }  [DA VERIFICARE in battaglia: non provato, la riga FLOTTA non c'è ancora]
  battaglia: { modello: 'a6m46', carrello: [], elica: null },
  // radiale Nakajima Sakae: l'anello registrato «radiale» (src/audio/gioco.js, MOTORE deve dire lo stesso)
  suonoMotore: 'radiale',
  // regola permanente di Davide (4/12): tettuccio di vetro trasparente col pilota dentro (grafica/tettuccio.js, pilota-vivo.js)
  vetro: { trasparente: true, pilota: true },
  crediti: { file: ['giocatore-a6m46.glb', 'carrello-a6m46.glb', 'aereo-a6m46.glb', 'a6m.webp'], menu: 'A6M-46' },
};
