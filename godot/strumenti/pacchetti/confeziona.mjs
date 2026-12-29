#!/usr/bin/env node
// Il gioco per il browser, tagliato: index.pck (ciò che serve per aprire il menu) e pacchetti/<nome>.pck (ciò che si scarica con la missione).
//   node godot/strumenti/pacchetti/confeziona.mjs --in <cartella> [--zip risorse.zip] [--motore ufficiale|motore.zip] [--strette false]
// La cartella è pronta per godot/strumenti/web/impacchetta.mjs --da <cartella>. Tre passi:
//   1. esporta.mjs --zip true: tutte le risorse, già convertite per il browser (oppure lo zip che c'è già, con --zip)
//   2. dividi.gd: le taglia con la regola di godot/comune/taglio.gd, la stessa con cui il gioco le chiede
//   3. il motore e la sua pagina: Godot li scrive uguali per ogni progetto, quindi li chiediamo a un progetto vuoto con le nostre impostazioni
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { RADICE, LAVORO, godot } from '../collaudi/comune.mjs';
import { difettiMotore } from '../web/motore/controlla-motore.mjs';
import { stringiCartella } from './stringi.mjs';
import { ridotteCartella } from './ridotte.mjs';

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

if (!op.zip) {
  esegui('risorse per il browser', process.execPath, [path.join(GIOCO, 'strumenti/collaudi/piattaforme/esporta.mjs'), ...'--progetto gioco --per web --puro true --zip true --impacchetta false'.split(' ')]);
  console.log(esegui('maglie', GODOT, ['--headless', '--path', path.join(LAVORO, 'gioco-web'), '-s', path.join(GIOCO, 'strumenti/pacchetti/controlla_maglie.gd')]).match(/MAGLIE.*/)?.[0]);
}

fs.mkdirSync(IN, { recursive: true });
const aperto = fs.mkdtempSync(path.join(os.tmpdir(), 'risorse-web-'));
esegui('zip aperto', 'unzip', ['-q', ZIP, '-d', aperto]);
if (op.strette !== 'false') {      // false: come le lascia Godot, per misurare la differenza o per capire se un difetto viene da lì
  const strette = await stringiCartella(aperto);
  if (!strette.quanti) { console.error('STRETTE: FAIL · nessuna risorsa ripacchettata: Godot ha cambiato formato?'); process.exit(1); }
  if (!strette.fissi) { console.error('STRETTE: FAIL · nessun numero di nodo trovato: ogni aggiornamento farebbe riscaricare tutti i modelli'); process.exit(1); }
  console.log(`STRETTE: PASS · ${strette.quanti} risorse, da ${(strette.prima / 1048576).toFixed(1)} a ${(strette.dopo / 1048576).toFixed(1)} MB, ${strette.fissi} numeri di nodo resi fissi`);
}
const meno = ridotteCartella(aperto);      // prima di tagliare: le immagini dei mezzi anche in misura ridotta, per i telefoni
if (!meno.quanti) { console.error('RIDOTTE: FAIL · nessuna immagine di mezzi trovata: i percorsi sono cambiati?'); process.exit(1); }
console.log(`RIDOTTE: PASS · ${meno.quanti} immagini, da ${(meno.piene / 1048576).toFixed(1)} a ${(meno.ridotte / 1048576).toFixed(1)} MB aperti`);
const righe = esegui('pacchetti', GODOT, ['--headless', '--path', GIOCO, '-s', path.join(GIOCO, 'strumenti/pacchetti/dividi.gd'), '--', aperto, IN]).split('\n').filter((r) => /^PACCHETTO/.test(r));
if (righe.length < 2) { console.error('dividi.gd non ha scritto i pacchetti'); process.exit(1); }
console.log(righe.join('\n'));
fs.rmSync(aperto, { recursive: true, force: true });

const vuoto = fs.mkdtempSync(path.join(os.tmpdir(), 'motore-web-'));
const gioco = fs.readFileSync(path.join(GIOCO, 'project.godot'), 'utf8'), nome = gioco.match(/^config\/name=.*$/m)[0];
fs.writeFileSync(path.join(vuoto, 'project.godot'), `config_version=5\n\n[application]\n\n${nome}\nrun/main_scene="res://vuota.tscn"\n\n[rendering]\n\nrenderer/rendering_method="gl_compatibility"\ntextures/vram_compression/import_etc2_astc=true\n`);
fs.writeFileSync(path.join(vuoto, 'vuota.tscn'), '[gd_scene format=3]\n\n[node name="Vuota" type="Node"]\n');
// il motore è il nostro: lo stesso Godot, compilato senza le parti che il gioco non usa (strumenti/web/motore/, un quarto in meno da scaricare e
// da tenere in memoria). --motore ufficiale prende quello di Godot, per capire se un difetto viene da lì
const NOSTRO = path.join(GIOCO, 'strumenti/web/motore/motore.zip'), vuole = op.motore || NOSTRO;
const preset = fs.readFileSync(path.join(GIOCO, 'export_presets.cfg'), 'utf8'), prima = preset.indexOf('platform="Web"');
if (vuole !== 'ufficiale' && !fs.existsSync(vuole)) { console.error('manca il motore ' + vuole); process.exit(1); }
const difetti = vuole === NOSTRO ? difettiMotore(ZIP) : [];
if (difetti.length) { console.error('MOTORE: FAIL\n  ' + difetti.join('\n  ')); process.exit(1); }
fs.writeFileSync(path.join(vuoto, 'export_presets.cfg'), vuole === 'ufficiale' ? preset
  : preset.slice(0, prima) + preset.slice(prima).replace(/\[preset\.\d+\.options\]\n/, (r) => `${r}\ncustom_template/release="${path.resolve(vuole)}"\n`));
esegui('motore', GODOT, ['--headless', '--path', vuoto, '--export-release', 'Web', path.join(vuoto, 'index.html')]);
for (const f of fs.readdirSync(vuoto)) if (/^index\.(html|js|wasm)$|\.worklet\.js$/.test(f)) fs.copyFileSync(path.join(vuoto, f), path.join(IN, f));
fs.rmSync(vuoto, { recursive: true, force: true });
for (const f of ['index.html', 'index.js', 'index.wasm', 'index.pck']) if (!fs.existsSync(path.join(IN, f))) { console.error(`manca ${f}`); process.exit(1); }
console.log(`pronto: ${IN}`);
