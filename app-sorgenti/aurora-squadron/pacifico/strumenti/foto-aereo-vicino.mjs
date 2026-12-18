// Foto di un aereo pilotabile con la camera in proporzione alla sua apertura (i bombardieri di 20-30 m non stanno nelle foto di
// foto-aerei.mjs, fatte per i caccia di 12 m) e due primi piani della cabina dagli occhi del pilota (scheda, `occhi`).
// Non fa parte della build; serve a guardare un aereo nuovo e a lasciare la foto «prima/dopo» nei file del progetto.
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/foto-aereo-vicino.mjs --id=g3m,c47 --foto=cartella [--lato=700] [--viste=tre4,fianco,sopra,dietro,davanti,cabina,cabinaSopra]
import { mkdirSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { createServer } from 'vite';
import { lanciaBrowser } from './comune.mjs';

const gioco = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const opz = Object.fromEntries(process.argv.slice(2).filter(a => a.startsWith('--')).map(a => { const [k, v] = a.slice(2).split('='); return [k, v ?? true]; }));
if (!opz.id || !opz.foto) { console.error('uso: foto-aereo-vicino.mjs --id=g3m,c47 --foto=cartella [--lato=700] [--viste=tre4,fianco,…]'); process.exit(1); }
const LATO = Number(opz.lato) || 700, IDS = String(opz.id).split(','), VISTE = String(opz.viste || 'tre4,fianco,sopra,dietro,davanti,cabina,cabinaSopra').split(',');
const server = await createServer({ root: gioco, configFile: false, logLevel: 'error', optimizeDeps: { noDiscovery: true, include: [] }, server: { port: 0, host: '127.0.0.1' } });
await server.listen();
const base = server.resolvedUrls.local[0];
const browser = await lanciaBrowser({ args: ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
const pagina = await browser.newPage({ viewport: { width: LATO, height: LATO } });
const errori = []; pagina.on('pageerror', e => errori.push(String(e)));
await pagina.goto(`${base}index.html`, { waitUntil: 'commit' });
await pagina.setContent('<!doctype html><body></body>');
const ris = await pagina.evaluate(async ({ base, lato, ids, viste }) => (await import(`${base}strumenti/foto-aereo-vicino-pagina.js`)).fotografa(lato, ids, viste), { base, lato: LATO, ids: IDS, viste: VISTE });
await browser.close(); await server.close();
if (errori.length) { console.error('errori nella pagina:', errori); process.exit(1); }
mkdirSync(opz.foto, { recursive: true });
for (const [id, a] of Object.entries(ris)) {
  for (const [n, png] of Object.entries(a.foto)) writeFileSync(join(opz.foto, `${id}-${n}.png`), Buffer.from(png.split(',')[1], 'base64'));
  console.log(id, 'apertura', a.apertura, 'occhi', JSON.stringify(a.occhi), Object.keys(a.foto).join(' '));
}
