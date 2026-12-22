#!/usr/bin/env node
// Divide le prove del gioco fra più macchine: la 1 e la 2 fanno la campagna (due terzi del tempo, 22/12), la 3 tutto il resto. Ogni prova ha una
// macchina sola, scelta qui dal suo percorso, quindi una prova nuova entra da sé e nessuna resta fuori. Stampa ciò che la macchina NON deve fare:
//   SALTA=$(node godot/strumenti/collaudi/parti.mjs 1) godot/strumenti/prova.sh
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const PROVE = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../../prove');
const parte = Number(process.argv[2]);
if (![1, 2, 3].includes(parte)) { console.error('uso: parti.mjs 1|2|3'); process.exit(2); }

const tutte = fs.readdirSync(PROVE, { recursive: true }).map((x) => x.split(path.sep).join('/')).filter((x) => /(^|\/)prova_[^/]*\.gd$/.test(x)).sort();
// le operazioni della campagna si alternano dalla più lunga da scrivere: chi ha più missioni dura di più
const campagna = tutte.filter((x) => x.startsWith('campagna/')).sort((a, b) => fs.statSync(path.join(PROVE, b)).size - fs.statSync(path.join(PROVE, a)).size || (a < b ? -1 : 1));
const di = (x) => (campagna.includes(x) ? 1 + (campagna.indexOf(x) % 2) : 3);
console.log(tutte.filter((x) => di(x) !== parte).map((x) => `prove/${x}`).join(','));
