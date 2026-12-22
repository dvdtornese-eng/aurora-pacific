// «Gli incrociatori in fuga»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   su = quale incrociatore sceglie; colpi = quante bombe a segno in ogni picchiata (una bomba per volta, finché ne ha);
//   apre = finite le bombe, mitraglia la scorta perché scendano gli altri; sgancio = quota dello sgancio, prima = la mitraglia prima che si fermi; dopo_ferma = che cosa fa quando la nave si ferma:
//   'foto' passa basso, 'alto' prima passa troppo alto e dal lato sbagliato, 'spara' la mitraglia ancora, 'via' se ne va
const qui = (x, y, z) => [x + 8500, y, z - 10500];   // metri dalla Mikuma quando la missione comincia
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const ferma = dopo('si_ferma', 1);
const scendi = (g, n) => [
  { fai: 'picchia', su: g.su ?? 'mikuma', sgancio_m: g.sgancio ?? 640, velocita: 82, cosa: 'bomba', a_segno: g.colpi[n], quante: g.quante?.[n] ?? 1, finche: n ? ferma : undefined },
  { fai: 'dritto', secondi: 9, quota: 60, velocita: 112, finche: ferma },
];
const risali = () => [{ fai: 'vai', a: qui(-300, 1100, 1700), velocita: 95, entro_m: 300 }];
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 15, velocita: 82 },
  { fai: 'dritto', velocita: 82, finche: dopo('quale', 3) },
  { fai: 'vai', a: g.su ?? 'mikuma', quota: 4000, velocita: 82, finche: dopo('giu', 2) },
  ...g.colpi.flatMap((_, n) => [...(n ? risali() : []), ...scendi(g, n)]),
  ...(g.apre ? [{ fai: 'dritto', secondi: 9, velocita: 100 }, { fai: 'mitraglia', su: 'arashio', passate: 2 }, { fai: 'vai', a: qui(1500, 500, 2500), velocita: 95, finche: ferma }] : []),
  ...(g.prima ? [{ fai: 'vai', a: qui(1500, 300, 1500), velocita: 100, entro_m: 200 }, { fai: 'mitraglia', su: 'mikuma', passate: 1 }] : []),
  { fai: 'vai', a: qui(2600, 300, 1800), velocita: 100, finche: g.dopo_ferma === 'spara' ? dopo('uomini') : dopo('foto_chiesta', 1) },
  ...(g.dopo_ferma === 'spara' ? [{ fai: 'mitraglia', su: 'mikuma', passate: 1 }] : []),
  ...(g.dopo_ferma === 'alto' ? [{ fai: 'vai', a: 'mikuma', quota: 700, velocita: 95, entro_m: 200 }, { fai: 'vai', a: qui(-4200, 700, 1500), velocita: 95, entro_m: 200 }, { fai: 'vai', a: qui(-4200, 700, -5000), velocita: 95, finche: dopo('a_destra', 1) }] : []),
  ...(g.dopo_ferma === 'via' ? [{ fai: 'vai', a: 'casa', quota: 700, velocita: 95 }] : []),
  { fai: 'vai', a: 'mikuma', quota: 90, velocita: 95, entro_m: 200 },
  { fai: 'vai', a: 'casa', quota: 700, velocita: 95 },
] });

export default {
  giocatori: {
    fermo: { danno: 0.3, piano: [{ fai: 'dritto', velocita: 82 }] },
    scarso: chi({ danno: 0.8, colpi: [0, 1, 0], sgancio: 380, dopo_ferma: 'alto' }),
    medio: chi({ danno: 0.6, colpi: [1, 1], dopo_ferma: 'foto' }),
    bravo: chi({ danno: 0.4, colpi: [2], quante: [3], dopo_ferma: 'foto' }),
    asso: chi({ danno: 0.2, colpi: [3], quante: [3], dopo_ferma: 'foto' }),
    distratto: chi({ danno: 0.6, su: 'mogami', colpi: [1, 1, 1], dopo_ferma: 'via' }),
    crudele: chi({ danno: 0.4, colpi: [1, 1], dopo_ferma: 'spara' }),
    di_corsa: chi({ danno: 0.5, colpi: [1], prima: true, dopo_ferma: 'via' }),
    sprecone: chi({ danno: 0.6, colpi: [0], quante: [3], dopo_ferma: 'via' }),
    riparatore: chi({ danno: 0.6, colpi: [0], quante: [3], apre: true, dopo_ferma: 'foto' }),
    abbattuto: { ...chi({ danno: 0.9, colpi: [1, 1], dopo_ferma: 'foto' }), muore: dopo('richiude', 3) },
  },
  danni: [
    { da: dopo('aprono'), finche: dopo('giu'), al_secondo: 1 / 260 },
    { da: dopo('richiude'), finche: { tipo: 'una', di: [dopo('seconda'), dopo('si_ferma')] }, al_secondo: 1 / 110 },
  ],
  solo_vero: ['risparmia', 'corazza', 'conta_45', 'conta_75', 'conta_110', 'conta_150'],   // chi insiste con le mitragliatrici prima che la nave si fermi: a secco una passata vale venti colpi
  mancano: ['capo', 'gregari', 'coda'],   // gli altri colpi li mette a segno la storia
};
