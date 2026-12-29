// Mette insieme ciò che la Regia ha salvato nella repo nei file che leggono il gioco e la pagina: le scene
// (regia/scene/<scenario o missione>-<data e ora>.json → scene.txt, per ognuno vale l'ultima) e le missioni
// (regia/missioni/ → missioni.txt). Lo lancia .github/workflows/regia-scene.yml.
//   node laboratorio/online/scene.mjs <cartella di uscita> [cartella delle scene] [cartella delle missioni]
import { mkdirSync, readdirSync, readFileSync, writeFileSync } from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';
import { posto, confronta } from '../campagne.mjs';

const oggetto = x => !!x && typeof x === 'object' && !Array.isArray(x);

/** { scene: { scenario: differenze } }; un file che non si legge si salta, e resta buono quello di prima */
export function insieme(cartella) {
  const scene = {};
  let nomi = [];
  try { nomi = readdirSync(cartella).sort(); } catch { /* ancora nessuna scena */ }
  for (const nome of nomi) {
    const m = /^([a-z0-9]+(?:[_-][a-z0-9]+)*)-\d{14}\.json$/.exec(nome);    // «midway», «op1-m1»
    if (!m) continue;
    try {
      const testo = readFileSync(path.join(cartella, nome), 'utf8');
      const { base, cambi } = JSON.parse(testo);
      if (testo.length > 400000 || base !== m[1] || !cambi || typeof cambi !== 'object' || Array.isArray(cambi)) throw new Error('non è una scena');
      scene[base] = cambi;
    } catch (e) { console.warn(`::warning::${nome} saltato: ${e.message}`); }
  }
  return { scene };
}

/** { missioni: [{ chiave, titolo, campagna, capitolo, numero, documento }] }. I file si leggono in ordine di data:
 *  <chiave>-<data>.json pubblica o ritira («via») una missione, ordine-<data>.json sposta quelle che ci sono */
export function missioni(cartella) {
  const tutte = new Map();
  let file = [];
  try { file = readdirSync(cartella); } catch { /* ancora nessuna missione */ }
  const trovati = file.map(n => /^(ordine|m\d{14})-(\d{14})\.json$/.exec(n)).filter(Boolean);
  for (const [nome, chiave] of trovati.sort((a, b) => a[2].localeCompare(b[2]) || a[0].localeCompare(b[0]))) {
    try {
      const testo = readFileSync(path.join(cartella, nome), 'utf8'), d = JSON.parse(testo);
      if (testo.length > 400000 || !oggetto(d)) throw new Error('troppo lungo o non è un documento');
      if (chiave === 'ordine') {
        if (!oggetto(d.ordine)) throw new Error('non è un ordine');
        for (const [k, dove] of Object.entries(d.ordine)) if (tutte.has(k) && oggetto(dove)) Object.assign(tutte.get(k), posto(dove));
        continue;
      }
      if (d.studio !== 1 || d.chiave !== chiave) throw new Error('non è una missione della Regia');
      if (d.via === true) { tutte.delete(chiave); continue; }
      if (typeof d.base !== 'string' || typeof d.titolo !== 'string' || !oggetto(d.missione) && !oggetto(d.scenario)) throw new Error('non è una missione della Regia');
      tutte.set(chiave, { chiave, titolo: d.titolo, ...posto(d), documento: testo });
    } catch (e) { console.warn(`::warning::${nome} saltato: ${e.message}`); }
  }
  return { missioni: [...tutte.values()].sort(confronta) };
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) {
  const [uscita, cartella = 'regia/scene', delle = 'regia/missioni'] = process.argv.slice(2);
  mkdirSync(uscita, { recursive: true });
  writeFileSync(path.join(uscita, 'scene.txt'), JSON.stringify(insieme(cartella)));
  writeFileSync(path.join(uscita, 'missioni.txt'), JSON.stringify(missioni(delle)));
}
