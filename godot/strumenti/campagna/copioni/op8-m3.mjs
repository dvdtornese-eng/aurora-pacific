// «Dove sono le portaerei»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   spara = abbatte il ricognitore · sbaglia = poi cerca dalla parte sbagliata · addosso = gli va addosso e lo lascia chiamare
//   guarda = trovata la flotta se ne va e lascia solo l'Avenger · va_via = non resta per la correzione
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const ZERO = ['a1', 'a2', 'b1', 'b2', 'c1', 'c2'];
const KATE = { fai: 'caccia', gruppi: ['kate'], poi_avanti: true };
const chi = g => ({ ...g, piano: [
  { fai: 'vai', a: 'cisterna', quota: 640, velocita: 95, finche: dopo('va_via') },
  ...(g.addosso ? [{ ...KATE, velocita: 125, non_spara: true, finche: dopo('chiama', 4) }, { ...KATE, velocita: 125, finche: dopo('kate_tardi') }]
    : [{ ...KATE, velocita: g.svelto ? 140 : g.spara ? 125 : 76, non_spara: !g.spara, finche: dopo('vista') }]),
  ...(g.sbaglia ? [{ fai: 'vai', a: [-1500, 9000], quota: 700, velocita: 95, finche: dopo('aiuto') }] : []),
  ...(g.svelto ? [{ fai: 'vai', a: [-1500, 9000], quota: 700, velocita: 95, finche: dopo('prua', 1) }] : []),
  { fai: 'vai', a: 'flotta', quota: 800, velocita: g.muore ? 85 : 105, finche: dopo('prima') },
  { fai: 'vai', a: 'junyo', quota: 900, velocita: 105, finche: dopo('tre') },
  ...(g.guarda ? [{ fai: 'vai', a: 'casa', quota: 900, velocita: 110 }, { fai: 'fermo' }] : []),
  { fai: 'caccia', gruppi: ZERO, velocita: 125, poi_avanti: true, finche: dopo('ricevuto') },
  ...(g.va_via ? [{ fai: 'vai', a: [-1500, 9500], quota: 900, velocita: 135, finche: dopo('a_casa') }] : [{ fai: 'caccia', gruppi: ZERO, velocita: 125, poi_avanti: true, finche: dopo('decidi') },
    { fai: 'vai', a: [-2600, -2800], quota: 1300, velocita: 110, finche: dopo('p7') },
    { fai: 'caccia', gruppi: ZERO, velocita: 125, poi_avanti: true, finche: dopo('a_casa') }]),
  { fai: 'vai', a: 'casa', quota: 900, velocita: 130 },
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 60, velocita: 95 }, { fai: 'fermo' }] },
    guarda: chi({ ogni: 14, danno: 0, guarda: true }),
    medio: chi({ ogni: 14, danno: 0.4 }),
    bravo: chi({ ogni: 9, danno: 0.2, spara: true, sbaglia: true }),
    asso: chi({ ogni: 7, danno: 0, addosso: true, va_via: true }),
    abbattuto: chi({ ogni: 9, danno: 0.9, spara: true, svelto: true, muore: dopo('zero_b', 20) }),
  },
  solo_vero: ['in_coda', 'addosso'],
  attesi: { medio: { rapporto: 'riuscito', ricognitore: 'riuscito', correzione: 'riuscito' }, bravo: { ricognitore: 'riuscito' }, asso: { rapporto: 'riuscito', ricognitore: 'fallito', correzione: 'fallito' }, fermo: { rapporto: 'fallito' }, guarda: { rapporto: 'fallito' } },
};
