// Aurora Squadron: Pacific 1942 — la lingua (English / Italiano), 16/12.
// Il gioco è scritto in inglese. In italiano le parole si traducono QUI, al momento di mostrarle: la simulazione, i dati delle
// missioni e il registro dei voli restano identici (le partite si rigiocano uguali, prova.mjs lo controlla).
//   • Il dizionario (src/lingua/it-*.js) ha per chiave la frase INGLESE com'è nel codice e per valore la frase italiana.
//   • Una chiave può avere dei «buchi» `{}` per i pezzi che cambiano (numeri, nomi di luoghi): nel valore `{}` (o `{1}`, `{2}`…)
//     rimette i pezzi, già tradotti se anch'essi sono nel dizionario.
//   • Le parole nell'HTML e nell'interfaccia si traducono da sole (un osservatore le guarda quando compaiono o cambiano).
//   • Dove il testo non passa dal DOM (scritte disegnate sul canvas, titoli della finestra) si usa `t('English')`.
//   • Lingue: en (il codice), it, es, fr, de, ja, pt (portoghese del Brasile). Si sceglie in SETTINGS → FLIGHT → Language; si salva su questo dispositivo e la pagina
//     si ricarica. Senza scelta si segue la lingua del telefono (se è una delle nostre, altrimenti inglese).
// Regola per chi scrive testi nuovi: scrivi l'inglese nel codice e aggiungi la riga al dizionario giusto; `?lingua=it|es|fr|de|ja|pt|en`
// nell'indirizzo la forza per quella visita (serve alle foto e alle prove). `lingua.mancanti()` elenca le frasi viste senza traduzione.
import { DIZIONARI } from './lingua/dizionari.js';

const CHIAVE = 'pacifico-lingua';
const ATTRIBUTI = ['title', 'aria-label', 'placeholder', 'alt', 'data-titolo', 'data-breve', 'data-testo', 'data-tip'];

export const LINGUE = ['en', 'it', 'es', 'fr', 'de', 'ja', 'pt'];
function scegli() {
  try {
    const q = new URLSearchParams(location.search).get('lingua');
    if (LINGUE.includes(q)) return q;
  } catch { /* nessun indirizzo */ }
  try {
    const s = localStorage.getItem(CHIAVE);
    if (LINGUE.includes(s)) return s;
  } catch { /* memoria privata */ }
  try { const n = (navigator.language || '').slice(0, 2).toLowerCase(); return LINGUE.includes(n) ? n : 'en'; } catch { return 'en'; }
}

export const LINGUA = scegli();
export const italiano = LINGUA === 'it';
const tradotta = LINGUA !== 'en';
/** Le lettere della rosa dei venti, nell'ordine N E S W (nord, est, sud, ovest). */
export const ROSA = { en: 'NESW', it: 'NESO', es: 'NESO', fr: 'NESO', de: 'NOSW', ja: '北東南西', pt: 'NLSO' }[LINGUA];

// ---- il dizionario: frasi intere e frasi con i buchi ----
const esatte = new Map();
const modelli = [];
const tutti = DIZIONARI[LINGUA] || [];
if (tradotta) {
  for (const d of tutti) {
    for (const [en, it] of Object.entries(d)) {
      if (en.includes('{}')) {
        const re = new RegExp('^' + en.split('{}').map(p => p.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')).join('(.+?)') + '$', 's');
        modelli.push({ re, it, lunga: en.length });
      } else esatte.set(en, it);
    }
  }
  modelli.sort((a, b) => b.lunga - a.lunga);   // la frase più specifica vince
}

const cache = new Map();
const viste = new Set();      // frasi con lettere senza traduzione: per `mancanti()`
const prodotte = new Set();   // le frasi che il traduttore stesso ha scritto (anche in maiuscolo): non sono «mancanti»
const haLettere = /[A-Za-z]{2}/;
const soloRomani = /^\s*[IVX]{1,4}[\s·.:)-]*$/;   // i numeri romani dei capitoli («II ·») restano com'è: non sono parole da tradurre

function cerca(s) {
  const e = esatte.get(s);
  if (e !== undefined) return e;
  for (const m of modelli) {
    const r = m.re.exec(s);
    if (!r) continue;
    let k = 0;
    return m.it.replace(/\{(\d*)\}/g, (_, n) => { const v = n ? r[+n] : r[++k]; return tr(v); });
  }
  return null;
}

/** La frase tradotta (o com'è, se non c'è). Tiene gli spazi davanti e dietro. */
export function tr(s) {
  if (!tradotta || !s || !haLettere.test(s) || soloRomani.test(s)) return s;
  const c = cache.get(s);
  if (c !== undefined) return c;
  const t = s.trim();
  const sp = t.length === s.length ? null : [s.slice(0, s.indexOf(t)), s.slice(s.indexOf(t) + t.length)];
  let r = cerca(t);
  if (r === null) {
    // il solo nome, senza punto finale / puntini
    const m = /^(.*?)([.…:!?]+)$/.exec(t);
    const base = m && cerca(m[1]);
    r = base !== null && base !== undefined && m ? base + m[2] : null;
  }
  if (r === null) { if (viste.size < 4000 && !prodotte.has(t)) viste.add(t); r = s; } else { prodotte.add(r); prodotte.add(r.toUpperCase()); prodotte.add(r.toLowerCase()); if (sp) r = sp[0] + r + sp[1]; }
  if (cache.size > 6000) cache.clear();
  cache.set(s, r);
  if (r !== s) cache.set(r, r);   // il testo già tradotto non si riprova (e non conta tra i «mancanti»)
  return r;
}
/** Per i testi che non passano dal DOM (canvas, titolo della finestra). */
export const t = tr;
/** Le frasi viste finora che non hanno traduzione (prove). */
export const mancanti = () => {
  // (18/12) i pezzi di una frase già tradotta che la radio batte a macchina («Whitlock in posiz») non sono frasi mancanti
  const frasi = [...prodotte];
  return [...viste].filter(v => !prodotte.has(v) && !frasi.some(f => f.length > v.length && f.startsWith(v)));
};

// ---- il font giapponese: si scarica SOLO in giapponese (Noto Sans JP ridotto, OFL; strumenti/crea-font-giapponese.mjs) ----
// Le stesse famiglie del gioco (Stardos Stencil, Courier Prime…) ricevono i caratteri giapponesi da questo file: il latino resta
// nei loro font, il kanji che non c'è nel sottoinsieme ripiega sul font di sistema.
function caricaFontGiapponese() {
  if (LINGUA !== 'ja' || typeof FontFace === 'undefined' || !document.fonts) return;
  const f400 = new URL('./font/noto-sans-jp-400.woff2', import.meta.url).href;
  const f700 = new URL('./font/noto-sans-jp-700.woff2', import.meta.url).href;
  const gamma = 'U+3000-30FF, U+3400-4DBF, U+4E00-9FFF, U+FF00-FFEF';
  const famiglie = ['Stardos Stencil', 'Courier Prime', 'Saira Stencil One', 'Chakra Petch', 'IBM Plex Mono'];
  for (const fam of famiglie) {
    for (const [peso, url] of [['400', f400], ['700', f700]]) {
      const ff = new FontFace(fam, `url(${url}) format('woff2')`, { weight: peso, unicodeRange: gamma, display: 'swap' });
      ff.load().then(() => document.fonts.add(ff)).catch(() => { /* resta il font di sistema */ });
    }
  }
}
caricaFontGiapponese();

// ---- il DOM ----
function nodoTesto(n) {
  const v = n.nodeValue;
  const r = tr(v);
  if (r !== v) n.nodeValue = r;
}
function attributi(el) {
  for (const a of ATTRIBUTI) {
    const v = el.getAttribute?.(a);
    if (v) { const r = tr(v); if (r !== v) el.setAttribute(a, r); }
  }
}
function visita(radice) {
  if (radice.nodeType === 3) { nodoTesto(radice); return; }
  if (radice.nodeType !== 1) return;
  const tag = radice.tagName;
  if (tag === 'SCRIPT' || tag === 'STYLE') return;
  attributi(radice);
  for (let n = radice.firstChild; n; n = n.nextSibling) visita(n);
}

function avvia() {
  document.documentElement.lang = LINGUA;
  if (!tradotta) return;
  visita(document.documentElement);
  document.title = tr(document.title);
  new MutationObserver(lista => {
    for (const m of lista) {
      if (m.type === 'characterData') nodoTesto(m.target);
      else if (m.type === 'attributes') { const v = m.target.getAttribute(m.attributeName); const r = tr(v); if (v && r !== v) m.target.setAttribute(m.attributeName, r); }
      else for (const n of m.addedNodes) visita(n);
    }
  }).observe(document.documentElement, { subtree: true, childList: true, characterData: true, attributes: true, attributeFilter: ATTRIBUTI });
}
if (typeof document !== 'undefined') {
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', avvia, { once: true }); else avvia();
}

/** La scelta della lingua nelle impostazioni: salva e ricarica. In volo e in pausa è bloccata (ricaricare farebbe perdere il volo):
 *  `modo` dice dov'è il gioco ('menu' | 'volo' | 'pausa' | 'fine'). */
export function collegaScelta(modo = () => 'menu') {
  const sel = document.getElementById('o-lingua');
  if (!sel) return;
  sel.value = LINGUA;
  const aggiorna = () => {
    const m = modo(); const bloccata = m === 'volo' || m === 'pausa';
    sel.disabled = bloccata;
    sel.title = bloccata ? tr('Not during a flight: change the language from the main menu') : '';
  };
  aggiorna();
  document.addEventListener('click', aggiorna, true);   // il foglio delle impostazioni si apre con un clic o un tasto: si riguarda a ogni apertura
  document.addEventListener('keyup', aggiorna, true);
  sel.addEventListener('change', () => {
    aggiorna();
    if (sel.disabled) { sel.value = LINGUA; return; }
    try { localStorage.setItem(CHIAVE, sel.value); } catch { /* memoria privata */ }
    const u = new URL(location.href); u.searchParams.delete('lingua');
    location.replace(u.toString());
  });
}
if (typeof window !== 'undefined') window.__lingua = { LINGUA, mancanti, tr };
