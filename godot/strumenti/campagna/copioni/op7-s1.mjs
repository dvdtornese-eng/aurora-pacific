// «La foto di Kwajalein»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   foto = quante foto cerca di fare; vicina = se torna per quella da vicino; ogni = secondi fra un abbattimento e l'altro
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const chi = g => ({ foto: 4, vicina: true, ...g, piano: [
  ...[1, 2, 3, 4].slice(0, g.foto ?? 4).map(k => ({ fai: 'vai', a: 'f' + k, quota: 450, velocita: g.velocita ?? 116, finche: dopo('foto_' + k) })),
  ...((g.foto ?? 4) < 4 ? [{ fai: 'dritto', secondi: 30, velocita: 110 }, { fai: 'fermo' }] : [
    ...(g.vicina === false ? [{ fai: 'dritto', secondi: 52, velocita: 100 }] : [{ fai: 'vai', a: 'vicino', quota: 290, velocita: 120, finche: dopo('chiusa') }]),
    ...(g.ogni ? [{ fai: 'vai', a: 'casa', quota: 450, velocita: 118, finche: dopo('coda_su', 14) }, { fai: 'caccia', gruppi: ['coda'], velocita: 120, finche: dopo('mollano', 1) }] : []),
    { fai: 'vai', a: 'casa', quota: 450, velocita: 122 } ]),
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 60, velocita: 90 }, { fai: 'fermo' }] },
    scarso: chi({ danno: 1.6, velocita: 104 }),
    medio: chi({ danno: 0.8 }),
    bravo: chi({ danno: 0.4, velocita: 122, ogni: 7 }),
    non_torna: chi({ danno: 0.4, vicina: false }),
    due_lati: chi({ danno: 0.4, foto: 2 }),
    addosso: { danno: 0.6, piano: [{ fai: 'vai', a: 'mira_1', quota: 150, velocita: 112, finche: { tipo: 'tempo', secondi: 75 } }, { fai: 'fermo' }] },
    al_contrario: { danno: 0.4, piano: [{ fai: 'vai', a: 'f4', quota: 450, velocita: 116, finche: { tipo: 'tempo', secondi: 70 } }, ...['f3', 'f2', 'f1'].map((a, i) => ({ fai: 'vai', a, quota: 450, velocita: 116, finche: { tipo: 'tempo', secondi: 100 + i * 25 } })), { fai: 'vai', a: 'mira_1', quota: 450, velocita: 116, finche: { tipo: 'tempo', secondi: 180 } }, { fai: 'fermo' }] },
    abbattuto: { ...chi({ danno: 1 }), muore: dopo('coda_su', 12) },
  },
  danni: [{ da: dopo('fuoco'), finche: dopo('arrivo'), al_secondo: 1 / 700 }],
  attesi: {
    medio: { foto: 'riuscito', vicina: 'riuscito' }, bravo: { foto: 'riuscito', vicina: 'riuscito' },
    non_torna: { foto: 'riuscito', vicina: 'fallito' }, due_lati: { foto: 'fallito' }, fermo: { foto: 'fallito' }, addosso: { foto: 'fallito' }, al_contrario: { foto: 'fallito' },
  },
  tacciono: { bravo: ['tardi', 'dove_sei', 'basta'], fermo: ['foto_2', 'foto_4'], due_lati: ['foto_3', 'sicuro'] },
};
