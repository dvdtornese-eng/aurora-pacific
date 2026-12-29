// Controlla che controlla-struttura.mjs si accorga davvero degli errori: in una copia del progetto ne mette uno alla volta e
// pretende che il controllo giusto diventi rosso. Uso: node godot/strumenti/prova-controlli.mjs   (pochi secondi, senza Godot)
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { spawnSync } from 'node:child_process';

const RAD = path.join(import.meta.dirname, '..');
const COPIA = fs.mkdtempSync(path.join(os.tmpdir(), 'controlli-'));
process.on('exit', () => fs.rmSync(COPIA, { recursive: true, force: true }));
// i file pesanti si copiano vuoti: conta che ci siano, non che cosa contengono
(function copia(c) {
  for (const e of fs.readdirSync(path.join(RAD, c), { withFileTypes: true })) {
    if (['.godot', 'uscite', 'android'].includes(e.name)) continue;
    const f = path.join(c, e.name);
    if (e.isDirectory()) { fs.mkdirSync(path.join(COPIA, f)); copia(f); }
    else if (/\.(glb|png|jpe?g|webp|wav|ogg|bin|exr|hdr|ktx2?)$/i.test(f)) fs.writeFileSync(path.join(COPIA, f), '');
    else fs.copyFileSync(path.join(RAD, f), path.join(COPIA, f));
  }
})('');
const giudica = () => spawnSync('node', [path.join(RAD, 'strumenti/controlla-struttura.mjs'), '--radice', COPIA], { encoding: 'utf8' });

const risorsa = r => JSON.stringify({ risorse: [r] });
const guasti = [
  ["ogni file ha un'area", 'terra-di-nessuno/a.txt', 'x'],
  ['nomi dei file', 'effetti/Prova Fumo.gd', 'extends Node\n'],
  ['ogni class_name è unica', 'effetti/doppia.gd', 'class_name Partita\nextends Node\n'],
  ['ogni class_name è unica', 'effetti/copre.gd', 'class_name Mondo\nextends Node\n'],
  ['nucleo: solo numeri', 'nucleo/guasto.gd', 'extends RefCounted\nfunc f(a: float) -> float:\n\treturn sin(a)\n'],
  ['nucleo: solo numeri', 'nucleo/guasto.gd', 'extends RefCounted\nfunc f() -> float:\n\treturn randf()\n'],
  ['nucleo: niente nodi', 'nucleo/guasto.gd', 'extends Node3D\n'],
  ['nessun modello 3D costruito', 'mezzi/viste/guasto.gd', 'extends Node\nvar m: BoxMesh = BoxMesh.new()\n'],
  ['i percorsi res://', 'effetti/guasto.gd', 'extends Node\nconst A: PackedScene = preload("res://effetti/che_non_c_e.tscn")\n'],
  ['ogni shader include', 'isole/guasto.gdshader', 'shader_type spatial;\n#include "res://comune/aria.gdshaderinc"\n#include "res://comune/aria.gdshaderinc"\n'],
  ['i JSON si leggono', 'dati/campagna/guasto.json', '{ "a": 1, }'],
  ['RISORSE.json: origine', 'audio/RISORSE.json', risorsa({ file: 'a.ogg', origine: 'pixabay.com', licenza: 'Pixabay Content License' })],
  ['RISORSE.json: origine', 'audio/RISORSE.json', risorsa({ file: 'a.ogg', origine: 'freesound.org', licenza: 'CC-BY-4.0' })],
  ['ogni modello, immagine', 'effetti/senza-licenza.png', 'x'],
  ['ogni modello, immagine', 'interfaccia/senza-licenza.svg', '<svg/>'],
  ['i pezzi degli aerei abbattuti', 'effetti/rottami/maglie/zzz.res', 'x'],
  ['i crediti delle voci', 'strumenti/personaggi/movimenti/en/guasto.json', '{ "motore": "altro" }'],
  ['caratteri e icone di altri', 'interfaccia/RISORSE.json', risorsa({ file: 'a.woff2', origine: 'fonts.google.com', autore: 'x', licenza: 'OFL-1.1' })],
  ['texture del mondo', 'mezzi/grezza.png.import', '[remap]\nimporter="texture"\n[params]\ncompress/mode=0\n'],
  ['le immagini che portano misure', 'interfaccia/campagna/carta.png.import', '[remap]\nimporter="texture"\n[params]\ncompress/mode=1\n'],
  ['gli strumenti dei pacchetti', 'strumenti/pacchetti/guasto.gd', 'extends SceneTree\nfunc _initialize() -> void:\n\tprint(Taglio.di("a"))\n'],
  ['rilievi e materiali', 'mezzi/aerei/a6m/a6m_normali_telefono.webp.import', '[remap]\nimporter="texture"\n[params]\ncompress/mode=2\ncompress/normal_map=1\nprocess/size_limit=0\n'],
  ['il gioco usa solo classi', 'effetti/guasto.gd', 'extends Node\nvar a: Area3D\n'],
  ['il gioco usa solo classi', 'effetti/guasto.tscn', '[gd_scene format=3]\n\n[node name="A" type="RigidBody3D"]\n'],
  ['il gioco usa solo classi', 'strumenti/web/motore/ricetta.py', 'platform = "web"\n'],
  ["nessun segno di conflitto", 'strumenti/guasto.sh', `echo prima\n${'<'.repeat(7)} HEAD\necho mia\n${'='.repeat(7)}\n${'>'.repeat(7)} loro\n`],
  ['nessuna chiave', 'servizi/guasto.gd', `extends Node\nconst C: String = "x"\n# to${'ken'} = "abcdefghijklmnop1234"\n`],
];

const pulito = giudica();
let male = pulito.status === 0 ? 0 : 1;
if (male) console.log('NO   il progetto senza guasti deve passare\n' + pulito.stdout);
for (const [quale, f, testo] of guasti) {
  const p = path.join(COPIA, f), prima = fs.existsSync(p) ? fs.readFileSync(p) : null;
  fs.mkdirSync(path.dirname(p), { recursive: true });
  fs.writeFileSync(p, testo);
  const r = giudica();
  const rosso = r.status !== 0 && r.stdout.split('\n').some(l => l.startsWith('NO') && l.includes(quale));
  if (!rosso) { male++; console.log(`NO   non si accorge di: ${quale} (${f})`); }
  if (prima) fs.writeFileSync(p, prima); else fs.rmSync(p);
}
console.log(`CONTROLLI: ${male ? 'FAIL' : 'PASS'} · ${guasti.length} guasti messi apposta, ${guasti.length - male} trovati`);
process.exit(male ? 1 : 0);
