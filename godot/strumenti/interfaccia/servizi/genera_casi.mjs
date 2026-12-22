// Casi di parità: carriere casuali (anche vecchie, incomplete, rovinate) passate alla VERA carriera.js del gioco web.
// Stesso seme = stesso file. Uso:
//   node godot/strumenti/interfaccia/servizi/genera_casi.mjs [cartella del gioco] [uscita.json] [quanti] [seme]
import { createHash } from 'node:crypto';
import { writeFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { pathToFileURL } from 'node:url';

const RADICE = resolve(import.meta.dirname, '../../../..');
const [pac = resolve(RADICE, 'app-sorgenti/aurora-squadron/pacifico'), uscita = resolve(RADICE, 'godot/prove/interfaccia/casi_carriera.json'),
  quanti = '48', seme = '1942'] = process.argv.slice(2);
const OGGI = '2026-12-22';   // la data è bloccata qui e in Godot, così i due lati segnano gli stessi trofei
const DataVera = Date;
globalThis.Date = class extends DataVera {
  constructor(...a) { if (a.length) super(...a); else super(2026, 11, 22, 12, 0, 0); }
};
const carica = f => import(pathToFileURL(resolve(pac, 'src', f)).href);
const { pulisci, unisci } = await carica('carriera.js');
const { MISSIONI } = await carica('sim/missioni.js');
const { CATALOGO, TROFEI, MEDAGLIE } = await carica('carriera.js');

let stato = Number(seme) >>> 0;
const caso = () => { stato = (stato + 0x6d2b79f5) >>> 0; let t = stato; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
const n = max => Math.floor(caso() * max);
const uno = a => a[n(a.length)];
const si = p => caso() < p;
const lista = (max, f) => Array.from({ length: n(max + 1) }, f);
const data = () => uno(['2026-12-01', '2026-12-09', '2026-12-18', '2025-01-31', OGGI]);
const testo = () => uno(['', 'Rookie', 'maverick', '  spazi   doppi  ', 'a<b>c', 'tab\tnuova\nriga', 'straße ﬁne ǆ', 'ÈÀÒ perché', 'ξένος ß',
  'x'.repeat(30), 'ß'.repeat(14), '\u00a0\u3000giro\u2003largo\ufeff', 'sei 😀 volte 😀', '\u0001\u007f\u0085ok', '"virgolette" \\ barra /', 'Ünïcödé ΐ ŉ']);
const spazzatura = () => uno([null, true, false, 0, 1, -1, 2.5, -7.9, 1e12, 1e21, '', ' 12 ', '0x1f', '1e3', 'abc', 'Infinity', '-Infinity', '.5', '5.', [], [5], ['7'], [1, 2], [null], {}, { a: 1 }, 'toro', testo()]);

function missioni() {
  const r = {};
  const modo = n(4);
  const piena = modo === 3 && si(0.08);   // campagna finita con tutte le stelle (rara: pesa)
  const fino = modo === 0 ? 0 : piena ? MISSIONI.length : modo === 1 ? n(6) : n(14);
  for (let i = 0; i < fino; i++) {
    if (piena) { r[MISSIONI[i].id] = { stelle: [1, 1, 1], volte: 1, riuscite: 1, tempo: 100, sfide: [1, 1] }; continue; }
    if (si(0.08)) continue;
    r[MISSIONI[i].id] = { stelle: [si(0.93) ? 1 : 0, si(0.7) ? 1 : 0, si(0.6) ? 1 : 0], volte: n(9), riuscite: n(5), tempo: si(0.3) ? 0 : n(40000), sfide: [n(2), n(2)] };
  }
  if (si(0.1)) r.inventata = { stelle: [1, 1, 1] };
  return r;
}
const fronte = () => ({ pen: Array.from({ length: si(0.9) ? 10 : n(14) }, () => (si(0.1) ? spazzatura() : n(70))) });
const pagina = () => ({ d: data(), k: uno(['m', 'd', 'o']), m: uno(MISSIONI.slice(0, 4)).id, e: n(2), a: n(5), t: n(3), v: n(2), p: n(2), g: n(4), s: n(4), T: uno([60, 61, 90000]), i: n(6) });
const pilota = () => ({ id: 1 + n(30), n: uno(['J. DUNN', 'r. hale', 'B. MORENO', 'ß. long nome lunghissimo', '']), a: n(20), v: n(6), s: n(3), r: n(4) });
const voceTop = () => ({ p: uno([0, 100, 100, 500, 900, n(5000)]), o: n(5), d: data(), n: uno(['PILOT', 'Rookie']), a: uno(['p51', 'a6m', 'NO!', '']), g: si(0.3) ? data() : '', m: uno(['', 'notte', 'tempesta', 'altro']) });

function carriera() {
  const c = {
    v: 1, pilota: { nome: testo(), nominativo: testo() }, aereo: uno([...CATALOGO.map(a => a.id), 'p51', 'ufo']),
    punti: uno([0, n(500), n(100000)]), voli: uno([0, n(9), n(80)]), vittorie: uno([0, n(10), n(160)]), migliore: n(20), secondi: n(100000),
    bombardieri: n(20), terra: n(40), navi: n(20), portaerei: uno([0, 0, 1, 3]), appontaggi: n(9), atterraggi: n(9), abbattuto: n(5), schianti: n(5),
    missioni: missioni(),
    trofei: Object.fromEntries(lista(4, () => [uno(TROFEI).id, uno([data(), data(), 'ieri'])])),
    medaglie: Object.fromEntries(lista(3, () => [uno(MEDAGLIE).id, data()])),
    diario: si(0.03) ? Array.from({ length: 64 }, pagina) : lista(8, pagina),
    dal: data(), lato: uno(['usa', 'giap']), altro: { missioni: missioni(), fronte: fronte() }, rotta: uno(['', 'hawaii', 'australia', 'luna']),
    fronte: fronte(), squadra: si(0.03) ? Array.from({ length: 40 }, pilota) : lista(9, pilota), reclute: n(40),
    sopravvivenza: { partite: n(30), record: n(3000), onda: n(12), top: si(0.05) ? Array.from({ length: 20 }, voceTop) : lista(12, voceTop), giorno: { d: si(0.6) ? data() : '', p: n(900), o: n(6), partite: n(4) } },
    agg: uno([0, 0, 1000, 1766000000000, 1766000000001, n(100000)]),
  };
  return c;
}

// guasta un punto a caso, a qualsiasi profondità
function guasta(x) {
  const chiavi = Object.keys(x);
  if (!chiavi.length) return;
  const k = uno(chiavi);
  if (x[k] && typeof x[k] === 'object' && si(0.7)) return guasta(x[k]);
  if (si(0.3)) { if (Array.isArray(x)) x.splice(Number(k), 1); else delete x[k]; } else x[k] = spazzatura();
}
function qualunque() {
  const tipo = n(100);
  const c = carriera();
  if (tipo < 35) return c;
  if (tipo < 50) {   // vecchia: senza le voci arrivate dopo
    for (const k of ['lato', 'altro', 'rotta', 'fronte', 'squadra', 'reclute', 'sopravvivenza', 'diario', 'medaglie', 'navi', 'portaerei', 'appontaggi', 'atterraggi', 'abbattuto', 'schianti']) delete c[k];
    return c;
  }
  if (tipo < 65) { for (const k of Object.keys(c)) if (si(0.4)) delete c[k]; return c; }   // incompleta
  if (tipo < 93) { for (let i = 1 + n(25); i > 0; i--) guasta(c); if (si(0.3)) c.campoNuovo = { x: 1 }; return c; }
  return uno([null, [], [c], 'testo', 5, {}, true, { pilota: [], missioni: [], sopravvivenza: [], fronte: 'x' }]);
}

const assegnati = new Set();   // trofei e medaglie che unisci() ha dato da sé: servono a dire quanto coprono i casi
const casi = [];
for (let i = 0; i < Number(quanti); i++) {
  const x = qualunque();
  // metà delle volte la seconda è parente della prima: stesse voci da fondere
  let y = qualunque();
  if (si(0.5) && x && typeof x === 'object' && !Array.isArray(x)) {
    y = JSON.parse(JSON.stringify(x));
    for (let k = 1 + n(8); k > 0; k--) { const z = carriera(); const voce = uno(Object.keys(z)); y[voce] = z[voce]; }
    if (y.squadra?.length && si(0.5)) y.squadra = [...y.squadra].reverse();
  }
  const a = JSON.stringify(x), b = JSON.stringify(y);
  const da = () => [JSON.parse(a), JSON.parse(b)];
  const [p, q] = da(), [r, s] = da();
  const fuso = unisci(JSON.parse(a), JSON.parse(b)), prima = [pulisci(JSON.parse(a)), pulisci(JSON.parse(b))];
  for (const k of ['trofei', 'medaglie']) for (const id of Object.keys(fuso?.[k] ?? {})) if (!prima.some(z => z?.[k][id])) assegnati.add(`${k}:${id}`);
  // del risultato del web basta l'impronta: il file resta piccolo
  const impronta = v => createHash('sha256').update(JSON.stringify(v), 'utf8').digest('hex').slice(0, 16);
  casi.push({ a, b, pa: impronta(pulisci(JSON.parse(a))), pb: impronta(pulisci(JSON.parse(b))), ab: impronta(unisci(p, q)), ba: impronta(unisci(s, r)) });
}
writeFileSync(uscita, `{"oggi":"${OGGI}","casi":[\n${casi.map(c => JSON.stringify(c)).join(',\n')}\n]}\n`);
console.log(`casi generati: ${casi.length} coppie (seme ${seme}); premi assegnati dall'unione almeno una volta: ${assegnati.size}`);
console.log('  ' + [...assegnati].sort().join(' '));
