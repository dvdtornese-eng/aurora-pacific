// «La spiaggia di Tassafaronga»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   nave = [quale trasporto, a segno]; casse = [mucchio, a segno] nell'ordine; alto = resta in quota e guarda foglie; pigro = secondi persi in quota prima di scendere
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 15, velocita: 85 },
  { fai: 'vai', a: g.nave[0], quota: 2900, velocita: 88, finche: dopo('attacco', 2) },
  { fai: 'picchia', su: g.nave[0], sgancio_m: 600, cosa: 'bomba', a_segno: g.nave[1] },
  { fai: 'vai', a: 'largo', quota: 900, velocita: 100, finche: dopo('sotto_le_palme', 2) },
  ...(g.pigro ? [{ fai: 'vai', a: 'spiaggia', quota: 1300, velocita: 90, finche: dopo('sotto_le_palme', g.pigro) }] : []),
  ...(g.alto ? [{ fai: 'vai', a: 'spiaggia', quota: 1300, velocita: 90, finche: dopo('a_casa') }] : []),
  { fai: 'vai', a: 'spiaggia', quota: 200, velocita: 105, entro_m: 1200 },
  ...g.casse.flatMap(([su, a_segno]) => [{ fai: 'sgancia', su, quota: 250, velocita: 100, entro_m: 420, cosa: 'bomba', a_segno }, { fai: 'dritto', secondi: g.giro ?? 14, quota: 250, velocita: 100 }]),
  { fai: 'vai', a: 'spiaggia', quota: 200, velocita: 95, finche: dopo('rientro') },
  { fai: 'vai', a: 'campo', quota: 400, velocita: 95 },
] });

export default {
  giocatori: {
    fermo: { danno: 0.1, piano: [{ fai: 'dritto', secondi: 60, velocita: 85 }, { fai: 'fermo' }] },
    scarso: chi({ danno: 0.8, nave: ['kyushu', 0], pigro: 40, casse: [['casse_1', 1], ['casse_2', 1]], giro: 24 }),
    medio: chi({ danno: 0.5, nave: ['azumasan', 1], casse: [['casse_1', 1], ['casse_2', 1]] }),
    bravo: chi({ danno: 0.3, nave: ['azumasan', 1], casse: [['casse_1', 1], ['casse_2', 1], ['casse_3', 1]] }),
    asso: chi({ danno: 0.1, nave: ['nankai', 1], casse: [['casse_3', 1], ['casse_2', 1], ['casse_1', 1]], giro: 9 }),
    turista: chi({ danno: 0.3, nave: ['nankai', 0], alto: true, casse: [] }),
    sprecone: chi({ danno: 0.4, nave: ['sasako', 0], casse: [['casse_1', 1], ['casse_2', 0], ['casse_3', 0]] }),
    abbattuto: { ...chi({ danno: 0.9, nave: ['azumasan', 1], casse: [['casse_1', 1], ['casse_2', 1]] }), muore: dopo('uno_brucia', 6) },
  },
  danni: [
    { da: dopo('scoppi'), finche: dopo('spiaggia_vuota'), al_secondo: 1 / 260 },
    { da: dopo('nessuno_difende'), finche: dopo('rientro'), al_secondo: 1 / 240 },
  ],
  attesi: { medio: { nave: 'riuscito', trova: 'riuscito' }, scarso: { nave: 'fallito', casse: 'riuscito' }, turista: { trova: 'fallito', casse: 'fallito' }, sprecone: { casse: 'fallito', trova: 'riuscito' } },
  tacciono: { medio: ['mancata', 'troppo_alto', 'a_casa', 'tre_bruciano'], bravo: ['puo_bastare', 'benzina'], turista: ['nessuno_difende', 'uno_brucia'], fermo: ['sganciata'] },
  risposte: { spiaggia_vuota: ['sotto_le_palme'], generale: ['generale_a_segno'] },
  mancano: ['capo', 'altri'],   // i colpi degli altri li mette a segno la storia
};
