// «Scorta su Midway»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   ogni = secondi fra un abbattimento e l'altro; svelto = velocità con cui va incontro a chi scende; seconda = fa in tempo anche alla seconda picchiata;
//   insegue = corre dietro ai primi due invece di mettersi davanti; difende = toglie gli ultimi dalla coda della guida
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const chi = g => ({ difende: true, ...g, piano: [
  { fai: 'dritto', secondi: 16, velocita: 78 },
  { fai: 'vai', a: 'guida', velocita: 95, finche: dopo('davanti', 2) },
  ...(g.insegue ? [{ fai: 'vai', a: 'sand', quota: 1500, velocita: 130, finche: dopo('passati', 20) }]
    : g.svelto ? [{ fai: 'vai', a: 'sand', quota: 4300, velocita: g.svelto, finche: dopo('in_salita', 1) }, { fai: 'caccia', gruppi: ['alti'], velocita: g.svelto, poi_avanti: true, finche: dopo('tiene_la_rotta') }]
      : [{ fai: 'vai', a: 'kate', quota: 3300, velocita: 95, finche: dopo('tiene_la_rotta') }]),
  { fai: 'vai', a: 'guida', quota: 4000, velocita: 110, finche: dopo('altri_in_quota', 1) },
  ...(g.seconda ? [{ fai: 'caccia', gruppi: ['destri'], velocita: 125, poi_avanti: true, finche: dopo('atollo', 4) }] : [{ fai: 'vai', a: 'kate', quota: 3300, velocita: 95, finche: dopo('atollo', 4) }]),
  { fai: 'vai', a: 'uscita', velocita: 105, finche: dopo('da_sotto', 1) },
  ...(g.difende === false ? [{ fai: 'vai', a: 'uscita', velocita: 105 }] : [{ fai: 'caccia', gruppi: ['ultimi'], velocita: 125, poi_avanti: true }]),
  { fai: 'vai', a: 'casa', velocita: 90 },
] });

export default {
  giocatori: {
    fermo: { danno: 0, difende: false, piano: [{ fai: 'dritto', secondi: 60, velocita: 78 }, { fai: 'fermo' }] },
    scarso: chi({ ogni: 60, danno: 0.8 }),
    medio: chi({ ogni: 18, danno: 0.5, svelto: 115 }),
    bravo: chi({ ogni: 14, danno: 0.3, svelto: 125, seconda: true }),
    asso: chi({ ogni: 9, danno: 0.1, svelto: 130, seconda: true }),
    insegue: chi({ ogni: 30, danno: 0.5, insegue: true }),
    non_scende: chi({ ogni: 20, danno: 0.3, svelto: 125, seconda: true, difende: false }),
    abbattuto: { ...chi({ ogni: 40, danno: 0.9, svelto: 115 }), muore: dopo('atollo', 20) },
  },
  danni: [
    { da: dopo('in_arrivo', 5), finche: dopo('tiene_la_rotta'), al_secondo: 1 / 300 },
    { da: dopo('da_sotto', 5), al_secondo: 1 / 300 },
  ],
  cadono: [
    { se: dopo('in_mezzo', 30), gruppo: 'alti', da: 'capo' },
    { se: dopo('da_sotto', 40), gruppo: 'ultimi', da: 'tre' },
  ],
  solo_vero: ['tienili', 'nessuno_li_ferma'],                  // a secco chi attacca non lascia mai la sua strada: nel motore vero si gira contro chi gli arriva addosso
  attesi: {
    scarso: { davanti: 'fallito', scorta: 'fallito' }, medio: { davanti: 'riuscito', sotto: 'riuscito' }, bravo: { davanti: 'riuscito', sotto: 'riuscito' },
    insegue: { davanti: 'fallito' }, non_scende: { davanti: 'riuscito', scorta: 'fallito' },
  },
  tacciono: { bravo: ['passati', 'passati_2', 'tre_uomini', 'persi', 'guida_persa', 'lascialo'], medio: ['passati', 'in_mezzo_2', 'persi', 'guida_persa'] },
};
