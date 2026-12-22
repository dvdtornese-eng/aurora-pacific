// «Decollo sotto le bombe»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   ogni = secondi fra un abbattimento e l'altro; su = quota di chi tira su troppo presto; aiuta = va a salvare il capo; alto = passa in quota sulla contraerea amica; perde_ultimo = non lo prende
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 15, quota: 268, velocita: 110 },
  g.su ? { fai: 'dritto', secondi: 14, quota: g.su, velocita: 62 } : { fai: 'dritto', secondi: 6, quota: 275, velocita: 110 },
  { fai: 'vai', a: 'giro', quota: 285, velocita: 110, finche: dopo('veloce', 1) },
  { fai: 'caccia', gruppi: ['giro'], velocita: 100, finche: g.aiuta ? dopo('aiuto', 2) : dopo('rompono') },
  ...(g.aiuta ? [{ fai: 'caccia', gruppi: ['zero'], velocita: 125, finche: { tipo: 'non', di: { tipo: 'obiettivo', id: 'salva_capo', stato: 'aperto' } } }, { fai: 'caccia', gruppi: ['giro'], velocita: 105, finche: dopo('rompono') }] : []),
  { fai: 'vai', a: 'ewa', quota: g.alto ?? 110, velocita: 125, finche: { tipo: 'distanza', a: 'giocatore', b: 'ewa', sotto_m: 3000 } },
  g.perde_ultimo ? { fai: 'vai', a: 'ewa', quota: 300, velocita: 100, finche: dopo('solo_via') } : { fai: 'caccia', gruppi: ['solo'], velocita: 110, poi_avanti: true },
  { fai: 'vai', a: 'ewa', quota: 400, velocita: 100, finche: { tipo: 'tempo', secondi: 900 } },
] });

export default {
  accelera: 1.8,
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 40, quota: 268, velocita: 110 }, { fai: 'vai', a: [6000, 700, 4000], velocita: 90, entro_m: 200 }, { fai: 'fermo' }] },
    scarso: chi({ danno: 0.8, ogni: 60, su: 460, alto: 500, perde_ultimo: true }),
    medio: chi({ danno: 0.6, ogni: 30, aiuta: true }),
    bravo: chi({ danno: 0.35, ogni: 15, aiuta: true }),
    asso: chi({ danno: 0.15, ogni: 8, aiuta: true }),
    egoista: chi({ danno: 0.5, ogni: 26, alto: 450 }),
    timido: { danno: 0.5, ogni: 200, piano: [{ fai: 'dritto', secondi: 15, quota: 268, velocita: 70 }, { fai: 'dritto', secondi: 40, quota: 270, velocita: 70 }, { fai: 'caccia', gruppi: ['giro'], velocita: 100 }] },
    abbattuto: { ...chi({ danno: 0.8, ogni: 40, su: 480 }), muore: dopo('non_ti_vede', 30) },
  },
  danni: [
    { da: { tipo: 'tutte', di: [dopo('troppo_presto'), { tipo: 'non', di: dopo('veloce', 6) }] }, al_secondo: 1 / 60 },
    { da: { tipo: 'tutte', di: [dopo('non_ti_vede', 10), { tipo: 'distanza', a: 'giocatore', b: 'giro', sotto_m: 900 }] }, finche: dopo('rompono'), al_secondo: 1 / 170 },
    { da: { tipo: 'tutte', di: [dopo('nostra_davanti'), { tipo: 'distanza', a: 'giocatore', b: 'batteria', sotto_m: 3500 }, { tipo: 'quota', chi: 'giocatore', sopra_m: 170 }] }, al_secondo: 1 / 80 },
  ],
  cadono: [
    { se: dopo('veloce', 16), gruppo: 'giro', da: 'capo' },
    { se: dopo('veloce', 48), gruppo: 'giro', da: 'due' },
    { se: dopo('veloce', 95), gruppo: 'giro', da: 'due' },
  ],
};
