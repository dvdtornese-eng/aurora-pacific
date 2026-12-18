// Aurora Squadron: Pacific 1942 — l'apertura del gioco (9/12): caricamento, trailer, passaggio al menu, menu dal vivo.
//
// Davide (9/12, «MASTER PROMPT»): una schermata di caricamento cinematografica che dice il vero avanzamento; un trailer
// fatto col motore del gioco, che parte da solo e si salta; il passaggio al menu senza nero; dietro il menu una scena
// viva. Giro 2 (9/12 sera): il trailer si rivede a OGNI ricarica della pagina. Giro 3 (10/12, «INTRO TRAILER AAA»):
// 36 s, i suoni registrati (fonica.js) e:
//   · parte da solo anche se il browser tiene l'audio bloccato: niente più «tocca per cominciare». Le immagini partono
//     subito, in basso a destra si legge TAP FOR SOUND; il primo tocco (o tasto) sblocca l'audio e il trailer si sente
//     dal punto dove è arrivato, musica compresa. Sbloccato, per un attimo si legge SOUND ON
//   · SKIP si vede dal primo istante, anche durante il caricamento (allora vuol dire: niente trailer, dritti al menu).
//     Esc salta sempre; un tocco su SKIP salta sempre; con l'audio già acceso salta anche un tocco o un tasto qualsiasi
//   · saltare (o finire) succede una volta sola: si ferma la regia, la fonica sfuma e si ferma, la memoria dei suoni e
//     della musica si rende, il menu entra una volta
//   · se qualcosa nel trailer va storto (un errore nel fotogramma) si va al menu, non si resta su uno schermo fermo
//   · le inquadrature dalla cabina hanno la fotografia della cabina del P-51D (grafica/cabine.js) sopra la scena, alla
//     scala vera degli angoli, come la visuale COCKPIT del gioco
//
// Le fasi (il gioco intanto resta nel modo 'menu' di main.js):
//   carica   la laguna di Midway vista dall'alto (copione CARICAMENTO), il marchio al centro, la riga dell'avanzamento
//   trailer  il copione TRAILER, a tempo con l'orologio dell'audio quando l'audio suona (altrimenti con quello del gioco)
//   uscita   dal titolo il marchio vola al suo posto nel menu e il menu compare sopra le ultime immagini; alla fine
//            l'ultimo fotogramma resta fermo in un'immagine (#ap-fermo) che sfuma sopra il menu dal vivo
//   menu     il copione MENU: il proprio aereo vola davvero dietro il menu, la vetrina gli gira attorno
//   spento   in volo, in pausa, a fine volo: la scena è quella della partita
// Nulla di questo entra nella simulazione: le riprese girano su una copia della partita (vedi regia.js).

import { creaRegia } from './regia.js';
import { creaFonica } from './fonica.js';
import { TRAILER, MENU, CARICAMENTO, ORA, MUSICA_TRAILER, DURATA, INIZIO_CORTO, ARCO_MUSICA, ARCO_MIX } from './copione.js';
import { decodifica } from '../suoni.js';
import { CABINA } from '../grafica/cabine.js';
import { creaStrumenti } from './strumenti.js';
import { VISTA } from '../scena.js';
import { Vector3 } from 'three';
import { direzioneSole } from '../grafica/meteo.js';

const SFUMA_FINE = 0.9;          // l'ultimo fotogramma che sfuma sul menu (s)
const SFUMA_SALTA = 0.45;        // lo stesso quando si salta
const MUSICA_FINE = 1.2;         // la musica e gli effetti sfumano così a fine trailer (s); saltando SFUMA_SALTA + 0.15
const SOUND_ON = 1600;           // ms: quanto resta SOUND ON dopo lo sblocco
const ATTESA_VIA = 3000;         // ms: al più tanto resta ferma la prima immagine del trailer (vedi avviaTrailer)
const RETICOLO = 0.0794;         // il raggio dell'anello del collimatore in cabina, in focali (come hud.js)
const $ = id => document.getElementById(id);

// l'apertura si vedrà? ?intro=0 mai, ?intro=1 e ?intro=prova sempre; altrimenti sì, tranne a chi chiede al sistema meno
// movimento. main.js lo chiede prima di creare la scena: il trailer si gira col P-51D (la formazione è di P-51D)
// (16/12) ?test=1 per le prove nel browser: niente trailer, niente offerta della scuola di volo, niente filmati d'operazione (main.js)
export const provaSnella = () => new URLSearchParams(location.search).get('test') === '1';
export function introVoluta() {
  if (provaSnella()) return false;
  const scelta = new URLSearchParams(location.search).get('intro');
  if (scelta === 'prova' || scelta === '1') return true;
  if (scelta === '0') return false;
  return !matchMedia('(prefers-reduced-motion: reduce)').matches;
}

// scena, suoni: del gioco · partita(): la partita del menu · volumeMusica(): 0..1 · telefono: tocco come comando
// aereo(trailer): mettere nella scena il P-51D del trailer (true) o l'aereo scelto nell'hangar (false)
// fine(): il trailer (o il caricamento) ha lasciato il posto al menu
export function creaApertura({ scena, suoni, partita, volumeMusica, telefono, aereo = () => {}, fine = () => {} }) {
  const par = new URLSearchParams(location.search);
  // ?intro=prova per le foto e le misure (tempo finto a passi di ?dt, niente audio dal vivo, ?da=s salta avanti)
  const prova = par.get('intro') === 'prova';
  const dtProva = prova ? Math.max(1 / 120, parseFloat(par.get('dt')) || 1 / 12) : 0;
  const daProva = prova ? Math.max(0, parseFloat(par.get('da')) || 0) : 0;
  const menoMoto = matchMedia('(prefers-reduced-motion: reduce)').matches;
  const vuole = introVoluta();

  const corpo = document.body, el = $('apertura'), marchio = document.querySelector('.marchio'), fermo = $('ap-fermo');
  const dida = $('ap-dida'), salta = $('ap-salta'), muto = $('ap-muto'), mutoTesto = muto.querySelector('span'), lampo = el.querySelector('.ap-lampo');
  const AEREO_TRAILER = 'f6f';   // (17/12, Davide: «non voglio più P-51D, voglio quelli blu delle portaerei») il trailer vola col Corsair blu della Navy
  const cab = $('ap-cabina'), cabImg = cab.querySelector('img'), reticolo = cab.querySelector('i');
  const raggi = $('ap-raggi'), fuoco = $('ap-fuoco');
  const strumenti = creaStrumenti(cab);   // (16/12) le lancette vive sopra la foto della cabina (strumenti.js)
  cabImg.src = CABINA.url[AEREO_TRAILER];    // la cabina dell'aereo del trailer (17/12: l'Hellcat; strumenti vivi solo se è il P-51D): si carica col resto (150 kB), si vede solo nelle inquadrature dalla cabina

  const fonica = creaFonica({ suoni, prova, arco: ARCO_MUSICA, dinamica: ARCO_MIX });
  if (vuole) fonica.carica();
  // (15/12) la portaerei del trailer si scarica già adesso, mentre si carica il gioco (scena.scaldaTrailer)
  if (vuole && scena.scaldaTrailer) scena.scaldaTrailer();
  const segnali = { didascalia, logo, menu: entraMenu };
  const regie = {
    carica: creaRegia({ scena, suoni, copione: CARICAMENTO }),
    trailer: creaRegia({ scena, suoni, fonica, copione: TRAILER, segnale: (n, d) => segnali[n] && segnali[n](d) }),
    menu: creaRegia({ scena, suoni, fonica, copione: MENU }),
  };
  let fase = 'carica', regia = regie.carica, t = 0, inizioFase = performance.now();
  let suSalto = null;   // (16/12) main.js: chi salta durante il caricamento va al menu appena c'è il necessario, senza il trailer
  let musica = null, musicaPronta = !vuole, cattura = false, ingoiaFino = 0, saltaSubito = false;
  let padPrima = false, sfuma = null, logoCentro = '', disegnati = 0, dtUsato = 0, suonoVisto = 0, cabChiave = '';
  let attesa = null;   // il via del trailer che aspetta (vedi avviaTrailer)
  // (17/12) il trailer e il caricamento girano SEMPRE con il P-51D e gli Zero: chi ha in carriera un aereo giapponese vedeva i nemici
  // vestiti da americani (lato.js) contro il proprio gruppo di P-51: «aerei americani che sparano ad altri americani»
  const partitaTrailer = () => Object.create(partita(), { aereo: { value: AEREO_TRAILER } });
  regia.avvia(partitaTrailer());

  // la musica del trailer si decodifica subito (si può anche prima del primo tocco): conta nel caricamento
  function caricaMusica() {
    musicaPronta = false;
    return decodifica(MUSICA_TRAILER).then(b => { musica = b; }, e => console.warn('musica del trailer:', e)).finally(() => { musicaPronta = true; });
  }
  if (vuole) caricaMusica();

  // ---------------------------------------------------------------- il marchio al centro e il suo volo al posto

  // il marchio del menu (header.marchio) fa anche da titolo: al centro dello schermo, più grande, con una trasformazione;
  // tolta la trasformazione torna esattamente al suo posto nel menu (si sposta, non si ridisegna: niente doppioni)
  function centraLogo(y = 0.42) {
    marchio.style.transform = 'none';
    const r = marchio.getBoundingClientRect(), W = innerWidth, H = innerHeight;
    if (!r.width) return '';
    const largo = Math.min(W * (W < H ? 0.86 : 0.62), 680, H * 1.25);
    const s = largo / r.width;
    logoCentro = `translate(${(W / 2 - (r.left + r.width / 2)).toFixed(1)}px, ${(H * y - (r.top + r.height / 2)).toFixed(1)}px) scale(${s.toFixed(3)})`;
    marchio.style.transform = logoCentro;
    return logoCentro;
  }
  addEventListener('resize', () => { if (fase === 'carica' || (fase === 'trailer' && corpo.classList.contains('ap-titolo'))) centraLogo(fase === 'trailer' ? 0.44 : 0.42); });
  centraLogo();
  corpo.classList.add('ap-carica', 'ap-logo');

  // SKIP si vede già mentre si carica (allora vuol dire: niente trailer)
  const conPad = () => !!(navigator.getGamepads && [...navigator.getGamepads()].some(Boolean));
  function scritteSalta() {
    salta.textContent = conPad() ? 'Ⓐ SKIP' : telefono ? 'SKIP' : 'SKIP · ESC';
  }
  if (vuole && !prova) { scritteSalta(); salta.hidden = false; }

  // ---------------------------------------------------------------- l'avanzamento vero del caricamento

  // q: da 0 a 1 (byte dei modelli e pezzi pronti, main.js), testo: cosa si sta caricando
  function progresso(q, testo) {
    const p = Math.max(0, Math.min(1, q));
    $('ap-riempi').style.transform = `scaleX(${p.toFixed(3)})`;
    $('ap-cento').textContent = `${Math.floor(p * 100)}%`;
    if (testo) $('ap-testo').textContent = testo;
  }
  // la musica e i suoni del trailer sono arrivati (o non arriveranno: il trailer parte lo stesso)
  const musicaArrivata = () => musicaPronta && (!vuole || fonica.pronti());

  // tutto pronto (main.js): trailer = i modelli del trailer ci sono (altrimenti si va dritti al menu)
  function pronto(trailer) {
    if (fase !== 'carica') return;
    progresso(1, 'READY');
    if (!vuole || !trailer || !musicaPronta || saltaSubito) { uscita(SFUMA_FINE, true); return; }
    avviaTrailer(false);   // (17/12) all'avvio il trailer INTERO (36 s, come prima): la versione corta di 12 s era entrata per errore col commit «Comparse» e Davide l'ha vista «tagliata»
  }

  // ---------------------------------------------------------------- il trailer

  function avviaTrailer(corto = false) {
    fase = 'trailer'; inizioFase = performance.now();
    corpo.classList.remove('ap-carica', 'ap-entra', 'ap-titolo');
    corpo.classList.add('apertura', 'ap-trailer');
    el.hidden = false; fermo.hidden = true;
    marchio.getAnimations().forEach(a => a.cancel());
    centraLogo(0.44);
    scritteSalta();
    salta.hidden = prova;
    aereo(true);
    regia.ferma();
    regia = regie.trailer; t = daProva || (corto && !prova ? INIZIO_CORTO : 0);   // la musica e gli effetti si agganciano da soli a un istante a metà (fonica: come allo sblocco tardivo)
    regia.avvia(partitaTrailer());
    // (15/12) le texture e i programmi del trailer alla scheda video adesso, e la sua portaerei se sta arrivando
    // (scena.preparaTrailer): prima salivano col primo fotogramma e coi primi sguardi su isole e navi, a trailer avviato
    let pronta;
    try { pronta = Promise.resolve(scena.preparaTrailer ? scena.preparaTrailer() : null); } catch (e) { pronta = Promise.reject(e); }
    pronta = pronta.catch(e => console.warn('apertura: preparazione del trailer', e));
    // l'audio: il contesto del gioco si crea adesso (se il browser lo lascia partire senza un gesto, suona subito;
    // altrimenti resta sospeso e il primo tocco lo sveglia). Nelle prove niente audio dal vivo: la fonica scrive solo il
    // registro (renderizza), e niente attesa: il tempo è finto
    if (!prova) suoni.avvia();
    if (prova) { avviaMusica(); return; }
    // (15/12) la musica e l'orologio del trailer partono quando tutto è pronto e il primo fotogramma è disegnato: il primo
    // fotogramma su una scheda video nuova dura anche mezzo secondo, e con la musica già partita l'orologio dell'audio
    // faceva poi saltare le immagini avanti di quel tanto (lo scatto al via). Intanto resta ferma la prima immagine,
    // sotto il velo che si alza e le bande che entrano. La fonica prende gli ordini solo da avviaMusica (al più tardi
    // dopo ATTESA_VIA): nei primi 0,3 s del copione non ci sono suoni (il primo campione è a 6 s)
    const a = attesa = { n: 0, da: performance.now(), pronta: false };
    pronta.finally(() => { a.pronta = true; });
  }
  function avviaMusica() {
    fonica.inizia(musica, volumeTrailer(), t);
    suonoVisto = 0;
    statoSuono();
  }

  // il volume della musica del trailer dal cursore Musica del gioco (0..1, di partenza 0,5 → 0,75): più alto che in volo,
  // dove la musica sta sotto il motore; la musica spenta (casella o tasto M) resta spenta anche qui
  function volumeTrailer() {
    const v = volumeMusica() || 0;
    return v > 0 ? Math.min(1, 1.5 * Math.max(0.3, v)) : 0;
  }

  // lo stato dell'audio, in basso a destra: TAP FOR SOUND finché il browser lo tiene bloccato, poi SOUND ON per un attimo
  function statoSuono() {
    if (prova || (fase !== 'trailer')) { muto.hidden = true; return; }
    const suona = fonica.suona();
    if (!suona) {
      mutoTesto.textContent = conPad() || !telefono ? 'CLICK OR PRESS A KEY FOR SOUND' : 'TAP FOR SOUND';
      muto.classList.remove('acceso'); muto.hidden = false; suonoVisto = 0;
    } else if (!suonoVisto) {
      suonoVisto = performance.now();
      mutoTesto.textContent = 'SOUND ON';
      muto.classList.add('acceso'); muto.hidden = false;
    } else if (performance.now() - suonoVisto > SOUND_ON) muto.hidden = true;
  }

  // segnali del copione
  function didascalia(d) {
    dida.textContent = d.testo;
    dida.classList.remove('vista'); void dida.offsetWidth; dida.classList.add('vista');
    clearTimeout(didascalia.timer);
    didascalia.timer = setTimeout(() => dida.classList.remove('vista'), (d.durata || 2.5) * 1000);
  }
  function logo() {
    if (fase !== 'trailer') return;
    corpo.classList.add('ap-titolo');
    const c = centraLogo(0.44);
    marchio.animate([{ transform: `${c} scale(1.22)`, opacity: 0, filter: 'brightness(2.4)' }, { transform: c, opacity: 1, filter: 'brightness(1)' }],
      { duration: 420, easing: 'cubic-bezier(.16,.9,.3,1)' });
    lampo.animate([{ opacity: 0.5 }, { opacity: 0 }], { duration: 650, easing: 'ease-out' });
  }
  // dal titolo al menu: il marchio vola al suo posto, il menu compare sopra le ultime immagini (che girano fino a DURATA)
  function entraMenu() {
    if (fase !== 'trailer') return;
    fase = 'uscita';
    voloLogo(1100);
    corpo.classList.add('ap-entra');
    salta.hidden = true; muto.hidden = true;
  }
  function voloLogo(ms) {
    const da = marchio.style.transform && marchio.style.transform !== 'none' ? marchio.style.transform : null;
    marchio.style.transform = '';
    if (!da || menoMoto) return;
    marchio.animate([{ transform: da }, { transform: 'none' }], { duration: ms, easing: 'cubic-bezier(.62,0,.22,1)' });
  }

  // finire o saltare: l'immagine di adesso resta ferma e sfuma sul menu dal vivo; l'audio sfuma. Una volta sola: le
  // chiamate dopo la prima al più accorciano la sfumata già partita
  function uscita(secondi, dalCaricamento = false) {
    if (fase !== 'carica' && fase !== 'trailer' && fase !== 'uscita') return;
    if (fase !== 'uscita') {
      voloLogo(dalCaricamento ? 900 : 500); corpo.classList.add('ap-entra');
      // (16/12) schermata titolo: il lampo sul logo mentre prende il suo posto (stile-40.css)
      corpo.classList.add('titolo-passa'); setTimeout(() => corpo.classList.remove('titolo-passa'), 5200);
    }
    fase = 'uscita';
    salta.hidden = true; muto.hidden = true;
    chiudi(secondi);
  }
  function chiudi(secondi) {
    if (sfuma) { if (sfuma.anim) sfuma.anim.finish(); return; }
    sfuma = { secondi };
    cattura = true;   // dopo il prossimo disegno (dopo())
    if (regia === regie.trailer) fonica.ferma(t < DURATA - 0.2 ? secondi + 0.15 : MUSICA_FINE);
  }
  // il gesto di saltare (Esc, SKIP, un tocco con l'audio acceso, il gamepad)
  function saltaOra() {
    if (fase === 'carica') { saltaSubito = true; salta.hidden = true; if (suSalto) suSalto(); return; }
    if (fase === 'trailer' && performance.now() - inizioFase < 350) return;   // il tocco che l'ha appena fatto partire
    if (fase === 'trailer' || fase === 'uscita') uscita(SFUMA_SALTA);
  }

  // ---------------------------------------------------------------- i gesti: suono, saltare

  const MODIFICATORI = ['Tab', 'Shift', 'Control', 'Alt', 'Meta', 'CapsLock'];
  function gesto(e) {
    const ora = performance.now();
    // (18/12) iOS sveglia l'audio solo dentro touchend o click: prima di qualunque scarto del gesto (caricamento, tocco già
    // ingoiato) lo si chiede sempre, finché non suona
    if (!prova && (e.type === 'touchend' || e.type === 'click') && !fonica.suona()) suoni.avvia();
    if (fase === 'carica') {
      // un tocco mentre si carica sveglia già l'audio (il trailer partirà col suono); SKIP o Esc: niente trailer
      if (e.type === 'pointerdown' || (e.type === 'keydown' && !MODIFICATORI.includes(e.key))) {
        if (!prova) suoni.avvia();
        if (vuole && ((e.type === 'keydown' && e.key === 'Escape') || (e.type === 'pointerdown' && e.target.closest && e.target.closest('#ap-salta')))) {
          e.stopPropagation(); e.preventDefault(); saltaOra();
        }
      }
      return;
    }
    if (fase !== 'trailer' && fase !== 'uscita') return;
    // il resto di un tocco che ha già fatto qualcosa (pointerup, click dopo il pointerdown) non arriva al menu sotto
    if (ora < ingoiaFino && e.type !== 'pointerdown' && e.type !== 'keydown') { e.stopPropagation(); e.preventDefault?.(); return; }
    // iOS sveglia l'audio solo dentro touchend o click: anche quelli, finché l'audio è bloccato
    if (!prova && !fonica.suona() && fase === 'trailer') suoni.avvia();
    if (e.type !== 'pointerdown' && e.type !== 'keydown') { e.stopPropagation(); return; }
    if (e.type === 'keydown' && (e.repeat || MODIFICATORI.includes(e.key))) return;
    e.stopPropagation(); e.preventDefault();
    ingoiaFino = ora + 700;
    const suSalta = e.type === 'pointerdown' && e.target.closest && e.target.closest('#ap-salta');
    if (suSalta || (e.type === 'keydown' && e.key === 'Escape')) { saltaOra(); return; }
    // con l'audio bloccato il primo gesto lo sblocca (e non salta); con l'audio acceso salta
    if (fase === 'trailer' && !fonica.suona() && !prova) { fonica.sblocca(t); statoSuono(); return; }
    saltaOra();
  }
  for (const g of ['pointerdown', 'pointerup', 'click', 'touchend', 'keydown', 'keyup']) addEventListener(g, gesto, true);
  // la scheda nascosta durante il trailer (rAF fermo, la musica andrebbe avanti da sola): si salta al menu
  document.addEventListener('visibilitychange', () => { if (document.hidden && (fase === 'trailer' || fase === 'uscita')) uscita(SFUMA_SALTA); });

  // A (o B) del gamepad: salta (al fronte di salita; il gamepad non sblocca l'audio nei browser)
  function pad() {
    if (!navigator.getGamepads) return;
    let giu = false;
    for (const p of navigator.getGamepads()) if (p && ((p.buttons[0] && p.buttons[0].pressed) || (p.buttons[1] && p.buttons[1].pressed))) giu = true;
    if (giu && !padPrima) saltaOra();
    padPrima = giu;
  }

  // ---------------------------------------------------------------- un fotogramma

  // dt: il tempo vero del fotogramma. Torna la copia della partita da disegnare, o null (disegna la partita vera)
  function fotogramma(dt) {
    if (fase === 'spento') return null;
    if (prova) {
      // le foto: tempo finto, e (window.__apertura.fino) si può fermare il trailer a un istante preciso
      dt = dtProva;
      const f = window.__apertura.fino;
      if (f != null && (fase === 'trailer' || fase === 'uscita')) dt = Math.max(0, Math.min(dt, f - t));
    }
    if (attesa) {
      // fermi sulla prima immagine (vedi avviaTrailer): si parte quando è tutto pronto e i fotogrammi sono tornati leggeri
      attesa.n++;
      if (fase !== 'trailer') attesa = null;
      else if ((attesa.pronta && attesa.n > 2 && dt < 0.1) || performance.now() - attesa.da > ATTESA_VIA) { attesa = null; avviaMusica(); }
      dt = 0;
    }
    dtUsato = dt;
    if (fase === 'carica' || fase === 'trailer') pad();
    t += dt;
    if (regia === regie.trailer && fonica.attivo()) {
      // l'audio sbloccato adesso (un tocco, o il browser che lo lascia partire): la fonica prende l'orologio dell'audio
      if (!prova && !fonica.suona()) fonica.sblocca(t);
      // a tempo con l'audio: il suo orologio comanda, senza strappi (un fotogramma lungo si recupera piano)
      const t0 = fonica.t0(), ta = suoni.ora();
      if (t0 !== null && ta !== null) { const e = ta - t0 - t; t += Math.abs(e) > 0.25 ? e : e * Math.min(1, dt * 3); }
      statoSuono();
    }
    if (regia === regie.trailer && fase === 'uscita' && t >= DURATA && !sfuma) chiudi(SFUMA_FINE);
    let set;
    try {
      set = regia.passo(t, dt);
    } catch (err) {
      // un errore nel trailer non lascia lo schermo fermo: si va al menu (la partita vera si disegna già da questo fotogramma)
      console.error('apertura: errore nelle riprese, si passa al menu', err);
      if (regia !== regie.menu) {
        try { regia.ferma(); } catch { /* già ferma */ }
        fonica.ferma(0.2);
        fase = 'uscita'; sfuma = { secondi: 0.2 }; cattura = false;
        cab.hidden = true;
        finito();
      }
      return null;
    }
    if (window.__apertura) window.__apertura.t = t;
    return set;
  }

  // la cabina del P-51D sopra la scena, nelle inquadrature dalla cabina: (cx, cy) dell'immagine (dove guarda il muso)
  // sul punto dello schermo dove guarda il muso (VISTA.cabina.giu sopra il centro), alla scala vera degli angoli; e
  // l'anello del collimatore lì sopra
  function cabina() {
    const si = regia === regie.trailer && (fase === 'trailer' || fase === 'uscita') && regia.cabina() && cabImg.complete && cabImg.naturalWidth > 0;
    if (!si) { if (!cab.hidden) { cab.hidden = true; cabChiave = ''; strumenti.azzera(); } return; }
    const v = scena.vista && scena.vista();
    if (!v || !(v.perPixel > 0)) return;
    const r = scena.renderer.domElement.getBoundingClientRect();
    const f = 1 / v.perPixel, k = RETICOLO * f / CABINA.raggio;
    const x = r.left + r.width / 2, y = r.top + r.height / 2 - f * Math.tan(VISTA.cabina.giu);
    const chiave = `${x.toFixed(1)} ${y.toFixed(1)} ${k.toFixed(4)}`;
    cab.hidden = false;
    if (AEREO_TRAILER === 'p51') strumenti.aggiorna(regia.attori().find(a => a.d.ruolo === 'eroe'), dtUsato, t);
    if (chiave === cabChiave) return;
    cabChiave = chiave;
    cabImg.style.width = `${(CABINA.largo * k).toFixed(1)}px`;
    cabImg.style.height = `${(CABINA.alto * k).toFixed(1)}px`;
    cabImg.style.transform = `translate(${(x - CABINA.cx * k).toFixed(1)}px, ${(y - CABINA.cy * k).toFixed(1)}px)`;
    strumenti.svg.style.display = AEREO_TRAILER === 'p51' ? '' : 'none';   // le lancette sono tarate sulla foto del P-51D
    strumenti.svg.style.width = cabImg.style.width; strumenti.svg.style.height = cabImg.style.height;
    strumenti.svg.style.transform = cabImg.style.transform;
    const rr = RETICOLO * f;
    reticolo.style.width = reticolo.style.height = `${(2 * rr).toFixed(1)}px`;
    reticolo.style.transform = `translate(${(x - rr).toFixed(1)}px, ${(y - rr).toFixed(1)}px)`;
    cab.dataset.x = x; cab.dataset.y = y; cab.dataset.k = k;
  }

  // (16/12) la luce del cinema: i raggi del sole (si accendono quando il sole sta nell'inquadratura, spostati dalla sola
  // trasformazione del loro disco) e la periferia sfuocata delle inquadrature che la chiedono. Niente da disegnare in WebGL
  const sole = direzioneSole(ORA, new Vector3()), ps = new Vector3(), ds = new Vector3();
  let raggiOp = -1, fuocoOp = -1;
  function luce() {
    const trailer = regia === regie.trailer && (fase === 'trailer' || fase === 'uscita');
    let r = 0, f = 0;
    const v = trailer && scena.vista && scena.vista();
    if (v && v.camera) {
      const cam = v.camera;
      ds.copy(sole).transformDirection(cam.matrixWorldInverse);
      if (ds.z < -0.05) {
        ps.copy(cam.position).addScaledVector(sole, 1000).project(cam);
        const fuori = Math.max(Math.abs(ps.x), Math.abs(ps.y)) - 1;
        r = Math.max(0, Math.min(1, 1 - fuori / 0.55)) * 0.85;
        if (r > 0) raggi.style.transform = `translate3d(${((ps.x * 0.5 + 0.5) * innerWidth).toFixed(1)}px, ${((0.5 - ps.y * 0.5) * innerHeight).toFixed(1)}px, 0)`;
      }
      f = regia.fuoco();
    }
    r = +r.toFixed(2); f = +f.toFixed(2);
    if (r !== raggiOp) { raggiOp = r; raggi.style.opacity = r; }
    if (f !== fuocoOp) { fuocoOp = f; fuoco.style.opacity = f; }
  }

  // dopo il disegno del fotogramma (stesso compito: la tela WebGL ha ancora l'immagine): la cabina, la foto per la
  // sfumata, il velo del caricamento che si apre quando la scena c'è
  function dopo() {
    if (fase === 'carica' && ++disegnati === 3) corpo.classList.add('ap-visto');
    cabina();
    luce();
    if (!cattura) return;
    cattura = false;
    const tela = scena.renderer.domElement;
    fermo.width = tela.width; fermo.height = tela.height;
    try {
      const c = fermo.getContext('2d');
      c.drawImage(tela, 0, 0);
      // la cabina sopra (è un'immagine della pagina, non della tela WebGL): nella foto ci deve essere anche lei
      if (!cab.hidden) {
        const r = tela.getBoundingClientRect(), s = tela.width / Math.max(1, r.width), k = +cab.dataset.k;
        c.drawImage(cabImg, (+cab.dataset.x - r.left - CABINA.cx * k) * s, (+cab.dataset.y - r.top - CABINA.cy * k) * s, CABINA.largo * k * s, CABINA.alto * k * s);
      }
    } catch { /* niente foto: si passa e basta */ }
    fermo.hidden = false;
    cab.hidden = true; cabChiave = '';
    // la scena passa al menu dal vivo col proprio aereo (la scena è partita col P-51D del trailer); la foto sfuma sopra
    regia.ferma();
    aereo(false);
    regia = regie.menu; t = 0;
    regia.avvia(partita());
    compagni(!document.body.classList.contains('in-garage'));
    fonica.menu(true);
    const s = sfuma;
    s.anim = fermo.animate([{ opacity: 1 }, { opacity: 0 }], { duration: s.secondi * 1000, easing: 'ease-in-out', fill: 'forwards' });
    s.anim.onfinish = finito;
  }

  function finito() {
    if (fase === 'menu') return;   // una volta sola
    fermo.hidden = true;
    fermo.getAnimations().forEach(a => a.cancel());
    fermo.width = fermo.height = 1;   // la memoria della foto si rende
    el.hidden = true;
    corpo.classList.remove('apertura', 'ap-carica', 'ap-trailer', 'ap-titolo', 'ap-entra', 'ap-logo', 'ap-visto');
    marchio.style.transform = '';
    salta.hidden = true; muto.hidden = true; cab.hidden = true;
    if (regia !== regie.menu) {   // dall'errore: il menu dal vivo parte qui
      aereo(false);
      regia = regie.menu; t = 0;
      regia.avvia(partita());
      compagni(!document.body.classList.contains('in-garage'));
      fonica.menu(true);
    }
    sfuma = null;
    fase = 'menu';
    // la memoria del trailer si rende: la musica (~13 MB decodificata) e i suoni che il menu non usa (WATCH INTRO li
    // ricarica dalla cache). Nelle prove si tengono: renderizza() li vuole
    // (non se intanto è partito WATCH INTRO: i suoni gli servono)
    if (!prova) { musica = null; setTimeout(() => { if (fase === 'menu' && !rivedendo) fonica.libera(); }, (MUSICA_FINE + 0.5) * 1000); }
    fine();
  }

  // ---------------------------------------------------------------- il menu dal vivo e il resto

  // main.js: il gioco entra nel menu (attivo) o ne esce (volo, pausa, fine)
  function menu(attivo) {
    if (attivo && fase === 'spento') {
      fase = 'menu'; regia = regie.menu; t = 0; regia.avvia(partita());
      compagni(!document.body.classList.contains('in-garage'));
      fonica.menu(true);
    } else if (!attivo && fase === 'menu') {
      regia.ferma(); fase = 'spento';
      fonica.menu(false);
    }
  }
  // i gregari del menu: nell'hangar no (si guarda il proprio aereo e basta)
  function compagni(si) { if (regia === regie.menu) { regie.menu.presenza('g1', si); regie.menu.presenza('g2', si); } }

  // WATCH INTRO (Impostazioni → Video): di nuovo, dal menu. I suoni e la musica si rifanno dalla cache del browser
  // (un attimo); intanto la scena del menu resta quella di adesso
  let rivedendo = false;
  function rivedi() {
    if (fase !== 'menu' || rivedendo) return;
    rivedendo = true;
    if (!prova) suoni.avvia();
    aereo(true);
    Promise.all([musica ? null : caricaMusica(), fonica.carica()]).then(() => {
      rivedendo = false;
      if (fase !== 'menu') return;
      fonica.menu(false);
      el.hidden = false;
      corpo.classList.add('apertura');
      avviaTrailer(false);
    });
  }

  // le prove: lo stato e le misure; audio(solo) torna il mix vero del trailer (fonica.renderizza) come WAV in base64
  if (prova) window.__apertura = { t: 0, fino: null, fase: () => fase, inq: () => regia.inquadratura(), classi: () => corpo.className,
    info: () => ({ ...scena.info(), ...scena.renderer.info.memory }),   // disegni e memoria della GPU, per le misure
    cabina: () => !cab.hidden, ordini: () => fonica.registro().length, salta: () => saltaOra(),
    audio: async (solo = null, fino = DURATA + 2) => wav(await fonica.renderizza(fino, solo)),
    // (10/12, giro 5) il controllo delle inquadrature (apertura/controllo.js): soggetto grande e in quadro, camera lontana
    controlla: async (o = {}) => (await import('./controllo.js')).controlla({ scena, partita: partita(), copione: TRAILER, ...o }) };
  return {
    fotogramma, dopo, progresso, pronto, menu, compagni, rivedi, musicaArrivata, quandoSalta: f => { suSalto = f; },
    dt: () => dtUsato,   // il passo del tempo dell'ultimo fotogramma (il finto delle prove, o il vero): fumo e scintille lo seguono
    // in apertura (caricamento, trailer, uscita): il menu non si comanda e la sua musica tace
    inCorso: () => fase === 'carica' || fase === 'trailer' || fase === 'uscita' || rivedendo,
    fase: () => fase,
  };
}

// un AudioBuffer stereo in un WAV a 16 bit, in base64 (solo per le prove: il video di verifica con l'audio vero)
function wav(b) {
  const n = b.length, ch = b.numberOfChannels, dati = new DataView(new ArrayBuffer(44 + n * ch * 2));
  const scrivi = (o, s) => { for (let i = 0; i < s.length; i++) dati.setUint8(o + i, s.charCodeAt(i)); };
  scrivi(0, 'RIFF'); dati.setUint32(4, 36 + n * ch * 2, true); scrivi(8, 'WAVE'); scrivi(12, 'fmt ');
  dati.setUint32(16, 16, true); dati.setUint16(20, 1, true); dati.setUint16(22, ch, true); dati.setUint32(24, b.sampleRate, true);
  dati.setUint32(28, b.sampleRate * ch * 2, true); dati.setUint16(32, ch * 2, true); dati.setUint16(34, 16, true);
  scrivi(36, 'data'); dati.setUint32(40, n * ch * 2, true);
  const canali = [...Array(ch)].map((_, c) => b.getChannelData(c));
  let o = 44;
  for (let i = 0; i < n; i++) for (let c = 0; c < ch; c++) { dati.setInt16(o, Math.max(-1, Math.min(1, canali[c][i])) * 32767, true); o += 2; }
  const u = new Uint8Array(dati.buffer);
  let s = '';
  for (let i = 0; i < u.length; i += 0x8000) s += String.fromCharCode.apply(null, u.subarray(i, i + 0x8000));
  return btoa(s);
}
