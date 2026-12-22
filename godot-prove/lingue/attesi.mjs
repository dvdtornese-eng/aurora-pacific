// attesi.mjs — genera attesi.json: per ogni lingua, il risultato VERO di src/lingua.js (il motore del gioco, con i dizionari del repo)
// per un campione di frasi con seme fisso, più tutte le frasi semplici e un giro su tutti i modelli con i buchi {}.
// Il motore NON si riscrive: si importa lingua.js con una finta finestra (`location`, `navigator`) e si chiede `tr()`.
// Uso: node attesi.mjs [--out attesi.json]   (ogni lingua gira in un processo a parte: lingua.js legge la lingua all'avvio)
import fs from 'node:fs';
import path from 'node:path';
import { execFileSync } from 'node:child_process';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { LINGUE, caricaDizionari, costruisciLingua } from './converti.mjs';

const QUI = path.dirname(fileURLToPath(import.meta.url));
const MOTORE = path.resolve(QUI, '../../app-sorgenti/aurora-squadron/pacifico/src/lingua.js');
const DIZIONARI_PATH = path.resolve(QUI, '../../app-sorgenti/aurora-squadron/pacifico/src/lingua/dizionari.js');
const SEME = 20261222;
const CAMPIONE = 300;

function generatore(seme) {           // mulberry32: stesso seme, stessa sequenza, su ogni macchina
  let s = seme >>> 0;
  return () => {
    s = (s + 0x6d2b79f5) >>> 0;
    let t = s;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}
const ESCAPA = s => s.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
function riempi(chiave, pezzi) {
  let i = 0;
  return chiave.replace(/\{\}/g, () => pezzi[i++]);
}

// Lavoro dentro il processo di una lingua: legge lingua.js con la lingua scelta e restituisce i casi.
// Ogni risultato si chiede a una copia NUOVA del motore (import con un numero diverso): la cache di lingua.js
// ricorda le frasi già tradotte e, se una traduzione è uguale a un'altra frase inglese (es. «FULL» in spagnolo,
// traduzione di «FULL HOUSE»), la risposta dipende dall'ordine delle chiamate. Qui si misura la risposta pulita.
async function figlio(lingua) {
  globalThis.location = { search: `?lingua=${lingua}` };
  const url = pathToFileURL(MOTORE).href;
  let copia = 0;
  const trFresco = async testo => (await import(`${url}?copia=${++copia}`)).tr(testo);
  const motore = await import(url);
  const DIZ = await caricaDizionari(DIZIONARI_PATH);
  const { modelli } = costruisciLingua(DIZ[lingua] || []);   // 'en': nessun dizionario (il gioco mostra l'inglese)
  // stesse chiavi uniche, nello stesso ordine di converti.mjs
  const semplici = [...costruisciLingua(DIZ.it).esatte.keys()];
  const modelliIt = [];
  const visti = new Set();
  for (const m of costruisciLingua(DIZ.it).modelli) if (!visti.has(m.en)) { visti.add(m.en); modelliIt.push(m.en); }
  const tutte = [...modelliIt, ...semplici];
  const parolePezzi = semplici.filter(k => /^[A-Za-z][A-Za-z ]{1,11}$/.test(k) && !k.includes('{}'));
  const rng = generatore(SEME);
  const pezziPer = chiave => {
    const n = (chiave.match(/\{\}/g) || []).length;
    return Array.from({ length: n }, () => (rng() < 0.5
      ? String(Math.floor(rng() * 9999))
      : parolePezzi[Math.floor(rng() * parolePezzi.length)]));
  };
  // lingua.js sceglie il modello più lungo: il caso vale solo se sceglie proprio quello giusto e i pezzi tornano uguali
  const regex = chiave => new RegExp('^' + chiave.split('{}').map(ESCAPA).join('(.+?)') + '$', 's');
  function valido(chiave, pezzi, filled) {
    if (lingua === 'en') return true;   // in inglese la frase resta com'è: non c'è scelta di modello
    for (const m of modelli) {
      const r = regex(m.en).exec(filled);
      if (!r) continue;
      if (m.en !== chiave) return false;
      return pezzi.every((p, i) => r[i + 1] === p);
    }
    return false;
  }
  const casi = [];
  const scartati = [];
  const aggiungi = async (tipo, chiave, pezzi) => {
    const filled = riempi(chiave, pezzi);
    if (chiave.includes('{}') && !valido(chiave, pezzi, filled)) { scartati.push({ chiave, pezzi, filled }); return; }
    casi.push({ tipo, chiave, pezzi, filled, atteso: await trFresco(filled) });
  };
  // 1) campione a caso con seme fisso
  for (let i = 0; i < CAMPIONE; i++) {
    const chiave = tutte[Math.floor(rng() * tutte.length)];
    await aggiungi('campione', chiave, pezziPer(chiave));
  }
  // 2) tutte le frasi semplici
  for (const k of semplici) await aggiungi('semplice', k, []);
  // 3) ogni modello con un giro di pezzi
  for (const k of modelliIt) await aggiungi('modello', k, pezziPer(k));
  return { lingua, rosa: motore.ROSA, casi, scartati, tutte: tutte.length };
}

async function main() {
  const i = process.argv.indexOf('--lingua');
  if (i > 0) { process.stdout.write(JSON.stringify(await figlio(process.argv[i + 1]))); return; }
  const o = process.argv.indexOf('--out');
  const out = o > 0 ? process.argv[o + 1] : path.join(QUI, 'attesi.json');
  const risultati = {};
  for (const l of LINGUE) {
    const testo = execFileSync(process.execPath, [fileURLToPath(import.meta.url), '--lingua', l], { encoding: 'utf8', maxBuffer: 1 << 28 });
    risultati[l] = JSON.parse(testo);
  }
  const DIZ = await caricaDizionari(DIZIONARI_PATH);
  const chiavi = [...costruisciLingua(DIZ.it).esatte.keys()];
  const tutteChiavi = [...new Set([...costruisciLingua(DIZ.it).modelli.map(m => m.en), ...chiavi])];
  const json = {
    seme: SEME,
    campione: CAMPIONE,
    chiavi: tutteChiavi.map(k => ({ chiave: k, pezzi: (k.match(/\{\}/g) || []).length })),
    lingue: Object.fromEntries(LINGUE.map(l => [l, { rosa: risultati[l].rosa, casi: risultati[l].casi, scartati: risultati[l].scartati.length }])),
  };
  fs.writeFileSync(out, JSON.stringify(json));
  for (const l of LINGUE) {
    const c = risultati[l].casi;
    console.log(`${l}: casi ${c.length} (campione ${c.filter(x => x.tipo === 'campione').length}, semplici ${c.filter(x => x.tipo === 'semplice').length}, modelli ${c.filter(x => x.tipo === 'modello').length}), scartati per scelta di un altro modello: ${risultati[l].scartati.length}${risultati[l].scartati.length ? ' ' + JSON.stringify(risultati[l].scartati.slice(0, 2)) : ''}`);
  }
  console.log(`scritto: ${out}`);
}

main();
