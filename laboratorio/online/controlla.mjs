#!/usr/bin/env node
// La pagina costruita controlla le missioni come il gioco? node laboratorio/online/controlla.mjs <cartella di pubblica.mjs>
// Ogni missione passa dal controllo che gira coi dati di dati.mjs e da quello di sempre: devono dire le stesse cose.
import path from 'node:path';
import { pathToFileURL } from 'node:url';
import { controllaGioco as vero } from '../gioco.mjs';

if (!process.argv[2]) { console.error('uso: controlla.mjs <cartella>'); process.exit(2); }
const prendi = f => import(pathToFileURL(path.resolve(process.argv[2], f)).href);
const { controllaGioco } = await prendi('pagina/gioco.mjs');
const { ELENCO, default: DATI } = await prendi('pagina/dati.mjs');

let diverse = 0;
for (const f of ELENCO.file) {
  const id = path.basename(f, '.json'), m = () => JSON.parse(DATI[`godot/dati/${f}`]);
  const qui = JSON.stringify(controllaGioco(m(), id)), la = JSON.stringify(vero(m(), id));
  if (qui !== la) { diverse++; console.error(`${id}: la pagina dice ${qui.slice(0, 300)}\n${id}: il gioco dice ${la.slice(0, 300)}`); }
}
console.log(`${ELENCO.file.length} missioni controllate come nella pagina, ${diverse} diverse`);
process.exit(diverse || ELENCO.file.length < 1 ? 1 : 0);
