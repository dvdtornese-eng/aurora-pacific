// Aurora Squadron: Pacific 1942 — foto di lavoro del P-47D RAZORBACK (18/12, Icaro): da fuori (carrello su e giù), la cabina col pilota dentro
// il tettuccio, le camere delle altre visuali. Come strumenti/foto-carichi.mjs, ma col Chromium dell'ambiente (comune.mjs) e un aereo solo.
//   node strumenti/p47d-foto.mjs --foto=/cartella [--lato=700] [--quali=fuori,cabina,attacchi] [--id=p47d]   (--id=p47 per confrontare col P-47)
import { mkdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { createServer } from 'vite';
import { PAC, lanciaBrowser } from './comune.mjs';

const opz = Object.fromEntries(process.argv.slice(2).filter(a => a.startsWith('--')).map(a => { const [k, v] = a.slice(2).split('='); return [k, v ?? true]; }));
const quali = String(opz.quali || 'fuori,cabina,attacchi').split(',');
const server = await createServer({ root: PAC, configFile: false, logLevel: 'error', optimizeDeps: { noDiscovery: true, include: [] }, server: { port: 0, host: '127.0.0.1' } });
await server.listen();
const base = server.resolvedUrls.local[0];
const browser = await lanciaBrowser({ args: ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const pagina = await browser.newPage({ viewport: { width: 64, height: 64 } });
const errori = []; pagina.on('pageerror', e => errori.push(String(e))); pagina.on('console', m => { if (m.type() === 'error') errori.push(m.text()); });
await pagina.goto(`${base}index.html`, { waitUntil: 'commit' });
await pagina.setContent('<!doctype html><body></body>');
const id = String(opz.id || 'p47d');
let batt = null;
if (quali.includes('battaglia')) { const q = await pagina.evaluate(async ({ base, lato }) => (await import(`${base}strumenti/p47d-foto-pagina.js`)).battaglia(base, lato), { base, lato: Number(opz.lato) || 700 }); batt = q; console.log(JSON.stringify(q.info)); }
const ris = batt ? batt.out : await pagina.evaluate(async ({ base, lato, quali, id }) => (await import(`${base}strumenti/p47d-foto-pagina.js`)).foto(base, lato, quali, id), { base, lato: Number(opz.lato) || 700, quali, id });
await browser.close(); await server.close();
if (errori.length) console.error('errori:', errori.slice(0, 10));
const dir = String(opz.foto || '/tmp/p47d-foto');
mkdirSync(dir, { recursive: true });
for (const [n, png] of Object.entries(ris)) writeFileSync(join(dir, `${id}-${n}.png`), Buffer.from(png.split(',')[1], 'base64'));
console.log('fatto', Object.keys(ris).length, 'foto in', dir);
