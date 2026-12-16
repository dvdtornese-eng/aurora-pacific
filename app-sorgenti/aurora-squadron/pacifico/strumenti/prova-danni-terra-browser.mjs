// Prova nel browser dei danni sui bersagli a terra (16/12): in una missione d'attacco vera (op6final), cinepresa ferma accanto
// a un cannone / mezzo con il danno forzato. Foto in $FOTO (di base /tmp/terra). Playwright: $PLAYWRIGHT.
// percorso vero (clic e tastiera); foto in $FOTO (di base /tmp/attacco). Playwright: $PLAYWRIGHT.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = req(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const OUT = process.env.FOTO || '/tmp/attacco'; fs.mkdirSync(OUT, { recursive: true });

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

async function apri(W, H, tocco, missione) {
  carrieraServita = carrieraDi('p51'); const vera = carrieraServita;
  const ctx = await b.newContext({ viewport: { width: W, height: H }, hasTouch: tocco, isMobile: tocco, deviceScaleFactor: 1 });
  await ctx.addInitScript(([v, r]) => {
    localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', r);
  }, [vera, REG]);
  const p = await ctx.newPage();
  p.on('pageerror', e => { console.error('[pageerror]', e.message); errori++; });
  p.on('console', m => { if (m.type() === 'error') console.error('[console.error]', m.text().slice(0, 160)); });
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&test=1&q=bassa&modalita=dogfight&debug&ora=11&meteo=0`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 120000 });
  await p.waitForTimeout(1500);
  await p.evaluate(m => window.__volo.vaiMissione(m), missione);
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 120000 });
  await p.waitForFunction(() => !document.body.classList.contains('apertura'), null, { timeout: 120000 });   // (16/12) il caricamento con barra esce piano: prima non si clicca
  if (!tocco) { for (let i = 0; i < 3; i++) { await p.waitForTimeout(600); const v = await p.$('#clicca:not([hidden])'); if (!v) break; await p.mouse.click(W / 2, H / 2); } }
  await p.waitForTimeout(2500);
  return p;
}
const MISS = 'op6final';
const [W, H] = [844, 390];
const p = await apri(W, H, true, MISS);
await p.waitForTimeout(15000);
// la cinepresa ferma accanto a un bersaglio a terra, con un danno forzato (frazione di salute rimasta)
const inquadra = (tipo, sal, d = 20, alt = 7) => p.evaluate(([tipo, sal, d, alt]) => {
  const s = window.__volo.partita(); s.invulnerabileFino = 1e9;
  const lista = tipo === 'g' ? s.contraerea : s.mezzi;
  const g = lista.filter(o => o.vivo).find(o => !o.fermo || tipo === 'g') || lista.filter(o => o.vivo)[0]; if (!g) return null;
  g.salute = g.saluteMax * sal; g.scudo = 0;
  s.pos[0] = g.x + 600; s.pos[2] = g.z; s.pos[1] = g.y + 300;
  clearInterval(window.__cin);
  const metti = () => { const q = window.__volo.partita(); q.pos[0] = g.x + 600; q.pos[2] = g.z; q.pos[1] = g.y + 300; q.invulnerabileFino = 1e9; window.__scena.cinepresa({ pos: [g.x + d, g.y + alt, g.z + d * 0.6], mira: [g.x, g.y + 2, g.z], fov: 50, scossa: 0, mano: 0, vento: 0 }); };
  metti(); window.__cin = setInterval(metti, 100);
  return [Math.round(g.x), Math.round(g.y), Math.round(g.z), lista.length];
}, [tipo, sal, d, alt]);
for (const [tipo, nome] of [['g', 'cannone'], ['m', 'mezzo']]) {
  for (const [sal, tag, attesa] of [[1, 'sano', 2000], [0.55, 'ferito', 9000], [0.2, 'grave', 9000]]) {
    const r = await inquadra(tipo, sal);
    ok(`${nome} ${tag} inquadrato`, !!r, JSON.stringify(r));
    if (!r) break;
    await p.waitForTimeout(attesa);
    await p.screenshot({ path: `${OUT}/${nome}-${tag}-844x390.jpg`, type: 'jpeg', quality: 82 });
    if (tag === 'grave') for (const k of [1, 2]) { await p.waitForTimeout(1500); await p.screenshot({ path: `${OUT}/${nome}-${tag}-${k}-844x390.jpg`, type: 'jpeg', quality: 82 }); }
  }
}
await b.close(); srv.close(); process.exit(errori ? 1 : 0);
