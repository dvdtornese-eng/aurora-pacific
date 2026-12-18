// Prova dei fogli del menu sullo schermo (18/12, collaudo: su iPhone di lato il foglio SURVIVAL era tagliato e START finiva sotto il bordo).
//   npx vite build --config app-sorgenti/aurora-squadron/pacifico/vite.config.js   poi   node strumenti/prova-fogli-schermo-browser.mjs [nome W H tocco]
// Per ogni foglio: la piastra sta tutta dentro lo schermo, il suo corpo scorre se serve, e i pulsanti d'azione (START, CLOSE) si
// vedono subito, senza scorrere: stanno dentro la piastra e dentro lo schermo. Senza argomenti prova iPhone in piedi e di lato, iPad e PC.
// Playwright: $PLAYWRIGHT. Foto in $FOTO (o /tmp/fogli).
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = req(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const OUT = process.env.FOTO || '/tmp/fogli'; fs.mkdirSync(OUT, { recursive: true });
const SCHERMI = process.argv[2] ? [{ nome: process.argv[2], W: +process.argv[3], H: +process.argv[4], tocco: !!process.argv[5] }] : [
  { nome: 'iphone-piedi', W: 390, H: 844, tocco: true }, { nome: 'iphone-lato', W: 844, H: 390, tocco: true },
  { nome: 'iphone-se-lato', W: 667, H: 375, tocco: true }, { nome: 'ipad-piedi', W: 820, H: 1180, tocco: true },
  { nome: 'ipad-lato', W: 1180, H: 820, tocco: true }, { nome: 'pc', W: 1280, H: 720, tocco: false }];
// i fogli con un pulsante d'azione in fondo, e come si aprono dal menu
const FOGLI = [{ nome: 'sopravvivenza', apri: '#b-surv', azioni: ['#surv-dopo', '#surv-via'] }, { nome: 'scuola', apri: '#b-scuola', azioni: ['#scuola-via'] }];

const mem = new Map();
globalThis.localStorage = { getItem: k => (mem.has(k) ? mem.get(k) : null), setItem: (k, v) => { mem.set(k, String(v)); }, removeItem: k => { mem.delete(k); } };
const C = await import(path.join(PAC, 'src/carriera.js'));
C.cambiaProfilo('Prova', 'TORNY');
const c = C.leggi(); c.punti = 9000; c.voli = 12; c.vittorie = 40; c.aereo = 'p51'; c.agg = Date.now();
// una classifica piena: è il caso peggiore per l'altezza del foglio SURVIVAL
c.sopravvivenza = { record: 123456, onda: 9, partite: 14, top: Array.from({ length: 10 }, (_, i) => ({ punti: 123456 - i * 9000, onda: 9 - (i >> 1), data: '2026-12-1' + (i % 9) })) };
C.sostituisci(c, true);
const VERA = mem.get('aurora-pacifico:carriera');
const { VERSIONE_REGOLE } = await import(path.join(PAC, 'src/registro.js'));
const REG = JSON.stringify({ v: VERSIONE_REGOLE, seme: 1, modalita: 'dogfight', righe: [[0, 0, 0, 10]], aereo: 'p51' });
const mime = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.webp': 'image/webp', '.png': 'image/png', '.glb': 'model/gltf-binary', '.woff2': 'font/woff2', '.mp3': 'audio/mpeg', '.ogg': 'audio/ogg', '.wasm': 'application/wasm', '.webmanifest': 'application/manifest+json' };
const srv = http.createServer((q, r) => {
  const u = new URL(q.url, 'http://x'); let p = u.pathname;
  const json = o => { r.setHeader('content-type', 'application/json'); r.end(JSON.stringify(o)); };
  if (p === '/api/sessione.php') return json({ autenticato: true, csrf: 'tok', utente: 'davide' });
  if (p === '/api/gestione.php') {
    const az = u.searchParams.get('azione');
    if (az === 'giochi.salvataggio') return json({ dati: JSON.parse(VERA), giro: 3, aggiornato: '2026-12-16' });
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
const ok = (cosa, si, d) => { console.log(`${si ? 'ok  ' : 'NO  '} ${cosa}${d ? '  ' + d : ''}`); if (!si) errori++; };

const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
for (const s of SCHERMI) {
  const ctx = await b.newContext({ viewport: { width: s.W, height: s.H }, hasTouch: s.tocco, isMobile: s.tocco, deviceScaleFactor: 1 });
  await ctx.addInitScript(([vera, reg]) => { localStorage.setItem('aurora-pacifico:carriera', vera); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', reg); }, [VERA, REG]);
  const p = await ctx.newPage();
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&test=1&q=bassa`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 180000 });
  await p.waitForFunction(() => !document.body.classList.contains('apertura'), null, { timeout: 60000 }).catch(() => {});
  await p.waitForTimeout(1500);
  for (const f of FOGLI) {
    const et = `${s.nome} ${s.W}x${s.H} · ${f.nome}`;
    await p.click(f.apri); await p.waitForTimeout(900);
    await p.screenshot({ path: `${OUT}/${s.nome}-${f.nome}.png` });
    const r = await p.evaluate(az => {
      const L = innerWidth, A = innerHeight, pi = document.querySelector('.foglio:not([hidden]) .piastra'), q = pi.getBoundingClientRect();
      const corpo = pi.querySelector('.corpo-foglio'), cq = corpo.getBoundingClientRect();
      const out = { piastra: [q.left, q.top, q.right, q.bottom].map(Math.round), vp: [L, A], scorre: corpo.scrollHeight > corpo.clientHeight + 1, azioni: {} };
      for (const sel of az) {
        const e = document.querySelector(sel); if (!e) { out.azioni[sel] = null; continue; }
        const b = e.getBoundingClientRect(), cc = corpo.getBoundingClientRect();
        out.azioni[sel] = { rect: [b.left, b.top, b.right, b.bottom].map(Math.round), nelCorpo: b.top >= cc.top - 1 && b.bottom <= cc.bottom + 1, nelloSchermo: b.left >= -1 && b.top >= -1 && b.right <= L + 1 && b.bottom <= A + 1 };
      }
      return out;
    }, f.azioni);
    const q = r.piastra;
    ok(`${et}: la piastra sta dentro lo schermo`, q[0] >= -1 && q[1] >= -1 && q[2] <= r.vp[0] + 1 && q[3] <= r.vp[1] + 1, `${q} su ${r.vp}`);
    for (const [sel, a] of Object.entries(r.azioni)) {
      ok(`${et}: ${sel} si raggiunge senza scorrere (dentro il foglio e dentro lo schermo)`, !!a && a.nelCorpo && a.nelloSchermo, a ? `${a.rect}` : 'manca');
    }
    await p.keyboard.press('Escape'); await p.waitForTimeout(400);
    if (await p.evaluate(() => !document.querySelector('.foglio')?.hidden)) await p.evaluate(() => document.querySelector('.foglio .chiudi')?.click());
    await p.waitForTimeout(300);
  }
  await ctx.close();
}
await b.close(); srv.close();
console.log(errori ? `${errori} controlli falliti` : 'tutto ok'); process.exit(errori ? 1 : 0);
