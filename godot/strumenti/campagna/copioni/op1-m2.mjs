// «Wake non si arrende»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   prima, seconda = la bomba va a segno; raffiche = passate con le mitragliatrici sul trasporto; siluri = passate sull'incrociatore; ogni = secondi fra una passata e l'altra
//   curioso = la prima bomba la dà al cacciatorpediniere; corre = torna a casa troppo in fretta e perde il Due; gira = non lo porta da nessuna parte
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const bomba = (su, a_segno) => ({ fai: 'sgancia', su, quota: 320, velocita: 125, entro_m: 420, cosa: 'bomba', a_segno });
const lontano = { fai: 'dritto', secondi: 9, quota: 500, velocita: 120 };
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 15, quota: 3500, velocita: 105 },
  ...(g.curioso ? [bomba('kisaragi', 1)] : [bomba('trasporto', g.prima ? 1 : 0)]),
  ...(g.prima ? [] : [lontano, bomba('trasporto', g.seconda ? 1 : 0)]),
  ...(g.raffiche ? [lontano, { fai: 'mitraglia', su: 'trasporto', passate: g.raffiche, velocita: 125 }] : []),
  ...(g.siluri ? [{ fai: 'mitraglia', su: 'tenryu', passate: g.siluri, velocita: 125 }] : []),
  { fai: 'vai', a: 'kisaragi', quota: 350, velocita: 125, finche: dopo('scoppia') },
  { fai: 'vai', a: 'attesa', quota: 300, velocita: 100, finche: dopo('stagli_davanti', 2) },
  ...(g.gira ? [{ fai: 'vai', a: 'attesa', quota: 300, velocita: 60, finche: dopo('due_salta') }] : []),
  { fai: 'vai', a: 'spiaggia', quota: 120, velocita: g.corre ? 160 : 100 },
  { fai: 'fermo' },
] });

export default {
  giocatori: {
    fermo: { danno: 0.2, piano: [{ fai: 'dritto', secondi: 90, quota: 1500, velocita: 100 }, { fai: 'fermo' }] },
    scarso: chi({ danno: 0.8, raffiche: 4, ogni: 19 }),
    medio: chi({ danno: 0.6, seconda: true }),
    bravo: chi({ danno: 0.4, prima: true, siluri: 3, ogni: 16 }),
    asso: chi({ danno: 0.2, prima: true, siluri: 3, ogni: 10 }),
    curioso: chi({ danno: 0.5, curioso: true, seconda: true }),
    frettoloso: chi({ danno: 0.4, prima: true, corre: true }),
    perso: chi({ danno: 0.4, prima: true, siluri: 4, ogni: 22, gira: true }),
    sprecone: { danno: 0.6, piano: [{ fai: 'dritto', secondi: 15, quota: 3500, velocita: 105 }, bomba('trasporto', 0), lontano, bomba('trasporto', 0), { fai: 'vai', a: 'attesa', quota: 900, velocita: 100 }, { fai: 'fermo' }] },
    abbattuto: { ...chi({ danno: 0.9 }), muore: dopo('due_colpisce', 10) },
  },
  danni: [
    { da: { tipo: 'tutte', di: [dopo('fuoco'), { tipo: 'distanza', a: 'giocatore', b: 'tenryu', sotto_m: 2200 }] }, finche: dopo('siluri_andati'), al_secondo: 1 / 90 },
    { da: { tipo: 'tutte', di: [dopo('fuoco'), { tipo: 'distanza', a: 'giocatore', b: 'trasporto', sotto_m: 1500 }] }, al_secondo: 1 / 240 },
  ],
  risposte: { chi_sgancia: ['nessuno', 'bruciava_dentro'] },
  mancano: ['capo', 'due', 'tre'],   // i colpi degli altri li mette a segno la storia
};
