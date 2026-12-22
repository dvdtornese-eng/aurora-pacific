// Scrive godot/servizi/dati_gioco.gd dalle tabelle VERE del gioco web (missioni, aerei, trofei, medaglie, maiuscole di JavaScript).
// Uso:  node godot/strumenti/interfaccia/servizi/genera_dati.mjs [cartella del gioco] [file di uscita]
import { writeFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { pathToFileURL } from 'node:url';

const RADICE = resolve(import.meta.dirname, '../../../..');
const [pac = resolve(RADICE, 'app-sorgenti/aurora-squadron/pacifico'), uscita = resolve(RADICE, 'godot/servizi/dati_gioco.gd')] = process.argv.slice(2);
const carica = f => import(pathToFileURL(resolve(pac, 'src', f)).href);
const { MISSIONI, CAPITOLI } = await carica('sim/missioni.js');
const { CATALOGO, TROFEI, MEDAGLIE } = await carica('carriera.js');

// String.prototype.toUpperCase è quella completa di Unicode (ß → SS): Godot fa solo quella semplice, quindi si copia la tabella
const maiuscole = [];
for (let i = 0x80; i <= 0x10ffff; i++) {
  if (i >= 0xd800 && i <= 0xdfff) continue;
  const c = String.fromCodePoint(i), m = c.toUpperCase();
  if (m !== c) maiuscole.push(`${i}: [${[...m].map(x => x.codePointAt(0)).join(', ')}]`);
}
const righe = (a, n) => Array.from({ length: Math.ceil(a.length / n) }, (_, i) => '\t' + a.slice(i * n, i * n + n).join(', ') + ',').join('\n');
const s = JSON.stringify;
writeFileSync(uscita, `class_name DatiGiocoWeb
extends RefCounted
## GENERATO da strumenti/interfaccia/servizi/genera_dati.mjs: non modificare a mano. Le tabelle del gioco web che servono a
## pulire e unire la sua carriera (le missioni della campagna nuova non stanno qui).

# [id, capitolo] nell'ordine della campagna web
const MISSIONI: Array = [
${righe(MISSIONI.map(m => `[${s(m.id)}, ${m.capitolo}]`), 6)}
]
const CAPITOLI: Array = [${CAPITOLI.map(c => c.id).join(', ')}]
# [id, tipo, punti]
const AEREI: Array = [
${righe(CATALOGO.map(a => `[${s(a.id)}, ${s(a.tipo)}, ${a.punti | 0}]`), 4)}
]
const TROFEI: Array = [
${righe(TROFEI.map(t => s(t.id)), 10)}
]
const MEDAGLIE: Array = [
${righe(MEDAGLIE.map(m => s(m.id)), 6)}
]
# codice del carattere → codici della sua maiuscola secondo JavaScript
const MAIUSCOLE: Dictionary = {
${righe(maiuscole, 8)}
}
`);
console.log(`${MISSIONI.length} missioni, ${CATALOGO.length} aerei → ${uscita}`);
