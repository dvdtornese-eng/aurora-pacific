// Prova a secco di una missione: niente volo vero, solo rotte, tempi e inneschi con giocatori finti di bravura diversa.
// Dice se la storia sta in piedi (tutto scatta, la radio non si accavalla, si vince e si perde quando si deve). NON dice se è divertente
// né se i duelli durano così: quello lo dice il gioco. Che cosa fanno i giocatori finti sta in copioni/<id>.mjs, uno per missione.
// Uso: node godot/strumenti/campagna/prova-a-secco.mjs [id] [--racconta[=giocatore]]
import { pathToFileURL } from 'node:url';
import { A_FILA, FRENATE, RITARDATI, alPosto, elencoMissioni, leggi, pisteDi, pisteVere, vera } from './missione.mjs';

const DT = 0.1;                         // il motore valuta gli inneschi ogni 6 passi da 1/60
const NODO = 0.5144;                    // m/s
const SILURO = 17;                      // m/s, 33 nodi: scelta di gioco vicina al Mk 13
const SILURO_91 = 21.6;                 // m/s, 42 nodi: il siluro giapponese, come in nucleo/missione/ordigno.gd
const RESTA_AVANTI = 0.84, RITARDO = 3;   // la bomba che rimbalza: quanta velocità le resta, e i secondi fra la fiancata e lo scoppio, come in nucleo/missione/ordigno.gd
const FRENATA = 14, TRA_LE_FRENATE = 0.2;   // le bombe col paracadutino: m/s in giù, e secondi fra una e l'altra (SCENDE e OGNI in ordigno.gd)
const RIMBALZA = ['rimbalzo', 'diretta'];   // «cosa» in un passo: la bomba ritardata che salta sull'acqua, e quella lasciata troppo vicino, che prende la nave dritta e vale la metà
const LANCIO_RASO = 400;                // m dalla nave: dove la lascia chi vola col computer (nucleo/missione/compiti.gd)
const PICCHIATA = 118;                  // m/s, scelta di gioco come nel Coordinatore
const SALITA = 28;                      // m/s, quanto in fretta cambia quota un aereo finto
const RIPIDA = 70 * Math.PI / 180;      // angolo della picchiata (SBD: F25 dell'operazione 3)
const COLPO_D_ALA = 0.75;               // secondi fra un colpo d'ala e l'altro
const VIRA = 2.2;                        // gradi al secondo: quanto vira una nave a cui la missione dà una rotta nuova, come il Fubuki nel motore vero
const FRENA = 0.2 / 0.5144, PRENDE = 0.12 / 0.5144;   // nodi al secondo: come nucleo/missione/navigazione.gd
const RESTA_INDIETRO = 0.55;             // chi insegue un giocatore che corre dritto in picchiata («semina» in un passo): scelta di gioco
const A_SEGNO = 20;                     // proiettili a segno su una nave in una passata: scelta di gioco («colpi_a_passata» nel copione se nel motore vero sono altri)
const LAMPO = 3;                       // secondi: un obiettivo riuscito prima di così non l'ha giocato nessuno (la stessa soglia di prove/giocate/gioca.gd)
const SPARISCE = 110;                  // secondi: una nave che affonda è ancora lì, ferma, finché l'acqua non la copre (nucleo/missione/navigazione.gd)
const cadutaBomba = (q, giu = 0) => (Math.sqrt(giu * giu + 2 * 9.81 * q) - giu) / 9.81;   // giu = velocità verticale allo sgancio
const primaDiPicchiare = (da, a) => (da - a) / Math.tan(RIPIDA);   // metri sul piano che servono per scendere fin lì
export const durataBattuta = t => 0.6 + t.trim().split(/\s+/).length / 2.7;   // secondi: parlato radio svelto

const COPIONI = Object.fromEntries(await Promise.all(elencoMissioni().map(async id => [id, (await import(`./copioni/${id}.mjs`)).default])));
export const giocatoriDi = id => Object.keys(COPIONI[id].giocatori);

const lista = v => Array.isArray(v) ? v : [v];
const CORSA_SUL_PONTE = 13;             // s: un B-25 carico dal posto 0, misurato nel motore (prova_doolittle_la_prua)
const FINALE_LENTO = 0.72;   // un trasporto in finale vola a poco più della sua minima
const FINALE = { lontano_m: 1900, quota: 150, tocco: 24, velocita: 45, frena_s: 2 };   // l'appontaggio finto: da dove si allinea, a che quota arriva sui cavi, m/s, secondi per fermarsi
const piano = (a, b) => Math.hypot(a[0] - b[0], a.at(-1) - b.at(-1));
const bussola = (a, b) => (Math.atan2(b[0] - a[0], a.at(-1) - b.at(-1)) * 180 / Math.PI + 360) % 360;
const versoDi = r => [Math.sin(r * Math.PI / 180), -Math.cos(r * Math.PI / 180)];
const scarto = (p, r, [avanti, destra, su]) => { const [x, z] = versoDi(r); return [p[0] + x * avanti - z * destra, p[1] + su, p[2] + z * avanti + x * destra]; };

export function gioca(missione, testi, chi, lingua = 'en') {
  const m = alPosto(missione);
  const C = COPIONI[m.id], G = C.giocatori[chi];
  const def = new Map(m.gruppi.map(g => [g.id, g])), gruppi = new Map(), navi = new Map(), caduti = new Map(), scattati = new Map(), ultimi = new Map(), volte = new Map();
  const stati = new Map(), storia = [], radio = [], bombe = [], eventi = [], spenti = new Set(), feriti = new Map();
  const bersagli = new Map((m.bersagli ?? []).map(b => [b.id, { ...b, colpi: b.gia_in_fiamme ? b.bombe_per_cadere : 0, raffiche: 0 }]));
  const visti = new Map();                   // quanto il giocatore ha guardato ogni cosa, in secondi
  let t = 0, esito, fine, fase = '', ripresa;
  const io = { id: 'giocatore', p: m.giocatore.pos, rotta: m.giocatore.rotta, v: m.giocatore.velocita, vivo: true, salute: 1, passo: 0, da_passo: 0, prossimo: undefined, carrello: false, ali: [], a_terra: undefined, a_bordo: undefined, sentiero: undefined, semina: [], alle_spalle: undefined };
  const nota = x => storia.push({ t: +t.toFixed(1), ...x });
  const evento = (tipo, chi_, da, nome) => eventi.push({ tipo, chi: chi_, da, nome });

  for (const g of m.gruppi) {
    const capo = g.accanto && (g.accanto.a === 'giocatore' ? m.giocatore : def.get(g.accanto.a));
    const s = { ...g, p: g.pos ?? scarto(capo.pos, capo.rotta, g.accanto.scarto), rotta: g.rotta ?? capo?.rotta, velocita: g.velocita ?? capo?.velocita ?? m.giocatore.velocita, vivi: g.quanti, via: false, in_volo: !g.in_attesa };
    gruppi.set(g.id, s);
    ordina(s, g.compito);
  }
  for (const n of m.navi ?? []) navi.set(n.id, { ...n, p: n.pos, colpi: 0 });

  /** dà un compito a un gruppo; chi bombarda, picchia o silura si divide in sezioni, una per bersaglio */
  function ordina(g, compito) {
    g.adesso = compito; g.k = 0;
    if (compito.aerei_per_bersaglio) Object.assign(g, { mira: compito, sezioni: compito.bersagli.map(() => compito.aerei_per_bersaglio), t_sgancio: compito.bersagli.map(() => undefined), discesa: [] });
    if (compito.tipo === 'rientra') g.via = true;
  }
  const vivo = n => n === 'giocatore' ? io.vivo : navi.has(n) ? colpi(n) > 0 || t - navi.get(n).affonda_da < SPARISCE : gruppi.get(n).vivi > 0 && gruppi.get(n).in_volo;
  const colpi = n => (navi.get(n).resiste ?? Infinity) - navi.get(n).colpi;      // quanti ne regge ancora una nave
  const chiE = n => n === 'giocatore' ? io : gruppi.get(n) ?? navi.get(n);
  const luogo = n => chiE(n) ? (vivo(n) ? chiE(n).p : null) : m.punti[n] ? [m.punti[n][0], m.punti[n][1], m.punti[n][2]] : bersagli.get(n)?.pos;
  const quota = p => p.length === 3 ? p[1] : 0;
  const s = {
    get t() { return t; }, get esito() { return esito; }, get fase() { return fase; },
    scattato: i => scattati.get(i), obiettivo: i => stati.get(i),
    in_piedi: b => navi.has(b) ? colpi(b) > 0 : bersagli.get(b).colpi < bersagli.get(b).bombe_per_cadere && !(bersagli.get(b).raffiche >= bersagli.get(b).raffiche_per_cadere),
    vivi: g => g === 'giocatore' ? +io.vivo : navi.has(g) ? +(colpi(g) > 0) : gruppi.get(g).vivi,
    salute: g => g === 'giocatore' ? (io.vivo ? io.salute : 0) : navi.has(g) ? Math.max(0, colpi(g) / (navi.get(g).resiste ?? 1)) : gruppi.get(g).vivi > 0 ? feriti.get(g) ?? 1 : 0,
    attivi: g => { if (g === 'giocatore') return +io.vivo; const x = gruppi.get(g); return x.via ? 0 : x.mira && x.adesso === x.mira ? x.sezioni.reduce((a, n, i) => a + (x.t_sgancio[i] === undefined ? n : 0), 0) : x.vivi; },
    ordigni: g => bombe.filter(b => b.di === g && !b.fatto).length,
    caduti: (g, da) => (caduti.get(g) ?? []).filter(x => !da || x === da).length,
    distanza: (a, b) => { const [p, q] = [luogo(a), luogo(b)]; return p && q ? piano(p, q) : NaN; },
    quota: g => vivo(g) ? quota(chiE(g).p) : NaN,
    velocita: g => vivo(g) ? g === 'giocatore' ? io.v : chiE(g).velocita : NaN,
    punta: (g, l) => { const q = luogo(l); return vivo(g) && q ? (bussola(chiE(g).p, q) - chiE(g).rotta + 540) % 360 - 180 : NaN; },
    nascosto: (g, secondi) => (C.nuvola ?? []).some(n => n.chi === g && (!n.solo || n.solo(G)) && vera(n.se, s) && t - (n.da ??= t) >= secondi),
    carrello: g => { if (g !== 'giocatore') throw new Error('carrello: a secco si sa solo del giocatore'); return io.vivo && io.carrello; },
    // il passo «atterra» riesce sempre e non dice niente del sentiero; con «apponta» gli errori e i cavi mancati li dichiara il copione
    a_terra: (g, dove) => { if (g !== 'giocatore') throw new Error('a_terra: a secco si sa solo del giocatore'); return io.vivo && (io.a_terra === dove || (io.a_bordo?.nave === dove && t - io.a_bordo.da >= FINALE.frena_s)); },
    sentiero: c => { if (c.chi !== 'giocatore') throw new Error('sentiero: a secco si sa solo del giocatore'); const x = io.sentiero; return io.vivo && !!x && x.nave === c.nave && x.errore === c.errore && x.manca <= c.da_m && x.manca >= c.a_m && t - x.da >= c.secondi; },
    ali: (g, entro) => { if (g !== 'giocatore') throw new Error('ali: a secco si sa solo del giocatore'); return io.vivo ? io.ali.filter(x => t - x <= entro).length : 0; },
    // a secco conta la distanza: se lo tiene davvero in vista lo sa solo il motore
    osservato: (cosa, entro) => {
      const k = `${cosa} ${entro}`, v = visti.get(k) ?? { secondi: 0, t: -1 };
      if (v.t !== t && io.vivo && s.distanza('giocatore', cosa) < entro) { v.secondi += DT; v.t = t; }
      visti.set(k, v); return v.secondi;
    },
    // chi si mette in coda a chi lo dice il copione («dietro» per il giocatore, «alle_spalle» in un passo per i nemici dietro a lui): qui gli aerei finti non hanno un muso da puntare
    inseguito: (g, da, secondi) => { if (g === 'giocatore') return io.vivo && lista(da).some(k => k === io.alle_spalle?.gruppo && s.vivi(k) > 0) && t - io.alle_spalle.da >= secondi;
      if (!lista(da).includes('giocatore')) return inCoda(g, lista(da), secondi); return io.vivo && io.dietro?.gruppo === g && s.vivi(g) > 0 && t - io.dietro.da >= secondi; },
    // a secco i gregari non obbediscono da soli: chi cade e quando lo dice il copione
    ordine: c => io.vivo && !!io.ordine && (!c.quale || c.quale === io.ordine.quale) && (!c.chi || lista(c.chi).some(g => s.vivi(g) > 0)) && (!c.contro || (lista(c.contro).includes(io.ordine.contro) && s.vivi(io.ordine.contro) > 0)),
    eventi: c => eventi.filter(e => e.tipo === c.evento && (!c.chi || lista(c.chi).includes(e.chi)) && (!c.da || lista(c.da).includes(e.da)) && (!c.nome || c.nome === e.nome)).length,
  };
  // un gruppo che «attacca» in «coda» e gli è arrivato addosso: da quanti secondi di fila
  const code = new Map();
  function inCoda(g, da, secondi) {
    const k = `${g} ${da}`, x = gruppi.get(g);
    if (!vivo(g) || !da.some(d => { const y = gruppi.get(d); return vivo(d) && y.adesso.stile === 'coda' && y.adesso.gruppi.includes(g) && piano(y.p, x.p) < 400; })) { code.delete(k); return false; }
    if (!code.has(k)) code.set(k, t);
    return t - code.get(k) >= secondi;
  }
  for (const n of C.nuvola ?? []) delete n.da;

  function cade(id, da) {                    // cade un aereo della sezione più piena che non ha ancora sganciato
    const g = gruppi.get(id); if (g.vivi <= 0) return;
    if (g.mira && g.adesso === g.mira && g.sezioni.some((n, k) => n > 0 && g.t_sgancio[k] === undefined)) g.sezioni[g.sezioni.map((n, k) => [g.t_sgancio[k] === undefined && n > 0 ? n : Infinity, k]).sort((a, b) => a[0] - b[0])[0][1]]--;
    else if (g.mira && da === 'giocatore' && g.adesso === g.mira) return;
    g.vivi--; caduti.set(id, [...(caduti.get(id) ?? []), da]); if (da === 'giocatore') evento('COLPO_AEREO', id, da); evento('ABBATTUTO', id, da); nota({ che: 'cade', chi: id, da });
  }
  function colpito(b, da, quanti = 1) {      // una bomba o un siluro a segno, su una nave o a terra
    const prima = s.in_piedi(b);
    (navi.get(b) ?? bersagli.get(b)).colpi += quanti;
    if (navi.has(b)) { evento('NAVE_COLPITA', b, da); nota({ che: 'nave colpita', chi: b, da }); }
    if (prima && !s.in_piedi(b)) { if (navi.has(b)) { navi.get(b).affonda_da = t; evento('NAVE_AFFONDA', b, da); } nota({ che: 'bersaglio perso', chi: b }); }
  }
  const azione = (a, giro) => {
    if (a.tipo === 'radio') { if (a.da && !vivo(a.da)) return; const k = lista(a.battuta)[giro % lista(a.battuta).length]; radio.push({ t, chiave: k, urgente: !!a.urgente, dura: durataBattuta(testi.testi[k][lingua]) }); nota({ che: 'radio', chi: k }); }
    else if (a.tipo === 'fase') { fase = a.id; nota({ che: 'fase', chi: a.id }); }
    else if (a.tipo === 'ripresa') { ripresa = t; nota({ che: 'ripresa', chi: '' }); }
    else if (a.tipo === 'compito') (navi.get(a.gruppo) ? Object.assign(navi.get(a.gruppo), { compito: a.compito, vuole: a.compito.rotta }) : ordina(gruppi.get(a.gruppo), a.compito));
    else if (a.tipo === 'entra') { const g = gruppi.get(a.gruppo), x = a.accanto && vivo(a.accanto.a) && chiE(a.accanto.a); if (x) Object.assign(g, { p: scarto(x.p, x.rotta, a.accanto.scarto), rotta: x.rotta }); g.in_volo = true; nota({ che: 'entra', chi: a.gruppo }); }
    else if (a.tipo === 'abbatti') for (let i = a.quanti ?? gruppi.get(a.gruppo).vivi; i > 0; i--) cade(a.gruppo, 'copione');
    else if (a.tipo === 'colpisci') for (let i = 0; i < a.colpi; i++) colpito(a.bersaglio, 'copione');
    else if (a.tipo === 'pianta') { if (vivo(a.gruppo)) nota({ che: 'un motore fermo', chi: a.gruppo }); }
    else if (a.tipo === 'perde') { if (vivo(a.gruppo)) nota({ che: 'perde carburante', chi: a.gruppo }); }
    else if (a.tipo === 'carica') { if (vivo(a.gruppo)) nota({ che: `si carica (${a.carico}):`, chi: a.gruppo }); }
    else if (a.tipo === 'nodi') navi.get(a.nave).vuole_nodi = a.nodi;
    else if (a.tipo === 'sbanda') nota({ che: 'si inclina', chi: a.nave });
    else if (a.tipo === 'salto') { if (io.vivo) { Object.assign(io, { p: a.pos, rotta: a.rotta, v: a.velocita, carrello: false }); nota({ che: 'salto:', chi: a.scritta }); } }
    else if (a.tipo === 'riconosci') nota({ che: 'riconosciuto', chi: a.gruppo });
    else if (a.tipo === 'gesto') { if (vivo(a.gruppo)) nota({ che: `fa un segno (${a.gesto}):`, chi: a.gruppo }); }
    else if (a.tipo === 'strumenti') { for (const x of a.spegni ?? []) spenti.add(x); for (const x of a.accendi ?? []) spenti.delete(x); nota({ che: 'strumenti spenti:', chi: [...spenti].join(', ') || 'nessuno' }); }
  };
  /** sposta un mezzo verso un punto alla sua velocità; vero quando è arrivato */
  function muovi(x, meta, v, storto = 0) {
    const d = piano(x.p, meta), q = quota(meta);
    if (d > 1) x.rotta = (bussola(x.p, meta) + storto + 360) % 360;
    const passo = Math.min(d, v * DT), [a, b] = versoDi(x.rotta), su = Math.max(-SALITA * 2, Math.min(SALITA, (q - x.p[1]) / DT)) * DT;
    x.p = [x.p[0] + a * passo, x.p[1] + su, x.p[2] + b * passo];
    return d <= v * DT + 1;
  }
  const vicino = (p, ids) => lista(ids).filter(vivo).map(chiE).sort((a, b) => piano(p, a.p) - piano(p, b.p))[0];

  function vola(g) {
    const c = g.adesso, v = g.velocita * (io.semina.includes(g.id) ? RESTA_INDIETRO : 1);
    if (c.tipo === 'mitraglia') mitraglia(g, c, v);
    else if (c.bersagli) {
      const meta = luogoFisso(c.bersagli[1] ?? c.bersagli[0]), d = piano(g.p, meta), silura = c.tipo === 'silura', dritto = c.tipo === 'bombarda', salta = silura && RITARDATI.includes(g.carico);
      if (d > 5) muovi(g, [meta[0], silura ? 40 : c.quota_m ?? g.p[1], meta.at(-1)], v);
      c.bersagli.forEach((b, i) => {
        if (g.t_sgancio[i] !== undefined || g.sezioni[i] <= 0) return;
        const viaggio = salta ? piano(g.p, luogoFisso(b)) / v / RESTA_AVANTI : silura ? Math.max(0, piano(g.p, luogoFisso(b))) / (g.carico === 'siluro_91' ? SILURO_91 : SILURO) : dritto ? cadutaBomba(g.p[1]) : cadutaBomba(c.sgancio_quota_m, PICCHIATA * Math.sin(RIPIDA));
        if (d < (salta ? LANCIO_RASO : silura ? 1000 : dritto ? v * viaggio : primaDiPicchiare(g.p[1], c.sgancio_quota_m))) g.discesa[i] ??= t;
        if (g.discesa[i] === undefined || t < g.discesa[i] + (silura || dritto ? 0 : (g.p[1] - c.sgancio_quota_m) / PICCHIATA)) return;
        g.t_sgancio[i] = t; evento('SGANCIO', g.id, undefined, silura && !salta ? 'siluro' : 'bomba');
        for (let k = 0; k < g.sezioni[i] * (C.bombe_per_aereo?.[g.id] ?? 1); k++) bombe.push({ t: t + viaggio + k * (c.intervallo_s ?? 0), b, di: g.id, colpisce: !C.mancano?.includes(g.id) && k < (C.a_segno?.[g.id]?.(g.sezioni[i], G) ?? (silura ? 0 : Infinity)), nome: salta ? 'rimbalzo' : silura ? 'siluro' : 'bomba' });
      });
      if (g.t_sgancio.every((x, i) => x !== undefined || g.sezioni[i] <= 0) && c.uscita && g.vivi > 0) { const k = g.sezioni; ordina(g, { tipo: 'rotta', punti: [m.punti[c.uscita]], poi: 'esci' }); g.mira = c; g.sezioni = k; g.via = true; }
    } else if (c.tipo === 'rotta') { if (g.k < c.punti.length && muovi(g, c.punti[g.k], v)) g.k++; if (g.k >= c.punti.length) { if (c.poi === 'gira') g.k = 0; else if (c.poi === 'esci') g.via = true; else muovi(g, scarto(g.p, g.rotta, [1000, 0, 0]), v); } }
    else if (c.tipo === 'atterra') { if (g.a_terra) return; const giu = pisteDi(m.ambiente.mappa).includes(c.pista) ? pisteVere(m.ambiente.mappa).find(x => x.nome === c.pista) : undefined; if (g.k < c.punti.length ? muovi(g, c.punti[g.k], v) : muovi(g, giu ? [giu.centro[0], giu.quota, giu.centro[1]] : luogoFisso(c.pista), v * FINALE_LENTO)) { if (g.k++ < c.punti.length) return; g.a_terra = true; evento('TOCCO', g.id, undefined, giu ? 'pista' : 'ponte'); nota({ che: 'atterra', chi: g.id }); } }
    else if (c.tipo === 'segui' || c.tipo === 'scorta') { const x = chiE(c.capo ?? c.gruppo); if (x && vivo(x.id)) { const k = c.tipo === 'segui' && x === io ? 1.6 : 1; muovi(g, scarto(x.p, x.rotta, (c.scarto ?? [-60, 40, 0]).map(m => m * k)), v * 1.25); } }   // dietro a chi combatte si sta più larghi: compiti.gd
    else if (c.tipo === 'attacca') { const x = vicino(g.p, c.gruppi); if (x && piano(g.p, x.p) > 200) muovi(g, x.p, v * 1.25); }
    else if (c.tipo === 'pattuglia') { const o = luogo(c.centro); if (o) { const r = bussola(o, g.p) + 20, [a, b] = versoDi(r); muovi(g, [o[0] + a * c.raggio_m, g.p[1], o.at(-1) + b * c.raggio_m], v); } }
    else if (c.tipo === 'guida') { const x = chiE(c.chi), qui = c.punti[Math.min(g.k, c.punti.length - 1)]; if (piano(g.p, x.p) < c.davanti_m || piano(x.p, qui) < piano(g.p, qui)) { if (muovi(g, qui, v * 1.2) && g.k < c.punti.length - 1) g.k++; } }
    else if (c.tipo === 'fuggi' || c.tipo === 'rientra') muovi(g, [luogo(c.verso)[0], g.p[1], luogo(c.verso).at(-1)], v * 1.1);
  }
  /** in fila intorno al campo: ogni aereo tira una raffica a giro, tutte sul primo bersaglio ancora in piedi. Una nave mitragliata resta a galla */
  function mitraglia(g, c, v) {
    const su = c.bersagli.map(luogoFisso), r = v * c.ogni_s / (2 * Math.PI), lato = c.giro === 'destra' ? 1 : -1, [a, b] = versoDi(c.rotta + 90 * lato);
    const o = [su.reduce((n, p) => n + p[0], 0) / su.length + a * r, su.reduce((n, p) => n + p.at(-1), 0) / su.length + b * r], angolo = bussola(o, g.p) + 25 * lato, [x, z] = versoDi(angolo);
    if (g.vivi > 0) muovi(g, [o[0] + x * r, (m.ambiente.suolo_m ?? 0) + c.quota_m, o[1] + z * r], v);
    if (piano(g.p, o) > r * 1.5) return;
    g.raffica = (g.raffica ?? 0) + g.vivi * DT / c.ogni_s;
    if (g.raffica >= 1) { g.raffica--; const k = c.bersagli.find(s.in_piedi); if (navi.has(k)) { for (let i = 0; i < (C.raffica_su_nave ?? 4); i++) evento('COLPO_NAVE', k, g.id); nota({ che: `mitragliata da ${g.id}`, chi: k }); } else if (k) { bersagli.get(k).raffiche++; if (!s.in_piedi(k)) nota({ che: 'bersaglio perso', chi: k }); } }
  }
  const luogoFisso = n => navi.get(n)?.p ?? bersagli.get(n)?.pos ?? luogo(n);

  /** il giocatore finto lascia «quante» bombe su «su»; quante vanno a segno lo dice il passo (a_segno) o il giocatore */
  function lascia(x, dopo_s) {
    const giuste = x.a_segno ?? G.a_segno ?? 0;
    if (x.cosa === 'fila') {   // un tocco di bombe col paracadutino: una fila, una per ogni bersaglio di «su» finché non sono «giuste»
      for (let k = 0; k < A_FILA; k++) { evento('SGANCIO', 'giocatore', undefined, 'bomba'); bombe.push({ t: t + dopo_s + k * TRA_LE_FRENATE, b: x.su[k], di: 'giocatore', colpisce: FRENATE.includes(m.giocatore.carico) && k < Math.min(giuste, x.su.length), nome: 'fila' }); }
      nota({ che: 'il giocatore lascia una fila su', chi: x.su[0] }); return;
    }
    for (let k = 0; k < (x.quante ?? 1); k++) { evento('SGANCIO', 'giocatore', undefined, RIMBALZA.includes(x.cosa) ? 'bomba' : x.cosa); bombe.push({ t: t + dopo_s, b: x.su, di: 'giocatore', colpisce: giuste > k && (!RIMBALZA.includes(x.cosa) || RITARDATI.includes(m.giocatore.carico)), nome: x.cosa }); }
    nota({ che: 'il giocatore sgancia su', chi: x.su });
  }

  /** una passata a segno: su una nave sono colpi, su un bersaglio a terra è una raffica */
  function raffica(su) {
    if (navi.has(su)) { for (let k = 0; k < (C.colpi_a_passata ?? A_SEGNO); k++) evento('COLPO_NAVE', su, 'giocatore'); return; }
    const prima = s.in_piedi(su);
    bersagli.get(su).raffiche++;
    if (prima && !s.in_piedi(su)) nota({ che: 'bersaglio perso', chi: su, da: 'giocatore' });
  }

  /** il giocatore finto segue il suo piano, un passo dopo l'altro: caccia, sgancia, picchia, vai, dritto, ali, ordina, decolla, apponta */
  function giocaPasso() {
    const passi = G.piano ?? C.piano, x = passi[Math.min(io.passo, passi.length - 1)], avanti = () => { io.passo++; io.da_passo = t; io.prossimo = undefined; };
    // un aereo appena staccato da terra non ha subito la velocità che vuole: «accelera» nel copione, m/s ogni secondo
    const chiesta = x.velocita ?? (x.fai === 'caccia' ? 120 : m.giocatore.velocita), v = io.v = C.accelera ? Math.min(chiesta, io.v + C.accelera * DT) : chiesta;
    if (x.carrello !== undefined) io.carrello = x.carrello;
    if (x.fai !== 'caccia') io.dietro = undefined;
    io.semina = x.semina ?? [];
    if (x.alle_spalle !== io.alle_spalle?.gruppo) io.alle_spalle = x.alle_spalle && { gruppo: x.alle_spalle, da: t };
    if (x.fai !== 'apponta') io.sentiero = undefined;
    if (x.finche && vera(x.finche, s)) return avanti();
    if (x.fai === 'dritto') { muovi(io, scarto([io.p[0], x.quota ?? io.p[1], io.p[2]], io.rotta, [1000, 0, 0]), v); if (x.secondi !== undefined && t - io.da_passo >= x.secondi) avanti(); }
    else if (x.fai === 'ali') {       // tira dritto e batte le ali «volte» volte
      muovi(io, scarto(io.p, io.rotta, [1000, 0, 0]), v); io.prossimo ??= t + COLPO_D_ALA;
      if (t >= io.prossimo) { io.ali.push(t); io.prossimo = t + COLPO_D_ALA; if (io.ali.filter(k => k > io.da_passo).length >= x.volte) { nota({ che: 'batte le ali', chi: 'giocatore' }); avanti(); } } }
    else if (x.fai === 'ordina') {    // dà un ordine ai gregari: «quale», e «contro» chi
      muovi(io, scarto(io.p, io.rotta, [1000, 0, 0]), v); io.ordine = { quale: x.quale, contro: x.contro }; evento('ORDINE', 'giocatore', undefined, x.quale); nota({ che: `ordina ${x.quale}`, chi: x.contro ?? 'gregari' }); avanti(); }
    else if (x.fai === 'decolla') {   // dal ponte: la corsa, poi si stacca e per un attimo si abbassa fino a «basso» metri sul mare
      io.prossimo ??= t + CORSA_SUL_PONTE;
      io.v = m.giocatore.velocita * Math.min(1, 0.3 + 0.7 * (t - io.da_passo) / CORSA_SUL_PONTE); muovi(io, scarto(io.p, io.rotta, [1000, 0, 0]), io.v);
      if (t >= io.prossimo && !io.staccato) { io.staccato = true; io.p[1] = x.basso ?? 15; evento('DECOLLO', 'giocatore', m.giocatore.sul_ponte?.nave, 'ponte'); nota({ che: 'si stacca dal ponte', chi: 'giocatore' }); }
      if (t >= io.prossimo + 1) avanti(); }
    else if (x.fai === 'apponta') appontaFinto(x, avanti);
    else if (x.fai === 'fermo') { /* resta in zona senza combattere */ }
    else if (x.fai === 'atterra') {   // scende su «su» (una portaerei o un punto della pista) e resta lì, fermo, finché non riparte
      const l = luogoFisso(x.su);
      if (!muovi(io, [l[0], piano(io.p, l) > 1500 ? x.quota ?? 150 : quota(l), l.at(-1)], piano(io.p, l) < 1500 ? Math.min(v, 55) : v)) return;
      io.a_terra = x.su; io.carrello = true; io.v = 0;
      evento(navi.has(x.su) ? 'AGGANCIO' : 'TOCCO', 'giocatore', navi.has(x.su) ? x.su : undefined, navi.has(x.su) ? 'ponte' : 'pista'); nota({ che: 'il giocatore atterra su', chi: x.su }); avanti(); }
    else if (x.fai === 'parti') { evento('DECOLLO', 'giocatore', undefined, navi.has(io.a_terra) ? 'ponte' : 'pista'); nota({ che: 'il giocatore decolla da', chi: io.a_terra }); io.a_terra = undefined; io.carrello = false; avanti(); }
    else if (x.fai === 'vai') { const l = Array.isArray(x.a) ? x.a : luogoFisso(x.a) ?? io.p; if (muovi(io, [l[0], x.quota ?? quota(l), l.at(-1)], v, x.storto?.(G) ?? 0) || (x.entro_m && piano(io.p, l) < x.entro_m)) if (!x.finche) avanti(); }
    else if (x.fai === 'sgancia') { const n = luogoFisso([x.su].flat()[0]); muovi(io, [n[0], x.quota, n.at(-1)], v);
      if (piano(io.p, n) < (G.sgancia_a_m ?? x.entro_m)) { lascia(x, x.cosa === 'fila' ? io.p[1] / FRENATA : x.cosa === 'siluro' ? piano(io.p, n) / SILURO : RIMBALZA.includes(x.cosa) ? piano(io.p, n) / v / RESTA_AVANTI : cadutaBomba(io.p[1])); avanti(); } }
    else if (x.fai === 'picchia') {   // va sopra la nave alla quota che ha, si butta giù e sgancia a «sgancio_m»; con quante: 0 non sgancia
      const n = luogoFisso(x.su), d = piano(io.p, n), giu = PICCHIATA * Math.sin(RIPIDA);
      if (io.prossimo === undefined && d > primaDiPicchiare(io.p[1], x.sgancio_m)) { muovi(io, [n[0], x.quota ?? io.p[1], n.at(-1)], v); return; }
      io.prossimo ??= t; io.rotta = d > 5 ? bussola(io.p, n) : io.rotta;
      const passo = Math.min(d, PICCHIATA * Math.cos(RIPIDA) * DT), [a, b] = versoDi(io.rotta);
      io.p = [io.p[0] + a * passo, io.p[1] - giu * DT, io.p[2] + b * passo];
      if (io.p[1] <= x.sgancio_m) { lascia(x, cadutaBomba(io.p[1], giu)); avanti(); } }
    else if (x.fai === 'mitraglia') {   // passate con le armi di bordo su una nave o su un bersaglio a terra: arriva, tira una raffica, si allontana, torna
      const n = luogoFisso(x.su); muovi(io, [n[0], x.quota ?? 120, n.at(-1)], v);
      if (piano(io.p, n) < 350) io.prossimo ??= { t, passate: 0 };
      if (io.prossimo && t >= io.prossimo.t) { raffica(x.su); nota({ che: 'il giocatore mitraglia', chi: x.su }); io.prossimo.t = t + (G.ogni ?? 18); if (++io.prossimo.passate >= x.passate) avanti(); } }
    else if (x.fai === 'caccia') {
      const preda = x.gruppi.map(k => gruppi.get(k)).find(g => g.in_volo && s.attivi(g.id) > 0);
      if (!preda) { if (x.poi_avanti) avanti(); return; }
      const d = piano(io.p, preda.p);
      if (d > 300) muovi(io, preda.p, Math.min(d / DT, v));
      if (d >= 900) io.dietro = undefined; else if (G.dietro?.includes(preda.id) && io.dietro?.gruppo !== preda.id) io.dietro = { gruppo: preda.id, da: t };
      if (d >= 900 || G.ogni === undefined || x.non_spara) return;   // non_spara: gli sta dietro e basta
      io.prossimo ??= t + 8;
      if (t >= io.prossimo) { cade(preda.id, 'giocatore'); io.prossimo = t + G.ogni; }
    }
  }

  /** il finale verso il ponte: si allinea di poppa, scende e prende il cavo. `errori`: [[da_m, a_m, errore]] = che cosa sbaglia e dove; `manca`: quante volte tocca senza cavo e rifà il giro; `ruote_a_m`: a che distanza si ricorda del carrello */
  function appontaFinto(x, avanti) {
    const n = navi.get(x.nave), asse = d => scarto([n.p[0], 0, n.p[2]], n.rotta, [-d, 0, 0]), f = io.prossimo ??= { fase: 'allinea', mancati: 0 };
    if (io.a_bordo) { io.p = [n.p[0], FINALE.tocco, n.p[2]]; io.rotta = n.rotta; io.v = Math.max(0, FINALE.velocita * (1 - (t - io.a_bordo.da) / FINALE.frena_s)); if (t - io.a_bordo.da > FINALE.frena_s) avanti(); return; }
    io.sentiero = f.fase === 'scende' ? io.sentiero : undefined;
    if (f.fase === 'riprova') { if (muovi(io, scarto([f.da[0], FINALE.quota, f.da[2]], n.rotta, [900, 700, 0]), 60)) f.fase = 'allinea'; return; }
    if (f.fase === 'allinea') { const l = asse(FINALE.lontano_m); if (muovi(io, [l[0], FINALE.quota, l[2]], 62)) f.fase = 'scende'; return; }
    const manca = piano(io.p, n.p); io.v = FINALE.velocita; io.carrello = manca <= (x.ruote_a_m ?? FINALE.lontano_m);
    const errore = x.errori?.find(([da, a]) => f.mancati === 0 && manca <= da && manca >= a)?.[2] ?? 'buono';
    io.sentiero = { nave: x.nave, errore, manca, da: io.sentiero?.errore === errore ? io.sentiero.da : t };
    const arrivato = muovi(io, [n.p[0], io.p[1], n.p[2]], FINALE.velocita); io.p[1] = FINALE.tocco + (FINALE.quota - FINALE.tocco) * Math.min(1, manca / FINALE.lontano_m);
    if (!arrivato) return;
    if (f.mancati < (x.manca ?? 0)) { f.mancati++; f.fase = 'riprova'; f.da = [...io.p]; evento('TOCCO', 'giocatore', x.nave, 'mancato'); nota({ che: 'tocca il ponte senza cavo', chi: 'giocatore' }); return; }
    io.a_bordo = { nave: x.nave, da: t }; io.sentiero = undefined; evento('AGGANCIO', 'giocatore', x.nave); nota({ che: 'prende il cavo:', chi: x.nave });
  }

  while (t < 900) {
    for (const n of navi.values()) if (n.vuole !== undefined) { const manca = (n.vuole - n.rotta + 540) % 360 - 180, giro = VIRA * DT; n.rotta = (n.rotta + Math.max(-giro, Math.min(giro, manca)) + 360) % 360; }
    for (const n of navi.values()) if (n.vuole_nodi !== undefined) { const manca = n.vuole_nodi - n.nodi; n.nodi += Math.max(-FRENA * DT, Math.min(PRENDE * DT, manca)); }
    for (const n of navi.values()) if (colpi(n.id) > 0) n.p = scarto(n.p, n.rotta, [n.nodi * NODO * DT, 0, 0]);
    for (const g of gruppi.values()) if (g.in_volo && (g.vivi > 0 || g.mira)) vola(g);
    for (const b of bombe.filter(x => x.t <= t && !x.fatto)) {
      // rimbalzando arriva alla fiancata e aspetta lì di scoppiare: alla linea d'acqua vale per due
      if (RIMBALZA.includes(b.nome) && b.colpisce && !b.contro) { if (b.nome === 'rimbalzo') evento('RIMBALZO', undefined, b.di, 'mare'); evento('RIMBALZO', b.b, b.di, b.nome === 'rimbalzo' ? 'nave' : 'diretta'); b.contro = true; b.t = t + RITARDO; continue; }
      b.fatto = true; if (!b.colpisce) { evento('SCOPPIO_BOMBA', undefined, b.di, b.nome === 'fila' ? 'terra' : 'mare'); continue; } evento(b.nome === 'siluro' ? 'SILURO_A_SEGNO' : 'SCOPPIO_BOMBA', b.b, b.di, b.nome === 'siluro' ? undefined : navi.has(b.b) ? 'nave' : 'terra'); if (b.nome !== 'siluro' || !m.regole.siluri_difettosi) colpito(b.b, b.di, b.nome === 'siluro' ? 3 : b.nome === 'rimbalzo' ? 2 : 1); }   // un siluro vale tre bombe, come nel motore
    if (io.vivo) {
      giocaPasso();
      for (const d of C.danni ?? []) if (!esito && vera(d.da, s) && !(d.finche && vera(d.finche, s))) io.salute = Math.max(0.05, io.salute - G.danno * d.al_secondo * DT);
      if (G.muore && vera(G.muore, s)) { io.vivo = false; evento('ABBATTUTO', 'giocatore', 'nemico'); nota({ che: 'cade', chi: 'giocatore', da: 'nemico' }); }
    }
    // ciò che i compagni e i nemici fanno agli altri: poco, e solo per non fingere che non ci siano
    for (const [i, c] of (C.cadono ?? []).entries()) if (!ultimi.has(`cadono ${i}`) && (!c.solo || c.solo(G)) && vera(c.se, s)) { ultimi.set(`cadono ${i}`, t); for (let k = 0; k < (c.quanti ?? 1); k++) cade(c.gruppo, c.da); }
    for (const f of C.feriti ?? []) if (!feriti.has(f.gruppo) && (!f.solo || f.solo(G)) && vera(f.se, s)) feriti.set(f.gruppo, f.salute);
    // poi la missione, nell'ordine del formato: inneschi, obiettivi, esito
    for (const i of m.inneschi) {
      const giro = volte.get(i.id) ?? 0;
      if (giro && (!i.ripete_ogni_s || giro >= (i.volte ?? Infinity) || t - ultimi.get(i.id) < i.ripete_ogni_s)) continue;
      if (!vera(i.se, s)) continue;
      if (!giro) scattati.set(i.id, t);
      ultimi.set(i.id, t); volte.set(i.id, giro + 1); i.allora.forEach(a => azione(a, giro));
    }
    for (const o of m.obiettivi) {
      if (!stati.has(o.id) && (!o.quando || vera(o.quando, s))) { stati.set(o.id, 'aperto'); nota({ che: 'obiettivo nuovo', chi: o.id }); }
      if (stati.get(o.id) === 'aperto' && !(esito && o.genere === 'principale')) for (const [k, r] of [['fallisce', 'fallito'], ['riesce', 'riuscito']]) if (stati.get(o.id) === 'aperto' && vera(o[k], s)) { stati.set(o.id, r); nota({ che: `obiettivo ${r}`, chi: o.id }); }
    }
    if (!esito) for (const k of ['sconfitta', 'vittoria']) if (!esito && vera(m.esito[k].se, s)) { esito = k; fine = t + m.esito[k].attesa_s; nota({ che: 'esito', chi: k }); }
    if (fine !== undefined && t >= fine) break;
    t += DT;
  }
  // la radio parla una voce alla volta: urgenti davanti, chi aspetta più di 8 secondi si butta
  const dette = []; let libera = 0; const coda = [...radio];
  while (coda.length) {
    const pronte = coda.filter(r => r.t <= Math.max(libera, coda[0].t)), r = pronte.find(x => x.urgente) ?? pronte[0];
    coda.splice(coda.indexOf(r), 1);
    const via = Math.max(libera, r.t);
    if (via - r.t > 8) { dette.push({ ...r, persa: true }); continue; }
    dette.push({ ...r, via }); libera = via + r.dura + 0.4;
  }
  const difese = [...bersagli.values()].filter(b => b.parte === m.giocatore.parte && !b.gia_in_fiamme);
  return { chi, durata: t, esito, ripresa, storia, radio: dette, stelle: m.stelle.map(x => esito === 'vittoria' && vera(x.se, s)), obiettivi: Object.fromEntries(stati), salute: s.salute('giocatore'),
    mai: m.inneschi.filter(i => !scattati.has(i.id)).map(i => i.id), in_piedi: difese.filter(b => s.in_piedi(b.id)).length, difese: difese.length,
    abbattuti: [...gruppi.keys()].reduce((n, g) => n + s.caduti(g, 'giocatore'), 0), a_segno: eventi.filter(e => e.da === 'giocatore' && e.tipo === 'NAVE_COLPITA').length };
}

/** Ciò che deve reggere in ogni missione, con tutti i giocatori finti. */
export function verifica(m, testi, scheda) {
  const guai = [], no = t => guai.push(`${m.id}, prova a secco: ${t}`), partite = giocatoriDi(m.id).map(chi => gioca(m, testi, chi));
  const [minimo, massimo] = m.durata_prevista_s, per = chi => partite.find(p => p.chi === chi);
  for (const chi of ['fermo', 'medio', 'bravo', 'abbattuto']) if (!per(chi)) { no(`nel copione manca il giocatore «${chi}»`); return { guai, partite }; }
  if (per('fermo').esito !== 'sconfitta') no('chi non fa niente deve perdere');
  for (const [o, stato] of Object.entries(per('fermo').obiettivi)) if (stato === 'riuscito') no(`l'obiettivo «${o}» riesce anche a chi non fa niente`);
  if (per('abbattuto').esito !== 'sconfitta') no('chi viene abbattuto deve perdere');
  for (const c of ['medio', 'bravo']) if (per(c).esito !== 'vittoria') no(`il giocatore ${c} deve vincere, invece: ${per(c).esito}`);
  if (!per('bravo').stelle.every(Boolean)) no('il giocatore bravo deve prendere tre stelle');
  const scattano = new Set(partite.flatMap(p => m.inneschi.map(i => i.id).filter(i => !p.mai.includes(i))));
  // `solo_vero`: battute che servono solo nel motore vero, dove gli aerei virano larghi e ci mettono di più (si vedono con gioca_vero)
  const solo_vero = COPIONI[m.id].solo_vero ?? [];
  for (const i of m.inneschi) if (!scattano.has(i.id) && !solo_vero.includes(i.id)) no(`l'innesco «${i.id}» non scatta mai`);
  for (const i of solo_vero) if (scattano.has(i) || !m.inneschi.some(x => x.id === i)) no(`«${i}» in solo_vero scatta anche a secco, o non esiste`);
  const sentite = new Set(partite.flatMap(p => p.radio.filter(r => !r.persa).map(r => r.chiave)));
  for (const k of new Set(partite.flatMap(p => p.radio.map(r => r.chiave)))) if (!sentite.has(k)) no(`la battuta ${k} non si sente mai: arriva sempre tardi`);
  for (const o of m.obiettivi) if (!partite.some(p => p.obiettivi[o.id] === 'riuscito')) no(`l'obiettivo «${o.id}» non riesce a nessuno`);
  for (const [chi, attesi] of Object.entries(COPIONI[m.id].attesi ?? {})) for (const [o, stato] of Object.entries(attesi))   // il gesto della missione conta davvero: chi non lo fa non riesce
    if (per(chi)?.obiettivi[o] !== stato) no(`${chi}: l'obiettivo «${o}» doveva essere ${stato}, invece è ${per(chi)?.obiettivi[o]}`);
  for (const [chi, muti] of Object.entries(COPIONI[m.id].tacciono ?? {})) for (const i of muti)   // la radio non dice a uno ciò che vale per un altro
    if (!per(chi)?.mai.includes(i)) no(`${chi}: «${i}» non doveva scattare`);
  for (const p of partite) for (const [domanda, risposte] of Object.entries(COPIONI[m.id].risposte ?? {}))   // chi fa una domanda alla radio riceve sempre una risposta, e una sola
    if (!p.mai.includes(domanda) && risposte.filter(r => !p.mai.includes(r)).length !== 1) no(`${p.chi}: a «${domanda}» non risponde una sola voce`);
  // un obiettivo che compare già riuscito non l'ha giocato nessuno: a schermo si legge solo «riuscito» (op2-m3, 22/12)
  for (const p of partite) for (const o of m.obiettivi) {
    const [nato, preso] = ['nuovo', 'riuscito'].map(x => p.storia.find(f => f.che === `obiettivo ${x}` && f.chi === o.id)?.t);
    if (preso - nato < LAMPO) no(`${p.chi}: l'obiettivo «${o.id}» riesce ${(preso - nato).toFixed(1)} s dopo essere comparso`);
  }
  for (const p of partite) {
    const persa = p.storia.find(x => x.che === 'esito' && x.chi === 'sconfitta');
    if (persa && p.ripresa >= persa.t) no(`${p.chi}: il punto di ripresa salva una partita già persa`);
    if (!p.esito) no(`${p.chi}: non finisce mai`);
    if (p.esito === 'vittoria' && ((p.durata < minimo && p.chi !== 'asso') || p.durata > massimo)) no(`${p.chi}: dura ${p.durata.toFixed(0)} s, previsti ${minimo}-${massimo}`);
    if (p.esito === 'sconfitta' && p.durata > massimo) no(`${p.chi}: la sconfitta arriva dopo ${p.durata.toFixed(0)} s`);
    const dette = p.radio.filter(r => !r.persa).sort((a, b) => a.via - b.via);
    dette.forEach((r, i) => { const vuoto = r.via - (i ? dette[i - 1].via + dette[i - 1].dura : 0); if (vuoto > 45) no(`${p.chi}: ${vuoto.toFixed(0)} s di silenzio prima di ${r.chiave}`); });
    for (const r of p.radio) if (r.persa && r.urgente) no(`${p.chi}: persa la battuta urgente ${r.chiave}`);
  }
  const [mm, ss] = scheda.punto_di_ripresa.split(':').map(Number), scarto_s = Math.abs(per('medio').ripresa - (mm * 60 + ss));
  if (!(scarto_s <= 20)) no(`il punto di ripresa arriva a ${per('medio').ripresa?.toFixed(0)} s, la scheda dice ${scheda.punto_di_ripresa}`);
  if (Math.abs(per('medio').durata / 60 - scheda.durata_min) > 0.75) no(`dura ${(per('medio').durata / 60).toFixed(1)} minuti, la scheda dice ${scheda.durata_min}`);
  return { guai, partite };
}

if (import.meta.url === pathToFileURL(process.argv[1] ?? '').href) {
  const id = process.argv.slice(2).find(a => !a.startsWith('--')) ?? 'op3-m1', racconta = process.argv.find(a => a.startsWith('--racconta'));
  const m = leggi(`missioni/${id}.json`), testi = leggi(`testi/${id}.json`), scheda = leggi('campagna.json').operazioni.flatMap(o => o.missioni).find(x => x.id === id);
  const { guai, partite } = verifica(m, testi, scheda);
  for (const p of partite) {
    console.log(`${p.chi.padEnd(10)} ${(p.esito ?? 'mai').padEnd(10)} ${p.durata.toFixed(0)} s · ripresa ${p.ripresa?.toFixed(0) ?? 'no'} · difesi ${p.in_piedi}/${p.difese} · abbattuti ${p.abbattuti} · navi colpite ${p.a_segno} · salute ${p.salute.toFixed(2)} · stelle ${p.stelle.filter(Boolean).length} · ${JSON.stringify(p.obiettivi)}`);
    if (racconta && (racconta.split('=')[1] ?? 'medio') === p.chi) {
      for (const x of p.storia) console.log(`   ${String(x.t).padStart(6)}  ${x.che} ${x.chi}${x.da ? ` (${x.da})` : ''}`);
      console.log('   radio:', p.radio.map(r => `${r.chiave.split('.').at(-1)}@${r.persa ? 'persa' : r.via.toFixed(0)}`).join(' '));
    }
  }
  if (guai.length) { console.error(`- ${guai.join('\n- ')}`); process.exit(1); }
}
