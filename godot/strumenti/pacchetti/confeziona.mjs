#!/usr/bin/env node
// Il gioco per il browser, tagliato: index.pck (ciò che serve per aprire il menu) e pacchetti/<nome>.pck (ciò che si scarica con la missione).
//   node godot/strumenti/pacchetti/confeziona.mjs --in <cartella> [--zip risorse.zip]
// La cartella è pronta per godot/strumenti/web/impacchetta.mjs --da <cartella>. Tre passi:
//   1. esporta.mjs --zip true: tutte le risorse, già convertite per il browser (oppure lo zip che c'è già, con --zip)
//   2. dividi.gd: le taglia con la regola di godot/comune/taglio.gd, la stessa con cui il gioco le chiede
//   3. il motore e la sua pagina: Godot li scrive uguali per ogni progetto, quindi li chiediamo a un progetto vuoto con le nostre impostazioni
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { RADICE, godot } from '../collaudi/comune.mjs';

const op = {};
for (let i = 2; i < process.argv.length; i += 2) op[process.argv[i].replace(/^--/, '')] = process.argv[i + 1];
if (!op.in) { console.error('uso: confeziona.mjs --in <cartella> [--zip risorse.zip]'); process.exit(2); }
const IN = path.resolve(op.in), GIOCO = path.join(RADICE, 'godot'), GODOT = godot();
const ZIP = path.resolve(op.zip || path.join(RADICE, 'godot-prove/pacchi/gioco-web-app-zip/risorse.zip'));
const esegui = (che, comando, argomenti) => {
  const inizio = Date.now();
  const r = spawnSync(comando, argomenti, { encoding: 'utf8', maxBuffer: 1 << 28 }), tutto = r.stdout + r.stderr;
  if (r.status !== 0) { console.error(tutto.split('\n').slice(-25).join('\n')); console.error(`${che}: non riuscito`); process.exit(1); }
  console.log(`${che} · ${((Date.now() - inizio) / 1000).toFixed(0)} s`);
  return tutto;
};

if (!op.zip) esegui('risorse per il browser', process.execPath, [path.join(GIOCO, 'strumenti/collaudi/piattaforme/esporta.mjs'), ...'--progetto gioco --per web --puro true --zip true --impacchetta false'.split(' ')]);

fs.mkdirSync(IN, { recursive: true });
const righe = esegui('pacchetti', GODOT, ['--headless', '--path', GIOCO, '-s', path.join(GIOCO, 'strumenti/pacchetti/dividi.gd'), '--', ZIP, IN]).split('\n').filter((r) => /^PACCHETTO/.test(r));
if (righe.length < 2) { console.error('dividi.gd non ha scritto i pacchetti'); process.exit(1); }
console.log(righe.join('\n'));

const vuoto = fs.mkdtempSync(path.join(os.tmpdir(), 'motore-web-'));
const gioco = fs.readFileSync(path.join(GIOCO, 'project.godot'), 'utf8'), nome = gioco.match(/^config\/name=.*$/m)[0];
fs.writeFileSync(path.join(vuoto, 'project.godot'), `config_version=5\n\n[application]\n\n${nome}\nrun/main_scene="res://vuota.tscn"\n\n[rendering]\n\nrenderer/rendering_method="gl_compatibility"\ntextures/vram_compression/import_etc2_astc=true\n`);
fs.writeFileSync(path.join(vuoto, 'vuota.tscn'), '[gd_scene format=3]\n\n[node name="Vuota" type="Node"]\n');
fs.copyFileSync(path.join(GIOCO, 'export_presets.cfg'), path.join(vuoto, 'export_presets.cfg'));
esegui('motore', GODOT, ['--headless', '--path', vuoto, '--export-release', 'Web', path.join(vuoto, 'index.html')]);
for (const f of fs.readdirSync(vuoto)) if (/^index\.(html|js|wasm)$|\.worklet\.js$/.test(f)) fs.copyFileSync(path.join(vuoto, f), path.join(IN, f));
fs.rmSync(vuoto, { recursive: true, force: true });
for (const f of ['index.html', 'index.js', 'index.wasm', 'index.pck']) if (!fs.existsSync(path.join(IN, f))) { console.error(`manca ${f}`); process.exit(1); }
console.log(`pronto: ${IN}`);
