// Aurora Pacific — foto e misure del carrello di ogni aereo pilotabile (18/12, Icaro). Carica gli aerei coi moduli veri del gioco,
// con le gambe GIÙ, nell'assetto di riposo a terra (sim/pista.js ASSETTO.riposo) su un piano, e scrive: quattro foto per aereo
// (fianco, davanti, sotto, dietro) e carrelli.json con le gambe (nome, posizione, fondo) e il fondo di ognuna sul piano.
// Uso (dalla radice del repo, serve Playwright e Chromium):
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/carrello-foto.mjs --foto=/tmp/carrelli [--solo=p51,tbf] [--larghezza=900 --altezza=520]
//   --riposo=f4u:0.27,jfight:0.1   prova un assetto diverso da ASSETTO.riposo (per il «prima» di un confronto)
import { mkdirSync, writeFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { createServer } from 'vite';
import { lanciaBrowser } from './comune.mjs';

const qui = dirname(fileURLToPath(import.meta.url));
const gioco = resolve(qui, '..');
const opz = Object.fromEntries(process.argv.slice(2).filter(a => a.startsWith('--')).map(a => { const [k, v] = a.slice(2).split('='); return [k, v ?? true]; }));
const W = Number(opz.larghezza) || 900, H = Number(opz.altezza) || 520;
const ids = opz.solo ? String(opz.solo).split(',') : null;
const riposo = Object.fromEntries(String(opz.riposo || '').split(',').filter(Boolean).map(a => { const [k, v] = a.split(':'); return [k, Number(v)]; }));

const server = await createServer({ root: gioco, configFile: false, logLevel: 'error', optimizeDeps: { noDiscovery: true, include: [] }, server: { port: 0, host: '127.0.0.1' } });
await server.listen();
const base = server.resolvedUrls.local[0];
const browser = await lanciaBrowser({ args: ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
const pagina = await browser.newPage({ viewport: { width: W, height: H } });
const errori = [];
pagina.on('pageerror', e => errori.push(String(e)));
await pagina.goto(`${base}index.html?carrello`, { waitUntil: 'commit' });
await pagina.setContent('<!doctype html><body></body>');
const aerei = await pagina.evaluate(async ({ base, W, H, ids, riposo }) => (await import(`${base}strumenti/carrello-foto-pagina.js`)).fotografa(base, W, H, ids, riposo), { base, W, H, ids, riposo });
await browser.close(); await server.close();
if (errori.length) { console.error('errori nella pagina:', errori); process.exit(1); }
if (opz.foto) mkdirSync(opz.foto, { recursive: true });
const dati = {};
for (const [id, a] of Object.entries(aerei)) {
  dati[id] = a.dati;
  if (opz.foto) for (const [nome, png] of Object.entries(a.foto)) writeFileSync(join(opz.foto, `${id}-${nome}.png`), Buffer.from(png.split(',')[1], 'base64'));
  console.log(id, a.dati.gambe.map(g => `${g.nome.replace('Carrello', '')}(x${g.x.toFixed(2)} z${g.z.toFixed(2)} fondo${g.fondo.toFixed(2)})`).join(' '), '| a terra:', a.dati.fondoDopoAssetto.map(f => f.fondo).join('/'));
}
if (opz.foto) writeFileSync(join(opz.foto, 'carrelli.json'), JSON.stringify(dati, null, 1));
