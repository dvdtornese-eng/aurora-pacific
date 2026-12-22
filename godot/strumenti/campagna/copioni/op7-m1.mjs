// «Ombre nel tramonto»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   ogni = secondi fra un abbattimento e l'altro; scende = se va a cercarli in basso; insiste = se dopo la prima ondata va anche sulle altre;
//   presto = se scende appena sente l'Avenger, senza aspettare il capo; buio = se ferma quelli che arrivano da est
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const chi = g => ({ scende: true, insiste: true, buio: true, ...g, piano: [
  { fai: 'dritto', secondi: g.presto ? 20 : 29, velocita: 115 },
  ...(g.scende === false ? [{ fai: 'dritto', secondi: 12, velocita: 115 }, { fai: 'vai', a: 'linea', quota: 1500, velocita: 115, finche: dopo('in_ritardo') }]
    : [{ fai: 'vai', a: 'linea', quota: 90, velocita: 130, finche: dopo('visti') }]),
  { fai: 'caccia', gruppi: ['linea'], velocita: 140, poi_avanti: true, finche: dopo('giro_torna', 3) },
  ...(g.insiste === false ? [{ fai: 'fermo' }] : [
    { fai: 'caccia', gruppi: ['giro'], velocita: 140, poi_avanti: true, finche: dopo('dal_buio', g.buio === false ? 200 : g.presto ? 1 : 8) },
    { fai: 'vai', a: 'davanti', quota: 90, velocita: 140, finche: dopo('dal_buio', g.presto ? 2 : 12) },
    { fai: 'caccia', gruppi: ['davanti'], velocita: 140 },
  ]),
] });
const terzi = n => Math.floor(n / 3);

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 60, velocita: 115 }, { fai: 'fermo' }] },
    scarso: chi({ ogni: 32, danno: 1.2, scende: false }),
    medio: chi({ ogni: 22, danno: 0.5 }),
    bravo: chi({ ogni: 12, danno: 0.3, presto: true }),
    asso: chi({ ogni: 5, danno: 0.1, presto: true }),
    solo_i_primi: chi({ ogni: 25, danno: 0.4, insiste: false }),
    al_buio: chi({ ogni: 16, danno: 0.4, buio: false }),
    abbattuto: { ...chi({ ogni: 40, danno: 0.9 }), muore: dopo('a_tiro', 6) },
  },
  danni: [{ da: dopo('primo'), finche: dopo('vinta'), al_secondo: 1 / 500 }],
  cadono: [
    { se: dopo('visti', 60), gruppo: 'linea', da: 'altri' },
    { se: dopo('siluri_b', 2), gruppo: 'giro', da: 'independence' },
    { se: dopo('sul_rosso', 7), gruppo: 'davanti', da: 'altri', solo: g => g.presto },
  ],
// misurato nel motore vero: chi arriva sul fianco della nave non sbaglia quasi mai; se il pilota dà l'allarme in tempo, la nave ne schiva metà
  a_segno: { linea: terzi, giro: (n, G) => G.scende === false || !G.danno ? n : Math.ceil(n / 2), davanti: n => n },
  attesi: {
    scarso: { trova: 'fallito' }, medio: { trova: 'riuscito' }, bravo: { trova: 'riuscito', buio: 'riuscito' }, asso: { trova: 'riuscito' },
    solo_i_primi: { nave: 'fallito', trova: 'riuscito' }, al_buio: { buio: 'fallito' },
  },
  tacciono: { bravo: ['troppo_alto', 'in_ritardo', 'colpita', 'colpita_bh', 'ponte_no'], scarso: ['visti'], fermo: ['visti', 'primo', 'sul_rosso'] },
  risposte: { ho_un_ponte: ['ponte_si', 'ponte_no'] },
};
