// «Il ponte di Wau»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   ogni = secondi fra un abbattimento e l'altro; dietro = chi si toglie di mezzo solo mettendoglisi in coda; bombe = va anche sui bombardieri;
//   insegue = dopo il primo trasporto corre verso la montagna e poi gira con i caccia: lascia soli gli altri due
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const una = (...di) => ({ tipo: 'una', di });
const caccia = (gruppo, finche) => ({ fai: 'caccia', gruppi: [gruppo], velocita: 165, poi_avanti: true, finche });
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 15, velocita: 140 },
  caccia('lupi_a', una(dopo('libero_uno', 2), dopo('perso_uno', 2))),
  ...(g.insegue ? [{ fai: 'vai', a: 'kaindi', quota: 600, velocita: 140, finche: dopo('montagna', 4) }, { ...caccia('lupi_a', dopo('finita')), poi_avanti: false }] : []),
  { fai: 'vai', a: 'valle', quota: 900, velocita: 140, finche: dopo('bombardieri', 1) },
  ...(g.bombe ? [caccia('sally', una(dopo('rotti', 1), dopo('sganciano', 1)))] : []),
  { fai: 'vai', a: 'attesa', quota: 1000, velocita: 140, finche: dopo('dietro_due', 1) },
  caccia('lupi_b', una(dopo('libero_due', 2), dopo('perso_due', 2))),
  { fai: 'vai', a: 'attesa', quota: 1000, velocita: 140, finche: dopo('dietro_tre', 1) },
  ...(g.lascia ? [] : [caccia('lupi_c', una(dopo('libero_tre', 2), dopo('perso_tre', 2))), { fai: 'vai', a: 'valle', quota: 700, velocita: 140, finche: dopo('dalla_montagna', 1) }, caccia('ultimo', una(dopo('via_ultimo', 2), dopo('perso_tre', 2))), caccia('coda', dopo('finita'))]),
  { fai: 'vai', a: 'valle', quota: 1200, velocita: 130 },
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 60, velocita: 140 }, { fai: 'fermo' }] },
    medio: chi({ ogni: 24, danno: 0.5, bombe: true }),
    bravo: chi({ ogni: 8, danno: 0.2, bombe: true }),
    prudente: chi({ dietro: ['lupi_a', 'lupi_b', 'lupi_c', 'ultimo'], danno: 0.3 }),   // non abbatte nessuno: si mette dietro ai caccia e li fa voltare
    lascia_il_terzo: chi({ ogni: 20, danno: 0.5, lascia: true }),
    insegue: chi({ ogni: 120, danno: 0.6, insegue: true }),
    abbattuto: { ...chi({ ogni: 24, danno: 0.9 }), muore: dopo('bombardieri', 20) },
  },
  danni: [{ da: dopo('libero_uno'), finche: dopo('finita'), al_secondo: 1 / 220 }],
  a_segno: { sally: (n, G) => +!G.dietro },
  attesi: {
    fermo: { trasporti: 'fallito' }, medio: { trasporti: 'riuscito' }, bravo: { trasporti: 'riuscito', bombe: 'riuscito', terzo: 'riuscito' },
    prudente: { trasporti: 'riuscito', bombe: 'fallito', terzo: 'riuscito' }, lascia_il_terzo: { trasporti: 'riuscito', terzo: 'fallito' }, insegue: { trasporti: 'fallito' },
  },
  tacciono: { bravo: ['perso_uno', 'perso_due', 'perso_tre', 'due_persi'], fermo: ['libero_uno', 'libero_due', 'terra_uno'] },
};
