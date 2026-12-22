// «Operazione I»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   ogni = secondi fra un abbattimento e l'altro; dietro = a chi si mette in coda (chi viene seguito molla i bombardieri)
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const una = (...di) => ({ tipo: 'una', di });
const COI_NOSTRI = { fai: 'vai', a: 'sette' };
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 13, velocita: 84 },
  { ...COI_NOSTRI, quota: 3450, velocita: 84, finche: dopo('wildcat', 1) },
  { fai: 'caccia', gruppi: ['primi'], velocita: 125, poi_avanti: true, finche: dopo('due_sopra', 1) },
  { fai: 'caccia', gruppi: ['tuffo'], velocita: 130, poi_avanti: true, finche: dopo('si_tuffano', 2) },
  { ...COI_NOSTRI, quota: 300, velocita: 150, finche: dopo('uno_solo', 1) },
  { fai: 'caccia', gruppi: ['asso'], velocita: g.arriva_tardi ? 98 : 125, non_spara: g.arriva_tardi, poi_avanti: true, finche: dopo('altri_tre') },
  { ...COI_NOSTRI, quota: 110, velocita: 125, finche: dopo(g.arriva_tardi ? 'soli' : 'altri_tre', 1) },
  { fai: 'caccia', gruppi: ['ultimi'], velocita: 170, poi_avanti: true, finche: dopo('soli') },
  { ...COI_NOSTRI, quota: 110, velocita: 100, entro_m: 200 },
  { ...COI_NOSTRI, quota: 110, velocita: 82 },
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 60, velocita: 84 }, { fai: 'fermo' }] },
    // ferma i primi, poi arriva tardi su chi attacca da solo
    scarso: chi({ arriva_tardi: true, ogni: 60, danno: 0.8, dietro: ['primi'] }),
    medio: chi({ arriva_tardi: true, ogni: 40, danno: 0.5, dietro: ['primi', 'asso'] }),
    bravo: chi({ ogni: 14, danno: 0.3, dietro: ['primi', 'tuffo', 'asso', 'ultimi'] }),
    abbattuto: { ...chi({ ogni: 60, danno: 0.9, dietro: ['primi'] }), muore: dopo('uno_solo', 20) },
  },
  danni: [
    { da: dopo('wildcat', 6), finche: dopo('bassi'), al_secondo: 1 / 260 },
    { da: dopo('uno_solo', 6), finche: dopo('soli'), al_secondo: 1 / 260 },
  ],
  feriti: [{ se: dopo('molla_asso', 13), gruppo: 'asso', salute: 0.4 }],
  cadono: [],
  mancano: ['comandante', 'prima', 'seconda', 'terza', 'sette'],
  a_segno: {},
  attesi: { fermo: { scorta: 'fallito' }, medio: { scorta: 'riuscito', giu: 'riuscito' }, bravo: { scorta: 'riuscito', sette: 'riuscito' }, scarso: { scorta: 'fallito' } },
  tacciono: { bravo: ['passati', 'preso_tuffo', 'perso_uno', 'perso_prima', 'perso_sette', 'persi'] },
  solo_vero: ['dove_siete'],   // a secco nessuno resta indietro dopo il duello con l'asso
  risposte: {},
};
