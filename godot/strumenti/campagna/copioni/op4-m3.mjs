// «Santa Cruz: colpire il ponte»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   sgancio = a che quota lascia la bomba; a_segno = se prende la nave; errori = che cosa gli dicono le palette nel primo finale ([da metri, a metri, errore]);
//   manca = quante volte tocca il ponte senza cavo; ruote = a che distanza si ricorda del carrello; hornet = resta a girare sulla nave ferma
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const chi = g => ({ ...g, piano: [
  { fai: 'picchia', su: 'shokaku', sgancio_m: g.sgancio ?? 600, cosa: 'bomba', a_segno: g.preso ? 1 : 0 },
  { fai: 'vai', a: 'fuga', quota: 60, velocita: 108, finche: dopo('ritorno') },
  { fai: 'vai', a: 'hornet', quota: 420, velocita: 100, finche: dopo(g.hornet ? 'secco' : 'lampeggia', g.guarda ?? 2) },
  { fai: 'vai', a: 'enterprise', quota: 260, velocita: g.passo ?? 100, finche: dopo('ruote', 1) },
  { fai: 'apponta', nave: 'enterprise', errori: g.errori, manca: g.manca ?? 0, ruote_a_m: g.ruote },
  { fai: 'fermo' },
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 60, velocita: 82 }, { fai: 'fermo' }] },
    scarso: chi({ danno: 0.8, sgancio: 380, ruote: 1150, manca: 1, guarda: 8, passo: 90, errori: [[1140, 900, 'alto'], [890, 640, 'destra'], [630, 400, 'veloce'], [390, 150, 'basso']] }),
    medio: chi({ danno: 0.5, preso: true, errori: [[1300, 1000, 'alto'], [700, 450, 'sinistra']] }),
    bravo: chi({ danno: 0.3, preso: true }),
    lento: chi({ danno: 0.6, errori: [[1300, 1000, 'lento'], [800, 600, 'basso']], manca: 1 }),
    testardo: chi({ danno: 0.7, preso: true, manca: 9 }),
    fedele: chi({ danno: 0.4, preso: true, hornet: true }),
    abbattuto: { ...chi({ danno: 0.9, preso: true }), muore: dopo('in_coda', 4) },
  },
  danni: [
    { da: dopo('giu', 8), finche: dopo('sganciata', 12), al_secondo: 1 / 140 },
    { da: dopo('sparano'), finche: dopo('cessate'), al_secondo: 1 / 200 },
  ],
  attesi: { scarso: { casa: 'riuscito', altra: 'riuscito' }, testardo: { casa: 'fallito', altra: 'fallito' }, fedele: { casa: 'fallito', altra: 'fallito' } },
  tacciono: { bravo: ['dai', 'di_la', 'giro', 'tossisce', 'tira', 'fuori', 'senza_ruote', 'alto', 'basso', 'destra', 'sinistra', 'veloce', 'lento', 'mancato', 'ancora', 'spia', 'secco'], medio: ['dai', 'di_la', 'fuori', 'senza_ruote', 'mancato', 'spia', 'secco'], scarso: ['preso', 'secco'] },
};
