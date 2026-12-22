// «Cielo di Chiba»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   nube = entra nella nuvola quando ha i Corsair in coda; sparisce = ci rientra ogni volta che qualcuno lo segue; aiuta = va dal Vecchio quando chiama; testardo = resta fuori e fa a pugni
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const tutte = (...di) => ({ tipo: 'tutte', di });
const non = di => ({ tipo: 'non', di });
const NUBE = [18900, 900, 10700];                    // la nuvola grossa a ovest del campo
const SUL_CAMPO = { fai: 'vai', a: 'hangar_2', quota: 500, velocita: 110 };
const chi = g => ({ ...g, piano: [
  { fai: 'vai', a: NUBE, quota: 850, velocita: 88, finche: dopo('fuori_ora', 1) },
  { fai: 'caccia', gruppi: ['coppia'], velocita: 115, poi_avanti: true, finche: dopo('adesso_si') },
  { ...SUL_CAMPO, quota: 900, finche: dopo('sul_campo', g.lento ? 30 : 12) },
  { fai: 'caccia', gruppi: g.rovescio ? ['corsari_b', 'corsari_a'] : ['corsari_a', 'corsari_b'], velocita: 125, poi_avanti: true, finche: dopo('tregua') },
  { ...SUL_CAMPO, finche: dopo('dalla_spiaggia') },
  { fai: 'caccia', gruppi: g.rovescio ? ['bassi_b', 'bassi_a'] : ['bassi_a', 'bassi_b'], velocita: 125, poi_avanti: true, finche: g.aiuta ? dopo('aiuto', 2) : dopo('vanno_via') },
  ...(g.aiuta ? [{ fai: 'caccia', gruppi: ['cacciatori'], velocita: 125, poi_avanti: true, finche: dopo('vanno_via') }] : []),
  SUL_CAMPO,
] });
const da_a = (innesco, da, a) => tutte(dopo(innesco, da), non(dopo(innesco, a)));

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 60, velocita: 80 }, { fai: 'fermo' }] },
    medio: chi({ ogni: 22, danno: 0.5, nube: 1, aiuta: true }),
    bravo: chi({ ogni: 9, danno: 0.3, nube: 1, aiuta: true }),
    asso: chi({ ogni: 5, danno: 0.1, nube: 1, aiuta: true }),
    egoista: chi({ ogni: 60, danno: 0.4, nube: 1, sparisce: true, rovescio: true }),
    furbo: chi({ ogni: 60, danno: 0.4, nube: 1, aiuta: true, sparisce: true }),
    testardo: chi({ ogni: 22, danno: 0.7 }),
    abbattuto: { ...chi({ ogni: 40, danno: 0.9, nube: 1 }), muore: dopo('sul_campo', 20) },
  },
  danni: [{ da: dopo('dietro'), finche: dopo('sparito'), al_secondo: 1 / 200 }, { da: dopo('sul_campo', 10), finche: dopo('tregua'), al_secondo: 1 / 300 },
    { da: dopo('dalla_spiaggia', 10), finche: dopo('vanno_via'), al_secondo: 1 / 300 }],
  nuvola: [{ chi: 'giocatore', se: da_a('dietro', 9, 25), solo: g => g.nube && !g.sparisce },
    ...[[9, 15], [21, 32]].map(([da, a]) => ({ chi: 'giocatore', se: da_a('dietro', da, a), solo: g => g.sparisce })),
    ...['corsari_a_molla', 'corsari_b_molla', 'bassi_a_molla', 'bassi_b_molla'].map(i => ({ chi: 'giocatore', se: da_a(i, 4, 12), solo: g => g.sparisce }))],
  cadono: [{ se: dopo('aiuto', 44), gruppo: 'capo', da: 'cacciatori', solo: g => g.nube && !g.aiuta }],
  attesi: { medio: { campo: 'riuscito', nuvola: 'riuscito', vecchio: 'riuscito' }, testardo: { nuvola: 'fallito' }, egoista: { vecchio: 'fallito' } },
  tacciono: { medio: ['non_ancora', 'testardo', 'regola', 'niente', 'vecchio_giu', 'si_arrangia'], testardo: ['sparito', 'fuori_ora', 'nel_bianco'] },
};
