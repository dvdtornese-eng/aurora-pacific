// Aurora Pacific — le foto e i dati degli aerei pilotabili (12/12, piano del grande aggiornamento, W1).
//
// Serve a due cose:
//   1. provare che un cambiamento che non deve cambiare gli aerei (il registro di W1, un riordino) non li cambia: ogni
//      aereo si carica coi moduli veri del gioco (grafica/mustang.js, grafica/caccia.js: tettuccio, pilota, eliche,
//      superfici), si fotografa da quattro lati con luce e camera fisse (niente tempo, niente mare, niente nuvole) e si
//      leggono i suoi dati (occhi, camere delle visuali, canne, eliche, apertura) e le tabelle che lo descrivono
//      (catalogo dell'hangar, regole di volo, carrello ed eliche del modello della battaglia, cabina 2D). Con
//      --confronta le foto devono essere uguali al pixel e i dati uguali alla cifra;
//   2. guardare un aereo nuovo (W14) prima di metterlo nel gioco: --foto=cartella scrive le quattro foto.
//
// Uso (dalla radice del repository o da qui; serve Playwright col suo Chromium):
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/foto-aerei.mjs --scrivi=/tmp/aerei-prima.json [--foto=cartella]
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/foto-aerei.mjs --confronta=/tmp/aerei-prima.json
// Esce con 2 se il confronto trova una differenza.
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { createRequire } from 'node:module';
import { createHash } from 'node:crypto';
import { createServer } from 'vite';
import { lanciaBrowser } from './comune.mjs';

const qui = dirname(fileURLToPath(import.meta.url));
const gioco = resolve(qui, '..');
const require = createRequire(import.meta.url);
const opz = Object.fromEntries(process.argv.slice(2).filter(a => a.startsWith('--')).map(a => { const [k, v] = a.slice(2).split('='); return [k, v ?? true]; }));
const LATO = Number(opz.lato) || 320;

// niente pre-compilazione delle dipendenze: a metà giro ricaricherebbe la pagina
const server = await createServer({ root: gioco, configFile: false, logLevel: 'error', optimizeDeps: { noDiscovery: true, include: [] }, server: { port: 0, host: '127.0.0.1' } });
await server.listen();
const base = server.resolvedUrls.local[0];
const browser = await lanciaBrowser({ args: ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
const pagina = await browser.newPage({ viewport: { width: LATO, height: LATO } });
const errori = [];
pagina.on('pageerror', e => errori.push(String(e)));
await pagina.goto(`${base}index.html`, { waitUntil: 'commit' });
await pagina.setContent('<!doctype html><body></body>');

// il lavoro nella pagina sta in foto-aerei-pagina.js: Vite lo serve coi moduli veri del gioco (un solo three)
const risultato = await pagina.evaluate(async ({ base, lato }) => (await import(`${base}strumenti/foto-aerei-pagina.js`)).fotografa(base, lato), { base, lato: LATO });
await browser.close();
await server.close();
if (errori.length) { console.error('errori nella pagina:', errori); process.exit(1); }

// le foto diventano impronte (sha1 del PNG); con --foto si scrivono anche i file
const misure = { tabelle: risultato.tabelle, aerei: {} };
if (opz.foto) mkdirSync(opz.foto, { recursive: true });
for (const [id, a] of Object.entries(risultato.aerei)) {
  misure.aerei[id] = { dati: a.dati, foto: {} };
  for (const [nome, png] of Object.entries(a.foto)) {
    const buf = Buffer.from(png.split(',')[1], 'base64');
    misure.aerei[id].foto[nome] = createHash('sha1').update(buf).digest('hex').slice(0, 16);
    if (opz.foto) writeFileSync(join(opz.foto, `${id}-${nome}.png`), buf);
  }
  console.log(id, Object.values(misure.aerei[id].foto).join(' '));
}
if (opz.scrivi) { writeFileSync(opz.scrivi, JSON.stringify(misure, null, 1)); console.log('scritto', opz.scrivi); }
if (opz.confronta) {
  const prima = JSON.parse(readFileSync(opz.confronta, 'utf8'));
  const diff = [];
  const confronta = (a, b, via) => {
    if (typeof a !== 'object' || a === null || typeof b !== 'object' || b === null) { if (a !== b) diff.push(`${via}: ${JSON.stringify(a)} → ${JSON.stringify(b)}`); return; }
    for (const k of new Set([...Object.keys(a), ...Object.keys(b)])) confronta(a[k], b[k], via ? `${via}.${k}` : k);
  };
  confronta(prima, misure, '');
  if (diff.length) { console.error(`DIFFERENZE (${diff.length}):\n  ` + diff.slice(0, 40).join('\n  ')); process.exit(2); }
  console.log('uguali: foto al pixel e dati di tutti gli aerei');
}
