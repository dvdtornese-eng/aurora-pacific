// Le impostazioni di una missione che si cambiano senza toccare la carta: ora, tempo, vento, nemici, mappa.
// Ognuna si legge dalla missione e si riscrive lì: il gioco non ha bisogno di niente di nuovo. Senza pagina, per le prove.

const nemici = d => d.gruppi.filter(g => g.parte !== d.giocatore.parte);
const arrotonda = (v, n = 2) => Math.round(v * 10 ** n) / 10 ** n;
/** vento: il gioco lo vuole come [est, su, sud] in m/s; qui si parla di nodi e di «da dove viene» */
const vento = d => d.ambiente.vento || [0, 0, 0];
const nodi = d => arrotonda(Math.hypot(vento(d)[0], vento(d)[2]) * 1.9438, 0);
const da = d => (Math.round(Math.atan2(-vento(d)[0], vento(d)[2]) * 180 / Math.PI) + 360) % 360;
function metti_vento(d, n, gradi) {
  const ms = n / 1.9438, r = gradi * Math.PI / 180;
  d.ambiente.vento = [arrotonda(-Math.sin(r) * ms) + 0, 0, arrotonda(Math.cos(r) * ms) + 0];
}

/** un valore fra quelli in elenco, il più vicino a quello che c'è */
const vicino = (valori, v) => valori.reduce((a, c) => Math.abs(c[0] - v) < Math.abs(a[0] - v) ? c : a)[0];
export const TEMPO = [[.05, 'sereno'], [.3, 'qualche nuvola'], [.8, 'nuvoloso'], [1.3, 'coperto'], [2, 'pioggia'], [2.5, 'temporale']];
const FOSCHIA = [[0, 'niente'], [.15, 'leggera'], [.35, 'media'], [.7, 'fitta']];

/** quanti nemici: un fattore sul numero della missione di partenza */
export const QUANTI = [[.5, 'la metà'], [1, 'come in origine'], [1.5, 'una volta e mezza'], [2, 'il doppio']];
function metti_quanti(d, f, base) {
  for (const g of nemici(d)) {
    const prima = base?.gruppi.find(x => x.id === g.id);
    if (!prima) continue;   // chi è stato aggiunto dalla barra resta com'è
    const c = g.compito, per = prima.compito?.aerei_per_bersaglio;
    if (c?.bersagli && per && c.aerei_per_bersaglio) {   // chi attacca si divide in parti uguali fra i bersagli
      c.aerei_per_bersaglio = Math.max(1, Math.round(per * f));
      g.quanti = c.aerei_per_bersaglio * c.bersagli.length;
    } else g.quanti = Math.max(1, Math.round(prima.quanti * f));
  }
}

/** quanto picchia la contraerea nemica, rispetto alla missione di partenza */
const CONTRAEREA = [[.5, 'leggera'], [1, 'come in origine'], [2, 'pesante']];
const nemica = (d, c) => c.parte !== d.giocatore.parte;

/**
 * { id, nome, tipo: 'numero'|'scelta', valori?, min?, max?, passo?, leggi(d, base), metti(d, valore, base), se(d) }
 * `base` = la missione di partenza, per i valori «rispetto all'origine»
 */
export const IMPOSTAZIONI = [
  { id: 'ora', nome: 'Ora del giorno', tipo: 'numero', min: 0, max: 23.75, passo: .25, leggi: d => d.ambiente.ora, metti: (d, v) => { d.ambiente.ora = arrotonda(v); } },
  { id: 'tempo', nome: 'Tempo', tipo: 'scelta', valori: TEMPO, leggi: d => vicino(TEMPO, d.ambiente.livello ?? 0), metti: (d, v) => { d.ambiente.livello = +v; } },
  { id: 'foschia', nome: 'Foschia', tipo: 'scelta', valori: FOSCHIA, leggi: d => vicino(FOSCHIA, d.ambiente.foschia ?? 0), metti: (d, v) => { d.ambiente.foschia = +v; } },
  { id: 'vento_nodi', nome: 'Vento (nodi)', tipo: 'numero', min: 0, max: 40, passo: 1, leggi: nodi, metti: (d, v) => metti_vento(d, +v, da(d)) },
  { id: 'vento_da', nome: 'Il vento viene da (gradi)', tipo: 'numero', min: 0, max: 355, passo: 5, leggi: da, metti: (d, v) => metti_vento(d, nodi(d) || 5, +v) },
  { id: 'bravura', nome: 'Bravura dei nemici', tipo: 'scelta', valori: [['', 'come in origine'], ['novellino', 'novellini'], ['normale', 'normali'], ['veterano', 'veterani'], ['asso', 'assi']],
    leggi: (d, base) => { const l = nemici(d), e = l[0]?.esperienza; return l.every(g => g.esperienza === base?.gruppi.find(x => x.id === g.id)?.esperienza) ? '' : l.every(g => g.esperienza === e) ? e : ''; },
    metti: (d, v, base) => { for (const g of nemici(d)) g.esperienza = v || base?.gruppi.find(x => x.id === g.id)?.esperienza || 'normale'; }, se: d => nemici(d).length > 0 },
  { id: 'quanti', nome: 'Quanti nemici', tipo: 'scelta', valori: QUANTI,
    leggi: (d, base) => { const s = l => l.filter(g => base?.gruppi.some(x => x.id === g.id)).reduce((t, g) => t + g.quanti, 0), prima = base ? s(nemici(base)) : 0; return prima ? vicino(QUANTI, s(nemici(d)) / prima) : 1; },
    metti: (d, v, base) => metti_quanti(d, +v, base), se: d => nemici(d).length > 0 },
  { id: 'attacchi', nome: 'Quanti ti attaccano insieme', tipo: 'numero', min: 1, max: 4, passo: 1, leggi: d => d.regole?.attaccanti_sul_giocatore_max ?? 2, metti: (d, v) => { (d.regole ||= {}).attaccanti_sul_giocatore_max = +v; } },
  // senza la voce vale il predefinito di tutte le partite (godot/dati/volo/regole.json)
  { id: 'benzina', nome: 'La benzina finisce', tipo: 'scelta', valori: [['', 'come in tutto il gioco'], ['si', 'sì'], ['no', 'no']], leggi: d => ({ true: 'si', false: 'no' })[d.regole?.benzina] ?? '',
    metti: (d, v) => { d.regole ||= {}; if (v) d.regole.benzina = v === 'si'; else delete d.regole.benzina; } },
  { id: 'ricarica', nome: 'Finite le bombe', tipo: 'scelta', valori: [['', 'come in tutto il gioco'], ['0', 'non ne ha altre'], ['10', 'altre dopo 10 secondi'], ['25', 'altre dopo 25 secondi'], ['60', 'altre dopo un minuto']],
    leggi: d => String(d.regole?.ricarica_s ?? ''), metti: (d, v) => { d.regole ||= {}; if (v !== '') d.regole.ricarica_s = +v; else delete d.regole.ricarica_s; }, se: d => !!d.giocatore.carico },
  { id: 'contraerea', nome: 'Contraerea nemica', tipo: 'scelta', valori: CONTRAEREA,
    leggi: (d, base) => { const s = x => (x?.contraerea || []).filter(c => nemica(d, c) && base?.contraerea.some(y => y.id === c.id)).reduce((t, c) => t + c.efficacia, 0); return s(base) ? vicino(CONTRAEREA, s(d) / s(base)) : 1; },
    metti: (d, v, base) => { for (const c of d.contraerea) { const prima = base?.contraerea.find(x => x.id === c.id); if (prima && nemica(d, c)) c.efficacia = arrotonda(Math.min(.5, prima.efficacia * v), 3); } },
    se: d => (d.contraerea || []).some(c => nemica(d, c)) },
  // cambiare mappa lascia tutto dov'è: il controllo dice chi resta in acqua o senza la sua pista
  { id: 'mappa', nome: 'Mappa', tipo: 'scelta', valori: (mappe) => [...mappe, 'mare'].filter((m, i, l) => l.indexOf(m) === i).map(m => [m, m === 'mare' ? 'mare aperto' : m.replaceAll('_', ' ')]),
    leggi: d => d.ambiente.mappa, metti: (d, v) => { d.ambiente.mappa = v; } },
];
