// «Samar: tenerli occupati»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   siluro = va a segno; finte = le navi su cui passa basso, nell'ordine; quota = a quanti metri ci passa (sopra i 115 nessuno ci crede)
//   pigro = secondi che perde prima di ogni passata
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
// una passata finisce quando la nave gira, poi si passa oltre e si prende il largo prima di tornare
const passata = ([su, da], i, quota, pigro) => [
  ...(da ? [{ fai: 'vai', a: da, quota: 90, velocita: 98, entro_m: 300 }] : []),
  ...(pigro ? [{ fai: 'vai', a: 'larga', quota: 200, velocita: 90, entro_m: 300 }, { fai: 'dritto', secondi: pigro, quota: 200, velocita: 80 }] : []),
  { fai: 'vai', a: su, quota, velocita: 98, entro_m: 350, finche: dopo(`finta_${i + 1}`) },
  { fai: 'dritto', secondi: 24, quota: Math.max(quota, 60), velocita: 100 },
];
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 14, velocita: 84 },
  ...(g.siluro === undefined ? [] : [{ fai: 'sgancia', su: 'chikuma', quota: 30, velocita: 88, entro_m: 850, cosa: 'siluro', a_segno: g.siluro }]),
  { fai: 'dritto', secondi: 12, quota: 40, velocita: 100, finche: dopo('vuoto') },
  ...g.finte.flatMap((n, i) => passata([n].flat(), i, g.quota ?? 45, g.pigro)),
  { fai: 'vai', a: 'nostra', quota: 300, velocita: 95 },
] });

export default {
  giocatori: {
    fermo: { danno: 0.2, piano: [{ fai: 'dritto', secondi: 60, velocita: 84 }, { fai: 'fermo' }] },
    medio: chi({ danno: 0.45, siluro: 0, finte: ['haguro', 'kongo', 'haguro'] }),
    bravo: chi({ danno: 0.25, siluro: 1, finte: ['haguro', 'kongo', 'haguro'] }),
    // non lancia mai: chi arriva basso con il siluro ancora appeso le fa girare lo stesso
    avaro: chi({ danno: 0.4, finte: [['kongo', 'fuori_des'], 'haguro', 'kongo', ['haguro', 'fuori_sin']] }),
    lento: chi({ danno: 0.4, siluro: 0, finte: [['haguro', 'fuori_sin'], 'kongo', 'haguro', 'kongo'], pigro: 3 }),
    // passa a duecento metri: nessuno gli crede
    alto: chi({ danno: 0.5, siluro: 1, finte: ['haguro', 'kongo', 'haguro', 'kongo', 'haguro'], quota: 200 }),
    abbattuto: { ...chi({ danno: 0.9, siluro: 1, finte: ['haguro', 'kongo'] }), muore: dopo('finta_1', 16) },
  },
  danni: [{ da: dopo('sparano'), finche: dopo('girano'), al_secondo: 1 / 420 }],
  a_segno: { due: () => 1 },
  attesi: { medio: { virare: 'riuscito', esca: 'riuscito' }, bravo: { virare: 'riuscito' }, avaro: { virare: 'riuscito' }, alto: { virare: 'fallito' }, fermo: { virare: 'fallito' } },
  tacciono: { bravo: ['chikuma_mancata', 'tardi_1'], fermo: ['finta_1'], alto: ['finta_1'] },
};
