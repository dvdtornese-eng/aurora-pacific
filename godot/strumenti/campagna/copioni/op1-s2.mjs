// «La scia del periscopio»: come giocano i giocatori finti. Numeri inventati per provare la storia, non misure di gioco.
//   guarda = va a vedere la prima «scia» (falso) o resta dov'è; prima = quota di quello sguardo; quota = quota della prima passata sulla scia vera;
//   passate = quante ne fa (0, 1 o 2); largo = quanto si allontana prima di tornare; passo = velocità sull'acqua; ogni = secondi fra un bombardiere e l'altro; dietro = sta in coda;
//   lontano = dove se ne va quando torna il periscopio, finché il Blue non gli dice da che parte guardare;
//   resta = passa e ripassa sulla scia sempre a quella quota, troppo alto perché serva a qualcosa
//   insegue = quando il capofila torna indietro lo insegue, invece di andare al secondo periscopio; cade_capofila = e lo butta giù
const dopo = (innesco, secondi = 0) => ({ tipo: 'dopo', innesco, secondi });
const una = (...di) => ({ tipo: 'una', di });
const chi = g => ({ ...g, piano: [
  { fai: 'dritto', secondi: 15, velocita: 90 },
  { fai: 'dritto', velocita: 90, finche: dopo('vai_tu', g.guarda === false ? 60 : 2) },
  ...(g.guarda === false ? [] : [{ fai: 'vai', a: 'cresta', quota: g.prima ?? 150, velocita: g.passo ?? 100, finche: una(dopo('onda', 1), dopo('piu_basso', 2)) }, { fai: 'vai', a: 'cresta', quota: 150, velocita: 90, finche: dopo('onda', 1) }]),
  { fai: 'vai', a: [3000, 0, 700], quota: 200, velocita: 60, finche: dopo('mccall', 3) },
  ...(g.passate === 0 ? [{ fai: 'vai', a: [1500, 0, 2500], quota: 300, velocita: 90, finche: dopo('siluri', 2) }] : g.resta ? [
    { fai: 'vai', a: 'periscopio', quota: g.resta, velocita: 90, finche: dopo('troppo_alto', 1) },
    { fai: 'vai', a: [4500, 0, -2700], quota: g.resta, velocita: 90, finche: dopo('troppo_alto', 14) },
    { fai: 'vai', a: 'periscopio', quota: g.resta, velocita: 90, finche: dopo('siluri', 2) }] : [
    { fai: 'vai', a: 'periscopio', quota: g.quota ?? 90, velocita: g.passo ?? 100, finche: una(dopo('passa_1'), dopo('troppo_alto', 1)) },
    ...(g.quota > 160 ? [{ fai: 'vai', a: [4500, 0, -2700], quota: 90, velocita: 90, finche: dopo('troppo_alto', 9) }, { fai: 'vai', a: 'periscopio', quota: 90, velocita: 90, finche: dopo('passa_1') }] : []),
    { fai: 'vai', a: [4500, 0, -2700], quota: 100, velocita: 90, finche: dopo('si_allarga', g.largo ?? 1) },
    ...(g.passate === 1 ? [{ fai: 'vai', a: [6500, 0, -2600], quota: 300, velocita: 90, finche: dopo('siluri', 2) }] : [{ fai: 'vai', a: 'periscopio', quota: 90, velocita: g.passo ?? 90, finche: una(dopo('passa_2'), dopo('siluri', 2)) }]) ]),
  { fai: 'vai', a: 'attesa', quota: 1000, velocita: 80, finche: dopo('sbucano', 1) },
  { fai: 'caccia', gruppi: ['nell'], velocita: 115, poi_avanti: true, finche: dopo('blue', 2) },
  { fai: 'vai', a: 'enterprise', quota: 700, velocita: 90, finche: dopo('blue', 2) },
  ...(g.lontano ? [{ fai: 'vai', a: g.lontano, quota: 500, velocita: 90, finche: dopo('blue', 16) }] : []),
  ...(g.insegue ? [{ fai: 'vai', a: 'capofila', velocita: 120, finche: una(dopo('preso', 1), dopo('sul_ponte', 1)) }] : []),
  { fai: 'vai', a: 'ritorno', quota: g.alla_fine ?? 90, velocita: g.passo ?? 110, finche: una(dopo('passa_b', 1), dopo('giu_giu', 2)) },
  { fai: 'vai', a: 'ritorno', quota: 90, velocita: 90, finche: dopo('passa_b', 1) },
  { fai: 'vai', a: 'enterprise', quota: 250, velocita: 90 },
] });

export default {
  giocatori: {
    fermo: { danno: 0, piano: [{ fai: 'dritto', secondi: 60, velocita: 90 }, { fai: 'fermo' }] },
    scarso: chi({ ogni: 40, danno: 0.8, guarda: false, passate: 1, dietro: ['nell'], passo: 85, lontano: [2500, 0, 6000] }),
    medio: chi({ ogni: 24, danno: 0.5, prima: 300, quota: 220, passo: 82, largo: 6, alla_fine: 400 }),
    bravo: chi({ ogni: 11, danno: 0.3, passo: 118 }),
    asso: chi({ ogni: 7, danno: 0.1, passo: 125 }),
    distratto: chi({ ogni: 20, danno: 0.5, guarda: false, passate: 0, lontano: [2500, 0, -6000] }),
    alto: chi({ ogni: 20, danno: 0.5, resta: 260 }),
    cacciatore: chi({ ogni: 14, danno: 0.5, insegue: true, prende: true }),
    ostinato: { ...chi({ ogni: 14, danno: 0.5, insegue: true }), piano: chi({ ogni: 14, insegue: true }).piano.slice(0, -3).concat({ fai: 'vai', a: 'enterprise', quota: 700, velocita: 90 }) },
    abbattuto: { ...chi({ ogni: 40, danno: 0.9, dietro: ['nell'] }), muore: dopo('granate', 12) },
  },
  danni: [
    { da: { tipo: 'inseguito', chi: 'nell', da: 'giocatore', entro_m: 900, secondi: 3 }, finche: dopo('blue'), al_secondo: 1 / 40 },
    { da: dopo('sbucano'), finche: dopo('blue'), al_secondo: 1 / 300 },
  ],
  cadono: [
    { se: dopo('sbucano', 36), gruppo: 'nell', da: 'capo' },
    { se: dopo('torna_indietro', 16), gruppo: 'capofila', da: 'giocatore', solo: g => g.prende },
  ],
  a_segno: { nell: n => Math.max(0, n - 2) },    // come quel giorno: si manca quasi sempre; una formazione intera ne mette due
  attesi: {
    medio: { scia: 'riuscito', seconda: 'riuscito' }, bravo: { scia: 'riuscito', seconda: 'riuscito' }, distratto: { scia: 'fallito', nave: 'riuscito' }, scarso: { scia: 'fallito' }, alto: { scia: 'fallito' },
    ostinato: { scia: 'riuscito', seconda: 'fallito', nave: 'fallito' }, cacciatore: { seconda: 'riuscito', nave: 'riuscito' },
  },
  tacciono: {                                     // chi va a vedere da solo non si sente dire «ci vado io»; chi segna la scia non sente parlare di siluri
    bravo: ['piu_basso', 'ci_vado_io', 'troppo_alto', 'siluri', 'vedono_te', 'giu_giu', 'sbrigati', 'colpiti'], medio: ['ci_vado_io', 'siluri', 'siluri_b', 'in_tempo'],
    distratto: ['passa_1', 'non_era_un_onda', 'in_tempo'], fermo: ['passa_1', 'passa_b', 'tre_prima'], cacciatore: ['sul_ponte', 'aereo_fermo'],
  },
  solo_vero: ['adesso_in_alto'],                    // a secco il capofila arriva sul ponte in venti secondi, nel motore vero in un minuto e mezzo
  risposte: { vedetta: ['onda'], mccall: ['passa_2', 'siluri'], cariche: ['non_era_un_onda', 'vedono_te'], torna_indietro: ['preso', 'sul_ponte'] },
};
