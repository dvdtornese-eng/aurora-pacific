// «L'alba su Roi»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   guarda = apre il fuoco sugli aerei «amici» prima del capo; ogni = secondi fra un abbattimento e l'altro;
//   fuori = secondi sulla laguna fra una passata e l'altra; file_prima = brucia le file ferme prima dei caccia con il motore acceso
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const PRONTI = ['pronti_nord', 'pronti_ovest'], FILE = ['fila_1', 'fila_2', 'fila_3', 'bimotore'];
const chi = g => {
  const passata = su => [{ fai: 'mitraglia', su, passate: 1, quota: 60, velocita: 130 }, { fai: 'dritto', quota: 120, secondi: g.fuori, velocita: 130 }];
  const pronti = PRONTI.flatMap(passata), file = FILE.flatMap(su => [...passata(su), ...passata(su)]);
  return { ...g, piano: [
    { fai: 'dritto', velocita: 118, finche: dopo('rompono') },
    ...(g.aiuta === false ? [] : [{ fai: 'caccia', gruppi: ['falsi_b'], velocita: 140, poi_avanti: true, finche: dopo('ecco_roi') }]),
    { fai: 'vai', a: 'pista', quota: 300, velocita: 125, finche: dopo('ecco_roi') },
    ...(g.file_prima ? [...file, ...pronti] : [...pronti, ...file]),
    { fai: 'vai', a: 'laguna', quota: 300 }, { fai: 'fermo' },
  ] };
};
const spara = (da, secondi, solo) => ['falsi', 'falsi_b'].map(gruppo => ({ se: dopo(da, secondi), gruppo, salute: 0.9, solo }));

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 100, velocita: 122 }, { fai: 'fermo' }] },
    scarso: chi({ ogni: 60, danno: 1, fuori: 9, file_prima: true }),
    medio: chi({ ogni: 20, danno: 0.5, fuori: 7.5, guarda: 'dopo' }),
    bravo: chi({ ogni: 14, danno: 0.3, fuori: 6.5, guarda: 'prima' }),
    asso: chi({ ogni: 7, danno: 0.1, fuori: 4, guarda: 'prima' }),
    si_fida: chi({ ogni: 18, danno: 0.5, fuori: 7 }),
    lascia_il_capo: chi({ danno: 0.5, fuori: 7, aiuta: false, guarda: 'dopo' }),
    abbattuto: { ...chi({ ogni: 20, danno: 0.9, fuori: 9 }), muore: dopo('rullano', 12) },
  },
  danni: [{ da: dopo('rompono'), finche: dopo('vinta'), al_secondo: 1 / 400 }],
  feriti: [...spara('strano', 6, g => g.guarda === 'prima'), ...spara('silenzioso', 5, g => g.guarda === 'dopo')],
  cadono: [
    { se: dopo('rompono', 14), gruppo: 'falsi', da: 'altri' },
    { se: dopo('rompono', 60), gruppo: 'falsi', da: 'altri' },
  ],
  attesi: {
    scarso: { capo: 'fallito', pronti: 'fallito' }, medio: { capo: 'riuscito' }, bravo: { capo: 'riuscito', pronti: 'riuscito' },
    si_fida: { capo: 'riuscito' }, lascia_il_capo: { capo: 'fallito' },
  },
  tacciono: {
    bravo: ['cerchi', 'bucato', 'in_volo_1', 'in_volo_2', 'addosso'], medio: ['cerchi', 'bucato'], si_fida: ['impazzito', 'bucato'],
    fermo: ['impazzito', 'ripartito', 'quello_no', 'un_passaggio', 'vinta'],
  },
};
