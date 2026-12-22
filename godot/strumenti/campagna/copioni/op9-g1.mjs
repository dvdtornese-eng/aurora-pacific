// «Venti Zero per l'esca»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   spara = tira al ricognitore invece di inseguirlo e basta; lascia = non gli va nemmeno vicino; luzon = alla fine va a ovest, se no resta
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const SULLA_NAVE = { fai: 'vai', a: 'zuikaku', quota: 700, velocita: 115 };
const chi = g => ({ ...g, dietro: ['ricognitore'], piano: [
  { fai: 'dritto', velocita: 95, finche: dopo('male') },
  g.lascia ? { ...SULLA_NAVE, finche: dopo('tutti') }
    : { fai: 'caccia', gruppi: ['ricognitore'], velocita: 115, poi_avanti: true, non_spara: !g.spara, finche: dopo('se_ne_va') },
  { ...SULLA_NAVE, finche: dopo('da_sud') },
  { fai: 'caccia', gruppi: ['sud', 'ovest'], velocita: 125, poi_avanti: true, finche: dopo('silenzio') },
  { ...SULLA_NAVE, finche: dopo('visti') },
  { fai: 'caccia', gruppi: ['sole', 'prua'], velocita: 125, poi_avanti: true, finche: dopo('benzina') },
  { ...SULLA_NAVE, finche: dopo('nessun_ponte') },
  g.luzon ? { fai: 'vai', a: 'luzon', quota: 1200, velocita: 120 } : SULLA_NAVE,
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 60, velocita: 92 }, { fai: 'fermo' }] },
    se_ne_va: { danno: 0, piano: [{ fai: 'vai', a: [0, -16000], quota: 1500, velocita: 110 }, { fai: 'fermo' }] },
    medio: chi({ ogni: 17, danno: 0.4 }),
    bravo: chi({ ogni: 9, danno: 0.2, luzon: true }),
    asso: chi({ ogni: 7, danno: 0, luzon: true }),
    gli_spara: chi({ ogni: 14, danno: 0.3, spara: true }),
    lo_lascia_stare: chi({ ogni: 14, danno: 0.3, lascia: true }),
    abbattuto: { ...chi({ ogni: 30, danno: 0.9 }), muore: dopo('da_ovest', 20) },
  },
  feriti: [{ se: dopo('addosso', 3), gruppo: 'ricognitore', salute: 0.5, solo: g => g.spara }],
  a_segno: { ovest: n => n, sole: n => n > 1 ? 1 : 0, prua: n => n },   // come nel motore: il primo gruppo trova la poppa, chi arriva dopo da un altro lato il fianco
  solo_vero: ['a_poppa', 'gia_detto', 'era_bene', 'dietro_di_te'],
  attesi: { medio: { esca: 'riuscito' }, bravo: { esca: 'riuscito', male: 'riuscito' }, asso: { esca: 'riuscito' }, lo_lascia_stare: { male: 'fallito' }, gli_spara: { male: 'fallito' }, fermo: { esca: 'fallito' } },
};
