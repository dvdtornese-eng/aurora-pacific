// «La scorta sopra Luzon»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   saluta = risponde al Tre all'inizio; ferma = batte le ali accanto al capo («tardi» aspetta il promemoria); trattiene = dice di no al Tre;
//   salva = quando il Tre ha un P-40 dietro scende da lui; mitraglia = scende con gli altri e lascia soli i bombardieri; ogni = secondi fra un abbattimento e l'altro
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const una = (...di) => ({ tipo: 'una', di });
const vivi = (gruppo, almeno, quando) => ({ tipo: 'tutte', di: [quando, { tipo: 'vivi', gruppo, almeno }] });
const COI_NOSTRI = { fai: 'vai', a: 'nell', quota: 5500, accanto: [150, 300] };   // «accanto» vale solo nel motore vero: a secco si va dritti da loro
const DAL_CAPO = { fai: 'vai', a: 'capo', accanto: [-40, 90], velocita: 125 };
const ALI = { fai: 'ali', volte: 2, velocita: 85 };
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 15, velocita: 80 },
  { ...COI_NOSTRI, velocita: 80, finche: dopo('con_le_ali', g.saluta ? 4 : 20) },
  ...(g.saluta ? [ALI] : []),
  { ...COI_NOSTRI, velocita: 80, finche: dopo('nemici', 2) },
  ...(g.ferma ? [{ ...DAL_CAPO, finche: dopo(g.ferma === 'tardi' ? 'devo_battere' : 'dischi', 2) }, { ...DAL_CAPO, entro_m: 250 }, ALI]
    : g.guarda === false ? [] : [{ ...DAL_CAPO, velocita: 110, finche: dopo('da_solo', 2) }]),
  { ...COI_NOSTRI, velocita: 125, finche: dopo('muso_lungo', 1) },
  ...(g.mitraglia ? [{ fai: 'vai', a: [400, 700, 900], velocita: 125, finche: dopo('altri_tre', 10) }]
    : [{ fai: 'caccia', gruppi: ['p40a'], velocita: 125, poi_avanti: true, finche: dopo('vuole_andare', g.trattiene === 'tardi' ? 9 : 3) }]),
  { ...COI_NOSTRI, velocita: 110, finche: dopo('vuole_andare', g.trattiene === 'tardi' ? 9 : 3) },
  ...(g.trattiene ? [{ fai: 'vai', a: 'tre', velocita: 110, entro_m: 300 }, { ...ALI, velocita: 75 }] : []),
  ...(g.salva ? [{ fai: 'caccia', gruppi: ['p40a'], velocita: 125, poi_avanti: true, finche: dopo('dietro_al_tre') },
    { fai: 'caccia', gruppi: ['quarto'], velocita: 150, finche: una(dopo('tre_salvo'), dopo('tre_perso')) }] : []),
  { fai: 'caccia', gruppi: ['p40a'], velocita: 125, poi_avanti: true, finche: dopo('altri_tre', 1) },
  { ...COI_NOSTRI, quota: 5800, velocita: 125, finche: dopo('altri_tre', 1) },
  { fai: 'caccia', gruppi: ['p40b'], velocita: 125, poi_avanti: true, finche: dopo('e_finita', 4) },
  { ...COI_NOSTRI, velocita: 110, finche: dopo('e_finita', 4) },
  ...(g.saluta ? [ALI] : []),
  { ...COI_NOSTRI, velocita: 90 },
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 60, velocita: 80 }, { fai: 'fermo' }] },
    scarso: chi({ ogni: 45, danno: 0.9, ferma: 'tardi', trattiene: 'tardi' }),
    medio: chi({ ogni: 22, danno: 0.5, saluta: true, ferma: 'tardi' }),
    bravo: chi({ ogni: 12, danno: 0.3, saluta: true, ferma: true, trattiene: true }),
    asso: chi({ ogni: 8, danno: 0.1, saluta: true, ferma: true, trattiene: true }),
    salvatore: chi({ ogni: 13, danno: 0.4, saluta: true, ferma: true, salva: true }),
    distratto: chi({ ogni: 22, danno: 0.5, guarda: false }),
    disobbediente: chi({ ogni: 22, danno: 0.5, saluta: true, mitraglia: true }),
    abbattuto: { ...chi({ ogni: 40, danno: 0.9, ferma: true }), muore: dopo('muso_lungo', 40) },
  },
  danni: [
    { da: dopo('muso_lungo', 15), finche: dopo('iba'), al_secondo: 1 / 160 },
    { da: dopo('altri_tre', 10), finche: dopo('e_finita'), al_secondo: 1 / 160 },
  ],
  cadono: [
    { se: vivi('p40a', 1, dopo('muso_lungo', 34)), gruppo: 'nell', da: 'p40a' },
    { se: vivi('p40a', 3, dopo('muso_lungo', 55)), gruppo: 'nell', da: 'p40a' },
    { se: vivi('p40b', 3, dopo('altri_tre', 30)), gruppo: 'nell', da: 'p40b' },
    { se: vivi('p40b', 2, dopo('altri_tre', 40)), gruppo: 'nell', da: 'p40b' },
    { se: vivi('tre', 1, dopo('altri_tre', 24)), gruppo: 'p40b', da: 'tre' },
    { se: vivi('p40b', 2, dopo('altri_tre', 50)), gruppo: 'p40b', da: 'capo' },
  ],
  attesi: {
    fermo: { scorta: 'fallito', tre: 'fallito' }, medio: { ferma: 'riuscito', tre: 'fallito' }, bravo: { ferma: 'riuscito' },
    salvatore: { ferma: 'riuscito', tre: 'riuscito' }, distratto: { scorta: 'riuscito' }, disobbediente: { scorta: 'fallito' },
  },
  tacciono: {                                     // chi batte le ali da solo non si sente dire di farlo; chi trattiene il Tre non lo perde
    bravo: ['devo_battere', 'da_solo', 'digli_no', 'e_andato', 'dietro_al_tre', 'troppo_lontano', 'posto_vuoto'], medio: ['da_solo', 'troppo_lontano'],
    salvatore: ['tre_perso', 'posto_vuoto'], scarso: ['e_andato'],
  },
  risposte: { nemici: ['fermato', 'da_solo'], vuole_andare: ['tre_resta', 'e_andato'], mi_risponde: ['altra_meta', 'posto_vuoto'] },
};
