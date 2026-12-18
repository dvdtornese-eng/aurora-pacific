// Controllo della modalità foto (18/12, nella build tramite prova-regressioni.mjs, blocco «modalità foto»). Senza browser, pochi secondi.
// Davide (18/12): «con il modo foto posso orientare la telecamera ma non posso usare il mouse per scattare foto o fare altro o addirittura
// salvare la foto». CAUSA: comandi.js chiedeva il blocco del puntatore a ogni pressione del mouse sulla superficie, anche in modalità foto:
// dopo il primo trascinamento il cursore spariva e i pulsanti non si potevano più cliccare. La prova vecchia premeva i pulsanti da codice
// (`.click()`) e non se ne accorgeva: ora il browser vero la guarda col mouse vero (prova-foto-browser.mjs) e qui, in Node, si prova il
// modulo vero (foto.js) con un DOM finto: la pressione non arriva al gioco, scatto → anteprima → SAVE (scarica o condivide), tasti.
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-foto.mjs      (da solo; la build lo chiama da prova-regressioni.mjs)
import fs from 'node:fs'; import path from 'node:path';
const PAC = path.resolve(import.meta.dirname, '..');
const leggi = f => fs.readFileSync(path.join(PAC, f), 'utf8');
const url = f => new URL('file://' + path.join(PAC, f)).href;

// ---- un DOM finto, quanto basta a foto.js ----
class Elemento {
  constructor(attr = {}) { this.hidden = false; this.textContent = ''; this.style = {}; this.dataset = {}; this.attr = {}; this.figli = []; this.ascoltatori = {}; Object.assign(this, attr);
    const s = new Set(); this.classList = { add: (...c) => c.forEach(x => s.add(x)), remove: (...c) => c.forEach(x => s.delete(x)), toggle: (c, v) => { if (v) s.add(c); else s.delete(c); }, contains: c => s.has(c), _s: s }; }
  addEventListener(t, f) { (this.ascoltatori[t] ||= []).push(f); }
  setAttribute(k, v) { this.attr[k] = v; } removeAttribute(k) { delete this.attr[k]; }
  querySelector(sel) { return this.figli.find(f => f.sel === sel) || null; }
  querySelectorAll(sel) { return this.figli.filter(f => f.sel === sel); }
  click() { for (const f of this.ascoltatori.click || []) f({ target: this }); }
  closest() { return null; }
  remove() {}
}
const figlio = (padre, sel, attr) => { const e = new Elemento(attr); e.sel = sel; padre.figli.push(e); return e; };

const clic = []; let scaricati = [], condivisi = [];
const creaMondo = ({ condivisione = 'assente', tocco = false, profondita, blobNulli = 0, larghezza = 8, altezza = 4, senzaDownload = false } = {}) => {
  scaricati = []; condivisi = []; clic.length = 0; let nulli = blobNulli, sblocca = null;
  const barra = new Elemento(), anteprima = new Elemento({ hidden: true }), velo = new Elemento({ hidden: true }), lampo = new Elemento(), avviso = new Elemento();
  for (const f of ['nessuno', 'seppia', 'bn', 'colore', 'kodachrome', 'cinegiornale', 'sbiadito']) figlio(barra, '[data-filtro]', { dataset: { filtro: f } });
  const bFuoco = figlio(barra, '[data-dof]'), dof = new Elemento({ hidden: true });   // FOCUS BLUR
  const bScatta = figlio(barra, '[data-scatta]'), bEsci = figlio(barra, '[data-esci]');
  const img = figlio(anteprima, 'img'), stato = figlio(anteprima, '[data-stato]'), bSalva = figlio(anteprima, '[data-salva]'), bAncora = figlio(anteprima, '[data-ancora]');
  const grana = new Elemento({ width: 4, height: 2, hidden: true }); grana.getContext = () => ({ createImageData: (w, h) => ({ data: new Uint8ClampedArray(w * h * 4) }), putImageData() {} });
  const canvas = new Elemento({ width: larghezza, height: altezza });   // il canvas del mondo
  const finestra = { ascoltatori: {}, addEventListener(t, f, o) { (this.ascoltatori[t] ||= []).push({ f, cattura: o === true || !!(o && o.capture) || (o === true) }); },
    manda(t, ev) { for (const { f } of this.ascoltatori[t] || []) f(ev); } };
  globalThis.document = { createElement: nome => {
    if (nome === 'canvas') { const c = new Elemento({ width: 0, height: 0 }); c.getContext = () => ({ drawImage() {}, getImageData: (x, y, w, h) => ({ data: new Uint8ClampedArray(w * h * 4).fill(120) }), putImageData() {} });
      c.toBlob = (cb, tipo) => { if (nulli-- > 0) cb(null); else cb(new Blob([new Uint8Array(2048)], { type: tipo })); }; return c; }
    const a = new Elemento(senzaDownload ? {} : { download: '' }); a.click = () => scaricati.push({ nome: a.download, href: a.href }); return a;
  }, body: { append() {} } };
  const nav = { userAgent: 'prova', maxTouchPoints: 0 };
  if (condivisione !== 'assente') {
    nav.canShare = d => !!(d && d.files && d.files.length);
    nav.share = async d => { condivisi.push(d); if (condivisione === 'annulla') { const e = new Error('annullata'); e.name = 'AbortError'; throw e; } if (condivisione === 'rifiuta') { const e = new Error('nega'); e.name = 'NotAllowedError'; throw e; } if (condivisione === 'sospesa') await new Promise(r => { sblocca = r; }); };
  }
  Object.defineProperty(globalThis, 'navigator', { value: nav, configurable: true });
  let usciti = 0, alzati = 0, abbassati = 0; const orbite = [], zoom = [];
  const camera = { manuale() {}, camera() {}, fuoco: () => 28, orbita: (a, b) => orbite.push([a, b]), zoom: k => zoom.push(k) };
  return { sblocca: () => sblocca && sblocca(), barra, anteprima, velo, lampo, avviso, grana, canvas, finestra, bFuoco, dof, bScatta, bEsci, bSalva, bAncora, img, stato, camera, orbite, zoom,
    cont: { get usciti() { return usciti; }, get alzati() { return alzati; }, get abbassati() { return abbassati; } },
    opz: { scena: {}, profondita, camera, canvas, barra, velo, grana, dof, avviso, anteprima, lampo, alza: () => { alzati++; }, abbassa: () => { abbassati++; }, uscita: () => { usciti++; }, finestra, tocco: () => tocco } };
};
const evento = (code, target = {}) => { const e = { code, target: { closest: () => null, ...target }, fermato: false, immediato: false, preso: false, preventDefault() { this.preso = true; }, stopImmediatePropagation() { this.immediato = true; }, stopPropagation() { this.fermato = true; } }; return e; };
const fotogrammi = (f, n) => { for (let i = 0; i < n; i++) f.dopo(); };
const attendi = () => new Promise(r => setTimeout(r, 5));

export async function controlliFoto(ok) {
  // i finti `document` e `navigator` valgono solo qui dentro: chi gira dopo (prova-regressioni.mjs) trova i globali com'erano
  const docPrima = Object.getOwnPropertyDescriptor(globalThis, 'document'), navPrima = Object.getOwnPropertyDescriptor(globalThis, 'navigator');
  try { await controlli(ok); } finally {
    if (docPrima) Object.defineProperty(globalThis, 'document', docPrima); else delete globalThis.document;
    if (navPrima) Object.defineProperty(globalThis, 'navigator', navPrima); else delete globalThis.navigator;
  }
}
async function controlli(ok) {
  const F = await import(url('src/foto.js'));
  // ---- le funzioni pure ----
  ok('foto: il nome del file è pacifico-AAAAMMGG-HHMMSS.jpg', F.nomeFoto(new Date(2026, 11, 18, 9, 5, 7)) === 'pacifico-20261218-090507.jpg', F.nomeFoto(new Date(2026, 11, 18, 9, 5, 7)));
  ok('foto: iPhone e iPad (tocco + condivisione di file) condividono, Mac e PC col mouse scaricano sempre',
    F.modoConsegna({ puoiCondividere: true, tocco: true }) === 'condividi' && F.modoConsegna({ puoiCondividere: true, tocco: false }) === 'scarica' && F.modoConsegna({ puoiCondividere: false, tocco: true }) === 'scarica');
  const T = (c, o) => F.tastoFoto(c, o);
  ok('foto: Spazio e Invio scattano dalla camera e salvano dall\'anteprima (se il fuoco non è su un pulsante), Esc esce o torna indietro',
    T('Space') === 'scatta' && T('Enter') === 'scatta' && T('Escape') === 'esci' && T('Enter', { anteprima: true }) === 'salva' && T('Space', { anteprima: true }) === 'salva' && T('Escape', { anteprima: true }) === 'ancora'
    && T('Space', { suPulsante: true }) === null && T('Enter', { anteprima: true, suPulsante: true }) === null);
  ok('foto: le frecce girano, + e − avvicinano, gli altri tasti non fanno niente', T('ArrowLeft') === 'sx' && T('ArrowRight') === 'dx' && T('ArrowUp') === 'su' && T('ArrowDown') === 'giu' && T('NumpadAdd') === 'vicino' && T('Minus') === 'lontano' && T('KeyW') === null && T('KeyF') === null);

  // ---- 1. il puntatore non si blocca: la pressione non arriva al gioco (la CAUSA del difetto) ----
  {
    const m = creaMondo(); const f = F.creaFoto(m.opz);
    const premi = () => { const e = evento('x'); m.finestra.manda('pointerdown', e); return e; };
    ok('foto: a modalità spenta la pressione del mouse arriva al gioco (volo e pausa non cambiano)', !premi().fermato);
    f.entra();
    ok('foto: a modalità accesa la pressione del mouse NON arriva alla superficie di gioco (comandi.js bloccava il puntatore e i pulsanti non si cliccavano più)', premi().fermato);
    f.esci();
    ok('foto: uscita dalla modalità foto, la pressione torna al gioco', !premi().fermato);
  }

  // ---- 2. scatto → anteprima → SAVE: scarica (Mac/PC) ----
  const scatta = async (m, f, filtro = 'nessuno', conFuoco = false) => {
    f.entra(); if (conFuoco && !f.fuoco()) m.bFuoco.click(); if (filtro !== 'nessuno') m.barra.querySelectorAll('[data-filtro]').find(b => b.dataset.filtro === filtro).click();
    m.bScatta.click();
    if (!scatta.detto) { scatta.detto = true; ok('foto: TAKE PHOTO accende il lampo (copre il canvas mentre cambia risoluzione)', m.lampo.classList.contains('pieno')); }
    fotogrammi(f, 8); await attendi();
  };
  {
    const m = creaMondo(); const f = F.creaFoto(m.opz); await scatta(m, f);
    ok('foto: lo scatto alza la risoluzione una volta e la rimette com\'era', m.cont.alzati === 1 && m.cont.abbassati === 1, `alza ${m.cont.alzati} abbassa ${m.cont.abbassati}`);
    ok('foto: dopo lo scatto compare l\'anteprima e i comandi della camera si nascondono', !m.anteprima.hidden && m.barra.hidden && f.anteprimaAperta() && !!f.ultima() && f.ultima().w === 8, JSON.stringify(f.ultima()));
    ok('foto: nell\'anteprima SAVE PHOTO per il mouse e il lampo svanisce', m.bSalva.textContent === 'SAVE PHOTO' && m.lampo.classList.contains('sfuma') && !m.lampo.classList.contains('pieno'), m.bSalva.textContent);
    m.bSalva.click(); await attendi();
    ok('foto: SAVE PHOTO col mouse scarica un jpg con nome pacifico-….jpg e lo dice', scaricati.length === 1 && /^pacifico-\d{8}-\d{6}\.jpg$/.test(scaricati[0].nome) && /^SAVED pacifico-/.test(m.stato.textContent), JSON.stringify(scaricati) + ' ' + m.stato.textContent);
    m.bAncora.click();
    ok('foto: TAKE ANOTHER riporta alla camera', m.anteprima.hidden && !m.barra.hidden && !f.anteprimaAperta());
  }
  // ---- 3. iPhone/iPad: SAVE OR SHARE apre il foglio di condivisione con il file; se non c'è o lo si rifiuta si scarica ----
  {
    const m = creaMondo({ condivisione: 'ok', tocco: true }); const f = F.creaFoto(m.opz); await scatta(m, f);
    ok('foto: sul telefono il pulsante dice SAVE OR SHARE e suggerisce di tenere premuta la foto', m.bSalva.textContent === 'SAVE OR SHARE' && /TOUCH AND HOLD/.test(m.stato.textContent), m.stato.textContent);
    m.bSalva.click(); await attendi();
    const file = condivisi[0] && condivisi[0].files && condivisi[0].files[0];
    ok('foto: SAVE OR SHARE apre il foglio di condivisione con un file jpeg (Web Share: «Salva immagine» la mette in Foto) e non scarica', condivisi.length === 1 && file && file.type === 'image/jpeg' && /^pacifico-/.test(file.name) && file.size > 1000 && !scaricati.length && m.stato.textContent === 'SHARED');
  }
  {
    const m = creaMondo({ condivisione: 'rifiuta', tocco: true }); const f = F.creaFoto(m.opz); await scatta(m, f); m.bSalva.click(); await attendi();
    ok('foto: se la condivisione è rifiutata (permesso) la foto si scarica lo stesso', condivisi.length === 1 && scaricati.length === 1);
  }
  {
    const m = creaMondo({ condivisione: 'annulla', tocco: true }); const f = F.creaFoto(m.opz); await scatta(m, f); m.bSalva.click(); await attendi();
    ok('foto: chi chiude il foglio di condivisione non riceve anche un download, e può riprovare', condivisi.length === 1 && !scaricati.length && f.anteprimaAperta());
  }
  {
    const m = creaMondo({ condivisione: 'assente', tocco: true }); const f = F.creaFoto(m.opz); await scatta(m, f); m.bSalva.click(); await attendi();
    ok('foto: telefono senza condivisione di file: si scarica (ripiego: tenere premuta la foto)', !condivisi.length && scaricati.length === 1);
  }
  {
    const m = creaMondo({ condivisione: 'ok', tocco: false }); const f = F.creaFoto(m.opz); await scatta(m, f); m.bSalva.click(); await attendi();
    ok('foto: Mac e PC col mouse scaricano anche se il browser sa condividere', !condivisi.length && scaricati.length === 1);
  }
  // ---- 4. il filtro entra nello scatto senza errori (ogni filtro) ----
  {
    const tutti = []; for (const filtro of F.ORDINE_FILTRI) { const m = creaMondo(); const f = F.creaFoto(m.opz); try { await scatta(m, f, filtro); tutti.push(!!f.ultima() && f.ultima().byte > 0); } catch { tutti.push(false); } }
    ok('foto: ogni filtro (niente, seppia, b/n, colore, Kodachrome, cinegiornale, sbiadito) produce una foto', tutti.length === 7 && tutti.every(Boolean), tutti.join(' '));
    // FOCUS BLUR: la profondità di campo dal vivo (#foto-dof) e nello scatto (copia sfocata mescolata verso i bordi), con ogni filtro e anche senza
    const fuochi = [];
    for (const filtro of F.ORDINE_FILTRI) { const m = creaMondo(); const f = F.creaFoto(m.opz); try { f.entra(); m.bFuoco.click(); const vivo = !m.dof.hidden && f.fuoco(); await scatta(m, f, filtro); fuochi.push(vivo && !!f.ultima() && f.ultima().byte > 0); } catch { fuochi.push(false); } }
    ok('foto: FOCUS BLUR si accende (velo dal vivo) e ogni filtro produce una foto sfocata ai bordi', fuochi.length === 7 && fuochi.every(Boolean), fuochi.join(' '));
    { const m = creaMondo(); const f = F.creaFoto(m.opz); f.entra(); m.bFuoco.click(); m.bFuoco.click(); const spento = m.dof.hidden && !f.fuoco(); m.bFuoco.click(); f.esci(); ok('foto: FOCUS BLUR si spegne col secondo tocco e quando si esce dalla modalità foto', spento && m.dof.hidden && m.bFuoco.attr['aria-pressed'] !== undefined); }
  }
  // ---- 4b. la profondità di campo (pulsante BLUR): si chiede allo scatto, mai se è spenta, e se manca la foto esce lo stesso ----
  const mappaFinta = (lontano = 600) => ({ sw: 8, sh: 4, dist: Float32Array.from({ length: 32 }, (_, i) => (i % 8 < 4 ? 28 : lontano)) });
  {
    let chiamate = 0, ricevuto = null;
    const m = creaMondo({ profondita: o => { chiamate++; ricevuto = o; return mappaFinta(); } }); const f = F.creaFoto(m.opz);
    f.entra();
    ok('foto: FOCUS BLUR è spento di partenza (velo dal vivo spento, pulsante non premuto)', f.fuoco() === false && m.bFuoco.attr['aria-pressed'] === 'false' && !m.bFuoco.classList.contains('on') && m.dof.hidden);
    m.bFuoco.click();
    ok('foto: FOCUS BLUR si accende: il pulsante lo dice (aria-pressed) e compare il velo dal vivo sui bordi', f.fuoco() === true && m.bFuoco.attr['aria-pressed'] === 'true' && m.bFuoco.classList.contains('on') && !m.dof.hidden);
    m.bScatta.click(); fotogrammi(f, 8); await attendi();
    const e = m.finestra.__ultimaFoto && m.finestra.__ultimaFoto.fuoco;
    ok('foto: con FOCUS BLUR acceso lo scatto chiede la mappa delle distanze una volta, con la misura della foto, e la profondità di campo vera va a segno (senza il ripiego dei bordi)', chiamate === 1 && ricevuto && ricevuto.w === 8 && ricevuto.h === 4 && e && e.stato === 'ok' && e.sfocati > 0.4 && e.nitidi > 0.4 && !e.bordi, JSON.stringify(e));
    m.bAncora.click(); m.bFuoco.click();
    ok('foto: il pulsante FOCUS BLUR si spegne e lo dice', f.fuoco() === false && m.bFuoco.attr['aria-pressed'] === 'false' && !m.bFuoco.classList.contains('on') && m.dof.hidden);
    m.bScatta.click(); fotogrammi(f, 8); await attendi();
    ok('foto: con FOCUS BLUR spento la mappa non si chiede nemmeno (nessun costo) e la foto esce', chiamate === 1 && m.finestra.__ultimaFoto.fuoco.stato === 'spento' && f.anteprimaAperta());
  }
  {
    const casi = { 'mappa assente (null)': () => null, 'errore della scheda': () => { throw new Error('scheda'); }, 'nessun punto a fuoco': () => mappaFinta(600).dist.fill(600) && ({ sw: 8, sh: 4, dist: new Float32Array(32).fill(600) }) };
    const esiti = [];
    for (const [nome, profondita] of Object.entries(casi)) { const m = creaMondo({ profondita }); const f = F.creaFoto(m.opz); await scatta(m, f, 'nessuno', true); esiti.push(`${nome}: ${f.anteprimaAperta() && f.ultima().byte > 0 ? 'foto ok' : 'NIENTE FOTO'} (${m.finestra.__ultimaFoto && m.finestra.__ultimaFoto.fuoco.stato})`); }
    ok('foto: se la profondità non c\'è, la scheda sbaglia o nulla è a fuoco, la foto esce lo stesso', esiti.every(x => /foto ok/.test(x)), esiti.join(' | '));
    const m = creaMondo(); const f = F.creaFoto(m.opz); await scatta(m, f, 'nessuno', true);
    ok('foto: senza scena vera (nessun renderer, o la scheda che sbaglia) la profondità non c\'è e lo scatto ripiega sulla sfocatura dei bordi (come il velo dal vivo)', f.anteprimaAperta() && m.finestra.__ultimaFoto.fuoco.stato === 'profondità non disponibile' && m.finestra.__ultimaFoto.fuoco.bordi === true, JSON.stringify(m.finestra.__ultimaFoto.fuoco));
    const m2 = creaMondo({ profondita: () => ({ sw: 8, sh: 4, dist: new Float32Array(32).fill(600) }) }); const f2 = F.creaFoto(m2.opz); await scatta(m2, f2, 'nessuno', true);
    ok('foto: se la profondità c\'è ma nulla è a fuoco (l\'aereo non è in scena) non si sfocano i bordi a caso: la foto resta com\'è', m2.finestra.__ultimaFoto.fuoco.stato === 'nessuna zona a fuoco' && !m2.finestra.__ultimaFoto.fuoco.bordi);
  }
  // ---- 4c. il Safari dei telefoni: memoria e foto vuote ----
  {
    const m = creaMondo({ blobNulli: 1, larghezza: 30, altezza: 20 }); const f = F.creaFoto(m.opz); await scatta(m, f);
    ok('foto: se la prima foto non si crea (toBlob dà null) si riprova a due terzi di misura e il file arriva', f.anteprimaAperta() && f.ultima().w === 20 && f.ultima().h === 13 && f.ultima().byte > 0, JSON.stringify(f.ultima()));
  }
  {
    const m = creaMondo({ blobNulli: 9 }); const f = F.creaFoto(m.opz); await scatta(m, f);
    ok('foto: se la foto non si crea mai lo dice (SAVE FAILED), toglie il lampo e non resta bloccato', !f.anteprimaAperta() && m.avviso.textContent === 'SAVE FAILED' && !m.lampo.classList.contains('pieno'), m.avviso.textContent);
    m.bScatta.click(); ok('foto: dopo un errore si può scattare di nuovo', m.lampo.classList.contains('pieno'));
  }
  {
    const m = creaMondo({ larghezza: 6000, altezza: 4000 }); const f = F.creaFoto(m.opz); m.opz.scena = {}; f.entra(); m.bScatta.click(); fotogrammi(f, 8); await attendi();
    const u = f.ultima();
    ok('foto: uno schermo enorme (24 milioni di pixel) si riduce sotto i 12 milioni (tetto di memoria del Safari dei telefoni), con la stessa proporzione', !!u && u.w * u.h <= 12e6 && Math.abs(u.w / u.h - 1.5) < 0.01, u ? `${u.w}×${u.h}` : 'niente');
  }
  {
    const m = creaMondo({ condivisione: 'sospesa', tocco: true }); const f = F.creaFoto(m.opz); await scatta(m, f);
    m.bSalva.click(); m.bSalva.click(); m.bSalva.click(); await attendi();
    ok('foto: tocchi ripetuti su SAVE mentre il foglio di condivisione è aperto aprono un foglio solo (un secondo darebbe un errore del browser)', condivisi.length === 1, `fogli ${condivisi.length}`);
    m.sblocca(); await attendi(); m.bSalva.click(); await attendi();
    ok('foto: chiuso il foglio si può condividere di nuovo', condivisi.length === 2 && /SHARED/.test(m.stato.textContent));
    ok('foto: la condivisione non mette titolo né testo (iOS a volte scarta il file se ci sono)', !('title' in condivisi[0]) && !('text' in condivisi[0]) && !('url' in condivisi[0]));
  }
  {
    const m = creaMondo({ condivisione: 'rifiuta', tocco: true }); const f = F.creaFoto(m.opz); await scatta(m, f); m.bSalva.click(); await attendi();
    ok('foto: sul telefono, se la condivisione fallisce e si scarica, resta scritto di tenere premuta la foto (il download va in File, non in Foto)', scaricati.length === 1 && /TOUCH AND HOLD/.test(m.stato.textContent), m.stato.textContent);
    const m2 = creaMondo({ condivisione: 'assente', tocco: false }); const f2 = F.creaFoto(m2.opz); await scatta(m2, f2); m2.bSalva.click(); await attendi();
    ok('foto: sul Mac il download dice SAVED col nome del file', scaricati.length === 1 && /^SAVED pacifico-/.test(m2.stato.textContent));
    const m3 = creaMondo({ condivisione: 'assente', tocco: true, senzaDownload: true }); const f3 = F.creaFoto(m3.opz); await scatta(m3, f3); m3.bSalva.click(); await attendi();
    ok('foto: un Safari che non sa «download» non apre la foto al posto del gioco: resta il suggerimento di tenerla premuta', !scaricati.length && /TOUCH AND HOLD/.test(m3.stato.textContent) && f3.anteprimaAperta(), m3.stato.textContent);
  }
  // ---- 5. la tastiera ----
  {
    const m = creaMondo(); const f = F.creaFoto(m.opz); f.entra();
    const tasto = (c, t) => { const e = evento(c, t); m.finestra.manda('keydown', e); return e; };
    const e1 = tasto('Space'); fotogrammi(f, 8); await attendi();
    ok('foto: Spazio scatta e il tasto non arriva al resto del gioco', e1.immediato && e1.preso && f.anteprimaAperta());
    tasto('Enter'); await attendi();
    ok('foto: Invio nell\'anteprima salva (scarica) e non riprende il volo', scaricati.length === 1);
    tasto('Escape'); ok('foto: Esc nell\'anteprima torna alla camera, non esce dalla modalità foto', !f.anteprimaAperta() && m.cont.usciti === 0);
    tasto('Escape'); ok('foto: Esc dalla camera esce dalla modalità foto', m.cont.usciti === 1);
    const eI = tasto('Enter', { closest: () => ({}) });
    ok('foto: Invio su un pulsante lo preme il browser, ma non riprende il volo (main.js)', eI.immediato && !eI.preso);
    tasto('ArrowLeft'); tasto('ArrowUp'); tasto('Equal'); tasto('Minus');
    ok('foto: frecce e +/− girano e avvicinano la camera', m.orbite.length === 2 && m.zoom.length === 2 && m.zoom[0] < 1 && m.zoom[1] > 1);
    f.esci(); const dopo = tasto('Space'); ok('foto: a modalità spenta i tasti non vengono toccati', !dopo.immediato && !dopo.preso);
  }
  // ---- 6. il pannello: pulsanti, testi in tutte le lingue, stile e pagina ----
  const html = leggi('index.html'), css = leggi('src/stile.css'), main = leggi('src/main.js');
  ok('foto: la pagina ha TAKE PHOTO, SAVE PHOTO, TAKE ANOTHER, DONE, i sette filtri, FOCUS BLUR, l\'anteprima e il lampo',
    ['data-scatta', 'data-salva', 'data-ancora', 'data-esci', 'id="foto-anteprima"', 'id="foto-lampo"', 'data-dof', 'id="foto-dof"'].every(s => html.includes(s)) && ['nessuno', 'seppia', 'bn', 'colore', 'kodachrome', 'cinegiornale', 'sbiadito'].every(f => html.includes(`data-filtro="${f}"`)));
  ok('foto: i comandi sono un velo che non prende i clic (si trascina ovunque) e i pulsanti sono alti almeno 44 px per il tocco',
    /#foto-barra\{[^}]*pointer-events:none/.test(css) && /#foto-barra>\*\{pointer-events:auto\}/.test(css) && /#foto-barra button,#foto-anteprima button\{[^}]*min-height:44px/.test(css));
  ok('foto: in modalità foto la pagina nasconde HUD, pulsanti di volo e menu (la foto e lo schermo sono puliti)', /body\.foto #schermo,body\.foto #hud,body\.foto #pulsanti,body\.foto #stick/.test(css));
  ok('foto: main.js passa a creaFoto l\'uscita e il riconoscimento del tocco (iPad compreso) e non ha più un secondo ascoltatore sul pulsante DONE',
    /creaFoto\(\{[^]*?uscita: \(\) => esciFoto\(\)[^]*?tocco: \(\) =>[^]*?navigator\.maxTouchPoints > 1/.test(main) && !/\[data-esci\]'\)\.addEventListener/.test(main));
  // le frasi che foto.js scrive da sé (non sono nell'HTML, quindi controlla-lingua non le vede) hanno la traduzione in ogni lingua
  const sorgente = leggi('src/foto.js');
  const frasi = [...sorgente.matchAll(/(?:dillo\(|\? |: |textContent = )'([A-Z][A-Z ·/{}.,'’-]{3,})'/g)].map(m => m[1]).filter(s => /[A-Z]{3}/.test(s) && !/^(NONE|SEPIA|COLOR|B&W|FADED|KODACHROME|NEWSREEL)$/.test(s));
  const necessarie = [...new Set([...frasi, 'SAVE OR SHARE', 'SAVE PHOTO', 'TOUCH AND HOLD THE PHOTO TO SAVE IT', 'ENTER TO SAVE · ESC TO GO BACK', 'DRAG TO ORBIT · PINCH TO ZOOM', 'DRAG TO ORBIT · SCROLL TO ZOOM · SPACE TO SHOOT', 'SAVE FAILED', 'SHARED', 'SAVED {}', 'TAKE PHOTO', 'TAKE ANOTHER'])];
  const mancano = [];
  for (const l of ['it', 'es', 'fr', 'de', 'ja', 'pt']) {
    let tutto = ''; for (const n of ['interfaccia', 'varie']) tutto += leggi(`src/lingua/${l}-${n}.js`);
    for (const s of necessarie) if (!tutto.includes(`'${s.replace(/'/g, "\\'")}':`)) mancano.push(`${l}: ${s}`);
  }
  ok('foto: ogni frase della modalità foto ha la traduzione in italiano, spagnolo, francese, tedesco, giapponese e portoghese', !mancano.length, mancano.slice(0, 3).join(' | '));
}

// da solo
if (import.meta.url === new URL('file://' + process.argv[1]).href) {
  let errori = 0;
  await controlliFoto((nome, si, d = '') => { console.log(`${si ? 'ok  ' : 'NO  '} ${nome}${d ? '  ' + d : ''}`); if (!si) errori++; });
  console.log(errori ? `\n${errori} controlli falliti` : '\ntutto ok');
  process.exit(errori ? 1 : 0);
}
