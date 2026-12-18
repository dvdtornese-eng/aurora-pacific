// Aurora Squadron: Pacific 1942 — i filmati d'inizio operazione (16/12). Davide: «brevi filmati tra le operazioni».
// Prima della prima missione di ogni operazione (il tasto FLY MISSION del briefing o NEXT MISSION del debriefing) parte un
// filmato di 22-30 secondi, saltabile: la mappa animata con la rotta, il decollo, la formazione, il bersaglio. Le riprese
// sono quelle del trailer (apertura/regia.js: stessi modelli, stessa cinepresa); i copioni stanno in apertura/filmati-dati.js.
// Solo grafica: il filmato gira su una partita finta e non entra nel registro né nell'impronta. Qui l'interfaccia: la mappa
// SVG con la rotta che si disegna, la radio a macchina da scrivere, le bande del cinema e SKIP.

import { creaRegia } from './apertura/regia.js';
import { copioneOperazione, FILMATI, FINALE_GIAP, navettaA, CATAPULTA } from './apertura/filmati-dati.js';
import { PORTAEREI, naveInMondo } from './sim/mondo.js';
import { giapponese, veste } from './lato.js';
import { CAPITOLI } from './sim/missioni.js';

const ROMANI = ['', 'I', 'II', 'III', 'IV', 'V', 'VI', 'VII', 'VIII', 'IX', 'X'];
const MAPPA_DA = 0.8, MAPPA_FINO = 5.6;   // quando la rotta si disegna (s del filmato)
const SALTA_DOPO = 0.6;                   // il tocco che ha fatto partire il filmato non lo salta (s)

// la mappa in codice: mare scuro con reticolo, gli atolli come macchie, il Midway e il bersaglio. Coordinate 320 × 200.
// (18/12, «FG», regole 66 di allora) Dalla parte del Giappone la carta è vista dall'altra parte: ruotata di 180° (la base amica, la portaerei
// AKAGI, a destra in alto, il bersaglio a sinistra), con la punta della rotta che compare quando arriva
export function svgMappa(f, giap = false) {
  const bx = giap ? 320 - f.bersaglio[0] * 320 : f.bersaglio[0] * 320, by = giap ? 200 - f.bersaglio[1] * 200 : f.bersaglio[1] * 200, mx = giap ? 256 : 64, my = giap ? 76 : 124;
  const cx = (mx + bx) / 2 + (by - my) * 0.18, cy = (my + by) / 2 - (bx - mx) * 0.18;
  const griglia = [...Array(7)].map((_, i) => `<path d="M${(i + 1) * 40} 0V200"/>`).join('') + [...Array(4)].map((_, i) => `<path d="M0 ${(i + 1) * 40}H320"/>`).join('');
  return `<svg viewBox="0 0 320 200" role="img" aria-label="Map of the operation">
  <rect width="320" height="200" class="fm-mare"/>
  <g class="fm-griglia">${griglia}</g>
  <g class="fm-terra"${giap ? ' transform="rotate(180 160 100)"' : ''}><path d="M236 18c18-6 36 2 42 14s-6 22-22 22-30-12-20-36z" opacity=".55"/><path d="M118 168c14-4 26 4 24 14s-14 12-24 8-6-18 0-22z" opacity=".5"/><path d="M20 38c10-8 24-6 26 4s-8 16-20 14-14-10-6-18z" opacity=".5"/></g>
  ${giap ? `<g transform="translate(${mx} ${my})"><path d="M-17 2L-12 6H15L18 2 15-1H-12z" class="fm-atollo"/><rect x="-6" y="-5" width="7" height="4" class="fm-isola"/></g>`
    : `<ellipse cx="${mx}" cy="${my}" rx="13" ry="8" class="fm-atollo"/><circle cx="${mx - 3}" cy="${my + 1}" r="2.4" class="fm-isola"/><circle cx="${mx + 4}" cy="${my - 1}" r="1.6" class="fm-isola"/>`}
  <text x="${mx}" y="${my + 20}" class="fm-nome" text-anchor="middle">${giap ? 'AKAGI' : 'MIDWAY'}</text>
  <path id="fm-rotta-ombra" d="M${mx} ${my}Q${cx.toFixed(1)} ${cy.toFixed(1)} ${bx.toFixed(1)} ${by.toFixed(1)}" class="fm-rotta-ombra"/>
  <path id="fm-rotta" d="M${mx} ${my}Q${cx.toFixed(1)} ${cy.toFixed(1)} ${bx.toFixed(1)} ${by.toFixed(1)}" class="fm-rotta"/>
  <g id="fm-aereo" class="fm-aereo"><path d="M0-5L1.4-1 6 1.4v1.4L1.2 1.6 1 4.6 2.6 5.8v1L0 6.2-2.6 6.8v-1L-1 4.6-1.2 1.6-6 2.8V1.4L-1.4-1z"/></g>
  <g id="fm-bersaglio" class="fm-bersaglio">${giap ? `<path d="M-6-5L6 0-6 5z" id="fm-freccia" class="fm-freccia" transform="translate(${bx.toFixed(1)} ${by.toFixed(1)}) rotate(${(Math.atan2(by - cy, bx - cx) * 180 / Math.PI).toFixed(1)}) translate(-15 0)"/>` : ''}<circle cx="${bx.toFixed(1)}" cy="${by.toFixed(1)}" r="11" class="fm-onda"/><circle cx="${bx.toFixed(1)}" cy="${by.toFixed(1)}" r="4.2" class="fm-punto"/>
    <text x="${bx.toFixed(1)}" y="${(by - 15).toFixed(1)}" class="fm-nome rosso" text-anchor="middle">${giap ? veste(f.marca) : f.marca}</text></g>
  <g class="fm-nord" transform="translate(${giap ? '24 170' : '296 30'})"><path d="M0-14L4 0 0-3-4 0z"${giap ? ' transform="rotate(180)"' : ''}/><text y="${giap ? 26 : 12}" text-anchor="middle">N</text></g>
</svg>`;
}

// radice: #filmato (index.html) · aereo(): rimette nella scena il P-51D · fine(): il filmato è finito o saltato
export function creaFilmati({ scena, suoni, radice, aereo = () => {}, volume = () => 0 }) {
  const $ = s => radice.querySelector(s);
  const pannello = $('#fl-mappa'), titolo = $('#fl-titolo'), data = $('#fl-data'), radioEl = $('#fl-radio'), salta = $('#fl-salta');
  const prova = new URLSearchParams(location.search).get('intro') === 'prova';
  let regia = null, t = 0, durata = 0, k = 0, attivo = false, terminare = null, inizio = 0, mappaOn = false, rotta = null, lungh = 0, aer = null;
  let digita = null, cat = null, vapPrima = -1, giap = false;

  function radioRiga(chi, testo) {
    clearInterval(digita); clearTimeout(radioRiga.t);
    if (giap) { chi = veste(chi); testo = veste(testo); }   // dalla parte del Giappone le voci sono Sakura e la base: stesse frasi, altre voci (lato.js)
    radioEl.hidden = false; radioEl.classList.remove('esce');
    radioEl.querySelector('b').textContent = chi;
    const sp = radioEl.querySelector('span'); sp.textContent = '';
    suoni.radio();
    let n = 0;
    digita = setInterval(() => { n += 2; sp.textContent = testo.slice(0, n); if (n >= testo.length) clearInterval(digita); }, 30);
    radioRiga.t = setTimeout(() => radioEl.classList.add('esce'), 3600 + testo.length * 30);
  }

  const segnali = {
    mappa() { mappaOn = true; pannello.classList.add('dentro'); },
    radio(d) { radioRiga(d.chi, d.testo); },
    passa() { suoni.passaggio && suoni.passaggio(1.6, 0.6, -0.6, 0.9); },
    catapulta() { suoni.sgancio && suoni.sgancio(); suoni.esplosione && suoni.esplosione(0.35); },
    boato() { suoni.boato && suoni.boato(0.8, 0.4, 0); },
  };

  // quanto della rotta è disegnata a t secondi: dalla partenza all'arrivo, morbida
  const prog = x => { const u = Math.max(0, Math.min(1, (x - MAPPA_DA) / (MAPPA_FINO - MAPPA_DA))); return u * u * (3 - 2 * u); };
  function mappa() {
    if (!mappaOn || !rotta) return;
    const p = prog(t);
    const fr = pannello.querySelector('#fm-freccia'); if (fr) fr.style.opacity = p > 0.97 ? 1 : 0;   // la punta compare quando la rotta arriva
    rotta.style.strokeDashoffset = (lungh * (1 - p)).toFixed(1);
    const q = rotta.getPointAtLength(lungh * p), q2 = rotta.getPointAtLength(Math.min(lungh, lungh * p + 1));
    aer.setAttribute('transform', `translate(${q.x.toFixed(1)} ${q.y.toFixed(1)}) rotate(${(Math.atan2(q2.y - q.y, q2.x - q.x) * 180 / Math.PI + 90).toFixed(1)})`);
    // la mappa se ne va quando finisce il primo pezzo e la scena prende il suo posto
    if (t > MAPPA_FINO + 0.5) pannello.classList.add('esce');
  }

  // base: la partita finta su cui si gira (main.js la crea e la passa); fine: cosa fare quando il filmato è finito; ae: l'aereo di chi guarda
  // (dalla parte del Giappone la mappa, il ponte, la radio e il finale sono giapponesi: filmati-dati.js, lato.js)
  function gira(op, base, fine, ae = 'f4u') {
    const f = giapponese(ae) && FINALE_GIAP[op] ? { ...FILMATI[op], ...FINALE_GIAP[op] } : FILMATI[op]; if (!f || attivo) { fine(); return; }
    k = op; attivo = true; t = 0; terminare = fine; inizio = performance.now(); mappaOn = false;
    giap = giapponese(ae); const cop = copioneOperazione(op, ae); durata = cop.durata; cat = cop.navetta; vapPrima = -1;
    scena.reimposta(base, 1, cop.cielo);
    scena.nascondiLso(true);
    aereo(ae);
    regia = creaRegia({ scena, suoni, copione: cop, segnale: (n, d) => segnali[n] && segnali[n](d) });
    regia.avvia(base);
    const cap = CAPITOLI.find(c => c.id === op);
    titolo.innerHTML = op > 10 ? `<small>CAMPAIGN COMPLETE</small><b>${giap ? veste(f.luogo) : f.luogo}</b>` : `<small>OPERATION ${ROMANI[op]}</small><b>${cap ? cap.nome : f.luogo}</b>`;
    data.textContent = f.data;
    pannello.querySelector('.fm-carta').innerHTML = svgMappa(f, giap);
    rotta = pannello.querySelector('#fm-rotta'); aer = pannello.querySelector('#fm-aereo');
    lungh = rotta.getTotalLength();
    rotta.style.strokeDasharray = `${lungh.toFixed(1)}`; rotta.style.strokeDashoffset = lungh.toFixed(1);
    pannello.classList.remove('dentro', 'esce'); radioEl.hidden = true;
    radice.hidden = false; void radice.offsetWidth; radice.classList.add('dentro');
    document.body.classList.add('filmato');
    salta.textContent = matchMedia('(pointer:coarse)').matches ? 'SKIP' : 'SKIP · ESC';
  }

  function termina() {
    if (!attivo) return;
    attivo = false; clearInterval(digita); clearTimeout(radioRiga.t);
    try { regia.ferma(); } catch { /* già ferma */ }
    scena.nascondiLso(false); scena.navettaLso(null); cat = null;
    regia = null;
    radice.hidden = true; radice.classList.remove('dentro'); pannello.classList.remove('dentro', 'esce'); radioEl.hidden = true;
    document.body.classList.remove('filmato');
    const f = terminare; terminare = null;
    if (f) f();
  }

  // un fotogramma: dt in secondi veri; torna la copia della partita da disegnare, o null (il filmato è finito)
  function fotogramma(dt) {
    if (!attivo) return null;
    if (prova && window.__filmati && window.__filmati.fino != null) dt = Math.max(0, Math.min(dt, window.__filmati.fino - t));
    t += dt;
    pad();
    if (t >= durata) { termina(); return null; }
    let set;
    try { set = regia.passo(t, dt); } catch (e) { console.error('filmato: errore nelle riprese, si va al volo', e); termina(); return null; }
    mappa();
    if (cat) catapulta(t - cat.da);
    if (window.__filmati) window.__filmati.t = t;
    return set;
  }

  // la navetta sul ponte e il vapore che esce dalla guida (ogni 0,05 s del filmato, pochi sbuffi: leggero anche sul telefono)
  function catapulta(tau) {
    const n = navettaA(tau);
    scena.navettaLso(n ? n[0] : null, n ? n[1] : 0, tau < CATAPULTA.fermo - 0.4 ? 0 : Math.min(1, (tau - CATAPULTA.fermo + 0.4) / 0.4));
    if (!n || tau < CATAPULTA.fermo - 0.1 || tau - vapPrima < 0.05) return;
    vapPrima = tau;
    const eff = scena.effetti(), y = PORTAEREI.quota + 0.35, pt = (a, lato, g) => { const [x, z] = naveInMondo(PORTAEREI.pista.a[0] + lato, -a); eff.vapore(x, y, z, g); };
    if (tau < CATAPULTA.fermo + 0.15) { for (const a of [8, 3, -2]) pt(a, 0.9, 1.5), pt(a, -0.9, 1.5); }   // lo strappo: la nuvola dietro la navetta
    else { pt(n[0] - 3, 0.7, 1), pt(n[0] - 3, -0.7, 1); pt(n[0] - 14, 0.5, 1.2); }
  }

  // saltare: tocco, Invio, Spazio, Esc, il pulsante, A del gamepad
  const puoSaltare = () => attivo && performance.now() - inizio > SALTA_DOPO * 1000;
  function gesto(e) {
    if (!attivo) return;
    if (e.type === 'keydown') { if (e.repeat || !['Escape', 'Enter', 'NumpadEnter', 'Space'].includes(e.code)) return; }
    e.stopPropagation(); e.preventDefault();
    if (e.type === 'pointerdown' || e.type === 'keydown') { if (puoSaltare()) termina(); }
  }
  for (const g of ['pointerdown', 'pointerup', 'click', 'touchend', 'keydown']) addEventListener(g, gesto, true);
  document.addEventListener('visibilitychange', () => { if (document.hidden && attivo) termina(); });
  let padPrima = false;
  function pad() {
    if (!navigator.getGamepads) return;
    let giu = false;
    for (const p of navigator.getGamepads()) if (p && p.buttons[0] && p.buttons[0].pressed) giu = true;
    if (giu && !padPrima && puoSaltare()) termina();
    padPrima = giu;
  }

  if (prova) window.__filmati = { t: 0, fino: null, attivo: () => attivo, durata: () => durata, inq: () => (regia ? regia.inquadratura() : -1) };
  return { gira, fotogramma, attivo: () => attivo, termina };
}
