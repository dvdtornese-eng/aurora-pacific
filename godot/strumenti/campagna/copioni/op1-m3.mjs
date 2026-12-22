// «Il primo colpo di ritorno»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   trova = si volta quando lo dice il mitragliere; bombe = [bersaglio, a segno] nell'ordine; storto = gradi con cui scarta quando ha i caccia in coda, finché non gli dicono di andare dritto (sempre = non ascolta)
//   segna = finite le bombe passa basso sul deposito; subito = va dritto sull'isola senza seguire il capo; lento = secondi in cui resta sul campo dopo l'ordine di uscire
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 15, velocita: 88 },
  ...(g.subito ? [{ fai: 'vai', a: 'pista', quota: 4270, velocita: 88, finche: dopo('attacco') }]
    : [{ fai: 'vai', a: 'capo', quota: 4270, velocita: 88, finche: dopo('riga', g.trova ? 3 : 0) },
      { fai: 'vai', a: g.trova ? 'pista' : 'capo', quota: 4270, velocita: 88, finche: dopo('attacco') }]),
  ...g.bombe.flatMap(([su, a_segno], i) => [
    ...(i ? [{ fai: 'dritto', secondi: 12, quota: 1500, velocita: 105 }] : []),
    i ? { fai: 'sgancia', su, quota: 700, velocita: 105, entro_m: 600, cosa: 'bomba', a_segno } : { fai: 'picchia', su, sgancio_m: 500, cosa: 'bomba', a_segno }]),
  ...(g.segna ? [{ fai: 'vai', a: 'largo', quota: 500, velocita: 95, finche: dopo('passa_basso', 5) }, { fai: 'vai', a: 'munizioni', quota: 150, velocita: 105, finche: dopo('segnato') }] : []),
  ...(g.resta ? [{ fai: 'vai', a: 'pista', quota: 1200, velocita: 90, finche: dopo('basta_cosi') }] : []),
  { fai: 'vai', a: 'pista', quota: 900, velocita: 95, finche: dopo('fuori', g.lento ?? 2) },
  { fai: 'vai', a: 'sole', quota: 400, velocita: 105, finche: dopo('in_coda') },
  ...(g.storto ? [{ fai: 'vai', a: 'sole', quota: 400, velocita: 105, storto: x => x.storto, finche: dopo(g.sempre ? 'mollano' : 'storto', 5) }] : []),
  { fai: 'vai', a: 'sole', quota: 400, velocita: 105 },
] });

export default {
  giocatori: {
    fermo: { danno: 0.2, piano: [{ fai: 'dritto', secondi: 90, quota: 4270, velocita: 88 }, { fai: 'fermo' }] },
    scarso: chi({ danno: 0.8, bombe: [['hangar_nord', 0], ['fila', 1], ['radio', 1]], storto: 55, sempre: true }),
    medio: chi({ danno: 0.6, bombe: [['hangar_sud', 1], ['fila', 0], ['radio', 1]], storto: 50 }),
    bravo: chi({ danno: 0.4, trova: true, bombe: [['munizioni', 1]] }),
    asso: chi({ danno: 0.2, subito: true, bombe: [['munizioni', 1]] }),
    ordinato: chi({ danno: 0.4, trova: true, bombe: [['hangar_nord', 1], ['hangar_sud', 1]] }),
    segnalatore: chi({ danno: 0.5, trova: true, bombe: [['hangar_sud', 0], ['radio', 0], ['fila', 0]], segna: true }),
    sprecone: chi({ danno: 0.6, bombe: [['hangar_sud', 0], ['radio', 0], ['fila', 0]], resta: true }),
    indugia: chi({ danno: 0.4, trova: true, bombe: [['munizioni', 1]], lento: 70 }),
    abbattuto: { ...chi({ danno: 0.9, bombe: [['fila', 1]] }), muore: dopo('capo_giu', 12) },
  },
  danni: [
    { da: { tipo: 'tutte', di: [dopo('ai_pezzi'), { tipo: 'distanza', a: 'giocatore', b: 'pista', sotto_m: 2000 }] }, al_secondo: 1 / 220 },
    { da: { tipo: 'tutte', di: [dopo('in_coda'), { tipo: 'vivi', gruppo: 'caccia', almeno: 1 }] }, finche: dopo('mollano'), al_secondo: 1 / 110 },
  ],
  attesi: { scarso: { dritto: 'fallito', trova: 'fallito' }, bravo: { dritto: 'riuscito', trova: 'riuscito' }, segnalatore: { segna: 'riuscito' }, sprecone: { segna: 'fallito' } },
  risposte: { chi_l_ha_trovata: ['guardavo_indietro', 'avrei_preferito'] },
  mancano: ['capo'],   // il capo cade prima di colpire: l'hangar nord resta in piedi, per chi vuole finirlo
};
