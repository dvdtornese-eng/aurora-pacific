// Controllo di build: niente buchi negli elenchi.
// 1) ogni frase della radio (FRASI in src/radio.js) è [chi, cosa, nemico?] con chi e cosa testi non vuoti, e ogni elenco ha almeno una frase;
// 2) nel codice di src/ nessun elenco letterale con virgole sciolte («[a,,b]», «[,a]»): sono buchi che a runtime danno
//    «undefined is not iterable». Le destrutturazioni come «([, x]) =>» e «const [, b] = …» sono permesse.
import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';
const PAC = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const errori = [];

// 1) frasi radio
const radio = fs.readFileSync(path.join(PAC, 'src/radio.js'), 'utf8');
const a = radio.indexOf('const FRASI = {'), b = radio.indexOf('\n};', a) + 3;
if (a < 0 || b < 3) errori.push('src/radio.js: non trovo la tabella FRASI');
else {
  const F = new Function(radio.slice(a, b).replace('const FRASI = ', 'return ') + '\n')();
  for (const [k, l] of Object.entries(F)) {
    if (!Array.isArray(l) || !l.length) { errori.push(`radio FRASI.${k}: elenco vuoto o non elenco`); continue; }
    for (let i = 0; i < l.length; i++) {
      const f = l[i];
      if (!Array.isArray(f) || typeof f[0] !== 'string' || !f[0] || typeof f[1] !== 'string' || !f[1]) errori.push(`radio FRASI.${k}[${i}]: frase mal formata ${JSON.stringify(f)}`);
    }
  }
}

// 2) virgole sciolte nel codice (tolti commenti e stringhe)
function giro(d) {
  for (const f of fs.readdirSync(d, { withFileTypes: true })) {
    const p = path.join(d, f.name);
    if (f.isDirectory()) giro(p);
    else if (p.endsWith('.js')) {
      const t = fs.readFileSync(p, 'utf8');
      const r = t.replace(/\/\*[\s\S]*?\*\//g, m => m.replace(/[^\n]/g, ' ')).replace(/\/\/[^\n]*/g, m => ' '.repeat(m.length))
        .replace(/'(?:\\.|[^'\\\n])*'|"(?:\\.|[^"\\\n])*"|`(?:\\.|[^`\\])*`/g, m => m.replace(/[^\n]/g, 'x'));
      const re = /,\s*,|\[\s*,/g;
      let m;
      while ((m = re.exec(r))) {
        const l = r.slice(0, m.index).split('\n').length;
        // parentesi quadra che racchiude il buco: se dopo la chiusura c'è «=» o «, …) =>» o «) =>» è una destrutturazione
        let ap = m.index, prof = 0;
        for (; ap >= 0; ap--) { if (r[ap] === ']') prof++; else if (r[ap] === '[') { if (!prof) break; prof--; } }
        let ch = m.index + 1; prof = 0;
        for (; ch < r.length; ch++) { if (r[ch] === '[') prof++; else if (r[ch] === ']') { if (!prof) break; prof--; } }
        if (/^\]\s*(=[^=]|\)?\s*=>|,[^()]*\)\s*=>)/.test(r.slice(ch, ch + 120))) continue;
        errori.push(`${path.relative(PAC, p)}:${l}: elenco con buco → ${t.split('\n')[l - 1].trim().slice(0, 90)}`);
      }
    }
  }
}
giro(path.join(PAC, 'src'));

if (errori.length) { console.error('buchi trovati:\n' + errori.join('\n')); process.exit(1); }
console.log('controlla-buchi: ok');
