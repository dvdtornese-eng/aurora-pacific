// «Le piste di Kanoya»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   giro = in che ordine prende le file nascoste, e quindi da che lato entra; chi è testardo torna sempre dallo stesso lato
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const FUORI = { nord: [-800, -3600], est: [2700, -140], sud: [-255, 2900], ovest: [-4000, 350] };
const chi = g => {
  const passata = su => [{ fai: 'vai', a: FUORI[g.da ?? su], quota: 300, velocita: 135 }, { fai: 'mitraglia', su, passate: 1, quota: 120, velocita: 135 }, { fai: 'dritto', quota: 200, secondi: g.fuori ?? 6, velocita: 135 }];
  const giro = g.giro ?? ['ovest', 'sud', 'est', 'nord'];
  return { ...g, piano: [
    { fai: 'mitraglia', su: 'finti_3', passate: 1, quota: 120, velocita: 128 },
    { fai: 'vai', a: FUORI.ovest, quota: 400, velocita: 130, finche: dopo('alberi') },
    ...giro.slice(0, 2).flatMap(passata),
    { fai: 'caccia', gruppi: ['decolla'], velocita: 130, poi_avanti: true, finche: dopo('scendiamo') },
    ...giro.slice(2).flatMap(passata),
    { fai: 'vai', a: 'mare', quota: 600, velocita: 135 }, { fai: 'fermo' },
  ] };
};

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 200, velocita: 122 }, { fai: 'fermo' }] },
    medio: chi({ ogni: 24, danno: 0.5 }),
    bravo: chi({ ogni: 10, danno: 0.3, giro: ['nord', 'ovest', 'sud', 'est'] }),
    asso: chi({ ogni: 6, danno: 0.1, fuori: 3 }),
    testardo: chi({ ogni: 20, danno: 0.8, da: 'est' }), testardo_n: chi({ ogni: 20, danno: 0.8, da: 'nord' }),
    testardo_s: chi({ ogni: 20, danno: 0.8, da: 'sud' }), testardo_o: chi({ ogni: 20, danno: 0.8, da: 'ovest' }),
    solo_finti: { danno: 0.6, ogni: 15, piano: [{ fai: 'mitraglia', su: 'finti_3', passate: 9, quota: 120, velocita: 128 }, { fai: 'fermo' }] },
    abbattuto: { ...chi({ ogni: 40, danno: 0.9 }), muore: dopo('ruote', 25) },
  },
  danni: [{ da: dopo('svegli'), finche: dopo('basta', 10), al_secondo: 1 / 300 }],
  cadono: [{ se: dopo('scendiamo', 25), gruppo: 'decolla', da: 'coppia', quanti: 2 }],
  attesi: { medio: { campo: 'riuscito' }, bravo: { campo: 'riuscito', decolla: 'riuscito' }, asso: { campo: 'riuscito' }, solo_finti: { campo: 'fallito' } },
};
