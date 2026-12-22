// Il controllo delle missioni si controlla così: si rompe una copia della missione in un modo solo e si guarda se se ne accorge.
// Uso: node godot/strumenti/campagna/prova-controlli.mjs   (esce con 1 se un guasto passa inosservato)
import { controllaApertura, controllaMissione, leggi } from './missione.mjs';
import { verifica } from './prova-a-secco.mjs';

const ID = 'op3-m1', operazione = leggi('campagna.json').operazioni[2], scheda = operazione.missioni.find(x => x.id === ID);
const innesco = (m, id) => m.inneschi.find(x => x.id === id), gruppo = (m, id) => m.gruppi.find(x => x.id === id);
const GUASTI = {
  'gruppo che non esiste': m => { innesco(m, 'giu').se.di[0].b = 'betty'; },
  'campo scritto male': m => { innesco(m, 'mira').se.secondo = 3; },
  'battuta senza testo': m => { innesco(m, 'mira').allora[0].battuta = 'op3-m1.radio.boh'; },
  'testo che nessuno usa': (m, t) => { t.testi['op3-m1.radio.x'] = { voce: 'capo', en: 'a', it: 'b' }; },
  'italiano mancante': (m, t) => { t.testi['op3-m1.radio.giu'].it = ''; },
  'briefing diverso dalla scheda': (m, t) => { t.testi['op3-m1.briefing'].frasi[1].it = 'Salite.'; },
  'quota sopra il tetto': m => { gruppo(m, 'kate').pos[1] = 9000; },
  'bombe in una missione d\'aria': m => { m.giocatore.carico = 'bomba_250'; },
  'fonte inventata': m => { m.storici[0].fonti = ['F99']; },
  'aerei che non si dividono sui bersagli': m => { gruppo(m, 'kate').quanti = 8; },
  'vittoria con le bombe ancora in aria': m => { const r = m.obiettivi[0].riesce; r.di = r.di.filter(x => x.tipo !== 'ordigni'); },
  'innesco che non scatta mai': m => { innesco(m, 'mira').se.secondi = 2000; },
  'bombardieri partiti troppo lontano': m => { gruppo(m, 'kate').pos = [-14500, 3660, -16500]; },
  'apertura di sedici secondi': (m, t, f) => { f.inquadrature[0].dura += 1; m.apertura_s = 16; },
  'soggetto fuori dal quadro': (m, t, f) => { f.inquadrature[2].guarda = [90, 40, 36]; },
  'manca la versione in piedi': (m, t, f) => { delete f.inquadrature[1].in_piedi; },
  'inquadratura su un aereo che non c\'è': (m, t, f) => { f.inquadrature[3].chi = 'nemico_40'; },
};

function guai(rompi) {
  const m = leggi(`missioni/${ID}.json`), t = leggi(`testi/${ID}.json`), f = leggi(`filmati/${ID}.json`);
  rompi(m, t, f);
  const fermi = [...controllaMissione(m, t, scheda, operazione), ...controllaApertura(m, f)];
  return fermi.length ? fermi : verifica(m, t, scheda).guai;
}
const sani = guai(() => {}), sfuggiti = Object.entries(GUASTI).filter(([, rompi]) => !guai(rompi).length).map(([nome]) => nome);
if (sani.length || sfuggiti.length) { console.error('MISSIONI, controlli: FAIL', sani, sfuggiti); process.exit(1); }
console.log(`MISSIONI, controlli: PASS · ${Object.keys(GUASTI).length} guasti messi apposta, tutti trovati`);
