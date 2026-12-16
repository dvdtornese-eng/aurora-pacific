// Prova della carriera del pilota (16/12): gradi Navy, medaglie, statistiche, sfide, sblocchi e salvataggio compatibile.
// `node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-carriera.mjs` (senza browser)
import { nuovaPartita } from '../src/sim/volo.js';
const memoria = new Map();
globalThis.localStorage = { getItem: k => (memoria.has(k) ? memoria.get(k) : null), setItem: (k, v) => memoria.set(k, String(v)), removeItem: k => memoria.delete(k) };
const C = await import('../src/carriera.js');
const O = await import('../src/onori.js');
const { MISSIONI } = await import('../src/sim/missioni.js');
let errori = 0;
const verifica = (cosa, ok, d) => { console.log(`${ok ? 'ok  ' : 'NO  '} ${cosa}${d ? '  ' + d : ''}`); if (!ok) errori++; };

// gradi
verifica('sei gradi Navy, da Ensign a Captain', C.GRADI.length === 6 && C.GRADI[0].nome === 'ENSIGN' && C.GRADI[5].nome === 'CAPTAIN');
verifica('gradoDi sulle soglie', C.gradoDi(0) === 0 && C.gradoDi(5) === 1 && C.gradoDi(14) === 1 && C.gradoDi(15) === 2 && C.gradoDi(999) === 5);

// un salvataggio vecchio (senza i campi nuovi) si legge e si completa
const vecchio = { v: 1, pilota: { nome: 'Old', nominativo: 'OLD' }, aereo: 'p51', punti: 900, voli: 12, vittorie: 31, migliore: 6, secondi: 3000, bombardieri: 3, terra: 2, missioni: { [MISSIONI[0].id]: { stelle: [1, 1, 0], volte: 3, riuscite: 2, tempo: 1500 } }, trofei: { primo: '2026-12-01' }, dal: '2026-12-01', agg: 5 };
memoria.set('aurora-pacifico:carriera', JSON.stringify(vecchio));
let c = C.leggiVera();
verifica('il salvataggio vecchio si legge intatto', c.punti === 900 && c.vittorie === 31 && c.missioni[MISSIONI[0].id].stelle[1] === 1 && c.pilota.nome === 'Old');
verifica('i campi nuovi partono da zero', c.navi === 0 && c.appontaggi === 0 && c.missioni[MISSIONI[0].id].sfide.join() === '0,0' && typeof c.medaglie === 'object');
verifica('grado Lieutenant Commander con 31 vittorie', C.GRADI[C.gradoDi(c.vittorie)].nome === 'LIEUTENANT COMMANDER');

// un volo di missione riuscito: sfide, statistiche, medaglie
const m0 = MISSIONI[0];
const volo = (o = {}) => {
  const s = nuovaPartita(3, 'dogfight');
  Object.assign(s, { passo: 60 * 100, finitoAl: 60 * 100, esito: 1, abbattuti: 4, spari: 200, centrati: 100, abbattutoVolte: 0, schianti: 0, naviAffondate: 0 }, o);
  s.mis = o.mis || { def: m0, saluteMin: 100, b17Salvi: -1, fatti: [], prossimo: 0, scortaFine: -1 };
  return s;
};
const r1 = C.contaVolo(volo());
c = C.leggi();
verifica('il volo conta statistiche e punti', c.voli === 13 && r1.totale > 0);
verifica('le sfide della missione ci sono e sono 2 diverse', O.sfideDi(m0).length === 2 && O.sfideDi(m0)[0].id !== O.sfideDi(m0)[1].id, O.sfideDi(m0).map(s => s.id).join('+'));
verifica('con volo perfetto le sfide si prendono (una volta sola)', r1.missione.sfideNuove.length === 2 && c.missioni[m0.id].sfide.every(Boolean) || r1.missione.sfide.some(Boolean));
const r2 = C.contaVolo(volo());
verifica('la seconda volta le sfide non pagano di nuovo', r2.missione.sfideNuove.every(x => !x));
verifica('la medaglia della campagna arriva col primo completamento', !!C.leggi().medaglie.campagna && r1.medaglie.includes('campagna'));
verifica('Air Medal a 10 voli', !!C.leggi().medaglie.air);

// navi, portaerei, appontaggi
const r3 = C.contaVolo(volo({ naviAffondate: 11, portaereiGiu: 2, appontaggi: 6, atterraggi: 6 }));
c = C.leggi();
verifica('navi e portaerei contate', c.navi === 11 && c.portaerei === 2 && c.appontaggi === 6 && c.atterraggi === 6);
verifica('Bronze Star, Navy Cross e Navy Commendation', !!c.medaglie.bronzo && !!c.medaglie.croce && !!c.medaglie.comm);
verifica('motivazione con grado e nome', C.motivazione('croce', c).includes('LIEUTENANT COMMANDER OLD'));

// DFC (8 in un volo) e Purple Heart
const r4 = C.contaVolo(volo({ abbattuti: 9, abbattutoVolte: 1 }));
verifica('DFC con 9 abbattimenti in un volo, Purple Heart se abbattuto e tornato', r4.medaglie.includes('dfc') && r4.medaglie.includes('cuore'));

// sblocchi: veri solo con la vista giocatore o l'interruttore spento; qui la logica pura
verifica('sblocco per medaglia: nastro stealth con l\'Air Medal', C.SBLOCCHI.nastro.stealth.ok(C.leggi()));
verifica('sblocco per gradi: livrea mare a Lieutenant', C.SBLOCCHI.livrea.mare.ok(C.leggi()));
verifica('un pilota nuovo non ha le livree', !C.SBLOCCHI.livrea.oro.ok(C.carrieraVuota()));

// salvataggio: andata e ritorno e unione senza perdite
const pulita = JSON.stringify(C.leggi());
verifica('esporta e ricarica uguali', JSON.stringify(C.daFile(C.esporta())) === JSON.stringify(C.pulisci(JSON.parse(pulita))));
const altra = C.carrieraVuota(); altra.medaglie.onore = '2026-12-16'; altra.navi = 40;
const u = C.unisci(C.leggi(), altra);
verifica('unione: medaglie, navi e sfide tenute', !!u.medaglie.onore && !!u.medaglie.air && u.navi === 40 && u.missioni[m0.id].sfide.some(Boolean));
verifica('unire due volte non cambia', JSON.stringify(C.unisci(u, altra)) === JSON.stringify(u));
verifica('peso del salvataggio con 100 missioni sotto i 64 KB', (() => { const x = C.carrieraVuota(); for (const m of MISSIONI) x.missioni[m.id] = { stelle: [1, 1, 1], volte: 9, riuscite: 9, tempo: 99999, sfide: [1, 1] }; return JSON.stringify(x).length < 64 * 1024; })());
// diario di guerra
c = C.leggi();
verifica('ogni volo scrive una pagina (tranne la scuola)', c.diario.length === 4, `pagine ${c.diario.length}`);
const pag = C.paginaDiario(c.diario[0]);
verifica('la pagina ha titolo, data e testo', pag.titolo === m0.nome && /^\d+ [A-Z]{3} \d{4}$/.test(pag.data) && pag.testo.includes('shot down'));
const sc = volo({ mis: null }); sc.scuola = { lezione: 1 };
const nPrima = C.leggi().diario.length; C.contaVolo(sc);
verifica('una lezione di scuola non scrive pagina', C.leggi().diario.length === nPrima);
const comp = volo({ gregariPersi: 2, nGregari: 3 }); C.contaVolo(comp);
const ultimo = C.leggi().diario.at(-1);
verifica('i compagni persi vanno nel diario', ultimo.p === 2 && C.paginaDiario(ultimo).testo.includes('Lost 2 wingmen'));
for (let k = 0; k < 70; k++) C.contaVolo(volo());
verifica('il diario tiene solo le ultime 60 pagine', C.leggi().diario.length === 60);
const u2 = C.unisci(C.leggi(), C.leggi());
verifica('unire il diario con se stesso non duplica', u2.diario.length === 60);
const sporca = JSON.parse(JSON.stringify(C.leggi())); sporca.diario.push({ d: 'oggi', k: 'm', m: 'x' }, { d: '2026-12-16', k: 'z' }, 7);
verifica('le pagine sporche si scartano', C.pulisci(sporca).diario.length === 60);

// i compagni di squadriglia: nomi, carriera, ferite e morti
const SQ = await import('../src/squadriglia.js');
memoria.clear();
let q = C.leggi();
const ids = C.assegnaSquadra(2);
q = C.leggi();
verifica('assegnare 2 gregari crea 2 piloti con nome', ids.length === 2 && q.squadra.length === 2 && q.squadra.every(p => /^[A-Z]\. [A-Z]+/.test(p.n)), q.squadra.map(p => p.n).join(','));
verifica('chiamare di nuovo assegna gli stessi', C.assegnaSquadra(2).join() === ids.join());
verifica('l\'anteprima non scrive reclute', C.anteprimaSquadra(4).length === 4 && C.leggi().squadra.length === 2);
const voloSq = (abb0, abb1, vivo1) => { const s = volo({ mis: null }); s.mis = { def: MISSIONI[0], saluteMin: 100, b17Salvi: -1, fatti: [], prossimo: 0, scortaFine: -1 }; s.squadra = ids; s.seme = 3; s.stormo = [{ gregario: 1, posto: 0, vivo: 1, abb: abb0 }, { gregario: 1, posto: 1, vivo: vivo1, abb: abb1 }]; return s; };
let rs = C.contaVolo(voloSq(3, 0, 1));
q = C.leggi();
verifica('abbattimenti e voli del compagno si contano', q.squadra.find(p => p.id === ids[0]).a === 3 && q.squadra.every(p => p.v === 1) && rs.squadra.some(e => e.tipo === 'promosso'));
// chi cade: o muore o torna ferito, in modo deterministico
let sorti = new Set();
for (let k = 0; k < 12; k++) { const s = voloSq(0, 0, 0); s.seme = k; const copia = C.leggi(); const r = C.contaVolo(s); const e = r.squadra.find(x => x.id === ids[1]); if (e) sorti.add(e.tipo); if (C.leggi().squadra.find(p => p.id === ids[1])?.s === 2) break; }
verifica('chi cade muore o torna ferito', sorti.size > 0 && [...sorti].every(x => x === 'caduto' || x === 'ferito'), [...sorti].join());
q = C.leggi();
verifica('ci sono sempre due piloti pronti (i caduti sono rimpiazzati)', C.assegnaSquadra(2).length === 2 && C.leggi().squadra.filter(p => p.s !== 2).length >= 2);
// ferito: guarisce dopo due voli senza di lui
const f = JSON.parse(JSON.stringify(C.leggi())); f.squadra.push({ id: 99, n: 'X. TEST', a: 5, v: 4, s: 1, r: 2 }); f.reclute = 99; C.sostituisci(f, true);
const only = [...C.assegnaSquadra(2)];
verifica('il ferito non vola finché non guarisce', !only.includes(99));
const voloAltri = () => { const s = voloSq(0, 0, 1); s.squadra = only; return s; };
C.contaVolo(voloAltri()); C.contaVolo(voloAltri());
verifica('dopo due voli il ferito è di nuovo in forma', C.leggi().squadra.find(p => p.id === 99).r === 0 && C.assegnaSquadra(2).includes(99));
// salvataggio vecchio (senza squadra) e pulizia
const vv = C.pulisci(vecchio);
verifica('un salvataggio senza squadra parte con la squadra vuota', vv.squadra.length === 0 && vv.reclute === 0);
const brutta = JSON.parse(JSON.stringify(C.leggi())); brutta.squadra = [{ id: 1, n: '<b>HACK</b>', a: -3, v: 5, s: 9, r: 4 }, { id: 1, n: 'DUP' }, 5, { n: 'NOID' }];
const pul = C.pulisci(brutta);
verifica('i piloti sporchi si ripuliscono', pul.squadra.length === 1 && !/[<>]/.test(pul.squadra[0].n) && pul.squadra[0].a === 0 && pul.squadra[0].s === 2 && pul.squadra[0].r === 0, JSON.stringify(pul.squadra));
const A = { ...C.carrieraVuota(), squadra: [{ id: 1, n: 'J. DUNN', a: 2, v: 3, s: 0, r: 0 }], reclute: 1 }, B = { ...C.carrieraVuota(), squadra: [{ id: 1, n: 'J. DUNN', a: 4, v: 5, s: 0, r: 0 }, { id: 2, n: 'R. HALE', a: 0, v: 1, s: 2, r: 0 }], reclute: 2 };
const U = C.unisci(A, B), U2 = C.unisci(U, B);
verifica('unire le squadriglie tiene la copia più esperta e non duplica', U.squadra.length === 2 && U.squadra[0].a === 4 && JSON.stringify(U) === JSON.stringify(U2) && U.reclute === 2);
verifica('i gradi dei compagni salgono con gli abbattimenti', SQ.gradoCompagno(0) === 0 && SQ.gradoCompagno(3) === 1 && SQ.gradoCompagno(30) === 4);

// il fronte del Pacifico: isole, pressione, presa e perdita, rinforzi e perdite di squadriglia
const FR = await import('../src/fronte.js');
memoria.clear();
let fc = C.leggi();
let F0 = FR.fronte(fc);
verifica('10 isole, nessuna nostra a carriera vuota; il fronte è la prima', F0.isole.length === 10 && F0.linea === 0 && F0.isole[0].stato === 'fronte' && F0.isole[1].stato === 'nemica');
verifica('un salvataggio vecchio senza fronte parte da pressione zero', C.pulisci(vecchio).fronte.pen.every(x => x === 0) && C.pulisci({ ...vecchio, fronte: { pen: [999, -4, 'x'] } }).fronte.pen.slice(0, 3).join() === '60,0,0');
const del = k => MISSIONI.filter(m => m.capitolo === k);
const volaMis = (def, esito) => { const s = nuovaPartita(5, 'dogfight'); Object.assign(s, { passo: 60 * 90, finitoAl: 60 * 90, esito, abbattuti: 3, spari: 100, centrati: 50 }); s.mis = { def, saluteMin: 100, b17Salvi: -1, fatti: def.obiettivi.map(() => esito > 0 ? 1 : -1), prossimo: 0, scortaFine: -1 }; return s; };
// completa le prime 9 missioni del capitolo 1 (diretto sui dati), poi la decima in volo: l'isola si prende
fc = C.leggi();
for (const m of del(1).slice(0, 9)) fc.missioni[m.id] = { stelle: [1, 0, 0], volte: 1, riuscite: 1, tempo: 100, sfide: [0, 0] };
C.sostituisci(fc, true);
const ultimaM = del(1)[9];
let rf = C.contaVolo(volaMis(ultimaM, -1));
fc = C.leggi();
verifica('una missione fallita alza la pressione di 8 e non prende l\'isola', rf.fronte && rf.fronte.cambia === null && fc.fronte.pen[0] === 8 && !FR.isola(fc, 1).presa);
rf = C.contaVolo(volaMis(ultimaM, 1));
fc = C.leggi();
verifica('completata l\'ultima missione l\'isola è presa: il fronte avanza e arriva un rinforzo', rf.fronte.cambia === 'presa' && FR.fronte(fc).linea === 1 && FR.fronte(fc).isole[1].stato === 'fronte' && rf.squadra.some(e => e.tipo === 'rinforzo'), JSON.stringify(rf.fronte));
verifica('la presa fa scendere la pressione di 4', fc.fronte.pen[0] === 4);
// controffensiva: molte missioni fallite su un'isola presa la fanno perdere
let persa = null, nf = 0;
for (let k = 0; k < 8 && !persa; k++) { const r = C.contaVolo(volaMis(ultimaM, -1)); nf++; if (r.fronte.cambia === 'persa') persa = r; }
fc = C.leggi();
verifica('dopo troppe sconfitte l\'isola si perde: il fronte arretra e un compagno resta ferito', !!persa && FR.fronte(fc).isole[0].stato === 'persa' && FR.fronte(fc).linea === 0 && fc.squadra.some(p => p.s === 1), `dopo ${nf} sconfitte, pen ${fc.fronte.pen[0]}`);
const rRip = C.contaVolo(volaMis(ultimaM, 1));
verifica('vincere di nuovo la riprende', rRip.fronte.cambia === 'ripresa' && FR.fronte(C.leggi()).isole[0].stato === 'tenuta', JSON.stringify(rRip.fronte));
const cb = C.contaVolo(volaMis(ultimaM, 0));
verifica('una missione lasciata a metà non tocca il fronte', cb.fronte === null);
const mg = C.unisci(C.leggi(), { ...C.carrieraVuota(), voli: 2, fronte: { pen: [50, 0, 0, 0, 0, 0, 0, 0, 0, 0] } });
verifica('unire due carriere tiene il fronte di quella con più voli, in modo ripetibile', mg.fronte.pen[0] === C.leggi().fronte.pen[0] && JSON.stringify(C.unisci(mg, mg)) === JSON.stringify(mg));
verifica('la missione consigliata è la prima non fatta', FR.missioneConsigliata(C.leggi(), 2).id === del(2)[0].id);
console.log(errori ? `${errori} NON RIUSCITE` : 'tutto ok');
process.exit(errori ? 1 : 0);
