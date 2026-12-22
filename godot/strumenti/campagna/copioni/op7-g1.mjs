// «Aerosiluranti nella notte»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
// A secco le navi tengono la rotta (295): il fianco lo si trova andandoci, a sud della prua.
//   da = da che parte entra: 'fianco' o 'prua'; torna = se di prua rinuncia e rifà il giro; si_scopre = davanti alla nave di guardia sale nei fari e poi torna giù; a_segno = il siluro prende la nave
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const FIANCO = [-3400, 35, 1900], LARGO = [-4900, 45, -2280];
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 24, velocita: 92, quota: g.alto || g.si_scopre ? 150 : 38 },
  { fai: 'dritto', secondi: 38, velocita: 92, quota: g.alto ? 150 : 38 },
  { fai: 'vai', a: LARGO, quota: g.alto ? 150 : 40, velocita: 92, finche: dopo('arrivati', 8) },
  ...(g.torna ? [{ fai: 'vai', a: 'incrociatore', quota: 35, velocita: 95, finche: dopo('di_prua', 2) }] : []),
  ...(g.da === 'prua' ? [] : [{ fai: 'vai', a: FIANCO, quota: 35, velocita: 95, entro_m: 200 }]),
  ...(g.non_lancia ? [{ fai: 'vai', a: LARGO, quota: 60, velocita: 92 }] : [
    { fai: 'sgancia', cosa: 'siluro', su: 'incrociatore', entro_m: 800, quota: g.alto ? 60 : 26, velocita: 95 },
    { fai: 'vai', a: 'casa', quota: 40, velocita: 100, entro_m: 300 }, { fai: 'fermo' }]),
] });

export default {
  giocatori: {
    fermo: { danno: 0.3, piano: [{ fai: 'dritto', secondi: 90, velocita: 92 }, { fai: 'fermo' }] },
    scarso: chi({ danno: 1.1, alto: true }),
    medio: chi({ danno: 0.6, torna: true, si_scopre: true }),
    bravo: chi({ danno: 0.35, a_segno: 1 }),
    asso: chi({ danno: 0.2, a_segno: 1 }),
    frettoloso: chi({ danno: 0.5, da: 'prua' }),
    indeciso: chi({ danno: 0.5, non_lancia: true }),
    abbattuto: { ...chi({ danno: 0.9 }), muore: dopo('larga', 4) },
  },
  danni: [{ da: dopo('arrivati'), finche: dopo('fuori'), al_secondo: 1 / 150 }],
  attesi: {
    scarso: { basso: 'fallito' }, medio: { basso: 'riuscito', angolo: 'riuscito' }, bravo: { lancia: 'riuscito' },
    frettoloso: { lancia: 'fallito' }, indeciso: { lancia: 'fallito' },
  },
  tacciono: { bravo: ['di_prua', 'lancio_storto', 'nei_fari', 'mancata'], fermo: ['lancio_buono', 'lanciato'], frettoloso: ['lancio_buono'] },
};
