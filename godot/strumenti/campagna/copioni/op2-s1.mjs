// «Due portaerei, forse»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   navi = quali navi va a vedere da vicino, in ordine; caccia = insegue il ricognitore; passo = velocità sul ponte; alto = quota del primo passaggio
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const una = (...di) => ({ tipo: 'una', di });
const TUTTE = ['aoba', 'kako', 'tatsuta', 'tenryu'];
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 14, velocita: 82 },
  ...(g.navi ?? TUTTE).map(n => ({ fai: 'vai', a: n, quota: 500, velocita: 98, finche: una(dopo(`vista_${n}`), dopo('basta_benzina')) })),
  { fai: 'vai', a: [6500, 500, 4200], quota: 500, velocita: 98, finche: dopo('cerca_noi', 1) },
  ...(g.caccia ? [{ fai: 'caccia', gruppi: ['idro'], velocita: 110, finche: una(dopo('preso', 1), dopo('trasmette', 1)) }] : []),
  { fai: 'vai', a: 'yorktown', quota: 500, velocita: 98, finche: dopo('come_si_fa', 1) },
  ...(g.alto ? [{ fai: 'vai', a: 'yorktown', quota: g.alto, velocita: 98, finche: dopo('piu_basso', 4) }] : []),
  ...(g.passo ? [{ fai: 'vai', a: 'yorktown', quota: 60, velocita: g.passo, finche: dopo('troppo_veloce', 6) }] : []),
  { fai: 'vai', a: 'yorktown', quota: 60, velocita: 75, finche: dopo('consegnato', 1) },
  { fai: 'dritto', velocita: 80 },
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 70, velocita: 82 }, { fai: 'fermo' }] },
    scarso: chi({ danno: 0.8, navi: ['aoba', 'kako'], alto: 260, passo: 104 }),
    medio: chi({ danno: 0.5, passo: 104 }),
    bravo: chi({ danno: 0.3, caccia: true, ogni: 14 }),
    abbattuto: { ...chi({ danno: 0.9 }), muore: dopo('sparano', 12) },
  },
  danni: [{ da: dopo('sparano'), finche: dopo('ricevuto'), al_secondo: 1 / 170 }],
  attesi: { scarso: { conta: 'fallito', idro: 'fallito' }, medio: { conta: 'riuscito' }, bravo: { conta: 'riuscito', idro: 'riuscito' } },
  tacciono: { bravo: ['trasmette', 'poche', 'niente', 'troppo_veloce', 'piu_basso'], medio: ['poche', 'niente'], fermo: ['codice', 'aereo'] },
  solo_vero: ['salutano', 'fuma', 'scappa', 'lascialo', 'senza_benzina'],        // battere le ali, i colpi uno per uno, il ricognitore che se ne va o che non si lascia prendere, e restare a girare finché il motore si spegne: a secco non succede
};
