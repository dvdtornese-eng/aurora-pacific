// «I bimotori sulla Lexington»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   ogni = secondi fra un abbattimento e l'altro; torna = quando lascia il capo e corre dall'altra parte (se manca, insegue chi scappa);
//   dietro = i gruppi a cui si mette in coda; ferisce = tira anche al capofila prima che tocchi a lui; ultimo = se lo ferma
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 15, velocita: 105 },
  { fai: 'caccia', gruppi: ['bettya'], velocita: 115, poi_avanti: true, finche: g.torna },
  { fai: 'vai', a: 'capo', velocita: 115, finche: g.torna ?? { tipo: 'tempo', secondi: 899 } },
  { fai: 'caccia', gruppi: ['bettyb'], velocita: 140, poi_avanti: true, finche: dopo('gira') },
  { fai: 'vai', a: 'capofila', velocita: 125, finche: dopo('gira', 2) },
  ...(g.ultimo === false ? [{ fai: 'fermo' }] : [{ fai: 'caccia', gruppi: ['capofila'], velocita: 135 }]),
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 60, velocita: 105 }, { fai: 'fermo' }] },
    scarso: chi({ ogni: 60, danno: 0.8, torna: dopo('resta', 3), dietro: ['bettya', 'bettyb'] }),
    medio: chi({ ogni: 30, danno: 0.5, torna: dopo('chi_torna', 3) }),
    bravo: chi({ ogni: 13, danno: 0.3, torna: dopo('nuova', 4), ferisce: true }),
    asso: chi({ ogni: 8, danno: 0.1, torna: dopo('nuova', 3) }),
    ala_fedele: chi({ ogni: 30, danno: 0.4 }),
    in_ritardo: chi({ ogni: 22, danno: 0.4, torna: dopo('nessuno', 2) }),
    a_un_passo: chi({ ogni: 16, danno: 0.4, torna: dopo('nuova', 4), ultimo: false }),
    abbattuto: { ...chi({ ogni: 40, danno: 0.9, dietro: ['bettya'] }), muore: dopo('coda_ancora', 8) },
  },
  danni: [
    { da: dopo('coda'), finche: dopo('gira'), al_secondo: 1 / 400 },
    { da: dopo('giu'), finche: dopo('nuova'), al_secondo: 1 / 400 },
  ],
  cadono: [
    { se: dopo('giu', 14), gruppo: 'bettya', da: 'capo' },
    { se: dopo('giu', 45), gruppo: 'bettya', da: 'altri' },
    { se: { tipo: 'distanza', a: 'bettyb', b: 'lexington', sotto_m: 6200 }, gruppo: 'bettyb', da: 'solo', quanti: 2 },
  ],
  feriti: [{ se: dopo('arrivato', 14), gruppo: 'capofila', salute: 0.4, solo: g => g.ferisce }],
  mancano: ['bettya'],                            // come quel giorno: la prima salva cadde lontano
  a_segno: { bettyb: n => Math.floor(n / 2) },    // una formazione rotta sgancia peggio
  attesi: {
    ala_fedele: { torna: 'fallito', ponte: 'fallito' }, medio: { torna: 'riuscito', ultimo: 'riuscito' },
    bravo: { torna: 'riuscito' }, a_un_passo: { ultimo: 'fallito', ponte: 'riuscito' },
  },
  tacciono: {                                     // chi torna da solo non si sente chiedere di tornare; chi attacca di lato non viene sgridato
    bravo: ['chi_torna', 'resta', 'nessuno', 'spara_uno_solo', 'coda', 'colpiti'], medio: ['nessuno', 'spara_uno_solo', 'coda', 'schianto'],
    ala_fedele: ['torna_lui', 'un_wildcat', 'e_nostro', 'arrivato'],
  },
  solo_vero: ['un_motore', 'non_ce_la_fa'],        // a secco il capofila è già sulla nave: nel motore vero ci mette un minuto in più, e se nessuno lo prende cade da solo, come quel giorno
};
