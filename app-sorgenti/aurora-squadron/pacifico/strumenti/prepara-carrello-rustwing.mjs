// Aurora Squadron: Pacific 1942 — il carrello del RUSTWING RELIC (18/12, Icaro). Fa girare strumenti/prepara-carrello.mjs con due ritocchi
// (senza toccarlo, è condiviso con gli altri aerei): 1. `rustwing` fra gli aerei, gambe principali che rientrano verso la fusoliera;
// 2. il puntone diagonale parte da |x| 0,6 sotto la pancia, quindi le gambe principali si riconoscono da |x| > 0,5 e non da 0,8.
//   CARRELLO=/tmp/rustwing-car.glb node strumenti/prepara-rustwing.mjs rustwing originale.glb /tmp/scarto.glb
//   node strumenti/prepara-carrello-rustwing.mjs rustwing /tmp/rustwing-car.glb src/modelli/carrello-rustwing.glb
import { readFileSync, writeFileSync, mkdtempSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { spawnSync } from 'node:child_process';

const qui = dirname(fileURLToPath(import.meta.url));
let src = readFileSync(join(qui, 'prepara-carrello.mjs'), 'utf8');
const prima = src;
src = src.replace("tbf: 'dentro' };", "tbf: 'dentro', rustwing: 'dentro' };")
  .replace("(x) => x < -0.8,", "(x) => x < -0.5,").replace("(x) => x > 0.8,", "(x) => x > 0.5,");
if ((src.match(/rustwing/g) || []).length < 1 || src === prima || !src.includes('x < -0.5') || !src.includes('x > 0.5')) throw new Error('prepara-carrello.mjs è cambiato: rivedere i ritocchi');
const cartella = mkdtempSync(join(tmpdir(), 'carrello-rustwing-'));
const file = join(cartella, 'prepara-carrello.mjs');
writeFileSync(file, src);
const r = spawnSync(process.execPath, [file, ...process.argv.slice(2)], { stdio: 'inherit', env: process.env });
process.exit(r.status ?? 1);
