// «L'incursione da Luzon»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   aspetta = resta sopra il cerchio; dentro = ci scende; insegue = va dietro a chi scappa e lascia perdere i tre picchiatori
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const ZERI = ['cer_a', 'cer_b', 'cer_c'];
const SOPRA = { fai: 'vai', a: 'attesa', quota: 3700, velocita: 120 };
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', velocita: 120, finche: dopo('uno_a_testa') },
  { fai: 'caccia', gruppi: ZERI, velocita: 130, poi_avanti: true, finche: dopo('cerchio') },
  g.dentro ? { fai: 'vai', a: 'cerchio', quota: 3200, velocita: 120, finche: dopo('rompe') } : { ...SOPRA, finche: dopo('rompe') },
  { fai: 'caccia', gruppi: [...ZERI].reverse(), velocita: 135, poi_avanti: true, finche: dopo('tornano', 4) },
  g.insegue ? { fai: 'vai', a: 'luzon', quota: 3000, velocita: 130, finche: dopo('vicini', 25) } : { ...SOPRA, finche: dopo('tornano', 4) },
  { fai: 'caccia', gruppi: ['isolati'], velocita: 135, poi_avanti: true, finche: dopo('finito') },
  { fai: 'vai', a: 'essex', quota: 1500, velocita: 125 },
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 60, velocita: 118 }, { fai: 'fermo' }] },
    se_ne_va: { danno: 0, piano: [{ fai: 'vai', a: [-3000, 14000], quota: 4000, velocita: 130 }, { fai: 'fermo' }] },
    medio: chi({ ogni: 14, danno: 0.3 }),
    bravo: chi({ ogni: 9, danno: 0.1 }),
    asso: chi({ ogni: 5, danno: 0 }),
    entra_nel_cerchio: chi({ ogni: 14, danno: 0.5, dentro: true }),
    insegue_chi_scappa: chi({ ogni: 12, danno: 0.2, insegue: true }),
    abbattuto: { ...chi({ ogni: 30, danno: 0.9 }), muore: dopo('cerchio', 25) },
  },
  solo_vero: ['di_nuovo_sopra', 'schermi_quasi', 'b_davanti', 'b_dietro'],
  attesi: { medio: { flotta: 'riuscito', sopra: 'riuscito' }, bravo: { flotta: 'riuscito' }, asso: { flotta: 'riuscito' }, insegue_chi_scappa: { flotta: 'fallito' } },
};
