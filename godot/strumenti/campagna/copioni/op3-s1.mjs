// «La quarta portaerei»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   conta = quante navi va a guardare prima di girare verso casa (4 = tutte, 1 = solo la portaerei); nuvola = si nasconde quando lo vedono;
//   gira = lascia la rotta di casa mentre il mitragliere trasmette, per tanti secondi; zero = in quanti secondi si toglie lo Zero di dosso
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const tutte = (...di) => ({ tipo: 'tutte', di });
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 15, velocita: 80 },
  { fai: 'vai', a: [-5200, 880, 3000], quota: 880, velocita: 95, entro_m: 300 },
  ...(g.conta >= 4 ? [{ fai: 'vai', a: 'haruna', quota: 880, velocita: 82, finche: tutte(dopo('scorta'), dopo('corazzate')) }] : []),
  { fai: 'vai', a: 'hiryu', quota: 880, velocita: 82, finche: dopo('vista', g.conta >= 4 ? 1 : 8) },
  ...(g.conta >= 4 ? [{ fai: 'vai', a: 'scorta_est', quota: 880, velocita: 82, finche: dopo('incrociatori', g.tace ? 0 : 2) }] : []),
  ...(g.gira ? [{ fai: 'vai', a: 'casa', quota: 880, velocita: 82, finche: dopo('nessuno_risponde', 3) }, { fai: 'vai', a: 'hiryu', quota: 880, velocita: 82, finche: dopo('storto', g.gira) }] : []),
  ...(g.tace ? [{ fai: 'vai', a: 'largo', quota: 880, velocita: 82 }] : []),
  { fai: 'vai', a: 'casa', quota: 880, velocita: 82, entro_m: 500 },
  { fai: 'fermo' },
] });

// di nuvola in nuvola: guarda il lato ovest dal bordo, sparisce, esce a guardare la portaerei, poi gli incrociatori, e torna dentro sulla rotta di casa
const nascosto = [
  { fai: 'dritto', secondi: 15, velocita: 80 },
  { fai: 'vai', a: [-5800, 880, 3000], quota: 880, velocita: 95, entro_m: 300 },
  { fai: 'vai', a: 'haruna', quota: 880, velocita: 85, finche: tutte(dopo('scorta'), dopo('corazzate')) },
  { fai: 'vai', a: [-200, 880, 3200], quota: 880, velocita: 95, entro_m: 300 },
  { fai: 'vai', a: 'hiryu', quota: 880, velocita: 85, finche: dopo('vista', 1) },
  { fai: 'vai', a: 'chikuma', quota: 880, velocita: 85, finche: dopo('incrociatori', 1) },
  { fai: 'vai', a: 'casa', quota: 880, velocita: 95, entro_m: 500 },
  { fai: 'fermo' },
];

// passa davanti alla flotta, la conta girandole intorno al contrario, e poi sbaglia strada per tornare
const confuso = [
  { fai: 'dritto', secondi: 15, velocita: 80 },
  { fai: 'vai', a: [-6500, 880, -3500], quota: 880, velocita: 95, entro_m: 300 },
  { fai: 'vai', a: [-1500, 880, -6500], quota: 880, velocita: 95, finche: dopo('a_destra', 3) },
  { fai: 'vai', a: 'hiryu', quota: 880, velocita: 90, finche: dopo('vista', 1) },
  { fai: 'vai', a: 'scorta_ovest', quota: 880, velocita: 90, finche: tutte(dopo('scorta'), dopo('corazzate')) },
  { fai: 'vai', a: 'chikuma', quota: 880, velocita: 90, finche: dopo('incrociatori', 0) },
  { fai: 'vai', a: [-3000, 880, 12000], quota: 880, velocita: 90, finche: dopo('casa_a_sinistra', 9) },
  { fai: 'vai', a: 'casa', quota: 880, velocita: 95, entro_m: 500 },
  { fai: 'fermo' },
];

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', velocita: 80 }] },
    scarso: chi({ danno: 0.8, conta: 1, gira: 14 }),
    medio: chi({ danno: 0.6, conta: 4 }),
    bravo: { danno: 0.3, conta: 4, nuvola: true, zero: 20, piano: nascosto },
    asso: { danno: 0.2, conta: 4, nuvola: true, zero: 8, piano: nascosto },
    di_corsa: chi({ danno: 0.4, conta: 1, zero: 25 }),
    confuso: { danno: 0.7, conta: 4, piano: confuso },
    muto: chi({ danno: 0.4, conta: 4, tace: true }),
    abbattuto: { ...chi({ danno: 0.9, conta: 4 }), muore: dopo('nessuno_risponde', 16) },
  },
  danni: [
    { da: dopo('visti'), finche: dopo('trasmette', 15), al_secondo: 1 / 200 },
    { da: dopo('zero_davanti', 6), finche: { tipo: 'una', di: [dopo('zero_giu'), dopo('zero_via')] }, al_secondo: 1 / 150 },
  ],
  nuvola: [
    { chi: 'giocatore', se: tutte({ tipo: 'tempo', secondi: 72 }, { tipo: 'non', di: { tipo: 'tempo', secondi: 96 } }) },
    { chi: 'giocatore', se: tutte(dopo('visti', 4), { tipo: 'non', di: dopo('visti', 14) }), solo: g => g.nuvola },
  ],
  cadono: [
    { se: dopo('ricevuto', 8), gruppo: 'zero', da: 'giocatore', solo: g => g.zero <= 8 },
    { se: dopo('ricevuto', 20), gruppo: 'zero', da: 'giocatore', solo: g => g.zero > 8 },
  ],
  attesi: {
    medio: { conta: 'riuscito', dritto: 'riuscito' }, di_corsa: { rapporto: 'riuscito', conta: 'fallito' }, scarso: { rapporto: 'riuscito', conta: 'fallito' },
    muto: { rapporto: 'fallito', dritto: 'fallito' }, fermo: { rapporto: 'fallito' },
  },
  tacciono: {
    medio: ['trasmette_meno', 'storto', 'mai_trovata', 'mai_detto', 'benzina'], di_corsa: ['trasmette_tutto', 'tutte'], fermo: ['vista', 'trasmette', 'lampo'], muto: ['ricevuto'],
  },
  risposte: { trasmette: ['ricevuto', 'mai_detto', 'giocatore_giu'], nuvole: ['vista', 'mai_trovata'] },
};
