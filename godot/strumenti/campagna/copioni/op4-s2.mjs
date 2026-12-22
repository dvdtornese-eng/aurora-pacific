// «Occhi sulla Slot»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   guarda = va a vedere da vicino l'ultima nave; nube = si nasconde venti secondi per volta;
//   dorme = resta dentro finché non le perde; sparito = non esce più; timido = fa avanti e indietro anche quando dovrebbe mostrarsi; mostra = esce allo scoperto quando arrivano gli attaccanti
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const una = (...di) => ({ tipo: 'una', di });
const tutte = (...di) => ({ tipo: 'tutte', di });
const non = di => ({ tipo: 'non', di });
const NUBE = [-1300, 870, 3250];                     // la nuvola grossa a sud delle navi
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 15, velocita: 85 },
  { fai: 'vai', a: 'maya', quota: 1000, velocita: g.passo ?? 95, finche: dopo('nove', 2) },
  ...(g.guarda === false ? [] : [{ fai: 'vai', a: 'suzuya', quota: 1000, velocita: 95, finche: una(dopo('correzione', 1), dopo('cercano')) }]),
  { fai: 'vai', a: NUBE, quota: 870, velocita: 95, finche: dopo('faro', g.tardi ?? 2) },
  ...(g.mostra === false ? [{ fai: 'vai', a: NUBE, quota: 870, velocita: 95, finche: una(dopo('vanno_via'), dopo('perse')) }] : []),
  { fai: 'vai', a: 'maya', quota: 1400, velocita: 95, finche: dopo('visti', 2) },
  { fai: 'vai', a: 'sud', quota: 1400, velocita: 95 },
] });
// quando è nella nuvola: arrivato sul posto, una ventina di secondi alla volta
const da_a = (da, a) => tutte(dopo('zero_entrano', da), non(dopo('zero_entrano', a)));
const dentro = (da, a, solo) => ({ chi: 'giocatore', se: tutte(da_a(da, a), non(dopo('faro', 2))), solo });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 60, velocita: 85 }, { fai: 'fermo' }] },
    scarso: chi({ danno: 0.8, passo: 85, guarda: false }),
    medio: chi({ danno: 0.5, nube: 1 }),
    bravo: chi({ danno: 0.3, nube: 1 }),
    asso: chi({ danno: 0.1, nube: 1 }),
    non_guarda: chi({ danno: 0.4, guarda: false, nube: 1 }),
    dorme: chi({ danno: 0.2, dorme: true }),
    timido: chi({ danno: 0.2, nube: 1, timido: true, mostra: false }),
    sparito: chi({ danno: 0.2, sparito: true, mostra: false }),
    abbattuto: { ...chi({ danno: 0.9 }), muore: dopo('zero_entrano', 22) },
  },
  danni: [
    { da: dopo('scoppi'), finche: dopo('zero_entrano', 10), al_secondo: 1 / 500 },
    { da: dopo('sparano_tutti'), finche: dopo('affonda'), al_secondo: 1 / 220 },
  ],
  nuvola: [
    dentro(26, 48, g => g.nube), dentro(56, 76, g => g.nube),
    { chi: 'giocatore', se: da_a(82, 116), solo: g => g.timido }, { chi: 'giocatore', se: da_a(126, 160), solo: g => g.timido },
    { chi: 'giocatore', se: tutte(dopo('zero_entrano', 20), non(dopo('perso_1', 6))), solo: g => g.dorme },
    { chi: 'giocatore', se: dopo('zero_entrano', 20), solo: g => g.sparito },
  ],
  attesi: {
    medio: { coda: 'riuscito', faro: 'riuscito' }, non_guarda: { coda: 'fallito', contatto: 'riuscito' }, dorme: { contatto: 'riuscito' },
    timido: { faro: 'fallito', contatto: 'fallito' }, sparito: { contatto: 'fallito' },
  },
  tacciono: {
    medio: ['piu_vicino', 'troppo_tardi', 'cercano', 'non_c_e', 'perso_1', 'perse', 'vanno_via'], non_guarda: ['niente_ponte', 'correzione', 'qui_sopra'],
    timido: ['visti', 'affonda', 'perse'], sparito: ['ripreso_1', 'visti'], fermo: ['nove', 'zero_entrano'],
  },
  risposte: { dubbio: ['niente_ponte', 'cercano'], faro: ['visti', 'vanno_via', 'perse'] },
};
