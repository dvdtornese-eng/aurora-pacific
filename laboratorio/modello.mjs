// Da un file di scenario (dati/modi: flotte, ondate…) o da una missione della campagna (gruppi, navi…) agli oggetti
// che stanno sulla mappa, e ritorno. Lo usano la pagina del laboratorio e i comandi da terminale.
// x est, z sud, metri; rotta in gradi bussola (0 = nord).

export const verso = g => [Math.sin(g * Math.PI / 180), -Math.cos(g * Math.PI / 180)];
/** il punto `a` metri avanti e `d` a destra di p, con la prua a `rotta` */
export const avantiDestra = (p, rotta, a, d) => { const f = verso(rotta), r = verso(rotta + 90); return [p[0] + f[0] * a + r[0] * d, p[1] + f[1] * a + r[1] * d]; };
export const inLocale = (p, rotta, q) => { const dx = q[0] - p[0], dz = q[1] - p[1], f = verso(rotta), r = verso(rotta + 90); return [Math.round(dx * f[0] + dz * f[1]), Math.round(dx * r[0] + dz * r[1])]; };
const xz = a => a.length === 3 ? [a[0], a[2]] : [a[0], a[1]];
const metti = (a, x, z) => { a[0] = Math.round(x); a[a.length === 3 ? 2 : 1] = Math.round(z); };
export const distanza = (a, b) => Math.hypot(a[0] - b[0], a[1] - b[1]);
/** una bozza dello studio è un involucro: { studio: 1, titolo, base, missione | scenario }. Il resto lavora su ciò che sta dentro */
export const contenuto = d => d?.studio ? d.scenario || d.missione : d;     // lo scenario porta una «missione» vuota: il sito la vuole

export const genereFile = d => Array.isArray(d.flotte) ? 'battaglia' : Array.isArray(d.gruppi) ? 'missione' : null;

/** un oggetto della mappa. `pos()` legge dal file, `sposta(x, z)` ci scrive; `dove` è la strada nel file */
function og(genere, dove, dati, nome, parte, pos, sposta, altro = {}) {
  return { genere, dove, dati, nome, parte: parte || '', pos, sposta, ...altro };
}
const fisso = (genere, dove, dati, nome, parte, chiave = 'pos', altro = {}) =>
  og(genere, dove, dati, nome, parte, () => xz(dati[chiave]), (x, z) => metti(dati[chiave], x, z), altro);

/** tutto ciò che ha un posto, più le frecce (chi va dove) */
export function leggi(d, mappa = null) {
  return genereFile(d) === 'battaglia' ? battaglia(d, mappa) : missione(d, mappa);
}

function puntiComuni(d, out) {
  for (const [n, p] of Object.entries(d.punti || {}))
    out.push(og('punto', ['punti', n], p, n, '', () => xz(p), (x, z) => metti(p, x, z)));
  if (d.area) out.push(og('area', ['area'], d.area, 'area di volo', '', () => xz(d.area.centro), (x, z) => metti(d.area.centro, x, z), { raggio: d.area.raggio_m }));
}

function battaglia(d, mappa) {
  const out = [], frecce = [], punti = d.punti || {};
  const pista = n => mappa?.piste?.find(p => p.nome === n)?.centro;
  const dovePunto = n => punti[n] ? xz(punti[n]) : null;

  d.flotte.forEach((f, i) => {
    const centro = f.punto ? 'punto' : f.largo ? 'largo' : 'inizio';
    out.push(og('flotta', ['flotte', i], f, f.nome || f.id, f.parte, () => xz(f[centro]), (x, z) => {
      const [x0, z0] = xz(f[centro]);
      for (const p of [f.punto, f.largo, f.inizio, f.base, ...(f.rinascono || [])]) if (p) metti(p, xz(p)[0] + x - x0, xz(p)[1] + z - z0);
    }, { raggio: f.raggio_m, rotta: f.rotta }));
    f.navi.forEach((n, j) => out.push(og('nave', ['flotte', i, 'navi', j], n, n.id, f.parte,
      () => avantiDestra(xz(f.inizio), f.rotta, ...(n.posto || [0, 0])),
      (x, z) => { n.posto = inLocale(xz(f.inizio), f.rotta, [x, z]); }, { rotta: f.rotta, tipo: n.tipo, classe: n.classe })));
  });
  (d.edifici || []).forEach((e, i) => out.push(fisso('edificio', ['edifici', i], e, e.id, e.parte, 'pos', { tipo: e.tipo, rotta: e.rotta })));
  (d.cannoni || []).forEach((c, i) => c.pos && out.push(fisso('cannone', ['cannoni', i], c, c.id, c.parte, 'pos', { tipo: c.arma, raggio: c.portata_m })));
  // chi è legato a un punto con un nome: trascinarlo sposta il punto, e con lui tutti quelli che lo usano
  const alPunto = (genere, dove, v, chiave, altro) => {
    const p = punti[v[chiave]];
    if (p) out.push(og(genere, dove, v, v.id, v.parte, () => xz(p), (x, z) => metti(p, x, z), { ...altro, punto: v[chiave] }));
  };
  (d.a_terra || []).forEach((v, i) => alPunto('terra', ['a_terra', i], v, 'punto', { tipo: v.cosa }));
  (d.ronde || []).forEach((v, i) => alPunto('ronda', ['ronde', i], v, 'dove', { tipo: v.tipo, raggio: v.raggio_m }));
  for (const [parte, p] of Object.entries(d.partenza || {}))
    if (p.pos) out.push(fisso('partenza', ['partenza', parte], p, `partenza ${parte}`, parte, 'pos', { rotta: p.rotta }));
  puntiComuni(d, out);

  const posDi = id => out.find(o => (o.genere === 'nave' || o.genere === 'edificio') && o.dati.id === id)?.pos() || pista(id) || dovePunto(id);
  for (const [parte, l] of Object.entries(d.ondate || {}))
    (l.giro || []).forEach((w, k) => {
      for (const da of w.da || []) for (const b of w.bersagli || []) {
        const a = posDi(da), z = posDi(b);
        if (a && z) frecce.push({ parte, ondata: ['ondate', parte, 'giro', k], da: a, a: z, nome: w.id });
      }
    });
  return { oggetti: out, frecce };
}

function missione(d, mappa) {
  const out = [], frecce = [];
  const chi = () => [d.giocatore, ...d.gruppi, ...(d.navi || [])].filter(Boolean);
  const trova = id => id === 'giocatore' ? d.giocatore : chi().find(g => g.id === id);
  // come Campagna.partenza(): la sua posizione, la nave su cui sta, o accanto a chi ne ha una
  const partenza = (g, visti = new Set()) => {
    if (!g || visti.has(g)) return null;
    visti.add(g);
    if (g.pos) return xz(g.pos);
    if (g.sul_ponte) return partenza(trova(g.sul_ponte.nave), visti);
    const capo = trova(g.accanto?.a), p = partenza(capo, visti);
    return p && avantiDestra(p, rottaDi(capo), g.accanto.scarto[0], g.accanto.scarto[1]);
  };
  const rottaDi = (g, n = 0) => g?.rotta ?? (n < 5 ? rottaDi(trova(g?.sul_ponte?.nave ?? g?.accanto?.a), n + 1) : 0) ?? 0;
  const aereo = (dove, g, nome, genere) => {
    if (!partenza(g)) return;
    out.push(og(genere, dove, g, nome, g.parte, () => partenza(g), (x, z) => {
      if (g.pos) metti(g.pos, x, z);
      else if (g.accanto) { const capo = trova(g.accanto.a); [g.accanto.scarto[0], g.accanto.scarto[1]] = inLocale(partenza(capo), rottaDi(capo), [x, z]); }
    }, { rotta: rottaDi(g), tipo: g.tipo, attesa: !!g.in_attesa, legato: g.sul_ponte ? `sul ponte di ${g.sul_ponte.nave}` : '' }));
  };
  (d.navi || []).forEach((n, i) => out.push(fisso('nave', ['navi', i], n, n.id, n.parte, 'pos', { tipo: n.tipo, classe: n.classe, rotta: n.rotta })));
  if (d.giocatore) aereo(['giocatore'], d.giocatore, 'giocatore', 'partenza');
  d.gruppi.forEach((g, i) => aereo(['gruppi', i], g, g.id, 'aereo'));
  (d.bersagli || []).forEach((e, i) => out.push(fisso('edificio', ['bersagli', i], e, e.id, e.parte, 'pos', { tipo: e.tipo, rotta: e.rotta })));
  (d.contraerea || []).forEach((c, i) => {
    if (c.pos) out.push(fisso('cannone', ['contraerea', i], c, c.id, c.parte, 'pos', { tipo: c.arma, raggio: c.portata_m }));
  });
  (d.ambiente?.fumi || []).forEach((f, i) => out.push(fisso('fumo', ['ambiente', 'fumi', i], f, `fumo ${i + 1}`, '', 'pos', { tipo: f.tipo })));
  puntiComuni(d, out);

  const posDi = id => {
    const o = out.find(x => x.dati === trova(id) || (x.genere === 'edificio' && x.dati.id === id));
    return o ? o.pos() : d.punti?.[id] ? xz(d.punti[id]) : null;
  };
  const qui = v => Array.isArray(v) ? xz(v) : posDi(v);
  d.gruppi.forEach((g, i) => {
    const c = g.compito, da = partenza(g);
    if (!c || !da) return;
    const freccia = a => a && frecce.push({ parte: g.parte, ondata: ['gruppi', i], da, a, nome: `${g.id}: ${c.tipo}` });
    if (c.tipo === 'rotta') (c.punti || []).reduce((prima, p) => { const q = qui(p); if (q) frecce.push({ parte: g.parte, ondata: ['gruppi', i], da: prima, a: q, nome: '' }); return q || prima; }, da);
    else if (c.bersagli) c.bersagli.forEach(b => freccia(posDi(b)));
    else if (c.gruppi) c.gruppi.forEach(b => freccia(posDi(b)));
    else if (c.centro) freccia(qui(c.centro));
    else if (c.gruppo) freccia(posDi(c.gruppo));
  });
  return { oggetti: out, frecce };
}

/**
 * Ciò che non torna. `risorse` = { navi, aerei, edifici, terra, armi: [nomi], mappa: {piste}, quota(x, z), velocita(tipo) }.
 * «errore» = il gioco si romperebbe; «avviso» = da guardare.
 */
export function controlla(d, r = {}) {
  const tipoFile = genereFile(d);
  if (!tipoFile) return [{ grado: 'errore', testo: 'non è né uno scenario (flotte) né una missione (gruppi)' }];
  const out = [], dice = (grado, testo) => out.push({ grado, testo });
  const { oggetti } = leggi(d, r.mappa);
  // un modello che manca va bene se la missione dice chi ne fa le veci («ripiego_modelli»); il fumogeno segna solo un punto
  const ha = (elenco, x) => !r[elenco] || x === 'fumogeno' || r[elenco].includes(x) || r[elenco].includes(d.ripiego_modelli?.[x]);
  const visti = new Map();
  for (const o of oggetti) {
    if (['punto', 'area', 'partenza', 'fumo'].includes(o.genere)) continue;
    const id = o.dati.id;
    if (id) visti.set(id, (visti.get(id) || 0) + 1);
    const [x, z] = o.pos();
    if (!Number.isFinite(x + z)) dice('errore', `${o.nome}: posizione mancante`);
    if (Math.max(Math.abs(x), Math.abs(z)) > 80000) dice('errore', `${o.nome}: a più di 80 km dal centro della carta`);
    if (o.genere === 'nave' && !ha('navi', o.tipo)) dice('errore', `${o.nome}: la nave «${o.tipo}» non c'è in mezzi/navi`);
    if (o.genere === 'edificio' && !ha('edifici', o.tipo)) dice('errore', `${o.nome}: l'edificio «${o.tipo}» non c'è in mezzi/edifici`);
    if (o.genere === 'aereo' && !ha('aerei', o.tipo)) dice('errore', `${o.nome}: l'aereo «${o.tipo}» non ha i dati`);
    if (!r.quota) continue;
    const terra = r.quota(x, z) > 0.3;
    if (o.genere === 'nave' && terra) dice('avviso', `${o.nome}: la nave è sulla terraferma`);
    if (o.genere === 'edificio' && !terra && !/in_porto|ammarato/.test(o.tipo)) dice('avviso', `${o.nome}: l'edificio è in acqua`);
    if (o.genere === 'cannone' && !terra) dice('avviso', `${o.nome}: il cannone è in acqua`);
  }
  if (tipoFile === 'missione') {
    // chi un compito nomina deve esserci: navi, edifici o gruppi
    const nomi = new Set(['giocatore', ...[...(d.gruppi || []), ...(d.navi || []), ...(d.bersagli || []), ...(d.contraerea || [])].map(x => x.id)]);
    for (const g of d.gruppi) for (const b of [...(g.compito?.bersagli || []), ...(g.compito?.gruppi || []), g.compito?.gruppo, g.compito?.capo].filter(Boolean))
      if (!nomi.has(b)) dice('errore', `${g.id}: nel compito c'è «${b}», che non esiste`);
    return out;
  }

  const navi = new Map(d.flotte.flatMap(f => f.navi.map(n => [n.id, f])));
  const edifici = new Map((d.edifici || []).map(e => [e.id, e]));
  const piste = r.mappa?.piste?.map(p => p.nome) || [];
  const punti = d.punti || {};
  for (const [id, n] of visti) if (n > 1) dice('errore', `due oggetti si chiamano «${id}»`);
  const sorgente = (s, parte, di) => {
    if (navi.has(s)) { if (navi.get(s).parte !== parte) dice('errore', `${di}: parte da «${s}», che è del nemico`); }
    else if (r.mappa && !piste.includes(s)) dice('errore', `${di}: «${s}» non è né una nave né una pista`);
  };
  // «@nome» = un tipo preso ogni volta dalla rosa con quel nome
  const aereoBuono = (t, chi) => {
    if (t?.startsWith?.('@') ? !d.rose?.[t.slice(1)]?.length : !ha('aerei', t)) dice('errore', `${chi}: l'aereo «${t}» non ha i dati`);
  };
  for (const [nome, rosa] of Object.entries(d.rose || {})) for (const t of rosa) aereoBuono(t, `rosa ${nome}`);
  for (const v of d.a_terra || []) if (!punti[v.punto]) dice('errore', `${v.id}: il punto «${v.punto}» non esiste`);
  for (const v of d.ronde || []) {
    if (!punti[v.dove]) dice('errore', `${v.id}: il punto «${v.dove}» non esiste`);
    aereoBuono(v.tipo, v.id);
    for (const s of v.da || []) sorgente(s, v.parte, v.id);
  }
  for (const [parte, l] of Object.entries(d.ondate || {}))
    for (const w of l.giro || []) {
      for (const t of [w.tipo, w.scorta?.tipo, w.insidia?.tipo]) if (t) aereoBuono(t, w.id);
      for (const s of w.da || []) sorgente(s, parte, w.id);
      for (const b of [w.dal_largo ?? []].flat()) if (!punti[b]) dice('errore', `${w.id}: il punto «${b}» non esiste`);      // uno o più ingressi
      if (['ricognizione', 'atterra'].includes(w.compito)) {      // non attaccano nessuno: vanno in un punto
        for (const b of w.bersagli || []) if (!punti[b]) dice('errore', `${w.id}: il punto «${b}» non esiste`);
        continue;
      }
      for (const b of w.bersagli || []) {
        const suo = navi.get(b)?.parte ?? edifici.get(b)?.parte;
        if (!suo) dice('errore', `${w.id}: il bersaglio «${b}» non esiste`);
        else if (suo === parte) dice('errore', `${w.id}: attacca «${b}», che è dei suoi`);
      }
    }
  // le flotte nemiche non si devono tirare addosso (R03): più lontane della portata dei cannoni navali più un margine
  const flotte = d.flotte.map(f => ({ f, p: xz(f.punto || f.largo || f.inizio) }));
  for (const a of flotte) for (const b of flotte)
    if (a.f.parte < b.f.parte && distanza(a.p, b.p) < 9000)
      dice('avviso', `«${a.f.nome || a.f.id}» e «${b.f.nome || b.f.id}» sono a ${(distanza(a.p, b.p) / 1000).toFixed(1)} km: troppo vicine`);
  if (r.quota) for (const { f, p } of flotte) if (f.raggio_m) {
    let terra = 0;
    for (let g = 0; g < 360; g += 15) { const q = avantiDestra(p, g, f.raggio_m, 0); if (r.quota(q[0], q[1]) > -4) terra++; }
    if (terra) dice('avviso', `${f.nome || f.id}: il giro passa su terra o secche`);
  }
  if (d.area) for (const o of oggetti)
    if (!['area', 'punto'].includes(o.genere) && distanza(o.pos(), xz(d.area.centro)) > d.area.raggio_m)
      dice('avviso', `${o.nome}: fuori dall'area di volo`);
  return out;
}

/** quanto ci mette ogni ondata ad arrivare, in minuti, alla velocità di crociera (circa l'80% della massima a livello del mare) */
export function tempi(d, r) {
  if (genereFile(d) !== 'battaglia') return [];
  const { frecce } = leggi(d, r.mappa);
  return Object.entries(d.ondate || {}).flatMap(([parte, l]) => (l.giro || []).map(w => {
    const tratti = frecce.filter(f => f.nome === w.id && f.parte === parte).map(f => distanza(f.da, f.a));
    const v = (r.velocita?.(w.tipo) || 90) * 0.8;
    const resta = 1 - (w.gia_per_strada || 0);
    const s = tratti.length ? tratti.reduce((a, b) => a + b, 0) / tratti.length : 0;
    return { parte, id: w.id, tipo: w.tipo, da: w.da, bersagli: w.bersagli, km: +(s / 1000).toFixed(1), minuti: +(s * resta / v / 60).toFixed(1) };
  }));
}

/**
 * Tolto qualcosa da una battaglia, chi lo nominava non deve restare appeso (il gioco si romperebbe): attacchi, ronde, sbarchi,
 * cacciatori ed episodi perdono quel nome, e spariscono se restano senza bersaglio o senza partenza. `via` = i nomi tolti.
 * Ritorna i nomi di attacchi e ronde spariti insieme. Le missioni non si toccano: lì lo dicono i controlli.
 */
export function sciogliRiferimenti(d, via) {
  const spariti = [];
  if (genereFile(d) !== 'battaglia' || !via.size) return spariti;
  const senza = l => l.filter(x => !via.has(x));
  /** toglie i nomi dall'elenco `k`; vero se l'elenco c'era ed è rimasto vuoto */
  const sfoltisci = (v, k) => { if (!Array.isArray(v[k]) || !v[k].length) return false; v[k] = senza(v[k]); return !v[k].length; };
  const resta = (v, va) => { if (!va) spariti.push(v.id); return va; };
  for (const o of Object.values(d.ondate || {})) o.giro = (o.giro || []).filter(w => {
    if (w.insidia && sfoltisci(w.insidia, 'da')) delete w.insidia;
    const senzaBersagli = sfoltisci(w, 'bersagli'), senzaPartenza = sfoltisci(w, 'da');
    if (senzaPartenza) delete w.da;
    return resta(w, !senzaBersagli && !(senzaPartenza && !w.dal_largo && !w.pista));
  });
  if (d.ronde) d.ronde = d.ronde.filter(v => resta(v, !sfoltisci(v, 'da')));
  if (d.a_terra) d.a_terra = d.a_terra.filter(v => resta(v, !via.has(v.da)));
  for (const c of Object.values(d.cacciatori || {})) sfoltisci(c, 'da');
  const tolti = new Set([...via, ...spariti]);
  for (const [parte, l] of Object.entries(d.episodi || {})) d.episodi[parte] = l.filter(e => {
    // il primo di «su» è quello di cui l'episodio parla; chi gli serve, da dove parte e l'ondata devono esserci
    if (e.su?.length && tolti.has(e.su[0]) || e.servono?.some(x => tolti.has(x)) || tolti.has(e.ondata)) return false;
    if (Object.keys(e.agenti || {}).some(x => tolti.has(x)) || e.corrono && tolti.has(e.corrono[0])) return false;
    if (e.su) e.su = senza(e.su);
    return !sfoltisci(e, 'da');
  });
  return spariti;
}
