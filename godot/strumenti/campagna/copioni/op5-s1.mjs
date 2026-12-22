// «Allarme su Port Moresby»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   ogni = secondi fra un abbattimento e l'altro; insegue = si gira dietro ai bombardieri passati invece di andare incontro ai prossimi
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const una = (...di) => ({ tipo: 'una', di });
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 15, velocita: 134 },
  g.insegue ? { fai: 'caccia', gruppi: ['a'], velocita: 100, finche: dopo('tre_soli', 6) }
    : { fai: 'caccia', gruppi: ['a', 'b', 'c', 'd'], velocita: 134, poi_avanti: true, finche: dopo('tre_soli', 1) },
  { fai: 'caccia', gruppi: ['d'], velocita: 134, finche: dopo('deciso') },
  { fai: 'vai', a: 'casa', quota: 1500, velocita: 130 },
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 60, velocita: 145 }, { fai: 'fermo' }] },
    medio: chi({ ogni: 30, danno: 0.5 }),
    bravo: chi({ ogni: 14, danno: 0.2 }),
    asso: chi({ ogni: 8, danno: 0.1 }),
    lento: chi({ ogni: 130, danno: 0.6 }),
    insegue: chi({ ogni: 130, danno: 0.8, insegue: true, dietro: ['a', 'd'] }),
    abbattuto: { ...chi({ ogni: 60, danno: 0.9 }), muore: dopo('tre_soli', 15) },
  },
  danni: [
    { da: dopo('zeri', 4), finche: dopo('tre_soli'), al_secondo: 1 / 400 },
    { da: dopo('rincalzo', 4), finche: dopo('deciso'), al_secondo: 1 / 200 },
  ],
  a_segno: { a: () => 1, b: () => 1, d: n => 2 * n },
  attesi: { medio: { bombardieri: 'riuscito' }, bravo: { bombardieri: 'riuscito', deposito: 'riuscito' }, lento: { bombardieri: 'fallito' }, insegue: { bombardieri: 'fallito' } },
};
