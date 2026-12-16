// Aurora Squadron: Pacific 1942 — il catalogo degli effetti di Effekseer (12/12, piano grande W4a).
//
// Ogni voce: un effetto cotto (.efk in effetti/, fatto da strumenti/effekseer/: genera-effetti.mjs scrive il progetto,
// l'editor di Effekseer lo ritocca, cuoci.mjs lo converte) e quante istanze vuole al massimo (per il tetto:
// se Effekseer non ne ha abbastanza libere l'effetto lo fa fiamme.js).
//
// Chi fa cosa quando Effekseer suona (vicino alla camera, post-produzione accesa, motore pronto), in effetti.js:
//  · scoppio (esplodi): Effekseer fa lampo, bagliore, palla di fuoco, fuliggine, onda, condensa e scintille; fiamme.js tiene il
//    fumo che resta (illuminato dal sole, 5-8 s), i detriti con la scia e la polvere a terra;
//  · colpo (colpo su aereo o nave): Effekseer fa lampo, bagliore e scintille; fiamme.js lo sbuffo grigio;
//  · flak: Effekseer fa lampo, cuore di fuoco, sbuffo scuro e scintille; fiamme.js la nuvola che resta.
// Lontano, in bassa, in risparmio, o prima che il motore arrivi: tutto fiamme.js, come prima.

export const CATALOGO = {
  // istanze: quante ne occupa davvero al massimo, misurate (strumenti/prova-fx.mjs --diag): Effekseer le prende a
  // blocchi, per questo sono più delle particelle
  // chiamate: quante chiamate di disegno costa al massimo (una per strato: Effekseer non unisce gli strati di due
  // effetti diversi). renderer.info di three non le vede: le conta il tetto qui sotto
  scoppio: { file: 'scoppio.efk', istanze: 80, chiamate: 9 },   // 8 + 12 + 1 + 4 + 1 + 1 + 1 + 22 + 8 particelle (15/12: + l'anello di condensa)
  colpo: { file: 'colpo.efk', istanze: 48, chiamate: 4 },       // 2 + 1 + 1 + 14 (15/12: scintille 10 → 14, istanze uguali)
  flak: { file: 'flak.efk', istanze: 48, chiamate: 5 },         // 5 + 5 + 1 + 1 + 14
};

// per qualità: istanze e quadrati per il motore (init), effetti vivi insieme, e le chiamate di disegno di tutto il
// fotogramma (three + Effekseer) che non si passano: sono il budget di REGOLE-GRAFICA.md §1 (telefono 150, PC 220).
// Un effetto che non ci sta lo fa fiamme.js (una chiamata sola per tutte le sue particelle, già contata).
// bassa: null = Effekseer non si carica. I tetti del piano (§W4): media 1200/4000, alta 2000/8000.
export const TETTI = {
  bassa: null,
  media: { istanze: 1200, quadrati: 4000, effetti: 24, chiamate: 150 },
  alta: { istanze: 2000, quadrati: 8000, effetti: 48, chiamate: 220 },
};
