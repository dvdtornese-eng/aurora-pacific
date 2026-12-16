// Aurora Squadron: Pacific 1942 — scheda del P-51D MUSTANG (12/12, W1: registro degli aerei). Tutto quello che il gioco sa
// di questo aereo, tranne i numeri della simulazione (sim/aerei-dati.js). Come si aggiunge un aereo: AGGIUNGERE-UN-AEREO.md.
// Misure in metri nel riferimento dell'aereo preparato: muso verso −z, y in alto, origine sull'asse dell'elica a metà
// lunghezza. Il P-51D è il primo aereo del gioco e ha un costruttore suo (grafica/mustang.js): ogiva rossa, tettuccio a
// bolla disegnato su misura (grafica/tettuccio.js, creaTettuccio), alettoni, flap, equilibratori e timone che si muovono
// (grafica/superfici.js, misure lì). Se Davide rifà il modello, tutte le misure qui vanno riprese sul file nuovo.

// (4/12) il tettuccio: la pianta è quella del tettuccio del file: il parabrezza comincia dove comincia il suo, l'arco sta
// sul suo montante, la bolla finisce dove finisce il suo vetro dipinto
const DA = -1.76;           // dove comincia il parabrezza, sul dorso verde oliva del muso
const ARCO = -1.25;         // l'arco fra parabrezza e bolla
const A = 0.20;             // dove finisce la bolla, sulla schiena

export default {
  id: 'p51',
  // la voce dell'hangar (carriera.js, CATALOGO). tipo: 'free' (si ha subito), 'punti' (si apre coi punti), 'premium'.
  // pronto: false finché il modello per il giocatore non ha il tettuccio di vetro col pilota dentro (regola del 4/12)
  catalogo: { nome: 'P-51D MUSTANG', breve: 'P-51D', tipo: 'free', punti: 0, pronto: true,
    testo: 'Your first fighter. Fast, steady, good in a turn: the plane every other one is measured against.' },
  // (15/12, N5) la sigla corta per il selettore sottile sopra FLY (src/menu): la stessa di catalogo.breve, al massimo
  // 8 caratteri; strumenti/controlla-aerei.mjs ferma la build se manca o se le due non coincidono
  sigla: 'P-51D',
  // il modello del giocatore (strumenti/prepara-p51.mjs) e chi lo monta: 'mustang' = grafica/mustang.js
  modello: { file: new URL('../modelli/p51d.glb', import.meta.url).href, costruttore: 'mustang' },
  // il carrello che esce e rientra (grafica/carrello.js, fatto con strumenti/prepara-carrello.mjs)
  carrello: new URL('../modelli/carrello-p51.glb', import.meta.url).href,
  // la sagoma dall'alto per il selettore sopra FLY (strumenti/crea-sagome.mjs): giro in gradi per il muso in su
  // (16/12) dove si appendono bombe, grappoli e razzi sotto le ali (grafica/ordigni.js, montaCarico); messi a occhio con le foto da sotto
  // zr: la linea dei razzi (z), centrata nella corda dell'ala dove stanno, più corti della bomba per non sporgere
  carico: { z: -1.38, zr: -1.73, ala: [[2.75, -1.09], [3.5, -1.03], [4.0, -0.95], [4.5, -0.88], [5.0, -0.8], [5.5, -0.74]], stazioni: { bombe: [2.85, 3.57, 4.29], grappolo: [4.29, 3.57], razzi: [5.45, 5.18, 4.91, 4.64, 4.37, 4.1, 3.83, 3.56] } },
  sagoma: { giro: 0 },
  // l'immagine della visuale COCKPIT (grafica/cabine.js, fatta con strumenti/cabine/cabina.py)
  cabina: new URL('../grafica/cabine/p51d.webp', import.meta.url).href,
  // gli occhi del pilota nella visuale COCKPIT: chinato sul collimatore, 25 cm più avanti di quando sta appoggiato
  // (0, 0,6, −0,8), e appena più su
  occhi: [0, 0.66, -1.05],
  // dove si attacca la camera nelle visuali da fuori (scena.js, VISTE), trovati provando con ?debug.
  // dorso: sopra la fusoliera dietro il tettuccio · ala: sull'ala sinistra, fuori dalle mitragliatrici · muso: sopra la
  // cappottatura, dietro il disco dell'elica · coda: dietro e sopra la deriva
  attacchi: { dorso: [0.45, 0.95, 1.9], ala: [-3.3, -0.3, -1.1], muso: [0, 0.85, -2.7], coda: [0, 1.5, 6.3] },
  // le canne delle armi dell'ala destra (la sinistra è uguale con x negativa): il centro della bocca di ognuna, misurato
  // sul file (5/12, Davide: «gli spari partono ancora dalle ali ma devono partire da dove sono esattamente i cannoncini»).
  // Il modello di Meshy ha DUE canne per ala che sporgono 4 cm dal bordo d'attacco (il P-51D vero ne ha tre), larghe
  // 10 cm: la interna e la esterna. Da qui partono il lampo e il disegno dei colpi (scena.js, traccianti); in sim/volo.js
  // i colpi partono a 2,6 m dal centro all'altezza dell'asse, e non cambia. Se Davide rifà il modello vanno rimisurate:
  // i vertici più avanti del bordo d'attacco tra x 1,9 e 2,5, y tra −1,1 e −0,6 (z sotto −2,54), il centro di ogni gruppo
  bocche: [[2.078, -0.849, -2.56], [2.31, -0.836, -2.556]],
  // l'elica (grafica/mustang.js la fa: nel file era ferma ed è stata tolta), misure prese sul file (prepara-p51.mjs le stampa)
  elica: {
    faccia: -4.61,   // la faccia della cappottatura, dove poggia l'ogiva
    disco: 0.24,     // le pale girano 0,24 m davanti alla base dell'ogiva
    raggio: 1.70,    // Hamilton Standard da 3,40 m
    pale: 4,
    // l'ogiva: distanza dalla base (verso avanti) → raggio, misurata sull'ogiva del file prima di toglierla
    ogiva: [[0, 0.41], [0.07, 0.41], [0.12, 0.40], [0.18, 0.39], [0.24, 0.38], [0.30, 0.37], [0.36, 0.34], [0.42, 0.32],
      [0.48, 0.30], [0.54, 0.27], [0.60, 0.24], [0.66, 0.21], [0.72, 0.17], [0.78, 0.13], [0.84, 0.04], [0.86, 0]],
  },
  // il tettuccio di vetro (grafica/tettuccio.js, creaTettuccio: solo per il P-51D; gli altri usano creaTettuccioDalFile)
  tettuccio: {
    da: DA, arco: ARCO, a: A,
    // il bordo della cabina, [z, y]: 3 mm sopra lo scalino dove il vetro dipinto del file finisce sulla lamiera (sezioni
    // del file ogni 15-30 cm). Davanti scende dal dorso del muso lungo i lati del parabrezza, che nel file arrivano più in
    // basso; all'arco risale sul bordo della bolla, che poi scende un poco verso la coda
    bordo: [[DA - 0.02, 0.125], [-1.62, -0.062], [-1.45, -0.137], [-1.31, -0.162], [-1.29, -0.162], [-1.21, -0.067],
      [-0.60, -0.087], [-0.15, -0.112], [A + 0.02, -0.152]],
    // la cima del tettuccio: [z, y]. Il parabrezza è dritto (lastre piane) fino all'arco, poi la bolla, più alta sopra la
    // testa del pilota e chiusa in basso sulla schiena
    cima: [[DA, 0.16], [ARCO, 0.50], [-1.10, 0.54], [-0.86, 0.56], [-0.62, 0.545], [-0.40, 0.49], [-0.18, 0.39],
      [0.02, 0.24], [A, 0.03]],
    pilotaZ: -0.86,    // la testa del pilota (z), sotto la cima: lascia 9 cm d'aria sopra il casco
    palpebra: 0.106,   // l'altezza della palpebra del cruscotto (appena sotto il dorso verde davanti al parabrezza)
    // la pianta del vetro sul bordo, [z, mezza larghezza]: quella del taglio del file, liscia (le misure, ogni 5 cm, sono
    // in togliTettuccio). Il vetro sta fra questa e 12 mm più in fuori, dove il taglio lo chiede
    pianta: [[DA, 0.225], [-1.66, 0.30], [-1.55, 0.31], [-1.25, 0.318], [-0.95, 0.326], [-0.70, 0.33], [-0.50, 0.318],
      [-0.30, 0.29], [-0.10, 0.266], [0.05, 0.235], [A, 0.16]],
  },
  // lo stesso aereo nella battaglia (grafica/flotta.js, modello 'p51': i P-51D amici e parcheggiati, con le ruote giù).
  // carrello: le scatole dei triangoli da togliere in volo (grafica/carrelli.js, CARRELLI); elica: asse e tagli delle
  // pale ferme (ELICHE). Misure sul modello della battaglia, non su quello del giocatore
  battaglia: {
    modello: 'p51',
    carrello: [
      { x: [0.75, 2.8], z: [-3.2, -1.1], sotto: -0.9, gambe: -0.62, pelle: [-0.54, 1.5, 0.2, -2.1, -0.33] },
      { x: [0, 0.75], z: [-2.9, -1.4], sotto: -1.5, gambe: -0.95, pelle: [-0.7, 0.3, 0.3, -2.4, -0.23] },      // portelli interni aperti sotto la pancia
      { x: [0, 0.3], z: [2.1, 3.2], sotto: -1.25 },
    ],
    elica: { asse: [0.026, 0.628], z: 0.55, raggio: 1.75, pale: 4, tagli: [[0.29, 0.79, 0.6]] },
  },
  // (15/12, N5) il motore che si sente: il TIPO di src/audio/gioco.js (MOTORE), 'merlin' (due anelli registrati, giri
  // bassi e alti, mescolati con la manetta) o 'radiale' (un anello), sui fogli di src/audio/banca-dati.js.
  // Qui: Merlin V-1650 (V12): i due anelli registrati «merlinBasso» e «merlinAlto».
  // controlla-aerei.mjs controlla che la voce esista e che gioco.js suoni lo stesso motore
  suonoMotore: 'merlin',
  // (15/12, N5) regola PERMANENTE di Davide (4/12): visto da fuori l'aereo del giocatore ha il tettuccio di vetro
  // trasparente col pilota dentro. Il vetro lo fa grafica/tettuccio.js (materialeVetro, trasparente), il pilota
  // grafica/pilota-vivo.js; qui si dichiara che questo aereo li ha. Un aereo pronto con false ferma la build
  vetro: { trasparente: true, pilota: true },
  // i crediti (strumenti/controlla-aerei.mjs li cerca): i file in CREDITS.md, il nome nei crediti del menu (index.html)
  crediti: { file: ['carrello-p51.glb', 'p51d.glb', 'aereo-p51.glb', 'p51d.webp'], menu: 'P-51D' },
};
