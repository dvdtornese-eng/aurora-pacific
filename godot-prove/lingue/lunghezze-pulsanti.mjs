// lunghezze-pulsanti.mjs — quali pulsanti del gioco diventano più lunghi dell'inglese di oltre il 40% (in caratteri).
// Prende le scritte dentro <button>…</button> di index.html, src/menu.js e src/nuovo-pilota.js (le parti ${…} si tolgono),
// le cerca tra le chiavi dei dizionari e confronta la lunghezza. Stampa un riepilogo; non tocca il gioco.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { LINGUE, caricaDizionari, costruisciLingua } from './converti.mjs';

const QUI = path.dirname(fileURLToPath(import.meta.url));
const PAC = path.resolve(QUI, '../../app-sorgenti/aurora-squadron/pacifico');
const file = ['index.html', 'src/menu.js', 'src/nuovo-pilota.js'].map(f => path.join(PAC, f));
const testi = new Set();
for (const f of file) {
  const s = fs.readFileSync(f, 'utf8');
  for (const m of s.matchAll(/<button[^>]*>([\s\S]*?)<\/button>/g)) {
    const t = m[1].replace(/<[^>]*>/g, ' ').replace(/\$\{[^}]*\}/g, '').replace(/\s+/g, ' ').trim();
    if (t) testi.add(t);
  }
}
const DIZ = await caricaDizionari(path.join(PAC, 'src/lingua/dizionari.js'));
const sets = Object.fromEntries(LINGUE.slice(1).map(l => [l, costruisciLingua(DIZ[l]).esatte]));
const trovati = [...testi].filter(t => sets.it.has(t));
const risultati = [];
for (const t of trovati) {
  for (const l of LINGUE.slice(1)) {
    const v = sets[l].get(t);
    const rapporto = v.length / t.length;
    if (rapporto > 1.4) risultati.push({ inglese: t, lingua: l, traduzione: v, en: t.length, tr: v.length, piu: Math.round((rapporto - 1) * 100) });
  }
}
console.log(`scritte di pulsanti trovate: ${testi.size}, con chiave nei dizionari: ${trovati.length}`);
const perLingua = Object.fromEntries(LINGUE.slice(1).map(l => [l, risultati.filter(r => r.lingua === l).length]));
console.log('oltre +40% per lingua:', perLingua);
for (const r of risultati.sort((a, b) => b.piu - a.piu).slice(0, 30)) console.log(`+${r.piu}% ${r.lingua}: «${r.inglese}» (${r.en}) → «${r.traduzione}» (${r.tr})`);
console.log(`pulsanti non in dizionario (da controllare a mano): ${[...testi].filter(t => !sets.it.has(t)).length}`);
