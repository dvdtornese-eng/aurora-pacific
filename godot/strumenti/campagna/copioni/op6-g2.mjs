// «Il cielo di Rabaul»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   lascia = molla la preda quando il vecchio lo dice, e la riprende dall'altra parte; ogni = secondi fra un abbattimento e l'altro;
//   disturba = quali ondate colpisce abbastanza da farle sganciare storto
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const ONDE = ['a', 'b', 'c'], SU = { fai: 'vai', a: 'citta', quota: 600, velocita: 105 };
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 15, velocita: 85 },
  { ...SU, finche: dopo('onda_a') },
  ...ONDE.flatMap((x, i) => {
    const poi = ONDE[i + 1], fine = poi ? dopo('onda_' + poi) : dopo('vinta');
    const caccia = { fai: 'caccia', gruppi: ['onda_' + x], velocita: 120 };
    return g.lascia === false ? [{ ...caccia, finche: fine }]
      : [{ ...caccia, finche: { tipo: 'una', di: [dopo('lascialo_' + x), { tipo: 'vivi', gruppo: 'onda_' + x, al_massimo: 0 }] } }, poi ? { ...SU, finche: fine } : { fai: 'vai', a: 'baia', quota: 400, velocita: 120, finche: dopo('torna_indietro') }];
  }),
  { fai: 'caccia', gruppi: ['onda_c', 'onda_b'], velocita: 120, poi_avanti: true, finche: dopo('vinta') },
  { ...SU },
] });
const storto = ONDE.map(x => ({ se: dopo('onda_' + x, 8), gruppo: 'onda_' + x, salute: 0.9, solo: g => (g.disturba ?? '').includes(x) }));

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 400, velocita: 85 }] },
    scarso: chi({ ogni: 90, danno: 0.8, disturba: 'a' }),
    medio: chi({ ogni: 45, danno: 0.5, disturba: 'ab' }),
    bravo: chi({ ogni: 14, danno: 0.3, disturba: 'abc' }),
    asso: chi({ ogni: 8, danno: 0.1, disturba: 'abc' }),
    ostinato: chi({ ogni: 30, danno: 0.8, disturba: 'abc', lascia: false }),
    abbattuto: { ...chi({ ogni: 60, danno: 0.9, disturba: 'ab' }), muore: dopo('onda_b', 20) },
  },
  danni: [{ da: dopo('onda_a', 5), finche: dopo('vinta'), al_secondo: 1 / 300 }],
  feriti: storto,
  a_segno: Object.fromEntries(ONDE.map(x => ['onda_' + x, (n, g) => (g.disturba ?? '').includes(x) ? (g.lascia === false && x === 'a' ? 1 : 0) : n])),   // chi viene disturbato manca
  bombe_per_aereo: { onda_b: 2, onda_c: 2 },   // nel motore vero chi non è disturbato ne mette a segno una o due per aereo
  solo_vero: ['cede_a', 'cede_b', 'cede_c'],   // chi ha sganciato ed è ferito cade: qui non si sa quanto è ferito
  attesi: { fermo: { porto: 'fallito' }, medio: { porto: 'riuscito' }, bravo: { porto: 'riuscito' }, ostinato: { porto: 'riuscito' } },
  tacciono: { bravo: ['erano_i_nostri', 'affonda'], medio: ['erano_i_nostri', 'affonda'], fermo: ['lascialo_a', 'lascialo_b', 'lascialo_c', 'vinta'] },
};
