// Prova del «NEW PILOT» (N1, 15/12), senza browser: `node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-nuovo-pilota.mjs`
// Il pilota di prova è una carriera vuota solo in memoria: deve lasciare IDENTICA la carriera vera (la copia di questo
// dispositivo, quella che legge sincro.js, il registro dell'ultimo volo) qualunque cosa si faccia mentre è acceso, non deve
// avvisare chi ascolta (sincro.js manderebbe tutto all'account) e deve mostrare i blocchi veri. Le impronte sono JSON.
import { nuovaPartita } from '../src/sim/volo.js';

// un localStorage finto, prima di caricare i moduli (carriera.js lo legge subito)
const memoria = new Map();
globalThis.localStorage = {
  getItem: k => (memoria.has(k) ? memoria.get(k) : null),
  setItem: (k, v) => { memoria.set(k, String(v)); },
  removeItem: k => { memoria.delete(k); },
};
const impronta = () => JSON.stringify([...memoria.entries()].sort());

const C = await import('../src/carriera.js');
const R = await import('../src/registro.js');

let errori = 0;
const verifica = (cosa, ok, dettagli) => { console.log(`${ok ? 'ok  ' : 'NO  '} ${cosa}${dettagli ? '  ' + dettagli : ''}`); if (!ok) errori++; };

// ---- una carriera vera «ricca»: punti, voli, una missione, un aereo scelto ----
C.cambiaProfilo('Davide', 'TORNY');
const volo = (abbattuti, mis) => {
  const s = nuovaPartita(7, 'dogfight');
  s.abbattuti = abbattuti; s.passo = 60 * 120; s.finitoAl = -1; s.spari = 100; s.centrati = 40;
  return s;
};
const rapporto0 = C.contaVolo(volo(6));
verifica('la carriera vera si riempie (un volo conta punti)', !!rapporto0 && C.leggi().punti > 0 && C.leggi().voli === 1);
C.scegliAereo('p51');
const veraPrima = JSON.stringify(C.leggiVera());
const disco = impronta();
verifica('la carriera vera è scritta sul dispositivo', disco.includes('aurora-pacifico:carriera'));

// il registro dell'ultimo volo (cerca di salvare qualcosa: serve un registro valido)
let chiamate = 0;
C.quandoCambia(() => { chiamate++; });

// ---- il pilota di prova ----
verifica('prima: non si è in prova, SBLOCCA_TUTTO apre gli aerei', !C.inProva() && C.tuttoAperto() === true && C.statoAereo(C.leggi(), 'f4u').usabile === true);
const p = C.avviaProva();
verifica('avviaProva dà una carriera vuota', !!p && p.punti === 0 && p.voli === 0 && p.vittorie === 0 && C.inProva());
verifica('leggi() è la carriera di prova, non la vera', C.leggi().punti === 0 && JSON.stringify(C.leggiVera()) === veraPrima);
verifica('in prova i blocchi sono veri (tuttoAperto spento)', C.tuttoAperto() === false);
verifica('in prova si è ancora «non ospiti»', C.daOspite() === false);
verifica('in prova gli aerei a punti sono chiusi, il P-51D no',
  C.statoAereo(C.leggi(), 'p51').usabile === true && C.statoAereo(C.leggi(), 'f4u').usabile === false,
  JSON.stringify({ p51d: C.statoAereo(C.leggi(), 'p51').usabile, f4u: C.statoAereo(C.leggi(), 'f4u').usabile }));

// cose che nel gioco si fanno davvero: un volo, il nome, un aereo non aperto, un file
const r = C.contaVolo(volo(9));
verifica('un volo in prova conta, ma nella carriera di prova', !!r && C.leggi().punti === r.punti && C.leggi().voli === 1 && C.leggi().vittorie === 9);
C.cambiaProfilo('Prova', 'TEST');
verifica('cambiaProfilo in prova cambia solo la prova', C.leggi().pilota.nome === 'Prova' && C.leggiVera().pilota.nome === 'Davide');
verifica('un aereo chiuso resta chiuso in prova', C.scegliAereo('f4u') === false);
C.sostituisci(JSON.parse(C.esporta()), false);
verifica('«sostituisci» (carica un file) va alla prova', C.leggiVera().pilota.nome === 'Davide');

verifica('la carriera vera è IDENTICA durante la prova', JSON.stringify(C.leggiVera()) === veraPrima);
verifica('il dispositivo (localStorage) è IDENTICO durante la prova', impronta() === disco);
verifica('nessuno è stato avvisato (sincro.js non vede la prova)', chiamate === 0, `avvisi: ${chiamate}`);

// il registro dell'ultimo volo resta in memoria durante la prova
const chiaveRegistro = [...memoria.keys()].find(k => k.endsWith(':ultimo'));
R.registroInMemoria(true);
verifica('registro: in prova non c\'è l\'ultimo volo vero', R.carica() === null);
const prima = impronta();
const regFinto = { v: 26, seme: 1, modalita: 'dogfight', comandi: [], aereo: 'p51' };
let salvato = true;
try { R.salva(regFinto); } catch { salvato = false; }
verifica('registro: in prova salva solo in memoria (il dispositivo non cambia)', salvato && impronta() === prima);
R.registroInMemoria(false);
verifica('registro: finita la prova torna quello vero (nessun residuo)', impronta() === prima && !(chiaveRegistro === undefined && memoria.has('aurora-pacifico:ultimo')));

// ---- ricominciare: una seconda prova parte da zero ----
const p2 = C.avviaProva();
verifica('NEW PILOT di nuovo = carriera di prova nuova, vuota', p2.punti === 0 && p2.voli === 0 && C.leggi().voli === 0 && C.leggi().pilota.nome !== 'Prova');

// ---- sincro.js legge e scrive la vera anche durante la prova ----
const sostituito = C.sostituisciVero(JSON.parse(JSON.stringify(C.leggiVera())), true);
verifica('sostituisciVero scrive la vera (per sincro.js), non la prova', sostituito && C.leggi().voli === 0);

// ---- fine della prova: tutto com'era ----
C.finisciProva();
verifica('finita la prova: si torna alla carriera vera', !C.inProva() && JSON.stringify(C.leggi()) === veraPrima && C.tuttoAperto() === true);
verifica('finita la prova: il dispositivo è ancora identico', impronta() === disco);
verifica('finita la prova: nessun avviso in tutto il percorso', chiamate === 0, `avvisi: ${chiamate}`);

// con SBLOCCA_TUTTO spento il pulsante non deve esistere (avviaProva rifiuta): il valore è una costante del modulo,
// qui si controlla il codice che lo protegge
import { readFileSync } from 'node:fs';
const sorgente = readFileSync(new URL('../src/carriera.js', import.meta.url), 'utf8');
const nuovo = readFileSync(new URL('../src/nuovo-pilota.js', import.meta.url), 'utf8');
verifica('avviaProva è protetta da SBLOCCA_TUTTO', /export function avviaProva\(\)\s*\{\s*if \(!SBLOCCA_TUTTO\) return null;/.test(sorgente));
verifica('la riga NEW PILOT non si disegna senza SBLOCCA_TUTTO', /if \(!SBLOCCA_TUTTO\) return '';/.test(nuovo));

if (errori) { console.error(`\n${errori} controlli falliti`); process.exit(1); }
console.log('\ntutto ok');
