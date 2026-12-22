// «Cielo sopra Luzon»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   va = da che parte va ('nord' gli hangar, 'sud' i parcheggi); poi = se dopo il primo gruppo prova anche con l'altro
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const SUL_CAMPO = { fai: 'vai', a: 'hangar_1', quota: 1200, velocita: 110 };
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', velocita: 85, quota: 2400, finche: dopo('dal_sole') },
  { ...SUL_CAMPO, quota: 2600, finche: dopo('due_gruppi', g.lento ? 40 : 4) },
  ...(g.va ? [{ fai: 'caccia', gruppi: g.poi ? [g.va, g.va === 'nord' ? 'sud' : 'nord'] : [g.va], velocita: 125, poi_avanti: true, finche: dopo('fumo') }] : []),
  { ...SUL_CAMPO, finche: dopo('finire') },
  ...(g.bassi === false ? [] : [{ fai: 'caccia', gruppi: ['bassi', 'altri_bassi'], velocita: 125, poi_avanti: true, finche: dopo('andate') }]),
  SUL_CAMPO,
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 60, velocita: 75 }, { fai: 'fermo' }] },
    medio: chi({ ogni: 24, danno: 0.5, va: 'nord' }),
    bravo: chi({ ogni: 9, danno: 0.3, va: 'sud', poi: true }),
    ragazzi: chi({ ogni: 24, danno: 0.5, va: 'sud' }),
    asso: chi({ ogni: 5, danno: 0.1, va: 'nord', poi: true }),
    indeciso: chi({ ogni: 24, danno: 0.6, va: 'sud', lento: true, bassi: false }),
    abbattuto: { ...chi({ ogni: 40, danno: 0.9, va: 'nord' }), muore: dopo('non_bastiamo', 30) },
  },
  danni: [{ da: dopo('dal_sole'), finche: dopo('due_gruppi', 10), al_secondo: 1 / 300 }, { da: dopo('finire'), finche: dopo('andate'), al_secondo: 1 / 300 }],
  cadono: [{ se: dopo('li_tengo', 60), gruppo: 'testa', da: 'due', solo: g => g.va && !g.lento },
    { se: dopo('li_tengo', 60), gruppo: 'due', da: 'testa', solo: g => g.lento }],
  attesi: { medio: { campo: 'riuscito', bassi: 'riuscito' }, ragazzi: { campo: 'riuscito' }, bravo: { campo: 'riuscito', bassi: 'riuscito' } },
};
