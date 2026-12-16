// Avviso (NON blocca mai) se Eastern Island, le pose alte (250 e 500 m) o il temporale al largo, in qualità media, superano il tetto di chiamate di disegno (150, REGOLE-GRAFICA.md).
// Serve la compilazione in dist/ con un finto accesso, lancia misura-scene.mjs (scena eastern, formato traverso e telefono, SwiftShader:
// le chiamate non dipendono dalla scheda grafica) e scrive un ::warning:: per GitHub Actions. Esce sempre con 0.
//   npm run build && npm run avviso-disegni          (serve Playwright con Chromium: npx playwright install chromium,
//   oppure PLAYWRIGHT=/percorso/node_modules/playwright/index.js se è installato altrove; senza, scrive un avviso ed esce con 0)
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path'; import { execFile } from 'node:child_process'; import { promisify } from 'node:util';
const RAD = path.resolve(import.meta.dirname, '../../../../dist/_privato/apps/aurora-squadron/pacifico');
const TETTO = 150;
const mime = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.webp': 'image/webp', '.png': 'image/png', '.glb': 'model/gltf-binary', '.woff2': 'font/woff2', '.mp3': 'audio/mpeg', '.wasm': 'application/wasm', '.json': 'application/json' };
const srv = http.createServer((q, r) => {
  const u = new URL(q.url, 'http://x'); let p = u.pathname;
  if (p === '/api/sessione.php') { r.setHeader('content-type', 'application/json'); return r.end(JSON.stringify({ autenticato: true, csrf: 't', utente: 'prova' })); }
  const B = '/apps/aurora-squadron/pacifico/';
  if (!p.startsWith(B)) { r.statusCode = 404; return r.end(); }
  const f = path.join(RAD, p.slice(B.length) || 'index.html');
  if (!fs.existsSync(f) || fs.statSync(f).isDirectory()) { r.statusCode = 404; return r.end(); }
  r.setHeader('content-type', mime[path.extname(f)] || 'application/octet-stream'); fs.createReadStream(f).pipe(r);
}).listen(0);
try {
  const url = `http://127.0.0.1:${srv.address().port}/apps/aurora-squadron/pacifico/`;
  // misura-scene esce con 2 se una scena sta fuori dal budget (anche i triangoli): l'output serve lo stesso
  const out = await promisify(execFile)('node', [path.join(import.meta.dirname, 'misura-scene.mjs'), url, '--formati=traverso,telefono', '--scene=eastern,alto250,alto500,temporale'], { encoding: 'utf8', timeout: 900000, maxBuffer: 1 << 24 }).then(r => r.stdout, e => { if (e.code === 2 && e.stdout) return e.stdout; throw e; });   // asincrono: il server finto sta in questo stesso processo
  const righe = [...out.matchAll(/(traverso|telefono) (eastern|alto250|alto500|temporale): (\d+) triangoli, (\d+) chiamate/g)].map(m => [`${m[2]}, ${m[1]}`, Number(m[4]), Number(m[3])]);
  if (!righe.length) console.log('::warning::avviso-disegni: non sono riuscito a leggere la misura di Eastern Island');
  for (const [f, n, t] of righe) console.log(n > TETTO ? `::warning::Pose ${f}, qualità media: ${n} chiamate di disegno, sopra il tetto di ${TETTO}. Fondi o togli oggetti prima di aggiungerne.` : `Pose ${f}: ${n} chiamate, tetto ${TETTO}: ok (${Math.round(t / 1000)}k triangoli)`);
} catch (e) {
  // l'avviso non blocca mai: se la misura non parte (Playwright o Chromium mancanti, rete…) lo dice e basta
  const dettaglio = String(e.stderr || e.message).split('\n').filter(l => /Error|non trovato|manca|Timeout/.test(l)).slice(0, 3).join(' | ') || String(e.message).split('\n')[0];
  console.log(`::warning::avviso-disegni non è riuscito a misurare (non è un errore del gioco): ${dettaglio}`);
}
srv.close(); process.exit(0);
