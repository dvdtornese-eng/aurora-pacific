// «Fino alle dieci»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   dritto = sulla via di casa non si ferma accanto all'Asashimo
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const SULLA_NAVE = { fai: 'vai', a: 'yamato', quota: 400, velocita: 105 };
const chi = g => ({ ...g, piano: [
  { ...SULLA_NAVE, finche: dopo('dove_1') },
  { fai: 'vai', a: 'buco_1', quota: 520, velocita: 105, finche: dopo('fuori_1') },
  { fai: 'caccia', gruppi: ['a'], velocita: 118, poi_avanti: true, finche: dopo('dove_2') },
  { fai: 'vai', a: 'buco_2', quota: 520, velocita: 110, finche: dopo('fuori_2') },
  { fai: 'caccia', gruppi: ['b'], velocita: 118, poi_avanti: true, finche: dopo('sopra') },
  { ...SULLA_NAVE, finche: dopo('sopra') },
  { fai: 'caccia', gruppi: ['d', 'e'], velocita: 118, poi_avanti: true, finche: dopo('dieci') },
  { fai: 'vai', a: 'casa', quota: 500, velocita: 110, finche: dopo('compagnia') },
  g.dritto ? { fai: 'vai', a: [29000, 0], quota: 500, velocita: 125 } : { fai: 'caccia', gruppi: ['f'], velocita: 118, poi_avanti: true },
  { fai: 'vai', a: [29000, 0], quota: 500, velocita: 110 },
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 60, velocita: 92 }, { fai: 'fermo' }] },
    se_ne_va: { danno: 0, piano: [{ fai: 'vai', a: [0, 9000], quota: 600, velocita: 110 }, { fai: 'fermo' }] },
    medio: chi({ ogni: 16, danno: 0.4 }),
    bravo: chi({ ogni: 9, danno: 0.2, dritto: true }),
    asso: chi({ ogni: 7, danno: 0 }),
    abbattuto: { ...chi({ ogni: 30, danno: 0.9 }), muore: dopo('sopra', 20) },
  },
  feriti: [{ se: dopo('due_attacca', 26), gruppo: 'c', salute: 0.5 }, { se: dopo('sopra', 30), gruppo: 'e', salute: 0.5 }],
  solo_vero: ['dietro', 'perso_c', 'torna_due', 'c_tuo', 'basta'],
  attesi: { medio: { copertura: 'riuscito' }, bravo: { copertura: 'riuscito', ultimo: 'fallito' }, asso: { copertura: 'riuscito', ultimo: 'riuscito' }, fermo: { copertura: 'fallito' }, se_ne_va: { copertura: 'fallito' } },
};
