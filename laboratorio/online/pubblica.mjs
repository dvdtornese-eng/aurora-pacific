#!/usr/bin/env node
// Costruisce la pagina dello studio per tornil.it (/apps/aurora-pacific-3d/studio/): node laboratorio/online/pubblica.mjs <cartella>
// È la pagina di sempre (laboratorio/) con i dati del gioco dentro dati.mjs e il controllo delle missioni che gira nel browser.
import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';
import { fileURLToPath } from 'node:url';
import { elenco, catalogo } from '../lab.mjs';

const RADICE = path.join(path.dirname(fileURLToPath(import.meta.url)), '..', '..');
const LAB = path.join(RADICE, 'laboratorio');
if (!process.argv[2]) { console.error('uso: pubblica.mjs <cartella>'); process.exit(2); }
const IN = path.resolve(process.argv[2]);

const leggi = f => fs.readFileSync(path.join(RADICE, f), 'utf8');
const scrivi = (f, testo) => { const via = path.join(IN, f); fs.mkdirSync(path.dirname(via), { recursive: true }); fs.writeFileSync(via, testo); };
const tutti = (d, vale) => fs.readdirSync(path.join(RADICE, d), { withFileTypes: true }).flatMap(x =>
  x.isDirectory() ? tutti(`${d}/${x.name}`, vale) : vale(x.name) ? [`${d}/${x.name}`] : []);

fs.rmSync(IN, { recursive: true, force: true });

// la pagina: gli stessi moduli, con la sua «fonte» (tornil.it invece del nostro computer)
for (const f of ['app.mjs', 'disegno.mjs', 'modello.mjs', 'obiettivi.mjs', 'strumenti.mjs', 'regole.mjs', 'json.mjs', 'gioco.mjs', 'nuova.mjs', 'scena.mjs', 'differenze.mjs', 'cielo.mjs', 'campagne.mjs', 'stile.css']) scrivi(`pagina/${f}`, leggi(`laboratorio/${f}`));
for (const f of ['fonte.mjs', 'finto-fs.mjs', 'finto-url.mjs']) scrivi(`pagina/${f}`, leggi(`laboratorio/online/${f}`));
const pagina = leggi('laboratorio/index.html')
  .replace('href="stile.css"', 'href="pagina/stile.css"').replace('src="app.mjs"', 'src="pagina/app.mjs"')
  .replace(/<title>.*<\/title>/, '<title>Studio delle missioni</title>');
scrivi('index.html', pagina);

// i controlli del gioco, con «node:fs» e «node:url» finti
for (const via of ['godot/strumenti/campagna/missione.mjs', 'godot/strumenti/campagna/prova-a-secco.mjs', ...tutti('godot/strumenti/campagna/copioni', n => n.endsWith('.mjs'))]) {
  const testo = leggi(via).replaceAll("from 'node:fs'", "from '../../../pagina/finto-fs.mjs'").replaceAll("from 'node:url'", "from '../../../pagina/finto-url.mjs'");
  if (/from 'node:/.test(testo)) { console.error(`${via} usa un modulo di Node che la pagina non ha`); process.exit(1); }
  scrivi(via, testo);
}

// i dati che la pagina e i controlli leggono
const dati = {};
for (const f of [...tutti('godot/dati', n => n.endsWith('.json')), ...tutti('godot/mezzi', n => n === 'scheda.json'), 'godot/audio/suoni.json'])
  dati[f] = JSON.stringify(JSON.parse(leggi(f)));
for (const f of ['godot/nucleo/evento.gd', 'godot/nucleo/missione/ordigno.gd', 'godot/nucleo/missione/portaerei.gd', 'godot/comandi/comandi_giocatore.gd', 'godot/regia/filmato.gd'])
  dati[f] = leggi(f);

// l'elenco: le missioni della campagna e gli scenari della battaglia aperta
const e = elenco(path.join(IN, 'nessuna-bozza'));
const ELENCO = { ...e, cat: catalogo(e.file) };
scrivi('pagina/dati.mjs', `export const ELENCO = ${JSON.stringify(ELENCO)};\nexport default ${JSON.stringify(dati)};\n`);

// le carte dell'altezza, tutte compresse (la pagina le riapre da sé)
for (const f of tutti('godot/dati/mappe', n => n.endsWith('.bin'))) {
  const b = fs.readFileSync(path.join(RADICE, f));
  scrivi(`mappe/${path.basename(f)}`, b[0] === 0x1f && b[1] === 0x8b ? b : zlib.gzipSync(b, { level: 6 }));
}

const peso = d => fs.readdirSync(d, { withFileTypes: true }).reduce((n, x) => n + (x.isDirectory() ? peso(path.join(d, x.name)) : fs.statSync(path.join(d, x.name)).size), 0);
console.log(`studio pronto in ${IN}: ${(peso(IN) / 1048576).toFixed(1)} MB, ${ELENCO.file.length} fra missioni e scenari, dati ${(fs.statSync(path.join(IN, 'pagina/dati.mjs')).size / 1048576).toFixed(1)} MB`);
