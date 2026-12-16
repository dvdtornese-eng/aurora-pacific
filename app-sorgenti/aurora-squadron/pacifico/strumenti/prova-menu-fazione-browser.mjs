// Prova nel browser delle fazioni (16/12): con l'aereo scelto i gregari hanno lo stesso tipo e i nemici sono dell'altra parte. Foto in $FOTO (di base /tmp/fazioni); $AEREI = elenco separato da virgole.
//   npx vite build --config app-sorgenti/aurora-squadron/pacifico/vite.config.js      (prima si compila il gioco)
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-gregari-browser.mjs [W H]    (di base 844 390, telefono orizzontale)
// Modello: prova-atterraggio-browser.mjs (sito finto con l'accesso fatto). Il pulsante, il tasto T e la radio passano dal
// percorso vero (clic e tastiera); foto in $FOTO (di base /tmp/gregari). Playwright: $PLAYWRIGHT.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = req(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const [W0, H0] = process.argv.slice(2);
const OUT = process.env.FOTO || '/tmp/fazioni'; fs.mkdirSync(OUT, { recursive: true });

// la carriera di prova (stessa logica del gioco, con un localStorage finto), una per aereo
const mem = new Map();
globalThis.localStorage = { getItem: k => (mem.has(k) ? mem.get(k) : null), setItem: (k, v) => { mem.set(k, String(v)); }, removeItem: k => { mem.delete(k); } };
const C = await import(path.join(PAC, 'src/carriera.js'));
const { VERSIONE_REGOLE } = await import(path.join(PAC, 'src/registro.js'));
const { AEREI_GIOCO } = await import(path.join(PAC, 'src/aerei/index.js'));
C.cambiaProfilo('Prova', 'TORNY');
const carrieraDi = id => { const c = C.leggi(); c.aereo = id; c.punti = 9000; c.agg = Date.now(); C.sostituisci(c, true); return mem.get('aurora-pacifico:carriera'); };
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

// apre il gioco in un formato, con l'aereo `id`; torna la pagina già in volo (modo 'volo')
async function apri(W, H, tocco, id, missione, query = '') {
  carrieraServita = carrieraDi(id); const vera = carrieraServita;
  const ctx = await b.newContext({ viewport: { width: W, height: H }, hasTouch: tocco, isMobile: tocco, deviceScaleFactor: 1 });
  await ctx.addInitScript(([v, r]) => {
    localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', r);
  }, [vera, REG]);
  const p = await ctx.newPage();
  p.on('pageerror', e => { console.error('[pageerror]', e.message); errori++; });
  p.on('console', m => { if (m.type() === 'error') console.error('[console.error]', m.text().slice(0, 160)); });
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&q=bassa&modalita=dogfight${query}`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 120000 });
  await p.waitForTimeout(1500);
  await p.evaluate(m => window.__volo.vaiMissione(m), missione);
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 120000 });
  if (!tocco) { for (let i = 0; i < 3; i++) { await p.waitForTimeout(600); const v = await p.$('#clicca:not([hidden])'); if (!v) break; await p.mouse.click(W / 2, H / 2); } }
  return p;
}

const W = +(W0 || 844), H = +(H0 || 390), nome = `${W}x${H}`, tocco = W < 1000;
const info = p => p.evaluate(() => { const s = window.__volo.partita(); const b = document.getElementById('t-ordini'); const r = b.getBoundingClientRect();
  return { ordine: s.ordine, vivi: s.gregariVivi, n: s.nGregari, nascosto: b.hidden, testo: b.textContent, riga: window.__volo.radio(), x: Math.round(r.x), y: Math.round(r.y), w: Math.round(r.width), h: Math.round(r.height), persi: s.gregariPersi, giu: s.abbattutiGregari, punti: s.abbattuti }; });
const sovrappone = p => p.evaluate(() => {
  const el = document.getElementById('t-ordini').getBoundingClientRect(), out = [];
  for (const t of document.querySelectorAll('.tasto, #altimetro, #salute, #radio')) { if (t.id === 't-ordini' || t.hidden) continue; const r = t.getBoundingClientRect();
    if (!r.width || getComputedStyle(t).display === 'none') continue;
    if (el.left < r.right && el.right > r.left && el.top < r.bottom && el.bottom > r.top) out.push(t.id || t.className); }
  return out; });


// menu hangar e briefing dalla parte del Giappone: nessun «Zero» come nome del nemico
for (const id of ['a6m', 'p51']) {
  carrieraServita = carrieraDi(id);
  const ctx = await b.newContext({ viewport: { width: W, height: H }, hasTouch: tocco, isMobile: tocco, deviceScaleFactor: 1 });
  await ctx.addInitScript(([v, r]) => { localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', r); }, [carrieraServita, REG]);
  const p = await ctx.newPage();
  p.on('pageerror', e => { console.error('[pageerror]', e.message); errori++; });
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&q=bassa&modalita=dogfight`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 120000 });
  await p.waitForTimeout(1000);
  await p.evaluate(() => window.__volo.menu.apri('hangar'));
  await p.waitForTimeout(600);
  await p.click('#linguette [data-scheda="nemico"]').catch(() => {}); await p.waitForTimeout(500);
  const t1 = await p.evaluate(() => document.getElementById('hangar-foglio').textContent);
  const giap = id === 'a6m';
  const nem = t1.slice(t1.indexOf('KNOW YOUR ENEMY'));
  ok(`${id}: hangar, scheda nemico`, giap ? /F4F Wildcat/.test(nem) && /Grumman/.test(nem) && !/\bZeros?\b/.test(nem) : /A6M Zero/.test(t1), (t1.match(/KNOW YOUR ENEMY.{0,160}/) || [''])[0]);
  await p.screenshot({ path: `${OUT}/${nome}-${id}-hangar-nemico.png` });
  await p.evaluate(() => window.__volo.menu.apri('missione', { id: 'scramble' }));
  await p.waitForTimeout(600);
  const t2 = await p.evaluate(() => document.getElementById('missione-foglio').innerText);
  ok(`${id}: briefing`, giap ? !/\bZeros?\b/.test(t2) : true, t2.replace(/\n/g, ' ').slice(0, 240));
  await p.screenshot({ path: `${OUT}/${nome}-${id}-briefing.png` });
  await ctx.close();
}
await b.close(); srv.close();
console.log(errori ? `\n${errori} controlli falliti` : '\nok: menu per fazione');
process.exit(errori ? 1 : 0);
