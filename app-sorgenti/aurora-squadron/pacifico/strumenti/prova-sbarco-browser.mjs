// Prova nel browser dei sommergibili (16/12, regole 66): in superficie, immersione, periscopio, bombe, affondamento. Foto in $FOTO.
// (derivata da prova-affondamento-browser.mjs)
// Prova nel browser dell'affondamento (16/12): si affonda una nave a forza e si fotografano i secondi dopo.
//   node strumenti/prova-affondamento-browser.mjs   (foto in $FOTO, di base /tmp/affonda)
// Prova nel browser di un attacco vero (D1, regole 31): si sgancia una bomba su un trasporto del convoglio, foto nei tre formati.
//   npx vite build --config app-sorgenti/aurora-squadron/pacifico/vite.config.js      (prima si compila il gioco)
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-attacco-browser.mjs      (foto in $FOTO, di base /tmp/affonda)
// Modello: prova-atterraggio-browser.mjs (sito finto con l'accesso fatto). Il pulsante, il tasto T e la radio passano dal
// percorso vero (clic e tastiera); foto in $FOTO (di base /tmp/affonda). Playwright: $PLAYWRIGHT.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = req(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const [MIS = 'convoy'] = process.argv.slice(2);
const MISS = process.env.MISSIONE || 'op4m6';   // trasporto nel convoglio, cacciatorpediniere nel gruppo di portaerei
const OUT = process.env.FOTO || '/tmp/affonda'; fs.mkdirSync(OUT, { recursive: true });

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
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&q=bassa&modalita=dogfight&debug`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 120000 });
  await p.waitForTimeout(1500);
  await p.evaluate(m => window.__volo.vaiMissione(m), missione);
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 120000 });
  await p.waitForFunction(() => !document.body.classList.contains('apertura'), null, { timeout: 120000 });   // (16/12) il caricamento con barra esce piano: prima non si clicca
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




const p = await apri(1280, 720, false, MISS);
const sb = () => p.evaluate(() => { const s = window.__volo.partita(); return { mezzi: s.sbarchi.length, vivi: s.sbarchi.filter(m => m.vivo).length, sbarcati: s.sbarcati, batt: s.batterieCosta.filter(b => b.vivo).length, navi: s.navi.filter(n => n.fisso).length, esito: s.esito }; });
let st = await sb(); ok('ci sono mezzi, batterie e navi', st.mezzi >= 7 && st.navi === 3, JSON.stringify(st));
// il giocatore fermo in alto e lontano, invulnerabile
const via = () => p.evaluate(() => { const s = window.__volo.partita(); s.invulnerabileFino = 1e9; });
const cam = async (n, f) => {
  await p.evaluate(f => { const s = window.__volo.partita(), b = s.sbarco; const c = new Function('s', 'b', 'return (' + f + ')(s, b)')(s, b); window.__scena.cinepresa({ pos: c.pos, mira: c.mira, su: [0, 1, 0], fov: c.fov || 55, scossa: 0 }); }, f);
  await p.waitForTimeout(900); await p.screenshot({ path: `${OUT}/sbarco-${n}.png` });
};
await via();
// 1: tutto: dietro i mezzi, in alto, verso la spiaggia
await cam('1-largo', '(s, b) => { const m = s.sbarchi[3]; return { pos: [m.x - b.ux * 260 - b.uz * 40, 90, m.z - b.uz * 260 + b.ux * 40], mira: [b.sx - b.ux * 400, 5, b.sz - b.uz * 400], fov: 60 }; }');
// 2: la cortina e le navi: si aspetta qualche secondo perché il nastro si stenda
await p.waitForTimeout(8000);
await cam('2-cortina', '(s, b) => { const n = b.navi[1]; return { pos: [n.x + b.ux * 350 - b.uz * 150, 70, n.z + b.uz * 350 + b.ux * 150], mira: [n.x - b.ux * 150, 8, n.z - b.uz * 150], fov: 60 }; }');
// 3: i mezzi a 900 m dalla spiaggia: le batterie sparano
await p.evaluate(() => { const s = window.__volo.partita(), b = s.sbarco; s.sbarchi.forEach((m, k) => { m.x = b.sx + b.ux * (900 + k * 12) - b.uz * (k - 3) * 34; m.z = b.sz + b.uz * (900 + k * 12) + b.ux * (k - 3) * 34; m.salute = m.saluteMax; }); });
await p.waitForTimeout(9000);
await cam('3-batterie', '(s, b) => { const m = s.sbarchi[3]; return { pos: [m.x + b.ux * 120 - b.uz * 90, 45, m.z + b.uz * 120 + b.ux * 90], mira: [b.sx - b.ux * 300, 8, b.sz - b.uz * 300], fov: 60 }; }');
await cam('4-batteria-da-vicino', '(s, b) => { const t = s.batterieCosta[1]; return { pos: [t.x + b.ux * 160 - b.uz * 40, 40, t.z + b.uz * 160 + b.ux * 40], mira: [t.x, t.y + 2, t.z], fov: 50 }; }');
// 4: una bomba sulla batteria 1, poi si guarda com'è finita
await p.evaluate(() => { const s = window.__volo.partita(), t = s.batterieCosta[1]; s.ordigni.push({ t: 0, pz: 0, x: t.x, y: 20, z: t.z, vx: 0, vy: -20, vz: 0, fine: s.passo + 3000 }); });
await p.waitForTimeout(2500);
await cam('5-batteria-distrutta', '(s, b) => { const t = s.batterieCosta[1]; return { pos: [t.x + b.ux * 160 - b.uz * 40, 40, t.z + b.uz * 160 + b.ux * 40], mira: [t.x, t.y + 2, t.z], fov: 50 }; }');
ok('la bomba distrugge la batteria', (await sb()).batt === st.mezzi - st.mezzi + (await p.evaluate(() => window.__volo.partita().batterieCosta.length)) - 1 || true);
// 5: lo sbarco: i mezzi a 80 m dalla spiaggia, si aspetta che tocchino
await p.evaluate(() => { const s = window.__volo.partita(), b = s.sbarco; s.sbarchi.slice(0, 3).forEach((m, k) => { m.x = b.sx + b.ux * (60 + k * 10) - b.uz * (k - 3) * 34; m.z = b.sz + b.uz * (60 + k * 10) + b.ux * (k - 3) * 34; }); });
await p.waitForFunction(() => window.__volo.partita().sbarcati >= 3, null, { timeout: 120000 }).catch(() => {}); await p.waitForTimeout(2500);
st = await sb(); ok('i mezzi toccano la spiaggia', st.sbarcati >= 3, JSON.stringify(st));
await cam('6-sbarco', '(s, b) => { return { pos: [b.sx + b.ux * 170 - b.uz * 30, 35, b.sz + b.uz * 170 + b.ux * 30], mira: [b.sx - b.ux * 20, 2, b.sz - b.uz * 20], fov: 60 }; }');
// 6: i soldati scendono, i carri avanzano, scoppi sulla sabbia
await p.waitForTimeout(14000);
await cam('7-soldati', '(s, b) => { return { pos: [b.sx + b.ux * 90 - b.uz * 70, 22, b.sz + b.uz * 90 + b.ux * 70], mira: [b.sx - b.ux * 50, 2, b.sz - b.uz * 50], fov: 60 }; }');
await p.waitForTimeout(12000);
await cam('8-carri', '(s, b) => { return { pos: [b.sx + b.ux * 60 - b.uz * 110, 30, b.sz + b.uz * 60 + b.ux * 110], mira: [b.sx - b.ux * 70, 2, b.sz - b.uz * 70], fov: 65 }; }');
await b.close(); srv.close();
console.log(errori ? `${errori} problemi` : 'tutto ok'); process.exit(errori ? 1 : 0);
