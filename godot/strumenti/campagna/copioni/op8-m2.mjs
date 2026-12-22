// «Il giorno del tiro al bersaglio»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   ogni = secondi fra un abbattimento e l'altro; ordina = quale gruppo affida al Tre (se manca, il Tre sceglie da solo);
//   miei = i gruppi che si tiene; torna = quando corre a chiudere il varco; dietro = i gruppi a cui si mette in coda
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 15, velocita: 115 },
  ...(g.scorta ? [{ fai: 'caccia', gruppi: ['scorta'], velocita: 125, finche: dopo('sbagliato', 6) }] : []),
  { fai: 'caccia', gruppi: ['bombe'], velocita: 125, poi_avanti: true, finche: dopo('seconda', 3) },
  { fai: 'vai', a: 'enterprise', quota: 4200, velocita: 120, finche: dopo('seconda', 3) },
  { fai: 'vai', a: g.miei[0], velocita: 125, finche: dopo('a_chi', 5) },
  ...(g.ordina ? [{ fai: 'ordina', quale: 'MY TARGET', contro: g.ordina }] : []),
  { fai: 'caccia', gruppi: g.miei, velocita: 135, poi_avanti: true, finche: g.torna ?? dopo('tornate', 2) },
  ...(g.torna ? [{ fai: 'caccia', gruppi: ['jill'], velocita: 160, poi_avanti: true, finche: dopo('tornate', 2) }] : []),
  { fai: 'vai', a: 'enterprise', quota: 4200, velocita: 135, finche: dopo('tornate', 30) },
  { fai: 'fermo' },
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 60, velocita: 115 }, { fai: 'fermo' }] },
    medio: chi({ ogni: 32, danno: 0.5, ordina: 'jill', miei: ['judy', 'jill'] }),
    bravo: chi({ ogni: 12, danno: 0.3, ordina: 'jill', miei: ['judy', 'jill'] }),
    asso: chi({ ogni: 8, danno: 0.1, ordina: 'judy', miei: ['jill', 'judy'] }),
    senza_ordine: chi({ ogni: 20, danno: 0.5, miei: ['jill', 'judy'] }),
    richiamato: chi({ ogni: 13, danno: 0.4, miei: ['judy'], torna: dopo('passano_bassi', 2) }),
    dietro_agli_zero: chi({ ogni: 26, danno: 0.7, miei: ['judy', 'jill'], scorta: true, dietro: ['scorta'] }),
    abbattuto: { ...chi({ ogni: 40, danno: 0.9, miei: ['judy', 'jill'] }), muore: dopo('faccio_io', 15) },
  },
  danni: [
    { da: dopo('rompono'), finche: dopo('seconda'), al_secondo: 1 / 400 },
    { da: dopo('a_chi'), finche: dopo('tornate'), al_secondo: 1 / 400 },
  ],
  cadono: [
    { se: dopo('rompono', 30), gruppo: 'scorta', da: 'tre' },
    { se: dopo('rompono', 35), gruppo: 'scorta', da: 'essex' },
    { se: dopo('affidati', 40), gruppo: 'jill', da: 'tre', solo: g => g.ordina === 'jill' },
    { se: dopo('affidati', 60), gruppo: 'jill', da: 'tre', quanti: 2, solo: g => g.ordina === 'jill' },
    { se: dopo('affidati', 40), gruppo: 'judy', da: 'tre', quanti: 2, solo: g => g.ordina === 'judy' },
    { se: dopo('faccio_io', 45), gruppo: 'judy', da: 'tre', quanti: 1, solo: g => g.miei?.[0] === 'jill' },
    { se: dopo('faccio_io', 45), gruppo: 'jill', da: 'tre', quanti: 1, solo: g => g.miei?.[0] !== 'jill' },
  ],
  a_segno: { bombe: n => Math.floor(n / 2), judy: n => Math.ceil(n / 2) },    // novellini: una bomba su due va in acqua
  attesi: { bravo: { flotta: 'riuscito' }, dietro_agli_zero: { varco: 'fallito' } },
  tacciono: {                                     // chi dà l'ordine non si sente dire che è tardi; chi non lo dà non viene ringraziato
    medio: ['faccio_io', 'sbagliato'], bravo: ['faccio_io', 'sbagliato', 'colpiti'], senza_ordine: ['affidati'],
  },
};
