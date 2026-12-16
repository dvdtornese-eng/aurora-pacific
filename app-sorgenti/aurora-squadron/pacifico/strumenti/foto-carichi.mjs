// Foto ravvicinate del carico appeso sotto le ali di ogni aereo del giocatore e misura delle ali a fette (16/12).
// Uso: node app-sorgenti/aurora-squadron/pacifico/strumenti/foto-carichi.mjs --foto=cartella [--lato=700] [--id=p51,f4u] [--misure=file.json]
// --siluro: mostra il Mk 13 sotto la fusoliera (TBF) al posto delle bombe; le misure del ventre centrale stanno in `ventreCentrale` del file delle misure.
import { mkdirSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { createRequire } from 'node:module';
import { createServer } from 'vite';

const qui = dirname(fileURLToPath(import.meta.url)), gioco = resolve(qui, '..');
const { chromium } = createRequire(import.meta.url)('playwright');
const opz = Object.fromEntries(process.argv.slice(2).filter(a => a.startsWith('--')).map(a => { const [k, v] = a.slice(2).split('='); return [k, v ?? true]; }));
const server = await createServer({ root: gioco, configFile: false, logLevel: 'error', optimizeDeps: { noDiscovery: true, include: [] }, server: { port: 0, host: '127.0.0.1' } });
await server.listen();
const base = server.resolvedUrls.local[0];
const browser = await chromium.launch({ executablePath: process.env.CHROMIUM || undefined, args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
const pagina = await browser.newPage({ viewport: { width: 64, height: 64 } });
const errori = []; pagina.on('pageerror', e => errori.push(String(e)));
await pagina.goto(`${base}index.html`, { waitUntil: 'commit' });
await pagina.setContent('<!doctype html><body></body>');
const ids = opz.id ? String(opz.id).split(',') : null;
const ris = await pagina.evaluate(async ({ base, lato, ids, misuraSolo, z, ord, cabine, siluro }) => (await import(`${base}strumenti/foto-carichi-pagina.js`))[cabine ? 'cabine' : 'lavora'](base, lato, ids, { misuraSolo, z, ord, siluro }), { base, lato: Number(opz.lato) || 700, ids, misuraSolo: !opz.foto, z: opz.z ? JSON.parse(opz.z) : null, ord: opz.ord ? JSON.parse(opz.ord) : null, cabine: !!opz.cabine, siluro: !!opz.siluro });
await browser.close(); await server.close();
if (errori.length) { console.error(errori); process.exit(1); }
if (opz.foto) mkdirSync(opz.foto, { recursive: true });
for (const [id, a] of Object.entries(ris)) {
  for (const [n, png] of Object.entries(a.foto)) writeFileSync(join(opz.foto, `${id}-${n}.png`), Buffer.from(png.split(',')[1], 'base64'));
  delete a.foto;
}
writeFileSync(opz.misure || '/tmp/misure-ali.json', JSON.stringify(ris, null, 1));
console.log('fatto', Object.keys(ris).join(' '));
