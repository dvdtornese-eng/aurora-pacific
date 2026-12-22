// «L'inganno dei quadrimotori»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   ogni = secondi fra un abbattimento e l'altro; alto = non scende mai: resta sui quadrimotori che chiamano gli sguardi
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 15, velocita: 100 },
  { fai: 'caccia', gruppi: ['fortezze', 'scorta'], velocita: 115, poi_avanti: true, finche: dopo('bassi', 6) },
  ...(g.alto ? [{ fai: 'vai', a: 'ovest_alto', quota: 2100, velocita: 115, finche: { tipo: 'tempo', secondi: 899 } }] : []),
  { fai: 'caccia', gruppi: ['a_uno', 'a_due'], velocita: 135, finche: dopo('altri', 3) },
  { fai: 'caccia', gruppi: g.bassi ? ['b_uno', 'b_due'] : ['b_uno', 'b_due', 'bicoda'], velocita: 130, finche: dopo('conta', 1) },
  { fai: 'vai', a: 'convoglio', velocita: 100, finche: dopo('ultima', 2) },
  { fai: 'caccia', gruppi: ['c_uno', 'c_due', 'c_tre', 'ultimi_caccia'], velocita: 130 },
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 60, velocita: 95 }, { fai: 'fermo' }] },
    medio: chi({ ogni: 24, danno: 0.5 }),
    bravo: chi({ ogni: 12, danno: 0.3 }),
    asso: chi({ ogni: 8, danno: 0.1, bassi: true }),
    in_alto: chi({ ogni: 30, danno: 0.3, alto: true }),
    abbattuto: { ...chi({ ogni: 40, danno: 0.9 }), muore: dopo('altri', 12) },
  },
  danni: [{ da: dopo('addosso', 10), finche: dopo('conta'), al_secondo: 1 / 320 }, { da: dopo('ultima', 6), al_secondo: 1 / 300 }],
  a_segno: { fortezze: () => 0 },
  solo_vero: ['giu_a_uno', 'giu_a_due', 'giu_b_uno', 'giu_b_due', 'giu_c_uno', 'giu_c_due', 'giu_c_tre', 'via_c_tre', 'uscito_c_due', 'uscito_c_tre', 'presa_c_due', 'presa_c_tre'],
  attesi: { bravo: { convoglio: 'riuscito', due: 'riuscito' }, in_alto: { convoglio: 'fallito' } },
};
