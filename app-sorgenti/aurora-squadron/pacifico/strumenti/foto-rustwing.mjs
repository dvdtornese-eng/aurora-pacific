// Foto del RUSTWING RELIC con i moduli veri del gioco (grafica/caccia.js), da più lati, nel browser di prova: Vite serve la pagina
// strumenti/foto-rustwing-pagina.js. Come strumenti/foto-aerei.mjs, ma solo un aereo (gli altri aerei in costruzione non hanno ancora il file).
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/foto-rustwing.mjs --foto=cartella [--lato=700] [--id=rustwing] [--solo=fianco,serra] [--gregario]   (--gregario: il modello della battaglia accanto a quello del giocatore)
import { mkdirSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { createServer } from 'vite';
import { lanciaBrowser } from './comune.mjs';

const qui = dirname(fileURLToPath(import.meta.url));
const gioco = resolve(qui, '..');
const opz = Object.fromEntries(process.argv.slice(2).filter(a => a.startsWith('--')).map(a => { const [k, v] = a.slice(2).split('='); return [k, v ?? true]; }));
const GREG = !!opz.gregario, LATO = Number(opz.lato) || 700, ID = opz.id || 'rustwing', SOLO = opz.solo ? String(opz.solo).split(',') : null;
if (!opz.foto) { console.error('uso: foto-rustwing.mjs --foto=cartella [--lato=700] [--id=rustwing] [--solo=fianco,serra]'); process.exit(1); }

const server = await createServer({ root: gioco, configFile: false, logLevel: 'error', optimizeDeps: { noDiscovery: true, include: [] }, server: { port: 0, host: '127.0.0.1' } });
await server.listen();
const base = server.resolvedUrls.local[0];
const browser = await lanciaBrowser({ args: ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
const pagina = await browser.newPage({ viewport: { width: LATO, height: LATO } });
const errori = [];
pagina.on('pageerror', e => errori.push(String(e)));
pagina.on('console', m => { if (m.type() === 'error') errori.push(m.text()); });
await pagina.goto(`${base}index.html`, { waitUntil: 'commit' });
await pagina.setContent('<!doctype html><body></body>');
const ris = await pagina.evaluate(async ({ base, lato, id, solo, greg }) => { const m = await import(`${base}strumenti/foto-rustwing-pagina.js`); return greg ? m.fotografaGregario(base, lato, id) : m.fotografa(base, lato, id, solo); }, { base, lato: LATO, id: ID, solo: SOLO, greg: GREG });
await browser.close();
await server.close();
if (errori.length) console.error('messaggi della pagina:', errori.slice(0, 8));
mkdirSync(opz.foto, { recursive: true });
for (const [nome, png] of Object.entries(ris.foto)) writeFileSync(join(opz.foto, `${ID}-${GREG ? 'gregario-' : ''}${nome}.png`), Buffer.from(png.split(',')[1], 'base64'));
console.log(JSON.stringify(ris.dati, null, 1));
console.log('foto scritte in', opz.foto);
