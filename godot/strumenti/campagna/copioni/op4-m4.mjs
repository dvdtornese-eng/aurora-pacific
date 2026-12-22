// «La notte non li salverà»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   siluro, bombe, ultimo = [nave, a segno] per ogni uscita (l'ultimo è il siluro della terza); giro = secondi persi prima di scendere sulla pista;
//   aspetta = secondi persi prima di attaccare, nella seconda uscita e nella terza; vuoto = riparte senza aspettare le bombe
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const scendi = (carico, vuoto) => [
  { fai: 'vai', a: 'ingresso', quota: 150, velocita: 100, entro_m: 300 },
  { fai: 'atterra', su: 'henderson', velocita: 55 },
  ...(vuoto ? [{ fai: 'fermo', velocita: 0, finche: dopo('a_terra', 5) }, { fai: 'parti' }, { fai: 'vai', a: 'lunga', quota: 200, velocita: 90, entro_m: 300 }, { fai: 'vai', a: 'ingresso', quota: 150, velocita: 90, entro_m: 300 }, { fai: 'atterra', su: 'henderson' }] : []),
  { fai: 'fermo', velocita: 0, finche: dopo(carico, 3) },
  { fai: 'parti' },
];
const siluro = ([su, a_segno]) => [{ fai: 'vai', a: su, quota: 30, velocita: 85, entro_m: 1100 }, { fai: 'sgancia', su, quota: 30, velocita: 75, entro_m: 900, cosa: 'siluro', a_segno }];
const bombe = ([su, a_segno]) => [{ fai: 'vai', a: su, quota: 1500, velocita: 100, entro_m: 1200 }, { fai: 'picchia', su, sgancio_m: 500, cosa: 'bomba', quante: 3, a_segno }];
const largo = finche => ({ fai: 'vai', a: 'largo', quota: 400, velocita: 100, finche });
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 20, velocita: 85 }, ...(g.siluro ? [...(g.attende ? [largo(g.attende)] : []), ...siluro(g.siluro), { fai: 'dritto', secondi: 14, quota: 40, velocita: 100 }] : [largo(dopo('pista_libera'))]),
  ...(g.giro ? [largo(dopo('pista_libera', g.giro))] : []),
  ...scendi('carica', g.vuoto), ...(g.aspetta ? [largo(dopo('attacco', g.aspetta[0]))] : []), ...bombe(g.bombe),
  ...(g.ultimo ? [largo(dopo('niente_sotto', 9)), ...scendi('carica_ancora'), ...(g.aspetta ? [largo(dopo('carica_ancora', g.aspetta[1]))] : []), ...siluro(g.ultimo)] : []),
  largo(),
] });

export default {
  giocatori: {
    fermo: { danno: 0.1, piano: [{ fai: 'dritto', secondi: 60, velocita: 85 }, { fai: 'fermo' }] },
    scarso: chi({ danno: 0.7, siluro: ['brisbane', 0], bombe: ['hirokawa', 0], ultimo: ['hirokawa', 1] }),
    medio: chi({ danno: 0.5, siluro: ['brisbane', 1], bombe: ['nako', 2] }),
    bravo: chi({ danno: 0.3, siluro: ['brisbane', 1], bombe: ['kinugawa', 3] }),
    // sbaglia il siluro, colpisce proprio la nave dei Dauntless: loro ne prendono un'altra
    testardo: chi({ danno: 0.6, siluro: ['nako', 0], bombe: ['yamaura', 2] }),
    // arriva tardi dappertutto e spreca anche l'ultimo siluro
    lento: chi({ danno: 0.3, siluro: ['nako', 0], giro: 90, aspetta: [66, 96], bombe: ['kinugawa', 0], ultimo: ['kinugawa', 0] }),
    // riparte senza bombe, torna, poi le spende sulla nave già ferma
    frettoloso: chi({ danno: 0.4, siluro: ['brisbane', 0], vuoto: true, bombe: ['sado', 3] }),
    // gira in tondo e non sgancia mai: torna col siluro appeso, e vince lo stesso con le bombe
    indeciso: chi({ danno: 0.3, siluro: null, bombe: ['nako', 2] }),
    // si decide quando l'occasione è già andata, sulla via di casa
    tardivo: chi({ danno: 0.3, attende: dopo('fuori', 4), siluro: ['brisbane', 1], bombe: ['kinugawa', 2] }),
    // non torna mai a riarmare
    vagabondo: { danno: 0.3, piano: [{ fai: 'vai', a: 'brisbane', quota: 400, velocita: 85, entro_m: 1200 }, { fai: 'sgancia', su: 'brisbane', quota: 30, velocita: 75, entro_m: 900, cosa: 'siluro', a_segno: 1 }, { fai: 'vai', a: 'largo', quota: 300, velocita: 90 }, { fai: 'fermo' }] },
    abbattuto: { ...chi({ danno: 0.9, siluro: ['brisbane', 1], bombe: ['nako', 2] }), muore: dopo('attacco', 6) },
  },
  danni: [
    { da: dopo('ci_ha_visti'), finche: dopo('fuori'), al_secondo: 1 / 200 },
    { da: dopo('zero_addosso', 4), finche: dopo('se_ne_vanno'), al_secondo: 1 / 220 },
    { da: dopo('attacco'), al_secondo: 1 / 260 },
  ],
  a_segno: { due: () => 1, tre: () => 1, marines: () => 1 },
  mancano: ['due_ancora', 'marines_ancora'],
  attesi: { medio: { riarma: 'riuscito', in_moto: 'riuscito' }, lento: { convoglio: 'fallito' }, scarso: { convoglio: 'riuscito' }, testardo: { riarma: 'riuscito', convoglio: 'riuscito' }, indeciso: { riarma: 'riuscito', convoglio: 'riuscito' }, tardivo: { riarma: 'riuscito', convoglio: 'riuscito' }, fermo: { convoglio: 'fallito' }, frettoloso: { in_moto: 'fallito', convoglio: 'fallito' }, vagabondo: { riarma: 'fallito', convoglio: 'fallito' } },
  tacciono: { medio: ['siluro_mancato', 'troppo_alto', 'niente_sotto', 'vuoto', 'luce_finita'], fermo: ['sganciato', 'a_terra'], indeciso: ['sganciato', 'sganciato_tardi', 'secondo_siluro', 'luce_finita'], tardivo: ['sganciato', 'secondo_siluro'], vagabondo: ['a_terra'] },
  solo_vero: ['gira', 'sali', 'calci', 'sentiero_alto', 'sentiero_basso', 'sentiero_destra', 'sentiero_sinistra', 'sentiero_veloce', 'sentiero_buono'],
  risposte: { niente_sotto: ['a_terra_ancora', 'non_scende'], a_terra: ['carica'] },
};
