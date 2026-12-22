// «Spazzare il cielo»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   ogni = secondi fra un abbattimento e l'altro; basso = segue gli Zero sotto i 600 metri invece di aspettarli in quota
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 15, velocita: 115 },
  { fai: 'caccia', gruppi: ['prima'], velocita: 125, poi_avanti: true, finche: g.basso ? dopo('addosso', 16) : { tipo: 'una', di: [dopo('si_buttano', 2), dopo('decolla')] } },
  ...(g.basso ? [{ fai: 'vai', a: 'pista', quota: 300, velocita: 125, finche: dopo('eccoli', 8) }]
    : [{ fai: 'vai', a: 'cielo', quota: 2300, velocita: 125, finche: { tipo: 'una', di: [dopo('risalgono', 4), dopo('decolla')] } }]),
  { fai: 'caccia', gruppi: ['prima'], velocita: 125, poi_avanti: true, finche: dopo('dal_sole', 2) },
  { fai: 'vai', a: 'cielo', quota: 2300, velocita: 125, finche: dopo('dal_sole', 2) },
  { fai: 'caccia', gruppi: ['seconda'], velocita: 130, poi_avanti: true, finche: dopo('vinta') },
  { fai: 'fermo' },
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 40, velocita: 115 }, { fai: 'fermo' }] },
    medio: chi({ ogni: 34, danno: 0.5 }),
    bravo: chi({ ogni: 14, danno: 0.2 }),
    asso: chi({ ogni: 6, danno: 0.1 }),
    lento: chi({ ogni: 62, danno: 0.6 }),
    in_basso: chi({ ogni: 34, danno: 0.8, basso: true }),
    abbattuto: { ...chi({ ogni: 40, danno: 0.9 }), muore: dopo('sa_volare', 10) },
  },
  danni: [
    { da: dopo('addosso'), finche: dopo('si_buttano'), al_secondo: 1 / 400 },
    { da: dopo('dal_sole'), finche: dopo('vinta'), al_secondo: 1 / 500 },
    { da: dopo('giu_troppo'), finche: dopo('eccoli', 12), al_secondo: 1 / 90 },
  ],
  cadono: [
    { se: dopo('tuffo', 14), gruppo: 'prima', da: 'capo' },
    { se: dopo('dal_sole', 70), gruppo: 'seconda', da: 'tre' },
    { se: dopo('sa_volare', 60), gruppo: 'quattro', da: 'seconda', solo: g => g.ogni === 62 },
  ],
  solo_vero: ['uno_scappa'],                      // a secco chi insegue sta sempre vicino; nel motore vero l'ultimo spesso si allontana
  attesi: { bravo: { cielo: 'riuscito', quattro: 'riuscito' }, in_basso: { cielo: 'riuscito' } },
  tacciono: { medio: ['giu_troppo', 'quattro_giu'], bravo: ['giu_troppo', 'benzina', 'quattro_giu'] },
};
