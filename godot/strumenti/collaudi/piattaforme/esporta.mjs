#!/usr/bin/env node
// Esporta un progetto con dentro il motore di collaudo, per provarlo davvero su Mac, Windows, simulatori ed emulatore.
//   node godot/strumenti/collaudi/piattaforme/esporta.mjs --progetto banco --per mac,windows,ios,android,linux
// Scrive godot-prove/pacchi/<progetto>-<piattaforma>.tar.gz (un tar: gli artefatti di GitHub perdono i permessi di esecuzione).
// --rilascio true usa i motori definitivi (veloci, per misurare); --impacchetta false lascia solo la cartella.
// --shader true prepara gli shader dentro l'app (prima apertura più veloce). Serve una finestra: con --headless Godot lo salta
// senza dirlo. Per Metal (Mac, iPhone) serve un Mac con Xcode.
// Con --puro true esporta invece l'app per i giocatori: niente motore di collaudo, renderer del progetto, Android per telefoni veri.
import fs from 'node:fs';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { RADICE, IMPOSTAZIONI, godot, progetto, prepara, piano, importa, errori, schermo } from '../comune.mjs';

const op = {};
for (let i = 2; i < process.argv.length; i += 2) op[process.argv[i].replace(/^--/, '')] = process.argv[i + 1];
const PER = {
  mac: { modello: 'Mac', file: 'AuroraPacific3D.zip' },
  windows: { modello: 'Windows', file: 'AuroraPacific3D.exe' },
  linux: { modello: 'Linux', file: 'AuroraPacific3D.x86_64' },
  // nel simulatore di Apple Godot disegna solo con OpenGL, e lo decide questa impostazione: un argomento non basta
  ios: { modello: 'iPhone e iPad', file: 'AuroraPacific3D.xcodeproj', impostazioni: [['rendering', 'renderer/rendering_method.mobile', '"gl_compatibility"']] },
  android: { modello: 'Android emulatore', file: 'AuroraPacific3D.apk', emulatore: true },
};
const PACCHI = path.join(RADICE, 'godot-prove/pacchi');

const PURO = op.puro === 'true';
if (PURO || op['renderer-vero'] === 'true') PER.ios.impostazioni = [];   // su un iPhone vero si disegna con Metal
if (PURO) { PER.android = { modello: 'Android', file: 'AuroraPacific3D.apk' }; }

function esporta(p, per, g) {
  const x = PER[per];
  if (!x) throw new Error(`piattaforma sconosciuta: ${per} (ci sono ${Object.keys(PER).join(', ')})`);
  const dove = prepara(p, PURO ? {} : { conMotore: true, avvio: piano(p, { impostazioni: x.impostazioni || [], emulatore: Boolean(x.emulatore) }) });
  importa(g, dove);
  const shader = op.shader === 'true';
  if (shader) { const f = path.join(dove, 'export_presets.cfg'); fs.writeFileSync(f, fs.readFileSync(f, 'utf8').replaceAll('shader_baker/enabled=false', 'shader_baker/enabled=true')); }
  const uscita = path.join(PACCHI, `${p.nome}-${per}${PURO ? '-app' : ''}`);
  fs.rmSync(uscita, { recursive: true, force: true });
  fs.mkdirSync(uscita, { recursive: true });
  const { comandi, env } = shader ? schermo([g, '--audio-driver', 'Dummy']) : { comandi: [g, '--headless'], env: process.env };
  const r = spawnSync(comandi[0], [...comandi.slice(1), '--path', dove, op.rilascio === 'true' ? '--export-release' : '--export-debug', x.modello, path.join(uscita, x.file)], { encoding: 'utf8', env, timeout: 900000, maxBuffer: 1 << 28 });
  const testo = `${r.stdout}\n${r.stderr}`;
  // con la finestra aperta l'editor legge anche i passi delle particelle che non esistono: è un suo rumore, non un difetto dell'app
  const guai = errori(testo).filter((e) => !(shader && /Index p_pass = \d+ is out of bounds/.test(e)));
  if (shader && !testo.includes('baking_shaders')) guai.push('gli shader non sono stati preparati: manca «baking_shaders» nel diario');
  const fatti = fs.readdirSync(uscita);
  if (r.status !== 0 || guai.length || !fatti.some((f) => f.startsWith('AuroraPacific3D'))) {
    console.log(`ERRORE ${p.nome} ${per}: uscita ${r.status ?? r.signal}`);
    console.log(guai.slice(0, 10).join('\n') || testo.split('\n').slice(-25).join('\n'));
    return 1;
  }
  if (per === 'mac') spawnSync('unzip', ['-oq', path.join(uscita, x.file), '-d', uscita]).status === 0 && fs.rmSync(path.join(uscita, x.file));
  if (op.impacchetta === 'false') { console.log(`ok     ${p.nome} ${per}: ${uscita}`); return 0; }
  const tar = `${uscita}.tar.gz`;
  const t = spawnSync('tar', ['-czf', tar, '-C', PACCHI, path.basename(uscita)], { encoding: 'utf8' });
  if (t.status !== 0) throw new Error(`tar: ${t.stderr}`);
  console.log(`ok     ${p.nome} ${per}: ${(fs.statSync(tar).size / 1e6).toFixed(0)} MB, ${fatti.join(', ')}`);
  return 0;
}

try {
  const g = godot();
  let esito = 0;
  for (const n of String(op.progetto || Object.keys(IMPOSTAZIONI.progetti).join(',')).split(','))
    for (const per of String(op.per || 'linux').split(',')) esito = Math.max(esito, esporta(progetto(n), per, g));
  process.exitCode = esito;
} catch (e) {
  console.error(`NON VERIFICATO: ${e.message}`);
  process.exitCode = 2;
}
