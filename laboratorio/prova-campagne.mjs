// Prove delle campagne: la logica di campagne.mjs e il file missioni.txt di online/scene.mjs.
//   node laboratorio/prova-campagne.mjs
import { mkdtempSync, writeFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import path from 'node:path';
import assert from 'node:assert/strict';
import { posto, conPosto, raggruppa, sposta, togli, aggiungi, postoNuovo, rinomina, cambiate, fileOrdine } from './campagne.mjs';
import { missioni } from './online/scene.mjs';

let fatte = 0;
const prova = (nome, f) => { try { f(); fatte++; } catch (e) { console.error(`✗ ${nome}\n  ${e.message}`); process.exitCode = 1; } };
const voce = (file, campagna = '', capitolo = '', numero = 0, chiave) => ({ file, titolo: file, campagna, capitolo, numero, chiave });
const in_fila = (voci, nome) => raggruppa(voci).campagne.find(c => c.nome === nome)?.voci.map(v => `${v.file} ${v.capitolo}${v.numero}`) || [];

const inizio = () => [voce('s'), voce('c', 'Sud', 'due', 3), voce('a', 'Sud', '', 1), voce('b', 'Sud', 'due', 2), voce('n', 'Nord', '', 1)];

prova('il posto è sempre scritto per intero, e ciò che è vuoto non va nel documento', () => {
  assert.deepEqual(posto({}), { campagna: '', capitolo: '', numero: 0 });
  assert.deepEqual(posto({ campagna: '  Sud ', capitolo: 3, numero: '2' }), { campagna: 'Sud', capitolo: '', numero: 2 });
  assert.deepEqual(conPosto({ x: 1, campagna: 'Sud', capitolo: 'due', numero: 4 }, { numero: 0 }), { x: 1 });
  assert.deepEqual(conPosto({ x: 1 }, { campagna: 'Nord', numero: 2 }), { x: 1, campagna: 'Nord', numero: 2 });
});

prova('raggruppa: campagne per nome, missioni per capitolo e numero, le partite singole a parte', () => {
  const { campagne, singole } = raggruppa(inizio());
  assert.deepEqual(campagne.map(c => c.nome), ['Nord', 'Sud']);
  assert.deepEqual(in_fila(inizio(), 'Sud'), ['a 1', 'b due2', 'c due3']);
  assert.deepEqual(singole.map(v => v.file), ['s']);
});

prova('su e giù: i posti restano, le missioni si scambiano, numeri da 1', () => {
  const v = inizio(), giu = sposta(v, 'a', 1);
  assert.deepEqual(in_fila(giu, 'Sud'), ['b 1', 'a due2', 'c due3']);
  assert.deepEqual(in_fila(sposta(giu, 'a', -1), 'Sud'), in_fila(v, 'Sud'));
  assert.equal(sposta(v, 'a', -1), v);
  assert.equal(sposta(v, 'c', 1), v);
  assert.equal(sposta(v, 's', 1), v);
  assert.deepEqual(v, inizio(), 'le voci di partenza sono cambiate');
  // numeri con buchi o doppi tornano in fila
  assert.deepEqual(in_fila(sposta([voce('a', 'X', '', 4), voce('b', 'X', '', 9)], 'b', -1), 'X'), ['b 1', 'a 2']);
});

prova('togli, aggiungi, missione nuova, rinomina', () => {
  const v = inizio(), senza = togli(v, 'b');
  assert.deepEqual(in_fila(senza, 'Sud'), ['a 1', 'c due2']);
  assert.deepEqual(senza.find(x => x.file === 'b'), voce('b'));
  assert.deepEqual(in_fila(aggiungi(senza, 'b', 'Sud'), 'Sud'), ['a 1', 'c due2', 'b due3']);
  assert.equal(aggiungi(v, 'n', 'Sud'), v, 'una che ha già la campagna non si aggiunge');
  assert.deepEqual(postoNuovo(v, 'Sud'), { campagna: 'Sud', capitolo: 'due', numero: 4 });
  assert.deepEqual(postoNuovo(v, 'Mai vista'), { campagna: 'Mai vista', capitolo: '', numero: 1 });
  assert.deepEqual(raggruppa(rinomina(v, 'Sud', 'Est')).campagne.map(c => c.nome), ['Est', 'Nord']);
});

prova('cambiate e file «ordine»: solo le missioni pubblicate che in rete stanno altrove', () => {
  const v = [voce('a', 'Sud', '', 1, 'm1'), voce('b', 'Sud', '', 2), voce('c', 'Sud', '', 3, 'm3')];
  const online = new Map([['m1', posto(v[0])], ['m3', posto(v[2])]]);
  assert.deepEqual(cambiate(v, v), []);
  assert.equal(fileOrdine(v, online), null);
  const poi = sposta(v, 'b', -1);
  assert.deepEqual(cambiate(v, poi).map(x => x.file), ['a', 'b']);
  assert.deepEqual(fileOrdine(poi, online), { ordine: { m1: { campagna: 'Sud', capitolo: '', numero: 2 } } });
  assert.deepEqual(fileOrdine(togli(v, 'a'), online).ordine, { m1: { campagna: '', capitolo: '', numero: 0 }, m3: { campagna: 'Sud', capitolo: '', numero: 2 } });
  // solo bozze cambiate: nessuna conferma
  assert.equal(fileOrdine(sposta([voce('a', 'Sud', '', 1), voce('b', 'Sud', '', 2)], 'b', -1), online), null);
});

// ---- missioni.txt ----
const A = 'm20260101000000', B = 'm20260101000001', C = 'm20260101000002';
const data = n => `202602010000${String(n).padStart(2, '0')}`;
const doc = (chiave, dove = {}, altro = {}) => ({ studio: 1, titolo: `Titolo ${chiave.slice(-1)}`, base: 'op1-m1', missione: { id: 'x' }, chiave, ...dove, ...altro });
function con(file) {
  const d = mkdtempSync(path.join(tmpdir(), 'missioni-'));
  const avvisi = [], vero = console.warn;
  console.warn = x => avvisi.push(x);
  try {
    for (const [nome, x] of Object.entries(file)) writeFileSync(path.join(d, `${nome}.json`), typeof x === 'string' ? x : JSON.stringify(x));
    const { missioni: m } = missioni(d);
    return { m, avvisi, fila: m.map(x => `${x.chiave.slice(-1)} ${x.campagna || '-'} ${x.numero}`) };
  } finally { console.warn = vero; rmSync(d, { recursive: true, force: true }); }
}

prova('missioni.txt: campagna, numero e chiave in ordine, le singole in fondo, il documento com’è nel file', () => {
  const primo = JSON.stringify(doc(B, { campagna: 'Sud', numero: 2 }), null, 1) + '\n';
  const r = con({ [`${B}-${data(1)}`]: primo, [`${A}-${data(2)}`]: doc(A), [`${C}-${data(3)}`]: doc(C, { campagna: 'Sud', numero: 1 }), LEGGIMI: 'niente' });
  assert.deepEqual(r.fila, ['2 Sud 1', '1 Sud 2', '0 - 0']);
  assert.deepEqual(r.m[1], { chiave: B, titolo: 'Titolo 1', campagna: 'Sud', capitolo: '', numero: 2, documento: primo });
  assert.deepEqual(Object.keys(r.m[0]), ['chiave', 'titolo', 'campagna', 'capitolo', 'numero', 'documento']);
  assert.deepEqual(r.avvisi, []);
});

prova('per ogni chiave vale l’ultimo file; uno scenario va bene', () => {
  const r = con({ [`${A}-${data(2)}`]: doc(A, {}, { titolo: 'nuovo' }), [`${A}-${data(1)}`]: doc(A, {}, { titolo: 'vecchio' }),
    [`${B}-${data(1)}`]: doc(B, {}, { base: 'midway', missione: {}, scenario: { flotte: [] } }) });
  assert.deepEqual(r.m.map(x => x.titolo), ['nuovo', 'Titolo 1']);
});

prova('ordine più vecchio e più nuovo del file della missione', () => {
  const ordine = { ordine: { [A]: { campagna: 'Nord', capitolo: 'uno', numero: 7 }, m99999999999999: { campagna: 'x', numero: 1 } } };
  const missione = doc(A, { campagna: 'Sud', numero: 1 });
  assert.deepEqual(con({ [`ordine-${data(1)}`]: ordine, [`${A}-${data(2)}`]: missione }).fila, ['0 Sud 1']);
  assert.deepEqual(con({ [`${A}-${data(1)}`]: missione, [`ordine-${data(2)}`]: ordine }).fila, ['0 Nord 7']);
  // stessa ora: prima la missione, poi l'ordine
  assert.deepEqual(con({ [`ordine-${data(1)}`]: ordine, [`${A}-${data(1)}`]: missione }).fila, ['0 Nord 7']);
});

prova('ritirata e poi ripubblicata', () => {
  const via = { studio: 1, chiave: A, via: true };
  const file = { [`${A}-${data(1)}`]: doc(A, { campagna: 'Sud', numero: 1 }), [`${A}-${data(2)}`]: via };
  assert.deepEqual(con(file).fila, []);
  // un ordine arrivato mentre era ritirata non la riporta, e non comanda su quella ripubblicata dopo
  file[`ordine-${data(3)}`] = { ordine: { [A]: { campagna: 'Nord', numero: 5 } } };
  assert.deepEqual(con(file).fila, []);
  file[`${A}-${data(4)}`] = doc(A, { campagna: 'Est', numero: 2 });
  assert.deepEqual(con(file).fila, ['0 Est 2']);
});

prova('un file rotto si salta con un avviso, e resta buono ciò che c’era', () => {
  const r = con({
    [`${A}-${data(1)}`]: doc(A),
    [`${A}-${data(2)}`]: '{"studio":1,',
    [`${A}-${data(3)}`]: doc(B),                                  // la chiave non è quella del nome
    [`${B}-${data(1)}`]: { ...doc(B), studio: 2 },
    [`${C}-${data(1)}`]: doc(C, {}, { missione: 'no' }),
    [`${C}-${data(2)}`]: doc(C, {}, { titolo: 'x'.repeat(400001) }),
    [`ordine-${data(4)}`]: { ordine: [] },
    [`ordine-${data(5)}`]: 'null',
    'm12-20260101000000': doc(A),                                 // nome che non conta
  });
  assert.deepEqual(r.fila, ['0 - 0']);
  assert.equal(r.avvisi.length, 7);
  assert.ok(r.avvisi.every(a => a.startsWith('::warning::')));
});

prova('senza la cartella non c’è niente', () => assert.deepEqual(missioni('/non/c-e'), { missioni: [] }));

console.log(`${fatte} prove passate${process.exitCode ? ', qualcuna no' : ''}`);
