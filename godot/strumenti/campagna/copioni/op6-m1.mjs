// «Il giorno di San Valentino»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   vicino = torna dai Liberator quando ha gli Zero in coda; da_solo = i due in coda li abbatte lui, e ne arriva un altro; copre = a quali attacchi sui Liberator arriva in tempo (a: di fronte, b: da sotto);
//   tardi = agli idrovolanti arriva dopo le prime perdite; assente = non ci arriva mai
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const LONTANO = { fai: 'vai', a: [12000, 1500, 9000], velocita: 110 };
const chi = g => {
  const accanto = { fai: 'vai', a: 'ultimo', quota: 1500, velocita: 110 };
  return { ...g, piano: [
    { fai: 'dritto', secondi: 20, velocita: 82 },
    ...(g.copre.includes('a') ? [{ fai: 'caccia', gruppi: ['fronte'], velocita: 130, finche: dopo('liberi_a', 2) }] : [{ ...accanto, finche: dopo('presi_a') }]),
    ...(g.da_solo ? [{ fai: 'caccia', gruppi: ['coda'], velocita: 130, finche: dopo('un_altro', 1) }] : []),
    ...(g.vicino === false ? [{ ...LONTANO, finche: dopo('da_sotto') }] : [{ ...accanto, finche: dopo('da_sotto', 1) }]),
    ...(g.copre.includes('b') ? [{ fai: 'caccia', gruppi: ['rufe'], velocita: 130, finche: dopo('liberi_b', 2) }] : [{ ...(g.tardi ? accanto : LONTANO), finche: dopo('presi_b', 2) }]),
    ...(g.tardi ? [{ fai: 'caccia', gruppi: ['rufe'], velocita: 140, finche: dopo('di_nuovo') }, { ...LONTANO, finche: dopo('mollano') }] : []),
    ...(g.assente ? [LONTANO] : []),
    { ...accanto },
  ] };
};

export default {
  giocatori: {
    fermo: { danno: 0.2, piano: [{ fai: 'dritto', secondi: 400, velocita: 82 }] },
    scarso: chi({ ogni: 60, danno: 0.6, copre: ['b'] }),
    medio: chi({ ogni: 40, danno: 0.4, copre: ['a', 'b'] }),
    bravo: chi({ ogni: 12, danno: 0.2, copre: ['a', 'b'] }),
    cacciatore: chi({ ogni: 20, danno: 0.4, copre: ['a', 'b'], vicino: false }),
    da_solo: chi({ ogni: 6, danno: 0.3, copre: ['a', 'b'], da_solo: true }),
    in_ritardo: chi({ ogni: 15, danno: 0.3, copre: ['a'], tardi: true }),
    distratto: chi({ ogni: 30, danno: 0.3, copre: ['a'], assente: true }),
    solitario: chi({ ogni: 60, danno: 0.5, copre: [], vicino: false }),
    abbattuto: { ...chi({ ogni: 40, danno: 0.9, copre: ['a'] }), muore: dopo('da_sotto', 6) },
  },
  danni: [{ da: dopo('in_coda'), finche: dopo('mollano'), al_secondo: 1 / 300 }],
  attesi: { fermo: { sette: 'fallito' }, scarso: { sette: 'riuscito' }, medio: { sette: 'riuscito', consegna: 'riuscito', sotto: 'riuscito' }, bravo: { consegna: 'riuscito' }, da_solo: { sette: 'riuscito', consegna: 'riuscito' }, in_ritardo: { sette: 'riuscito', sotto: 'fallito' }, distratto: { sette: 'fallito' }, solitario: { sette: 'fallito', consegna: 'fallito' } },
};
