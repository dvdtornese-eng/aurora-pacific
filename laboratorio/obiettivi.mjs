// Gli obiettivi di una partita, scelti nella Regia: che cosa si deve fare, a chi, e se serve per vincere. Qui solo dati: la pagina li
// mostra (app.mjs), il gioco li legge come quelli di ogni missione (godot/nucleo/missione/motore_missione.gd), senza niente di suo.
// Il gioco vuole un solo obiettivo «principale»; gli altri sono «dinamico», e quelli che servono per vincere entrano in «esito».
import { distanza } from './modello.mjs';
import { segniPista } from './nuova.mjs';

export const OBIETTIVI_AL_MASSIMO = 6;
const CADUTO = { tipo: 'vivi', gruppo: 'giocatore', al_massimo: 0 };
const nome = x => x.nome || x.id.replaceAll('_', ' ');
const uguali = (a, b) => JSON.stringify(a) === JSON.stringify(b);
const uno = l => l.length === 1 ? l[0] : l;
const dei = (l, m, amici) => (l || []).filter(x => x.parte && (x.parte === m.giocatore.parte) === amici);
const aerei = (m, amici) => dei(m.gruppi, m, amici).map(g => [g.id, `${nome(g)} (${g.quanti} ${g.tipo})`]);
const cose = (l, m, amici) => dei(l, m, amici).map(x => [x.id, nome(x)]);
export const nemici = m => aerei(m, false).map(x => x[0]);
export const aTerra = m => cose(m.bersagli, m, false).map(x => x[0]);
const cosa = (m, id) => (m.bersagli || []).some(b => b.id === id)
  ? { salva: { tipo: 'bersagli', elenco: [id], in_piedi: { almeno: 1 } }, persa: { tipo: 'bersagli', elenco: [id], in_piedi: { al_massimo: 0 } } }
  : { salva: { tipo: 'vivi', gruppo: id, almeno: 1 }, persa: { tipo: 'vivi', gruppo: id, al_massimo: 0 } };
/** una pista dove si arriva senza uscire dall'area di volo */
const dentroArea = (m, p) => distanza(p.centro, [m.area.centro[0], m.area.centro.at(-1)]) + p.lunghezza / 2 + 400 < m.area.raggio_m;
const nessuno = m => [{ tipo: 'attivi', gruppo: uno(nemici(m)), al_massimo: 0 }, { tipo: 'ordigni', gruppo: uno(nemici(m)), al_massimo: 0 }];

/**
 * Ogni cosa che si può chiedere. `chi(m, mappa)` = a chi si può chiedere: [[id, nome]], '*' = tutti; vuoto = qui non si può.
 * `numero` = il campo da scrivere accanto. `fai(m, {chi, n})` = che cosa scrive nell'obiettivo; `frase` = le parole proposte
 */
export const TIPI = {
  abbatti: { nome: 'Abbattere aerei nemici', numero: { nome: 'quanti (0 = tutti)', da: 0, a: 60, parte: 0 },
    chi: m => nemici(m).length ? [['*', 'tutti i nemici'], ...aerei(m, false)] : [],
    fai: (m, { chi, n }) => { const g = chi === '*' ? nemici(m) : [chi]; return { segna: g, riesce: n ? { tipo: 'abbattuti', gruppo: uno(g), almeno: n } : { tipo: 'attivi', gruppo: uno(g), al_massimo: 0 } }; },
    frase: (m, { chi, n }) => n ? `Abbatti almeno ${n} aerei nemici.` : chi === '*' ? 'Abbatti tutti gli aerei nemici.' : 'Abbatti gli aerei segnati.' },
  affonda: { nome: 'Affondare una nave', chi: m => cose(m.navi, m, false),
    fai: (m, { chi }) => ({ segna: [chi], riesce: { tipo: 'vivi', gruppo: chi, al_massimo: 0 } }), frase: () => 'Affonda la nave nemica.' },
  distruggi: { nome: 'Distruggere bersagli a terra', chi: m => aTerra(m).length ? [['*', 'tutto ciò che il nemico ha a terra'], ...cose(m.bersagli, m, false)] : [],
    fai: (m, { chi }) => { const l = chi === '*' ? aTerra(m) : [chi]; return { segna: l, riesce: { tipo: 'bersagli', elenco: l, in_piedi: { al_massimo: 0 } } }; },
    frase: () => 'Distruggi tutto ciò che è segnato a terra.' },
  difendi: { nome: 'Difendere qualcuno', chi: m => nemici(m).length ? [...cose(m.navi, m, true), ...cose(m.bersagli, m, true), ...aerei(m, true)] : [],
    fai: (m, { chi }) => ({ segna: [...nemici(m), chi], riesce: { tipo: 'tutte', di: [...nessuno(m), cosa(m, chi).salva] }, fallisce: { tipo: 'una', di: [CADUTO, cosa(m, chi).persa] } }),
    frase: () => 'Difendi chi è segnato: ferma chi attacca.' },
  raggiungi: { nome: 'Arrivare in un punto', chi: m => Object.keys(m.punti || {}).map(p => [p, `il punto ${p.replaceAll('_', ' ')}`]),
    fai: (m, { chi }) => ({ segna: [chi], riesce: { tipo: 'distanza', a: 'giocatore', b: chi, sotto_m: 600 } }), frase: () => 'Arriva al punto segnato.' },
  resisti: { nome: 'Resistere per un po’', numero: { nome: 'secondi', da: 30, a: 1800, parte: 180 }, chi: m => nemici(m).length ? [['*', 'contro tutti i nemici']] : [],
    fai: (m, { n }) => ({ segna: nemici(m), riesce: { tipo: 'tempo', secondi: n } }), frase: (m, { n }) => `Resisti per ${n} secondi.` },
  posati: { nome: 'Posarsi su una portaerei o su una pista',
    chi: (m, mappa) => [...dei(m.navi, m, true).filter(n => n.classe === 'portaerei').map(n => [n.id, nome(n)]), ...(mappa?.piste || []).filter(p => dentroArea(m, p)).map(p => [p.nome, `la pista ${p.nome.replaceAll('_', ' ')}`])],
    fai: (m, { chi }, r) => {
      const pista = !(m.navi || []).some(n => n.id === chi) && r.mappa?.piste?.find(p => p.nome === chi), segno = pista ? `soglia_${chi}` : chi;
      if (pista) { const s = segniPista(pista, r.quota); Object.assign(m.punti ||= {}, { [segno]: s.soglia, [chi]: s.dove }); }
      return { segna: [{ cosa: segno, casa: true }], riesce: { tipo: 'a_terra', chi: 'giocatore', dove: chi }, ...(pista ? {} : { fallisce: { tipo: 'una', di: [CADUTO, cosa(m, chi).persa] } }) };
    }, frase: () => 'Posati dove è segnato e fermati.' },
};
/** che cosa si può chiedere in questa partita, coi soggetti: [[tipo, nome]] */
export const possibili = (m, mappa) => Object.entries(TIPI).filter(([, t]) => t.chi(m, mappa).length).map(([id, t]) => [id, t.nome]);
const secco = (m, scelta, r) => TIPI[scelta.tipo].fai({ ...m, punti: { ...m.punti } }, scelta, r).riesce;

/** che cosa chiede un obiettivo già scritto: { tipo, chi, n }, o null se è fatto in un modo che qui non si sa scegliere */
export function riconosci(m, o, r = {}) {
  const c = o.riesce, n = c.tipo === 'abbattuti' ? c.almeno : c.tipo === 'tempo' ? c.secondi : 0;
  for (const [tipo, t] of Object.entries(TIPI)) for (const [chi] of t.chi(m, r.mappa))
    if (uguali(secco(m, { tipo, chi, n }, r), c)) return { tipo, chi, n };
  return null;
}

// ---- servire per vincere ----
const lista = (se, tipo) => !se ? [] : se.tipo === tipo ? se.di : [se];
const legato = (id, stato) => ({ tipo: 'obiettivo', id, stato });
const parla = (id, stato) => c => uguali(c, legato(id, stato));
export const principale = m => m.obiettivi.find(o => o.genere === 'principale');
export const serve = (m, id) => lista(m.esito.vittoria.se, 'tutte').some(parla(id, 'riuscito'));
/** l'obiettivo entra fra ciò che serve per vincere (e, fallito, fa perdere) o ne esce */
export function metti_serve(m, id, si) {
  for (const [come, tipo, stato] of [['vittoria', 'tutte', 'riuscito'], ['sconfitta', 'una', 'fallito']]) {
    const l = lista(m.esito[come].se, tipo).filter(c => !parla(id, stato)(c));
    if (si) l.push(legato(id, stato));
    m.esito[come].se = l.length === 1 ? l[0] : { tipo, di: l };
  }
}

/**
 * scrive nell'obiettivo `o` ciò che dice `scelta` {tipo, chi, n}. Ritorna le parole proposte. `r` = { mappa, quota(x, z) }.
 * Cambiare il principale di una missione del gioco cambia anche come finisce: vince chi riesce in tutto ciò che serve
 */
export function scrivi(m, o, scelta, r = {}) {
  const t = TIPI[scelta.tipo], chi = t.chi(m, r.mappa).map(x => x[0]);
  const s = { tipo: scelta.tipo, chi: chi.includes(scelta.chi) ? scelta.chi : chi[0], n: t.numero ? Math.min(t.numero.a, Math.max(t.numero.da, Math.round(scelta.n ?? t.numero.parte))) : 0 };
  const servono = m.obiettivi.filter(x => x !== o && serve(m, x.id)).map(x => x.id);
  const { id, genere, testo, quando } = o;
  for (const k of Object.keys(o)) delete o[k];
  Object.assign(o, { id, genere, testo, ...(quando && { quando }), fallisce: { ...CADUTO } }, structuredClone(t.fai(m, s, r)));
  m.formato = Math.max(m.formato || 1, 22);
  if (genere === 'principale') {
    m.esito.vittoria.se = legato(id, 'riuscito');
    m.esito.sconfitta.se = { tipo: 'una', di: [{ ...CADUTO }, legato(id, 'fallito')] };
    for (const x of servono) metti_serve(m, x, true);
    // chi restava senza bombe perdeva: era del vecchio obiettivo
    if (!JSON.stringify([m.obiettivi, m.esito, m.stelle]).includes('"a_vuoto"')) m.inneschi = m.inneschi.filter(i => i.id !== 'a_vuoto');
  }
  return t.frase(m, s);
}

const mia = chiave => /\.obiettivo\.studio_\d+$/.test(chiave);
/** un obiettivo in più, che serve per vincere; ritorna { o, frase }, o null se non c'è niente da chiedere o sono già tanti */
export function aggiungiObiettivo(m, base, testi, r = {}) {
  // la prima cosa che non si chiede ancora, così il nuovo non ripete quello che c'è
  const chiesti = m.obiettivi.map(o => riconosci(m, o, r)?.tipo), voci = possibili(m, r.mappa).map(x => x[0]), tipo = voci.find(t => !chiesti.includes(t)) || voci[0];
  if (!tipo || m.obiettivi.length >= OBIETTIVI_AL_MASSIMO) return null;
  let n = 1;
  while (m.obiettivi.some(o => o.id === `studio_${n}`) || testi[`${base}.obiettivo.studio_${n}`]) n++;
  const o = { id: `studio_${n}`, genere: 'dinamico', testo: `${base}.obiettivo.studio_${n}` };
  m.obiettivi.push(o);
  const frase = scrivi(m, o, { tipo }, r);
  metti_serve(m, o.id, true);
  return { o, frase };
}
/** toglie un obiettivo in più; falso se una frase alla radio, una stella o un altro obiettivo aspettano lui */
export function togliObiettivo(m, o) {
  const altri = [m.inneschi, m.stelle, m.obiettivi.filter(x => x !== o)], cita = v => !!v && typeof v === 'object' && (v.tipo === 'obiettivo' && v.id === o.id || Object.values(v).some(cita));
  if (o.genere === 'principale' || cita(altri)) return false;
  metti_serve(m, o.id, false);
  m.obiettivi.splice(m.obiettivi.indexOf(o), 1);
  return true;
}

/** «tutti» resta tutti: aggiunto o tolto un nemico, chi chiedeva tutti quelli di prima ({nemici, aTerra}) chiede tutti quelli di adesso */
export const tutti = m => ({ nemici: nemici(m), aTerra: aTerra(m) });
export function tieniTutti(m, prima, r = {}) {
  if (!prima || uguali(prima, tutti(m))) return;
  const finti = (l, ids, altro) => [...dei(l, m, true), ...ids.map(id => ({ id, parte: '?', ...altro }))];
  const ieri = { ...m, gruppi: finti(m.gruppi, prima.nemici, { quanti: 1, tipo: '' }), bersagli: finti(m.bersagli, prima.aTerra) };
  for (const o of m.obiettivi) {
    const s = riconosci(ieri, o, r), t = s && TIPI[s.tipo];
    if (!t || !(s.chi === '*' || s.tipo === 'difendi') || !t.chi(m, r.mappa).some(x => x[0] === s.chi)) continue;
    const { segna, riesce } = t.fai(m, s, r);
    Object.assign(o, { segna, riesce });
  }
}

/** gli obiettivi che parlano di qualcuno che non c'è: [testo] */
export function appesi(m) {
  const ci = new Set(['giocatore', '*nave', '*terra', ...Object.keys(m.punti || {}), ...[m.gruppi, m.navi, m.bersagli].flatMap(l => (l || []).map(x => x.id))]);
  const chi = v => !v || typeof v !== 'object' ? [] : Array.isArray(v) ? v.flatMap(chi) : [...[v.gruppo, v.elenco, v.tipo === 'distanza' ? [v.a, v.b] : [], v.tipo === 'a_terra' ? v.dove : []].flat().filter(x => typeof x === 'string'), ...chi(v.di)];
  return m.obiettivi.flatMap((o, i) => [...new Set([...chi(o.riesce), ...chi(o.fallisce), ...(o.segna || []).map(x => x.cosa ?? x)])].filter(x => !ci.has(x) && x !== 'partenza')
    .map(x => `obiettivo ${i + 1}: parla di «${x.replaceAll('_', ' ')}», che non c’è più`));
}
/** le parole degli obiettivi in più che la partita usa davvero (le altre restano per «Annulla», ma non si scrivono) */
export const paroleUsate = (m, testi) => Object.fromEntries(Object.entries(testi).filter(([k]) => !mia(k) || (m.obiettivi || []).some(o => o.testo === k)));

// ---- la partita in un altro posto ----
/** la pista che la partita usa per posarsi o partire: finché c'è, la partita sta dove sta la pista */
export const pistaUsata = (m, mappa) => (mappa?.piste || []).find(p => { const cita = v => v === p.nome || !!v && typeof v === 'object' && Object.values(v).some(cita); return cita(m); })?.nome;
/**
 * porta tutta la partita altrove: chi gioca finisce in `verso` [x, z] e tutto il resto lo segue, con le stesse distanze.
 * Chi vola sta almeno 300 m sopra il terreno nuovo; ciò che sta a terra o in mare resta all'altezza del suolo
 */
export function spostaTutto(m, da, verso, quota = null) {
  const dx = Math.round(verso[0] - da[0]), dz = Math.round(verso[1] - da[1]);
  const terra = (x, z) => Math.max(0, quota?.(x, z) ?? 0);
  const punto = p => {
    if (!Array.isArray(p) || !p.every(Number.isFinite)) return;
    const z = p.length - 1, prima = terra(p[0], p[z]);
    p[0] += dx; p[z] += dz;
    if (p.length < 3 || (p[1] <= 0 && !prima)) return;
    const sopra = p[1] - prima;
    p[1] = Math.round(sopra < 60 ? terra(p[0], p[z]) + sopra : Math.max(p[1], terra(p[0], p[z]) + 300));
  };
  const gira = v => {
    if (!v || typeof v !== 'object') return;
    for (const [k, x] of Object.entries(v)) {
      if (k === 'pos' || k === 'centro') punto(x);
      else if (k === 'punti' && x) Object.values(x).forEach(punto);      // quelli con un nome, o la strada di un compito
      else if (k === 'rovesci' && Array.isArray(x)) x.forEach(punto);
      else gira(x);
    }
  };
  gira(m);
  return distanza([0, 0], [dx, dz]);
}
