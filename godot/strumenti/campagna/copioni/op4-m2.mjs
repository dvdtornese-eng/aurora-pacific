// «Cactus, ora di pranzo»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   ogni = secondi fra un abbattimento e l'altro; sale, risale = la quota a cui sale prima della prima e della seconda ondata;
//   subito = va dritto incontro ai primi, senza salire;  insegue = dopo le bombe corre dietro ai bombardieri vuoti; tre = scende ad aiutare chi atterra
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const una = (...di) => ({ tipo: 'una', di });
const chi = g => ({ ...g, piano: [
  { fai: 'vai', a: 'nord_ovest', quota: 3400, velocita: 78, finche: dopo('alle_spalle', 5) },
  ...(g.subito ? [] : [{ fai: 'vai', a: 'montagne', quota: g.sale ?? 4250, velocita: 85, finche: una(dopo('sopra_a'), dopo('sotto_a')) }]),
  { fai: 'caccia', gruppi: ['betty_a'], velocita: 125, poi_avanti: true, finche: dopo('altri_otto', g.insegue ?? 5) },
  { fai: 'vai', a: 'nord_ovest', quota: g.risale ?? 4350, velocita: 88, finche: una(dopo('sopra_b'), dopo('sotto_b')) },
  { fai: 'caccia', gruppi: ['betty_b'], velocita: 125, poi_avanti: true, finche: dopo('uno_dietro', 8) },
  ...(g.tre === false ? [] : [{ fai: 'caccia', gruppi: ['zero_solo'], velocita: 160 }]),
  { fai: 'vai', a: 'campo', quota: 1500, velocita: 100 },
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 60, velocita: 80 }, { fai: 'fermo' }] },
    scarso: chi({ ogni: 34, danno: 0.8, sale: 3800, risale: 4350 }),
    medio: chi({ ogni: 14, danno: 0.5 }),
    bravo: chi({ ogni: 9, danno: 0.3 }),
    // vince, ma il Tre si deve salvare da solo
    distratto: chi({ ogni: 14, danno: 0.4, risale: 3800, tre: false }),
    // insegue i bombardieri vuoti e lascia passare quelli carichi
    cacciatore: chi({ ogni: 24, danno: 0.5, insegue: 200 }),
    // li ferma tutti, prima gli uni e poi gli altri: sul campo non cade niente
    muro: chi({ ogni: 1, danno: 0.2, subito: true }),
    abbattuto: { ...chi({ ogni: 30, danno: 0.9 }), muore: dopo('altri_otto', 20) },
  },
  danni: [
    { da: dopo('ingaggio'), finche: dopo('girano', 10), al_secondo: 1 / 220 },
    { da: dopo('ingaggio_b'), finche: dopo('uno_dietro'), al_secondo: 1 / 220 },
  ],
  cadono: [
    { se: dopo('ingaggio', 20), gruppo: 'zero_a', da: 'altri' },
    { se: dopo('girano', 20), gruppo: 'betty_a', da: 'capo' },
    { se: dopo('ingaggio_b', 22), gruppo: 'betty_b', da: 'capo' },
  ],
  mancano: [],
  a_segno: {},
  bombe_per_aereo: { betty_a: 2, betty_b: 2 },     // chi ne ferma uno salva il suo bersaglio: agli altri non ne bastano
  attesi: {},
  tacciono: {},
  solo_vero: ['non_girare', 'coda', 'benzina_presa'],     // a secco nessuno Zero si mette in coda, le bombe non sbagliano la benzina, e il giocatore attraversa la formazione senza fermarsi dietro
  risposte: {},
};
