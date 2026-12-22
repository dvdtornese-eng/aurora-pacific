// «Capo Engaño»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   zittisce = quante passate sul cacciatorpediniere (con sei mitragliatrici una passata vera vale un centinaio di colpi, misurati); 0 = lo salta e va dritto alla portaerei
//   colpi = quante bombe a segno in ogni picchiata, quante = quante ne lascia; apre = finite le bombe mitraglia la portaerei
//   copre = torna dagli Avenger che escono; se no se ne va
const qui = (x, y, z) => [x + 9000, y, z + 9000];   // metri dalla Zuiho quando la missione comincia
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const presa = dopo('fuori_uso');
const una = (...di) => ({ tipo: 'una', di });
const scendi = (g, n) => [
  { fai: 'vai', a: 'zuiho', quota: 1700, velocita: 105, storto: () => 65, finche: una({ tipo: 'quota', chi: 'giocatore', sopra_m: 1100 }, ...(n ? [presa] : [])) },
  { fai: 'picchia', su: 'zuiho', sgancio_m: 640, velocita: 105, cosa: 'bomba', a_segno: g.colpi[n], quante: g.quante?.[n] ?? 1, finche: n ? presa : undefined },
  { fai: 'dritto', secondi: 8, quota: 80, velocita: 130, finche: presa },
];
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', velocita: 112, finche: dopo('zeri', 2) },
  { fai: 'caccia', gruppi: ['zero_a'], velocita: 125, finche: dopo('prima_lui', 2) },
  ...(g.zittisce ? [{ fai: 'mitraglia', su: 'akizuki', passate: g.zittisce, finche: una(dopo('varco', 1), dopo('senza_varco', 1)) }] : []),
  ...g.colpi.flatMap((_, n) => scendi(g, n)),
  ...(g.apre ? [{ fai: 'mitraglia', su: 'zuiho', passate: 2, finche: dopo('aperta', 1) }] : []),
  { fai: 'dritto', secondi: 20, quota: 300, velocita: 120, finche: dopo('dal_sole', 1) },
  ...(g.copre === false ? [] : [{ fai: 'caccia', gruppi: ['zero_b', 'zero_c'], velocita: 130, finche: dopo('vanno_via') }]),
  { fai: 'vai', a: 'a_sud', quota: 700, velocita: 120 },
] });

export default {
  giocatori: {
    fermo: { danno: 0.4, piano: [{ fai: 'dritto', velocita: 112, secondi: 60 }, { fai: 'fermo' }] },
    scarso: chi({ ogni: 24, danno: 0.8, zittisce: 2, colpi: [0, 1] }),
    medio: chi({ ogni: 14, danno: 0.5, zittisce: 2, colpi: [1] }),
    bravo: chi({ ogni: 9, danno: 0.3, zittisce: 2, colpi: [1] }),
    asso: chi({ ogni: 6, danno: 0.1, zittisce: 2, colpi: [3], quante: [3] }),
    salta_la_scorta: chi({ ogni: 14, danno: 0.8, zittisce: 0, colpi: [0, 1] }),
    sprecone: chi({ ogni: 14, danno: 0.5, zittisce: 2, colpi: [0], quante: [3] }),
    riparatore: chi({ ogni: 14, danno: 0.5, zittisce: 2, colpi: [0], quante: [3], apre: true }),
    abbandona: chi({ ogni: 14, danno: 0.5, zittisce: 2, colpi: [1], copre: false }),
    abbattuto: { ...chi({ ogni: 30, danno: 0.9, zittisce: 2, colpi: [0, 1] }), muore: dopo('varco', 10) },
  },
  colpi_a_passata: 95,
  danni: [
    { da: dopo('prima_lui'), finche: una(dopo('varco'), dopo('salta')), al_secondo: 1 / 90 },
  ],
  cadono: [
    { gruppo: 'avenger', quanti: 2, da: 'zero_b', se: dopo('in_coda', 30), solo: g => g.copre === false },
    { gruppo: 'zero_a', quanti: 1, da: 'due', se: dopo('zeri', 24) },
  ],
  a_segno: { coppia: () => 0, avenger: () => 0 },
  attesi: { medio: { ponte: 'riuscito', zittisci: 'riuscito', copri: 'riuscito' }, bravo: { ponte: 'riuscito' }, asso: { ponte: 'riuscito' }, salta_la_scorta: { zittisci: 'fallito' }, riparatore: { apri: 'riuscito' }, abbandona: { copri: 'fallito' } },
};
