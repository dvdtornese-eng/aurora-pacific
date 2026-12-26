#!/usr/bin/env node
// Il motore del browser è compilato senza le parti che il gioco non usa. Questo controllo si ferma se il gioco comincia a usarne una, o se
// motore.zip non viene dalla ricetta che gli sta accanto. Senza, il difetto si vedrebbe solo nel browser: uno script che non si apre.
//   node godot/strumenti/web/motore/controlla-motore.mjs [risorse.zip]
// Senza zip guarda i testi (script, scene, risorse, shader): lo fa controlla-struttura.mjs a ogni prova. Con lo zip delle risorse esportate
// guarda anche dentro i modelli e le scene già convertite: lo fa confeziona.mjs prima di pubblicare.
import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';
import { fileURLToPath } from 'node:url';

export const QUI = path.dirname(fileURLToPath(import.meta.url)), GIOCO = path.resolve(QUI, '../../..');
const impronta = (f) => crypto.createHash('sha256').update(fs.readFileSync(f)).digest('hex');
export const impronte = (qui = QUI) => Object.fromEntries(['ricetta.py', 'aurora.gdbuild', 'classi-assenti.txt', 'motore.zip'].map((f) => [f, impronta(path.join(qui, f))]));
const FUORI = /^(prove|strumenti|addons|\.godot|docs)\//;

export function difettiMotore(zip, gioco = GIOCO) {
  const qui = path.join(gioco, 'strumenti/web/motore'), difetti = [], scritte = JSON.parse(fs.readFileSync(path.join(qui, 'impronta.json'), 'utf8')), vere = impronte(qui);
  for (const f of Object.keys(vere)) if (scritte[f] !== vere[f]) difetti.push(`${f} è cambiato dopo l'ultima compilazione: rilanciare costruisci.sh`);
  // i rottami rimbalzano con Jolt: senza, attraverserebbero mare e navi in silenzio (l'elenco delle classi non lo dice, è interno al motore)
  if (fs.existsSync(path.join(gioco, 'effetti/rottami/fisica.gd')) && !/^module_jolt_physics_enabled = "yes"/m.test(fs.readFileSync(path.join(qui, 'ricetta.py'), 'utf8'))) difetti.push('ricetta.py: manca Jolt, che serve a effetti/rottami/fisica.gd');
  // le permesse sono nominate apposta: il gioco chiede prima se esistono
  const permesse = JSON.parse(fs.readFileSync(path.join(qui, 'permesse.json'), 'utf8'));
  const assenti = new Set(fs.readFileSync(path.join(qui, 'classi-assenti.txt'), 'utf8').split('\n').filter(Boolean));
  const guarda = (file, nomi) => { for (const n of new Set(nomi)) if (assenti.has(n) && !(permesse[n] || []).includes(file)) difetti.push(`${file} usa ${n}, che nel motore del browser non c'è: toglierla da aurora.gdbuild (o accendere il suo modulo in ricetta.py) e rilanciare costruisci.sh`); };
  for (const f of fs.readdirSync(gioco, { recursive: true }).map((x) => x.replaceAll('\\', '/'))) {
    if (FUORI.test(f) || !/\.(gd|tscn|tres|gdshader)$/.test(f)) continue;
    let testo = fs.readFileSync(path.join(gioco, f), 'utf8');
    if (f.endsWith('.gd')) testo = testo.replace(/(^|\s)#.*$/gm, '');                        // nei commenti si può dire di tutto
    guarda(f, f.endsWith('.gd') ? testo.match(/\b[A-Z]\w+/g) || [] : [...testo.matchAll(/type="(\w+)"/g)].map((m) => m[1]));
  }
  if (zip) for (const [nome, dati] of vociZip(zip)) if (/\.(scn|res)$/.test(nome)) guarda(nome, parole(aperta(dati())));
  return difetti;
}

// una risorsa binaria di Godot: «RSRC» com'è, «RSCC» a blocchi compressi (zstd)
function aperta(b) {
  if (b.toString('latin1', 0, 4) !== 'RSCC') return b;
  const modo = b.readUInt32LE(4), blocco = b.readUInt32LE(8), totale = b.readUInt32LE(12), quanti = Math.floor(totale / blocco) + 1, pezzi = [];
  if (modo !== 2) throw new Error('compressione non prevista: ' + modo);
  let da = 16 + quanti * 4;
  for (let i = 0; i < quanti; i++) { const n = b.readUInt32LE(16 + i * 4); if (n) pezzi.push(zlib.zstdDecompressSync(b.subarray(da, da + n))); da += n; }
  return Buffer.concat(pezzi);
}
// i nomi scritti come fa Godot: lunghezza, lettere, zero
const parole = (b) => [...b.toString('latin1').matchAll(/([A-Z]\w{2,60})\0/g)].filter((m) => b.readUInt32LE(Math.max(0, m.index - 4)) === m[1].length + 1).map((m) => m[1]);

function* vociZip(zip) {
  const b = fs.readFileSync(zip);
  let fine = b.length - 22;
  while (b.readUInt32LE(fine) !== 0x06054b50) fine--;
  for (let i = 0, p = b.readUInt32LE(fine + 16), n = b.readUInt16LE(fine + 10); i < n; i++) {
    const modo = b.readUInt16LE(p + 10), peso = b.readUInt32LE(p + 20), l = b.readUInt16LE(p + 28), dove = b.readUInt32LE(p + 42);
    const da = dove + 30 + b.readUInt16LE(dove + 26) + b.readUInt16LE(dove + 28);
    yield [b.toString('utf8', p + 46, p + 46 + l), () => { const d = b.subarray(da, da + peso); return modo ? zlib.inflateRawSync(d) : d; }];
    p += 46 + l + b.readUInt16LE(p + 30) + b.readUInt16LE(p + 32);
  }
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const difetti = difettiMotore(process.argv[2]);
  for (const d of difetti) console.log('  ' + d);
  console.log(`MOTORE: ${difetti.length ? 'FAIL' : 'PASS'}`);
  process.exit(difetti.length ? 1 : 0);
}
