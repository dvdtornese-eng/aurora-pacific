// Chi possiede quale file (18/12). Legge PROPRIETA.json (una riga per regola, vale la prima che corrisponde).
//   node strumenti/controlla-proprieta.mjs                 controlla che OGNI file di src/ abbia un proprietario (nella build)
//   node strumenti/controlla-proprieta.mjs --di src/x.js   dice di chi è un file
//   node strumenti/controlla-proprieta.mjs --diff origin/main   quali aree tocca la differenza (per l'agente di controllo)
//   node strumenti/controlla-proprieta.mjs --riepilogo     quanti file per area
// Serve a tenere separati i lavori in parallelo: ogni agente fisso lavora nei propri file; dove la modifica tocca un'altra area
// (o main.js/registro.js) lo deve dire e la guardia (agente «qa») la controlla prima di pubblicare.
import fs from 'node:fs'; import path from 'node:path'; import { execFileSync } from 'node:child_process';
import { PAC, REPO } from './comune.mjs';

const conf = JSON.parse(fs.readFileSync(path.join(PAC, 'PROPRIETA.json'), 'utf8'));
const radiceGioco = path.relative(REPO, PAC).split(path.sep).join('/');

function glob(g) {
  let r = '', i = 0;
  while (i < g.length) {
    const c = g[i];
    if (c === '*' && g[i + 1] === '*') { r += '.*'; i += 2; if (g[i] === '/') i++; }
    else if (c === '*') { r += '[^/]*'; i++; }
    else if (c === '{') { const f = g.indexOf('}', i); r += '(?:' + g.slice(i + 1, f).split(',').map(x => x.replace(/[.+^$()|[\]\\?]/g, '\\$&').replace(/\*/g, '[^/]*')).join('|') + ')'; i = f + 1; }
    else { r += c.replace(/[.+^$()|[\]\\?]/g, '\\$&'); i++; }
  }
  return new RegExp('^' + r + '$');
}
const regole = conf.regole.flatMap(([area, gl]) => gl.map(g => ({ area, g, re: glob(g.startsWith('@/') ? g.slice(2) : (radiceGioco + '/' + g)) })));
export const proprietario = fRepo => (regole.find(r => r.re.test(fRepo)) || {}).area || null;   // fRepo: percorso dalla radice del repo

function tutti(dir, fuori = []) {
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    if (['node_modules', 'dist', '.git'].includes(e.name)) continue;
    const f = path.join(dir, e.name);
    if (e.isDirectory()) tutti(f, fuori); else fuori.push(path.relative(REPO, f).split(path.sep).join('/'));
  }
  return fuori;
}
const arg = n => { const i = process.argv.indexOf(n); return i >= 0 ? process.argv[i + 1] : null; };

if (import.meta.filename === process.argv[1]) {
  if (arg('--di')) { const f = arg('--di'); const rel = path.isAbsolute(f) ? path.relative(REPO, f) : (fs.existsSync(path.join(REPO, f)) ? f : path.join(radiceGioco, f)); console.log(proprietario(rel.split(path.sep).join('/')) || 'NESSUNO'); process.exit(0); }
  if (arg('--diff')) {
    const mod = execFileSync('git', ['diff', '--name-only', arg('--diff')], { cwd: REPO }).toString().split('\n').filter(Boolean);
    const per = {}; for (const f of mod) (per[proprietario(f) || 'NESSUNO'] ||= []).push(f);
    for (const [a, fs_] of Object.entries(per)) console.log(`${a.padEnd(14)} ${fs_.length} file${a === 'NESSUNO' ? '  ← senza proprietario' : ''}`);
    const aree = Object.keys(per).filter(a => a !== 'qa');
    console.log(aree.length > 1 ? `ATTENZIONE: la modifica tocca ${aree.length} aree (${aree.join(', ')}): serve il via libera della guardia (qa).` : 'una sola area: ok');
    process.exit(0);
  }
  const tracciati = tutti(REPO).filter(f => !f.startsWith('.git/'));
  const gioco = tracciati.filter(f => f.startsWith(radiceGioco + '/src/'));
  const senza = gioco.filter(f => !proprietario(f));
  const conta = {}; for (const f of tracciati) { const a = proprietario(f); if (a) conta[a] = (conta[a] || 0) + 1; }
  if (process.argv.includes('--riepilogo')) console.log(conta);
  console.log(`${senza.length ? 'NO  ' : 'ok  '} ogni file di src/ ha un proprietario (${gioco.length} file in ${Object.keys(conta).length} aree)`, senza.slice(0, 8).join(' '));
  const aree = new Set(Object.keys(conf.aree)), usate = new Set(conf.regole.map(r => r[0]));
  const orfane = [...usate].filter(a => !aree.has(a));
  console.log(`${orfane.length ? 'NO  ' : 'ok  '} le regole usano solo aree dichiarate`, orfane.join(' '));
  process.exit(senza.length || orfane.length ? 1 : 0);
}
