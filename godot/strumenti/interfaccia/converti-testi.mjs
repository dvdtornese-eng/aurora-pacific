// converti.mjs — dai dizionari del gioco (src/lingua/*.js) al file testi.csv per Godot (formato traduzioni: keys,en,it,es,fr,de,ja,pt).
// Uso:  node converti.mjs [--dizionari PERCORSO/dizionari.js] [--csv PERCORSO/testi.csv]
// Legge i dizionari VERI con gli stessi due passaggi di src/lingua.js (chiavi esatte: l'ultima vince; chiavi con {}: la prima vince)
// e scrive una riga per chiave. Non tocca nulla nel gioco. Esce con 1 se trova errori nei segnaposto.
// Segnaposto: in gioco `{}` prende i pezzi in ordine; `{1}` `{2}`… prendono il pezzo numero N. In Godot si scrive `{0}`, `{1}`…
// (indice da 0): `String.format` con un array di pezzi. Il pezzo di ogni `{}` della chiave deve comparire almeno una volta nella traduzione.
import fs from 'node:fs';
import path from 'node:path';
import { pathToFileURL, fileURLToPath } from 'node:url';

export const LINGUE = ['en', 'it', 'es', 'fr', 'de', 'ja', 'pt'];
const QUI = path.dirname(fileURLToPath(import.meta.url));
// i dizionari del gioco di oggi
const DIZ_PREDEFINITO = path.resolve(QUI, '../../../app-sorgenti/aurora-squadron/pacifico/src/lingua/dizionari.js');

// Ordine dei file come in dizionari.js: it-interfaccia, missioni, radio, carriera, scuola, varie, menu, hud, lato.
// Carica i dizionari di tutte le lingue (la stessa forma di DIZIONARI).
export async function caricaDizionari(percorso) {
  const mod = await import(pathToFileURL(path.resolve(percorso)).href);
  return mod.DIZIONARI;
}

// Passaggio di src/lingua.js: esatte (ultima vince) e modelli (prima vince, ordinati per lunghezza decrescente, a parità l'ordine d'arrivo).
export function costruisciLingua(elenchi) {
  const esatte = new Map();
  const modelli = [];
  for (const d of elenchi) {
    for (const [en, val] of Object.entries(d)) {
      if (en.includes('{}')) modelli.push({ en, val, lunga: en.length });
      else esatte.set(en, val);
    }
  }
  modelli.sort((a, b) => b.lunga - a.lunga);
  return { esatte, modelli };
}

// «{}» e «{n}» del dizionario → «{0}», «{1}»… di Godot (indice da zero). Restituisce anche i pezzi usati.
export function aGodot(testo) {
  let k = 0;
  const usati = [];
  const out = testo.replace(/\{(\d*)\}/g, (_, n) => {
    const i = n ? +n - 1 : k++;
    usati.push(i);
    return `{${i}}`;
  });
  return { out, usati };
}

// Il numero di pezzi della chiave e i controlli sulla traduzione. Restituisce la lista dei problemi (stringhe).
export function controllaSegnaposto(chiave, valore, lingua) {
  const n = (chiave.match(/\{\}/g) || []).length;
  const { usati } = aGodot(valore);
  const problemi = [];
  if (/\{0\}/.test(valore)) problemi.push(`${lingua}: {0} non è un pezzo del dizionario`);
  const fuori = usati.filter(i => i >= n);
  if (fuori.length) problemi.push(`${lingua}: segnaposto in più (${fuori.map(i => i + 1).join(',')}) rispetto alla chiave con ${n} pezzi`);
  if (n > 0) {
    const mancanti = [...Array(n).keys()].filter(i => !usati.includes(i));
    if (mancanti.length) problemi.push(`${lingua}: pezzo non usato nella traduzione (${mancanti.map(i => i + 1).join(',')})`);
  }
  if (/[{}]/.test(valore.replace(/\{\d*\}/g, ''))) problemi.push(`${lingua}: parentesi graffa senza pezzo`);
  return problemi;
}

// Le righe per Godot: una per chiave inglese unica. Plain: valore dell'ultima occorrenza (come lingua.js).
// Modelli: valore della prima occorrenza. L'ordine: prima i modelli nell'ordine di lingua.js, poi le frasi semplici.
export function righe(DIZIONARI) {
  const perLingua = {};
  for (const l of LINGUE.slice(1)) perLingua[l] = costruisciLingua(DIZIONARI[l]);
  const it = perLingua.it;
  const modelliChiavi = [];
  const visti = new Set();
  for (const m of it.modelli) if (!visti.has(m.en)) { visti.add(m.en); modelliChiavi.push(m.en); }
  const semplici = [...it.esatte.keys()];
  const chiavi = [...modelliChiavi, ...semplici];
  const problemi = [];
  const sospette = [];
  const tabella = [];
  for (const chiave of chiavi) {
    const modello = chiave.includes('{}');
    const riga = { chiave, en: aGodot(chiave).out, valori: {} };
    for (const l of LINGUE.slice(1)) {
      const { esatte, modelli } = perLingua[l];
      let val;
      if (modello) val = modelli.find(m => m.en === chiave).val;
      else val = esatte.get(chiave);
      if (val === undefined) { problemi.push(`${l}: manca «${chiave}»`); val = ''; }
      riga.valori[l] = aGodot(val).out;
      problemi.push(...controllaSegnaposto(chiave, val, l));
      if (val === chiave && l !== 'en' && !/^[\s\d.:%/+\-(),]*$/.test(chiave)) sospette.push(`${l}: uguale all'inglese «${chiave}»`);
    }
    tabella.push(riga);
  }
  // doppioni con valori diversi (una chiave semplice compare più volte in file diversi: vince l'ultima; come nel gioco)
  for (const l of LINGUE.slice(1)) {
    const conta = new Map();
    for (const d of DIZIONARI[l]) for (const [k, v] of Object.entries(d)) {
      if (!conta.has(k)) conta.set(k, new Set());
      conta.get(k).add(v);
    }
    for (const [k, s] of conta) if (s.size > 1 && !k.includes('{}')) sospette.push(`${l}: doppione con valori diversi (vince l'ultimo) «${k}» → «${[...s].at(-1)}»`);
  }
  return { tabella, problemi, sospette };
}

// CSV con virgolette dove serve (campi con virgola, virgolette, a capo o spazi ai bordi).
export function campo(s) {
  return /[",\n\r]|^\s|\s$/.test(s) ? '"' + s.replace(/"/g, '""') + '"' : s;
}

export function scriviCsv(tabella, percorso) {
  const intestazione = ['keys', ...LINGUE].join(',');
  const corpo = tabella.map(r => [r.chiave, r.en, ...LINGUE.slice(1).map(l => r.valori[l])].map(campo).join(','));
  fs.writeFileSync(percorso, [intestazione, ...corpo].join('\n') + '\n', 'utf8');
}

async function main() {
  const arg = (nome, predefinito) => { const i = process.argv.indexOf(nome); return i > 0 ? process.argv[i + 1] : predefinito; };
  const dizPath = arg('--dizionari', DIZ_PREDEFINITO);
  const csvPath = arg('--csv', path.resolve(QUI, '../../lingue/testi.csv'));
  const DIZIONARI = await caricaDizionari(dizPath);
  const { tabella, problemi, sospette } = righe(DIZIONARI);
  scriviCsv(tabella, csvPath);
  // l'ordine delle frasi coi buchi: serve al gioco esportato, dove il CSV non c'è
  fs.writeFileSync(path.join(path.dirname(csvPath), 'modelli.json'), JSON.stringify(tabella.map(r => r.chiave).filter(k => k.includes('{}')), null, 0) + '\n');
  const modelli = tabella.filter(r => r.chiave.includes('{}')).length;
  console.log(`dizionari: ${dizPath}`);
  console.log(`righe nel CSV: ${tabella.length} (frasi con {}: ${modelli}, semplici: ${tabella.length - modelli})`);
  console.log(`errori nei segnaposto: ${problemi.length}`);
  for (const p of problemi.slice(0, 50)) console.log('  ' + p);
  console.log(`sospette (non bloccano): ${sospette.length}`);
  if (process.env.VERBOSO) for (const s of sospette) console.log('  ' + s);
  console.log(`scritto: ${csvPath}`);
  process.exitCode = problemi.length ? 1 : 0;
}

if (process.argv[1] && fileURLToPath(import.meta.url) === path.resolve(process.argv[1])) main();
