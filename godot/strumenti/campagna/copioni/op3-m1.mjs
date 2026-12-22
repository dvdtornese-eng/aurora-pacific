// «Sopra l'atollo»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   ogni = secondi fra un abbattimento e l'altro; danno = quanto ne prende; aiuta = va a salvare Rosso Tre; muore = quando viene abbattuto
const caccia = [{ fai: 'caccia', gruppi: ['kate', 'val'] }];

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'vai', a: 'kate', velocita: 105, finche: { tipo: 'tempo', secondi: 60 } }, { fai: 'fermo' }] },
    scarso: { ogni: 75, danno: 0.6 },
    medio: { ogni: 32, danno: 0.45, aiuta: true },
    bravo: { ogni: 16, danno: 0.2, aiuta: true },
    asso: { ogni: 8, danno: 0.1, aiuta: true },
    abbattuto: { ogni: 60, danno: 0.5, muore: { tipo: 'tempo', secondi: 125 } },
  },
  piano: caccia,
  danni: [{ da: { tipo: 'dopo', innesco: 'zero_salgono', secondi: 0 }, al_secondo: 1 / 160 }],
  cadono: [
    { se: { tipo: 'dopo', innesco: 'giu', secondi: 18 }, gruppo: 'kate', da: 'rosso1' },
    { se: { tipo: 'tutte', di: [{ tipo: 'dopo', innesco: 'caccia_al_tre', secondi: 22 }, { tipo: 'obiettivo', id: 'salva_tre', stato: 'aperto' }] }, gruppo: 'zero_b', da: 'giocatore', solo: g => g.aiuta },
  ],
};
