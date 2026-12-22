// «18 aprile»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   alto = vola sopra i 90 metri nel tratto a pelo d'acqua; ogni = secondi fra un abbattimento e l'altro;
//   prima, poi = secondi che ci mette a togliere gli Zero di dosso alla sezione d'attacco e poi ai due lenti;
//   distratto = resta a girare sulla giungla mentre i due lenti vengono raggiunti
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const chi = g => ({ ...g, piano: [
  { fai: 'vai', a: 'capo', quota: g.alto ? 130 : 24, velocita: 105, finche: dopo('avvistati') },
  { fai: 'caccia', gruppi: ['scorta_a', 'scorta_b'], velocita: 130, poi_avanti: true, finche: dopo('lenti') },
  ...(g.distratto ? [{ fai: 'vai', a: 'giungla', quota: 400, velocita: 110, finche: dopo('raggiunti', 30) }] : []),
  { fai: 'vai', a: 'quattro', quota: 200, velocita: 130, finche: dopo('raggiunti') },
  { fai: 'caccia', gruppi: ['kahili'], velocita: 130, poi_avanti: true, finche: dopo('al_largo') },
  { fai: 'vai', a: 'quattro', quota: 150, velocita: 130 },
] });
// colpirli basta, anche senza abbatterli: è la regola della missione
const colpisce = (innesco, gruppo, campo) => [8, 22].map(secondi => ({ se: dopo(innesco, secondi), gruppo, salute: 0.9, solo: g => g[campo] === secondi }));

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 500, velocita: 100 }] },
    scarso: chi({ ogni: 60, danno: 0.9, alto: true, prima: 22, distratto: true }),
    medio: chi({ ogni: 45, danno: 0.5, prima: 8, poi: 22 }),
    bravo: chi({ ogni: 14, danno: 0.3, prima: 8, poi: 8 }),
    asso: chi({ ogni: 8, danno: 0.1, prima: 8, poi: 8 }),
    alto: chi({ ogni: 20, danno: 0.4, alto: true, prima: 8, poi: 22 }),
    abbattuto: { ...chi({ ogni: 60, danno: 0.9, prima: 22 }), muore: dopo('scendono', 40) },
  },
  danni: [{ da: dopo('scendono', 10), finche: dopo('vinta'), al_secondo: 1 / 300 }],
  feriti: [...colpisce('addosso', 'scorta_a', 'prima'), ...colpisce('raggiunti', 'kahili', 'poi')],
  attesi: {
    fermo: { copri: 'fallito' }, scarso: { basso: 'fallito' }, medio: { copri: 'riuscito', basso: 'riuscito' },
    bravo: { copri: 'riuscito', basso: 'riuscito', quattro: 'riuscito' }, alto: { basso: 'fallito', copri: 'riuscito' },
  },
  tacciono: {
    bravo: ['piu_giu', 'troppo_alto', 'perso_il_capo', 'attacco_perso', 'ne_manca_uno', 'quattro_perso'], medio: ['piu_giu', 'troppo_alto', 'uno_preso', 'quattro_perso'],
    fermo: ['liberi', 'primo_zero', 'al_largo', 'vinta'],
  },
  solo_vero: ['quattro_perso'],
};
