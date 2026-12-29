// Mette insieme le scene salvate dalla Regia (regia/scene/<scenario>-<data e ora>.json) nel file che leggono il gioco e la
// pagina: per ogni scenario vale l'ultima. Lo lancia .github/workflows/regia-scene.yml.
//   node laboratorio/online/scene.mjs <cartella di uscita> [cartella delle scene]
import { mkdirSync, readdirSync, readFileSync, writeFileSync } from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';

/** { scene: { scenario: differenze } }; un file che non si legge si salta, e resta buono quello di prima */
export function insieme(cartella) {
  const scene = {};
  let nomi = [];
  try { nomi = readdirSync(cartella).sort(); } catch { /* ancora nessuna scena */ }
  for (const nome of nomi) {
    const m = /^([a-z0-9_]+)-\d{14}\.json$/.exec(nome);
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

if (import.meta.url === pathToFileURL(process.argv[1]).href) {
  const [uscita, cartella = 'regia/scene'] = process.argv.slice(2);
  mkdirSync(uscita, { recursive: true });
  writeFileSync(path.join(uscita, 'scene.txt'), JSON.stringify(insieme(cartella)));
}
