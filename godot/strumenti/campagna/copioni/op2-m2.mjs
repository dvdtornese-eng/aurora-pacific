// «La rada di Tulagi»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   bomba = quante bombe a segno (0 o 1); guarda = torna indietro basso a guardare; raffiche = passate con le mitragliatrici sul cacciatorpediniere; ogni = secondi fra una e l'altra
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 15, velocita: 85 },
  { fai: 'dritto', velocita: 85, finche: dopo('giu', 2) },
  { fai: 'picchia', su: 'okinoshima', sgancio_m: 640, velocita: 85, cosa: 'bomba', a_segno: g.bomba ?? 0 },
  { fai: 'dritto', secondi: 9, quota: 300, velocita: 110 },
  ...(g.guarda ? [{ fai: 'vai', a: 'kikuzuki', quota: 250, velocita: 105, finche: dopo('spazzate', g.lento ?? 0) }] : [{ fai: 'vai', a: 'a_sud', quota: 900, velocita: 100, finche: dopo('spazzate', g.lento ?? 0) }]),
  ...(g.raffiche ? [{ fai: 'mitraglia', su: 'kikuzuki', passate: g.raffiche, velocita: 115 }] : []),
  { fai: 'vai', a: 'a_sud', quota: 400, velocita: 95 },
  { fai: 'fermo' },
] });

export default {
  giocatori: {
    fermo: { danno: 0.2, piano: [{ fai: 'dritto', secondi: 70, velocita: 85 }, { fai: 'vai', a: 'a_sud', quota: 2500, velocita: 85 }, { fai: 'fermo' }] },
    scarso: chi({ danno: 0.7, guarda: true, raffiche: 5, ogni: 24, lento: 20 }),
    medio: chi({ danno: 0.5, guarda: true, raffiche: 4, ogni: 18 }),
    bravo: chi({ danno: 0.3, bomba: 1, guarda: true, raffiche: 4, ogni: 11 }),
    credulone: chi({ danno: 0.4, bomba: 1, raffiche: 4, ogni: 18 }),              // non torna a guardare: i siluranti sono la metà
    spettatore: chi({ danno: 0.4, guarda: true }),                                // guarda, ma non spara sui cannoni: nessuno può lanciare
    abbattuto: { ...chi({ danno: 0.9, guarda: true, raffiche: 4, ogni: 18 }), muore: dopo('spazzate', 10) },
  },
  danni: [
    { da: dopo('giu', 5), finche: dopo('muti'), al_secondo: 1 / 230 },
    { da: dopo('muti'), finche: dopo('colpita'), al_secondo: 1 / 500 },
  ],
  a_segno: { siluria: n => Math.min(n, 1), silurib: () => 0 },
  attesi: {
    fermo: { nave: 'fallito', guarda: 'fallito' }, scarso: { guarda: 'riuscito' }, medio: { guarda: 'riuscito', cannoni: 'riuscito' },
    credulone: { guarda: 'fallito' }, spettatore: { nave: 'fallito', cannoni: 'fallito' },
  },
  tacciono: { bravo: ['mancata', 'nessuna', 'non_risponde'], medio: ['presa', 'una_sola'], spettatore: ['muti', 'lanciati'] },
  solo_vero: ['troppo_basso', 'a_vuoto'],          // chi scende troppo e chi vede passare a vuoto tutti i siluri: a secco non succede
  mancano: ['esploratori', 'capo', 'compagni'],   // le loro bombe finiscono in mare: è la storia
};
