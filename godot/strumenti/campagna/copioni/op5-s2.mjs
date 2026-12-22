// «Gli occhi su Wewak»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   scansa = alla prima passata su quella pista si butta di lato e perde due foto, poi ripassa; quota = a che altezza vola sulle piste;
//   mossa = la prima foto di Wewak è presa troppo alta, le altre due no; raso = arriva su Wewak a centoventi metri, poi risale;
//   piano = velocità sulle piste e in fuga; gira = con i caccia in coda vira invece di correre (li ha alle spalle)
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const una = (...di) => ({ tipo: 'una', di });
const striscia = (g, k, prima, fatta) => [
  ...(g.scansa === k ? [
    { fai: 'vai', a: `${k}1`, quota: 340, velocita: g.v, finche: dopo(`${k}_una`, 0.5) },
    { fai: 'vai', a: prima.via, quota: 340, velocita: g.v, entro_m: 300 },
    { fai: 'vai', a: `coda_${k}`, quota: 340, velocita: g.v, entro_m: 300 },
    { fai: 'vai', a: `testa_${k}`, quota: 340, velocita: g.v, finche: dopo(fatta) },
  ] : [{ fai: 'vai', a: `coda_${k}`, quota: g.quota ?? 340, velocita: g.v, ...(g.quota ? { entro_m: 200 } : { finche: dopo(fatta) }) }]),
];
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 15, velocita: 134 },
  { fai: 'vai', a: 'imbocco_w', quota: g.mossa ? 800 : g.raso ? 120 : 340, velocita: g.v, entro_m: 60 },
  ...(g.raso ? [{ fai: 'vai', a: 'w1', quota: 120, velocita: g.v, entro_m: 150 }] : g.mossa ? [{ fai: 'vai', a: 'w1', quota: 800, velocita: g.v, entro_m: 120 }] : []),
  ...striscia(g, 'w', { via: [21800, 340, 2500] }, 'verso_boram'),
  ...striscia(g, 'b', { via: [25500, 340, 3500] }, 'via'),
  { fai: 'vai', a: 'largo', quota: 340, velocita: g.v, ...(g.gira ? { alle_spalle: 'alti' } : { semina: ['alti'] }), finche: dopo('nascosti') },
  ...(g.scappa ? [{ fai: 'vai', a: [20000, 340, -6000], quota: 340, velocita: g.v, entro_m: 300 }, { fai: 'fermo' }] : []),
  { fai: 'vai', a: 'imbocco_p', quota: 340, velocita: g.v, entro_m: 60 },
  ...striscia(g, 'p', { via: [29500, 340, 9000] }, 'fuori'),
  { fai: 'vai', a: 'valle', quota: 700, velocita: g.v, ...(g.gira ? { alle_spalle: 'ultimi' } : { semina: ['ultimi'] }), entro_m: 300 },
  { fai: 'dritto', velocita: g.v },
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', velocita: 134 }] },
    medio: chi({ danno: 0.5, v: 134 }),
    bravo: chi({ danno: 0.1, v: 138 }),
    foto_mossa: chi({ danno: 0.5, v: 134, mossa: true }),
    raso: chi({ danno: 0.6, v: 134, raso: true }),
    scansa_boram: chi({ danno: 0.6, v: 134, scansa: 'b' }),
    scansa_wewak: chi({ danno: 0.7, v: 132, scansa: 'w' }),
    scansa_le_colline: chi({ danno: 0.7, v: 134, scansa: 'p' }),
    troppo_alto: chi({ danno: 0.5, v: 132, quota: 1200 }),
    gira: chi({ danno: 0.9, v: 130, gira: true }),
    scappa: chi({ danno: 0.5, v: 134, scappa: true }),
    abbattuto: { ...chi({ danno: 0.9, v: 132 }), muore: dopo('p_una', 1) },
  },
  danni: [
    { da: dopo('sveglia'), finche: dopo('lontani'), al_secondo: 1 / 120 },
    { da: dopo('in_fila_p'), finche: dopo('mollano'), al_secondo: 1 / 110 },
  ],
  attesi: {
    medio: { foto: 'riuscito', nascosti: 'riuscito', fuga: 'riuscito' }, foto_mossa: { foto: 'riuscito' }, raso: { foto: 'riuscito' }, scansa_boram: { foto: 'riuscito' }, scansa_wewak: { foto: 'riuscito' },
    scansa_le_colline: { foto: 'riuscito' }, troppo_alto: { foto: 'fallito' }, scappa: { foto: 'fallito', nascosti: 'fallito' }, fermo: { foto: 'fallito' },
  },
  tacciono: { medio: ['ripassa_w', 'ripassa_b', 'ripassa_p', 'basso', 'alto', 'mossa_w', 'tardi', 'ultima'], fermo: ['w_una', 'via'], troppo_alto: ['w_due'] },
};
