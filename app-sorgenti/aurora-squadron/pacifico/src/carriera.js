// Aurora Squadron: Pacific 1942 — la carriera del pilota (6/12, Davide: «La possibilità di registrare l'utente per
// accumulare i punti e fare la campagna di gioco e tenerne traccia / La possibilità di cambiare aerei in base al
// punteggio accumulato / Trofei / Le missioni della campagna di gioco un po tipo Asphalt»).
//
// Fuori dalla simulazione: legge le partite finite e scrive su questo dispositivo (localStorage). Niente di qui entra nel
// volo né nel replay; i numeri della partita (abbattuti, stelle...) vengono da sim/, che li tiene nell'impronta.
//
// Cosa tiene:
//   - il profilo: nome e nominativo radio del pilota (si scrivono nel libretto, scheda PROFILE)
//   - i punti: si accumulano con ogni volo (abbattimenti, bersagli a terra, missioni e stelle nuove) e non si spendono;
//     come la reputazione di Asphalt, aprono gli aerei dell'hangar quando arrivano alla soglia
//   - le missioni della campagna: stelle prese (le migliori), tentativi, miglior tempo
//   - i trofei, con la data in cui sono arrivati
//   - i numeri del libretto di prima (4/12: voli, abbattimenti, miglior volo, tempo in volo), portati dentro una volta
//     dalla chiave vecchia `aurora-pacifico:pilota`
// Si può salvare in un file e ricaricare (BACKUP), anche su un altro dispositivo: il file si controlla voce per voce.
// La carriera è dell'account di tornil.it (6/12, Davide: «Campagna solo con account»): sincro.js la porta nell'account
// e qui ci sono unisci() e quandoCambia() che servono a quello; quella di questo dispositivo è la copia di lavoro (si
// gioca anche senza rete). Senza account (link pubblico, accesso non fatto) si vola solo in Dogfight e Open Battle: la
// carriera è vuota, sta solo in memoria e non conta i voli (modoOspite).
//
// Il catalogo degli aerei (decisione di Davide 6/12, per l'App Store): ogni aereo ha uno stato FREE, UNLOCKABLE
// (coi punti), PREMIUM (un domani, con un acquisto nello store), OWNED, UNAVAILABLE (il modello non è pronto). Per ora
// «tutto sbloccato» per le prove: lo decide UN interruttore, SBLOCCA_TUTTO. Niente prezzi e niente acquisti finti; un
// aereo PREMIUM non si aprirà mai con una voce scritta qui (si potrebbe cambiare a mano): servirà la ricevuta dello
// store verificata.

import { MISSIONI, CAPITOLI, stelleMissione, punteggioSurv } from './sim/missioni.js';
import { AEREI } from './sim/volo.js';
import { assegna, chiudiVolo as chiudiSquadra, ROSTER_MAX, rinforzo, perditaFronte, nomeCompleto as nomeCompagno } from './squadriglia.js';
import { pulisciFronte, fronteVuoto, dopoMissione } from './fronte.js';
import { giapponese } from './lato.js';
import { AEREI_GIOCO } from './aerei/index.js';
import { GRADI, gradoDi, MEDAGLIE, MEDAGLIA, controllaMedaglie, motivazioneDi, sfideDi, provaSfide, PUNTI_SFIDA, SBLOCCHI, LIVREE, LIVREA, missioniFatte, DIARIO_MAX, paginaDiario } from './onori.js';
export { paginaDiario, MEDAGLIE, MEDAGLIA, sfideDi, SBLOCCHI, LIVREE, LIVREA, PUNTI_SFIDA, missioniFatte };

// L'interruttore: true = tutto aperto per le prove (aerei coi punti, capitoli e missioni). Si mette false per il gioco
// vero, e tornano le soglie.
export const SBLOCCA_TUTTO = true;
// (15/12, N1: «NEW PILOT», il pulsante per rifare il primo avvio) il pilota di prova: una carriera vuota solo in memoria,
// con i blocchi veri. Vive finché non si torna alla propria o si ricarica la pagina; non scrive niente su questo
// dispositivo, non avvisa sincro.js e non tocca la carriera vera (né la copia di qui né quella dell'account), che resta
// dov'è. I voli contano, ma nella carriera di prova. Si può accendere solo con SBLOCCA_TUTTO (avviaProva)
let prova = null;
export const inProva = () => !!prova;
export function avviaProva() {
  if (!SBLOCCA_TUTTO) return null;
  prova = vuota();
  return prova;
}
export function finisciProva() { prova = null; }
// (6/12) la «vista giocatore»: con l'interruttore acceso Davide può vedere campagna e hangar come li vedrà chi gioca, coi
// blocchi veri (si accende dalla mappa della campagna o dall'hangar e resta su questo dispositivo). Con SBLOCCA_TUTTO
// false non serve più: i blocchi ci sono per tutti
const CHIAVE_VISTA = 'aurora-pacifico:vista-giocatore';
let vistaGiocatore = false;
try { vistaGiocatore = typeof localStorage !== 'undefined' && localStorage.getItem(CHIAVE_VISTA) === '1'; } catch { vistaGiocatore = false; }
// tutto aperto per le prove: interruttore acceso e vista giocatore spenta
// (15/12, N1) col pilota di prova si vede il gioco come lo vede chi comincia: blocchi veri
export const tuttoAperto = () => SBLOCCA_TUTTO && !vistaGiocatore && !prova;
export const vistaDaGiocatore = () => SBLOCCA_TUTTO && vistaGiocatore;
export function impostaVistaGiocatore(si) {
  vistaGiocatore = !!si;
  try { localStorage.setItem(CHIAVE_VISTA, si ? '1' : '0'); } catch { /* memoria privata: vale fino alla chiusura */ }
}

const CHIAVE = 'aurora-pacifico:carriera';
const CHIAVE_PILOTA = 'aurora-pacifico:pilota';   // il libretto del 4/12
const VERSIONE = 1;
const HZ = 60;
// un volo lasciato prima di questi secondi non conta (come il libretto del 4/12); un volo finito conta sempre
export const VOLO_MINIMO = 20;
const NOME_MAX = 20, NOMINATIVO_MAX = 12;

// ---- i punti (numeri di gioco, si regolano qui) ----
export const PUNTI = {
  abbattuto: 100,     // ogni aereo nemico abbattuto
  bombardiere: 50,    // in più, se era un bombardiere
  terra: 40,          // ogni bersaglio a terra o cannone della contraerea (OPEN BATTLE)
  missione: 300,      // missione della campagna completata
  stella: 150,        // ogni stella presa per la prima volta
  difficile: 1.5,     // al livello difficile tutto vale una volta e mezza
  sfida: PUNTI_SFIDA, // ogni sfida di missione presa per la prima volta (onori.js)
};

// ---- i gradi (Navy, dal 16/12): si sale con gli abbattimenti, a 5 si è «asso» come nella guerra vera. La tabella è in onori.js ----
export { GRADI, gradoDi };
export const ASSO = 5;

// ---- l'hangar: gli aerei che si possono pilotare, nell'ordine del registro (src/aerei/, una scheda per aereo: lì nome,
// sigla, tipo, punti e testo). Le prestazioni sono quelle della simulazione (sim/aerei-dati.js).
// `pronto`: false finché il modello per il giocatore non ha il tettuccio di vetro col pilota dentro (regola di Davide
// del 4/12): fino ad allora l'aereo è UNAVAILABLE anche con l'interruttore acceso. Dal 6/12 tutti e quattro sono pronti ----
export const CATALOGO = AEREI_GIOCO.map(s => ({ id: s.id, ...s.catalogo }));
for (const a of CATALOGO) if (!AEREI[a.id]) throw new Error(`aereo senza regole: ${a.id}`);
export const AEREO = Object.fromEntries(CATALOGO.map(a => [a.id, a]));

/**
 * Lo stato di un aereo per questa carriera:
 *   stato    'free' | 'owned' | 'unlockable' | 'premium' | 'unavailable'
 *   usabile  si può scegliere adesso
 *   prova    è aperto solo per l'interruttore SBLOCCA_TUTTO
 *   manca    punti che mancano alla soglia (unlockable)
 * Un aereo coi punti è «owned» quando i punti hanno passato la soglia: è un conto, non una voce scritta.
 */
export function statoAereo(c, id) {
  const a = AEREO[id];
  if (!a) return { stato: 'unavailable', usabile: false, prova: false, manca: 0 };
  if (!a.pronto) return { stato: 'unavailable', usabile: false, prova: false, manca: 0 };
  if (a.tipo === 'free') return { stato: 'free', usabile: true, prova: false, manca: 0 };
  // PREMIUM: nessuno per ora. Quando ci sarà, «owned» solo con la ricevuta dello store verificata, mai da localStorage
  const T = tuttoAperto();
  if (a.tipo === 'premium') return { stato: 'premium', usabile: T, prova: T, manca: 0 };
  if (c.punti >= a.punti) return { stato: 'owned', usabile: true, prova: false, manca: 0 };
  return { stato: 'unlockable', usabile: T, prova: T, manca: a.punti - c.punti };
}
// l'aereo con cui si vola: quello scelto, se si può ancora usare; se no il P-51D
export function aereoScelto(c) {
  return statoAereo(c, c.aereo).usabile ? c.aereo : 'p51';
}

// ---- capitoli e missioni: una mappa a tappe (6/12, Davide: «come una mappa punto per punto tipo Candy Crush»). Ogni
// missione si apre quando è completata quella prima, anche a cavallo dei capitoli; i capitoli sono tratti della mappa.
// (Le stelle dei capitoli in sim/missioni.js, CAPITOLI.stelle, non aprono più nulla) ----
export function stelleDi(c, id) {
  const m = c.missioni[id];
  return m ? m.stelle : [0, 0, 0];
}
const somma = a => a.reduce((x, y) => x + y, 0);
export function stelleTotali(c) {
  let n = 0;
  for (const m of MISSIONI) n += somma(stelleDi(c, m.id));
  return n;
}
export const STELLE_MAX = MISSIONI.length * 3;
export function missioniDi(capitolo) { return MISSIONI.filter(m => m.capitolo === capitolo); }
export function stelleCapitolo(c, capitolo) { return somma(missioniDi(capitolo).map(m => somma(stelleDi(c, m.id)))); }

// { aperto, prova, motivo }: prova = aperta solo per l'interruttore. La prima è sempre aperta
export function missioneAperta(c, def) {
  const i = MISSIONI.indexOf(def), prima = i > 0 ? MISSIONI[i - 1] : null;
  const vero = !prima || !!stelleDi(c, prima.id)[0], T = tuttoAperto();
  return { aperto: vero || T, prova: !vero && T, motivo: vero ? '' : `Complete ${prima.nome} first` };
}
// un capitolo è aperto quando lo è la sua prima missione
export function capitoloAperto(c, cap) {
  const a = missioneAperta(c, missioniDi(cap.id)[0]);
  return { aperto: a.aperto, prova: a.prova };
}
export const ROMANI = ['I', 'II', 'III', 'IV', 'V', 'VI', 'VII', 'VIII', 'IX', 'X'];
// la missione da proporre: la prima aperta non ancora completata (in ordine); se sono tutte fatte, la prima senza tre stelle
export function prossimaMissione(c) {
  return MISSIONI.find(m => missioneAperta(c, m).aperto && !stelleDi(c, m.id)[0])
    || MISSIONI.find(m => missioneAperta(c, m).aperto && somma(stelleDi(c, m.id)) < 3)
    || MISSIONI[0];
}
// quella che segue nella campagna (per NEXT MISSION nel debriefing)
export function missioneDopo(id) {
  const i = MISSIONI.findIndex(m => m.id === id);
  return i >= 0 && i + 1 < MISSIONI.length ? MISSIONI[i + 1] : null;
}

// ---- i trofei. `prova(c, v)`: c la carriera già aggiornata, v il volo appena fatto (null quando si controlla la sola
// carriera, alla prima apertura) ----
const fatta = v => v && v.esito > 0;
export const TROFEI = [
  { id: 'primo', nome: 'FIRST BLOOD', testo: 'Shoot down your first enemy plane.', prova: c => c.vittorie >= 1 },
  { id: 'giornata', nome: 'ACE IN A DAY', testo: 'Shoot down 5 planes in one flight.', prova: (c, v) => v && v.presi >= 5 },
  { id: 'doppio', nome: 'DOUBLE ACE', testo: 'Shoot down 10 planes in one flight.', prova: (c, v) => v && v.presi >= 10 },
  { id: 'bombardieri', nome: 'BOMBER BUSTER', testo: 'Shoot down 10 bombers in your career.', prova: c => c.bombardieri >= 10 },
  { id: 'cecchino', nome: 'SHARPSHOOTER', testo: 'Hit with a third of your rounds in one flight (at least 200 fired).', prova: (c, v) => v && v.spari >= 200 && v.centrati * 3 >= v.spari },
  { id: 'intatto', nome: 'UNTOUCHABLE', testo: 'Complete a mission without taking a single hit.', prova: (c, v) => fatta(v) && v.saluteMin >= 100 },
  { id: 'angelo', nome: 'GUARDIAN ANGEL', testo: 'Bring all three B-17s through an escort mission.', prova: (c, v) => fatta(v) && v.b17Salvi >= 3 },
  { id: 'muro', nome: 'THE WALL', testo: 'Complete a bomber mission with no bombs on Midway.', prova: (c, v) => fatta(v) && v.controBombardieri && v.bombe === 0 },
  { id: 'duro', nome: 'HARD AS NAILS', testo: 'Complete a mission on the Hard level.', prova: (c, v) => fatta(v) && v.difficile },
  { id: 'tre', nome: 'THREE STARS', testo: 'Earn all three stars in a mission.', prova: c => MISSIONI.some(m => somma(stelleDi(c, m.id)) === 3) },
  ...CAPITOLI.map(k => ({ id: `cap${k.id}`, nome: k.nome, testo: `Complete every mission of chapter ${ROMANI[k.id - 1]}.`, prova: c => missioniDi(k.id).every(m => stelleDi(c, m.id)[0]) })),
  { id: 'perfetta', nome: 'PERFECT CAMPAIGN', testo: `Earn all ${STELLE_MAX} stars of the campaign.`, prova: c => stelleTotali(c) >= STELLE_MAX },
  { id: 'cento', nome: 'CENTURION', testo: '100 victories in your career.', prova: c => c.vittorie >= 100 },
  { id: 'veterano', nome: 'VETERAN', testo: 'Fly 25 flights.', prova: c => c.voli >= 25 },
  { id: 'terra', nome: 'GROUND POUNDER', testo: 'Destroy 25 ground targets in your career (OPEN BATTLE).', prova: c => c.terra >= 25 },
  { id: 'hangar', nome: 'FULL HANGAR', testo: 'Earn enough points for every plane in the hangar.', prova: c => CATALOGO.every(a => a.tipo !== 'punti' || c.punti >= a.punti) },
];
const TROFEO = Object.fromEntries(TROFEI.map(t => [t.id, t]));

// ---- lettura e scrittura, con ogni voce controllata (anche quelle che arrivano da un file) ----
const intero = (x, max = 1e9) => { const n = Math.floor(Number(x)); return Number.isFinite(n) ? Math.max(0, Math.min(max, n)) : 0; };
// testo del profilo: niente caratteri di controllo né < > (si mostra sempre come testo, ma così resta pulito anche nei file)
export const pulisciTesto = (t, max) => String(t ?? '').replace(/[\u0000-\u001f\u007f-\u009f<>]/g, '').replace(/\s+/g, ' ').trim().slice(0, max);
const DATA = /^\d{4}-\d{2}-\d{2}$/;
const due = n => String(n).padStart(2, '0');
// la sfida del giorno: la data in UTC, uguale per tutti nel mondo
export function giornoSfida() { return new Date().toISOString().slice(0, 10); }
// il seme del mondo della sfida del giorno: un intero da 1 a n, sempre lo stesso per la stessa data (nessun caso)
export function semeDelGiorno(data, n) {
  let h = 2166136261;
  for (let i = 0; i < data.length; i++) h = Math.imul(h ^ data.charCodeAt(i), 16777619) >>> 0;
  return (h % n) + 1;
}
// (regole 107) il modificatore della sfida del giorno: lo stesso per tutti, dalla data
export const MODI_SFIDA = ['notte', 'tempesta', 'cannoni'];   // (devono restare uguali a MODIFICATORI di sim/missioni.js)
export function modDelGiorno(data) { return MODI_SFIDA[semeDelGiorno(data, MODI_SFIDA.length) - 1]; }
export function oggi() { const d = new Date(); return `${d.getFullYear()}-${due(d.getMonth() + 1)}-${due(d.getDate())}`; }

function vuota() {
  return {
    v: VERSIONE, pilota: { nome: '', nominativo: '' }, aereo: 'p51',
    punti: 0, voli: 0, vittorie: 0, migliore: 0, secondi: 0, bombardieri: 0, terra: 0,
    navi: 0, portaerei: 0, appontaggi: 0, atterraggi: 0, abbattuto: 0, schianti: 0,   // (16/12) le statistiche del libretto
    missioni: {}, trofei: {}, medaglie: {}, diario: [], dal: oggi(),
    lato: 'usa', altro: { missioni: {}, fronte: fronteVuoto() }, rotta: '',   // (regole 117) due carriere: `missioni` e `fronte` sono sempre quelli del lato dell'aereo scelto, `altro` tiene l'altro lato; `rotta` = via del fronte giapponese (Hawaii o Australia)
    fronte: fronteVuoto(),   // (16/12) la pressione del nemico su ogni isola (fronte.js)
    squadra: [], reclute: 0,   // (16/12) i compagni di squadriglia con nome e carriera (squadriglia.js)
    sopravvivenza: { partite: 0, record: 0, onda: 0, top: [], giorno: { d: '', p: 0, o: 0, partite: 0 } },   // (16/12) la classifica locale della SOPRAVVIVENZA: le dieci migliori
    agg: 0,   // quando sono cambiati nome, nominativo o aereo (ms): tra due dispositivi vince la scelta più recente
  };
}
// la classifica della sopravvivenza: al più TOP_MAX voci { p punti, o ondate vinte, d data, n nome del pilota, a aereo,
// g la data della sfida del giorno se era quella ('' se no) }, dalla migliore. `giorno`: il meglio della sfida del giorno di `d`
// (altro giorno = si riparte da zero)
export const TOP_MAX = 10;
function pulisciSurv(d) {
  const r = { partite: 0, record: 0, onda: 0, top: [], giorno: { d: '', p: 0, o: 0, partite: 0 } };
  if (!d || typeof d !== 'object') return r;
  r.partite = intero(d.partite); r.record = intero(d.record); r.onda = intero(d.onda, 999);
  for (const x of Array.isArray(d.top) ? d.top.slice(0, 50) : []) {
    if (x && typeof x === 'object' && intero(x.p) > 0) {
      r.top.push({
        p: intero(x.p), o: intero(x.o, 999), d: typeof x.d === 'string' && DATA.test(x.d) ? x.d : oggi(),
        n: pulisciTesto(x.n, NOME_MAX), a: typeof x.a === 'string' && /^[a-z0-9_]{1,16}$/.test(x.a) ? x.a : '',
        g: typeof x.g === 'string' && DATA.test(x.g) ? x.g : '', m: MODI_SFIDA.includes(x.m) ? x.m : '',
      });
    }
  }
  r.top.sort((a, b) => b.p - a.p); r.top.length = Math.min(r.top.length, TOP_MAX);
  r.record = Math.max(r.record, r.top[0] ? r.top[0].p : 0);
  const g = d.giorno;
  if (g && typeof g === 'object' && typeof g.d === 'string' && DATA.test(g.d)) r.giorno = { d: g.d, p: intero(g.p), o: intero(g.o, 999), partite: intero(g.partite) };
  return r;
}
const CONTATORI = ['punti', 'voli', 'vittorie', 'migliore', 'secondi', 'bombardieri', 'terra', 'navi', 'portaerei', 'appontaggi', 'atterraggi', 'abbattuto', 'schianti'];
// una pagina del diario di guerra (onori.js, paginaDiario), con ogni voce controllata; null se non è una pagina
function pulisciPagina(e) {
  if (!e || typeof e !== 'object' || typeof e.d !== 'string' || !DATA.test(e.d)) return null;
  const k = e.k === 'm' || e.k === 'd' || e.k === 'o' ? e.k : null;
  if (!k || (k === 'm' && !MISSIONI.some(m => m.id === e.m))) return null;
  return { d: e.d, k, m: k === 'm' ? e.m : '', e: e.e ? 1 : 0, a: intero(e.a, 999), t: intero(e.t, 999), v: intero(e.v, 99), p: intero(e.p, 99), g: intero(e.g, 99), s: intero(e.s, 3), T: intero(e.T, 86400), i: intero(e.i) };
}
// un compagno di squadriglia (squadriglia.js), controllato; null se non lo è
function pulisciPilota(e) {
  if (!e || typeof e !== 'object') return null;
  const n = pulisciTesto(e.n, 14).toUpperCase();
  const id = intero(e.id, 1e6);
  if (!n || !id) return null;
  const s = intero(e.s, 2);
  return { id, n, a: intero(e.a, 999), v: intero(e.v, 9999), s, r: s === 1 ? Math.max(1, intero(e.r, 9)) : 0 };
}
// ---- (regole 117) due carriere sullo stesso profilo: americana e giapponese. `missioni` è sempre quella del lato dell'aereo
// scelto; quella dell'altro lato sta in `altro`, così le stelle di una parte non si mescolano con quelle dell'altra. Un salvataggio
// vecchio (senza `lato`) è americano: le sue missioni restano la carriera americana e quella giapponese parte da zero. ----
const latoAereo = id => (giapponese(id) ? 'giap' : 'usa');
function scambia(c) {
  const m = c.missioni, f = c.fronte;
  c.missioni = c.altro.missioni; c.fronte = c.altro.fronte;
  c.altro = { missioni: m, fronte: f };
  c.lato = c.lato === 'giap' ? 'usa' : 'giap';
}
const allinea = c => { if (c.lato !== latoAereo(c.aereo)) scambia(c); return c; };
function pulisciMissioni(ms) {
  const r = {};
  if (!ms || typeof ms !== 'object') return r;
  for (const m of MISSIONI) {
    const x = ms[m.id];
    if (!x || typeof x !== 'object') continue;
    const st = Array.isArray(x.stelle) ? x.stelle : [];
    r[m.id] = {
      stelle: [0, 1, 2].map(i => (st[i] ? 1 : 0)),
      volte: intero(x.volte), riuscite: intero(x.riuscite), tempo: intero(x.tempo),
      sfide: [0, 1].map(i => (Array.isArray(x.sfide) && x.sfide[i] ? 1 : 0)),
    };
    // una stella in più senza la missione completata non ha senso: si tiene solo con la prima
    if (!r[m.id].stelle[0]) { r[m.id].stelle = [0, 0, 0]; r[m.id].sfide = [0, 0]; }
  }
  return r;
}
function fondiMissioni(a, b) {
  for (const [id, y] of Object.entries(b)) {
    const x = a[id];
    if (!x) { a[id] = y; continue; }
    x.stelle = x.stelle.map((s, i) => (s || y.stelle[i] ? 1 : 0));
    x.sfide = x.sfide.map((s, i) => (s || y.sfide[i] ? 1 : 0));
    x.volte = Math.max(x.volte, y.volte); x.riuscite = Math.max(x.riuscite, y.riuscite);
    x.tempo = x.tempo && y.tempo ? Math.min(x.tempo, y.tempo) : x.tempo || y.tempo;
  }
  return a;
}
const chiavePagina = e => [e.d, e.k, e.m, e.i, e.a, e.t, e.T].join('|');
// una carriera qualsiasi (dal dispositivo o da un file) → una carriera pulita, o null se non lo è affatto
export function pulisci(d) {
  if (!d || typeof d !== 'object' || Array.isArray(d)) return null;
  const c = vuota();
  const p = d.pilota && typeof d.pilota === 'object' ? d.pilota : {};
  c.pilota.nome = pulisciTesto(p.nome, NOME_MAX);
  c.pilota.nominativo = pulisciTesto(p.nominativo, NOMINATIVO_MAX).toUpperCase();
  c.aereo = AEREO[d.aereo] ? d.aereo : 'p51';
  for (const k of CONTATORI) c[k] = intero(d[k]);
  c.dal = typeof d.dal === 'string' && DATA.test(d.dal) ? d.dal : c.dal;
  c.agg = intero(d.agg, 1e14);
  c.sopravvivenza = pulisciSurv(d.sopravvivenza);
  c.missioni = pulisciMissioni(d.missioni);
  const tr = d.trofei && typeof d.trofei === 'object' ? d.trofei : {};
  for (const t of TROFEI) if (typeof tr[t.id] === 'string' && DATA.test(tr[t.id])) c.trofei[t.id] = tr[t.id];
  c.diario = (Array.isArray(d.diario) ? d.diario : []).map(pulisciPagina).filter(Boolean).slice(-DIARIO_MAX);
  c.lato = d.lato === 'giap' ? 'giap' : 'usa';
  c.fronte = pulisciFronte(d.fronte);
  const al = d.altro && typeof d.altro === 'object' ? d.altro : {};
  c.altro = { missioni: pulisciMissioni(al.missioni), fronte: pulisciFronte(al.fronte) };
  c.rotta = d.rotta === 'australia' || d.rotta === 'hawaii' ? d.rotta : '';
  allinea(c);   // l'aereo scelto decide quale carriera sta in primo piano
  c.reclute = intero(d.reclute, 100000);
  const visti = new Set();
  for (const x of Array.isArray(d.squadra) ? d.squadra.slice(0, 80) : []) {
    const q = pulisciPilota(x);
    if (q && !visti.has(q.id)) { visti.add(q.id); c.squadra.push(q); }
  }
  c.squadra = c.squadra.slice(-ROSTER_MAX);
  c.reclute = Math.max(c.reclute, ...c.squadra.map(q => q.id));
  const me = d.medaglie && typeof d.medaglie === 'object' ? d.medaglie : {};
  for (const m of MEDAGLIE) if (typeof me[m.id] === 'string' && DATA.test(me[m.id])) c.medaglie[m.id] = me[m.id];
  return c;
}

// il libretto del 4/12 dentro la carriera: voli, abbattimenti, miglior volo e tempo in volo restano quelli; i punti di
// quei voli si contano 100 per abbattimento (di più non si sa: allora non si contavano bombardieri e bersagli a terra)
function daLibretto() {
  let p = null;
  try { p = JSON.parse(localStorage.getItem(CHIAVE_PILOTA) || 'null'); } catch { p = null; }
  const c = vuota();
  if (p && typeof p === 'object') {
    c.voli = intero(p.missioni); c.vittorie = intero(p.vittorie); c.migliore = intero(p.migliore); c.secondi = intero(p.secondi);
    c.punti = c.vittorie * PUNTI.abbattuto;
  }
  controllaTrofei(c, null);
  controllaMedaglie(c, null, oggi());
  return c;
}

let cache = null;
// (6/12) l'ospite: senza account la carriera è una carriera vuota solo in memoria. Non scrive niente su questo
// dispositivo, non avvisa sincro.js e non conta i voli; quella che c'è già qui (di un account) resta dov'è, non si
// legge e non si tocca. La decide sincro.js (link pubblico, o il sito dice che l'accesso non c'è)
let ospite = false;
export const daOspite = () => ospite && !prova;   // col pilota di prova (N1) non si è ospiti: la carriera di prova conta i voli
export function modoOspite(si) {
  if (ospite === !!si) return;
  ospite = !!si;
  cache = ospite ? vuota() : null;
}
// la carriera con cui si gioca adesso: quella di prova (N1) se c'è, altrimenti la vera
export function leggi() { return prova || leggiVera(); }
// la carriera vera (di questo dispositivo, o l'ospite): è l'unica che sincro.js legge e scrive, anche durante la prova
export function leggiVera() {
  if (cache) return cache;
  if (ospite) return (cache = vuota());
  let d = null;
  try { d = JSON.parse(localStorage.getItem(CHIAVE) || 'null'); } catch { d = null; }
  cache = pulisci(d);
  if (!cache) { cache = daLibretto(); scrivi(cache, true, true); }
  return cache;
}
// chi vuole sapere quando la carriera cambia (sincro.js, per mandarla all'account); «zitto» = la scrive sincro.js stesso
const ascolta = new Set();
export function quandoCambia(f) { ascolta.add(f); }
// vera: la scrittura è della carriera vera (sincro.js) anche se c'è un pilota di prova
function scrivi(c, zitto = false, vera = false) {
  if (prova && !vera) { prova = c; return; }   // il pilota di prova resta in memoria: niente dispositivo, niente account
  cache = c;
  if (ospite) return;
  try { localStorage.setItem(CHIAVE, JSON.stringify(c)); } catch { /* memoria piena o privata: resta quella in memoria */ }
  if (!zitto) for (const f of ascolta) { try { f(c); } catch (e) { console.warn('[carriera]', e); } }
}
// un'altra scheda del browser ha cambiato la carriera: si rilegge
if (typeof window !== 'undefined') window.addEventListener('storage', e => { if (e.key === CHIAVE && !ospite) cache = null; });

export function cambiaProfilo(nome, nominativo) {
  const c = leggi();
  const p = { nome: pulisciTesto(nome, NOME_MAX), nominativo: pulisciTesto(nominativo, NOMINATIVO_MAX).toUpperCase() };
  if (p.nome === c.pilota.nome && p.nominativo === c.pilota.nominativo) return c.pilota;
  c.pilota = p; c.agg = Date.now();
  scrivi(c);
  return c.pilota;
}
// (regole 117) la via del fronte giapponese sta nella carriera (e quindi nel salvataggio online); un valore vecchio sul solo dispositivo si ritrova qui
const ROTTA_VECCHIA = 'aurora-pacifico:rotta-giap';
export function rottaGiap(c = leggi()) {
  if (c.rotta) return c.rotta;
  try { return localStorage.getItem(ROTTA_VECCHIA) === 'australia' ? 'australia' : 'hawaii'; } catch { return 'hawaii'; }
}
export function scegliRotta(r) {
  const c = leggi();
  c.rotta = r === 'australia' ? 'australia' : 'hawaii'; c.agg = Date.now(); scrivi(c);
}
export function scegliAereo(id) {
  const c = leggi();
  if (!statoAereo(c, id).usabile) return false;
  if (c.aereo !== id) { c.aereo = id; allinea(c); c.agg = Date.now(); scrivi(c); }
  return true;
}

function controllaTrofei(c, v) {
  const nuovi = [];
  for (const t of TROFEI) {
    if (c.trofei[t.id]) continue;
    let si = false;
    try { si = !!t.prova(c, v); } catch { si = false; }
    if (si) { c.trofei[t.id] = oggi(); nuovi.push(t.id); }
  }
  return nuovi;
}
export function trofeo(id) { return TROFEO[id]; }

// ---- un volo finito (o lasciato dopo VOLO_MINIMO secondi): punti, missione, trofei. Ogni partita conta una volta sola
// (la stessa può passare dalla pausa e poi dall'uscita dalla pagina). Torna il rapporto per il debriefing, o null ----
const contati = new WeakSet();
export function contaVolo(s) {
  if ((ospite && !prova) || !s || contati.has(s) || (s.finitoAl < 0 && s.passo < VOLO_MINIMO * HZ)) return null;
  contati.add(s);
  const c = leggi();
  const puntiPrima = c.punti, gradoPrima = gradoDi(c.vittorie);
  const presi = (s.abbattuti | 0) + (s.abbattutiBattaglia | 0), bomb = s.giuBombardieri | 0;
  const terra = (s.distruttiTerra | 0) + (s.distruttaContraerea | 0);
  const righe = [];
  if (presi) righe.push([`${presi} enem${presi === 1 ? 'y' : 'ies'} shot down`, presi * PUNTI.abbattuto]);
  if (bomb) righe.push([`${bomb} of them bomber${bomb === 1 ? '' : 's'}`, bomb * PUNTI.bombardiere]);
  if (terra) righe.push([`${terra} ground target${terra === 1 ? '' : 's'}`, terra * PUNTI.terra]);
  const v = {
    presi, spari: s.spari | 0, centrati: s.centrati | 0, esito: s.esito | 0, difficile: !!s.difficile,
    saluteMin: s.mis ? s.mis.saluteMin : 0, b17Salvi: s.mis ? s.mis.b17Salvi : -1, bombe: s.bombe | 0,
    controBombardieri: !!(s.mis && s.mis.def.obiettivi.some(o => o.tipo === 'bombardieri')),
    // (16/12) per le sfide e le medaglie
    abbattuto: s.abbattutoVolte | 0, schianti: s.schianti | 0, tempo: (s.finitoAl >= 0 ? s.finitoAl : s.passo) / HZ, ordigni: s.usoArmi | 0, fineBuona: s.finitoAl >= 0,
  };
  let primaVolta = false, missione = null, sfPrese = [0, 0], sfNuove = [0, 0], surv = null;
  if (s.mis && s.mis.def.sopravvivenza) {
    // (16/12) la sopravvivenza: niente stelle né missione completata; il punteggio entra nella classifica locale
    const S = c.sopravvivenza, punti = punteggioSurv(s), onda = s.mis.completate | 0;
    const g = typeof s.sfidaGiorno === 'string' && DATA.test(s.sfidaGiorno) ? s.sfidaGiorno : '';
    const nome = c.pilota.nome || c.pilota.nominativo || 'PILOT';
    S.partite++;
    const record = punti > S.record;
    const voce = { p: punti, o: onda, d: oggi(), n: nome, a: typeof s.aereo === 'string' ? s.aereo : '', g, m: MODI_SFIDA.includes(s.mis.mod) ? s.mis.mod : '' };
    if (punti > 0) { S.top.push(voce); S.top.sort((a, b) => b.p - a.p); S.top.length = Math.min(S.top.length, TOP_MAX); }
    const posto = S.top.indexOf(voce) + 1;
    let giornoMeglio = false;
    if (g) {
      if (S.giorno.d !== g) S.giorno = { d: g, p: 0, o: 0, partite: 0 };
      S.giorno.partite++;
      if (punti > S.giorno.p) { S.giorno.p = punti; S.giorno.o = onda; giornoMeglio = true; }
    }
    S.record = Math.max(S.record, punti); S.onda = Math.max(S.onda, onda);
    surv = { punti, onda, record, posto: posto || 0, migliore: S.record, nome, aereo: voce.a, mod: voce.m, sfida: g, giornoMeglio, giorno: g ? S.giorno.p : 0 };
  } else if (s.mis) {
    const d = s.mis.def, st = stelleMissione(s);
    const r = c.missioni[d.id] || { stelle: [0, 0, 0], volte: 0, riuscite: 0, tempo: 0, sfide: [0, 0] };
    if (!r.sfide) r.sfide = [0, 0];
    const nuove = st.map((x, i) => (x && !r.stelle[i] ? 1 : 0));
    primaVolta = s.esito > 0 && !r.stelle[0];
    const record = s.esito > 0 && (!r.tempo || s.finitoAl < r.tempo);
    r.volte++;
    if (s.esito > 0) {
      r.riuscite++;
      if (record) r.tempo = s.finitoAl;
      righe.push(['Mission complete', PUNTI.missione]);
      const n = somma(nuove);
      if (n) righe.push([`${n} new star${n === 1 ? '' : 's'}`, n * PUNTI.stella]);
      // (16/12) le due sfide della missione: ognuna vale una volta sola
      sfPrese = provaSfide(d, v);
      sfNuove = sfPrese.map((x, i) => (x && !r.sfide[i] ? 1 : 0));
      const ns = somma(sfNuove);
      if (ns) righe.push([`${ns} new challenge${ns === 1 ? '' : 's'}`, ns * PUNTI.sfida]);
      r.sfide = r.sfide.map((x, i) => (x || sfPrese[i] ? 1 : 0));
    }
    r.stelle = r.stelle.map((x, i) => (x || st[i] ? 1 : 0));
    c.missioni[d.id] = r;
    missione = { id: d.id, esito: s.esito | 0, stelle: st, nuove, record, tempo: s.finitoAl, sfide: sfPrese, sfideNuove: sfNuove };
  }
  const base = somma(righe.map(r => r[1]));
  if (s.difficile && base) righe.push(['Hard level ×1.5', Math.round(base * (PUNTI.difficile - 1))]);
  const totale = somma(righe.map(r => r[1]));
  c.punti += totale;
  c.voli++;
  c.vittorie += presi;
  c.migliore = Math.max(c.migliore, presi);
  c.secondi += Math.round((s.passo | 0) / HZ);
  c.bombardieri += bomb;
  c.terra += terra;
  c.navi += s.naviAffondate | 0; c.portaerei += s.portaereiGiu | 0; c.appontaggi += s.appontaggi | 0; c.atterraggi += s.atterraggi | 0;
  c.abbattuto += s.abbattutoVolte | 0; c.schianti += s.schianti | 0;
  // i compagni di squadriglia: chi ha volato conta il volo, chi è caduto muore o torna ferito (solo voli veri con gregari assegnati)
  const squadra = Array.isArray(s.squadra) && s.squadra.length && !s.scuola ? chiudiSquadra(c, s.squadra, s.stormo || [], s.seme | 0) : [];
  // il fronte: una missione della campagna decisa (riuscita o fallita) cambia la pressione sull'isola; un'isola presa porta un
  // rinforzo, una persa costa un compagno ferito. Una missione lasciata a metà (esito 0) non conta né come vittoria né come sconfitta
  let fronteEv = null;
  if (s.mis && !s.mis.def.sopravvivenza && !s.scuola && s.esito) {
    fronteEv = dopoMissione(c, s.mis.def.capitolo, s.esito > 0, primaVolta);
    if (fronteEv && fronteEv.cambia === 'presa') { const p = rinforzo(c); if (p) squadra.push({ id: p.id, tipo: 'rinforzo', nome: nomeCompagno(p) }); }
    else if (fronteEv && fronteEv.cambia === 'persa') { const p = perditaFronte(c); if (p) squadra.push({ id: p.id, tipo: 'perso', nome: nomeCompagno(p) }); }
  }
  // il diario: una pagina per volo, ma non per le lezioni della scuola
  if (!s.scuola) {
    const pag = pulisciPagina({ d: oggi(), k: s.mis ? 'm' : s.arena ? 'd' : 'o', m: s.mis ? s.mis.def.id : '', e: s.esito > 0 || (!s.mis && s.finitoAl >= 0) ? 1 : 0,
      a: presi, t: terra, v: s.naviAffondate | 0, p: s.gregariPersi | 0, g: s.nGregari | 0, s: missione ? somma(missione.stelle) : 0, T: Math.round((s.finitoAl >= 0 ? s.finitoAl : s.passo) / HZ), i: c.voli });
    if (pag) { c.diario.push(pag); if (c.diario.length > DIARIO_MAX) c.diario.splice(0, c.diario.length - DIARIO_MAX); }
  }
  const trofei = controllaTrofei(c, v);
  const medaglie = controllaMedaglie(c, v, oggi());
  const aerei = CATALOGO.filter(a => a.tipo === 'punti' && puntiPrima < a.punti && c.punti >= a.punti).map(a => a.id);
  const gradoDopo = gradoDi(c.vittorie);
  scrivi(c);
  return { totale, righe, missione, surv, trofei, medaglie, aerei, squadra, fronte: fronteEv, grado: gradoDopo > gradoPrima ? gradoDopo : -1, punti: c.punti };
}

// ---- il salvataggio in un file (BACKUP) ----
export function esporta() {
  return JSON.stringify({ gioco: 'aurora-pacifico', tipo: 'carriera', v: VERSIONE, esportato: oggi(), carriera: leggi() }, null, 2);
}
export const FILE_MAX = 200 * 1024;
// il testo di un file → una carriera pulita; un errore in inglese (si mostra al giocatore) se non è un file del gioco
export function daFile(testo) {
  let d;
  try { d = JSON.parse(testo); } catch { throw new Error('This file is not a pilot record.'); }
  if (!d || d.gioco !== 'aurora-pacifico' || d.tipo !== 'carriera') throw new Error('This file is not an Aurora Squadron pilot record.');
  if (intero(d.v) > VERSIONE) throw new Error('This record comes from a newer version of the game. Update the game first.');
  const c = pulisci(d.carriera);
  if (!c) throw new Error('This pilot record is damaged.');
  return c;
}
export function sostituisci(c, zitto = false) {
  const pulita = pulisci(c);
  if (pulita) scrivi(pulita, zitto);
  return !!pulita;
}
// come sostituisci, ma sulla carriera vera anche durante la prova (sincro.js: l'account non arriva mai al pilota di prova)
export function sostituisciVero(c, zitto = false) {
  const pulita = pulisci(c);
  if (pulita) scrivi(pulita, zitto, true);
  return !!pulita;
}
// una carriera nuova, vuota (sincro.js: un altro account su questo dispositivo, senza carriera sua)
export function carrieraVuota() { return vuota(); }

// ---- due carriere della stessa persona (questo dispositivo e l'account) → una sola, senza perdere nulla di ciò che c'è
// in entrambe: di ogni contatore il più alto, le stelle e i trofei di tutte e due (la data più vecchia), per ogni
// missione i tentativi più alti e il tempo migliore. Nome, nominativo e aereo: quelli cambiati per ultimi. Non somma:
// voli fatti senza rete su due dispositivi diversi contano quelli del dispositivo che ne ha di più (meglio che contarli
// due volte). Si può ripetere quante volte si vuole: unire di nuovo la stessa carriera non cambia niente. ----
export function unisci(a, b) {
  const c = pulisci(a), r = pulisci(b);
  if (!c || !r) return c || r;
  const vuoto = x => !x.pilota.nome && !x.pilota.nominativo;
  const scelta = r.agg > c.agg || (r.agg === c.agg && vuoto(c) && !vuoto(r)) ? r : c;
  c.pilota = { ...scelta.pilota }; c.aereo = scelta.aereo; c.agg = Math.max(c.agg, r.agg);
  const rPiuVoli = r.voli > c.voli;   // da guardare PRIMA di prendere i massimi: dopo, i voli di c sono già i più alti e il fronte di r non verrebbe mai scelto
  for (const k of CONTATORI) c[k] = Math.max(c[k], r[k]);
  if (r.dal < c.dal) c.dal = r.dal;
  {   // le due carriere (americana e giapponese): ogni lato unito col suo omonimo, poi quello dell'aereo scelto torna in primo piano
    const lati = x => (x.lato === 'usa' ? { usa: x, giap: x.altro } : { giap: x, usa: x.altro });
    const lc = lati(c), lr = lati(r), fine = {};
    for (const k of ['usa', 'giap']) {
      fine[k] = { missioni: fondiMissioni(lc[k].missioni, lr[k].missioni), fronte: pulisciFronte(rPiuVoli ? lr[k].fronte : lc[k].fronte) };
    }
    const ora = latoAereo(c.aereo);
    c.lato = ora; c.missioni = fine[ora].missioni; c.fronte = fine[ora].fronte;
    c.altro = fine[ora === 'usa' ? 'giap' : 'usa'];
    c.rotta = scelta.rotta || c.rotta || r.rotta;
  }
  // la sopravvivenza: le due classifiche insieme (stesse voci non si contano due volte), i conti più alti
  const sa = c.sopravvivenza, sb = r.sopravvivenza;
  for (const x of sb.top) if (!sa.top.some(y => y.p === x.p && y.o === x.o && y.d === x.d && y.n === x.n && y.a === x.a)) sa.top.push(x);
  sa.partite = Math.max(sa.partite, sb.partite); sa.record = Math.max(sa.record, sb.record); sa.onda = Math.max(sa.onda, sb.onda);
  if (sb.giorno.d > sa.giorno.d || (sb.giorno.d === sa.giorno.d && sb.giorno.p > sa.giorno.p)) sa.giorno = sb.giorno;
  c.sopravvivenza = pulisciSurv(sa);
  for (const [id, d] of Object.entries(r.trofei)) if (!c.trofei[id] || d < c.trofei[id]) c.trofei[id] = d;
  {   // il diario: le pagine di tutte e due, una volta sola ciascuna, in ordine di data e di volo
    const viste = new Map();
    for (const e of [...c.diario, ...r.diario]) viste.set(chiavePagina(e), e);
    c.diario = [...viste.values()].sort((x, y) => (x.d < y.d ? -1 : x.d > y.d ? 1 : x.i - y.i)).slice(-DIARIO_MAX);
  }
  {   // la squadriglia: ogni pilota una volta sola; vale la copia con più voli (a pari voli, più abbattimenti, poi lo stato peggiore)
    const per = new Map(c.squadra.map(p => [p.id, p]));
    for (const q of r.squadra) {
      const x = per.get(q.id);
      if (!x || q.n === x.n && (q.v > x.v || q.v === x.v && (q.a > x.a || q.a === x.a && q.s > x.s))) per.set(q.id, q);
    }
    c.squadra = [...per.values()].sort((x, y) => x.id - y.id).slice(-ROSTER_MAX);
    c.reclute = Math.max(c.reclute, r.reclute);
  }
  for (const [id, d] of Object.entries(r.medaglie)) if (!c.medaglie[id] || d < c.medaglie[id]) c.medaglie[id] = d;
  controllaMedaglie(c, null, oggi());
  controllaTrofei(c, null);   // i numeri uniti possono valere un trofeo che nessuna delle due aveva
  return pulisci(c);          // stesso ordine delle voci di sempre: due carriere uguali danno lo stesso testo
}

// ---- gli sblocchi dell'hangar (onori.js): carichi, nastri, piloti e livree. Come per gli aerei, con l'interruttore acceso
// (e senza vista giocatore) è tutto aperto per le prove. { aperto, prova, motivo } ----
export function sbloccato(c, tipo, id) {
  const r = SBLOCCHI[tipo] && SBLOCCHI[tipo][id];
  if (!r) return { aperto: true, prova: false, motivo: '' };
  const vero = !!r.ok(c);
  return { aperto: vero || tuttoAperto(), prova: !vero && tuttoAperto(), motivo: vero ? '' : r.testo };
}
export const motivazione = (id, c) => motivazioneDi(MEDAGLIA[id], c, GRADI[gradoDi(c.vittorie)].nome);

// ---- i compagni di squadriglia del prossimo volo: gli id dei piloti (posto k = gregario k). Gli ospiti non scrivono
// (niente reclute vere), il pilota di prova sì ----
export function assegnaSquadra(n) {
  const c = leggi();
  if (ospite && !prova) return assegna(c, n, false).map(p => p.id);
  const prima = c.reclute;
  const ps = assegna(c, n, true);
  if (c.reclute !== prima) scrivi(c, true);
  return ps.map(p => p.id);
}
// per il briefing: chi volerebbe adesso, senza scrivere niente
export function anteprimaSquadra(n) { return assegna(leggi(), n, false); }
