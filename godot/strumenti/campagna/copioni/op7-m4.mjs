// «Grandine su Truk»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   ogni = secondi fra un abbattimento e l'altro (e fra una passata e l'altra sulla nave); passate = quante ne fa sul cacciatorpediniere;
//   testardo = resta in alto con gli Zero invece di scendere; distratto = fa virare la nave e poi torna in alto, senza coprire l'idrovolante
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const chi = g => ({ passate: 3, ...g, piano: [
  { fai: 'dritto', secondi: 15, velocita: 120 },
  { fai: 'caccia', gruppi: ['zero_a'], velocita: 130, ...(g.testardo ? {} : { finche: dopo('in_acqua', g.pronto ?? 3) }) },
  { fai: 'mitraglia', su: 'fumizuki', passate: g.passate ?? 3, quota: 150, velocita: 145 },
  ...(g.distratto ? [{ fai: 'vai', a: 'est', quota: 3000, velocita: 130 }] : [
    { fai: 'vai', a: 'kingfisher', quota: 300, velocita: 130, finche: dopo('arrivano', 6) },
    { fai: 'caccia', gruppi: ['zero_b'], velocita: 130, poi_avanti: true },
    { fai: 'vai', a: 'kingfisher', quota: 200, velocita: 110 },
  ]),
  { fai: 'fermo' },
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 60, velocita: 120 }, { fai: 'fermo' }] },
    scarso: chi({ ogni: 26, danno: 1, pronto: 20 }),
    medio: chi({ ogni: 17, danno: 0.6 }),
    bravo: chi({ ogni: 10, danno: 0.3, pronto: 0 }),
    asso: chi({ ogni: 7, danno: 0.1, pronto: 0 }),
    testardo: chi({ ogni: 30, danno: 0.4, testardo: true }),
    distratto: chi({ ogni: 15, danno: 0.4, distratto: true }),
    abbattuto: { ...chi({ ogni: 30, danno: 0.9 }), muore: dopo('a_segno', 6) },
  },
  danni: [{ da: { tipo: 'tutte', di: [dopo('in_acqua'), { tipo: 'distanza', a: 'giocatore', b: 'fumizuki', sotto_m: 1500 }] }, al_secondo: 1 / 90 }],
  cadono: [
    { se: dopo('la_quota', 40), gruppo: 'zero_a', da: 'altri' },
    { se: dopo('arrivano', 60), gruppo: 'zero_a', da: 'capo' },
  ],
  raffica_su_nave: 12,
  attesi: {
    medio: { nave: 'riuscito', copri: 'riuscito' }, bravo: { nave: 'riuscito', copri: 'riuscito' },
    testardo: { nave: 'fallito' }, distratto: { nave: 'riuscito', copri: 'fallito' },
  },
  tacciono: { bravo: ['gli_spara', 'laggiu', 'preso_da_loro', 'kf_perso'], testardo: ['vira'] },
};
