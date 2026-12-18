// Aurora Squadron: Pacific 1942 — foto di fianco e dall'alto dei modelli della BATTAGLIA (nemici, gregari, parcheggiati) come li disegna il gioco,
// con la fusoliera accorciata (forma-aerei.js) e senza carrello né pale ferme (17/12, Atlante). Serve a guardare Zero e TBF dopo `lungo`.
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/foto-battaglia.mjs --foto=/tmp/battaglia [--solo=zero,tbf] [--lato=500]
import { mkdirSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { createServer } from 'vite';
import { lanciaBrowser } from './comune.mjs';
const qui = dirname(fileURLToPath(import.meta.url));
const gioco = resolve(qui, '..');
const opz = Object.fromEntries(process.argv.slice(2).filter(a => a.startsWith('--')).map(a => { const [k, v] = a.slice(2).split('='); return [k, v ?? true]; }));
const LATO = Number(opz.lato) || 500;
const nomi = (opz.solo || "zero,zero2,tbf,p51,f4u").split(",");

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

// il lavoro nella pagina sta in foto-battaglia-pagina.js: Vite lo serve coi moduli veri del gioco (un solo three)
const risultato = await pagina.evaluate(async ({ nomi, lato, base }) => (await import(`${base}strumenti/foto-battaglia-pagina.js`)).fotografa(nomi, lato), { nomi, lato: LATO, base });
await browser.close();
await server.close();
if (errori.length) { console.error('errori nella pagina:', errori); process.exit(1); }

if (!opz.foto) { console.error('serve --foto=cartella'); process.exit(1); }
mkdirSync(opz.foto, { recursive: true });
for (const [nome, a] of Object.entries(risultato)) {
  console.log(nome, 'x/y/z', a.misure.join(' x '));
  for (const [k, png] of Object.entries(a.foto)) writeFileSync(join(opz.foto, nome + '-' + k + '.png'), Buffer.from(png.split(',')[1], 'base64'));
}
