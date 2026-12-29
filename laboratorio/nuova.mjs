// Una missione nuova (o una partita singola) da zero: la mappa, il tuo aereo, che cosa si deve fare, i nemici. Data, luogo, area di
// volo e voci alla radio vengono da una missione del gioco sulla stessa mappa (il «modello»); tutto ciò che c'è dentro nasce qui e
// poi si cambia sulla carta. Senza pagina, così le prove passano ogni combinazione al controllo del gioco.
import { avantiDestra, distanza } from './modello.mjs';
import { compitoNuovo } from './strumenti.mjs';

export const QUANTI_NEMICI = [0, 1, 2, 3, 4, 6, 8, 12];
export const BRAVURA = [['novellino', 'novellini'], ['normale', 'normali'], ['veterano', 'veterani'], ['asso', 'assi']];
export const OBIETTIVI = [['abbatti', 'Abbattere gli aerei nemici'], ['scorta', 'Scortare i nostri bombardieri'], ['nave', 'Difendere una nave'],
  ['campo', 'Difendere l’aeroporto'], ['affonda', 'Affondare una nave'], ['terra', 'Colpire bersagli a terra'], ['atterra', 'Atterrare sulla pista'],
  ['ponte', 'Appontare sulla portaerei']];
/** con questi si può giocare anche senza nemici in cielo */
export const SENZA_NEMICI = ['affonda', 'terra', 'atterra', 'ponte'];

/** ciò che ogni aereo porta nella campagna (la prova del laboratorio confronta questi nomi con quelli del motore) */
export const CARICHI_DI = {
  f4f: ['bombe_100_100'], f6f: ['bombe_500_100_100'], p47: ['bombe_500_500'], sbd: ['bomba_1000', 'bombe_500_100_100'],
  tbf: ['siluro_mk13', 'bombe_500_x4'], tbd: ['siluro_mk13'], b25: ['bombe_500_x4'], b26: ['siluro_mk13'], pb4y: ['bomba_1000'],
  b17: ['bombe_500_x4'], b29: ['bombe_500_x4'], a6m: ['bomba_250'], d3a: ['bomba_250'], d4y: ['bomba_250'], b5n: ['siluro_91', 'bomba_800'],
  b6n: ['siluro_91'], g4m: ['siluro_91', 'bombe_250_250'], g3m: ['bombe_250_250'], ki21: ['bombe_250_250'],
};
/** quante volte si può sganciare */
export const SGANCI = { siluro_mk13: 1, siluro_91: 1, bomba_1000: 1, bomba_800: 1, bomba_250: 1, bombe_500_100_100: 3, bombe_500_x4: 4,
  bombe_250_250: 2, bombe_500_500: 2, bombe_100_100: 2 };
const SUL_PONTE = ['f4f', 'f6f', 'f4u', 'sbd', 'tbf', 'tbd', 'a6m', 'a5m', 'd3a', 'd4y', 'b5n', 'b6n'];
/** quanto mare libero vuole una nave attorno a sé */
const MARE = 1500;
/** il gioco disegna un quadrato di 60 km: navi e piste stanno abbastanza dentro da lasciare posto a chi ci arriva */
const dentro = p => Math.max(Math.abs(p[0]), Math.abs(p[1])) <= 21000;
const FORMAZIONE = { usa: 'finger_four', giappone: 'shotai' };
const SCORTATI = { usa: ['b17', 'b25', 'sbd'], giappone: ['g4m', 'g3m', 'b5n'] };
const ora = h => `${String(Math.floor(h)).padStart(2, '0')}:${String(Math.round((h % 1) * 60)).padStart(2, '0')}`;
const nome = s => s.replaceAll('_', ' ').replace(/^./, c => c.toUpperCase());
/** una nave in una frase: «il trasporto», «la petroliera», e per quelle col nome proprio «la Yorktown», «l’Akagi» */
const GENERICHE = { trasporto: 'il trasporto', petroliera: 'la petroliera' };
const laNave = t => GENERICHE[t] || (/^[aeiou]/.test(t) ? `l’${nome(t)}` : `la ${nome(t)}`);
const dellaNave = t => laNave(t).replace(/^il /, 'del ').replace(/^la /, 'della ').replace(/^l’/, 'dell’');
const tondo = p => p.map(Math.round);
const rottaDi = (dx, dz) => Math.round((Math.atan2(dx, -dz) * 180 / Math.PI + 360) % 360) % 360;

/** il carico adatto: contro le navi prima il siluro, contro le cose a terra solo bombe. Niente = solo le armi di bordo */
export function caricoPer(aereo, contro) {
  const suoi = CARICHI_DI[aereo] || [];
  return contro === 'terra' ? suoi.find(c => !c.startsWith('siluro')) : suoi[0];
}
/** la pista più lunga della mappa: senza, a terra non c'è né da colpire né da atterrare */
export const pistaLunga = mappa => (mappa?.piste || []).filter(p => dentro(p.centro)).sort((a, b) => b.lunghezza - a.lunghezza)[0];

/**
 * per posarsi su una pista: da che parte si arriva, e i due punti che servono. `soglia` = il segno da seguire; `dove` = dove ci si ferma
 * davvero, poco oltre la soglia, perché «fermo lì» vale entro 500 metri e le piste lunghe hanno il centro più lontano. Quel punto porta il
 * nome della pista: così il secondo pilota di chi gioca a dito sa dove deve portarlo
 */
export function segniPista(pista, q) {
  const suolo = pista.quota ?? 0;
  // si arriva dal capo da cui ci sono meno monti in mezzo
  const monti = v => { let n = 0; for (let a = 500; q && a <= 4500; a += 250) n = Math.max(n, q(...avantiDestra(pista.centro, v, -(pista.lunghezza / 2 + a), 0)) - suolo - a * 0.07 - 40); return n; };
  const verso = [rottaDi(...pista.direzione), rottaDi(-pista.direzione[0], -pista.direzione[1])].sort((a, b) => monti(a) - monti(b))[0];
  const capo = d => tondo(avantiDestra(pista.centro, verso, -(pista.lunghezza / 2 + d), 0));
  const alto = (p, y) => [Math.round(p[0]), Math.round(y), Math.round(p[1])];
  return { verso, suolo, capo, soglia: alto(capo(400), suolo + 40), dove: alto(avantiDestra(pista.centro, verso, -Math.max(0, pista.lunghezza / 2 - 400), 0), suolo) };
}

/** quali nemici hanno senso per quell'obiettivo */
export function nemiciPer(obiettivo, parte, cat) {
  const loro = cat.aerei.filter(a => a.parte !== parte);
  if (obiettivo === 'scorta') return loro.filter(a => a.ruolo === 'caccia');
  // una nave la affonda solo chi porta bombe o siluri
  if (obiettivo === 'nave') return loro.filter(a => a.ruolo !== 'caccia' && caricoPer(a.id, 'nave'));
  return loro;
}

/** che cosa si può chiedere con quell'aereo sulla mappa di quel modello (`mappa` = i suoi dati, `quota(x, z)` = il suolo) */
export function obiettiviPer(aereo, modello, mappa, quota) {
  const pista = pistaLunga(mappa), mare = !!specchio(quota, partenza(modello).p, MARE);
  const serve = { affonda: mare && !!caricoPer(aereo, 'nave'), nave: mare, campo: !!pista, terra: !!pista, atterra: !!pista, ponte: SUL_PONTE.includes(aereo) && !!rottaPonte(modello, quota) };
  return OBIETTIVI.filter(([id]) => serve[id] ?? true);
}

/** il primo posto attorno a `centro` con tanto mare per `raggio` metri; con una rotta, anche per `avanti` metri davanti e `dietro` dietro */
export function specchio(quota, centro, raggio, rotta = null, avanti = raggio, dietro = raggio) {
  if (!quota) return dentro(centro) ? [...centro] : [0, 0];
  const libero = p => {
    if (!dentro(p)) return false;
    for (let a = -dietro; a <= avanti; a += 250) for (let d = -raggio; d <= raggio; d += 250)
      if (quota(...avantiDestra(p, rotta ?? 0, a, d)) > 0) return false;
    return true;
  };
  for (let r = 0; r <= 48000; r += 1000) for (let g = 0; g < 360; g += r ? 20 : 360) {
    const p = avantiDestra(centro, g, r, 0);
    if (libero(p)) return tondo(p);
  }
  return null;
}

/** dove far correre la portaerei: controvento, e se lì c'è terra la prima rotta libera. Il mare serve anche dietro, da dove arrivi */
function rottaPonte(modello, quota) {
  const { p, rotta } = partenza(modello), [vx, , vz] = modello.ambiente.vento || [0, 0, 0];
  let verso = vx || vz ? rottaDi(-vx, -vz) : rotta;
  for (let i = 0; i < 12; i++, verso = (verso + 30) % 360) {
    const s = specchio(quota, p, 500, verso, 4500, 3000);
    if (s) return { s, verso };
  }
  return null;
}

/** dove mettere la nave da difendere e da che parte arrivano: con solo mare fra lei e loro, se si può (il siluro vuole acqua) */
function rotta_di_attacco(modello, quota) {
  const { p, rotta } = partenza(modello);
  for (let i = 0; i < 12; i++) {
    const verso = (rotta + i * 30) % 360, s = specchio(quota, p, 800, verso, 7000, MARE);
    if (s) return { s, verso };
  }
  return { s: specchio(quota, p, MARE) || p, verso: rotta };
}

/** dove comincia chi gioca e verso dove guarda: dove cominciava nel modello, col muso verso il centro dell'area */
function partenza(m) {
  const c = [m.area.centro[0], m.area.centro.at(-1)];
  const p = m.giocatore.pos ? [m.giocatore.pos[0], m.giocatore.pos.at(-1)] : c;
  const verso = distanza(p, c) > 1000 ? Math.atan2(c[0] - p[0], p[1] - c[1]) * 180 / Math.PI : m.giocatore.rotta ?? 0;
  return { p: tondo(p), rotta: Math.round((verso + 360) % 360) % 360 };
}

/** la quota per non finire in un monte lungo il corridoio davanti a `p` */
function sopra(quota, p, rotta, minima, avanti = 7000) {
  let alta = minima;
  if (quota) for (let a = -2000; a <= avanti; a += 250) for (let d = -1500; d <= 1500; d += 250)
    alta = Math.max(alta, Math.ceil((quota(...avantiDestra(p, rotta, a, d)) + 600) / 100) * 100);
  return alta;
}

/**
 * `modello` = la missione del gioco sulla mappa scelta. `o` = { obiettivo, aereo, nemico, nave, quanti, bravura, gregari, ora, tempo,
 * titolo, mappa = i dati della mappa (piste), quota(x, z) = il suo suolo }.
 * `cat` = il catalogo (ruolo e parte di ogni aereo, col suo nome, e le navi). Ritorna { doc, testi }: la missione e le sue parole.
 */
export function nuovaMissione(modello, o, cat) {
  const di = id => cat.aerei.find(a => a.id === id);
  const fare = o.obiettivo || 'abbatti', io = di(o.aereo), loro = di(o.nemico), id = modello.id, q = o.quota;
  const nemica = io.parte === 'usa' ? 'giappone' : 'usa';
  const principale = modello.obiettivi.find(x => x.genere === 'principale');
  const vecchia = partenza(modello), rotta = vecchia.rotta;
  const doc = structuredClone(modello);
  delete doc._come_si_legge;
  if (doc.segna) doc.segna = [];
  const quanti = Math.max(SENZA_NEMICI.includes(fare) ? 0 : 1, Math.min(12, Math.round(o.quanti))), gregari = Math.max(0, Math.min(3, Math.round(o.gregari || 0)));
  const meta = Math.max(1, Math.ceil(quanti / 2));
  Object.assign(doc, {
    formato: Math.max(doc.formato || 1, 22), durata_prevista_s: [120, 600], regole: { attaccanti_sul_giocatore_max: 2 }, punti: {}, gruppi: [], navi: [],
    bersagli: [], contraerea: [], storici: [], ripiego_modelli: {},
    giocatore: { tipo: io.id, parte: io.parte, ruolo: io.ruolo === 'picchiatore' ? 'picchiatore' : 'caccia', velocita: 100, manetta: 0.8 },
    inneschi: [{ id: 'ripresa', se: { tipo: 'tempo', secondi: 30 }, allora: [{ tipo: 'ripresa' }] }],
  });
  doc.ambiente = { ...doc.ambiente, ora: o.ora ?? doc.ambiente.ora, livello: o.tempo ?? doc.ambiente.livello };
  delete doc.ambiente.fumi;
  delete doc.ambiente.rovesci;
  delete doc.ambiente.suolo_m;
  const tu = doc.giocatore, caduto = { tipo: 'vivi', gruppo: 'giocatore', al_massimo: 0 };
  const salute = almeno => ({ tipo: 'salute', chi: 'giocatore', almeno });
  const sano = [['Torna con almeno il 90% di salute', salute(0.9)], ['Torna con almeno il 60% di salute', salute(0.6)]];
  const bravo = [`Abbattine almeno ${meta} tu`, { tipo: 'abbattuti', gruppo: 'nemici', da: 'giocatore', almeno: meta }];
  const metti = (p, alta, verso) => { tu.pos = [Math.round(p[0]), alta, Math.round(p[1])]; tu.rotta = verso; };
  const area = (centro, raggio) => { doc.area = { ...doc.area, centro: tondo(centro), raggio_m: Math.round(raggio), tetto_m: Math.max(doc.area.tetto_m || 0, 5000) }; };
  const tra = (a, b) => [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2];
  const posto = (nomePunto, p, y) => { doc.punti[nomePunto] = [Math.round(p[0]), Math.round(y), Math.round(p[1])]; return nomePunto; };
  const nemici = (p, alta, verso, compito) => {
    if (!quanti) return null;
    const g = { id: 'nemici', tipo: loro.id, parte: loro.parte, ruolo: loro.ruolo, quanti, formazione: loro.ruolo === 'caccia' ? FORMAZIONE[loro.parte] : 'vic',
      esperienza: o.bravura || 'normale', pos: [Math.round(p[0]), alta, Math.round(p[1])], rotta: verso, velocita: loro.ruolo === 'caccia' ? 100 : 80,
      compito: compito || compitoNuovo(doc, 'attacca') };
    doc.gruppi.push(g);
    return g;
  };
  const accendi = () => { if (!doc.inneschi.some(i => i.id === 'batterie')) doc.inneschi.push({ id: 'batterie', se: { tipo: 'tempo', secondi: 3 }, allora: [{ tipo: 'contraerea', stato: 'fuoco' }] }); };
  const nave = (idNave, tipo, parte, p, verso, nodi, resiste) => {
    const classe = cat.navi.find(n => n.id === tipo)?.classe || 'cacciatorpediniere';
    doc.navi.push({ id: idNave, tipo, classe, parte, pos: [Math.round(p[0]), 0, Math.round(p[1])], rotta: verso, nodi, resiste, compito: { tipo: 'naviga', schiva_m: 0 } });
    doc.contraerea.push({ id: `${idNave}_cannoni`, parte, nave: idNave, arma: 'cannone_navale_127', portata_m: 3500, efficacia: 0.04 },
      { id: `${idNave}_mitragliere`, parte, nave: idNave, arma: 'mitragliere_25', portata_m: 1600, efficacia: 0.05 });
    accendi();
  };
  const scegliNave = (parte, preferite) => {
    const sue = cat.navi.filter(n => n.parte === parte);
    return (sue.find(n => n.id === o.nave) || preferite.map(c => sue.find(n => n.classe === c)).find(Boolean) || sue[0]).id;
  };
  // le cose a terra in fila accanto alla pista più lunga: [tipo, metri lungo la pista dal centro]
  const aTerra = (parte, cose) => {
    const pista = pistaLunga(o.mappa), lungo = rottaDi(...pista.direzione), lato = pista.larghezza / 2 + 60;
    return cose.map(([tipo, a], i) => {
      doc.bersagli.push({ id: `bersaglio_${i + 1}`, tipo, parte, pos: tondo(avantiDestra(pista.centro, lungo, a, lato)), rotta: lungo,
        raggio_m: tipo.startsWith('hangar') ? 45 : 35, bombe_per_cadere: 1, raffiche_per_cadere: 2, brucia: /carburante|hangar/.test(tipo) ? 'nero' : 'medio' });
      return `bersaglio_${i + 1}`;
    });
  };
  const parcheggiati = parte => parte === 'usa' ? 'aerei_parcheggiati' : 'caccia_parcheggiati';

  let riesce, fallisce = caduto, stelle = sano, segna, conta, testo, briefing, titolo;
  if (fare === 'abbatti') {
    const alta = sopra(q, vecchia.p, rotta, 1500), n = tondo(avantiDestra(vecchia.p, rotta, 4500, 0)), bombardieri = loro.ruolo !== 'caccia';
    metti(vecchia.p, alta, rotta);
    area(avantiDestra(vecchia.p, rotta, 3000, 0), Math.max(10000, doc.area.raggio_m));
    // i caccia vengono a cercarti; bombardieri e siluranti tirano dritto e ti passano sotto
    nemici(n, alta + 100, (rotta + 180) % 360, bombardieri ? compitoNuovo(doc, 'rotta', { punti: [[vecchia.p[0], alta, vecchia.p[1]]] }, n) : null);
    riesce = { tipo: 'attivi', gruppo: 'nemici', al_massimo: 0 };
    stelle = [bravo, sano[1]];
    testo = 'Abbatti tutti gli aerei nemici.';
    briefing = [`Davanti a te ci sono ${quanti} ${loro.nome}.`, 'Abbattili tutti e torna.'];
    titolo = `${quanti} ${loro.nome} su`;
  } else if (fare === 'scorta') {
    const amico = di(SCORTATI[io.parte].find(a => di(a)));
    const alta = sopra(q, vecchia.p, rotta, 1800, 10000), arrivo = tondo(avantiDestra(vecchia.p, rotta, 9000, 0)), b = tondo(avantiDestra(vecchia.p, rotta, 300, -100));
    metti(avantiDestra(vecchia.p, rotta, -200, 150), alta + 200, rotta);
    area(tra(vecchia.p, arrivo), 13000);
    posto('arrivo', arrivo, alta);
    doc.gruppi.push({ id: 'amici', tipo: amico.id, parte: io.parte, ruolo: 'bombardiere', quanti: 4, formazione: 'vic', esperienza: 'veterano',
      pos: [b[0], alta, b[1]], rotta, velocita: 80, compito: { tipo: 'rotta', punti: [[arrivo[0], alta, arrivo[1]]], poi: 'avanti' } });
    nemici(avantiDestra(vecchia.p, rotta, 4800, 900), alta + 400, (rotta + 180) % 360, { tipo: 'attacca', gruppi: ['amici'], stile: 'passata' });
    riesce = { tipo: 'una', di: [{ tipo: 'distanza', a: 'amici', b: 'arrivo', sotto_m: 600 }, { tipo: 'attivi', gruppo: 'nemici', al_massimo: 0 }] };
    fallisce = { tipo: 'una', di: [caduto, { tipo: 'vivi', gruppo: 'amici', al_massimo: 1 }] };
    stelle = [['Arrivate con almeno tre bombardieri', { tipo: 'vivi', gruppo: 'amici', almeno: 3 }], bravo];
    segna = ['nemici', 'arrivo'];
    conta = ['amici'];
    testo = 'Scorta i bombardieri fino all’arrivo.';
    briefing = [`Porta i nostri quattro ${amico.nome} fino al segno.`, `I caccia nemici li aspettano: sono ${quanti} ${loro.nome}.`, 'Se ne resta uno solo, è finita.'];
    titolo = 'La scorta su';
  } else if (fare === 'nave') {
    const { s, verso } = rotta_di_attacco(modello, q), tipo = scegliNave(io.parte, ['portaerei', 'corazzata', 'incrociatore']);
    const carico = caricoPer(loro.id, 'nave'), come = carico.startsWith('siluro') ? 'silura' : loro.ruolo === 'picchiatore' ? 'picchiata' : 'bombarda';
    const quotaLoro = sopra(q, s, verso, { silura: 500, picchiata: 2500, bombarda: 1000 }[come]);
    nave('nostra', tipo, io.parte, s, (verso + 90) % 360, 10, quanti >= 3 ? 2 : 1);
    metti(avantiDestra(s, verso, 800, 1500), sopra(q, s, verso, 1200), verso);
    area(avantiDestra(s, verso, 2000, 0), 13000);
    posto('via', avantiDestra(s, verso, -4000, 0), quotaLoro);
    const g = nemici(avantiDestra(s, verso, 6500, 0), quotaLoro, (verso + 180) % 360, { tipo: come, bersagli: ['nostra'], aerei_per_bersaglio: quanti, separa_a_m: 2200, uscita: 'via',
      ...(come === 'picchiata' ? { sgancio_quota_m: 700, intervallo_s: 3, errore_m: 30 } : come === 'bombarda' ? { errore_m: 30 } : {}) });
    Object.assign(g, { carico, formazione: come === 'silura' ? 'siluranti_linea' : 'vic' });
    riesce = { tipo: 'tutte', di: [{ tipo: 'attivi', gruppo: 'nemici', al_massimo: 0 }, { tipo: 'ordigni', gruppo: 'nemici', al_massimo: 0 }, { tipo: 'vivi', gruppo: 'nostra', almeno: 1 }] };
    fallisce = { tipo: 'una', di: [caduto, { tipo: 'vivi', gruppo: 'nostra', al_massimo: 0 }] };
    stelle = [bravo, sano[1]];
    segna = ['nemici', 'nostra'];
    testo = 'Salva la nave: ferma chi la attacca.';
    briefing = [`${nome(laNave(tipo))} è sotto attacco: arrivano ${quanti} ${loro.nome}.`, 'Abbattili prima che la affondino.'];
    titolo = `Difendi ${laNave(tipo)} a`;
  } else if (fare === 'campo') {
    const cose = aTerra(io.parte, [['hangar_caccia', -120], [parcheggiati(io.parte), 60], ['deposito_carburante', 260]]);
    const c = tondo(pistaLunga(o.mappa).centro), come = loro.ruolo === 'caccia' ? 'mitraglia' : loro.ruolo === 'picchiatore' ? 'picchiata' : 'bombarda';
    // gli aerei si dividono in parti uguali fra i bersagli: quanti se ne attaccano dipende da quanti sono
    const divisi = come === 'mitraglia' ? cose.length : [3, 2, 1].find(n => quanti % n === 0);
    const quotaLoro = sopra(q, c, rotta, { mitraglia: 600, picchiata: 2500, bombarda: 1500 }[come]);
    metti(avantiDestra(c, rotta, -500, 700), sopra(q, c, rotta, 1200), rotta);
    area(avantiDestra(c, rotta, 1500, 0), 13000);
    posto('via', avantiDestra(c, rotta, -5000, 0), quotaLoro);
    const g = nemici(avantiDestra(c, rotta, 6000, 0), quotaLoro, (rotta + 180) % 360, come === 'mitraglia'
      ? { tipo: 'mitraglia', bersagli: cose, rotta: (rotta + 180) % 360, giro: 'sinistra', quota_m: 60, ogni_s: 40 }
      : { tipo: come, bersagli: cose.slice(0, divisi), aerei_per_bersaglio: quanti / divisi, separa_a_m: 1800, errore_m: 30, uscita: 'via',
        ...(come === 'picchiata' ? { sgancio_quota_m: 700, intervallo_s: 3 } : {}) });
    if (come !== 'mitraglia') g.carico = caricoPer(loro.id, 'terra') || caricoPer(loro.id, 'nave');
    // si perde quando ne cadono due (uno solo se ne attaccano uno solo)
    const salvi = cose.length - Math.min(quanti, divisi, 2);
    riesce = { tipo: 'tutte', di: [{ tipo: 'attivi', gruppo: 'nemici', al_massimo: 0 }, { tipo: 'ordigni', gruppo: 'nemici', al_massimo: 0 }, { tipo: 'bersagli', elenco: cose, in_piedi: { almeno: salvi + 1 } }] };
    fallisce = { tipo: 'una', di: [caduto, { tipo: 'bersagli', elenco: cose, in_piedi: { al_massimo: salvi } }] };
    stelle = [['Non perdere niente', { tipo: 'bersagli', elenco: cose, in_piedi: { almeno: cose.length } }], bravo];
    segna = ['nemici'];
    testo = 'Difendi l’aeroporto.';
    briefing = [`${quanti} ${loro.nome} puntano sul nostro aeroporto.`, 'Fermali prima che distruggano hangar, aerei e carburante.'];
    titolo = 'Difendi l’aeroporto di';
  } else if (fare === 'affonda') {
    const s = specchio(q, vecchia.p, MARE) || vecchia.p, tipo = scegliNave(nemica, ['trasporto', 'cacciatorpediniere']), carico = caricoPer(io.id, 'nave'), colpi = SGANCI[carico];
    const siluro = carico.startsWith('siluro'), alta = sopra(q, tondo(avantiDestra(s, rotta, -3000, 0)), rotta, siluro ? 500 : 1800, 6000);
    nave('bersaglio', tipo, nemica, s, (rotta + 90) % 360, 8, colpi >= 3 ? 2 : 1);
    tu.carico = carico;
    metti(avantiDestra(s, rotta, -6000, 0), alta, rotta);
    area(avantiDestra(s, rotta, -2500, 0), 13000);
    nemici(avantiDestra(s, rotta, 1500, 1200), Math.max(alta, 1500), (rotta + 180) % 360);
    // finiti gli sganci e niente più in aria, con la nave a galla: non si può più vincere
    doc.inneschi.push({ id: 'a_vuoto', se: { tipo: 'tutte', di: [{ tipo: 'evento', evento: 'SGANCIO', chi: 'giocatore', almeno: colpi }, { tipo: 'ordigni', gruppo: 'giocatore', al_massimo: 0 },
      { tipo: 'vivi', gruppo: 'bersaglio', almeno: 1 }] }, allora: [{ tipo: 'fase', id: 'a_vuoto' }] });
    riesce = { tipo: 'vivi', gruppo: 'bersaglio', al_massimo: 0 };
    fallisce = { tipo: 'una', di: [caduto, { tipo: 'dopo', innesco: 'a_vuoto', secondi: 3 }] };
    segna = ['bersaglio'];
    testo = 'Affonda la nave nemica.';
    briefing = [`In mare c’è ${laNave(tipo)} del nemico.`, siluro ? 'Scendi basso, va’ dritto e lancia il siluro.' : colpi === 1 ? 'Hai una bomba sola: non sprecarla.' : `Hai ${colpi} sganci: non sprecarli.`];
    titolo = `Affonda ${laNave(tipo)} a`;
  } else if (fare === 'terra') {
    const cose = aTerra(nemica, [['hangar_caccia', -150], [parcheggiati(nemica), 20], [parcheggiati(nemica), 140], ['deposito_carburante', 300]]);
    const c = tondo(pistaLunga(o.mappa).centro), carico = caricoPer(io.id, 'terra');
    const s = tondo(avantiDestra(c, rotta, -5500, 0)), alta = sopra(q, s, rotta, io.ruolo === 'picchiatore' ? 2000 : 1100, 7500);
    if (carico) tu.carico = carico;
    metti(s, alta, rotta);
    area(avantiDestra(c, rotta, -2000, 0), 13000);
    doc.contraerea.push({ id: 'flak', parte: nemica, arma: 'flak_76', pos: tondo(avantiDestra(c, rotta, 500, 300)), portata_m: 4000, efficacia: 0.03 },
      { id: 'mitragliere', parte: nemica, arma: 'mitragliere_25', pos: tondo(avantiDestra(c, rotta, -300, -300)), portata_m: 1400, efficacia: 0.04 });
    accendi();
    nemici(avantiDestra(c, rotta, 2500, 1000), alta + 300, (rotta + 180) % 360);
    riesce = { tipo: 'bersagli', elenco: cose, in_piedi: { al_massimo: 0 } };
    segna = cose;
    testo = 'Distruggi tutto ciò che è segnato a terra.';
    briefing = ['Sul campo nemico ci sono un hangar, aerei in fila e il carburante.', carico ? 'Usa le bombe, poi finisci con le armi di bordo.' : 'Passaci sopra basso e mitraglia.'];
    titolo = 'Colpisci il campo di';
  } else if (fare === 'atterra') {
    const pista = pistaLunga(o.mappa), { verso, suolo, capo, soglia, dove } = segniPista(pista, q);
    Object.assign(doc.punti, { soglia, [pista.nome]: dove });
    metti(capo(3500), Math.round(suolo + 320), verso);
    Object.assign(tu, { velocita: 70, manetta: 0.5 });
    area(pista.centro, 12000);
    nemici(avantiDestra(pista.centro, verso, 2000, 2000), Math.round(suolo + 900), (verso + 180) % 360);
    riesce = { tipo: 'tutte', di: [{ tipo: 'a_terra', chi: 'giocatore', dove: pista.nome }] };
    segna = [{ cosa: 'soglia', casa: true }];
    testo = 'Atterra sulla pista e fermati.';
    briefing = ['La pista è davanti a te.', 'Scendi piano sul segno: carrello e freni li muove l’aereo.', quanti ? 'Attento: ci sono caccia nemici sul campo.' : 'Il cielo è tuo.'];
    titolo = 'Atterra a';
  } else {
    const tipo = scegliNave(io.parte, ['portaerei']);
    const { s, verso } = rottaPonte(modello, q) || { s: vecchia.p, verso: rotta };
    nave('portaerei', tipo, io.parte, s, verso, 25, 6);
    metti(avantiDestra(s, verso, -2600, 0), 200, verso);
    Object.assign(tu, { velocita: 70, manetta: 0.5 });
    area(avantiDestra(s, verso, 1000, 0), 12000);
    nemici(avantiDestra(s, verso, 3000, 2500), 1200, (verso + 180) % 360);
    riesce = { tipo: 'tutte', di: [{ tipo: 'a_terra', chi: 'giocatore', dove: 'portaerei' }] };
    fallisce = { tipo: 'una', di: [caduto, { tipo: 'vivi', gruppo: 'portaerei', al_massimo: 0 }] };
    stelle = [['Prendi il cavo al primo tentativo', { tipo: 'non', di: { tipo: 'evento', evento: 'TOCCO', nome: 'mancato', almeno: 1 } }], sano[1]];
    segna = [{ cosa: 'portaerei', casa: true }];
    testo = 'Posati sulla portaerei.';
    briefing = [`${nome(laNave(tipo))} è davanti a te e corre controvento.`, 'Scendi dietro la poppa, piano: carrello, gancio e freni li muove l’aereo.'];
    titolo = `Sul ponte ${dellaNave(tipo)},`;
  }
  if (gregari) doc.gruppi.unshift({ id: 'gregari', tipo: io.id, parte: io.parte, ruolo: 'caccia', quanti: gregari, formazione: 'sezione', esperienza: 'veterano',
    accanto: { a: 'giocatore', scarto: [-60, 40, 0] }, compito: compitoNuovo(doc, 'segui') });
  doc.obiettivi = [{ id: principale.id, genere: 'principale', testo: principale.testo, ...(segna ? { segna } : {}), ...(conta ? { conta } : {}), riesce, fallisce }];
  const vinta = { tipo: 'obiettivo', id: principale.id, stato: 'riuscito' };
  doc.esito = { vittoria: { se: vinta, attesa_s: 8 }, sconfitta: { se: { tipo: 'una', di: [caduto, { tipo: 'obiettivo', id: principale.id, stato: 'fallito' }] }, attesa_s: 5 } };
  doc.stelle = [{ testo: `${id}.stella.1`, se: vinta }, { testo: `${id}.stella.2`, se: stelle[0][1] }, { testo: `${id}.stella.3`, se: stelle[1][1] }];
  const dove = nome(String(doc.ambiente.mappa));
  const testi = {
    [`${id}.titolo`]: (o.titolo || `${titolo} ${dove}`).slice(0, 80),
    [`${id}.luogo`]: `${dove}, ore ${ora(doc.ambiente.ora)}`,
    [`${id}.briefing`]: [...briefing, gregari ? 'Non sei solo: i tuoi gregari ti seguono.' : 'Sei solo.'],
    [principale.testo]: testo,
    [`${id}.stella.1`]: 'Vinci la missione', [`${id}.stella.2`]: stelle[0][0], [`${id}.stella.3`]: stelle[1][0],
    [`${id}.debriefing.vittoria`]: 'Bel lavoro. Missione riuscita.', [`${id}.debriefing.sconfitta`]: 'Stavolta è andata male. Si riprova.',
    [`${id}.fine.vittoria`]: 'Missione compiuta', [`${id}.fine.sconfitta`]: 'Missione fallita', [`${id}.fine.abbattuto`]: 'Ti hanno abbattuto',
    [`${id}.storia`]: 'Questa missione l’hai scritta tu nello studio.',
  };
  return { doc, testi };
}
