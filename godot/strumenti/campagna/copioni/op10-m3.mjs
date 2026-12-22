// «L'ultima uscita della Yamato»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   prima, seconda = il siluro di quella corsa prende (1) o no (0); senza, non sgancia; corazza = attacca dal lato sbagliato, a sinistra
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const corsa = (su, a_segno) => [{ fai: 'vai', a: su, quota: 30, velocita: 88, entro_m: 1300 }, { fai: 'sgancia', su, quota: 30, velocita: 80, entro_m: 850, cosa: 'siluro', a_segno }];
const via = (dove, finche) => ({ fai: 'vai', a: dove, quota: 60, velocita: 105, finche });
const giro = [{ fai: 'vai', a: 'poppa', quota: 150, velocita: 100, entro_m: 600 }, { fai: 'vai', a: 'fianco', quota: 80, velocita: 95, entro_m: 700 }];
const chi = g => ({ ...g, piano: [
  ...(g.corazza ? [] : giro),
  ...(g.prima === undefined ? [] : corsa('yamato', g.prima)), via('via_1', dopo('fuori', 3)),
  ...(g.testardo ? [{ fai: 'vai', a: [-28673, 300, 8245], quota: 300, velocita: 100, entro_m: 500 }] : []),
  ...(g.seconda === undefined ? [] : corsa('yamato_b', g.seconda)), via('via_2'),
] });

export default {
  giocatori: {
    fermo: { danno: 0.1, piano: [{ fai: 'dritto', velocita: 88 }] },
    scarso: chi({ danno: 0.7, prima: 0, seconda: 0 }),
    medio: chi({ danno: 0.4, prima: 0, seconda: 1 }),
    bravo: chi({ danno: 0.2, prima: 1 }),
    // va dritto sul lato della corazza: prende, ma non basta; la seconda volta sì
    frettoloso: chi({ danno: 0.3, corazza: true, prima: 1, seconda: 1 }),
    // va due volte sul lato della corazza: due siluri a segno, e non bastano
    testardo: chi({ danno: 0.3, corazza: true, testardo: true, prima: 1, seconda: 1 }),
    // gira dietro la poppa e poi non si decide: lei rivira; alla seconda corsa sgancia
    indeciso: chi({ danno: 0.3, seconda: 1 }),
    abbattuto: { ...chi({ danno: 0.9, prima: 0, seconda: 1 }), muore: dopo('coperta', 6) },
  },
  danni: [
    { da: dopo('concesso'), finche: dopo('tocca_al_sei'), al_secondo: 1 / 420 },
    { da: dopo('tocca_al_sei'), al_secondo: 1 / 420 },
  ],
  a_segno: { due: () => 1, coppia: () => 1, altri: () => 1, nove: () => 1, bombe: () => 1, bombe_b: () => 1 },
  attesi: { bravo: { siluro: 'riuscito', lato: 'riuscito' }, medio: { siluro: 'riuscito', lato: 'riuscito' }, frettoloso: { siluro: 'riuscito' }, testardo: { siluro: 'fallito', lato: 'fallito' }, scarso: { siluro: 'fallito' }, indeciso: { siluro: 'riuscito' }, fermo: { siluro: 'fallito', lato: 'fallito' } },
  tacciono: { bravo: ['mancata_1', 'corazza_1', 'mai_1', 'tocca_al_sei', 'persa', 'troppo_alti', 'da_li_no'], fermo: ['sganciato_1', 'sganciato_2', 'mia_1', 'mia_2', 'silenzio'], scarso: ['mia_1', 'mia_2', 'silenzio'], indeciso: ['sganciato_1', 'mancata_1'], frettoloso: ['mia_1'], testardo: ['mia_1', 'mia_2', 'silenzio'] },
};
