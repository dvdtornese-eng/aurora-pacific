// «Le batterie di Bibilo Hill»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   bombe = [quante ne lascia su cannone_2, quante su cannone_3]: l'ultima va a segno; falso = sgancia sul primo fumo che vede a est, cioè su Talpa
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const picchia = (su, quante) => Array.from({ length: quante }, (_, i) => [
  { fai: 'picchia', su, sgancio_m: 500, cosa: 'bomba', a_segno: i === quante - 1 ? 1 : 0 }, { fai: 'dritto', secondi: 12, quota: 700, velocita: 95 }]).flat();
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 14, velocita: 82 },
  { fai: 'vai', a: 'sopra_bibilo', quota: 600, velocita: 86, finche: dopo('secondo_bianco', g.pigro ?? 2) },
  ...picchia('cannone_2', g.bombe[0]),
  { fai: 'vai', a: 'sopra_bibilo', quota: 600, velocita: 86, finche: g.falso ? dopo('fumo_falso', 2) : dopo('ultimo_nato', 1) },
  ...picchia(g.falso ? 'talpa' : 'cannone_3', g.bombe[1]),
  { fai: 'vai', a: g.alto ? 'largo' : 'talpa', quota: g.alto ? 900 : 200, velocita: 95, finche: dopo('a_piedi') },
  { fai: 'vai', a: 'largo', quota: 500, velocita: 95 },
] });

export default {
  giocatori: {
    fermo: { danno: 0.1, piano: [{ fai: 'dritto', secondi: 60, velocita: 82 }, { fai: 'fermo' }] },
    scarso: chi({ danno: 0.7, pigro: 14, bombe: [2, 1], alto: true }),
    medio: chi({ danno: 0.4, bombe: [1, 2] }),
    bravo: chi({ danno: 0.2, bombe: [1, 1] }),
    frettoloso: chi({ danno: 0.3, bombe: [1, 1], falso: true }),
    abbattuto: { ...chi({ danno: 0.9, bombe: [1, 1] }), muore: dopo('due_zero', 12) },
  },
  danni: [
    { da: dopo('nuvolette'), finche: dopo('due_giu'), al_secondo: 1 / 260 },
    { da: dopo('due_zero'), finche: dopo('zero_via'), al_secondo: 1 / 200 },
  ],
  attesi: { medio: { bianco: 'riuscito', distingui: 'riuscito', saluto: 'riuscito' }, scarso: { saluto: 'fallito' }, frettoloso: { cannoni: 'fallito', bianco: 'riuscito' } },
  solo_vero: ['si_respira', 'nostra_linea', 'come_hai_fatto', 'neanche_uno'],   // Zero abbattuti dagli altri, bombe larghe, cannone visto prima del fumo
  tacciono: { bravo: ['nostra_linea', 'erano_nostri', 'ci_prendono'], medio: ['nostra_linea', 'erano_nostri'] },
};
