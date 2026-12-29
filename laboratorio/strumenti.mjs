// La barra degli strumenti: che cosa si mette sulla carta, con quale compito, e che cosa scrive nel file. Senza pagina,
// così le prove rimettono ogni cosa e la controllano.
import { genereFile, verso, avantiDestra, inLocale, distanza, leggi } from './modello.mjs';

export const PARTI = { usa: 'Americani', giappone: 'Giapponesi' };
/** i compiti fra cui scegliere, per genere di cosa */
export const COMPITI = {
  ondata: ['picchiata', 'bombarda', 'silura', 'mitraglia'],
  flotta: ['pattuglia', 'sbarca'],
  terra: ['difendi', 'pattuglia', 'attacca'],
  gruppo: ['pattuglia', 'attacca', 'picchiata', 'bombarda', 'silura', 'mitraglia', 'scorta', 'segui', 'rotta'],
};

/** `solo` = in che genere di file ha senso */
export const STRUMENTI = [
  { id: 'sposta', nome: 'Sposta', aiuto: 'Tocca per scegliere, poi trascina per spostare.' },
  { id: 'flotta', nome: 'Flotta', solo: 'battaglia', aiuto: 'Tocca il mare: nasce una flotta con le sue navi.' },
  { id: 'nave', nome: 'Nave', aiuto: 'Tocca il mare. Entra nella flotta più vicina della stessa parte.' },
  { id: 'aeroporto', nome: 'Aeroporto', aiuto: 'Tocca terra: hangar, torre, aerei parcheggiati e carburante. Le piste sono quelle della carta.' },
  { id: 'edificio', nome: 'Edificio', aiuto: 'Tocca terra.' },
  { id: 'cannone', nome: 'Contraerea', aiuto: 'Tocca terra.' },
  { id: 'terra', nome: 'Mezzi a terra', solo: 'battaglia', aiuto: 'Tocca terra. Per lo sbarco tocca la spiaggia: parte dal trasporto più vicino.' },
  { id: 'caccia', nome: 'Caccia', aiuto: 'Tocca il posto da sorvegliare.' },
  { id: 'bombardieri', nome: 'Bombardieri', aiuto: '' },
  { id: 'partenza', nome: 'Partenza', aiuto: 'Tocca dove comincia chi gioca.' },
  { id: 'tutto', nome: 'Sposta tutto', solo: 'missione', aiuto: 'Tocca dove vuoi cominciare: tutta la partita ti segue, con le stesse distanze.' },
  { id: 'punto', nome: 'Punto', aiuto: 'Un posto con un nome, da usare nei compiti.' },
  { id: 'cancella', nome: 'Cancella', aiuto: 'Tocca ciò che va tolto. «Annulla» lo rimette.' },
];

const COMPOSIZIONI = {
  portaerei: { nome: 'portaerei e scorta', usa: ['yorktown', 'minneapolis', 'fletcher', 'fletcher'], giappone: ['akagi', 'tone', 'fubuki', 'fubuki'] },
  corazzate: { nome: 'corazzate', usa: ['ncarolina', 'sdakota', 'fletcher'], giappone: ['haruna', 'haruna', 'fubuki'] },
  incrociatori: { nome: 'incrociatori', usa: ['northampton', 'minneapolis', 'porter'], giappone: ['mogami', 'mogami', 'fubuki'] },
  convoglio: { nome: 'convoglio da sbarco', usa: ['trasporto', 'trasporto', 'petroliera', 'fletcher'], giappone: ['trasporto', 'trasporto', 'petroliera', 'fubuki'] },
};
const POSTI = [[0, 0], [700, 800], [500, -900], [-900, 250]];
const RESISTE = { portaerei: 6, corazzata: 9, incrociatore: 5, cacciatorpediniere: 3 };
const RAGGIO = { hangar_bombardieri: 60, hangar_idrovolanti: 55, hangar_caccia: 45, serbatoi_carburante: 45, aerei_parcheggiati: 45, deposito_carburante: 40, caccia_parcheggiati: 28, torre_controllo: 25 };
/** il carico giusto per compito e parte (i nomi che il gioco già usa) */
const CARICHI = { picchiata: { usa: 'bomba_1000', giappone: 'bomba_250' }, silura: { usa: 'siluro_mk13', giappone: 'siluro_91' }, bombarda: { usa: 'bombe_500_x4', giappone: 'bombe_250_250' }, mitraglia: {} };
export const carico = (compito, parte) => CARICHI[compito]?.[parte];

/** da quale versione del formato delle missioni esiste ciò che la barra scrive (il resto c'è dalla prima): il controllo del gioco lo chiede */
const DAL = { pattuglia: 2, silura: 2, naviga: 2, mitraglia: 3, raffiche: 3 };
const alFormato = (doc, che) => { if (genereFile(doc) === 'missione' && !(doc.formato >= DAL[che])) doc.formato = DAL[che] || doc.formato; };

/** il compito naturale di un aereo, dal suo ruolo */
export const COMPITO_DI = { picchiatore: 'picchiata', silurante: 'silura', bombardiere: 'bombarda', caccia: 'mitraglia' };

/** le scelte di uno strumento: [{ nome, etichetta, valori: [[valore, scritta]] }] */
export function scelte(doc, strumento, parte, cat) {
  const di = l => l.filter(x => x.parte === parte);
  const lista = (nome, etichetta, v) => ({ nome, etichetta, valori: v.map(x => Array.isArray(x) ? x : [x, x.replaceAll('_', ' ')]) });
  if (strumento === 'nave') return [lista('tipo', 'nave', di(cat.navi).map(n => [n.id, `${n.id} (${n.classe})`]))];
  if (strumento === 'flotta') return [lista('composizione', 'fatta di', Object.entries(COMPOSIZIONI).map(([k, v]) => [k, v.nome])), lista('compito', 'compito', COMPITI.flotta)];
  if (strumento === 'edificio') return [lista('tipo', 'edificio', cat.edifici)];
  if (strumento === 'cannone') return [lista('arma', 'arma', ['flak_76', 'mitragliere_127', 'mitragliere_25'])];
  if (strumento === 'terra') return [lista('cosa', 'mezzo', ['carro', 'jeep', 'sbarco']), lista('compito', 'compito', COMPITI.terra)];
  if (strumento === 'caccia') return [lista('tipo', 'aereo', di(cat.aerei).filter(a => a.ruolo === 'caccia').map(a => [a.id, a.nome]))];
  if (strumento === 'bombardieri') return [
    // in testa i tuffatori, poi siluranti, bombardieri e i caccia che portano bombe
    lista('tipo', 'aereo', di(cat.aerei).filter(a => a.ruolo in COMPITO_DI && (a.ruolo !== 'caccia' || ['a6m', 'f6f', 'f4u', 'p47'].includes(a.id)))
      .sort((a, c) => Object.keys(COMPITO_DI).indexOf(a.ruolo) - Object.keys(COMPITO_DI).indexOf(c.ruolo) || (c.id === 'sbd') - (a.id === 'sbd')).map(a => [a.id, a.nome])),
    lista('compito', 'compito', COMPITI.ondata),
    lista('quanti', 'quanti', ['2', '3', '4', '6', '9']),
  ];
  return [];
}

export function nuovoId(doc, base) {
  const usati = new Set([...JSON.stringify(doc).matchAll(/"id":"([^"]+)"/g)].map(m => m[1]));
  for (const k of Object.keys(doc.punti || {})) usati.add(k);
  let n = 2, id = base;
  while (usati.has(id)) id = `${base}_${n++}`;
  return id;
}

const centroDi = f => { const a = f.punto || f.largo || f.inizio; return [a[0], a[a.length - 1]]; };
const tondo = p => p.map(Math.round);
const rottaVerso = (a, b) => Math.round((Math.atan2(b[0] - a[0], a[1] - b[1]) * 180 / Math.PI + 360) % 360);
const classeDi = (cat, tipo) => cat.navi.find(n => n.id === tipo)?.classe || 'cacciatorpediniere';

/** la pista entro `m` metri dal posto, con la sua rotta */
export function pistaVicina(mappa, p, m = 800) {
  let meglio = null;
  for (const q of mappa?.piste || []) {
    const [dx, dz] = q.direzione, t = Math.max(-q.lunghezza / 2, Math.min(q.lunghezza / 2, (p[0] - q.centro[0]) * dx + (p[1] - q.centro[1]) * dz));
    const d = distanza(p, [q.centro[0] + dx * t, q.centro[1] + dz * t]);
    if (d < m) { m = d; meglio = { nome: q.nome, rotta: rottaVerso([0, 0], q.direzione), distanza: d }; }
  }
  return meglio;
}

function nuovaNave(doc, cat, tipo, extra) {
  const classe = classeDi(cat, tipo);
  return { id: nuovoId(doc, tipo), tipo, classe, ...extra, resiste: RESISTE[classe] || 3 };
}

/** una flotta nuova, con la base dalla parte lontana dal centro della battaglia */
function nuovaFlotta(doc, cat, parte, p, compito, composizione) {
  const c = doc.area?.centro || [0, 0], fuori = rottaVerso([c[0], c[c.length - 1]], p);
  const via = m => tondo(avantiDestra(p, fuori, m, 0));
  const rotta = (fuori + 90) % 360;
  const f = { id: nuovoId(doc, 'flotta'), nome: COMPOSIZIONI[composizione].nome[0].toUpperCase() + COMPOSIZIONI[composizione].nome.slice(1), parte, compito,
    ...(compito === 'sbarca' ? { largo: tondo(p) } : { punto: tondo(p), raggio_m: 1800 }), inizio: tondo(p), rotta, nodi: compito === 'sbarca' ? 18 : 16,
    base: via(3000), rinascono: [tondo(avantiDestra(p, fuori, 4500, 1500)), tondo(avantiDestra(p, fuori, 4500, -1500))], rinasce_s: 150, navi: [] };
  doc.flotte.push(f);
  COMPOSIZIONI[composizione][parte].filter(t => cat.navi.some(n => n.id === t)).forEach((t, i) => {
    const n = nuovaNave(doc, cat, t, { posto: POSTI[i] });
    f.navi.push(n);
  });
  return f;
}

function edificio(doc, parte, tipo, p, rotta, gruppo) {
  const b = genereFile(doc) === 'battaglia';
  const e = { id: nuovoId(doc, tipo), ...(b ? { gruppo } : {}), parte, tipo, pos: tondo(p), rotta, raggio_m: RAGGIO[tipo] || 35,
    bombe_per_cadere: tipo.startsWith('hangar') || tipo === 'serbatoi_carburante' ? 2 : 1, raffiche_per_cadere: 3, brucia: /carburante|hangar|serbatoi|munizioni/.test(tipo) ? 'nero' : 'medio' };
  alFormato(doc, 'raffiche');
  (doc[b ? 'edifici' : 'bersagli'] ||= []).push(e);
  return e;
}

/** dentro l'area di volo di una missione (e nel quadrato di 60 km che il gioco sa disegnare) */
export function inArea(doc, p, margine = 0) {
  const a = doc.area;
  if (Math.max(Math.abs(p[0]), Math.abs(p[1])) > 30000 - margine) return false;
  return !a || distanza(p, [a.centro[0], a.centro[a.centro.length - 1]]) <= a.raggio_m - margine;
}
/** l'area di volo più grande che una missione della campagna usa: fin qui si allarga da sola quando si mette qualcosa più in là */
export const AREA_AL_MASSIMO = 26000;
const LONTANO = 'Qui è troppo lontano: l’area di volo di una missione arriva a 26 km dal suo centro.';
/** in una missione tutto sta nell'area di volo (fuori il gioco non lo vede). Toccando poco più in là l'area si allarga e
 *  `fa()` ci mette ciò che deve; se non si può, resta com'era */
function nellArea(doc, p, fa) {
  if (genereFile(doc) !== 'missione' || inArea(doc, p)) return fa();
  const a = doc.area, raggio = Math.ceil((distanza(p, [a.centro[0], a.centro.at(-1)]) + 1000) / 1000) * 1000;
  if (raggio > AREA_AL_MASSIMO || Math.max(Math.abs(p[0]), Math.abs(p[1])) > 30000) return { no: LONTANO };
  const prima = a.raggio_m;
  a.raggio_m = raggio;
  const r = fa();
  if (r.no) a.raggio_m = prima;
  else r.detto = 'Ho allargato l’area di volo fin lì.';
  return r;
}
/** il posto più vicino a `p` che sta nell'area */
function dentro(doc, p) {
  const a = doc.area, c = a ? [a.centro[0], a.centro[a.centro.length - 1]] : [0, 0];
  let q = [...p];
  for (let i = 0; i < 20 && !inArea(doc, q, 200); i++) q = [c[0] + (q[0] - c[0]) * .9, c[1] + (q[1] - c[1]) * .9];
  return q;
}
/** una batteria nasce spenta: se nessun innesco accende tutte le batterie, ne nasce uno che accende questa dopo pochi secondi */
function accendi(doc, id) {
  if ((doc.inneschi || []).some(i => i.allora?.some(a => a.tipo === 'contraerea' && a.stato === 'fuoco' && (!a.elenco || a.elenco.includes(id))))) return;
  (doc.inneschi ||= []).push({ id: nuovoId(doc, 'batterie'), se: { tipo: 'tempo', secondi: 5 }, allora: [{ tipo: 'contraerea', stato: 'fuoco', elenco: [id] }] });
}

/** il posto a terra più vicino a `p`, lontano almeno 70 m da quelli già presi; `p` se non ce n'è (o non si sa dov'è la terra) */
function aTerra(quota, p, presi) {
  if (!quota) return p;
  const va = q => quota(q[0], q[1]) > 0.5 && presi.every(x => distanza(x, q) >= 70);
  for (let r = 0; r <= 600; r += 40) for (let a = 0; a < (r ? 16 : 1); a++) {
    const q = [p[0] + r * Math.cos(a * Math.PI / 8), p[1] + r * Math.sin(a * Math.PI / 8)];
    if (va(q)) return tondo(q);
  }
  return p;
}

/** un posto con nome, nuovo, per chi ne ha bisogno */
function punto(doc, base, p, quota) {
  const nome = nuovoId(doc, base);
  (doc.punti ||= {})[nome] = [Math.round(p[0]), quota, Math.round(p[1])];
  return nome;
}

/**
 * Mette sulla carta ciò che lo strumento dice, in `p` = [x, z]. Ritorna { dati } (l'oggetto scritto nel documento) oppure { no: perché }.
 * `o` = { parte, ...scelte }, `ctx` = { cat, mappa }
 */
export const aggiungi = (doc, strumento, o, p, ctx) => nellArea(doc, p, () => posa(doc, strumento, o, p, ctx));
function posa(doc, strumento, o, p, { cat, mappa, quota }) {
  const b = genereFile(doc) === 'battaglia', parte = o.parte, q = tondo(p);
  if (strumento === 'flotta') return { dati: nuovaFlotta(doc, cat, parte, p, o.compito || 'pattuglia', o.composizione || 'portaerei') };
  if (strumento === 'nave') {
    if (!b) {
      alFormato(doc, 'naviga');
      const n = nuovaNave(doc, cat, o.tipo, { parte, pos: [q[0], 0, q[1]], rotta: 0, nodi: 15, compito: { tipo: 'naviga', schiva_m: 0 } });
      (doc.navi ||= []).push(n);
      return { dati: n };
    }
    const vicine = doc.flotte.filter(f => f.parte === parte && distanza(centroDi(f), p) < 5000).sort((a, c) => distanza(centroDi(a), p) - distanza(centroDi(c), p));
    const f = vicine[0] || nuovaFlotta(doc, cat, parte, p, 'pattuglia', 'portaerei');
    if (!vicine[0]) f.navi.length = 0;
    const n = nuovaNave(doc, cat, o.tipo, { posto: inLocale([f.inizio[0], f.inizio[1]], f.rotta, p) });
    f.navi.push(n);
    return { dati: n };
  }
  const pista = pistaVicina(mappa, p);
  const gruppoCase = pistaVicina(mappa, p, 1200) ? 'aeroporto' : 'stazioni';
  if (strumento === 'edificio') return { dati: edificio(doc, parte, o.tipo, p, pista?.rotta ?? 0, gruppoCase) };
  if (strumento === 'aeroporto') {
    // [tipo, avanti, a destra] lungo la pista vicina, se c'è
    const presi = [];
    const messi = [['hangar_caccia', 0, 0], ['torre_controllo', 110, 0], ['caccia_parcheggiati', -100, 0], ['caccia_parcheggiati', -170, 0], ['deposito_carburante', 200, 30]]
      .map(([tipo, a, d]) => {
        const posto = aTerra(quota, avantiDestra(p, pista?.rotta ?? 90, a, d), presi);   // su un'isola stretta ciò che finirebbe in acqua rientra
        presi.push(posto);
        return edificio(doc, parte, tipo, posto, pista?.rotta ?? 90, 'aeroporto');
      });
    return { dati: messi[0] };
  }
  if (strumento === 'cannone') {
    // un pezzo in più tira come quelli già lì (portata, precisione, pausa fra le raffiche): lo scenario del gioco decide quanto
    const { portata_m, efficacia, respiro } = (b ? doc.cannoni : doc.contraerea)?.find(x => x.arma === o.arma) || {};
    const c = { id: nuovoId(doc, o.arma), parte, arma: o.arma, pos: q, portata_m: portata_m ?? (o.arma === 'flak_76' ? 4500 : 1500), efficacia: efficacia ?? .04,
      ...(respiro !== undefined && { respiro }) };
    (doc[b ? 'cannoni' : 'contraerea'] ||= []).push(c);
    if (!b) accendi(doc, c.id);
    return { dati: c };
  }
  if (strumento === 'terra') {
    if (o.cosa !== 'sbarco') {
      const v = { id: nuovoId(doc, o.cosa), parte, cosa: o.cosa, quanti: 2, punto: punto(doc, 'reparto', p, 0), compito: o.compito, raggio_m: 250, sparsi_m: 200, rinasce_s: 70 };
      (doc.a_terra ||= []).push(v);
      return { dati: v };
    }
    const trasporti = doc.flotte.filter(f => f.parte === parte).flatMap(f => f.navi.filter(n => n.classe === 'trasporto').map(n => ({ n, d: distanza(centroDi(f), p) })));
    if (!trasporti.length) return { no: 'Per lo sbarco serve prima un convoglio: mettilo con «Flotta».' };
    const da = trasporti.sort((a, c) => a.d - c.d)[0].n.id;
    const spiaggia = punto(doc, 'spiaggia', p, 0), scesi = nuovoId(doc, 'sbarcati');
    const meta = leggi(doc).oggetti.filter(x => x.genere === 'edificio' && x.parte !== parte).map(x => x.pos()).sort((a, c) => distanza(a, p) - distanza(c, p))[0] || [p[0], p[1] - 300];
    const dentro = punto(doc, 'entroterra', meta, 0);
    const v = { id: nuovoId(doc, 'mezzi'), parte, cosa: 'sbarco', quanti: 3, da, punto: spiaggia, porta: [scesi], ondate: 4, ogni_s: 18, fila_intera: true };
    (doc.a_terra ||= []).push(v, { id: scesi, parte, cosa: 'carro', quanti: 4, subito: 0, da: spiaggia, punto: dentro, compito: 'attacca', raggio_m: 200, sparsi_m: 60, distrugge_entro_m: 500 });
    return { dati: v };
  }
  if (strumento === 'caccia') {
    if (!b) {
      const g = { id: nuovoId(doc, 'caccia'), tipo: o.tipo, parte, ruolo: 'caccia', quanti: 2, formazione: 'sezione', esperienza: 'normale', pos: [q[0], 1500, q[1]], rotta: 0, velocita: 100,
        compito: compitoNuovo(doc, 'pattuglia', {}, p),
        // i caccia dalla parte di chi gioca ascoltano gli ordini: chi ha un posto da sorvegliare no
        ...(parte === doc.giocatore.parte ? { obbedisce: false } : {}) };
      doc.gruppi.push(g);
      return { dati: g };
    }
    // da dove salgono: le portaerei della stessa parte lì attorno, se no le piste vicine, se no la portaerei più vicina
    const ponti = doc.flotte.filter(f => f.parte === parte).flatMap(f => f.navi.filter(n => n.classe === 'portaerei').map(n => ({ id: n.id, d: distanza(centroDi(f), p) }))).sort((a, c) => a.d - c.d);
    let da = ponti.filter(x => x.d < 6000).map(x => x.id);
    if (!da.length && pistaVicina(mappa, p, 6000)) da = [pistaVicina(mappa, p, 6000).nome];
    if (!da.length && ponti[0]) da = [ponti[0].id];
    if (!da.length) return { no: 'Per i caccia serve una portaerei della stessa parte, o una pista vicina.' };
    const v = { id: nuovoId(doc, `caccia_${parte}`), parte, tipo: o.tipo, da, dove: punto(doc, 'ronda', p, 500), raggio_m: 1500, quanti: [2, .25, 4], pausa_s: [10, 20] };
    (doc.ronde ||= []).push(v);
    return { dati: v };
  }
  if (strumento === 'partenza') {
    if (!b) { const g = doc.giocatore; delete g.sul_ponte; delete g.accanto; g.pos = [q[0], g.pos?.[1] ?? 500, q[1]]; g.rotta ??= 0; return { dati: g }; }
    const v = ((doc.partenza ||= {})[parte] ||= { pos: [0, 500, 0], rotta: 0 });
    v.pos = [q[0], v.pos[1], q[1]];
    return { dati: v };
  }
  if (strumento === 'punto') { const n = punto(doc, 'punto', p, 450); return { dati: doc.punti[n] }; }
  return { no: 'Questo strumento non mette niente.' };
}

/** toccando la carta mentre si prepara un'ondata: che cos'è l'oggetto toccato per chi la manda */
export function ruoloNelCollegamento(o, parte) {
  if (o.genere === 'pista') return 'da';
  if (o.genere === 'nave') return o.parte !== parte ? 'bersagli' : o.classe === 'portaerei' ? 'da' : null;
  if (o.genere === 'edificio') return o.parte !== parte ? 'bersagli' : null;
  return null;
}

/** l'ondata (o, in una missione, il gruppo) con quello che si è scelto sulla carta */
export const nuovoAttacco = (doc, o, da, bersagli, ctx) => o.pos && bersagli.length ? nellArea(doc, o.pos, () => attacco(doc, o, da, bersagli, ctx)) : attacco(doc, o, da, bersagli, ctx);
function attacco(doc, o, da, bersagli, { cat, mappa }) {
  const parte = o.parte, compito = o.compito, tipo = o.tipo, quanti = +o.quanti || 3, b = genereFile(doc) === 'battaglia';
  if (!bersagli.length) return { no: 'Tocca almeno un bersaglio nemico (nave o edificio).' };
  const carica = carico(compito, parte);
  const quota = { picchiata: 2500, bombarda: 760, silura: 420, mitraglia: 420 }[compito];
  const oggetti = leggi(doc, mappa).oggetti;
  const colpito = oggetti.find(x => x.dati.id === bersagli[0]);
  if (b) {
    if (!da.length) return { no: 'Tocca da dove partono: una portaerei della stessa parte o una pista.' };
    const w = { id: nuovoId(doc, `${tipo}_${compito}`), compito, contro: colpito?.genere === 'nave' ? 'navi' : colpito?.dati.gruppo || 'stazioni', bersagli, da, tipo,
      ...(carica ? { carico: carica } : {}), quanti: [quanti, .3, quanti + 2], quota_m: quota,
      ...(compito === 'bombarda' ? { per_bersaglio: 2, errore_m: 50 } : {}), ...(compito === 'mitraglia' ? { dura_s: 80 } : {}) };
    (((doc.ondate ||= {})[parte] ||= { prima_s: 0, ogni_s: 80, in_volo_insieme: 2, giro: [] }).giro ||= []).push(w);
    return { dati: w };
  }
  // in una missione: un gruppo già in volo sopra il posto toccato (o sopra la prima nave di partenza), rivolto al bersaglio
  const inizio = o.pos || oggetti.find(x => x.dati.id === da[0])?.pos();
  if (!inizio) return { no: 'Tocca il mare dove compaiono, poi i bersagli.' };
  if (!inArea(doc, inizio)) return { no: 'Gli aerei comparirebbero fuori dall’area di volo: tocca il mare più vicino.' };
  const meta = colpito.pos(), via = tondo(dentro(doc, avantiDestra(inizio, rottaVerso(meta, inizio), 4000, 0)));
  // gli aerei si dividono in parti uguali fra i bersagli
  const per = Math.ceil(quanti / bersagli.length), tutti = ['picchiata', 'bombarda', 'silura'].includes(compito) ? per * bersagli.length : quanti;
  const vecchio = { bersagli, uscita: punto(doc, 'uscita', via, quota), rotta: rottaVerso(inizio, meta), per };
  const g = { id: nuovoId(doc, `${tipo}_${compito}`), tipo, parte, ruolo: cat.aerei.find(a => a.id === tipo)?.ruolo || 'bombardiere', quanti: tutti,
    formazione: { silura: 'siluranti_linea', bombarda: 'chutai' }[compito] || 'vic', esperienza: 'normale', pos: [Math.round(inizio[0]), quota, Math.round(inizio[1])], rotta: rottaVerso(inizio, meta), velocita: 90,
    ...(carica ? { carico: carica } : {}), compito: compitoNuovo(doc, compito, vecchio, inizio) };
  doc.gruppi.push(g);
  return { dati: g };
}

/**
 * Il compito di un gruppo di una missione, con tutti i campi che il gioco vuole. `c` = il compito di prima (se ne tiene ciò che vale
 * ancora), `posto` = [x, z] del gruppo. Uscita e centro sono nomi di posti: se mancano nascono nei `punti` della missione.
 */
export function compitoNuovo(doc, tipo, c = {}, posto = [0, 0]) {
  const nome = (v, base, quota) => typeof v === 'string' && doc.punti?.[v] ? v : punto(doc, base, posto, quota);
  const bersagli = c.bersagli || [], per = n => c.per || c.aerei_per_bersaglio || n;
  const tutti = {
    picchiata: () => ({ bersagli, aerei_per_bersaglio: per(2), separa_a_m: 1500, sgancio_quota_m: 600, intervallo_s: 4, errore_m: 45, uscita: nome(c.uscita, 'uscita', 500) }),
    bombarda: () => ({ bersagli, aerei_per_bersaglio: per(3), separa_a_m: 0, errore_m: 80, uscita: nome(c.uscita, 'uscita', 800) }),
    silura: () => ({ bersagli, aerei_per_bersaglio: per(2), separa_a_m: 3200, uscita: nome(c.uscita, 'uscita', 400) }),
    mitraglia: () => ({ bersagli, rotta: c.rotta ?? 0, giro: 'sinistra', quota_m: 120, ogni_s: 60 }),
    pattuglia: () => ({ centro: nome(c.centro, 'ronda', 1500), raggio_m: 1500, ingaggia_m: 3000 }),
    attacca: () => ({ gruppi: c.gruppi || ['giocatore'], stile: 'duello' }),
    scorta: () => ({ gruppo: c.gruppo || 'giocatore', scarto: [-200, 90, 220], ingaggia_m: 2400 }),
    segui: () => ({ capo: c.capo || 'giocatore', scarto: [-140, 50, 5] }),
    rotta: () => ({ punti: c.punti || [[Math.round(posto[0]), 800, Math.round(posto[1])]], poi: 'gira' }),
  };
  const nuovo = { tipo, ...tutti[tipo]() };
  alFormato(doc, tipo);
  // chi si mitraglia deve dire quante raffiche regge
  if (tipo === 'mitraglia') for (const id of bersagli) { const b = doc.bersagli?.find(x => x.id === id); if (b && !(b.raffiche_per_cadere >= 1)) { b.raffiche_per_cadere = 3; alFormato(doc, 'raffiche'); } }
  return nuovo;
}
