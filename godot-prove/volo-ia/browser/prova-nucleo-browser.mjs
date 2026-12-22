#!/usr/bin/env node
// La battaglia nel browser è la stessa del computer? E quanto pesa? Nessuna grafica: solo nucleo/ e i suoi dati, circa un minuto.
//   node godot-prove/volo-ia/browser/prova-nucleo-browser.mjs [--motore chromium,webkit] [--missioni op3-m1:3,op1-m1:5] [--secondi 240] [--costo 40]
// Servono Godot 4.8 (GODOT=), i suoi modelli d'esportazione web_nothreads_release.zip (godot/strumenti/collaudi/piattaforme/installa-godot.sh)
// e Playwright (PLAYWRIGHT=percorso). Uscite: 0 battaglie identiche, 1 diverse o errore, 2 non verificato.
// I millisecondi valgono per la macchina che esegue: contano il rapporto fra browser e computer, non il numero. Non dicono quanto corre un telefono.
import fs from 'node:fs';
import http from 'node:http';
import os from 'node:os';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import { godot } from '../../../godot/strumenti/collaudi/comune.mjs';

const QUI = path.dirname(fileURLToPath(import.meta.url)), GIOCO = path.resolve(QUI, '../../../godot');
const op = { motore: 'chromium', missioni: 'op3-m1:3,op1-m1:5', secondi: '240', costo: '40' };
for (let i = 2; i < process.argv.length; i += 2) op[process.argv[i].replace(/^--/, '')] = process.argv[i + 1];
const ARGOMENTI = ['missioni', 'secondi', 'costo'].map((k) => `--${k}=${op[k]}`);
const TETTO = Number(op.attesa || 900) * 1000;
const COPIA = fs.mkdtempSync(path.join(os.tmpdir(), 'nucleo-browser-'));

// solo ciò che il nucleo legge; le mappe sono quelle delle missioni scelte
function prepara() {
  const copia = (via) => fs.cpSync(path.join(GIOCO, via), path.join(COPIA, via), { recursive: true });
  const mappe = new Set(op.missioni.split(',').map((m) => JSON.parse(fs.readFileSync(path.join(GIOCO, 'dati/campagna/missioni', `${m.split(':')[0]}.json`), 'utf8')).ambiente.mappa));
  ['nucleo', 'dati/aerei', 'dati/armi', 'dati/volo', 'dati/campagna', 'nuvole/meteo.gd', 'isole/griglia_quote.gd', 'prove/prova.gd', 'prove/campagna/piloti',
    'prove/nucleo/pilota_finto.gd', 'prove/nucleo/pilota_missione.gd', 'prove/nucleo/prova_costo.gd',
    ...['forme.bin', 'forme.json', 'forme_densita.bin', 'rumore_base.bin'].map((f) => `nuvole/risorse/${f}`),
    ...[...mappe].flatMap((m) => [`dati/mappe/${m}.json`, `dati/mappe/${m}.bin`]).filter((f) => fs.existsSync(path.join(GIOCO, f)))]   // «mare» non ha isole né file
    .forEach(copia);
  for (const f of ['misura.gd', 'misura.tscn']) fs.copyFileSync(path.join(QUI, f), path.join(COPIA, f));
  for (const f of ['project.godot', 'export_presets.cfg']) fs.copyFileSync(path.join(QUI, `${f}.modello`), path.join(COPIA, f));
  // dal nucleo si arriva al filmato d'apertura e, dal sole vero, alla tavola del cielo: qui non servono e tirerebbero dentro tutto il gioco
  fs.mkdirSync(path.join(COPIA, 'regia'));
  fs.writeFileSync(path.join(COPIA, 'regia/filmato.gd'), 'class_name Filmato\nextends RefCounted\n\n\nstatic func da_file(_via: String) -> Filmato:\n\treturn null\n');
  const sole = fs.readFileSync(path.join(GIOCO, 'cielo/sole_vero.gd'), 'utf8'), fine = sole.indexOf("## L'ora da dare a Mondo.imposta");
  if (fine < 0) throw new Error('cielo/sole_vero.gd è cambiato: non trovo dove comincia la tavola del cielo');
  fs.mkdirSync(path.join(COPIA, 'cielo'));
  fs.writeFileSync(path.join(COPIA, 'cielo/sole_vero.gd'), sole.slice(0, fine));
}

function gira(g, argomenti) {
  const r = spawnSync(g, ['--headless', '--path', COPIA, ...argomenti], { encoding: 'utf8', timeout: TETTO, maxBuffer: 1 << 26 });
  const testo = `${r.stdout}\n${r.stderr}`, guai = testo.split('\n').filter((t) => /(SCRIPT|SHADER)? ?ERROR/.test(t));
  if (r.status !== 0 || guai.length) throw new Error(`Godot ${argomenti[0]}: uscita ${r.status ?? r.signal}\n${guai.slice(0, 8).join('\n')}`);
  return testo.split('\n').filter((t) => t.startsWith('NUCLEO'));
}

async function nelBrowser(motore) {
  const tipi = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png' };
  const server = http.createServer((q, r) => {
    const f = path.join(COPIA, 'web', q.url === '/' ? 'index.html' : path.basename(q.url.split('?')[0]));
    if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
    const dati = f.endsWith('.html') ? fs.readFileSync(f, 'utf8').replace('"args":[]', `"args":${JSON.stringify(['--', ...ARGOMENTI])}`) : fs.readFileSync(f);
    r.writeHead(200, { 'content-type': tipi[path.extname(f)] || 'application/octet-stream' }); r.end(dati);
  });
  await new Promise((ok) => server.listen(0, '127.0.0.1', ok));
  const playwright = createRequire(import.meta.url)(process.env.PLAYWRIGHT || 'playwright');
  const browser = await playwright[motore].launch(motore === 'chromium' ? { args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader'] } : {});
  const righe = [];
  let sveglia;
  try {
    const pagina = await browser.newPage({ viewport: { width: 320, height: 200 } });
    await new Promise((ok, no) => {
      sveglia = setTimeout(() => no(new Error(`${motore}: non ha finito in ${TETTO / 1000} s, ultima riga «${righe.at(-1) || 'nessuna'}»`)), TETTO);
      pagina.on('console', (m) => { const t = m.text(); if (t.startsWith('NUCLEO')) righe.push(t); if (t.startsWith('NUCLEO fine')) ok(); if (t.includes('SCRIPT ERROR')) no(new Error(t)); });
      pagina.on('pageerror', (e) => no(e)); pagina.on('crash', () => no(new Error(`${motore}: la pagina si è chiusa`)));
      pagina.goto(`http://127.0.0.1:${server.address().port}/`).catch(no);
    });
  } finally { clearTimeout(sveglia); await browser.close(); server.close(); }
  return righe;
}

let esito = 0;
try {
  const g = godot();
  prepara();
  gira(g, ['--import']);
  fs.mkdirSync(path.join(COPIA, 'web'));
  gira(g, ['--export-release', 'Web', 'web/index.html']);
  const qui = gira(g, ['--', ...ARGOMENTI]), impronte = (r) => r.filter((t) => t.startsWith('NUCLEO impronta'));
  if (!impronte(qui).length) throw new Error('nessuna battaglia giocata');
  console.log(`computer (${os.cpus()[0]?.model || os.arch()})\n  ${qui.filter((t) => /impronta .* fine|costo/.test(t)).map((t) => t.slice(7)).join('\n  ')}`);
  for (const motore of op.motore.split(',')) {
    const la = await nelBrowser(motore), diversa = impronte(qui).find((t, i) => impronte(la)[i] !== t);
    console.log(`${motore}\n  ${la.filter((t) => /impronta .* fine|costo/.test(t)).map((t) => t.slice(7)).join('\n  ')}`);
    if (diversa || impronte(la).length !== impronte(qui).length) { esito = 1; console.log(`DIVERSA  la prima differenza: «${diversa}»`); } else console.log(`ok       ${impronte(qui).length} impronte uguali: la battaglia è la stessa`);
  }
} catch (e) { console.log(`ERRORE   ${e.message}`); esito = /non trovato|Executable doesn't exist|Cannot find module/.test(e.message) ? 2 : 1; } finally { fs.rmSync(COPIA, { recursive: true, force: true }); }
process.exit(esito);
