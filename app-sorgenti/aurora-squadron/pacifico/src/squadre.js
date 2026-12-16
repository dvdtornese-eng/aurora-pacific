// Aurora Squadron: Pacific 1942 — le squadre (fazioni). Ogni aereo, postazione e mezzo appartiene a una squadra:
// la simulazione usa solo il numero e `amica` (chi non si colpisce), la grafica usa i colori.
//   segno  colore del segnalino sopra la testa
//   tinta  colore che moltiplica la livrea del modello (bianco = livrea originale)
// Oggi giocano due squadre: gli Stati Uniti (il giocatore e i mezzi di Midway) e il Giappone. Le altre sono pronte
// per le prossime prove (più nemici diversi o una seconda squadra di avversari).
export const SQUADRE = [
  { nome: 'Japan', segno: '#ff3b30', tinta: '#ffffff', amica: false },
  { nome: 'United States', segno: '#3a8dff', tinta: '#ffffff', amica: true },
  { nome: 'Green Squadron', segno: '#30d158', tinta: '#b9d9ae', amica: false },
  { nome: 'Purple Squadron', segno: '#bf5af2', tinta: '#d8c3ea', amica: false },
];
export const GIAPPONE = 0, USA = 1;
export const amica = sq => SQUADRE[sq].amica;
