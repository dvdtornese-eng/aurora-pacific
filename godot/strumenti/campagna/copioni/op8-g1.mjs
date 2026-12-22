// «La prima ondata»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   segue = resta accanto al capo e scarta con lui; tardo = lo segue ma scarta in ritardo; ogni = secondi fra un abbattimento e l'altro
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const COL_CAPO = { fai: 'vai', a: 'capo', accanto: [-70, 50], velocita: 100 };
const COI_NOSTRI = { fai: 'vai', a: 'jill', quota: 6000, velocita: 110 };
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 15, velocita: 85 },
  ...(g.segue === false ? [{ ...COI_NOSTRI, finche: dopo('non_voltarti', 1) }]
    : g.tardo ? [{ ...COL_CAPO, finche: dopo('scarta') }, { fai: 'dritto', secondi: 14, velocita: 90 }, { ...COL_CAPO, finche: dopo('non_voltarti', 1) }]
      : [{ ...COL_CAPO, finche: dopo('non_voltarti', 1) }]),
  { ...COI_NOSTRI, finche: dopo('sulla_mia_ala', 3) },
  ...(g.saluta ? [{ fai: 'ali', volte: 2, velocita: 85 }] : []),
  { ...COI_NOSTRI, finche: dopo('andiamo', 2) },
  { fai: 'caccia', gruppi: ['ultimi'], velocita: 125, poi_avanti: true, finche: dopo('rinunciano') },
  { ...COI_NOSTRI, finche: dopo('altri_due', 3) },
  { fai: 'caccia', gruppi: ['altri'], velocita: 125, poi_avanti: true, finche: dopo('basta') },
  { ...COI_NOSTRI },
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 60, velocita: 85 }, { fai: 'fermo' }] },
    medio: chi({ ogni: 30, danno: 0.5 }),
    bravo: chi({ ogni: 14, danno: 0.3, saluta: true }),
    tardo: chi({ ogni: 30, danno: 0.6, tardo: true }),
    distratto: chi({ ogni: 26, danno: 0.6, segue: false }),
    abbattuto: { ...chi({ ogni: 40, danno: 0.9 }), muore: dopo('altri_due', 12) },
  },
  danni: [{ da: dopo('andiamo', 6), finche: dopo('virata'), al_secondo: 1 / 300 }],
  // dal 22/12 gli Hellcat scendono davvero sui caccia con le bombe: ne resta uno, e se ne vanno
  cadono: [{ se: dopo('scarta', 4), gruppo: 'bombe', da: 'primi', quanti: 3 }, { se: dopo('altri_due', 6), gruppo: 'tre', da: 'altri', solo: g => g.tardo }],
  attesi: { medio: { virata: 'riuscito', capo: 'riuscito' }, bravo: { virata: 'riuscito', capo: 'riuscito' }, fermo: { capo: 'fallito' } },
};
