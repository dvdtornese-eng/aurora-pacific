// «La spiaggia nera»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   giro = in che ordine prende i bersagli dopo l'ordine; sbadato = continua a sparare sulla spiaggia quando ci sono già i nostri; lento = ogni bersaglio gli costa una passata in più
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const RIVA = ['riva_1', 'riva_2', 'riva_3', 'riva_4', 'riva_5', 'riva_6', 'riva_7', 'riva_8'], CAMPO = ['campo_3', 'campo_2', 'campo_1'];
const chi = g => {
  const passata = su => [{ fai: 'mitraglia', su, passate: g.lento ? 2 : 1, quota: 110, velocita: 128 }, { fai: 'dritto', quota: 200, secondi: g.fuori ?? 7, velocita: 128 }];   // e si allarga per tornare
  return { ...g, piano: [
    ...RIVA.slice(0, g.riva ?? 7).flatMap(passata),
    { fai: 'vai', a: [-600, 2500], quota: 200, velocita: 128, finche: dopo('ordine', 1) },
    ...(g.sbadato ? [{ fai: 'mitraglia', su: 'sabbia_1', passate: 1, quota: 90, velocita: 128 }] : []),
    ...(g.giro ?? ['mortaio_2', 'mortaio_1', 'monte', 'cava', 'mortaio_4', 'mortaio_3']).flatMap(passata),
    { fai: 'vai', a: [-600, 900], quota: 250, velocita: 128, finche: dopo('salgono', 2) },
    ...CAMPO.flatMap(passata),
    { fai: 'vai', a: 'mare', quota: 500, velocita: 125 }, { fai: 'fermo' },
  ] };
};

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 60, velocita: 118 }, { fai: 'fermo' }] },
    scarso: chi({ ogni: 14, danno: 0.7, lento: true, riva: 3, giro: ['mortaio_1', 'monte', 'mortaio_2', 'cava'] }),
    medio: chi({ ogni: 6, danno: 0.5 }),
    bravo: chi({ ogni: 2, danno: 0.2, fuori: 4, riva: 8 }),
    sbadato: chi({ ogni: 4, danno: 0.4, sbadato: true }),
    abbattuto: { ...chi({ ogni: 12, danno: 0.9 }), muore: dopo('ordine', 20) },
  },
  solo_vero: ['prima_sabbia_1', 'prima_sabbia_2', 'prima_sabbia_3', 'prima_gradone_1', 'prima_gradone_2', 'prima_gradone_3', 'nostri_sabbia_2', 'nostri_sabbia_3', 'nostri_gradone_1', 'nostri_gradone_2', 'nostri_gradone_3'],
  attesi: { medio: { sbarco: 'riuscito' }, bravo: { sbarco: 'riuscito', allunga: 'riuscito', fianchi: 'riuscito' }, sbadato: { allunga: 'fallito' }, fermo: { sbarco: 'fallito' } },
};
