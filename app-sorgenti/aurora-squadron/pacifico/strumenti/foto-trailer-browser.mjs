// Foto del trailer d'apertura a istanti precisi (17/12, rifatto il 18/12 su comune.mjs).
//   npm run build   (prima: serve dist/)   poi
//   node strumenti/foto-trailer-browser.mjs "2,4,8,9,10,13" [W H]     (tempi in secondi del trailer, 0-36; di base 844×390)
//   QUAL=media|alta   la qualità del gioco (di base media)      FOTO=cartella   dove scrivere (di base /tmp/foto-trailer)
//   LIVREA=oro   mette la livrea dell'hangar (oro, notte, mare) come la sceglie il giocatore: nel trailer l'aereo deve restare con i colori d'epoca (18/12)
//   LAMPO=1   i lampi alle bocche delle armi sempre accesi (a 1/12 s per fotogramma, il passo della prova, i 70 ms del lampo non si vedono mai)
// Il trailer gira in prova (?intro=prova): tempo finto a passi di 1/12 s, fermo a ogni istante chiesto (window.__apertura.fino).
// Scrive tNN_NN_WxH.png e stampa per ogni foto il numero dell'inquadratura in corso (0-15). Errori della pagina in console = esce con 1.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { RAD, cartellaFoto, playwright } from './comune.mjs';

const [LISTA = '2,4,8,9', W = '844', H = '390'] = process.argv.slice(2);
const OUT = cartellaFoto('foto-trailer');
const mime = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.webp': 'image/webp', '.png': 'image/png', '.glb': 'model/gltf-binary', '.woff2': 'font/woff2', '.mp3': 'audio/mpeg', '.wasm': 'application/wasm' };
const srv = http.createServer((q, r) => {
  // il gioco chiede la sessione al server del sito (non c'è, qui): una risposta qualunque, così in console non resta un 404 che non conta
  if (q.url.startsWith('/api/')) { r.writeHead(200, { 'content-type': 'application/json' }); return r.end(JSON.stringify({ autenticato: true, csrf: 'tok', utente: 'prova' })); }
  let p = path.join(RAD, decodeURIComponent(q.url.split('?')[0])); if (p.endsWith('/')) p += 'index.html';
  fs.readFile(p, (e, d) => { if (e || !p.startsWith(RAD)) { r.writeHead(404); r.end(); } else { r.writeHead(200, { 'content-type': mime[path.extname(p)] || 'application/octet-stream' }); r.end(d); } });
}).listen(0);
const porta = srv.address().port;
const { chromium } = playwright();
const b = await chromium.launch({ args: ['--no-sandbox', '--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const p = await b.newPage({ viewport: { width: +W, height: +H }, deviceScaleFactor: 1 });
let errori = 0;
p.on('pageerror', e => { errori++; console.error('[pageerror]', e.message); });
p.on('console', m => { if (m.type() === 'error') { errori++; console.error('[console]', m.text().slice(0, 200)); } });
await p.goto(`http://localhost:${porta}/?intro=prova&dt=0.0833&q=${process.env.QUAL || 'media'}&dpr=1${process.env.LAMPO ? '&debug' : ''}`);
await p.waitForFunction(() => window.__apertura && window.__apertura.fase() === 'trailer', null, { timeout: 300000 });
if (process.env.LIVREA) { await p.waitForFunction(() => window.__apertura.vestiLivrea, null, { timeout: 60000 }); await p.evaluate(l => window.__apertura.vestiLivrea(l), process.env.LIVREA); }
for (const T of LISTA.split(',').map(Number)) {
  await p.evaluate(T => { window.__apertura.fino = T; }, T);
  await p.waitForFunction(T => window.__apertura.t >= T - 0.001, T, { timeout: 300000 });
  if (process.env.LAMPO) await p.evaluate(() => window.__scena && window.__scena.fissaLampo(true));
  await p.waitForTimeout(400);
  const inq = await p.evaluate(() => window.__apertura.inq());   // il numero dell'inquadratura (0-15)
  const f = `${OUT}/t${String(T).replace('.', '_')}_${W}x${H}.png`;
  await p.screenshot({ path: f });
  console.log(`foto ${T} s  inquadratura ${inq}  ${f}`);
}
await b.close(); srv.close();
process.exit(errori ? 1 : 0);
