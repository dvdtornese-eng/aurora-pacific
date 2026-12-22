// «Il porto di Rabaul»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   bombe = una coppia per ogni bomba: su quale incrociatore, e se va a segno; accanto = resta vicino al gregario che perde benzina
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const sgancia = pausa => ([su, segno], n) => [
  n ? { fai: 'picchia', su, quota: 290, sgancio_m: 200, velocita: 95, cosa: 'bomba', a_segno: segno } : { fai: 'picchia', su, sgancio_m: 450, velocita: 95, cosa: 'bomba', a_segno: segno },
  { fai: 'dritto', secondi: pausa ?? 9, quota: 150, velocita: 95 }];
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 14, velocita: 82 },
  { fai: 'vai', a: 'takao', quota: 1600, velocita: 82, finche: dopo('adesso', g.pigro ?? 1) },
  ...g.bombe.flatMap(sgancia(g.pausa)),
  { fai: 'vai', a: 'baia', quota: g.alto ? 700 : 150, velocita: 90, finche: dopo('tre_zero', 2) },
  ...(g.accanto === false ? [{ fai: 'vai', a: [-6000, 900, -4000], velocita: 95 }] : [
    { fai: 'vai', a: 'due', quota: 180, velocita: 100, finche: g.ogni ? dopo('vicini', 3) : dopo('altri_due', 1) },
    { fai: 'caccia', gruppi: ['altri', 'ultimi'], velocita: 105, finche: dopo('a_casa') },
    { fai: 'vai', a: 'due', quota: 180, velocita: 100, finche: dopo('fuori') },
    { fai: 'vai', a: 'baia', quota: 200, velocita: 90 }]),
] });

export default {
  giocatori: {
    fermo: { danno: 0.2, piano: [{ fai: 'dritto', secondi: 400, velocita: 82 }] },
    scarso: chi({ danno: 0.8, bombe: [['takao', 0], ['takao', 0], ['takao', 0]], pausa: 6, alto: true }),
    medio: chi({ danno: 0.5, ogni: 30, bombe: [['takao', 0], ['takao', 1], ['mogami', 1]] }),
    bravo: chi({ pausa: 14, danno: 0.3, ogni: 14, bombe: [['takao', 1], ['mogami', 1]] }),
    insistente: chi({ danno: 0.4, ogni: 25, bombe: [['takao', 1], ['takao', 1], ['takao', 1]] }),
    con_le_bombe: chi({ danno: 0.2, bombe: [], accanto: false }),
    solitario: chi({ danno: 0.4, bombe: [['takao', 1], ['mogami', 1]], accanto: false }),
    abbattuto: { ...chi({ danno: 0.9, ogni: 40, bombe: [['takao', 1]] }), muore: dopo('altri_due', 8) },
  },
  danni: [
    { da: dopo('fuoco'), finche: dopo('due_colpito'), al_secondo: 1 / 240 },
    { da: dopo('altri_due'), finche: dopo('a_casa'), al_secondo: 1 / 170 },
  ],
  attesi: { medio: { secondo: 'riuscito', accanto: 'riuscito' }, scarso: { zoppi: 'riuscito', secondo: 'fallito' }, insistente: { secondo: 'fallito' }, solitario: { zoppi: 'fallito', accanto: 'fallito' }, con_le_bombe: { zoppi: 'fallito' } },
  solo_vero: ['insieme', 'troppo_alti'],   // le bombe lasciate tutte in un colpo: a secco cadono una per volta; e nessuno resta in alto fra due bombe
  tacciono: { bravo: ['gia_fatto', 'ci_penso_io', 'preso'], medio: ['gia_fatto', 'ci_penso_io', 'preso'] },
};
