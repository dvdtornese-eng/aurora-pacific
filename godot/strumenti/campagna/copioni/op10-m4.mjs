// «Il picchetto numero 15»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   ogni = secondi fra uno fermato e l'altro; dietro = a chi sta addosso finché sbaglia la nave; evans = resta sopra l'Evans; dietro_alti = va dietro alla formazione che passa e lascia le navi sole
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const SULLE_NAVI = { fai: 'vai', a: 'evans', quota: 600, velocita: 125 };
const TUTTI = ['n1', 'n2', 'n3', 'z1', 'h1', 'h2', 'e4', 'h3', 'h5', 'h6', 'e5'];
const chi = g => ({ ...g, piano: [
  { ...SULLE_NAVI, finche: dopo('da_nord') },
  { fai: 'caccia', gruppi: ['n1', 'n2', 'n3'], velocita: 130, poi_avanti: true, finche: dopo('alti', 9) },
  ...(g.dietro_alti ? [{ fai: 'caccia', gruppi: ['alti'], velocita: 130, finche: dopo('ancora_due') }] : []),
  { fai: 'caccia', gruppi: g.evans ? ['n2', 'n3', 'z1', 'h2', 'e4', 'h3'] : ['n2', 'n3', 'h1', 'h2', 'z1', 'e4', 'h3'], velocita: 130, finche: dopo('tregua') },
  { ...SULLE_NAVI, a: 'hadley', finche: dopo('ultimi') },
  { fai: 'caccia', gruppi: g.evans ? ['e5', 'h5', 'h6'] : ['h5', 'h6', 'e5'], velocita: 130, poi_avanti: true, finche: dopo('cessato') },
  { ...SULLE_NAVI, a: 'hadley' },
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 60, velocita: 115 }, { fai: 'fermo' }] },
    medio: chi({ ogni: 22, danno: 0.3 }),
    bravo: chi({ ogni: 10, danno: 0.1 }),
    asso: chi({ ogni: 5, danno: 0, evans: true }),
    scarso: chi({ ogni: 40, danno: 0.4 }),
    senza_colpi: chi({ ogni: 900, danno: 0.2, dietro: TUTTI }),   // non spara mai: sta addosso e basta
    se_ne_va: chi({ ogni: 26, danno: 0.4, dietro_alti: true }),
    abbattuto: { ...chi({ ogni: 40, danno: 0.9 }), muore: dopo('ancora_due', 20) },
  },
  danni: [{ da: dopo('ventaglio'), finche: dopo('tregua'), al_secondo: 1 / 500 }],
  cadono: [
    { se: dopo('da_nord', 52), gruppo: 'n1', da: 'rubino' },
    { se: dopo('ancora_due', 55), gruppo: 'e4', da: 'rubino' },
  ],
  // a secco Ruby Uno arriva sempre primo sui suoi, e chi spara non resta in coda abbastanza
  solo_vero: ['n1_giu', 'n1_colpo', 'n1_mare', 'n2_giu', 'z1_giu', 'e4_colpo', 'h3_giu', 'h4_colpo', 'h5_giu', 'e5_giu'],
  tacciono: { asso: ['evans_colpito', 'evans_fermo', 'secchi'] },
  attesi: { medio: { navi: 'riuscito' }, bravo: { navi: 'riuscito' }, asso: { navi: 'riuscito' }, senza_colpi: { navi: 'riuscito' }, se_ne_va: { navi: 'fallito' } },
};
