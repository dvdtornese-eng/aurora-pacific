// Aurora Pacific — foto dei colpi del giocatore (traccianti e lampi alle canne), 15/12.
//
// Le foto di prova-fx.mjs tengono ferma la simulazione (niente colpi veri): qui invece si vola. Il clic su FLY nel
// browser senza finestra dà il blocco del puntatore, la simulazione parte e lo Spazio tenuto giù spara. Il tempo è
// quello finto di Playwright (page.clock): ogni fotogramma vale 1/60 s e Math.random parte sempre dallo stesso seme,
// così la stessa compilazione dà le stesse foto e prima/dopo si confrontano agli stessi istanti.
//
// Serve il gioco compilato (dist/_privato/apps/aurora-squadron/pacifico), come prova-fx.mjs:
//   node strumenti/prova-spari.mjs /tmp/spari/prima            → foto in coda all'aereo (dietro) e dall'ala
//   node strumenti/prova-spari.mjs /tmp/spari --unisci         → un foglio: prima sopra, dopo sotto
import { createRequire } from 'node:module';
import { createServer } from 'node:http';
import { mkdirSync, readFileSync, existsSync, statSync } from 'node:fs';
import { join, extname, resolve, normalize } from 'node:path';

const args = process.argv.slice(2);
const opz = Object.fromEntries(args.filter(a => a.startsWith('--')).map(a => { const [k, v] = a.slice(2).split('='); return [k, v ?? true]; }));
const [uscita = '/tmp/prova-spari'] = args.filter(a => !a.startsWith('--'));
mkdirSync(uscita, { recursive: true });
// secondi dopo che lo Spazio è giù, per ogni visuale
const SCATTI = [['dietro', [0.25, 0.5, 0.85]], ['ala', [0.3, 0.6]]];
// nel foglio di confronto: la parte dello schermo dove stanno colpi e lampi (frazioni: x, y, larghezza, altezza)
const RITAGLIO = { dietro: [0.3, 0.08, 0.4, 0.55], ala: [0.45, 0.3, 0.55, 0.4] };

if (opz.unisci) {
  const sharp = createRequire(import.meta.url)('sharp');
  const nomi = SCATTI.flatMap(([v, tt]) => tt.map(t => `${v}@${t}`)).filter(n => ['prima', 'dopo'].every(r => existsSync(join(uscita, r, n + '.png'))));
  const m = await sharp(join(uscita, 'dopo', nomi[0] + '.png')).metadata();
  const w = 560, h = 300, et = 26, pezzi = [];
  for (const [r, riga] of ['prima', 'dopo'].entries()) nomi.forEach((n, c) => {
    pezzi.push({ file: join(uscita, riga, n + '.png'), left: c * w, top: et + r * (h + et) });
    pezzi.push({ input: Buffer.from(`<svg width="${w}" height="${et}"><rect width="100%" height="100%" fill="#111"/><text x="8" y="18" font-family="sans-serif" font-size="15" fill="#eee">${riga} · ${n.replace('@', ' ')} s</text></svg>`), left: c * w, top: r * (h + et) });
  });
  for (const p of pezzi) if (p.file) {
    const [x, y, l, a] = RITAGLIO[p.file.split('/').pop().split('@')[0]];
    p.input = await sharp(p.file).extract({ left: Math.round(x * m.width), top: Math.round(y * m.height), width: Math.round(l * m.width), height: Math.round(a * m.height) }).resize(w, h, { fit: 'cover' }).png().toBuffer();
    delete p.file;
  }
  await sharp({ create: { width: w * nomi.length, height: 2 * (h + et), channels: 3, background: '#111' } }).composite(pezzi).jpeg({ quality: 88 }).toFile(join(uscita, 'striscia-spari.jpg'));
  console.log('foglio striscia-spari.jpg');
  process.exit(0);
}

const RADICE = resolve(import.meta.dirname, '../../../../dist/_privato/apps/aurora-squadron/pacifico');
if (!existsSync(join(RADICE, 'index.html'))) { console.error('manca la compilazione in', RADICE); process.exit(1); }
const TIPI = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.wasm': 'application/wasm', '.json': 'application/json',
  '.glb': 'model/gltf-binary', '.mp3': 'audio/mpeg', '.webp': 'image/webp', '.png': 'image/png', '.jpg': 'image/jpeg',
  '.svg': 'image/svg+xml', '.woff2': 'font/woff2', '.webmanifest': 'application/manifest+json' };
const server = createServer((req, res) => {
  let p = decodeURIComponent(new URL(req.url, 'http://x').pathname);
  if (p.endsWith('/')) p += 'index.html';
  const f = normalize(join(RADICE, p));
  if (!f.startsWith(RADICE) || !existsSync(f) || statSync(f).isDirectory()) { res.writeHead(404); res.end(); return; }
  res.writeHead(200, { 'Content-Type': TIPI[extname(f)] || 'application/octet-stream', 'Content-Length': statSync(f).size });
  res.end(readFileSync(f));
});
await new Promise(r => server.listen(0, '127.0.0.1', r));

function trovaPlaywright() {
  const req = createRequire(import.meta.url);
  for (const p of [process.env.PLAYWRIGHT, 'playwright', 'playwright-core', '/opt/node-tools/node_modules/playwright/index.js'].filter(Boolean)) { try { return req(p); } catch { /* prossimo */ } }
  throw new Error('playwright non trovato');
}
const { chromium } = trovaPlaywright();
const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await browser.newPage({ viewport: { width: 844, height: 390 }, deviceScaleFactor: 2 });
const errori = [];
page.on('pageerror', e => errori.push(e.message));
await page.addInitScript(() => {
  window.AudioContext = window.webkitAudioContext = undefined;
  // lo stesso seme ogni volta (mulberry32): lampi, nemici e scie cadono uguali in prima e dopo
  let s = 7;
  Math.random = () => { s |= 0; s = s + 0x6D2B79F5 | 0; let t = Math.imul(s ^ s >>> 15, 1 | s); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
});
await page.clock.install();
await page.goto(`http://127.0.0.1:${server.address().port}/?modalita=dogfight&q=${opz.q || 'media'}&meteo=sereno&ora=11&dpr=2&intro=0`);
await page.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 240000 });
await page.click('#vai');
await page.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 120000 });
const tasto = (code, giu) => page.evaluate(([code, giu]) => window.dispatchEvent(new KeyboardEvent(giu ? 'keydown' : 'keyup', { code, key: code, bubbles: true })), [code, giu]);
await page.clock.runFor(2500);   // la camera si posa dietro l'aereo
for (const [visuale, tempi] of SCATTI) {
  await page.evaluate(v => window.__volo.impostaVisuale(v), visuale);
  await page.clock.runFor(800);
  await tasto('Space', true);
  let fatto = 0;
  for (const t of tempi) { await page.clock.runFor(Math.round((t - fatto) * 1000)); fatto = t; await page.screenshot({ path: join(uscita, `${visuale}@${t}.png`) }); }
  await tasto('Space', false);
  await page.clock.runFor(1500);   // i colpi se ne vanno
}
console.log(`foto in ${uscita}; errori della pagina: ${errori.length ? errori.join(' | ') : 'nessuno'}`);
await browser.close();
server.close();
