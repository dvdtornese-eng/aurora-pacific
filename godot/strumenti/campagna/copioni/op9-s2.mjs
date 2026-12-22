// «Guardia sul golfo»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   guarda = va incontro a chi è di troppo; chi non lo fa resta sopra le navi e lo vede solo quando si butta
//   da_solo = il Due non abbatte nessuno a est; lascia = non va da Rosso Quattro
//   abbocca = al terzo giro insegue i due di est, che sono l'esca; ogni = secondi fra uno fermato e l'altro
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const SULLE_NAVI = { fai: 'vai', a: 'banjo', quota: 800, velocita: 125 };
const chi = g => {
  const cerca = (gruppi, poi, buttato) => [
    ...(g.guarda === false ? [{ ...SULLE_NAVI, finche: dopo(buttato) }] : []),
    { fai: 'caccia', gruppi, velocita: 130, poi_avanti: true, finche: dopo(poi) },
    { ...SULLE_NAVI, finche: dopo(poi) },
  ];
  return { ...g, piano: [
    { fai: 'dritto', velocita: 125, finche: dopo('i_blu') },
    ...cerca(['senza_biglietto'], 'due_voli', 'primo_giu'),
    ...cerca(['zitto'], 'i_rossi', 'betty_giu'),
    ...(g.abbocca ? [{ fai: 'caccia', gruppi: ['est_a', 'est_b'], velocita: 130, finche: dopo('due_dietro') }] : [{ ...SULLE_NAVI, finche: dopo('al_suo_posto') }]),
    ...cerca(['posto_vuoto'], 'due_dietro', 'terzo_giu'),
    { fai: 'caccia', gruppi: g.lascia ? ['est_a', 'est_b'] : ['dietro_al_quarto', 'est_b', 'est_a'], velocita: 130, poi_avanti: true, finche: dopo('finito') },
    SULLE_NAVI,
  ] };
};

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 60, velocita: 118 }, { fai: 'fermo' }] },
    se_ne_va: { danno: 0, piano: [{ fai: 'vai', a: [-24000, -12800], quota: 900, velocita: 130 }, { fai: 'fermo' }] },
    medio: chi({ ogni: 20, danno: 0.3 }),
    bravo: chi({ ogni: 10, danno: 0.1 }),
    asso: chi({ ogni: 5, danno: 0 }),
    aspetta: chi({ ogni: 14, danno: 0.3, guarda: false }),
    abbocca: chi({ ogni: 14, danno: 0.3, abbocca: true }),
    lascia_il_quarto: chi({ ogni: 14, danno: 0.3, lascia: true }),
    senza_il_due: chi({ ogni: 14, danno: 0.3, da_solo: true }),
    abbattuto: { ...chi({ ogni: 30, danno: 0.9 }), muore: dopo('da_est', 20) },
  },
  danni: [{ da: dopo('betty_visto'), finche: dopo('gratis'), al_secondo: 1 / 300 }],
  cadono: [
    { se: dopo('ci_penso_io', 30), gruppo: 'est_a', da: 'due', solo: g => !g.da_solo },
    { se: dopo('ci_penso_io', 48), gruppo: 'est_b', da: 'due', solo: g => !g.da_solo },
    { se: dopo('per_poco', 10), gruppo: 'quarto', da: 'dietro_al_quarto', solo: g => g.lascia },
  ],
  attesi: { medio: { navi: 'riuscito' }, bravo: { navi: 'riuscito', quarto: 'riuscito' }, asso: { navi: 'riuscito', quarto: 'riuscito' } },
};
