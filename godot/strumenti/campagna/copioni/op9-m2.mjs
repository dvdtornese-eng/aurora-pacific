// «La Musashi nel Sibuyan»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   prima, seconda = il siluro di quella corsa prende (1) o no (0); senza, non sgancia; gira = passa dalla parte del Due e perde la tenaglia
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const corsa = (su, a_segno) => [{ fai: 'vai', a: su, quota: 30, velocita: 88, entro_m: 1300 }, { fai: 'sgancia', su, quota: 30, velocita: 80, entro_m: 850, cosa: 'siluro', a_segno }];
const via = (dove, finche) => ({ fai: 'vai', a: dove, quota: 60, velocita: 105, finche });
const chi = g => ({ ...g, piano: [
  ...(g.gira ? [{ fai: 'vai', a: 'largo_a_destra', quota: 200, velocita: 95, entro_m: 500 }] : []),
  ...(g.prima === undefined ? [] : corsa('musashi', g.prima)), via('via_1', dopo('due_ore_dopo', 4)),
  ...(g.seconda === undefined ? [] : corsa('musashi_b', g.seconda)), via('via_2'),
] });

export default {
  giocatori: {
    fermo: { danno: 0.1, piano: [{ fai: 'dritto', velocita: 88 }] },
    scarso: chi({ danno: 0.7, prima: 0, seconda: 0 }),
    medio: chi({ danno: 0.5, prima: 0, seconda: 1 }),
    bravo: chi({ danno: 0.3, prima: 1, seconda: 1 }),
    // attacca dalla stessa parte del Due: prende lo stesso, ma non è una tenaglia
    accodato: chi({ danno: 0.4, gira: true, prima: 1, seconda: 0 }),
    // la prima volta non si decide; poi sì
    indeciso: chi({ danno: 0.3, seconda: 1 }),
    // gli basta la prima: alla seconda corsa sta a guardare
    sazio: chi({ danno: 0.3, prima: 1 }),
    abbattuto: { ...chi({ danno: 0.9, prima: 0, seconda: 1 }), muore: dopo('la_prua', 6) },
  },
  danni: [
    { da: dopo('cannoni_grossi'), finche: dopo('due_ore_dopo'), al_secondo: 1 / 320 },
    { da: dopo('due_ore_dopo'), al_secondo: 1 / 420 },
  ],
  a_segno: { due: () => 1, due_b: () => 1, coppia: () => 1, coppia_b: () => 1, altri: () => 1, bombe: () => 1, bombe_b: () => 1 },
  attesi: { bravo: { siluro: 'riuscito', tenaglia: 'riuscito' }, medio: { siluro: 'riuscito', tenaglia: 'riuscito' }, accodato: { siluro: 'riuscito', tenaglia: 'fallito' }, scarso: { siluro: 'fallito', tenaglia: 'fallito' }, indeciso: { siluro: 'riuscito' }, sazio: { siluro: 'riuscito' } },
  tacciono: { bravo: ['mancata_1', 'mai_1', 'ci_ha_scansati', 'troppo_alti'], fermo: ['sganciato_1', 'sganciato_2', 'mia_1', 'mia_2', 'non_spara_piu'], scarso: ['mia_1', 'mia_2', 'non_spara_piu'], indeciso: ['sganciato_1', 'mancata_1'] },
};
