// «Difendere la Yorktown»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   ogni = secondi fra un abbattimento e l'altro; scende = quando lascia la quota e va giù dai siluranti (se manca, resta in alto ad aspettare);
//   sbaglia_lato = va dietro al capo invece che dal gruppo della prua
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 15, velocita: 105 },
  { fai: 'caccia', gruppi: ['val'], velocita: 120, poi_avanti: true, finche: dopo('finiti') },
  { fai: 'vai', a: 'alto_nord', velocita: 110, finche: g.scende ?? { tipo: 'tempo', secondi: 899 } },
  { fai: 'caccia', gruppi: g.sbaglia_lato ? ['poppa', 'capitano', 'prua'] : ['prua', 'poppa', 'capitano'], velocita: 135 },
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 60, velocita: 105 }, { fai: 'fermo' }] },
    scarso: chi({ ogni: 75, danno: 0.8, scende: dopo('si_dividono', 6) }),
    medio: chi({ ogni: 36, danno: 0.5, scende: dopo('sotto', 2) }),
    bravo: chi({ ogni: 12, danno: 0.3, scende: dopo('sotto', 1) }),
    asso: chi({ ogni: 8, danno: 0.1, scende: dopo('sotto') }),
    in_alto: chi({ ogni: 14, danno: 0.3 }),
    altro_lato: chi({ ogni: 30, danno: 0.4, scende: dopo('sotto', 2), sbaglia_lato: true }),
    abbattuto: { ...chi({ ogni: 40, danno: 0.9, scende: dopo('sotto', 2) }), muore: dopo('cortina', 6) },
  },
  danni: [
    { da: dopo('zero'), finche: dopo('finiti'), al_secondo: 1 / 300 },
    { da: dopo('cortina'), al_secondo: 1 / 300 },
  ],
  cadono: [
    { se: dopo('giu', 16), gruppo: 'val', da: 'capo' },
    { se: dopo('giu', 48), gruppo: 'val', da: 'altri' },
    { se: dopo('sotto', 34), gruppo: 'poppa', da: 'capo' },
    { se: dopo('sotto', 52), gruppo: 'poppa', da: 'altri' },
  ],
  feriti: [{ se: dopo('sotto', 30), gruppo: 'capitano', salute: 0.4 }],
  mancano: ['capitano'],                           // come quel giorno: sganciò in fiamme e mancò la nave
  a_segno: { val: n => Math.floor(n * 0.4), prua: n => n },   // sette bombardieri, tre bombe. Nel motore vero la nave offre la poppa ai primi siluri e quelli di prua la prendono di fianco, quasi tutti
  attesi: {
    medio: { nave: 'riuscito', bombe: 'riuscito' }, scarso: { bombe: 'fallito' }, in_alto: { bombe: 'riuscito', lato: 'fallito', nave: 'fallito' },
    bravo: { bombe: 'riuscito', lato: 'riuscito' }, altro_lato: { lato: 'fallito' },
  },
  tacciono: {                                      // chi tiene intatta la nave non sente parlare di danni, e viceversa
    bravo: ['bomba_1', 'ferita', 'assi', 'nodi_pochi', 'siluro_1'], medio: ['intatta', 'aspettano', 'nodi_tutti'],
  },
};
