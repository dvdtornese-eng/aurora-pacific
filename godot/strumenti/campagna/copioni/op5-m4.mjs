// «Pioggia di paracadute su Wewak»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   file = quanti aerei prende ognuno dei quattro tocchi: Boram, Wewak due volte, la fila in fondo alla pista
//   boram = su quanti aerei di Boram arriva una raffica tornando verso est
//   armi = finite le bombe ripassa con le mitragliatrici su questi aerei, due raffiche per uno; quota = a che altezza vola
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const PRIMA = [['a1', 'a2', 'a3', 'a4', 'a5'], ['b1', 'b2', 'b3', 'b4'], ['b5', 'b6', 'munizioni', 'b7', 'b8']], IN_FONDO = ['d1', 'd2', 'd3', 'd4', 'd5'], BORAM = ['e1', 'e2', 'e3', 'e4', 'e5', 'e6'];
const BAIA = [[19879, 60, 5071], [19305, 60, 4528], [18940, 45, 5074]];   // il giro sulla baia, come lo fa un B-25: una quarantina di secondi
const tocco = (su, a_segno, quota) => ({ fai: 'sgancia', su, quota, velocita: 105, entro_m: 90, cosa: 'fila', a_segno });
const chi = ({ file, boram = 2, armi = [], quota = 38, ...g }) => ({ ogni: 10, ...g, piano: [
  { fai: 'dritto', secondi: 15, velocita: 105 },
  ...PRIMA.map((su, i) => tocco(su, file[i], quota)),
  { fai: 'dritto', secondi: 2, velocita: 105, quota },
  ...BAIA.map(a => ({ fai: 'vai', a, quota: a[1], velocita: 105 })),
  tocco(IN_FONDO, file[3], quota),
  { fai: 'vai', a: 'e1', quota, velocita: 105, entro_m: 340 },
  ...BORAM.slice(0, boram).map(su => ({ fai: 'mitraglia', su, quota, velocita: 105, passate: 1 })),
  { fai: 'vai', a: 'fila_e', quota, velocita: 105 }, { fai: 'dritto', secondi: 4, velocita: 105, quota },
  ...armi.map(su => ({ fai: 'mitraglia', su, velocita: 105, passate: 2, finche: dopo('basta') })),
  { fai: 'vai', a: 'mare', quota: 60, velocita: 108, finche: dopo('basta', 60) },
] });

export default {
  giocatori: {
    fermo: { danno: 0.2, piano: [{ fai: 'dritto', secondi: 90, velocita: 105 }, { fai: 'fermo' }] },
    medio: chi({ danno: 0.5, file: [3, 3, 2, 4], boram: 3 }),
    bravo: chi({ danno: 0.2, file: [5, 4, 5, 5], boram: 5 }),
    di_traverso: chi({ danno: 0.4, file: [1, 1, 0, 1], boram: 1 }),
    con_le_armi: chi({ danno: 0.4, file: [2, 2, 2, 2], boram: 3, armi: ['d4', 'd6', 'd7', 'd5', 'b4', 'b8', 'b7'] }),
    troppo_alto: chi({ danno: 0.5, file: [2, 1, 0, 1], boram: 0, quota: 220 }),
    solo_bombe: chi({ danno: 0.3, file: [4, 4, 2, 5], boram: 0 }),
    abbattuto: { ...chi({ danno: 0.9, file: [2, 1, 1, 0] }), muore: dopo('caccia', 14) },
  },
  danni: [
    { da: dopo('svegli', 2), finche: dopo('basta'), al_secondo: 1 / 400 },
    { da: dopo('caccia', 10), finche: dopo('coperti', 20), al_secondo: 1 / 200 },
  ],
  cadono: [{ gruppo: 'ki43', da: 'p38', se: dopo('coperti', 18), quanti: 1 }, { gruppo: 'tardi', da: 'giocatore', se: dopo('tardi', 16), quanti: 1 }],
  a_segno: { capo: () => 1, tre: () => 1 },
  attesi: {
    medio: { aerei: 'riuscito' }, bravo: { aerei: 'riuscito' }, solo_bombe: { aerei: 'riuscito' }, con_le_armi: { aerei: 'riuscito', armi: 'riuscito' },
    di_traverso: { aerei: 'fallito' }, troppo_alto: { aerei: 'fallito' },
  },
  tacciono: { medio: ['boram_vuoto', 'solo_armi', 'giocatore_giu'], bravo: ['boram_vuoto', 'ripassa', 'piu_basso', 'alzato'] },
};
