// Scrive dati_gioco.gd dalle tabelle VERE del gioco (missioni, aerei, trofei, medaglie, maiuscole di JavaScript).
// Uso: node strumenti/genera_dati.mjs <cartella del gioco> <file di uscita>
import { writeFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { pathToFileURL } from 'node:url';

const [pac, uscita] = process.argv.slice(2);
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
const s = JSON.stringify;
writeFileSync(uscita, `# GENERATO da strumenti/genera_dati.mjs: non modificare a mano.
extends RefCounted

# [id, capitolo] nell'ordine della campagna
const MISSIONI: Array = [
${MISSIONI.map(m => `\t[${s(m.id)}, ${m.capitolo}],`).join('\n')}
]
const CAPITOLI: Array = [${CAPITOLI.map(c => c.id).join(', ')}]
# [id, tipo, punti]
const AEREI: Array = [
${CATALOGO.map(a => `\t[${s(a.id)}, ${s(a.tipo)}, ${a.punti | 0}],`).join('\n')}
]
const TROFEI: Array = [${TROFEI.map(t => s(t.id)).join(', ')}]
const MEDAGLIE: Array = [${MEDAGLIE.map(m => s(m.id)).join(', ')}]
# codice del carattere → codici della sua maiuscola secondo JavaScript
const MAIUSCOLE: Dictionary = {
${maiuscole.map(x => '\t' + x + ',').join('\n')}
}
`);
