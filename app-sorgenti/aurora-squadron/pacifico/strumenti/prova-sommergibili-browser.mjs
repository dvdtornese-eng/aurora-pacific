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
const MISS = process.env.MISSIONE || 'northpatrol';   // trasporto nel convoglio, cacciatorpediniere nel gruppo di portaerei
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
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&test=1&q=bassa&modalita=dogfight&debug`);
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
const sub = f => p.evaluate(f);
const info = () => p.evaluate(() => window.__volo.partita().sommergibili.map(m => ({ x: Math.round(m.x), z: Math.round(m.z), prof: +m.prof.toFixed(2), vivo: m.vivo, salute: Math.round(m.salute) })));
// l'aereo guarda dove guarda: ci si mette dietro il sommergibile, lungo la direzione dell'aereo, e a lato di 40 m
const guarda = (k, dist, alt) => p.evaluate(([k, dist, alt]) => {
  const s = window.__volo.partita(), m = s.sommergibili[k];
  const l = Math.hypot(s.dir[0], s.dir[2]) || 1, fx = s.dir[0] / l, fz = s.dir[2] / l;
  s.pos[0] = m.x - fx * dist - fz * 40; s.pos[2] = m.z - fz * dist + fx * 40; s.pos[1] = alt; s.vel = 0; s.invulnerabileFino = 1e9;
}, [k, dist, alt]);
// la foto: una cinepresa libera (scena.cinepresa) vicina al sommergibile k, guardandolo da lato e un po' dall'alto
const foto = async (n, k = 0, dist = 150, alt = 45) => {
  await p.evaluate(([k, dist, alt]) => {
    const s = window.__volo.partita(), m = s.sommergibili[k];
    window.__scena.cinepresa({ pos: [m.x + m.fz * dist, alt, m.z - m.fx * dist], mira: [m.x, -2, m.z], su: [0, 1, 0], fov: 50, scossa: 0 });
  }, [k, dist, alt]);
  await p.waitForTimeout(700); await p.screenshot({ path: `${OUT}/somm-${n}.png` });
};
let st = await info();
ok('ci sono 2 sommergibili', st.length === 2, JSON.stringify(st));
// 1: in superficie (il giocatore a 1000 m di quota non li fa immergere)
await guarda(0, 130, 1000); await p.waitForTimeout(700); st = await info(); ok('in superficie a 1000 m', st[0].prof === 0);
await guarda(0, 260, 900); await foto('1-superficie', 0, 150, 40);
// 2: si abbassa: deve immergersi
await guarda(0, 400, 120);
await p.waitForFunction(() => window.__volo.partita().sommergibili[0].prof > 0.3, null, { timeout: 120000 });
await guarda(0, 240, 70); await foto('2-immersione', 0, 130, 40);
await p.waitForFunction(() => window.__volo.partita().sommergibili[0].prof >= 1, null, { timeout: 120000 });
await guarda(0, 200, 45); await foto('3-periscopio', 0, 70, 12); st = await info(); ok('immerso', st[0].prof >= 1, JSON.stringify(st[0]));
// 3: una bomba sul sommergibile immerso (vale poco), poi sul secondo in superficie finché affonda
const bomba = k => p.evaluate(k => { const s = window.__volo.partita(), m = s.sommergibili[k]; s.ordigni.push({ t: 0, pz: 0, x: m.x, y: 4, z: m.z, vx: 0, vy: -6, vz: 0, fine: s.passo + 2400 }); }, k);
const s0 = (await info())[0].salute; await bomba(0); await p.waitForTimeout(2500); const s1 = (await info())[0].salute;
ok('bomba da sott\'acqua: danno ridotto ma c\'è', s1 < s0 && s1 > 0, `${s0} -> ${s1}`);
await guarda(0, 260, 80); await foto('4-colonna-sotto', 0, 150, 50);
// i razzi sul primo (ancora immerso): ogni razzo vale meno di una bomba
const razzo = k => p.evaluate(k => { const s = window.__volo.partita(), m = s.sommergibili[k]; s.ordigni.push({ t: 3, pz: 0, x: m.x, y: 3, z: m.z, vx: 0, vy: -8, vz: 0, fine: s.passo + 2400 }); }, k);
const r0 = (await info())[0].salute; await razzo(0); await p.waitForTimeout(2500); const r1 = (await info())[0].salute;
ok('un razzo sul sommergibile immerso lo danneggia', r1 < r0, `${r0} -> ${r1}`);

// il secondo, in superficie: guardato da 1000 m di quota non si immerge
await guarda(1, 150, 1000); await p.waitForTimeout(400);
let n = 0; while (n++ < 6 && (await info())[1].vivo) { await bomba(1); await p.waitForTimeout(400); }
await guarda(1, 260, 90); await p.waitForTimeout(150); await foto('5-affonda-0s', 1, 160, 50);
st = await info(); ok('il secondo affonda con le bombe', !st[1].vivo, `${n} bombe`);
await p.waitForTimeout(2500); await guarda(1, 260, 90); await foto('6-affonda-4s', 1, 160, 50);
await p.waitForTimeout(9000); await guarda(1, 300, 110); await foto('7-olio', 1, 260, 120);
const ev = await p.evaluate(() => window.__volo.partita().naviAffondate); ok('contato tra le navi affondate', ev >= 1, String(ev));
await b.close(); srv.close();
console.log(errori ? `${errori} problemi` : 'tutto ok'); process.exit(errori ? 1 : 0);
