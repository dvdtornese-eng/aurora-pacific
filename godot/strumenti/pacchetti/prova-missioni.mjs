// Apre ogni missione del menu avendo SOLO il pacchetto di partenza e i suoi, com'è nel browser: se le manca un file, o uno script si
// ferma, qui è rosso e non si pubblica.
//   node godot/strumenti/pacchetti/prova-missioni.mjs godot-prove/pacchi/web [op3-m1 …]
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { spawn } from 'node:child_process';
import { RADICE, godot } from '../collaudi/comune.mjs';

const FOTOGRAMMI = 600, SCADE = 180000;
// Godot chiuso di colpo a metà volo conta ciò che era ancora in uso: dipende dall'istante, non dai pacchetti, e nel browser non si chiude mai
const CHIUSURA = /^ERROR: \d+ (resources still in use|RID allocations .* leaked) at exit/;
const [cartella, ...chieste] = process.argv.slice(2);
if (!cartella || !fs.existsSync(path.join(cartella, 'index.pck'))) { console.error('uso: prova-missioni.mjs <cartella di confeziona.mjs> [missioni]'); process.exit(2); }
const DA = path.resolve(cartella), GODOT = godot(), CASA = fs.mkdtempSync(path.join(os.tmpdir(), 'missioni-'));
const tutte = fs.readdirSync(path.join(RADICE, 'godot/dati/campagna/missioni')).filter((f) => f.endsWith('.json')).map((f) => f.slice(0, -5)).concat('dogfight', 'libera', 'sopravvivenza');   // e i voli liberi (godot/modi)

const apri = (id) => new Promise((fatto) => {
  const casa = path.join(CASA, id);
  fs.mkdirSync(casa);
  let detto = '';
  const p = spawn(GODOT, ['--headless', '--rendering-method', 'gl_compatibility', '--main-pack', path.join(DA, 'index.pck'), '--quit-after', String(FOTOGRAMMI),
    '--', `--pacchetti=${path.join(DA, 'pacchetti')}`, '--profilo=web', '--scena=volo', `--missione=${id}`], { env: { ...process.env, HOME: casa, XDG_DATA_HOME: casa }, timeout: SCADE });
  for (const s of [p.stdout, p.stderr]) s.on('data', (d) => { detto += d; });
  p.on('close', (codice) => {
    const errori = [...new Set(detto.split('\n').filter((r) => /^(SCRIPT |SHADER )?ERROR/.test(r) && !CHIUSURA.test(r)))];
    if (codice !== 0) errori.push(`uscito con ${codice}`);
    if (!detto.includes('SCENA volo')) errori.push('il volo non è cominciato');
    fatto({ id, errori });
  });
});

const coda = chieste.length ? [...chieste] : [...tutte], rosse = [];
let provate = 0;
await Promise.all(Array.from({ length: Math.min(os.cpus().length, 4) }, async () => {
  while (coda.length) {
    const { id, errori } = await apri(coda.shift());
    provate++;
    if (errori.length) { rosse.push(id); console.log(`  NO  ${id}\n        ${errori.slice(0, 4).join('\n        ')}`); }
  }
}));
fs.rmSync(CASA, { recursive: true, force: true });
console.log(`MISSIONI: ${rosse.length ? 'FAIL' : 'PASS'} · ${provate} aperte dai pacchetti, ${rosse.length} rosse`);
process.exit(rosse.length || !provate ? 1 : 0);
