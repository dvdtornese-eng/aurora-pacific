// «Accendete le luci»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   siluro = va a segno; caccia = scende basso su un cacciatorpediniere prima di trovare il ponte; canotto = passa sul gregario in acqua
//   zero = si gira contro chi gli sta in coda, e ne abbatte uno ogni tanti secondi; errori = che cosa gli dicono le luci dell'ufficiale nel primo finale ([da metri, a metri, errore]); manca = tocca senza cavo
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 14, velocita: 84 },
  ...(g.siluro === undefined ? [] : [{ fai: 'sgancia', su: 'hiyo', quota: g.alto ? 130 : 30, velocita: 88, entro_m: 850, cosa: 'siluro', a_segno: g.siluro }]),
  ...(g.zero ? [{ fai: 'caccia', gruppi: ['zero_bassi'], velocita: 110, finche: dopo('in_coda', 26) }] : []),
  { fai: 'vai', a: 'via', quota: 60, velocita: 100, finche: dopo('ritorno', 3) },
  { fai: 'vai', a: 'flotta', quota: 420, velocita: g.passo ?? 92, finche: dopo('luci', 4) },
  ...(g.caccia ? [{ fai: 'vai', a: 'primo_lume', quota: 90, velocita: 88, entro_m: 200 }] : []),
  { fai: 'vai', a: 'belleau', quota: g.alta ?? 200, velocita: g.passo ?? 92, finche: dopo('occupato', 1) },
  ...(g.canotto === false ? [] : [{ fai: 'vai', a: 'canotto', quota: 160, velocita: 90, finche: dopo('segnato', 0) }]),
  ...(g.guardia ? [{ fai: 'vai', a: 'guardia', quota: 90, velocita: 88, entro_m: 200 }] : []),
  { fai: 'vai', a: 'lexington', quota: 260, velocita: g.passo ?? 92, finche: dopo('ruote', 1) },
  { fai: 'apponta', nave: 'lexington', errori: g.errori, manca: g.manca ?? 0, ruote_a_m: g.ruote },
  { fai: 'fermo' },
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 60, velocita: 84 }, { fai: 'fermo' }] },
    scarso: chi({ danno: 0.7, siluro: 0, alto: true, caccia: true, guardia: true, ruote: 1150, manca: 1, passo: 86, canotto: false, errori: [[1140, 900, 'alto'], [890, 640, 'destra'], [630, 400, 'veloce'], [390, 150, 'basso']] }),
    medio: chi({ danno: 0.45, siluro: 1, caccia: true, errori: [[1300, 1000, 'alto'], [700, 450, 'sinistra']] }),
    bravo: chi({ danno: 0.25, siluro: 1, zero: true, ogni: 10 }),
    lento: chi({ danno: 0.5, siluro: 0, errori: [[1300, 1000, 'lento'], [800, 600, 'basso']], manca: 1, passo: 84 }),
    // non lancia: il ritorno è uguale per tutti
    avaro: chi({ danno: 0.4 }),
    testardo: chi({ danno: 0.5, siluro: 1, manca: 9 }),
    abbattuto: { ...chi({ danno: 0.9, siluro: 1 }), muore: dopo('in_coda', 4) },
  },
  danni: [{ da: dopo('sparano'), finche: dopo('ritorno'), al_secondo: 1 / 170 }],
  attesi: { scarso: { casa: 'riuscito' }, medio: { casa: 'riuscito', canotto: 'riuscito' }, testardo: { casa: 'fallito' }, fermo: { casa: 'fallito' } },
  tacciono: { bravo: ['troppo_alti', 'mancato', 'giro', 'allarme', 'buio', 'senza_ruote'], medio: ['mancato', 'buio'], avaro: ['presa', 'buio'] },
};
