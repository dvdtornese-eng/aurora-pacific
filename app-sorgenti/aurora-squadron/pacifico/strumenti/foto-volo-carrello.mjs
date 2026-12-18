// Foto degli aerei IN VOLO come nemici e gregari (18/12): ogni modello com'è nel gioco (copia senza carrello, grafica/carrelli.js perVolo),
// di fianco, di fronte e da sotto. Per vedere se resta una ruota, una gamba o un portello. Con PRIMA=1 il modello intero, con GIU=1 la copia col carrello giù (decollo e atterraggio dei nemici).
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/foto-volo-carrello.mjs [nome,nome…]    (FOTO=cartella, LATO=pixel)
import fs from 'node:fs';
import path from 'node:path';
import { createServer } from 'vite';
import { PAC, lanciaBrowser, cartellaFoto } from './comune.mjs';

const TUTTI = ['zero', 'zero2', 'shinden', 'b5n', 'p47', 'f4u', 'p51', 'g3m', 'd3a', 'b17', 'p38', 'tbf', 'sbd', 'jfight', 'b25', 'p47d', 'a6m46', 'rustwing'];
const nomi = process.argv[2] ? process.argv[2].split(',') : TUTTI;
const lato = Number(process.env.LATO) || 360, prima = !!process.env.PRIMA, lontano = !!process.env.LOD, giu = !!process.env.GIU;
const cartella = cartellaFoto('volo-carrello');

const server = await createServer({ root: PAC, configFile: false, logLevel: 'error', optimizeDeps: { noDiscovery: true, include: [] }, server: { port: 0, host: '127.0.0.1' } });
await server.listen();
const base = server.resolvedUrls.local[0];
const browser = await lanciaBrowser({ args: ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
const pagina = await browser.newPage({ viewport: { width: lato, height: lato } });
const errori = [];
pagina.on('pageerror', e => errori.push(String(e)));
pagina.on('console', m => { if (m.type() === 'error') errori.push(m.text()); });
await pagina.goto(`${base}index.html`, { waitUntil: 'commit' });
await pagina.setContent('<!doctype html><body></body>');
pagina.setDefaultTimeout(180000);
const ris = await pagina.evaluate(async ({ base, lato, nomi, prima, lontano, giu }) => (await import(`${base}strumenti/foto-volo-carrello-pagina.js`)).fotografa(lato, nomi, prima, lontano, giu), { base, lato, nomi, prima, lontano, giu });
await browser.close(); await server.close();
for (const [nome, d] of Object.entries(ris)) {
  if (!d) { console.log(nome.padEnd(8), 'modello non arrivato'); continue; }
  console.log(nome.padEnd(8), `triangoli ${d.tri} di ${d.tot}`);
  for (const [v, png] of Object.entries(d.foto)) fs.writeFileSync(path.join(cartella, `${nome}-${v}${prima ? '-prima' : ''}${giu ? '-giu' : ''}${lontano ? '-lod' : ''}.png`), Buffer.from(png.split(',')[1], 'base64'));
}
console.log('foto in', cartella, errori.length ? 'ERRORI: ' + errori.slice(0, 3).join(' | ') : '');
