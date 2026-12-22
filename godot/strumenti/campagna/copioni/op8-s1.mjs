// «Catapultati su Saipan»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   copre = quali ondate disturba in tempo (a: i tre di prua, b: i due da sinistra); jill = quanti aerosiluranti abbatte;
//   attesa = secondi fermo sulla catapulta prima di dare motore; giro = secondi persi prima di scendere sulla pista; mai = non scende;
//   finisce = non torna sulla nave finché c'è uno Zero in volo
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const AL_LARGO = { fai: 'vai', a: [18000, 500, 5500], quota: 500, velocita: 110 };
const NAVI = { fai: 'vai', a: 'manila_bay', quota: 400, velocita: 110 };
const COSTA = { fai: 'vai', a: [-9000, 400, 1200], quota: 400, velocita: 105 };
const chi = g => ({ ...g, piano: [
  { fai: 'fermo', finche: dopo('tocca_a_te', g.attesa ?? 2) },
  { fai: 'decolla', basso: 8 },
  { fai: 'caccia', gruppi: ['primi'], velocita: 100, finche: dopo('di_prua', 1) },
  ...(g.copre.includes('a') ? [{ fai: 'caccia', gruppi: ['muso'], velocita: 130, finche: dopo('liberi_a', 2) }] : [{ ...AL_LARGO, finche: dopo('presa_a', 1) }]),
  ...(g.finisce ? [{ fai: 'caccia', gruppi: ['muso', 'primi'], velocita: 130, finche: dopo('da_sinistra', 1) }] : [{ ...NAVI, finche: dopo('da_sinistra', 1) }]),
  ...(g.copre.includes('b') ? [{ fai: 'caccia', gruppi: ['sinistra'], velocita: 130, finche: dopo('liberi_b', 2) }] : [{ ...AL_LARGO, finche: dopo('presa_b', 1) }]),
  ...(g.finisce ? [{ fai: 'caccia', gruppi: ['sinistra', 'muso'], velocita: 130, finche: dopo('isola') }] : [{ ...NAVI, finche: dopo('isola') }]),
  ...(g.jill ? [{ fai: 'caccia', gruppi: ['jill'], velocita: 130, finche: dopo('finita_j') }] : [{ ...COSTA, finche: dopo('finita_j') }]),
  ...(g.giro ? [{ ...COSTA, finche: dopo('pista_libera', g.giro) }] : []),
  ...(g.mai ? [COSTA] : [{ fai: 'vai', a: [-3600, 300, 1450], quota: 300, velocita: 100, entro_m: 300 }, { fai: 'atterra', su: 'aslito', velocita: 60 }, { fai: 'fermo' }]),
] });

export default {
  giocatori: {
    fermo: { danno: 0.1, piano: [{ fai: 'fermo', finche: dopo('tocca_a_te', 12) }, { fai: 'decolla', basso: 8 }, { fai: 'dritto', secondi: 600, quota: 200, velocita: 90 }] },
    seduto: { danno: 0, piano: [{ fai: 'fermo' }] },   // non dà mai motore: resta sulla catapulta
    scarso: chi({ ogni: 45, danno: 0.6, copre: ['a'], attesa: 9 }),
    medio: chi({ ogni: 22, danno: 0.4, copre: ['a', 'b'], jill: 2, attesa: 4 }),
    bravo: chi({ finisce: true, ogni: 6, danno: 0.2, copre: ['a', 'b'], jill: 2 }),
    in_ritardo: chi({ ogni: 20, danno: 0.4, copre: ['b'], jill: 1, giro: 40 }),
    distratto: chi({ ogni: 60, danno: 0.5, copre: [], attesa: 20 }),
    indeciso: chi({ ogni: 30, danno: 0.3, copre: ['a', 'b'], mai: true, attesa: 12 }),
    abbattuto: { ...chi({ ogni: 40, danno: 0.9, copre: ['a'] }), muore: dopo('da_sinistra', 6) },
  },
  danni: [{ da: dopo('lanciato'), finche: dopo('radar'), al_secondo: 1 / 300 }],
  solo_vero: ['sentiero_alto', 'sentiero_basso', 'sentiero_destra', 'sentiero_sinistra', 'sentiero_veloce', 'sentiero_buono'],
  attesi: { seduto: { isola: 'fallito' }, fermo: { isola: 'fallito', nave: 'fallito' }, scarso: { isola: 'riuscito' }, medio: { nave: 'riuscito', isola: 'riuscito', jill: 'riuscito' }, bravo: { isola: 'riuscito', jill: 'riuscito' }, in_ritardo: { isola: 'riuscito' }, distratto: { isola: 'fallito' }, indeciso: { isola: 'fallito' } },
};
