// Foto dell'hangar con i tre caccia Meshy (P-47D, A6M-46, Rustwing Relic) e un aereo di confronto, su iPhone (in piedi e di lato), iPad (in piedi e di lato) e Mac.
//   npm run build   (prima)   poi   node app-sorgenti/aurora-squadron/pacifico/strumenti/foto-hangar-caccia.mjs [id,id…]     (FOTO=cartella)
// Si apre l'hangar (HANGAR), si sfoglia fino a ogni aereo, si aspetta il modello e si fotografa: l'aereo deve essere pulito (niente bombe) e il nome intero.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = req(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const OUT = process.env.FOTO || '/tmp/hangar-caccia'; fs.mkdirSync(OUT, { recursive: true });
const mem = new Map();
globalThis.localStorage = { getItem: k => (mem.has(k) ? mem.get(k) : null), setItem: (k, v) => { mem.set(k, String(v)); }, removeItem: k => { mem.delete(k); } };
const C = await import(path.join(PAC, 'src/carriera.js'));
const { VERSIONE_REGOLE } = await import(path.join(PAC, 'src/registro.js'));
C.cambiaProfilo('Prova', 'TORNY');
const carriera = (() => { const c = C.leggi(); c.aereo = 'p51'; c.punti = 40000; c.agg = Date.now(); C.sostituisci(c, true); return mem.get('aurora-pacifico:carriera'); })();
const REG = JSON.stringify({ v: VERSIONE_REGOLE, seme: 1, modalita: 'dogfight', righe: [[0, 0, 0, 10]], aereo: 'p51' });
const mime = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.webp': 'image/webp', '.png': 'image/png', '.glb': 'model/gltf-binary', '.woff2': 'font/woff2', '.mp3': 'audio/mpeg', '.ogg': 'audio/ogg', '.wasm': 'application/wasm', '.webmanifest': 'application/manifest+json' };
const srv = http.createServer((q, r) => {
  const u = new URL(q.url, 'http://x'); let p = u.pathname;
  const json = o => { r.setHeader('content-type', 'application/json'); r.end(JSON.stringify(o)); };
  if (p === '/api/sessione.php') return json({ autenticato: true, csrf: 'tok', utente: 'davide' });
  if (p === '/api/gestione.php') { const az = u.searchParams.get('azione'); if (az === 'giochi.salvataggio') return json({ dati: JSON.parse(carriera), giro: 3, aggiornato: '2026-12-16' }); if (az === 'giochi.salva') { q.resume(); return json({ salvato: true, giro: 4 }); } r.statusCode = 404; return r.end(); }
  if (!p.startsWith('/apps/aurora-squadron/pacifico/')) { r.statusCode = 404; return r.end(); }
  p = p.slice('/apps/aurora-squadron/pacifico/'.length) || 'index.html'; const f = path.join(RAD, p);
  if (!f.startsWith(RAD) || !fs.existsSync(f) || fs.statSync(f).isDirectory()) { r.statusCode = 404; return r.end(); }
  r.setHeader('content-type', mime[path.extname(f)] || 'application/octet-stream'); fs.createReadStream(f).pipe(r);
}).listen(0);
const port = srv.address().port;
const DISP = [['iphone-in-piedi', 390, 844, true, 3], ['iphone-di-lato', 844, 390, true, 3], ['ipad-in-piedi', 820, 1180, true, 2], ['ipad-di-lato', 1180, 820, true, 2], ['mac', 1440, 900, false, 1]];
const SOLO = (process.env.SOLO || '').split(',').filter(Boolean);
const scelti = (process.argv[2] || 'p47d,a6m46,rustwing').split(',');
const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
let errori = 0;
for (const [nome, W, H, tocco, dpr] of DISP) {
  if (SOLO.length && !SOLO.includes(nome)) continue;
  const ctx = await b.newContext({ viewport: { width: W, height: H }, hasTouch: tocco, isMobile: tocco, deviceScaleFactor: Math.min(dpr, 2) });
  await ctx.addInitScript(([v, r]) => { localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', r); localStorage.setItem('aurora-pacifico:scuola2', JSON.stringify({ fatte: [], visto: true })); }, [carriera, REG]);
  const p = await ctx.newPage(); const errs = [];
  p.on('pageerror', e => errs.push(e.message.slice(0, 160))); p.on('console', x => { if (x.type() === 'error') errs.push(x.text().slice(0, 160)); });
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&test=1&q=bassa&modalita=dogfight`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 180000 });
  await p.waitForTimeout(800);
  await p.waitForFunction(() => !document.body.classList.contains('apertura'), null, { timeout: 120000 });   // il menu risponde solo a apertura finita
  let quanti = 0;
  for (let t = 0; t < 4 && !quanti; t++) {   // il clic può arrivare prima che il menu sia pronto: si riprova
    await p.evaluate(() => (document.getElementById('b-hangar') || document.querySelector('[data-garage="menu"]')).click());
    await p.waitForTimeout(900);
    quanti = await p.evaluate(() => document.querySelectorAll('.g-pallini i').length);
  }
  if (!quanti) { errori++; console.log('NO hangar non aperto', nome); }
  for (let k = 0; k < quanti; k++) {
    const nomeAereo = await p.evaluate(() => document.getElementById('g-nome').textContent);
    const id = await p.evaluate(() => window.__volo?.aereoVetrina?.() ?? '');
    const voluto = scelti.some(s => new RegExp({ p47d: 'P-47D', a6m46: 'TSU-46', rustwing: 'RUSTWING', p47: 'THUNDERBOLT', a6m: '^A6M ZERO$|^ZERO' }[s] || s, 'i').test(nomeAereo));
    if (voluto) {
      await p.waitForTimeout(3500);   // il modello arriva (SwiftShader è lento)
      const tagliato = await p.evaluate(() => { const e = document.getElementById('g-nome'); return e.scrollWidth - e.clientWidth; });
      if (tagliato > 1) { errori++; console.log('NO nome tagliato', nome, nomeAereo, tagliato); }
      const f = path.join(OUT, `${nome}-${nomeAereo.replace(/[^A-Za-z0-9]+/g, '_')}.png`);
      await p.screenshot({ path: f }); console.log('foto', f);
    }
    await p.evaluate(() => document.querySelector('.g-giro[data-verso="1"]').click()); await p.waitForTimeout(250);
  }
  if (errs.length) { errori++; console.log('NO errori in console', nome, errs.slice(0, 3).join(' | ')); }
  await ctx.close();
}
await b.close(); srv.close();
console.log(errori ? `${errori} problemi` : 'tutto ok');
process.exit(errori ? 1 : 0);
