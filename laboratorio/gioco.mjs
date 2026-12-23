// Il controllo del gioco su una missione (anche una bozza): lo stesso delle 80 missioni, più la prova automatica «a secco».
// Gira solo in Node: la pagina lo chiede al server del laboratorio.
import { controllaApertura, controllaMissione, leggi } from '../godot/strumenti/campagna/missione.mjs';
import { durata, testiConRadio } from './scena.mjs';
import { verifica } from '../godot/strumenti/campagna/prova-a-secco.mjs';

/** i piloti di prova che a chi crea dicono qualcosa (gli altri servono alle prove di singole missioni) */
const NOMI = { fermo: 'Chi non fa niente', scarso: 'Un giocatore scarso', medio: 'Un giocatore medio', bravo: 'Un giocatore bravo' };
const tempo = s => { const t = Math.round(s); return `${Math.floor(t / 60)}:${String(t % 60).padStart(2, '0')}`; };

/** la scheda storica della missione di partenza, con quello che una copia può cambiare preso dalla copia */
function schedaPer(m, scheda) {
  const carico = m.giocatore.carico ? (/^nessuno/.test(scheda.carico) ? 'libero' : scheda.carico) : 'nessuno';
  // chi deve posarsi (pista o ponte) è per il controllo una missione di portaerei
  const posa = JSON.stringify(m).includes('"a_terra"') ? { tipo: 'portaerei' } : {};
  return { ...scheda, data: m.ambiente.data, aereo: m.giocatore.tipo, carico, ...posa };
}

/**
 * `m` = la missione da controllare, `base` = l'id di quella da cui viene. Ritorna { errori: [testo], avvisi: [testo], partite: [testo] }.
 * Con un errore il gioco non la saprebbe leggere; gli avvisi dicono come va a finire nella prova automatica.
 * In una bozza dello studio i testi che non si usano più non sono un errore; una missione nuova non ha piloti finti che la provino.
 */
export function controllaGioco(m, base, { bozza = false, nuova = false, testi: riscritte, radio, apertura } = {}) {
  const campagna = leggi('campagna.json');
  const scheda = campagna.operazioni.flatMap(o => o.missioni).find(s => s.id === base);
  if (!scheda) return { errori: [`«${base}» non è una missione della campagna`], avvisi: [], partite: [] };
  const operazione = campagna.operazioni.find(o => o.missioni.includes(scheda));
  const testi = testiConRadio(leggi(`testi/${base}.json`), riscritte, radio);
  const togli = t => t.replace(/^[^,:]+[,:] */, '');
  let errori;
  try { errori = controllaMissione(m, testi, schedaPer(m, scheda), operazione).map(togli); }
  catch (e) { errori = [`Il controllo del gioco non riesce a leggerla: ${e.message}`]; }
  // il filmato fatto nello studio: soggetti che ci sono, camera fuori da loro e da terra, al massimo 15 secondi
  if (apertura?.riprese) {
    try { errori.push(...controllaApertura({ ...m, apertura_s: durata(apertura.riprese) }, { id: m.id, inquadrature: apertura.inquadrature }).map(togli)); }
    catch (e) { errori.push(`Il controllo del filmato non riesce a leggerlo: ${e.message}`); }
  }
  if (bozza || nuova) errori = errori.filter(t => !/non la usa nessuno/.test(t));
  if (errori.length) return { errori, avvisi: [], partite: [] };
  if (nuova) return { errori, avvisi: [], partite: ['Missione nuova: la prova con i piloti finti c’è solo per le copie delle missioni del gioco.'] };
  try {
    const { guai, partite } = verifica(m, testi, schedaPer(m, scheda));
    return {
      errori, avvisi: guai.map(g => g.replace(/^.*?prova a secco: /, '')),
      partite: partite.filter(p => NOMI[p.chi]).map(p => `${NOMI[p.chi]}: ${p.esito || 'non finisce'}${p.durata ? ` in ${tempo(p.durata)}` : ''}`),
    };
  } catch (e) { return { errori, avvisi: [`La prova automatica non riesce a seguire le modifiche: ${e.message}`], partite: [] }; }
}
