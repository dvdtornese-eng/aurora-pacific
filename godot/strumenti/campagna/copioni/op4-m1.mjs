// «Picchiata sulla Enterprise»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   ogni = secondi fra un abbattimento e l'altro; risale = torna in quota invece di aspettarli a metà strada, e arriva tardi
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 15, velocita: 105 },
  { fai: 'caccia', gruppi: ['val'], velocita: 122, poi_avanti: true, finche: dopo('seconda') },
  { fai: 'vai', a: g.risale ? 'nordovest' : 'a_mezza_strada', velocita: 110, finche: dopo('gira', g.risale ? 45 : 0) },
  { fai: 'caccia', gruppi: ['val_nord'], velocita: 130 },
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 60, velocita: 105 }, { fai: 'fermo' }] },
    scarso: chi({ ogni: 90, danno: 0.8 }),
    medio: chi({ ogni: 34, danno: 0.5 }),
    bravo: chi({ ogni: 13, danno: 0.3 }),
    asso: chi({ ogni: 8, danno: 0.1 }),
    risale: chi({ ogni: 30, danno: 0.4, risale: true }),
    abbattuto: { ...chi({ ogni: 40, danno: 0.9 }), muore: dopo('di_nuovo', 6) },
  },
  danni: [
    { da: dopo('zero_vicini'), finche: dopo('seconda'), al_secondo: 1 / 300 },
    { da: dopo('di_nuovo'), al_secondo: 1 / 300 },
  ],
  cadono: [
    { se: dopo('sotto_a_loro', 45), gruppo: 'val', da: 'capo' },
    { se: dopo('di_nuovo', 20), gruppo: 'val_nord', da: 'altri' },
  ],
  mancano: ['val_corazzata'],                        // come quel giorno: nessuna bomba sulla North Carolina
  a_segno: { val: n => Math.floor(n * 0.5), val_nord: n => Math.floor(n * 0.5) },   // trenta bombardieri, tre bombe; con la nave che vira ne entra una su due
  solo_vero: ['sganciato', 'ultimi'],                // a secco un gruppo sgancia tutto insieme: nel motore vero uno ogni sette secondi
  attesi: {
    medio: { nave: 'riuscito' }, bravo: { nave: 'riuscito', lato: 'riuscito' }, asso: { lato: 'riuscito' }, risale: { lato: 'fallito' }, scarso: { nave: 'fallito' },
  },
  tacciono: { asso: ['bomba_2', 'bomba_3', 'finita_ferita'], medio: ['finita_intatta'] },
};
