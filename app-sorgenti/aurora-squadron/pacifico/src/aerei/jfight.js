// Aurora Squadron: Pacific 1942 — scheda del JAPANESE FIGHTER (16/12, creata da strumenti/aereo-nuovo/nuovo-aereo.mjs). Tutto quello che
// il gioco sa di questo aereo, tranne i numeri della simulazione (sim/aerei-dati.js). Come si completa: AGGIUNGERE-UN-AEREO.md;
// cosa deve consegnare Davide: strumenti/aereo-nuovo/SCHEDA-MODELLO.md.
// Le righe marcate con DA MISURARE (fra parentesi quadre) sono segnaposto: vanno rifatte sul file preparato (muso −z, y in alto,
// origine sull'asse dell'elica a metà lunghezza, metri). strumenti/controlla-aerei.mjs ferma la build finché la scheda è
// incompleta e non lascia mettere pronto: true se ne resta una.
export default {
  id: 'jfight',
  // [DA VERIFICARE] che aereo sia: dal rendering ricorda un caccia giapponese a motore radiale con il lungo ogivone (stile Raiden/Shiden), codice di
  // coda «3D-1195» (Meshy): non riconosciuto con certezza, quindi resta il nome generico. Punti e frase sono numeri di prova
  catalogo: { nome: 'JAPANESE FIGHTER', breve: 'J-FIGHT', tipo: 'punti', punti: 14000, pronto: true,   // [DA VERIFICARE] punti con Davide
    testo: 'A nimble Japanese fighter: light, quick to turn, but thin armor. Fight smart.' },
  sigla: 'J-FIGHT',
  modello: { file: new URL('../modelli/giocatore-jfight.glb', import.meta.url).href, costruttore: 'caccia' },
  // il carrello che esce e rientra: il modello di Meshy vola col carrello chiuso, perciò gambe e ruote sono costruite a codice
  // (strumenti/carrello-jfight-a-codice.mjs) [DA VERIFICARE] la forma vera
  carrello: new URL('../modelli/carrello-jfight.glb', import.meta.url).href,
  // dove si appendono bombe, grappoli e razzi sotto le ali (grafica/ordigni.js, montaCarico): ventre dell'ala misurato sul file
  // (x 2: −0,73 … x 5: −0,42), stazioni fra i carenaggi dei cannoni e la punta [DA VERIFICARE] a occhio con le foto da sotto
  carico: { z: -0.77, zr: -1.16, ala: [[2.5, -0.68], [3, -0.61], [4, -0.51], [5, -0.42], [5.5, -0.35]], stazioni: { bombe: [2.7, 3.42, 4.14], grappolo: [4.14, 3.42], razzi: [5.3, 5.03, 4.76, 4.49, 4.22, 3.95, 3.68, 3.41] } },
  sagoma: { giro: 0 },
  // [DA VERIFICARE] cabina SEGNAPOSTO: è quella del Corsair (f4u.webp, copiata): quadranti e scritte americane. Senza Blender non
  // si è potuta rifare una cabina giapponese (strumenti/cabine/cabina.py)
  cabina: new URL('../grafica/cabine/jfight.webp', import.meta.url).href,
  occhi: [0, 1.02, -0.3],
  attacchi: { dorso: [0.45, 2.1, 1.5], ala: [-3.0, 0.3, -0.5], muso: [0, 1.2, -2.6], coda: [0, 2.6, 6.8] },
  // le canne sono nel file: due coppie sotto l'ala, misurate sul modello posato (x 1,845 e 3,86; punte a z −2,81 e −2,48)
  bocche: [[1.845, -0.42, -2.81], [3.86, -0.485, -2.48]],
  // il file ha solo l'ogiva (nessuna pala): disco dietro l'ogiva (z −3,95), tre pale di 1,55 m [DA VERIFICARE] pale e raggio
  eliche: [{ x: 0, z: -3.95, pale: 3, raggio: 1.55, verso: 1 }],
  tettuccio: { da: -1.04, arco: -0.48, a: 0.78, bordo: [[-1.06, 0.80], [-0.95, 0.70], [-0.80, 0.52], [-0.50, 0.50], [0.10, 0.50], [0.40, 0.55], [0.65, 0.68], [0.80, 0.80]],
    xmax: 0.62, alto: 1.15, archi: [-1.02, -0.48, 0.2, 0.76], pilotaZ: -0.1, pilotaScala: 1.15, palpebra: 0.68, telaio: '#3a3f36' },
  // come si prepara il modello dal file di Meshy (strumenti/prepara-caccia.mjs spiega ogni campo; misure del 16/12 sul file posato):
  // apertura scelta 11 m (lunghezza che ne esce: 9,11 m); muso già dritto; asse dell'elica a y −0,5; il file non ha carrello né pale
  preparazione: { misura: 11, beccheggio: 0, dischi: [[0, -0.5, -3.95]], carrello: [], sotto: [], pale: [] },
  // lo stesso aereo nella battaglia: ancora non vola come gregario o nemico, nessuna scatola da togliere
  battaglia: { modello: 'jfight', carrello: [], elica: null },
  suonoMotore: 'radiale',   // src/audio/gioco.js, MOTORE, dice lo stesso
  vetro: { trasparente: true, pilota: true },   // tettuccio di vetro col pilota dentro (grafica/tettuccio.js, pilota-vivo.js)
  crediti: { file: ['giocatore-jfight.glb', 'carrello-jfight.glb', 'jfight.webp'], menu: 'Japanese Fighter' },
};
