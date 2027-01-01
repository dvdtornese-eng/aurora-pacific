// La pagina su tornil.it: i dati del gioco stanno in dati.mjs (li mette pubblica.mjs), le tue missioni sul sito
// (azioni studio.* di tornil, solo per l'amministratore). Per chiunque altro il sito risponde 404 e le bozze restano
// nel suo browser. Stesse funzioni di ../fonte.mjs.
import DATI, { ELENCO } from './dati.mjs';

const giri = new Map();          // quale salvataggio si è letto: il sito non lascia coprire il lavoro fatto altrove
let gettone = null, locale = false;
const QUI = 'aurora_regia_bozze';                                   // { numero: documento }, solo per chi non è l'amministratore
const nelBrowser = () => { try { return JSON.parse(localStorage.getItem(QUI)) || {}; } catch { return {}; } };

async function api(azione, corpo, coda = '') {
  if (corpo && !gettone) gettone = (await (await fetch('/api/sessione.php', { cache: 'no-store' })).json()).csrf;
  const r = await fetch(`/api/gestione.php?azione=${azione}${coda}`, corpo
    ? { method: 'POST', headers: { 'Content-Type': 'application/json', 'X-CSRF-Token': gettone }, body: JSON.stringify(corpo) }
    : { cache: 'no-store' });
  const j = await r.json().catch(() => null);
  if (r.status === 419) gettone = null;
  if (!r.ok || !j?.ok) throw Object.assign(new Error(j?.errore || (r.status === 401 ? 'Accedi a tornil.it e ricarica' : `Il sito risponde ${r.status}`)), { stato: r.status });
  return j;
}

const numero = file => Number(file.slice('bozze/'.length));
const gioco = percorso => {
  const t = DATI[`godot/dati/${percorso}`];
  if (t === undefined) throw new Error(`non trovo ${percorso}`);
  return t;
};

export async function elenco() {
  let mie = [], guasto = '';
  try { mie = (await api('studio.elenco')).missioni; } catch (e) {
    if (e.stato !== 404) guasto = e.message;
    else {
      locale = true;
      mie = Object.entries(nelBrowser()).map(([id, testo]) => { const d = JSON.parse(testo); return { id: +id, titolo: d.titolo, campagna: d.campagna, capitolo: d.capitolo }; });
    }
  }
  // le scene salvate per chi gioca non stanno fra le bozze: si aprono dalla scena del gioco
  return {
    ...ELENCO,
    file: [...mie.map(m => `bozze/${m.id}`), ...ELENCO.file],
    titoli: { ...ELENCO.titoli, ...Object.fromEntries(mie.map(m => [`bozze/${m.id}`, m.titolo])) },
    pubblicate: {},                  // le dice missioni.txt (la pagina le segna da sé)
    campagne: mie.map(m => ({ campagna: m.campagna, capitolo: m.capitolo })),
    scrive: !guasto, guasto, locale,
  };
}
export async function testo(file) {
  if (!file.startsWith('bozze/')) return gioco(file);
  if (locale) { const t = nelBrowser()[numero(file)]; if (t === undefined) throw new Error('questa bozza non c’è più'); return t; }
  const r = await api('studio.leggi', null, `&id=${numero(file)}`);
  giri.set(file, r.giro);
  return r.documento;
}
export const dato = async percorso => JSON.parse(gioco(percorso));
export async function binario(percorso) {
  const r = await fetch(percorso);                 // le carte dell'altezza stanno accanto alla pagina: mappe/<nome>.bin
  if (!r.ok) throw new Error(`non trovo ${percorso}`);
  return r.arrayBuffer();
}
export async function salva(file, documento, nuovo) {
  if (locale) {
    const bozze = nelBrowser(), id = nuovo ? Math.max(0, ...Object.keys(bozze).map(Number)) + 1 : numero(file);
    bozze[id] = documento;
    localStorage.setItem(QUI, JSON.stringify(bozze));            // pieno o negato: l'errore arriva a chi salva
    return `bozze/${id}`;
  }
  const r = await api('studio.salva', nuovo ? { documento } : { documento, id: numero(file), giro: giri.get(file) });
  const scritto = `bozze/${r.id}`;
  giri.set(scritto, r.giro);
  return scritto;
}
export async function controlla(doc, base, come) {
  const { controllaGioco } = await import('./gioco.mjs');
  await new Promise(fatto => setTimeout(fatto, 50));      // prima si disegna «sto provando», poi si lavora
  return controllaGioco(doc, base, come);
}
/** il gioco apre la bozza e non salva niente (godot/avvio/bozza.gd) */
export const torna = () => location.assign('../gioco/');
export function gioca(documento) {
  localStorage.setItem('aurora_bozza', JSON.stringify(documento));
  location.href = '../gioco/?bozza=1';
}

// ---- ciò che va a chi gioca (scene e missioni) sta nella repo pubblica del gioco (regia/), che lo pubblica da sé ----
/** come sono adesso sul sito (.github/workflows/regia-scene.yml): { scenario: differenze } */
export async function pubblicate() {
  try {
    const r = await fetch(`../scene/scene.txt?v=${Date.now()}`, { cache: 'no-store' });
    return r.ok ? (await r.json()).scene || {} : {};
  } catch { return {}; }
}
/** le missioni e le campagne pubblicate adesso, con il loro posto */
export async function missioniPubblicate() {
  try {
    const r = await fetch(`../scene/missioni.txt?v=${Date.now()}`, { cache: 'no-store' });
    return r.ok ? (await r.json()).missioni || [] : [];
  } catch { return []; }
}
/** la pagina di GitHub che crea il file (regia/scene/ o regia/missioni/): lo conferma chi può scrivere nella repo, qui non ci sono chiavi */
export const suGitHub = (cartella, nome, testo) => `https://github.com/dvdtornese-eng/aurora-pacific/new/main?filename=regia/${cartella}/${nome}.json`
  + (testo === undefined ? '' : `&value=${encodeURIComponent(testo)}`);
