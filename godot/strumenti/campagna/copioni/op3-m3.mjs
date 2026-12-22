// «Dieci e ventidue»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   prima, seconda = la bomba grossa e le due piccole vanno a segno; aiuta = si stringe ai compagni; ogni = secondi fra un abbattimento e l'altro; su = sbaglia portaerei; sbanda = scappa dalla parte sbagliata, solitario = e ci resta
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const scendi = (g, cosa) => [
  { fai: 'dritto', secondi: 15, velocita: 82 },
  { fai: 'dritto', velocita: 82, finche: dopo('giu', 3) },
  { fai: 'picchia', su: g.su ?? 'kaga', sgancio_m: 640, velocita: 82, cosa: 'bomba', ...cosa },
  { fai: 'dritto', secondi: 5, quota: 50, velocita: 115 },
];
const riprova = colpi => [
  { fai: 'vai', a: [-3500, 1500, 1500], velocita: 85, entro_m: 300 },
  { fai: 'picchia', su: 'kaga', quota: 1500, sgancio_m: 500, velocita: 85, cosa: 'bomba', quante: 2, a_segno: colpi },
  { fai: 'dritto', secondi: 5, quota: 50, velocita: 115 },
];
const esci = g => [
  ...(g.sbanda ? [{ fai: 'vai', a: g.sbanda, quota: 60, velocita: 110, finche: g.solitario ? dopo('mollano') : dopo('uscita', 14) }] : []),
  ...(g.aiuta ? [{ fai: 'vai', a: 'varco', quota: 40, velocita: 108, finche: dopo('ritrovo', 1) }, { fai: 'vai', a: 'compagni', velocita: 112, finche: { tipo: 'una', di: [dopo('fuoco_incrociato'), dopo('mollano')] } }] : [{ fai: 'vai', a: 'varco', quota: 40, velocita: 112, entro_m: 500 }]),
  { fai: 'vai', a: 'casa', quota: 200, velocita: 108, finche: dopo('due_davanti') },
  ...(g.ogni ? [{ fai: 'caccia', gruppi: ['zero_fronte'], poi_avanti: true }] : []),
  { fai: 'vai', a: 'casa', quota: 200, velocita: 108 },
];
const chi = g => ({ ...g, piano: [...scendi(g, { a_segno: g.prima ? 1 : 0 }), ...(g.prima ? [] : riprova(g.seconda ? 1 : 0)), ...esci(g)] });

export default {
  giocatori: {
    fermo: { danno: 0.3, piano: [{ fai: 'dritto', velocita: 82 }] },
    scarso: chi({ danno: 0.8, seconda: true }),
    medio: chi({ danno: 0.75, prima: true, aiuta: true, ogni: 60 }),
    bravo: chi({ danno: 0.4, prima: true, aiuta: true, ogni: 14 }),
    asso: chi({ danno: 0.2, prima: true, aiuta: true, ogni: 6 }),
    distratto: chi({ danno: 0.6, prima: true, su: 'akagi', sbanda: [-9000, 60, -2500] }),
    solitario: chi({ danno: 0.5, prima: true, sbanda: [-9000, 60, 12000], solitario: true }),
    sprecone: chi({ danno: 0.6 }),
    indeciso: { danno: 0.2, piano: [...scendi({}, { a_segno: 0 }), { fai: 'vai', a: [-6000, 1200, 6000], velocita: 85, entro_m: 200 }, { fai: 'fermo' }] },
    lento: { danno: 0.5, piano: [...scendi({}, { quante: 0 }), { fai: 'vai', a: [-6000, 800, 6000], velocita: 85, entro_m: 200 }, { fai: 'fermo' }] },
    abbattuto: { ...chi({ danno: 0.9, prima: true }), muore: dopo('zeri', 12) },
  },
  danni: [
    { da: dopo('prima_bomba'), finche: { tipo: 'distanza', a: 'giocatore', b: 'kaga', sopra_m: 5500 }, al_secondo: 1 / 110 },
    { da: dopo('zeri', 4), finche: { tipo: 'attivi', gruppo: 'zero_coda', al_massimo: 0 }, al_secondo: 1 / 150 },
  ],
  mancano: ['capo', 'testa', 'compagni', 'coda', 'bomba6', 'yorktown'],   // i colpi degli altri li mette a segno la storia
};
