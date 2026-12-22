// «Musica da Honolulu»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   legge = va a leggere il nome della nave; basso = quota sull'acqua con gli Zero dietro; sale = porta su il mitragliere perché lo sentano (torna giù a metà se «a_meta»);
//   ruote = mette fuori il carrello, dopo tanti secondi dalla richiesta; passo = velocità sull'isola; alto = quota sul porto; spara = passate sulla petroliera
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const una = (...di) => ({ tipo: 'una', di });
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 15, velocita: 80 },
  ...(g.spara ? [{ fai: 'mitraglia', su: 'cisterna', velocita: 95, quota: 90, passate: g.spara }] : []),
  ...(g.legge === false ? [] : [{ fai: 'vai', a: 'cisterna', quota: 120, velocita: 95, finche: una(dopo('letto', 2), dopo('non_letto', 1), dopo('sparato', 2)) }]),
  { fai: 'vai', a: [-9500, 460, 21300], velocita: g.passo ?? 85, finche: dopo('capito', 2) },
  { fai: 'vai', a: 'barbers', quota: g.basso ?? 30, velocita: 90, finche: una(dopo('sali', 2), dopo('trasmittente', 1)) },
  ...(g.a_meta ? [{ fai: 'vai', a: 'ewa', quota: 430, velocita: 80, finche: dopo('trasmette', 4) }, { fai: 'vai', a: 'ewa', quota: 60, velocita: 80, finche: dopo('non_ho_finito', 3) }] : []),
  ...(g.sale === false ? [] : [{ fai: 'vai', a: 'ewa', quota: 430, velocita: 80, finche: una(dopo('ricevuto', 1), dopo('tardi', 1), dopo('trasmittente')) }]),
  { fai: 'vai', a: [2500, 15, 15600], quota: 40, velocita: g.passo ?? 80, finche: dopo('ruote', g.ruote ?? 3) },
  { fai: 'vai', a: 'ford', quota: g.alto ?? 45, velocita: g.passo ?? 64, carrello: g.ruote !== false, finche: dopo('troppo_alto', 3) },
  { fai: 'vai', a: 'ford', quota: 60, velocita: g.passo ?? 64 },
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 60, velocita: 80 }, { fai: 'fermo' }] },
    scarso: chi({ danno: 0.8, legge: false, basso: 90, ruote: 28, alto: 330 }),
    medio: chi({ danno: 0.6 }),
    bravo: chi({ danno: 0.3 }),
    asso: chi({ danno: 0.1, passo: 90 }),
    muto: chi({ danno: 0.5, sale: false }),
    a_meta: chi({ danno: 0.6, a_meta: true }),
    ruote_su: chi({ danno: 0.6, ruote: false }),
    impaziente: chi({ danno: 0.5, spara: 1 }),
    testardo: chi({ danno: 0.5, spara: 4 }),
    lento: chi({ danno: 0.6, passo: 58 }),
    abbattuto: { ...chi({ danno: 0.9, basso: 120 }), muore: dopo('piu_basso', 14) },
  },
  danni: [
    { da: { tipo: 'tutte', di: [dopo('capo_giu', 4), { tipo: 'quota', chi: 'giocatore', sopra_m: 60 }] }, finche: dopo('salvi'), al_secondo: 1 / 90 },
    { da: dopo('trasmette'), finche: una(dopo('ricevuto', 6), dopo('tardi')), al_secondo: 1 / 90 },
    { da: dopo('ci_sparano'), finche: dopo('riconosciuti'), al_secondo: 1 / 110 },
    { da: { tipo: 'tutte', di: [dopo('corazzate'), { tipo: 'quota', chi: 'giocatore', sopra_m: 100 }] }, finche: dopo('arrivo'), al_secondo: 1 / 80 },
  ],
  attesi: {
    medio: { nome: 'riuscito', avvisa: 'riuscito', ruote: 'riuscito' }, muto: { avvisa: 'fallito', ruote: 'riuscito' }, a_meta: { avvisa: 'riuscito' },
    ruote_su: { ruote: 'fallito', arriva: 'riuscito' }, impaziente: { nome: 'fallito', arriva: 'riuscito' }, testardo: { arriva: 'fallito' }, scarso: { nome: 'fallito' },
  },
  tacciono: {
    medio: ['non_letto', 'sparato', 'piu_basso', 'si_stancano', 'non_ho_finito', 'tardi', 'le_ruote', 'troppo_alto', 'fretta'],
    muto: ['trasmette', 'ricevuto', 'adesso_giu'], ruote_su: ['viste', 'riconosciuti'], fermo: ['sali'], impaziente: ['letto', 'non_letto'],
  },
  risposte: { nave: ['letto', 'non_letto', 'sparato'], sali: ['ricevuto', 'tardi'] },
};
