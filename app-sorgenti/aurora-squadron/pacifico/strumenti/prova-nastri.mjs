// Aurora Pacific — prova delle scie continue (grafica/nastri.js, 16/12): foto e brevi sequenze delle stesse scene con
// gli effetti di questa versione. Per il «prima» si lancia lo stesso file da una copia del repository a un commit vecchio
// (la pagina chiama solo l'API di grafica/effetti.js che c'era già: condensa, fumata, scia, esplodi; razzi e gomme
// imitano gli sbuffi di prima se manca `nastro`).
//
// Uso (dalla cartella del gioco):  NODE_PATH=$(npm root) node strumenti/prova-nastri.mjs <cartella> [--w=1280 --h=720]
//   escono <scena>.jpg (il fotogramma scelto) e <scena>-NN.jpg (la sequenza, uno ogni 4 passi da 1/60 s)
import { createRequire } from 'node:module';
import { mkdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

const require = createRequire(join(process.cwd(), 'x.js'));
const { chromium } = require(process.env.PLAYWRIGHT || 'playwright');
const { createServer } = await import(require.resolve('vite', { paths: [process.cwd(), join(process.cwd(), '../../..')] }).replace(/index\.cjs$/, 'index.js'));
const args = process.argv.slice(2);
const opz = Object.fromEntries(args.filter(a => a.startsWith('--')).map(a => { const [k, v] = a.slice(2).split('='); return [k, v ?? true]; }));
const [uscita = '/tmp/prova-nastri'] = args.filter(a => !a.startsWith('--'));
mkdirSync(uscita, { recursive: true });
const W = +(opz.w || 1280), H = +(opz.h || 720);
// scena: passi prima della foto, quanti fotogrammi di sequenza
const SCENE = { virata: [240, 50], dietro: [150, 30], fumo: [200, 40], razzi: [80, 30], scoppio: [55, 30], gomme: [80, 30], sparo: [100, 24], mare: [70, 24], flak: [70, 24], tuffo: [40, 24], relitto: [420, 24], nave: [900, 24], siluro: [60, 24], alta: [720, 24] };
const scelte = opz.scene ? String(opz.scene).split(',') : Object.keys(SCENE);

const server = await createServer({ configFile: join(import.meta.dirname, '../vite.config.js'), server: { port: 0, host: '127.0.0.1' }, logLevel: 'error' });
await server.listen();
const url = `http://127.0.0.1:${server.config.server.port || server.httpServer.address().port}/strumenti/prova-nastri/pagina.html`;
const browser = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
for (const nome of scelte) {
  const pagina = await browser.newPage({ viewport: { width: W, height: H }, deviceScaleFactor: 1 });
  pagina.on('pageerror', e => console.error(nome, 'errore:', e.message));
  await pagina.goto(url);
  await pagina.waitForFunction(() => window.prova && window.prova.pronta, null, { timeout: 60000 });
  await pagina.evaluate(n => window.prova.scena(n), nome);
  const [prima, n] = SCENE[nome];
  const salva = (f, d) => writeFileSync(join(uscita, f), Buffer.from(d.split(',')[1], 'base64'));
  // la sequenza parte prima della foto e la comprende
  const da = Math.max(0, prima - n * 2);
  await pagina.evaluate(k => window.prova.avanza(k), da);
  for (let i = 0; i < n; i++) {
    await pagina.evaluate(() => window.prova.avanza(4));
    salva(`${nome}-${String(i).padStart(2, '0')}.jpg`, await pagina.evaluate(() => window.prova.disegna()));
    if (da + (i + 1) * 4 >= prima && !pagina._fatta) { pagina._fatta = true; salva(`${nome}.jpg`, await pagina.evaluate(() => window.prova.disegna())); }
  }
  console.log(nome, 'particelle', await pagina.evaluate(() => window.prova.quanti()));
  await pagina.close();
}
await browser.close();
await server.close();
