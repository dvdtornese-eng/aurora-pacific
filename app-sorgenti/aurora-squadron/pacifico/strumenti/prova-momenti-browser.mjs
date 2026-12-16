// Prova nel browser del montaggio «momenti migliori» (16/12). Foto in $FOTO (di base /tmp/momenti).
// Prova nel browser di un finale (D3): il giocatore automatico gioca SINK THE CARRIER dall'inizio alla fine.
//   npx vite build --config app-sorgenti/aurora-squadron/pacifico/vite.config.js
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-finale-browser.mjs [missione] [secondi massimi]   (foto in $FOTO)
// Prova nel browser di un attacco vero (D1, regole 31): si sgancia una bomba su un trasporto del convoglio, foto nei tre formati.
//   npx vite build --config app-sorgenti/aurora-squadron/pacifico/vite.config.js      (prima si compila il gioco)
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-attacco-browser.mjs      (foto in $FOTO, di base /tmp/attacco)
// Modello: prova-atterraggio-browser.mjs (sito finto con l'accesso fatto). Il pulsante, il tasto T e la radio passano dal
// percorso vero (clic e tastiera); foto in $FOTO (di base /tmp/attacco). Playwright: $PLAYWRIGHT.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = req(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const [MIS = 'op7final', MAX = '420'] = process.argv.slice(2);
const MISS = process.env.MISSIONE || 'convoy', TIPO = MISS === 'convoy' ? 3 : 2;   // trasporto nel convoglio, cacciatorpediniere nel gruppo di portaerei
const OUT = process.env.FOTO || '/tmp/finale'; fs.mkdirSync(OUT, { recursive: true });

// la carriera di prova (stessa logica del gioco, con un localStorage finto), una per aereo
const mem = new Map();
globalThis.localStorage = { getItem: k => (mem.has(k) ? mem.get(k) : null), setItem: (k, v) => { mem.set(k, String(v)); }, removeItem: k => { mem.delete(k); } };
const C = await import(path.join(PAC, 'src/carriera.js'));
const { VERSIONE_REGOLE } = await import(path.join(PAC, 'src/registro.js'));
const { AEREI_GIOCO } = await import(path.join(PAC, 'src/aerei/index.js'));
C.cambiaProfilo('Prova', 'TORNY');
const carrieraDi = id => { const c = C.leggi(); c.aereo = id; c.punti = 9000; c.agg = Date.now(); C.sostituisci(c, true); return mem.get('aurora-pacifico:carriera'); };
const REG = JSON.stringify({ v: VERSIONE_REGOLE, seme: 1, modalita: 'dogfight', righe: [[0, 0, 0, 4000]], passi: 4000, momenti: [[900, 1], [1500, 4], [2400, 2], [3300, 3]], aereo: 'p51' });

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

async function apri(W, H, tocco, missione) {
  carrieraServita = carrieraDi('p51'); const vera = carrieraServita;
  const ctx = await b.newContext({ viewport: { width: W, height: H }, hasTouch: tocco, isMobile: tocco, deviceScaleFactor: 1 });
  await ctx.addInitScript(([v, r]) => {
    localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', r);
  }, [vera, REG]);
  const p = await ctx.newPage();
  p.on('pageerror', e => { console.error('[pageerror]', e.message); errori++; });
  p.on('console', m => { if (m.type() === 'error') console.error('[console.error]', m.text().slice(0, 160)); });
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&q=bassa&modalita=dogfight`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 120000 });
  await p.waitForTimeout(1500);
  await p.evaluate(m => window.__volo.vaiMissione(m), missione);
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 120000 });
  if (!tocco) { for (let i = 0; i < 3; i++) { await p.waitForTimeout(600); const v = await p.$('#clicca:not([hidden])'); if (!v) break; await p.mouse.click(W / 2, H / 2); } }
  await p.waitForTimeout(2500);
  return p;
}
const ord = p => p.evaluate(() => { const o = window.__volo.partita().ord; return o ? [o.b, o.g, o.r] : null; });
const radio = p => p.evaluate(() => [...document.querySelectorAll('#radio .sr')].map(e => e.textContent));
// il rettangolo di ogni controllo visibile, per vedere che i pulsanti delle armi non ne coprano nessuno
const rett = p => p.evaluate(() => {
  const r = {};
  for (const id of ['t-fuoco', 't-turbo', 't-freno', 't-manovra', 't-carrello', 't-ordini', 't-vista', 't-dietro', 't-bomba', 't-grappolo', 't-razzi', 'riga-zeri', 'carico', 'armi', 'radio', 'pausa', 'visuale', 'musica']) {
    const e = document.getElementById(id); if (!e || e.hidden || e.offsetParent === null && getComputedStyle(e).position !== 'fixed') continue;
    const q = e.getBoundingClientRect(); if (q.width) r[id] = [q.left, q.top, q.right, q.bottom];
  }
  return r;
});
const tocca = (a, b2) => !(a[2] <= b2[0] || b2[2] <= a[0] || a[3] <= b2[1] || b2[3] <= a[1]);


const FOTO = process.env.FOTO || '/tmp/momenti'; fs.mkdirSync(FOTO, { recursive: true });
const W = +(process.env.W || 1280), H = +(process.env.H || 720), tocco = process.env.TOCCO === '1';
console.log(`--- momenti migliori ${W}x${H}`);
const p = await apri(W, H, tocco, 'op7final');
// 1) nel volo vero i momenti si annotano: un'uccisione finta
await p.evaluate(() => { const s = window.__volo.partita(); s.passo = Math.max(s.passo, 700); });
await p.evaluate(() => {
  const s = window.__volo.partita(); const z = (s.zeri && s.zeri.find(q => q.vivo)) || {}; const F = s.dir;
  z.x = s.pos[0] + F[0] * 220; z.y = s.pos[1] + F[1] * 220; z.z = s.pos[2] + F[2] * 220; z.vivo = 0; z.stato = 4; z.abbattutoAl = s.passo;
  s.lampi.push({ tipo: 'zeroColpito', x: z.x, y: z.y, z: z.z }); s.eventi.push('abbattuto');
});
await p.waitForTimeout(400);
const mom = await p.evaluate(() => (window.__volo.registro().momenti || []));
ok('un\'uccisione viene annotata nel registro', mom.length >= 1 && mom[0][1] === 1, JSON.stringify(mom));
// 2) il montaggio su un volo registrato con quattro momenti (preferito sintetico → ultimo volo)
await p.evaluate(([reg]) => { localStorage.setItem('aurora-pacifico:ultimo', reg); }, [REG]);
await p.reload(); await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 120000 }); await p.waitForTimeout(1500);
await p.evaluate(() => { const b = document.createElement('button'); b.id = 'd-momenti'; document.body.append(b); b.click(); });
await p.waitForTimeout(3000);
console.log('dbg', JSON.stringify(await p.evaluate(() => ({ modo: window.__volo.modo(), salvato: !!window.__volo.salvato(), mom: window.__volo.salvato() && window.__volo.salvato().momenti, hid: document.getElementById('rp-momento').hidden, passo: window.__volo.partita().passo, esito: document.getElementById('esito').textContent }))));
await p.waitForFunction(() => window.__volo.modo() === 'volo' && !document.getElementById('rp-momento').hidden, null, { timeout: 20000 });
const lab = () => p.evaluate(() => document.getElementById('rp-momento').textContent);
const visti = new Set();
for (let i = 0; i < 60; i++) {
  await p.waitForTimeout(500); visti.add(await lab());
  if (i === 6) await p.screenshot({ path: `${FOTO}/${W}x${H}-momento.png` });
  if (await p.evaluate(() => window.__volo.modo() !== 'volo')) break;
  if (i === 4) await p.evaluate(() => document.querySelector('[data-prossimo]').click());   // NEXT salta
}
ok('i momenti scorrono con la camera CINEMA', visti.size >= 3 && [...visti].some(x => /CLOSE CALL/.test(x)), [...visti].join(' | '));
await p.evaluate(() => { if (window.__volo.modo() === 'volo') document.querySelector('[data-finemontaggio]').click(); });
await p.waitForTimeout(500);
const fine = await p.evaluate(() => ({ modo: window.__volo.modo(), esito: document.getElementById('esito').textContent, extra: document.getElementById('rp-momento').hidden }));
ok('END (o la fine) chiude il montaggio', fine.modo === 'fine' && /Best moments/.test(fine.esito) && fine.extra, JSON.stringify(fine));
await p.context().close(); await b.close(); srv.close();
console.log(errori ? `${errori} NO` : 'tutto ok');
process.exit(errori ? 1 : 0);
