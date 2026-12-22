// «La scorta del mattino»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   ogni = secondi fra un abbattimento e l'altro; alto = va contro i due caccia dall'alto; torna = dopo aver attirato la pattuglia bassa torna dai suoi; ritorno = difende chi ha lanciato
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const caccia = (gruppi, finche) => ({ fai: 'caccia', gruppi, velocita: 128, poi_avanti: true, finche });
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 15, velocita: 92 },
  { fai: 'vai', a: 'kate1', velocita: 95, finche: dopo('due_alti', 2) },
  ...(g.alto ? [caccia(['alti'], dopo('alti_via', 2))] : []),
  { fai: 'vai', a: 'kate1', velocita: 125, finche: dopo('bassi', 1) },
  ...(g.torna === undefined ? [] : [caccia(['bassi'], dopo('contro_di_me', Math.min(g.torna, 6)))]),
  { fai: 'vai', a: g.torna > 20 ? [2300, 700, -8500] : 'kate1', quota: 300, velocita: 125, finche: dopo('altri_due', 1) },
  ...(g.torna < 20 ? [caccia(['stretti'], dopo('lanciano', 1))] : []),
  { fai: 'vai', a: 'raccolta', velocita: 115, finche: dopo('due_dietro', 1) },
  ...(g.ritorno ? [caccia(['inseguitori'], dopo('contiamoci', 1))] : []),
  { fai: 'vai', a: 'casa', velocita: 105 },
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', velocita: 92 }] },
    scarso: chi({ ogni: 30, danno: 0.7, torna: 6 }),                      // lascia passare i caccia dall'alto e si ferma dopo il lancio
    medio: chi({ ogni: 20, danno: 0.5, alto: true, torna: 6, ritorno: true }),
    bravo: chi({ ogni: 9, danno: 0.3, alto: true, torna: 4, ritorno: true }),
    duellante: chi({ ogni: 12, danno: 0.6, torna: 90 }),                  // resta a girare con la pattuglia bassa: gli altri due fanno quello che vogliono
    abbattuto: { ...chi({ ogni: 20, danno: 0.9, alto: true, torna: 6 }), muore: dopo('contro_di_me', 10) },
  },
  danni: [
    { da: dopo('mi_guardano'), finche: dopo('alti_via'), al_secondo: 1 / 90 },
    { da: dopo('contro_di_me'), finche: dopo('contiamoci'), al_secondo: 1 / 170 },
  ],
  a_segno: { kate1: n => Math.min(n, 2), kate2: () => 0 },
  attesi: {
    fermo: { scorta: 'fallito' }, scarso: { alto: 'fallito', ritorno: 'fallito' }, medio: { alto: 'riuscito', ritorno: 'riuscito' }, duellante: { scorta: 'fallito' },
  },
  tacciono: { bravo: ['uno_brucia', 'uno_giu', 'uno_stretto', 'tornava', 'ne_restano_due'], fermo: ['mi_guardano', 'contro_di_me', 'lanciano'] },
};
