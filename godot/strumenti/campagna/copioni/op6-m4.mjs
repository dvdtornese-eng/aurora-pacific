// «Armistice Day»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   sceglie = quale gruppo di picchiatori prende (a = Essex, b = Bunker Hill, c = Independence); se manca, non ne sceglie nessuno e gira in alto
//   bombe = quante bombe del gruppo scelto vanno a segno se arrivano a sganciare (se manca, tutte)
//   siluri = quanti siluri di ogni gruppo vanno a segno se nessuno li ferma
//   scende = quando va giù dai siluranti (se manca resta in quota)
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 14, velocita: 115 },
  ...(g.sceglie ? [{ fai: 'caccia', gruppi: ['val_' + g.sceglie], velocita: 130, poi_avanti: true, finche: dopo('finiti') }] : [{ fai: 'vai', a: 'a_casa', quota: 2500, velocita: 115, finche: dopo('finiti') }]),
  { fai: 'vai', a: 'a_ovest', quota: 700, velocita: 120, finche: g.scende ?? { tipo: 'tempo', secondi: 899 } },
  { fai: 'caccia', gruppi: ['kate_1', 'kate_2'], velocita: 140 },
] });

export default {
  giocatori: {
    fermo: { danno: 0.2, piano: [{ fai: 'dritto', secondi: 60, velocita: 115 }, { fai: 'fermo' }] },
    scarso: chi({ ogni: 60, danno: 0.8, sceglie: 'b', scende: dopo('avviso', 6) }),
    medio: chi({ ogni: 20, danno: 0.5, sceglie: 'b', scende: dopo('avviso', 1) }),
    bravo: chi({ ogni: 11, danno: 0.3, sceglie: 'c', scende: dopo('avviso') }),
    asso: chi({ ogni: 8, danno: 0.1, sceglie: 'a', scende: dopo('avviso') }),
    tardi_sull_essex: chi({ ogni: 90, danno: 0.6, sceglie: 'a', scende: dopo('avviso', 12), bombe: 1, siluri: 1 }),
    nessuna_scelta: chi({ ogni: 20, danno: 0.4, scende: dopo('avviso', 2) }),
    in_alto: chi({ ogni: 14, danno: 0.3, sceglie: 'b', siluri: 2 }),
    abbattuto: { ...chi({ ogni: 30, danno: 0.9, sceglie: 'b', scende: dopo('avviso', 2) }), muore: dopo('avviso', 8) },
  },
  danni: [{ da: dopo('zero'), finche: dopo('finiti'), al_secondo: 1 / 300 }],
  // il gruppo scelto resta preciso, gli altri due sono disturbati dai compagni; se non sceglie nessuno colpiscono tutti
  a_segno: Object.fromEntries(['a', 'b', 'c'].map(x => ['val_' + x, (n, g) => !g.sceglie || g.sceglie === x ? Math.min(n, g.bombe ?? n) : 0]).concat(['kate_1', 'kate_2'].map(k => [k, (n, g) => Math.min(n, g.siluri ?? 0)]))),
  attesi: { bravo: { portaerei: 'riuscito', siluranti: 'riuscito' }, asso: { portaerei: 'riuscito', salva_a: 'riuscito' }, medio: { portaerei: 'riuscito' }, nessuna_scelta: { portaerei: 'fallito' }, in_alto: { portaerei: 'fallito' } },
};
