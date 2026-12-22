// «Ombrello su Torokina»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   ogni = secondi fra un abbattimento e l'altro; in_alto = resta sopra le navi invece di scendere sulla spiaggia;
//   gli Zero che mitragliano bruciano una catasta ogni tanto finché qualcuno non scende (feriti e bersagli qui sotto)
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const chi = g => ({ ...g, piano: [
  { fai: 'vai', a: 'navi', quota: 560, velocita: 110, finche: dopo('avvistati') },
  { fai: 'caccia', gruppi: ['val'], velocita: 130, poi_avanti: true, finche: dopo('spiaggia') },
  ...(g.in_alto ? [{ fai: 'vai', a: 'navi', quota: 560, velocita: 110, finche: dopo('ne_restano_tre') }]
    : [{ fai: 'caccia', gruppi: ['zero'], velocita: 125, poi_avanti: true, finche: dopo('ne_restano_tre') }]),
  { fai: 'caccia', gruppi: ['kate_a'], velocita: 130, poi_avanti: true, finche: dopo('kate_finite') },
  { fai: 'vai', a: 'navi', quota: 400, velocita: 120 },
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 500, velocita: 100 }] },
    scarso: chi({ ogni: 45, danno: 0.8 }),
    medio: chi({ ogni: 26, danno: 0.4 }),
    bravo: chi({ ogni: 10, danno: 0.2 }),
    asso: chi({ ogni: 6, danno: 0.1 }),
    in_alto: chi({ ogni: 12, danno: 0.2, in_alto: true }),
    abbattuto: { ...chi({ ogni: 45, danno: 0.9 }), muore: dopo('spiaggia', 30) },
  },
  // i compagni prendono qualcuno anche loro; Quattro ne prende sempre uno
  cadono: [
    { se: dopo('uno_per_uno', 34), gruppo: 'val', da: 'quattro' },
    { se: dopo('uno_per_uno', 44), gruppo: 'val', da: 'capo' },
  ],
  a_segno: { val: n => Math.max(0, n - 1), kate_a: () => 0 },   // le navi virano: un aereo solo di solito manca
  danni: [{ da: dopo('avvistati', 20), finche: dopo('vinta'), al_secondo: 1 / 600 }],
  attesi: {
    fermo: { sbarco: 'fallito' }, in_alto: { sbarco: 'fallito', val: 'riuscito' },
    medio: { sbarco: 'riuscito' }, bravo: { sbarco: 'riuscito', val: 'riuscito', spiaggia: 'riuscito', seconda: 'riuscito' },
  },
  tacciono: {
    bravo: ['trasporto_colpito', 'il_caffe', 'perduti'],
    fermo: ['primo_val', 'applausi', 'spiaggia_libera', 'vinta'],
  },
};
