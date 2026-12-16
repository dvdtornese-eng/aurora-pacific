// Controllo della lingua italiana (16/12): elenca le frasi inglesi che NON hanno traduzione nei dizionari src/lingua/it-*.js.
// NON blocca mai la build (esce sempre con 0): è un avviso. Guarda i testi che si possono leggere senza avviare il gioco:
// l'HTML (index.html: testo e attributi), nome, testo e luogo di tutte le missioni, le frasi della radio (radio.js).
// Per il resto (menu composti, HUD, volo) c'è strumenti/prova-lingua-browser.mjs, che apre il gioco vero.
// Uso: node strumenti/controlla-lingua.mjs     (con  --tutto  elenca anche le frasi coperte)
import fs from 'node:fs'; import path from 'node:path';
const PAC = path.resolve(import.meta.dirname, '..');
const dir = path.join(PAC, 'src/lingua');
const esatte = new Set(); const modelli = [];
for (const f of fs.readdirSync(dir).filter(f => /^it-.*\.js$/.test(f))) {
  const d = (await import(path.join(dir, f))).default;
  for (const k of Object.keys(d)) {
    if (k.includes('{}')) modelli.push(new RegExp('^' + k.split('{}').map(p => p.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')).join('.+?') + '$', 's'));
    else { esatte.add(k); }
  }
}
const coperta = s => {
  s = s.trim();
  if (!/[A-Za-z]{2}/.test(s)) return true;
  if (/^[A-Z0-9][A-Za-z0-9.+\-↑↓ ]{0,14}$/.test(s) && s.split(' ').length <= 2 && !/[a-z]{3} [a-z]{3}/.test(s) && !/ [a-z]/.test(s)) return true;   // sigle, tasti e nomi propri (MUSTANG, D-PAD ↑, Chung Mu): uguali in italiano
  if (esatte.has(s) || modelli.some(r => r.test(s))) return true;
  const m = /^(.*?)([.…:!?]+)$/.exec(s);
  return !!(m && (esatte.has(m[1]) || modelli.some(r => r.test(m[1]))));
};
const mancano = new Map();   // frase → dove
const guarda = (s, dove) => { if (s && !coperta(s) && !mancano.has(s.trim())) mancano.set(s.trim(), dove); };

// 1. l'HTML: testo tra i tag e attributi che si leggono
const html = fs.readFileSync(path.join(PAC, 'index.html'), 'utf8').replace(/<!--[\s\S]*?-->/g, '').replace(/<(script|style)[\s\S]*?<\/\1>/g, '');
for (const m of html.matchAll(/>([^<>]+)</g)) guarda(m[1].replace(/&amp;/g, '&').replace(/&middot;/g, '·').replace(/\s+/g, ' '), 'index.html');
for (const m of html.matchAll(/\b(?:title|aria-label|placeholder|alt|data-titolo|data-breve)="([^"]+)"/g)) guarda(m[1].replace(/&amp;/g, '&'), 'index.html (attributo)');

// 2. le missioni (importa la simulazione: solo dati)
try {
  const { MISSIONI, SOPRAVVIVENZA, CAPITOLI } = await import(path.join(PAC, 'src/sim/missioni.js'));
  for (const m of [...MISSIONI, SOPRAVVIVENZA]) {
    guarda(m.nome, `missione ${m.id}`); guarda(m.testo, `missione ${m.id}`); guarda(m.zona?.luogo, `missione ${m.id}`);
    if (m.asso) { guarda(m.asso.nome, `asso ${m.id}`); guarda(m.asso.frase, `asso ${m.id}`); guarda(m.asso.perso, `asso ${m.id}`); guarda(m.asso.sfida, `asso ${m.id}`); }
  }
  for (const c of CAPITOLI || []) guarda(c.nome, 'capitolo');
} catch (e) { console.log('(missioni non lette: ' + e.message.split('\n')[0] + ')'); }

// 3. la radio: le coppie ['CHI', 'frase'] di radio.js
const radio = ['radio.js', 'radio-giap.js'].map(f => fs.existsSync(path.join(PAC, 'src', f)) ? fs.readFileSync(path.join(PAC, 'src', f), 'utf8') : '').join('\n');
for (const m of radio.matchAll(/\[\s*'([A-Z][A-Z0-9 .'-]*)'\s*,\s*('(?:[^'\\]|\\.)*'|"(?:[^"\\]|\\.)*")/g)) {
  let frase; try { frase = eval(m[2]); } catch { continue; }   // solo una stringa letterale del nostro codice
  guarda(frase, 'radio.js');
}

if (mancano.size === 0) console.log(`lingua: ${esatte.size + modelli.length} voci, nessuna frase senza traduzione tra HTML, missioni e radio`);
else {
  console.log(`lingua: AVVISO, ${mancano.size} frasi senza traduzione italiana (la build continua). Aggiungile a src/lingua/it-*.js:`);
  let n = 0; for (const [s, d] of mancano) { if (n++ < (process.argv.includes('--tutto') ? 1e9 : 60)) console.log(`  [${d}] ${JSON.stringify(s)}`); }
  if (mancano.size > 60 && !process.argv.includes('--tutto')) console.log(`  … e altre ${mancano.size - 60}`);
}
process.exit(0);
