// Prova nel browser della difesa della flotta (regole 41): aerosiluranti e bombardieri sulla portaerei amica, foto nei formati.
//   npx vite build --config app-sorgenti/aurora-squadron/pacifico/vite.config.js      (prima si compila il gioco)
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-flotta-browser.mjs      (foto in $FOTO, di base /tmp/flotta)
// Modello: prova-atterraggio-browser.mjs (sito finto con l'accesso fatto). Il pulsante, il tasto T e la radio passano dal
// percorso vero (clic e tastiera); foto in $FOTO (di base /tmp/attacco). Playwright: $PLAYWRIGHT.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = req(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const MISS = process.env.MISSIONE || 'op3m4';
const OUT = process.env.FOTO || '/tmp/flotta'; fs.mkdirSync(OUT, { recursive: true });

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
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&test=1&q=bassa&modalita=dogfight`);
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

const FORMATI = process.env.SOLO ? [[...JSON.parse(process.env.SOLO)]] : [['pc-1280x720', 1280, 720, false], ['orizzontale-844x390', 844, 390, true]];
for (const [nome, W, H, tocco] of FORMATI) {
  console.log(`--- ${nome}`);
  const p = await apri(W, H, tocco, MISS);
  // l'aereo vicino alla portaerei, di fianco, a 120 m di quota, in volo livellato: si guarda la scena (invulnerabile)
  const metti = () => p.evaluate(() => {
    const s = window.__volo.partita(), P = window.__nave;
    return null;
  });
  const trova = () => p.evaluate(() => {
    const s = window.__volo.partita();
    // la portaerei: la posizione sta nel modulo mondo; qui la si legge dalla pista del ponte
    const pn = s.terreno.piste.find(q => q.ponte), cx = (pn.ax + pn.bx) / 2, cz = (pn.az + pn.bz) / 2;
    s.pos[0] = cx + 450; s.pos[2] = cz + 80; s.pos[1] = 130; s.dir[0] = -1; s.dir[1] = 0; s.dir[2] = 0;
    s.q = [Math.SQRT1_2, 0, Math.SQRT1_2, 0]; s.qv = s.q.slice(); s.rol = 0; s.invulnerabileFino = 1e9;
    return { nave: s.nave && s.nave.salute, siluri: s.siluri && s.siluri.length };
  });
  console.log('  partenza', JSON.stringify(await trova()));
  let visto = false;
  for (let i = 0; i < 700 && !visto; i++) {   // (16/12) gli aerosiluranti arrivano verso i 100 s di gioco: sul computer lento 220 giri (110 s) non bastavano
    await p.waitForTimeout(500);
    // tiene l'aereo accanto alla nave (si sposta e gira): riposizione ogni mezzo secondo
    const r = await p.evaluate(() => { const s = window.__volo.partita(); return { siluri: s.siluri.length, stormo: s.stormo.filter(a => a.siluro && a.vivo).length, nave: s.nave.salute, t: Math.round(s.passo / 60) }; });
    if (i % 20 === 0) console.log('  ', JSON.stringify(r));
    if (r.siluri > 0) visto = true;
    else { const pn = await p.evaluate(() => { const s = window.__volo.partita(), q = s.terreno.piste.find(q => q.ponte); const cx = (q.ax + q.bx) / 2, cz = (q.az + q.bz) / 2; s.pos[0] = cx + 450; s.pos[2] = cz + 80; s.pos[1] = 130; s.invulnerabileFino = 1e9; return 1; }); }
  }
  ok('i siluri entrano in acqua', visto);
  // l'aereo 60 m sopra e 140 m dietro al primo siluro, nella sua direzione (tenuto lì ogni 30 ms dalla pagina): si vede il
  // corpo e la scia. Finito il giro si lascia libero
  await p.evaluate(() => {
    const orienta = (s, dx, dz) => { const th = Math.atan2(-dx, -dz); s.q = [Math.cos(th / 2), 0, Math.sin(th / 2), 0]; s.qv = s.q.slice(); s.rol = 0; s.dir[0] = dx; s.dir[1] = -0.15; s.dir[2] = dz; };
    window.__orienta = orienta;
    window.__tieni = setInterval(() => {
      const s = window.__volo.partita(), q = s.siluri[0]; if (!q) return;
      const l = Math.hypot(q.vx, q.vz); s.pos[0] = q.x - q.vx / l * 150; s.pos[2] = q.z - q.vz / l * 150; s.pos[1] = 55; s.vel = 22; orienta(s, q.vx / l, q.vz / l); s.invulnerabileFino = 1e9;
    }, 30);
  });
  await p.waitForTimeout(2500);
  await p.screenshot({ path: `${OUT}/${nome}-siluro-1.png` });
  await p.waitForTimeout(6000);
  await p.screenshot({ path: `${OUT}/${nome}-siluro-2.png` });
  await p.evaluate(() => clearInterval(window.__tieni));
  const prima = await p.evaluate(() => window.__volo.partita().nave.salute);
  await p.waitForFunction(p0 => window.__volo.partita().nave.salute < p0 || window.__volo.partita().siluri.length === 0, prima, { timeout: 120000 });
  await p.waitForTimeout(400);
  await p.screenshot({ path: `${OUT}/${nome}-colpo.png` });
  // il fumo della nave: l'aereo 250 m di fianco, a 90 m di quota, che la guarda (tenuto lì dalla pagina)
  await p.evaluate(() => {
    window.__volo.partita().nave.salute = Math.min(window.__volo.partita().nave.salute, 30);
    window.__tieni2 = setInterval(() => {
      const s = window.__volo.partita(), q = s.terreno.piste.find(q => q.ponte), cx = (q.ax + q.bx) / 2, cz = (q.az + q.bz) / 2;
      s.pos[0] = cx + 330; s.pos[2] = cz + 30; s.pos[1] = 70; s.vel = 22; window.__orienta(s, -1, 0); s.invulnerabileFino = 1e9;
    }, 30);
  });
  await p.waitForTimeout(6000);
  await p.screenshot({ path: `${OUT}/${nome}-fumo.png` });
  await p.evaluate(() => clearInterval(window.__tieni2));
  const fine = await p.evaluate(() => window.__volo.partita().nave.salute);
  console.log('  scafo', prima, '→', fine, ' radio:', (await radio(p)).slice(-2).join(' | '));
  await p.context().close();
}
await b.close(); srv.close();
console.log(errori ? `${errori} NO` : 'tutto ok');
process.exit(errori ? 1 : 0);
