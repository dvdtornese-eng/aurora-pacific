#!/usr/bin/env node
// Scrive accanto al motore ciò che serve per controllarlo: classi-assenti.txt (le classi di Godot che motore.zip non ha, lette dal motore
// acceso in un browser) e impronta.json (da quale ricetta è nato). Lo lancia costruisci.sh; da solo: GODOT_BIN=… node classi.mjs
import fs from 'node:fs';
import http from 'node:http';
import os from 'node:os';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { createRequire } from 'node:module';
import { QUI, impronte } from './controlla-motore.mjs';

const richiedi = createRequire(import.meta.url), { chromium } = richiedi(process.env.PLAYWRIGHT || 'playwright');
const GODOT = process.env.GODOT_BIN || 'godot';
const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'classi-'));
const scrivi = (f, testo) => fs.writeFileSync(path.join(dir, f), testo);
scrivi('project.godot', 'config_version=5\n\n[application]\n\nconfig/name="Classi"\nrun/main_scene="res://classi.tscn"\n\n[rendering]\n\nrenderer/rendering_method="gl_compatibility"\n');
scrivi('classi.tscn', '[gd_scene load_steps=2 format=3]\n\n[ext_resource type="Script" path="res://classi.gd" id="1"]\n\n[node name="Classi" type="Node"]\nscript = ExtResource("1")\n');
// solo ciò che un gioco può usare: niente classi dell'editor
scrivi('classi.gd', 'extends Node\n\nfunc _ready() -> void:\n\tvar nomi := []\n\tfor c in ClassDB.get_class_list():\n\t\tif ClassDB.class_get_api_type(c) == ClassDB.API_CORE:\n\t\t\tnomi.append(c)\n\tprint("CLASSI " + JSON.stringify(nomi))\n\tget_tree().quit()\n');
scrivi('export_presets.cfg', `[preset.0]\n\nname="Web"\nplatform="Web"\nrunnable=true\nexport_filter="all_resources"\ninclude_filter=""\nexclude_filter=""\nexport_path=""\n\n[preset.0.options]\n\ncustom_template/release="${path.join(QUI, 'motore.zip')}"\nvariant/thread_support=false\nvram_texture_compression/for_desktop=true\n`);
const lancia = (...a) => spawnSync(GODOT, ['--headless', '--path', dir, ...a], { encoding: 'utf8' }).stdout;
const elenco = (testo) => JSON.parse((/CLASSI (\[.*\])/.exec(testo) || [])[1] || '[]');
const tutte = elenco(lancia());
lancia('--export-release', 'Web', path.join(dir, 'index.html'));
const TIPI = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm' };
const server = http.createServer((q, r) => {
  const f = path.join(dir, path.basename(new URL(q.url, 'http://x').pathname) || 'index.html');
  if (!fs.existsSync(f)) { r.writeHead(404).end(); return; }
  r.writeHead(200, { 'content-type': TIPI[path.extname(f)] || 'application/octet-stream' }).end(fs.readFileSync(f));
});
await new Promise((f) => server.listen(0, '127.0.0.1', f));
const browser = await chromium.launch(), pagina = await browser.newPage();
const nostre = await new Promise((f) => {
  pagina.on('console', (m) => { const c = elenco(m.text()); if (c.length) f(c); });
  setTimeout(() => f([]), 60000);
  pagina.goto(`http://127.0.0.1:${server.address().port}/index.html`);
});
await browser.close();
server.close();
fs.rmSync(dir, { recursive: true, force: true });
if (tutte.length < 500 || nostre.length < 200) { console.error(`elenco incompleto: Godot ${tutte.length} classi, il nostro motore ${nostre.length}`); process.exit(1); }
const assenti = tutte.filter((c) => !nostre.includes(c)).sort();
fs.writeFileSync(path.join(QUI, 'classi-assenti.txt'), assenti.join('\n') + '\n');
fs.writeFileSync(path.join(QUI, 'impronta.json'), JSON.stringify(impronte(), null, 2) + '\n');
console.log(`motore: ${nostre.length} classi, ${assenti.length} assenti`);
