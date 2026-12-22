// «Fulmini sopra Buna»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   ogni = secondi fra un abbattimento e l'altro; gira = quando ha gli Zero dietro resta a duellare invece di correre e risalire;
//   semina = correndo dritto li lascia indietro; alle_spalle = ce li ha in coda
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const una = (...di) => ({ tipo: 'una', di });
const VAL = ['vala', 'valb'];
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 15, velocita: 148 },
  g.tardi ? { fai: 'vai', a: 'in_quota', velocita: 125, finche: dopo('dietro', 1) } : { fai: 'caccia', gruppi: VAL, velocita: 165, poi_avanti: true, finche: dopo('dietro', 1) },
  ...(g.gira ? [{ fai: 'caccia', gruppi: ['alti'], velocita: 115, poi_avanti: true, alle_spalle: 'alti', finche: dopo('su', 2) }]
    : [{ fai: 'vai', a: 'cannoni', quota: 2300, velocita: 185, semina: ['alti'], finche: dopo('su', 2) }]),
  { fai: 'vai', a: 'in_quota', quota: 3700, velocita: 125, finche: dopo('gira', 2) },
  ...(g.lascia ? [] : [{ fai: 'caccia', gruppi: ['ombra'], velocita: 165, finche: una(dopo('liberato'), dopo('preso')) }]),
  { fai: 'caccia', gruppi: VAL, velocita: 160, poi_avanti: true, finche: dopo('addosso', 2) },
  { fai: 'vai', a: 'casa', quota: 400, velocita: 165, ...(g.gira ? { alle_spalle: 'ultimi' } : { semina: ['ultimi'] }), finche: dopo('salvo', 3) },
  { fai: 'vai', a: 'casa', quota: 1500, velocita: 130 },
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 60, velocita: 148 }, { fai: 'fermo' }] },
    medio: chi({ ogni: 26, danno: 0.5 }),
    bravo: chi({ ogni: 11, danno: 0.2 }),
    asso: chi({ ogni: 6, danno: 0.1 }),
    lento: chi({ ogni: 120, danno: 0.6, tardi: true }),
    gira_stretto: chi({ ogni: 30, danno: 0.8, gira: true }),
    lascia_quattro: chi({ ogni: 24, danno: 0.5, lascia: true }),
    abbattuto: { ...chi({ ogni: 40, danno: 0.9 }), muore: dopo('in_alto', 10) },
  },
  danni: [
    { da: dopo('zeri', 6), finche: dopo('su'), al_secondo: 1 / 200 },
    { da: dopo('addosso', 4), finche: dopo('salvo'), al_secondo: 1 / 160 },
  ],
  a_segno: { vala: (n, G) => +(n > 1 && G.ogni !== 11), valb: (n, G) => +(n > 1 && !(G.ogni < 15)) },   // nel motore vero ne cade una su tre vicino ai depositi
  attesi: {
    medio: { bombardieri: 'riuscito', quattro: 'riuscito', corri: 'riuscito' }, bravo: { bombardieri: 'riuscito', quattro: 'riuscito' },
    lento: { bombardieri: 'fallito' }, lascia_quattro: { quattro: 'fallito', bombardieri: 'riuscito' },
  },
  tacciono: { medio: ['preso', 'stringe', 'gira_no'], bravo: ['preso', 'stringe', 'gira_no'] },
};
