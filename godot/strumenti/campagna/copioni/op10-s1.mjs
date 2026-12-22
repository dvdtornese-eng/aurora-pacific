// «Uomini in mare»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   ogni = secondi fra un abbattimento e l'altro; pigro = non passa sul cacciatorpediniere; distratto = fatta l'esca resta in alto e lascia solo l'idrovolante
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const chi = g => ({ ...g, piano: [
  ...(g.pigro ? [{ fai: 'vai', a: [6500, 1500], quota: 700, velocita: 110, finche: dopo('da_solo', 2) }] : [{ fai: 'vai', a: 'yukikaze', quota: 260, velocita: 120, finche: dopo('esca') }]),
  ...(g.distratto ? [{ fai: 'vai', a: [6500, 1500], quota: 1800, velocita: 120 }, { fai: 'fermo' }] : [
    { fai: 'caccia', gruppi: ['a'], velocita: 130, poi_avanti: true, finche: dopo('entra_b') },
    { fai: 'caccia', gruppi: ['b'], velocita: 130, poi_avanti: true, finche: dopo('entra_c') },
    { fai: 'caccia', gruppi: ['b', 'c'], velocita: 130, poi_avanti: true, finche: dopo('entra_e') },
    { fai: 'caccia', gruppi: ['e', 'c', 'b'], velocita: 130, poi_avanti: true, finche: dopo('entra_d') },
    { fai: 'caccia', gruppi: ['d', 'e', 'c', 'b'], velocita: 130, poi_avanti: true, finche: dopo('salvo') },
  ]),
  { fai: 'vai', a: 'dumbo', quota: 300, velocita: 110 },
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 60, velocita: 110 }, { fai: 'fermo' }] },
    scarso: chi({ ogni: 26, danno: 0.7, pigro: true }),
    medio: chi({ ogni: 13, danno: 0.5 }),
    bravo: chi({ ogni: 6, danno: 0.2 }),
    distratto: chi({ ogni: 15, danno: 0.3, distratto: true }),
    abbattuto: { ...chi({ ogni: 20, danno: 0.9 }), muore: dopo('taglia', 12) },
  },
  cadono: [   // il compagno, che sta dietro ai primi tre
    { se: dopo('zero_a', 18), gruppo: 'a', da: 'due' },
    { se: dopo('zero_a', 30), gruppo: 'a', da: 'due' },
  ],
  raffica_su_nave: 9,
  solo_vero: ['in_coda', 'finiti'],
  attesi: { scarso: { esca: 'fallito' }, medio: { naufrago: 'riuscito', esca: 'riuscito' }, bravo: { naufrago: 'riuscito', esca: 'riuscito', zero: 'riuscito' }, distratto: { naufrago: 'fallito' }, fermo: { naufrago: 'fallito' } },
};
