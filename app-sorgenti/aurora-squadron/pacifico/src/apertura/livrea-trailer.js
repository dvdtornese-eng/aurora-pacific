// Aurora Squadron: Pacific 1942 — la vernice dell'aereo nel trailer e nei filmati (18/12). Puro (si legge anche da Node): lo controlla
// strumenti/prova-regressioni.mjs (blocco 32) e prova-dispositivi (nel trailer vero con la livrea oro scelta).
//
// Davide (18/12): «smettila di mettere l'aereo di introduzione nel video giallo grigio, non mi piace». Il Corsair del trailer è l'aereo
// del giocatore: scena.js gli moltiplicava la TINTA DELLA LIVREA scelta nell'hangar (VICTORY GOLD #e8c76a su un aereo blu = giallo-grigio
// sporco, NIGHT RAIDER = grigio scuro). Nel trailer e nei filmati (scena.cinema) l'aereo ha sempre i colori d'epoca (livrea 'std':
// il blu mare del Corsair di Meshy, come lo ha fatto Davide); fuori dalle riprese torna la livrea scelta.
export const livreaVista = (livreaScelta, cinema) => (cinema ? 'std' : livreaScelta);
