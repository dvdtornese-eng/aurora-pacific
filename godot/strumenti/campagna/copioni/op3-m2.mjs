// «Sei Avenger da Midway»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   sgancia_a_m = da quanto lancia; aiuta = toglie gli Zero al Sei; storto = di quanti gradi sbaglia la rotta di casa; nuvola = ci si nasconde
const sganciato = { tipo: 'dopo', innesco: 'sganciato', secondi: 0 };
const attacco = [
  { fai: 'dritto', secondi: 15, velocita: 82 },
  { fai: 'sgancia', cosa: 'siluro', su: 'hiryu', entro_m: 850, quota: 28, velocita: 108 },
  { fai: 'dritto', secondi: 12, quota: 25, velocita: 112 },
];
const casa = [
  { fai: 'vai', a: 'porta_est', quota: 40, velocita: 105, entro_m: 700 },
  { fai: 'vai', a: 'sand', quota: 250, velocita: 100, entro_m: 16500, storto: g => g.storto ?? 0 },
  { fai: 'vai', a: 'sand', quota: 300, velocita: 100, entro_m: 1500 },
];

export default {
  giocatori: {
    fermo: { danno: 0.5, piano: [{ fai: 'dritto', velocita: 82 }] },
    scarso: { danno: 0.9, sgancia_a_m: 1400, storto: -45 },
    medio: { danno: 0.62, sgancia_a_m: 1100, aiuta: true, storto: 35 },
    bravo: { danno: 0.35, aiuta: true },
    asso: { danno: 0.2, aiuta: true, nuvola: true, a_segno: 1 },
    solo: { danno: 0.6, storto: 40, perde_sei: true },
    lontano: { danno: 0.5, sgancia_a_m: 8200 },
    abbattuto: { danno: 0.8, muore: { tipo: 'dopo', innesco: 'capo_giu', secondi: 4 } },
  },
  piano: [...attacco, ...casa],
  danni: [
    { da: { tipo: 'tempo', secondi: 25 }, finche: sganciato, al_secondo: 1 / 130 },
    { da: { tipo: 'dopo', innesco: 'coda', secondi: 0 }, finche: { tipo: 'attivi', gruppo: 'zero_coda', al_massimo: 0 }, al_secondo: 1 / 200 },
  ],
  nuvola: [{ chi: 'giocatore', se: { tipo: 'dopo', innesco: 'coda', secondi: 8 }, solo: g => g.nuvola }],
  cadono: [
    { se: { tipo: 'dopo', innesco: 'coda', secondi: 26 }, gruppo: 'zero_coda', da: 'giocatore', solo: g => g.aiuta && !g.nuvola },
    { se: { tipo: 'dopo', innesco: 'coda', secondi: 48 }, gruppo: 'zero_coda', da: 'giocatore', solo: g => g.aiuta && !g.nuvola },
    { se: { tipo: 'dopo', innesco: 'coda', secondi: 40 }, gruppo: 'sei', da: 'zero_coda', solo: g => g.perde_sei },
  ],
};
