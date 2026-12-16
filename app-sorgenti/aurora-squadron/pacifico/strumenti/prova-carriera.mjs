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
console.log(errori ? `${errori} NON RIUSCITE` : 'tutto ok');
process.exit(errori ? 1 : 0);
