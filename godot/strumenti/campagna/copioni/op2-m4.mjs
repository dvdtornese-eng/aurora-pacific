// «Difendete la Lady Lex»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   ogni = secondi fra un aerosilurante abbattuto e l'altro; zero = secondi per prendere uno Zero (null = scappa);
//   lato = dove aspetta la seconda ondata; sale = insegue i bombardieri in picchiata
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 15, velocita: 85 },
  { fai: 'vai', a: 'vicino', quota: 420, velocita: 90, finche: dopo('sopra', 3) },
  { fai: 'caccia', gruppi: ['kate1'], velocita: 108, poi_avanti: true, finche: dopo('zero_vengono', 4) },
  { fai: 'vai', a: 'vicino', quota: 400, velocita: 95, finche: dopo('zero_vengono', 4) },
  g.zero ? { fai: 'caccia', gruppi: ['zero'], velocita: 110, poi_avanti: true, finche: dopo('guarda_su', 6) } : { fai: 'vai', a: 'vicino', quota: 300, velocita: 105, finche: dopo('guarda_su', 6) },
  ...(g.sale ? [{ fai: 'vai', a: 'alto_nord', velocita: 95, finche: dopo('dividiamoci', 40) }] : []),
  { fai: 'vai', a: g.lato ?? 'destra', quota: 300, velocita: 100, finche: g.lato ? dopo('andati') : { tipo: 'distanza', a: 'giocatore', b: 'kate3', sotto_m: 2600 } },
  { fai: 'caccia', gruppi: ['kate3', 'kate2'], velocita: 105, poi_avanti: true, finche: dopo('andati') },
  { fai: 'vai', a: 'vicino', quota: 500, velocita: 90 }, { fai: 'fermo' },
] });

export default {
  giocatori: {
    fermo: { danno: 0.3, piano: [{ fai: 'dritto', secondi: 90, velocita: 85 }, { fai: 'fermo' }] },
    scarso: chi({ ogni: 60, danno: 0.8 }),
    medio: chi({ ogni: 15, danno: 0.6, zero: true }),
    bravo: chi({ ogni: 5, danno: 0.4, zero: true }),
    cerca_gloria: chi({ ogni: 15, danno: 0.9, sale: true }),
    parte_sbagliata: chi({ ogni: 15, danno: 0.6, lato: 'sinistra' }),
    abbattuto: { ...chi({ ogni: 20, danno: 0.9 }), muore: dopo('di_fronte', 12) },
  },
  danni: [
    { da: dopo('di_fronte'), finche: dopo('seconda'), al_secondo: 1 / 200 },
    { da: dopo('troppo_alto'), finche: dopo('andati'), al_secondo: 1 / 120 },
  ],
  cadono: [
    { se: dopo('rallentano', 6), gruppo: 'kate1', da: 'capo' },
  ],
  mancano: ['val'],                                                          // le due bombe a segno le mette la storia
  a_segno: { kate1: () => 0, kate2: n => n, kate3: n => n },               // come nel motore vero: la nave offre la poppa alla prima ondata, la tenaglia la prende di fianco
  attesi: {
    scarso: { siluranti: 'riuscito', destra: 'fallito' }, medio: { zero: 'riuscito', destra: 'riuscito' }, bravo: { destra: 'riuscito' }, parte_sbagliata: { siluranti: 'fallito', destra: 'fallito' },
  },
  tacciono: { bravo: ['scoperta', 'sali', 'troppo_alto', 'persa'], medio: ['sali', 'persa'], fermo: ['primo', 'uno_meno'] },
};
