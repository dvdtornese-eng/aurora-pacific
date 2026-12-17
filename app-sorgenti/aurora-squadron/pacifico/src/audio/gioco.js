// Aurora Squadron: Pacific 1942 — l'audio del VOLO con suoni registrati (15/12).
//
// Davide (14/12): «spari ed effetti fanno pena», usa la cartella di suoni nuovi per dare dignità al gioco. Prompt
// approvato il 15/12 (audio e grafica in un giro solo). Prima tutto il volo era sintetizzato (suoni.js: rumore filtrato
// e oscillatori), al centro dello stereo, senza distanza, e gli spari partivano quando arrivava il fotogramma (a scatti).
// Qui invece:
//   · le .50 del giocatore sono tre strati registrati: un colpo vero a ogni proiettile (10 colpi diversi, tagliati uno
//     per uno da una registrazione di mitragliatrice), il ruggito continuo delle armi mentre si tiene premuto e la coda
//     che rimbomba quando si lascia. Ogni colpo suona all'istante del suo PASSO della simulazione sull'orologio
//     dell'audio (ancora qui sotto), così la raffica ha il ritmo giusto anche se un fotogramma tarda;
//   · tutto ciò che succede nel mondo (scoppi della contraerea, esplosioni, bombe, spari degli Zero e della contraerea
//     leggera, raffiche degli altri aerei) suona DOVE succede: più piano e più scuro da lontano (l'aria si mangia gli
//     acuti), a destra o a sinistra di dove sta rispetto alla camera, e in ritardo quanto ci mette il suono ad
//     arrivare (343 m/s: si vede il lampo del flak lontano e il colpo arriva dopo);
//   · i motori sono registrazioni ad anello: il Merlin per P-51D e P-38 (due anelli, giri bassi e alti, mescolati con la
//     manetta), il radiale per F4U e P-47, il radiale (più acuto) per gli Zero vicini, il rombo dei quadrimotori per i
//     bombardieri; quelli degli altri aerei cambiano tono con il Doppler. Un aereo che passa a pochi metri fa un
//     passaggio registrato col suo massimo nell'istante in cui è più vicino;
//   · il vento cresce con la velocità, in picchiata fischia; dalla cabina si sente l'abitacolo e il fuori arriva
//     attutito dal tettuccio;
//   · il mondo ha anche i suoi rumori di fondo (16/12): la jeep o il camion in marcia più vicino, le sparatorie lontane
//     che crescono con l'azione, un aereo piccolo lontano, il rombo sotto l'abitacolo, e quando suona la sirena
//     d'incursione i caccia che decollano dalle piste di Midway;
//   · tutto passa da un compressore leggero e da un limitatore (i colpi vicini non spaccano le casse) e poi dal cursore
//     Effetti. Le esplosioni vicine abbassano un attimo la musica.
// La musica che segue l'azione la decide intensita() qui sotto e la fa colonna.js.
//
// Suoni: src/audio/fogli (Pixabay, Content License: uso commerciale anche in un'app, crediti in CREDITS.md), tagliati
// da strumenti/suoni-gioco.py, e alcuni suoni del trailer (src/apertura/suoni, Freesound CC0). Si scaricano dopo il
// trailer (carica()); finché non sono pronti, o se non arrivano, suona il vecchio sintetizzatore di suoni.js: il gioco
// non resta mai muto. La simulazione non cambia: qui si leggono solo gli eventi e i lampi che produce già.

import { BANCA } from './banca-dati.js';
import { CAMPIONI } from '../apertura/campioni-dati.js';
import { decodifica } from '../suoni.js';
import { creaPeso } from './peso.js';
import { creaTerra } from './terra.js';
import { creaTeatri } from './teatri.js';
import { creaImpatti } from './impatti.js';
import { creaFirma, MOTORE_AEREO, MOTORE_MODELLO } from './motori-firma.js';
import { MODELLI_BATTAGLIA } from '../sim/battaglia.js';
import { cielo as cieloDi } from '../sim/sole.js';
import { creaPonte } from './ponte.js';
import { creaCannoni } from './cannoni.js';
import { creaSpruzzi } from './spruzzi.js';
import { creaAria } from './aria.js';
import { creaAvviamento, DURATA_AVVIO } from './avviamento.js';
import { TASTO } from '../sim/volo.js';
import { quotaSuolo, PORTAEREI } from '../sim/mondo.js';

const sfiorato = new WeakSet();   // proiettili nemici già sentiti passare (17/12)
const SUONO = 343;                  // m/s
const RITARDO_MAX = 1.3;            // s: oltre (più di 450 m) il suono arriva comunque dopo 1,3 s
const LATENZA = 0.035;              // s: margine sull'orologio dell'audio per suonare a tempo
const HZ = 60;                      // passi della simulazione al secondo
const lim = (x, a, b) => Math.max(a, Math.min(b, x));
// l'aria si mangia gli acuti: il passa-basso con la distanza (Hz)
const filtroAria = d => 650 + 15000 * Math.exp(-d / 700);
// quanto si sente a distanza d un suono che a `ref` metri si sente a metà
const att = (d, ref) => 1 / (1 + Math.pow(d / ref, 1.25));

// sul telefono il panner 3D usa il modello leggero (HRTF costa CPU per ogni voce)
const TELEFONO = typeof matchMedia === 'function' && matchMedia('(pointer: coarse)').matches;
// posiziona un panner 3D (o il vecchio stereo) in direzione u = (ux, uy, uz) del mondo, a distanza d (la camera è l'origine)
function orienta(A, ux, uy, uz, d, L, t, tau = 0.05) {
  if (!A.pn) return;
  if (!A.spazio) { A.pn.pan.setTargetAtTime((ux * L.rx + uy * L.ry + uz * L.rz) * 0.85, t, tau); return; }
  const k = Math.min(d, 400) + 1;
  if (A.pn.positionX) { A.pn.positionX.value = ux * k; A.pn.positionY.value = uy * k; A.pn.positionZ.value = uz * k; }
  else A.pn.setPosition(ux * k, uy * k, uz * k);
}

// quante voci brevi hanno il panner 3D insieme (HRTF costa CPU per ogni voce); ?audio3d=0 le spegne
const P3_MAX = TELEFONO || (navigator.hardwareConcurrency || 4) <= 4 ? 3 : 6;
const P3_SI = typeof location === 'undefined' || !/[?&]audio3d=0/.test(location.search);
const p3Fine = [];
function posto3(ctx) {
  if (!P3_SI) return false;
  const t = ctx.currentTime;
  for (let i = p3Fine.length - 1; i >= 0; i--) if (p3Fine[i] < t) p3Fine.splice(i, 1);
  return p3Fine.length < P3_MAX;
}
const dirUnit = (x, y, z) => { const n = Math.hypot(x, y, z) || 1; return [x / n, y / n, z / n]; };

const urlFoglio = f => new URL(`./fogli/${f}`, import.meta.url).href;
const urlTrailer = f => new URL(`../apertura/suoni/${f}`, import.meta.url).href;
// i suoni del trailer che servono anche in volo
// (16/12: via 'flak1', 'flak2' e 'radio'. Il flak ora è nel foglio colpi, e 'radio' aveva lo stesso nome del foglio radio:
// nel carico in parallelo vinceva chi finiva per ultimo, e la riga radio poteva suonare il morse del foglio a 797 Hz: il «bip»)
const DAL_TRAILER = ['impatti', 'esplosione1', 'esplosione2', 'boato', 'tuffo', 'sirena', 'abitacolo', 'vento', 'picchiata'];
// in memoria ogni secondo di suono pesa 4 byte a campione: le armi (schiocchi) a 32 kHz, il resto (rombi, motori) a 24
const FREQ = { armi: 32000 };
const FREQ_ALTRI = 24000;

// il motore di ogni aereo del giocatore (src/aerei: P-51D Merlin; P-38 due V-1710, un V12 come il Merlin; F4U e P-47
// il radiale R-2800)
const MOTORE = { a6m: 'radiale', p51: 'merlin', p38: 'merlin', f4u: 'radiale', p47: 'radiale', jfight: 'radiale', sbd: 'radiale', tbf: 'radiale' };
// (16/12) il timbro di ogni motore, sui due anelli registrati (Merlin, radiale): tono (1 = come registrato), sub (i bassi sotto), chiaro (gli acuti),
// galoppo (il borbottio al minimo), gemello (il secondo motore battente del bimotore), turbina (il sibilo del turbocompressore)
const PROFILO = {
  p51: { tono: 1, sub: 1, chiaro: 1, galoppo: 1 },                                  // V12 Merlin
  p38: { tono: 0.95, sub: 0.8, chiaro: 1.05, galoppo: 0.8, gemello: 1 },            // due V-1710 che battono tra loro
  f4u: { tono: 0.9, sub: 1.3, chiaro: 0.85, galoppo: 1.5 },                         // R-2800 «grosso»
  p47: { tono: 0.86, sub: 1.4, chiaro: 0.8, galoppo: 1.4, turbina: 1 },             // R-2800 e turbocompressore
  a6m: { tono: 1.22, sub: 0.55, chiaro: 1.2, galoppo: 1.1 },                        // Sakae: radiale piccolo, più acuto e leggero
  tbf: { tono: 0.88, sub: 1.25, chiaro: 0.88, galoppo: 1.35 },                      // R-2600 Cyclone, pesante: siluratore
  sbd: { tono: 0.98, sub: 0.95, chiaro: 0.95, galoppo: 1.15 },                      // R-1820 Cyclone, medio
  jfight: { tono: 1.12, sub: 0.7, chiaro: 1.12, galoppo: 1.05 },                    // caccia giapponese leggero
};
// (16/12) le armi del giocatore per aereo: mm (calibro: 12,7 = .50, 7,7), cannone = ogni n-esimo colpo è un 20 mm, pesante = più bocche da fuoco (più colpo sotto)
const ARMA = {
  a6m: { mm: 7.7, cannone: 3 },       // due 7,7 mm sul cofano e due cannoni da 20 mm nelle ali
  jfight: { mm: 7.7 },
  f4u: { mm: 12.7, pesante: 1.15 },   // sei .50
  p47: { mm: 12.7, pesante: 1.3 },    // otto .50
  p51: { mm: 12.7 }, p38: { mm: 12.7, cannone: 4 },   // quattro .50 e un 20 mm sul muso
  sbd: { mm: 12.7 }, tbf: { mm: 12.7 },
};
// (16/12) gli altri aerei: motori per modello (g3m bimotore, b5n/d3a un radiale d'attacco), con distanza di ascolto e volume
const MOTORE_NEMICO = {
  caccia: { lontano: 1400, ref: 70, g: 'zero' }, bombardiere: { lontano: 2600, ref: 220, g: 'bombardiere' },
  bimotore: { lontano: 2200, ref: 150, g: 'bimotore' }, attacco: { lontano: 1700, ref: 90, g: 'attacco' },
};
// (16/12) a.m è l'indice in MODELLI_BATTAGLIA (sim/battaglia.js), non il nome: prima il confronto con 'g3m' non scattava mai
const modelloDi = a => (typeof a.m === 'number' ? MODELLI_BATTAGLIA[a.m] : a.m);
const tipoMotore = (a, tipo) => { const m = modelloDi(a); return m === 'g3m' ? 'bimotore' : (m === 'b5n' || m === 'd3a') ? 'attacco' : tipo; };
const PROFILO_BASE = { tono: 1, sub: 1, chiaro: 1, galoppo: 1 };
// i tre suoni dei gruppi di voci: quante insieme al massimo (oltre, la più vecchia sfuma)
const VOCI = { armi: 12, nemici: 14, scoppi: 12, colpi: 6, passaggi: 2, radio: 2, ambiente: 4 };
// i volumi di base (provati con strumenti/prova-audio.mjs: musica sotto gli effetti di 3-6 dB, picchi sotto −1 dBFS)
const G = {
  sparo: 0.5, ruggito: 0.26, coda: 0.42,
  motore: 0.56, abitacolo: 0.3, vento: 0.34, picchiata: 0.32,
  zero: 0.55, bombardiere: 0.7, bimotore: 0.62, attacco: 0.52, passaggio: 0.85,
  flak: 1.9, esplosione: 1.0, boato: 0.75, tuffo: 0.8, nave: 1.2,
  nemico: 0.5, contraerea: 0.62, raffica: 0.45, cannone: 0.16,
  centro: 0.3, colpito: 0.85, metallo: 0.4, radio: 0.16, sirena: 0.7, allarme: 0.2, mayday: 0.5,
  // i rumori di fondo (16/12, Pixabay: jeep, rombo di cabina, sparatorie lontane, aereo piccolo, decollo)
  jeep: 0.5, cabina: 0.2, fuoco: 0.4, elica: 0.15, decollo: 0.55,
};
// (Web Audio) il compressore alza da sé il volume di quel che ha abbassato (makeup automatico): questo lo toglie.
// Misurato con strumenti/prova-audio.mjs (una sinusoide sotto la soglia: esce più forte di così)
export const COMPENSA = { comp: 0.603, limitatore: 0.769 };   // 1/1,6586 e 1/1,3001, misurati il 15/12
// il compressore leggero (tiene insieme motori, colpi e scoppi) e il limitatore che lavora solo sui picchi
export const COMPRESSORE = { threshold: -16, knee: 8, ratio: 2.5, attack: 0.006, release: 0.2 };
export const LIMITATORE = { threshold: -4, knee: 0, ratio: 20, attack: 0.002, release: 0.1 };
export function dinamica(ctx, p) {
  const c = ctx.createDynamicsCompressor();
  for (const [k, v] of Object.entries(p)) c[k].value = v;
  return c;
}

export function creaAudioGioco(suoni) {
  let stato = 'no';                 // 'no' · 'carica' · 'si' (tutto decodificato) · 'errore'
  const buf = {};                   // i fogli (armi, colpi, motori, passaggi, radio) e i suoni del trailer per nome
  let ctx = null, montato = false;
  let mix = null, gruppi = {}, voci = {}, peso = null, pri = null, livelloRadio = 1, dipVoce = null, uscitaRadio = null, dipFino = 0;
  let anelli = {}, nemiciAnelli = [];
  // (16/12, regole 32) le gomme sulla pista (audio/terra.js) e i giri del motore, che seguono la manetta con la loro inerzia
  let terra = null, ponte = null, teatri = null, impatti = null, firmaIo = null, vPrec = null, gCarico = 1, ambienteAl = 0, cannoni = null, spruzzi = null, ariaFx = null, avvia = null, avvio = null, avvioFino = 0, accesoPrec = false, giriMotore = 0.62, ultimaVoluta = 0.62, scoppiettio = 0, tosseFino = 0, ventoSalto = 0;
  const amb = { jeep: 0, cabina: 0, fuoco: 0, elica: 0 };   // i volumi dei rumori di fondo (per le prove)
  // chi ascolta: la camera (posizione, destra, avanti) e se si è in cabina
  const L = { x: 0, y: 0, z: 0, rx: 1, ry: 0, rz: 0, fx: 0, fy: 0, fz: -1, vx: 0, vy: 0, vz: 0, cabina: false };
  // l'ancora fra i passi della simulazione e l'orologio dell'audio (vedi istante)
  let ancoraT = -1, ancoraP = 0;
  // la raffica del giocatore
  let ultimoSparo = -1, colpiRaffica = 0, lato = 1;
  // i passaggi già in programma (per aereo) e l'ultimo
  const passaggiFatti = new Map(); let ultimoPassaggio = -10;
  // picchiata in corso, musica, scosse
  let picchiata = null, ultimaPicchiata = -20;
  let intensita = 0.3, ultimaAzione = -100, ultimoVicino = -100, muto = true;
  const ultimo = {};
  let traccia = null;               // per le prove (strumenti/prova-audio.mjs): gli istanti in cui suona ogni sparo

  const pronto = () => stato === 'si' && !!suoni.prese();
  const ora = () => ctx.currentTime;
  const raro = (chi, s) => { const t = ctx.currentTime; if (t - (ultimo[chi] ?? -9) < s) return false; ultimo[chi] = t; return true; };
  const aCaso = lista => lista[Math.floor(Math.random() * lista.length)];

  // ---- caricamento: dopo il trailer, in parallelo al menu ----
  function carica() {
    if (stato !== 'no') return;
    stato = 'carica';
    const lavori = [];
    for (const [nome, f] of Object.entries(BANCA)) lavori.push(decodifica(urlFoglio(f.file), FREQ[nome] || FREQ_ALTRI, 1).then(b => { buf[nome] = b; }));
    for (const n of DAL_TRAILER) lavori.push(decodifica(urlTrailer(CAMPIONI[n].file), FREQ_ALTRI, 1).then(b => { buf[n] = b; }));
    Promise.all(lavori).then(() => { stato = 'si'; }).catch(e => { stato = 'errore'; console.warn('[audio] suoni del volo non caricati: resta il sintetizzatore', e); });
  }

  // ---- il banco di missaggio: si monta la prima volta che serve (il contesto c'è solo dopo il primo tocco) ----
  function monta() {
    const p = suoni.prese();
    ctx = p.ctx;
    mix = ctx.createGain(); mix.gain.value = 1;
    // compressore leggero, poi il limitatore; dopo ognuno si toglie il makeup automatico (COMPENSA)
    const comp = dinamica(ctx, COMPRESSORE);
    const c1 = ctx.createGain(); c1.gain.value = COMPENSA.comp;
    const limitatore = dinamica(ctx, LIMITATORE);
    const c2 = ctx.createGain(); c2.gain.value = COMPENSA.limitatore;
    // (16/12) peso: spalla di bassi e saturazione dolce sul mix, e l'eco (riverbero) a cui mandano i suoni grossi
    const caldo = ctx.createGain(); caldo.gain.value = 1;
    peso = creaPeso(ctx, mix);
    peso.calore(ctx, mix, caldo);
    // (16/12, passaggio di mix) la radio resta intelligibile: mentre parla, tutto il resto (anche i PROPRI motori e armi, che non passano da
    // `pri`) perde 15 dB nella banda della voce (peaking a 1,5 kHz) davanti al compressore; la radio entra dopo (uscitaRadio), senza dip
    dipVoce = ctx.createBiquadFilter(); dipVoce.type = 'peaking'; dipVoce.frequency.value = 1500; dipVoce.Q.value = 0.5; dipVoce.gain.value = 0;
    uscitaRadio = ctx.createGain(); uscitaRadio.gain.value = 1; uscitaRadio.connect(comp);
    caldo.connect(dipVoce); dipVoce.connect(comp); comp.connect(c1); c1.connect(limitatore); limitatore.connect(c2); c2.connect(p.effetti);
    // il tettuccio: dalla cabina il mondo (non le proprie armi né il motore) arriva più scuro e più piano
    const fuori = ctx.createBiquadFilter(); fuori.type = 'lowpass'; fuori.frequency.value = 20000; fuori.Q.value = 0.5;
    const fuoriG = ctx.createGain(); fuoriG.gain.value = 1;
    // (16/12) il mix dinamico: tutto il mondo di fuori passa da `pri`, che si abbassa quando arriva un suono importante (colpo preso, radio)
    pri = ctx.createGain(); pri.gain.value = 1;
    fuori.connect(fuoriG); fuoriG.connect(pri); pri.connect(mix);
    gruppi = { proprio: mix, fuori, tettoFiltro: fuori, tettoG: fuoriG };
    for (const k of Object.keys(VOCI)) voci[k] = [];

    // gli anelli del proprio aereo
    const M = BANCA.motori.voci;
    anelli.merlinBasso = anello(buf.motori, M.merlinBasso.ciclo, mix);
    anelli.merlinAlto = anello(buf.motori, M.merlinAlto.ciclo, mix);
    anelli.radiale = anello(buf.motori, M.radiale.ciclo, mix);
    // (16/12) il peso dei motori: gli stessi anelli un'ottava sotto e passa-basso, il rombo che si sente nello stomaco
    anelli.subM = anello(buf.motori, M.merlinBasso.ciclo, mix); anelli.subM.lp.frequency.value = 190;
    anelli.subR = anello(buf.motori, M.radiale.ciclo, mix); anelli.subR.lp.frequency.value = 190;
    const ciclo = n => [CAMPIONI[n].ciclo[0], CAMPIONI[n].ciclo[1]];
    anelli.abitacolo = anello(buf.abitacolo, ciclo('abitacolo'), mix);
    anelli.vento = anello(buf.vento, ciclo('vento'), mix);
    anelli.ruggito = anello(buf.armi, BANCA.armi.voci.ruggito.ciclo, mix);
    // i rumori di fondo (foglio ambienti). Il rombo di cabina sta sotto l'abitacolo (non passa dal tettuccio); gli altri
    // sono il mondo di fuori. Le sparatorie lontane perdono il ronzio sotto i 120 Hz della registrazione
    const Am = BANCA.ambienti.voci;
    anelli.cabina = anello(buf.ambienti, Am.cabina.ciclo, mix);
    anelli.jeep = anello(buf.ambienti, Am.jeep.ciclo, fuori);
    // (16/12) i mezzi di soccorso del pilota lanciato (grafica/catalina.js, soccorso-terra.js): due motori radiali del Catalina e la jeep
    anelli.catalinaA = anello(buf.motori, M.radiale.ciclo, fuori, 0, true); anelli.catalinaB = anello(buf.motori, M.radiale.ciclo, fuori, 0, true);
    anelli.jeepS = anello(buf.ambienti, Am.jeep.ciclo, fuori, 0, true);
    anelli.fuoco = anello(buf.ambienti, Am.fuocoLontano.ciclo, fuori, 120);
    anelli.elica = anello(buf.ambienti, Am.elicaLontana.ciclo, fuori);
    // gli aerei vicini: due caccia giapponesi (radiale più acuto), un caccia americano (Merlin), un bombardiere
    nemiciAnelli = [
      { tipo: 'caccia', squadra: 'G', a: anello(buf.motori, M.radiale.ciclo, fuori, 0, true), tono: 1.18, chi: null },
      { tipo: 'caccia', squadra: 'G', a: anello(buf.motori, M.radiale.ciclo, fuori, 0, true), tono: 1.24, chi: null },
      { tipo: 'caccia', squadra: 'U', a: anello(buf.motori, M.merlinBasso.ciclo, fuori, 0, true), tono: 1.0, chi: null },
      { tipo: 'bombardiere', squadra: '*', a: anello(buf.motori, M.quadrimotore.ciclo, fuori, 0, true), tono: 1.0, chi: null },
      // (16/12) il bimotore G3M (radiale più grave) e l'aerosilurante/bombardiere in picchiata B5N/D3A (un radiale, più basso dei caccia)
      { tipo: 'bimotore', squadra: '*', a: anello(buf.motori, M.radiale.ciclo, fuori, 0, true), tono: 0.8, chi: null },
      { tipo: 'attacco', squadra: '*', a: anello(buf.motori, M.radiale.ciclo, fuori, 0, true), tono: 0.93, chi: null },
    ];
    // (16/12) le acustiche dei luoghi: il rombo grave della portaerei (macchine e ponte, posto sulla nave) e la risacca sulla barriera
    // (rumore con la sua onda di 6 s, posto sul punto della cresta più vicino). Anelli 3D che aggiorna luoghi()
    anelli.nave = anello(buf.motori, M.quadrimotore.ciclo, fuori, 0, true); anelli.nave.lp.frequency.value = 170;
    // (16/12, regole 40) il fischio del vento dai fori della lamiera: il vento registrato, passa-alto e stretto, che cresce coi fori e con la velocità
    anelli.fori = anello(buf.vento, ciclo('vento'), mix, 2300); anelli.fori.lp.frequency.value = 5200;
    // (16/12) i timbri dei motori: il secondo motore del bimotore (stesso anello, un filo più alto: il battimento) e il sibilo del turbo
    anelli.gemello = anello(buf.motori, M.merlinBasso.ciclo, mix);
    { const o = ctx.createOscillator(); o.type = 'sine'; o.frequency.value = 1500; const f = ctx.createBiquadFilter(); f.type = 'bandpass'; f.frequency.value = 1700; f.Q.value = 2;
      const g = ctx.createGain(); g.gain.value = 0; o.connect(f); f.connect(g); g.connect(mix); o.start(); anelli.turbina = { g, o, src: { playbackRate: { setTargetAtTime() {} } }, lp: { frequency: { setTargetAtTime() {} } } }; }
    // (16/12) tempesta: le gocce sul tettuccio (colpetti a caso su un anello di 4 s, per la cabina), il sibilo della pioggia fuori (rumore alto,
    // per l'esterno) e il fruscio del vento che a raffiche cresce. Li governa meteo()
    anelli.gocce = anello(gocce(), [0, 4], mix); anelli.gocce.lp.frequency.value = 6500;
    anelli.sibilo = anello(buf.vento, ciclo('vento'), fuori, 2600); anelli.sibilo.lp.frequency.value = 9000;
    anelli.mare = anello(onda(), [0, 6], fuori, 0, true); anelli.mare.lp.frequency.value = 1800;
    // (16/12) gli ambienti dei teatri (gabbiani, giungla, vento in quota: audio/teatri.js) e la pioggia sulla lamiera (un rullare grave)
    teatri = creaTeatri(ctx, fuori);
    impatti = creaImpatti(ctx, mix);   // (16/12) colpi sulla lamiera con direzione, grandine di schegge, scricchiolii ad alti g, sirena dei tuffatori
    anelli.carlinga = anello(buf.vento, ciclo('vento'), fuori, 150); anelli.carlinga.lp.frequency.value = 700; anelli.carlinga.src.playbackRate.value = 0.55;
    // (16/12) i suoni della pista e il «galoppo» del motore al minimo (un'onda lenta sul volume di ogni anello)
    terra = creaTerra(ctx, mix, peso); ponte = creaPonte(ctx, mix, peso); cannoni = creaCannoni(ctx, peso); spruzzi = creaSpruzzi(ctx, peso); ariaFx = creaAria(ctx, mix, caldo); avvia = creaAvviamento(ctx, mix);
    for (const k of ['merlinBasso', 'radiale', 'subM', 'subR']) {
      const o = ctx.createOscillator(); o.frequency.value = 6;
      const g = ctx.createGain(); g.gain.value = 0;
      o.connect(g); g.connect(anelli[k].g.gain); o.start(0);
      anelli[k].galoppo = { o, g };
    }
    montato = true;
  }

  // quattro secondi di colpetti secchi a caso (circa 70 al secondo, di forza diversa): le gocce sul vetro
  function gocce() {
    const SR = ctx.sampleRate, n = SR * 4, b = ctx.createBuffer(1, n, SR), d = b.getChannelData(0);
    for (let k = 0; k < 280; k++) {
      const i0 = Math.floor(Math.random() * (n - 400)), f = 0.25 + 0.75 * Math.random() * Math.random(), len = 60 + Math.floor(Math.random() * 200);
      for (let j = 0; j < len; j++) d[i0 + j] += (Math.random() * 2 - 1) * f * Math.exp(-j / (len * 0.28));
    }
    // i bordi si raccordano da soli: il loop non ha scatti perché i colpetti stanno lontani dagli estremi
    return b;
  }
  // sei secondi di rumore con un'onda sopra (sale e ricade una volta sola: in loop non si sente il giro), per la risacca
  function onda() {
    const n = ctx.sampleRate * 6, b = ctx.createBuffer(1, n, ctx.sampleRate), d = b.getChannelData(0);
    let prec = 0;
    for (let i = 0; i < n; i++) { const w = Math.random() * 2 - 1; prec = prec * 0.6 + w * 0.4; d[i] = prec * (0.25 + 0.75 * Math.pow(0.5 - 0.5 * Math.cos(2 * Math.PI * i / n), 1.5)); }
    return b;
  }
  // un anello che gira sempre, a volume zero finché non serve: sorgente → filtro → volume → pan → uscita
  // alto: se > 0 un passa-alto (Hz) davanti a tutto
  // spazio: true = un PannerNode 3D (HRTF in cuffia: davanti, dietro, sopra, sotto; equalpower sul telefono, che costa meno)
  function anello(b, [a, z], uscita, alto = 0, spazio = false) {
    const src = ctx.createBufferSource(); src.buffer = b; src.loop = true; src.loopStart = a; src.loopEnd = z;
    const lp = ctx.createBiquadFilter(); lp.type = 'lowpass'; lp.frequency.value = 18000; lp.Q.value = 0.5;
    const g = ctx.createGain(); g.gain.value = 0;
    if (alto) { const hp = ctx.createBiquadFilter(); hp.type = 'highpass'; hp.frequency.value = alto; hp.Q.value = 0.6; src.connect(hp); hp.connect(lp); } else src.connect(lp);
    lp.connect(g);
    let pn = null;
    if (spazio && ctx.createPanner) {
      // (16/12) il guadagno con la distanza lo calcoliamo noi (att()): il panner solo orienta (rolloff 0)
      pn = ctx.createPanner(); pn.panningModel = TELEFONO ? 'equalpower' : 'HRTF'; pn.distanceModel = 'inverse'; pn.rolloffFactor = 0;
      g.connect(pn); pn.connect(uscita);
    } else if (ctx.createStereoPanner) { pn = ctx.createStereoPanner(); g.connect(pn); pn.connect(uscita); } else g.connect(uscita);
    src.start(0, a + Math.random() * (z - a));
    return { src, lp, g, pn, spazio: spazio && !!ctx.createPanner };
  }
  const porta = (param, v, tau = 0.08) => param.setTargetAtTime(v, ctx.currentTime, tau);

  // ---- (16/12) il filtro radio d'epoca: sotto la riga che si batte a macchina c'è il fruscio della portante (rumore stretto
  // tra 450 e 2800 Hz, col fischio delle valvole), qualche scoppiettio, il clic dello squelch che si apre e quello che chiude.
  // Tutto fabbricato qui, nessun campione: niente licenze. Il nemico (radio giapponese intercettata) ha la banda più alta e
  // più sporca; l'urgente (priorità 0) è più pulito e più forte. Parla fuori dal conteggio delle voci di suona(): sono pochi nodi
  let rumoreRadio = null, radioFino = 0;
  function filtroRadio(nemico, urgente, durata) {
    if (!ctx) return;
    if (!rumoreRadio) {
      const n = Math.floor(ctx.sampleRate * 1.5), bf = ctx.createBuffer(1, n, ctx.sampleRate), d = bf.getChannelData(0);
      let prec = 0;
      for (let i = 0; i < n; i++) { const w = Math.random() * 2 - 1; d[i] = w - prec * 0.4; prec = w; }   // bianco, poco scuro
      rumoreRadio = bf;
    }
    const t0 = ctx.currentTime + LATENZA, t1 = t0 + 0.06 + durata + 0.15;
    radioFino = t1 + 0.3;
    const vol = G.radio * livelloRadio * (urgente ? 0.55 : 0.4) * (nemico ? 1.15 : 1);
    const src = ctx.createBufferSource(); src.buffer = rumoreRadio; src.loop = true;
    const alto = ctx.createBiquadFilter(); alto.type = 'highpass'; alto.frequency.value = nemico ? 700 : 450;
    const banda = ctx.createBiquadFilter(); banda.type = 'lowpass'; banda.frequency.value = nemico ? 3300 : 2800; banda.Q.value = 1.4;
    const g = ctx.createGain(); g.gain.setValueAtTime(0, t0);
    g.gain.linearRampToValueAtTime(vol, t0 + 0.03);
    // lo scoppiettio: salti rapidi del volume, a caso, più fitti per il nemico (lontano e disturbato)
    const colpi = Math.max(2, Math.round(durata * (nemico ? 9 : 5)));
    for (let i = 0; i < colpi; i++) {
      const t = t0 + 0.08 + Math.random() * Math.max(0.1, durata);
      g.gain.setValueAtTime(vol * (1.8 + Math.random() * 2.2), t); g.gain.setTargetAtTime(vol, t + 0.004, 0.012);
    }
    g.gain.setValueAtTime(vol, t1 - 0.12); g.gain.linearRampToValueAtTime(vol * 1.9, t1 - 0.05);   // il soffio prima del clic di chiusura
    g.gain.linearRampToValueAtTime(0, t1);
    let nodo = banda;
    if (nemico && ctx.createWaveShaper) {   // trasmissione sporca: una saturazione dura sul fruscio
      const w = ctx.createWaveShaper(), c = new Float32Array(257);
      for (let i = 0; i < 257; i++) { const x = i / 128 - 1; c[i] = Math.tanh(x * 3.2); }
      w.curve = c; banda.connect(w); nodo = w;
    }
    src.connect(alto); alto.connect(banda); nodo.connect(g); g.connect(uscitaRadio || mix);
    src.start(t0, Math.random() * 0.8); src.stop(t1 + 0.05);
    // i due clic dello squelch: un colpo secco, una raffica di 12 ms di rumore filtrato
    for (const [t, f, k] of [[t0, 2200, 1.6], [t1, 1500, 2.2]]) {
      const c = ctx.createBufferSource(); c.buffer = rumoreRadio;
      const fl = ctx.createBiquadFilter(); fl.type = 'bandpass'; fl.frequency.value = f; fl.Q.value = 0.9;
      const cg = ctx.createGain(); cg.gain.setValueAtTime(vol * k, t); cg.gain.setTargetAtTime(0, t + 0.004, 0.006);
      c.connect(fl); fl.connect(cg); cg.connect(uscitaRadio || mix); c.start(t, Math.random() * 0.8); c.stop(t + 0.06);
    }
  }
  // il posto per la radio: il mondo di fuori scende di `quanto`, la banda della voce perde 9 dB su tutto il resto, la musica scende della metà.
  // Scende in 30 ms, risale in ~0,4 s dopo `secondi`; un'altra chiamata allunga soltanto
  function parlaRadio(secondi, quanto) {
    const t = ctx.currentTime;
    schiva(quanto, secondi);
    suoni.abbassaMusica?.(0.5, secondi, t);
    if (!dipVoce) return;
    dipFino = Math.max(dipFino, t + secondi);
    dipVoce.gain.cancelScheduledValues(t);
    dipVoce.gain.setTargetAtTime(-15, t, 0.03);
    dipVoce.gain.setTargetAtTime(0, dipFino, 0.35);
  }
  // ---- suonare un pezzo ----
  // b: il buffer; da/durata: il pezzo nel buffer; quando: istante sull'orologio dell'audio dell'evento; colpo: dove sta
  // l'evento dentro il pezzo (lo si allinea a `quando`); g, rate, pan, filtro (Hz), gruppo di voci, uscita
  function suona(b, da, durata, { quando = null, colpo = 0, g = 1, rate = 1, pan = 0, filtro = 0, gruppo = 'colpi', uscita = null, attacco = 0, panA = null, eco = 0, dir = null, dirA = null }) {
    if (!b || g < 0.003) return null;
    const adesso = ctx.currentTime;
    let t = (quando ?? adesso + LATENZA) - colpo / rate, off = da;
    if (t < adesso) { off += (adesso - t) * rate; t = adesso; }
    const fine = da + durata;
    if (off >= fine - 0.02) return null;
    const lista = voci[gruppo];
    for (let i = lista.length - 1; i >= 0; i--) if (lista[i].fine < adesso) lista.splice(i, 1);
    if (lista.length >= VOCI[gruppo]) {
      // troppe voci: tace la più debole (anche se deve ancora partire: un colpo lontano in arrivo), in 30 ms; se la più
      // debole è questa nuova, non suona. Così cento colpi lontani non coprono mai lo scoppio vicino
      let k = 0;
      for (let i = 1; i < lista.length; i++) if (lista[i].forza < lista[k].forza) k = i;
      if (lista[k].forza >= g) return null;
      const [v] = lista.splice(k, 1);
      try { v.g.gain.cancelScheduledValues(adesso); v.g.gain.setTargetAtTime(0, adesso, 0.01); v.src.stop(adesso + 0.06); } catch { /* già ferma */ }
    }
    const src = ctx.createBufferSource(); src.buffer = b; src.playbackRate.value = rate;
    let nodo = src;
    if (filtro) { const f = ctx.createBiquadFilter(); f.type = 'lowpass'; f.frequency.value = filtro; f.Q.value = 0.6; nodo.connect(f); nodo = f; }
    const gn = ctx.createGain();
    if (attacco) { gn.gain.setValueAtTime(0, t); gn.gain.linearRampToValueAtTime(g, t + attacco); } else gn.gain.value = g;
    nodo.connect(gn); nodo = gn;
    // (16/12) i suoni brevi del mondo (scoppi, passaggi) con la direzione vera: su, giù, davanti, dietro. Pochi alla volta (P3_MAX):
    // gli altri restano sul pan stereo. Il listener è già orientato come la camera (aggiorna), le posizioni sono direzioni del mondo
    let in3d = false;
    if (dir && ctx.createPanner && posto3(ctx)) {
      const p3 = ctx.createPanner(); p3.panningModel = TELEFONO ? 'equalpower' : 'HRTF'; p3.distanceModel = 'inverse'; p3.rolloffFactor = 0;
      if (p3.positionX) {
        p3.positionX.value = dir[0] * 100; p3.positionY.value = dir[1] * 100; p3.positionZ.value = dir[2] * 100;
        if (dirA) for (const [prm, i] of [[p3.positionX, 0], [p3.positionY, 1], [p3.positionZ, 2]]) { prm.setValueAtTime(dir[i] * 100, t); prm.linearRampToValueAtTime(dirA[i] * 100, t + dirA[3]); }
        nodo.connect(p3); nodo = p3; in3d = true;
      }
    }
    if (!in3d && ctx.createStereoPanner && (pan || panA !== null)) {
      const pn = ctx.createStereoPanner(); pn.pan.value = lim(pan, -1, 1);
      if (panA !== null) { pn.pan.setValueAtTime(lim(pan, -1, 1), t); pn.pan.linearRampToValueAtTime(lim(panA[0], -1, 1), t + panA[1]); }
      nodo.connect(pn); nodo = pn;
    }
    nodo.connect(uscita || gruppi.fuori);
    if (eco > 0) peso.mandaAllEco(nodo, eco);
    const dur = (fine - off) / rate;
    if (in3d) p3Fine.push(t + dur);
    src.start(t, off, fine - off);
    const v = { src, g: gn, fine: t + dur, forza: g };
    lista.push(v);
    return v;
  }
  // un pezzo che suona dove succede la cosa (x, y, z): distanza, ritardo del suono, aria e lato
  function nelMondo(b, da, durata, x, y, z, { ref = 100, g = 1, colpo = 0, rate = 1, gruppo = 'scoppi', quando = null, duck = true, gDuck = null, eco = 0, scuro = 0 } = {}) {
    const dx = x - L.x, dy = y - L.y, dz = z - L.z, d = Math.sqrt(dx * dx + dy * dy + dz * dz) || 1;
    const a = g * att(d, ref);
    if (a < 0.004) return null;
    const pan = ((dx * L.rx + dy * L.ry + dz * L.rz) / d) * 0.85;
    const q = (quando ?? ctx.currentTime + LATENZA) + Math.min(d / SUONO, RITARDO_MAX);
    // quanto abbassa la musica: con gDuck si calcola su un volume diverso da quello che suona (il flak nuovo ha più volume
    // del vecchio perché i colpi veri hanno la cresta alta, ma la musica si abbassa come prima)
    const ad = gDuck === null ? a : gDuck * att(d, ref);
    if (!duck) { /* i rumori di fondo non abbassano la musica */ }
    else if (d > 120 && ad > 0.25) abbassa(Math.min(0.5, ad * 0.6), 1.2, q);
    else if (d <= 120 && ad > 0.3) abbassa(Math.min(0.6, ad * 0.7), 1.0, q);
    // l'eco cresce con la distanza (da lontano si sente più stanza che colpo); scuro: un tetto agli acuti (strato dei bassi)
    const fa = filtroAria(d);
    return suona(b, da, durata, { quando: q, colpo, g: a, rate, pan, filtro: scuro ? Math.min(fa, scuro) : fa, gruppo, dir: [dx / d, dy / d, dz / d], eco: eco * (0.45 + 0.55 * Math.min(1, d / 700)) });
  }
  // (16/12) uno scoppio GROSSO a più strati, come nei giochi veri: la cresta registrata (esplosione), sotto il boato
  // rallentato e scurito (la profondità), un tonfo grave che scende di tono (lo si sente nel petto), la pioggia di
  // detriti che ricade e l'eco della stanza. Ogni volta un po' diverso (tono, scelta del boato, ritardo dei pezzi).
  // tipo: 'terra' · 'aria' · 'mare' (spruzzo e tonfo d'acqua al posto del fuoco); taglia: 0,6 un serbatoio, 1 un aereo, 1,6 una nave
  function scoppio(x, y, z, { ref = 130, taglia = 1, tipo = 'terra' } = {}) {
    const dx = x - L.x, dy = y - L.y, dz = z - L.z, d = Math.sqrt(dx * dx + dy * dy + dz * dz) || 1;
    const pan = ((dx * L.rx + dy * L.ry + dz * L.rz) / d) * 0.85;
    const q = ctx.currentTime + LATENZA + Math.min(d / SUONO, RITARDO_MAX);
    const a = att(d, ref) * taglia;
    const prima = tipo === 'mare' ? pezzoTrailer('tuffo') : pezzoTrailer(Math.random() < 0.5 ? 'esplosione1' : 'esplosione2');
    nelMondo(prima[0], prima[1], prima[2], x, y, z, { ref, g: (tipo === 'mare' ? G.tuffo : G.esplosione) * taglia, colpo: prima[3], rate: (tipo === 'mare' ? 0.82 : 0.93) + Math.random() * 0.14, eco: 0.35 });
    const [b2, da2, du2, c2] = boatoACaso();
    nelMondo(b2, da2, du2, x, y, z, { ref: ref * 1.2, g: G.boato * 0.85 * taglia, colpo: c2, rate: 0.58 + Math.random() * 0.12, scuro: 700, eco: 0.5, duck: false, gruppo: 'scoppi' });
    peso.tonfo(q, { f0: 66 + Math.random() * 14, f1: 24, dur: 0.55 + 0.35 * taglia, g: Math.min(0.75, 0.55 * a), pan: pan * 0.3, eco: 0.2 });
    peso.schiocco(q, { f: 1400 + Math.random() * 900, dur: 0.05, g: Math.min(0.3, 0.3 * a), pan });
    peso.detriti(q + 0.06, { dur: 1.0 + 0.5 * taglia, g: Math.min(0.32, 0.26 * a * (tipo === 'mare' ? 0.6 : 1)), pan, rate: 0.85 + Math.random() * 0.3, lp: Math.min(4500, filtroAria(d) * 0.8), eco: 0.3 });
    if (d < 700 * taglia) ariaFx?.onda(q, { forza: Math.min(1.5, 1.4 * att(d, ref * 0.6) * taglia), pan });   // (17/12) l'onda d'urto: pressione, soffio e rimbalzo sul mare
    if (taglia >= 1.3) peso.tonfo(q + 0.14 + Math.random() * 0.12, { f0: 52, f1: 22, dur: 0.7, g: Math.min(0.6, 0.35 * a), pan: pan * 0.3, eco: 0.25 });   // il secondo scoppio (munizioni, serbatoi)
  }
  // un pezzo intero del trailer (CAMPIONI) o della banca (BANCA[foglio].voci[nome])
  const pezzoTrailer = n => [buf[n], 0, CAMPIONI[n].durata, CAMPIONI[n].colpo || 0];
  function pezzoBanca(foglio, nome) {
    const v = BANCA[foglio].voci[nome];
    if (v.varianti) { const [da, du] = aCaso(v.varianti); return [buf[foglio], da, du, 0]; }
    return [buf[foglio], v.da, v.durata, v.colpo || 0];
  }
  const boatoACaso = () => pezzoBanca('colpi', `boato${1 + Math.floor(Math.random() * 6)}`);
  // la registrazione dei colpi sul metallo (trailer, impatti): tre tratti di colpi fitti, se ne suona un pezzetto
  const METALLO = [[0.03, 0.3], [0.79, 0.32], [1.2, 0.28], [1.41, 0.3]];
  const metallo = (dur = 0.25) => { const [da, du] = aCaso(METALLO); return [buf.impatti, da, Math.min(du, dur), 0]; };

  // la musica si abbassa un attimo sotto un colpo forte (colonna.js)
  // (16/12) i suoni importanti (colpi presi, radio, allarme) abbassano il mondo di fuori (non i propri motori e armi) per `secondi`:
  // scende in 15 ms e risale piano, e il più forte vince finché dura
  let schivaFino = 0, schivaQuanto = 0;
  function schiva(quanto, secondi) {
    if (!pri) return;
    const t = ctx.currentTime;
    if (t < schivaFino && quanto < schivaQuanto) return;
    schivaFino = t + secondi; schivaQuanto = quanto;
    pri.gain.cancelScheduledValues(t);
    pri.gain.setTargetAtTime(1 - quanto, t, 0.015);
    pri.gain.setTargetAtTime(1, t + secondi, 0.28);
  }
  function abbassa(quanto, secondi, quando) {
    ultimoVicino = Math.max(ultimoVicino, ctx.currentTime);
    suoni.abbassaMusica?.(quanto, secondi, quando);
  }

  // ---- l'ancora fra la simulazione e l'audio ----
  // il passo `passo` suona a ancoraT + (passo − ancoraP)/60. Se l'ancora è andata troppo indietro (il gioco ha
  // rallentato, una pausa) o troppo avanti, si rimette a «adesso + latenza»
  function istante(passo) {
    const adesso = ctx.currentTime;
    let t = ancoraT + (passo - ancoraP) / HZ;
    if (ancoraT < 0 || t < adesso + 0.004 || t > adesso + 0.14) { ancoraT = adesso + LATENZA; ancoraP = passo; t = ancoraT; }
    return t;
  }

  // ---- le .50 del giocatore ----
  let contaNemici = 0;   // i colpi dello Zero nemico, per il 20 mm ogni quarto
  const tempo = { pioggia: 0, temp: 0 };   // la tempesta (da meteo())
  let armaRate = 1;   // il tono del ruggito della raffica col calibro dell'aereo
  function sparo(passo, aereo) {
    const t = istante(passo);
    const A = ARMA[aereo] || ARMA.p51, leggera = A.mm < 10;
    const [b, da, du] = pezzoBanca('armi', 'mg');
    lato = -lato;
    if (traccia) traccia.push(t);
    armaRate = leggera ? 1.22 : 1;
    // 7,7 mm: colpo più acuto e leggero; .50: pieno, e più bocche da fuoco (f4u, p47) un po' più forti
    suona(b, da, du, { quando: t, g: G.sparo * (leggera ? 0.7 : 1) * (A.pesante || 1) * (0.86 + Math.random() * 0.14), rate: (leggera ? 1.22 : 0.95) + Math.random() * 0.1, pan: 0.13 * lato, gruppo: 'armi', uscita: mix, eco: 0.08 });
    // il pugno di ogni colpo: un tonfo breve sotto lo schiocco (il tono cambia un filo a ogni colpo: non è una macchina)
    peso.tonfo(t, { f0: (leggera ? 215 : 165) + Math.random() * 40, f1: 62, dur: leggera ? 0.055 : 0.075, g: (leggera ? 0.17 : 0.3) * (A.pesante || 1), pan: 0.1 * lato, armonica: 0 });
    // il cannone da 20 mm: ogni n-esimo colpo un botto più lento e profondo (il campione dell'antiaerea, più grave), col suo pugno
    if (A.cannone && (colpiRaffica % A.cannone) === 0) {
      cannoni.c20(t, { uscita: mix, g: 0.95, pan: -0.25 * lato, eco: 0.14 });   // il 20 mm sintetizzato (audio/cannoni.js)
    }
    if (t - ultimoSparo > 0.2) colpiRaffica = 0;
    colpiRaffica++; ultimoSparo = t; ultimaAzione = t;
  }
  // il ruggito mentre si spara e la coda quando si lascia (in aggiorna)
  function raffica() {
    const adesso = ctx.currentTime;
    const spara = ultimoSparo > 0 && adesso < ultimoSparo + 0.1;
    porta(anelli.ruggito.g.gain, spara && colpiRaffica >= 2 ? G.ruggito : 0, spara ? 0.04 : 0.06);
    porta(anelli.ruggito.src.playbackRate, armaRate, 0.1);
    if (!spara && colpiRaffica >= 3 && adesso > ultimoSparo + 0.02) {
      const c = BANCA.armi.voci.coda;
      // la coda comincia col suo ultimo colpo: si salta lo schiocco e si entra nel rimbombo
      suona(buf.armi, c.da + 0.035, c.durata - 0.035, { quando: Math.max(adesso + 0.005, ultimoSparo + 0.06), g: G.coda * Math.min(1, colpiRaffica / 8), gruppo: 'armi', uscita: mix, attacco: 0.012 });
      colpiRaffica = 0;
    }
  }

  // ---- il mondo ----
  // dove è partito il colpo nemico più nuovo di quel tipo (0 caccia e mitraglieri, 1 contraerea leggera): i colpi si
  // aggiungono in fondo a partita.colpiNemici nello stesso ordine degli eventi
  function doveColpo(partita, tipo, salta) {
    const c = partita.colpiNemici || [];
    let n = 0;
    for (let i = c.length - 1; i >= 0; i--) if (c[i].tipo === tipo && n++ === salta) return c[i];
    return null;
  }
  // (16/12) le ruote sono sul ponte della portaerei: vicino alla nave e alla quota del ponte
  const sulPonte = p => !!p.pos && Math.abs(p.pos[1] - PORTAEREI.quota) < 12 && Math.hypot(p.pos[0] - PORTAEREI.x, p.pos[2] - PORTAEREI.z) < 160;
  const inMare = (partita, x, z) => !partita.terreno || quotaSuolo(partita.terreno, x, z) < 0.3;   // senza terreno (prove): mare

  function lampo(partita, l) {
    const { x, y, z } = l;
    switch (l.tipo) {
      case 'flak': {
        // quattro scoppi veri (foglio colpi), a caso; il colpo è a 0 (nessun brusio prima come nei ritagli del trailer)
        const [b, da, du, c] = pezzoBanca('colpi', `flak${1 + Math.floor(Math.random() * 4)}`);
        nelMondo(b, da, du, x, y, z, { ref: 120, g: G.flak, gDuck: 1.0, colpo: c, rate: 0.92 + Math.random() * 0.16, eco: 0.3 });
        // il peso: tonfo secco sotto lo scoppio, schiocco, e da vicino le schegge che sibilano
        const dd = Math.hypot(x - L.x, y - L.y, z - L.z) || 1, aa = att(dd, 120), q = ctx.currentTime + LATENZA + Math.min(dd / SUONO, RITARDO_MAX);
        const pn = (((x - L.x) * L.rx + (y - L.y) * L.ry + (z - L.z) * L.rz) / dd) * 0.85;
        peso.tonfo(q, { f0: 105 + Math.random() * 25, f1: 42, dur: 0.3, g: Math.min(0.55, 0.45 * aa), pan: pn * 0.3, eco: 0.15 });
        peso.schiocco(q, { f: 2000 + Math.random() * 900, dur: 0.035, g: Math.min(0.3, 0.28 * aa), pan: pn });
        if (dd < 320) peso.schegge(q + 0.03, { g: Math.min(0.2, 0.2 * aa * 1.6), pan: -pn, f0: 4800 + Math.random() * 1500 });
        if (dd < 500) peso.detriti(q + 0.05, { dur: 0.55, g: Math.min(0.14, 0.12 * aa), pan: pn, rate: 1.2, lp: 3500, eco: 0.2 });
        break;
      }
      case 'esplosione': {
        if (l.aereo) {
          // un aereo che si schianta: in mare il tonfo e lo spruzzo, a terra la palla di fuoco
          scoppio(x, y, z, { ref: 135, taglia: Math.max(0.7, l.aereo), tipo: inMare(partita, x, z) ? 'mare' : 'aria' });
        } else if (y === 8) {
          // una nave che salta (tre esplosioni lungo lo scafo nello stesso passo): una sola grossa
          if (!raro('nave', 0.25)) break;
          const [b, da, du, c] = pezzoTrailer('boato'); nelMondo(b, da, du, x, y, z, { ref: 260, g: G.nave, colpo: c, eco: 0.4 });
          scoppio(x, y, z, { ref: 230, taglia: 1.6 });
        } else {
          // un bersaglio a terra o il proprio aereo. Il proprio aereo abbattuto lo ha già suonato il suo evento
          // (abbattutoIo, nello stesso passo e senza ritardo): qui non si raddoppia
          if (ctx.currentTime - (ultimo.schianto ?? -9) < 0.1 && Math.hypot(x - partita.pos[0], y - partita.pos[1], z - partita.pos[2]) < 40) break;
          scoppio(x, y, z, { ref: 140, taglia: 1 });
        }
        break;
      }
      case 'zeroColpito': {
        // colpito in aria: lo scoppio del serbatoio, poi cade in fiamme (lo schianto è un altro lampo)
        scoppio(x, y, z, { ref: 115, taglia: 0.6, tipo: 'aria' });
        break;
      }
      case 'raffica': {
        // un altro aereo che spara: tre colpi in fila (i giapponesi, armi più piccole, più acuti)
        // un pezzo da nave americano (sq 1, vicino al mare: y < 40): un 5 pollici, botto di bocca e scoppio a tempo in quota lungo la canna
        if (l.bocca === 0 && (l.sq === 1 || l.sq === 'U') && l.fx !== undefined) {
          if (!raro('cinque', 0.5)) break;
          sintMondo(cannoni.boom5, x, y, z, { ref: 420, g: 3 });
          sintMondo(cannoni.scoppio5, x + l.fx * 700, y + l.fy * 700 + 150, z + l.fz * 700, { ref: 380, g: 2.4, quando: ctx.currentTime + LATENZA + 1.1 });
          break;
        }
        if (!raro('raffica', 0.05)) break;
        const rate = l.sq === 0 || l.sq === 'G' ? 1.2 : 1.0;
        const t0 = ctx.currentTime + LATENZA;
        for (let k = 0; k < 3; k++) {
          const [b, da, du] = pezzoBanca('armi', 'mg');
          nelMondo(b, da, du, x, y, z, { ref: 45, g: G.raffica, rate: rate * (0.95 + Math.random() * 0.1), gruppo: 'nemici', quando: t0 + k * 0.085 });
        }
        break;
      }
      case 'bombaNave': {
        const [b, da, du, c] = pezzoTrailer('boato'); nelMondo(b, da, du, x, y, z, { ref: 280, g: G.nave, colpo: c, eco: 0.4 });
        scoppio(x, y, z, { ref: 240, taglia: 1.5 });
        break;
      }
      case 'bombaMare': {
        scoppio(x, y, z, { ref: 220, taglia: 1.3, tipo: 'mare' });
        break;
      }
      case 'bomba': {
        scoppio(x, y, z, { ref: 320, taglia: 1.4 });
        break;
      }
      case 'colpoAereo': {
        const [b, da, du] = metallo(0.18); nelMondo(b, da, du, x, y, z, { ref: 50, g: G.metallo, rate: 1.1, gruppo: 'nemici' });
        break;
      }
      case 'impatto': {
        // (17/12) un proiettile finito in mare o a terra: schiaffo e «bloop» o tonfo di sabbia, dove succede (prima muto). Pochi per volta: una raffica
        // fa decine di impatti al secondo, se ne sentono uno ogni 55 ms al più (di più sotto i colpi vicini)
        if (!spruzzi || !raro('impatto', 0.055)) break;
        sintMondo(l.mare ? spruzzi.spruzzo : spruzzi.polvere, x, y, z, { ref: 70, g: l.mare ? 5 : 4 });
        break;
      }
      default: break;   // scintille: li fanno vedere la grafica e il suono del centro
    }
  }

  // la sirena suona e due caccia partono dalle piste di Midway (le prime tre del terreno): il primo dopo 2,5 s e il
  // secondo dopo 5 s dalla sirena. Il decollo registrato ha il suo massimo a 5,5 s dall'inizio del campione: il rombo
  // comincia al via e arriva al massimo 5,5/rate s più tardi (circa 8 s e 10,9 s dalla sirena), quando il caccia ha preso velocità
  function decolli(partita) {
    const piste = partita.terreno?.piste;
    if (!piste || piste.length < 3) return;   // senza terreno (le prove) il decollo non c'è
    const v = BANCA.ambienti.voci.decollo;
    const prima = Math.floor(Math.random() * 3);
    [[prima, 2.5, 1.0], [(prima + 1 + Math.floor(Math.random() * 2)) % 3, 5.0, 0.93]].forEach(([k, dopo, rate]) => {
      const p = piste[k];
      const x = p.ax + (p.bx - p.ax) * 0.33, z = p.az + (p.bz - p.az) * 0.33;
      nelMondo(buf.ambienti, v.da, v.durata, x, 6, z, { ref: 1100, g: G.decollo, colpo: v.colpo, rate, gruppo: 'ambiente', duck: false, quando: ctx.currentTime + dopo + v.colpo / rate });
    });
  }

  // un suono sintetizzato (audio/cannoni.js) dove succede (x, y, z): volume con la distanza, ritardo del suono, lato e aria
  function sintMondo(fn, x, y, z, { ref = 90, g = 1, quando = null, eco } = {}) {
    const dx = x - L.x, dy = y - L.y, dz = z - L.z, d = Math.sqrt(dx * dx + dy * dy + dz * dz) || 1;
    const a = g * att(d, ref);
    if (a < 0.004) return;
    const pan = ((dx * L.rx + dy * L.ry + dz * L.rz) / d) * 0.85;
    const q = (quando ?? ctx.currentTime + LATENZA) + Math.min(d / SUONO, RITARDO_MAX);
    fn(q, { uscita: gruppi.fuori, g: a, pan, lp: filtroAria(d), ...(eco === undefined ? {} : { eco }) });
  }
  // un evento della simulazione (gli stessi di partita.eventi): true se l'ha suonato, false se tocca al sintetizzatore
  function evento(e, partita, passo, n) {
    switch (e) {
      case 'sparo': sparo(passo, partita.aereo); return true;
      case 'sparoNemico': {
        const c = doveColpo(partita, 0, n.sparoNemico++);
        if (!c) return true;
        // lo Zero spara 7,7 mm acuti e, ogni quarto colpo, un 20 mm più lento e profondo
        const cannone = (++contaNemici % 4) === 0;
        if (cannone) { if (raro('c20n', 0.12)) sintMondo(cannoni.c20, c.x, c.y, c.z, { ref: 140, g: G.nemico * 18 }); return true; }
        const [b, da, du] = pezzoBanca('armi', 'mg');
        const v = nelMondo(b, da, du, c.x, c.y, c.z, { ref: 40, g: G.nemico, rate: 1.16 + Math.random() * 0.12, gruppo: 'nemici', eco: 0.12 });
        const dn = Math.hypot(c.x - L.x, c.y - L.y, c.z - L.z) || 1;
        if (dn < 600) peso.tonfo(ctx.currentTime + LATENZA + dn / SUONO, { f0: 150 + Math.random() * 40, f1: 60, dur: 0.07, g: 0.22 * att(dn, 40), pan: (((c.x - L.x) * L.rx + (c.y - L.y) * L.ry + (c.z - L.z) * L.rz) / dn) * 0.7, armonica: 0 });
        if (v && Math.hypot(c.x - L.x, c.y - L.y, c.z - L.z) < 400) ultimaAzione = ctx.currentTime;
        return true;
      }
      case 'contraerea': {
        const c = doveColpo(partita, 1, n.contraerea++);
        if (!c) return true;
        const [b, da, du] = pezzoBanca('armi', 'aa');
        nelMondo(b, da, du, c.x, c.y, c.z, { ref: 90, g: G.contraerea * 0.5, rate: 0.92 + Math.random() * 0.16, gruppo: 'nemici' });
        if (raro('c25', 0.05)) sintMondo(cannoni.c25, c.x, c.y, c.z, { ref: 300, g: 20 });   // la 25 mm giapponese: il «pom» a raffica
        return true;
      }
      case 'cannone': {
        // la contraerea pesante spara da laggiù: un tonfo lontano e cupo (le granate scoppiano dopo, coi lampi)
        if (!raro('cannone', 0.35)) return true;
        const [b, da, du, c] = boatoACaso();
        suona(b, da, du, { colpo: c, g: G.cannone, rate: 0.78, pan: (Math.random() - 0.5) * 0.8, filtro: 380, gruppo: 'scoppi' });
        return true;
      }
      case 'flakVicino': {
        // lo scoppio lo suona il suo lampo; vicino si sentono anche le schegge sulla lamiera
        if (!raro('schegge', 0.4)) return true;
        const [b, da, du] = metallo(0.3);
        suona(b, da, du, { quando: ctx.currentTime + 0.08, g: G.metallo * 0.7, rate: 1.25, pan: (Math.random() - 0.5) * 0.6, gruppo: 'colpi' });
        impatti?.grandine(ctx.currentTime + 0.1, { pan: (Math.random() - 0.5) * 1.2, forza: L.cabina ? 1 : 0.8 });   // le schegge grandinano sulla lamiera
        ultimaAzione = ctx.currentTime;
        return true;
      }
      case 'centro': {
        // un colpo a segno: il «tac tac» sul metallo del bersaglio
        if (!raro('centro', 0.07)) return true;
        const [b, da, du] = metallo(0.13);
        suona(b, da, du, { g: G.centro, rate: 1.15 + Math.random() * 0.2, gruppo: 'colpi', uscita: mix });
        ultimaAzione = ctx.currentTime;
        return true;
      }
      case 'colpito': {
        // colpiti: i proiettili sulla propria lamiera, forte e vicino, e un colpo sordo sotto
        if (!raro('colpito', 0.07)) return true;
        const [b, da, du] = metallo(0.3);
        const dr = direzioneOstile(partita);
        suona(b, da, du, { g: G.colpito, rate: 0.95 + Math.random() * 0.1, pan: dr.pan * 0.8, gruppo: 'colpi', uscita: mix });
        const [b2, da2, du2, c2] = boatoACaso();
        suona(b2, da2, Math.min(du2, 0.6), { colpo: c2, g: 0.35, rate: 1.4, filtro: 420, gruppo: 'colpi', uscita: mix });
        if (impatti) { impatti.lamiera(ctx.currentTime + 0.004, { pan: dr.pan, dietro: dr.dietro, forza: L.cabina ? 1 : 0.85 }); }
        ultimaAzione = ctx.currentTime; abbassa(0.35, 0.6); schiva(0.35, 0.45);
        // (16/12, regole 40) dalla cabina il tettuccio si incrina: uno schiocco secco di vetro e il suo tintinnio, ogni tanto
        if (L.cabina && Math.random() < 0.6) {
          const t = ctx.currentTime + LATENZA;
          peso.schiocco(t, { f: 5200 + Math.random() * 1500, q: 2.2, dur: 0.06, g: 0.34, pan: (Math.random() - 0.5) * 0.6 });
          peso.schiocco(t + 0.03 + Math.random() * 0.05, { f: 7500, q: 3, dur: 0.03, g: 0.18, pan: (Math.random() - 0.5) * 0.8 });
        }
        return true;
      }
      case 'schianto': case 'abbattutoIo': {
        // il proprio aereo giù: tutto addosso, senza ritardo
        if (!raro('schianto', 0.5)) return true;
        const [b, da, du, c] = pezzoTrailer('boato'); suona(b, da, du, { colpo: c, g: 1.0, gruppo: 'scoppi', uscita: mix });
        const [b2, da2, du2, c2] = pezzoTrailer('esplosione1'); suona(b2, da2, du2, { colpo: c2, g: 0.8, gruppo: 'scoppi', uscita: mix });
        if (inMare(partita, partita.pos[0], partita.pos[2])) { const [b3, da3, du3, c3] = pezzoTrailer('tuffo'); suona(b3, da3, du3, { colpo: c3, g: 0.9, gruppo: 'scoppi', uscita: mix }); }
        peso.tonfo(ctx.currentTime + 0.02, { f0: 70, f1: 22, dur: 1.1, g: 0.6, eco: 0.3 });
        peso.detriti(ctx.currentTime + 0.1, { dur: 1.8, g: 0.3, eco: 0.4, rate: 0.9 });
        abbassa(0.6, 2.5);
        if (e === 'abbattutoIo') { const [b4, da4, du4] = pezzoBanca('radio', 'mayday'); suona(b4, da4, du4, { quando: ctx.currentTime + 0.9, g: G.mayday, gruppo: 'radio', uscita: mix }); }
        return true;
      }
      case 'incursione': {
        // i bombardieri su Midway: la sirena dell'allarme aereo dalla base, lontana
        // (16/12) via il tono fisso del foglio radio (1,33 kHz per 7 s: era il «bip»): la sirena vera (ululato) del trailer,
        // lontana (scura, con l'eco), che sale piano
        const [b, da, du] = pezzoTrailer('sirena');
        suona(b, da, du, { g: G.sirena * 0.45, filtro: 1500, gruppo: 'radio', attacco: 1.2, eco: 0.5 });
        decolli(partita);
        return true;
      }
      case 'affondata': case 'affondataPortaerei': case 'affondataB17': {
        // la sirena della nave che affonda, da dove sta la nave
        const navi = (partita.navi || []).filter(v => !v.vivo).sort((a, b) => (b.affondataAl || 0) - (a.affondataAl || 0));
        const nv = navi[0];
        const [b, da, du] = pezzoTrailer('sirena');
        if (nv) nelMondo(b, da, du, nv.x, 12, nv.z, { ref: 450, g: G.sirena, gruppo: 'radio' });
        return true;
      }
      // (16/12, regole 32) le ruote sulla pista: lo stridio delle gomme, il tonfo delle gambe, il clonk degli ammortizzatori
      case 'atterra': case 'atterraggioDuro': case 'ritocco':
        terra.stridio(istante(passo), { discesa: partita.toccoDiscesa || 2, vel: partita.vel, ritocco: e === 'ritocco' });
        if (e === 'atterraggioDuro') { peso.tonfo(istante(passo) + 0.01, { f0: 70, f1: 28, dur: 0.5, g: 0.55, eco: 0.15 }); const [b, da, du] = metallo(0.3); suona(b, da, du, { quando: istante(passo) + 0.04, g: G.metallo * 0.8, rate: 0.8, gruppo: 'colpi', uscita: mix }); }
        return true;
      case 'decollo': return true;
      // (16/12, regole 36) il cavo d'arresto che prende il gancio (stridio del metallo e tonfo della frenata) e la catapulta (soffio di vapore)
      case 'cavo': {
        peso.tonfo(istante(passo) + 0.01, { f0: 90, f1: 32, dur: 0.7, g: 0.6, eco: 0.2 });
        const [b, da, du] = metallo(0.5); suona(b, da, du, { quando: istante(passo) + 0.03, g: G.metallo * 1.0, rate: 0.55, gruppo: 'colpi', uscita: mix });
        terra.stridio(istante(passo) + 0.05, { discesa: 4, vel: Math.min(partita.vel + 20, 60) });
        ponte.strappo(istante(passo) + 0.02);
        return true;
      }
      // il conto alla rovescia dell'ufficiale di lancio: un fischio corto per richiamo, l'ultimo più lungo
      case 'cata3': ponte.pressione(istante(passo), 3); ponte.fischio(istante(passo), { fischi: 1, durata: 0.14, forza: 0.7 }); return false;
      case 'cata2': ponte.fischio(istante(passo), { fischi: 1, durata: 0.14, forza: 0.7 }); return false;
      case 'cata1': ponte.fischio(istante(passo), { fischi: 1, durata: 0.3, forza: 0.9 }); return false;
      case 'catapulta': {
        const [b, da, du, c] = pezzoBanca('passaggi', 'radente'); suona(b, da, Math.min(du, 1.6), { colpo: Math.min(c, 0.1), g: 0.4, rate: 0.7, filtro: 1400, gruppo: 'colpi', uscita: mix });
        peso.tonfo(istante(passo) + 0.01, { f0: 60, f1: 26, dur: 0.55, g: 0.5, eco: 0.1 });
        ponte.fischio(Math.max(ctx.currentTime, istante(passo) - 0.5), { fischi: 1, durata: 0.35 });   // l'ufficiale di ponte dà il via
        ponte.vapore(istante(passo) + 0.02); ponte.corsa(istante(passo) + 0.02);
        return true;
      }
      // il richiamo: mancato il cavo, o «wave off» dal segnalatore: due fischi corti
      case 'bolter': case 'lsoRiprova': ponte.fischio(istante(passo), { fischi: 2, durata: 0.22, forza: 0.9 }); return false;
      // (16/12, D1) le armi d'attacco del giocatore, coi fogli che ci sono già (niente file nuovi). Lo sgancio è un colpo sul
      // metallo (i ganci) più un soffio d'aria; i razzi un passaggio veloce di aereo e il colpo di partenza; il grappolo che si
      // apre un crepitio di metallo, da dove si apre. Lo scoppio a terra lo suona il lampo (bombaNave, esplosione, bombaMare);
      // solo il colpo senza danno su terra nuda (lampo 'impatto', che i colpi normali non suonano) qui prende un boato sordo.
      // 'bomba' è anche la bomba nemica su Midway (ha il suo lampo 'bomba': la suona quello)
      case 'bomba': {
        ultimaAzione = ctx.currentTime;
        if (partita.lampi.some(l => l.tipo === 'bomba')) return true;
        const [b, da, du] = metallo(0.14); suona(b, da, du, { g: G.metallo * 1.4, rate: 0.75, gruppo: 'colpi', uscita: mix });
        const [b2, da2, du2] = pezzoBanca('passaggi', 'radente'); suona(b2, da2, Math.min(du2, 0.5), { g: 0.22, rate: 1.7, filtro: 1800, gruppo: 'colpi', uscita: mix });
        return true;
      }
      case 'razzi': {
        const [b, da, du, c] = pezzoBanca('passaggi', 'radente'); suona(b, da, Math.min(du, 0.9), { colpo: Math.min(c, 0.1), g: 0.45, rate: 1.55, gruppo: 'colpi', uscita: mix });
        const [b2, da2, du2] = metallo(0.12); suona(b2, da2, du2, { g: G.metallo * 1.2, rate: 0.9, gruppo: 'colpi', uscita: mix });
        return true;
      }
      case 'grappoloAperto': {
        const l = partita.lampi.find(v => v.tipo === 'grappolo');
        const [b, da, du] = metallo(0.3);
        if (l) nelMondo(b, da, du, l.x, l.y, l.z, { ref: 150, g: G.metallo * 1.3, rate: 0.9, gruppo: 'colpi' });
        return true;
      }
      case 'scoppio': {
        ultimaAzione = ctx.currentTime;
        if (partita.lampi.some(l => l.tipo === 'bombaNave' || l.tipo === 'bombaMare' || l.tipo === 'esplosione')) return true;
        const l = partita.lampi.findLast?.(v => v.tipo === 'impatto');
        if (l) { const [b, da, du, c] = boatoACaso(); nelMondo(b, da, du, l.x, l.y, l.z, { ref: 200, g: G.boato * 0.8, colpo: c, rate: 0.9 }); }
        return true;
      }
      // abbattuto, distrutto, impatto: li suonano i loro lampi (dove succedono)
      case 'abbattuto': case 'distrutto': case 'impatto': ultimaAzione = ctx.currentTime; return true;
      default: return false;
    }
  }

  // ---- ogni fotogramma ----
  // partita: lo stato della simulazione; vista: la camera della scena (scena.vista()); visuale: il nome della vista;
  // acceso: il motore del giocatore gira (in volo, non in attesa né giù); spinta 0..1; dt in s
  // tasti: i bit del comando del giocatore (TASTO: turbo e freno fanno la manetta e i freni); assente = crociera
  function aggiorna(partita, vista, visuale, acceso, spinta, dt, tasti = 0) {
    if (!pronto()) return;
    if (!montato) monta();
    muto = false;
    // chi ascolta: la camera
    const cam = vista?.camera;
    if (cam) {
      const e = cam.matrixWorld.elements;
      const nx = e[12], ny = e[13], nz = e[14];
      if (dt > 0) { L.vx = (nx - L.x) / dt; L.vy = (ny - L.y) / dt; L.vz = (nz - L.z) / dt; }
      if (Math.abs(L.vx) > 400 || Math.abs(L.vy) > 400 || Math.abs(L.vz) > 400) L.vx = L.vy = L.vz = 0;   // un salto della camera
      L.x = nx; L.y = ny; L.z = nz;
      L.rx = e[0]; L.ry = e[1]; L.rz = e[2]; L.fx = -e[8]; L.fy = -e[9]; L.fz = -e[10];
      // (16/12) chi ascolta nello spazio 3D: sta all'origine, guarda avanti con la testa dritta (su = asse y della camera)
      const l = ctx.listener;
      if (l.forwardX) {
        l.forwardX.value = L.fx; l.forwardY.value = L.fy; l.forwardZ.value = L.fz; l.upX.value = e[4]; l.upY.value = e[5]; l.upZ.value = e[6];
      } else l.setOrientation?.(L.fx, L.fy, L.fz, e[4], e[5], e[6]);
    }
    L.cabina = visuale === 'cabina';
    const adesso = ctx.currentTime;
    // il tettuccio
    porta(gruppi.tettoFiltro.frequency, L.cabina ? 3200 : 20000, 0.1);
    porta(gruppi.tettoG.gain, (L.cabina ? 0.75 : 1) * (adesso < radioFino ? 0.55 : 1), 0.1);   // la radio parla: il mondo di fuori scende, la voce non è coperta

    // (16/12) caduta libera del pilota lanciato: un fruscio di vento che continua finché non si apre il paracadute
    const sz = partita.salto;
    if (sz && !sz.aperto && !sz.fine && adesso > ventoSalto) {
      ventoSalto = adesso + 0.35;
      peso.schiocco(adesso + LATENZA, { f: 500 + Math.random() * 400, q: 0.5, dur: 0.7, g: 0.14, pan: (Math.random() - 0.5) * 0.3 });
    }

    // il proprio motore
    const tipo = MOTORE[partita.aereo] || 'merlin';
    const P = PROFILO[partita.aereo] || PROFILO_BASE;
    const s = lim(spinta, 0, 1.2);
    const giu = partita.dir ? lim(-partita.dir[1], 0, 1) : 0;
    // (16/12, regole 32) i giri vengono dalla MANETTA, non più dalla velocità: a terra il minimo (e col turbo tutto gas per il
    // decollo), in volo la crociera, col turbo tutto gas, col freno la manetta tirata; in salita il motore tira di più, in
    // picchiata l'elica lo trascina. I giri seguono la manetta con la loro inerzia (salgono in ~1 s, scendono in ~1,5 s), e a
    // gas tolto di colpo dagli scarichi escono gli scoppiettii
    const turbo = (tasti & TASTO.TURBO) !== 0, frena = (tasti & TASTO.FRENO) !== 0, aTerra = !!partita.rulla;
    const salita = partita.dir ? lim(partita.dir[1], 0, 1) : 0;
    const voluta = aTerra ? (turbo ? 1 : 0.05) : (turbo ? 1 : frena ? 0.3 : 0.62) + 0.12 * salita;
    giriMotore += (voluta - giriMotore) * Math.min(1, dt * (voluta > giriMotore ? 1.5 : 0.8));
    // (16/12) l'avviamento a cartuccia: quando il motore si accende a terra (pista o ponte) parte la sequenza (audio/avviamento.js):
    // scoppio, elica a strappi, primi scoppi irregolari; poi il minimo balbetta ancora un poco
    if (acceso && !accesoPrec && aTerra && avvia && !muto) {
      const g = MOTORE_AEREO[partita.aereo] === 'merlin' || MOTORE_AEREO[partita.aereo] === 'allison' ? 85 : 60;
      avvio = avvia.parti(ctx.currentTime + LATENZA, { grave: g }); avvioFino = adesso + DURATA_AVVIO;
    }
    accesoPrec = acceso;
    const inAvvio = acceso && avvio && adesso < avvioFino;
    const gAvvio = inAvvio ? avvio.giri(ctx.currentTime + LATENZA) : 1;
    // al minimo a terra il motore «cammina»: i giri ondeggiano piano e irregolari
    const balbetta = aTerra && !turbo ? 0.03 * Math.sin(adesso * 2.3) + 0.025 * Math.sin(adesso * 7.1 + 1) + (inAvvio ? 0.05 * Math.sin(adesso * 23) : 0) : 0;
    if (acceso && ultimaVoluta >= 0.9 && voluta < 0.5 && giriMotore > 0.6) scoppiettio = adesso + 1.4;
    ultimaVoluta = voluta;
    if (acceso && adesso < scoppiettio && Math.random() < dt * 7) {
      const tt = adesso + LATENZA + Math.random() * 0.03, pn = (Math.random() - 0.5) * 0.5;
      peso.tonfo(tt, { f0: 150 + Math.random() * 60, f1: 60, dur: 0.05, g: 0.16 + Math.random() * 0.1, pan: pn, armonica: 0.2 });
      peso.schiocco(tt, { f: 900 + Math.random() * 900, q: 1.2, dur: 0.025, g: 0.07, pan: pn });
    }
    const giri = lim((giriMotore + giu * 0.25 * s) * gAvvio + balbetta, 0, 1.25);
    // (16/12) motore malconcio: sotto il 40% di salute gira «ruvido» (il volume traballa un po'), e a ogni tosse il volume crolla un
    // attimo e i giri calano (vedi tosse())
    const ruvido = acceso && partita.salute < 40 ? 1 - (40 - partita.salute) / 40 * 0.3 * Math.random() : 1;
    const buco = adesso < tosseFino ? 0.3 : 1;
    const forte = acceso ? (inAvvio ? 0.12 + 0.88 * gAvvio : 1) * G.motore * (0.72 + 0.45 * giri) * (L.cabina ? 1.1 : 1) * ruvido * buco : 0;
    const chiaro = (L.cabina ? 2400 + 2200 * giri : 4200 + 7500 * giri) * P.chiaro;
    // (16/12) la firma del motore: scoppio dei cilindri, grumo dei radiali, pale, sibilo del V12 (audio/motori-firma.js), sopra i campioni
    { const chiave = MOTORE_AEREO[partita.aereo] || 'merlin';
      if (!firmaIo || firmaIo.tipo !== chiave) { firmaIo?.fine(); firmaIo = creaFirma(ctx, mix, chiave); }
      firmaIo.imposta(giri, acceso ? forte * 0.2 : 0); }
    const Mo = anelli;
    // il galoppo del minimo: un'onda lenta sul volume, forte da fermi, sparita già a mezzo gas
    const galoppo = acceso ? forte * 0.32 * P.galoppo * Math.pow(lim(1 - giri * 2, 0, 1), 1.5) : 0;
    for (const k of ['merlinBasso', 'radiale', 'subM', 'subR']) porta(Mo[k].galoppo.o.frequency, 5.5 + 10 * giri, 0.2);
    porta(Mo.merlinBasso.galoppo.g.gain, tipo === 'merlin' ? galoppo : 0, 0.15); porta(Mo.subM.galoppo.g.gain, tipo === 'merlin' ? galoppo * 0.5 : 0, 0.15);
    porta(Mo.radiale.galoppo.g.gain, tipo !== 'merlin' ? galoppo : 0, 0.15); porta(Mo.subR.galoppo.g.gain, tipo !== 'merlin' ? galoppo * 0.5 : 0, 0.15);
    if (tipo === 'merlin') {
      // la fondamentale da 66 Hz (il minimo, cupo) a 184 Hz (tutto gas): l'anello basso registrato a ~118, l'alto a ~168
      const f = 66 + 118 * giri;
      const m = lim((f - 118) / 50, 0, 1);
      porta(Mo.merlinBasso.src.playbackRate, lim(f / 118 * P.tono, 0.5, 1.7), 0.12);
      porta(Mo.merlinAlto.src.playbackRate, lim(f / 168 * P.tono, 0.4, 1.3), 0.12);
      porta(Mo.merlinBasso.g.gain, forte * Math.cos(m * Math.PI / 2), 0.1);
      porta(Mo.merlinAlto.g.gain, forte * Math.sin(m * Math.PI / 2) * 1.05, 0.1);
      porta(Mo.radiale.g.gain, 0, 0.1);
      porta(Mo.subM.src.playbackRate, lim(f / 236 * P.tono, 0.25, 0.85), 0.12); porta(Mo.subM.g.gain, forte * 0.55 * P.sub, 0.1);
      porta(Mo.subR.g.gain, 0, 0.1);
    } else {
      porta(Mo.radiale.src.playbackRate, (0.6 + 0.68 * giri) * P.tono, 0.12);
      porta(Mo.radiale.g.gain, forte * 1.05, 0.1);
      porta(Mo.merlinBasso.g.gain, 0, 0.1); porta(Mo.merlinAlto.g.gain, 0, 0.1);
      porta(Mo.subR.src.playbackRate, (0.6 + 0.68 * giri) * 0.5 * P.tono, 0.12); porta(Mo.subR.g.gain, forte * 0.6 * P.sub, 0.1);
      porta(Mo.subM.g.gain, 0, 0.1);
    }
    for (const k of ['merlinBasso', 'merlinAlto', 'radiale', 'gemello']) porta(Mo[k].lp.frequency, chiaro, 0.15);
    // il bimotore: un secondo Merlin-ino un filo più alto (3,5%), il battimento si sente più forte dal di fuori
    porta(Mo.gemello.src.playbackRate, lim((66 + 118 * giri) / 118 * P.tono * 1.035, 0.5, 1.8), 0.12);
    porta(Mo.gemello.g.gain, P.gemello && tipo === 'merlin' ? forte * Math.cos(lim((66 + 118 * giri - 118) / 50, 0, 1) * Math.PI / 2) * 0.8 * (L.cabina ? 0.8 : 1) : 0, 0.1);
    // il turbocompressore del P-47: un sibilo che sale coi giri, più udibile da fuori
    porta(Mo.turbina.g.gain, P.turbina && acceso ? 0.02 * (0.3 + giri) * (L.cabina ? 0.6 : 1) : 0, 0.15);
    Mo.turbina.o.frequency.setTargetAtTime(900 + 1500 * giri, ctx.currentTime, 0.2);
    porta(Mo.abitacolo.g.gain, acceso && L.cabina ? G.abitacolo * 0.75 * (0.7 + 0.5 * s) : 0, 0.15);
    porta(Mo.abitacolo.src.playbackRate, 0.9 + 0.25 * giri, 0.15);
    // il rombo di cabina registrato (Pixabay) sotto l'abitacolo, col tono che segue i giri
    amb.cabina = acceso && L.cabina ? G.cabina * (0.7 + 0.5 * s) : 0;
    porta(Mo.cabina.g.gain, amb.cabina, 0.15);
    porta(Mo.cabina.src.playbackRate, 0.9 + 0.25 * giri, 0.15);
    // il vento: cresce col quadrato della velocità, in picchiata di più
    const aria = acceso ? lim(s * s * 0.8 + giu * s * 0.6, 0, 1.3) : 0;
    const fondo = aTerra ? 0.03 + 0.09 * lim(partita.vel / 40, 0, 1) : 0.12;   // a terra, piano, l'aria quasi non si sente
    // (16/12) le raffiche: con pioggia e temporale il vento sale e scende a ondate irregolari (somma di tre sinusoidi lente) e cambia tono
    const forzaVento = tempo.temp * 0.8 + tempo.pioggia * 0.3;
    const ond = 0.5 * Math.sin(adesso * 0.55) + 0.3 * Math.sin(adesso * 1.37 + 1.3) + 0.2 * Math.sin(adesso * 2.9 + 4.1);
    const raff = 1 + forzaVento * Math.max(0, ond + 0.25) * 1.6;
    porta(Mo.vento.g.gain, G.vento * (fondo + aria) * raff * (L.cabina ? 0.7 : 1) * (acceso ? 1 : 0), 0.2);
    // (17/12) la turbolenza e la stanza di cabina (audio/aria.js): rumore, mai toni
    ariaFx?.buffet({ vel: partita.vel, giu, g: gCarico, salute: partita.salute ?? 100, cabina: L.cabina, acceso: acceso && !aTerra });
    ariaFx?.stanza(L.cabina && acceso);
    // le gomme sulla pista (anche con le ruote che toccano appena: hR sotto 2 cm)
    if (acceso) terra.aggiorna(aTerra && (partita.hR ?? 0) <= 0.02, partita.vel, frena, dt, sulPonte(partita)); else terra.zitto();
    porta(Mo.vento.src.playbackRate, (0.8 + 0.45 * aria) * (1 + 0.08 * forzaVento * ond), 0.2);
    // (16/12) il vento cambia con la vista: col tettuccio chiuso (cabina) cupo e senza fischio, fuori aperto e sibilante
    porta(Mo.vento.lp.frequency, L.cabina ? 900 + 2200 * aria : 1500 + 7000 * aria, 0.2);
    // (16/12, regole 40) i fori nella lamiera: più la salute cala, più fori (la grafica li toglie solo a salute ≥ 96); il vento ci fischia dentro
    const fori = acceso ? lim((100 - (partita.salute ?? 100)) / 12, 0, 6) : 0;
    porta(anelli.fori.g.gain, fori > 0.4 ? 0.2 * (fori / 6) * lim(s * s * 1.2, 0.1, 1.3) * (L.cabina ? 1.25 : 0.8) : 0, 0.3);
    porta(anelli.fori.src.playbackRate, 1.5 + 0.5 * s, 0.3);
    // il fischio della picchiata: parte quando si scende forte e veloci, sfuma quando si riprende
    if (acceso && giu > 0.45 && s > 0.75 && !picchiata && adesso - ultimaPicchiata > 10) {
      const [b, da, du] = pezzoTrailer('picchiata');
      picchiata = suona(b, da, du, { g: G.picchiata, gruppo: 'passaggi', uscita: mix, attacco: 1.2 });
      ultimaPicchiata = adesso;
    }
    if (picchiata && (giu < 0.2 || !acceso || adesso > picchiata.fine)) {
      try { picchiata.g.gain.cancelScheduledValues(adesso); picchiata.g.gain.setTargetAtTime(0, adesso, 0.25); picchiata.src.stop(adesso + 1.2); } catch { /* finita */ }
      picchiata = null;
    }
    raffica();

    // gli altri aerei: i motori dei più vicini (Doppler, distanza, lato) e i passaggi ravvicinati
    altriAerei(partita, acceso);
    luoghi(partita, acceso);
    soccorso();
    strutturaESirena(partita, acceso, dt);

    // la musica che segue l'azione: calma 0,3; nemici in vista 0,6; combattimento 1
    let minimo = Infinity;
    for (const z of partita.zeri || []) if (z.vivo) minimo = Math.min(minimo, (z.x - partita.pos[0]) ** 2 + (z.z - partita.pos[2]) ** 2);
    for (const a of partita.stormo || []) if (a.vivo && a.squadra !== 1) minimo = Math.min(minimo, (a.x - partita.pos[0]) ** 2 + (a.z - partita.pos[2]) ** 2);
    minimo = Math.sqrt(minimo);
    let voglia = minimo < 2500 ? 0.6 : 0.3;
    if (minimo < 900 || adesso - ultimaAzione < 5 || adesso - ultimoVicino < 4) voglia = 1;
    if (!acceso) voglia = Math.min(voglia, 0.5);
    intensita += (voglia - intensita) * Math.min(1, dt / (voglia > intensita ? 1.2 : 5));
    // gli strati: l'asso o il boss vivo (e a meno di 4 km) fanno entrare il loro strato sopra il brano; quando cadono, esce
    let strato = null;
    for (const z of partita.zeri || []) if (z.vivo && z.asso) strato = 'asso';
    for (const z of partita.zeri || []) if (z.vivo && z.boss) strato = 'boss';
    for (const a of partita.stormo || []) if (a.vivo && a.boss) strato = 'boss';
    for (const n of partita.navi || []) if (n.vivo && n.boss) strato = 'boss';   // (regole 90) la corazzata del boss
    suoni.stratoMusica?.(partita.finitoAl >= 0 ? null : strato);
    suoni.intensita?.(intensita);
    ambienti(partita, acceso);
  }

  // i rumori di fondo del mondo: la jeep o il camion in marcia più vicino (entro 800 m: in arena si vola alto), le sparatorie lontane (crescono
  // con l'intensità dell'azione) e un aereo piccolo lontano (il più vicino oltre il raggio dei motori vicini)
  let jeepChi = null;
  function ambienti(partita, acceso) {
    let mz = null, dm = Infinity;
    for (const m of partita.mezzi || []) {
      if (!m.vivo || m.fermo || !(m.vel > 0.5)) continue;
      const d = Math.hypot(m.x - L.x, (m.y ?? 0) - L.y, m.z - L.z);
      if (d < dm) { dm = d; mz = m; }
    }
    const J = anelli.jeep;
    if (!mz || dm > 800) { amb.jeep = 0; porta(J.g.gain, 0, 0.3); jeepChi = null; } else {
      const ux = (mz.x - L.x) / (dm || 1), uy = ((mz.y ?? 0) - L.y) / (dm || 1), uz = (mz.z - L.z) / (dm || 1);
      const vs = ((mz.fx || 0) * ux + (mz.fz || 0) * uz) * mz.vel, vl = L.vx * ux + L.vy * uy + L.vz * uz;
      const doppler = lim((SUONO + vl) / (SUONO + vs), 0.85, 1.2);
      const cambio = jeepChi !== mz; jeepChi = mz;
      amb.jeep = G.jeep * att(dm, 220) * lim((800 - dm) / 200, 0, 1) * lim(0.55 + mz.vel / 18, 0.6, 1.2);
      porta(J.g.gain, amb.jeep, cambio ? 0.3 : 0.1);
      porta(J.src.playbackRate, (mz.tipo === 1 ? 1 : 0.72) * doppler, cambio ? 0.25 : 0.08);
      porta(J.lp.frequency, filtroAria(dm), 0.1);
      if (J.pn) porta(J.pn.pan, (ux * L.rx + uy * L.ry + uz * L.rz) * 0.85, 0.08);
    }
    // le sparatorie lontane: sempre un filo (è una battaglia), più forti quando l'azione sale; il centro vaga piano
    const x = lim((intensita - 0.3) / 0.7, 0, 1), F = anelli.fuoco;
    amb.fuoco = muto ? 0 : G.fuoco * (0.3 + 0.7 * x) * (partita.rulla ? 0.45 : 1);   // (16/12) sulla pista di casa la battaglia è più lontana: si sentono gomme e motore
    porta(F.g.gain, amb.fuoco, 0.8);
    porta(F.lp.frequency, L.cabina ? 1300 : 2200, 0.3);
    if (F.pn) porta(F.pn.pan, 0.45 * Math.sin(ctx.currentTime * 0.07), 0.5);
    // l'aereo piccolo lontano: il più vicino di quelli oltre il raggio dei motori vicini (1400 m) e sotto i 5 km
    let ma = null, da = Infinity;
    const cerca = a => {
      if (!a.vivo || a.y < -5 || a.ruolo === 1) return;
      const d = Math.hypot(a.x - L.x, a.y - L.y, a.z - L.z);
      if (d > 1400 && d < 5000 && d < da) { da = d; ma = a; }
    };
    for (const z of partita.zeri || []) cerca(z);
    for (const a of partita.stormo || []) cerca(a);
    const E = anelli.elica;
    if (!ma) { amb.elica = 0; porta(E.g.gain, 0, 0.6); } else {
      const ux = (ma.x - L.x) / da, uy = (ma.y - L.y) / da, uz = (ma.z - L.z) / da;
      amb.elica = G.elica * att(da, 2200) * (acceso ? 1 : 0.6) * lim((da - 1400) / 600, 0, 1);   // sale piano da 1400 m: nessun salto con il motore vicino
      porta(E.g.gain, amb.elica, 0.6);
      porta(E.lp.frequency, filtroAria(da), 0.2);
      if (E.pn) porta(E.pn.pan, (ux * L.rx + uy * L.ry + uz * L.rz) * 0.85, 0.2);
    }
  }

  // (16/12) l'acustica dei luoghi: la portaerei romba vicino alla nave (di più sopra il ponte), la risacca si sente vicino alla barriera
  // e a bassa quota, e dentro la cabina arrivano più cupe
  // (16/12) il Catalina (fonte.tipo 'catalina': x, y, z, v la velocità, giri 0..1) e la jeep ('jeep') che vengono a prendere il pilota: sono
  // solo grafica, il main passa la loro posizione con fonteSoccorso(); due motori radiali un po' scordati fra loro, più acuti da vicino
  let fonte = null;
  function soccorso() {
    const C = [anelli.catalinaA, anelli.catalinaB], J = anelli.jeepS;
    const f = !muto && fonte && fonte.attivo ? fonte : null;
    const dx = f ? f.x - L.x : 0, dy = f ? f.y - L.y : 0, dz = f ? f.z - L.z : 0, d = Math.sqrt(dx * dx + dy * dy + dz * dz) || 1;
    const t = ctx.currentTime, cat = f && f.tipo === 'catalina', jp = f && f.tipo === 'jeep';
    const vs = f ? (f.vx * dx + f.vy * dy + f.vz * dz) / d : 0, vl = (L.vx * dx + L.vy * dy + L.vz * dz) / d;
    const doppler = lim((SUONO + vl) / (SUONO + vs), 0.85, 1.2);
    for (let i = 0; i < 2; i++) {
      const A = C[i];
      porta(A.g.gain, cat ? 0.3 * att(d, 420) * lim((2400 - d) / 600, 0, 1) * (0.55 + 0.45 * f.giri) : 0, 0.2);
      porta(A.src.playbackRate, (0.62 + 0.5 * (f ? f.giri : 0) + i * 0.025) * doppler, 0.15);
      porta(A.lp.frequency, L.cabina ? 900 : filtroAria(d), 0.15);
      if (cat) orienta(A, dx / d, dy / d, dz / d, d, L, t);
    }
    porta(J.g.gain, jp ? 0.5 * att(d, 160) * lim((800 - d) / 200, 0, 1) * lim(0.5 + f.v / 14, 0.5, 1.1) : 0, 0.2);
    porta(J.src.playbackRate, 0.8 * doppler, 0.15);
    porta(J.lp.frequency, filtroAria(d), 0.15);
    if (jp) orienta(J, dx / d, dy / d, dz / d, d, L, t);
  }
  function luoghi(partita, acceso) {
    const N = anelli.nave, M = anelli.mare;
    const dx = PORTAEREI.x - L.x, dy = PORTAEREI.quota - L.y, dz = PORTAEREI.z - L.z, d = Math.sqrt(dx * dx + dy * dy + dz * dz) || 1;
    const sulPonte = lim((140 - d) / 90, 0, 1);
    const gn = acceso ? 0.2 * att(d, 380) * (1 + 0.5 * sulPonte) * (d < 3200 ? 1 : 0) : 0;
    porta(N.g.gain, gn, 0.25);
    porta(N.lp.frequency, (L.cabina ? 110 : 170) + 160 * sulPonte, 0.2);
    porta(N.src.playbackRate, 0.62, 0.3);
    orienta(N, dx / d, dy / d, dz / d, d, L, ctx.currentTime);
    ambientiTeatro(partita, acceso);
    const A = partita.terreno?.atollo;
    if (!A) { porta(M.g.gain, 0, 0.3); return; }
    const ex = L.x - A.cx, ez = L.z - A.cz, er = Math.hypot(ex, ez) || 1;
    const px = A.cx + ex / er * A.r, pz = A.cz + ez / er * A.r;     // il punto della cresta più vicino
    const mx = px - L.x, my = -L.y, mz = pz - L.z, dm = Math.sqrt(mx * mx + my * my + mz * mz) || 1;
    const basso = lim(1 - (L.y - 20) / 380, 0.08, 1);              // da alto la risacca quasi sparisce
    const gm = acceso || partita.rulla ? 0.45 * att(dm, 260) * basso * (Math.abs(er - A.r) < 1500 ? 1 : 0) : 0;
    porta(M.g.gain, gm, 0.3);
    porta(M.lp.frequency, L.cabina ? 900 : 1900 * (0.6 + 0.4 * basso), 0.3);
    orienta(M, mx / dm, my / dm, mz / dm, dm, L, ctx.currentTime);
  }
  // (16/12) gli ambienti dei teatri: quanto è vicina la terra (isole, in 2D: il riquadro dell'isola) o la cresta della barriera, e a che quota;
  // gabbiani fino a 500 m, uccelli fino a 350 m, insetti fino a 180 m, vento da 500 m a 2500 m. Ogni 0,2 s basta
  function ambientiTeatro(partita, acceso) {
    if (!teatri) return;
    const t = ctx.currentTime; if (t - ambienteAl < 0.2) return; ambienteAl = t;
    if (muto || !(acceso || partita.rulla)) { teatri.zitto(); return; }
    const T = partita.terreno, y = L.y;
    let dTerra = Infinity, dGiungla = Infinity;
    for (const i of T?.isole || []) {
      const b = i.box; if (!b) continue;
      const d = Math.hypot(Math.max(b.x0 - L.x, 0, L.x - b.x1), Math.max(b.z0 - L.z, 0, L.z - b.z1));
      if (d < dTerra) dTerra = d;
      if ((i.giungla || (T.teatro === 1 && i.nemica)) && d < dGiungla) dGiungla = d;
    }
    const A = T?.atollo, dCresta = A && !A.assente ? Math.abs(Math.hypot(L.x - A.cx, L.z - A.cz) - A.r) : Infinity;
    const prox = (d, r) => { const x = lim(1 - d / r, 0, 1); return x * x * (3 - 2 * x); };
    const sotto = (alt, k) => lim(1 - (y - k) / alt, 0, 1);
    let notte = false;
    if (partita.progCielo) { const ora = cieloDi(partita.progCielo, partita.passo / 60).ora; notte = ora < 5.5 || ora > 19.5; }
    const giungla = prox(dGiungla, 800);
    teatri.aggiorna({
      gabbiani: Math.max(prox(dTerra, 1300), prox(dCresta, 1000)) * sotto(460, 40),
      uccelli: Math.max(giungla, 0.35 * prox(dTerra, 900)) * sotto(310, 40),
      insetti: Math.max(giungla, 0.2 * prox(dTerra, 500)) * sotto(160, 20),
      giungla: giungla > 0.05, notte, vento: lim((y - 500) / 2000, 0, 1), cabina: L.cabina, tempesta: tempo.pioggia,
    });
  }
  // (16/12) da che parte vengono i colpi: il nemico armato più vicino (entro 2,5 km); pan sul lato, dietro 0..1
  function direzioneOstile(partita) {
    let best = null, db = 2500;
    const prova = a => { if (!a.vivo) return; const d = Math.hypot(a.x - L.x, a.y - L.y, a.z - L.z); if (d < db) { db = d; best = a; } };
    for (const z of partita.zeri || []) prova(z);
    for (const a of partita.stormo || []) if (a.squadra !== 1) prova(a);
    if (!best) return { pan: (Math.random() - 0.5) * 0.8, dietro: 0.3 };
    const ux = (best.x - L.x) / db, uy = (best.y - L.y) / db, uz = (best.z - L.z) / db;
    return { pan: lim((ux * L.rx + uy * L.ry + uz * L.rz) * 1.1, -1, 1), dietro: lim(-(ux * L.fx + uy * L.fy + uz * L.fz), 0, 1) };
  }
  // (16/12) la struttura che si lamenta ad alti g (carico = accelerazione propria / 9,8, dalla velocità del giocatore) e la sirena dei tuffatori nemici
  const SIRENA_MODELLI = new Set(['d3a', 'sbd']);
  function strutturaESirena(partita, acceso, dt) {
    if (!impatti) return;
    const dir = partita.dir || [0, 0, -1], v = partita.vel || 0, vx = dir[0] * v, vy = dir[1] * v, vz = dir[2] * v;
    if (vPrec && dt > 0 && dt < 0.2 && acceso && !partita.rulla) {
      const g = Math.hypot((vx - vPrec[0]) / dt, (vy - vPrec[1]) / dt + 9.8, (vz - vPrec[2]) / dt) / 9.8;
      gCarico += (lim(g, 0, 12) - gCarico) * Math.min(1, dt / 0.15);
    } else gCarico += (1 - gCarico) * Math.min(1, dt / 0.3);
    vPrec = [vx, vy, vz];
    impatti.scricchiolio(gCarico, L.cabina, dt);
    let tf = null, dt2 = 3500;
    for (const a of partita.stormo || []) {
      if (!a.vivo || a.squadra === 1 || !a.picchia || (a.fy ?? 0) > -0.25) continue;
      // (17/12) la sirena è dei bombardieri in picchiata (D3A, SBD), non dei caccia: a ogni inizio volo gli Zero che scendono dal sole
      // accendevano un tono fisso a 690 Hz che si sentiva come un fischio di Larsen su tutto il volo
      if (!SIRENA_MODELLI.has(MODELLI_BATTAGLIA[a.m])) continue;
      const d = Math.hypot(a.x - L.x, a.y - L.y, a.z - L.z); if (d < dt2) { dt2 = d; tf = a; }
    }
    if (!tf) { impatti.sirena({ attiva: false }); return; }
    const ux = (tf.x - L.x) / dt2, uy = (tf.y - L.y) / dt2, uz = (tf.z - L.z) / dt2, vs = (tf.fx * ux + tf.fy * uy + tf.fz * uz) * tf.vel, vl = L.vx * ux + L.vy * uy + L.vz * uz;
    impatti.sirena({ attiva: true, vel: tf.vel, dop: lim((SUONO + vl) / (SUONO + vs), 0.85, 1.25), pan: lim((ux * L.rx + uy * L.ry + uz * L.rz) * 0.9, -1, 1), volume: att(dt2, 900) * lim((3500 - dt2) / 800, 0, 1), aria: filtroAria(dt2) });
  }
  const _u = [0, 0, 0];
  function altriAerei(partita, acceso) {
    const p = partita.pos, d0 = partita.dir || [0, 0, -1], vp = partita.vel || 0;
    const vpx = d0[0] * vp, vpy = d0[1] * vp, vpz = d0[2] * vp;
    const adesso = ctx.currentTime;
    // i candidati: [aereo, tipo, squadra]
    const migliori = nemiciAnelli.map(() => ({ a: null, d: Infinity }));
    const prova = (a, tipo, sq) => {
      if (!a.vivo || a.y < -5) return;
      const dx = a.x - L.x, dy = a.y - L.y, dz = a.z - L.z, d = Math.sqrt(dx * dx + dy * dy + dz * dz);
      // i motori dei più vicini
      nemiciAnelli.forEach((slot, i) => {
        if (slot.tipo !== tipoMotore(a, tipo) || (slot.squadra !== '*' && slot.squadra !== sq)) return;
        // il secondo slot giapponese prende il secondo più vicino
        if (d < migliori[i].d && !migliori.some((m, j) => j < i && m.a === a)) migliori[i] = { a, d };
      });
      // un passaggio ravvicinato: fra 0,5 e 1,6 s passerà a meno di 45 m dal giocatore
      if (!acceso || adesso - ultimoPassaggio < 2.2) return;
      const rx = a.x - p[0], ry = a.y - p[1], rz = a.z - p[2];
      if (rx * rx + ry * ry + rz * rz > 450 * 450) return;
      const v = a.vel || 0, wx = (a.fx || 0) * v - vpx, wy = (a.fy || 0) * v - vpy, wz = (a.fz || 0) * v - vpz;
      const w2 = wx * wx + wy * wy + wz * wz;
      if (w2 < 50 * 50) return;
      const tca = -(rx * wx + ry * wy + rz * wz) / w2;
      if (tca < 0.5 || tca > 1.6) return;
      const mx = rx + wx * tca, my = ry + wy * tca, mz = rz + wz * tca, miss = Math.sqrt(mx * mx + my * my + mz * mz);
      if (miss > 45) return;
      const chi = a.id ?? a;
      if ((passaggiFatti.get(chi) ?? -10) > adesso - 6) return;
      passaggiFatti.set(chi, adesso); ultimoPassaggio = adesso;
      const nome = tipo === 'bombardiere' ? (Math.random() < 0.5 ? 'sopra1' : 'sopra2') : 'radente';
      const [b, da, du, c] = pezzoBanca('passaggi', nome);
      // da che lato arriva e da che lato se ne va (rispetto alla camera)
      const l0 = rx * L.rx + ry * L.ry + rz * L.rz, l1 = mx * L.rx + my * L.ry + mz * L.rz + (wx * L.rx + wy * L.ry + wz * L.rz) * 0.6;
      const pan0 = lim(l0 / 60, -0.9, 0.9), pan1 = lim(l1 / 40, -0.9, 0.9);
      suona(b, da, du, { quando: adesso + tca, colpo: c, g: G.passaggio * (1 - miss / 70) * (tipo === 'bombardiere' ? 1.1 : 1), rate: sq === 'G' ? 1.08 : 1, pan: pan0, panA: [pan1, c + 1.5], dir: dirUnit(rx, ry, rz), dirA: [...dirUnit(mx + wx * 0.6, my + wy * 0.6, mz + wz * 0.6), c + 1.5], gruppo: 'passaggi', filtro: L.cabina ? 4500 : 0 });
      if (sq === 'G') ultimaAzione = adesso;   // uno Zero che sfiora è combattimento; i propri B-17 che passano no
    };
    for (const z of partita.zeri || []) prova(z, 'caccia', 'G');
    for (const a of partita.stormo || []) prova(a, a.ruolo === 1 ? 'bombardiere' : 'caccia', a.squadra === 1 ? 'U' : 'G');
    // i motori: volume con la distanza, Doppler dalle velocità vere (aereo e camera)
    nemiciAnelli.forEach((slot, i) => {
      const { a, d } = migliori[i];
      const A = slot.a;
      const MN = MOTORE_NEMICO[slot.tipo];
      const lontano = MN.lontano;
      if (!a || d > lontano) { porta(A.g.gain, 0, 0.3); slot.chi = null; for (const k in slot.firme || {}) slot.firme[k].imposta(0.8, 0); return; }
      const ux = (a.x - L.x) / (d || 1), uy = (a.y - L.y) / (d || 1), uz = (a.z - L.z) / (d || 1);
      _u[0] = ux; _u[1] = uy; _u[2] = uz;
      const v = a.vel || 0;
      const vs = (a.fx || 0) * v * ux + (a.fy || 0) * v * uy + (a.fz || 0) * v * uz;
      const vl = L.vx * ux + L.vy * uy + L.vz * uz;
      const doppler = lim((SUONO + vl) / (SUONO + vs), 0.7, 1.45);
      const ref = MN.ref;
      const g = G[MN.g] * att(d, ref) * (acceso ? 1 : 0.6);
      const cambio = slot.chi !== (a.id ?? a);
      slot.chi = a.id ?? a;
      porta(A.g.gain, g, cambio ? 0.25 : 0.06);
      porta(A.src.playbackRate, slot.tono * doppler, cambio ? 0.2 : 0.05);
      { // la firma del motore di chi sta passando (modello → motore e quanti): una voce per tipo, solo quella giusta suona
        const [tm, nm] = MOTORE_MODELLO[modelloDi(a)] || (slot.tipo === 'bombardiere' ? ['r1820', 4] : slot.tipo === 'bimotore' ? ['kinsei', 2] : slot.squadra === 'U' ? ['merlin', 1] : ['sakae', 1]);
        const kf = `${tm}${nm}`; slot.firme = slot.firme || {};
        if (!slot.firme[kf]) slot.firme[kf] = creaFirma(ctx, A.lp, tm, nm);
        for (const k in slot.firme) slot.firme[k].imposta(k === kf ? 0.8 + Math.min(0.3, (v - 60) / 200) : 0.8, k === kf ? 0.2 : 0, doppler);
      }
      porta(A.lp.frequency, filtroAria(d), 0.1);
      orienta(A, ux, uy, uz, d, L, ctx.currentTime);
    });
  }

  // il proprio motore si spegne (pausa, menu, fine): tutto a zero piano
  function zitto() {
    if (!montato || muto) return;
    muto = true;
    for (const k of Object.keys(anelli)) { porta(anelli[k].g.gain, 0, 0.08); if (anelli[k].galoppo) porta(anelli[k].galoppo.g.gain, 0, 0.08); }
    terra?.zitto();
    for (const k in amb) amb[k] = 0;
    // il decollo già programmato non continua in pausa o nel menu
    for (const v of voci.ambiente) { try { v.g.gain.cancelScheduledValues(ctx.currentTime); v.g.gain.setTargetAtTime(0, ctx.currentTime, 0.05); v.src.stop(ctx.currentTime + 0.3); } catch { /* già finita */ } }
    voci.ambiente.length = 0;
    for (const s of nemiciAnelli) { porta(s.a.g.gain, 0, 0.08); for (const k in s.firme || {}) s.firme[k].imposta(0.8, 0); }
    firmaIo?.imposta(0.5, 0);
    if (picchiata) { try { picchiata.src.stop(ctx.currentTime + 0.3); } catch { /* finita */ } picchiata = null; }
    impatti?.zitto(); vPrec = null;
    colpiRaffica = 0; ultimoSparo = -1;
  }

  // (16/12) una tosse del motore colpito (da main.js, quando lo decide grafica/danni-aereo.js): il volume cade per 0,4 s, i giri
  // calano di colpo e dagli scarichi escono gli scoppiettii
  // (16/12) il lancio ('salto': il colpo dell'uscita e il vento) e l'apertura della calotta ('apre': lo strappo e il tonfo d'aria)
  function paracaduteSuono(fase) {
    if (!ctx || !montato) return;
    const t = ctx.currentTime + LATENZA;
    if (fase === 'salto') { peso.tonfo(t, { f0: 120, f1: 40, dur: 0.3, g: 0.3 }); peso.schiocco(t, { f: 450, q: 0.5, dur: 1.4, g: 0.22 }); }
    else { peso.schiocco(t, { f: 320, q: 0.6, dur: 0.5, g: 0.34 }); peso.tonfo(t + 0.03, { f0: 90, f1: 38, dur: 0.4, g: 0.4, armonica: 0.15 }); }
  }
  function tosse() {
    if (!ctx || !montato) return;
    const t = ctx.currentTime;
    tosseFino = t + 0.4; giriMotore = Math.max(0.25, giriMotore * 0.55); scoppiettio = t + 0.8;
    peso.tonfo(t + LATENZA, { f0: 110, f1: 45, dur: 0.12, g: 0.3, pan: 0, armonica: 0.3 });
    // (16/12) gli scoppi a vuoto dello scarico mentre i giri calano: tre colpi secchi e scuri, ravvicinati
    for (const dt of [0.06, 0.15, 0.27]) peso.schiocco(t + LATENZA + dt, { f: 260 + Math.random() * 240, q: 0.9, dur: 0.07, g: 0.26, pan: (Math.random() - 0.5) * 0.3 });
  }

  return {
    carica,
    pronto,
    // (16/12) la tempesta: cielo = { pioggia 0..1, temporale 0..1 } (scena.meteo()). Gocce sul tettuccio in cabina, sibilo della pioggia
    // da fuori; le raffiche di vento le fa aggiorna(). Da chiamare a ogni fotogramma in volo
    meteo(cielo) {
      if (!pronto() || !montato) return;
      tempo.pioggia = lim(cielo?.pioggia ?? 0, 0, 1.4); tempo.temp = lim(cielo?.temporale ?? 0, 0, 1);
      const p = tempo.pioggia > 0.02 ? tempo.pioggia : 0;
      porta(anelli.gocce.g.gain, muto ? 0 : (L.cabina ? 0.12 : 0.07) * p, 0.4);
      porta(anelli.gocce.src.playbackRate, 0.85 + 0.3 * p, 0.4);
      porta(anelli.sibilo.g.gain, muto ? 0 : 0.2 * p * p, 0.4);
      porta(anelli.carlinga.g.gain, muto ? 0 : (L.cabina ? 0.2 : 0.04) * p, 0.4);   // la pioggia sulla lamiera: un rullare grave, forte solo da dentro
    },
    // il tuono (forza 0..1, già in ritardo dal lampo: lo manda scena.tuono()): da vicino un colpo secco, poi un rombo che rotola; da lontano solo
    // il rombo. Dalla cabina arriva più cupo (il tettuccio)
    tuono(forza) {
      if (!pronto() || !montato) return false;
      const t = ctx.currentTime + LATENZA, f = lim(forza, 0.05, 1), o = gruppi.fuori;
      if (f > 0.55) cannoni.scoppio5(t, { uscita: o, g: 0.8 * f, lp: 4000, eco: 0.5 });   // la saetta vicina
      peso.tonfo(t + 0.03, { f0: 62, f1: 24, dur: 1.4 + 1.6 * f, g: 0.5 * f, eco: 0.3 });
      // il rombo che rotola: rumore scuro con tre ondate di volume a caso
      const s0 = ctx.createBufferSource(); s0.buffer = buf.vento; s0.loop = true; s0.playbackRate.value = 0.4;
      const lpf = ctx.createBiquadFilter(); lpf.type = 'lowpass'; lpf.frequency.setValueAtTime(260 + 500 * f, t); lpf.frequency.exponentialRampToValueAtTime(70, t + 4.5);
      const g = ctx.createGain(); const dur = 3 + 3 * f; g.gain.setValueAtTime(0.0001, t); g.gain.linearRampToValueAtTime(0.9 * f, t + 0.15);
      for (let k = 1; k <= 3; k++) { const tk = t + 0.4 + k * (dur / 4) * (0.7 + Math.random() * 0.6); g.gain.linearRampToValueAtTime(0.9 * f * (0.8 - k * 0.15) * (0.6 + 0.4 * Math.random()), tk); }
      g.gain.exponentialRampToValueAtTime(0.0005, t + dur);
      s0.connect(lpf); lpf.connect(g); g.connect(o); peso.mandaAllEco(g, 0.35);
      s0.start(t, Math.random() * 3); s0.stop(t + dur + 0.2);
      abbassa(0.3 * f, 1.5, t);
      return true;
    },
    // (16/12) il volume della radio (statica e clic), 0..1: Impostazioni → Audio
    volumeRadio(v) { livelloRadio = Math.max(0, Math.min(1, v)); },
    tosse, paracaduteSuono,
    // (16/12) dove sta il mezzo di soccorso { attivo, tipo, x, y, z, vx, vy, vz, v, giri } o null (scena.soccorso())
    fonteSoccorso(f) { fonte = f; },
    // tutti gli eventi di un fotogramma (partita.eventi) con il passo in cui è nato ognuno (passi[i]); torna quelli che
    // non ha suonato (li fa il sintetizzatore di suoni.js), tutti se i suoni registrati non ci sono ancora
    eventi(partita, passi) {
      if (!pronto()) return partita.eventi;
      if (!montato) monta();
      const n = { sparoNemico: 0, contraerea: 0 };
      // i colpi nemici si cercano dal fondo: l'ultimo evento è il colpo più nuovo, quindi si va al contrario
      const resto = [];
      for (let i = partita.eventi.length - 1; i >= 0; i--) {
        const e = partita.eventi[i];
        if (!evento(e, partita, passi[i] ?? partita.passo, n)) resto.push(e);
      }
      return resto.reverse();
    },
    // i lampi di un fotogramma (partita.lampi): suonano dove succedono
    lampi(partita) {
      if (!pronto()) return;
      if (!montato) monta();
      for (const l of partita.lampi) lampo(partita, l);
      // (17/12) i traccianti nemici che sfiorano la camera (entro 28 m): lo schiocco del proiettile che passa, una sola volta per proiettile
      if (spruzzi && partita.colpiNemici) {
        let fatti = 0;
        for (const c of partita.colpiNemici) {
          if (fatti >= 2 || sfiorato.has(c)) continue;
          const dx = c.x - L.x, dy = c.y - L.y, dz = c.z - L.z, d2 = dx * dx + dy * dy + dz * dz;
          if (d2 > 784) continue;                              // 28 m
          sfiorato.add(c);
          if (!raro('schiocco', 0.07)) continue;
          const d = Math.sqrt(d2) || 1, v = (c.vx * c.vx + c.vy * c.vy + c.vz * c.vz) ** 0.5 || 1;
          if ((dx * c.vx + dy * c.vy + dz * c.vz) / (d * v) > 0.3) continue;   // si allontana già (e si è già sentito): niente
          spruzzi.schiocco(ctx.currentTime + LATENZA, { uscita: gruppi.fuori, g: 6 * (1 - d / 40), pan: ((dx * L.rx + dy * L.ry + dz * L.rz) / d) * 0.9, lp: L.cabina ? 6500 : 0, eco: 0.03 });
          fatti++;
        }
      }
    },
    aggiorna,
    zitto,
    // la radio: una scarica di statica prima di ogni voce (radio.js). Nessun tono: lo squelch di prima fischiava
    radio({ nemico = false, urgente = false, durata = 2 } = {}) {
      if (!pronto()) return suoni.radio?.();
      if (!montato) monta();
      const [b, da, du] = pezzoBanca('radio', 'statica');
      parlaRadio(durata + 0.4, urgente ? 0.6 : 0.5);
      suona(b, da, du, { g: G.radio * livelloRadio, rate: 0.96 + Math.random() * 0.08, gruppo: 'radio', uscita: uscitaRadio || mix });
      filtroRadio(nemico, urgente, durata);
    },
    // (16/12) la voce della radio parla (voce-radio.js: speechSynthesis non passa dal WebAudio, quindi non si sente qui): per `secondi` il mondo,
    // i propri motori e armi e la musica fanno posto alla voce
    nodoRadio: () => uscitaRadio,   // per le prove (il livello della radio da sola)
    radioParla(secondi) { if (pronto() && montato) parlaRadio(secondi + 0.3, 0.45); },
    // un colpo delle .50, per sentire il volume quando si muove il cursore (Impostazioni → Audio)
    prova() {
      if (!pronto()) return suoni.sparo();
      if (!montato) monta();
      const [b, da, du] = pezzoBanca('armi', 'mg');
      suona(b, da, du, { g: G.sparo, gruppo: 'armi', uscita: mix });
    },
    // per le prove (strumenti/prova-audio.mjs): l'intensità della musica e le voci accese
    stato: () => ({ stato, intensita, ambiente: { ...amb }, voci: Object.fromEntries(Object.entries(voci).map(([k, v]) => [k, v.length])) }),
    traccia: si => (traccia = si ? [] : null),
  };
}
