// «Scorta su Port Moresby»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   manca = le ondate in cui non arriva in cima in tempo; insegue = va giù dietro ai P-38 e lascia soli i bimotori; ogni = secondi fra un abbattimento e l'altro
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const una = (...di) => ({ tipo: 'una', di });
const ONDE = [['p38a', 1], ['p38b', 2], ['p38c', 3]];
const chi = g => ({ ...g, piano: ONDE.flatMap(([gruppo, k]) => [
  ...(k === 3 && !g.insegue && !g.ignora ? [{ fai: 'vai', a: 'betty', quota: 3750, velocita: 105, alle_spalle: 'p38d', finche: dopo('come_prima', 2) },
    { fai: 'caccia', gruppi: ['p38d'], velocita: 125, finche: una(dopo('davanti'), dopo('passati_3')) }] : []),
  { fai: 'vai', a: 'betty', quota: 3750, velocita: 110, finche: dopo(g.insegue ? `passati_${k}` : `tornano_${k}`) },
  g.insegue ? { fai: 'vai', a: 'laggiu', quota: 1200, velocita: 140, finche: dopo(`via_${k}`) }
    : g.manca?.includes(k) ? { fai: 'vai', a: 'betty', quota: 3000, velocita: 95, finche: dopo(`via_${k}`) }
      : { fai: 'caccia', gruppi: [gruppo], velocita: 135, finche: dopo(`via_${k}`) },
]).concat([{ fai: 'vai', a: 'betty', quota: 3750, velocita: 100 }]) });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 90, velocita: 95 }, { fai: 'fermo' }] },
    medio: chi({ ogni: 30, danno: 0.4, manca: [2] }),
    bravo: chi({ ogni: 14, danno: 0.2 }),
    asso: chi({ ogni: 7, danno: 0.1 }),
    impara: chi({ ogni: 30, danno: 0.5, manca: [1, 2] }),
    distratto: chi({ ogni: 30, danno: 0.5, manca: [1, 3], ignora: true }),
    insegue: chi({ ogni: 30, danno: 0.6, insegue: true }),
    abbattuto: { ...chi({ ogni: 30, danno: 0.9 }), muore: dopo('tornano_2', 4) },
  },
  danni: [
    { da: dopo('passati_1'), finche: dopo('giu_1'), al_secondo: 1 / 60 },
    { da: dopo('vogliono_te', 8), finche: una(dopo('davanti'), dopo('via_d')), al_secondo: 1 / 120 },
  ],
  attesi: {
    medio: { scorta: 'riuscito', te: 'riuscito' }, bravo: { scorta: 'riuscito', te: 'riuscito' }, impara: { scorta: 'riuscito' },
    distratto: { scorta: 'riuscito', te: 'fallito' }, insegue: { scorta: 'fallito' }, fermo: { scorta: 'fallito' },
  },
  tacciono: { bravo: ['caduto_1', 'caduto_2', 'caduto_3', 'laggiu', 'in_due'], medio: ['caduto_1', 'presi_2', 'caduto_3', 'laggiu', 'in_due'], insegue: ['presi_1', 'presi_2', 'presi_3', 'davanti'] },
};
