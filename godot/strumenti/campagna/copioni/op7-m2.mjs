// «Caccia nel buio»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   ogni = secondi fra un abbattimento e l'altro; cerca = se va a cercare le fiammelle; navi = se dopo la prima fila difende le navi;
//   conta = se alla fine va a vedere chi c'è dietro l'Avenger
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const chi = g => ({ cerca: true, navi: true, conta: true, ...g, piano: [
  { fai: 'dritto', secondi: 13, velocita: 118 },
  ...(g.cerca === false ? [{ fai: 'dritto', secondi: 30, velocita: 95 }] : [{ fai: 'vai', a: 'fila_c', quota: 170, velocita: 112, finche: dopo('visti', 1) }]),
  { fai: 'caccia', gruppi: ['fila_c'], velocita: 130, poi_avanti: true, finche: dopo('rotti', 2) },
  ...(g.navi === false ? [{ fai: 'caccia', gruppi: ['fila_c', 'fila_b'], velocita: 130 }, { fai: 'fermo' }] : [
    { fai: 'caccia', gruppi: ['fila_a'], velocita: 135, poi_avanti: true, finche: dopo('luci', 1) },
    { fai: 'caccia', gruppi: ['assalto'], velocita: 140, poi_avanti: true, finche: dopo('adunata', 1) },
    ...(g.conta === false ? [{ fai: 'fermo' }] : [
      { fai: 'vai', a: 'coda', quota: 480, velocita: 130, finche: dopo('due_motori', 1) },
      { fai: 'caccia', gruppi: ['coda'], velocita: 125 },
      { fai: 'vai', a: 'enterprise', quota: 400, velocita: 110 } ]) ]),
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 60, velocita: 90 }, { fai: 'fermo' }] },
    scarso: chi({ ogni: 26, danno: 1.1 }),
    medio: chi({ ogni: 23, danno: 0.5 }),
    bravo: chi({ ogni: 9, danno: 0.3 }),
    non_cerca: chi({ ogni: 17, danno: 0.4, cerca: false }),
    solo_i_primi: chi({ ogni: 20, danno: 0.4, navi: false }),
    non_conta: chi({ ogni: 14, danno: 0.4, conta: false }),
    abbattuto: { ...chi({ ogni: 40, danno: 0.9 }), muore: dopo('luci', 12) },
  },
  danni: [{ da: dopo('rotti'), finche: dopo('risolto'), al_secondo: 1 / 500 }],
  // chi sta a guardare li fa arrivare tutti insieme e due siluri vanno a segno; chi li disturba ne lascia passare uno al massimo
  a_segno: { fila_a: (n, G) => (!G.danno || G.navi === false ? n : 0), assalto: (n, G) => (!G.danno || G.navi === false ? n : 1) },
  solo_vero: ['colpo_amico', 'tutti_e_quattro'],
  attesi: {
    medio: { navi: 'riuscito', quale: 'riuscito' }, bravo: { navi: 'riuscito', quale: 'riuscito' }, solo_i_primi: { navi: 'fallito' },
    non_conta: { quale: 'fallito' }, fermo: { navi: 'fallito' },
  },
  tacciono: { bravo: ['capo_giu', 'troppi', 'colpo_amico'], fermo: ['primo'] },
};
