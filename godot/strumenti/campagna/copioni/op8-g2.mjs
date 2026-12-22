// «Ultima luce sulla Hiyo»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   ogni = secondi fra un abbattimento e l'altro; lontano = se ne va dalle navi ferme e insegue chi scappa
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 15, velocita: 95 },
  { fai: 'caccia', gruppi: ['picchiatori', 'cani'], velocita: 120, poi_avanti: true, finche: dopo('siluranti', 2) },
  { fai: 'caccia', gruppi: ['siluri_sud', 'cani_bassi'], velocita: 130, poi_avanti: true, finche: dopo('uomini', 2) },
  { fai: 'vai', a: 'soccorso', velocita: 100, finche: dopo('contro_luce') },
  ...(g.lontano ? [{ fai: 'vai', a: 'est', quota: 700, velocita: 120, finche: { tipo: 'tempo', secondi: 899 } }] : []),
  { fai: 'caccia', gruppi: ['luce_uno', 'luce_due'], velocita: 125, poi_avanti: true, finche: dopo('mitragliano', 2) },
  { fai: 'caccia', gruppi: ['mitraglieri', 'luce_uno', 'luce_due'], velocita: 125, poi_avanti: true, finche: dopo('gli_ultimi', 2) },
  { fai: 'caccia', gruppi: ['ultimo_uno', 'ultimo_due', 'cani_ultimi'], velocita: 130 },
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 60, velocita: 95 }, { fai: 'fermo' }] },
    medio: chi({ ogni: 24, danno: 0.5 }),
    bravo: chi({ ogni: 12, danno: 0.3 }),
    asso: chi({ ogni: 8, danno: 0.1 }),
    lontano: chi({ ogni: 30, danno: 0.3, lontano: true }),
    abbattuto: { ...chi({ ogni: 40, danno: 0.9 }), muore: dopo('mitragliano', 12) },
  },
  danni: [{ da: dopo('giu', 15), finche: dopo('taglio'), al_secondo: 1 / 320 }, { da: dopo('mitragliano', 6), al_secondo: 1 / 300 }],
  a_segno: { siluri_nord: n => n },
  attesi: { bravo: { guardia: 'riuscito', settore: 'riuscito', fermi: 'riuscito' }, lontano: { guardia: 'fallito' } },
  solo_vero: ['dietro', 'ponte_pieno', 'giu_luce_uno', 'giu_luce_due', 'giu_ultimo_uno', 'giu_ultimo_due'],
  tacciono: { asso: ['aki_presa', 'michi_presa', 'tutte_e_due'] },
};
