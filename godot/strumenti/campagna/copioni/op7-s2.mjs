// «Bombe al buio»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   bombe = su che cosa lascia ogni bomba e se va a segno, nell'ordine: [bersaglio, 1 o 0]; lento = secondi persi prima della terza bomba
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const QUANDO = { isolotto: dopo('passato', 1), b: dopo('oltre_isolotto', 1), c: dopo('oltre_b', 1), d: dopo('oltre_c', 1) };
const bomba = ([su, a_segno]) => [{ fai: 'vai', a: su, quota: 100, velocita: 95, entro_m: 900 }, { fai: 'sgancia', su, quota: 90, velocita: 95, entro_m: 380, cosa: 'bomba', a_segno }, { fai: 'dritto', secondi: 5, velocita: 95, ...(QUANDO[su] ? {} : { quota: 100 }) }];
// passa sopra l'isolotto, lo riconosce e tiene la bomba
const GUARDA = { fai: 'vai', a: 'isolotto', quota: 100, velocita: 95, finche: dopo('e_un_isolotto', 1) };
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 13, velocita: 90 },
  ...g.bombe.flatMap((b, i) => [...(i === 1 && !g.bombe.some(x => x[0] === 'isolotto') ? [GUARDA] : []), ...(g.lento && i === 2 ? [{ fai: 'dritto', secondi: g.lento, velocita: 95 }] : []), ...bomba(b)]),
  { fai: 'vai', a: 'largo', quota: 200, velocita: 100 },
  { fai: 'fermo' },
] });

export default {
  giocatori: {
    fermo: { danno: 0.1, piano: [{ fai: 'dritto', secondi: 120, velocita: 88 }, { fai: 'fermo' }] },
    scarso: chi({ danno: 0.6, bombe: [['a', 0], ['b', 1], ['c', 0], ['d', 1]] }),
    medio: chi({ danno: 0.4, bombe: [['a', 1], ['b', 0], ['c', 1], ['d', 1]] }),
    bravo: chi({ danno: 0.2, bombe: [['a', 1], ['b', 1], ['c', 1], ['d', 1]] }),
    // guarda solo il riquadro e non l'acqua: la seconda bomba finisce sulla sabbia
    distratto: chi({ danno: 0.4, bombe: [['a', 1], ['isolotto', 1], ['b', 0], ['c', 1]] }),
    cieco: chi({ danno: 0.4, bombe: [['a', 0], ['isolotto', 1], ['b', 0], ['c', 1]] }),
    // vola sopra l'isolotto, capisce e non sgancia
    prudente: { danno: 0.3, piano: [{ fai: 'dritto', secondi: 13, velocita: 90 }, ...bomba(['a', 1]), GUARDA, ...bomba(['b', 1]), ...bomba(['c', 0]), ...bomba(['d', 1]), { fai: 'vai', a: 'largo', quota: 200, velocita: 100 }, { fai: 'fermo' }] },
    // tiene l'ultima bomba fino alla fine
    avaro: { danno: 0.3, piano: [{ fai: 'dritto', secondi: 13, velocita: 90 }, ...bomba(['a', 1]), ...bomba(['b', 1]), { fai: 'vai', a: 'c', quota: 300, velocita: 95 }, { fai: 'fermo' }] },
    abbattuto: { ...chi({ danno: 0.9, bombe: [['a', 1], ['b', 0], ['c', 1], ['d', 1]] }), muore: dopo('svegli', 6) },
  },
  danni: [{ da: dopo('svegli'), finche: dopo('tutti_fuori'), al_secondo: 1 / 400 }],
  attesi: {
    medio: { quale: 'riuscito' }, bravo: { quale: 'riuscito' }, prudente: { quale: 'riuscito' },
    distratto: { bombe: 'riuscito', quale: 'fallito' }, cieco: { bombe: 'fallito', quale: 'fallito' }, avaro: { bombe: 'riuscito' }, fermo: { bombe: 'fallito' },
  },
  tacciono: { bravo: ['acqua_1', 'sabbia', 'ultimo_minuto', 'gira'], prudente: ['sabbia'], distratto: ['e_un_isolotto'], fermo: ['una_sola'] },
  solo_vero: ['gia_presa'],
};
