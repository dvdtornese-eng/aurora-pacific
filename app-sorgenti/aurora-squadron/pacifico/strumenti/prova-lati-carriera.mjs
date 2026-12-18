// Prova delle due carriere (americana e giapponese) sullo stesso profilo (regole 117, rientrate il 18/12): un salvataggio vecchio, il cambio
// di aereo, l'unione di due dispositivi e la pulizia di dati sporchi. Fa parte della build: `node strumenti/prova-lati-carriera.mjs`.
// Perché: senza le due carriere, giocare dalla parte del Giappone segnava le stesse stelle della campagna americana (le missioni hanno gli
// stessi id) e un salvataggio sincronizzato mescolava i due progressi.
const memoria = new Map();
globalThis.localStorage = { getItem: k => (memoria.has(k) ? memoria.get(k) : null), setItem: (k, v) => memoria.set(k, String(v)), removeItem: k => memoria.delete(k) };
const C = await import('../src/carriera.js');
const { MISSIONI } = await import('../src/sim/missioni.js');
let errori = 0;
const verifica = (cosa, ok, dettaglio = '') => { console.log(`${ok ? 'ok  ' : 'NO  '} ${cosa}${ok ? '' : '  ' + dettaglio}`); if (!ok) errori++; };
const id0 = MISSIONI[0].id, id1 = MISSIONI[1].id;
const fatta = { stelle: [1, 1, 0], volte: 3, riuscite: 2, tempo: 1500 };
const salva = o => C.sostituisciVero(o, true);   // come un salvataggio che arriva dall'account o da un file: passa dalla pulizia
// salvataggio vecchio, aereo giapponese: le missioni restano la carriera americana, quella giapponese parte da zero
salva({ v: 1, pilota: { nome: 'Old', nominativo: 'OLD' }, aereo: 'a6m', punti: 900, voli: 12, missioni: { [id0]: fatta }, dal: '2026-12-01', agg: 5 });
let c = C.leggiVera();
verifica('vecchio salvataggio con aereo giapponese: carriera giapponese vuota, quella americana intatta in `altro`', c.lato === 'giap' && !c.missioni[id0] && c.altro.missioni[id0].stelle[1] === 1);
// si passa all'aereo americano: ritorna il progresso di prima
verifica('p51 sbloccato', C.scegliAereo('p51'));
c = C.leggiVera();
verifica('con il p51 tornano le missioni americane', c.lato === 'usa' && c.missioni[id0].volte === 3 && !c.altro.missioni[id0]);
// si torna all'aereo giapponese: la carriera americana non si perde
C.scegliAereo('a6m'); c = C.leggiVera();
verifica('tornando all\'A6M la carriera americana resta in `altro`, quella giapponese è ancora vuota', c.lato === 'giap' && Object.keys(c.missioni).length === 0 && c.altro.missioni[id0].volte === 3);
// salvataggio nuovo con tutte e due le carriere: si rilegge com'è
salva({ v: 1, pilota: { nome: 'Due', nominativo: 'DUE' }, aereo: 'p51', punti: 900, voli: 12, lato: 'usa', missioni: { [id0]: fatta }, altro: { missioni: { [id1]: { ...fatta, volte: 7 } } }, dal: '2026-12-01', agg: 6 });
c = C.leggiVera();
verifica('salvataggio con due carriere: ognuna al suo posto', c.lato === 'usa' && c.missioni[id0].volte === 3 && c.altro.missioni[id1].volte === 7);
// dati sporchi: lato strano, `altro` che non è un oggetto, missione inventata
salva({ v: 1, pilota: { nome: 'X', nominativo: 'X' }, aereo: 'p51', lato: 'marte', missioni: { inventata: fatta, [id0]: fatta }, altro: 'ciao', dal: '2026-12-01', agg: 7 });
c = C.leggiVera();
verifica('dati sporchi: lato strano = americano, `altro` vuoto, missioni inventate scartate', c.lato === 'usa' && c.missioni[id0].volte === 3 && !c.missioni.inventata && Object.keys(c.altro.missioni).length === 0);
// unione di due dispositivi: uno ha fatto una missione giapponese, l'altro una americana in più
salva({ v: 1, pilota: { nome: 'U', nominativo: 'U' }, aereo: 'p51', lato: 'usa', missioni: { [id0]: fatta }, altro: { missioni: {} }, dal: '2026-12-01', agg: 8 });
const base = C.leggiVera();
const A = JSON.parse(JSON.stringify(base)); A.aereo = 'a6m'; const Ag = C.unisci(A, A);
Ag.missioni[id1] = { ...fatta };                 // sul primo dispositivo: missione giapponese
const B = JSON.parse(JSON.stringify(base));
B.missioni[id1] = { ...fatta, volte: 9 };        // sul secondo: americana in più
const U = C.unisci(Ag, B);
const lati = x => (x.lato === 'usa' ? { usa: x.missioni, giap: x.altro.missioni } : { giap: x.missioni, usa: x.altro.missioni });
const L = lati(U);
verifica('unione: ogni lato tiene il suo progresso', L.usa[id1]?.volte === 9 && L.giap[id1]?.volte === 3 && L.usa[id0]?.volte === 3, JSON.stringify(L).slice(0, 200));
verifica('unione ripetibile (unire di nuovo non cambia niente)', JSON.stringify(C.unisci(U, U)) === JSON.stringify(U));
verifica('dopo l\'unione l\'aereo scelto decide il lato in primo piano', U.lato === (U.aereo === 'a6m' ? 'giap' : 'usa'));
console.log(errori ? `${errori} errori` : 'prova-lati-carriera: tutto ok'); process.exit(errori ? 1 : 0);
