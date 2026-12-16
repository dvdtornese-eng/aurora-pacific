// Controllo delle lingue (16/12): elenca le frasi inglesi che NON hanno traduzione nei dizionari src/lingua/{it,es,fr,de}-*.js
// (e le chiavi che una lingua non ha rispetto all'italiano, che è la lingua di riferimento).
// NON blocca mai la build (esce sempre con 0): è un avviso. Guarda i testi che si possono leggere senza avviare il gioco:
// l'HTML (index.html: testo e attributi), nome, testo e luogo di tutte le missioni, le frasi della radio (radio.js).
// Per il resto (menu composti, HUD, volo) c'è strumenti/prova-lingua-browser.mjs, che apre il gioco vero.
// Uso: node strumenti/controlla-lingua.mjs     (con  --tutto  elenca anche le frasi coperte)
import fs from 'node:fs'; import path from 'node:path';
const PAC = path.resolve(import.meta.dirname, '..');
const dir = path.join(PAC, 'src/lingua');
const NOMI = ['interfaccia', 'missioni', 'radio', 'carriera', 'scuola', 'varie', 'menu', 'hud', 'lato'];
const carica = async l => { const o = {}; for (const n of NOMI) { const f = path.join(dir, `${l}-${n}.js`); if (fs.existsSync(f)) Object.assign(o, (await import(f)).default); } return o; };
const LING = ['it', 'es', 'fr', 'de', 'ja', 'pt'];
const DIZ = {}; for (const l of LING) DIZ[l] = await carica(l);
const IT = DIZ.it;
const compila = d => { const e = new Set(); const m = []; for (const k of Object.keys(d)) { if (k.includes('{}')) m.push(new RegExp('^' + k.split('{}').map(p => p.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')).join('.+?') + '$', 's')); else e.add(k); } return { e, m }; };
let esatte = new Set(); let modelli = [];
const coperta = s => {
  s = s.trim();
  if (!/[A-Za-z]{2}/.test(s)) return true;
  if (/^[A-Z0-9][A-Za-z0-9.+\-↑↓ ]{0,14}$/.test(s) && s.split(' ').length <= 2 && !/[a-z]{3} [a-z]{3}/.test(s) && !/ [a-z]/.test(s)) return true;   // sigle, tasti e nomi propri (MUSTANG, D-PAD ↑, Chung Mu): uguali in italiano
  if (esatte.has(s) || modelli.some(r => r.test(s))) return true;
  const m = /^(.*?)([.…:!?]+)$/.exec(s);
  return !!(m && (esatte.has(m[1]) || modelli.some(r => r.test(m[1]))));
};
const frasi = new Map();   // frase → dove (tutte quelle trovate; la copertura si guarda dopo, lingua per lingua)
const guarda = (s, dove) => { if (s && !frasi.has(s.trim())) frasi.set(s.trim(), dove); };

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
  // le stesse cento missioni dalla parte del Giappone (missioni-lato.js riscrive nome, testo e luogo)
  const { applicaLato } = await import(path.join(PAC, 'src/missioni-lato.js'));
  applicaLato(true);
  for (const m of MISSIONI) { guarda(m.nome, `missione ${m.id} (Giappone)`); guarda(m.testo, `missione ${m.id} (Giappone)`); guarda(m.zona?.luogo, `missione ${m.id} (Giappone)`); }
  applicaLato(false);
} catch (e) { console.log('(missioni non lette: ' + e.message.split('\n')[0] + ')'); }

// 3. la radio: le coppie ['CHI', 'frase'] di radio.js
const radio = ['radio.js', 'radio-giap.js'].map(f => fs.existsSync(path.join(PAC, 'src', f)) ? fs.readFileSync(path.join(PAC, 'src', f), 'utf8') : '').join('\n');
for (const m of radio.matchAll(/\[\s*'([A-Z][A-Z0-9 .'-]*)'\s*,\s*('(?:[^'\\]|\\.)*'|"(?:[^"\\]|\\.)*")/g)) {
  let frase; try { frase = eval(m[2]); } catch { continue; }   // solo una stringa letterale del nostro codice
  guarda(frase, 'radio.js');
}


// 4. testi scritti in tabelle e messaggi del codice (fronte.js, cinegiornale.js e i messaggio('...') di main.js): ogni stringa
// letterale con almeno due parole inglesi (non un import, non un id). Qualche falso allarme è possibile: si risolve con una riga identica.
const leggiLetterali = (file, solo) => {
  const f = path.join(PAC, 'src', file); if (!fs.existsSync(f)) return;
  const t = fs.readFileSync(f, 'utf8').split('\n').filter(r => !/^\s*(import|\/\/|export .* from)/.test(r)).map(r => r.replace(/\/\/ .*$/, '')).join('\n');
  for (const m of t.matchAll(/'((?:[^'\\\n]|\\.){8,})'/g)) {
    const v = m[1].replace(/\\'/g, "'");
    if (!/^[A-Z][A-Za-z,'.;:!?\- ]*[a-z]{2,}[A-Za-z,'.;:!?\- ]* [A-Za-z]/.test(v) && !/^[A-Z][A-Z0-9' ,.!?()·×+-]{7,}$/.test(v)) continue;
    if (/^(en-US|aurora|http|#|\.|[a-z-]+ [a-z-]+:)/.test(v) || /^[a-z0-9 .#:-]+$/.test(v)) continue;
    if (solo && !solo.test(m[0])) continue;
    guarda(v, file);
  }
};
leggiLetterali('fronte.js'); leggiLetterali('cinegiornale.js'); leggiLetterali('main.js', /^'[A-Z][A-Z0-9 !?,.'()·×+-]+'$/);
// i consigli del primo volo (consigli.js): frasi in maiuscolo, anche con «·» e punti interrogativi
if (fs.existsSync(path.join(PAC, 'src/consigli.js'))) for (const m of fs.readFileSync(path.join(PAC, 'src/consigli.js'), 'utf8').matchAll(/'((?:[^'\\\n]|\\.){10,})'/g)) { const v = m[1].replace(/\\'/g, "'"); if (/^[A-Z0-9][A-Z0-9 ,.!?:·'()\/-]+$/.test(v) && v.includes(' ')) guarda(v, 'consigli.js'); }
const TUTTO = process.argv.includes('--tutto');
for (const l of LING) {
  const c = compila(DIZ[l]); esatte = c.e; modelli = c.m;
  const mancano = [...frasi].filter(([f]) => !coperta(f));
  const senzaChiave = Object.keys(IT).filter(k => !(k in DIZ[l]));   // chiavi che l'italiano ha e questa lingua no
  const vuote = Object.entries(DIZ[l]).filter(([k, v]) => !String(v).trim()).length;
  // la frase lunga di OPEN BATTLE deve contenere la traduzione della sua parte «You start right off their coast» (main.js ci inserisce la quota)
  const lunga = Object.keys(DIZ[l]).find(k => k.startsWith('June 1942. Zeros are coming in from the enemy island east of Midway.'));
  const corta = DIZ[l]['You start right off their coast'];
  const introOk = !lunga || !DIZ[l][lunga] || !corta || DIZ[l][lunga].includes(corta);
  const voci = Object.keys(DIZ[l]).length;
  if (!mancano.length && !senzaChiave.length && !vuote && introOk) { console.log(`lingua ${l}: ${voci} voci, tutto coperto (HTML, missioni, radio)`); continue; }
  console.log(`lingua ${l}: AVVISO (la build continua) — ${voci} voci; ${mancano.length} frasi trovate senza traduzione, ${senzaChiave.length} chiavi che mancano rispetto all'italiano, ${vuote} vuote${introOk ? '' : '; INTRO: la frase di OPEN BATTLE non contiene «You start right off their coast» tradotta'}`);
  let n = 0; for (const [f, d] of mancano) { if (n++ < (TUTTO ? 1e9 : 8)) console.log(`  [${d}] ${JSON.stringify(f)}`); }
  if (TUTTO) for (const k of senzaChiave) console.log(`  [manca rispetto a it] ${JSON.stringify(k)}`);
}
process.exit(0);
