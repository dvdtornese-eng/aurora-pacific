// «La Shoho»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   prima = la bomba grossa va a segno; ogni = secondi fra un caccia abbattuto e l'altro; piccole = quante delle due bombe piccole vanno a segno (null = non ci riprova)
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const scendi = (colpi, resto = {}) => [
  { fai: 'dritto', secondi: 15, velocita: 85 },
  { fai: 'dritto', velocita: 85, finche: dopo('giu', 2) },
  { fai: 'picchia', su: 'shoho', sgancio_m: 640, velocita: 85, cosa: 'bomba', a_segno: colpi, ...resto },
  { fai: 'dritto', secondi: 5, quota: 60, velocita: 112 },
];
const difendi = ogni => ogni ? [
  { fai: 'vai', a: 'davanti', quota: 120, velocita: 105, entro_m: 700, finche: dopo('difendi', 12) },
  { fai: 'caccia', gruppi: ['zero', 'claude'], ogni, finche: dopo('lanciati', 6) },
] : [{ fai: 'vai', a: [2500, 900, 3500], velocita: 95, finche: dopo('lanciati', 6) }];      // resta dalla parte sbagliata: i siluranti sono soli
const riprova = (colpi, quante = 2) => colpi === null ? [] : [
  { fai: 'vai', a: [1500, 1300, -100], velocita: 85, entro_m: 400 },
  { fai: 'picchia', su: 'shoho', quota: 1300, sgancio_m: 450, velocita: 85, cosa: 'bomba', quante, a_segno: colpi },
  { fai: 'dritto', secondi: 5, quota: 60, velocita: 112 },
];
const via = [{ fai: 'vai', a: 'casa', quota: 400, velocita: 90 }, { fai: 'fermo' }];
const chi = g => ({ ...g, danno: g.danno, piano: [...scendi(g.prima ? 1 : 0), ...difendi(g.ogni), ...riprova(g.piccole ?? null), ...via] });

export default {
  giocatori: {
    fermo: { danno: 0.3, piano: [{ fai: 'dritto', velocita: 85 }] },
    scarso: chi({ danno: 0.7, piccole: 1 }),
    medio: chi({ danno: 0.6, prima: true, ogni: 34, piccole: 0 }),
    bravo: chi({ danno: 0.3, prima: true, ogni: 13, piccole: 1, presto: true }),
    sprecone: chi({ danno: 0.5, ogni: 45, piccole: 0 }),
    solo_la_grossa: chi({ danno: 0.4, prima: true }),
    ne_tiene_una: { danno: 0.4, piano: [...scendi(2, { quante: 2 }), ...difendi(34), ...riprova(1, 1), ...via] },   // due a segno alla prima picchiata, e una bomba ancora sotto
    lento: { danno: 0.2, piano: [...scendi(0, { quante: 0 }), { fai: 'vai', a: [5000, 800, 6000], velocita: 85, entro_m: 300 }, { fai: 'fermo' }] },
    abbattuto: { ...chi({ danno: 0.9, prima: true, ogni: 40 }), muore: dopo('aiuto', 10) },
  },
  danni: [
    { da: dopo('claude_visti', 8), finche: dopo('giu', 5), al_secondo: 1 / 260 },
    { da: dopo('giu', 5), finche: dopo('lanciati', 20), al_secondo: 1 / 330 },
  ],
  cadono: [
    { se: dopo('claude_visti', 14), gruppo: 'claude', da: 'giocatore', solo: g => g.presto },
    { se: dopo('aiuto', 9), gruppo: 'silurib', da: 'zero', solo: g => g.ogni > 35 },      // chi ci va ma spara poco ne perde comunque uno
  ],
  attesi: {
    scarso: { ponte: 'riuscito', scorta: 'fallito' }, medio: { scorta: 'riuscito', piccole: 'fallito' }, bravo: { scorta: 'riuscito', piccole: 'riuscito' },
    ne_tiene_una: { ponte: 'riuscito', piccole: 'riuscito' }, sprecone: { ponte: 'fallito', scorta: 'riuscito' }, solo_la_grossa: { scorta: 'fallito' },
  },
  tacciono: { fermo: ['uno_via'], scarso: ['prima_buona', 'puliti'], bravo: ['mancata', 'finite', 'perso_uno'], solo_la_grossa: ['mancata', 'finite'] },
  solo_vero: ['siluro_dentro'],                                              // a secco i siluri non prendono mai: nel motore vero dipende da come gira la nave
  mancano: ['comandante', 'capo', 'compagni', 'coda', 'bomba2', 'yorktown'],   // i colpi degli altri li mette a segno la storia
};
