// «Sveglia a Truk»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   copre = a quali partenze arriva in tempo sugli Hellcat (1-5); ogni = secondi fra un abbattimento e l'altro
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const PARTENZE = [1, 2, 3, 4, 5], SOPRA = { fai: 'vai', a: 'pista', quota: 450, velocita: 100 };
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 24, velocita: 75 },
  { ...SOPRA, finche: dopo('lancia_1') },
  ...PARTENZE.flatMap(i => [
    ...(g.copre.includes(i) ? [{ fai: 'caccia', gruppi: ['gatti_' + i], velocita: 140, poi_avanti: true, finche: dopo((i < 4 ? 'via_' : 'rotti_') + i, 1) }] : []),
    { ...SOPRA, finche: i < 5 ? dopo('lancia_' + (i + 1)) : dopo('vinta') },
  ]),
  { ...SOPRA },
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 60, velocita: 85 }, { fai: 'fermo' }] },
    scarso: chi({ ogni: 90, danno: 0.7, copre: [2] }),
    medio: chi({ ogni: 60, danno: 0.5, copre: [1, 3] }),
    bravo: chi({ ogni: 14, danno: 0.3, copre: PARTENZE }),
    asso: chi({ ogni: 8, danno: 0.1, copre: PARTENZE }),
    sfortunato: chi({ ogni: 60, danno: 0.6, copre: [2, 4, 5] }),
    abbattuto: { ...chi({ ogni: 60, danno: 0.9, copre: [1, 2] }), muore: dopo('lancia_3', 10) },
  },
  danni: [{ da: dopo('lancia_1', 10), finche: dopo('finito'), al_secondo: 1 / 300 }],
  feriti: PARTENZE.map(i => ({ se: dopo('lancia_' + i, 14), gruppo: 'gatti_' + i, salute: 0.9, solo: g => (g.copre ?? []).includes(i) })),
  attesi: { fermo: { compagni: 'fallito' }, scarso: { compagni: 'fallito' }, medio: { compagni: 'riuscito' }, bravo: { compagni: 'riuscito' }, sfortunato: { compagni: 'riuscito' } },
  tacciono: { bravo: ['preso_1', 'preso_2', 'preso_3', 'preso_4', 'preso_5', 'soli', 'perduti'], fermo: ['rotti_1', 'rotti_2', 'vinta'] },
};
