// «Fino al tramonto»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   ogni = secondi fra un abbattimento e l'altro; prima = chi va a prendere fra i siluranti; distratto = insegue chi ha già sganciato e lascia stare gli altri
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 15, velocita: 95 },
  { fai: 'vai', a: 'sopra', quota: 2800, velocita: 95, finche: dopo('in_alto', 2) },
  { fai: 'caccia', gruppi: ['picchia'], velocita: 125, poi_avanti: true, finche: dopo('prima_finita', 1) },
  ...(g.distratto ? [{ fai: 'vai', a: 'sud_est', quota: 900, velocita: 110, finche: dopo('insegue', 4) }] : []),
  { fai: 'vai', a: 'sopra', quota: 1400, velocita: 95, finche: dopo('due_gruppi', 2) },
  { fai: 'caccia', gruppi: g.prima ?? ['relitto', 'vivi'], velocita: 130, poi_avanti: true, finche: dopo('siluri_finiti', 1) },
  { fai: 'vai', a: 'sopra', quota: 2700, velocita: 100, finche: dopo('eccoli', 2) },
  { fai: 'caccia', gruppi: ['dal_sole'], velocita: 125, poi_avanti: true, finche: dopo('seconda_finita', 1) },
  { fai: 'vai', a: 'sopra', quota: 2500, velocita: 100, finche: dopo('uno_solo', 2) },
  { fai: 'caccia', gruppi: ['solo'], velocita: 125, poi_avanti: true, finche: dopo('avanti', 1) },
  { fai: 'vai', a: 'sopra', quota: 1500, velocita: 95 },
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 60, velocita: 95 }, { fai: 'fermo' }] },
    scarso: chi({ ogni: 60, danno: 0.8 }),
    medio: chi({ ogni: 22, danno: 0.5 }),
    bravo: chi({ ogni: 10, danno: 0.3 }),
    asso: chi({ ogni: 7, danno: 0.1 }),
    solo_i_vivi: chi({ ogni: 22, danno: 0.4, prima: ['vivi', 'relitto'] }),
    distratto: chi({ ogni: 14, danno: 0.4, distratto: true }),
    abbattuto: { ...chi({ ogni: 22, danno: 0.9 }), muore: dopo('eccoli', 20) },
  },
  danni: [
    { da: dopo('a_me_i_bombardieri', 10), finche: dopo('prima_finita'), al_secondo: 1 / 300 },
    { da: dopo('eccoli', 10), finche: dopo('seconda_finita'), al_secondo: 1 / 300 },
  ],
  cadono: [
    { se: dopo('decidi_tu', 26), gruppo: 'vivi', da: 'capo' },
  ],
  a_segno: { vivi: n => (n > 1 ? 1 : 0), relitto: n => n },
  attesi: { medio: { convoglio: 'riuscito', soccorsi: 'riuscito' }, fermo: { convoglio: 'fallito' }, bravo: { soccorsi: 'riuscito', ultimo: 'riuscito' }, solo_i_vivi: { soccorsi: 'fallito' } },
  tacciono: { bravo: ['persa_2', 'relitto_colpito', 'insegue'], fermo: ['primo', 'avanti'], medio: ['persa_3', 'insegue'] },
  solo_vero: ['le_guardo_io', 'serpeggia'],
  risposte: { quale: ['gli_dico'], seconda_finita: ['fino_a_quella'] },
};
