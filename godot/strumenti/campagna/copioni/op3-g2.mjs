// «Il cielo lasciato scoperto»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   ogni = secondi fra un abbattimento e l'altro; risale = torna in quota dopo la prima ondata; sbaglia_lato = alla terza va dietro al capo invece che sul fianco
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 15, velocita: 95 },
  ...(g.in_alto ? [{ fai: 'vai', a: 'alto_kaga', quota: 2500, velocita: 95, finche: { tipo: 'tempo', secondi: 899 } }] : []),
  { fai: 'caccia', gruppi: ['sei_nuovi', 'bimotori'], velocita: 125, poi_avanti: true, finche: dopo('su', 1) },
  ...(g.risale === false ? [{ fai: 'vai', a: 'alto_hiryu', quota: 120, velocita: 90, finche: dopo('terza', 2) }]
    : [{ fai: 'vai', a: 'alto_hiryu', quota: 1500, velocita: 95, finche: dopo('altre_nuvole', 4) }, { fai: 'caccia', gruppi: ['planata'], velocita: 115, poi_avanti: true, finche: dopo('seconda_finita', 1) }]),
  { fai: 'vai', a: 'alto_kaga', velocita: 110, finche: dopo('due_gruppi', 2) },
  { fai: 'caccia', gruppi: g.sbaglia_lato ? ['da_sud', 'sul_fianco'] : ['sul_fianco', 'da_sud'], velocita: 130, poi_avanti: true, finche: dopo('quarta', 2) },
  { fai: 'vai', a: 'alto_kaga', velocita: 110, finche: dopo('quarta', 2) },
  { fai: 'caccia', gruppi: ['ultimi', 'scorta'], velocita: 130 },
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 60, velocita: 95 }, { fai: 'fermo' }] },
    scarso: chi({ ogni: 60, danno: 0.8 }),
    medio: chi({ ogni: 30, danno: 0.5 }),
    bravo: chi({ ogni: 13, danno: 0.3 }),
    asso: chi({ ogni: 9, danno: 0.1 }),
    basso: chi({ ogni: 24, danno: 0.4, risale: false }),
    in_alto: chi({ ogni: 20, danno: 0.2, in_alto: true }),
    altro_lato: chi({ ogni: 45, danno: 0.4, sbaglia_lato: true }),
    abbattuto: { ...chi({ ogni: 40, danno: 0.9 }), muore: dopo('due_gruppi', 30) },
  },
  danni: [
    { da: dopo('giu', 30), finche: dopo('su'), al_secondo: 1 / 300 },
    { da: dopo('due_gruppi', 20), al_secondo: 1 / 300 },
  ],
  cadono: [
    { se: dopo('giu', 48), gruppo: 'sei_nuovi', da: 'capo' },
    { se: dopo('altre_nuvole', 42), gruppo: 'planata', da: 'altri' },
    { se: dopo('due_gruppi', 40), gruppo: 'da_sud', da: 'capo' },
  ],
  a_segno: { planata: n => Math.max(0, n - 3), sul_fianco: n => n },   // chi arriva sul fianco la prende quasi tutti; chi la insegue da poppa quasi mai
  attesi: {
    medio: { guardia: 'riuscito' }, bravo: { bombe: 'riuscito', fianco: 'riuscito' }, basso: { bombe: 'fallito' }, in_alto: { guardia: 'fallito' }, altro_lato: { fianco: 'fallito' },
  },
  tacciono: { bravo: ['bomba', 'siluro', 'troppo_basso'], medio: ['troppo_basso'] },
};
