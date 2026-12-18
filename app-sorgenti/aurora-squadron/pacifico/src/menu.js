// Il menu del gioco (4/12, Davide: «il livello del gioco sta salendo molto, devi migliorare il menu» col modello di un
// menu da grande studio; poi «ovviamente prevede anche navigabilità all'interno del menu… ci devono essere varie
// opzioni»). Qui stanno le parti del menu che non sono il volo:
//   - il foglio che si apre sopra il menu, uno alla volta: briefing, comandi (una linguetta per dispositivo),
//     impostazioni (volo, video, audio), hangar, libretto del pilota, crediti
//   - (6/12) la campagna: i capitoli con le missioni e le loro stelle, il briefing di una missione, il debriefing a
//     fine missione (stelle, punti, trofei); la carriera vera sta in carriera.js
//   - l'hangar: gli aerei della carriera (uno da scegliere), con le prestazioni lette dalle regole della simulazione
//     (sim/volo.js, sim/nemici.js), non numeri scritti a mano
//   - il libretto del pilota: grado, punti, voli, trofei, il profilo (nome e nominativo) e il salvataggio su file
//   - le carte del campo di battaglia (le due modalità) e il radar: la carta cotta della minimappa (hud.js), con
//     l'arena, i contatti della partenza e il proprio aereo
//   - la navigazione con tastiera e gamepad (navigazione.js)
// Niente di questo entra nella simulazione né nel replay.

import { REGOLE, POTENZIAMENTI, AEREI, regoleDi } from './sim/volo.js';
import { NEMICI } from './sim/nemici.js';
import { ARENA, AREA } from './sim/mondo.js';
import { MISSIONI, MISSIONE, CAPITOLI, testoObiettivo, testoStella, arenaMissione, SOPRAVVIVENZA, SURV, punteggioSurv, MODIFICATORI } from './sim/missioni.js';
import { amica, GIAPPONE } from './squadre.js';
import { creaNavigazione } from './navigazione.js';
import { SCHEDA } from './aerei/index.js';
import {
  GRADI, ASSO, gradoDi, leggi, contaVolo, VOLO_MINIMO, CATALOGO, AEREO, statoAereo, aereoScelto, scegliAereo, rottaGiap, scegliRotta,
  stelleDi, stelleTotali, STELLE_MAX, missioniDi, stelleCapitolo, capitoloAperto, missioneAperta, prossimaMissione,
  missioneDopo, TROFEI, trofeo, cambiaProfilo, esporta, daFile, sostituisci, FILE_MAX, ROMANI, SBLOCCA_TUTTO,
  vistaDaGiocatore, impostaVistaGiocatore, daOspite, inProva, TOP_MAX, giornoSfida, modDelGiorno,
  MEDAGLIE, MEDAGLIA, paginaDiario, motivazione, sfideDi, sbloccato, LIVREE, missioniFatte, anteprimaSquadra,
} from './carriera.js';
import { nomeCompleto as nomeCompagno } from './squadriglia.js';
import { GREGARI_CAPITOLO } from './sim/gregari.js';
import { fronte as datiFronte, missioneConsigliata, PERSA_DA, isoleDi, cinegiornale } from './fronte.js';
import { nastrino, medagliaSvg, FORME_INSEGNA } from './medaglie-svg.js';
import { rigaNuovoPilota, collegaNuovoPilota } from './nuovo-pilota.js';
import { alaGuadagnate } from './scuola.js';
import * as preferiti from './preferiti.js';
import { carica as caricaUltimo } from './registro.js';
import { CARICHI, NASTRI, PILOTI, caricoDisponibile } from './sim/armi.js';
import { leggiHangar, scriviHangar } from './hangar.js';
import { campagnaAperta, statoSincro, avviaSincro, indirizzoAccesso } from './sincro.js';
import { applicaLato } from './missioni-lato.js';
import { giapponese, veste } from './lato.js';
import { comandanteSvg, parlaComandante, fraseComandante } from './comandante.js';
import { tieniAdattato } from './adatta-nome.js';   // (18/12) il nome lungo dell'aereo nell'hangar non si taglia più
import { t as tx } from './lingua.js';   // (16/12) i testi composti a pezzi o che non passano dal DOM

const $ = id => document.getElementById(id);

const PASSI_AL_SECONDO = 60;
// testo scritto dal giocatore (profilo, file caricati) dentro l'HTML del foglio: sempre con le entità
const esc = t => String(t).replace(/[&<>"']/g, ch => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[ch]));
const mille = n => Math.round(n).toLocaleString('en-US');
const tempoMissione = passi => { const t = passi / PASSI_AL_SECONDO, m = Math.floor(t / 60); return `${m}:${(t - m * 60).toFixed(1).padStart(4, '0')}`; };
// le stelle disegnate (piene o vuote): tre per missione
const STELLA = '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M12 2.2l2.9 6.3 6.9.7-5.2 4.6 1.5 6.8L12 17.1l-6 3.5 1.5-6.8L2.3 9.2l6.9-.7z"/></svg>';
// (6/12) le icone della mappa della campagna e della scala degli aerei: lucchetto, spunta, l'aereo «sei qui»
const LUCCHETTO = '<svg class="ico-lucchetto" viewBox="0 0 24 24" aria-hidden="true"><path d="M7.5 10.5V8a4.5 4.5 0 0 1 9 0v2.5"/><rect x="5" y="10.5" width="14" height="10" rx="2"/></svg>';
// (16/12) il sigillo delle sfide: un timbro tondo, pieno quando la sfida è presa
const SIGILLO = '<svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="12" r="9"/><path d="M7.5 12.5l3 3 6-6.5"/></svg>';
const SPUNTA = '<svg class="ico-spunta" viewBox="0 0 24 24" aria-hidden="true"><path d="M5 12.5l4.3 4.3L19 7.2"/></svg>';
const AEREINO = '<svg viewBox="0 0 32 32" aria-hidden="true"><path d="M16 2.5c1.3 0 2 1.4 2 3.4v6.4l11 5.3v3l-11-2.6v6l3.4 2.6v2.4L16 28l-5.4 1v-2.4l3.4-2.6v-6l-11 2.6v-3l11-5.3V5.9c0-2 .7-3.4 2-3.4z"/></svg>';
const stelle = (st, nuove = []) => `<span class="stelle" role="img" aria-label="${st.reduce((a, b) => a + b, 0)} of 3 stars">${st.map((x, i) => `<i class="${x ? 'piena' : ''}${nuove[i] ? ' nuova' : ''}">${STELLA}</i>`).join('')}</span>`;

function insegna(g) {
  const [chiaro, scuro] = g.colore;
  const grad = `<defs><linearGradient id="ins-${g.insegna}-${chiaro.slice(1)}" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="${chiaro}"/><stop offset="1" stop-color="${scuro}"/></linearGradient></defs>`;
  const f = `fill="url(#ins-${g.insegna}-${chiaro.slice(1)})" stroke="#111" stroke-width=".7"`;
  const corpo = `<path d="${FORME_INSEGNA[g.insegna]}" ${f} stroke-linejoin="round"/>`;
  return `<svg viewBox="0 0 24 24">${grad}${corpo}</svg>`;
}

const minuscolo = t => t.charAt(0) + t.slice(1).toLowerCase();
function tempoVolo(s) {
  const m = Math.floor(s / 60);
  return m < 60 ? `${m} min` : `${Math.floor(m / 60)} h ${String(m % 60).padStart(2, '0')} min`;
}

const NOTE = {
  // la quota di partenza dalla simulazione (4/12 sera: il Dogfight parte vicino al tetto, OPEN BATTLE a metà)
  dogfight: `A few Zeros at a time, a small arena over the lagoon. You start at ${ARENA.quota.toLocaleString('en-US')}\u00a0m. No bombers, no flak.`,
  esplora: `The whole map: the enemy island, fleets at sea, bombers and flak. You start at ${REGOLE.quotaPartenza.toLocaleString('en-US')}\u00a0m.`,
};
// (16/12) i testi con «Zero» dalla parte del Giappone parlano del nemico giusto (lato.js)
const dalLato = t => (giapponese(aereoScelto(leggi())) ? veste(t) : t);
const SOTTO_VIA = { dogfight: 'DOGFIGHT', esplora: 'OPEN BATTLE' };

// ---- numeri veri della simulazione, già nelle unità di chi legge ----
const kmh = ms => Math.round(ms * 3.6);
const gradiS = r => Math.round(r * 180 / Math.PI);
const colpiAlSecondo = c => PASSI_AL_SECONDO / c;
const DUREZZA_ZERO = NEMICI.scudoZero + NEMICI.saluteZero;
const PORTATA_KM = Math.round(REGOLE.velColpo * REGOLE.vitaColpo / PASSI_AL_SECONDO / 100) / 10;

/**
 * modo()     → 'menu' | 'volo' | 'pausa' | 'fine' (main.js)
 * start()    → START del gamepad: in volo la pausa, nel menu FLY, in pausa RESUME
 * indietro() → B del gamepad senza foglio aperto (in pausa riprende)
 * padUsato() → il primo uso del gamepad nel menu (main.js lo dice ai comandi: niente attesa del clic)
 * musica()   → il tasto M a foglio aperto: musica accesa o spenta (main.js, 5/12)
 * vola(id)   → (6/12) parte la missione `id` della campagna (main.js, vaiMissione)
 * pronto()   → il via è acceso (gli aerei sono arrivati): FLY MISSION si può premere
 * nuovoPilota() / tornaPilota() → (15/12, N1) i pulsanti NEW PILOT e BACK TO MY RECORD del foglio del pilota (main.js)
 */
export function creaMenu({ modo = () => 'menu', soloDogfight = false, start = () => {}, indietro = () => {}, padUsato = () => {}, musica = () => {}, vola = () => {}, pronto = () => true, aereo = () => {}, vetrina = () => {}, scuola = () => {}, nuovoPilota = () => {}, tornaPilota = () => {}, orbita = () => {}, carico = () => {}, livrea = () => {}, grado = () => {}, telescrivente = () => {}, bacheca = () => {} } = {}) {
  // ---- il foglio: briefing, comandi, impostazioni, hangar, pilota, crediti ----
  const foglio = $('foglio'), titolo = $('foglio-titolo'), chiudiBtn = $('foglio-chiudi');
  const piastra = foglio.querySelector('.piastra'), corpo = foglio.querySelector('.corpo-foglio');
  const linguette = $('linguette'), radiceMenu = document.querySelector('.menu'), comandiMenu = document.querySelector('.comandi-m');
  const TITOLI = {
    briefing: 'MISSION BRIEFING', comandi: 'CONTROLS', opzioni: 'SETTINGS', hangar: 'HANGAR',
    pilota: 'PILOT RECORD', crediti: 'CREDITS · MODELS, MUSIC, LICENSES', lascia: 'LEAVE THE MISSION?',
    campagna: 'CAMPAIGN', fronte: 'THE PACIFIC FRONT', missione: 'MISSION', carico: 'LOADOUT', debriefing: 'DEBRIEFING', accedi: 'CAMPAIGN · SIGN IN', scuola: 'EARN YOUR WINGS', sopravvivenza: 'SURVIVAL',
  };
  // le pagine che si riempiono quando si aprono (numeri della carriera che cambiano a ogni volo)
  const riempi = {};
  let daDove = null;
  const aperto = () => !foglio.hidden;
  // (6/12 pom.) l'hangar a tutto schermo (sotto, apriGarage): sta sotto il foglio, sopra il menu
  const garage = $('garage');
  const garageAperto = () => !garage.hidden;
  // nell'hangar ← → (e A D) passano da un aereo all'altro, come nei garage dei giochi di corse; su e giù restano alla
  // navigazione. Questo ascolto va prima di quello della navigazione, che altrimenti sposterebbe la scelta tra i pulsanti
  window.addEventListener('keydown', e => {
    if (aperto() || !garageAperto() || e.ctrlKey || e.metaKey || e.altKey) return;
    const verso = { ArrowLeft: -1, KeyA: -1, ArrowRight: 1, KeyD: 1 }[e.code];
    if (!verso) return;
    e.preventDefault(); e.stopImmediatePropagation();
    if (!e.repeat) giraGarage(verso);
  }, true);

  // la navigazione (frecce, WASD, gamepad): il suo ascolto dei tasti va prima di quello del foglio, qui sotto
  const nav = creaNavigazione({
    // l'hangar conta come un foglio (B e Esc lo chiudono) con le linguette (LB/RB e Q/E cambiano aereo)
    strato: () => (aperto()
      ? { radice: piastra, foglio: true, linguette: !linguette.hidden, guida: piastra }
      : garageAperto() ? { radice: garage, foglio: true, linguette: true, guida: $('g-guida') }
        : { radice: radiceMenu, foglio: false, linguette: false, guida: comandiMenu }),
    base: () => {
      if (!aperto() && garageAperto()) return $('g-via').disabled ? $('g-chiudi') : $('g-via');
      if (aperto()) return linguette.querySelector('[aria-selected=true]') || sezione(foglio.dataset.pagina)?.querySelector('[data-scheda]:not([hidden]) :is(input, select), :scope > :is(input, select), [data-base]') || chiudiBtn;
      return modo() === 'pausa' ? $('riprendi') : $('vai');
    },
    linguetta: verso => cambiaLinguetta(verso),
    chiudi: () => chiudi(),
    modo, start, indietro, padUsato,
  });

  // ---- le linguette: una per ogni parte [data-scheda] della pagina aperta ----
  const ultimaScheda = {};
  // la sezione della pagina: attenzione, anche #foglio porta data-pagina, quindi «[data-pagina=x] [data-scheda]»
  // da solo prenderebbe le parti di TUTTE le pagine; si cerca la <section> per nome
  const sezione = pagina => corpo.querySelector(`section[data-pagina="${pagina}"]`);
  const parti = pagina => [...(sezione(pagina)?.querySelectorAll('[data-scheda]') || [])];
  function preparaLinguette(pagina, scelta) {
    const lista = parti(pagina);
    linguette.replaceChildren();
    linguette.hidden = !lista.length;
    if (!lista.length) return;
    linguette.setAttribute('aria-label', TITOLI[pagina]);
    for (const p of lista) {
      const b = document.createElement('button');
      b.type = 'button'; b.className = 'linguetta'; b.setAttribute('role', 'tab');
      b.dataset.scheda = p.dataset.scheda;
      // un titolo lungo ha anche la forma breve (data-breve) per i telefoni in verticale: il CSS mostra l'una o l'altra
      if (p.dataset.breve) {
        const lungo = document.createElement('span'), breve = document.createElement('span');
        lungo.className = 'l-lungo'; lungo.textContent = p.dataset.titolo;
        breve.className = 'l-breve'; breve.textContent = p.dataset.breve;
        b.append(lungo, breve);
      } else b.textContent = p.dataset.titolo;
      b.addEventListener('click', () => mostraScheda(pagina, p.dataset.scheda));
      // con frecce o gamepad la linguetta scelta si apre subito (col tasto Tab si apre premendola)
      b.addEventListener('focus', () => { if (nav.naviga()) mostraScheda(pagina, p.dataset.scheda); });
      linguette.append(b);
    }
    const nome = lista.some(p => p.dataset.scheda === scelta) ? scelta : lista.some(p => p.dataset.scheda === ultimaScheda[pagina]) ? ultimaScheda[pagina] : lista[0].dataset.scheda;
    mostraScheda(pagina, nome);
  }
  function mostraScheda(pagina, nome) {
    if (ultimaScheda[pagina] === nome && foglio.dataset.scheda === nome) return;
    ultimaScheda[pagina] = nome; foglio.dataset.scheda = nome;
    for (const p of parti(pagina)) p.hidden = p.dataset.scheda !== nome;
    for (const b of linguette.children) b.setAttribute('aria-selected', String(b.dataset.scheda === nome));
    corpo.scrollTop = 0;
    nav.aggiornaGuida();
  }
  function cambiaLinguetta(verso) {
    if (!aperto()) { if (garageAperto()) giraGarage(verso); return; }
    const tutte = [...linguette.children];
    if (!tutte.length) return;
    let i = tutte.findIndex(b => b.getAttribute('aria-selected') === 'true');
    i = (i + verso + tutte.length) % tutte.length;
    mostraScheda(foglio.dataset.pagina, tutte[i].dataset.scheda);
    nav.scegli(tutte[i]);
  }
  // i comandi si aprono sul dispositivo in uso: gamepad collegato, schermo a tocco, o tastiera e mouse
  function schedaComandi() {
    const pads = navigator.getGamepads ? [...navigator.getGamepads()].filter(p => p && p.connected) : [];
    if (pads.length) return 'pad';
    return matchMedia('(pointer: coarse)').matches ? 'tocco' : 'tasti';
  }

  // opzioni: { scheda } la linguetta da aprire, più quello che serve alla pagina (la missione del briefing...)
  function apri(pagina, opzioni = {}) {
    if (!TITOLI[pagina]) return;
    // (6/12, Davide: «Campagna solo con account») senza account la campagna non si apre: c'è la pagina che lo spiega
    // e porta all'accesso (sotto, riempi.accedi)
    if ((pagina === 'campagna' || pagina === 'missione' || pagina === 'fronte') && !campagnaAperta()) pagina = 'accedi';
    applicaLato(giapponese(aereoScelto(leggi())));   // (regole 66) le missioni dalla parte del Giappone: altri nomi, testi e luoghi
    if (!aperto()) daDove = document.activeElement;
    foglio.dataset.pagina = pagina;
    titolo.textContent = TITOLI[pagina];
    const da = riempi[pagina]?.(opzioni);
    if (da?.titolo) titolo.textContent = da.titolo;
    // (16/12) da una pagina all'altra con il foglio già aperto (campagna → briefing → debriefing...): la pagina scivola dentro
    const eraAperto = !foglio.hidden;
    foglio.hidden = false;
    if (eraAperto) { corpo.classList.remove('cambia'); void corpo.offsetWidth; corpo.classList.add('cambia'); }
    delete foglio.dataset.scheda;
    preparaLinguette(pagina, opzioni.scheda || da?.scheda || (pagina === 'comandi' ? schedaComandi() : null));
    corpo.scrollTop = 0;
    // chi naviga coi tasti trova accesa la voce di base della pagina (FLY MISSION...), la linguetta o la prima voce;
    // per gli altri il fuoco va su CHIUDI
    const primo = sezione(pagina)?.querySelector('[data-base]:not(:disabled)') || linguette.querySelector('[aria-selected=true]') || sezione(pagina)?.querySelector(':is(input, select), [data-base]');
    if (nav.naviga() && primo) nav.scegli(primo);
    else chiudiBtn.focus({ preventScroll: true });
    nav.entra();
  }
  function chiudi() {
    if (!aperto()) { if (garageAperto()) escGarage(); return; }
    foglio.hidden = true;
    linguette.hidden = true;
    // (6/12 pom.) i dettagli aperti dall'hangar: si torna all'hangar, sull'aereo scelto se nel foglio se n'è scelto un altro
    if (garageAperto()) tornaAlGarage();
    if (daDove && document.contains(daDove) && daDove.offsetParent !== null) daDove.focus({ preventScroll: true });
    daDove = null;
    nav.entra();
  }
  // in volo non resta aperto niente: né il foglio né l'hangar
  function chiudiTutto() {
    if (aperto()) { foglio.hidden = true; linguette.hidden = true; daDove = null; }
    chiudiGarage();
  }
  for (const b of document.querySelectorAll('[data-foglio]')) {
    b.addEventListener('click', () => apri(b.dataset.foglio));
    // le schede apribili (hangar, pilota) non sono pulsanti veri: anche Spazio le apre (Invio lo fa navigazione.js)
    if (b.getAttribute('role') === 'button') {
      b.addEventListener('keydown', e => { if (e.code === 'Space') { e.preventDefault(); apri(b.dataset.foglio); } });
    }
  }
  for (const b of document.querySelectorAll('[data-garage]')) {
    b.addEventListener('click', () => apriGarage({ tipo: b.dataset.garage }));
    if (b.getAttribute('role') === 'button') {
      b.addEventListener('keydown', e => { if (e.code === 'Space') { e.preventDefault(); apriGarage({ tipo: b.dataset.garage }); } });
    }
  }
  chiudiBtn.addEventListener('click', chiudi);
  // la conferma per lasciare il volo (dalla pausa, MAIN MENU): MAIN MENU lo fa main.js, STAY chiude il foglio e si resta
  // in pausa. Il testo coi numeri veri del libretto
  // (il testo coi numeri veri del libretto lo scrive salvataggio(), più sotto: senza account il volo non si salva)
  $('lascia-no').addEventListener('click', chiudi);
  const scrive = el => !!el?.matches?.('input[type=text], textarea');
  // un tocco fuori dalla piastra la chiude
  foglio.addEventListener('click', e => { if (e.target === foglio) chiudi(); });
  // a foglio aperto i tasti del gioco (Invio = FLY, Esc = riprendi, V, C, F...) non arrivano a main.js: Esc chiude il
  // foglio e basta. I tasti fanno comunque il loro lavoro dentro il foglio (Tab, Invio e Spazio sui pulsanti)
  window.addEventListener('keydown', e => {
    if (!aperto() && !garageAperto()) return;
    if (e.code === 'Escape') { e.preventDefault(); chiudi(); }
    // M accende e spegne la musica anche qui; preventDefault: su un elenco a discesa M sceglierebbe la voce che comincia
    // con M (Medium della qualità, che ricarica il gioco)
    if (e.code === 'KeyM' && !e.repeat && !e.ctrlKey && !e.metaKey && !e.altKey && !scrive(e.target)) { e.preventDefault(); musica(); }
    // Invio in una casella di testo la salva (il suo «change»; qui sotto il tasto non arriva più alla casella)
    if ((e.code === 'Enter' || e.code === 'NumpadEnter') && scrive(e.target)) { e.preventDefault(); e.target.dispatchEvent(new Event('change')); }
    if (e.code !== 'Tab') e.stopImmediatePropagation();
  }, true);

  // ---- (6/12) la build di prova: tutto aperto (SBLOCCA_TUTTO), e la «vista giocatore» per vedere campagna e hangar coi
  // blocchi veri, come li vedrà chi gioca (carriera.js). La riga c'è solo con l'interruttore acceso ----
  function rigaProva() {
    if (!SBLOCCA_TUTTO) return '';
    // (15/12, N1) col pilota di prova i blocchi sono già quelli veri: niente interruttore, solo il segno
    if (inProva()) return '<div class="prova-riga"><span class="c-prova vera">TEST PILOT · REAL LOCKS · NOTHING IS SAVED</span></div>';
    const g = vistaDaGiocatore();
    return `<div class="prova-riga"><span class="c-prova${g ? ' vera' : ''}">${g ? 'PLAYER VIEW · REAL LOCKS' : 'TEST BUILD · EVERYTHING OPEN'}</span>`
      + `<button type="button" class="vista-btn" data-vista aria-pressed="${g}">${g ? 'BACK TO TEST BUILD' : 'SEE IT AS A PLAYER'}</button></div>`;
  }
  function collegaProva(radice, pagina, opzioni = () => ({})) {
    radice.querySelector('[data-vista]')?.addEventListener('click', () => {
      impostaVistaGiocatore(!vistaDaGiocatore());
      aereo(aereoScelto(leggi()));   // coi blocchi veri un aereo non ancora sbloccato lascia il posto al P-51D (e torna dopo)
      mostraHangar(); aggiornaScelta();
      apri(pagina, opzioni());
      const b = sezione(pagina)?.querySelector('[data-vista]');
      if (b && nav.naviga()) nav.scegli(b);
    });
  }

  // ---- l'hangar (6/12: gli aerei della carriera). Numeri veri: le regole del volo di ogni aereo (regoleDi) ----
  // la barra è piena a un valore di riferimento (il massimo di un caccia dell'epoca, più o meno): il numero è quello vero
  const fuocoMin = colpiAlSecondo(POTENZIAMENTI[0].cadenza), fuocoMax = colpiAlSecondo(POTENZIAMENTI[POTENZIAMENTI.length - 1].cadenza);
  const barre = (contenitore, righe) => {
    contenitore.innerHTML = righe.map(([n, , , testo], i) => `<div><dt>${n}</dt><span class="barra"><i data-r="${i}"></i></span><dd>${testo(righe[i][1])}</dd></div>`).join('');
    for (const i of contenitore.querySelectorAll('i[data-r]')) { const r = righe[+i.dataset.r]; i.style.setProperty('--v', Math.min(1, r[1] / r[2]).toFixed(3)); }
  };
  // le lunghezze delle barre si scrivono dal codice (CSSOM): la CSP del sito non accetta style="…" nell'HTML
  const lunghezze = radice => { for (const i of radice.querySelectorAll('i[data-v]')) i.style.setProperty('--v', i.dataset.v); };
  // le prestazioni di un aereo, dalle sue regole: velocità, virata, beccheggio, potenza di fuoco, quanto danno prende
  const prestazioni = id => {
    const R = regoleDi(id), f = AEREI[id];
    return [
      ['CRUISE', kmh(R.velCrociera), 720, v => `${v} km/h`],
      ['BOOST', kmh(R.velTurbo), 720, v => `${v} km/h`],
      ['TOP SPEED', kmh(R.velMax), 720, v => `${v} km/h`],
      ['TURN', gradiS(R.virata), 100, v => `${v}°/s`],
      ['PITCH', gradiS(R.rateBeccheggio), 100, v => `${v}°/s`],
      ['FIREPOWER', f.danno, 1.6, v => `×${v.toFixed(2).replace(/0$/, '')}`],
      ['ARMOR', 1 / f.corazza, 1.8, () => `takes ${Math.round(f.corazza * 100)}%`],
    ];
  };
  // la scheda nel menu (schermi larghi): l'aereo scelto e le sue barre principali
  function mostraHangar() {
    const c = leggi(), id = aereoScelto(c), R = regoleDi(id);
    $('hangar-nome').textContent = AEREO[id].nome;
    barre($('hangar-dati'), [
      ['SPEED', R.velMax * 3.6, 720, v => `${Math.round(v)} km/h`],
      ['TURN', gradiS(R.virata), 100, v => `${Math.round(v)}°/s`],
      ['PITCH', gradiS(R.rateBeccheggio), 100, v => `${Math.round(v)}°/s`],
      ['FIRE RATE', fuocoMax, 20, () => `${Math.round(fuocoMin)}–${Math.round(fuocoMax)}/s`],
    ]);
    const soglie = POTENZIAMENTI.slice(1).map(p => p.da);
    $('hangar-nota').textContent = `.50 cal guns, ${REGOLE.velColpo} m/s. Guns upgrade at ${soglie.join(tx(' and '))} victories in a flight.`;
    // (6/12) il prossimo aereo coi punti veri della carriera (anche nella build di prova: la barra dice quanto manca)
    const dopo = CATALOGO.find(a => a.tipo === 'punti' && c.punti < a.punti);
    const da = Math.max(0, ...CATALOGO.filter(a => a.tipo !== 'premium' && a.punti <= c.punti).map(a => a.punti));
    $('hangar-prossimo-t').textContent = dopo ? `NEXT · ${dopo.breve} at ${mille(dopo.punti)} pts · ${mille(dopo.punti - c.punti)} to go` : 'ALL FIGHTERS UNLOCKED';
    $('hangar-prossimo-b').style.setProperty('--v', (dopo ? (c.punti - da) / (dopo.punti - da) : 1).toFixed(3));
  }
  // (6/12, Davide: «la scelta dell'aereo che funziona tipo la campagna: se non accumuli crediti non puoi proseguire con
  // l'aereo migliore») la scala degli aerei in cima all'hangar: P-51D → F4U → P-38 → P-47, le soglie in punti (i crediti
  // della carriera), la barra fin dove si è arrivati, il lucchetto su quelli ancora chiusi. Una tappa apre la sua linguetta
  function scalaAerei(c, mio) {
    const lista = CATALOGO.filter(a => a.tipo !== 'premium');
    // tacche alla stessa distanza, la barra si riempie a tratti tra una soglia e la prossima
    let pos = lista.length - 1;
    for (let i = 0; i + 1 < lista.length; i++) {
      const a = lista[i].punti, b = lista[i + 1].punti;
      if (c.punti < b) { pos = i + Math.max(0, (c.punti - a) / (b - a)); break; }
    }
    const quota = lista.length > 1 ? pos / (lista.length - 1) : 1;
    const tappe = lista.map((a, i) => {
      const st = statoAereo(c, a.id), vero = a.tipo === 'free' || c.punti >= a.punti;
      const classe = `${vero ? 'presa' : st.prova ? 'prova' : 'chiusa'}${a.id === mio ? ' scelta' : ''}`;
      const stato = vero ? 'unlocked' : st.prova ? `open for testing, normally ${mille(a.punti)} points` : `locked, ${mille(a.punti)} points`;
      return `<button type="button" class="tappa-a ${classe}" data-tappa="${a.id}" data-l="${(i / Math.max(1, lista.length - 1)).toFixed(4)}" aria-label="${a.nome}: ${stato}">`
        + `<span class="ta-tondo">${vero ? SPUNTA : LUCCHETTO}</span><b>${a.breve}</b><small>${a.punti ? `${mille(a.punti)}` : 'FREE'}</small></button>`;
    }).join('');
    const dopo = lista.find(a => c.punti < a.punti);
    return `<div class="scala-aerei">
      <div class="sa-testa"><span>CAREER POINTS <b>${mille(c.punti)}</b></span><span>${dopo ? `<b>${mille(dopo.punti - c.punti)}</b> to the ${dopo.breve}` : 'Every fighter unlocked'}</span></div>
      <div class="sa-pista"><span class="sa-binario"><i data-v="${quota.toFixed(3)}"></i></span><span class="sa-tu" data-l="${quota.toFixed(4)}">YOU</span>${tappe}</div>
    </div>`;
  }
  // lo stato di un aereo in parole: l'etichetta (testata), il pulsante e la nota sotto
  function statoInParole(c, a) {
    const st = statoAereo(c, a.id), scelto = aereoScelto(c) === a.id;
    if (st.stato === 'unavailable') return { etichetta: 'IN THE WORKSHOP', classe: 'officina', bottone: 'NOT READY YET', puo: false,
      nota: `In the workshop: its glass canopy and pilot are still being built. It flies in a coming update${a.tipo === 'punti' ? `, and unlocks at ${mille(a.punti)} points` : ''}.` };
    if (scelto) return { etichetta: 'YOUR FIGHTER', classe: 'scelto', bottone: 'SELECTED', puo: false, nota: '' };
    if (st.stato === 'free') return { etichetta: 'FREE', classe: 'libero', bottone: `FLY THE ${a.breve}`, puo: true, nota: '' };
    if (st.stato === 'owned') return { etichetta: 'UNLOCKED', classe: 'libero', bottone: `FLY THE ${a.breve}`, puo: true, nota: `Unlocked with ${mille(a.punti)} points.` };
    if (st.prova) return { etichetta: 'OPEN FOR TESTING', classe: 'prova', bottone: `FLY THE ${a.breve}`, puo: true, nota: `Open for testing. In the full game it unlocks at ${mille(a.punti)} points: you have ${mille(c.punti)}.` };
    return { etichetta: `LOCKED · ${mille(a.punti)} PTS`, classe: 'chiuso', bottone: `${mille(st.manca)} PTS TO GO`, puo: false, nota: `Unlocks at ${mille(a.punti)} points: you have ${mille(c.punti)}.` };
  }
  // il foglio: una linguetta per aereo, più quella del nemico (armi e confronto con lo Zero, per l'aereo scelto)
  riempi.hangar = () => {
    const h = $('hangar-foglio'), c = leggi(), mio = aereoScelto(c), f = AEREI[mio];
    const aerei = CATALOGO.map(a => {
      const p = statoInParole(c, a);
      return `<div data-scheda="${a.id}" data-titolo="${a.breve}">
        <div class="h-testa"><b>${a.nome}</b><small class="h-stato ${p.classe}">${p.etichetta}</small></div>
        <p class="h-testo">${a.testo}</p>
        <h3>PERFORMANCE</h3>
        <dl class="dati grande" data-prestazioni="${a.id}"></dl>
        <div class="h-azione"><button type="button" class="m-btn${p.puo ? ' scegli' : ''}" data-ico="elica" data-aereo="${a.id}"${p.puo ? ' data-base' : ' disabled'}>${p.bottone}</button></div>
        ${p.nota ? `<p class="nota">${p.nota}</p>` : ''}
      </div>`;
    }).join('');
    const armi = POTENZIAMENTI.map((p, i) => `<tr><th>${ROMANI[i]}</th><td>${p.da}</td><td>${Math.round(p.danno * f.danno * 10) / 10}</td><td>${Math.round(colpiAlSecondo(p.cadenza))}/s</td><td>${Math.ceil(DUREZZA_ZERO / (p.danno * f.danno))}</td></tr>`).join('');
    // il confronto: due barre per riga (il nostro blu, lo Zero rosso), piene al più grande dei due
    const R = regoleDi(mio);
    const CONFRONTO = [
      ['CRUISE', kmh(R.velCrociera), kmh(NEMICI.velZero), 'km/h'],
      ['FULL THROTTLE', kmh(R.velTurbo), kmh(NEMICI.velFuga), 'km/h'],
      ['TURN RATE', gradiS(R.virata), gradiS(NEMICI.virataZero), '°/s'],
    ];
    const confronto = CONFRONTO.map(([n, a, b, u]) => {
      const m = Math.max(a, b);
      return `<div class="vs-riga"><dt>${n}</dt><dd><span class="vs-barra noi"><i data-v="${(a / m).toFixed(3)}"></i></span><b>${a} ${u}</b></dd>`
        + `<dd><span class="vs-barra loro"><i data-v="${(b / m).toFixed(3)}"></i></span><b>${b} ${u}</b></dd></div>`;
    }).join('');
    const breve = AEREO[mio].breve;
    // (16/12) dalla parte del Giappone (lato.js) il nemico è americano: stesse cifre, altro nome
    const V = giapponese(mio) ? veste : t => t, nomeNemico = giapponese(mio) ? 'F4F Wildcat' : 'A6M Zero';
    h.innerHTML = `${rigaProva()}${scalaAerei(c, mio)}${aerei}
      <div data-scheda="nemico" data-titolo="GUNS &amp; ENEMY" data-breve="ENEMY">
        <p class="nota">.50 cal guns: rounds leave at ${REGOLE.velColpo} m/s, reach about ${PORTATA_KM} km and drop with gravity, so far targets need a lead. Highest altitude ${REGOLE.tetto.toLocaleString('en-US')} m.</p>
        <h3>GUN UPGRADES <small>${breve}, victories in one flight</small></h3>
        <table class="armi">
          <thead><tr><th>LEVEL</th><th>FROM</th><th>DAMAGE</th><th>RATE</th><th>${V('HITS TO DOWN A ZERO')}</th></tr></thead>
          <tbody>${armi}</tbody>
        </table>
        <h3>KNOW YOUR ENEMY <small>${breve} <i class="pallino noi"></i> · ${nomeNemico} <i class="pallino loro"></i></small></h3>
        <dl class="vs">${confronto}</dl>
        <p class="nota">${V(`A Zero soaks up ${DUREZZA_ZERO} damage: ${NEMICI.scudoZero} of armor, then ${NEMICI.saluteZero} of hull. It cruises faster than you, so use your boost, and turn inside it. Zeros only fire from close in, under ${NEMICI.portataZero} m, with you in front of their nose. On Easy they hit you little and never shoot you down; on Hard they attack longer, more often and more accurately, and they can.`)}</p>
      </div>`;
    for (const d of h.querySelectorAll('[data-prestazioni]')) barre(d, prestazioni(d.dataset.prestazioni));
    lunghezze(h);
    for (const el of h.querySelectorAll('.sa-pista [data-l]')) el.style.left = `${(+el.dataset.l * 100).toFixed(2)}%`;
    for (const b of h.querySelectorAll('[data-tappa]')) b.addEventListener('click', () => mostraScheda('hangar', b.dataset.tappa));
    collegaProva(h, 'hangar', () => ({ scheda: ultimaScheda.hangar }));
    for (const b of h.querySelectorAll('button[data-aereo]')) b.addEventListener('click', () => {
      if (!scegliAereo(b.dataset.aereo)) return;
      aereo(b.dataset.aereo);   // main.js: la scena carica e mostra l'aereo scelto
      mostraHangar(); mostraPilota(); aggiornaScelta();
      apri('hangar', { scheda: b.dataset.aereo });   // si ridisegna: SELECTED su questo, FLY THE ... sugli altri
    });
    return { scheda: mio };
  };
  mostraHangar();

  // ---- (6/12 pom.) l'hangar a tutto schermo. Davide: «quando entri nella campagna devi anche vedere l'aereo che hai
  // comprato al momento nell'hangar, un po' come Need for Speed; poi una volta che hai sbloccato altri aerei te li puoi
  // scegliere anche nella partita singola, nel dogfight o nel free fly». Il menu sparisce, l'aereo vero gira grande nel
  // posto libero (main.js, posaVetrina: #garage-posto), le frecce passano da un aereo all'altro. Uno che si può usare
  // diventa subito il tuo (come nei garage dei giochi di corse); uno ancora chiuso si guarda soltanto, col lucchetto e i
  // punti che mancano, e uscendo torna il tuo. Si entra da CAMPAIGN (poi la mappa), da HANGAR (poi FLY nella modalità
  // scelta) e dal briefing (poi di nuovo il briefing). DETAILS apre il foglio dell'hangar sopra ----
  let gQui = 0, gDa = { tipo: 'menu' }, gFuoco = null, gPrima = null;
  const indiceDi = id => Math.max(0, CATALOGO.findIndex(a => a.id === id));
  // le cinque barre che contano per scegliere (le stesse del foglio dell'hangar, senza crociera e boost)
  const BARRE_GARAGE = ['TOP SPEED', 'TURN', 'PITCH', 'FIREPOWER', 'ARMOR'];
  function apriGarage(da = { tipo: 'menu' }) {
    if (da.tipo === 'campagna' && !campagnaAperta()) { apri('accedi'); return; }
    if (aperto()) { foglio.hidden = true; linguette.hidden = true; daDove = null; }
    if (!garageAperto()) gFuoco = document.activeElement;
    gDa = da;
    gAnte = false;   // si entra con l'aereo pulito: il carico si vede dopo averlo scelto
    gQui = indiceDi(aereoScelto(leggi()));
    garage.hidden = false;
    document.body.classList.add('in-garage');
    disegnaGarage();
    vetrina();   // main.js: l'aereo nel posto libero dell'hangar
    const via = $('g-via');
    if (nav.naviga()) nav.scegli(via.disabled ? $('g-chiudi') : via);
    else $('g-chiudi').focus({ preventScroll: true });
    nav.entra();
  }
  // (16/12) la bacheca delle medaglie al posto dell'aereo nell'hangar: il pulsante MEDALS la accende e la spegne
  let bachecaOn = false;
  function impostaBacheca(si) {
    if (bachecaOn === !!si) return;
    bachecaOn = !!si;
    const c = leggi();
    bacheca(si ? MEDAGLIE.map(m => ({ metallo: m.metallo, nastro: m.nastro, croce: !!m.croce, cuore: !!m.cuore, stella: !!m.stella, preso: !!c.medaglie[m.id] })) : null);
    const b = $('g-bacheca');
    if (b) { b.textContent = si ? 'THE PLANE' : 'MEDALS'; b.setAttribute('aria-pressed', String(!!si)); }
  }
  $('g-bacheca').addEventListener('click', () => impostaBacheca(!bachecaOn));
  function chiudiGarage() {
    if (!garageAperto()) return;
    impostaBacheca(false);
    garage.hidden = true;
    document.body.classList.remove('in-garage');
    gAnte = false; anteprimaArmi();   // fuori dall'hangar l'aereo è di nuovo pulito
    aereo(aereoScelto(leggi()));   // un aereo chiuso guardato e basta lascia il posto al tuo
    vetrina();
    mostraHangar(); aggiornaScelta();
    if (gFuoco && document.contains(gFuoco) && gFuoco.offsetParent !== null) gFuoco.focus({ preventScroll: true });
    gFuoco = null;
    nav.entra();
  }
  // CHIUDI, Esc e B: dal briefing si torna al briefing, dagli altri al menu
  function escGarage() {
    const da = gDa;
    chiudiGarage();
    if (da.tipo === 'briefing') apri('missione', { id: da.id });
  }
  // il pulsante grande: la mappa della campagna, il briefing, o il via nella modalità scelta (in pausa: torna alla pausa)
  function viaGarage() {
    const da = gDa;
    if (da.tipo === 'campagna') { chiudiGarage(); apri('campagna'); return; }
    if (da.tipo === 'briefing') { chiudiGarage(); apri('missione', { id: da.id }); return; }
    if (modo() === 'pausa') { chiudiGarage(); return; }
    if (!pronto()) return;
    chiudiGarage();
    start();
  }
  function giraGarage(verso) {
    if (!garageAperto()) return;
    impostaBacheca(false);
    gQui = (gQui + verso + CATALOGO.length) % CATALOGO.length;
    const a = CATALOGO[gQui];
    if (statoAereo(leggi(), a.id).usabile) scegliAereo(a.id);
    aereo(a.id, verso);   // (18/12) nell'hangar 3D l'aereo di prima esce dal lato verso cui si va
    disegnaGarage();
  }
  // tornando dai dettagli: se lì si è scelto un altro aereo l'hangar passa a quello, se no resta dov'era
  function tornaAlGarage() {
    const mio = aereoScelto(leggi());
    if (gPrima && mio !== gPrima) { gQui = indiceDi(mio); aereo(mio); }
    gPrima = null;
    disegnaGarage();
  }
  // (18/12, Davide: «l'hangar è una scena 3D in cui personalizzi l'aereo») la vernice: una fila di campioni sotto lo stato. Ne tocchi uno e l'aereo
  // nella sala prende subito la tinta (scena.impostaLivrea). Le chiuse hanno il lucchetto e dicono cosa serve (grado o medaglia, carriera.js, sbloccato)
  function disegnaLivree() {
    const el = $('g-livree');
    if (!el) return;
    const h = leggiHangar(), car = leggi();
    el.innerHTML = `<small>PAINT</small>${LIVREE.map(l => {
      const sb = sbloccato(car, 'livrea', l.id), acceso = h.livrea === l.id, nome = tx(l.nome);
      return `<button type="button" class="g-vernice${acceso ? ' scelta' : ''}${sb.aperto ? '' : ' chiusa'}" data-id="${l.id}" aria-pressed="${acceso}" aria-label="${nome}" title="${nome}${sb.aperto ? '' : ` · ${tx(sb.motivo)}`}"${sb.aperto ? '' : ' disabled'}><i style="background:${l.tinta || '#d9d3c1'}"></i></button>`;
    }).join('')}<b class="g-vernice-nome" id="g-vernice-nome"></b>`;
    const nomeScelta = () => { const l = LIVREE.find(x => x.id === leggiHangar().livrea) || LIVREE[0]; $('g-vernice-nome').textContent = l.nome; };
    nomeScelta();
    for (const b of el.querySelectorAll('.g-vernice')) b.addEventListener('click', () => {
      scriviHangar({ livrea: b.dataset.id });
      livrea(b.dataset.id);   // main.js → scena.impostaLivrea: l'aereo nella sala si ridipinge subito
      for (const x of el.querySelectorAll('.g-vernice')) { const si = x === b; x.classList.toggle('scelta', si); x.setAttribute('aria-pressed', String(si)); }
      nomeScelta();
      if (nav.naviga()) nav.scegli(b);
    });
  }
  function disegnaGarage() {
    const c = leggi(), a = CATALOGO[gQui], st = statoAereo(c, a.id), mio = aereoScelto(c), g = GRADI[gradoDi(c.vittorie)];
    riassuntoCarico();
    disegnaLivree();
    $('g-carriera').innerHTML = daOspite() ? 'GUEST PILOT<span> · sign in to keep points</span>' : `CAREER POINTS <b>${mille(c.punti)}</b><span> · ${g.nome}</span>`;
    $('g-prova').innerHTML = rigaProva();
    $('g-prova').querySelector('[data-vista]')?.addEventListener('click', () => {
      impostaVistaGiocatore(!vistaDaGiocatore());
      const id = CATALOGO[gQui].id;
      if (statoAereo(leggi(), id).usabile) scegliAereo(id);
      mostraHangar(); aggiornaScelta(); disegnaGarage();
      if (nav.naviga()) nav.scegli($('g-prova').querySelector('[data-vista]'));
    });
    $('g-quale').textContent = `FIGHTER ${gQui + 1} OF ${CATALOGO.length}`;
    $('g-nome').textContent = a.nome;
    tieniAdattato($('g-nome'));
    $('g-pallini').innerHTML = CATALOGO.map((x, i) => `<i class="${i === gQui ? 'qui' : ''}${x.id === mio ? ' mio' : ''}${statoAereo(c, x.id).usabile ? '' : ' chiuso'}"></i>`).join('');
    let etichetta, classe, nota = '';
    if (st.stato === 'unavailable') { etichetta = 'IN THE WORKSHOP'; classe = 'officina'; nota = 'Its glass canopy and pilot are still being built.'; }
    else if (a.id === mio) {
      etichetta = 'YOUR FIGHTER'; classe = st.prova ? 'prova' : 'scelto';
      if (st.prova) nota = `Open for testing: in the full game it unlocks at ${mille(a.punti)} career points.`;
      else if (st.stato === 'owned') nota = `Unlocked with ${mille(a.punti)} career points.`;
    } else if (!st.usabile) {
      etichetta = `${LUCCHETTO}LOCKED · ${mille(st.manca)} PTS TO GO`; classe = 'chiuso';
      nota = `Unlocks at ${mille(a.punti)} career points: you have ${mille(c.punti)}. Until then you fly the ${AEREO[mio].breve}.`;
    } else { etichetta = 'READY'; classe = 'scelto'; }
    if (modo() === 'pausa' && a.id === mio) nota = `${nota} You are in the middle of a flight: this plane takes off with your next one.`.trim();
    const stato = $('g-stato');
    stato.className = `g-stato ${classe}`; stato.innerHTML = etichetta;
    $('g-testo').textContent = `${tx(a.testo)}${nota ? ` ${tx(nota)}` : ''}`;
    barre($('g-dati'), prestazioni(a.id).filter(r => BARRE_GARAGE.includes(r[0])));
    // il pulsante grande cambia con la strada da cui si è entrati
    const via = $('g-via'), pausa = modo() === 'pausa';
    const [testo, ico] = gDa.tipo === 'campagna' ? ['CAMPAIGN MAP', 'campagna'] : gDa.tipo === 'briefing' ? ['BACK TO BRIEFING', 'briefing']
      : pausa ? ['BACK', 'riprendi'] : [`FLY · ${SOTTO_VIA[modalitaOra] || 'DOGFIGHT'}`, 'elica'];
    via.textContent = testo; via.dataset.ico = ico;
    via.disabled = gDa.tipo === 'menu' && !pausa && !pronto();
  }
  for (const b of garage.querySelectorAll('.g-giro')) b.addEventListener('click', () => giraGarage(+b.dataset.verso));
  $('g-chiudi').addEventListener('click', escGarage);
  $('g-via').addEventListener('click', viaGarage);
  $('g-carico').addEventListener('click', () => apri('carico', { famiglia: famigliaOra(), scheda: 'armi' }));   // (134) famiglia null = nessun carico, niente linguetta delle armi
  $('g-dettagli').addEventListener('click', () => { gPrima = aereoScelto(leggi()); apri('hangar', { scheda: CATALOGO[gQui].id }); });
  // un dito che scorre di lato sull'aereo lo fa girare sul piatto (orbita, main.js); di lato sul bordo dell'hangar cambia aereo
  // (come sfogliare). Le frecce e ← → cambiano aereo sempre
  {
    let x0 = null, y0 = 0, ox = null;
    const posto = $('garage-posto');
    garage.addEventListener('pointerdown', e => {
      ox = e.target === posto ? e.clientX : null;
      x0 = e.target === garage ? e.clientX : null; y0 = e.clientY;
    });
    garage.addEventListener('pointermove', e => {
      if (ox === null) return;
      orbita((e.clientX - ox) * 0.012); ox = e.clientX;
    });
    garage.addEventListener('pointerup', e => {
      ox = null;
      if (x0 === null) return;
      const dx = e.clientX - x0, dy = e.clientY - y0;
      x0 = null;
      if (Math.abs(dx) > 50 && Math.abs(dx) > 1.5 * Math.abs(dy)) giraGarage(dx < 0 ? 1 : -1);
    });
    garage.addEventListener('pointercancel', () => { ox = null; x0 = null; });
  }

  // ---- (15/12, N6 del piano; prima 12/12 W2 e 6/12 pom.) l'aereo con cui parte FLY, in ogni modalità (Dogfight, Open
  // Battle; la campagna parte con lo stesso): la riga sottile «◀ P-51D ▶» sopra il via (prima una fila di sagome, troppo
  // alta sul telefono in verticale). Gli aerei sono quelli pronti del registro (src/aerei/index.js), nel suo ordine: niente
  // elenchi scritti qui. Le frecce passano al precedente e al seguente (senza fare il giro: alle due punte la freccia si
  // spegne). Uno che si può usare diventa subito il tuo, come col tocco sulla fila di prima: la scelta salvata
  // (scegliAereo), l'aereo nella scena (main.js) e la scheda dell'hangar. Uno ancora chiuso (vista giocatore, o domani
  // coi blocchi veri) si guarda soltanto: sigla spenta, lucchetto e punti che mancano; FLY parte col tuo, e la riga torna
  // al tuo appena il menu si rifà (aggiornaScelta). Un tocco in mezzo apre la scheda dell'aereo mostrato nell'hangar.
  // Tastiera e gamepad: la voce che la navigazione sceglie è #sa-cursore, un cursore (input range) che non si vede.
  // navigazione.js tratta già i cursori così: ← → (A D) e la croce cambiano il valore, la guida in basso dice CHANGE,
  // tenendo premuto si ripete; su e giù passano alle altre voci. Nessun ascolto nuovo dei tasti: in volo non si ruba niente ----
  const saRiga = $('scelta-aereo'), saCursore = $('sa-cursore');
  const pronti = () => CATALOGO.filter(a => a.pronto);
  // la sigla del selettore: quella della scheda del registro (N5), se no la sigla corta dell'hangar
  const sigla = id => SCHEDA[id]?.sigla || AEREO[id].breve;
  let saQui = 0;   // l'aereo che la riga mostra (indice in pronti()): il tuo, o uno chiuso che si sta guardando
  // la riga torna sull'aereo tuo (dopo un volo, una scelta nell'hangar, un cambio di vista)
  function aggiornaScelta() {
    saQui = Math.max(0, pronti().findIndex(a => a.id === aereoScelto(leggi())));
    disegnaScelta();
  }
  function disegnaScelta() {
    const c = leggi(), lista = pronti(), mio = aereoScelto(c);
    saQui = Math.min(Math.max(0, saQui), lista.length - 1);
    const a = lista[saQui], st = statoAereo(c, a.id), si = a.id === mio;
    const sopr = a.nome.startsWith(a.breve) ? a.nome.slice(a.breve.length).trim() : a.nome;
    saRiga.classList.toggle('mio', si);
    saRiga.classList.toggle('chiuso', !st.usabile);
    $('sa-sagoma').dataset.sagoma = a.id;
    $('sa-sigla').textContent = sigla(a.id);
    // «TO GO» sta in un pezzo a parte: sugli schermi larghi la colonna è stretta e resta solo «3,000 PTS» (stile.css)
    $('sa-sotto').innerHTML = st.usabile ? esc(sopr || a.nome) : st.manca ? `${mille(st.manca)} PTS<span class="sa-lungo"> TO GO</span>` : 'LOCKED';
    saCursore.max = String(lista.length - 1);
    saCursore.value = String(saQui);
    saCursore.setAttribute('aria-valuetext', `${a.nome}${si ? ', your fighter' : st.usabile ? '' : `, locked${st.manca ? `: ${mille(st.manca)} points to go` : ''}`}`);
    for (const b of saRiga.querySelectorAll('.sa-giro')) {
      const j = saQui + +b.dataset.verso;
      b.disabled = j < 0 || j >= lista.length;
    }
  }
  function mostraAereo(i) {
    const lista = pronti();
    // in volo e in pausa la riga non si vede e il volo ha già il suo aereo: un tasto rimasto sul cursore non cambia niente
    if (i < 0 || i >= lista.length || i === saQui || modo() === 'volo' || modo() === 'pausa') { disegnaScelta(); return; }
    saQui = i;
    const id = lista[i].id;
    if (statoAereo(leggi(), id).usabile && aereoScelto(leggi()) !== id && scegliAereo(id)) {
      aereo(id);   // main.js: la scena carica e mostra l'aereo scelto
      mostraHangar();
    }
    disegnaScelta();
  }
  saCursore.addEventListener('input', () => mostraAereo(+saCursore.value));
  for (const b of saRiga.querySelectorAll('.sa-giro')) b.addEventListener('click', () => {
    const aveva = document.activeElement === b;
    mostraAereo(saQui + +b.dataset.verso);
    // arrivati in fondo la freccia si spegne e perde il fuoco: chi usava quella resta sulla riga
    if (aveva && b.disabled) { if (nav.naviga()) nav.scegli(saCursore); else saCursore.focus({ preventScroll: true }); }
  });
  saRiga.querySelector('.sa-centro').addEventListener('click', () => apri('hangar', { scheda: pronti()[saQui].id }));
  aggiornaScelta();

  // ---- il libretto del pilota: la scheda del menu e il foglio (libretto, trofei, profilo e salvataggio) ----
  function mostraPilota() {
    const c = leggi();
    const i = gradoDi(c.vittorie), g = GRADI[i], dopo = GRADI[i + 1];
    grado(i);   // (16/12) la toppa sul giubbotto del pilota in cabina
    $('p-ins').innerHTML = insegna(g);
    $('p-grado').textContent = c.pilota.nominativo ? `${tx(g.nome)} · ${c.pilota.nominativo}` : g.nome;
    $('p-sotto').textContent = c.voli
      ? `${c.vittorie >= ASSO ? 'ACE · ' : ''}${c.voli} flight${c.voli === 1 ? '' : 's'} · ★ ${stelleTotali(c)}/${STELLE_MAX}`
      : 'No flights yet';
    $('p-vittorie').textContent = c.vittorie;
    $('p-punti').textContent = mille(c.punti);
    $('p-barra').style.width = dopo ? `${Math.round((c.vittorie - g.da) / (dopo.da - g.da) * 100)}%` : '100%';
    $('p-prossimo').textContent = dopo ? `${minuscolo(tx(dopo.nome))} at ${dopo.da} victories` : 'Highest rank reached';
    // (15/12, N1) il pilota di prova: nella scheda si vede subito che nulla di questo è la carriera vera
    if (inProva()) {
      $('p-grado').textContent = 'TEST PILOT';
      $('p-sotto').textContent = 'Test only: nothing is saved';
    }
    // senza account: niente si salva (la carriera dell'ospite è vuota e non conta i voli)
    if (daOspite()) {
      $('p-grado').textContent = 'GUEST PILOT';
      $('p-sotto').textContent = 'Nothing is saved without an account';
      $('p-prossimo').textContent = 'Sign in to keep points and ranks';
    }
  }
  riempi.pilota = () => {
    if (daOspite()) {
      $('pilota-foglio').innerHTML = rigaNuovoPilota(modo() === 'menu') + invito('pilota');
      collegaInvito($('pilota-foglio')); collegaNuovoPilota($('pilota-foglio'), { nuovo: nuovoPilota, torna: tornaPilota });
      return;
    }
    const c = leggi();
    const i = gradoDi(c.vittorie), g = GRADI[i], dopo = GRADI[i + 1];
    const quota = dopo ? Math.round((c.vittorie - g.da) / (dopo.da - g.da) * 100) : 100;
    const mancano = dopo ? dopo.da - c.vittorie : 0;
    const gradi = GRADI.map((r, k) => {
      const stato = k < i ? 'fatto' : k === i ? 'attuale' : 'chiuso';
      const nota = k === i ? 'YOUR RANK' : k < i ? 'REACHED' : `${r.da - c.vittorie} TO GO`;
      return `<li class="${stato}"><span class="grado-ins">${insegna(r)}</span><b>${r.nome}${r.da === ASSO ? ' <em>ACE</em>' : ''}</b><small>from ${r.da} victories</small><i>${nota}</i></li>`;
    }).join('');
    const presi = TROFEI.filter(t => c.trofei[t.id]).length;
    const trofei = TROFEI.map(t => {
      const quando = c.trofei[t.id];
      return `<li class="${quando ? 'preso' : 'chiuso'}"><span class="coppa" aria-hidden="true"></span><b>${t.nome}</b><small>${t.testo}</small><i>${quando ? esc(quando) : 'LOCKED'}</i></li>`;
    }).join('');
    const pagine = c.diario.slice().reverse().map(e => {
      const g = paginaDiario(e);
      return `<li class="pagina${g.esito === true ? ' ok' : g.esito === false ? ' ko' : ''}"><time>${g.data}</time><b>${g.titolo}</b>${g.esito === null ? '' : `<span class="pg-esito">${g.esito ? 'COMPLETE' : 'FAILED'}</span>`}<p>${esc(g.testo)}</p></li>`;
    }).join('');
    const riga = p => `<li class="${p.s === 2 ? 'caduto' : p.s === 1 ? 'ferito' : ''}"><b>${esc(nomeCompagno(p))}</b><small>${p.a} ${p.a === 1 ? 'kill' : 'kills'} · ${p.v} ${p.v === 1 ? 'flight' : 'flights'}</small><i>${p.s === 2 ? 'KILLED IN ACTION' : p.s === 1 ? `WOUNDED · ${p.r} ${p.r === 1 ? 'flight' : 'flights'} to heal` : 'FIT TO FLY'}</i></li>`;
    const viviSq = c.squadra.filter(p => p.s !== 2).sort((x, y) => y.a - x.a || y.v - x.v), cadutiSq = c.squadra.filter(p => p.s === 2).sort((x, y) => y.id - x.id);
    const premiate = MEDAGLIE.filter(m => c.medaglie[m.id]).length;
    const medaglie = MEDAGLIE.map(m => {
      const quando = c.medaglie[m.id];
      return `<li class="${quando ? 'presa' : 'chiusa'}">${medagliaSvg(m, !quando)}<b>${m.nome}</b>${nastrino(m)}<small>${quando ? esc(motivazione(m.id, c)) : m.testo}</small><i>${quando ? esc(quando) : 'LOCKED'}</i></li>`;
    }).join('');
    const chi = [c.pilota.nome, c.pilota.nominativo && `“${c.pilota.nominativo}”`].filter(Boolean).map(esc).join(' ');
    $('pilota-foglio').innerHTML = `${rigaNuovoPilota(modo() === 'menu')}
      <div class="p-testa"><span class="grado-ins grande">${insegna(g)}</span>
        <div><b>${g.nome}${c.vittorie >= ASSO ? ' <em>ACE</em>' : ''}</b>
          <small>${chi ? `${chi} · ` : ''}${dopo ? `${minuscolo(tx(dopo.nome))} at ${dopo.da} victories: ${mancano} to go` : 'Highest rank reached'}</small>
          <span class="avanza"><i data-v="${(quota / 100).toFixed(3)}"></i></span></div></div>
      <div data-scheda="libretto" data-titolo="RECORD">
        <dl class="p-numeri">
          <div><dt>POINTS</dt><dd>${mille(c.punti)}</dd></div>
          <div><dt>STARS</dt><dd>${stelleTotali(c)}<small> / ${STELLE_MAX}</small></dd></div>
          <div><dt>VICTORIES</dt><dd>${c.vittorie}</dd></div>
          <div><dt>FLIGHTS</dt><dd>${c.voli}</dd></div>
          <div><dt>BEST FLIGHT</dt><dd>${c.migliore}<small> victories</small></dd></div>
          <div><dt>MISSIONS DONE</dt><dd>${missioniFatte(c)}<small> / ${MISSIONI.length}</small></dd></div>
          <div><dt>BOMBERS</dt><dd>${c.bombardieri}</dd></div>
          <div><dt>GROUND TARGETS</dt><dd>${c.terra}</dd></div>
          <div><dt>SHIPS SUNK</dt><dd>${c.navi}</dd></div>
          <div><dt>CARRIERS SUNK</dt><dd>${c.portaerei}</dd></div>
          <div><dt>CARRIER LANDINGS</dt><dd>${c.appontaggi}</dd></div>
          <div><dt>LANDINGS</dt><dd>${c.atterraggi}</dd></div>
          <div><dt>SHOT DOWN</dt><dd>${c.abbattuto}<small> times</small></dd></div>
          <div><dt>TIME IN THE AIR</dt><dd>${tempoVolo(c.secondi)}</dd></div>
        </dl>
        <h3>RANKS <small>${giapponese(aereoScelto(c)) ? 'Imperial Navy' : 'US Navy'}, earned with victories</small></h3>
        <ol class="gradi">${gradi}</ol>
        <p class="nota">A flight counts when you finish it, or when you leave it after at least ${VOLO_MINIMO} seconds in the air. Points: 100 for every enemy plane shot down (50 more for a bomber), 40 for a ground target, 300 for a mission completed and 150 for every new star; everything ×1.5 on Hard. Flights before 6 December 2026 count 100 points per victory.</p>
      </div>
      <div data-scheda="sopravvivenza" data-titolo="SURVIVAL · ${mille(c.sopravvivenza.record)}" data-breve="SURVIVAL">
        <dl class="p-numeri">
          <div><dt>RECORD</dt><dd>${mille(c.sopravvivenza.record)}</dd></div>
          <div><dt>BEST WAVE</dt><dd>${c.sopravvivenza.onda}</dd></div>
          <div><dt>RUNS</dt><dd>${c.sopravvivenza.partite}</dd></div>
        </dl>
        <h3>TOP ${TOP_MAX} <small>on this record</small></h3>
        ${classificaSurv(c.sopravvivenza)}
      </div>
      <div data-scheda="replay" data-titolo="REPLAYS · ${preferiti.elenco().length}/${preferiti.MAX}" data-breve="REPLAYS">
        <p class="nota">Flights you chose to keep. Save one from the debriefing (SAVE REPLAY) or while watching a replay. They stay on this device.</p>
        ${elencoReplay()}
      </div>
      <div data-scheda="medaglie" data-titolo="MEDALS · ${premiate}/${MEDAGLIE.length}" data-breve="MEDALS">
        <p class="nota">Awards of the Pacific war. Each one has its citation, read out when you earn it.</p>
        <ul class="medaglie">${medaglie}</ul>
      </div>
      <div data-scheda="diario" data-titolo="WAR DIARY · ${c.diario.length}" data-breve="DIARY">
        <p class="nota">A page is written after every flight: date, kills and the friends you lost. The last ${60} flights are kept.</p>
        ${pagine ? `<ol class="diario">${pagine}</ol>` : '<p class="nota">No pages yet. Fly a mission and the first one writes itself.</p>'}
      </div>
      <div data-scheda="squadriglia" data-titolo="SQUADRON · ${viviSq.length}" data-breve="SQUADRON">
        <p class="nota">Your wingmen in the chapters where you fly with a flight. They rise in rank with their kills, and when one is shot down he may not come back.</p>
        ${viviSq.length ? `<ul class="squadra">${viviSq.map(riga).join('')}</ul>` : '<p class="nota">No wingmen yet. They join you on the first mission with a flight.</p>'}
        ${cadutiSq.length ? `<h3>IN MEMORIAM</h3><ul class="squadra memoriale">${cadutiSq.map(riga).join('')}</ul>` : ''}
      </div>
      <div data-scheda="trofei" data-titolo="TROPHIES · ${presi}/${TROFEI.length}" data-breve="TROPHIES">
        <ul class="trofei">${trofei}</ul>
      </div>
      <div data-scheda="profilo" data-titolo="PROFILE &amp; BACKUP" data-breve="PROFILE">
        <div class="opzioni profilo">
          <label class="qualita"><span>Name <small>on your pilot record</small></span><input type="text" id="pf-nome" maxlength="20" autocomplete="off" spellcheck="false" placeholder="Your name"></label>
          <label class="qualita"><span>Call sign <small>on your pilot plate, in capitals</small></span><input type="text" id="pf-nominativo" maxlength="12" autocomplete="off" spellcheck="false" placeholder="RED LEADER"></label>
        </div>
        <p class="nota" id="pf-dove">${testoDove()}</p>
        <div class="scelte" id="pf-rientra"${doveSalva === 'uscito' ? '' : ' hidden'}><button type="button" class="m-btn accedi-via" data-ico="accedi" data-invito="accedi">SIGN IN AGAIN</button></div>
        <h3>BACKUP</h3>
        <p class="nota">Save your record to a file, and load it back here or on another device. ${inProva() ? 'Loading a file replaces the test pilot only.' : 'Loading a file replaces the record on this device and in your tornil.it account.'}</p>
        <div class="scelte"><button type="button" class="m-btn" data-ico="briefing" id="pf-salva">SAVE TO FILE</button><button type="button" class="m-btn" data-ico="rivedi" id="pf-carica">LOAD FROM FILE</button></div>
        <input type="file" id="pf-file" accept="application/json,.json" hidden>
        <div class="pf-conferma" id="pf-conferma" hidden>
          <p id="pf-domanda"></p>
          <div class="scelte"><button type="button" class="m-btn" data-ico="riprendi" id="pf-no">CANCEL</button><button type="button" class="m-btn esci" data-ico="esci" id="pf-si">REPLACE</button></div>
        </div>
        <p class="nota pf-esito" id="pf-esito" role="status"></p>
      </div>`;
    lunghezze($('pilota-foglio'));
    $('pilota-foglio').querySelectorAll('[data-rp-guarda]').forEach(b => b.addEventListener('click', () => document.dispatchEvent(new CustomEvent('pacifico:replay', { detail: { id: b.dataset.rpGuarda } }))));
    for (const [att, ev] of [['rpMomenti', 'pacifico:momenti'], ['rpClip', 'pacifico:clip']]) {
      $('pilota-foglio').querySelectorAll(`[data-${att.replace(/[A-Z]/g, c => '-' + c.toLowerCase())}]`).forEach(b => b.addEventListener('click', () => document.dispatchEvent(new CustomEvent(ev, { detail: { id: b.dataset[att] } }))));
    }
    $('pilota-foglio').querySelectorAll('[data-rp-togli]').forEach(b => b.addEventListener('click', () => { preferiti.togli(b.dataset.rpTogli); riempi.pilota(); }));
    preparaProfilo(c);
    collegaInvito($('pilota-foglio'));
    collegaNuovoPilota($('pilota-foglio'), { nuovo: nuovoPilota, torna: tornaPilota });
  };
  // (16/12) i replay preferiti: nome, data, durata; quelli di regole vecchie restano ma non si rivedono
  function elencoReplay() {
    const l = preferiti.elenco();
    if (!l.length) return '<p class="nota">No saved replays yet.</p>';
    return `<ul class="m-lista">${l.map(x => `<li><span><b>${esc(x.nome)}</b> · ${esc(x.quando)} · ${tempoMissione(x.passi)}${preferiti.vecchio(x) ? ' · <em>old rules, cannot be replayed</em>' : ''}</span>
      <span class="scelte"><button type="button" class="m-btn piccolo" data-ico="rivedi" data-rp-guarda="${esc(x.id)}"${preferiti.vecchio(x) ? ' disabled' : ''}>WATCH</button><button type="button" class="m-btn piccolo" data-ico="rivedi" data-rp-momenti="${esc(x.id)}"${preferiti.vecchio(x) || !(x.reg.momenti || []).length ? ' disabled' : ''}>BEST MOMENTS</button><button type="button" class="m-btn piccolo" data-ico="briefing" data-rp-clip="${esc(x.id)}"${preferiti.vecchio(x) || !(x.reg.momenti || []).length ? ' disabled' : ''}>SAVE CLIP</button><button type="button" class="m-btn piccolo" data-ico="esci" data-rp-togli="${esc(x.id)}">DELETE</button></span></li>`).join('')}</ul>`;
  }
  // dove sta la carriera (sincro.js): nell'account di tornil.it, con la copia di lavoro in questo browser
  let doveSalva = statoSincro();
  function testoDove() {
    if (inProva()) return 'This is a test pilot: nothing is saved on this device or in your tornil.it account. Your real record is untouched.';
    if (doveSalva === 'controllo') return 'Checking your tornil.it account…';
    if (doveSalva === 'errore') return 'Your tornil.it account cannot be reached right now. Your record is safe in this browser and goes to your account as soon as it can.';
    if (doveSalva === 'uscito') return 'Your tornil.it session has ended. Your record is safe in this browser: sign in again and it goes to your account.';
    return 'Your record is kept in your tornil.it account: sign in on another device and it is there too. This browser keeps a copy, so you can fly without a connection.';
  }
  const testoLascia = () => inProva()
    ? `The flight ends and you go back to the main menu, where you can change battlefield. After ${VOLO_MINIMO} seconds in the air it counts as a flight of the test pilot, which is not saved.`
    : daOspite()
    ? 'The flight ends and you go back to the main menu, where you can change battlefield. Without a tornil.it account the flight is not saved.'
    : `The flight ends and you go back to the main menu, where you can change battlefield. After ${VOLO_MINIMO} seconds in the air it counts as a flight in your pilot record, with its points, and REPLAY shows it again.`;
  // (6/12) la campagna senza account: la pagina «accedi» (e il libretto dell'ospite). Spiega perché serve l'account e
  // porta alla pagina d'accesso del sito, che poi riporta qui. Mentre si controlla l'accesso aspetta: se c'è, si
  // prosegue da soli verso l'hangar della campagna (salvataggio, qui sotto). Se il sito non risponde: TRY AGAIN
  function invito(perche) {
    const no = '<button type="button" class="m-btn" data-ico="riprendi" data-invito="no">NOT NOW</button>';
    const st = statoSincro();
    if (st === 'controllo') {
      return `<div class="accedi"><span class="accedi-ico" aria-hidden="true"></span>
        <p class="accedi-testo" role="status">Checking your tornil.it account…</p>
        <div class="scelte uno">${no.replace('data-invito', 'data-base data-invito')}</div></div>`;
    }
    if (st === 'errore') {
      return `<div class="accedi"><span class="accedi-ico" aria-hidden="true"></span>
        <p class="accedi-testo" role="status">Your tornil.it account cannot be reached right now. The campaign and your pilot record are kept there: check the connection and try again.</p>
        <p class="nota">${soloDogfight ? 'Dogfight flies' : 'Dogfight and Open Battle fly'} without it.</p>
        <div class="scelte">${no}<button type="button" class="m-btn accedi-via" data-ico="rivedi" data-invito="riprova" data-base>TRY AGAIN</button></div></div>`;
    }
    const cosa = perche === 'pilota'
      ? 'Your pilot record is kept in your tornil.it account: points, ranks, trophies and the planes you unlock.'
      : 'The campaign is kept in your tornil.it account: its missions and stars, your points, ranks and trophies, and the planes you unlock.';
    return `<div class="accedi"><span class="accedi-ico" aria-hidden="true"></span>
      <p class="accedi-testo">${cosa} Sign in and you find it on every device where you play.</p>
      <p class="nota">Without an account you can still fly ${soloDogfight ? 'Dogfight' : 'Dogfight and Open Battle'}, but nothing is saved.</p>
      <div class="scelte">${no}<button type="button" class="m-btn accedi-via" data-ico="accedi" data-invito="accedi" data-base>SIGN IN</button></div></div>`;
  }
  function collegaInvito(radice) {
    for (const b of radice.querySelectorAll('[data-invito=accedi]')) b.addEventListener('click', () => { location.href = indirizzoAccesso(); });
    radice.querySelector('[data-invito=riprova]')?.addEventListener('click', () => avviaSincro());
    radice.querySelector('[data-invito=no]')?.addEventListener('click', chiudi);
  }
  // (16/12, fase C, W11) la scuola di volo: le lezioni in fila (fatte o no) e il pulsante per partire dalla prossima.
  // opzioni.offerta: è la proposta dopo il trailer (nuovo pilota), con le parole di chi comincia
  riempi.scuola = ({ offerta } = {}) => {
    const ali = alaGuadagnate();
    const testo = ali ? 'You have earned your wings. Fly the school again whenever you like.'
      : offerta ? 'New here? A short flight teaches steering, guns and landing, with arrows on screen and a voice on the radio. Nothing is saved to your record.'
        : 'One short flight teaches you everything. Big arrows and rings on the screen turn green when you do it right, and a voice on the radio explains. Nothing is saved to your pilot record.';
    $('scuola-foglio').innerHTML = `<div class="scuola">
      ${ali ? '<span class="scuola-ali" aria-hidden="true"></span>' : ''}
      <p class="scuola-testo">${testo}</p>
      <div class="scelte"><button type="button" class="m-btn" data-ico="riprendi" id="scuola-dopo">${offerta ? 'NOT NOW' : 'CLOSE'}</button>
        <button type="button" class="m-btn primario" data-ico="elica" id="scuola-via" data-base data-lez="1">${ali ? 'FLY IT AGAIN' : 'START'}</button></div>
    </div>`;
    const r = $('scuola-foglio');
    for (const b of r.querySelectorAll('[data-lez]')) b.addEventListener('click', () => { if (pronto()) scuola(+b.dataset.lez); });
    $('scuola-dopo').addEventListener('click', chiudi);
  };
  // (16/12) la SOPRAVVIVENZA: ondate senza fine; qui il record e la classifica locale (le dieci migliori, nel libretto anche)
  const nomeAereo = id => (AEREO[id] && AEREO[id].breve) || (id ? id.toUpperCase() : '—');
  const classificaSurv = (S, evidenzia = -1) => S.top.length
    ? `<ol class="surv-top">${S.top.map((x, i) => `<li class="${i === evidenzia ? 'nuova' : ''}"><b>${i + 1}</b><span>${mille(x.p)}</span><cite>${esc(x.n || 'PILOT')} · ${esc(nomeAereo(x.a))}</cite><small>wave ${x.o}${x.g ? ' · DAILY' : ''}${x.m ? ` · ${esc(MODIFICATORI[x.m].nome)}` : ''} · ${esc(x.d)}</small></li>`).join('')}</ol>`
    : '<p class="nota">No scores yet. Fly your first survival.</p>';
  // (16/12) il testo da condividere: punteggio, ondata, aereo e, se era la sfida del giorno, la data
  const testoSurv = sv => `Aurora Squadron: Pacific 1942 · SURVIVAL${sv.sfida ? ` · DAILY ${sv.sfida}` : ''}${sv.mod ? ` · ${MODIFICATORI[sv.mod].nome}` : ''}: ${mille(sv.punti)} points, ${sv.onda} wave${sv.onda === 1 ? '' : 's'} cleared, ${nomeAereo(sv.aereo)} (${sv.nome})`;
  async function condividiSurv(sv, esito) {
    const testo = testoSurv(sv);
    try {
      if (navigator.share && matchMedia('(pointer: coarse)').matches) { await navigator.share({ title: 'Aurora Squadron: Pacific 1942', text: testo }); esito.textContent = 'Shared.'; return; }
    } catch (e) { if (e && e.name === 'AbortError') return; }
    try { await navigator.clipboard.writeText(testo); esito.textContent = 'Score copied: paste it anywhere.'; }
    catch { esito.textContent = testo; }
  }
  riempi.sopravvivenza = () => {
    const S = leggi().sopravvivenza;
    $('sopravvivenza-foglio').innerHTML = `<div class="scuola surv">
      <p class="scuola-testo">${tx(SOPRAVVIVENZA.testo)} ${tx(`You have ${SURV.vite} lives: being shot down or crashing costs one. The run ends when they are gone or when our carrier is sunk. Waves grow bigger every time; from wave 6 the enemy flies at the Hard level and enemy ships join in.`)} ${tx('After each wave you have 45 seconds: land on the carrier and rearm for a bonus, or the deck crew rearms you.')}</p>
      <dl class="p-numeri">
        <div><dt>RECORD</dt><dd>${mille(S.record)}</dd></div>
        <div><dt>BEST WAVE</dt><dd>${S.onda}</dd></div>
        <div><dt>RUNS</dt><dd>${S.partite}</dd></div>
      </dl>
      <p class="scuola-testo"><b>DAILY CHALLENGE ${giornoSfida()}</b>: the same world for every pilot today, with the ${MODIFICATORI[modDelGiorno(giornoSfida())].nome} modifier (score ×${MODIFICATORI[modDelGiorno(giornoSfida())].molt}). ${S.giorno.d === giornoSfida() ? `Your best today: ${mille(S.giorno.p)} points, wave ${S.giorno.o} (${S.giorno.partite} run${S.giorno.partite === 1 ? '' : 's'}).` : 'You have not flown it yet today.'}</p>
      <label class="surv-teatro opzioni"><span>MODIFIER</span> <select id="surv-mod"><option value="">None</option>${Object.entries(MODIFICATORI).map(([k, m]) => `<option value="${k}">${m.nome} · score ×${m.molt}</option>`).join('')}</select></label>
      <label class="surv-teatro opzioni"><span>${tx('Theatre')}</span> <select id="surv-teatro">${[['-1', 'All, in turn'], ['0', 'Midway'], ['1', 'Jungle volcano'], ['2', 'Coral atoll']].map(([v, n]) => `<option value="${v}">${tx(n)}</option>`).join('')}</select></label>
      <h3>TOP ${TOP_MAX}</h3>
      ${classificaSurv(S)}
      <div class="scelte"><button type="button" class="m-btn" data-ico="riprendi" id="surv-dopo">CLOSE</button>
        <button type="button" class="m-btn" data-ico="elica" id="surv-giorno" data-base${pronto() ? '' : ' disabled'}>DAILY CHALLENGE</button>
        <button type="button" class="m-btn primario" data-ico="elica" id="surv-via" data-base${pronto() ? '' : ' disabled'}>START</button></div>
    </div>`;
    // (regole 91) il teatro si sceglie anche da qui: è la stessa opzione di OPTIONS → Video (main.js)
    const tSel = $('surv-teatro'), tOpz = $('o-teatro');
    if (tSel && tOpz) { tSel.value = tOpz.value; tSel.addEventListener('change', () => { tOpz.value = tSel.value; tOpz.dispatchEvent(new Event('change')); }); }
    $('surv-dopo').addEventListener('click', chiudi);
    $('surv-via').addEventListener('click', () => { if (pronto()) vola(SOPRAVVIVENZA.id, false, $('surv-mod').value); });
    $('surv-giorno').addEventListener('click', () => { if (pronto()) vola(SOPRAVVIVENZA.id, true); });
  };
  riempi.accedi = () => { $('accedi-foglio').innerHTML = invito('campagna'); collegaInvito($('accedi-foglio')); };
  // lo stato dell'account (sincro.js, a ogni cambio): il pulsante CAMPAIGN col segno SIGN IN se la campagna è chiusa,
  // le scritte del libretto, e la pagina «accedi» se è aperta (diventata aperta la campagna, si va dritti all'hangar)
  function salvataggio(st) {
    doveSalva = st;
    document.body.dataset.campagna = campagnaAperta() ? 'aperta' : st === 'controllo' ? 'controllo' : 'chiusa';
    if ($('pf-dove')) $('pf-dove').textContent = testoDove();
    if ($('pf-rientra')) $('pf-rientra').hidden = st !== 'uscito';
    $('lascia-testo').textContent = testoLascia();
    if (!aperto() || foglio.dataset.pagina !== 'accedi') return;
    if (campagnaAperta()) apriGarage({ tipo: 'campagna' });
    else apri('accedi');
  }
  // la carriera è cambiata da fuori (arrivata dall'account, o si è passati all'ospite): si ridisegnano le schede,
  // l'aereo sopra FLY, l'hangar se è aperto, e il foglio aperto se non si sta scrivendo dentro una casella
  function aggiorna() {
    mostraPilota(); mostraHangar(); aggiornaScelta();
    if (garageAperto() && !aperto()) { gQui = indiceDi(aereoScelto(leggi())); disegnaGarage(); }
    const pagina = foglio.dataset.pagina;
    if (aperto() && ['pilota', 'campagna', 'fronte', 'hangar'].includes(pagina) && !scrive(document.activeElement)) apri(pagina, { scheda: foglio.dataset.scheda });
  }
  // il profilo: si salva appena si esce da una casella (o con Invio)
  function preparaProfilo(c) {
    const nome = $('pf-nome'), nom = $('pf-nominativo'), esito = $('pf-esito');
    nome.value = c.pilota.nome; nom.value = c.pilota.nominativo;
    const salva = () => {
      const p = cambiaProfilo(nome.value, nom.value);
      if (nome.value !== p.nome) nome.value = p.nome;
      if (nom.value !== p.nominativo) nom.value = p.nominativo;
      esito.textContent = 'Profile saved.';
      mostraPilota();
    };
    for (const i of [nome, nom]) i.addEventListener('change', salva);
    let caricata = null;
    $('pf-salva').addEventListener('click', async () => {
      const cc = leggi(), testo = esporta();
      const nomeFile = `aurora-pilot-${(cc.pilota.nominativo || 'record').toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '') || 'record'}.json`;
      const file = new File([testo], nomeFile, { type: 'application/json' });
      // sul telefono (iPhone, anche dalla schermata Home) la finestra Condividi salva il file in File o lo manda altrove
      if (matchMedia('(pointer: coarse)').matches && navigator.canShare?.({ files: [file] })) {
        try { await navigator.share({ files: [file], title: tx('Aurora Squadron pilot record') }); esito.textContent = 'Record ready: keep the file somewhere safe.'; return; }
        catch (e) { if (e?.name === 'AbortError') return; }
      }
      const url = URL.createObjectURL(file), a = document.createElement('a');
      a.href = url; a.download = nomeFile; document.body.append(a); a.click(); a.remove();
      setTimeout(() => URL.revokeObjectURL(url), 4000);
      esito.textContent = `Saved as ${nomeFile}.`;
    });
    $('pf-carica').addEventListener('click', () => $('pf-file').click());
    $('pf-file').addEventListener('change', async e => {
      const f = e.target.files?.[0];
      e.target.value = '';
      if (!f) return;
      if (f.size > FILE_MAX) { esito.textContent = 'This file is too big to be a pilot record.'; return; }
      try { caricata = daFile(await f.text()); }
      catch (err) { caricata = null; esito.textContent = err.message || 'This file is not a pilot record.'; return; }
      const chi = caricata.pilota.nominativo || caricata.pilota.nome || 'an unnamed pilot';
      $('pf-domanda').textContent = `Replace the record on this device and in your tornil.it account with the one of ${chi}: ${mille(caricata.punti)} points, ${stelleTotali(caricata)} stars, ${Object.keys(caricata.trofei).length} trophies, ${caricata.voli} flights?`;
      $('pf-conferma').hidden = false; esito.textContent = '';
      nav.scegli($('pf-no'));
    });
    $('pf-no').addEventListener('click', () => { caricata = null; $('pf-conferma').hidden = true; esito.textContent = 'Nothing changed.'; });
    $('pf-si').addEventListener('click', () => {
      if (!caricata || !sostituisci(caricata)) return;
      caricata = null;
      mostraPilota(); mostraHangar();
      apri('pilota', { scheda: 'profilo' });
      $('pf-esito').textContent = 'Record loaded.';
    });
  }
  mostraPilota();

  // ---- la campagna (6/12, Davide: «la campagna deve essere progressiva… come una mappa punto per punto tipo Candy Crush
  // Saga»): una strada che sale dal basso, una tappa per missione, e ogni tappa si apre finita quella prima (carriera.js,
  // missioneAperta). Le insegne dei capitoli stanno sulla strada dove il capitolo comincia; l'aereo sta sulla prossima
  // missione da volare. Nella build di prova le tappe chiuse si possono giocare lo stesso (bordo tratteggiato); la vista
  // giocatore mostra i lucchetti veri. Le misure in px dal basso; x in per cento, così la strada si adatta alla larghezza
  // senza misurare il foglio (che quando si riempie è ancora nascosto)
  const MAPPA = { passo: 108, insegna: 76, sotto: 30, sopra: 62, nodo: 58 };
  const xTappa = i => 50 + 26 * Math.sin(i * 1.32 + 0.35);
  riempi.campagna = () => {
    const c = leggi(), tot = stelleTotali(c);
    let d = MAPPA.sotto;
    const tappe = [], insegne = [];
    MISSIONI.forEach((m, i) => {
      if (missioniDi(m.capitolo)[0] === m) { insegne.push({ k: CAPITOLI.find(x => x.id === m.capitolo), d: d + 20 }); d += MAPPA.insegna; }
      tappe.push({ m, i, x: xTappa(i), d: d + MAPPA.nodo / 2 });
      d += MAPPA.passo;
    });
    const H = Math.round(d - MAPPA.passo + MAPPA.nodo + MAPPA.sopra);
    const y = t => Math.round(H - t.d);
    // la prossima da volare: la prima non ancora completata (in ordine); a campagna finita, l'ultima
    let qui = MISSIONI.findIndex(m => !stelleDi(c, m.id)[0]);
    if (qui < 0) qui = MISSIONI.length - 1;
    // la strada: curve che partono e arrivano in verticale da una tappa all'altra
    const curva = lista => lista.map((t, j) => {
      if (!j) return `M${t.x.toFixed(2)} ${y(t)}`;
      const p = lista[j - 1], my = (y(p) + y(t)) / 2;
      return `C${p.x.toFixed(2)} ${my} ${t.x.toFixed(2)} ${my} ${t.x.toFixed(2)} ${y(t)}`;
    }).join(' ');
    const nodi = tappe.map(t => {
      const { m, i } = t, a = missioneAperta(c, m), s = stelleDi(c, m.id), r = c.missioni[m.id], fatta = !!s[0];
      const tag = fatta ? (r?.tempo ? `BEST ${tempoMissione(r.tempo)}` : 'DONE') : !a.aperto ? 'LOCKED' : i === qui ? 'NEXT' : a.prova ? 'TEST' : 'OPEN';
      const classe = `${fatta ? 'fatta' : !a.aperto ? 'chiusa' : a.prova ? 'prova' : 'aperta'}${i === qui ? ' qui' : ''}`;
      return `<button type="button" class="tappa-m ${classe}" data-missione="${m.id}" data-x="${t.x.toFixed(2)}" data-y="${y(t)}"${i === qui ? ' data-base' : ''}${a.aperto ? '' : ' aria-disabled="true"'} aria-label="Mission ${i + 1}: ${m.nome}. ${tag}">
        <span class="tm-tondo"><b>${i + 1}</b>${a.aperto ? '' : LUCCHETTO}</span>${stelle(s)}
        <span class="tm-nome ${t.x < 50 ? 'dx' : 'sx'}"><b>${m.nome}</b><i>${tag}</i></span>
        ${i === qui ? `<span class="tm-aereo">${AEREINO}</span>` : ''}</button>`;
    }).join('');
    const cartelli = insegne.map(({ k, d: dd }) => {
      const ap = capitoloAperto(c, k), n = missioniDi(k.id).length;
      return `<div class="mc-insegna${ap.aperto && !ap.prova ? '' : ' chiusa'}" data-y="${Math.round(H - dd)}"><b>${ROMANI[k.id - 1]} · ${k.nome}</b><small>${STELLA}${stelleCapitolo(c, k.id)}/${n * 3}</small></div>`;
    }).join('');
    const strada = curva(tappe);
    const f = $('campagna-foglio');
    f.innerHTML = `<div class="c-testa"><div class="c-somma"><span>${STELLA}<b>${tot}</b>/${STELLE_MAX} stars</span><span><b>${mille(c.punti)}</b> points</span><span><b>${MISSIONI.filter(m => stelleDi(c, m.id)[0]).length}</b>/${MISSIONI.length} missions</span></div>
      <button type="button" class="m-btn fronte-btn" data-ico="campagna" id="c-fronte">FRONT MAP · ${datiFronte(c).linea}/10 ISLANDS HELD</button>${rigaProva()}</div>
      <div class="mappa-c">
        <svg class="mc-strada" viewBox="0 0 100 ${H}" preserveAspectRatio="none" aria-hidden="true">
          <path class="ombra" d="${strada}"/><path class="tutta" d="${strada}"/>${qui > 0 ? `<path class="fatta" d="${curva(tappe.slice(0, qui + 1))}"/>` : ''}
        </svg>
        ${cartelli}${nodi}
      </div>`;
    // misure e posizioni dal codice (CSSOM): la CSP del sito non accetta style="…" nell'HTML
    const mappa = f.querySelector('.mappa-c');
    mappa.style.height = `${H}px`; mappa.querySelector('svg').style.height = `${H}px`;
    for (const el of mappa.querySelectorAll('[data-y]')) { el.style.top = `${el.dataset.y}px`; if (el.dataset.x) el.style.left = `${el.dataset.x}%`; }
    for (const b of mappa.querySelectorAll('[data-missione]')) b.addEventListener('click', () => apri('missione', { id: b.dataset.missione }));
    $('c-fronte').addEventListener('click', () => apri('fronte'));
    collegaProva(f, 'campagna');
    // il foglio si apre in cima: dopo il primo disegno si porta la prossima missione a metà del foglio
    requestAnimationFrame(() => {
      const n = mappa.querySelector('.tappa-m.qui');
      if (!n || foglio.hidden || foglio.dataset.pagina !== 'campagna') return;
      const r = n.getBoundingClientRect(), rc = corpo.getBoundingClientRect();
      corpo.scrollTop += r.top + r.height / 2 - (rc.top + rc.height / 2);
    });
    return {};
  };

  // ---- (16/12) il fronte del Pacifico: dieci isole in fila da Midway al Giappone (fronte.js). Si prende un'isola completando le
  // sue dieci missioni; il nemico reagisce: missioni fallite fanno salire la pressione, troppa e l'isola si perde. Toccando
  // un'isola si vedono le sue missioni e si sceglie da dove partire ----
  let isolaScelta = 0;
  const STATI_FRONTE = { tenuta: 'HELD', persa: 'LOST · RETAKE IT', fronte: 'THE FRONT', nemica: 'ENEMY' };
  riempi.fronte = (o = {}) => {
    const c = leggi(), F = datiFronte(c), giap = giapponese(c.aereo);
    const front = F.isole.find(x => x.stato === 'persa') || F.isole[F.linea] || F.isole[F.isole.length - 1];
    if (o.isola) isolaScelta = o.isola;
    if (!isolaScelta || !F.isole[isolaScelta - 1]) isolaScelta = front.k;
    const sel = F.isole[isolaScelta - 1];
    // quali isole hanno cambiato mano dall'ultima volta che si è guardata la carta: lì parte l'animazione della bandiera
    let visti = []; try { visti = JSON.parse(localStorage.getItem('aurora-pacifico:fronte-visto') || '[]'); } catch { visti = []; }
    const cambiate = new Set(F.isole.filter((x, j) => visti.length && visti[j] && visti[j] !== x.stato && (visti[j] === 'tenuta') !== (x.stato === 'tenuta')).map(x => x.k));
    try { localStorage.setItem('aurora-pacifico:fronte-visto', JSON.stringify(F.isole.map(x => x.stato))); } catch { /* memoria piena: niente animazione la prossima volta */ }
    const Y = x => x.y * 1.4;
    const curva = (a, b, su = 1) => { const mx = (a.x + b.x) / 2 + (Y(b) - Y(a)) * 0.18 * su, my = (Y(a) + Y(b)) / 2 - (b.x - a.x) * 0.18 * su; return `M${a.x} ${Y(a)} Q${mx.toFixed(1)} ${my.toFixed(1)} ${b.x} ${Y(b)}`; };
    const I = F.isole, frontIdx = Math.min(F.linea, I.length - 1);
    // le frecce: avanzata (azzurro) tra le isole nostre, spinta sul fronte (ambra); controffensiva (arancio) se un'isola è persa
    let frecce = '';
    for (let j = 0; j < F.linea - 1; j++) frecce += `<path class="f-fr nostra" d="${curva(I[j], I[j + 1])}" marker-end="url(#pt-b)"/>`;
    if (F.linea > 0 && F.linea < I.length) frecce += `<path class="f-fr spinta" d="${curva(I[F.linea - 1], I[F.linea])}" marker-end="url(#pt-a)"/>`;
    if (F.linea === 0) frecce += `<circle class="f-pulsa" cx="${I[0].x}" cy="${Y(I[0])}" r="6"/>`;
    for (const x of I) if (x.stato === 'persa' && x.k > 1) frecce += `<path class="f-fr contro" d="${curva(I[x.k - 1], I[x.k - 2], -1)}" marker-end="url(#pt-r)"/>`;
    if (F.linea + 1 < I.length && I[F.linea].stato !== 'persa') frecce += `<path class="f-fr nemica" d="${curva(I[F.linea + 1], I[F.linea], -1)}" marker-end="url(#pt-g)"/>`;
    // le isole: macchie di terra e scogliere intorno, fatte dal numero dell'isola
    const terra = I.map(x => {
      const r = 5.2 + (x.k % 3) * 0.8, pts = Array.from({ length: 9 }, (_, q) => { const a = q / 9 * Math.PI * 2, d = r * (0.78 + 0.28 * Math.sin(q * 2.3 + x.k * 1.7)); return `${(x.x + Math.cos(a) * d * 1.15).toFixed(2)} ${(Y(x) + Math.sin(a) * d * 0.85).toFixed(2)}`; });
      return `<path class="f-terra ${x.stato}" d="M${pts.join(' L')} Z"/><path class="f-scogli" d="M${(x.x - r * 1.6).toFixed(1)} ${(Y(x) + r).toFixed(1)} q${r * 0.8} -1.6 ${r * 1.6} 0 t${r * 1.6} 0"/>`;
    }).join('');
    // le flotte: la nostra tra l'ultima isola nostra e il fronte, la nemica dietro il fronte; una piccola portaerei che beccheggia
    const nave = (x, y, cl, rot = 0) => `<g class="f-flotta ${cl}" transform="translate(${x.toFixed(1)} ${y.toFixed(1)}) rotate(${rot})"><g class="f-ondeggia"><path d="M-4.2 0.6 L4.6 0.6 L3.6 2 L-3.2 2 Z"/><rect x="-3" y="-0.6" width="7" height="1.2"/><rect x="0.8" y="-1.9" width="1.4" height="1.4"/><circle class="f-scia" cx="-5.6" cy="1.3" r="0.6"/></g></g>`;
    const a0 = I[Math.max(0, F.linea - 1)], a1 = I[frontIdx], n1 = I[Math.min(I.length - 1, frontIdx + 1)];
    const flotte = (F.linea > 0 ? nave((a0.x + a1.x) / 2 + 3, (Y(a0) + Y(a1)) / 2 + 2, 'amica', -8) : nave(I[0].x + 8, Y(I[0]) + 5, 'amica', 0))
      + (frontIdx + 1 < I.length ? nave((a1.x + n1.x) / 2 - 3, (Y(a1) + Y(n1)) / 2 - 3, 'nemica', 172) : '');
    // la rosa dei venti e la griglia
    const griglia = [20, 40, 60, 80].map(v => `<line x1="${v}" y1="0" x2="${v}" y2="140"/>`).join('') + [28, 56, 84, 112].map(v => `<line x1="0" y1="${v}" x2="100" y2="${v}"/>`).join('');
    const rosa = `<g class="f-rosa" transform="translate(14 124)"><circle r="8.5"/><circle r="5.5"/><path d="M0 -10 L1.6 -1.6 L10 0 L1.6 1.6 L0 10 L-1.6 1.6 L-10 0 L-1.6 -1.6 Z"/><path class="f-rosa2" d="M0 -7 L1 -1 L7 0 L1 1 L0 7 L-1 1 L-7 0 L-1 -1 Z" transform="rotate(45)"/><text y="-11.5" text-anchor="middle">N</text></g>`;
    const bandieraDi = x => x.stato === 'tenuta' ? `<svg class="is-bandiera amica" viewBox="0 0 20 14" aria-hidden="true"><path d="M2 0v14" class="asta"/><g class="drappo"><rect x="3" y="1" width="15" height="9" fill="#f2efe2"/><path d="M3 2.4h15M3 5h15M3 7.6h15" class="strisce"/><rect x="3" y="1" width="7" height="5" fill="#2d5f8f"/></g></svg>`
      : x.stato === 'persa' ? `<svg class="is-bandiera nemica" viewBox="0 0 20 14" aria-hidden="true"><path d="M2 0v14" class="asta"/><g class="drappo"><rect x="3" y="1" width="15" height="9" fill="#f2efe2"/><circle cx="10.5" cy="5.5" r="2.7" fill="#c9372c"/></g></svg>`
      : x.stato === 'nemica' || x.stato === 'fronte' ? `<svg class="is-bandiera nemica" viewBox="0 0 20 14" aria-hidden="true"><path d="M2 0v14" class="asta"/><g class="drappo"><rect x="3" y="1" width="15" height="9" fill="#f2efe2"/><circle cx="10.5" cy="5.5" r="2.7" fill="#c9372c"/></g></svg>` : '';
    // (regole 76) dal lato giapponese le bandiere si scambiano: la nostra è il sole rosso, quella nemica le stelle
    const bandiera = x => bandieraDi(giap ? { stato: x.stato === 'tenuta' ? 'nemica' : 'tenuta' } : x);
    const punti = I.map(x => `<button type="button" class="isola ${x.stato}${x.k === sel.k ? ' scelta' : ''}${cambiate.has(x.k) ? ' cambia' : ''}" data-isola="${x.k}" data-x="${x.x}" data-y="${x.y}" aria-label="${esc(x.nome)}: ${STATI_FRONTE[x.stato]}, control ${x.controllo}%"${x.stato === 'fronte' ? ' data-base' : ''}>
        ${bandiera(x)}<span class="is-tondo"><b>${x.k}</b></span><span class="is-nome ${x.x < 50 ? 'dx' : 'sx'}"><b>${esc(x.nome)}</b><i>${x.stato === 'tenuta' ? 'HELD' : x.stato === 'persa' ? 'LOST' : `${x.controllo}%`}</i></span></button>`).join('');
    const rotta = I.map((x, j) => `${j ? 'L' : 'M'}${x.x} ${Y(x)}`).join(' ');
    const ms = MISSIONI.filter(m => m.capitolo === sel.k), consigliata = missioneConsigliata(c, sel.k);
    const elenco = ms.map((m, i) => {
      const a = missioneAperta(c, m), s = stelleDi(c, m.id), fatta = !!s[0];
      return `<li><button type="button" data-ico="briefing" class="m-btn f-miss${fatta ? ' fatta' : ''}${consigliata === m ? ' vola' : ''}" data-fmiss="${m.id}"${a.aperto ? '' : ' disabled'}><span>${i + 1}. <bdi>${esc(m.nome)}</bdi></span>${a.aperto ? stelle(s) : LUCCHETTO}</button></li>`;
    }).join('');
    const info = sel.stato === 'tenuta' ? 'Held by us. Every mission you fail here, and every one you leave undone elsewhere, gives the enemy time.'
      : sel.stato === 'persa' ? `Counterattack! The enemy took it back (pressure ${sel.pen}, it falls at ${PERSA_DA}). Win a mission here to retake it.`
      : sel.stato === 'fronte' ? `The front is here. Complete ${sel.n - sel.fatte} more mission${sel.n - sel.fatte === 1 ? '' : 's'} to take it. A failed mission raises the enemy pressure.`
      : 'Beyond the front. Take the islands before it first.';
    const f = $('fronte-foglio');
    f.innerHTML = `<div class="c-testa"><div class="c-somma"><span><b>${F.linea}</b>/${F.isole.length} islands held</span><span>front at <b>${esc((F.isole[F.linea] || sel).nome)}</b></span></div>${rigaProva()}</div>
      ${giap ? `<div class="scelte rotta-giap"><button type="button" class="m-btn${rottaGiap() === 'hawaii' ? ' vola' : ''}" data-rotta="hawaii">TOWARD HAWAII</button><button type="button" class="m-btn${rottaGiap() === 'australia' ? ' vola' : ''}" data-rotta="australia">TOWARD AUSTRALIA</button></div>` : ''}
      <div class="fronte-carta">
        <svg viewBox="0 0 100 140" aria-hidden="true">
          <defs>
            <marker id="pt-b" viewBox="0 0 6 6" refX="3.6" refY="3" markerWidth="3.4" markerHeight="3.4" orient="auto"><path d="M0 0 L6 3 L0 6 Z" fill="#2d5f8f"/></marker>
            <marker id="pt-a" viewBox="0 0 6 6" refX="3.6" refY="3" markerWidth="3.4" markerHeight="3.4" orient="auto"><path d="M0 0 L6 3 L0 6 Z" fill="#e0a21a"/></marker>
            <marker id="pt-r" viewBox="0 0 6 6" refX="3.6" refY="3" markerWidth="3.4" markerHeight="3.4" orient="auto"><path d="M0 0 L6 3 L0 6 Z" fill="#d1553a"/></marker>
            <marker id="pt-g" viewBox="0 0 6 6" refX="3.6" refY="3" markerWidth="3.4" markerHeight="3.4" orient="auto"><path d="M0 0 L6 3 L0 6 Z" fill="#6f7a80"/></marker>
          </defs>
          <g class="f-griglia">${griglia}</g>
          <path class="f-rotta" d="${rotta}"/>
          ${terra}${frecce}${flotte}${rosa}
          <rect class="f-cornice" x="1.2" y="1.2" width="97.6" height="137.6" rx="1"/>
        </svg>${punti}
      </div>
      <div class="fronte-scheda ${sel.stato}">
        <div class="fs-testa"><b>${ROMANI[sel.k - 1]} · <bdi>${esc(sel.nome)}</bdi></b><small>${STATI_FRONTE[sel.stato]}</small></div>
        <p class="m-testo">${esc(sel.testo)} <span>${esc(info)}</span></p>
        <dl class="fs-numeri"><div><dt>MISSIONS DONE</dt><dd>${sel.fatte}/${sel.n}</dd></div><div><dt>CONTROL</dt><dd>${sel.controllo}%</dd></div><div><dt>ENEMY PRESSURE</dt><dd>${sel.pen}</dd></div></dl>
        <span class="avanza fs-barra"><i data-v="${(sel.controllo / 100).toFixed(3)}"></i></span>
        ${sel.stato === 'tenuta' ? (() => { const cg = cinegiornale(sel.k, 'presa', giap, rottaGiap()); return `<div class="cine"><small>PACIFIC NEWSREEL · ARCHIVE</small><b>${esc(cg.titolo)}</b><p>${esc(cg.testo)}</p></div>`; })() : ''}
        <ul class="f-elenco">${elenco}</ul>
      </div>
      <div class="scelte"><button type="button" class="m-btn" data-ico="campagna" id="f-indietro">CAMPAIGN</button>${consigliata && missioneAperta(c, consigliata).aperto ? `<button type="button" class="m-btn vola" data-ico="elica" id="f-vola" data-base${pronto() ? '' : ' disabled'}>${sel.fatte === sel.n ? 'RETAKE ISLAND' : 'NEXT MISSION'}</button>` : ''}</div>`;
    const carta = f.querySelector('.fronte-carta');
    for (const el of carta.querySelectorAll('[data-y]')) { el.style.top = `${el.dataset.y}%`; el.style.left = `${el.dataset.x}%`; }
    lunghezze(f);
    for (const b of carta.querySelectorAll('[data-isola]')) b.addEventListener('click', () => apri('fronte', { isola: +b.dataset.isola }));
    for (const b of f.querySelectorAll('[data-fmiss]')) b.addEventListener('click', () => apri('missione', { id: b.dataset.fmiss }));
    for (const b of f.querySelectorAll('[data-rotta]')) b.addEventListener('click', () => { scegliRotta(b.dataset.rotta); isolaScelta = 0; apri('fronte'); });
    $('f-indietro').addEventListener('click', () => apri('campagna'));
    $('f-vola')?.addEventListener('click', () => { if (pronto()) vola(consigliata.id); });
    collegaProva(f, 'fronte');
    return {};
  };

  // ---- (6/12 pom.) la zona della missione nel briefing: la carta cotta della minimappa (hud.js, la stessa del radar)
  // ritagliata intorno all'arena della missione, col suo cerchio. Ogni missione si vola in un posto diverso del mondo
  // (missioni.js, zona). La carta arriva con carte(), poco dopo l'avvio: se il briefing è già aperto si ridisegna lì ----
  let cartaMenu = null, zonaInVista = null;
  function disegnaZona(m) {
    const t = document.getElementById('m-zona-tela');
    if (!t || zonaInVista !== m) return;
    t.parentElement.classList.toggle('vuota', !cartaMenu);
    if (!cartaMenu) return;
    const r = t.getBoundingClientRect();
    if (r.width < 8 || r.height < 8) return;
    const dpr = Math.min(2, window.devicePixelRatio || 1), w = Math.round(r.width * dpr), h = Math.round(r.height * dpr);
    if (t.width !== w || t.height !== h) { t.width = w; t.height = h; }
    const g = t.getContext('2d'), A = arenaMissione(m);
    const P = ritaglia(g, cartaMenu, w, h, A.cx, A.cz, A.raggio * 1.4);
    g.fillStyle = 'rgba(255,181,61,.10)'; g.beginPath(); g.arc(P.X(A.cx), P.Z(A.cz), A.raggio * P.k, 0, Math.PI * 2); g.fill();
    anelloArena(g, P, A, 'rgba(255,181,61,.95)', 1.8 * dpr);
  }

  // ---- il briefing di una missione: storia, obiettivo, stelle, livello, aereo, e FLY MISSION ----
  // ---- (16/12, regole 35) il carico: l'hangar delle armi. Davide: «un'area hangar dove in base alla missione scegli
  // armamento, pilota, tipo di munizioni (senza traccianti, con traccianti…)». Le linguette: le armi (solo OPEN BATTLE e le missioni
  // d'attacco; quella del prossimo volo va per prima), il nastro delle mitragliatrici, il pilota, la livrea. Una scelta vale subito e resta su
  // questo dispositivo (hangar.js). (regole 134, Davide: «nel dogfight non ci sono razzi, non ci sono bombe, non c'è niente») Se il prossimo volo
  // non ha carichi (Dogfight, missioni senza `attacco`) la linguetta delle armi non c'è.
  // opzioni: famiglia ('libero' | 'attacco', il prossimo volo; null = nessun carico), torna (id della missione: DONE riapre il suo briefing)
  let caricoDa = {};
  riempi.carico = (opz = {}) => {
    caricoDa = { famiglia: opz.famiglia !== undefined ? opz.famiglia : caricoDa.famiglia, torna: opz.torna };
    const h = leggiHangar(), fam = caricoDa.famiglia;
    anteFam = fam;
    const car = leggi();
    const voce = (gruppo, x, scelto, extra = '') => {
      // (16/12, carriera) ciò che si sblocca con gradi e medaglie: chiuso finché non si è arrivati (carriera.js, sbloccato)
      const sb = sbloccato(car, gruppo === 'attacco' || gruppo === 'libero' ? 'carico' : gruppo, x.id);
      const nota = !sb.aperto ? `<i class="c-blocco">${LUCCHETTO} LOCKED · ${tx(sb.motivo).toUpperCase()}</i>` : sb.prova ? `<i class="c-blocco prova">OPEN FOR TESTING · ${tx(sb.motivo).toUpperCase()}</i>` : '';
      return `<button type="button" class="c-voce${scelto ? ' scelta' : ''}${sb.aperto ? '' : ' chiusa'}" data-gruppo="${gruppo}" data-id="${x.id}" aria-pressed="${scelto}"${scelto ? ' data-base' : ''}${sb.aperto ? '' : ' disabled'}>
        <b>${x.nome}</b><small>${x.testo}</small>${extra}${nota}</button>`;
    };
    const pezzi = c => [c.b && (c.siluro ? tx("1 TORPEDO") : tx(`${c.b} BOMB${c.b > 1 ? 'S' : ''}`)), c.g && tx(`${c.g} CLUSTER`), c.r && tx(`${c.r} ROCKETS`)].filter(Boolean).join(' · ') || tx('GUNS ONLY');
    const gruppo = (chiave, titolo) => `<div class="c-gruppo${fam === chiave ? ' prossimo' : ''}">
        <h3>${titolo}${fam === chiave ? ' <small class="c-prossimo">NEXT FLIGHT</small>' : ''}</h3>
        <div class="c-voci">${CARICHI[chiave].filter(c => caricoDisponibile(c, aereoScelto(leggi()))).map(c => voce(chiave, c, h[chiave] === c.id, `<i class="c-pezzi">${pezzi(c)}${c.vel !== 1 ? ` · ${tx(`${c.vel > 1 ? '+' : ''}${Math.round((c.vel - 1) * 100)}% SPEED`)}` : ''}</i>`)).join('')}</div>
      </div>`;
    const gruppi = [['libero', 'OPEN BATTLE'], ['attacco', 'STRIKE MISSIONS']];
    gruppi.sort((a, b) => (b[0] === fam) - (a[0] === fam));   // quello del prossimo volo va per primo
    // (134) le armi solo se il prossimo volo ne ha: il Dogfight e le missioni senza `attacco` volano con le sole mitragliatrici
    $('carico-foglio').innerHTML = `${fam ? `
      <div data-scheda="armi" data-titolo="WEAPONS">
        <p class="nota">Bombs and rockets are the exception: only Open Battle and strike missions carry them. The Dogfight and the other missions fly with guns only. Keys 1 · 2 · 3 (or the buttons) drop and fire. Out of ordnance or low on fuel? Land on a Midway runway and stop: 5 s to refuel and rearm.</p>
        ${gruppi.map(g => gruppo(...g)).join('')}
      </div>` : ''}
      <div data-scheda="nastro" data-titolo="AMMO BELT" data-breve="AMMO">
        <p class="nota">What goes into the .50 cal belts. Tracers show where your rounds go, but weigh less and give you away.</p>
        <div class="c-voci">${NASTRI.map(n => voce('nastro', n, h.nastro === n.id, `<i class="c-pezzi">AIR ×${n.aria} · SHIPS &amp; GROUND ×${n.terra}</i>`)).join('')}</div>
      </div>
      <div data-scheda="pilota" data-titolo="PILOT">
        <p class="nota">Who sits in the cockpit. Everyone flies the same; each has one strong point.</p>
        <div class="c-voci">${PILOTI.map(p => voce('pilota', p, h.pilota === p.id)).join('')}</div>
      </div>
      <div data-scheda="livrea" data-titolo="LIVERY">
        <p class="nota">The paint of your own plane, in the hangar and in flight. Only a tint: it changes nothing in the fight.</p>
        <div class="c-voci">${LIVREE.map(l => voce('livrea', l, h.livrea === l.id)).join('')}</div>
      </div>
      <div class="scelte"><button type="button" class="m-btn vola" data-ico="elica" id="c-fatto">DONE</button></div>`;
    const f = $('carico-foglio');
    for (const b of f.querySelectorAll('.c-voce')) b.addEventListener('click', () => {
      scriviHangar({ [b.dataset.gruppo]: b.dataset.id });
      if (b.dataset.gruppo === 'livrea') livrea(b.dataset.id);
      for (const x of f.querySelectorAll(`.c-voce[data-gruppo="${b.dataset.gruppo}"]`)) { const si = x === b; x.classList.toggle('scelta', si); x.setAttribute('aria-pressed', String(si)); }
      riassuntoCarico();
      if (b.dataset.gruppo === 'attacco' || b.dataset.gruppo === 'libero') { anteFam = b.dataset.gruppo; if (garageAperto()) gAnte = true; anteprimaArmi(); }   // l'aereo mostra subito ciò che si è scelto
    });
    $('c-fatto').addEventListener('click', () => { const id = caricoDa.torna; chiudi(); if (id) apri('missione', { id }); });
    return null;
  };
  // (18/12, Davide: «gli aerei giocano sempre senza equipaggiamento, l'equipaggiamento (solo razzi, solo bombe o tutte e due) esce con l'aereo nelle
  // partite in cui è previsto o nella battaglia libera; lì l'utente deve vedere l'aereo in un hangar e caricarsi le cose a scelta, come nel garage di
  // Need for Speed») L'aereo della vetrina è SEMPRE pulito (scena.js, ordigni.aggiorna). Si appende un carico solo nell'hangar, e solo dopo che chi guarda
  // l'ha scelto: coi tasti CLEAN · ROCKETS · BOMBS · BOTH sotto l'aereo, o nel foglio LOADOUT (linguetta delle armi, dove l'aereo si vede su tablet e PC).
  // Uscendo dall'hangar torna pulito. `gAnte`: in questa visita all'hangar si è scelto qualcosa.
  let anteFam = null, gAnte = false;
  function anteprimaArmi() {
    const foglioArmi = !foglio.hidden && foglio.dataset.pagina === 'carico' && (foglio.dataset.scheda || 'armi') === 'armi';
    if (!foglioArmi && !(gAnte && garageAperto())) { carico(null); return; }
    const fam = foglioArmi ? (anteFam || caricoDa.famiglia || null) : famigliaOra(), h = leggiHangar();
    if (!fam) { carico(null); return; }   // (134) nessun carico: l'aereo resta pulito
    const c = CARICHI[fam].find(x => x.id === h[fam]) || CARICHI[fam][0];
    carico({ b: c.b, g: c.g, r: c.r });
  }
  new MutationObserver(anteprimaArmi).observe(foglio, { attributes: true, attributeFilter: ['hidden', 'data-pagina', 'data-scheda'] });
  // i quattro tasti sotto l'aereo (nel posto libero dell'hangar, #g-carichi): pulito, solo razzi, solo bombe, tutte e due. Nel Dogfight e nelle missioni
  // d'aria non c'è nessun carico (regole 134, famigliaCarico in sim/armi.js): i tasti non compaiono. Il carico fine (pesante, grappoli, nastro, pilota) sta in LOADOUT
  const TASTI_CARICO = {
    attacco: [['guns', 'CLEAN'], ['rockets', 'ROCKETS'], ['bombs', 'BOMBS'], ['std', 'BOTH']],
  };
  TASTI_CARICO.libero = TASTI_CARICO.attacco;   // OPEN BATTLE: stesse voci, scelta propria
  function disegnaTasti() {
    const el = $('g-carichi');
    if (!el || !garageAperto()) return;
    const fam = famigliaOra(), h = leggiHangar(), car = leggi();
    if (!fam) { el.innerHTML = ''; el.hidden = true; return; }   // (134) Dogfight e missioni d'aria: nessun tasto di carico
    // il tasto acceso dice ciò che l'aereo mostra: finché non si è scelto nulla l'aereo è pulito, quindi è acceso CLEAN solo se il carico di partenza è già quello
    const scelto = CARICHI[fam].find(x => x.id === h[fam]), pulitoDiPartenza = !!scelto && !scelto.b && !scelto.g && !scelto.r;
    el.innerHTML = TASTI_CARICO[fam].map(([id, nome]) => {
      const sb = sbloccato(car, 'carico', id), acceso = h[fam] === id && (gAnte || pulitoDiPartenza);
      return `<button type="button" class="g-chip" data-fam="${fam}" data-id="${id}" aria-pressed="${acceso}"${sb.aperto ? '' : ' disabled'}>${nome}</button>`;
    }).join('');
    el.hidden = false;
    for (const b of el.querySelectorAll('.g-chip')) b.addEventListener('click', () => {
      scriviHangar({ [b.dataset.fam]: b.dataset.id });
      gAnte = true;
      disegnaTasti(); riassuntoCarico(); anteprimaArmi();
      if (nav.naviga()) nav.scegli(el.querySelector(`.g-chip[data-id="${b.dataset.id}"]`));
    });
  }
  // la riga del carico nell'hangar a tutto schermo (sotto i dati dell'aereo): cosa si porta nel prossimo volo
  function famigliaOra() {
    if (gDa.tipo === 'briefing') return MISSIONE[gDa.id]?.attacco ? 'attacco' : null;
    return modalitaOra === 'esplora' ? 'libero' : null;   // (18/12) OPEN BATTLE ha la sua scelta, che parte pulita; (134) il Dogfight e le missioni d'aria nessun carico
  }
  function riassuntoCarico() {
    disegnaTasti();
    const el = $('g-carico-t');
    if (!el) return;
    const h = leggiHangar(), fam = famigliaOra(), c = fam ? CARICHI[fam].find(x => x.id === h[fam]) : null;
    el.textContent = `${c ? c.nome + ' · ' : ''}${NASTRI.find(x => x.id === h.nastro).nome} · ${PILOTI.find(x => x.id === h.pilota).nome}`;
  }

  riempi.missione = ({ id }) => {
    const m = MISSIONE[id] || prossimaMissione(leggi());
    const c = leggi(), a = missioneAperta(c, m), s = stelleDi(c, m.id), r = c.missioni[m.id];
    const k = CAPITOLI.find(x => x.id === m.capitolo), n = missioniDi(m.capitolo).indexOf(m) + 1;
    const livello = m.livello ? 'Hard, always' : 'Standard';
    const aiuto = { facile: 'Easy', medio: 'Medium', difficile: 'Hard' }[$('o-aiuto').value] || 'Medium';
    const prove = [['Complete the mission', s[0]], ...m.stelle.map((st, i) => [dalLato(testoStella(st)), s[i + 1]])];
    const puoi = a.aperto && pronto();
    $('missione-foglio').innerHTML = `
      <span class="timbro" aria-hidden="true">${giapponese(aereoScelto(c)) ? 'IMPERIAL NAVY ORDERS' : 'ORDERS'}</span>
      <p class="m-cap">CHAPTER ${ROMANI[k.id - 1]} · ${k.nome} · MISSION ${n}</p>
      <p class="m-testo">${dalLato(m.testo)}</p>
      <div class="m-zona"><canvas id="m-zona-tela" aria-hidden="true"></canvas><span class="m-luogo"><small>AREA OF OPERATIONS</small>${m.zona.luogo}</span><b class="m-nord" aria-hidden="true">N</b></div>
      <h3>OBJECTIVE</h3>
      <ul class="m-lista obiettivi">${m.obiettivi.map(o => `<li>${dalLato(testoObiettivo(o, m))}</li>`).join('')}</ul>
      <h3>STARS ${stelle(s)}</h3>
      <ul class="m-lista prove">${prove.map(([t, x]) => `<li class="${x ? 'si' : ''}">${STELLA}<span>${t}</span></li>`).join('')}</ul>
      ${GREGARI_CAPITOLO[m.capitolo] ? `<h3>YOUR WINGMEN</h3>
      <ul class="squadra">${anteprimaSquadra(GREGARI_CAPITOLO[m.capitolo]).map((p, k) => `<li class="${p.s === 1 ? 'ferito' : ''}"><b>${esc(nomeCompagno(p))}</b><small>${giapponese(aereoScelto(c)) ? 'SAKURA' : 'RED'} ${k ? 'THREE' : 'TWO'} · ${p.a} ${p.a === 1 ? 'kill' : 'kills'} · ${p.v} ${p.v === 1 ? 'flight' : 'flights'}${p.provisorio ? ' · new arrival' : ''}</small></li>`).join('')}</ul>` : ''}
      <h3>CHALLENGES <small>+100 points each, once</small></h3>
      <ul class="m-lista sfide">${sfideDi(m).map((f, i) => `<li class="${r?.sfide?.[i] ? 'si' : ''}">${SIGILLO}<span><b>${f.nome}</b> ${f.testo}</span></li>`).join('')}</ul>
      <dl class="m-info">
        <div><dt>LEVEL</dt><dd>${livello}</dd></div>
                <div><dt>LOADOUT</dt><dd><button type="button" class="m-aereo" id="m-carico" aria-label="Change loadout">${(() => { const h = leggiHangar(); return m.attacco ? CARICHI.attacco.find(x => x.id === h.attacco).nome : 'CLEAN'; })()}<span>CHANGE</span></button></dd></div>
        <div><dt>AIM HELP</dt><dd>${aiuto} (as in Settings)</dd></div>
        <div><dt>PLANE</dt><dd><button type="button" class="m-aereo" id="m-aereo" aria-label="Change plane: now ${AEREO[aereoScelto(c)].nome}">${AEREO[aereoScelto(c)].nome}<span>CHANGE</span></button></dd></div>
        <div><dt>BEST</dt><dd>${r?.tempo ? tempoMissione(r.tempo) : '—'}${r?.volte ? ` · ${r.volte} ${r.volte === 1 ? 'try' : 'tries'}` : ''}</dd></div>
      </dl>
      ${a.prova ? `<p class="nota">Open for testing. In the full game: ${tx(a.motivo).charAt(0).toLowerCase() + tx(a.motivo).slice(1)}.</p>` : !a.aperto ? `<p class="nota">Locked: ${a.motivo}.</p>` : ''}
      <div class="scelte">
        <button type="button" class="m-btn" data-ico="campagna" id="m-indietro">CAMPAIGN</button>
        <button type="button" class="m-btn vola" data-ico="elica" id="m-vola"${puoi ? ' data-base' : ' disabled'}>FLY MISSION</button>
      </div>`;
    $('m-indietro').addEventListener('click', () => apri('campagna', { scheda: `c${m.capitolo}` }));
    $('m-aereo').addEventListener('click', () => apriGarage({ tipo: 'briefing', id: m.id }));
    $('m-carico').addEventListener('click', () => apri('carico', { famiglia: m.attacco ? 'attacco' : null, torna: m.id, scheda: 'armi' }));
    zonaInVista = m;
    requestAnimationFrame(() => disegnaZona(m));
    $('m-vola').addEventListener('click', () => { if (pronto()) vola(m.id); });
    return { titolo: m.nome };
  };

  // ---- il debriefing: a fine missione (main.js), con il rapporto della carriera (carriera.js, contaVolo) ----
  // (6/12, Davide: «presenti breve recap, statistiche, trofei… transizione in maniera dolce») il foglio arriva dopo
  // l'epilogo (main.js) e si compone a tempo: l'esito, le stelle una alla volta, i numeri del volo, gli obiettivi, i
  // punti riga per riga col totale che conta, i trofei nuovi. Un tocco sul foglio mostra tutto subito; col «movimento
  // ridotto» è tutto subito. I numeri del volo sono quelli del passo della fine (main.js, chiudiVolo)
  let debrief = null, contaFine = null, fermaCmd = null;   // fermaCmd: ferma la frase del comandante del debriefing
  // (18/12) la pausa: il foglio degli ordini col punto della missione (obiettivi fatti o falliti e prove per le stelle), per chi in volo non ricorda
  // più che cosa doveva fare. Vuoto se non si vola una missione della campagna (Dogfight, OPEN BATTLE, scuola, sopravvivenza). Dal lato giapponese
  // i testi sono quelli dell'altra parte (dalLato). Lo scrive main.js (mostra) nell'elemento #pausa-obiettivi
  function pausaObiettivi(s) {
    const m = s?.mis?.def;
    if (!m || m.sopravvivenza || !m.obiettivi) return '';
    const fatti = s.mis.fatti || [];
    const riga = (t, cls) => `<li class="${cls}">${cls === 'si' ? STELLA : ''}<span>${t}</span></li>`;
    return `<h3>${esc(m.nome)}</h3><p class="po-sotto">OBJECTIVES</p>
      <ul class="m-lista obiettivi po-lista">${m.obiettivi.map((o, i) => riga(dalLato(testoObiettivo(o, m)), fatti[i] > 0 ? 'si' : fatti[i] < 0 ? 'no' : '')).join('')}</ul>
      <p class="po-sotto">FOR THE STARS</p>
      <ul class="m-lista prove po-lista">${m.stelle.map(x => riga(dalLato(testoStella(x)), '')).join('')}</ul>`;
  }
  riempi.debriefing = () => {
    const { s, rapporto: r, fine } = debrief || {};
    if (!s?.mis) return {};
    if (s.mis.def.sopravvivenza) return debriefingSurv(s, r, fine);
    const f = fine || { passi: s.finitoAl >= 0 ? s.finitoAl : s.passo, abbattuti: s.abbattuti + (s.abbattutiBattaglia | 0), spari: s.spari, centrati: s.centrati, abbattutoVolte: s.abbattutoVolte };
    const numeri = [
      ['ENEMIES DOWN', String(f.abbattuti)],
      ['ACCURACY', f.spari ? `${Math.round(f.centrati / f.spari * 100)}%` : '—'],
      ['FLIGHT TIME', tempoMissione(f.passi)],
      ['TIMES SHOT DOWN', String(f.abbattutoVolte)],
    ].map(([t, v]) => `<div><dt>${t}</dt><dd>${v}</dd></div>`).join('');
    const m = s.mis.def, ok = s.esito > 0, st = r?.missione?.stelle || [0, 0, 0], nuove = r?.missione?.nuove || [];
    const fatti = s.mis.fatti;
    const prove = [
      ...m.obiettivi.map((o, i) => [dalLato(testoObiettivo(o, m)), fatti[i] > 0, fatti[i] < 0]),
      ...m.stelle.map((x, i) => [dalLato(testoStella(x)), !!st[i + 1], ok && !st[i + 1]]),
    ];
    const righe = (r?.righe || []).map(([t, p]) => `<div><dt>${t}</dt><dd>+${mille(p)}</dd></div>`).join('');
    const trofei = (r?.trofei || []).map(id => trofeo(id)).filter(Boolean)
      .map(t => `<li class="preso"><span class="coppa" aria-hidden="true"></span><b>${t.nome}</b><small>${t.testo}</small></li>`).join('');
    const sf = r?.missione?.sfide || [0, 0], sfn = r?.missione?.sfideNuove || [0, 0];
    const sfide = ok ? sfideDi(m).map((f, i) => `<li class="${sf[i] ? 'si' : 'no'}${sfn[i] ? ' nuova' : ''}">${SIGILLO}<span><b>${f.nome}</b> ${f.testo}</span></li>`).join('') : '';
    const medaglieNuove = (r?.medaglie || []).map(id => MEDAGLIA[id]).filter(Boolean)
      .map(md => `<li class="presa">${medagliaSvg(md)}<b>${md.nome}</b>${nastrino(md)}<small>${esc(motivazione(md.id, leggi()))}</small></li>`).join('');
    const aerei = (r?.aerei || []).map(id => AEREO[id]).map(a => `<li><span><b>${a.nome}</b> ${a.pronto ? 'is ready in the hangar.' : 'unlocked: it flies as soon as it leaves the workshop.'}</span></li>`).join('');
    const grado = r && r.grado >= 0 ? `<li><span>Promoted to <b>${GRADI[r.grado].nome}</b>.</span></li>` : '';
    // (16/12) la cerimonia di promozione: il timbro, il grado nuovo e il radiogramma del comando
    const promo = r && r.grado >= 0 ? (() => {
      const nuovo = GRADI[r.grado], vecchio = GRADI[r.grado - 1], cs = leggi().pilota.nominativo || 'PILOT';
      return `<div class="d-promo"><span class="timbro-promo" aria-hidden="true">PROMOTED</span>
        <div class="promo-gradi"><span class="grado-ins">${vecchio ? insegna(vecchio) : ''}</span><i aria-hidden="true">›</i><span class="grado-ins grande">${insegna(nuovo)}</span></div>
        <b>${nuovo.nome}</b>
        <p class="radiogramma"><small>WIRELESS · PRIORITY</small><span class="rg-testo">BASE TO ${esc(cs)}: ORDERS CAME THROUGH. YOU ARE PROMOTED TO ${nuovo.nome}, EFFECTIVE IMMEDIATELY. WELL DONE. OUT.</span></p></div>`;
    })() : '';
    const squadra = (r?.squadra || []).map(e => `<li class="${e.tipo}"><span><b>${esc(e.nome)}</b> ${e.tipo === 'caduto' ? 'was shot down and did not come back.' : e.tipo === 'ferito' ? 'was shot down, but bailed out and is back wounded.' : e.tipo === 'rinforzo' ? 'arrives as a reinforcement.' : e.tipo === 'perso' ? 'was wounded in the fall of the island.' : `is promoted to ${e.grado}.`}</span></li>`).join('');
    const fr = r?.fronte, nomeIsola = fr ? isoleDi(giapponese(aereoScelto(leggi())), rottaGiap())[fr.k - 1].nome : '';
    const cg = fr && fr.cambia ? cinegiornale(fr.k, fr.cambia, giapponese(aereoScelto(leggi())), rottaGiap()) : null;
    const notiziaFronte = !fr ? '' : fr.cambia === 'presa' ? `<b>${esc(nomeIsola)} is ours.</b> The front moves forward.`
      : fr.cambia === 'persa' ? `<b>Counterattack: ${esc(nomeIsola)} is lost.</b> The front falls back. Win a mission there to retake it.`
      : fr.cambia === 'ripresa' ? `<b>${esc(nomeIsola)} is retaken.</b> The front holds.`
      : fr.riuscita ? `${esc(nomeIsola)}: enemy pressure down to ${fr.pen}.` : `${esc(nomeIsola)}: enemy pressure up to ${fr.pen}.`;
    const dopo = ok ? missioneDopo(m.id) : null;
    const c = leggi(), dopoAperta = dopo && missioneAperta(c, dopo).aperto;
    $('debriefing-foglio').innerHTML = `
      <div class="d-testa ${ok ? 'ok' : 'ko'}"><b>${ok ? 'MISSION COMPLETE' : 'MISSION FAILED'}</b><small>${m.nome} · ${tempoMissione(s.finitoAl >= 0 ? s.finitoAl : s.passo)}${r?.missione?.record && ok ? ' · NEW BEST' : ''}</small></div>
      <div class="d-comandante">${comandanteSvg(giapponese(aereoScelto(c)))}<p class="cmd-testo" aria-live="polite"></p></div>
      ${promo}
      <div class="d-stelle">${stelle(st, nuove)}</div>
      <dl class="d-numeri">${numeri}</dl>
      <ul class="m-lista d-prove">${prove.map(([t, si, no]) => `<li class="${si ? 'si' : no ? 'no' : ''}">${STELLA}<span>${t}</span></li>`).join('')}</ul>
      <h3 class="d-h">POINTS</h3>
      <dl class="d-punti">${righe || '<div><dt>No points this time</dt><dd>+0</dd></div>'}<div class="totale"><dt>TOTAL</dt><dd>+${mille(r?.totale || 0)}</dd></div></dl>
      <p class="nota d-carriera">Career: ${mille(c.punti)} points · ★ ${stelleTotali(c)}/${STELLE_MAX}</p>
      ${sfide ? `<h3 class="d-h">CHALLENGES</h3><ul class="m-lista d-sfide sfide">${sfide}</ul>` : ''}
      ${notiziaFronte ? `<h3 class="d-h">THE FRONT</h3><p class="d-fronte ${fr.cambia || (fr.riuscita ? 'su' : 'giu')}">${notiziaFronte}</p>${cg ? `<div class="cine"><small>PACIFIC NEWSREEL</small><b>${esc(cg.titolo)}</b><p class="rg-testo">${esc(cg.testo)}</p></div>` : ''}` : ''}
      ${squadra ? `<h3 class="d-h">YOUR SQUADRON</h3><ul class="m-lista d-squadra">${squadra}</ul>` : ''}
      ${medaglieNuove ? `<h3 class="d-h">MEDALS AWARDED</h3><ul class="medaglie">${medaglieNuove}</ul>` : ''}
      ${trofei ? `<h3 class="d-h">NEW TROPHIES</h3><ul class="trofei">${trofei}</ul>` : ''}
      ${aerei || grado ? `<ul class="m-lista d-novita">${grado}${aerei}</ul>` : ''}
      <div class="scelte tre">
        <button type="button" class="m-btn" data-ico="campagna" id="d-campagna">CAMPAIGN</button>
        <button type="button" class="m-btn" data-ico="rivedi" id="d-ancora"${ok && dopoAperta ? '' : ' data-base'}>RETRY</button>
        ${dopoAperta ? `<button type="button" class="m-btn vola" data-ico="elica" id="d-dopo" data-base>NEXT MISSION</button>` : ''}
      </div>
      <div class="scelte"><button type="button" class="m-btn" data-ico="rivedi" id="d-replay" data-base>WATCH REPLAY</button><button type="button" class="m-btn" data-ico="briefing" id="d-tieni" data-base>SAVE REPLAY</button><button type="button" class="m-btn" data-ico="rivedi" id="d-momenti" data-base>BEST MOMENTS</button><button type="button" class="m-btn" data-ico="briefing" id="d-clip" data-base>SAVE CLIP</button></div>
      <p class="nota" id="d-tieni-esito" role="status"></p>`;
    $('d-tieni').addEventListener('click', () => { $('d-tieni-esito').textContent = preferiti.MESSAGGIO[preferiti.aggiungi(caricaUltimo(), m.nome)]; });
    $('d-campagna').addEventListener('click', () => apri('campagna', { scheda: `c${m.capitolo}` }));
    $('d-ancora').addEventListener('click', () => { if (pronto()) vola(m.id); });
    $('d-dopo')?.addEventListener('click', () => { if (pronto()) vola(dopo.id); });
    componi($('debriefing-foglio'), r?.totale || 0, nuove.some(Boolean));
    scriviRadiogramma($('debriefing-foglio'));
    // (16/12) il comandante: la frase a macchina con la bocca a tempo (comandante.js). Le frasi si traducono intere prima di essere battute
    fermaCmd?.(); const sq = r?.squadra || [], frase = fraseComandante({ ok, abbattuti: f.abbattuti, nominativo: c.pilota.nominativo, giap: giapponese(aereoScelto(c)), abbattutoVolte: f.abbattutoVolte,
      caduti: sq.filter(e => e.tipo === 'caduto').map(e => e.nome), feriti: sq.filter(e => e.tipo === 'ferito').map(e => e.nome), stelle: st.filter(Boolean).length,
      precisione: f.spari ? Math.round(f.centrati / f.spari * 100) : null, record: !!r?.missione?.record });
    fermaCmd = parlaComandante($('debriefing-foglio').querySelector('.cmd-ritratto'), $('debriefing-foglio').querySelector('.cmd-testo'), frase);
    return { titolo: ok ? 'DEBRIEFING' : 'DEBRIEFING · MISSION FAILED' };
  };
  // (16/12) il debriefing della sopravvivenza: punteggio, ondate, il posto in classifica
  function debriefingSurv(s, r, fine) {
    const f = fine || { passi: s.finitoAl >= 0 ? s.finitoAl : s.passo, abbattuti: s.abbattuti + (s.abbattutiBattaglia | 0), spari: s.spari, centrati: s.centrati, abbattutoVolte: s.abbattutoVolte };
    const sv = r?.surv, S = leggi().sopravvivenza, punti = sv ? sv.punti : punteggioSurv(s);
    const numeri = [
      ['WAVES CLEARED', String(s.mis.completate)],
      ['ENEMIES DOWN', String(f.abbattuti)],
      ['ACCURACY', f.spari ? `${Math.round(f.centrati / f.spari * 100)}%` : '—'],
      ['FLIGHT TIME', tempoMissione(f.passi)],
      ['SHIPS SUNK', String(s.navi.filter(n => !n.vivo && !n.dorm && n.squadra === GIAPPONE).length)],
      ['DECK LANDINGS', String(s.mis.appontaggi | 0)],
      ['LIVES USED', `${Math.min(SURV.vite, (s.abbattutoVolte | 0) + (s.schianti | 0))} / ${SURV.vite}`],
      ['BOMBS DROPPED', String(s.bombe | 0)],
    ].map(([t, v]) => `<div><dt>${t}</dt><dd>${v}</dd></div>`).join('');
    const righe = (r?.righe || []).map(([t, p]) => `<div><dt>${t}</dt><dd>+${mille(p)}</dd></div>`).join('');
    const trofei = (r?.trofei || []).map(id => trofeo(id)).filter(Boolean)
      .map(t => `<li class="preso"><span class="coppa" aria-hidden="true"></span><b>${t.nome}</b><small>${t.testo}</small></li>`).join('');
    const grado = r && r.grado >= 0 ? `<li><span>Promoted to <b>${GRADI[r.grado].nome}</b>.</span></li>` : '';
    $('debriefing-foglio').innerHTML = `
      <div class="d-testa ok"><b>SURVIVAL OVER</b><small>${mille(punti)} POINTS${sv?.record ? ' · NEW RECORD' : sv?.posto ? ` · No. ${sv.posto} IN THE TOP ${TOP_MAX}` : ''}</small>${sv?.mod ? `<small>MODIFIER ${esc(MODIFICATORI[sv.mod].nome)} · score ×${MODIFICATORI[sv.mod].molt}</small>` : ''}${sv?.sfida ? `<small>DAILY CHALLENGE ${esc(sv.sfida)} · best today ${mille(sv.giorno)}${sv.giornoMeglio ? ' · NEW BEST' : ''}</small>` : ''}</div>
      <dl class="d-numeri">${numeri}</dl>
      <h3 class="d-h">TOP ${TOP_MAX}</h3>
      ${classificaSurv(S, sv?.posto ? sv.posto - 1 : -1)}
      <h3 class="d-h">CAREER POINTS</h3>
      <dl class="d-punti">${righe || '<div><dt>No points this time</dt><dd>+0</dd></div>'}<div class="totale"><dt>TOTAL</dt><dd>+${mille(r?.totale || 0)}</dd></div></dl>
      ${trofei ? `<h3 class="d-h">NEW TROPHIES</h3><ul class="trofei">${trofei}</ul>` : ''}
      ${grado ? `<ul class="m-lista d-novita">${grado}</ul>` : ''}
      <div class="scelte">
        <button type="button" class="m-btn" data-ico="rivedi" id="d-ancora" data-base>FLY AGAIN</button>
        <button type="button" class="m-btn" data-ico="rivedi" id="d-replay">WATCH REPLAY</button>
        <button type="button" class="m-btn" data-ico="rivedi" id="d-momenti">BEST MOMENTS</button>
        <button type="button" class="m-btn" data-ico="briefing" id="d-clip">SAVE CLIP</button>
        ${sv ? '<button type="button" class="m-btn primario" data-ico="briefing" id="d-condividi">SHARE SCORE</button>' : ''}
      </div>
      <p class="nota" id="d-condividi-esito" role="status"></p>`;
    $('d-ancora').addEventListener('click', () => { if (pronto()) vola(SOPRAVVIVENZA.id, !!sv?.sfida, sv?.sfida ? '' : (sv?.mod || '')); });
    if (sv) $('d-condividi').addEventListener('click', () => condividiSurv(sv, $('d-condividi-esito')));
    componi($('debriefing-foglio'), r?.totale || 0, false);
    return { titolo: 'DEBRIEFING · SURVIVAL' };
  }
  // (16/12) il radiogramma di promozione si scrive lettera per lettera, con la telescrivente (suoni.js). Col «movimento ridotto»
  // il testo c'è subito e il suono no
  let rgTimer = 0;
  function scriviRadiogramma(radice) {
    clearInterval(rgTimer);
    const el = radice.querySelector('.rg-testo');
    if (!el) return;
    const testo = el.textContent, periodo = 0.04;
    if (matchMedia('(prefers-reduced-motion: reduce)').matches) return;
    el.innerHTML = '<span></span><span class="rg-resto"></span>';
    const [sc, re] = el.children; re.textContent = testo;
    let i = 0;
    const via = setTimeout(() => {
      telescrivente(testo, periodo);
      rgTimer = setInterval(() => { i++; sc.textContent = testo.slice(0, i); re.textContent = testo.slice(i); if (i >= testo.length) clearInterval(rgTimer); }, periodo * 1000);
    }, 900);
    // se il foglio si richiude o si rifà, il testo resta com'è: niente
    void via;
  }
  // il debriefing a tempo: a ogni parte il suo ritardo (--d, dal codice: la CSP non accetta style="…"), il totale che
  // conta da 0 quando arriva la sua riga
  // (16/12) i numeri del volo salgono da 0 (abbattimenti, precisione...) mentre la loro scheda compare
  function contaNumero(dd, ritardo, sez) {
    const m = dd && /^(\d+)(%?)$/.exec(dd.textContent);
    if (!m) return;
    const fin = +m[1], suf = m[2], inizio = performance.now() + ritardo * 1000;
    dd.textContent = '0' + suf;
    const passo = ora => {
      if (!dd.isConnected) return;
      if (sez.classList.contains('subito')) { dd.textContent = fin + suf; return; }
      const k = Math.max(0, Math.min(1, (ora - inizio) / 700));
      dd.textContent = Math.round(fin * (1 - (1 - k) ** 3)) + suf;
      if (k < 1) requestAnimationFrame(passo);
    };
    requestAnimationFrame(passo);
  }
  function componi(sez, totale, stelleNuove) {
    sez.classList.remove('subito');
    contaFine?.();
    const dd = sez.querySelector('.d-punti .totale dd');
    if (matchMedia('(prefers-reduced-motion: reduce)').matches) { contaFine = null; return; }
    let t = 0;
    const entra = (el, passo, d0 = t) => { if (!el) return; el.classList.add('d-entra'); el.style.setProperty('--d', `${d0.toFixed(2)}s`); t = d0 + passo; };
    entra(sez.querySelector('.d-testa'), 0.25);
    entra(sez.querySelector('.d-stelle'), stelleNuove ? 0.85 : 0.3);
    for (const el of sez.querySelectorAll('.d-numeri>div')) { const t0 = t; entra(el, 0.09); contaNumero(el.querySelector('dd'), t0 + 0.1, sez); }
    t += 0.12;
    entra(sez.querySelector('.d-prove'), 0.3);
    entra(sez.querySelector('.d-h'), 0.1);
    let quando = t;
    // le righe dei punti: dt e dd insieme (la riga è display:contents, senza scatola da animare)
    for (const riga of sez.querySelectorAll('.d-punti>div')) { quando = t; for (const x of riga.children) entra(x, 0.13, quando); }
    entra(sez.querySelector('.d-carriera'), 0.2, t + 0.55);
    for (const el of sez.querySelectorAll('h3.d-h ~ h3.d-h, .trofei li, .d-novita li, .d-sfide li, .medaglie li, .d-promo')) entra(el, 0.16);
    entra(sez.querySelector('.scelte.tre'), 0.2, t + 0.3);
    // il totale: da 0 al numero vero in 0,8 s, a partire da quando compare la sua riga
    let fatto = false, avvio = 0;
    const scrivi = v => { dd.textContent = `+${mille(v)}`; };
    contaFine = () => { if (fatto) return; fatto = true; scrivi(totale); };
    if (!dd || !totale) return;
    scrivi(0);
    const inizio = performance.now() + quando * 1000;
    const conta = ora => {
      if (fatto || !dd.isConnected) return;
      if (!avvio && ora < inizio) { requestAnimationFrame(conta); return; }
      avvio = avvio || ora;
      const k = Math.min(1, (ora - avvio) / 800), e = 1 - (1 - k) ** 3;
      scrivi(Math.round(totale * e));
      if (k < 1) requestAnimationFrame(conta); else fatto = true;
    };
    requestAnimationFrame(conta);
  }
  // un tocco sul debriefing (non sui pulsanti) mostra tutto subito
  $('debriefing-foglio').addEventListener('pointerdown', e => {
    if (e.target.closest('button')) return;
    $('debriefing-foglio').classList.add('subito');
    contaFine?.();
  });
  function debriefing(s, rapporto, fine) {
    debrief = { s, rapporto, fine };
    apri('debriefing');
  }

  // un volo finito (o lasciato dopo VOLO_MINIMO secondi): punti, missione, trofei nella carriera (carriera.js). Ogni volo
  // conta una volta sola. Torna il rapporto (o null)
  function registraVolo(s) {
    const r = contaVolo(s);
    if (r) { mostraPilota(); mostraHangar(); aggiornaScelta(); }
    return r;
  }


  // ---- la modalità scelta: la scritta sotto FLY e la nota del campo di battaglia ----
  let modalitaOra = 'dogfight';
  function modalita(m) {
    modalitaOra = m;
    $('vai').dataset.sotto = SOTTO_VIA[m] || '';
    $('campo-nota').textContent = dalLato(NOTE[m] || '');
  }

  // ---- le carte: le miniature delle due modalità e il radar ----
  // la carta cotta (hud.js) ritagliata intorno a (cx, cz), mezza altezza `mezzo` metri, nella tela `t` (w × h px)
  function ritaglia(g, carta, w, h, cx, cz, mezzo) {
    const k = h / 2 / mezzo, kb = carta.tela.width / carta.lato;   // pixel della tela e della carta per metro
    g.fillStyle = 'rgb(17,40,50)'; g.fillRect(0, 0, w, h);
    const mx = w / 2 / k;
    const sx0 = (cx - mx - carta.x0) * kb, sz0 = (cz - mezzo - carta.z0) * kb;
    g.imageSmoothingEnabled = true; g.imageSmoothingQuality = 'high';
    g.drawImage(carta.tela, sx0, sz0, 2 * mx * kb, 2 * mezzo * kb, 0, 0, w, h);
    return { X: x => w / 2 + (x - cx) * k, Z: z => h / 2 + (z - cz) * k, k };
  }
  function anelloArena(g, P, A, colore, spessore) {
    g.save(); g.setLineDash([5, 4]); g.lineWidth = spessore; g.strokeStyle = colore;
    g.beginPath(); g.arc(P.X(A.cx), P.Z(A.cz), A.raggio * P.k, 0, Math.PI * 2); g.stroke(); g.restore();
  }
  // il proprio aereo: un triangolo che punta dove guarda il muso alla partenza
  function mio(g, P, s, r, colore) {
    const q = s.q || [1, 0, 0, 0];
    // il muso (asse −z dell'aereo) ruotato col quaternione, sul piano orizzontale
    const [w, x, y, z] = q;
    const fx = -(2 * (x * z + w * y)), fz = -(1 - 2 * (x * x + y * y));
    const a = Math.atan2(fx, -fz);
    g.save(); g.translate(P.X(s.pos[0]), P.Z(s.pos[2])); g.rotate(a);
    g.beginPath(); g.moveTo(0, -r * 1.4); g.lineTo(r, r); g.lineTo(0, r * 0.45); g.lineTo(-r, r); g.closePath();
    g.fillStyle = colore; g.fill(); g.lineWidth = 1; g.strokeStyle = 'rgba(0,0,0,.6)'; g.stroke(); g.restore();
  }
  function contatti(g, P, s, nemico, amico, r) {
    const punto = (x, z, col, rr = r) => { g.beginPath(); g.arc(P.X(x), P.Z(z), rr, 0, Math.PI * 2); g.fillStyle = col; g.fill(); };
    for (const n of s.navi || []) if (n.vivo !== false) {
      const col = amica(n.squadra || 0) ? amico : nemico;
      g.fillStyle = col; g.fillRect(P.X(n.x) - r * 1.3, P.Z(n.z) - r * 0.7, r * 2.6, r * 1.4);
    }
    for (const lista of [s.aTerra, s.mezzi, s.contraerea]) for (const t of lista || []) if (t.vivo !== false && !amica(t.squadra || 0)) punto(t.x, t.z, nemico, r * 0.7);
    for (const z of s.zeri || []) if (z.vivo) punto(z.x, z.z, nemico, r);
  }

  const miniature = [...document.querySelectorAll('#modalita .campo canvas')];
  const radar = $('radar-tela');
  function carte(s, cartaDi) {
    let carta = null;
    try { carta = cartaDi(s); } catch { carta = null; }
    if (!carta) return;
    cartaMenu = carta;
    if (zonaInVista && !foglio.hidden && foglio.dataset.pagina === 'missione') disegnaZona(zonaInVista);
    // le miniature: l'arena per il Dogfight, tutta l'area per OPEN BATTLE
    for (const t of miniature) {
      const g = t.getContext('2d'), w = t.width, h = t.height;
      if (t.closest('.campo').dataset.modalita === 'dogfight') {
        const P = ritaglia(g, carta, w, h, ARENA.cx, ARENA.cz, ARENA.raggio * 1.3);
        anelloArena(g, P, ARENA, 'rgba(255,181,61,.95)', 1.6);
      } else ritaglia(g, carta, w, h, AREA.cx, AREA.cz, AREA.muro * 1.02);
    }
    // il radar: si disegna solo se si vede (sul telefono non c'è)
    const lato = radar.getBoundingClientRect().width;
    if (lato < 8) return;
    const dpr = Math.min(2, window.devicePixelRatio || 1), L = Math.round(lato * dpr);
    if (radar.width !== L) { radar.width = L; radar.height = L; }
    // (6/12 pom.) l'arena della partita: dopo una missione è quella della sua zona
    const g = radar.getContext('2d'), A = s.arena, arena = !!A;
    const cx = arena ? A.cx : AREA.cx, cz = arena ? A.cz : AREA.cz, mezzo = arena ? A.raggio * 1.25 : AREA.muro;
    g.save();
    g.beginPath(); g.arc(L / 2, L / 2, L / 2, 0, Math.PI * 2); g.clip();
    const P = ritaglia(g, carta, L, L, cx, cz, mezzo);
    // fosforo verde: la carta tinta (multiply) e un velo scuro
    g.globalCompositeOperation = 'multiply'; g.fillStyle = '#4fe38a'; g.fillRect(0, 0, L, L);
    g.globalCompositeOperation = 'source-over'; g.fillStyle = 'rgba(0,22,10,.38)'; g.fillRect(0, 0, L, L);
    // cerchi della distanza e croce
    g.strokeStyle = 'rgba(150,255,175,.32)'; g.lineWidth = Math.max(1, dpr * 0.8);
    for (const f of [1 / 3, 2 / 3]) { g.beginPath(); g.arc(L / 2, L / 2, L / 2 * f, 0, Math.PI * 2); g.stroke(); }
    g.beginPath(); g.moveTo(L / 2, 0); g.lineTo(L / 2, L); g.moveTo(0, L / 2); g.lineTo(L, L / 2); g.stroke();
    if (arena) anelloArena(g, P, A, 'rgba(255,190,90,.85)', 1.4 * dpr);
    contatti(g, P, s, '#ff4b3a', '#7fd7ff', 2.6 * dpr);
    mio(g, P, s, 4.2 * dpr, '#c9ffd6');
    g.restore();
  }

  return {
    apri, chiudi, chiudiTutto, aperto, registraVolo, debriefing, modalita, carte, pad: nav.pad,
    // fuori dal volo: anche l'aereo sopra FLY torna giusto (i punti di un volo appena finito possono averne aperto uno)
    entra: () => { aggiornaScelta(); nav.entra(); },
    garage: garageAperto, apriGarage, aggiorna, salvataggio, pausaObiettivi,
  };
}
