// Prova delle due carriere (americana e giapponese) sullo stesso profilo (regole 78): salvataggi vecchi, cambio di aereo, unione, via del fronte.
// `node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-lati-carriera.mjs`
const memoria = new Map();
globalThis.localStorage = { getItem: k => (memoria.has(k) ? memoria.get(k) : null), setItem: (k, v) => memoria.set(k, String(v)), removeItem: k => memoria.delete(k) };
const C = await import('../src/carriera.js');
const { MISSIONI } = await import('../src/sim/missioni.js');
let errori = 0;
const verifica = (cosa, ok) => { console.log(`${ok ? 'ok  ' : 'NO  '} ${cosa}`); if (!ok) errori++; };
const id0 = MISSIONI[0].id, id1 = MISSIONI[1].id;
const fatta = { stelle: [1, 1, 0], volte: 3, riuscite: 2, tempo: 1500 };
// salvataggio vecchio, aereo giapponese: le missioni restano la carriera americana, quella giapponese parte da zero
memoria.set('aurora-pacifico:carriera', JSON.stringify({ v: 1, pilota: { nome: 'Old', nominativo: 'OLD' }, aereo: 'a6m', punti: 900, voli: 12, missioni: { [id0]: fatta }, dal: '2026-12-01', agg: 5 }));
let c = C.leggiVera();
verifica('vecchio salvataggio con aereo giapponese: carriera giapponese vuota', c.lato === 'giap' && !c.missioni[id0] && c.altro.missioni[id0].stelle[1] === 1);
// si passa all'aereo americano: ritorna il progresso di prima
verifica('p51 sbloccato', C.scegliAereo('p51'));
c = C.leggiVera();
verifica('con il p51 tornano le missioni americane', c.lato === 'usa' && c.missioni[id0].volte === 3 && !c.altro.missioni[id0]);
// la via del fronte entra nella carriera
C.scegliRotta('australia');
verifica('la via sta nella carriera e nel salvataggio', C.leggiVera().rotta === 'australia' && JSON.parse(memoria.get('aurora-pacifico:carriera')).rotta === 'australia');
// unione di due dispositivi: uno ha fatto una missione giapponese, l'altro una americana in più
const A = C.leggiVera();
A.aereo = 'a6m'; const Ag = C.unisci(A, A);
Ag.missioni[id1] = { ...fatta };            // sul primo: missione giapponese
const B = JSON.parse(JSON.stringify(C.leggiVera()));
B.missioni[id1] = { ...fatta, volte: 9 };     // sul secondo: americana in più
const U = C.unisci(Ag, B);
const lati = x => (x.lato === 'usa' ? { usa: x, giap: x.altro } : { giap: x, usa: x.altro });
const L = lati(U), Uusa = U;
verifica('unione: ogni lato tiene il suo progresso', L.usa.missioni[id1]?.volte === 9 && L.giap.missioni[id1]?.volte === 3 && L.usa.missioni[id0]?.volte === 3);
verifica('unione ripetibile', JSON.stringify(C.unisci(Uusa, Uusa)) === JSON.stringify(Uusa));
console.log(errori ? `${errori} errori` : 'tutto ok'); process.exit(errori ? 1 : 0);
