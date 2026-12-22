// «Le piste di Tinian»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   fra = i cannoni che mitraglia fra le bombe e gli Zero; lati = [la bomba a est va a segno?, quella a ovest?]; dietro = a chi si mette in coda; terzo = si volta contro il terzo Zero; cannoni = quali mitraglia dopo
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const bomba = (su, a_segno) => ({ fai: 'picchia', su, sgancio_m: 420, cosa: 'bomba', a_segno });
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 11, velocita: 112 },
  bomba('taglio_est', g.lati[0]), { fai: 'dritto', secondi: 6, quota: 600, velocita: 120 },
  bomba('taglio_ovest', g.lati[1]), { fai: 'dritto', secondi: 6, quota: 600, velocita: 120 },
  ...(g.fra ?? []).map(su => ({ fai: 'mitraglia', su, passate: 3, velocita: 130 })),
  { fai: 'vai', a: 'quattro', quota: 600, velocita: 120, finche: dopo('in_volo', 1) },
  ...(g.lontano ? [{ fai: 'vai', a: 'canale', quota: 900, velocita: 110, finche: dopo('colpito', 1) }]
    : [{ fai: 'caccia', gruppi: ['zero'], velocita: 130, poi_avanti: true, finche: dopo('zero_finiti') }]),
  ...(g.terzo ? [{ fai: 'vai', a: 'nascosta', quota: 500, velocita: 130, finche: dopo('terzo', 1) }, { fai: 'caccia', gruppi: ['terzo'], velocita: 130, poi_avanti: true, finche: dopo('terzo_giu') }] : []),
  ...g.cannoni.flatMap(c => [{ fai: 'mitraglia', su: c, passate: 3, velocita: 130 }]),
  { fai: 'vai', a: 'canale', quota: 700, velocita: 120 },
] });

export default {
  giocatori: {
    fermo: { danno: 0.1, piano: [{ fai: 'dritto', secondi: 60, velocita: 112 }, { fai: 'fermo' }] },
    scarso: chi({ ogni: 60, danno: 0.7, lati: [0, 0], lontano: true, cannoni: [] }),
    medio: chi({ ogni: 30, danno: 0.4, lati: [1, 1], dietro: ['zero', 'terzo'], cannoni: ['nascosta'] }),
    bravo: chi({ ogni: 12, terzo: true, danno: 0.2, lati: [1, 1], dietro: ['zero', 'terzo'], cannoni: ['nascosta'] }),
    mitragliere: chi({ ogni: 5, danno: 0.5, fra: ['cannone_nord', 'cannone_mezzo', 'cannone_sud'], lati: [1, 1], dietro: ['zero', 'terzo'], cannoni: ['nascosta'] }),
    abbattuto: { ...chi({ ogni: 60, danno: 0.9, lati: [1, 0], dietro: ['zero', 'terzo'], cannoni: [] }), muore: dopo('molla', 9) },
  },
  danni: [
    { da: dopo('sparano', 4), finche: dopo('tagliata'), al_secondo: 1 / 260 },
    { da: dopo('in_volo', 6), finche: dopo('zero_finiti'), al_secondo: 1 / 220 },
  ],
  attesi: { fermo: { pista: 'fallito' }, medio: { pista: 'riuscito', zero: 'riuscito', nascosta: 'riuscito' }, bravo: { pista: 'riuscito', zero: 'riuscito', nascosta: 'riuscito' }, scarso: { nascosta: 'fallito' } },
  tacciono: { bravo: ['zucchero', 'vado_io', 'intera', 'preso_quattro', 'faccio_io'], medio: ['zucchero', 'vado_io', 'intera', 'faccio_io'] },
  solo_vero: ['rimedia_est', 'rimedia_ovest'],   // il Quattro che sbaglia i suoi tagli
  risposte: {},
};
