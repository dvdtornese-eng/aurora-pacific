// Aurora Squadron: Pacific 1942 — la carriera nell'account di tornil.it (6/12). Davide, alla scelta del salvataggio:
// «Campagna solo con account»: senza account si vola solo in Dogfight e Open Battle, e i progressi stanno nell'account.
//
// Con l'accesso fatto la carriera va nell'account (azioni giochi.salvataggio e giochi.salva del sito, tabella
// app_salvataggio in server/_privato/giochi.php): entrando con lo stesso account su un altro dispositivo la si ritrova.
// Questo dispositivo ne tiene la copia di lavoro (carriera.js, localStorage), così si gioca anche senza rete e niente
// si perde se la rete cade a metà: arriva nell'account appena si può. Al primo collegamento la carriera che c'era già
// qui si unisce a quella dell'account (unisci() in carriera.js: non perde nulla di ciò che c'è in tutte e due).
// Senza account (link pubblico, accesso non fatto) carriera.js passa all'ospite: una carriera vuota solo in memoria,
// che non conta i voli; la campagna chiede l'accesso (menu.js, la pagina «accedi»).
//
// «giro»: ogni scrittura nell'account ne alza il numero e chi scrive dice quale ha letto. Se nel frattempo un altro
// dispositivo ha scritto, il sito risponde con la sua carriera: si unisce e si riprova. Così nessuno cancella l'altro.
// Fuori dalla simulazione: niente di qui entra nel volo né nel replay.

// (15/12, N1) col pilota di prova acceso (carriera.js) qui si legge e si scrive solo la carriera vera: leggiVera e
// sostituisciVero al posto di leggi e sostituisci, così la carriera di prova non arriva mai nell'account
import { leggiVera as leggi, pulisci, unisci, sostituisciVero as sostituisci, quandoCambia, carrieraVuota, modoOspite, inProva } from './carriera.js';

const APP = 'aurora-pacifico';                     // lo slug dell'app nel manifesto del sito (apps/apps.json)
const PERCORSO = '/apps/aurora-squadron/pacifico/'; // il gioco dietro l'accesso (dal link pubblico si torna qui)
const CHIAVE_CONTO = 'aurora-pacifico:conto';      // di quale account è la carriera di questo dispositivo
const ATTESA = 2000;                               // ms: le modifiche vicine (fine volo, trofei, profilo) partono insieme
const RIPROVA = 30000;                             // ms: dopo un errore di rete si riprova al più ogni 30 secondi
const RIGUARDA = 5000;                             // ms: tornando sulla pagina si richiede al sito al più ogni 5 secondi

// il link pubblico (/p/<gettone>/): lì non c'è un account, si è sempre ospiti
const pubblico = () => typeof location !== 'undefined' && location.pathname.split('/')[1] === 'p';

// 'controllo' = all'avvio, si sta chiedendo al sito | 'ospite' = senza account: si vola, ma non si salva niente e la
// campagna chiede l'accesso | 'account' = allineata | 'attesa' = c'è da mandare | 'errore' = il sito non risponde (la
// carriera è al sicuro qui e si riprova) | 'uscito' = l'accesso c'era ed è scaduto: la carriera resta qui e aspetta un
// nuovo accesso (non si butta via niente a metà partita)
let stato = pubblico() ? 'ospite' : 'controllo';
if (stato === 'ospite') modoOspite(true);
let csrf = null, giro = 0, pronto = false, entrato = false, timer = 0, inCorso = null, avvio = null, ancora = false;
let ultimoTentativo = 0;
let allineata = '';   // il testo dell'ultima carriera uguale qui e nell'account
const ascolta = new Set();
export function quandoSincro(f) { ascolta.add(f); f(stato, false); }
export const statoSincro = () => stato;
function annuncia(cambiata) {
  for (const f of ascolta) { try { f(stato, cambiata); } catch (e) { console.warn('[sincro]', e); } }
}
// la carriera di questo dispositivo è di un account (unita almeno una volta)
export function contoNoto() { try { return !!localStorage.getItem(CHIAVE_CONTO); } catch { return false; } }
// la campagna si gioca solo con l'account: confermato, o senza rete/accesso scaduto ma con la carriera di un account
// qui (arriva nell'account appena si può). Col pilota di prova (N1) è sempre aperta: non si salva niente
export function campagnaAperta() {
  return inProva() || stato === 'account' || stato === 'attesa' || stato === 'uscito' || (stato === 'errore' && contoNoto());
}
// la pagina d'accesso del sito, che dopo riporta al gioco
export function indirizzoAccesso() {
  return `/?torna=${encodeURIComponent(pubblico() ? PERCORSO : location.pathname)}`;
}

const uguali = (a, b) => JSON.stringify(a) === JSON.stringify(b);
const indirizzo = (azione, extra = '') => `/api/gestione.php?azione=${azione}${extra}`;

// l'accesso: { csrf, conto } se c'è, null se il sito dice che non c'è; un errore se il sito non risponde
async function sessione() {
  if (pubblico()) return null;
  const r = await fetch('/api/sessione.php', { credentials: 'same-origin', cache: 'no-store' });
  if (!r.ok) throw new Error(`sessione ${r.status}`);
  const j = await r.json();
  return j?.autenticato && j.csrf ? { csrf: String(j.csrf), conto: String(j.utente ?? '') } : null;
}
async function scarica() {
  const r = await fetch(indirizzo('giochi.salvataggio', `&app=${APP}`), { credentials: 'same-origin', cache: 'no-store' });
  if (r.status === 401) throw Object.assign(new Error('senza accesso'), { uscito: true });
  if (!r.ok) throw new Error(`lettura ${r.status}`);
  return r.json();
}
async function manda(c, g, keepalive, rifatto = false) {
  const r = await fetch(indirizzo('giochi.salva'), {
    method: 'POST', credentials: 'same-origin', keepalive,
    headers: { 'Content-Type': 'application/json', 'X-CSRF-Token': csrf },
    body: JSON.stringify({ app: APP, dati: c, giro: g }),
  });
  if (r.status === 401) throw Object.assign(new Error('senza accesso'), { uscito: true });
  if (r.status === 419 && !rifatto) {                            // sessione rinnovata nel frattempo: nuovo gettone
    const s = await sessione();
    if (!s) throw Object.assign(new Error('senza accesso'), { uscito: true });
    csrf = s.csrf;
    return manda(c, g, keepalive, true);
  }
  if (!r.ok) throw new Error(`scrittura ${r.status}`);
  return r.json();
}

// la carriera di qui e quella dell'account diventano una: si scrive qui e là ciò che manca. remota = null quando non si
// sa cosa c'è nell'account (si prova a scrivere col giro noto: se un altro ha scritto, arriva la sua e si unisce).
// Torna true se la carriera di questo dispositivo è cambiata
async function allinea(remota, g, keepalive = false) {
  let cambiata = false;
  for (let i = 0; i < 4; i++) {
    const locale = leggi();
    const r = remota ? pulisci(remota) : null;
    const unita = r ? unisci(locale, r) : locale;
    if (!uguali(unita, locale)) { sostituisci(unita, true); cambiata = true; }
    if (r && uguali(unita, r)) { giro = g; allineata = JSON.stringify(unita); return cambiata; }   // l'account ha già tutto
    const esito = await manda(unita, g, keepalive);
    if (esito.salvato) { giro = esito.giro; allineata = JSON.stringify(unita); return cambiata; }
    remota = esito.dati; g = esito.giro;
  }
  throw new Error('troppi tentativi');
}

// senza accesso: all'avvio si è ospiti; se l'accesso c'era (in questa pagina) ed è scaduto, la carriera resta qui
function senzaAccesso() {
  pronto = false;
  if (entrato) { stato = 'uscito'; annuncia(false); return; }
  stato = 'ospite'; modoOspite(true);
  annuncia(true);   // le schede si ridisegnano con la carriera dell'ospite
}

// all'avvio del gioco (main.js), e di nuovo dopo un errore, tornando sulla pagina o con TRY AGAIN: c'è l'accesso?
// allora si allinea con l'account
export function avviaSincro() {
  if (pubblico()) { annuncia(false); return Promise.resolve(); }
  if (avvio) return avvio;
  avvio = (async () => {
    ultimoTentativo = Date.now();
    // senza una carriera di account qui, l'errore di prima chiudeva la campagna: si torna a «si controlla»
    if (stato === 'errore' && !contoNoto()) { stato = 'controllo'; annuncia(false); }
    try {
      const s = await sessione();
      if (!s) { senzaAccesso(); return; }
      csrf = s.csrf;
      const sv = await scarica();
      const eraOspite = stato === 'ospite';
      modoOspite(false);   // l'accesso fatto in un'altra scheda: torna la carriera di questo dispositivo
      let prima = null;
      try { prima = localStorage.getItem(CHIAVE_CONTO); } catch { prima = null; }
      let cambiata;
      if (prima && s.conto && prima !== s.conto) {
        // la carriera di questo dispositivo è di un altro account (sta già nel suo): si prende quella di questo
        sostituisci(pulisci(sv.dati) || carrieraVuota(), true);
        giro = sv.giro; cambiata = true; allineata = sv.dati ? JSON.stringify(leggi()) : '';
      } else {
        cambiata = await allinea(sv.dati, sv.giro) || eraOspite;
      }
      try { if (s.conto) localStorage.setItem(CHIAVE_CONTO, s.conto); } catch { /* memoria privata: pazienza */ }
      pronto = true; entrato = true; stato = 'account';
      annuncia(cambiata);
      if (JSON.stringify(leggi()) !== allineata) { stato = 'attesa'; spingi(); }   // cambiata mentre si allineava
    } catch (e) {
      console.warn('[sincro] account non raggiungibile:', e.message);
      if (e.uscito) { senzaAccesso(); return; }
      pronto = false; stato = 'errore';
      annuncia(false);
    }
  })().finally(() => { avvio = null; });
  return avvio;
}

// una modifica già scritta qui (fine volo, profilo, aereo, file caricato) va anche nell'account
async function spingi(keepalive = false) {
  clearTimeout(timer); timer = 0;
  if (inCorso) { ancora = true; return inCorso; }
  inCorso = (async () => {
    try {
      const cambiata = await allinea(null, giro, keepalive);
      stato = 'account';
      annuncia(cambiata);
    } catch (e) {
      console.warn('[sincro] carriera non mandata:', e.message);
      if (e.uscito) { pronto = false; stato = 'uscito'; } else stato = 'errore';
      annuncia(false);
    } finally {
      inCorso = null;
      if (pronto && (ancora || (stato === 'account' && JSON.stringify(leggi()) !== allineata))) {
        ancora = false; stato = 'attesa'; spingi(keepalive);
      }
    }
  })();
  return inCorso;
}

quandoCambia(() => {
  if (pronto) {
    stato = 'attesa';
    clearTimeout(timer); timer = setTimeout(spingi, ATTESA);
  } else if ((stato === 'errore' || stato === 'uscito') && Date.now() - ultimoTentativo > RIPROVA) {
    avviaSincro();   // il collegamento non riusciva (o l'accesso era scaduto): si riprova, con anche questa modifica
  }
});
if (typeof window !== 'undefined') {
  // si chiude la pagina o si passa a un'altra app con qualcosa ancora da mandare: parte subito (keepalive regge l'uscita)
  const via = () => { if (stato === 'attesa' && timer) spingi(true); };
  document.addEventListener('visibilitychange', () => {
    if (document.hidden) { via(); return; }
    // di ritorno sulla pagina: magari l'accesso è stato fatto (o rifatto) in un'altra scheda, o la rete è tornata
    if (['ospite', 'uscito', 'errore'].includes(stato) && !pubblico() && Date.now() - ultimoTentativo > RIGUARDA) avviaSincro();
  });
  window.addEventListener('pagehide', via);
  window.addEventListener('online', () => { if (stato === 'errore') { if (pronto) spingi(); else avviaSincro(); } });
}
