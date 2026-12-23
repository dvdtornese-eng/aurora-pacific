// «Mezzogiorno su Wake»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   colpi = quante delle quattro bombe vanno a segno, nell'ordine dei bersagli; ritardo = secondi fra le bombe del capo e le sue; giro = sgancia solo al secondo passaggio;
//   motore = velocità in discesa (oltre 124 li sentono: dietro al capo, in discesa, si arriva a 113); largo = si allontana mentre passano i quattro caccia; altrove = nella discesa va per conto suo; solo = non resta vicino al capo nella ritirata
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const tutte = (...di) => ({ tipo: 'tutte', di });
const non = di => ({ tipo: 'non', di });
const FILA = ['fila_a', 'officina', 'fila_b', 'ricambi'];
const bombe = g => FILA.flatMap((su, i) => [{ fai: 'sgancia', su, quota: 460, velocita: 72, entro_m: 1500, cosa: 'bomba', a_segno: i < g.colpi ? 1 : 0 }, { fai: 'dritto', secondi: 2, velocita: 72 }]);
const chi = g => ({ ritardo: 1, ...g, piano: [
  { fai: 'dritto', secondi: 16, velocita: 72 },
  ...(g.largo ? [{ fai: 'vai', a: [15000, 0, 1500], quota: 3048, velocita: 90, finche: dopo('visti', 2) }] : []),
  { fai: 'vai', a: 'guida', velocita: g.largo ? 95 : 72, finche: dopo('giu', 2) },
  ...(g.altrove ? [{ fai: 'vai', a: [9000, 0, 9500], quota: 800, velocita: 78 }]
    : [{ fai: 'vai', a: 'guida', velocita: g.motore ?? 78, finche: dopo('duemila') }, { fai: 'vai', a: 'guida', velocita: g.largo ? 95 : 78, finche: g.presto ? dopo('fuori', 5) : dopo('sgancia_lui', g.giro ? 0 : g.ritardo) }]),
  ...(g.mai ? [] : g.giro ? [{ fai: 'vai', a: 'ovest', quota: 460, velocita: 72, finche: dopo('ancora_bombe', 8) }, { fai: 'vai', a: 'fila_a', quota: 460, velocita: 72, entro_m: 1200 }, ...bombe(g)] : bombe(g)),
  ...(g.solo ? [{ fai: 'vai', a: 'rovescio', quota: 700, velocita: 72, finche: dopo('due_caccia', 20) }] : []),
  { fai: 'vai', a: 'guida', velocita: g.giro || g.solo ? 105 : 80, finche: dopo('nelle_nuvole', 1) },
  { fai: 'vai', a: 'guida', velocita: 80 },
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 60, velocita: 72 }, { fai: 'fermo' }] },
    scarso: chi({ danno: 0.8, colpi: 1, giro: true, motore: 130 }),
    medio: chi({ danno: 0.5, colpi: 3, ritardo: 2 }),
    bravo: chi({ danno: 0.3, colpi: 4 }),
    rumoroso: chi({ danno: 0.6, colpi: 4, motore: 132 }),
    in_alto: { danno: 0.2, piano: [{ fai: 'dritto', secondi: 16, velocita: 72 }, { fai: 'vai', a: 'guida', quota: 3048, velocita: 72 }] },
    presto: chi({ danno: 0.4, colpi: 0, presto: true }),
    sbandato: chi({ danno: 0.9, colpi: 2, largo: true }),
    perso: chi({ danno: 0.2, colpi: 0, altrove: true }),
    indeciso: chi({ danno: 0.5, colpi: 0, mai: true }),
    solitario: chi({ danno: 0.7, colpi: 4, solo: true }),
    abbattuto: { ...chi({ danno: 0.9, colpi: 3 }), muore: dopo('due_caccia', 15) },
  },
  nuvola: [
    { chi: 'giocatore', se: tutte(dopo('nuvole', 8), non(dopo('nuvole', 24)), { tipo: 'quota', chi: 'giocatore', sotto_m: 1150 }) },
    { chi: 'giocatore', se: { tipo: 'distanza', a: 'giocatore', b: 'nuvole', sotto_m: 900 } },
  ],
  danni: [
    { da: dopo('visti', 10), finche: dopo('nuvole'), al_secondo: 1 / 160 },
    { da: dopo('fuoco'), finche: dopo('nelle_nuvole'), al_secondo: 1 / 260 },
  ],
  attesi: {
    scarso: { zitti: 'fallito', sgancia: 'riuscito' }, medio: { zitti: 'riuscito', stretti: 'riuscito' }, bravo: { zitti: 'riuscito', stretti: 'riuscito' },
    rumoroso: { zitti: 'fallito', sgancia: 'riuscito' }, presto: { sgancia: 'fallito' }, sbandato: { zitti: 'fallito' }, perso: { sgancia: 'fallito' }, in_alto: { sgancia: 'fallito' }, indeciso: { sgancia: 'fallito' },
  },
  tacciono: { medio: ['visti', 'sentiti', 'sveglia', 'troppo_alti', 'lontano', 'presto', 'ancora_bombe', 'finite', 'tardi'], bravo: ['visti', 'sentiti', 'sveglia', 'troppo_alti', 'lontano', 'presto', 'ancora_bombe', 'finite', 'tardi'] },
};
