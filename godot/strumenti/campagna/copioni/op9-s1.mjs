// «Il campo di Tacloban»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   ascolta = va dove la torre dice «fuoco»; chi non ascolta gira sopra la pista e li trova tardi, o mai
//   da_solo = il Due non abbatte nessuno; tardi = trova i Val solo dopo lo sgancio; ogni = secondi fra uno fermato e l'altro
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const SUL_CAMPO = { fai: 'vai', a: 'fila_2', quota: 500, velocita: 125 };
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', velocita: 125, finche: dopo('mia_figlia', 6) },
  { fai: 'caccia', gruppi: ['raso'], velocita: 130, poi_avanti: true, finche: dopo('due_posti') },
  { ...SUL_CAMPO, finche: dopo('due_posti', g.tardi ? 75 : 8) },
  { fai: 'caccia', gruppi: ['val_a', 'val_b'], velocita: 130, poi_avanti: true, finche: dopo('terzi') },
  ...(g.lascia_la_torre ? [{ ...SUL_CAMPO, finche: dopo('torre_giu', 46) }] : [{ ...SUL_CAMPO, finche: dopo('terzi', 6) }]),
  { fai: 'caccia', gruppi: ['torre_a', 'torre_b', 'raso', 'val_a', 'val_b'], velocita: 130, poi_avanti: true, finche: dopo('finito') },
  SUL_CAMPO,
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 60, velocita: 118 }, { fai: 'fermo' }] },
    se_ne_va: { danno: 0, piano: [{ fai: 'vai', a: [-8000, -25000], quota: 900, velocita: 130 }, { fai: 'fermo' }] },
    medio: chi({ ogni: 18, danno: 0.3 }),
    bravo: chi({ ogni: 10, danno: 0.1 }),
    asso: chi({ ogni: 5, danno: 0 }),
    tardi: chi({ ogni: 12, danno: 0.3, tardi: true, lascia_la_torre: true }),
    lascia_la_torre: chi({ ogni: 14, danno: 0.3, lascia_la_torre: true }),
    senza_il_due: chi({ ogni: 16, danno: 0.3, da_solo: true }),
    abbattuto: { ...chi({ ogni: 30, danno: 0.9 }), muore: dopo('due_posti', 20) },
  },
  cadono: [
    { se: dopo('uno_a_testa', 40), gruppo: 'val_b', da: 'due', solo: g => !g.da_solo },
    { se: dopo('l_altro', 45), gruppo: 'torre_b', da: 'due', solo: g => !g.da_solo },
  ],
  solo_vero: ['primi_fuochino', 'due_acqua', 'fumo_fuochino', 'fumo_fuoco', 'davanti_al_fuoco'],
  attesi: { medio: { pista: 'riuscito' }, bravo: { pista: 'riuscito' }, asso: { pista: 'riuscito' }, tardi: { torre: 'fallito' } },
};
