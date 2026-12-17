// Foto del trailer d'apertura a istanti precisi (17/12). Uso: node strumenti/foto-trailer-browser.mjs "2,4,8,9,10,13" [W H]
// Serve dist/ già compilata. Foto in $FOTO (di base /tmp/trailer). Playwright: $PLAYWRIGHT.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = req(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
const RAD = path.resolve(import.meta.dirname, '../../../../dist/_privato/apps/aurora-squadron/pacifico');
const [LISTA = '2,4,8,9', W = '844', H = '390'] = process.argv.slice(2);
const OUT = process.env.FOTO || '/tmp/trailer'; fs.mkdirSync(OUT, { recursive: true });
const mime = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.webp': 'image/webp', '.png': 'image/png', '.glb': 'model/gltf-binary', '.woff2': 'font/woff2', '.mp3': 'audio/mpeg', '.wasm': 'application/wasm' };
const srv = http.createServer((q, r) => { let p = path.join(RAD, decodeURIComponent(q.url.split('?')[0])); if (p.endsWith('/')) p += 'index.html'; fs.readFile(p, (e, d) => { if (e) { r.writeHead(404); r.end(); } else { r.writeHead(200, { 'content-type': mime[path.extname(p)] || 'application/octet-stream' }); r.end(d); } }); }).listen(0);
const porta = srv.address().port;
const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const p = await b.newPage({ viewport: { width: +W, height: +H }, deviceScaleFactor: 1 });
p.on('pageerror', e => console.error('[pageerror]', e.message));
const ist = LISTA.split(',').map(Number);
await p.goto(`http://localhost:${porta}/?intro=prova&dt=0.0833&q=media&dpr=1`);
await p.waitForFunction(() => window.__apertura && window.__apertura.fase() === 'trailer', null, { timeout: 240000 });
for (const T of ist) {
  await p.evaluate(T => { window.__apertura.fino = T; }, T);
  await p.waitForFunction(T => window.__apertura.t >= T - 0.001, T, { timeout: 240000 });
  await p.waitForTimeout(400);
  await p.screenshot({ path: `${OUT}/t${String(T).replace('.', '_')}.png` });
  console.log('foto', T);
}
await b.close(); srv.close();
