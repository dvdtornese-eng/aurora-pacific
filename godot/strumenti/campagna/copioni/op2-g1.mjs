// «Ultima pattuglia sulla Shoho»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   ogni = secondi fra un abbattimento e l'altro; siluranti = scende da loro; raduna = va dagli ultimi tre e batte le ali; resta = dopo l'ordine continua a girare sulla nave
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const VIA = { fai: 'vai', a: 'deboyne', quota: 1200, velocita: 118 };
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 15, velocita: 92 },
  { fai: 'caccia', gruppi: ['vs2'], velocita: 125, poi_avanti: true, finche: dopo('si_decolla', 2) },
  { fai: 'vai', a: [-900, 1500, -3200], velocita: 125, finche: dopo('siluranti', 4) },
  ...(g.siluranti ? [{ fai: 'caccia', gruppi: ['siluria', 'silurib'], velocita: 125, poi_avanti: true, finche: dopo('ordine') }] : []),
  { fai: 'vai', a: 'shoho', quota: 700, velocita: 105, finche: dopo('girano_ancora', 1) },
  ...(g.raduna ? [{ fai: 'vai', a: 'tardi', velocita: 125, entro_m: 300, finche: dopo('le_ali', g.raduna === 'tardi' ? 40 : 3) }, { fai: 'vai', a: 'tardi', velocita: 125, entro_m: 300 }, { fai: 'ali', volte: 2, velocita: 90 }] : []),
  ...(g.resta ? [{ fai: 'fermo' }] : []),
  VIA,
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', velocita: 92 }] },
    scarso: chi({ ogni: 26, danno: 0.7 }),
    medio: chi({ ogni: 17, danno: 0.5, siluranti: true }),
    bravo: chi({ ogni: 11, danno: 0.3, siluranti: true, raduna: true }),
    lento: chi({ ogni: 20, danno: 0.4, siluranti: true, raduna: 'tardi' }),
    testardo: chi({ ogni: 15, danno: 0.3, siluranti: true, resta: true }),
    sprecone: chi({ danno: 0.4 }),                                       // non abbatte nessuno: il ponte brucia
    abbattuto: { ...chi({ ogni: 17, danno: 0.9, siluranti: true }), muore: dopo('siluranti', 25) },
  },
  danni: [
    { da: dopo('dal_basso'), finche: dopo('si_decolla'), al_secondo: 1 / 200 },
    { da: dopo('ordine', 5), finche: dopo('fuori'), al_secondo: 1 / 130 },
  ],
  cadono: [
    { se: dopo('dal_basso', 40), gruppo: 'vs2', da: 'capo' },
    { se: dopo('mi_seguono', 34), gruppo: 'tardi', da: 'wildcat', solo: g => g.raduna === 'tardi', quanti: 1 },
  ],
  attesi: {
    fermo: { ponte: 'fallito' }, scarso: { siluri: 'fallito', raduno: 'fallito' }, bravo: { siluri: 'riuscito', raduno: 'riuscito' }, testardo: { ponte: 'fallito' }, sprecone: { ponte: 'fallito' },
  },
  tacciono: { bravo: ['caduto_uno', 'non_mi_ha_visto', 'nessuno_dietro', 'lanciati', 'bruciano', 'troppo_tardi'], medio: ['dietro_di_me', 'bruciano'], sprecone: ['si_decolla'] },
  risposte: { fuori: ['dietro_di_me', 'nessuno_dietro'] },
  mancano: ['comandante', 'vs2', 'bomba2', 'yorktown'],                      // i colpi degli altri li mette a segno la storia
};
