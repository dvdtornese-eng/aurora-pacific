// Prova nel browser della kill cam sulle navi, replay e WATCH REPLAY (16/12): abbattimento finto di uno Zero, foto della ripresa, tempo rallentato.
//   W=844 H=390 TOCCO=1 node strumenti/prova-killcam-browser.mjs   (foto in $FOTO, di base /tmp/killcam)
// (modello: prova-finale-browser.mjs)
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
  p.on('pageerror', e => { console.error('[pageerror]', e.message, (e.stack || '').split('\n').slice(0,4).join(' / ')); errori++; });
  p.on('console', m => { if (m.type() === 'error') console.error('[console.error]', m.text().slice(0, 160)); });
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&q=bassa&modalita=dogfight`);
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



const FOTO = process.env.FOTO || '/tmp/killcam'; fs.mkdirSync(FOTO, { recursive: true });
const W = +(process.env.W || 1280), H = +(process.env.H || 720), tocco = process.env.TOCCO === '1';
console.log(`--- nave, replay, WATCH REPLAY ${W}x${H}`);
const p = await apri(W, H, tocco, 'convoy');
const stato = () => p.evaluate(() => ({ kc: document.body.classList.contains('killcam'), testo: document.getElementById('kc-testo').textContent, passo: window.__volo.partita().passo, modo: window.__volo.modo() }));
await p.evaluate(() => { const s = window.__volo.partita(); s.passo = Math.max(s.passo, 700); });
// 1) una nave affondata: la ripresa deve partire (dopo 'affondata' la simulazione ha la nave vivo=0)
await p.evaluate(() => {
  const s = window.__volo.partita();
  const n = s.navi.filter(x => x.squadra === 0 && x.vivo).sort((a, b) => (a.x - s.pos[0]) ** 2 + (a.z - s.pos[2]) ** 2 - (b.x - s.pos[0]) ** 2 - (b.z - s.pos[2]) ** 2)[0];
  window.__nave = n; s.pos[0] = n.x - 300; s.pos[2] = n.z + 200; s.pos[1] = 150;
  n.vivo = 0; n.affondataAl = s.passo; s.eventi.push('distrutto', 'affondata');
});
await p.waitForTimeout(400);
const n1 = await stato(); ok('kill cam sulla nave', n1.kc && n1.testo === 'SHIP SUNK', JSON.stringify(n1));
await p.screenshot({ path: `${FOTO}/${W}x${H}-nave.png` });
await p.waitForTimeout(3500);
await p.waitForTimeout(3000);
// 2) fine missione vera: epilogo, debriefing, SAVE REPLAY, clic vero su WATCH REPLAY
await p.evaluate(() => { const s = window.__volo.partita(); s.esito = 1; s.finitoAl = s.passo; });
await p.waitForFunction(() => !!document.getElementById('d-replay'), null, { timeout: 60000 }).catch(() => {});
if (!(await p.$('#d-replay'))) { await p.mouse.click(W / 2, H / 2); await p.waitForTimeout(1500); }
await p.screenshot({ path: `${FOTO}/${W}x${H}-debriefing.png` });
const bt = await p.$('#d-replay'); ok('il pulsante WATCH REPLAY c\'è nel debriefing', !!bt);
await (await p.$('#d-tieni')).scrollIntoViewIfNeeded(); await p.click('#d-tieni');
const salvato1 = await p.evaluate(() => document.getElementById('d-tieni-esito').textContent);
ok('SAVE REPLAY salva', /Saved/.test(salvato1), salvato1);
await p.click('#d-tieni'); ok('salvarlo due volte non lo duplica', /already/.test(await p.evaluate(() => document.getElementById('d-tieni-esito').textContent)));
await bt.scrollIntoViewIfNeeded(); await bt.click();
await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 60000 });
await p.waitForTimeout(1200);
ok('il replay parte col clic vero e mostra la barra', await p.evaluate(() => !document.getElementById('replay-barra').hidden));
// 3) un replay lungo (volo registrato finto di 4000 passi, come preferito): camera libera, trascinamento col mouse, pizzico a due dita
await p.waitForFunction(() => window.__volo.modo() !== 'volo', null, { timeout: 90000 });
await p.evaluate(([reg, v]) => { const l = JSON.parse(localStorage.getItem('aurora-pacifico:preferiti') || '[]'); l.push({ id: 'lungo', nome: 'Long test', quando: '2026-12-16', v, passi: 4000, reg: { ...JSON.parse(reg), righe: [[0, 0, 0, 4000]], passi: 4000 } }); localStorage.setItem('aurora-pacifico:preferiti', JSON.stringify(l)); }, [REG, VERSIONE_REGOLE]);
await p.evaluate(() => window.__volo.menu.apri('pilota')); await p.waitForTimeout(800);
const voci = await p.evaluate(() => document.querySelectorAll('[data-rp-guarda]').length);
ok('il libretto elenca i replay salvati', voci === 2, `${voci}`);
await p.evaluate(() => document.querySelector('[data-rp-guarda="lungo"]').click());   // WATCH dal libretto
await p.waitForFunction(() => window.__volo.modo() === 'volo' && !document.getElementById('replay-barra').hidden, null, { timeout: 60000 });
await p.waitForTimeout(1500);
const clic = sel => p.evaluate(s => document.querySelector(s).click(), sel);
await clic('[data-vel="0.5"]'); await clic('[data-cam]');
await p.screenshot({ path: `${FOTO}/${W}x${H}-libera-1.png` });
await p.mouse.move(W / 2, H / 2); await p.mouse.down(); await p.mouse.move(W / 2 + 250, H / 2 - 60, { steps: 6 }); await p.mouse.up();
const y1 = await p.evaluate(() => window.__volo.replayCam.st.yaw);
ok('trascinare gira la camera libera', Math.abs(y1 - 0.6) > 0.5, `yaw ${y1.toFixed(2)}`);
const d0 = await p.evaluate(() => window.__volo.replayCam.st.dist);
await p.evaluate(([w, h]) => {   // due dita che si allontanano = zoom avanti (la distanza cala)
  const ev = (t, id, x, y) => window.dispatchEvent(new PointerEvent(t, { pointerId: id, pointerType: 'touch', clientX: x, clientY: y, bubbles: true }));
  ev('pointerdown', 11, w / 2 - 40, h / 2); ev('pointerdown', 12, w / 2 + 40, h / 2);
  for (let i = 1; i <= 6; i++) { ev('pointermove', 11, w / 2 - 40 - i * 25, h / 2); ev('pointermove', 12, w / 2 + 40 + i * 25, h / 2); }
  ev('pointerup', 11, 0, 0); ev('pointerup', 12, 0, 0);
}, [W, H]);
const d1 = await p.evaluate(() => window.__volo.replayCam.st.dist);
ok('il pizzico a due dita avvicina la camera', d1 < d0 * 0.7, `${d0.toFixed(1)} → ${d1.toFixed(1)}`);
await p.screenshot({ path: `${FOTO}/${W}x${H}-libera-2.png` });
await clic('[data-tieni]'); ok('★ SAVE nella barra salva il replay (quello lungo non è un volo registrato: il registro è lo stesso del libretto)', /SAVED|ALREADY/.test(await p.evaluate(() => document.querySelector('[data-tieni]').textContent)));
const passo = () => p.evaluate(() => window.__volo.partita().passo);
const m0 = await passo(); await p.waitForTimeout(800); const m1 = await passo();
await clic('[data-vel="4"]'); const v0 = await passo(); await p.waitForTimeout(500); const v1 = await passo();
ok('4× va molto più veloce di ½×', (v1 - v0) / 0.5 > (m1 - m0) / 0.8 * 3, `${v1 - v0} passi in 0,5 s contro ${m1 - m0} in 0,8 s`);
await p.context().close(); await b.close(); srv.close();
console.log(errori ? `${errori} NO` : 'tutto ok');
process.exit(errori ? 1 : 0);
