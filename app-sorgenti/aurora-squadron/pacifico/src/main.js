// Aurora Squadron: Pacific 1942 — pagina di prova (Fase 3): Eastern Island di Midway, il mare intorno e un P-51D,
// con più visuali (da dietro, dalla cabina, attaccate all'aereo, di passaggio). Il motore viene dalla prova di volo
// della Fase 1 (../volo/).
//
// Ciclo di gioco a passo fisso: la simulazione avanza sempre di 1/60 s per passo, quanti passi servono per stare al
// passo col tempo vero; la grafica disegna a ogni fotogramma interpolando tra gli ultimi due passi.
// Ogni comando dato alla simulazione viene registrato: "Replay last flight" rigioca il volo da zero e controlla che
// arrivi esattamente allo stesso stato (la stessa prova che farà il server per la classifica).

import { collegaScelta as collegaLingua, t as tx } from './lingua.js';   // (16/12) la lingua: prima di tutto, così traduce anche l'HTML
import './stile.css';
import './stile-40.css';   // (16/12) la veste anni '40, dopo lo stile di base
import { nuovaPartita, passo, assi, improntaStato, PASSO, HZ, REGOLE, MANOVRE, TASTO, MODALITA, CARBURANTE, MUNIZIONI, serveBase, baseVicina } from './sim/volo.js';
import { amica, USA } from './squadre.js';
import { collegaImpostazioni } from './impostazioni40.js';
import { creaScena, QUALITA } from './scena.js';
import { creaScala, REGOLE_SCALA } from './scala.js';
import { creaComandi } from './comandi.js';
import { creaHud } from './hud.js';
import { creaRadio } from './radio.js';
import { creaVoceRadio } from './voce-radio.js';
import { applicaLato } from './missioni-lato.js';
import { giapponese, veste } from './lato.js';
import { creaKillCam } from './killcam.js';
import { creaCineLancio } from './cine-lancio.js';
import { creaReplayCam } from './replay-cam.js';
import * as preferiti from './preferiti.js';
import { creaFoto } from './foto.js';
import { creaClip, clipPossibile } from './clip.js';
import { creaFilmati } from './filmati.js';
import { creaConsigli } from './consigli.js';
import { creaCinegiornale, ricorda as ricordaVolo, voli as voliOperazione, rigaVoce } from './cinegiornale.js';
import { nuovoRegistro, annota, lettore, salva, carica, registroInMemoria } from './registro.js';
import { creaSuoni } from './suoni.js';
import { creaAudioGioco } from './audio/gioco.js';
import { SCENARI, ARENA, TEATRI, semeTeatro, quotaSuolo } from './sim/mondo.js';
import { ARMI } from './sim/armi.js';
import { TEATRO_OPERAZIONE } from './sim/missioni-dati.js';
import { aereiPronti, seguiFlotta, modelliPronti, flottaPuoPartire, anticipa, sonoPronti, quotaDi, ESSENZIALI, NAVI_APERTURA } from './grafica/flotta.js';
import { creaApertura, introVoluta, provaSnella } from './apertura/apertura.js';
import { caricaCaccia } from './grafica/caccia.js';
import { creaTosse } from './grafica/danni-aereo.js';
import { CIELO } from './apertura/copione.js';
import { creaMenu } from './menu.js';
import { missioniDi, assegnaSquadra } from './carriera.js';
import { cognome as cognomeCompagno, nomeCompleto as nomeCompagno } from './squadriglia.js';
import { leggi as leggiCarriera, aereoScelto, trofeo, MEDAGLIA, GRADI, daOspite, avviaProva, finisciProva, inProva, giornoSfida, semeDelGiorno, modDelGiorno, MODI_SFIDA } from './carriera.js';
import { avviaSincro, quandoSincro, statoSincro } from './sincro.js';
import { installaInterfaccia } from './interfaccia-suoni.js';   // (16/12) clic da macchina da scrivere, telegrafo, carta, timbro
import { MISSIONE, CAPITOLI, righeMissione, punteggioSurv, SURV, cieloSurv } from './sim/missioni.js';
import { NOMI_ORDINE } from './sim/gregari.js';
import { creaAggancio } from './aggancio.js';
import { LEZIONE, lezioneDopo, segniScuola } from './sim/scuola.js';
import { segniOrdini } from './sim/gregari.js';
import { opzioniHangar, diverse } from './hangar.js';
import { impostaGrado } from './grafica/pilota-vivo.js';
import { segnaLezione, segnaVista, scuolaVista, alaGuadagnate, azzeraProvaScuola, frase } from './scuola.js';

const $ = id => document.getElementById(id);
const parametri = new URLSearchParams(location.search);
const telefono = matchMedia('(pointer: coarse)').matches;
const DEBUG = parametri.has('debug');
// prova del cielo: ?meteo=sereno|nuvoloso|pioggia|temporale (o 0..3) e ?ora=7..17.5 lo fissano per tutto il volo
const METEO_NOMI = ['sereno', 'nuvoloso', 'pioggia', 'temporale'];
function provaMeteo(dellaMissione) {
  const m = parametri.get('meteo'), o = parseFloat(parametri.get('ora'));
  const livello = m == null ? undefined : (METEO_NOMI.indexOf(m) >= 0 ? METEO_NOMI.indexOf(m) : Math.max(0, Math.min(3, parseInt(m, 10) || 0)));
  // (16/12) il cielo della missione (sim/missioni-dati.js, `cielo`: ora, livello, foschia); ?meteo e ?ora lo scavalcano.
  // Le ore fuori dal giorno (alba, tramonto, notte) si chiedono solo da qui o con ?ora=
  const base = dellaMissione || {};
  // (16/12) ?nebbia=0..1, ?arcobaleno=0..1 e ?raggi=0..1 li forzano (luce-aria.js)
  const fx = {}; for (const [k, n] of [['nebbia', 'nebbia'], ['arco', 'arcobaleno'], ['raggi', 'raggi']]) { const v = parseFloat(parametri.get(n)); if (Number.isFinite(v)) fx[k] = Math.max(0, Math.min(1, v)); }
  return { livello: livello ?? base.livello, ora: Number.isFinite(o) ? Math.max(4.5, Math.min(23.5, o)) : base.ora, foschia: Number.isFinite(parseFloat(parametri.get('foschia'))) ? parseFloat(parametri.get('foschia')) : base.foschia, fx: Object.keys(fx).length ? fx : undefined };
}
// (9/12) il cielo del menu e del trailer d'apertura: sereno, il sole del pomeriggio delle riprese (apertura/copione.js),
// così fra l'ultima immagine del trailer e il menu dal vivo la luce non cambia. ?meteo e ?ora lo cambiano per le prove
const cieloMenu = () => { const p = provaMeteo(); return p.livello !== undefined || p.ora !== undefined ? p : { ...CIELO }; };
// l'apertura (caricamento, trailer, menu dal vivo): nasce dopo la scena e i suoni (più sotto)
let apertura = null;
// il cielo di ogni volo è diverso (solo grafica, non entra nella simulazione): il seme si salva nel registro
const nuovoSemeMeteo = () => (Math.random() * 0x7fffffff) | 0;

// ---- preferenze (solo comodità di questo dispositivo) ----
const leggiPref = () => { try { return JSON.parse(localStorage.getItem('aurora-pacifico:pref') || '{}'); } catch { return {}; } };
const scriviPref = p => { try { localStorage.setItem('aurora-pacifico:pref', JSON.stringify(p)); } catch { /* niente */ } };
const pref = leggiPref();
// il seme della partita sceglie lo scenario (dove sta la base nemica e com'è fatta, vedi sim/mondo.js) e il caso dei
// nemici. Davide 22/11: «non sempre le stesse isole nello stesso posto». A ogni volo nuovo si passa allo scenario dopo
// (così si vedono tutti), il primo è a caso; ?scenario=1..12 lo fissa. Il replay usa il seme salvato nel registro.
// (16/12, teatri) il seme porta anche il TEATRO (1..4 Midway, 5..8 giungla vulcanica, 9..12 atollo di corallo): di base
// girano tutti; l'opzione Theatre (o ?teatro=0..2) ne fissa uno e allora girano i quattro scenari di quel teatro.
const SCENARIO_FISSO = parseInt(parametri.get('scenario'), 10);
const NS = SCENARI.length, NT = TEATRI.length, TEATRO_URL = parseInt(parametri.get('teatro'), 10);
let teatroScelto = Number.isFinite(TEATRO_URL) && TEATRO_URL >= 0 && TEATRO_URL < NT ? TEATRO_URL : (Number.isInteger(pref.teatro) && pref.teatro >= 0 && pref.teatro < NT ? pref.teatro : -1);   // -1: tutti
const scenarioDi = seme => ((seme - 1) % NS + NS) % NS + 1;
let temaCielo = 'zeri';   // il tema dell'ondata di cui il cielo è già vestito (SURVIVAL, regole 61)
let semeOra = Number.isFinite(SCENARIO_FISSO) ? (teatroScelto >= 0 ? semeTeatro(scenarioDi(SCENARIO_FISSO), teatroScelto) : SCENARIO_FISSO)
  : teatroScelto >= 0 ? semeTeatro(1 + Math.floor(Math.random() * NS), teatroScelto) : 1 + Math.floor(Math.random() * NS * NT);
const prossimoSeme = () => (Number.isFinite(SCENARIO_FISSO) ? (teatroScelto >= 0 ? semeTeatro(scenarioDi(SCENARIO_FISSO), teatroScelto) : SCENARIO_FISSO)
  : teatroScelto >= 0 ? semeTeatro((scenarioDi(semeOra) % NS) + 1, teatroScelto) : (semeOra % (NS * NT)) + 1);
// telefono vero: schermo a tocco col lato corto sotto i 600 px (i tablet partono da lì, vedi soloDogfight qui sotto)
const telefonoPiccolo = telefono && Math.min(screen.width, screen.height) < 600;
// qualità di partenza (5/12, Davide: «su tablet e PC macOS mi aspetto ovviamente una qualità leggermente superiore»):
// media sui telefoni (il minimo da reggere è un iPhone X o 11), alta su tablet e computer. Se il tablet non regge, la
// scala della risoluzione scende da sola (scala.js); la scelta fatta in Impostazioni → Video vale sempre di più
let qualita = parametri.get('q') || pref.qualita || (telefonoPiccolo ? 'media' : 'alta');
if (!QUALITA[qualita]) qualita = 'media';

// ---- modalità (2/12, Davide). DOGFIGHT: un'arena piccola sopra la laguna di Midway, pochi Zero a ondate, niente
// bombardieri né contraerea; chi si allontana troppo viene riportato dentro (sim/volo.js, ARENA in sim/mondo.js).
// OPEN BATTLE ('esplora', prima «FREE FLIGHT»): tutta la mappa, com'era. «Nel telefonino io posso fare solo questa»: sul telefono c'è solo il
// Dogfight e la scelta non si vede; su tablet e computer si sceglie nel menu e il Dogfight è quella di base.
// Telefono = schermo a tocco col lato corto sotto i 600 px (i tablet partono da lì). ?modalita=dogfight|esplora la
// fissa per le prove.
const soloDogfight = telefonoPiccolo;
const MODALITA_URL = MODALITA.includes(parametri.get('modalita')) ? parametri.get('modalita') : null;
let modalita = MODALITA_URL || (soloDogfight || !MODALITA.includes(pref.modalita) ? 'dogfight' : pref.modalita);
const metri = m => `${m.toLocaleString('en-US')}\u00a0m`;   // spazio che non va a capo: «1,200» e «m» restano insieme
const INTRO = {
  // corto: sul telefono in orizzontale il menu ha poco spazio (il resto lo dicono le opzioni e i comandi qui sotto)
  dogfight: `June 1942, over the Midway lagoon. You start high, at ${metri(ARENA.quota)}: a few Zeros at a time come for you, no bombers, no flak. Shoot down every wave; nobody fires for the first 7 seconds. Fly past the dashed ring on the map and your plane turns back by itself. The red arrow points to the closest Zero, and the red diamond fills in when your aim is right. EVADE (or a double tap on the right) gets you out of their fire for a moment.`,
  // il testo di index.html (OPEN BATTLE, il volo libero di prima) con la quota di partenza vera della simulazione
  esplora: $('intro').textContent.replace('You start right off their coast,', `You start at ${metri(REGOLE.quotaPartenza)}, right off their coast,`)
    .replace(tx('You start right off their coast'), tx(`You start at ${metri(REGOLE.quotaPartenza)}, right off their coast`)),   // (16/12) se l'HTML è già in italiano
};
// il menu (4/12): fogli, hangar, libretto del pilota, carte e radar, navigazione con tastiera e gamepad (menu.js).
// START del gamepad: in volo la pausa, in pausa riprende, nel menu e a fine volo parte; B senza foglio aperto: in pausa
// riprende. Chi usa il gamepad nel menu vola col gamepad: niente attesa del clic del mouse
const menu = creaMenu({
  modo: () => modo,
  soloDogfight,   // sul telefono si vola solo in Dogfight (le scritte per chi non ha l'account lo dicono)
  start: () => { if (modo === 'volo') mostra('pausa'); else if (modo === 'pausa') riprendi(); else vai(); },
  // B del gamepad in pausa riprende il volo; in volo lo stesso B guarda dietro: si aspetta che venga lasciato
  indietro: () => { if (modo === 'pausa') { indietro.lasciaB = true; riprendi(); } },
  padUsato: () => { comandi.stato.dispositivo = 'gamepad'; },
  musica: () => cambiaMusica(),   // il tasto M a foglio aperto (il foglio si tiene tutti i tasti)
  // (6/12) la campagna: FLY MISSION (briefing), RETRY e NEXT MISSION (debriefing) partono da qui; si può solo col via acceso
  vola: (id, sfida, mod) => vaiMissione(id, sfida, mod),
  // (C, W11) il foglio EARN YOUR WINGS (menu.js): una lezione dal via
  scuola: id => vaiScuola(id),
  pronto: () => pronto,
  // (6/12) scelto un aereo nell'hangar: la vetrina del menu lo mostra subito, e al via è già carico. In pausa il volo
  // c'è ancora: l'aereo in vista resta quello del volo (la scelta vale per il prossimo)
  aereo: id => { if (scena) scena.cambiaAereo(modo === 'pausa' && partita?.aereo ? partita.aereo : id); setTimeout(aggiornaMusica, 0); },   // (16/12) e il brano del menu segue il lato
  // (6/12) l'hangar a tutto schermo si apre o si chiude: l'aereo va nel suo posto libero (posaVetrina)
  vetrina: () => posaVetrina(),
  // (16/12) un dito che trascina l'aereo nell'hangar lo fa girare sul piatto
  orbita: d => scena?.vetrinaOrbita(d),
  // (16/12, carriera) la livrea scelta nel carico: l'aereo di vetrina e di volo la prende subito
  livrea: id => scena?.impostaLivrea(id),
  grado: i => impostaGrado(i),
  // (16/12) la bacheca delle medaglie nell'hangar al posto dell'aereo (grafica/bacheca.js)
  bacheca: dati => scena?.mostraBacheca(dati),
  // (16/12) il radiogramma di promozione: la telescrivente (suoni.js)
  telescrivente: (testo, periodo) => suoni.telescrivente(testo, periodo),
  // (15/12, N1) NEW PILOT e BACK TO MY RECORD, nel foglio del pilota (solo con SBLOCCA_TUTTO, nuovo-pilota.js)
  nuovoPilota: () => nuovoPilota(),
  tornaPilota: () => tornaAlMioPilota(),
});
function mostraModalita() {
  $('intro').textContent = INTRO[modalita];
  for (const b of document.querySelectorAll('#modalita button')) b.setAttribute('aria-checked', String(b.dataset.modalita === modalita));
  menu.modalita(modalita);
}
// sul telefono la scheda del campo di battaglia non c'è (solo Dogfight)
$('campi').hidden = soloDogfight;
mostraModalita();

// ---- comandi ----
const comandi = creaComandi({
  superficie: $('superficie'), stick: $('stick'), pomello: $('pomello'),
  tasti: { FUOCO: $('t-fuoco'), TURBO: $('t-turbo'), FRENO: $('t-freno') }, manovra: $('t-manovra'), carrello: $('t-carrello'), ordini: $('t-ordini'), salta: $('t-salta'),
  armi: { bomba: $('t-bomba'), grappolo: $('t-grappolo'), razzi: $('t-razzi') },
});
const opz = comandi.stato.opzioni;
opz.facile = pref.facile ?? true;
opz.inverti = pref.inverti ?? false;
$('o-facile').checked = opz.facile; $('o-inverti').checked = opz.inverti;
$('o-qualita').value = qualita;
let fpsConta = 0, fpsTempo = 0, fpsAttesa = 3, fpsUltimo = 0;   // prima di collegaImpostazioni: la chiama subito
collegaImpostazioni({ QUALITA, ora: () => qualita, fps: () => fpsUltimo });
// (15/12, D9 di Davide: «non voglio altri pulsanti, mettilo come impostazione: facile, media, difficile») L'AIUTO ALLA MIRA
// è un'impostazione sola a tre livelli, che prende il posto di «Auto fire» e di «Level Easy/Hard»:
//   facile     fuoco automatico + le linee guida della traiettoria (le disegna la scena, grafica/segni.js)
//   medio      come prima: fuoco automatico e rombo dell'anticipo, niente linee
//   difficile  nessun aiuto: né fuoco automatico né rombo né linee
// Chi aveva spento «Auto fire» passa a difficile, gli altri a medio (una volta sola). Cambia solo l'aiuto: la durezza dei
// nemici (bit DIFFICILE del comando) la decide la missione (il capitolo III è sempre difficile), non più l'impostazione.
let scena;   // (16/12) dichiarata qui: impostaAiuto la legge prima che la scena nasca (in dev dava «Cannot access before initialization»)
const AIUTI = ['facile', 'medio', 'difficile'];
function impostaAiuto(livello, salva) {
  const l = AIUTI.includes(livello) ? livello : 'medio';
  opz.aiuto = l; opz.autofuoco = l !== 'difficile';
  $('o-aiuto').value = l; if (scena) scena.aiuto(l);   // la scena nasce più sotto e prende il livello subito dopo
  if (salva) scriviPref({ ...leggiPref(), aiuto: l });
}
impostaAiuto(AIUTI.includes(pref.aiuto) ? pref.aiuto : pref.autofuoco === false ? 'difficile' : 'medio', false);
$('o-aiuto').addEventListener('change', e => impostaAiuto(e.target.value, true));
// scossa dello schermo e vibrazione: piena, ridotta o spenta (solo effetto, non entra nella simulazione)
const SCOSSA = { piena: 1, ridotta: 0.45, spenta: 0 };
let scossa = SCOSSA[pref.scossa] !== undefined ? pref.scossa : 'piena';
$('o-scossa').value = scossa;
document.body.classList.toggle('scossa-spenta', scossa === 'spenta');
$('o-scossa').addEventListener('change', e => {
  scossa = e.target.value; scriviPref({ ...leggiPref(), scossa });
  document.body.classList.toggle('scossa-spenta', scossa === 'spenta');
  scena.vibrazione(SCOSSA[scossa]);   // la vibrazione dell'aereo visto da dietro segue la stessa scelta
});
for (const [id, chiave] of [['o-facile', 'facile'], ['o-inverti', 'inverti']]) {
  $(id).addEventListener('change', e => { opz[chiave] = e.target.checked; scriviPref({ ...leggiPref(), [chiave]: e.target.checked }); });
}
// musica: volume da 0 (spenta) a 100, si ricorda su questo dispositivo
let volMusica = Number.isFinite(pref.musica) ? pref.musica : 50;
$('o-musica').value = volMusica;
// (5/12, Davide: «non c'è un pulsante per stoppare la musica») la nota in alto a destra, in volo (HUD) e nel menu, la
// casella in Impostazioni → Audio e il tasto M spengono e riaccendono solo la musica: gli effetti restano al loro volume.
// Il cursore tiene il suo valore, così riaccesa la musica torna com'era. Anche questo si ricorda su questo dispositivo
let musicaMuta = pref.musicaMuta === true;
const musicaSpenta = () => musicaMuta || volMusica === 0;
const volumeMusica = () => (musicaSpenta() ? 0 : volMusica / 100);
const NOTE = [$('musica'), $('musica-m')];
function mostraMusica() {
  const accesa = !musicaSpenta();
  for (const b of NOTE) { b.classList.toggle('spenta', !accesa); b.setAttribute('aria-pressed', String(accesa)); }
  $('o-musica-acc').checked = accesa;
}
// accesa: true o false. Riaccesa col cursore a zero, torna a metà (il valore di partenza)
function accendiMusica(accesa) {
  musicaMuta = !accesa;
  if (accesa && volMusica === 0) { volMusica = 50; $('o-musica').value = volMusica; }
  scriviPref({ ...leggiPref(), musica: volMusica, musicaMuta });
  mostraMusica(); aggiornaMusica();
  if (modo === 'volo') messaggioVista(accesa ? 'MUSIC ON' : 'MUSIC OFF', 1.1);
}
const cambiaMusica = () => accendiMusica(musicaSpenta());
for (const b of NOTE) b.addEventListener('click', cambiaMusica);
$('o-musica-acc').addEventListener('change', e => accendiMusica(e.target.checked));
mostraMusica();
// (4/12 sera, Davide: «prevedi anche una musichetta per il menu») nel menu e a fine volo il brano del menu, in loop
// (colonna.js); in volo e in pausa la fila dei brani di sempre, in pausa e in attesa del clic più bassa. A scheda
// nascosta il menu e la pausa tacciono (il volo col mouse decide da sé, vedi visibilitychange)
let filmoAcceso = false;   // (16/12) durante un filmato d'operazione suona la musica di battaglia, non quella del menu
// (16/12) il menu dalla parte del Giappone ha il suo brano ('menuGiap', in codice): chi ha scelto Zero o Japanese Fighter
const qualeMusica = () => (!filmoAcceso && (modo === 'menu' || modo === 'fine') ? (giapponese(aereoScelto(leggiCarriera())) ? 'menuGiap' : 'menu') : 'volo');
const forzaMusica = () => {
  if (filmoAcceso) return 1;
  if (apertura && apertura.inCorso()) return 0;   // (9/12) caricamento e trailer: suona solo la musica del trailer
  if (modo === 'volo') return attesa ? 0.35 : 1;
  if (document.hidden) return 0;
  return modo === 'pausa' ? 0.35 : 0.8;
};
const aggiornaMusica = () => suoni.musica(volumeMusica(), forzaMusica(), qualeMusica());
$('o-musica').addEventListener('input', e => {
  volMusica = Number(e.target.value);
  if (volMusica > 0) musicaMuta = false;   // chi alza il cursore vuole sentirla
  scriviPref({ ...leggiPref(), musica: volMusica, musicaMuta });
  mostraMusica(); aggiornaMusica();   // spostando il cursore nel menu si sente subito
});
// (5/12) la riga delle prestazioni (era solo ?debug): dalla schermata Home dell'iPhone l'indirizzo non si cambia, quindi
// c'è anche un'opzione. Dice la build che gira, i fotogrammi al secondo e quanti pixel si disegnano davvero.
// (10/12) Davide: «escono in stampa a schermo le performance della scheda (questo non deve comparire per l'utente)».
// L'opzione salvata per sempre restava accesa anche mesi dopo: ora vale solo finché la scheda resta aperta
// (sessionStorage, sopravvive al ricaricamento dell'aggiornamento ma non alla chiusura del gioco). Di base è spenta;
// la accendono solo ?debug, ?info o la casella in Settings. La vecchia scelta salvata si cancella una volta.
if ('info' in pref) { delete pref.info; const p = leggiPref(); delete p.info; scriviPref(p); }
const INFO_SESSIONE = 'aurora-pacifico:info';
const leggiInfoSessione = () => { try { return sessionStorage.getItem(INFO_SESSIONE) === '1'; } catch { return false; } };
let mostraInfo = DEBUG || parametri.has('info') || leggiInfoSessione();
$('o-info').checked = mostraInfo;
$('o-info').addEventListener('change', e => {
  mostraInfo = e.target.checked;
  try { if (mostraInfo) sessionStorage.setItem(INFO_SESSIONE, '1'); else sessionStorage.removeItem(INFO_SESSIONE); } catch { /* niente */ }
  if (!mostraInfo) $('debug').hidden = true;
});
// (16/12) il teatro: vale dal prossimo volo; nel menu il mondo cambia subito
$('o-teatro').value = String(teatroScelto);
$('o-teatro').addEventListener('change', e => {
  teatroScelto = parseInt(e.target.value, 10);
  scriviPref({ ...leggiPref(), teatro: teatroScelto });
  if (modo === 'menu') {
    semeOra = teatroScelto >= 0 ? semeTeatro(scenarioDi(semeOra), teatroScelto) : semeOra;
    partita = nuovaPartita(semeOra, modalita);
    scena.reimposta(partita, semeMenu, cieloMenu());
    strumenti.prepara(partita);
    copiaPrima(); ridisegna = 2;
    apertura.menu(false); apertura.menu(true);
  } else if (modo === 'pausa') preparaProssima();
});
$('o-qualita').addEventListener('change', e => {
  scriviPref({ ...leggiPref(), qualita: e.target.value });
  // il livello di qualità cambia il disegno da zero: si ricarica la pagina (il volo in corso riparte)
  const u = new URL(location.href); u.searchParams.delete('q'); location.replace(u);
});

// i comandi (tastiera e mouse, gamepad, tocco) stanno in index.html, una linguetta per dispositivo (menu.js)

// ---- scena e partita ----
let partita = nuovaPartita(semeOra, modalita);
try {
  // (6/12) l'aereo dell'hangar si carica da subito: il via lo aspetta (aereoPronto). (10/12) Se si vedrà il trailer la
  // scena parte col Corsair blu (17/12; la formazione del trailer è di soli Corsair, le inquadrature sull'elica e sul pilota sono
  // misurate su di lui); l'aereo scelto si carica intanto e torna nella scena col menu (apertura.js, aereo)
  const scelto = aereoScelto(leggiCarriera()), conTrailer = introVoluta();
  scena = creaScena($('mondo'), partita, qualita, conTrailer ? 'f6f' : scelto);
  if (conTrailer && scelto !== 'f6f') caricaCaccia(scelto).catch(() => {});
} catch (err) {
  document.body.classList.remove('apertura');   // (9/12) niente apertura: il menu si vede subito
  $('intro').textContent = 'This device could not start 3D graphics (WebGL). The classic game still works.';
  $('vai').hidden = true;
  $('caricamento').hidden = true;
  menu.apri('briefing');   // il messaggio sta nel briefing: si apre da solo
  throw err;
}
scena.vibrazione(SCOSSA[scossa]);
scena.aiuto(opz.aiuto);
// (12/12, W4a) Effekseer (lampi, palle di fuoco e scintille vicine, grafica/fx/): il motore si scarica da subito, in
// parallelo al resto del caricamento. Finché non è arrivato (o se non parte) gli scoppi li fa fiamme.js come prima
scena.caricaFx();
const suoni = creaSuoni();
// (15/12) i suoni registrati del volo (audio/gioco.js): si scaricano dopo il trailer (vedi ciclo); fino ad allora, o se
// non arrivano, suonano i vecchi suoni fatti in codice di suoni.js
const audio = creaAudioGioco(suoni);
const tosseDelMotore = () => { audio.tosse(); scena.scossaScoppio(0.3 * SCOSSA[scossa], 0.3, 0.22 * SCOSSA[scossa], 0.3); if (SCOSSA[scossa]) comandi.vibra(0.35, 70); };
const tosseMotore = creaTosse();   // (16/12) quando tossisce il motore del giocatore colpito (grafica/danni-aereo.js)
let audioChiesto = false, dtAudio = 0;
let ultimiTasti = 0;   // (16/12) i bit dell'ultimo comando: manetta e freni per l'audio del motore e delle gomme
// il passo della simulazione in cui è nato ogni evento di partita.eventi (gli spari suonano a tempo col loro passo)
const passiEventi = [];
// i browser non fanno suonare una pagina prima che la si tocchi: il primo tocco, clic o tasto accende l'audio, e con
// lui la musica del menu (già chiesta qui sotto, aggiornaMusica). Finché l'audio non parte davvero si riprova al gesto dopo
const GESTI = ['pointerdown', 'pointerup', 'touchend', 'click', 'keydown'];
function sbloccaAudio() {
  suoni.avvia();
  if (suoni.pronto()) for (const g of GESTI) removeEventListener(g, sbloccaAudio, true);
}
for (const g of GESTI) addEventListener(g, sbloccaAudio, true);
const suoniUI = installaInterfaccia(suoni, $('foglio'));
// effetti sonori (4/12): da 0 a 100, si ricordano su questo dispositivo. Spostando il cursore si sente uno sparo
let volEffetti = Number.isFinite(pref.effetti) ? pref.effetti : 100;
$('o-effetti').value = volEffetti;
suoni.effetti(volEffetti / 100);
let provaEffettiAl = 0;
$('o-effetti').addEventListener('input', e => {
  volEffetti = Number(e.target.value); scriviPref({ ...leggiPref(), effetti: volEffetti });
  suoni.avvia(); suoni.effetti(volEffetti / 100);
  const ora = performance.now();
  if (ora - provaEffettiAl > 140) { provaEffettiAl = ora; audio.prova(); }
});
// (16/12) il volume della radio (statica e clic delle righe radio), per conto suo
let volRadio = Number.isFinite(pref.radio) ? pref.radio : 100;
$('o-radio').value = volRadio;
audio.volumeRadio(volRadio / 100);
$('o-radio').addEventListener('input', e => {
  volRadio = Number(e.target.value); scriviPref({ ...leggiPref(), radio: volRadio });
  audio.volumeRadio(volRadio / 100); audio.radio({ durata: 0.6 });
  voceRadio.volume(volRadio / 100);
});
// (regole 66) la radio parlata, opzionale e spenta di default: SETTINGS → AUDIO → Radio voice. Segue il volume radio.
const voceRadio = creaVoceRadio();
{
  const cas = $('o-radio-voce');
  if (!voceRadio.disponibile) cas.closest('label').hidden = true;   // browser senza voci
  cas.checked = !!pref.voceRadio; voceRadio.accendi(cas.checked); voceRadio.volume(volRadio / 100);
  cas.addEventListener('change', () => { scriviPref({ ...leggiPref(), voceRadio: cas.checked }); voceRadio.accendi(cas.checked); });
}
// (9/12) il volume generale (Davide, «MASTER PROMPT»: master, musica, effetti): tutto quello che il gioco suona
let volGenerale = Number.isFinite(pref.generale) ? pref.generale : 100;
$('o-generale').value = volGenerale;
suoni.generale(volGenerale / 100);
$('o-generale').addEventListener('input', e => {
  volGenerale = Number(e.target.value); scriviPref({ ...leggiPref(), generale: volGenerale });
  suoni.avvia(); suoni.generale(volGenerale / 100);
  const ora = performance.now();
  if (ora - provaEffettiAl > 140) { provaEffettiAl = ora; audio.prova(); }
});
// la camera con cui si vola (4/12): le visuali di scena.js tranne il passaggio, che è una ripresa
const selVista = $('o-visuale');
for (const v of scena.viste) if (v !== 'passaggio') selVista.add(new Option(tx(scena.vistaInfo(v).titolo).charAt(0) + tx(scena.vistaInfo(v).titolo).slice(1).toLowerCase(), v));
selVista.addEventListener('change', e => impostaVisuale(e.target.value));
const strumenti = creaHud($('strumenti'), scena);
// (16/12) comandi a schermo e vibrazione: mancini, grandezza dei pulsanti, inclinazione del telefono, forza della vibrazione.
// Solo effetti sul dispositivo: la simulazione riceve gli stessi numeri di sempre (comandi.js)
const GRANDEZZE = { piccoli: 0.85, normali: 1, grandi: 1.18 };
{
  const o = comandi.stato.opzioni;
  o.mancino = pref.mancino === true; o.vibra = ['piena', 'leggera', 'spenta'].includes(pref.vibra) ? pref.vibra : 'piena';
  o.inclina = pref.inclina === true;
  const grandezza = GRANDEZZE[pref.grandezza] ? pref.grandezza : 'normali';
  let grande = grandezza;
  // sul telefono in orizzontale la fila delle armi arriva sotto i tre tondi in alto: lì i pulsanti non crescono oltre la grandezza normale
  const kEff = () => (innerHeight <= 500 && innerWidth > innerHeight ? Math.min(GRANDEZZE[grande], 1) : GRANDEZZE[grande]);
  const applica = () => {
    document.body.classList.toggle('mancino', o.mancino);
    document.documentElement.style.setProperty('--k-tasti', String(kEff()));
    strumenti.comandi(o.mancino, kEff());
  };
  const scala = g => { grande = g; applica(); };
  addEventListener('resize', applica);
  $('o-mancino').checked = o.mancino; $('o-vibra').value = o.vibra; $('o-grandezza').value = grandezza; $('o-inclina').checked = o.inclina;
  applica(); scala(grandezza);
  if (o.inclina) comandi.ascoltaInclinazione();   // dove serve il permesso (iPhone) lo richiederà la casella; qui parte solo dove non serve
  $('o-mancino').addEventListener('change', e => { o.mancino = e.target.checked; applica(); scriviPref({ ...leggiPref(), mancino: o.mancino }); });
  $('o-grandezza').addEventListener('change', e => { scala(e.target.value); scriviPref({ ...leggiPref(), grandezza: e.target.value }); });
  $('o-vibra').addEventListener('change', e => { o.vibra = e.target.value; scriviPref({ ...leggiPref(), vibra: o.vibra }); comandi.vibra(0.8, 120); });
  $('o-inclina').addEventListener('change', async e => {
    // il permesso del sensore va chiesto nel tocco che accende la casella
    const si = e.target.checked && await comandi.ascoltaInclinazione();
    o.inclina = !!si; e.target.checked = !!si; comandi.stato.inclina.tara = true;
    scriviPref({ ...leggiPref(), inclina: o.inclina });
  });
}
// (6/12) i riflessi del sole si spengono dietro i montanti e il cruscotto della cabina 2D (grafica/lente.js)
if (scena.coperturaSole) scena.coperturaSole(strumenti.coperturaCabina);
// le voci della radio di bordo (24/11): quando una frase parla di un luogo, il luogo lampeggia su mappa e schermo (hud.js)
// (16/12) la kill cam: la camera gira attorno a chi hai abbattuto o affondato, al rallentatore (killcam.js). Si spegne dalle opzioni
const killcam = creaKillCam({ scena, radice: $('killcam'), testo: $('kc-testo') });
// (16/12) la ripresa breve del lancio dalla catapulta (cine-lancio.js), spenta dalle opzioni
const cineLancio = creaCineLancio({ scena });
{
  const sel = $('o-cinelancio'), si = pref.cinelancio !== 'no';
  sel.value = si ? 'si' : 'no'; cineLancio.abilita(si);
  sel.addEventListener('change', e => { cineLancio.abilita(e.target.value === 'si'); scriviPref({ ...leggiPref(), cinelancio: e.target.value }); });
  // un tocco nuovo o Invio saltano la ripresa (il turbo già premuto non conta: è un tocco cominciato prima)
  window.addEventListener('pointerdown', () => { if (cineLancio.attiva()) cineLancio.ferma(); }, true);
  window.addEventListener('keydown', e => { if (cineLancio.attiva() && (e.code === 'Enter' || e.code === 'NumpadEnter')) cineLancio.ferma(); }, true);
}
{
  const sel = $('o-killcam'), si = pref.killcam !== 'no';
  sel.value = si ? 'si' : 'no'; killcam.abilita(si);
  sel.addEventListener('change', e => { killcam.abilita(e.target.value === 'si'); scriviPref({ ...leggiPref(), killcam: e.target.value }); });
  // un tocco o Invio la salta (anche col puntatore bloccato); Esc e la pausa la chiudono già da sé (mostra)
  window.addEventListener('pointerdown', () => { if (killcam.attiva()) { killcam.ferma(); document.body.classList.remove('killcam'); } }, true);
  window.addEventListener('keydown', e => { if (killcam.attiva() && (e.code === 'Enter' || e.code === 'NumpadEnter')) { killcam.ferma(); document.body.classList.remove('killcam'); } }, true);
}
const replayCam = creaReplayCam({ scena, barra: $('replay-barra'), tieni: () => {
  const r = replaySorgente; if (!r) return 'NO DATA';
  const e = preferiti.aggiungi(r, partita.mis ? partita.mis.def.nome : partita.arena ? 'Dogfight' : 'Open battle');
  return e === 'ok' ? 'SAVED' : e === 'gia' ? 'ALREADY SAVED' : e === 'pieno' ? 'FULL' : 'FAILED';
} });
// (16/12) la modalità foto: dalla pausa, camera libera, filtri d'epoca e immagine salvata (foto.js)
const foto = creaFoto({ scena, camera: replayCam, canvas: $('mondo'), barra: $('foto-barra'), velo: $('foto-velo'), grana: $('foto-grana'), dof: $('foto-dof'), avviso: $('foto-avviso'),
  alza: () => { scena.risparmia(0); scena.pixel(4); misura(); },   // al massimo che lo schermo sa dare (scena.pixel non va oltre il suo dpr)
  abbassa: () => { scena.risparmia(SCALA.s[gradino].risparmio); scena.pixel(dprAttuale); misura(); } });
function entraFoto() { if (modo !== 'pausa' || foto.attiva()) return; document.body.classList.add('foto'); foto.entra(); }
function esciFoto() { if (!foto.attiva()) return; foto.esci(); document.body.classList.remove('foto'); }
$('foto-entra').addEventListener('click', entraFoto);
$('foto-barra').querySelector('[data-esci]').addEventListener('click', esciFoto);
window.addEventListener('keydown', e => { if (foto.attiva() && e.code === 'Escape') { e.preventDefault(); e.stopImmediatePropagation(); esciFoto(); } }, true);
let replaySorgente = null;   // il registro che si sta rivedendo
// (16/12) WATCH dal libretto: un replay preferito
document.addEventListener('pacifico:replay', e => {
  const x = preferiti.elenco().find(q => q.id === e.detail.id); if (!x || preferiti.vecchio(x)) return;
  menu.chiudiTutto(); suoni.avvia(); $('esito').hidden = true; nuovoVolo(x.reg);
});
const radio = creaRadio($('radio'), audio, (x, y, z, amico, testo, durata) => strumenti.segnala(x, y, z, amico, testo, durata));
radio.voce((testo, o) => { if (!testo) { voceRadio.ferma(); return; } voceRadio.dillo(testo, o); if (voceRadio.parlando()) audio.radioParla(0.5 + testo.length * 0.06); });   // (16/12) la voce fa posto nel mix (stima 60 ms a carattere)
// il cielo del menu (si tiene anche quando nel menu si cambia modalità)
const semeMenu = nuovoSemeMeteo();
scena.impostaMeteo(semeMenu, cieloMenu());
// (9/12) l'apertura: la laguna dall'alto mentre si carica, il trailer col motore del gioco, il menu con la scena viva
// (apertura/apertura.js). I gesti per l'audio qui sopra sono registrati prima: il tocco che fa partire il trailer
// sblocca anche l'audio
apertura = creaApertura({
  scena, suoni, partita: () => partita, volumeMusica, telefono,
  aereo: trailer => scena.cambiaAereo(trailer ? 'f6f' : aereoScelto(leggiCarriera())),
  // (10/12) a trailer finito, con il menu già fermo, si scarica la fisica dei rottami (Jolt, ~0,9 MB): mai prima
  fine: () => { aggiornaMusica(); posaVetrina(); menu.entra(); setTimeout(() => scena.caricaRottami(), 1500); proponiScuola(); },
});
$('o-intro').addEventListener('click', () => { menu.chiudiTutto(); apertura.rivedi(); aggiornaMusica(); });
// (16/12) i filmati d'inizio operazione (filmati.js, copioni in apertura/filmati-dati.js): mappa, decollo, formazione, bersaglio.
// Partono prima della prima missione di ogni operazione (vaiMissione) e finiscono col volo; si saltano con un tocco o Invio
const filmati = creaFilmati({ scena, suoni, radice: $('filmato'), aereo: ae => scena.cambiaAereo(giapponese(ae) ? ae : 'f6f') });
{
  const sel = $('o-filmati'); sel.value = pref.filmati || 'prima';
  sel.addEventListener('change', e => scriviPref({ ...leggiPref(), filmati: e.target.value }));
}
function vuoleFilmato(id, k = 0) {   // k: il filmato finale (11) non guarda la prima missione dell'operazione
  const m = MISSIONE[id], scelta = leggiPref().filmati || 'prima';
  if (!m || m.sopravvivenza || scelta === 'no' || provaSnella() || matchMedia('(prefers-reduced-motion: reduce)').matches || filmati.attivo()) return false;
  if (!k && missioniDi(m.operazione)[0].id !== id) return false;
  return scelta === 'sempre' || !(leggiPref().filmatiVisti || []).includes(k || m.operazione);
}
function avviaFilmato(k, fine) {
  const p = leggiPref(); scriviPref({ ...p, filmatiVisti: [...new Set([...(p.filmatiVisti || []), k])] });
  suoni.avvia();
  if (telefono && !pieno() && !standalone) entra();
  menu.chiudiTutto(); apertura.menu(false);
  filmoAcceso = true; aggiornaMusica();
  // (16/12) il filmato gira nel teatro dell'operazione, sullo scenario 2 (la base che le inquadrature cercano, vedi filmati-dati.js)
  // (regole 60) chi gioca per il Giappone vede il filmato dalla sua parte: il suo aereo, il ponte giapponese, la corsa libera senza catapulta
  const ae = aereoScelto(leggiCarriera()), lato = giapponese(ae) ? ae : 'f6f';
  filmati.gira(k, nuovaPartita(semeTeatro(2, TEATRO_OPERAZIONE[k] | 0), 'esplora', { aereo: lato }), () => { filmoAcceso = false; fine(); }, lato);
}

// ---- (15/12, N1 del piano master; Davide: un pulsante «NEW PILOT» per rifare il primo avvio) ----
// Col pilota di prova (carriera.js: una carriera vuota solo in memoria) si rivive il primo avvio: il trailer, poi il menu
// con la carriera vuota e i blocchi veri. La carriera vera non si tocca (nemmeno nell'account: sincro.js lavora su
// quella vera) e l'ultimo volo per REPLAY sta in memoria (registro.js). Quando ci sarà la scuola di volo (W11, fase C)
// la sua proposta partirà da qui, dopo il trailer (vedi nuovo-pilota.js).
// Cambiato il pilota, il menu si rifà da capo: aereo scelto, blocchi, scheda del pilota, REPLAY, dove si salva
function ridisegnaPilota() {
  salvato = carica();
  menu.salvataggio(statoSincro());
  menu.aggiorna();
  if (modo === 'menu' && !apertura.inCorso()) scena.cambiaAereo(aereoScelto(leggiCarriera()));
  $('rivedi').hidden = !(salvato && modo !== 'volo');
}
function nuovoPilota() {
  if (modo !== 'menu' || !avviaProva()) return;   // si parte solo dal menu principale e solo con SBLOCCA_TUTTO
  registroInMemoria(true);
  azzeraProvaScuola();   // (C) anche la scuola di volo riparte da zero
  ridisegnaPilota();
  menu.chiudiTutto(); apertura.rivedi(); aggiornaMusica();   // il primo avvio ricomincia dal trailer
}
function tornaAlMioPilota() {
  if (!inProva()) return;
  finisciProva();
  azzeraProvaScuola();
  registroInMemoria(false);
  ridisegnaPilota();
}
// la carta della minimappa si cuoce un attimo dopo l'avvio, mentre si legge il menu (non al primo fotogramma di volo);
// la stessa carta disegna le miniature del campo di battaglia e il radar del menu
let attesaCarte = 0;
function aggiornaCarte(ritardo = 120) {
  clearTimeout(attesaCarte);
  attesaCarte = setTimeout(() => { if (modo !== 'volo') menu.carte(partita, p => strumenti.carta(p)); }, ritardo);
}
setTimeout(() => { if (partita.passo === 0) strumenti.prepara(partita); aggiornaCarte(0); }, 300);

// ---- visuale: da dietro, dalla cabina, attaccata all'aereo o di passaggio (scena.js, VISTE). Solo grafica, non entra
// nella simulazione né nel replay ----
function impostaVisuale(v, avvisa) {
  scena.cambiaVisuale(v);
  v = scena.visuale();
  const viste = scena.viste, dopo = viste[(viste.indexOf(v) + 1) % viste.length];
  document.body.classList.toggle('in-cabina', v === 'cabina');
  $('visuale').setAttribute('aria-label', `Next view: ${tx(scena.vistaInfo(dopo).titolo).toLowerCase()}`);
  scriviPref({ ...leggiPref(), visuale: v });
  if (v !== 'passaggio') $('o-visuale').value = v;
  if (avvisa) messaggioVista(`VIEW · ${scena.vistaInfo().titolo}`, 1.3);
  misura();
}
// (16/12) la camera dei mezzi da sbarco: nelle missioni di sbarco (BEACHHEAD) è una visuale in più, in fondo al giro del tasto V. Una
// camera bassa che gira attorno al mezzo vivo più vicino, con la spiaggia davanti; solo grafica (la cinepresa della scena)
let camMezzi = false, camMezziForza = false;   // camMezziForza: le riprese del trailer la tengono anche dentro il montaggio
const camPos = [0, 0, 0], camMira = [0, 0, 0];
// (16/12) con la vista dai mezzi l'aereo vola da solo, livellato (l'ala dritta, il muso all'orizzonte, mai sotto 150 m), ma solo se non
// c'è un nemico vicino: con un nemico entro 1200 m la vista non si apre e, se ne arriva uno, si torna alla prima visuale con un avviso
const RAGGIO_NEMICO = 1200;
function nemicoVicino(s) {
  const r2 = RAGGIO_NEMICO * RAGGIO_NEMICO, p = s.pos;
  for (const z of s.zeri || []) if (z.vivo && (z.x - p[0]) ** 2 + (z.y - p[1]) ** 2 + (z.z - p[2]) ** 2 < r2) return true;
  for (const a of s.stormo || []) if (a.vivo && a.squadra !== USA && (a.x - p[0]) ** 2 + (a.y - p[1]) ** 2 + (a.z - p[2]) ** 2 < r2) return true;
  return false;
}
function comandoLivellato(s, cmd) {
  const sotto = s.pos[1] < 150, sy = Math.max(-100, Math.min(100, Math.round(-s.dir[1] * 300) + (sotto ? 60 : 0)));
  return { sx: 0, sy, b: cmd.b & (TASTO.TURBO | TASTO.FRENO | TASTO.FACILE | TASTO.AUTOFUOCO | TASTO.DIFFICILE | TASTO.PUNTA) };
}
function fermaCamMezzi() { if (!camMezzi || camMezziForza) return; camMezzi = false; scena.cinepresa(null); }
function aggiornaCamMezzi() {
  if (camMezziForza) replayCam.imposta('segui');   // dentro il montaggio il cinema si farebbe da parte
  const s = partita; let m = null, dm = Infinity;
  for (const x of s.sbarchi || []) { if (!x.vivo || x.sbarcato) continue; const d = (x.x - s.pos[0]) ** 2 + (x.z - s.pos[2]) ** 2; if (d < dm) { dm = d; m = x; } }
  if (!m) { fermaCamMezzi(); messaggioVista('VIEW · NO LANDING CRAFT LEFT', 1.5); impostaVisuale(scena.viste[0], false); return; }
  const a = tempo * 0.22, fx = m.fx || 0, fz = m.fz || 0, d = 46 + 10 * Math.sin(tempo * 0.5);
  camPos[0] = m.x + Math.cos(a) * d - fx * 18; camPos[2] = m.z + Math.sin(a) * d - fz * 18; camPos[1] = 9 + 3 * Math.sin(tempo * 0.7);
  camMira[0] = m.x + fx * 35; camMira[2] = m.z + fz * 35; camMira[1] = 4;
  scena.cinepresa({ pos: camPos, mira: camMira, fov: 62, scossa: 0.15, mano: 0.6, vento: 0 });
}
// verso: 1 la prossima, −1 quella prima
function cambiaVisuale(verso = 1) {
  const viste = scena.viste, i = viste.indexOf(scena.visuale());
  if (camMezzi) {   // da qui si torna alla prima visuale (o all'ultima, andando indietro)
    fermaCamMezzi(); impostaVisuale(viste[verso > 0 ? 0 : viste.length - 1], true); return;
  }
  if (partita.sbarco && modo === 'volo' && ((verso > 0 && i === viste.length - 1) || (verso < 0 && i === 0))) {
    if (nemicoVicino(partita)) { messaggioVista('ENEMY NEARBY · LANDING CRAFT VIEW OFF', 1.8); impostaVisuale(viste[verso > 0 ? 0 : viste.length - 1], false); return; }
    camMezzi = true; messaggioVista('VIEW · LANDING CRAFT · AUTOPILOT LEVEL', 1.8); return;
  }
  impostaVisuale(viste[(i + verso + viste.length) % viste.length], true);
}
$('visuale').addEventListener('click', () => cambiaVisuale(1));
// il pulsante VIEW vicino al pollice destro (telefono): non sta tra i tasti di comandi.js. Un tocco breve passa alla
// prossima visuale; tenerlo premuto (0,6 s) torna da dietro. Un dito che voleva BOOST (che si tiene) e finisce su VIEW
// fa una pressione lunga: al massimo torna da dietro, dove di solito già si è, e non gira mai tra le visuali
const tv = $('t-vista');
let presa = null;
tv.addEventListener('pointerdown', e => {
  e.preventDefault(); e.stopPropagation();
  try { tv.setPointerCapture(e.pointerId); } catch { /* il dito è già andato via */ }
  if (presa) clearTimeout(presa.timer);
  presa = { id: e.pointerId, t: e.timeStamp, x: e.clientX, y: e.clientY, fatto: false,
    timer: setTimeout(() => { if (presa && modo === 'volo') { presa.fatto = true; impostaVisuale('dietro', true); } }, 600) };
});
tv.addEventListener('pointerup', e => {
  if (!presa || e.pointerId !== presa.id) return;
  clearTimeout(presa.timer);
  const tenuto = e.timeStamp - presa.t;
  const breve = !presa.fatto && tenuto < 350 && Math.hypot(e.clientX - presa.x, e.clientY - presa.y) < 14;
  // telefono lento: il timer può arrivare dopo il dito. Conta quanto è stato tenuto davvero
  if (!presa.fatto && tenuto >= 600 && modo === 'volo') impostaVisuale('dietro', true);
  presa = null;
  // con un altro pulsante tenuto (BOOST, FIRE) il tocco è quasi certamente sbagliato: non cambia niente
  if (breve && modo === 'volo' && !document.querySelector('.tasto.premuto')) cambiaVisuale(1);
});
tv.addEventListener('pointercancel', () => { if (presa) clearTimeout(presa.timer); presa = null; });
let tastoYprima = false;
function leggiTastoVisuale() {
  const pads = navigator.getGamepads ? navigator.getGamepads() : [];
  let premuto = false, dietroPad = false;
  for (const p of pads) {
    if (p && p.connected && (p.buttons[13]?.pressed || p.buttons[11]?.pressed)) premuto = true;   // croce giù o R3: prossima vista (Y è il carrello)
    if (p && p.connected && p.buttons[1]?.pressed) dietroPad = true;   // B del gamepad: guardare dietro, finché è premuto
  }
  if (premuto && !tastoYprima && modo === 'volo') cambiaVisuale();
  tastoYprima = premuto;
  if (!dietroPad) indietro.lasciaB = false;
  indietro.pad = dietroPad && !indietro.lasciaB;
}

// ---- guardare dietro (4/12, Davide: «un pulsante, finché lo premo, soprattutto quando sono al computer, posso vedere la
// mia coda per capire chi mi sta sparando alle spalle»). Finché si tiene premuto B sulla tastiera, il tasto centrale del
// mouse (la rotella), B del gamepad o LOOK BACK sul telefono, la camera guarda oltre la coda (scena.guardaDietro); lasciato,
// torna la visuale di prima. Solo grafica: non entra nel comando né nel replay ----
const indietro = { tasto: false, mouse: false, pad: false, dita: new Set(), prima: false, lasciaB: false };
const tDietro = $('t-dietro');
tDietro.addEventListener('pointerdown', e => {
  e.preventDefault(); e.stopPropagation();
  indietro.dita.add(e.pointerId); tDietro.classList.add('premuto');
  try { tDietro.setPointerCapture(e.pointerId); } catch { /* il dito è già andato via */ }
});
const viaDito = e => { indietro.dita.delete(e.pointerId); if (!indietro.dita.size) tDietro.classList.remove('premuto'); };
tDietro.addEventListener('pointerup', viaDito);
tDietro.addEventListener('pointercancel', viaDito);
tDietro.addEventListener('lostpointercapture', viaDito);
// il tasto centrale: mousedown arriva per ogni tasto anche col sinistro già premuto (pointerdown no). preventDefault
// toglie lo scorrimento automatico del tasto centrale su Windows
window.addEventListener('mousedown', e => { if (e.button === 1 && modo === 'volo') { indietro.mouse = true; e.preventDefault(); } });
window.addEventListener('mouseup', e => { if (e.button === 1) indietro.mouse = false; });
window.addEventListener('keyup', e => { if (e.code === 'KeyB') indietro.tasto = false; });
function lasciaIndietro() {
  indietro.tasto = indietro.mouse = indietro.pad = false; indietro.dita.clear(); tDietro.classList.remove('premuto');
}
window.addEventListener('blur', lasciaIndietro);
// a ogni fotogramma in volo: la scena cambia solo quando cambia lo stato. Al primo istante il nome sullo schermo
function aggiornaIndietro() {
  const guarda = modo === 'volo' && (indietro.tasto || indietro.mouse || indietro.pad || indietro.dita.size > 0);
  scena.guardaDietro(guarda);
  if (guarda && !indietro.prima) messaggioVista('LOOK BACK', 0.9);
  indietro.prima = guarda;
}

let modo = 'menu';              // 'menu' | 'volo' | 'pausa' | 'fine'
collegaLingua(() => modo);   // (16/12) la scelta della lingua nelle impostazioni (bloccata in volo e in pausa)
// in pausa e alla fine si disegnano solo un paio di fotogrammi (all'ingresso, dopo un cambio di misura o il ritorno
// alla scheda), poi la scena resta ferma: il telefono non scalda per un'immagine immobile
let ridisegna = 2;
let rivedendo = null;           // lettore dei comandi durante il replay
let registro = null;
let salvato = carica();
// lo stato del passo prima, per disegnare a metà fra due passi: posizione, assetto e (7/12) gli assi del volo e la
// velocità, che la camera di dietro usa per il «sopra» e per la distanza (vedi scena.disegna)
const prima = { pos: [0, 0, 0], q: [1, 0, 0, 0], qv: [1, 0, 0, 0], vel: 0 };
let accumulo = 0, ultimo = 0, tempo = 0;
// (7/12) il tempo di ogni fotogramma agganciato al battito dello schermo: con l'orologio del browser che sbaglia di
// qualche decimo di millesimo (Safari dà millesimi interi) un fotogramma da 60 Hz faceva 0 o 2 passi invece di 1 e la
// camera di dietro scattava. Vedi src/aggancio.js e strumenti/prova-aggancio.mjs
const aggancia = creaAggancio(PASSO);
// ---- risoluzione che si adatta, nei due versi (4/12, rifatta il 5/12) ----
// Davide (4/12): «com'è che negli altri giochi non c'è nessun pixellamento?». Prima la qualità poteva solo scendere: un
// momento pesante (tante esplosioni, il telefono caldo, una scheda in sottofondo) bastava a disegnare per tutto il resto
// della sessione a 0,75 pixel per punto. Su uno schermo «3x» (iPhone) ogni pixel disegnato diventava un quadretto di 4×4
// punti: il pixellato. Ora si fa come i giochi da app (risoluzione dinamica): una scala di gradini, dal migliore al più
// leggero, ognuno con la sua risoluzione (dpr) e il suo risparmio della scena (vedi scena.risparmia: ombre, gocce,
// nuvole, post-produzione). Si contano i fotogrammi in finestre di 2,5 s di volo vero (i primi 3 s dopo il via no: lì si
// compilano shader e texture). Quando salire e quando scendere lo decide scala.js (5/12: uno scoppio non basta più a
// scendere, e la scala risale anche sui telefoni fermi a 30 fotogrammi al secondo, come col risparmio energetico).
// Lo stato resta fino a quando si ricarica la pagina, così i voli dopo partono già dal gradino giusto.
// ?dpr=1.75 fissa la risoluzione (prove e confronti): niente scala.
const DPR_FISSO = parseFloat(parametri.get('dpr'));
// la scala: dal tetto della qualità (mai oltre lo schermo) giù a passi di 0,25; da 1,5 in giù ogni gradino di pixel ne ha
// prima uno di risparmio (toglie prima quello che si nota meno: l'ordine di prima, scena, dpr, scena, dpr…)
function scalaGradini(q) {
  const nativo = window.devicePixelRatio || 1;
  const s = [];
  let r = 0, d = Math.min(q.dprMax || q.dpr, nativo);
  for (; d >= 0.75 - 1e-6; d -= 0.25) {
    s.push({ dpr: d, risparmio: r });
    if (d <= 1.5 + 1e-6 && r < 3) s.push({ dpr: d, risparmio: ++r });
  }
  while (r < 3) s.push({ dpr: s[s.length - 1].dpr, risparmio: ++r });
  // si parte dal gradino col dpr della qualità (o il primo sotto), senza risparmio
  const via = Math.max(0, s.findIndex(g => g.dpr <= Math.min(q.dpr, nativo) + 1e-6));
  return { s, via };
}
const SCALA = scalaGradini(QUALITA[qualita]);
// quanto costa disegnare un gradino, in numeri relativi: i pixel (dpr²) per quanto lavoro toglie il risparmio (stime del
// banco di prova del 4/12; la scala le usa per capire se dopo una salita si resterà sopra i 30 fotogrammi al secondo)
const costoGradino = g => g.dpr * g.dpr * [1, 0.9, 0.8, 0.55][g.risparmio];
const scala = creaScala(SCALA.s.length, SCALA.via, REGOLE_SCALA, SCALA.s.map(costoGradino));
let gradino = SCALA.via;           // dove si è sulla scala
let tempoVolo = 0;                 // secondi di volo misurato (per i gradini chiusi di scala.js)
let dprAttuale = DPR_FISSO > 0 ? DPR_FISSO : SCALA.s[gradino].dpr;
const FPS_FISSO = DPR_FISSO > 0;
scena.pixel(dprAttuale);
// (fpsConta… sono dichiarati più in alto, prima di collegaImpostazioni)
function vaiGradino(k) {
  gradino = Math.max(0, Math.min(SCALA.s.length - 1, k));
  const g = SCALA.s[gradino];
  if (scena.risparmio() !== g.risparmio) scena.risparmia(g.risparmio);
  if (dprAttuale !== g.dpr) { dprAttuale = g.dpr; scena.pixel(dprAttuale); misura(); }
  fpsAttesa = 1;   // un attimo per vedere l'effetto prima di misurare di nuovo
}
function misuraFps(dt) {
  tempoVolo += dt;
  if (fpsAttesa > 0) { fpsAttesa -= dt; return; }
  fpsConta++; fpsTempo += dt;
  if (fpsTempo < REGOLE_SCALA.finestra) return;
  fpsUltimo = fpsConta / fpsTempo;
  fpsConta = 0; fpsTempo = 0;
  if (FPS_FISSO) return;
  const k = scala.finestra(fpsUltimo, tempoVolo);
  if (k >= 0) vaiGradino(k);
}
let ultimoComando = { sx: 0, sy: 0, b: 0 };

// ---- attesa del clic (computer col mouse) ----
// Davide (27/11): «vedo ancora il cursore del mouse, deve vedersi solo il mirino». Il volo col mouse va SOLO col
// puntatore bloccato (la cloche si muove sommando gli spostamenti, vedi mira.js): senza, il volo si ferma e un velo
// dice CLICK TO FLY. Il clic sul velo blocca il puntatore e rimette la cloche al centro, senza sparare. Ci si arriva
// con Esc dalla pausa (Esc non vale come clic per il browser), tornando da un'altra scheda o finestra, o se il blocco
// non arriva. Se il browser lo rifiuta due volte si vola con tastiera o gamepad, e lo si dice.
let attesa = false, attesaDa = 0, bloccoNegato = false, rifiuti = 0;
const clicca = $('clicca');
const conClic = () => {
  const d = comandi.stato.dispositivo;
  return !telefono && !rivedendo && !bloccoNegato && d !== 'gamepad' && d !== 'tocco';
};
function aggiornaAttesa() {
  const ora = modo === 'volo' && !epilogo && conClic() && !document.pointerLockElement;
  if (ora !== attesa) {
    attesa = ora; attesaDa = tempo;
    document.body.classList.toggle('attesa', attesa);
    aggiornaMusica();
    if (attesa) suoni.ferma();
    else { fpsConta = 0; fpsTempo = 0; fpsAttesa = Math.max(fpsAttesa, 1); }   // la misura dei fotogrammi riparte
  }
  // il velo compare dopo un attimo: tra il clic su FLY e il blocco del puntatore non deve lampeggiare
  const vedi = attesa && tempo - attesaDa > 0.25;
  if (clicca.hidden === vedi) clicca.hidden = !vedi;
}
// prende la cloche: puntatore bloccato e cloche al centro (lo chiamano FLY, RESUME, il velo e Invio)
function prendiCloche() {
  comandi.stato.mira.centra(); comandi.stato.mouse.fuoco = false;
  comandi.blocca();
}
clicca.addEventListener('pointerdown', e => {
  e.preventDefault(); e.stopPropagation();
  suoni.avvia();
  // un portatile con lo schermo a sfioramento: si vola col dito, niente blocco
  if (e.pointerType !== 'mouse') { comandi.stato.dispositivo = 'tocco'; return; }
  comandi.stato.dispositivo = 'mouse'; comandi.stato.mouse.attivo = true;
  prendiCloche();
});
clicca.addEventListener('contextmenu', e => e.preventDefault());
document.addEventListener('pointerlockerror', () => {
  if (modo !== 'volo' || !conClic()) return;
  // Chrome rifiuta per un secondo circa subito dopo Esc: quel rifiuto non conta, basta cliccare di nuovo
  if (performance.now() - liberatoAl < 1500) return;
  if (++rifiuti < 2) return;
  bloccoNegato = true;
  messaggio('MOUSE CAPTURE BLOCKED · FLY WITH KEYBOARD OR GAMEPAD', 6);
});
// lo stick da mostrare sul collimatore (hud.js): col mouse la cloche, se no l'ultimo comando senza l'inversione
// (la tacca dice da che parte si spinge, non dove va il muso)
const clocheVista = { sx: 0, sy: 0 };
function clocheHud() {
  if (!rivedendo && comandi.stato.dispositivo === 'mouse') return comandi.stato.mira.stick(clocheVista);
  clocheVista.sx = ultimoComando.sx / 100;
  clocheVista.sy = (opz.inverti ? -1 : 1) * ultimoComando.sy / 100;
  return clocheVista;
}

function misura() {
  ridisegna = 2; scena.misura(window.innerWidth, window.innerHeight);
  $('ruota').hidden = !(telefono && window.innerHeight > window.innerWidth && modo === 'volo');
  posaVetrina();
}
// la vetrina del menu (2/12, scena.vetrina): fuori dal volo la camera gira attorno al P-51D. Il menu (4/12) lascia un
// posto libero, `#posto` (stile.css, cambia con lo schermo): l'aereo va nel mezzo di quel posto. Se il posto è troppo
// piccolo (non dovrebbe succedere) l'aereo resta nel mezzo dello schermo
const posto = $('posto'), postoGarage = $('garage-posto'), anelloHangar = $('garage');
function posaVetrina() {
  if (modo === 'volo') { scena.vetrina(null); scena.vetrinaGiro(false); return; }
  ridisegna = 2;
  scena.vetrinaGiro(menu.garage() && !matchMedia('(prefers-reduced-motion: reduce)').matches);
  // (6/12) con l'hangar aperto (menu.js) l'aereo va nel posto libero dell'hangar, grande, come in un garage
  const W = window.innerWidth, H = window.innerHeight, v = (menu.garage() ? postoGarage : posto).getBoundingClientRect();
  if (v.width < 40 || v.height < 40) { scena.vetrina(0, 0); return; }
  scena.vetrina((v.left + v.width / 2 - W / 2) / W, (H / 2 - (v.top + v.height / 2)) / H, v.width / W, v.height / H);
  aggiornaCarte();   // il radar cambia misura con lo schermo
}
// il posto libero cambia misura quando arrivano i caratteri, sparisce la barra del caricamento, compare il risultato
// del volo o un pulsante in più: l'aereo si risistema ogni volta
document.fonts?.ready.then(posaVetrina);
if (window.ResizeObserver) {
  const ro = new ResizeObserver(() => { if (modo !== 'volo') posaVetrina(); });
  ro.observe(posto); ro.observe(postoGarage);
}
window.addEventListener('resize', misura);
misura();

function copiaPrima() { prima.pos[0] = partita.pos[0]; prima.pos[1] = partita.pos[1]; prima.pos[2] = partita.pos[2]; prima.q[0] = partita.q[0]; prima.q[1] = partita.q[1]; prima.q[2] = partita.q[2]; prima.q[3] = partita.q[3];
  const v = partita.qv || partita.q; prima.qv[0] = v[0]; prima.qv[1] = v[1]; prima.qv[2] = v[2]; prima.qv[3] = v[3]; prima.vel = partita.vel;
}

// un volo interrotto a metà (dalla pausa) si tiene comunque, così si può rivedere
function salvaInterrotto() {
  if (registro && !rivedendo && registro.passi > 0 && modo === 'pausa') {
    registro.impronta = improntaStato(partita);
    salva(registro); salvato = registro;
    menu.registraVolo(partita);   // nel libretto del pilota, se è durato abbastanza (menu.js)
  }
  registro = null;
}
// chi esce dalla pagina a metà volo (EXIT dalla pausa, o chiude la scheda) si tiene comunque la missione nel libretto
window.addEventListener('pagehide', () => { if (!rivedendo && !partita.scuola && (modo === 'volo' || modo === 'pausa') && partita.passo > 0) menu.registraVolo(partita); });

// Il prossimo scenario si costruisce in anticipo, un attimo dopo che compaiono la pausa o la fine del volo (lì un
// piccolo fermo non si nota), così al FLY non c'è più l'attesa per isole, basi e fondale (vedi scena.prepara).
let prossima = null, attesaPrepara = 0;
function preparaProssima() {
  clearTimeout(attesaPrepara);
  attesaPrepara = setTimeout(() => {
    if (modo === 'volo' || partita.passo === 0) return;
    const seme = prossimoSeme();
    if (!prossima || prossima.seme !== seme || prossima.modalita !== modalita) prossima = nuovaPartita(seme, modalita);
    scena.prepara(prossima);
    strumenti.prepara(prossima);   // e la carta della minimappa
  }, 450);
}

// la scelta nel menu (tablet e computer): nel menu si vede subito il posto di partenza della modalità scelta; a fine
// volo vale per il prossimo (che si prepara in anticipo)
function scegliModalita(m) {
  if (m === modalita || !MODALITA.includes(m) || modo === 'volo' || modo === 'pausa') return;
  modalita = m; scriviPref({ ...leggiPref(), modalita: m }); mostraModalita();
  if (modo === 'menu') {
    partita = nuovaPartita(semeOra, modalita);
    scena.reimposta(partita, semeMenu, cieloMenu());
    strumenti.prepara(partita);
    copiaPrima(); ridisegna = 2;
    apertura.menu(false); apertura.menu(true);   // la scena viva del menu riparte sulla partita nuova
  } else preparaProssima();
  aggiornaCarte();
}
for (const b of document.querySelectorAll('#modalita button')) b.addEventListener('click', () => scegliModalita(b.dataset.modalita));

let confronto = null;   // l'impronta che il replay deve ritrovare
// (6/12) la missione della campagna in volo (id di sim/missioni.js), o null per il volo veloce (FLY)
let corrente = null;
// (C, W11) la lezione della scuola di volo in corso (id di sim/scuola.js), o null; e quando scatta la prossima (secondi del gioco)
let scuolaCorrente = null, lezioneFinitaAl = -1;
function nuovoVolo(replay, missione = null, lezione = 0) {
  salvaInterrotto();
  if (montaggio) fermaMontaggio();
  killcam.azzera(); document.body.classList.remove('killcam'); kcK = 1; fermaCamMezzi();
  confronto = replay ? replay.impronta : null;
  // il primo volo usa lo scenario già in vista dal menu, i successivi passano al prossimo
  if (!replay && partita.passo > 0) semeOra = prossimoSeme();
  const sfida = !replay && !lezione && missione && MISSIONE[missione] && MISSIONE[missione].sopravvivenza ? sfidaProssima : '';
  sfidaProssima = ''; temaCielo = 'zeri';
  if (sfida) semeOra = semeDelGiorno(sfida, NS * NT);   // la sfida del giorno: il mondo è quello della data
  const seme = replay ? replay.seme : semeOra;
  // la missione e l'aereo: dal registro per il replay (i voli di prima non li scrivono: nessuna missione, il P-51D),
  // altrimenti quella chiesta e l'aereo scelto nell'hangar (carriera.js)
  scuolaCorrente = !replay && LEZIONE[lezione] ? lezione : null; lezioneFinitaAl = -1;
  corrente = replay || scuolaCorrente ? (replay && MISSIONE[replay.missione] ? replay.missione : null) : (MISSIONE[missione] ? missione : null);
  const aereo = replay ? (replay.aereo || 'p51') : aereoScelto(leggiCarriera());
  // i voli registrati prima delle modalità non la scrivono: erano tutti volo libero. Le missioni stanno nell'arena
  const mod = replay ? (replay.modalita ?? 'esplora') : corrente || scuolaCorrente ? 'dogfight' : modalita;
  // se il mondo di questo scenario è già pronto (vedi preparaProssima) si usa quello: niente fermo alla partenza. La
  // partita preparata è sempre un volo veloce col P-51D
  // (regole 35) le scelte dell'hangar: carico della famiglia del volo (attacco: volo libero e missioni d'attacco), nastro, pilota.
  // Il replay usa le sue (assenti = quelle di partenza)
  const attacco = corrente ? !!MISSIONE[corrente].attacco : mod === 'esplora';
  const armamento = replay ? { carico: replay.carico, nastro: replay.nastro, pilota: replay.pilota } : opzioniHangar(attacco, !corrente && mod === 'esplora');
  const aiutoVolo = replay ? replay.aiutoVolo : opz.aiuto;   // (109) il livello d'aiuto decide carburante e munizioni (sim/volo.js, allestisci)
  const giaPronta = prossima && !replay && !corrente && !scuolaCorrente && prossima.seme === seme && prossima.modalita === mod && prossima.aereo === aereo && prossima.passo === 0 &&
    prossima.carico === armamento.carico && prossima.nastro === armamento.nastro && prossima.pilota === armamento.pilota && (prossima.aiuto || 'medio') === (aiutoVolo || 'medio');
  const modificatore = replay ? replay.modificatore : (corrente && MISSIONE[corrente].sopravvivenza ? modProssimo : '');
  modProssimo = '';
  partita = giaPronta ? prossima : nuovaPartita(seme, mod, { missione: corrente, aereo, scuola: scuolaCorrente, modificatore, aiuto: aiutoVolo, ...armamento });
  if (sfida) partita.sfidaGiorno = sfida;   // fuori dall'impronta: serve solo alla carriera e al debriefing
  prossima = null;
  // (16/12) i compagni di squadriglia: nome e carriera ai gregari del volo (non nei replay né nella scuola); la radio li chiama per nome
  partita.squadra = !replay && !scuolaCorrente && partita.nGregari ? assegnaSquadra(partita.nGregari) : [];
  applicaLato(giapponese(partita.aereo));   // (regole 79) prima della radio: i nomi dei compagni dalla parte giusta
  {
    const ros = leggiCarriera().squadra;
    radio.nomi(partita.squadra.map(id => { const q = ros.find(x => x.id === id); return q ? { etichetta: nomeCompagno(q).replace(/ [A-Z]\. /, ' '), cognome: cognomeCompagno(q) } : null; }));
  }
  const semeMeteo = replay ? (replay.meteo ?? 1) : nuovoSemeMeteo();
  // (16/12, teatri) senza un cielo della missione parte quello del teatro (ora e foschia; il tempo resta quello del seme)
  const cieloVolo = provaMeteo((corrente && !scuolaCorrente ? MISSIONE[corrente].cielo : null) || (scuolaCorrente ? null : TEATRI[partita.terreno.teatro].cielo));
  partita.semeMeteo = semeMeteo; partita.cielo = cieloVolo;   // (16/12) la simulazione legge ora e sole dallo stesso cielo (sim/sole.js)
  scena.reimposta(partita, semeMeteo, cieloVolo);
  scena.cambiaAereo(aereo);   // di solito è già lui (scelto nell'hangar); un replay può chiederne un altro
  strumenti.prepara(partita);   // già pronta di solito (vedi preparaProssima); se no si cuoce ora, alla partenza
  radio.svuota(); strumenti.svuotaSegnali(); flottaVista = false; fuocoVisto = 0; baseVista = 0; incursioneVista = 0;
  copiaPrima();
  registro = replay || scuolaCorrente ? null : nuovoRegistro(semeOra);   // la scuola non si registra né si rivede
  radio.cielo(cieloVolo.ora != null && (cieloVolo.ora < 6.2 || cieloVolo.ora > 18.8), cieloVolo.livello >= 2);   // (16/12) il commento sul cielo
  { const e = $('riga-zeri')?.lastElementChild; if (e) e.textContent = giapponese(partita.aereo) ? 'YANKEES' : 'ZEROS'; }   // (51) l'etichetta del conto nemici
  applicaLato(giapponese(partita.aereo));   // (regole 66) nome e testo della missione dalla parte giusta
  radio.lato(giapponese(partita.aereo));   // (51) dalla parte del Giappone la radio ha altre voci e un altro nemico
  radio.nellaScuola(scuolaCorrente); scena.aiuto(LEZIONE[scuolaCorrente]?.aiuto || opz.aiuto);   // (C) solo l'istruttore parla; la lezione 5 vuole le linee del livello Facile
  if (registro) {
    registro.meteo = semeMeteo; registro.modalita = mod;
    // (6/12) scritti solo se servono: i voli veloci col P-51D restano registri come prima
    if (corrente) registro.missione = corrente;
    if (aereo !== 'p51') registro.aereo = aereo;
    if (modificatore) registro.modificatore = modificatore;
    if (aiutoVolo === 'facile' || aiutoVolo === 'difficile') registro.aiutoVolo = aiutoVolo;   // (109) solo se diverso da MEDIO
    Object.assign(registro, diverse(armamento, attacco));   // (35) solo le scelte dell'hangar diverse da quelle di partenza
  }
  $('riga-terra').hidden = !!partita.arena;   // nel Dogfight non ci sono bersagli a terra
  $('riga-zeri').hidden = !!scuolaCorrente;    // (C) nella scuola il conto degli Zero non serve
  // le righe della missione nell'HUD (bombardieri da prendere, B-17 da scortare); scritte in aggiornaHud
  const righe = partita.mis ? righeMissione(partita) : [];
  $('riga-m1').hidden = righe.length < 1; $('riga-m2').hidden = righe.length < 2;
  rivedendo = replay ? lettore(replay) : null; replaySorgente = replay || null;
  accumulo = 0;
  scena.caricaRottami();   // di solito già fatto nel menu; se no parte ora e i rottami arrivano tra poco
  mostra('volo');
}

function mostra(m) {
  // (6/12) la pausa durante l'epilogo (Esc, il pulsante, START, l'app che va in secondo piano) salta al debriefing
  if (epilogo && m === 'pausa') { chiudiEpilogo(); return; }
  modo = m; ridisegna = 2;
  const inVolo = m === 'volo';
  replayCam.mostra(inVolo && !!rivedendo);
  if (!inVolo && cineLancio.attiva()) cineLancio.ferma();
  if (!inVolo && killcam.attiva()) { killcam.ferma(); document.body.classList.remove('killcam'); }
  if (inVolo) { fpsConta = 0; fpsTempo = 0; fpsAttesa = 3; }   // la misura dei fotogrammi riparte dopo il via
  $('schermo').hidden = inVolo;
  // (2/12) fuori dal volo l'HUD non si vede: in pausa e a fine volo la camera è quella della vetrina (scena.vetrina) e
  // strumenti, radio e frecce finirebbero sotto il fascicolo e sopra i pulsanti
  $('hud').hidden = !inVolo;
  $('pulsanti').hidden = !(inVolo && telefono && !rivedendo);
  if (!inVolo) { lasciaIndietro(); aggiornaIndietro(); }   // in pausa e a fine volo si torna alla visuale scelta
  if (!inVolo) { $('stick').hidden = true; suoni.ferma(); if (document.pointerLockElement && document.exitPointerLock) document.exitPointerLock(); }
  document.body.classList.toggle('in-volo', inVolo);
  aggiornaMusica();
  $('riprendi').hidden = m !== 'pausa';
  $('foto-entra').hidden = m !== 'pausa';
  if (m !== 'pausa' && foto.attiva()) esciFoto();
  // in pausa al posto di EXIT (che lascia il gioco) c'è MAIN MENU: si torna al menu principale, dopo la conferma
  // (6/12) aperto dalla schermata Home EXIT non c'è mai: vedi «EXIT» più sotto
  $('al-menu').hidden = m !== 'pausa'; $('esci').hidden = m === 'pausa' || standalone;
  // la modalità si sceglie nel menu e a fine volo (vale per il prossimo); in pausa si riprende il volo che c'è
  $('campi').hidden = soloDogfight || m === 'pausa';
  // il menu (stile.css) cambia un poco tra menu, pausa e fine; in volo il foglio aperto si chiude
  document.body.dataset.modo = m;
  // (6/12) anche l'hangar a tutto schermo: in volo non resta niente del menu sopra
  if (inVolo) menu.chiudiTutto(); else aggiornaCarte();
  // il pulsante evidenziato è quello di Invio: in pausa RESUME, altrimenti FLY (o FLY AGAIN)
  $('vai').classList.toggle('primario', m !== 'pausa'); $('riprendi').classList.toggle('primario', m === 'pausa');
  if (m === 'pausa' || m === 'fine') preparaProssima();
  // dopo una missione FLY è il volo veloce, non la missione di nuovo (quella è RETRY nel debriefing)
  $('vai').textContent = m === 'pausa' ? 'RESTART' : m === 'fine' && !corrente ? 'FLY AGAIN' : 'FLY';
  // sotto RESTART il nome della missione, se si vola una missione (RESTART la ricomincia)
  menu.modalita(modalita);
  if (m === 'pausa' && corrente) $('vai').dataset.sotto = MISSIONE[corrente].nome;
  else if (m === 'pausa' && scuolaCorrente) $('vai').dataset.sotto = 'FLIGHT SCHOOL';
  $('vai').classList.toggle('lungo', m === 'fine' && !corrente);   // FLY AGAIN: la scritta grande non ci starebbe
  // la pausa mostra gli obiettivi della missione in corso (menu.pausaObiettivi)
  { const po = $('pausa-obiettivi'), h = m === 'pausa' ? menu.pausaObiettivi(partita) : ''; po.innerHTML = h; po.hidden = !h; }
  $('riprendi').classList.add('lungo');               // RESUME: a tutta grandezza toccava l'icona
  // in pausa si può rivedere anche il volo in corso (viene salvato quando si preme il pulsante)
  $('rivedi').hidden = !((salvato || (m === 'pausa' && registro && registro.passi > 0)) && m !== 'volo');
  misura();
  if (!inVolo) menu.entra();
  // (9/12) nel menu (non in pausa né a fine volo) dietro i pulsanti vola la scena viva (apertura.js, copione MENU)
  apertura.menu(m === 'menu');
  $('o-intro').closest('.riga-intro').hidden = m !== 'menu';   // WATCH INTRO solo dal menu principale
  // fuori dal volo: la versione nuova (vista durante il volo col mouse, o adesso) si carica subito
  if (!inVolo && !aggiornaSubito()) controllaVersione();
}

// ---- schermo intero: tasto F e casella in Impostazioni → Video. Sul telefono si chiede da solo quando si parte.
// L'iPhone non lo permette alle pagine: lì si spiega come aggiungere il gioco alla schermata Home. (5/12) Il pulsante in
// alto a destra non c'è più: col mouse che fa da cloche non si poteva premere in volo, e sull'iPhone non serviva
// (al suo posto c'è la nota della musica)
const radice = document.documentElement;
const chiedi = radice.requestFullscreen ? o => radice.requestFullscreen(o) : radice.webkitRequestFullscreen ? () => radice.webkitRequestFullscreen() : null;
const pieno = () => document.fullscreenElement || document.webkitFullscreenElement;
const esci = () => (document.exitFullscreen || document.webkitExitFullscreen)?.call(document);
// aperto dalla schermata Home (2/12: il gioco ha il suo manifesto): niente barre del browser, lo schermo intero non serve.
// Android apre l'app a tutto schermo (display-mode fullscreen), l'iPhone come app a sé (standalone)
const standalone = navigator.standalone || matchMedia('(display-mode: standalone)').matches || (telefono && matchMedia('(display-mode: fullscreen)').matches);
// iPhone: Safari non ha lo schermo intero per le pagine (solo per i video). Nel menu si spiega la strada che funziona:
// Condividi → Aggiungi alla schermata Home. Sull'iPad lo schermo intero c'è, il consiglio non serve
$('suhome').hidden = !(telefono && !chiedi && !standalone);
// ---- EXIT (6/12, Davide: «quando si esce dal gioco si viene portati nel vecchio aurora squadron»). Era un link a «../»,
// cioè /apps/aurora-squadron/: il gioco 2D, anche dentro il riquadro del sito. Ora porta al Portale, la lista delle app
// (/dashboard#/app); dal link pubblico (/p/<token>/…, chi entra senza account) alla pagina d'ingresso del sito, come diceva
// già la scheda dell'app. target _top (in index.html): nel riquadro del sito (#/app/aurora-pacifico) esce tutta la pagina,
// non il solo riquadro. Dalla schermata Home EXIT non si mostra: l'app si chiude dal telefono, e un indirizzo fuori dal
// gioco si aprirebbe in una pagina del browser dentro l'app (sull'iPhone, con i cookie a parte, sulla richiesta di accesso).
$('esci').href = location.pathname.startsWith('/p/') ? '/' : '/dashboard#/app';
if (standalone) $('esci').hidden = true;
// Android (Chrome, Samsung Internet...): il browser offre di installare il gioco, il pulsante INSTALL lo chiede
let invito = null;
window.addEventListener('beforeinstallprompt', e => {
  if (!telefono || standalone) return;
  e.preventDefault(); invito = e; $('installa').hidden = false;
});
$('installa').addEventListener('click', async () => {
  if (!invito) return;
  invito.prompt();
  try { await invito.userChoice; } catch { /* niente */ }
  invito = null; $('installa').hidden = true;
});
window.addEventListener('appinstalled', () => { invito = null; $('installa').hidden = true; });
function entra() {
  if (!chiedi) return false;
  Promise.resolve(chiedi({ navigationUI: 'hide' })).then(() => screen.orientation?.lock?.('landscape')).catch(() => {});
  return true;
}
function schermoIntero() {
  if (pieno()) { esci(); return; }
  if (!entra()) messaggio('SHARE → ADD TO HOME SCREEN', 4.5);
}
// anche nelle impostazioni (linguetta VIDEO), dove lo schermo intero c'è: la casella segue lo stato vero (il browser
// può rifiutare, e Esc o F lo cambiano da fuori)
const oIntero = $('o-intero');
$('riga-intero').hidden = !chiedi || standalone;
const seguiIntero = () => { oIntero.checked = !!pieno(); };
oIntero.addEventListener('change', () => { if (!!pieno() !== oIntero.checked) schermoIntero(); setTimeout(seguiIntero, 600); });
document.addEventListener('fullscreenchange', seguiIntero);
document.addEventListener('webkitfullscreenchange', seguiIntero);
seguiIntero();

// il via si accende quando sono arrivati tutti gli aerei, il proprio P-51D compreso (1/12: con la rete lenta i modelli
// arrivano uno alla volta, e prima il pilota vedeva le sagome in codice). Dopo ATTESA_AEREI_MS si accende comunque: i
// modelli che mancano restano quelli in codice e entrano in volo appena arrivano (vedi grafica/flotta.js), così il
// gioco non si blocca mai.
const ATTESA_AEREI_MS = 45000;
let pronto = false, mioPronto = false, flottaPronta = false, pianteArrivate = false, nuvoleArrivate = false;
function prontoAlVia() {
  if (pronto) return;
  pronto = true;
  $('vai').disabled = false;
  $('caricamento').hidden = true;
  posaVetrina();   // senza la barra il pulsante si abbassa: l'aereo con lui
}
let ultimaFlotta = null;
function mostraCaricamento() {
  const a = ultimaFlotta || { pronti: 0, quanti: 0 };
  // (6/12) anche le piante vere (palme, alberi, cespugli e rocce, vedi grafica/piante.js) e le nuvole vere
  // (grafica/nuvole.js) contano come un modello ciascuna
  const pronti = a.pronti + (mioPronto ? 1 : 0) + (pianteArrivate ? 1 : 0) + (nuvoleArrivate ? 1 : 0), quanti = a.quanti + 3;
  if (attesaVolo) {   // FLY premuto prima dell'arrivo degli aerei: la barra segue i loro byte
    const q = Math.round(quotaDi(attesaVolo) * 100);
    $('caricamento-riempi').style.width = `${q}%`; $('caricamento-testo').textContent = `Loading aircraft: ${q}%`;
  } else {
    $('caricamento-riempi').style.width = `${Math.round(pronti / quanti * 100)}%`;
    $('caricamento-testo').textContent = `Loading models: ${pronti} of ${quanti}`;
  }
  // (9/12) la riga dell'apertura: i byte arrivati degli aerei e delle navi del trailer (quattro quinti), poi il proprio
  // aereo, le piante, le nuvole e la musica del trailer (un ventesimo ciascuno). Il testo dice cosa sta arrivando
  const ap = ultimaApertura || { quota: 0, pronti: 0, quanti: 1 };
  const altri = (mioPronto ? 1 : 0) + (pianteArrivate ? 1 : 0) + (nuvoleArrivate ? 1 : 0) + (apertura.musicaArrivata() ? 1 : 0);
  apertura.progresso(0.8 * ap.quota + 0.05 * altri,
    ap.pronti < ap.quanti ? `LOADING AIRCRAFT AND SHIPS · ${ap.pronti} OF ${ap.quanti}` : altri < 4 ? 'LOADING THE ISLANDS' : 'READY');
  if (mioPronto && nuvoleArrivate) { flottaPuoPartire(); if (saltoChiesto || !conTrailerVoluto) prontoAlVia(); }
}
// (16/12, caricamento) il via non aspetta più tutti gli aerei della flotta (7 MB): bastano il proprio aereo, le piante e le
// nuvole. Gli altri arrivano mentre si guarda il menu; chi preme FLY prima del loro arrivo vede la barra (vedi conAerei)
const conTrailerVoluto = introVoluta();
let saltoChiesto = false, attesaVolo = null;
// i modelli che servono subito per partire: quelli di ogni missione e l'aereo scelto (gregari dello stesso aereo; l'A6M è lo Zero)
const daAspettare = () => [...ESSENZIALI, ({ a6m: 'zero' })[aereoScelto(leggiCarriera())] || aereoScelto(leggiCarriera())];
function conAerei(f) {
  const nomi = daAspettare();
  anticipa(nomi);
  if (sonoPronti(nomi)) { f(); return; }
  $('vai').disabled = true; $('caricamento').hidden = false; attesaVolo = nomi; mostraCaricamento();
  const riparti = () => { attesaVolo = null; $('caricamento').hidden = true; $('vai').disabled = false; f(); };
  Promise.race([modelliPronti(nomi), new Promise(r => setTimeout(r, ATTESA_AEREI_MS))]).then(riparti);
}
let ultimaApertura = null;
seguiFlotta(s => {
  ultimaApertura = s.apertura;
  ultimaFlotta = s.aerei;
  flottaPronta = s.aerei.pronti >= s.aerei.quanti;
  mostraCaricamento();
});
scena.aereoPronto.then(() => { mioPronto = true; mostraCaricamento(); });
// piantePronte e nuvolePronte si compiono anche se il file non arriva (restano le forme in codice): il via non resta mai spento
scena.piantePronte.then(() => { pianteArrivate = true; mostraCaricamento(); });
scena.nuvolePronte.then(() => { nuvoleArrivate = true; mostraCaricamento(); });
Promise.race([Promise.all([scena.aereoPronto, scena.nuvolePronte]), new Promise(r => setTimeout(r, ATTESA_AEREI_MS))]).then(() => { flottaPuoPartire(); if (!conTrailerVoluto) prontoAlVia(); });
apertura.quandoSalta(() => { saltoChiesto = true; Promise.all([scena.aereoPronto, scena.nuvolePronte]).then(() => { prontoAlVia(); apertura.pronto(false); }); });
// (9/12) l'apertura passa al trailer quando ci sono anche le navi e la musica del trailer; se dopo ATTESA_AEREI_MS
// mancano ancora, si va dritti al menu (il trailer coi modelli in codice non sarebbe il trailer)
const musicaTrailer = new Promise(r => { const f = () => (apertura.musicaArrivata() ? r() : setTimeout(f, 100)); f(); });
const tuttoPerTrailer = Promise.all([aereiPronti(), modelliPronti(NAVI_APERTURA), scena.aereoPronto, scena.piantePronte, scena.nuvolePronte, musicaTrailer]);
tuttoPerTrailer.then(mostraCaricamento);
Promise.race([tuttoPerTrailer.then(() => true), new Promise(r => setTimeout(() => r(false), ATTESA_AEREI_MS))])
  .then(trailer => { prontoAlVia(); apertura.pronto(trailer); });

// il via: FLY (volo veloce nella modalità scelta) o, in pausa, RESTART (lo stesso volo da capo, missione compresa)
function vai(missione = modo === 'pausa' ? corrente : null) {
  if (!pronto) return;   // anche Invio passa di qui: prima degli aerei non si parte
  if (!sonoPronti(daAspettare())) { conAerei(() => vai(missione)); return; }
  if (modo === 'pausa' && scuolaCorrente) { vaiScuola(scuolaCorrente); return; }   // RESTART dentro una lezione: la stessa lezione
  suoni.avvia();
  if (telefono && !pieno() && !standalone) entra();
  $('esito').hidden = true;
  nuovoVolo(null, missione);
  if (!telefono) prendiCloche();   // mouse e touchpad: il puntatore resta nel gioco da subito (anche senza sparare)
}
// (6/12) una missione della campagna (dal briefing o dal debriefing): stesso via, sempre nell'arena
// (16/12) sfidaProssima: la sfida del giorno della SOPRAVVIVENZA: il mondo viene dalla data (UTC), uguale per tutti
let sfidaProssima = '', modProssimo = '';
function vaiMissione(id, sfida = false, mod = '') {
  if (!MISSIONE[id]) return;
  sfidaProssima = sfida && MISSIONE[id].sopravvivenza ? giornoSfida() : '';
  modProssimo = MISSIONE[id].sopravvivenza ? (sfidaProssima ? modDelGiorno(sfidaProssima) : MODI_SFIDA.includes(mod) ? mod : '') : '';   // (regole 107)
  if (pronto && vuoleFilmato(id)) { avviaFilmato(MISSIONE[id].operazione, () => vai(id)); return; }
  vai(id);
}
// (C, W11) una lezione della scuola di volo (dal foglio EARN YOUR WINGS del menu, o la lezione dopo quando una è finita)
function vaiScuola(id) {
  if (!pronto || !LEZIONE[id]) return;
  if (!sonoPronti(daAspettare())) { conAerei(() => vaiScuola(id)); return; }
  segnaVista();
  suoni.avvia();
  if (telefono && !pieno() && !standalone) entra();
  $('esito').hidden = true;
  menu.chiudiTutto();
  nuovoVolo(null, null, id);
  if (!telefono) prendiCloche();
}
$('vai').addEventListener('click', () => vai());
function riprendi() { suoni.avvia(); mostra('volo'); if (!telefono) prendiCloche(); }
$('riprendi').addEventListener('click', riprendi);
// (4/12 sera, Davide: «prevedi anche che durante il gioco si possa tornare al menu») dalla pausa, MAIN MENU e la sua
// conferma (il foglio «lascia», menu.js). Il volo si salva per REPLAY e va nel libretto come con EXIT; poi il menu
// principale col prossimo scenario in vista, come all'apertura del gioco: lì si può anche cambiare modalità
// (C, W11) una lezione è finita: dopo il saluto dell'istruttore parte la lezione dopo; finita l'ultima si torna al menu
// col foglio della scuola (le ali). Nessuna schermata di fine, nessun punto: la scuola non tocca la carriera
function seguiLezione() {
  const dopo = lezioneDopo(scuolaCorrente);
  lezioneFinitaAl = -1;
  if (dopo) { vaiScuola(dopo.id); return; }
  mostra('pausa'); tornaAlMenu(); menu.apri('scuola');
}
// (16/12 sera, Davide: segnali chiarissimi, 3D, da rosso a verde) i segni della sessione di volo: il titolo e i tasti nell'HTML, le
// frecce e gli anelli 3D in scena (scuola-segni.js). Quando un passo finisce, per mezzo secondo il passo di prima resta in
// verde (il «fatto!»), poi arriva il nuovo.
const TASTO_FRASE = { boost: 'HOLD {boost}', brake: 'HOLD {brake}', evade: 'PRESS {evade}', fire: 'HOLD {fire}', gear: 'PRESS {gear}', order: 'PRESS {order}', bomb: 'PRESS {bomb}' };
const STICK_FRASE = { sx: 'LEFT', dx: 'RIGHT', su: 'PULL BACK', giu: 'PUSH FORWARD' };
let segnoPrima = null, segnoLampoFino = -1, segnoHtml = '', segnoChiuso = false;
function aggiornaSegni(p) {
  const el = $('scuola-segno');
  let g = p && p.scuola ? segniScuola(p) : null;
  // (17/12) fuori dalla scuola i segni 3D ci sono solo per gli ordini ai gregari (niente HTML: titolo e tasti restano nascosti)
  if (!g && p && !p.scuola && p.gregariVivi) { const o = segniOrdini(p); if (o) { if (!el.hidden) el.hidden = true; segnoPrima = null; segnoChiuso = false; segnoLampoFino = -1; scena.segniScuola(o, false); return; } }
  if (!g) { if (!el.hidden) el.hidden = true; scena.segniScuola(null); segnoPrima = null; segnoChiuso = false; segnoLampoFino = -1; return; }
  if (segnoChiuso) return;
  const finito = p.finitoAl >= 0;
  if (segnoPrima && (g.n !== segnoPrima.n || finito) && segnoLampoFino < 0) segnoLampoFino = tempo + 0.7;
  let lampo = false;
  if (segnoLampoFino >= 0) {
    if (tempo < segnoLampoFino && segnoPrima) { g = segnoPrima; lampo = true; }
    else { segnoLampoFino = -1; if (finito) { segnoChiuso = true; el.hidden = true; scena.segniScuola(null); return; } }
  }
  if (!lampo) segnoPrima = g;
  const dispositivo = comandi.stato.dispositivo;
  const tasti = g.segni.filter(x => x.t === 'tasto'), direz = g.segni.filter(x => x.t in STICK_FRASE);
  // i chip: i tasti da premere, e per le virate come si usa lo stick; il testo cambia solo se cambia il passo o il dispositivo
  const chip = [...direz.map(x => ({ testo: `${frase('{stick}', dispositivo, telefono).toUpperCase()}: ${STICK_FRASE[x.t]}`, ok: x.ok })),
    ...tasti.map(x => ({ testo: frase(TASTO_FRASE[x.k], dispositivo, telefono).toUpperCase(), ok: x.ok }))];
  const html = `${g.n}|${dispositivo}|${chip.map(c => c.testo).join('|')}`;
  if (html !== segnoHtml) {
    segnoHtml = html;
    el.querySelector('.ss-n').textContent = `STEP ${g.n} OF ${g.di}`;
    el.querySelector('.ss-titolo').textContent = g.titolo;
    el.querySelector('.ss-tasti').innerHTML = chip.map(c => `<span>${c.testo}</span>`).join('');
  }
  const spans = el.querySelectorAll('.ss-tasti span');
  chip.forEach((c, i) => spans[i] && spans[i].classList.toggle('ok', lampo || c.ok));
  const ok = lampo || (g.segni.length > 0 && g.segni.every(x => x.ok)) || (g.segni.some(x => x.t in STICK_FRASE && x.ok));
  el.classList.toggle('ok', ok);
  el.querySelector('.ss-barra i').style.width = `${Math.round((lampo ? 1 : g.prog) * 100)}%`;
  el.hidden = false;
  scena.segniScuola(g, lampo);
}
// dopo il trailer, a chi non l'ha mai vista (e a chi rifà il primo avvio con NEW PILOT): la proposta EARN YOUR WINGS
function proponiScuola() {
  if (provaSnella() || modo !== 'menu' || scuolaVista() || !(inProva() || leggiCarriera().voli === 0)) return;
  segnaVista();
  menu.apri('scuola', { offerta: true });
}
function tornaAlMenu() {
  if (modo !== 'pausa') return;
  menu.chiudiTutto();
  salvaInterrotto();
  rivedendo = null; confronto = null; corrente = null; scuolaCorrente = null; lezioneFinitaAl = -1;
  radio.nellaScuola(false); scena.aiuto(opz.aiuto);
  semeOra = prossimoSeme();
  // il mondo del prossimo scenario di solito è già pronto (preparaProssima, all'entrata in pausa)
  partita = prossima && prossima.seme === semeOra && prossima.modalita === modalita && prossima.passo === 0 ? prossima : nuovaPartita(semeOra, modalita);
  prossima = null;
  scena.reimposta(partita, semeMenu, cieloMenu());
  strumenti.prepara(partita);
  radio.svuota(); strumenti.svuotaSegnali();
  copiaPrima();
  $('esito').hidden = true;
  mostra('menu');
}
$('lascia-si').addEventListener('click', tornaAlMenu);
$('rivedi').addEventListener('click', () => { salvaInterrotto(); if (!salvato) return; suoni.avvia(); $('esito').hidden = true; nuovoVolo(salvato); });
// ---- (16/12) il montaggio dei «momenti migliori»: dal debriefing si rigioca il volo registrato saltando a ogni uccisione,
// affondamento e passaggio ravvicinato (annotati nel registro: segnaMomento), tre secondi prima e due dopo, sempre con la
// camera CINEMA. Fra un momento e l'altro la simulazione corre da sola (stessi passi, senza disegnare) sotto un taglio nero.
// Si può passare al prossimo (NEXT) o chiudere (END). A fine montaggio: la schermata di fine del replay.
const clip = creaClip({ canvas: $('mondo') });
let montaggio = null;   // { seg: [{ da, a, tipo }], i, fase: 'salta' | 'gioca', registra }
const PESO_MOMENTO = { 3: 4, 2: 3, 1: 2, 4: 1 };
function segmentiMomenti(mom, max = 8) {
  const scelti = [...(mom || [])].sort((x, y) => PESO_MOMENTO[y[1]] - PESO_MOMENTO[x[1]] || x[0] - y[0]).slice(0, max).sort((x, y) => x[0] - y[0]);
  const seg = [];
  for (const [p, t] of scelti) {
    const da = Math.max(0, p - 180), a = p + 120, u = seg[seg.length - 1];
    if (u && da <= u.a + 60) { u.a = a; if (PESO_MOMENTO[t] > PESO_MOMENTO[u.tipo]) u.tipo = t; } else seg.push({ da, a, tipo: t });
  }
  return seg;
}
const extraMontaggio = vedi => { for (const s of ['#rp-momento', '[data-prossimo]', '[data-finemontaggio]']) $('replay-barra').querySelector(s).hidden = !vedi; };
function scriviMomento() {
  const m = montaggio; $('rp-momento').textContent = `${m.registra ? '● REC ' : ''}${m.i + 1}/${m.seg.length} · ${NOME_MOMENTO[m.seg[m.i].tipo]}`;
  if (m.cg && m.fase === 'gioca') cg.voce(rigaVoce(m.seg[m.i].tipo, m.cg.n++, giapponese(aereoScelto(leggiCarriera()))));   // (cinegiornale) la voce fuori campo
}
function avviaMontaggio(reg, registra = false, max = 8) {
  // (16/12) `reg.segmenti` [[da, a, tipo]…] stabilisce i tagli a mano (solo il trailer di gameplay, strumenti/filma-scena.mjs)
  const seg = reg && reg.segmenti ? reg.segmenti.map(([da, a, tipo]) => ({ da, a, tipo: tipo || 1 })) : segmentiMomenti(reg && reg.momenti, max);
  if (!seg.length) return false;
  nuovoVolo(reg);
  montaggio = { seg, i: 0, fase: 'salta', registra: registra && clip.avvia() };
  clip.pausa();   // si registra solo dentro i momenti
  replayCam.imposta('cinema'); extraMontaggio(true); scriviMomento();
  document.body.classList.add('taglio');
  return true;
}
function fermaMontaggio() {
  clip.annulla();
  montaggio = null; document.body.classList.remove('taglio'); extraMontaggio(false); replayCam.imposta('segui');
}
function finisciMontaggio() {
  if (!montaggio) return;
  if (montaggio.cg) { const avanti = montaggio.cg.avanti; fermaMontaggio(); rivedendo = null; confronto = null; cg.nascondiVoce(); avanti(); return; }
  const registrata = montaggio.registra ? clip.ferma() : null;
  fermaMontaggio(); rivedendo = null; confronto = null;
  mostraFine(registrata ? 'Best moments finished. Saving the clip…' : 'Best moments finished.', null, null, true);
  if (registrata) registrata.then(async f => {
    if (!f) { $('esito').textContent = 'The clip could not be saved.'; return; }
    const r = await clip.consegna(f);
    $('esito').textContent = r === 'annullato' ? 'Best moments finished.' : `Best moments finished. Clip ${r === 'condiviso' ? 'shared' : `saved: ${f.name}`}.`;
  });
}
// il salto: la simulazione corre fino all'inizio del momento (fino a 150 passi per fotogramma); true = questo fotogramma è del salto
function montaggioSalta() {
  const m = montaggio;
  if (m.fase !== 'salta') return false;
  const da = m.seg[m.i].da;
  for (let n = 0; n < 150 && partita.passo < da; n++) {
    const c = rivedendo();
    if (!c) { finisciMontaggio(); return true; }
    passo(partita, c); partita.eventi.length = 0; passiEventi.length = 0;
  }
  if (partita.passo >= da) { m.fase = 'gioca'; accumulo = 0; document.body.classList.remove('taglio'); scriviMomento(); if (m.registra) clip.riprendi(); }
  return true;
}
// dopo i passi di un fotogramma: finito il momento si passa al prossimo (o si chiude)
function controllaMontaggio() {
  const m = montaggio; if (!m || m.fase !== 'gioca' || partita.passo < m.seg[m.i].a) return;
  if (++m.i >= m.seg.length) { finisciMontaggio(); return; }
  m.fase = 'salta'; document.body.classList.add('taglio'); clip.pausa(); if (m.cg) cg.nascondiVoce();
}
$('replay-barra').querySelector('[data-prossimo]').addEventListener('click', () => {
  const m = montaggio; if (!m) return;
  if (++m.i >= m.seg.length) { finisciMontaggio(); return; }
  m.fase = 'salta'; document.body.classList.add('taglio'); clip.pausa();
});
$('replay-barra').querySelector('[data-finemontaggio]').addEventListener('click', finisciMontaggio);
document.addEventListener('click', e => {
  if (!e.target.closest?.('#d-momenti') || !salvato) return;
  if (!(salvato.momenti || []).length) { const n = $('d-tieni-esito'); if (n) n.textContent = 'No highlights in this flight.'; return; }
  menu.chiudiTutto(); suoni.avvia(); $('esito').hidden = true; avviaMontaggio(salvato);
});
// i momenti migliori di più voli uno dopo l'altro (max `max` per volo): per il trailer di gameplay (strumenti/filma-trailer.mjs)
function catenaMomenti(regs, max, alFine) {
  let i = 0;
  const avanti = () => {
    while (i < regs.length) { const r = regs[i++]; if (avviaMontaggio(r, false, max)) { montaggio.cg = { avanti, n: i }; return; } }
    if (alFine) alFine();
  };
  avanti();
}
// la clip video del montaggio (SAVE CLIP nel debriefing e nel libretto)
function montaClip(reg) {
  if (!reg || !(reg.momenti || []).length) return 'No highlights in this flight.';
  if (!clipPossibile($('mondo'))) return 'Video clips are not supported by this browser.';
  menu.chiudiTutto(); suoni.avvia(); $('esito').hidden = true;
  return avviaMontaggio(reg, true) ? '' : 'The clip could not be started.';
}
document.addEventListener('click', e => {
  if (!e.target.closest?.('#d-clip') || !salvato) return;
  const n = $('d-tieni-esito'), m = montaClip(salvato); if (m && n) n.textContent = m;
});
document.addEventListener('pacifico:momenti', e => {
  const x = preferiti.elenco().find(q => q.id === e.detail.id); if (!x || preferiti.vecchio(x) || !(x.reg.momenti || []).length) return;
  menu.chiudiTutto(); suoni.avvia(); $('esito').hidden = true; avviaMontaggio(x.reg);
});
document.addEventListener('pacifico:clip', e => {
  const x = preferiti.elenco().find(q => q.id === e.detail.id); if (!x || preferiti.vecchio(x)) return;
  montaClip(x.reg);
});
// (16/12) i consigli del primo volo (consigli.js)
const consigli = creaConsigli({ el: $('consiglio'), giap: () => giapponese(aereoScelto(leggiCarriera())), dispositivo: () => comandi.stato.dispositivo, voli: () => leggiCarriera().voli | 0,
  visti: () => leggiPref().consigliVisti || [], ricorda: id => { const p = leggiPref(); scriviPref({ ...p, consigliVisti: [...new Set([...(p.consigliVisti || []), id])] }); } });
// ---- (16/12) il cinegiornale di fine operazione (cinegiornale.js): schede di titolo e, per ogni missione ricordata, il suo montaggio
const cg = creaCinegiornale({ radice: $('cinegiornale') });
function vuoleCinegiornale(s) {
  const m = MISSIONE[corrente], scelta = leggiPref().filmati || 'prima';
  if (!m || m.sopravvivenza || s.esito <= 0 || scelta === 'no' || cg.attivo() || matchMedia('(prefers-reduced-motion: reduce)').matches) return false;
  const ms = missioniDi(m.operazione); if (!ms.length || ms[ms.length - 1].id !== corrente || !voliOperazione(m.operazione).length) return false;
  return scelta === 'sempre' || !(leggiPref().cgVisti || []).includes(m.operazione);
}
function avviaCinegiornale(op, fine) {
  const lista = voliOperazione(op), cap = CAPITOLI.find(c => c.id === op);
  const p = leggiPref(); scriviPref({ ...p, cgVisti: [...new Set([...(p.cgVisti || []), op])] });
  menu.chiudiTutto(); suoni.avvia(); $('esito').hidden = true;
  const giap = giapponese(aereoScelto(leggiCarriera()));   // (regole 86) il cinegiornale della Marina imperiale
  const zeri = lista.reduce((n, v) => n + ((v.reg.risultato && v.reg.risultato.abbattuti) | 0), 0);
  cg.avvia(() => { if (montaggio) fermaMontaggio(); rivedendo = null; confronto = null; fine(); });
  const prossimo = i => {
    if (i >= lista.length) { cg.titolo(`Operation ${cg.ROMANI[op]} complete`, zeri ? `${zeri} ${giap ? 'Yankees' : 'Zeros'} downed` : 'The sea lanes hold', giap && op === 10 ? 'The Combined Fleet holds the Pacific' : 'The Pacific war goes on', 3800, () => cg.chiudi()); return; }
    const v = lista[i];
    cg.titolo(`Mission ${i + 1} of ${lista.length}`, v.nome, '', 1800, () => {
      if (!avviaMontaggio(v.reg, false, 3)) { prossimo(i + 1); return; }
      montaggio.cg = { avanti: () => prossimo(i + 1), n: i };
    });
  };
  cg.titolo(giap ? 'Imperial Navy News presents' : 'Aurora News presents', `Operation ${cg.ROMANI[op]}`, cap ? cap.nome : '', 3400, () => prossimo(0));
}
// (16/12) «WATCH REPLAY» nel debriefing: rigioca il volo dai comandi registrati (il determinismo lo rifà identico), con le kill cam
document.addEventListener('click', e => {
  if (!e.target.closest?.('#d-replay') || !salvato) return;
  menu.chiudiTutto(); suoni.avvia(); $('esito').hidden = true; nuovoVolo(salvato);
});
$('pausa').addEventListener('click', () => { if (modo === 'volo') mostra('pausa'); });
// Esc col puntatore bloccato lo libera senza far arrivare il tasto alla pagina: vale come pausa. Se invece il blocco
// salta perché si cambia scheda o finestra: col mouse si resta in volo fermi (CLICK TO FLY); gamepad, tastiera senza
// blocco e replay vanno in pausa
let liberatoAl = -1;   // quando il puntatore è stato liberato: quell'Esc non deve anche togliere la pausa
document.addEventListener('pointerlockchange', () => {
  if (document.pointerLockElement) { rifiuti = 0; return; }
  if (modo !== 'volo') return;
  liberatoAl = performance.now();
  if (rivedendo) return;   // (16/12) il replay libera il mouse da sé (replay-cam.js): niente pausa
  if ((document.hidden || !document.hasFocus()) && conClic()) return;
  mostra('pausa');
});
window.addEventListener('keydown', e => {
  // (6/12) nell'epilogo Invio, Spazio, Esc e P vanno al debriefing (dopo il primo mezzo secondo: Spazio tenuto per sparare no)
  if (epilogo && ['Enter', 'NumpadEnter', 'Space', 'Escape', 'KeyP'].includes(e.code)) {
    e.preventDefault();
    if (!e.repeat && oraEp() - epilogo.da >= EPILOGO.saltaDopo) chiudiEpilogo();
    return;
  }
  if ((e.code === 'Escape' || e.code === 'KeyP') && modo === 'volo') mostra('pausa');
  // Esc dalla pausa torna in volo, ma senza blocco (Esc non vale come clic): si arriva all'attesa del clic
  else if (e.code === 'Escape' && modo === 'pausa' && performance.now() - liberatoAl > 400) mostra('volo');
  // Invio: in pausa riprende il volo, nel menu e alla fine parte. Su un pulsante col fuoco (RESTART, REPLAY...) decide
  // il pulsante stesso: Invio lo preme già da solo
  else if (e.code === 'Enter' && modo === 'pausa' && !e.target.closest?.('button, select, a, input, [role=button]')) riprendi();
  else if (e.code === 'Enter' && (modo === 'menu' || modo === 'fine') && !e.target.closest?.('button, select, a, input, [role=button]')) vai();
  else if (e.code === 'Enter' && attesa) prendiCloche();
  // V la prossima visuale, C quella prima (Shift è BOOST: Shift+V cambiava visuale col turbo acceso)
  else if ((e.code === 'KeyV' || e.code === 'KeyC') && !e.repeat) cambiaVisuale(e.code === 'KeyV' ? 1 : -1);
  else if (e.code === 'KeyF' && !e.repeat) schermoIntero();
  // N: la carta tattica (la minimappa ingrandita, con il vento)
  else if (e.code === 'KeyN' && !e.repeat && modo === 'volo' && !e.ctrlKey && !e.metaKey && !e.altKey) commutaCartaTattica();
  // M: musica accesa o spenta, in volo e nei menu. Su un elenco a discesa M sceglierebbe la voce che comincia con M
  // (Medium della qualità, che ricarica il gioco): lì il tasto fa solo la musica
  else if (e.code === 'KeyM' && !e.repeat && !e.ctrlKey && !e.metaKey && !e.altKey) { if (e.target.closest?.('select')) e.preventDefault(); cambiaMusica(); }
  else if (e.code === 'KeyB' && modo === 'volo') indietro.tasto = true;   // guardare dietro, finché è premuto
});
// ---- versione nuova (3/12, Davide: «non hai fatto alcuna modifica»). Il gioco messo nella schermata Home dell'iPhone resta
// aperto in memoria per giorni e al ritorno riparte com'era, col codice vecchio. Perciò, quando si torna alla pagina, si
// chiede al server la pagina del gioco (mai dalla cache): se punta a un altro file di codice, nel menu si ricarica da sé;
// in pausa o a fine volo compare il pulsante NEW VERSION (ricaricare farebbe perdere il volo in corso).
// (16/12) dalla seconda visita i file del gioco (assets/, con l'impronta nel nome) arrivano dalla memoria del browser: sw.js lo scrive la
// compilazione (strumenti/plugin-sw.mjs). Parte a pagina caricata, per non rubare banda ai modelli. `?sw=0` non lo registra (prove)
if ('serviceWorker' in navigator && !import.meta.env.DEV && !/[?&]sw=0\b/.test(location.search))
  window.addEventListener('load', () => navigator.serviceWorker.register('./sw.js').catch(() => {}), { once: true });
$('versione').textContent = typeof __VERSIONE__ !== 'undefined' ? __VERSIONE__ : 'dev';
let ultimoControllo = 0, versioneNuova = null;
async function controllaVersione() {
  const adesso = Date.now();
  if (adesso - ultimoControllo < 30000 || !navigator.onLine) return;
  ultimoControllo = adesso;
  const qui = [...document.scripts].map(s => s.getAttribute('src') || '').find(s => /assets\/index-[\w-]+\.js$/.test(s));
  if (!qui) return;   // in sviluppo (vite) il codice non ha il nome con l'impronta: niente da confrontare
  try {
    const r = await fetch(location.href.split('#')[0], { cache: 'no-store', credentials: 'same-origin' });
    if (!r.ok) return;
    const m = (await r.text()).match(/<script[^>]*\ssrc="([^"]*assets\/index-[\w-]+\.js)"/);
    if (!m || m[1] === qui) return;   // la pagina è un'altra (l'accesso è scaduto) o il codice è lo stesso
    versioneNuova = m[1];
    if (!aggiornaSubito()) $('aggiorna').hidden = false;
  } catch { /* senza rete non si controlla */ }
}
// (5/12) Davide: «alettoni e timone non si muovono» e «ancora molto pixelato», con le correzioni già pubblicate. Il
// controllo del 3/12 ricaricava solo nel menu: tornando al gioco da un'altra app il volo è in PAUSA (visibilitychange,
// qui sotto), quindi si vedeva solo il pulsante NEW VERSION, facile da non notare. E il segno «già ricaricato per questa
// versione» si scriveva anche senza ricaricare: dopo, nemmeno nel menu si ricaricava più. Si continuava a volare col
// codice vecchio. Ora fuori dal volo (menu, pausa, fine) si ricarica da sé; in pausa prima si tiene il volo interrotto
// (libretto e replay, come per MAIN MENU). Il segno si scrive solo quando si ricarica davvero: una volta per versione,
// così se il server desse ancora la pagina vecchia non si gira a vuoto (resta il pulsante).
function aggiornaSubito() {
  if (!versioneNuova || modo === 'volo') return false;
  let fatto = false;
  try { fatto = sessionStorage.getItem('pacifico-aggiornato') === versioneNuova; } catch { /* niente */ }
  if (fatto) return false;
  try { sessionStorage.setItem('pacifico-aggiornato', versioneNuova); } catch { /* niente */ }
  if (modo === 'pausa') salvaInterrotto();
  location.reload();
  return true;
}
// e si guarda anche ogni minuto fuori dal volo (il gioco lasciato aperto sul menu mentre esce una versione nuova)
setInterval(() => { if (!document.hidden && modo !== 'volo') controllaVersione(); }, 60000);
$('aggiorna').addEventListener('click', () => location.reload());
window.addEventListener('pageshow', e => { if (e.persisted) controllaVersione(); });
document.addEventListener('visibilitychange', () => {
  if (!document.hidden) { ridisegna = 2; controllaVersione(); if (modo !== 'volo') aggiornaMusica(); return; }
  if (modo !== 'volo') { aggiornaMusica(); return; }   // menu, pausa e fine: la musica tace finché non si torna
  // col mouse il volo si ferma da solo (il blocco salta) e al ritorno aspetta il clic; telefono, gamepad e replay: pausa
  if (!conClic()) { mostra('pausa'); return; }
  suoni.ferma(); suoni.musica(volumeMusica(), 0.35, 'volo');
});
// la finestra perde il fuoco (un'altra finestra davanti) senza un blocco del puntatore che salti: gamepad e tastiera
// vanno in pausa come per pointerlockchange. Il telefono resta com'è (decide visibilitychange), il replay continua
window.addEventListener('blur', () => { if (modo === 'volo' && !telefono && !rivedendo && !conClic()) mostra('pausa'); });

// ---- fine del volo (tutti i bersagli presi, o replay finito) ----
// (6/12) Davide: «quando completi la missione non la interrompi brutalmente ma presenti breve recap, statistiche, trofei
// etc, transizione in maniera dolce per l'utente». Prima il volo si fermava di colpo sul menu. Ora il volo vero finisce in
// due tempi: al passo della fine si fanno i conti (chiudiVolo: impronta, registro, carriera, come prima e allo stesso
// passo, così replay e punti non cambiano); poi l'epilogo, qualche secondo di volo al rallentatore senza comandi, l'HUD
// che si spegne, le bande del cinema e il timbro MISSION COMPLETE con le stelle; poi il buio e il debriefing animato.
// Un tocco, un clic, Invio, Esc o la pausa saltano l'epilogo. Il replay finisce come prima (il confronto dell'impronta)
function fineVolo() {
  if (montaggio) fermaMontaggio();
  if (rivedendo) {
    const imp = improntaStato(partita);
    const testo = confronto === imp
      ? `Replay matches the original flight exactly (check ${imp}).`
      : `Replay ended in a different state: ${imp} instead of ${confronto}. Please tell Claude.`;
    console.info('[pacifico] replay', { atteso: confronto, ottenuto: imp, passi: partita.passo });
    rivedendo = null;
    mostraFine(testo, null, null, true);
    return;
  }
  const { testo, rapporto, fine } = chiudiVolo();
  avviaEpilogo(testo, rapporto, fine);
}
// i conti del volo vero, al passo in cui finisce: torna la riga dell'esito, il rapporto della carriera e i numeri del volo
// fermati a quel passo (l'epilogo fa ancora qualche passo, i numeri del debriefing no)
function chiudiVolo() {
  const s = partita;
  registro.impronta = improntaStato(s);
  registro.risultato = { passi: s.passo, abbattuti: s.abbattuti, terra: s.distruttiTerra, contraerea: s.distruttaContraerea, schianti: s.schianti, abbattutoVolte: s.abbattutoVolte };
  salva(registro); salvato = registro;
  if (s.mis && s.esito > 0 && !s.mis.def.sopravvivenza && MISSIONE[corrente]) ricordaVolo(MISSIONE[corrente].operazione, corrente, s.mis.def.nome, registro);   // (16/12) per il cinegiornale
  // (6/12) nella carriera: punti, stelle, trofei, aerei sbloccati (carriera.js); il rapporto va al debriefing
  const rapporto = menu.registraVolo(s);
  const fine = { passi: s.finitoAl >= 0 ? s.finitoAl : s.passo, abbattuti: s.abbattuti + (s.abbattutiBattaglia | 0), spari: s.spari, centrati: s.centrati, abbattutoVolte: s.abbattutoVolte, schianti: s.schianti };
  const t = formatoTempo(fine.passi);
  const perdite = tx(`Shot down ${s.abbattutoVolte} times, crashed ${s.schianti}.`);
  let testo = s.mis && s.mis.def.sopravvivenza
    ? `${tx(`Survival over: ${s.mis.completate} wave${s.mis.completate === 1 ? '' : 's'} cleared, ${punteggioSurv(s)} points, in ${t}.`)} ${perdite}${rapporto?.surv?.record ? ` ${tx('New record!')}` : ''}`
    : s.mis
    ? `${tx(`${s.esito > 0 ? 'Mission complete' : 'Mission failed'}: ${s.mis.def.nome} in ${t}.`)} ${perdite}`
    : s.arena
    ? (s.finitoAl >= 0 ? `${tx(`Arena cleared in ${t}: all ${s.zeriTotali} Zeros down${s.abbattutiGregari ? ` (${s.abbattutiGregari} by your wingmen)` : ''}.`)} ${perdite}` : `${tx(`${s.abbattuti + (s.abbattutiGregari | 0)} of ${s.zeriTotali} Zeros down in ${t}.`)} ${perdite}`)
    : s.finitoAl >= 0
    ? `${tx(`Mission complete in ${t}: ${s.abbattuti} Zeros down, ${s.distruttiTerra} ground targets destroyed, ${s.distruttaContraerea} flak guns silenced.`)} ${perdite}`
    : `${tx(`${s.abbattuti} of ${s.zeriTotali} Zeros and ${s.distruttiTerra} of ${s.terraTotale} ground targets in ${t}.`)} ${perdite}`;
  if (giapponese(s.aereo)) testo = veste(testo);   // (51) dalla parte del Giappone i nemici sono americani
  // il volo veloce: i punti presi e le novità della carriera stanno nella stessa riga (le missioni hanno il debriefing)
  if (rapporto && !s.mis) {
    const novita = [
      rapporto.grado >= 0 && tx(`Promoted to ${GRADI[rapporto.grado].nome}.`),
      ...rapporto.trofei.map(id => trofeo(id)).filter(Boolean).map(tr => tx(`Trophy: ${tr.nome}.`)),
      ...(rapporto.medaglie || []).map(id => MEDAGLIA[id]).filter(Boolean).map(md => tx(`Medal: ${md.nome}.`)),
    ].filter(Boolean);
    testo += ` ${tx(`+${rapporto.totale.toLocaleString('en-US')} points.`)}${novita.length ? ` ${novita.join(' ')}` : ''}`;
  } else if (daOspite()) testo += ` ${tx('Sign in to tornil.it to keep points and trophies.')}`;   // (6/12) senza account non si salva
  return { testo, rapporto, fine };
}
// il menu di fine volo, con il debriefing se era una missione
function mostraFine(testo, rapporto, fine, replay) {
  $('esito').textContent = testo; $('esito').hidden = false;
  mostra('fine');
  const s0 = partita, c0 = corrente;
  const debriefing = () => { if (!replay && s0.mis) menu.debriefing(s0, rapporto, fine); };
  // (16/12) il cinegiornale dell'operazione (dopo l'ultima missione), poi il debriefing
  const poiCinegiornale = () => {
    if (!replay && vuoleCinegiornale(s0)) avviaCinegiornale(MISSIONE[corrente].operazione, () => { partita = s0; corrente = c0; scena.reimposta(s0, semeMenu, cieloMenu()); mostra('fine'); $('esito').textContent = testo; $('esito').hidden = false; debriefing(); });
    else debriefing();
  };
  // (16/12) vinta l'ultima operazione: il filmato finale di campagna (atterraggio sulla portaerei), poi il debriefing
  if (!replay && corrente === 'op10final' && partita.esito > 0 && vuoleFilmato(corrente, 11)) {
    avviaFilmato(11, () => { scena.reimposta(partita, semeMenu, cieloMenu()); poiCinegiornale(); });
  } else poiCinegiornale();
}

// ---- l'epilogo: i secondi tra la fine del volo e il debriefing ----
// tempi in secondi dalla fine: rallentatore a `lento` fino a lentoFino, poi si torna piano a velocità piena (normaleDa);
// il buio da buioDa, il debriefing a `durata`. Col «movimento ridotto» niente rallentatore e un epilogo corto
// i tempi dell'epilogo sono secondi veri (performance.now), come le animazioni CSS del timbro: un telefono lento non lo
// allunga (il tempo del ciclo si ferma a 0,1 s per fotogramma)
const oraEp = () => performance.now() / 1000;
const EPILOGO = { lento: 0.3, lentoFino: 1.1, normaleDa: 1.9, buioDa: 2.6, durata: 3.2, corto: 1.5, saltaDopo: 0.5 };
const ep = { radice: $('epilogo'), titolo: $('ep-titolo'), sotto: $('ep-sotto'), salta: $('ep-salta'), stelle: [...document.querySelectorAll('#ep-stelle i')] };
let epilogo = null, epilogoUscita = 0;
function avviaEpilogo(testo, rapporto, fine) {
  killcam.ferma(); fermaCamMezzi(); document.body.classList.remove('killcam'); kcK = 1; if (kcMuta) { kcMuta = false; suoni.silenzioKillcam(false); }
  const s = partita, ok = s.mis ? s.esito > 0 || !!s.mis.def.sopravvivenza : true;
  // i passi dell'epilogo: nessun comando (cloche al centro, niente fuoco né turbo), restano livello e dispositivo
  const comando = { sx: 0, sy: 0, b: ultimoComando.b & (TASTO.FACILE | TASTO.DIFFICILE | TASTO.PUNTA) };
  const ridotto = matchMedia('(prefers-reduced-motion: reduce)').matches;
  epilogo = { da: oraEp(), testo, rapporto, fine, comando, ridotto, buio: false, k: 1 };
  clearTimeout(epilogoUscita);
  suoni.finaleMusica(ok);
  suoniUI.timbro(ok);   // (16/12) il timbro sul rapporto
  const surv = s.mis && s.mis.def.sopravvivenza;
  ep.titolo.textContent = surv ? 'SURVIVAL OVER' : s.mis ? (ok ? 'MISSION COMPLETE' : 'MISSION FAILED') : s.arena ? 'ARENA CLEARED' : 'MISSION COMPLETE';
  ep.sotto.textContent = surv ? `${s.mis.completate} WAVES · ${punteggioSurv(s)} POINTS` : `${s.mis ? `${s.mis.def.nome} · ` : ''}${formatoTempo(fine.passi)}`;
  const st = s.mis && ok && !surv ? (rapporto?.missione?.stelle || [1, 0, 0]) : null;
  ep.stelle[0].parentElement.hidden = !st;
  ep.stelle.forEach((i, k) => i.classList.toggle('piena', !!(st && st[k])));
  const d = comandi.stato.dispositivo;
  ep.salta.textContent = d === 'gamepad' ? 'PRESS START TO CONTINUE' : telefono || d === 'tocco' ? 'TAP TO CONTINUE' : 'CLICK OR PRESS ENTER TO CONTINUE';
  ep.radice.className = ok ? 'ok' : 'ko';
  ep.radice.hidden = false;
  document.body.classList.add('epilogo');
  window.addEventListener('pointerdown', saltaEpilogo, true);
}
// un tocco o un clic (anche col puntatore bloccato) salta l'epilogo, ma non nel primo mezzo secondo: il dito che teneva
// FIRE nel momento della fine non deve saltarlo
function saltaEpilogo(e) {
  if (!epilogo || oraEp() - epilogo.da < EPILOGO.saltaDopo) return;
  e.preventDefault(); e.stopPropagation();
  chiudiEpilogo();
}
function passiEpilogo(dt) {
  const t = oraEp() - epilogo.da, E = EPILOGO;
  if (t >= (epilogo.ridotto ? E.corto : E.durata)) { chiudiEpilogo(); return; }
  const k = epilogo.ridotto ? 1 : t < E.lentoFino ? E.lento : t < E.normaleDa ? E.lento + (1 - E.lento) * (t - E.lentoFino) / (E.normaleDa - E.lentoFino) : 1;
  epilogo.k = k;
  accumulo = Math.min(accumulo + dt * k, PASSO * 8);
  // il registro è chiuso: questi passi non vanno né nel replay né nella carriera
  while (accumulo >= PASSO) { copiaPrima(); passo(partita, epilogo.comando); accumulo -= PASSO; }
  if (!epilogo.buio && t >= (epilogo.ridotto ? E.corto - 0.5 : E.buioDa)) { epilogo.buio = true; ep.radice.classList.add('buio'); }
}
function chiudiEpilogo() {
  if (!epilogo) return;
  const { testo, rapporto, fine, buio } = epilogo;
  epilogo = null;
  window.removeEventListener('pointerdown', saltaEpilogo, true);
  document.body.classList.remove('epilogo');
  // via timbro e bande; il buio (o, se si è saltato prima, un velo leggero) si dissolve sopra il menu
  ep.radice.classList.add('esce', buio ? 'da-buio' : 'da-luce');
  epilogoUscita = setTimeout(() => { ep.radice.hidden = true; ep.radice.className = ''; }, 650);
  mostraFine(testo, rapporto, fine, false);
}

const formatoTempo = passi => { const s = passi / HZ, m = Math.floor(s / 60); return `${m}:${(s - m * 60).toFixed(1).padStart(4, '0')}`; };

// ---- ciclo ----
// il cinema del replay (replay-cam.js): dove guarda l'aereo e il nemico più vicino (entro 1,5 km), per l'inquadratura a due
function contestoCinema(dt) {
  const s = partita; let m = 1500 * 1500, n = null;
  for (const z of s.zeri || []) {
    if (!z.vivo) continue;
    const d = (z.x - s.pos[0]) ** 2 + (z.y - s.pos[1]) ** 2 + (z.z - s.pos[2]) ** 2;
    if (d < m) { m = d; n = [z.x, z.y, z.z]; }
  }
  return { f: s.dir || [0, 0, -1], nemico: n, dt };
}
let kcK = 1;   // il fattore di tempo della kill cam
let kcMuta = false;   // (16/12) la musica è calata per la kill cam
function ciclo(ora) {
  requestAnimationFrame(ciclo);
  const vero = Math.max(0, (ora - ultimo) / 1000 || 0);   // il tempo vero del fotogramma (per contare i fotogrammi)
  const dt = Math.min(0.1, aggancia(vero)); ultimo = ora; tempo += dt; dtAudio = dt;
  // (15/12) i suoni registrati del volo si scaricano finito il trailer (o al primo volo), per non rubargli la rete
  if (!audioChiesto && (!apertura.inCorso() || modo === 'volo')) { audioChiesto = true; audio.carica(); }
  // il gamepad nei menu; in volo solo START (pausa). (9/12) Durante l'apertura il gamepad lo legge apertura.js (A salta)
  if (!apertura.inCorso()) menu.pad(dt);

  if (modo === 'volo') {
    leggiTastoVisuale();
    aggiornaIndietro();
    // il comando si legge una volta per fotogramma e vale per i passi di questo fotogramma (anche in attesa del clic:
    // così ci si accorge del gamepad)
    let cmd = rivedendo ? null : comandi.leggi(partita, dt);
    if (cmd && camMezzi && !camMezziForza && !montaggio) {
      if (nemicoVicino(partita)) { fermaCamMezzi(); messaggioVista('ENEMY NEARBY · AUTOPILOT OFF', 1.8); impostaVisuale(scena.viste[0], false); }
      else cmd = comandoLivellato(partita, cmd);
    }
    aggiornaAttesa();
    if (epilogo) passiEpilogo(dt);   // (6/12) dopo la fine: rallentatore senza comandi, poi il debriefing
    else if (attesa) {
      // fermi ad aspettare il clic: nessun passo, l'aereo si disegna dov'è, l'acrobazia chiesta si scarta
      accumulo = 0; copiaPrima(); comandi.stato.manovra = false; comandi.stato.carrello = false; comandi.stato.ordini = false; comandi.stato.armi = 0;
    } else {
      if (montaggio && montaggioSalta()) { copiaPrima(); } else {
      { const kc = killcam.attiva(); if (kc !== kcMuta) { kcMuta = kc; suoni.silenzioKillcam(kc); } }   // (16/12) silenzio drammatico
      if (cineLancio.attiva()) cineLancio.passo(partita, tempo);
      if (camMezzi && !killcam.attiva() && modo === 'volo' && (!montaggio || camMezziForza)) aggiornaCamMezzi();
      kcK = killcam.attiva() ? killcam.avanza(dt, tempo) : 1; if (kcK === 1 && document.body.classList.contains('killcam') && !killcam.attiva()) document.body.classList.remove('killcam');
      accumulo = Math.min(accumulo + dt * kcK * (rivedendo ? replayCam.velocita() : 1), PASSO * (rivedendo ? 24 : 8));
      let fatti = 0;
      while (accumulo >= PASSO) {
        fatti++;
        copiaPrima();
        const c = rivedendo ? rivedendo() : cmd;
        if (!c) { fineVolo(); break; }
        ultimiTasti = c.b;
        if (registro) annota(registro, c);
        ultimoComando = c;
        passo(partita, c);
        while (passiEventi.length < partita.eventi.length) passiEventi.push(partita.passo);
        accumulo -= PASSO;
        if (partita.finitoAl >= 0 && !rivedendo && !partita.scuola) { fineVolo(); break; }   // (C) la lezione finita non ha epilogo: vedi seguiLezione
      }
      // in questo fotogramma non è passato nessun passo: l'acrobazia chiesta resta in coda per il prossimo
      if (!fatti && cmd && (cmd.b & TASTO.MANOVRA)) comandi.chiediManovra();
      if (!fatti && cmd && (cmd.b & TASTO.CARRELLO)) comandi.chiediCarrello();
      if (!fatti && cmd && (cmd.b & TASTO.ORDINE)) comandi.chiediOrdini();
      if (!rivedendo && (++kcConta & 7) === 0) cercaVicino();
      if (montaggio) controllaMontaggio();
      }
      misuraFps(Math.min(vero, 1));   // oltre 1 s è una pausa del telefono, non lentezza
    }
  } else aggiornaAttesa();
  consumaEventi();
  // (16/12) i consigli del primo volo: solo nel volo vero, uno alla volta, finché non c'è il primo abbattimento
  if (modo === 'volo') consigli.aggiorna(partita, ultimoComando, dt, !rivedendo && !epilogo && !attesa && !montaggio && !killcam.attiva() && !cg.attivo());
  else consigli.nascondi();
  if (lezioneFinitaAl >= 0 && tempo >= lezioneFinitaAl && modo === 'volo' && !epilogo) seguiLezione();
  const a = modo === 'volo' ? accumulo / PASSO : 1;
  const fermo = modo === 'pausa' || modo === 'fine';
  // (16/12) l'hangar aperto: l'aereo gira sul piatto, si ridisegna a ogni fotogramma e l'anello sotto gira con lui
  if (modo !== 'volo' && menu.garage()) { ridisegna = 2; anelloHangar.style.setProperty('--giro', scena.vetrinaAngolo().toFixed(3)); }
  const film = filmati.attivo();
  if (film) suoni.intensita(0.95);   // la fila dei brani di battaglia
  if (!fermo || ridisegna > 0 || film) {
    if (fermo && !film) ridisegna--;
    // (9/12) nel menu la scena la gira l'apertura (caricamento, trailer, menu dal vivo) su una copia della partita
    const set = film ? filmati.fotogramma(dt) : modo === 'menu' ? apertura.fotogramma(dt) : null;
    // nell'epilogo anche fumo, scintille e camera vanno al rallentatore
    aggiornaSegni(set || fermo ? null : partita);
    if (set) scena.disegna(set, set, 1, film ? dt : apertura.dt(), tempo);
    else {
      if (modo === 'volo' && rivedendo) replayCam.camera([prima.pos[0] + (partita.pos[0] - prima.pos[0]) * a, prima.pos[1] + (partita.pos[1] - prima.pos[1]) * a, prima.pos[2] + (partita.pos[2] - prima.pos[2]) * a], killcam.attiva(), contestoCinema(dt));
      if (foto.attiva()) { ridisegna = 2; foto.prima(partita.pos); }
      if (killcam.attiva()) killcam.aggiorna(a);   // (17/12) la camera sul bersaglio interpolato come lo si disegna
      scena.disegna(partita, prima, a, fermo ? 0 : epilogo ? dt * epilogo.k : dt * kcK, tempo);
      foto.dopo();
    }
    apertura.dopo();   // subito dopo il disegno: la foto dell'ultimo fotogramma per la sfumata sul menu
    aggiornaHud();
  }
}

// dove succedono le cose di cui parla la radio (solo per i segnali lampeggianti: niente di questo entra nella partita)
function centroDi(lista, testo, y = null) {
  let x = 0, yy = 0, z = 0, n = 0;
  for (const a of lista) { x += a.x; yy += a.y || 0; z += a.z; n++; }
  return n ? { x: x / n, y: y ?? yy / n, z: z / n, testo: partita && giapponese(partita.aereo) ? veste(testo) : testo } : null;
}
const bombardieriIncursione = s => (s.stormo || []).filter(a => a.vivo && a.incursione && a.ruolo === 1 && !a.aCasa);
function naveVicina(s, vive = true) {
  let meglio = null, dm = Infinity;
  for (const n of s.navi) {
    if (amica(n.squadra) || (vive ? !n.vivo : n.vivo)) continue;
    const d = vive ? (n.x - s.pos[0]) ** 2 + (n.z - s.pos[2]) ** 2 : -n.affondataAl;
    if (d < dm) { dm = d; meglio = n; }
  }
  return meglio;
}

// la radio annuncia la flotta nemica quando la si vede (sotto i 4,5 km; di nuovo solo dopo essersene allontanati) e
// la contraerea pesante quando si vola alti sopra la base nemica; i nemici intercettati quando ci si avvicina troppo
let flottaVista = false, fuocoVisto = 0, baseVista = 0, incursioneVista = 0;
function avvistamenti() {
  if (modo !== 'volo' || partita.arena) return;   // nel Dogfight non ci sono flotte né basi da annunciare
  const s = partita, px = s.pos[0], pz = s.pos[2];
  const n = naveVicina(s), d2 = n ? (n.x - px) ** 2 + (n.z - pz) ** 2 : Infinity;
  const doveNave = n && { x: n.x, y: 20, z: n.z, testo: tx('ENEMY FLEET') };
  if (!flottaVista && d2 < 4500 * 4500) { flottaVista = true; radio.di('flotta', tempo, doveNave); }
  else if (flottaVista && d2 > 8000 * 8000) flottaVista = false;
  if (d2 < 1800 * 1800 && tempo > fuocoVisto) { fuocoVisto = tempo + 60; radio.di('nemicoFlotta', tempo, doveNave); }
  const B = s.terreno.base, db = (B.cx - px) * (B.cx - px) + (B.cz - pz) * (B.cz - pz);
  const doveBase = { x: B.cx, y: 40, z: B.cz, testo: tx('ENEMY AIRFIELD') };
  if (db < 2000 * 2000 && s.pos[1] > 380 && s.passo > 900) radio.di('flak', tempo, doveBase);
  if (db < 1600 * 1600 && tempo > baseVista) { baseVista = tempo + 60; radio.di('nemicoBase', tempo, doveBase); }
  // i bombardieri arrivati a 3 km da Eastern Island: la radio giapponese intercettata dà il via al bombardamento
  if (s.incursioni && incursioneVista !== s.incursioni) {
    const c = centroDi(bombardieriIncursione(s), tx('BOMBERS'));
    if (c && c.x * c.x + c.z * c.z < 3000 * 3000) { incursioneVista = s.incursioni; radio.di('nemicoIncursione', tempo, c); }
  }
}

// (2/12) gli scoppi della contraerea vicini. Davide: «le esplosioni sono troppo forti, c'è troppa vibrazione ... lo
// schermo vibra troppo, si muove troppo; dovrebbe vibrare il cellulare quando succede, ogni tanto». Prima ogni granata
// entro 160 m dava uno scossone (0,4) e una vibrazione: lo sbarramento teneva lo schermo sempre al massimo e il telefono
// sempre acceso. Ora conta solo lo scoppio più vicino del fotogramma, la scossa cala in fretta con la distanza e ha un
// tetto basso (FLAK.tetto: un quinto dello spostamento di prima); il telefono vibra solo per uno scoppio davvero vicino
// (FLAK.vibra metri), al massimo una volta ogni FLAK.pausa secondi. Sugli iPhone Safari non ha la vibrazione (niente
// navigator.vibrate): lì resta solo la scossa leggera.
// (2/12 sera) Davide: «hai tolto la vibrazione dell'aereo quando viene colpito dalla contraerea». Lo schermo resta
// calmo; a sobbalzare è l'aereo (scena.sobbalza: rollio e beccheggio che si smorzano, più forti quanto più vicino è
// lo scoppio, FLAK.sobbalzo × vicino^1,5) e il telefono vibra un po' più spesso (entro FLAK.vibra metri, ogni FLAK.pausa s)
// (4/12 sera) Davide: «quando ci sono le esplosioni della contraerea devi fare vibrare lo schermo, non l'aereo e basta». Visto
// da dietro ora trema lo schermo (scena.scossaScoppio: la camera gira attorno all'aereo, che resta fermo al suo posto):
// FLAK.schermo × vicino^0,8, fino a FLAK.tettoSchermo. Dalle altre viste resta la scossa di prima (FLAK.scossa e FLAK.tetto)
// (5/12) Davide: «l'aereo utente vibra con la contraerea ma deve vibrare solo la telecamera (morbidamente). Rimuovi l'aereo
// che vibra». Via il sobbalzo dell'aereo (scena.sobbalza): trema solo la camera, e più piano (vedi vibraAereo in scena.js)
const FLAK = { raggio: 160, scossa: 0.3, tetto: 0.45, schermo: 0.9, tettoSchermo: 1, vibra: 110, pausa: 0.8 };
let flakVisto = false, ultimaVibraFlak = -10;
function flakVicino(k) {
  const p = partita.pos;
  let d = FLAK.raggio;
  for (const l of partita.lampi) if (l.tipo === 'flak') d = Math.min(d, Math.hypot(l.x - p[0], l.y - p[1], l.z - p[2]));
  const vicino = 1 - d / FLAK.raggio;                  // 1 addosso, 0 al bordo del raggio
  scena.scossaScoppio(FLAK.schermo * k * Math.pow(vicino, 0.8), FLAK.tettoSchermo, FLAK.scossa * k * vicino * vicino, FLAK.tetto);
  if (k && d < FLAK.vibra && tempo - ultimaVibraFlak > FLAK.pausa) { comandi.vibra(0.5 * k, 70); ultimaVibraFlak = tempo; }
}

// la kill cam: chi è appena caduto (il lampo «zeroColpito» dice dove, l'aereo caduto più vicino è quello) o l'ultima nave affondata
// (16/12) i momenti migliori del volo vero (uccisioni, affondamenti, passaggi ravvicinati) si annotano nel registro: [passo, tipo]
// con tipo 1 uccisione, 2 nave, 3 portaerei, 4 passaggio ravvicinato. Non entrano nell'impronta né nei comandi.
const NOME_MOMENTO = { 1: 'KILL', 2: 'SHIP SUNK', 3: 'CARRIER SUNK', 4: 'CLOSE CALL' };
let ultimoVicino = -1e9, kcConta = 0;
function segnaMomento(tipo) {
  if (!registro || rivedendo || partita.scuola) return;
  (registro.momenti ||= []).push([partita.passo, tipo]);
}
function cercaVicino() {
  const s = partita;
  if (!registro || rivedendo || s.scuola || s.passo - ultimoVicino < 480) return;
  for (const z of s.zeri || []) {
    if (!z.vivo) continue;
    if ((z.x - s.pos[0]) ** 2 + (z.y - s.pos[1]) ** 2 + (z.z - s.pos[2]) ** 2 < 70 * 70) { ultimoVicino = s.passo; segnaMomento(4); return; }
  }
}
function proponiKillCam(tipo) {
  if (modo === 'volo' && !epilogo) segnaMomento(tipo === 'aereo' ? 1 : tipo === 'nave' ? 2 : 3);
  if (modo !== 'volo' || epilogo || montaggio) return;
  let b = null;
  if (tipo === 'aereo') {
    const l = partita.lampi.findLast?.(x => x.tipo === 'zeroColpito'); if (!l) return;
    let dm = 25 * 25;
    for (const lista of [partita.zeri, partita.stormo]) for (const a of lista || []) {
      if (a.vivo) continue;
      const d = (a.x - l.x) ** 2 + (a.y - l.y) ** 2 + (a.z - l.z) ** 2;
      if (d < dm) { dm = d; b = a; }
    }
    if (!b) b = { x: l.x, y: l.y, z: l.z };
  } else {
    const n = naveVicina(partita, false); if (!n) return;
    b = { x: n.x, y: 12, z: n.z };
  }
  if (killcam.proponi(tipo, b, partita, tempo, { replay: !!rivedendo, colpitoDa: colpitoOra, scuola: !!partita.scuola })) document.body.classList.add('killcam');
}

// (16/12) la camera dell'arma: lanciato un siluro, o una bomba con una nave nemica davanti, segue l'ordigno fino all'impatto
function camArma() {
  const s = partita, o = s.ordigni[s.ordigni.length - 1];
  if (!o || modo !== 'volo' || epilogo || montaggio || !(o.t === 0 || o.t === 1 || o.t === 4)) return;
  const siluro = !!s.siluroCarico, n = naveVicina(s, true);
  if (!n || (n.x - s.pos[0]) ** 2 + (n.z - s.pos[2]) ** 2 > 3000 * 3000) return;
  if (killcam.proponi('arma', o, s, tempo, { replay: !!rivedendo, colpitoDa: colpitoOra, scuola: !!s.scuola, finito: () => !s.ordigni.includes(o), testoCam: siluro ? 'TORPEDO AWAY' : 'BOMBS AWAY' })) document.body.classList.add('killcam');
}
function consumaEventi() {
  const k = SCOSSA[scossa];
  flakVisto = false;
  // (16/12, D1) 'bomba' è sia la bomba nemica su Midway (ha il suo lampo 'bomba') sia lo sgancio del giocatore (nessun lampo):
  // si contano i lampi e quelli che restano sono i nostri. 'distrutto' nello stesso fotogramma di uno 'scoppio' è opera dei nostri ordigni
  let bombeNemiche = 0, colpoNostro = false;
  for (const l of partita.lampi) { if (l.tipo === 'bomba') bombeNemiche++; else if (l.tipo === 'bombaNave' || l.tipo === 'esplosione') colpoNostro = true; }
  const scoppioNostro = partita.eventi.includes('scoppio');
  // (15/12) con i suoni registrati pronti li suona tutti audio/gioco.js (dove e quando succedono); se no il sintetizzatore
  const reg = audio.pronto() && modo === 'volo';
  if (reg) audio.eventi(partita, passiEventi);
  for (const e of partita.eventi) {
    const propria = e === 'bomba' && bombeNemiche-- <= 0;   // lo sgancio del giocatore
    if (e === 'sparo') {
      if (!reg) suoni.sparo();
      scena.sparo(k);
      // un colpetto di vibrazione ogni tanto mentre si spara (non a ogni colpo: sarebbe un ronzio continuo)
      if (k && tempo - ultimaVibra > 0.14) { comandi.vibra(0.25 * k, 14); ultimaVibra = tempo; }
    }
    else if (e === 'armi') {
      // potenziamento: messaggio, tacche che lampeggiano, il suono e la vibrazione di un centro
      radio.di(partita.armi >= 2 ? 'armi1' : 'armi2', tempo);
      hud.armi.classList.remove('sale'); void hud.armi.offsetWidth; hud.armi.classList.add('sale');
      if (!reg) suoni.centro();
      comandi.vibra(0.5 * k, 60);
    }
    else if (e === 'manovra') { radio.di('manovra' + partita.manovra, tempo); comandi.vibra(0.4 * k, 40); }
    else if (e === 'centro') { if (!reg) suoni.centro(); comandi.vibra(0.3, 50); }
    // (B1) il carrello e la pista: la radio ne parla (i suoni veri dei pezzi sono del thread audio); il tocco duro scuote
    else if (e === 'carrello') { if (partita.carrello) radio.di('carrello', tempo); comandi.vibra(0.2 * k, 30); }
    // (regole 32) il tocco scuote un poco la camera, tanto quanto la discesa; il ritocco dopo un rimbalzo un po' meno
    else if (e === 'atterra') { radio.di('atterra', tempo); if (!reg) suoni.gomme(0.9); scena.scuoti(k * Math.min(0.35, 0.06 + 0.05 * partita.toccoDiscesa), 0.4); comandi.vibra(0.5 * k, 80); }
    else if (e === 'ritocco') { if (!reg) suoni.gomme(0.6); scena.scuoti(k * Math.min(0.25, 0.04 + 0.04 * partita.toccoDiscesa), 0.3); comandi.vibra(0.35 * k, 50); }
    else if (e === 'atterraggioDuro') { radio.di('atterraggioDuro', tempo); if (!reg) suoni.gomme(1.2); scena.scuoti(k); comandi.vibra(0.9 * k, 160); }
    else if (e === 'riarmato') radio.di('riarmato', tempo);
    // (SURVIVAL, regole 61) il boss arriva e cade; il potenziamento del riarmo
    else if (e === 'boss') radio.di('bossArriva', tempo);
    else if (e === 'corazzata') radio.di('corazzataArriva', tempo);
    else if (e === 'ricoArriva' || e === 'ricoGiu' || e === 'ricoVia') radio.di(e, tempo);
    else if (e === 'bossGiu') radio.di('bossGiu', tempo);
    else if (e === 'potenziamento') { const P = { carrier: 'potCarrier', munizioni: 'potMunizioni', gregario: 'potGregario' }[partita.mis && partita.mis.pot]; if (P) radio.di(P, tempo); }
    // (regole 36) la portaerei: i richiami del segnalatore, il cavo che prende il gancio (frenata: scossa), il bolter e la catapulta
    else if (e.startsWith('lso') || e === 'bolter') radio.di(e, tempo);
    else if (e === 'cavo') { scena.scuoti(k * 0.5, 0.5); comandi.vibra(0.8 * k, 140); if (!killcam.attiva() && !filmati.attivo()) cineLancio.avvia(partita, tempo, 'cavo'); }
    else if (/^cavo[1-4]$/.test(e)) radio.di(e, tempo);
    else if (e === 'cata3' || e === 'cata2' || e === 'cata1') { comandi.vibra(0.25 * k, 60); if (e === 'cata1' && !killcam.attiva() && !filmati.attivo()) cineLancio.avvia(partita, tempo); }
    else if (e === 'catapulta') { radio.di('catapulta', tempo); scena.scuoti(k * 0.3, 0.6); comandi.vibra(0.6 * k, 200); }
    else if (e === 'riserva' || e === 'secco' || e === 'munizioni' || e === 'winchester') radio.di(e, tempo);   // (35) il carburante: torna a Midway
    // (B2) i gregari: la radio risponde agli ordini (subito, vedi priorità 0 in radio.js) e racconta come vanno; i loro
    // abbattimenti non fanno punti né il rumore dei nostri
    else if (e === 'ordine') radio.di(['ordineCover', 'ordineAttack', 'ordineForm', 'ordineTarget', 'ordineBreak', 'ordineHome'][partita.ordine], tempo);
    else if (e === 'gregariInVolo') radio.di('gregariInVolo', tempo);
    else if (e === 'gregarioSplash') radio.di('gregarioSplash', tempo);
    else if (e === 'gregarioCoda' || e === 'gregarioAvvista') radio.di(e, tempo);   // (16/12) i gregari avvertono
    else if (e === 'gregarioAbbattuto') radio.di('gregarioAbbattuto', tempo);
    else if (e === 'decollo') radio.di('decollo', tempo);
    // (C, W11) la scuola di volo: l'istruttore dice il passo nuovo (coi comandi di chi sta giocando); a lezione finita saluta e
    // dopo qualche secondo parte la lezione dopo (seguiLezione)
    else if (e === 'scuolaPasso') { const S = partita.scuola; if (S) radio.parla(S.lez.passi[S.p].radio[0], frase(S.lez.passi[S.p].radio[1], comandi.stato.dispositivo, telefono), tempo); }
    else if (e === 'scuolaFatta') {
      const S = partita.scuola;
      if (S) { radio.parla(S.lez.fine[0], S.lez.fine[1], tempo); segnaLezione(S.id); lezioneFinitaAl = tempo + 4.5; }
    }
    else if (e === 'schianto') { radio.di('schianto', tempo); if (!reg) suoni.schianto(); scena.schianto(partita.pos); scena.scuoti(k); comandi.vibra(1, 400); }
    else if (e === 'sparoNemico') { if (!reg) suoni.sparoNemico(); }
    else if (e === 'contraerea') { if (!reg) suoni.contraerea(); }
    else if (e === 'cannone') { if (!reg) suoni.cannone(); }
    else if (e === 'flakVicino') { if (!reg) suoni.flak(); if (!flakVisto) { flakVisto = true; flakVicino(k); } }
    // (5/12) colpiti: visto da dietro lo schermo ondeggia un po' attorno all'aereo fermo, come per la contraerea (prima la
    // camera si spostava nel mondo e l'aereo saltava nell'inquadratura); dalle altre viste la scossa di prima. L'aereo non
    // sobbalza più (Davide 5/12: trema solo la camera)
    else if (e === 'colpito') { if (!reg) suoni.colpito(); scena.scossaScoppio(0.7 * k, 0.7, 0.45 * k, 0.75); if (k) comandi.vibra(0.6 * k, 80); hud.colpito.classList.add('ora'); colpitoOra = tempo; }
    else if (e === 'abbattuto' || e === 'distrutto') { if (!reg) suoni.esplosione(); comandi.vibra(0.7, 160); if (e === 'distrutto' && scoppioNostro) radio.di('distruttoNostro', tempo); }
    else if (e === 'impatto') { if (!reg) suoni.esplosione(0.5); }
    else if (e === 'bomba') {
      if (propria) { if (!reg) suoni.sgancio(); comandi.vibra(0.3 * k, 40); }
      else if (!reg) suoni.esplosione(0.22);   // una bomba rossa su Midway: un boato lontano
    }
    // (16/12, D1) le armi d'attacco: la radio dice ogni evento (niente scritte a schermo); i suoni veri sono in audio/gioco.js
    else if (e === 'razzi') { if (!reg) suoni.razzi(); comandi.vibra(0.35 * k, 50); radio.di('razzi', tempo); }
    else if (e === 'grappoloAperto') radio.di('grappoloAperto', tempo);
    else if (e === 'scoppio') { if (!reg) suoni.esplosione(0.5); if (colpoNostro) radio.di('colpoNostro', tempo); }
    // (16/12) fuoco al motore, lancio col paracadute, recupero (sim/emergenza.js)
    else if (e === 'fuoco') { radio.di('fuoco', tempo); messaggio('ENGINE FIRE! DIVE TO PUT IT OUT, OR BAIL OUT (J)', 4); comandi.vibra(0.8, 200); scena.scuoti(k * 0.5); }
    else if (e === 'tosse') { if (audio.pronto()) tosseDelMotore(); }
    else if (e === 'ammaraggio') { radio.di('ammaraggio', tempo); if (!reg) suoni.schianto(); scena.ammaraggio(partita.pos); scena.scuoti(k * 0.6); comandi.vibra(0.8, 250); messaggio('DITCHED · WAIT FOR PICKUP', 3.5); }
    else if (e === 'fuocoSpento') { radio.di('fuocoSpento', tempo); messaggio('FIRE OUT', 2.5); }
    else if (e === 'saltoBasso') messaggio('TOO LOW TO BAIL OUT', 2.5);
    else if (e === 'salto') {
      radio.di('salto', tempo); comandi.vibra(0.7, 150);
      const p = partita.pos; scena.rottami().prova('aereo', p[0], p[1], p[2], partita); if (!reg) suoni.esplosione(0.6); audio.paracaduteSuono('salto');
    }
    else if (e === 'pilotaColpito') { radio.di('pilotaColpito', tempo); messaggio('PILOT HIT', 3); comandi.vibra(0.9, 250); }
    else if (e === 'paracadute') { messaggio('CHUTE OPEN', 2); audio.paracaduteSuono('apre'); }
    else if (e === 'salvoMare') { radio.di('salvoMare', tempo); messaggio('PICKED UP AT SEA', 3); }
    else if (e === 'salvoTerra') { radio.di('salvoTerra', tempo); messaggio('SAFE ON THE GROUND', 3); }
    else if (e === 'abbattutoIo') { if (!reg) suoni.schianto(); scena.scuoti(k); comandi.vibra(1, 500); }
    else if (e === 'asso') { const A = partita.mis && partita.mis.def.asso; if (A) radio.parla(A.nome, A.frase, tempo); else if (partita.mis && partita.mis.def.sopravvivenza) radio.di('asso', tempo); }   // (D3) l'asso della missione parla alla radio
    else if (e === 'zeroCoppia' || e === 'zeroAiuto' || e === 'ondataNovellini' || e === 'ondataVeterani' || e === 'gregarioAttaccato' || e === 'zeroRientro' || e === 'zeroSole' || e === 'scortaRompe') radio.di(e, tempo);   // (16/12) la coppia di Zero parla
    else if (e === 'assoSfida') { const A = partita.mis && partita.mis.def.asso; if (A && A.sfida) radio.parla(A.nome, A.sfida, tempo); }   // l'asso sfida e allontana la scorta
    else if (e === 'assoAbbattuto') { const A = partita.mis && partita.mis.def.asso; if (A && A.perso) radio.parla(A.nome, A.perso, tempo); }   // l'asso abbattuto saluta
    else if (e === 'ondata') { radio.di(partita.ondata === 1 ? 'ondata' : 'ondataBis', tempo, centroDi(partita.zeri.filter(z => z.vivo), tx('ZEROS'))); }
    else if (e === 'incursione') { radio.di('incursione', tempo, centroDi(bombardieriIncursione(partita), tx('BOMBERS'))); }
    // (6/12) le missioni: i B-17 da scortare e gli Zero che vanno a caccia di loro
    else if (e === 'scorta') { radio.di('scorta', tempo, centroDi(partita.stormo.filter(a => a.vivo && a.scorta), 'B-17')); }
    // (42) difesa della flotta: i B5N a pelo d'acqua, la portaerei colpita (scossa e boato) e affondata
    else if (e === 'tenaglia') { radio.di('tenaglia', tempo, centroDi(partita.stormo.filter(a => a.vivo && a.siluro), tx('TORPEDO'))); }
    else if (e === 'siluranti') { radio.di('siluranti', tempo, centroDi(partita.stormo.filter(a => a.vivo && a.siluro), tx('TORPEDO'))); }
    else if (e === 'naveColpita') { if (!reg) suoni.esplosione(0.45); scena.scuoti(k * 0.2, 0.4); radio.di('naveColpita', tempo); }
    else if (e === 'naveAffondata') { radio.di('naveAffondata', tempo); comandi.vibra(0.7 * k, 200); }
    else if (e === 'cacciatori') { radio.di('cacciatori', tempo, centroDi(partita.stormo.filter(a => a.vivo && a.cacciatore), tx('ZEROS'))); }
    else if (e === 'sbarcato' || e === 'sbarcoPerso') radio.di(e, tempo);   // (regole 72)
    else if (e === 'sommergibile') { let m = null; for (const q of partita.sommergibili || []) if (!q.vivo && (!m || q.affondataAl > m.affondataAl)) m = q; radio.di(e, tempo, m && { x: m.x, y: 5, z: m.z, testo: tx('SUB SUNK') }); }
    else if (e === 'affondata' || e === 'affondataPortaerei') { const n = naveVicina(partita, false); radio.di(e, tempo, n && { x: n.x, y: 10, z: n.z, testo: tx('SINKING') }); }
    else if (e === 'contrattacco') radio.di('contrattacco', tempo, centroDi(partita.stormo.filter(a => a.vivo && a.contro), 'B-17'));
    else if (e === 'sorvolo') radio.di('sorvolo', tempo, centroDi(partita.stormo.filter(a => a.vivo && a.sorvolo), 'B-17'));
    else if (e === 'affondataB17') { const n = naveVicina(partita, false); radio.di('affondataB17', tempo, n && { x: n.x, y: 10, z: n.z, testo: tx('SINKING') }); }
    else if (e === 'ricompare') radio.di('ricompare', tempo);
    // la radio commenta anche abbattuti, bombe su Midway, colpi presi e lo schianto (vedi radio.js)
    if (e === 'abbattuto') { radio.di('abbattuto', tempo); proponiKillCam('aereo'); }   // uno su tre, lo decide radio.js
    else if (e === 'affondata' || e === 'affondataPortaerei') proponiKillCam(e === 'affondata' ? 'nave' : 'portaerei');
    else if (e === 'bomba' && propria) radio.di('sgancio', tempo);
    if (e === 'bomba' && propria) camArma();
    else if (e === 'bomba') { const b = partita.lampi.findLast?.(l => l.tipo === 'bomba'); radio.di('bomba', tempo, b && { x: b.x, y: b.y + 30, z: b.z, testo: tx('UNDER ATTACK') }); }
    else if (e === 'colpito' && partita.salute < 35) radio.di('fumo', tempo);
    else if (e === 'colpito' && partita.salute < 80) radio.di('colpito', tempo);
    else if (e === 'abbattutoIo') radio.di('abbattutoIo', tempo);
  }
  partita.eventi.length = 0; passiEventi.length = 0;
  avvistamenti();
  radio.aggiorna(tempo, modo === 'volo' && !attesa);
  scena.lampi(partita.lampi);
  if (reg) audio.lampi(partita);
  partita.lampi.length = 0;
  const spinta = Math.max(0, Math.min(1, (partita.vel - REGOLE.velMin) / (REGOLE.velMax - REGOLE.velMin)));   // a terra la velocità scende sotto la minima in volo
  const acceso = modo === 'volo' && !attesa && partita.passo >= partita.fermoFino;
  // (16/12) il motore colpito tossisce ogni tanto: il suono, uno scossone leggero dello schermo e un colpetto al telefono
  // (16/12) col motore guastato dalla simulazione (partita.motore) la tosse arriva dall'evento 'tosse' (è lei che toglie potenza); senza, a caso
  if (!partita.motore && tosseMotore(partita.salute, tempo, acceso && audio.pronto())) tosseDelMotore();
  // (15/12) motori, vento, aerei vicini e musica che segue l'azione: audio/gioco.js; il motore fatto in codice tace
  if (audio.pronto() && modo === 'volo' && !attesa) { suoni.motore(spinta, false); audio.fonteSoccorso(scena.soccorso()); audio.aggiorna(partita, scena.vista(), scena.visuale(), acceso, spinta, dtAudio, ultimiTasti); }
  else { suoni.motore(spinta, acceso && !audio.pronto()); audio.zitto(); }
  // (SURVIVAL, regole 61) le ondate a tema cambiano il cielo: la notte con la luna, la tempesta; le altre il cielo del volo
  if (partita.mis && partita.mis.def.sopravvivenza && cieloSurv(partita.mis) !== temaCielo) {
    temaCielo = cieloSurv(partita.mis);
    scena.impostaMeteo(partita.semeMeteo ?? 1, temaCielo === 'notte' ? { ora: 22, livello: 0 } : temaCielo === 'tempesta' ? { ora: 14.5, livello: 3 } : (partita.cielo || {}));
  }
  // pioggia e tuoni
  const cielo = scena.meteo();
  if (modo === 'volo' && !attesa) {
    suoni.pioggia(cielo.pioggia); audio.meteo(cielo);
    const tuono = scena.tuono();
    if (tuono) { if (!audio.tuono(tuono)) suoni.tuono(tuono); if (tuono > 0.6) comandi.vibra(0.2 * tuono, 60); }
  }
}

// ---- HUD ----
// (17/12, telefono in verticale: i contatori vanno a capo e coprivano LOAD e le barre) il carico e il carburante stanno sotto il blocco dei contatori, qualunque altezza abbia: --sx-fondo
{ const sx = document.querySelector('#hud .angolo.sx'), h = $('hud'); if (sx && h && window.ResizeObserver) new ResizeObserver(() => { h.style.setProperty('--sx-fondo', Math.ceil(sx.getBoundingClientRect().bottom - h.getBoundingClientRect().top) + 'px'); }).observe(sx); }
const hud = { m1: $('h-m1'), m1n: $('h-m1-n'), m2: $('h-m2'), m2n: $('h-m2-n'), zeri: $('h-zeri'), terra: $('h-terra'), salute: $('h-salute'), saluteBox: $('salute'), colpito: $('colpito'), messaggio: $('messaggio'), tempo: $('h-tempo'), debug: $('debug'), manovra: $('t-manovra'), carrello: $('t-carrello'), ordini: $('t-ordini'), salta: $('t-salta'), armi: $('armi'), carico: $('carico'), cb: $('h-cb'), cg: $('h-cg'), cr: $('h-cr'), tb: $('t-bomba'), tg: $('t-grappolo'), tr: $('t-razzi'), fuel: $('carburante'), fuelB: $('h-fuel'), fuelN: $('h-fuel-n'), ammo: $('h-ammo'), ammoN: $('h-ammo-n'), tacche: [...document.querySelectorAll('#armi .tacche i')] };
const scritti = {};
const scrivi = (k, v) => { if (scritti[k] !== v) { scritti[k] = v; hud[k].textContent = v; } };
let pericoloVisto = '', fps = 60, colpitoOra = -10, messaggioFino = 0, ultimaVibra = 0;
// il nome della visuale appena scelta si legge per tutto il suo tempo: i messaggi della partita che arrivano intanto
// (ZEROS INBOUND...) aspettano che finisca (resta l'ultimo arrivato)
let vistaFino = 0, inCoda = null;
function scriviMessaggio(t, durata) { hud.messaggio.textContent = t; hud.messaggio.hidden = false; messaggioFino = tempo + durata; }
function messaggio(t, durata = 2.5) {
  if (tempo < vistaFino) { inCoda = { t, durata, da: tempo }; return; }
  scriviMessaggio(t, durata);
}
function messaggioVista(t, durata) { vistaFino = tempo + durata; scriviMessaggio(t, durata); }

// (16/12) la carta tattica: il pulsante trasparente sopra la minimappa (si sposta quando la mappa cambia misura)
const mappaTocco = $('mappa-tocco');
let mappaChiave = '';
function posaMappaTocco() {
  const q = strumenti.riquadroMappa(), k = `${q.x}|${q.y}|${q.d}`;
  if (k === mappaChiave) return;
  mappaChiave = k;
  mappaTocco.style.left = `${q.x}px`; mappaTocco.style.top = `${q.y}px`; mappaTocco.style.width = mappaTocco.style.height = `${q.d}px`;
}
function commutaCartaTattica() { document.body.classList.toggle('carta-grande', strumenti.commutaMappa()); ridisegna = 2; mappaChiave = ''; }
mappaTocco.addEventListener('click', commutaCartaTattica);
function aggiornaHud() {
  if (modo === 'menu') return;
  posaMappaTocco();
  const s = partita;
  scrivi('zeri', `${s.abbattuti + (s.abbattutiGregari | 0)}/${s.zeriTotali}`);
  scrivi('terra', `${s.distruttiTerra}/${s.terraTotale}`);
  if (s.mis) {
    const righe = righeMissione(s);
    if (righe[0]) { scrivi('m1n', righe[0][0]); scrivi('m1', righe[0][1]); }
    if (righe[1]) { scrivi('m2n', righe[1][0]); scrivi('m2', righe[1][1]); }
  }
  const sal = s.salute / 100;
  if (scritti.salute !== sal) {
    scritti.salute = sal;
    hud.salute.style.transform = `scaleX(${sal})`;
    hud.saluteBox.classList.toggle('basso', sal < 0.5 && sal >= 0.25);
    hud.saluteBox.classList.toggle('critico', sal < 0.25);
  }
  if (tempo - colpitoOra > 0.18) hud.colpito.classList.remove('ora');
  // pulsante delle acrobazie: l'anello si riempie mentre si ricarica
  const carica = Math.min(1, 1 - (s.manovraPronta - s.passo) / MANOVRE.ricarica);
  const caricaR = Math.round(carica * 20) / 20;
  if (scritti.carica !== caricaR) { scritti.carica = caricaR; hud.manovra.style.setProperty('--carica', caricaR); hud.manovra.classList.toggle('pronta', caricaR >= 1); }
  // pulsante del carrello: solo vicino al suolo o a carrello giù (e pieno quando è giù)
  const gear = !!(s.carrello || s.rulla || s.pos[1] - s.suolo < 350);
  if (scritti.gear !== gear) { scritti.gear = gear; hud.carrello.hidden = !gear; }
  const giu = !!s.carrello;
  if (scritti.giu !== giu) { scritti.giu = giu; hud.carrello.classList.toggle('giu', giu); }
  // (16/12) pulsante BAIL OUT: solo col motore in fiamme o con la salute quasi finita, in volo
  const emerg = !!((s.fuoco || s.salute < 15) && !s.rulla && s.passo >= s.fermoFino && !s.salto);
  if (scritti.emerg !== emerg) { scritti.emerg = emerg; hud.salta.hidden = !emerg; }
  // pulsante degli ordini ai gregari: c'è solo se ne restano in volo; dice l'ordine che hanno adesso (si preme per il prossimo)
  const gregari = !!s.gregariVivi;
  if (scritti.gregari !== gregari) { scritti.gregari = gregari; hud.ordini.hidden = !gregari; }
  if (gregari && scritti.ordine !== s.ordine) { scritti.ordine = s.ordine; hud.ordini.textContent = NOMI_ORDINE[s.ordine]; hud.ordini.dataset.ordine = s.ordine; }
  // (16/12, D1) le armi d'attacco: il carico (tre contatori) e i tre pulsanti, solo se la partita le ha (ord non nullo); spenti a 0.
  // Quando un carico arriva a zero lo dice la radio
  const O = s.ord, haArmi = !!O;
  if (scritti.haArmi !== haArmi) {
    scritti.haArmi = haArmi;
    // (regole 35) solo le armi del carico scelto nell'hangar: nel Dogfight coi razzi c'è solo R
    const Pn = s.ordPieno;
    hud.carico.hidden = !haArmi;
    hud.tb.hidden = !haArmi || !Pn.b; hud.tg.hidden = !haArmi || !Pn.g; hud.tr.hidden = !haArmi || !Pn.r;
    hud.cb.hidden = hud.tb.hidden; hud.cg.hidden = hud.tg.hidden; hud.cr.hidden = hud.tr.hidden;
    if (!haArmi) scritti.ordB = scritti.ordG = scritti.ordR = undefined;
  }
  // (regole 35) il carburante (solo nel volo libero) e, fermi su una pista nostra, l'avanzamento del pieno e del riarmo
  const haCarb = s.carb >= 0;
  if (scritti.haCarb !== haCarb) { scritti.haCarb = haCarb; hud.fuel.hidden = !haCarb; scritti.fuel = scritti.ammo = undefined; }
  if (haCarb) {
    const serv = s.rulla && s.riarmo > 0 && s.riarmo < s.riarmoPassi;
    const v = serv ? s.riarmo / s.riarmoPassi : s.carb, stato = serv ? 'servizio' : s.secco ? 'secco' : s.carb <= CARBURANTE.riserva ? 'riserva' : '';
    const chiave = `${stato}${Math.round(v * 50)}${haArmi}`;
    if (scritti.fuel !== chiave) {
      scritti.fuel = chiave;
      hud.fuelB.style.setProperty('--v', v.toFixed(3));
      hud.fuel.className = stato; hud.fuel.classList.toggle('solo', !haArmi);
      hud.fuelN.textContent = serv ? 'SERVICE' : s.secco ? 'NO FUEL' : stato === 'riserva' ? 'LOW FUEL' : 'FUEL';
      hud.fuel.setAttribute('aria-label', serv ? `Refuel and rearm ${Math.round(v * 100)}%` : `Fuel ${Math.round(v * 100)}%`);
    }
    // (regole 39) le munizioni delle mitragliatrici, accanto: ambra quando sono poche, rosse a zero
    const a = s.cartucce >= 0 ? s.cartucce / MUNIZIONI.colpi : 1, ca = `${Math.round(a * 50)}`;
    if (scritti.ammo !== ca) {
      scritti.ammo = ca;
      hud.ammo.style.setProperty('--v', a.toFixed(3));
      hud.ammoN.className = s.cartucce === 0 ? 'secco' : a <= MUNIZIONI.poche ? 'riserva' : '';
      hud.ammoN.textContent = s.cartucce === 0 ? 'NO AMMO' : a <= MUNIZIONI.poche ? 'LOW AMMO' : 'AMMO';
      hud.ammo.parentElement.className = 'barra ' + hud.ammoN.className;
    }
  }
  // (17/12) il cartello del rientro: finite le munizioni (o il carburante in riserva) dice chiaro che cosa fare per ripartire:
  // atterrare sulla pista nostra (la freccia verde la indica), dove riarmo e pieno si fanno da soli. Sparisce una volta a terra.
  {
    const rtb = $('rtb'), serve = haCarb && serveBase(s) && !s.rulla;
    let chiave = '';
    if (serve) {
      const b = baseVicina(s, s.pos[0], s.pos[2]), km = (b.d / 1000).toFixed(1);
      const vuoto = s.cartucce === 0, sec = !!s.secco;
      chiave = `${vuoto ? 'a' : sec ? 's' : 'r'}${km}`;
      if (scritti.rtb !== chiave) {
        scritti.rtb = chiave;
        rtb.className = vuoto || sec ? '' : 'riserva';
        rtb.firstChild.textContent = vuoto ? 'OUT OF AMMO' : sec ? 'NO FUEL' : 'LOW FUEL';
        rtb.lastChild.textContent = `LAND AT BASE TO REARM AND REFUEL · ${km} KM`;
        rtb.hidden = false;
      }
    } else if (scritti.rtb !== '') { scritti.rtb = ''; rtb.hidden = true; }
  }
  // (regole 101) col siluro Mk 13 il pulsante dice TORP e si accende di verde (quota < 90 m dal mare e velocità < 85 m/s) o di rosso
  if (O) {
    const sil = !!s.siluroCarico, lancio = !sil ? '' : (s.pos[1] - Math.max(quotaSuolo(s.terreno, s.pos[0], s.pos[2]), 0) <= ARMI.siluro.quotaMax && s.vel <= ARMI.siluro.velMax) ? 'ok' : 'no';
    if (scritti.sil !== sil) { scritti.sil = sil; hud.tb.firstChild.nodeValue = sil ? 'TORP' : 'BOMB'; hud.tb.setAttribute('aria-label', sil ? 'Torpedo (1)' : 'Bomb (1)'); scritti.ordB = undefined; }
    if (scritti.lancio !== lancio) { scritti.lancio = lancio; if (lancio) hud.tb.dataset.lancio = lancio; else delete hud.tb.dataset.lancio; }
  }
  if (O) {
    for (const [k, v, el, bt, lettera, chiave] of [['ordB', O.b, hud.cb, hud.tb, s.siluroCarico ? 'T' : 'B', 'finitoBombe'], ['ordG', O.g, hud.cg, hud.tg, 'C', 'finitoGrappoli'], ['ordR', O.r, hud.cr, hud.tr, 'R', 'finitoRazzi']]) {
      if (scritti[k] === v) continue;
      const prima = scritti[k];
      scritti[k] = v;
      el.textContent = lettera + v; el.classList.toggle('zero', v <= 0);
      bt.lastElementChild.textContent = v; bt.disabled = v <= 0;
      if (prima > 0 && v <= 0) radio.di(O.b <= 0 && O.g <= 0 && O.r <= 0 ? 'finitoTutto' : chiave, tempo);
    }
  }
  // (SURVIVAL, regole 89) mentre si sceglie il potenziamento i tre pulsanti delle armi diventano REPAIR / AMMO / WINGMAN (stessi bit dei tasti 1/2/3)
  const sceglie = !!(s.mis && s.mis.scelta && !s.mis.potDato) && !!O;
  if (scritti.sceglie !== sceglie) {
    scritti.sceglie = sceglie;
    const nomi = ['REPAIR', 'AMMO', 'WINGMAN'], ori = [s.siluroCarico ? 'TORP' : 'BOMB', 'CLUSTER', 'ROCKETS'];
    [hud.tb, hud.tg, hud.tr].forEach((b, i) => {
      b.firstChild.nodeValue = sceglie ? nomi[i] : ori[i];
      b.classList.toggle('scelta', sceglie);
      if (sceglie) { b.hidden = false; b.disabled = false; b.lastElementChild.textContent = i + 1; }
      else { const Pn = s.ordPieno; b.hidden = !Pn || ![Pn.b, Pn.g, Pn.r][i]; scritti[['ordB', 'ordG', 'ordR'][i]] = -1; }
    });
  }
  if (!hud.messaggio.hidden && tempo > messaggioFino) hud.messaggio.hidden = true;
  if (inCoda && tempo >= vistaFino) {
    const m = inCoda; inCoda = null;
    if (tempo - m.da < 3) scriviMessaggio(m.t, m.durata);   // dopo una pausa lunga non serve più
  }
  scrivi('tempo', formatoTempo(s.passo));
  if (scritti.armi !== s.armi) {
    scritti.armi = s.armi;
    hud.tacche.forEach((t, i) => t.classList.toggle('su', i <= s.armi));
    hud.armi.setAttribute('aria-label', `Guns level ${s.armi + 1} of ${hud.tacche.length}`);
  }
  const { F } = assi(s);
  const w = window.innerWidth, h = window.innerHeight;

  // La freccia del bersaglio fuori schermo (1/12, Davide: una sola specie di freccia, il triangolo rosso, con la
  // distanza): verso lo Zero più vicino se è entro 3 km; altrimenti verso il bersaglio a terra più vicino (la base).
  // Qui si decide solo dove sta (angolo e distanza); la disegna hud.js, come i segnali della radio.
  let vicino = null, dv = Infinity, frecciaDati = null, tipoV = '';
  const cerca = (lista, tipo = 'ZERO') => { for (const t of lista) { if (!t.vivo || amica(t.squadra || 0)) continue; const d = Math.hypot(t.x - s.pos[0], t.y - s.pos[1], t.z - s.pos[2]); if (d < dv) { dv = d; vicino = t; tipoV = giapponese(s.aereo) && scena.tipoNemico ? scena.tipoNemico(t) || tipo : tipo; } } };
  cerca(s.zeri);
  // (6/12) nelle missioni anche i bombardieri e gli Zero che cacciano i B-17 (stanno nello stormo della battaglia)
  if (s.mis) cerca(s.stormo, 'BOMBER');
  // nel Dogfight la freccia indica sempre lo Zero più vicino (a terra non c'è niente da cercare)
  if (!s.arena && (!vicino || dv > 3000)) { vicino = null; dv = Infinity; cerca(s.aTerra, 'GROUND'); cerca(s.mezzi, 'TRUCK'); cerca(s.contraerea, 'FLAK'); }
  if (!vicino) cerca(s.zeri);
  // (regole 39) se serve il pieno o il riarmo la freccia diventa verde e indica la pista nostra più vicina (Midway o il ponte
  // della portaerei), finché non la si vede (lì c'è l'anello verde di segni.js)
  let amicaFreccia = false;
  if (serveBase(s)) {
    const b = baseVicina(s, s.pos[0], s.pos[2]);
    if (b.d > 1500) { vicino = { x: b.x, y: b.y, z: b.z }; tipoV = 'BASE'; dv = Math.hypot(b.x - s.pos[0], b.y - s.pos[1], b.z - s.pos[2]); amicaFreccia = true; }
  }
  // (SURVIVAL, regole 91) i due obiettivi speciali: la corazzata del boss e il ricognitore. Freccia fuori schermo (se non c'è un nemico
  // vicino) e, a vista, un'etichetta sopra l'obiettivo con nome, salute o punti e distanza
  let obiettivo = null, testoOb = '', tipoOb = '';
  if (s.mis && s.mis.def.sopravvivenza) {
    const bn = s.mis.bossNave >= 0 ? s.navi[s.mis.bossNave] : null;
    if (bn && bn.vivo) { obiettivo = { x: bn.x, y: 25, z: bn.z }; tipoOb = 'BATTLESHIP'; testoOb = `BATTLESHIP ${Math.ceil(100 * Math.max(0, bn.salute + Math.max(0, bn.scudo)) / (bn.saluteMax + bn.scudoMax))}%`; }
    else if (s.mis.ricoId >= 0) { const r = s.stormo.find(a => a.id === s.mis.ricoId); if (r && r.vivo) { obiettivo = r; tipoOb = 'SCOUT'; testoOb = `SCOUT +${SURV.punti.ricognitore}`; } }
  }
  const marca = $('marca-obiettivo');
  if (obiettivo) {
    const dOb = Math.hypot(obiettivo.x - s.pos[0], obiettivo.y - s.pos[1], obiettivo.z - s.pos[2]);
    if (!amicaFreccia && (!vicino || dv > 2000)) { vicino = obiettivo; tipoV = tipoOb; dv = dOb; }
    const q = scena.proietta(obiettivo.x, obiettivo.y + 30, obiettivo.z);
    if (q.davanti && q.x > 0.04 && q.x < 0.96 && q.y > 0.12 && q.y < 0.9) { marca.hidden = false; marca.textContent = `${testoOb} · ${(dOb / 1000).toFixed(1)} KM`; marca.style.left = `${q.x * 100}%`; marca.style.top = `${q.y * 100}%`; }
    else marca.hidden = true;
  } else if (!marca.hidden) marca.hidden = true;
  if (vicino) {
    const p = scena.proietta(vicino.x, vicino.y, vicino.z);
    const dentro = p.davanti && p.x > 0.04 && p.x < 0.96 && p.y > 0.06 && p.y < 0.94;
    if (!dentro) {
      // direzione dal centro dello schermo; se il bersaglio è dietro si capovolge
      let vx = (p.x - 0.5) * w, vy = (p.y - 0.5) * h;
      if (!p.davanti) { vx = -vx; vy = -vy; if (Math.abs(vx) + Math.abs(vy) < 1) vy = h; }
      frecciaDati = { ang: Math.atan2(vy, vx), dist: dv, amica: amicaFreccia, tipo: tipoV };
    }
  }

  // minimappa, anemometro, bussola, altimetro e il collimatore con la tacca della cloche (hud.js). I segni sopra i
  // bersagli, l'anticipo e le barre della vita li disegna la scena in 3D (grafica/segni.js)
  strumenti.disegna(s, F, Math.max(0, s.pos[1] - s.suolo), true, clocheHud(), frecciaDati);

  // (16/12, N9) niente cartelli a schermo: i pericoli li dice la radio (priorità 0), una volta quando comincia
  const pericolo = s.passo < s.fermoFino ? '' : s.avvisoConfine ? (!s.arena ? 'confine' : s.rientro > 0 ? 'rientro' : 'confineArena') : s.avvisoSuolo ? 'suolo' : '';
  if (pericolo && pericolo !== pericoloVisto && modo === 'volo') radio.di(pericolo, tempo);
  pericoloVisto = pericolo;

  if (mostraInfo) {
    hud.debug.hidden = false;
    fps += ((1 / Math.max(1e-3, ultimoDt())) - fps) * 0.05;
    const i = scena.info(), tela = $('mondo'), chiusi = Object.keys(scala.chiusi(tempoVolo)).join(',');
    // riga 1: build, qualità, fotogrammi (ora · ultima finestra della scala), pixel per punto usati / dello schermo, gradino
    // riga 2: punti dello schermo e pixel disegnati davvero, bordi, risparmio, gradini chiusi, schermata Home
    scrivi('debug', `build ${$('versione').textContent}  ${qualita}  ${fps.toFixed(0)} fps (${fpsUltimo.toFixed(0)})  dpr ${dprAttuale}/${window.devicePixelRatio || 1}  g${gradino}/${SCALA.s.length - 1}` +
      `\n${window.innerWidth}×${window.innerHeight} pt → ${tela.width}×${tela.height} px  ${scena.bordi()}  risp ${scena.risparmio()}${chiusi ? `  chiusi ${chiusi}` : ''}${standalone ? '  home' : ''}` +
      `\ncalls ${i.chiamate}  tris ${(i.triangoli / 1000).toFixed(0)}k  step ${s.passo}  ${improntaStato(s)}` +
      `\ncmd ${ultimoComando.sx} ${ultimoComando.sy} ${ultimoComando.b}  ${comandi.stato.dispositivo}${rivedendo ? '  REPLAY' : ''}${attesa ? '  WAIT' : ''}`);
  }
}
let _ultimoOra = performance.now(), _dt = 1 / 60;
function ultimoDt() { const o = performance.now(); _dt = (o - _ultimoOra) / 1000; _ultimoOra = o; return _dt; }

// la visuale dell'ultima volta, ma mai il passaggio (è una ripresa: per volare serve un'altra visuale)
impostaVisuale(scena.viste.includes(pref.visuale) && pref.visuale !== 'passaggio' ? pref.visuale : 'dietro');
mostra('menu');
requestAnimationFrame(t => { ultimo = t; ciclo(t); });

// (6/12) la carriera anche nell'account di tornil.it, se c'è l'accesso (sincro.js). Se dall'account arriva altro (voli
// fatti su un altro dispositivo, un altro aereo scelto) il menu si ridisegna e, fuori dal volo, la vetrina cambia aereo
quandoSincro((st, cambiata) => {
  menu.salvataggio(st);
  if (!cambiata) return;
  menu.aggiorna();
  if (modo === 'menu' && scena && !apertura.inCorso()) scena.cambiaAereo(aereoScelto(leggiCarriera()));   // (10/12) non durante il trailer (P-51D)
});
avviaSincro();

// per le prove automatiche (Playwright): niente di questo cambia il gioco
window.__volo = { consigli, catenaMomenti, segmentoMontaggio: () => (montaggio ? montaggio.i : -1), forzaCamMezzi: on => { camMezziForza = false; fermaCamMezzi(); camMezziForza = camMezzi = !!on; if (!on) scena.cinepresa(null); }, camMezzi: () => camMezzi, nemicoVicino,
  replayCam,
  visuale: () => scena.visuale(), cambiaVisuale,
  // una visuale per nome, senza la scritta (le prove la usano anche per rimettere la camera dopo aver spostato l'aereo)
  impostaVisuale: v => impostaVisuale(v),
  suoni, killcam, suoniUI, audio,   // (16/12) la prova della musica (strumenti/prova-audio-musica-browser.mjs)
    partita: () => partita, modo: () => modo, registro: () => registro, salvato: () => salvato, inProva,
  modalita: () => modalita, scegliModalita, soloDogfight, menu,
  // (6/12) la campagna: una missione dal via, la carriera salvata
  vaiMissione, vaiScuola, filmato: k => avviaFilmato(k, () => {}), vuoleFilmato, scuola: () => scuolaCorrente, corrente: () => corrente, carriera: () => leggiCarriera(), epilogo: () => !!epilogo,
  impronta: () => improntaStato(partita), info: () => scena.info(), fps: () => ({ fps: fpsUltimo, dpr: dprAttuale, risparmio: scena.risparmio(), gradino, chiusi: scala.chiusi(tempoVolo), scala: SCALA.s }), risparmia: n => scena.risparmia(n), comandi, meteo: () => scena.meteo(), fulmine: () => scena.fulmineOra(),
  // (26/11) per fotografare gli effetti: scoppi, esplosioni e colpi disegnati dove si vuole (solo grafica)
  lampi: l => scena.lampi(l),
  naufraghiVisti: () => scena.naufraghiVisti(),
  naufraghiAttorno: (r, passo = partita.passo) => scena.naufraghiAttorno(passo, r),
  naufraghiProva: (x, z, passo = partita.passo) => scena.naufraghiProva(passo, x, z),   // (16/12) marinai in acqua e barca di soccorso, per le foto
  // (10/12) i rottami di Jolt: info() (stato, pezzi, ms), prova('aereo'|'relitto'|'edificio'|'mezzo'|'nave'|'schianto', x, y, z)
  rottami: () => scena.rottami(), provaRottami: (cosa, x, y, z) => scena.rottami().prova(cosa, x, y, z, partita),
  // un segnale della radio in un punto del mondo (solo grafica: anello, nome e freccia fuori schermo, vedi hud.js)
  segnala: (x, y, z, amico, testo, durata) => strumenti.segnala(x, y, z, amico, testo, durata),
  // (12/12) la chat della radio: con un elenco [[chi, frase, nemico]] la riempie subito (foto e prove), senza dà quante righe ha
  radio: elenco => (elenco ? radio.prova(elenco, tempo) : radio.righe()),
  // dove cade una freccia fuori schermo che punta nella direzione ang (prove: le frecce scansano la chat)
  freccia: ang => strumenti.posFreccia(innerWidth, innerHeight, ang),
};
