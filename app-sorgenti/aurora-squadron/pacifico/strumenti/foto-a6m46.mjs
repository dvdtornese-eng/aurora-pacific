// Aurora Squadron: Pacific 1942 — foto ravvicinate del A6M ZERO TSU-46 con i moduli veri del gioco (caricaCaccia: tettuccio, pilota, eliche, carrello).
// Uso: node app-sorgenti/aurora-squadron/pacifico/strumenti/foto-a6m46.mjs --foto=cartella [--lato=900] [--carrello] [--viste=a,b] [--id=a6m per confronto] [--nascondi=Vetro,Telaio i pezzi da nascondere]
import { mkdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { createServer } from 'vite';
import { PAC, playwright } from './comune.mjs';
const { chromium } = playwright();
const opz = Object.fromEntries(process.argv.slice(2).filter(a => a.startsWith('--')).map(a => { const [k, v] = a.slice(2).split('='); return [k, v ?? true]; }));
const server = await createServer({ root: PAC, configFile: false, logLevel: 'error', optimizeDeps: { noDiscovery: true, include: [] }, server: { port: 0, host: '127.0.0.1' } });
await server.listen();
const base = server.resolvedUrls.local[0];
const browser = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--no-sandbox'] });
const pagina = await browser.newPage({ viewport: { width: 64, height: 64 } });
const errori = []; pagina.on('pageerror', e => errori.push(String(e))); pagina.on('console', m => { if (m.type() === 'error') errori.push(m.text()); });
await pagina.goto(`${base}index.html`, { waitUntil: 'commit' });
await pagina.setContent('<!doctype html><body></body>');
const ris = await pagina.evaluate(async ({ base, lato, carrello, quali, id, nascondi }) => (await import(`${base}strumenti/foto-a6m46-pagina.js`)).fotografa(base, lato, carrello, quali, id, nascondi), { nascondi: opz.nascondi ? String(opz.nascondi).split(',') : [], id: opz.id || 'a6m46', base, lato: Number(opz.lato) || 900, carrello: !!opz.carrello, quali: opz.viste ? String(opz.viste).split(',') : null });
await browser.close(); await server.close();
if (errori.length) console.error('errori nella pagina:', errori.slice(0, 5));
mkdirSync(opz.foto, { recursive: true });
for (const [n, png] of Object.entries(ris.foto)) writeFileSync(join(opz.foto, `${opz.id ? opz.id + '-' : ''}${opz.carrello ? 'carrello-' : ''}${n}.png`), Buffer.from(png.split(',')[1], 'base64'));
console.log('foto in', opz.foto, Object.keys(ris.foto).join(' '));
console.log(JSON.stringify(ris.dati));
