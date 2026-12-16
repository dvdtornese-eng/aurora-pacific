// Aurora Squadron: Pacific 1942 — le missioni della campagna (6/12, Davide: «Manca la campagna di gioco… Le missioni
// della campagna di gioco un po tipo Asphalt»).
//
// Come in Asphalt: missioni brevi divise in capitoli, ognuna con il suo obiettivo e fino a tre stelle (una per averla
// completata, due per le prove in più). Le stelle aprono i capitoli successivi, i punti (in carriera.js, fuori dalla
// simulazione) aprono gli aerei. Ogni missione si vola in un'arena come quella del Dogfight (vedi mondo.js), così vanno
// anche sul telefono, dove c'è solo il Dogfight; ma ognuna ha la sua zona del mondo (`zona`, 6/12 pom., Davide: «che
// l'aereo si trovi sempre in posizioni diverse dello scenario… cambiare il centro di partenza e quindi la sandbox»):
// stesse misure dell'ARENA (raggio, tetto, quota di partenza), centro spostato. Le zone stanno tutte tra Midway e la
// barriera o appena fuori, lontane dalle isole nemiche dei quattro scenari e dai muri delle isole vicine.
//
// Questo file fa parte della simulazione: stesse regole di volo.js (niente Math.random, niente trigonometria di Math,
// tutto ciò che decide la partita entra nell'impronta). Non importa volo.js (che importa questo file): i passi al
// secondo sono scritti qui sotto.
//
// Una missione è fatta di:
//   zona        il centro dell'arena (cx, cz, in metri) e il nome del posto per il briefing (luogo)
//   ondate      gli Zero di nemici.js che attaccano il giocatore (come nel Dogfight), e da quando (primaOndata, secondi)
//   eventi      cose che succedono a un certo secondo: un'incursione di bombardieri verso Eastern Island ('incursione'),
//               B-17 da proteggere in cerchio sopra la laguna ('scorta'), Zero che danno la caccia ai B-17 ('caccia')
//   obiettivi   'zeri' (abbattere tutti gli Zero delle ondate), 'bombardieri' (abbatterne almeno n), 'scorta' (almeno
//               `vivi` B-17 ancora in volo quando la scorta finisce); d'attacco (D1, regole 31): 'navi' (affondare n navi
//               nemiche), 'terra' (distruggere n bersagli a terra: aerei parcheggiati e mezzi), 'cannoni' (n postazioni di contraerea)
//   attacco     (D1) true = missione d'attacco: ha le armi bombe, grappolo e razzi (armi.js) e la contraerea (nemici.js).
//               `scenario` (1..4) ne fissa il posto: la base o la flotta di quello scenario stanno dentro la sua arena;
//               `operazione`: dalla 3 la contraerea fa anche danno (D4), prima è solo disturbo
//   (41, regole 42) eventi 'flotta' (prepara la portaerei amica da difendere: `s.nave`), 'siluranti' (n B5N a pelo d'acqua
//               verso la portaerei) e 'incursione' con `nave: true` (bombardieri sulla portaerei, non su Midway); obiettivo
//               'flotta' (la portaerei regge e gli attaccanti sono finiti, fallita se affonda); stella 'nave' (min % di scafo)
//   stelle      le due stelle in più: 'tempo' (entro s secondi), 'integro' (salute mai sotto metà, nessuno schianto),
//               'bombe' (al massimo max bombe su Midway), 'bombardieri' (almeno n giù), 'b17' (almeno n B-17 salvi),
//               'abbattuti' (almeno n aerei giù in tutto), 'precisione' (almeno p dei colpi a segno),
//               'cannoni' (almeno n postazioni distrutte), 'ordigni' (D1: al massimo n bombe e razzi usati)
// La missione finisce quando ogni obiettivo è deciso: riuscita se sono tutti fatti, fallita appena uno non si può più fare.

import { incursioneMissione, cacciaMissione, scortaMissione, siluranteMissione, picchiataMissione, ricognitoreMissione, creaFlotta } from './battaglia.js';
import { giapponese } from '../lato.js';
import { GIAPPONE } from '../squadre.js';
import { ARENA } from './mondo.js';
import { STATO } from './nemici.js';
import { svegliaNavi, nominaCorazzata } from './navi.js';
import { aggiungiGregario } from './gregari.js';

const HZ = 60;   // passi al secondo (come PASSO in volo.js)

// i capitoli: `stelle` = stelle che servono per aprirlo (contate su tutte le missioni)
export const CAPITOLI = [
  { id: 1, nome: 'DAWN PATROL', testo: 'June 1942. The Japanese fleet is somewhere north-west of Midway. First patrols, first contacts.', stelle: 0 },
  { id: 2, nome: 'THE RAID', testo: 'The strike force has found the atoll. Bombers and Zeros come in waves: the runways must hold.', stelle: 5 },
  // (D3) dal terzo capitolo ogni capitolo è un'operazione da dieci missioni, e l'ultima è un finale
  { id: 3, nome: 'FLAK ALLEY', testo: 'Their guns have learned to hit back. Attack missions now face real anti-aircraft fire.', stelle: 0 },
  { id: 4, nome: 'SEA LANES', testo: 'Convoys feed the enemy advance. Cut the sea lanes, one hull at a time.', stelle: 0 },
  { id: 5, nome: 'HAWK SQUADRONS', testo: 'Their elite units are in the air. Hard difficulty from here on, and an ace with a name.', stelle: 0 },
  { id: 6, nome: 'THE AIRFIELDS', testo: 'Take the war to their runways: aircraft on the ramp, guns on the perimeter.', stelle: 0 },
  { id: 7, nome: 'CARRIER HUNT', testo: 'Find the flat-tops. Without them there is no second wave.', stelle: 0 },
  { id: 8, nome: 'STORM FRONT', testo: 'Fighters, bombers and ships all at once. Fewer breaks, bigger numbers.', stelle: 0 },
  { id: 9, nome: 'BLACK SKY', testo: 'The sky fills with smoke and black tails. The enemy is throwing everything in.', stelle: 0 },
  { id: 10, nome: 'THE LAST OPERATION', testo: 'Everything that is left, on both sides. Midway is decided here.', stelle: 0 },
];

// Le missioni (nove scritte a mano, le altre dal generatore) stanno in missioni-dati.js: qui il motore, i testi e le stelle.
import { MISSIONI_DATI } from './missioni-dati.js';
import { sbarcoStato } from './sbarco.js';
export { DIFFICOLTA } from './missioni-dati.js';
export const MISSIONI = MISSIONI_DATI;
export const MISSIONE = Object.fromEntries(MISSIONI.map(m => [m.id, m]));
// (16/12) la SOPRAVVIVENZA: ondate senza fine sopra la laguna (la portaerei amica è dentro l'arena). Non è una missione
// della campagna: non sta in MISSIONI (niente stelle, niente mappa) ma passa dalle stesse strade (nuovaPartita, HUD, debriefing).
// Le ondate non stanno nella definizione: le fa passoSopravvivenza una dopo l'altra.
export const SOPRAVVIVENZA = Object.freeze({
  id: 'survival', nome: 'SURVIVAL', capitolo: 0, livello: 0, sopravvivenza: true,
  attacco: true,   // armi d'attacco (bombe, razzi) e cannoni delle navi: le navi nemiche arrivano dalle ondate alte
  zona: { cx: ARENA.cx, cz: ARENA.cz, luogo: 'MIDWAY LAGOON' },
  testo: 'Wave after wave, with no end. Zeros first, then torpedo bombers on our carrier and bomber streams. Between waves the deck crew rearms you.',
  ondate: [], primaOndata: 0, eventi: [], obiettivi: [], stelle: [],
});
MISSIONE[SOPRAVVIVENZA.id] = SOPRAVVIVENZA;
// i numeri della sopravvivenza (di gioco, si regolano qui): vite (abbattuto o schianto), pausa di riarmo tra le ondate,
// durata massima di un'ondata prima che parta anche la successiva, punti
// (poi) pausa = la finestra per appontare sulla portaerei (bonus); scaduta, il riarmo è automatico e dopo `ripresa` parte l'ondata;
// se si è riarmati a terra l'ondata parte dopo `ripresa` dal riarmo. Navi nemiche: da ondata `naviDa`, ogni terza, `naviOgni` alla volta
// (regole 107) i modificatori di una partita (la sfida del giorno ne ha uno dalla data, o si sceglie nel foglio): moltiplicano il punteggio
export const MODIFICATORI = { notte: { molt: 1.25, nome: 'NIGHT' }, tempesta: { molt: 1.25, nome: 'STORM' }, cannoni: { molt: 1.5, nome: 'GUNS ONLY' } };
export const SURV = { vite: 3, primo: 4 * HZ, pausa: 45 * HZ, ripresa: 3 * HZ, tempoMax: 100 * HZ, punti: { aereo: 100, battaglia: 120, onda: 300, bomba: 15, nave: 300, incrociatore: 500, appontaggio: 500, boss: 1000, ricognitore: 400 }, nave: 25, dannoNave: 0.5, naviDa: 2, naviOgni: 1, naviCada: 2,
  // la crescita delle ondate (tarata con strumenti/tara-sopravvivenza.mjs): Zero = base + pendenza·n (al più max); siluranti sulle ondate
  // dispari da `siluriDa`: base + (n − siluriDa)/2 (al più max); bombardieri sulle ondate pari da `incDa`: base + n/2 (al più max)
  onde: { zeriBase: 2, zeriPend: 0.9, zeriMax: 12, siluriDa: 3, siluriBase: 2, siluriMax: 7, incDa: 4, incBase: 3, incMax: 10, scortaMax: 6,
    // (regole 72) quanto cresce ogni cosa per ondata, e da che ondata i nemici sono al livello difficile
    incPend: 0.5, scortaPend: 0.5, siluriPend: 0.5, livelloDa: 6,
    // il danno della contraerea al giocatore cresce con le ondate: flakBase + flakPend·(n − 1), al più flakMax (1 = com'era)
    flakBase: 0.5, flakPend: 0.14, flakMax: 1.6 },
  // (regole 59) le ondate a tema: dopo la prima girano in questo ordine, e ogni quinta è un BOSS (non conta nel giro)
  ciclo: ['zeri', 'bombardieri', 'siluranti', 'assi', 'notte', 'tempesta'], bossOgni: 5, bossSalute: 4, bossNave: 1.5, ricoOgni: 3, ricoDopo: 20 * HZ,
  // i potenziamenti dati col riarmo, a turno: la portaerei si ripara, munizioni speciali (razzi e bombe), un gregario in più
  potenziamenti: ['carrier', 'munizioni', 'gregario'], sceltaTempo: 10 * HZ, cartucceExtra: 250, riparaNave: 40, razziExtra: 8, bombeExtra: 2 };
// il tema di un'ondata: ogni quinta il boss, le altre a turno (1 = Zero)
export const TEMI = { zeri: 'FIGHTER SWEEP', bombardieri: 'BOMBER RAID', siluranti: 'TORPEDO RUN', assi: 'ACE HUNT', notte: 'NIGHT RAID', tempesta: 'STORM FRONT', boss: 'BOSS' };
// il cielo della partita: il modificatore notte/tempesta vince sul tema dell'ondata
export const cieloSurv = M => (M.mod === 'notte' || M.mod === 'tempesta') ? M.mod : M.tema;
export const temaDi = n => (n % SURV.bossOgni === 0 ? 'boss' : SURV.ciclo[(n - Math.floor(n / SURV.bossOgni) - 1) % SURV.ciclo.length]);
const NOMI_POT = { carrier: 'CARRIER REPAIR', munizioni: 'SPECIAL AMMO', gregario: 'EXTRA WINGMAN' };
// l'arena di una missione: quella del Dogfight spostata sulla zona. Un oggetto per missione, fatto una volta sola
const ARENE = new Map(MISSIONI.map(m => [m, Object.freeze({ ...ARENA, cx: m.zona.cx, cz: m.zona.cz })]));
export const arenaMissione = def => ARENE.get(def) || ARENA;

// ---- lo stato della missione dentro la partita (s.mis) ----
export function creaMissione(def) {
  return {
    id: def.id, def, livello: def.livello,
    prossimo: 0,                                  // il prossimo evento da far partire
    fatti: def.obiettivi.map(() => 0),            // per obiettivo: 0 da decidere, 1 fatto, −1 fallito
    scortaFine: -1, b17: 0, b17Salvi: -1,         // fine della scorta (passo), B-17 da proteggere, quanti salvi alla fine
    saluteMin: 100,                               // la salute più bassa toccata (stella 'integro')
    // (16/12) solo nella sopravvivenza: onda in corso, 0 pausa / 1 ondata in volo, fino a che passo dura la pausa, quando è
    // partita l'ondata, quante ne sono state vinte, e `riarma` = 1 chiede a volo.js il riarmo completo
    ...(def.sopravvivenza ? { onda: 0, stato: 0, pausaFino: 0, lancio: 0, completate: 0, avviata: 0, riarma: 0, rifatto: 0, appontaggi: 0, naviSvegliate: 0, tema: 'zeri', assoOnda: 0, flakFattore: 1, bossId: -1, bossNave: -1, bossPresi: 0, ricoId: -1, ricoDato: 0, bonusPresi: 0, mod: '', potDato: 0, pot: '', scelta: 0, tastoPrec: 0 } : {}),
  };
}
// ---- un passo: eventi, obiettivi, fine ----
export function passoMissione(s) {
  const M = s.mis, d = M.def;
  if (d.sopravvivenza) { passoSopravvivenza(s); return; }
  while (M.prossimo < d.eventi.length && s.passo >= d.eventi[M.prossimo].a * HZ) lancia(s, d.eventi[M.prossimo++]);
  if (s.salute < M.saluteMin) M.saluteMin = s.salute;
  if (s.finitoAl >= 0) return;
  const b17 = b17InVolo(s);
  if (M.scortaFine >= 0 && M.b17Salvi < 0 && s.passo >= M.scortaFine) M.b17Salvi = b17;
  let tutti = true;
  for (let i = 0; i < d.obiettivi.length; i++) {
    if (!M.fatti[i]) M.fatti[i] = decidi(s, d.obiettivi[i], b17);
    if (M.fatti[i] < 0) { chiudi(s, -1); return; }
    if (!M.fatti[i]) tutti = false;
  }
  if (tutti) chiudi(s, 1);
}

// ---- (16/12) la sopravvivenza: ondate una dopo l'altra, sempre più grosse e varie ----
export const viteRimaste = s => Math.max(0, SURV.vite - (s.abbattutoVolte | 0) - (s.schianti | 0));
// il punteggio: aerei abbattuti, bombardieri in battaglia, navi affondate (500 un incrociatore), ondate vinte, appontaggi sulla
// portaerei tra un'ondata e l'altra, meno le bombe cadute su Midway
export function punteggioSurv(s) {
  const P = SURV.punti;
  let navi = 0;
  for (const n of s.navi) if (!n.vivo && !n.dorm && n.squadra === GIAPPONE) navi += n.tipo === 1 ? P.incrociatore : P.nave;
  const molt = (MODIFICATORI[s.mis.mod] || { molt: 1 }).molt;
  return Math.round(molt * Math.max(0, (s.abbattuti | 0) * P.aereo + (s.abbattutiBattaglia | 0) * P.battaglia + s.mis.completate * P.onda + s.mis.appontaggi * P.appontaggio + navi + s.mis.bossPresi * P.boss + s.mis.bonusPresi * P.ricognitore - (s.bombe | 0) * P.bomba));
}
// a terra su una pista nostra col riarmo finito: 0 no, 1 pista di Eastern Island, 2 ponte della portaerei
function riarmatoAterra(s) {
  if (!s.rulla || s.pistaTerra < 0 || s.riarmo < s.riarmoPassi) return 0;
  return s.terreno.piste[s.pistaTerra].ponte ? 2 : 1;
}
function passoSopravvivenza(s) {
  const M = s.mis;
  if (!M.avviata) {
    M.avviata = 1;
    s.ondate = s.ondate.slice();   // l'elenco della definizione è di tutti: ogni partita ha il suo
    creaFlotta(s);                 // la portaerei amica, da difendere dai siluri
    s.nave.fattore = SURV.dannoNave;
    M.pausaFino = s.passo + SURV.primo;
  }
  // la corazzata del boss affondata (a qualsiasi momento): vale come il boss
  if (M.bossNave >= 0) { const b = s.navi[M.bossNave]; if (!b || (!b.vivo && b.affondataAl >= 0)) { if (b) { M.bossPresi++; s.eventi.push('bossGiu'); } M.bossNave = -1; } }
  if (s.salute < M.saluteMin) M.saluteMin = s.salute;
  if (s.finitoAl >= 0) return;
  if (viteRimaste(s) <= 0 || (s.nave && s.nave.salute <= 0)) { chiudi(s, -1); return; }
  if (M.stato === 0) {
    // la finestra tra un'ondata e l'altra (dopo la prima): chi appronta sulla portaerei prende il bonus, chi si riarma a terra
    // sulla pista parte senza; chi non lo fa viene riarmato da solo quando scade
    if (M.onda > 0 && !M.rifatto) {
      const a = riarmatoAterra(s);
      if (a) { M.rifatto = a + 1; if (a === 2) M.appontaggi++; M.scelta = 1; M.pausaFino = s.passo + SURV.sceltaTempo; M.tastoPrec = s.tastiArmi | 0; s.eventi.push(a === 2 ? 'appontaggioBonus' : 'riarmoPista'); }
      // (se si sta appontando, in corsa sul ponte o sulla pista, si aspetta fino a 10 s in più: il riarmo a terra arriva da solo)
      else if (s.passo >= M.pausaFino && !(s.rulla && s.passo < M.pausaFino + 10 * HZ)) { M.rifatto = 1; M.riarma = 1; M.pausaFino = s.passo + SURV.ripresa; s.eventi.push('riarmato'); }
    }
    if (M.scelta && !M.potDato) {
      // riarmato a terra: il giocatore sceglie con i tasti 1/2/3 (bomba, grappolo, razzi); scaduto il tempo, sceglie la rotazione
      const nuovi = (s.tastiArmi | 0) & ~M.tastoPrec; M.tastoPrec = s.tastiArmi | 0;
      const k = nuovi & 1 ? 0 : nuovi & 2 ? 1 : nuovi & 4 ? 2 : -1;
      if (k >= 0) { potenzia(s, SURV.potenziamenti[k]); M.pausaFino = Math.min(M.pausaFino, s.passo + SURV.ripresa); }
      else if (s.passo >= M.pausaFino - SURV.ripresa) { potenzia(s); }
    } else if (M.onda > 0 && M.rifatto && !M.potDato) potenzia(s);
    if (s.passo >= M.pausaFino) lanciaOnda(s);
    return;
  }
  // l'obiettivo bonus di metà ondata: il ricognitore (ogni terza ondata, non nei boss) entra dopo 20 s; se cade vale punti
  if (!M.ricoDato && M.onda % SURV.ricoOgni === 0 && M.tema !== 'boss' && s.passo >= M.lancio + SURV.ricoDopo) { M.ricoDato = 1; M.ricoId = ricognitoreMissione(s); s.eventi.push('ricoArriva'); }
  if (M.ricoId >= 0) {
    const r = s.stormo.find(a => a.id === M.ricoId);
    if (r && !r.vivo && r.salute <= 0) { M.bonusPresi++; M.ricoId = -1; s.eventi.push('ricoGiu'); }
    else if (!r || r.via || !r.vivo) { M.ricoId = -1; s.eventi.push('ricoVia'); }
    else { const A = s.arena, dx = r.x - A.cx, dz = r.z - A.cz; if (r.passo0 === undefined) r.passo0 = s.passo; if (s.passo - r.passo0 > 30 * HZ && dx * dx + dz * dz > (A.raggio + 1000) * (A.raggio + 1000)) { M.ricoId = -1; s.eventi.push('ricoVia'); } }
  }
  if (ondaFinita(s) || s.passo >= M.lancio + SURV.tempoMax) {
    M.completate++; M.stato = 0; M.pausaFino = s.passo + SURV.pausa; M.rifatto = 0; M.potDato = 0; M.pot = ''; M.scelta = 0; M.ricoId = -1;
    if (M.bossId >= 0) bossPreso(s);
    if (s.nave) s.nave.salute = Math.min(s.nave.max, s.nave.salute + SURV.nave);   // anche la portaerei si rimette un poco in sesto
    s.eventi.push('ondaFinita');
  }
}
// l'ondata n: Zero sempre di più; dalla terza i siluranti B5N sulla portaerei (ondate dispari); dalla quarta una formazione
// di G3M con la scorta (ondate pari, ogni quarta sulla portaerei); dalla sesta nemici al livello difficile
function lanciaOnda(s) {
  const M = s.mis, n = ++M.onda;
  M.stato = 1; M.lancio = s.passo;
  const W = SURV.onde, tema = temaDi(n), grandi = Math.floor(n * W.incPend), scorte = Math.floor(n * W.scortaPend), cresceSiluri = Math.max(0, Math.floor((n - W.siluriDa) * W.siluriPend));
  M.tema = tema; M.assoOnda = 0; M.bossId = -1; M.ricoDato = 0;
  M.flakFattore = Math.min(W.flakMax, W.flakBase + W.flakPend * (n - 1));
  let zeri = Math.min(W.zeriBase + Math.floor(n * W.zeriPend), W.zeriMax);
  if (tema === 'zeri' && n > 1) zeri = Math.min(Math.ceil(zeri * 1.3), W.zeriMax);
  else if (tema === 'bombardieri' || tema === 'siluranti' || tema === 'boss') zeri = Math.max(2, Math.ceil(zeri * 0.6));
  s.ondate.push(zeri); s.zeriTotali += zeri; s.prossimaOndata = 0;
  const siluri = k => siluranteMissione(s, { n: Math.min(W.siluriBase + k, W.siluriMax) });   // k = quanti in più della base
  const incursione = (bombardieri, scorta, nave, boss) => {
    const prima = s.prossimoStormo;
    incursioneMissione(s, { bombardieri: Math.min(bombardieri, W.incMax), scorta: Math.min(scorta, W.scortaMax), nave });
    if (boss) {   // il capo della formazione è il boss: molta più salute, e abbatterlo vale punti
      const capo = s.stormo.find(a => a.id >= prima && a.ruolo === 1);
      if (capo) { capo.salute *= SURV.bossSalute; capo.saluteMax *= SURV.bossSalute; capo.scudo *= SURV.bossSalute; capo.scudoMax *= SURV.bossSalute; capo.boss = 1; M.bossId = capo.id; s.eventi.push('boss'); }
    }
  };
  switch (tema) {
    case 'bombardieri': incursione(W.incBase + grandi, Math.max(2, scorte), n >= W.incDa); break;
    case 'siluranti': siluri(cresceSiluri); break;
    case 'assi': M.assoOnda = 1; break;
    case 'notte': incursione(W.incBase - 1, 2, true); break;
    case 'tempesta': siluri(Math.max(0, cresceSiluri - 1)); break;
    case 'boss': {
      const k = Math.floor(n / SURV.bossOgni);
      M.assoOnda = 1;
      if (k % 2 === 0) {   // i boss pari: la corazzata nemica con la contraerea pesante, l'asso, i siluranti; affondarla vale come il boss
        const i = nominaCorazzata(s, SURV.bossNave);
        if (i >= 0) { M.bossNave = i; s.eventi.push('corazzata'); siluri(k - 1); break; }
      }
      incursione(2 + k, 2 + k, true, true);
      if (k >= 2) siluri(k - 1);
      break;
    }
  }
  if (n >= W.livelloDa) M.livello = 1;
  // dalle ondate alte (ogni terza) due navi nemiche in più entrano nella laguna: affondarle vale punti, e sparano
  if (n >= SURV.naviDa && (n - SURV.naviDa) % SURV.naviCada === 0 && svegliaNavi(s, SURV.naviOgni)) { M.naviSvegliate += SURV.naviOgni; s.eventi.push('naviNemiche'); }
  s.eventi.push('ondaSurv');
}
// il boss è caduto sotto i colpi (non uscito dall'arena): vale i suoi punti, una volta sola
function bossPreso(s) {
  const M = s.mis, b = s.stormo.find(a => a.id === M.bossId);
  if (b && !b.vivo && b.salute <= 0) { M.bossPresi++; s.eventi.push('bossGiu'); }
  M.bossId = -1;
}
// il potenziamento che arriva col riarmo (una volta per pausa): a turno, ma se la portaerei è messa male si ripara per prima
function potenzia(s, scelto) {
  const M = s.mis, P = SURV.potenziamenti;
  let tipo = scelto || P[(M.completate - 1) % P.length];
  if (!scelto && s.nave && s.nave.salute < s.nave.max * 0.5) tipo = 'carrier';
  if (tipo === 'carrier' && s.nave) s.nave.salute = Math.min(s.nave.max, s.nave.salute + SURV.riparaNave);
  else if (tipo === 'munizioni' && M.mod === 'cannoni') s.cartucce += SURV.cartucceExtra;   // solo cannoni: le mitragliatrici
  else if (tipo === 'munizioni') {
    if (!s.ordPieno) { s.ordPieno = { b: 2, g: 0, r: 4 }; s.ord = { ...s.ordPieno }; }
    s.ord.r += SURV.razziExtra; s.ord.b += SURV.bombeExtra; s.ordPieno = { ...s.ordPieno, r: s.ordPieno.r + SURV.razziExtra, b: s.ordPieno.b + SURV.bombeExtra };
  } else if (tipo === 'gregario' && !aggiungiGregario(s)) {   // già due in volo: al loro posto la portaerei si ripara
    tipo = 'carrier'; if (s.nave) s.nave.salute = Math.min(s.nave.max, s.nave.salute + SURV.riparaNave);
  }
  M.pot = tipo; M.potDato = 1; M.scelta = 0; s.eventi.push('potenziamento');
}
// l'ondata è vinta: Zero finiti, nessun aereo della battaglia ancora dentro l'arena, nessun siluro in acqua
function ondaFinita(s) {
  if (s.ondata < s.ondate.length) return false;
  for (const z of s.zeri) if (z.vivo && z.stato !== STATO.FUGGE && z.stato !== STATO.CADE) return false;
  const A = s.arena, lontano = (A.raggio + A.rientro) * (A.raggio + A.rientro);
  for (const a of s.stormo) {
    if (!a.vivo || !a.missione || a.squadra !== GIAPPONE || a.ricogn) continue;
    const dx = a.x - A.cx, dz = a.z - A.cz;
    if (dx * dx + dz * dz > lontano) continue;   // uscito dall'arena: non si prende più
    return false;
  }
  return !(s.siluri && s.siluri.length);
}

function lancia(s, e) {
  if (e.tipo === 'incursione') incursioneMissione(s, e);
  else if (e.tipo === 'caccia') cacciaMissione(s, e);
  else if (e.tipo === 'flotta') creaFlotta(s);               // (42) la portaerei amica da difendere
  else if (e.tipo === 'siluranti') {
    siluranteMissione(s, e);  // (42) aerosiluranti B5N sulla portaerei
    // (regole 71) dalla parte del Giappone la difesa della flotta è come a Midway: con i siluranti americani arrivano insieme gli SBD in picchiata
    if (giapponese(s.aereo) && s.nave) picchiataMissione(s, { n: Math.max(2, Math.ceil(e.n * 0.7)) });
  }
  else if (e.tipo === 'scorta') { scortaMissione(s, e); s.mis.scortaFine = s.passo + e.durata * HZ; s.mis.b17 = e.n || 3; }
}

// 1 fatto, −1 fallito, 0 non ancora deciso
function decidi(s, o, b17) {
  if (o.tipo === 'zeri') return s.ondata >= s.ondate.length && s.abbattuti + (s.abbattutiGregari | 0) >= s.zeriTotali ? 1 : 0;   // gli Zero dei gregari contano per finire, non per i punti
  if (o.tipo === 'bombardieri') {
    const { inGioco, futuri } = bombardieriRimasti(s);
    if (s.giuBombardieri + inGioco + futuri < o.n) return -1;   // ne sono passati troppi
    return inGioco + futuri === 0 ? 1 : 0;   // (se ne restavano meno di n sarebbe già fallita qui sopra)
  }
  if (o.tipo === 'scorta') {
    if (!scortaPartita(s)) return 0;
    if (b17 < o.vivi) return -1;
    return s.mis.b17Salvi >= 0 ? 1 : 0;
  }
  if (o.tipo === 'flotta') {   // (42) la portaerei amica regge e tutti gli attaccanti sono finiti
    if (!s.nave) return 0;
    if (s.nave.salute <= 0) return -1;
    const { inGioco, futuri } = bombardieriRimasti(s);
    return inGioco + futuri === 0 && s.siluri.length === 0 ? 1 : 0;
  }
  if (o.tipo === 'sbarco') return sbarcoStato(s, o.n);   // (regole 72) i mezzi da sbarco arrivati alla spiaggia
  if (o.tipo === 'navi') return s.naviAffondate >= o.n ? 1 : 0;
  if (o.tipo === 'portaerei') return (s.portaereiGiu | 0) >= o.n ? 1 : 0;   // (regole 32) portaerei affondate dal giocatore
  if (o.tipo === 'terra') return s.distruttiTerra >= o.n ? 1 : 0;
  if (o.tipo === 'aerei') return (s.distruttiAerei | 0) >= o.n ? 1 : 0;   // (regole 95) solo gli aerei parcheggiati, non i mezzi
  if (o.tipo === 'cannoni') return s.distruttaContraerea >= o.n ? 1 : 0;
  return 1;
}

const scortaPartita = s => s.mis.scortaFine >= 0;

// i bombardieri delle incursioni della missione ancora da prendere: in volo e non ancora usciti dall'arena dopo lo
// sgancio (inGioco), e quelli delle incursioni che devono ancora partire (futuri)
export function bombardieriRimasti(s) {
  let inGioco = 0, futuri = 0;
  const A = s.arena, lontano = (A.raggio + A.rientro) * (A.raggio + A.rientro);
  for (const a of s.stormo) {
    if (!a.vivo || !a.missione || a.ruolo !== 1 || a.squadra !== GIAPPONE) continue;
    const dx = a.x - A.cx, dz = a.z - A.cz;
    if (a.aCasa && dx * dx + dz * dz > lontano) continue;   // ha sganciato ed è uscito: non si prende più
    inGioco++;
  }
  const d = s.mis.def;
  for (let i = s.mis.prossimo; i < d.eventi.length; i++) { const e = d.eventi[i]; if (e.tipo === 'incursione') futuri += e.bombardieri; else if (e.tipo === 'siluranti') futuri += e.n; }
  return { inGioco, futuri };
}

// i B-17 da scortare ancora in volo
export function b17InVolo(s) {
  let n = 0;
  for (const a of s.stormo) if (a.vivo && a.scorta) n++;
  return n;
}

function chiudi(s, esito) {
  s.esito = esito;
  s.finitoAl = s.passo;
  s.eventi.push(esito > 0 ? 'finito' : 'fallito');
}

// ---- le stelle di una missione riuscita: un array di 3 (0/1), la prima è la missione completata ----
export function stelleMissione(s) {
  const d = s.mis.def, r = [s.esito > 0 ? 1 : 0, 0, 0];
  if (s.esito > 0) for (let i = 0; i < d.stelle.length; i++) r[i + 1] = provaStella(s, d.stelle[i]) ? 1 : 0;
  return r;
}

function provaStella(s, st) {
  const M = s.mis;
  switch (st.tipo) {
    case 'tempo': return s.finitoAl <= st.s * HZ;
    case 'integro': return M.saluteMin >= 50 && s.schianti === 0 && s.abbattutoVolte === 0;
    case 'bombe': return s.bombe <= st.max;
    case 'bombardieri': return s.giuBombardieri >= st.n;
    case 'b17': return M.b17Salvi >= st.n;
    case 'abbattuti': return s.abbattuti + s.abbattutiBattaglia >= st.n;
    case 'precisione': return s.spari > 0 && s.centrati >= st.p * s.spari;
    case 'cannoni': return s.distruttaContraerea >= st.n;
    case 'ordigni': return s.usoArmi <= st.max;
    case 'nave': return !!s.nave && s.nave.salute >= st.min;   // (42) la portaerei amica ancora sana
  }
  return false;
}

// ---- testi per il menu e il debriefing (in inglese, come tutta l'interfaccia del gioco) ----
export function testoObiettivo(o, def) {
  if (o.tipo === 'zeri') return `Shoot down all ${def.ondate.reduce((a, b) => a + b, 0)} Zeros`;
  if (o.tipo === 'sbarco') return `Get ${o.n} landing craft onto the beach`;
  if (o.tipo === 'bombardieri') return `Shoot down at least ${o.n} bombers`;
  if (o.tipo === 'flotta') return 'Keep the carrier afloat and stop every attacker';
  if (o.tipo === 'navi') return `Sink at least ${o.n} enemy ships`;
  if (o.tipo === 'portaerei') return o.n > 1 ? `Sink ${o.n} aircraft carriers` : 'Sink the aircraft carrier';
  if (o.tipo === 'terra') return `Destroy ${o.n} targets on the ground`;
  if (o.tipo === 'aerei') return `Destroy ${o.n} parked aircraft`;
  if (o.tipo === 'cannoni') return `Silence ${o.n} gun positions`;
  if (o.tipo === 'scorta') return o.vivi > 1 ? `Keep ${o.vivi} B-17s alive` : 'Keep at least one B-17 alive';
  return '';
}
export function testoStella(st) {
  switch (st.tipo) {
    case 'tempo': return `Finish within ${Math.floor(st.s / 60)}:${String(st.s % 60).padStart(2, '0')}`;
    case 'integro': return 'Stay above half health, no crash';
    case 'bombe': return st.max ? `No more than ${st.max} bombs on Midway` : 'No bombs on Midway';
    case 'bombardieri': return `Shoot down ${st.n} bombers`;
    case 'b17': return st.n === 3 ? 'All three B-17s survive' : `${st.n} B-17s survive`;
    case 'abbattuti': return `${st.n} kills in total`;
    case 'precisione': return `Hit with ${Math.round(st.p * 100)}% of your rounds`;
    case 'cannoni': return `Silence ${st.n} gun positions`;
    case 'nave': return `Carrier above ${st.min}% hull`;
    case 'ordigni': return `Use no more than ${st.max} bombs and rockets`;
  }
  return '';
}

// le righe dell'HUD durante la missione: [etichetta, valore]
export function righeMissione(s) {
  const M = s.mis, d = M.def, r = [];
  if (d.sopravvivenza) {
    const pausa = M.stato === 0 && M.onda > 0;
    const resta = Math.max(0, Math.ceil((M.pausaFino - s.passo) / HZ));
    // nella pausa: finché si può appontare dice quanto manca (bonus), poi che l'ondata arriva
    const stato = pausa ? (M.rifatto ? (M.scelta && !M.potDato ? `PICK 1 FIX 2 AMMO 3 WING · ${resta}s` : `NEXT ${M.onda + 1} · ${resta}s${M.pot ? ` · ${NOMI_POT[M.pot]}` : ''}`) : `LAND ON DECK +${SURV.punti.appontaggio} · ${resta}s`) : `${Math.max(1, M.onda)} · ${TEMI[M.tema]}`;
    r.push([pausa ? 'REARM' : 'WAVE', `${stato} · ${'♥'.repeat(viteRimaste(s)) || '—'}`], ['SCORE', String(punteggioSurv(s))]);
    return r;
  }
  for (const o of d.obiettivi) {
    if (o.tipo === 'bombardieri') r.push(['BOMBERS', `${s.giuBombardieri}/${o.n}`]);
    else if (o.tipo === 'flotta') r.push(['CARRIER', `${s.nave ? Math.ceil(s.nave.salute) : 100}%`]);
    else if (o.tipo === 'portaerei') r.push(['CARRIER', `${Math.min(s.portaereiGiu | 0, o.n)}/${o.n}`]);
    else if (o.tipo === 'sbarco') r.push(['LANDED', `${Math.min(s.sbarcati | 0, o.n)}/${o.n}`]);
    else if (o.tipo === 'navi') r.push(['SHIPS', `${Math.min(s.naviAffondate, o.n)}/${o.n}`]);
    else if (o.tipo === 'terra') r.push(['TARGETS', `${Math.min(s.distruttiTerra, o.n)}/${o.n}`]);
    else if (o.tipo === 'aerei') r.push(['AIRCRAFT', `${Math.min(s.distruttiAerei | 0, o.n)}/${o.n}`]);
    else if (o.tipo === 'cannoni') r.push(['GUNS', `${Math.min(s.distruttaContraerea, o.n)}/${o.n}`]);
    else if (o.tipo === 'scorta') {
      const resta = M.scortaFine < 0 ? d.eventi.find(e => e.tipo === 'scorta').durata : Math.max(0, Math.ceil((M.scortaFine - s.passo) / HZ));
      r.push(['B-17', `${M.scortaFine < 0 ? d.eventi.find(e => e.tipo === 'scorta').n || 3 : b17InVolo(s)} · ${Math.floor(resta / 60)}:${String(resta % 60).padStart(2, '0')}`]);
    }
  }
  return r;
}

// numeri della missione per l'impronta
export function improntaMissione(s, v) {
  const M = s.mis;
  v.push(M.prossimo, M.scortaFine, M.b17, M.b17Salvi, M.saluteMin, s.esito || 0, s.giuBombardieri);
  if (M.def.sopravvivenza) v.push(M.onda, M.stato, M.pausaFino, M.lancio, M.completate, M.rifatto, M.appontaggi, M.naviSvegliate, Object.keys(TEMI).indexOf(M.tema), M.bossPresi, M.bossNave, M.bonusPresi, Object.keys(MODIFICATORI).indexOf(M.mod), M.ricoId, M.ricoDato, M.potDato, M.assoOnda);
  for (const f of M.fatti) v.push(f);
  if (s.portaereiGiu) v.push(s.portaereiGiu);   // (32) solo dopo la prima portaerei affondata
}
