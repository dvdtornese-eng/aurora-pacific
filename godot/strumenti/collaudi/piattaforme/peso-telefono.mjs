#!/usr/bin/env node
// Le texture hanno due misure: <nome>.webp per i computer e <nome>_telefono.webp per i telefoni. Le app per telefono non devono
// portarsi dietro quelle grandi: qui si tiene in ordine l'elenco da escludere in export_presets.cfg.
//   node godot/strumenti/collaudi/piattaforme/peso-telefono.mjs [--progetto godot]            controlla (esce con 1 se manca qualcosa)
//   node godot/strumenti/collaudi/piattaforme/peso-telefono.mjs --scrivi [--progetto godot]   aggiorna export_presets.cfg
import fs from 'node:fs';
import path from 'node:path';
import { RADICE } from '../comune.mjs';

const TELEFONI = ['iPhone e iPad', 'Android', 'Android emulatore', 'Web'];
const via = process.argv.indexOf('--progetto');
const progetto = path.resolve(via > 0 ? process.argv[via + 1] : path.join(RADICE, 'godot'));
const file = path.join(progetto, 'export_presets.cfg');

const grandi = fs.readdirSync(progetto, { recursive: true })
  .filter((f) => f.endsWith('_telefono.webp') && !f.startsWith('.') && !/^(prove|strumenti)\//.test(f))
  .map((f) => f.replace(/_telefono\.webp$/, '.webp')).filter((f) => fs.existsSync(path.join(progetto, f))).sort();
const vecchio = fs.readFileSync(file, 'utf8');
const nuovo = vecchio.replace(/name="([^"]*)"\n[\s\S]*?\nexclude_filter="([^"]*)"/g, (blocco, nome, filtro) => {
  const altri = filtro.split(',').map((x) => x.trim()).filter((x) => x && !(x.endsWith('.webp') && !x.includes('*')));
  return blocco.replace(`exclude_filter="${filtro}"`, `exclude_filter="${[...altri, ...(TELEFONI.includes(nome) ? grandi : [])].join(', ')}"`);
});
const mega = grandi.reduce((s, f) => s + fs.statSync(path.join(progetto, f)).size, 0) / 1e6;
if (nuovo === vecchio) console.log(`ok     app per telefono senza le ${grandi.length} texture da computer (${mega.toFixed(0)} MB di originali)`);
else if (process.argv.includes('--scrivi')) { fs.writeFileSync(file, nuovo); console.log(`scritto export_presets.cfg: ${grandi.length} texture da computer fuori dalle app per telefono`); }
else {
  const dentro = grandi.filter((f) => !vecchio.includes(f));
  console.log(`ERRORE le app per telefono portano texture da computer, o ne escludono una senza la misura piccola: ${dentro.slice(0, 6).join(', ') || 'elenco vecchio'}. Esegui: node godot/strumenti/collaudi/piattaforme/peso-telefono.mjs --scrivi`);
  process.exitCode = 1;
}
