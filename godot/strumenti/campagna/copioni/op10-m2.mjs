// «La prima rotta lunga»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   davanti = dopo ogni ondata torna davanti ai bombardieri; chi non lo fa insegue e arriva tardi
//   muso = quanto è bravo a sparare di muso: 1 ferma le ondate degli Zero, 2 ferma anche l'asso (a secco le tre raffiche non si sparano, lo dice «cadono»)
//   insegue = quando l'asso scappa verso Atsugi gli va dietro e lascia il Numero Sette
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const chi = g => {
  const caccia = (gruppi, poi) => ({ fai: 'caccia', gruppi, velocita: 135, poi_avanti: true, finche: dopo(poi) });
  const torna = (a, poi) => g.davanti === false ? [] : [{ fai: 'vai', a, quota: 4900, velocita: 125, finche: dopo(poi) }];
  return { ...g, piano: [
    { fai: 'dritto', velocita: 115, finche: dopo('davanti') },
    caccia(['onda_1'], 'in_coda'),
    caccia(['coda', 'onda_1'], 'arriva_raiden'),
    caccia(['raiden', 'ali'], 'via_raiden'),
    ...torna('sinistra', 'arriva_terza'),
    caccia(['onda_3', 'ali', 'coda'], 'baia'),
    caccia(['raiden_b'], 'arrivano_ultimi'),
    ...(g.insegue ? [caccia(['raiden_b'], 'costa')] : [caccia(['ultimi', 'quattro'], 'costa')]),
    { fai: 'vai', a: 'sette', quota: 4900, velocita: 110 },
  ] };
};

const muso = n => g => (g.muso ?? 0) >= n;

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 60, velocita: 115 }, { fai: 'fermo' }] },
    medio: chi({ ogni: 14, danno: 0.3, muso: 1 }),
    bravo: chi({ ogni: 6, danno: 0.1, muso: 2 }),
    tardi: chi({ ogni: 14, danno: 0.3, davanti: false }),
    insegue: chi({ ogni: 14, danno: 0.3, muso: 1, insegue: true }),
    abbattuto: { ...chi({ ogni: 20, danno: 0.9 }), muore: dopo('baia', 20) },
  },
  cadono: [
    { se: dopo('arriva_raiden', 20), gruppo: 'raiden', da: 'giocatore', solo: muso(2) },
    { se: dopo('arriva_terza', 22), gruppo: 'onda_3', da: 'giocatore', solo: muso(1) },
    { se: dopo('arriva_solo', 20), gruppo: 'raiden_b', da: 'giocatore', solo: muso(2) },
    { se: dopo('arrivano_ultimi', 24), gruppo: 'ultimi', da: 'giocatore', solo: g => muso(1)(g) && !g.insegue },
  ],
  solo_vero: ['scarta', 'rotta_4a'],
  attesi: { medio: { bombardieri: 'riuscito', asso: 'fallito' }, bravo: { bombardieri: 'riuscito', asso: 'riuscito', sette: 'riuscito' }, insegue: { sette: 'fallito' }, tardi: { bombardieri: 'fallito' }, fermo: { bombardieri: 'fallito' } },
};
