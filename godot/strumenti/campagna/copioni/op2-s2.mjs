// «L'occhio sopra la flotta»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   guarda = si mette accanto al primo contatto; ogni = secondi per abbattere l'idrovolante (niente = non ci prova); tardi = secondi persi prima di andarci; gira, largo = va dalla parte sbagliata verso il primo e verso il secondo contatto
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const una = (...di) => ({ tipo: 'una', di });
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 14, velocita: 95 },
  ...(g.gira ? [{ fai: 'vai', a: [-5000, 600, -6000], quota: 600, velocita: 110, finche: dopo('lo_vedo', 1) }] : []),
  ...(g.guarda ? [{ fai: 'vai', a: 'amico', quota: 430, velocita: 125, finche: una(dopo('riconosciuto', 1), dopo('sparo_io')) }] : [{ fai: 'dritto', velocita: 95, finche: dopo('sparo_io', 1) }]),
  { fai: 'vai', a: 'navi', quota: 600, velocita: 90, finche: dopo('un_altro', g.tardi ?? 1) },
  ...(g.largo ? [{ fai: 'vai', a: [3000, 600, -9000], quota: 600, velocita: 120, finche: dopo('un_altro', 40) }] : []),
  { fai: 'vai', a: 'idro', quota: 600, velocita: 130, finche: dopo('conta', 1) },
  ...(g.ogni ? [{ fai: 'caccia', gruppi: ['idro'], velocita: 130, finche: dopo('giu', 1) }] : []),
  { fai: 'vai', a: 'navi', quota: 700, velocita: 110 },
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 40, velocita: 95 }, { fai: 'fermo' }] },
    scarso: chi({ danno: 0.8, ogni: 45, tardi: 46, gira: true }),
    medio: chi({ danno: 0.5, guarda: true, ogni: 32, tardi: 25 }),
    bravo: chi({ danno: 0.3, guarda: true, ogni: 18 }),
    spettatore: chi({ danno: 0.4, guarda: true, largo: true }),
    abbattuto: { ...chi({ danno: 0.9, guarda: true, ogni: 60 }), muore: dopo('conta', 12) },
  },
  danni: [{ da: dopo('conta', 4), finche: dopo('giu'), al_secondo: 1 / 110 }],
  attesi: { scarso: { amico: 'fallito', idro: 'riuscito' }, medio: { amico: 'riuscito' }, bravo: { amico: 'riuscito' }, spettatore: { idro: 'fallito' } },
  tacciono: { bravo: ['sparo_io', 'era_nostro', 'cessa', 'trasmette', 'perso'], scarso: ['riconosciuto', 'saluta'], fermo: ['riconosciuto', 'quattro_motori'] },
  solo_vero: ['cessa', 'fuoco', 'due_aiuta', 'nuvola', 'radar'],              // chi spara per sbaglio a un amico, e i motori che bruciano uno per volta, le nuvole: a secco non succede
};
