// «La rotta lunga»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   ogni = secondi fra un abbattimento e l'altro; esca = corre dietro ai primi due che scappano; copre = difende il bombardiere con un motore solo;
//   sveglia = va accanto al Tre e batte le ali («tardi» = quando il Tre è già sulle onde)
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const una = (...di) => ({ tipo: 'una', di });
const vivi = (gruppo, almeno, quando) => ({ tipo: 'tutte', di: [quando, { tipo: 'vivi', gruppo, almeno }] });
const COI_NOSTRI = { fai: 'vai', a: 'betty', quota: 4000 };
const chi = g => ({ dietro: ['cacciatori_1', 'cacciatori_2'], ...g, piano: [
  { fai: 'dritto', secondi: 15, velocita: 80 },
  { ...COI_NOSTRI, velocita: 84, finche: dopo('esca', 1) },
  ...(g.esca ? [{ fai: 'vai', a: 'basso', quota: 1500, velocita: 130, finche: dopo('cannoni') }]
    : [{ ...COI_NOSTRI, velocita: 90, finche: dopo('altri_tre', 1) }, { fai: 'caccia', gruppi: ['veri'], velocita: 125, poi_avanti: true, finche: dopo('cannoni') }]),
  { ...COI_NOSTRI, velocita: 110, finche: dopo('due_dietro', 1) },
  ...(g.copre === false ? [{ ...COI_NOSTRI, velocita: 100, finche: dopo('soli') }] : [{ fai: 'caccia', gruppi: ['cacciatori_1'], velocita: 125, poi_avanti: true, finche: dopo('due_davanti') },
    g.stanco ? { ...COI_NOSTRI, velocita: 100, finche: dopo('soli') } : { fai: 'caccia', gruppi: ['cacciatori_1', 'cacciatori_2'], velocita: 125, poi_avanti: true, finche: dopo('soli') }]),
  { fai: 'vai', a: 'zoppo', quota: 2900, velocita: 110, entro_m: 200 }, { fai: 'vai', a: 'zoppo', quota: 2900, velocita: 72, finche: dopo('dorme', 2) },
  ...(g.sveglia ? [{ fai: 'vai', a: 'tre', velocita: 165, entro_m: 150 }, { fai: 'ali', volte: 2, velocita: 85, finche: una(dopo('sveglio'), dopo('da_solo')) }] : []),
  { fai: 'vai', a: 'varco', quota: 2600, velocita: 78 },
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 60, velocita: 80 }, { fai: 'fermo' }] },
    // difende il bombardiere dai primi due, poi torna dagli altri: gli ultimi due lo prendono
    scarso: chi({ ogni: 45, danno: 0.8, stanco: true, dietro: ['cacciatori_1'] }),
    medio: chi({ ogni: 18, danno: 0.5, sveglia: true }),
    bravo: chi({ ogni: 10, danno: 0.3, sveglia: true }),
    // corre dietro all'esca: lascia passare gli altri, poi si rifà sul bombardiere rimasto indietro
    ingenuo: chi({ ogni: 16, danno: 0.5, esca: true, sveglia: true }),
    // resta coi bombardieri sani e lascia solo quello con un motore: torna a casa, ma senza di lui
    prudente: chi({ ogni: 16, danno: 0.4, copre: false, sveglia: true }),
    abbattuto: { ...chi({ ogni: 40, danno: 0.9 }), muore: dopo('due_dietro', 20) },
  },
  danni: [
    { da: dopo('altri_tre', 6), finche: dopo('cannoni'), al_secondo: 1 / 200 },
    { da: dopo('due_dietro', 6), finche: dopo('soli'), al_secondo: 1 / 260 },
  ],
  cadono: [
    { se: vivi('veri', 3, dopo('in_mezzo', 30)), gruppo: 'veri', da: 'capo' },
  ],
  mancano: ['betty', 'zoppo'],
  a_segno: {},
  attesi: {},
  tacciono: {},
  solo_vero: [],
  risposte: {},
};
