// «Il Mare di Bismarck»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   bombe = [nave, a segno, come] per ogni passata, nell'ordine (una bomba alla volta; «diretta» = lasciata troppo vicino, vale la metà); benzina = finite le bombe mitraglia la Kembu Maru;
//   gira = secondi per allontanarsi, voltarsi e tornare
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const passata = ([su, a_segno], G, prima) => [
  { fai: 'vai', a: su, quota: 32, velocita: 105, entro_m: 900 },
  { fai: 'mitraglia', su, quota: 26, velocita: 105, passate: 1 },
  { fai: 'dritto', quota: 60, velocita: 108, secondi: prima ? G.gira + 6 : G.gira },
];
const bomba = ([su, a_segno, cosa = 'rimbalzo']) => ({ fai: 'sgancia', su, quota: 28, velocita: 105, entro_m: 400, cosa, a_segno });
const chi = g => ({ ogni: 1, gira: 22, ...g, piano: [
  { fai: 'dritto', secondi: 15, velocita: 105 },
  ...g.bombe.flatMap((b, i) => { const [vai, spara, via] = passata(b, { gira: 22, ...g }, i === 0); return [vai, bomba(b), spara, via]; }),
  ...(g.benzina ? [{ fai: 'vai', a: 'kembu', quota: 90, velocita: 105, entro_m: 700 }, { fai: 'mitraglia', su: 'kembu', velocita: 105, passate: 3 }] : []),
  { fai: 'vai', a: 'sud', quota: 60, velocita: 108 },
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 90, velocita: 105 }, { fai: 'fermo' }] },
    medio: chi({ danno: 0.5, bombe: [['oigawa', 1], ['oigawa', 0], ['oigawa', 1], ['taimei', 1]] }),
    bravo: chi({ danno: 0.2, gira: 17, bombe: [['oigawa', 1], ['oigawa', 1], ['taimei', 1], ['shirayuki', 1]] }),
    solo_acqua: chi({ danno: 0.4, bombe: [['oigawa', 0], ['taimei', 0], ['oigawa', 0], ['taimei', 0]] }),
    benzina: chi({ danno: 0.5, benzina: true, bombe: [['oigawa', 1, 'diretta'], ['oigawa', 1], ['taimei', 0], ['oigawa', 1]] }),
    le_piccole: chi({ danno: 0.4, bombe: [['taimei', 1], ['kembu', 1], ['shirayuki', 1]] }),
    troppo_alto: { danno: 0.3, piano: [{ fai: 'dritto', secondi: 15, velocita: 105 }, { fai: 'vai', a: 'oigawa', quota: 400, velocita: 105, entro_m: 500 }, { fai: 'dritto', secondi: 30, velocita: 105 }, { fai: 'fermo' }] },
    abbattuto: { ...chi({ danno: 0.9, bombe: [['oigawa', 1], ['taimei', 0]] }), muore: dopo('passati', 12) },
  },
  danni: [
    { da: dopo('fuoco', 4), finche: dopo('tacciono'), al_secondo: 1 / 220 },
    { da: dopo('passati', 5), finche: dopo('via_da_noi'), al_secondo: 1 / 160 },
  ],
  cadono: [{ gruppo: 'passati', da: 'giocatore', se: dopo('passati', 24), quanti: 1 }, { gruppo: 'zero', da: 'p38', se: dopo('zero', 35), quanti: 1 }],
  a_segno: { capo: () => 1, tre: () => 1, fortezze: () => 0 },
  attesi: {
    medio: { mercantili: 'riuscito' }, bravo: { mercantili: 'riuscito', in_mezzo: 'riuscito' }, benzina: { mercantili: 'riuscito', benzina: 'riuscito' },
    solo_acqua: { mercantili: 'fallito' }, troppo_alto: { mercantili: 'fallito' },
  },
  tacciono: { medio: ['a_mani_vuote', 'giocatore_giu'], bravo: ['a_mani_vuote', 'solo_armi', 'in_mare'] },
};
