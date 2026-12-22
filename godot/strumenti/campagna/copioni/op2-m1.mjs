// «Partenza prima del previsto»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   via = innesco dopo il quale dà motore; basso = fin dove scende appena staccato, m; bombe = [bersaglio, a segno] nell'ordine, una per volta
//   alto = attraversa la baia in quota invece che rasente; giri = con meno di due a segno torna e ripassa; gira = resta sulla baia senza sganciare
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const una = (...di) => ({ tipo: 'una', di });
const EDIFICI = ['officina', 'forno', 'deposito', 'capannone'], NODI_20 = 10.3;
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', velocita: NODI_20, finche: dopo(g.via, 0.8) },
  { fai: 'decolla', basso: g.basso },
  { fai: 'dritto', quota: 40, velocita: 98, finche: dopo('salto_baia', 0.8) },
  { fai: 'vai', a: 'fabbrica', quota: g.alto ?? 32, velocita: 98, finche: dopo('su', 1) },
  ...(g.gira ? [{ fai: 'vai', a: 'campo', quota: 300, velocita: 98, finche: dopo('tardi', 1) }] : []),
  ...g.bombe.flatMap(([su, a_segno], i) => [
    ...(i && g.a_coppie && i % 2 === 0 ? [{ fai: 'dritto', secondi: 22, quota: 420, velocita: 98 }] : []),
    { fai: 'sgancia', su, quota: 420, velocita: 98, entro_m: 900, cosa: 'bomba', a_segno }]),
  { fai: 'vai', a: [-60000, 60, 5000], quota: 60, velocita: 105 },
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', velocita: NODI_20 }] },
    scarso: chi({ danno: 0.8, via: 'ultima', basso: 5, alto: 260, a_coppie: true, bombe: [['officina', 0], ['forno', 1], ['deposito', 0], ['capannone', 1]] }),
    medio: chi({ danno: 0.5, via: 'sale_1', basso: 13, bombe: EDIFICI.map((b, i) => [b, i === 1 ? 0 : 1]) }),
    bravo: chi({ danno: 0.2, via: 'sale_0', basso: 14, bombe: EDIFICI.map(b => [b, 1]) }),
    ansioso: chi({ danno: 0.6, via: 'guarda', basso: 5, bombe: EDIFICI.map((b, i) => [b, i < 2 ? 1 : 0]) }),
    sprecone: chi({ danno: 0.6, via: 'sale_2', basso: 12, bombe: EDIFICI.map((b, i) => [b, i ? 0 : 1]) }),
    turista: chi({ danno: 0.4, via: 'sale_1', basso: 13, gira: true, bombe: [] }),
    abbattuto: { ...chi({ danno: 0.95, via: 'sale_1', basso: 13, bombe: [] }), muore: dopo('nuvolette', 6) },
  },
  danni: [{ da: una(dopo('tre_caccia', 2)), finche: dopo('lontani'), al_secondo: 1 / 110 }],
  attesi: { scarso: { prua: 'fallito', basso: 'fallito', fabbrica: 'riuscito' }, bravo: { prua: 'riuscito', basso: 'riuscito' }, ansioso: { prua: 'fallito' }, sprecone: { fabbrica: 'fallito' }, turista: { fabbrica: 'fallito' } },
  tacciono: { bravo: ['sfiora', 'troppo_alto', 'mancata', 'affitto', 'ultima'], fermo: ['corre', 'su_dal_ponte'] },
  risposte: { quanto_manca: ['quasi'], mirino: ['venti_cent'], quali: ['scopa'], lo_tiro_giu: ['non_sparare'], benzina: ['quasi_b'] },
  solo_vero: ['cessa', 'gia_sveglia'],     // chi spara al bimotore che saluta
};
