// Prova nel browser della campagna a 100 missioni (D3): la mappa a tappe e il briefing di una missione d'attacco, foto nei tre formati.
//   npx vite build --config app-sorgenti/aurora-squadron/pacifico/vite.config.js      (prima si compila il gioco)
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-campagna-browser.mjs      (foto in $FOTO, di base /tmp/campagna)
// Modello: prova-atterraggio-browser.mjs (sito finto con l'accesso fatto). Il pulsante, il tasto T e la radio passano dal
// percorso vero (clic e tastiera); foto in $FOTO (di base /tmp/attacco). Playwright: $PLAYWRIGHT.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = req(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const [MIS = 'convoy'] = process.argv.slice(2);
const OUT = process.env.FOTO || '/tmp/attacco'; fs.mkdirSync(OUT, { recursive: true });

// la carriera di prova (stessa logica del gioco, con un localStorage finto), una per aereo
const mem = new Map();
globalThis.localStorage = { getItem: k => (mem.has(k) ? mem.get(k) : null), setItem: (k, v) => { mem.set(k, String(v)); }, removeItem: k => { mem.delete(k); } };
const C = await import(path.join(PAC, 'src/carriera.js'));
const { VERSIONE_REGOLE } = await import(path.join(PAC, 'src/registro.js'));
const { AEREI_GIOCO } = await import(path.join(PAC, 'src/aerei/index.js'));
C.cambiaProfilo('Prova', 'TORNY');
const carrieraDi = id => { const c = C.leggi(); c.aereo = id; c.punti = 9000; c.voli = 12; c.vittorie = 40; c.agg = Date.now(); C.sostituisci(c, true); return mem.get('aurora-pacifico:carriera'); };
const REG = JSON.stringify({ v: VERSIONE_REGOLE, seme: 1, modalita: 'dogfight', righe: [[0, 0, 0, 10]], aereo: 'p51' });

const mime = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.webp': 'image/webp', '.png': 'image/png', '.glb': 'model/gltf-binary', '.woff2': 'font/woff2', '.mp3': 'audio/mpeg', '.ogg': 'audio/ogg', '.wasm': 'application/wasm', '.webmanifest': 'application/manifest+json' };
let carrieraServita = carrieraDi('p51');
const srv = http.createServer((q, r) => {
  const u = new URL(q.url, 'http://x'); let p = u.pathname;
  const json = o => { r.setHeader('content-type', 'application/json'); r.end(JSON.stringify(o)); };
  if (p === '/api/sessione.php') return json({ autenticato: true, csrf: 'tok', utente: 'davide' });
  if (p === '/api/gestione.php') {
    const az = u.searchParams.get('azione');
    if (az === 'giochi.salvataggio') return json({ dati: JSON.parse(carrieraServita), giro: 3, aggiornato: '2026-12-16' });
    if (az === 'giochi.salva') { q.resume(); return json({ salvato: true, giro: 4 }); }
    r.statusCode = 404; return r.end();
  }
  if (!p.startsWith('/apps/aurora-squadron/pacifico/')) { r.statusCode = 404; return r.end(); }
  p = p.slice('/apps/aurora-squadron/pacifico/'.length) || 'index.html'; const f = path.join(RAD, p);
  if (!f.startsWith(RAD) || !fs.existsSync(f) || fs.statSync(f).isDirectory()) { r.statusCode = 404; return r.end(); }
  r.setHeader('content-type', mime[path.extname(f)] || 'application/octet-stream'); fs.createReadStream(f).pipe(r);
}).listen(0);
const port = srv.address().port;


let errori = 0;
const ok = (c, si, d) => { console.log(`${si ? 'ok  ' : 'NO  '} ${c}${d ? '  ' + d : ''}`); if (!si) errori++; };

const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--autoplay-policy=no-user-gesture-required'] });

for (const [nome, W, H, tocco] of [['verticale-390x844', 390, 844, true], ['orizzontale-844x390', 844, 390, true], ['pc-1280x720', 1280, 720, false]]) {
  console.log(`--- ${nome}`);
  carrieraServita = carrieraDi('p51');
  const ctx = await b.newContext({ viewport: { width: W, height: H }, hasTouch: tocco, isMobile: tocco, deviceScaleFactor: 1 });
  await ctx.addInitScript(([v, r]) => { localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', r); }, [carrieraServita, REG]);
  const p = await ctx.newPage();
  p.on('pageerror', e => { console.error('[pageerror]', e.message); errori++; });
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&q=bassa&modalita=dogfight`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 120000 });
  await p.waitForTimeout(1500);
  await p.evaluate(() => window.__volo.menu.apri('campagna'));
  await p.waitForTimeout(1200);
  const n = await p.evaluate(() => document.querySelectorAll('.tappa-m').length);
  ok('la mappa ha 100 tappe', n === 100, `${n}`);
  await p.evaluate(() => { const e = document.querySelector('[data-missione="carriergroup"]'); e.scrollIntoView({ block: 'center' }); });
  await p.waitForTimeout(500);
  await p.screenshot({ path: `${OUT}/${nome}-mappa.png` });
  await p.evaluate(() => { const e = document.querySelector('[data-missione="op7final"]'); if (e) e.scrollIntoView({ block: 'center' }); });
  await p.waitForTimeout(400);
  await p.screenshot({ path: `${OUT}/${nome}-mappa-op7.png` });
  await p.evaluate(() => window.__volo.menu.apri('missione', { id: 'op7final' }));
  await p.waitForTimeout(1200);
  const t7 = await p.evaluate(() => document.getElementById('missione-foglio').innerText);
  ok('briefing del finale: portaerei', /carrier/i.test(t7), t7.slice(0, 60).replace(/\n/g, ' '));
  await p.screenshot({ path: `${OUT}/${nome}-briefing-finale.png` });
  await p.evaluate(() => window.__volo.menu.apri('missione', { id: 'carriergroup' }));
  await p.waitForTimeout(1200);
  const testo = await p.evaluate(() => document.getElementById('missione-foglio').innerText);
  ok('il briefing mostra gli obiettivi e le armi', /Sink at least 3 enemy ships/.test(testo) && /LOADOUT/.test(testo));
  await p.screenshot({ path: `${OUT}/${nome}-briefing.png` });
  await ctx.close();
}
await b.close(); srv.close();
console.log(errori ? `${errori} NO` : 'tutto ok');
process.exit(errori ? 1 : 0);
