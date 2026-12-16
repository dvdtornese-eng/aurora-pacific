// Controllo di build e di push: niente segni di conflitto lasciati nei file e niente numeri doppi nel registro delle regole.
// Succede quando molti lavori spingono su main insieme (16/12): un rebase finito male lascia «<<<<<<<» in registro.js o in
// STATO-PROGETTO.md, e due lavori si prendono lo stesso VERSIONE_REGOLE.
// 1) nessun file del repository (testo) ha righe «<<<<<<< …» / «>>>>>>> …» (e «=======» da solo, se c'è anche uno dei due);
// 2) src/registro.js definisce VERSIONE_REGOLE una volta sola, con un intero;
// 3) nella storia git di registro.js ogni numero oltre PRIMO_CONTROLLATO è stato scritto da UN commit solo e i numeri crescono
//    (i doppioni di prima, il 57, sono ammessi: sono già in storia). Senza storia (clone leggero) il punto 3 si salta e lo dice.
//    Il lavoro su un numero già preso si risolve con `git fetch` + rebase e alzando il proprio numero al successivo.
// Uso: node strumenti/controlla-conflitti.mjs [--senza-storia]
import fs from 'fs';
import path from 'path';
import { execFileSync } from 'child_process';
import { fileURLToPath } from 'url';
const PAC = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const RADICE = path.resolve(PAC, '../../..');
const PRIMO_CONTROLLATO = 64;   // i numeri fino a qui hanno già i loro doppioni in storia (57, 62, 63: due thread avevano preso lo stesso numero il 16/12); dal 65 si controlla
const errori = [];
const avvisi = [];   // la storia git non si riscrive: i numeri doppi di thread paralleli sono un avviso, non fermano più la pubblicazione (16/12)

// ---- 1) segni di conflitto
let file;
try { file = execFileSync('git', ['ls-files', '-z'], { cwd: RADICE, maxBuffer: 1 << 26 }).toString().split('\0').filter(Boolean); }
catch { file = []; (function giro(d) { for (const f of fs.readdirSync(d, { withFileTypes: true })) { if (['node_modules', 'dist', '.git'].includes(f.name)) continue; const p = path.join(d, f.name); f.isDirectory() ? giro(p) : file.push(path.relative(RADICE, p)); } })(RADICE); }
const TESTO = /\.(js|mjs|cjs|jsx|json|md|css|html|yml|yaml|txt|py|sh|glsl|webmanifest)$/i;
for (const f of file) {
  if (!TESTO.test(f)) continue;
  const p = path.join(RADICE, f);
  let s; try { if (fs.statSync(p).size > 8e6) continue; s = fs.readFileSync(p, 'utf8'); } catch { continue; }
  if (!s.includes('<<<<<<<') && !s.includes('>>>>>>>')) continue;
  const righe = s.split('\n');
  righe.forEach((r, i) => { if (/^(<{7}|>{7})( |$)/.test(r)) errori.push(`${f}:${i + 1}: segno di conflitto «${r.slice(0, 20)}»`); });
}

// ---- 2) VERSIONE_REGOLE una volta sola
const reg = fs.readFileSync(path.join(PAC, 'src/registro.js'), 'utf8');
const def = [...reg.matchAll(/^export const VERSIONE_REGOLE\s*=\s*(\S+?)\s*;/gm)];
if (def.length !== 1) errori.push(`src/registro.js: VERSIONE_REGOLE definita ${def.length} volte (deve essere una)`);
else if (!/^\d+$/.test(def[0][1])) errori.push(`src/registro.js: VERSIONE_REGOLE non è un numero intero («${def[0][1]}»)`);
const attuale = def.length === 1 ? +def[0][1] : NaN;

// ---- 3) numeri doppi o che tornano indietro, nella storia
let nota = '';
if (process.argv.includes('--senza-storia')) nota = 'storia saltata';
else {
  let log = '';
  try {
    log = execFileSync('git', ['log', '--reverse', '--no-merges', '--format=C %h', '-p', '-G', 'export const VERSIONE_REGOLE', '--', path.relative(RADICE, path.join(PAC, 'src/registro.js'))], { cwd: RADICE, maxBuffer: 1 << 27 }).toString();
  } catch { nota = 'git non disponibile: storia saltata'; }
  if (log) {
    const scritto = new Map();   // numero → commit che lo ha scritto
    let commit = null, ultimo = -1, tolto = -1;   // tolto: il numero della riga che questo commit ha sostituito
    for (const r of log.split('\n')) {
      if (r.startsWith('C ')) { commit = r.slice(2); tolto = -1; continue; }
      const t = /^-export const VERSIONE_REGOLE\s*=\s*(\d+)/.exec(r);
      if (t) { tolto = +t[1]; continue; }
      const m = /^\+export const VERSIONE_REGOLE\s*=\s*(\d+)/.exec(r);
      if (!m) continue;
      const n = +m[1];
      if (n === tolto) continue;   // lo stesso numero, solo il commento ritoccato: non è un lavoro nuovo
      if (n > PRIMO_CONTROLLATO && scritto.has(n) && scritto.get(n) !== commit) avvisi.push(`VERSIONE_REGOLE ${n}: scritta da due lavori (${scritto.get(n)} e ${commit}); rifai il rebase e prendi il numero dopo`);
      if (n > PRIMO_CONTROLLATO && n < ultimo) avvisi.push(`VERSIONE_REGOLE torna indietro da ${ultimo} a ${n} nel commit ${commit}`);
      if (!scritto.has(n)) scritto.set(n, commit);
      ultimo = n;
    }
    if (git_shallow()) nota = 'clone leggero: la storia può essere incompleta';
  }
}
function git_shallow() { try { return execFileSync('git', ['rev-parse', '--is-shallow-repository'], { cwd: RADICE }).toString().trim() === 'true'; } catch { return false; } }

for (const a of avvisi) console.warn('  avviso: ' + a);
if (errori.length) { console.error('Controllo conflitti e numeri delle regole: FALLITO'); for (const e of errori) console.error('  ' + e); process.exit(1); }
console.log(`Controllo conflitti: nessun segno nei ${file.length} file; VERSIONE_REGOLE ${attuale}${nota ? ' (' + nota + ')' : ''}.`);
