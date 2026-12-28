// Apre ogni missione del menu avendo SOLO il pacchetto di partenza e i suoi, com'è nel browser: se le manca un file, o uno script si
// ferma, qui è rosso e non si pubblica. Prima il menu e l'hangar, con la partenza sola: chi apre il gioco non ha ancora altro.
// Alcune si aprono anche come su un telefono («op3-m1@telefono»): immagini ridotte per i mezzi degli altri, sagome che si completano in volo.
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
const tutte = fs.readdirSync(path.join(RADICE, 'godot/dati/campagna/missioni')).filter((f) => f.endsWith('.json')).map((f) => f.slice(0, -5)).concat('dogfight', 'libera', 'sopravvivenza', 'scuola', 'atollo');   // e i voli liberi (godot/modi)

const MENU = ['menu', 'hangar'], NIENTE = path.join(CASA, 'niente');
fs.mkdirSync(NIENTE);
// le battaglie con più mezzi, una con la livrea, una che parte dal ponte
const DA_TELEFONO = ['atollo', 'libera', 'dogfight', 'op3-m1', 'op2-m1'].map((id) => `${id}@telefono`);
// Godot parte da una cartella vuota: avviato dentro il progetto troverebbe sul disco i file che nei pacchetti mancano
const apri = (chi) => new Promise((fatto) => {
  const [id, come] = chi.split('@'), volo = !MENU.includes(id);
  const casa = path.join(CASA, chi);
  fs.mkdirSync(casa);
  let detto = '';
  const p = spawn(GODOT, ['--headless', '--rendering-method', 'gl_compatibility', '--main-pack', path.join(DA, 'index.pck'), '--quit-after', String(FOTOGRAMMI),
    '--', `--pacchetti=${volo ? path.join(DA, 'pacchetti') : NIENTE}`, '--profilo=web', ...(come ? ['--telefono'] : []), ...(volo ? ['--scena=volo', `--missione=${id}`] : [`--scena=${id}`])], { cwd: casa, env: { ...process.env, HOME: casa, XDG_DATA_HOME: casa }, timeout: SCADE });
  for (const s of [p.stdout, p.stderr]) s.on('data', (d) => { detto += d; });
  p.on('close', (codice) => {
    let errori = [...new Set(detto.split('\n').filter((r) => /^(SCRIPT |SHADER )?ERROR/.test(r) && !CHIUSURA.test(r)))];
    // menu e hangar partono senza nessun pacchetto e senza il loro elenco: i suoni del volo nel browser «devono arrivare», qui sembrano
    // mancare. Si tolgono solo le voci il cui file c'è nel progetto e non è un suono del menu (musica_menu, ui_).
    if (!volo) {
      const dopo = new Set(errori.map((r) => r.match(/suoni\.json: (.+?): manca res:\/\/(audio\/suoni\/(.+))$/))
        .filter((m) => m && !/^(musica_menu|ui_)/.test(m[3]) && fs.existsSync(path.join(RADICE, 'godot', m[2].trim()))).map((m) => m[1]));
      errori = errori.filter((r) => { const m = r.match(/suoni\.json: (.+?): (manca|nessun file)/); return !m || !dopo.has(m[1]); });
    }
    if (codice !== 0) errori.push(`uscito con ${codice}`);
    if (!detto.includes(`SCENA ${volo ? 'volo' : id}`)) errori.push(volo ? 'il volo non è cominciato' : 'non si è aperto');
    fatto({ id: chi, errori });
  });
});

const coda = chieste.length ? [...chieste] : [...MENU, ...tutte, ...DA_TELEFONO], rosse = [];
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
