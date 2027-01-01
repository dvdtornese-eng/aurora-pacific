// La pagina del laboratorio: scegli un file, trascina, cambia, salva.
import { riscrivi } from './json.mjs';
import { differenze, applica } from './differenze.mjs';
import { disegnoCielo } from './cielo.mjs';
import { leggi, controlla, tempi, genereFile, contenuto, sciogliRiferimenti } from './modello.mjs';
import { IMPOSTAZIONI, TEMPO } from './regole.mjs';
import { nuovaMissione, nemiciPer, obiettiviPer, SENZA_NEMICI, QUANTI_NEMICI, BRAVURA } from './nuova.mjs';
import { RIPRESE, RIPRESE_AL_MASSIMO, SECONDI, PAROLE_AL_MASSIMO, QUANDI, apertura, durata, soggetti, corta, chiParla, posti, quandi, seNuovo, delGioco, mie, nuovaFrase, togliFrase, radioUsata } from './scena.mjs';
import { TIPI, possibili, riconosci, serve, metti_serve, scrivi as scriviObiettivo, aggiungiObiettivo, togliObiettivo, tieniTutti, tutti, appesi, paroleUsate, pistaUsata, spostaTutto } from './obiettivi.mjs';
import { STRUMENTI, PARTI, COMPITI, scelte, aggiungi, nuovoAttacco, ruoloNelCollegamento, compitoNuovo, nuovoId, carico, COMPITO_DI } from './strumenti.mjs';
import { terreno, dipingiTerreno, disegna, insieme, colore, sciogli, frecceViste } from './disegno.mjs';
import { posto, conPosto, postoNuovo, fileOrdine, finestraCampagne } from './campagne.mjs';
import * as fonte from './fonte.mjs';

const $ = s => document.querySelector(s);
const crea = (tag, attr = {}, ...figli) => {
  const e = Object.assign(document.createElement(tag), attr);
  e.append(...figli.filter(x => x !== null && x !== undefined));
  return e;
};
const parametri = new URLSearchParams(location.search);
const foto = parametri.has('foto');
/** ciò che la bozza aggiunge alla missione: le parole riscritte (chiave del testo → riga, o righe per il briefing), la radio
 *  nuova e il filmato; {} se restano quelli della missione */
const riscritte = () => genereFile(s.doc) !== 'missione' ? {} : {
  ...(Object.keys(s.testi).length && { testi: paroleUsate(s.doc, s.testi) }), ...radioUsata(s.doc, s.radio), ...apertura(s.doc, s.apertura, s.elenco.cat) };
const aggiunte = () => Object.keys(s.testi).length > 0 || !!s.apertura || mie(s.doc).length > 0;
/** ciò che si scrive nel file: la bozza con dentro la missione com'è adesso, oppure il documento */
const documento = () => {
  if (!s.bozza) return s.doc;
  const { testi, radio, apertura: _, ...resto } = s.bozza;
  return { ...resto, [s.bozza.scenario ? 'scenario' : 'missione']: s.doc, ...riscritte() };
};
const tela = $('#carta'), c = tela.getContext('2d');
const vista = { cx: 0, cz: 0, k: .03, larga: 0, alta: 0 };
const s = { doc: null, testo: '', file: '', oggetti: [], frecce: [], scelto: null, mappa: null, sfondo: null, elenco: null, prima: [],
  strumento: 'sposta', parte: 'usa', opzioni: {}, collega: null, testi: {}, parole: null, radio: {}, voci: {}, apertura: null, filmato: false, aperti: {},
  strati: { flotta: true, nave: true, aereo: true, edificio: true, cannone: true, terra: true, ronda: true, partenza: true, punto: false, area: true, fumo: true, frecce: true, portate: false },
  online: new Map() };   // le missioni pubblicate: chiave → posto in rete
const carte = new Map(), velocita = new Map();

async function avvia() {
  s.elenco = await fonte.elenco();
  s.scrive = s.elenco.scrive;
  await leggiPubblicate();
  $('#file').append(...s.elenco.file.map(opzioneFile));
  let ultimo = null;
  try { ultimo = localStorage.getItem('studio_file'); } catch { /* senza memoria si riparte dal primo */ }
  const primo = parametri.get('file') || (s.elenco.file.includes(ultimo) ? ultimo : null) || s.elenco.file.find(f => f.includes('midway')) || s.elenco.file[0];
  $('#file').value = primo;
  if (foto) document.body.classList.add('foto');
  s.legenda = foto;
  misura();
  // un file guasto non lascia la pagina vuota: si apre la prima missione del gioco
  await apri(primo).catch(async e => { messaggio(`Non si apre: ${e.message}`); $('#file').value = s.elenco.file.find(f => !f.startsWith('bozze/')); await apri($('#file').value); });
  if (s.elenco.guasto) messaggio('Le tue missioni non si leggono: ' + s.elenco.guasto);
  if (!foto) guida();
}
/** la prima volta si spiega in quattro righe che cosa si fa qui */
function guida() {
  try { if (localStorage.getItem('aurora_regia_guida')) return; } catch { return; }
  $('#guida-qui').hidden = !s.elenco.locale;
  $('#guida-tutti').hidden = !!s.elenco.locale;
  $('#guida').onclose = () => localStorage.setItem('aurora_regia_guida', '1');
  $('#guida').showModal();
}

// ---- «Salva» per chi gioca: la scena cambiata diventa un file della repo pubblica, che la pubblica (godot/avvio/scene_salvate.gd) ----
/** vero se da qui si pubblica per chi gioca: sul sito, l'amministratore */
const inRete = () => !!fonte.suGitHub && !s.elenco.locale;
/** vero se «Salva» cambia la scena per chi la gioca: la Battaglia aperta e le missioni di campagna */
const perTutti = () => inRete() && !s.bozza && (genereFile(s.doc) === 'battaglia' || s.file.startsWith('campagna/missioni/'));
const adesso = () => new Date().toISOString().replace(/\D/g, '').slice(0, 14);
/** il file (regia/<cartella>/<nome>.json) lo crea GitHub, dove si conferma con «Commit changes»; `dopo` allinea la pagina quando ci si va */
function versoGitHub(cartella, nome, testo, dopo) {
  const intero = fonte.suGitHub(cartella, nome, testo), lungo = intero.length > 7500;    // un indirizzo troppo lungo GitHub non lo apre
  const copia = () => { if (lungo) navigator.clipboard?.writeText(testo).catch(() => {}); };
  copia();
  $('#github-incolla').hidden = !lungo;
  $('#github-testo').value = lungo ? testo : '';
  $('#github-testo').hidden = !lungo;
  $('#github-vai').href = lungo ? fonte.suGitHub(cartella, nome) : intero;
  // di nuovo al tocco: dopo i controlli di una missione Safari non lascia più copiare da sé
  $('#github-vai').onclick = () => { copia(); $('#github').close(); dopo(); };
  $('#github').showModal();
}
/** la scena salvata per chi gioca: le sole differenze da quella del gioco */
const scenaSuGitHub = (cambi, dopo) => versoGitHub('scene', `${s.base}-${adesso()}`, JSON.stringify({ base: s.base, cambi }), dopo);
/** ciò che va a chi gioca: le differenze nei dati e, di una missione, le parole, la radio e il filmato scritti qui */
function daPubblicare() {
  const dati = differenze(s.originale, s.doc);
  if (genereFile(s.doc) === 'battaglia') return dati ?? {};
  const { apertura: film, ...resto } = riscritte();
  return { ...(dati && { missione: dati }), ...resto, ...(film && film !== 'originale' && { apertura: film }), ...(s.filmato && !s.apertura && { apertura: null }) };
}
function salvaPerTutti() {
  if (scenarioRotto()) { $('#controlli').open = true; messaggio('Non salvata: prima correggi gli errori.'); return false; }
  const cambi = daPubblicare();
  scenaSuGitHub(cambi, () => {
    s.pubblicata = Object.keys(cambi).length > 0;
    s.aggiunteSalvate = JSON.stringify(riscritte());
    s.testo = s.salvato = riscrivi(s.testo, s.doc);
    bottoni(); tastoSalva();
  });
  return true;
}
function originale() {
  scenaSuGitHub({}, () => {
    s.doc = structuredClone(s.originale); s.tutti = null;
    s.testo = s.salvato = riscrivi(s.testo, s.doc);
    s.pubblicata = false;
    s.testi = {}; s.radio = {}; s.apertura = s.filmato ? 'originale' : null;
    s.aggiunteSalvate = JSON.stringify(riscritte());
    rileggi(); bottoni();
  });
}

const opzioneFile = f => new Option(
  f.startsWith('bozze/') ? `${s.elenco.pubblicate?.[f] ? 'pubblicata' : 'bozza'}: ${s.elenco.titoli?.[f] || f}` : f === 'modi/midway.json' ? 'Battaglia aperta' : f.startsWith('modi/') ? `scenario ${f.slice(5, -5)}` : s.elenco.titoli?.[f] || f, f);

async function apri(file) {
  window.pronto = false;
  const testo = await fonte.testo(file), intero = JSON.parse(testo);
  if (!genereFile(contenuto(intero))) throw new Error('non è una missione né uno scenario');   // prima di toccare ciò che è aperto
  s.file = file;
  s.testo = testo;
  try { localStorage.setItem('studio_file', file); } catch { /* idem */ }
  s.bozza = intero.studio ? intero : null;
  s.doc = contenuto(intero);
  s.base = s.bozza?.base || file.split('/').pop().slice(0, -5);
  // la missione di partenza: le impostazioni «rispetto all'origine» si misurano da lei (una missione nuova: da com'è salvata)
  s.origine = genereFile(s.doc) !== 'missione' ? null : s.bozza?.nuova ? structuredClone(s.doc) : s.bozza ? await fonte.dato(`campagna/missioni/${s.base}.json`) : contenuto(JSON.parse(s.testo));
  // una scena del gioco salvata per chi gioca si riapre com'è adesso per loro
  s.originale = null; s.pubblicata = false; s.tutti = null;
  let online = null;                     // ciò che di questa missione è già stato salvato per chi gioca
  if (perTutti()) {
    s.originale = structuredClone(s.doc);
    const cambi = (await fonte.pubblicate())[s.base];
    s.pubblicata = !!cambi && Object.keys(cambi).length > 0;
    const battaglia = genereFile(s.doc) === 'battaglia', dati = battaglia ? cambi : cambi?.missione;
    if (!battaglia) online = cambi;
    if (dati && s.pubblicata) { s.doc = applica(s.doc, dati); s.testo = riscrivi(testo, s.doc); }
  }
  s.testi = { ...(s.bozza || online)?.testi };
  s.radio = structuredClone((s.bozza || online)?.radio || {});
  const film = (s.bozza || online)?.apertura;
  s.apertura = structuredClone(film === 'originale' ? 'originale' : film?.riprese ? { riprese: film.riprese } : null);
  const scritti = genereFile(s.doc) !== 'missione' ? null : await fonte.dato(`campagna/testi/${s.base}.json`).catch(() => null);
  s.parole = scritti?.testi || null;
  s.voci = scritti?.voci || {};
  s.filmato = genereFile(s.doc) === 'missione' && !s.bozza?.nuova && await fonte.dato(`campagna/filmati/${s.base}.json`).then(() => true, () => false);
  // di una missione del gioco il filmato resta il suo finché non se ne sceglie un altro (o nessuno)
  if (perTutti() && s.filmato && online?.apertura === undefined) s.apertura = 'originale';
  s.aggiunteSalvate = JSON.stringify(riscritte());
  s.gioco = null;
  s.salvato = s.testo;
  s.prima = []; s.scelto = null; s.collega = null; s.strumento = 'sposta';
  const tipi = new Set(JSON.stringify(s.doc).match(/(?<="tipo":")[a-z0-9_]+/g) || []);
  await Promise.all([...tipi].filter(t => s.elenco.aerei.includes(t) && !velocita.has(t))
    .map(async t => velocita.set(t, (await fonte.dato(`aerei/${t}.json`)).volo.vmax_livello_mare_ms)));
  bottoni();
  await caricaMappa();
  barra();
  rileggi();
  adatta();
  window.pronto = true; // per le foto e le prove
}

/** la carta di una mappa con le isole attorno (suolo e disegni, da sotto a sopra), o null: in mare aperto non c'è */
async function carta(id, contorno) {
  if (!id || !s.elenco.mappe.includes(id)) return null;
  const chiave = `${id} ${contorno || ''}`;
  if (!carte.has(chiave)) {
    const una = async nome => { const meta = await fonte.dato(`mappe/${nome}.json`); return terreno(meta, await sciogli(await fonte.binario(`mappe/${meta.file}`))); };
    const sua = await una(id), attorno = contorno && s.elenco.mappe.includes(contorno) ? await una(contorno) : null, t = insieme(sua, attorno);
    const telo = m => ({ tela: dipingiTerreno({ meta: m, quota: t.quota }), rettangolo: m.rettangolo });
    carte.set(chiave, { t, sfondo: [...(attorno ? [telo(attorno.meta)] : []), telo(sua.meta)] });
  }
  return carte.get(chiave);
}
async function caricaMappa() {
  ({ t: s.mappa = null, sfondo: s.sfondo = null } = await carta(s.doc.ambiente?.mappa, s.doc.ambiente?.contorno) || {});
}

const risorse = () => ({ ...s.elenco, mappa: s.mappa?.meta, quota: s.mappa?.quota, velocita: t => velocita.get(t) });
const prendi = dove => dove.reduce((o, k) => o?.[k], s.doc);

function rileggi() {
  if (genereFile(s.doc) === 'missione') { tieniTutti(s.doc, s.tutti, risorse()); s.tutti = tutti(s.doc); }
  const l = leggi(s.doc, s.mappa?.meta);
  s.oggetti = l.oggetti; s.frecce = l.frecce;
  for (const f of s.frecce) f.sorgente = prendi(f.ondata);
  elenco(); scheda(); avvisi(); opzioni(); ridisegna();
  tastoSalva();
}

function tastoSalva() {
  $('#salva').textContent = perTutti() || !s.scrive ? 'Salva' : !s.bozza ? 'Salva come copia' : cambiata() ? 'Salva' : 'Salvato';
}

function ridisegna() {
  c.setTransform(devicePixelRatio, 0, 0, devicePixelRatio, 0, 0);
  disegna(c, vista, s);
}

function misura() {
  const r = tela.getBoundingClientRect();
  vista.larga = r.width; vista.alta = r.height;
  tela.width = r.width * devicePixelRatio; tela.height = r.height * devicePixelRatio;
}

function adatta() {
  const zona = parametri.get('zona')?.split(',').map(Number);
  const punti = s.oggetti.filter(o => !['area', 'punto', 'fumo'].includes(o.genere)).map(o => o.pos());
  if (zona) { [vista.cx, vista.cz] = zona; vista.k = Math.min(vista.larga, vista.alta) / (2 * zona[2]); }
  else if (punti.length) {
    const xs = punti.map(p => p[0]), zs = punti.map(p => p[1]);
    const [a, b, d, e] = [Math.min(...xs), Math.max(...xs), Math.min(...zs), Math.max(...zs)];
    vista.cx = (a + b) / 2; vista.cz = (d + e) / 2;
    vista.k = Math.min(vista.larga / (b - a + 5000), vista.alta / (e - d + 5000));
  }
  ridisegna();
}

// ---- modifiche ----
function segna() { s.prima.push(JSON.stringify(s.doc)); if (s.prima.length > 100) s.prima.shift(); s.gioco = null; }
function annulla() {
  if (!s.prima.length) return;
  s.doc = JSON.parse(s.prima.pop()); s.scelto = null; s.collega = null; s.gioco = null; s.tutti = null;
  caricaMappa().then(rileggi);
}

/** salva e ritorna il nome scritto, o null (e lo dice) */
async function scrivi(file, testo, nuovo) {
  try { return await fonte.salva(file, testo, nuovo); }
  catch (e) { messaggio('Non salvato: ' + e.message); return null; }
}
const cambiata = () => s.salvato !== s.testo || riscrivi(s.testo, documento()) !== s.testo 
  || !s.bozza && genereFile(s.doc) === 'missione' && (perTutti() ? JSON.stringify(riscritte()) !== s.aggiunteSalvate : aggiunte());
function bottoni() {
  const missione = genereFile(s.doc) === 'missione';
  $('#nuova').hidden = $('#campagne').hidden = !s.scrive || !s.elenco.modelli;
  $('#prova').hidden = !missione || !s.scrive;
  $('#copia').hidden = !s.scrive;
  $('#gioca').hidden = !fonte.gioca;
  $('#pubblica').hidden = !inRete() || !s.bozza || !s.scrive;
  $('#ritira').hidden = perTutti() ? !s.pubblicata : !inRete() || !s.bozza || !s.elenco.pubblicate?.[s.file];
  $('#ritira').textContent = perTutti() ? 'Torna all’originale' : 'Ritira';
}
/** vero se ciò che c'è sulla carta ora è salvato */
async function salva(eProva = true) {
  if (!s.scrive) { scarica(); return false; }
  if (perTutti()) return salvaPerTutti();
  if (!s.bozza) return copiaBozza(); // l'originale non si tocca mai: si salva accanto
  const testo = riscrivi(s.testo, documento());
  if (!await scrivi(s.file, testo)) return false;
  s.testo = s.salvato = testo; s.bozza = JSON.parse(testo); s.doc = contenuto(s.bozza);
  s.scelto = null; s.prima = [];
  messaggio(s.elenco.locale ? 'Salvato su questo dispositivo' : 'Salvato');
  rileggi();
  if (eProva && genereFile(s.doc) === 'missione') prova();
  return true;
}
/** ciò che di una bozza passa alle sue copie */
const eredita = () => Object.fromEntries(['nuova', 'campagna', 'capitolo', 'numero'].filter(k => s.bozza?.[k] !== undefined).map(k => [k, s.bozza[k]]));
/** l'involucro di una bozza; il sito vuole sempre una «missione», anche vuota quando dentro c'è uno scenario */
const bozzaNuova = (titolo, base, dentro) => ({ studio: 1, titolo, base, ...(dentro.scenario && { missione: {} }), ...dentro });
/** scrive una bozza nuova e la apre */
async function nuovaBozza(base, titolo, dentro, detto) {
  let file, n = 1;
  do file = `bozze/${base}-${n++}.json`; while (s.elenco.file.includes(file));
  file = await scrivi(file, JSON.stringify(bozzaNuova(titolo, base, dentro), null, 1) + '\n', true);
  if (!file) return false;
  s.elenco.file.unshift(file);
  (s.elenco.titoli ||= {})[file] = titolo;
  $('#file').prepend(opzioneFile(file));
  $('#file').value = file;
  await apri(file);
  messaggio(detto);
  return true;
}
/** una bozza con ciò che c'è adesso sulla carta */
async function copiaBozza() {
  const titolo = `Copia di ${s.bozza?.titolo || s.elenco.titoli?.[s.file] || s.base}`.slice(0, 80);
  const dove = { ...vista };
  if (!await nuovaBozza(s.base, titolo, { ...eredita(), [genereFile(s.doc) === 'missione' ? 'missione' : 'scenario']: s.doc, ...riscritte() }, 'Copia salvata: ora cambia quella.')) return false;
  Object.assign(vista, dove); ridisegna();
  return true;
}

// ---- una missione da zero (o una partita singola): dove, con che aereo, contro chi ----
const maiuscola = t => t.replaceAll('_', ' ').replace(/^./, c => c.toUpperCase());
const ORE = [[6, 'alba'], [9, 'mattina'], [12, 'mezzogiorno'], [16, 'pomeriggio'], [18.25, 'tramonto'], [22, 'notte']];
function finestraNuova(inCampagna = '') {
  const aerei = s.elenco.cat.aerei, di = id => aerei.find(a => a.id === id);
  const scelta = (nome, etichetta, valori, scelto) => {
    const e = crea('select', { name: nome }, ...valori.map(([v, t]) => new Option(t, v)));
    if (scelto !== undefined) e.value = scelto;
    return [crea('label', {}, crea('span', { textContent: etichetta }), e), e];
  };
  const [lMappa, mappa] = scelta('mappa', 'dove', Object.keys(s.elenco.modelli).map(m => [m, m === 'mare' ? 'Mare aperto' : maiuscola(m)]).sort((a, b) => a[1].localeCompare(b[1], 'it')), s.doc.ambiente?.mappa);
  const miei = Object.entries(s.elenco.piloti).map(([id]) => di(id)).filter(Boolean).map(a => [a.id, `${a.nome} (${PARTI[a.parte]})`]).sort((a, b) => a[1].localeCompare(b[1], 'it'));
  const [lAereo, aereo] = scelta('aereo', 'il tuo aereo', miei, s.elenco.piloti.f4f ? 'f4f' : undefined);
  const [lObiettivo, obiettivo] = scelta('obiettivo', 'che fare', [['abbatti', 'Abbattere gli aerei nemici']]);
  const [lNemico, nemico] = scelta('nemico', 'nemici', []);
  const [lNave, nave] = scelta('nave', 'la nave', []);
  const [lQuanti, quanti] = scelta('quanti', 'quanti', QUANTI_NEMICI.map(n => [n, n || 'nessuno']), 4);
  const [lBravura, bravura] = scelta('bravura', 'bravura', BRAVURA, 'normale');
  const [lGregari, gregari] = scelta('gregari', 'con te', [[0, 'nessuno'], [1, 'un gregario'], [2, 'due gregari'], [3, 'tre gregari']], 1);
  const [lOra, ora] = scelta('ora', 'ora', ORE, 9);
  const [lTempo, tempo] = scelta('tempo', 'tempo', TEMPO, .3);
  const nome = crea('input', { name: 'titolo', maxLength: 80, placeholder: 'facoltativo' });
  const campagna = crea('input', { name: 'campagna', maxLength: 60, placeholder: 'facoltativa', value: inCampagna });
  campagna.setAttribute('list', 'nuova-campagne');
  const esistenti = crea('datalist', { id: 'nuova-campagne' }, ...[...new Set((s.elenco.campagne || []).map(c => c.campagna).filter(Boolean))].map(x => crea('option', { value: x })));
  const chiudi = () => { dialogo.close(); dialogo.remove(); };
  const fai = crea('button', { type: 'submit', className: 'crea', textContent: 'Crea' });
  // la missione del gioco da cui si parte e la mappa su cui si gioca
  const sotto_mano = async () => {
    const base = s.elenco.modelli[mappa.value], modello = await fonte.dato(`campagna/missioni/${base}.json`), t = (await carta(modello.ambiente.mappa))?.t;
    return { base, modello, mappa: t?.meta, quota: t?.quota };
  };
  const riempi = (e, valori, preferito) => {
    const prima = e.value;
    e.replaceChildren(...valori.map(([v, t]) => new Option(t, v)));
    e.value = [prima, preferito, valori[0]?.[0]].find(v => valori.some(x => x[0] === v));
  };
  // nemici e navi seguono che cosa c'è da fare
  const nemici = () => {
    const parte = di(aereo.value).parte, fare = obiettivo.value;
    riempi(nemico, nemiciPer(fare, parte, s.elenco.cat).map(a => [a.id, `${a.nome} (${a.ruolo})`]), parte === 'usa' ? 'a6m' : 'f6f');
    lNave.hidden = fare !== 'nave' && fare !== 'affonda';
    const sua = fare === 'nave' ? parte : parte === 'usa' ? 'giappone' : 'usa';
    riempi(nave, [['', 'scegli il gioco'], ...s.elenco.cat.navi.filter(n => n.parte === sua).map(n => [n.id, `${maiuscola(n.id)} (${n.classe})`])], '');
    for (const o of quanti.options) o.hidden = o.disabled = o.value === '0' && !SENZA_NEMICI.includes(fare);
    if (quanti.selectedOptions[0]?.disabled) quanti.value = '4';
  };
  // su quella mappa e con quell'aereo non si può chiedere tutto
  let giro = 0;
  const obiettivi = async () => {
    const mio = ++giro;
    fai.disabled = true;
    const c = await sotto_mano();
    if (mio !== giro) return;
    riempi(obiettivo, obiettiviPer(aereo.value, c.modello, c.mappa, c.quota), 'abbatti');
    nemici();
    fai.disabled = false;
  };
  obiettivo.onchange = () => {
    nemici();
    // chi deve solo posarsi di solito è solo e senza nemici: si possono sempre rimettere
    const posa = obiettivo.value === 'atterra' || obiettivo.value === 'ponte';
    quanti.value = posa ? '0' : '4';
    gregari.value = posa ? '0' : '1';
  };
  aereo.onchange = mappa.onchange = () => obiettivi().catch(x => messaggio('Mappa non letta: ' + x.message));
  aereo.onchange();
  const modulo = crea('form', {}, crea('h2', { textContent: 'Missione nuova' }), lMappa, lAereo, lObiettivo, lNemico, lNave, lQuanti, lBravura, lGregari, lOra, lTempo,
    crea('label', {}, crea('span', { textContent: 'nome' }), nome),
    crea('label', {}, crea('span', { textContent: 'campagna' }), campagna), esistenti,
    crea('div', { className: 'riga' }, fai, crea('button', { type: 'button', textContent: 'Annulla', onclick: chiudi })));
  const dialogo = crea('dialog', { id: 'crea' }, modulo);
  modulo.onsubmit = async e => {
    e.preventDefault();
    if (cambiata() && !confirm('Le modifiche non salvate si perdono. Continuo?')) return;
    fai.disabled = true;
    try {
      const c = await sotto_mano();
      const scelte = { obiettivo: obiettivo.value, aereo: aereo.value, nemico: nemico.value, nave: nave.value, quanti: +quanti.value, bravura: bravura.value,
        gregari: +gregari.value, ora: +ora.value, tempo: +tempo.value, titolo: nome.value.trim(), mappa: c.mappa, quota: c.quota };
      const { doc, testi } = nuovaMissione(c.modello, scelte, s.elenco.cat);
      // in una campagna va in fondo
      const sua = campagna.value.trim().slice(0, 60), dove = sua ? postoNuovo(await leggiBozze(), sua) : null;
      chiudi();
      const fatta = await nuovaBozza(c.base, testi[`${c.base}.titolo`], conPosto({ nuova: true, missione: doc, testi }, dove), 'Missione pronta: cambia ciò che vuoi, poi «Gioca».');
      if (fatta && dove) (s.elenco.campagne ||= []).push(dove);
    } catch (x) { fai.disabled = false; messaggio('Non creata: ' + x.message); }
  };
  document.body.append(dialogo);
  dialogo.addEventListener('cancel', () => dialogo.remove());
  dialogo.showModal();
}
/** il controllo del gioco e la prova automatica */
async function prova() {
  s.gioco = { attesa: true }; avvisi();
  $('#controlli').open = true;
  s.gioco = await fonte.controlla(s.doc, s.base, { bozza: !!s.bozza, nuova: !!s.bozza?.nuova, ...riscritte() }).catch(e => ({ errori: [`Il controllo non è riuscito: ${e.message}`], avvisi: [], partite: [] }));
  avvisi();
}
/** uno scenario non ha la prova automatica: non si gioca né si pubblica se i controlli trovano errori */
const scenarioRotto = () => genereFile(s.doc) === 'battaglia' && controlla(s.doc, risorse()).some(a => a.grado === 'errore');
/** si salva ciò che si vede, e il gioco apre proprio quello */
async function gioca() {
  if (scenarioRotto()) { $('#controlli').open = true; return messaggio('Prima correggi gli errori.'); }
  if (s.bozza && cambiata() && !await salva(false)) return;
  if (!s.bozza && !perTutti() && cambiata() && !await copiaBozza()) return;   // la scena per tutti si prova senza salvarla
  const dentro = { [genereFile(s.doc) === 'missione' ? 'missione' : 'scenario']: s.doc, ...riscritte() };
  fonte.gioca(bozzaNuova(s.bozza?.titolo || s.elenco.titoli?.[s.file] || s.base, s.base, dentro));
}
/** la missione diventa un file della repo pubblica (regia/missioni/): la «chiave» dice che è sempre la stessa */
async function pubblica() {
  if (scenarioRotto()) { $('#controlli').open = true; return messaggio('Non pubblicata: prima correggi gli errori.'); }
  if (cambiata() && !await salva(false)) return;
  if (genereFile(s.doc) === 'missione') {
    await prova();
    if (s.gioco.errori.length) return messaggio('Non pubblicata: prima correggi gli errori.');
  }
  if (!s.bozza.chiave) {                       // alla prima pubblicazione; resta scritta nella bozza
    s.bozza.chiave = 'm' + adesso();
    if (!await salva(false)) { delete s.bozza.chiave; return; }
  }
  const file = s.file, doc = JSON.parse(s.testo);
  versoGitHub('missioni', `${doc.chiave}-${adesso()}`, JSON.stringify(doc), () => {
    s.online.set(doc.chiave, posto(doc));
    segnaPubblicata(file, true);
    messaggio('Su GitHub premi «Commit changes»: poi è nel gioco, in Campagna, tasto «Nuove».');
  });
}
function ritira() {
  if (perTutti()) return originale();
  const file = s.file, chiave = s.bozza.chiave;
  versoGitHub('missioni', `${chiave}-${adesso()}`, JSON.stringify({ studio: 1, chiave, via: true }), () => {
    s.online.delete(chiave);
    segnaPubblicata(file, false);
    messaggio('Su GitHub premi «Commit changes»: poi sparisce dal gioco.');
  });
}
function segnaPubblicata(file, si) {
  (s.elenco.pubblicate ||= {})[file] = si;
  const voce = [...$('#file').options].find(o => o.value === file);
  if (voce) voce.textContent = opzioneFile(file).textContent;
  bottoni();
}

// ---- le campagne (campagne.mjs) ----
/** le tue bozze con il loro posto; quella aperta com'è stata letta (rileggerla coprirebbe il lavoro fatto altrove); le illeggibili si saltano */
async function leggiBozze() {
  return (await Promise.all(s.elenco.file.filter(f => f.startsWith('bozze/')).map(async file => {
    try {
      const testo = file === s.file ? s.salvato : await fonte.testo(file), doc = JSON.parse(testo);
      if (!doc.studio || !genereFile(contenuto(doc))) return null;
      return { file, testo, doc, titolo: s.elenco.titoli?.[file] || doc.titolo || file, chiave: doc.chiave, ...posto(doc) };
    } catch { return null; }
  }))).filter(Boolean);
}
/** ciò che è pubblicato adesso (missioni.txt), e quali delle tue bozze sono */
async function leggiPubblicate() {
  if (!inRete()) return;
  s.online = new Map((await fonte.missioniPubblicate()).map(m => [m.chiave, posto(m)]));
  s.elenco.pubblicate = s.online.size ? Object.fromEntries((await leggiBozze()).filter(v => s.online.has(v.chiave)).map(v => [v.file, true])) : {};
}
/** scrive il nuovo posto nelle bozze cambiate; ritorna il passo dopo: se ne risentono missioni pubblicate, una sola conferma su GitHub */
async function salvaOrdine(cambiate, voci) {
  let riaprire = false;
  try {
    for (const v of cambiate) {
      await fonte.salva(v.file, riscrivi(v.testo, conPosto(v.doc, v)));
      riaprire ||= v.file === s.file;
    }
  } finally {                        // anche se una non si scrive, quella aperta va riletta com'è adesso
    if (riaprire) { const dove = { ...vista }; await apri(s.file); Object.assign(vista, dove); ridisegna(); }
  }
  s.elenco.campagne = voci.map(({ campagna, capitolo }) => ({ campagna, capitolo }));
  const ordine = fileOrdine(voci, s.online);
  if (!ordine) return () => messaggio('Ordine salvato.');
  return () => versoGitHub('missioni', `ordine-${adesso()}`, JSON.stringify(ordine), () => {
    for (const [chiave, dove] of Object.entries(ordine.ordine)) s.online.set(chiave, dove);
    messaggio('Su GitHub premi «Commit changes»: poi l’ordine vale anche nel gioco.');
  });
}
async function campagneTue() {
  if (s.bozza && cambiata() && !await salva(false)) return;
  finestraCampagne({ crea, voci: await leggiBozze(), online: s.online, salva: salvaOrdine, nuova: finestraNuova,
    vai: file => { $('#file').value = file; apri(file).catch(x => messaggio(`Non si apre: ${x.message}`)); } });
}
function scarica(testo = riscrivi(s.testo, documento())) {
  crea('a', { href: URL.createObjectURL(new Blob([testo], { type: 'application/json' })), download: s.file.split('/').pop() }).click();
}
let spegni;
const messaggio = t => { $('#messaggio').textContent = t; clearTimeout(spegni); spegni = setTimeout(() => $('#messaggio').textContent = '', 5000); };

// ---- la barra degli strumenti ----
const ICONE = {
  sposta: '<path d="M6 3l13 9-6 1-3 7z"/>', flotta: '<path d="M3 8h5l1-3 1 3h4M12 16h5l1-3 1 3h2M3 11h11l-2 3H5zM11 19h10l-2 3h-6z"/>',
  nave: '<path d="M3 14h18l-3 6H6zM8 14V9h7v5M11 9V5"/>', aeroporto: '<path d="M3 20L17 4l4 3L8 21zM7 8l4 4M12 3l1 4"/>',
  edificio: '<path d="M4 21V9l8-5 8 5v12zM9 21v-6h6v6"/>', cannone: '<path d="M4 20h16M8 20l2-6h4l2 6M12 14l6-9"/>',
  terra: '<path d="M3 16h18l-2 4H5zM7 16v-4h8v4M13 12l7-4"/>', caccia: '<path d="M12 3v18M3 12l9-2 9 2M8 20l4-2 4 2"/>',
  bombardieri: '<path d="M12 2v15M2 11l10-3 10 3M7 16l5-2 5 2"/><circle cx="12" cy="21" r="1.5"/>',
  partenza: '<path d="M12 3l3 6 6 1-4 5 1 6-6-3-6 3 1-6-4-5 6-1z"/>', punto: '<path d="M12 4v16M4 12h16"/>',
  tutto: '<path d="M12 2v20M2 12h20M12 2l-3 3M12 2l3 3M12 22l-3-3M12 22l3-3M2 12l3-3M2 12l3 3M22 12l-3-3M22 12l-3 3"/>', cancella: '<path d="M5 7h14M9 7V4h6v3M7 7l1 14h8l1-14"/>',
};
function barra() {
  const genere = genereFile(s.doc);
  $('#barra').replaceChildren(...STRUMENTI.filter(x => !x.solo || x.solo === genere).map(x => {
    const b = crea('button', { title: x.aiuto || x.nome, onclick: () => usa(x.id) });
    b.dataset.s = x.id;
    b.innerHTML = `<svg viewBox="0 0 24 24" aria-hidden="true">${ICONE[x.id]}</svg>`;
    b.append(crea('span', { textContent: x.nome }));
    return b;
  }));
}
/** sul telefono il pannello si allarga (testi, radio, filmato) e si richiude per tornare alla carta */
function pannello(grande) {
  document.body.classList.toggle('pannello', grande);
  $('#allarga').setAttribute('aria-expanded', grande);
  $('#allarga').textContent = grande ? '▼ Più spazio alla carta' : '▲ Più spazio al pannello';
}
$('#allarga').onclick = () => pannello(!document.body.classList.contains('pannello'));
// scrivendo, il pannello si allarga da sé: la tastiera copre il resto
document.querySelector('aside').addEventListener('focusin', e => { if (e.target.matches('textarea, input[type=text], input:not([type])')) pannello(true); });
function usa(id) {
  pannello(false);
  s.strumento = id;
  s.collega = id === 'bombardieri' ? { nuovo: true, da: [], bersagli: [], pos: null } : null;
  s.scelto = null;
  elenco(); scheda(); opzioni(); ridisegna();
}

/** le scelte dello strumento, con quelle di prima se valgono ancora */
function valoriDi(id) {
  const v = { parte: s.parte };
  for (const x of scelte(s.doc, id, s.parte, s.elenco.cat)) {
    const prima = s.opzioni[`${id} ${x.nome}`];
    // il compito, finché non lo si cambia, è quello naturale dell'aereo scelto
    const solito = x.nome === 'compito' && id === 'bombardieri' ? COMPITO_DI[s.elenco.cat.aerei.find(a => a.id === v.tipo)?.ruolo] : null;
    v[x.nome] = x.valori.some(([k]) => k === prima) ? prima : solito || x.valori[0]?.[0];
  }
  return v;
}

function opzioni() {
  mostraScelta();
  const dentro = $('#opzioni'), x = STRUMENTI.find(q => q.id === s.strumento);
  for (const b of $('#barra').children) b.classList.toggle('acceso', b.dataset.s === s.strumento);
  dentro.replaceChildren();
  dentro.hidden = s.strumento === 'sposta' && !s.collega;
  if (dentro.hidden) return;
  const pezzi = [], tasto = (testo, onclick, classe) => crea('button', { textContent: testo, onclick, className: classe || '' });
  if (!s.collega || s.collega.nuovo) {
    if (!['sposta', 'tutto', 'punto', 'cancella'].includes(x.id)) pezzi.push(...Object.entries(PARTI).map(([k, nome]) =>
      tasto(nome, () => { s.parte = k; if (s.collega) s.collega = { nuovo: true, da: [], bersagli: [], pos: null }; opzioni(); ridisegna(); }, `parte ${k}${s.parte === k ? ' acceso' : ''}`)));
    const v = valoriDi(x.id);
    for (const q of scelte(s.doc, x.id, s.parte, s.elenco.cat)) {
      const sel = crea('select', { onchange: e => { s.opzioni[`${x.id} ${q.nome}`] = e.target.value; if (q.nome === 'tipo') delete s.opzioni[`${x.id} compito`]; opzioni(); } }, ...q.valori.map(([k, scritta]) => new Option(scritta, k)));
      sel.value = v[q.nome];
      sel.setAttribute('aria-label', q.etichetta);
      pezzi.push(crea('label', {}, crea('small', { textContent: q.etichetta }), sel));
    }
  }
  const c = s.collega;
  if (c) {
    const missione = genereFile(s.doc) === 'missione';
    const aiuto = !c.nuovo ? 'Tocca per aggiungere o togliere, poi «Fatto».'
      : missione ? '1. Tocca il mare dove compaiono. 2. Tocca i bersagli nemici. 3. «Crea».' : '1. Tocca le tue portaerei o piste. 2. Tocca i bersagli nemici. 3. «Crea».';
    pezzi.splice(c.nuovo ? 2 : 0, 0, c.nuovo ? tasto('Crea', crea_attacco, 'crea') : tasto('Fatto', () => { s.collega = null; rileggi(); }, 'crea'));
    pezzi.push(crea('span', { className: 'aiuto', textContent: aiuto }));
    if (c.pos) pezzi.push(crea('span', { textContent: 'compaiono: segnato' }));
    if (c.da) pezzi.push(crea('span', { textContent: c.da.length ? `da: ${c.da.join(', ')}` : '' }));
    if (c.bersagli) pezzi.push(crea('span', { textContent: c.bersagli.length ? `bersagli: ${c.bersagli.join(', ')}` : '' }));
  } else pezzi.push(crea('span', { className: 'aiuto', textContent: x.aiuto }));
  dentro.append(...pezzi);
}

function crea_attacco() {
  const c = s.collega, prima = JSON.stringify(s.doc);
  const r = nuovoAttacco(s.doc, { ...valoriDi('bombardieri'), pos: c.pos }, c.da, c.bersagli, { cat: s.elenco.cat, mappa: s.mappa?.meta });
  if (r.no) return messaggio(r.no);
  s.prima.push(prima);
  s.collega = { nuovo: true, da: [], bersagli: [], pos: null };
  s.scelto = r.dati;
  rileggi();
  messaggio(`Creata: ${r.dati.id}${r.detto ? `. ${r.detto}` : ''}`);
}

function metti(x, z) {
  const prima = JSON.stringify(s.doc);
  const r = aggiungi(s.doc, s.strumento, valoriDi(s.strumento), [x, z], { cat: s.elenco.cat, mappa: s.mappa?.meta, quota: s.mappa?.quota });
  if (r.no) return messaggio(r.no);
  s.prima.push(prima);
  s.scelto = r.dati;
  rileggi();
  if (r.detto) messaggio(r.detto);
}

/** tutta la partita in un altro posto: chi gioca comincia dove si è toccato */
function portaTutto(verso) {
  const pista = pistaUsata(s.doc, s.mappa?.meta), io = s.oggetti.find(o => o.genere === 'partenza');
  if (pista || !io) return messaggio(pista ? `Questa partita usa la pista ${pista.replaceAll('_', ' ')}: sta dove sta la pista.` : 'Prima metti la tua partenza.');
  segna();
  const km = spostaTutto(s.doc, io.pos(), verso, s.mappa?.quota) / 1000;
  usa('sposta'); rileggi(); adatta();
  messaggio(`Tutta la partita spostata di ${km.toFixed(1)} km. Guarda i «Controlli»: dicono chi è finito a terra o in acqua.`);
}

/** un tocco mentre si scelgono partenze e bersagli */
function collegaTocco(X, Y) {
  const c = s.collega, parte = c.nuovo ? s.parte : c.parte;
  const o = sotto(X, Y) || pistaSotto(X, Y);
  const ruolo = o && ruoloNelCollegamento(o, parte);
  const lista = ruolo && c[ruolo];
  if (!lista) {
    if (c.nuovo && genereFile(s.doc) === 'missione' && !o) { c.pos = mondo(X, Y).map(Math.round); opzioni(); ridisegna(); }
    else messaggio(o ? 'Quello non va bene: scegli le tue portaerei o piste, e bersagli nemici.' : 'Tocca una nave, un edificio o una pista.');
    return;
  }
  const nome = o.genere === 'pista' ? o.nome : o.dati.id, i = lista.indexOf(nome);
  if (i < 0) lista.push(nome); else lista.splice(i, 1);
  opzioni(); ridisegna();
}

function pistaSotto(X, Y) {
  const [x, z] = mondo(X, Y);
  for (const p of s.mappa?.meta.piste || []) {
    const [dx, dz] = p.direzione, t = Math.max(-p.lunghezza / 2, Math.min(p.lunghezza / 2, (x - p.centro[0]) * dx + (z - p.centro[1]) * dz));
    if (Math.hypot(x - p.centro[0] - dx * t, z - p.centro[1] - dz * t) * vista.k < 14) return { genere: 'pista', nome: p.nome, parte: '', dati: { id: p.nome }, pos: () => p.centro };
  }
  return null;
}

// ---- copiare, togliere ----
/** il contenitore (lista o tabella) e la chiave di un oggetto, ovunque sia */
function dovEsta(dati, radice = s.doc) {
  for (const [k, v] of Object.entries(radice)) {
    if (v === dati) return [radice, k];
    if (v && typeof v === 'object') { const r = dovEsta(dati, v); if (r) return r; }
  }
  return null;
}

/** un punto con nome serve finché qualcuno lo scrive: ronde, sbarchi, ma anche ricognizioni, ingressi al largo e piste */
const usaIlPunto = nome => {
  const cita = v => v === nome || !!v && typeof v === 'object' && Object.values(v).some(cita);
  return Object.entries(s.doc).some(([k, v]) => !['punti', 'id', 'luogo', 'ambiente'].includes(k) && cita(v));
};

function togli() {
  const posto = s.scelto && dovEsta(s.scelto);
  if (!posto) return;
  segna();
  const [in_, k] = posto;
  if (Array.isArray(in_)) in_.splice(+k, 1);
  else if (in_ === s.doc.punti && usaIlPunto(k)) { s.prima.pop(); return messaggio(`Il punto «${k}» serve ancora a qualcuno.`); }
  else delete in_[k];
  // una flotta si porta via le sue navi: chi nominava lei o loro non deve restare appeso
  const spariti = sciogliRiferimenti(s.doc, new Set([s.scelto, ...(s.scelto.navi || [])].map(x => x.id).filter(Boolean)));
  // un reparto o una ronda si porta via il suo punto, se non serve ad altri
  for (const p of [s.scelto.punto, s.scelto.dove]) if (p && s.doc.punti?.[p] && !usaIlPunto(p)) delete s.doc.punti[p];
  s.scelto = null; rileggi();
  if (spariti.length) messaggio(`Spariti anche, perché senza più bersaglio o partenza: ${spariti.join(', ')}. «Annulla» li rimette.`);
}

function copia() {
  const posto = s.scelto && dovEsta(s.scelto);
  if (!posto || !Array.isArray(posto[0]) || !s.scelto.id) return;
  segna();
  const nuovo = JSON.parse(JSON.stringify(s.scelto));
  nuovo.id = nuovoId(s.doc, s.scelto.id);
  posto[0].splice(+posto[1] + 1, 0, nuovo);
  s.scelto = nuovo;
  rileggi();
  const o = s.oggetti.find(q => q.dati === nuovo);
  if (o) { const [x, z] = o.pos(); o.sposta(x + 250, z + 250); rileggi(); }
}

// ---- la scelta ----
// il nome di ciò che è scelto e il tasto per toglierlo, sopra la carta: sul telefono il pannello è più in basso
const barraScelta = crea('div', { id: 'scelta', hidden: true });
$('#centro').append(barraScelta);
function mostraScelta() {
  const d = s.scelto;
  barraScelta.hidden = !d || s.strumento !== 'sposta' || !!s.collega;
  if (barraScelta.hidden) return;
  const o = s.oggetti.find(q => q.dati === d), posto = dovEsta(d);
  barraScelta.replaceChildren(crea('span', { textContent: o ? `${o.nome || d.id || posto?.[1]}: trascinalo` : d.id || posto?.[1] || '' }),
    ...(d.id && Array.isArray(posto?.[0]) ? [crea('button', { textContent: 'Copia', onclick: copia })] : []),
    crea('button', { textContent: 'Togli', onclick: togli }));
}

// ---- il pannello ----
function elenco() {
  const dentro = $('#elenco');
  dentro.replaceChildren();
  const voce = (dati, nome, parte, nota) => dentro.append(crea('button', {
    className: 'voce' + (s.scelto === dati ? ' scelta' : ''),
    onclick: () => { s.scelto = dati; const o = s.oggetti.find(q => q.dati === dati); if (o) { [vista.cx, vista.cz] = o.pos(); } elenco(); scheda(); ridisegna(); },
  }, crea('i', { style: `background:${colore(parte)}` }), crea('span', { textContent: nome }), crea('small', { textContent: nota || '' })));
  const titolo = t => dentro.append(crea('h3', { textContent: t }));
  if (genereFile(s.doc) === 'battaglia') {
    titolo('Ondate');
    for (const t of tempi(s.doc, risorse()))
      voce(s.doc.ondate[t.parte].giro.find(w => w.id === t.id), t.id, t.parte, `${t.tipo} · ${t.km} km · ${t.minuti} min`);
  }
  for (const [genere, nome] of [['flotta', 'Flotte'], ['nave', 'Navi'], ['partenza', 'Chi gioca'], ['aereo', 'Aerei'], ['ronda', 'Ronde'], ['edificio', 'Edifici'], ['cannone', 'Cannoni'], ['terra', 'A terra'], ['fumo', 'Fumi'], ['punto', 'Punti'], ['area', 'Area']]) {
    const sue = s.oggetti.filter(o => o.genere === genere);
    if (sue.length) titolo(`${nome} (${sue.length})`);
    for (const o of sue) voce(o.dati, o.nome, o.parte, o.tipo);
  }
}

function scheda() {
  mostraScelta();
  const dentro = $('#scheda');
  dentro.replaceChildren();
  const d = s.scelto;
  if (!d) {
    dentro.append(crea('p', { className: 'muto', textContent: 'Tocca un oggetto, o la freccia di un attacco, per sceglierlo; poi trascinalo per spostarlo. Trascina il mare per girare la carta.' }));
    if (genereFile(s.doc) === 'missione') impostazioni(dentro);
    else if (genereFile(s.doc) === 'battaglia') cieloScena(dentro);
    if (perTutti()) dentro.append(crea('p', { className: 'muto', textContent: `«Salva» pubblica ${genereFile(s.doc) === 'missione' ? 'questa missione' : 'la Battaglia aperta'} per chi la gioca, con un passaggio su GitHub. «Torna all’originale» annulla; «Copia» ne fa una tua.` }));
    return;
  }
  const o = s.oggetti.find(q => q.dati === d);
  const chiavi = Array.isArray(d) ? null : Object.keys(d);
  const posto = dovEsta(d);
  dentro.append(crea('h2', { textContent: o?.nome || d.nome || d.id || posto?.[1] || '' }));
  if (o) {
    const [x, z] = o.pos();
    dentro.append(crea('p', { className: 'muto', textContent: `est ${Math.round(x)} · sud ${Math.round(z)}${s.mappa ? ` · quota ${Math.round(s.mappa.quota(x, z))} m` : ''}${o.punto ? ` · sta sul punto «${o.punto}»` : ''}${o.legato ? ` · ${o.legato}` : ''}` }));
  }
  const onda = ondataDi(d), gruppo = o?.genere === 'aereo' && genereFile(s.doc) === 'missione';
  const menu = {
    compito: onda ? COMPITI.ondata : o?.genere === 'flotta' ? COMPITI.flotta : o?.genere === 'terra' ? COMPITI.terra : null,
    cosa: ['carro', 'jeep', 'sbarco'], parte: Object.keys(PARTI), brucia: ['medio', 'nero', 'bianco'], contro: ['navi', 'stazioni', 'aeroporto'],
    classe: ['portaerei', 'corazzata', 'incrociatore', 'cacciatorpediniere', 'trasporto', 'petroliera', 'sommergibile', 'idrovolante'],
  };
  if (gruppo && d.compito) {
    const sel = crea('select', { onchange: e => { segna(); d.compito = compitoNuovo(s.doc, e.target.value, d.compito, o.pos()); rileggi(); } }, ...COMPITI.gruppo.map(x => new Option(x, x)));
    sel.value = d.compito.tipo;
    dentro.append(crea('label', {}, crea('span', { textContent: 'fa' }), sel));
  }
  if (onda || (d.dove && Array.isArray(d.da)) || (gruppo && d.compito?.bersagli)) dentro.append(crea('button', { textContent: 'Scegli sulla carta', onclick: () => {
    segna();
    s.collega = { nuovo: false, parte: onda || d.parte, da: onda ? (d.da ||= []) : d.dove ? d.da : null, bersagli: onda ? (d.bersagli ||= []) : gruppo ? d.compito.bersagli : null };
    opzioni(); ridisegna();
  } }));
  if (chiavi) for (const k of chiavi) {
    const v = d[k];
    if (k === 'navi') continue;
    const semplice = v === null || typeof v !== 'object';
    if (menu[k] && typeof v === 'string') {
      const sel = crea('select', { onchange: () => {
        segna(); d[k] = sel.value;
        if (k === 'compito' && onda) { const c = carico(sel.value, onda); if (c) d.carico = c; else delete d.carico; }
        rileggi();
      } }, ...[...new Set([v, ...menu[k]])].map(x => new Option(x, x)));
      sel.value = v;
      dentro.append(crea('label', {}, crea('span', { textContent: k }), sel));
      continue;
    }
    const campo = crea(semplice ? 'input' : 'textarea', semplice ? { type: typeof v === 'number' ? 'number' : typeof v === 'boolean' ? 'checkbox' : 'text', step: 'any' } : { rows: Math.min(8, Math.ceil(JSON.stringify(v).length / 34)) });
    if (typeof v === 'boolean') campo.checked = v;
    else campo.value = semplice ? v : JSON.stringify(v);
    if (k === 'tipo') campo.setAttribute('list', o?.genere === 'nave' ? 'navi' : o?.genere === 'edificio' ? 'edifici' : 'aerei');
    if (k === 'arma') campo.setAttribute('list', 'armi');
    campo.onchange = () => {
      let nuovo;
      try { nuovo = !semplice ? JSON.parse(campo.value) : typeof v === 'boolean' ? campo.checked : typeof v === 'number' ? Number(campo.value) : campo.value; }
      catch { campo.classList.add('sbagliato'); return; }
      segna(); d[k] = nuovo; rileggi();
    };
    dentro.append(crea('label', {}, crea('span', { textContent: k }), campo));
  }
  dentro.append(crea('div', { className: 'riga' }, crea('button', { textContent: 'Copia', onclick: copia }), crea('button', { textContent: 'Togli', onclick: togli })));
}

/** senza niente di scelto: come si chiama la missione e com'è fatta (ora, tempo, nemici, mappa) */
function impostazioni(dentro) {
  if (s.bozza) dentro.append(crea('label', {}, crea('span', { textContent: 'titolo' }),
    crea('input', { id: 'titolo', maxLength: 80, value: s.bozza.titolo, onchange: e => {
      const scritto = e.target.value.trim();
      s.bozza.titolo = scritto || s.bozza.titolo; s.elenco.titoli[s.file] = s.bozza.titolo; $('#file').selectedOptions[0].textContent = opzioneFile(s.file).textContent;
      if (scritto && s.parole?.[`${s.base}.titolo`]) s.testi[`${s.base}.titolo`] = scritto; // il nome scelto è anche il titolo nel gioco
      tastoSalva();
    } })));
  else if (s.scrive) dentro.append(crea('p', { className: 'muto', textContent: 'Questa è una missione del gioco e resta com’è: ciò che cambi si salva in una copia.' }));
  if (s.bozza && genereFile(s.doc) === 'missione') campagne(dentro);
  if (genereFile(s.doc) === 'missione') obiettivi(dentro);
  dentro.append(crea('h3', { textContent: 'La missione' }));
  for (const i of IMPOSTAZIONI) if (!i.se || i.se(s.doc)) impostazione(dentro, i);
  parole(dentro);
  if (genereFile(s.doc) === 'missione') { radio(dentro); filmato(dentro); }
}

/** una voce di regole.mjs col suo campo; l'ora è un cursore col disegno del cielo, che segue il dito */
function impostazione(dentro, i) {
  const metti = async v => { segna(); i.metti(s.doc, v, s.origine); if (i.id === 'mappa') await caricaMappa(); rileggi(); };
  let campo;
  if (i.tipo === 'scelta') {
    const valori = typeof i.valori === 'function' ? i.valori(s.elenco.mappe) : i.valori;
    campo = crea('select', { onchange: e => metti(e.target.value) }, ...valori.map(([v, t]) => new Option(t, v)));
  } else campo = crea('input', { type: i.id === 'ora' ? 'range' : 'number', min: i.min, max: i.max, step: i.passo, onchange: e => { if (e.target.value !== '') metti(Math.min(i.max, Math.max(i.min, +e.target.value))); } });
  campo.value = i.leggi(s.doc, s.origine);
  campo.dataset.i = i.id;
  dentro.append(crea('label', {}, crea('span', { textContent: i.nome }), campo));
  if (i.id !== 'ora' || !s.doc.ambiente.data) return;
  const cielo = crea('figure', { id: 'cielo' });
  const mostra = ora => { const d = disegnoCielo({ ...s.doc.ambiente, ora }); cielo.innerHTML = d.svg; cielo.append(crea('figcaption', { className: 'muto', textContent: d.riga })); };
  campo.oninput = e => mostra(+e.target.value);
  mostra(s.doc.ambiente.ora);
  dentro.append(cielo);
}

/** ora, sole e tempo di una battaglia: le stesse voci delle missioni */
function cieloScena(dentro) {
  dentro.append(crea('h3', { textContent: 'Cielo e tempo' }));
  for (const i of IMPOSTAZIONI.filter(i => ['ora', 'tempo', 'foschia', 'vento_nodi', 'vento_da'].includes(i.id))) impostazione(dentro, i);
  dentro.append(crea('p', { className: 'muto', textContent: 'Premi «Gioca» per vederlo in volo.' }));
}

/** dove sta nelle tue campagne: nel menu del gioco le missioni si raccolgono per campagna e capitolo, in ordine di numero */
function campagne(dentro) {
  const nomi = k => [...new Set((s.elenco.campagne || []).map(c => c[k]).filter(Boolean))];
  dentro.append(crea('h3', { textContent: 'La tua campagna' }));
  for (const [chiave, nome, tipo] of [['campagna', 'campagna', 'text'], ['capitolo', 'capitolo', 'text'], ['numero', 'numero', 'number']]) {
    const e = crea('input', { type: tipo, maxLength: 60, min: 1, max: 99, value: s.bozza[chiave] ?? '' });
    e.dataset.c = chiave;
    if (tipo === 'text') { e.setAttribute('list', `elenco-${chiave}`); dentro.append(crea('datalist', { id: `elenco-${chiave}` }, ...nomi(chiave).map(x => crea('option', { value: x })))); }
    e.onchange = () => {
      const v = tipo === 'number' ? Math.min(99, Math.max(1, Math.round(+e.value))) || 0 : e.value.trim().slice(0, 60);
      if (v) s.bozza[chiave] = v; else delete s.bozza[chiave];
      e.value = s.bozza[chiave] ?? '';
      tastoSalva();
    };
    dentro.append(crea('label', {}, crea('span', { textContent: nome }), e));
  }
}

/** ciò che si legge nel gioco: luogo, briefing, obiettivi e stelle. Cambiare un campo non ridisegna il pannello: il fuoco resta */
function parole(dentro) {
  if (!s.parole) return;
  dentro.append(crea('h3', { textContent: 'Le parole' }));
  const campo = (chiave, nome, righe) => {
    const originale = s.parole[chiave];
    if (!originale) return;
    const elenco = chiave.endsWith('.briefing');
    const del_gioco = (originale.frasi || [originale]).map(f => f.it).join('\n');
    const e = crea(righe > 1 ? 'textarea' : 'input', { rows: righe, maxLength: elenco ? 3600 : 300 });
    e.dataset.t = chiave;
    e.value = [s.testi[chiave] ?? del_gioco].flat().join('\n');
    e.onchange = () => {
      const scritte = (elenco ? e.value.split('\n') : [e.value.replace(/\s+/g, ' ')]).map(x => x.trim().slice(0, 300)).filter(Boolean).slice(0, 12);
      // in una missione nuova le parole sono tutte tue: svuotare un campo lo lascia com'era
      if (s.bozza?.nuova ? !scritte.length : !scritte.length || scritte.join('\n') === del_gioco) { if (!s.bozza?.nuova) delete s.testi[chiave]; }
      else s.testi[chiave] = elenco ? scritte : scritte[0];
      e.value = [s.testi[chiave] ?? del_gioco].flat().join('\n');
      tastoSalva();
    };
    dentro.append(crea('label', { className: 'parole' }, crea('span', { textContent: nome }), e));
  };
  campo(`${s.base}.luogo`, 'luogo e ora', 1);
  campo(`${s.base}.briefing`, 'briefing, una frase per riga', 7);
  (s.doc.stelle || []).forEach((st, i) => campo(st.testo, `stella ${i + 1}`, 1));
  dentro.append(crea('p', { className: 'muto', textContent: 'Un briefing riscritto si legge e basta: la voce registrata diceva altro.' }));
}

/** un pezzo del pannello che si apre e si chiude, e resta com'era quando il pannello si ridisegna */
const cassetto = (id, titolo) => crea('details', { open: !!s.aperti[id], ontoggle: e => { s.aperti[id] = e.target.open; } }, crea('summary', { textContent: titolo }));
const scegliFra = (voci, valore, cambia, dati = {}) => {
  const sel = crea('select', { onchange: e => cambia(e.target.value) }, ...voci.map(([v, t]) => new Option(t, v)));
  sel.value = valore;
  Object.assign(sel.dataset, dati);
  return sel;
};
const riga = (nome, campo) => crea('label', {}, crea('span', { textContent: nome }), campo);
/** che cosa si deve fare in questa partita: il primo obiettivo c'è sempre, gli altri si aggiungono e si tolgono */
function obiettivi(dentro) {
  const r = risorse(), l = s.doc.obiettivi, voci = possibili(s.doc, r.mappa);
  s.aperti.obiettivi ??= true;
  const pezzo = cassetto('obiettivi', 'Gli obiettivi');
  pezzo.id = 'obiettivi';
  const dice = o => s.testi[o.testo] ?? s.parole?.[o.testo]?.it ?? '';
  l.forEach((o, i) => {
    const ora = riconosci(s.doc, o, r), t = ora && TIPI[ora.tipo];
    // cambiando che cosa si fa cambiano anche le parole; le tue restano se cambia solo il bersaglio
    const cambia = scelta => {
      const mie = ora && scelta.tipo === ora.tipo && dice(o) !== TIPI[ora.tipo].frase(s.doc, ora);
      segna();
      const frase = scriviObiettivo(s.doc, o, scelta, r);
      if (!mie) s.testi[o.testo] = frase;
      rileggi();
    };
    const parole = crea('textarea', { rows: 2, maxLength: 300, value: dice(o), onchange: e => {
      const x = e.target.value.replace(/\s+/g, ' ').trim(), del_gioco = !s.bozza?.nuova && s.parole?.[o.testo]?.it;
      if (del_gioco && (!x || x === del_gioco)) delete s.testi[o.testo]; else if (x) s.testi[o.testo] = x;
      e.target.value = dice(o); tastoSalva();
    } });
    parole.dataset.t = o.testo;
    const blocco = crea('fieldset', {}, crea('legend', { textContent: o.genere === 'principale' ? 'Per vincere' : `Obiettivo ${i + 1}` }),
      riga('che cosa', scegliFra([...(ora ? [] : [['', 'come in origine']]), ...voci], ora?.tipo || '', v => v && cambia({ tipo: v }), { obiettivo: i })));
    if (t) blocco.append(riga('chi o dove', scegliFra(t.chi(s.doc, r.mappa), ora.chi, v => cambia({ ...ora, chi: v }), { chiobiettivo: i })));
    if (t?.numero) blocco.append(riga(t.numero.nome, crea('input', { type: 'number', min: t.numero.da, max: t.numero.a, value: ora.n, onchange: e => { if (e.target.value !== '') cambia({ ...ora, n: +e.target.value }); } })));
    blocco.append(crea('label', { className: 'parole' }, crea('span', { textContent: 'che cosa legge chi gioca' }), parole));
    if (o.genere !== 'principale') blocco.append(
      riga('serve per vincere', crea('input', { type: 'checkbox', checked: serve(s.doc, o.id), onchange: e => { segna(); metti_serve(s.doc, o.id, e.target.checked); rileggi(); } })),
      crea('button', { textContent: 'Togli l’obiettivo', onclick: () => {
        segna();
        if (togliObiettivo(s.doc, o)) return rileggi();
        s.prima.pop(); messaggio('Una frase alla radio, una stella o un altro obiettivo aspettano questo: cambia prima quelli.');
      } }));
    pezzo.append(blocco);
  });
  pezzo.append(crea('button', { id: 'obiettivo', textContent: 'Aggiungi un obiettivo', onclick: () => {
    segna();
    const nuovo = aggiungiObiettivo(s.doc, s.base, s.testi, r);
    if (!nuovo) { s.prima.pop(); return messaggio('Non si può: gli obiettivi sono già tanti, o sulla carta non c’è ancora niente da abbattere, difendere o raggiungere.'); }
    s.testi[nuovo.o.testo] = nuovo.frase;
    rileggi();
  } }), crea('p', { className: 'muto', textContent: 'Nemici, navi, edifici e punti si mettono dalla barra: appena ci sono, qui si possono scegliere. «Sposta tutto» porta la partita in un altro punto della mappa.' }));
  dentro.append(pezzo);
}

/** la radio: le frasi della missione da riscrivere e quelle tue, col momento in cui si sentono */
function radio(dentro) {
  if (!s.parole) return;
  const pezzo = cassetto('radio', 'La radio');
  pezzo.id = 'radio';
  const voci = Object.keys(s.voci).map(v => [v, chiParla(s.voci, v)]);
  const scritta = (nome, valore, dati, cambia) => {
    const e = crea('textarea', { rows: 2, maxLength: 200, value: valore, onchange: () => { e.value = cambia(corta(e.value)); tastoSalva(); } });
    Object.assign(e.dataset, dati);
    return crea('label', { className: 'parole' }, crea('span', { textContent: nome }), e);
  };
  for (const { chiave, innesco } of mie(s.doc)) {
    const r = s.radio[chiave] ||= { voce: voci[0]?.[0], testo: '' }, se = innesco.se, n = chiave.split('.').pop();
    const ancora = () => { rileggi(); tastoSalva(); };
    const numero = (nome, campo, min, max) => riga(nome, crea('input', { type: 'number', min, max, value: se[campo], onchange: e => {
      if (e.target.value === '') return;
      segna(); se[campo] = Math.min(max, Math.max(min, Math.round(+e.target.value))); ancora();
    } }));
    const blocco = crea('fieldset', {},
      scritta('la tua frase', r.testo, { frase: n }, t => (r.testo = t || r.testo)),
      riga('chi parla', scegliFra(voci, r.voce, v => { r.voce = v; tastoSalva(); }, { voce: n })),
      riga('quando', scegliFra(quandi(s.doc).map(q => [q, QUANDI[q]]), se.tipo, v => { segna(); innesco.se = seNuovo(s.doc, v); ancora(); }, { quando: n })));
    if (se.tipo === 'tempo') blocco.append(numero('secondi', 'secondi', 0, 900));
    if (se.tipo === 'abbattuti') blocco.append(numero('quanti', 'almeno', 1, 60));
    if (se.tipo === 'distanza') blocco.append(riga('vicino a', scegliFra(posti(s.doc), se.b, v => { segna(); se.b = v; ancora(); })), numero('a metri', 'sotto_m', 100, 20000));
    if (se.tipo === 'obiettivo') blocco.append(
      riga('obiettivo', scegliFra(s.doc.obiettivi.map((o, i) => [o.id, (s.testi[o.testo] || s.parole[o.testo]?.it || `obiettivo ${i + 1}`).slice(0, 60)]), se.id, v => { segna(); se.id = v; ancora(); })),
      riga('se', scegliFra([['riuscito', 'riesce'], ['fallito', 'fallisce']], se.stato, v => { segna(); se.stato = v; ancora(); })));
    blocco.append(crea('button', { textContent: 'Togli la frase', onclick: () => { segna(); togliFrase(s.doc, chiave); delete s.radio[chiave]; ancora(); } }));
    pezzo.append(blocco);
  }
  pezzo.append(crea('button', { id: 'frase', textContent: 'Aggiungi una frase', disabled: !voci.length, onclick: () => {
    segna();
    if (!nuovaFrase(s.doc, s.base, s.radio, voci[0][0])) messaggio('Le frasi tue sono già tante.');
    s.aperti.radio = true; rileggi(); tastoSalva();
  } }), crea('p', { className: 'muto', textContent: `Al massimo ${PAROLE_AL_MASSIMO} parole. Le frasi tue o riscritte si leggono in basso, senza voce.` }));
  for (const { chiave, quando } of delGioco(s.doc)) {
    const originale = s.parole[chiave];
    if (!originale) continue;
    const del_gioco = (originale.frasi || [originale]).map(f => f.it).join(' ');
    pezzo.append(scritta(`${chiParla(s.voci, originale.voce)}, ${quando}`, s.testi[chiave] ?? del_gioco, { t: chiave }, t => {
      if (!t || t === del_gioco) delete s.testi[chiave]; else s.testi[chiave] = t;
      return s.testi[chiave] ?? del_gioco;
    }));
  }
  dentro.append(pezzo);
}
/** il filmato d'apertura: nessuno, quello della missione, o le riprese scelte qui */
function filmato(dentro) {
  const pezzo = cassetto('filmato', 'Il filmato d’apertura'), f = s.apertura;
  pezzo.id = 'filmato';
  const ancora = () => { s.gioco = null; s.aperti.filmato = true; rileggi(); tastoSalva(); };
  pezzo.append(riga('filmato', scegliFra([['', 'Nessuno'], ...(s.filmato || f === 'originale' ? [['originale', 'Quello della missione']] : []), ['mio', 'Scelgo io le riprese']],
    f === 'originale' ? f : f ? 'mio' : '', v => { s.apertura = v === 'mio' ? { riprese: [{ tipo: 'giro', chi: 'giocatore', s: 3 }] } : v || null; ancora(); }, { filmato: 'scelta' })));
  if (f?.riprese) {
    const chi = soggetti(s.doc).map(x => [x.chi, x.nome]);
    f.riprese.forEach((r, i) => pezzo.append(crea('fieldset', {},
      riga(`ripresa ${i + 1}`, scegliFra(Object.entries(RIPRESE).map(([id, x]) => [id, x.nome]), r.tipo, v => { r.tipo = v; ancora(); }, { ripresa: i })),
      riga('di chi', scegliFra(chi, chi.some(x => x[0] === r.chi) ? r.chi : 'giocatore', v => { r.chi = v; ancora(); }, { chi: i })),
      riga('secondi', crea('input', { type: 'number', min: SECONDI[0], max: SECONDI[1], step: 0.5, value: r.s, onchange: e => { r.s = Math.min(SECONDI[1], Math.max(SECONDI[0], +e.target.value || r.s)); ancora(); } })),
      crea('button', { textContent: 'Togli la ripresa', onclick: () => { f.riprese.splice(i, 1); ancora(); } }))));
    pezzo.append(crea('button', { id: 'ripresa', textContent: 'Aggiungi una ripresa', disabled: f.riprese.length >= RIPRESE_AL_MASSIMO, onclick: () => { f.riprese.push({ tipo: 'accanto', chi: 'giocatore', s: 3 }); ancora(); } }),
      crea('p', { className: 'muto', textContent: `In tutto ${durata(f.riprese)} secondi. Finisce sempre sul tuo aereo, e passa ai comandi.` }));
  }
  dentro.append(pezzo);
}

/** se è un'ondata, di che parte */
const ondataDi = d => Object.entries(s.doc.ondate || {}).find(([, l]) => (l.giro || []).includes(d))?.[0];

function avvisi() {
  const g = s.gioco;
  const l = [...controlla(s.doc, risorse()), ...(genereFile(s.doc) === 'missione' ? appesi(s.doc) : []).map(testo => ({ grado: 'errore', testo })), ...(g?.errori || []).map(testo => ({ grado: 'errore', testo })), ...(g?.avvisi || []).map(t => ({ grado: 'avviso', testo: `Prova automatica: ${t}` }))];
  $('#conta').textContent = g?.attesa ? 'sto provando…' : l.length ? `${l.length} da guardare` : g ? 'provata, tutto in ordine' : 'tutto in ordine';
  $('#avvisi').replaceChildren(...l.map(a => crea('p', { className: a.grado, textContent: a.testo })),
    ...(g?.partite || []).map(testo => crea('p', { className: 'partita', textContent: testo })));
}

// ---- mouse e dita ----
const mondo = (X, Y) => [vista.cx + (X - vista.larga / 2) / vista.k, vista.cz + (Y - vista.alta / 2) / vista.k];
function sotto(X, Y, raggio = 16) {
  let meglio = null, vicino = raggio;
  for (const o of s.oggetti) {
    if (s.strati[o.genere] === false || o.genere === 'area') continue;
    const [x, z] = o.pos();
    let px = vista.larga / 2 + (x - vista.cx) * vista.k, py = vista.alta / 2 + (z - vista.cz) * vista.k;
    if (o.genere === 'ronda') py -= 12;
    // a parità di distanza vince la nave sulla flotta, l'oggetto sul punto
    const q = Math.hypot(px - X, py - Y) + (o.genere === 'punto' ? 6 : o.genere === 'flotta' ? 3 : 0) - (o.dati === s.scelto ? 8 : 0);
    if (q < vicino) { vicino = q; meglio = o; }
  }
  return meglio;
}

/** un'ondata di aerei si tocca sulla sua freccia: dalla carta non c'è altro modo di sceglierla */
function frecciaSotto(X, Y, raggio) {
  if (s.strati.frecce === false) return null;
  let meglio = null, vicino = raggio;
  const schermo = ([x, z]) => [vista.larga / 2 + (x - vista.cx) * vista.k, vista.alta / 2 + (z - vista.cz) * vista.k];
  for (const { sorgente, tratti } of frecceViste(s)) {
    if (!sorgente?.bersagli) continue;
    for (const f of tratti) {
      const [ax, ay] = schermo(f.da), [bx, by] = schermo(f.a), lungo = (bx - ax) ** 2 + (by - ay) ** 2 || 1;
      const t = Math.max(0, Math.min(1, ((X - ax) * (bx - ax) + (Y - ay) * (by - ay)) / lungo)), q = Math.hypot(ax + t * (bx - ax) - X, ay + t * (by - ay) - Y);
      if (q < vicino) { vicino = q; meglio = { genere: 'ondata', dati: sorgente }; }
    }
  }
  return meglio;
}

const dita = new Map();
let presa = null;
// il dito copre più di una freccia del mouse: bersagli più larghi e qualche pixel di tremolio perdonato
const RAGGIO = 26, TREMOLIO = 10;
const scegli = o => { s.scelto = o ? o.dati : null; elenco(); scheda(); ridisegna(); };
tela.addEventListener('pointerdown', e => {
  tela.setPointerCapture(e.pointerId);
  dita.set(e.pointerId, [e.offsetX, e.offsetY]);
  if (dita.size > 1) { presa = null; return; }
  // con uno strumento in mano il dito che si sposta gira la carta; il tocco fermo agisce al rilascio
  const attrezzo = s.collega || s.strumento !== 'sposta';
  const dito = e.pointerType !== 'mouse';
  let o = attrezzo ? null : sotto(e.offsetX, e.offsetY, dito ? RAGGIO : 16);
  // col dito un oggetto si sposta solo se è già scelto: chi gira la carta non se lo porta via per sbaglio
  const tocca = !attrezzo && dito && (!o || o.dati !== s.scelto);
  if (tocca) o = null;
  presa = { X: e.offsetX, Y: e.offsetY, o, attrezzo, tocca, mosso: false, soglia: dito ? TREMOLIO : 5, da: o ? o.pos() : [vista.cx, vista.cz] };
  if (!attrezzo && !tocca) scegli(o || (dito ? null : frecciaSotto(e.offsetX, e.offsetY, 6)));
});
tela.addEventListener('pointermove', e => {
  if (!dita.has(e.pointerId)) return;
  const prima = [...dita.values()];
  dita.set(e.pointerId, [e.offsetX, e.offsetY]);
  if (dita.size === 2) {
    const dopo = [...dita.values()], lungo = p => Math.hypot(p[0][0] - p[1][0], p[0][1] - p[1][1]);
    const centro = p => [(p[0][0] + p[1][0]) / 2, (p[0][1] + p[1][1]) / 2], [a, b] = [centro(prima), centro(dopo)];
    // due dita: si stringe e si sposta la carta insieme
    vista.cx -= (b[0] - a[0]) / vista.k; vista.cz -= (b[1] - a[1]) / vista.k;
    return zoom(lungo(dopo) / (lungo(prima) || 1), ...b);
  }
  if (!presa) return;
  const dx = e.offsetX - presa.X, dy = e.offsetY - presa.Y;
  if (!presa.mosso && Math.hypot(dx, dy) < presa.soglia) return;
  if (!presa.mosso && presa.o) segna();
  presa.mosso = true;
  if (presa.o) { presa.o.sposta(presa.da[0] + dx / vista.k, presa.da[1] + dy / vista.k); const l = leggi(s.doc, s.mappa?.meta); s.oggetti = l.oggetti; s.frecce = l.frecce; for (const f of s.frecce) f.sorgente = prendi(f.ondata); presa.o = s.oggetti.find(q => q.dati === presa.o.dati && q.genere === presa.o.genere); ridisegna(); }
  else { vista.cx = presa.da[0] - dx / vista.k; vista.cz = presa.da[1] - dy / vista.k; ridisegna(); }
});
const lascia = e => {
  dita.delete(e.pointerId);
  if (presa?.mosso && presa.o) rileggi();
  else if (presa?.attrezzo && !presa.mosso && e.type === 'pointerup') tocco(presa.X, presa.Y);
  else if (presa?.tocca && !presa.mosso && e.type === 'pointerup') scegli(sotto(presa.X, presa.Y, RAGGIO) || frecciaSotto(presa.X, presa.Y, 12));
  presa = null;
};
function tocco(X, Y) {
  if (s.collega) return collegaTocco(X, Y);
  if (s.strumento === 'cancella') { const dito = matchMedia('(pointer: coarse)').matches, o = sotto(X, Y, dito ? RAGGIO : 16) || frecciaSotto(X, Y, dito ? 12 : 6); if (o && o.genere !== 'area') { s.scelto = o.dati; togli(); } return; }
  if (s.strumento === 'tutto') return portaTutto(mondo(X, Y));
  metti(...mondo(X, Y));
}
tela.addEventListener('pointerup', lascia);
tela.addEventListener('pointercancel', lascia);
function zoom(quanto, X, Y) {
  const [x, z] = mondo(X, Y);
  vista.k = Math.min(1.5, Math.max(.004, vista.k * quanto));
  vista.cx = x - (X - vista.larga / 2) / vista.k; vista.cz = z - (Y - vista.alta / 2) / vista.k;
  ridisegna();
}
tela.addEventListener('wheel', e => { e.preventDefault(); zoom(Math.exp(-e.deltaY * .0015), e.offsetX, e.offsetY); }, { passive: false });

$('#file').onchange = e => apri(e.target.value).catch(x => { messaggio(`Non si apre: ${x.message}`); e.target.value = s.file; window.pronto = true; });
$('#salva').onclick = () => salva();
$('#al-gioco').hidden = !fonte.torna;
$('#al-gioco').onclick = () => { if (!cambiata() || confirm('Le modifiche non salvate si perdono. Torno al gioco?')) fonte.torna(); };
$('#gioca').onclick = gioca;
$('#pubblica').onclick = pubblica;
$('#ritira').onclick = ritira;
$('#copia').onclick = copiaBozza;
$('#nuova').onclick = () => finestraNuova();
$('#campagne').onclick = () => campagneTue().catch(x => messaggio(`Le campagne non si aprono: ${x.message}`));
$('#prova').onclick = prova;
$('#scarica').onclick = () => scarica();
$('#annulla').onclick = annulla;
$('#adatta').onclick = adatta;
$('#strati').append(...Object.keys(s.strati).map(k => crea('label', {}, crea('input', { type: 'checkbox', checked: s.strati[k], onchange: e => { s.strati[k] = e.target.checked; ridisegna(); } }), ` ${k}`)));
// la carta cambia misura anche quando compaiono la barra o le scelte: senza rimisurarla i tocchi finiscono spostati
new ResizeObserver(() => { misura(); ridisegna(); }).observe(tela);
addEventListener('keydown', e => {
  if (/INPUT|TEXTAREA|SELECT/.test(document.activeElement.tagName) || document.querySelector('dialog[open]')) return;
  if ((e.metaKey || e.ctrlKey) && e.key === 'z') { e.preventDefault(); annulla(); }
  else if (e.key === 'Delete' || e.key === 'Backspace') togli();
  else if (e.key === 'Escape') usa('sposta');
});

window.lab = { s, vista }; // per le prove
await avvia();
for (const [id, lista] of [['navi', s.elenco.navi], ['aerei', s.elenco.aerei], ['edifici', s.elenco.edifici], ['armi', s.elenco.armi]])
  document.body.append(crea('datalist', { id }, ...lista.map(x => crea('option', { value: x }))));
