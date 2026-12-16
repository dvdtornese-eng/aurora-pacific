// Aurora Squadron: Pacific 1942 — crea lo SCHELETRO di un aereo pilotabile nuovo (15/12, N5: la catena completa).
//
// Scrive due cose, e solo quelle:
//   1. src/aerei/<id>.js     la scheda con tutti i campi, ma con segnaposto: ogni riga marcata «DA MISURARE» (fra parentesi
//                            quadre) va rifatta sul file preparato. pronto: false, vetro: false (il tettuccio non c'è ancora)
//   2. src/aerei/index.js    la riga dell'import e il nome nell'elenco AEREI_GIOCO (l'ordine dell'elenco è l'ordine dell'hangar)
// Non tocca mai la simulazione (src/sim/aerei-dati.js), l'audio (src/audio/gioco.js), i crediti (CREDITS.md, index.html):
// alla fine stampa le righe da aggiungere lì, e cosa dice ancora controlla-aerei.mjs.
//
// Uso (dalla cartella pacifico/):
//   node strumenti/aereo-nuovo/nuovo-aereo.mjs <id> <sigla> "<NOME INTERO>" [--motore=merlin|radiale] [--punti=N] [--prova]
//   node strumenti/aereo-nuovo/nuovo-aereo.mjs f6f F6F "F6F HELLCAT" --motore=radiale --prova
//     id      minuscole e cifre, comincia con una lettera, è anche il nome dei file (src/aerei/f6f.js, giocatore-f6f.glb)
//     sigla   il nome corto grande del selettore sopra FLY, al massimo 8 caratteri («P-51D»)
//     nome    il nome intero dell'hangar, come «F4U CORSAIR»
//     --motore  il motore che si sente: merlin (V12) o radiale (di serie: merlin; è un segnaposto)
//     --punti   quanti punti costa in hangar (di serie 0, segnaposto)
//     --prova   non scrive niente: dice cosa farebbe
//     --radice=cartella   un'altra copia di pacifico/ (per le prove a secco; di serie quella di questo file)
// Si ferma, senza scrivere niente, se l'id c'è già o se src/aerei/index.js non ha la forma che sa modificare.

import { readFileSync, writeFileSync, existsSync, unlinkSync } from 'node:fs';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { dirname, join, resolve } from 'node:path';

const args = process.argv.slice(2);
const opz = Object.fromEntries(args.filter(a => a.startsWith('--')).map(a => { const [k, v] = a.slice(2).split('='); return [k, v ?? true]; }));
const [id, sigla, nome] = args.filter(a => !a.startsWith('--'));
const radice = resolve(opz.radice || join(dirname(fileURLToPath(import.meta.url)), '..', '..'));
const finisci = testo => { console.error('nuovo-aereo: ' + testo); process.exit(1); };

// ---- i parametri
if (!id || !sigla || !nome) finisci('uso: node strumenti/aereo-nuovo/nuovo-aereo.mjs <id> <sigla> "<NOME INTERO>" [--motore=merlin|radiale] [--punti=N] [--prova]');
if (!/^[a-z][a-z0-9]*$/.test(id)) finisci(`id «${id}»: solo lettere minuscole e cifre, e comincia con una lettera (è anche il nome dei file)`);
if (sigla.length > 8) finisci(`sigla «${sigla}» più lunga di 8 caratteri: sta grande nel selettore`);
if (/['\\\n]/.test(sigla + nome)) finisci('sigla e nome senza apostrofi, barre o a capo');
const motore = opz.motore === undefined ? 'merlin' : opz.motore;
if (!['merlin', 'radiale'].includes(motore)) finisci(`--motore=${motore}: deve essere merlin o radiale (sono i motori registrati nell'audio)`);
const punti = opz.punti === undefined ? 0 : Number(opz.punti);
if (!Number.isFinite(punti) || punti < 0) finisci(`--punti=${opz.punti}: deve essere un numero ≥ 0`);

// ---- il registro: si calcola il testo nuovo PRIMA di scrivere qualsiasi cosa
const fileScheda = join(radice, 'src/aerei', `${id}.js`), fileRegistro = join(radice, 'src/aerei/index.js');
if (!existsSync(fileRegistro)) finisci(`non trovo ${fileRegistro}: la cartella non è pacifico/ (--radice=…)`);
if (existsSync(fileScheda)) finisci(`src/aerei/${id}.js c'è già: niente da creare`);
const registro = readFileSync(fileRegistro, 'utf8');
const mElenco = registro.match(/^export const AEREI_GIOCO = \[([^\]\n]*)\];$/m);
const importi = [...registro.matchAll(/^import (\w+) from '\.\/\w+\.js';$/gm)];
if (!mElenco || !importi.length) finisci('src/aerei/index.js non ha la forma che so modificare (una riga «import x from \'./x.js\';» per aereo e una riga «export const AEREI_GIOCO = [a, b];»): aggiungi a mano import e nome');
if (importi.some(m => m[1] === id) || mElenco[1].split(',').map(x => x.trim()).includes(id)) finisci(`l'aereo «${id}» è già nel registro`);
const ultimoImport = importi[importi.length - 1];
const nuovoRegistro = registro.slice(0, ultimoImport.index + ultimoImport[0].length) + `\nimport ${id} from './${id}.js';`
  + registro.slice(ultimoImport.index + ultimoImport[0].length).replace(mElenco[0], `export const AEREI_GIOCO = [${mElenco[1].trim()}, ${id}];`);

// ---- la scheda: ogni riga con il marchio va rifatta (strumenti/controlla-aerei.mjs non lascia mettere pronto: true se ne resta una)
const M = '[DA MISURARE]';
const d = new Date(), data = `${d.getDate()}/${d.getMonth() + 1}`;
const scheda = `// Aurora Squadron: Pacific 1942 — scheda del ${nome} (${data}, creata da strumenti/aereo-nuovo/nuovo-aereo.mjs). Tutto quello che
// il gioco sa di questo aereo, tranne i numeri della simulazione (sim/aerei-dati.js). Come si completa: AGGIUNGERE-UN-AEREO.md;
// cosa deve consegnare Davide: strumenti/aereo-nuovo/SCHEDA-MODELLO.md.
// Le righe marcate con DA MISURARE (fra parentesi quadre) sono segnaposto: vanno rifatte sul file preparato (muso −z, y in alto,
// origine sull'asse dell'elica a metà lunghezza, metri). strumenti/controlla-aerei.mjs ferma la build finché la scheda è
// incompleta e non lascia mettere pronto: true se ne resta una.
export default {
  id: '${id}',
  catalogo: { nome: '${nome}', breve: '${sigla}', tipo: 'punti', punti: ${punti}, pronto: false,   // ${M} tipo (free, punti, premium) e punti
    testo: 'Coming soon.' },   // ${M} la frase dell'hangar, in inglese
  sigla: '${sigla}',
  modello: { file: new URL('../modelli/giocatore-${id}.glb', import.meta.url).href, costruttore: 'caccia' },
  sagoma: { giro: 0 },   // ${M} gradi per avere il muso in su (strumenti/crea-sagome.mjs)
  cabina: new URL('../grafica/cabine/${id}.webp', import.meta.url).href,
  occhi: [0, 0.8, -0.5],   // ${M} gli occhi del pilota nella visuale COCKPIT
  attacchi: { dorso: [0.45, 2, 1.5], ala: [-3.3, 0.2, -1], muso: [0, 1.2, -3], coda: [0, 2.5, 7] },   // ${M} le camere (si provano con ?debug)
  bocche: [[2, -0.4, -2.5], [2.3, -0.4, -2.5]],   // ${M} le canne dell'ala destra
  eliche: [{ x: 0, z: -4, pale: 3, raggio: 1.8, verso: 1 }],   // ${M} una per elica
  tettuccio: { da: -1, arco: -0.5, a: 0, bordo: [[-1.02, 0.5], [-0.5, 0.5], [0.02, 0.5]],   // ${M} il vetro (grafica/tettuccio.js, creaTettuccioDalFile)
    xmax: 0.5, alto: 1.2, archi: [-0.95, -0.5, -0.05], pilotaZ: -0.5, palpebra: 0.5, telaio: '#3a3f36' },
  // come si prepara il modello dal file di Meshy (strumenti/prepara-caccia.mjs spiega ogni campo)
  preparazione: { misura: 12, beccheggio: 0, dischi: [[0, 0.3, -4]], carrello: [], sotto: [], pale: [] },   // ${M} tutto
  // lo stesso aereo nella battaglia (grafica/flotta.js): se non c'è, così com'è
  battaglia: { modello: '${id}', carrello: [], elica: null },   // ${M} il nome del modello in FLOTTA, se vola anche come gregario o nemico
  suonoMotore: '${motore}',   // ${M} 'merlin' o 'radiale' (src/audio/gioco.js, MOTORE, deve dire lo stesso)
  carrello: { presente: false, nota: 'da costruire in fase B' },
  vetro: { trasparente: false, pilota: false },   // ${M} diventano true quando il tettuccio di vetro col pilota c'è
  crediti: { file: ['giocatore-${id}.glb', 'aereo-${id}.glb', '${id}.webp'], menu: '${sigla}' },
};
`;

// ---- si scrive (o si dice cosa si scriverebbe)
console.log(`nuovo-aereo: ${opz.prova ? 'PROVA, non scrivo niente. Scriverei' : 'scrivo'}`);
console.log(`  src/aerei/${id}.js  (${scheda.split('\n').length - 1} righe, ${scheda.split(M).length - 1} segnaposto)`);
console.log(`  src/aerei/index.js  + import ${id} from './${id}.js';   AEREI_GIOCO = [${mElenco[1].trim()}, ${id}]`);
if (!opz.prova) {
  writeFileSync(fileScheda, scheda);
  try { writeFileSync(fileRegistro, nuovoRegistro); } catch (e) { unlinkSync(fileScheda); finisci(`non riesco a scrivere il registro (${e.message}): la scheda non è stata creata`); }
}

// ---- cosa resta da fare, fuori dalla mia cartella
console.log(`
Da aggiungere a mano (non sono file miei):
  src/sim/aerei-dati.js   ${id}: { vel: 1, beccheggio: 1, virata: 1, danno: 1, corazza: 1 },   // 1 = come il P-51D; i numeri veri [DA VERIFICARE con Davide]
  src/audio/gioco.js      nella tabella MOTORE:  ${id}: '${motore}'
  CREDITS.md              una riga per giocatore-${id}.glb, aereo-${id}.glb e ${id}.webp (autore e licenza)
  index.html              «${sigla}» nei crediti del menu
  poi i passi 4-13 di AGGIUNGERE-UN-AEREO.md (prepara-caccia, cuoci-dettagli, togli-isole, misure, cabina, sagoma)`);
if (opz.prova) process.exit(0);

// ---- e cosa dice adesso il controllo (non ferma lo script: è la lista di quello che manca)
const controllo = join(radice, 'strumenti/controlla-aerei.mjs');
if (existsSync(controllo)) {
  console.log('\ncontrolla-aerei.mjs, adesso (la lista di quello che manca):');
  try { console.log(execFileSync('node', [controllo], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'] })); }
  catch (e) { console.log(String(e.stderr || e.stdout || e.message).trimEnd()); }
}
