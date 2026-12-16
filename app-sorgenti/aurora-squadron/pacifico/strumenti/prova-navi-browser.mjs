// Prova nel browser delle manovre delle navi (regole 43): scia a nastro, zig-zag con una bomba in arrivo, colonne d'acqua dei cannoni.
//   (prima si compila: npx vite build --config app-sorgenti/aurora-squadron/pacifico/vite.config.js)
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-navi-browser.mjs   (foto in $FOTO, di base /tmp/navi; FORMATI=pc per solo PC)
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
const [MIS = 'convoy'] = process.argv.slice(2);
const MISS = process.env.MISSIONE || 'convoy', TIPO = MISS === 'convoy' ? 3 : 2;   // trasporto nel convoglio, cacciatorpediniere nel gruppo di portaerei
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


const FORM = process.env.FORMATI === 'pc' ? [['pc-1280x720', 1280, 720, false]] : [['pc-1280x720', 1280, 720, false], ['tel-844x390', 844, 390, true]];
for (const [nome, W, H, tocco] of FORM) {
  console.log(`--- ${nome}`);
  const p = await apri(W, H, tocco, MISS);
  await p.evaluate(t => { window.__tipo = t; }, TIPO);
  // l'aereo sta fermo a `dist` metri di fianco alla nave (o dietro, `dietro`) a `alt` metri, la guarda
  const guarda = (dist, alt, dietro = 0) => p.evaluate(([dist, alt, dietro]) => {
    const s = window.__volo.partita(), n = s.navi.find(n => n.squadra === 0 && n.tipo === window.__tipo);
    s.pos[0] = n.x + (-n.fz) * dist - n.fx * dietro; s.pos[2] = n.z + n.fx * dist - n.fz * dietro; s.pos[1] = alt;
    // guarda la nave, anche in giù (rollio zero): imbardata psi poi beccheggio -th (il muso va verso −z)
    const dx = n.x - s.pos[0], dz = n.z - s.pos[2], l = Math.hypot(dx, dz), psi = Math.atan2(-dx, -dz), th = Math.atan2(alt, l);
    const cy = Math.cos(psi / 2), sy = Math.sin(psi / 2), cx = Math.cos(-th / 2), sx = Math.sin(-th / 2);
    s.dir[0] = dx / l * Math.cos(th); s.dir[1] = -Math.sin(th); s.dir[2] = dz / l * Math.cos(th);
    s.q = [cy * cx, cy * sx, sy * cx, -sy * sx]; s.qv = s.q.slice(); s.vel = 0; s.invulnerabileFino = 1e9;
  }, [dist, alt, dietro]);
  const stato = () => p.evaluate(() => { const n = window.__volo.partita().navi.find(n => n.squadra === 0 && n.tipo === window.__tipo); return [n.rot, n.dev]; });
  // 1) la scia in crociera, vista dall'alto e da dietro
  await guarda(420, 170, 0); await p.waitForTimeout(12000);
  await guarda(420, 170, 0); await p.waitForTimeout(300);
  await p.screenshot({ path: `${OUT}/${nome}-1-crociera-fianco.png` });
  await guarda(30, 170, 330); await p.waitForTimeout(300);
  await p.screenshot({ path: `${OUT}/${nome}-1-crociera-dietro.png` });
  // 2) una bomba in discesa sopra la nave: la nave si mette a zig-zag
  const bomba = () => p.evaluate(() => { const s = window.__volo.partita(), n = s.navi.find(n => n.squadra === 0 && n.tipo === window.__tipo);
    s.ordigni.push({ t: 0, x: n.x + 150, y: 700, z: n.z, vx: 0, vy: -1, vz: 0, fine: s.passo + 60 * 600 }); });
  const tieni = () => p.evaluate(() => { const s = window.__volo.partita(), n = s.navi.find(n => n.squadra === 0 && n.tipo === window.__tipo);
    for (const o of s.ordigni) { o.y = 700; o.vy = -1; o.x = n.x + 150; o.z = n.z; } });
  await bomba();
  for (const sec of [4, 12, 24, 40]) {
    const fino = Date.now() + sec * 1000 - (sec > 3 ? [4, 12, 24, 40][[4, 12, 24, 40].indexOf(sec) - 1] * 1000 : 0);
    while (Date.now() < fino) { await tieni(); await p.waitForTimeout(200); }
    await tieni(); await guarda(30, 170, 330); await p.waitForTimeout(120);
    const [rot, dev] = await stato();
    console.log(`  t+${sec}s rot ${rot.toFixed(2)} dev ${dev.toFixed(1)}`);
    await p.screenshot({ path: `${OUT}/${nome}-2-zigzag-${String(sec).padStart(2, '0')}s.png` });
  }
  await p.evaluate(() => { window.__volo.partita().ordigni.length = 0; });
  // 3) basso sul mare vicino: i cannoni di bordo cadono in acqua
  await guarda(500, 40); await p.waitForTimeout(9000);
  for (let k = 0; k < 3; k++) { await guarda(500, 40);
    // il lampo della colonna (come lo manda la simulazione) accanto alla nave, per vedere la resa anche se i cannoni non ne fanno cadere uno nel campo
    await p.evaluate(() => { const s = window.__volo.partita(), n = s.navi.find(n => n.squadra === 0 && n.tipo === window.__tipo); for (const d of [-60, 20, 90]) s.lampi.push({ tipo: 'colonnaMare', x: n.x - n.fz * (d + 40), y: 0, z: n.z + n.fx * (d + 40), g: 1.1 }); });
    await p.waitForTimeout(900); await p.screenshot({ path: `${OUT}/${nome}-3-colonne-${k}.png` }); }
  const fps = await p.evaluate(() => new Promise(r => { let n = 0; const t = performance.now(); const f = () => { n++; performance.now() - t < 1500 ? requestAnimationFrame(f) : r(n / 1.5); }; f(); }));
  console.log('  fps', Math.round(fps));
  await p.context().close();
}
console.log(errori ? errori + ' errori' : 'tutto bene');
await b.close(); srv.close();
process.exit(errori ? 1 : 0);
