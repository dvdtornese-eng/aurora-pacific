// Prova nel browser della FRECCIA DI BORDO con tipo e distanza (18/12, rientra IN): il triangolo fuori schermo dice che cosa indica (ZERO, BOMBER,
// GROUND, TRUCK, FLAK, BASE) davanti alla distanza (stessa riga), e né le scritte né il triangolo escono dallo schermo o finiscono sotto i tre tondi, i contatori o la radio.
//   npx vite build --config app-sorgenti/aurora-squadron/pacifico/vite.config.js      (prima si compila il gioco)
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-freccia-browser.mjs      (foto in $FOTO, di base /tmp/freccia)
// SOLO=iphone,telefono,ipad,ipad-di-lato,pc · LINGUA=de (prova anche la traduzione del tipo, ?lingua=xx) · Playwright: $PLAYWRIGHT.
// Modello: prova-sopravvivenza-browser.mjs (sito finto con l'accesso fatto). Il tipo si legge da window.__volo.frecciaUltima() (hud.js).
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = req(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const OUT = process.env.FOTO || '/tmp/freccia'; fs.mkdirSync(OUT, { recursive: true });
const LINGUA = process.env.LINGUA || '';

const mem = new Map();
globalThis.localStorage = { getItem: k => (mem.has(k) ? mem.get(k) : null), setItem: (k, v) => { mem.set(k, String(v)); }, removeItem: k => { mem.delete(k); } };
const C = await import(path.join(PAC, 'src/carriera.js'));
const { VERSIONE_REGOLE } = await import(path.join(PAC, 'src/registro.js'));
C.cambiaProfilo('Prova', 'TORNY');
const carriera = (() => { const c = C.leggi(); c.aereo = 'p51'; c.punti = 9000; c.agg = Date.now(); C.sostituisci(c, true); return mem.get('aurora-pacifico:carriera'); })();
const REG = JSON.stringify({ v: VERSIONE_REGOLE, seme: 1, modalita: 'dogfight', righe: [[0, 0, 0, 10]], aereo: 'p51' });
// le scritte tradotte che ci aspettiamo con ?lingua=de (le chiavi stanno nei dizionari, src/lingua/de-hud.js)
const DE = { ZERO: 'ZERO', BOMBER: 'BOMBER', GROUND: 'BODEN', TRUCK: 'LKW', FLAK: 'FLAK', BASE: 'BASIS' };

const mime = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.webp': 'image/webp', '.png': 'image/png', '.glb': 'model/gltf-binary', '.woff2': 'font/woff2', '.wasm': 'application/wasm', '.mp3': 'audio/mpeg', '.ogg': 'audio/ogg' };
const srv = http.createServer((q, r) => {
  const u = new URL(q.url, 'http://x'); let p = u.pathname;
  const json = o => { r.setHeader('content-type', 'application/json'); r.end(JSON.stringify(o)); };
  if (p === '/api/sessione.php') return json({ autenticato: true, csrf: 'tok', utente: 'davide' });
  if (p === '/api/gestione.php') {
    const az = u.searchParams.get('azione');
    if (az === 'giochi.salvataggio') return json({ dati: JSON.parse(carriera), giro: 3, aggiornato: '2026-12-16' });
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

// legge l'ultima freccia e la confronta con lo schermo e con gli elementi dell'HUD (tutto in px dello schermo, il canvas è a tutto schermo)
const leggi = p => p.evaluate(() => {
  const f = window.__volo.frecciaUltima(); if (!f) return null;
  const rett = sel => [...document.querySelectorAll(sel)].filter(e => !e.hidden).map(e => { const r = e.getBoundingClientRect(); return r.width && r.height ? { n: e.id || e.className, x0: r.left, y0: r.top, x1: r.right, y1: r.bottom } : null; }).filter(Boolean);
  return { f, w: innerWidth, h: innerHeight, ostacoli: [...rett('.angolo.dx .tondo'), ...rett('.angolo.sx .riga'), ...rett('#radio:not([hidden])')] };
});
const giudica = (nome, L, atteso) => {
  if (!L) return `${nome}: nessuna freccia`;
  const { f, w, h } = L, male = [];
  const scatole = [...f.caselle, f.tri];   // le scritte e il triangolo (i vertici girati, col contorno)
  for (const c of scatole) if (c.x0 < -0.5 || c.y0 < -0.5 || c.x1 > w + 0.5 || c.y1 > h + 0.5) male.push(`fuori dallo schermo [${[c.x0, c.y0, c.x1, c.y1].map(Math.round)}] su ${w}x${h}`);
  for (const c of f.caselle) for (const o of L.ostacoli) if (c.x0 < o.x1 - 1 && o.x0 < c.x1 - 1 && c.y0 < o.y1 - 1 && o.y0 < c.y1 - 1) male.push(`la scritta «${f.testo}/${f.nome}» [${[c.x0, c.y0, c.x1, c.y1].map(Math.round)}] copre ${o.n} [${[o.x0, o.y0, o.x1, o.y1].map(Math.round)}] (freccia ${Math.round(f.x)},${Math.round(f.y)})`);
  if (atteso && f.tipo !== atteso) male.push(`tipo ${f.tipo}, atteso ${atteso}`);
  if (atteso && !f.nome) male.push('nessuna scritta del tipo');
  return male.length ? `${nome}: ${male.join('; ')}` : '';
};

async function apri(nome, W, H, tocco, modalita = 'dogfight') {
  const ctx = await b.newContext({ viewport: { width: W, height: H }, hasTouch: tocco, isMobile: tocco, deviceScaleFactor: 1 });
  await ctx.addInitScript(([v, r]) => { localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', r); }, [carriera, REG]);
  const p = await ctx.newPage();
  p.on('pageerror', e => { console.error('[pageerror]', e.stack); errori++; });
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&q=bassa&modalita=${modalita}${LINGUA ? '&lingua=' + LINGUA : ''}`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 120000 });
  await p.waitForTimeout(1500);
  if (await p.waitForSelector('#scuola-dopo', { state: 'visible', timeout: 40000 }).catch(() => null)) { await p.click('#scuola-dopo'); await p.waitForTimeout(500); }
  return { ctx, p };
}
async function inVolo(p, W, H, tocco, avvio) {
  await p.evaluate(avvio);
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 120000 });
  if (!tocco) { for (let i = 0; i < 3; i++) { await p.waitForTimeout(600); if (!(await p.$('#clicca:not([hidden])'))) break; await p.mouse.click(W / 2, H / 2); } }
  await p.waitForFunction(() => !document.body.classList.contains('ap-carica') && !document.body.classList.contains('apertura'), null, { timeout: 90000 }).catch(() => {});
  await p.waitForTimeout(3000);
  await p.evaluate(() => { const s = window.__volo.partita(); s.invulnerabileFino = 1e9; });
}
// tiene fermo il primo nemico a `dist` metri dall'aereo, in direzione `ang` (rispetto al nord del mondo), alla stessa quota
const pianta = (p, ang, dist) => p.evaluate(([a, d]) => {
  const s = window.__volo.partita(); clearInterval(window.__pianta);
  s.zeri.forEach((z, i) => { if (i) z.vivo = 0; });
  window.__pianta = setInterval(() => { const z = s.zeri[0]; if (!z) return; z.vivo = 1; z.x = s.pos[0] + Math.cos(a) * d; z.y = s.pos[1]; z.z = s.pos[2] + Math.sin(a) * d; s.invulnerabileFino = 1e9; }, 30);
}, [ang, dist]);

const FORMATI = [['iphone', 390, 844, true], ['telefono', 844, 390, true], ['ipad', 820, 1180, true], ['ipad-di-lato', 1180, 820, true], ['pc', 1280, 720, false]]
  .filter(f => !process.env.SOLO || process.env.SOLO.split(',').includes(f[0]));
for (const [nome, W, H, tocco] of FORMATI) {
  console.log(`--- ${nome} ${W}x${H}`);
  const { ctx, p } = await apri(nome, W, H, tocco);
  // 1) Dogfight: uno Zero fermo in otto direzioni; ogni freccia deve dire ZERO e stare dentro lo schermo, lontano dai tondi, dai contatori e dalla radio
  await inVolo(p, W, H, tocco, () => document.getElementById('vai').click());
  let viste = 0; const guai = [];
  for (let i = 0; i < 8; i++) {
    await pianta(p, i * Math.PI / 4, 1400);
    await p.waitForTimeout(450);
    const L = await leggi(p);
    if (process.env.DEBUG && L) console.log('  ', i * 45, JSON.stringify({ x: Math.round(L.f.x), y: Math.round(L.f.y), ang: +L.f.ang.toFixed(2), nome: L.f.nome, c: L.f.caselle.map(c => [c.x0, c.y0, c.x1, c.y1].map(Math.round)) }));
    if (L) { viste++; const g = giudica(`ZERO a ${i * 45}°`, L, 'ZERO'); if (g) guai.push(g); if (LINGUA === 'de' && L.f.nome !== DE.ZERO) guai.push(`ZERO tradotto «${L.f.nome}»`); }
    if (i === 2 || i === 5) await p.screenshot({ path: `${OUT}/${nome}-zero-${i * 45}.png` });
  }
  ok(`${nome}: con uno Zero fuori vista la freccia c'è (${viste} di 8 direzioni) e dice ZERO`, viste >= 3 && guai.length === 0, guai.slice(0, 3).join(' | '));
  await p.evaluate(() => clearInterval(window.__pianta));
  await ctx.close();

  // 2) Volo libero (esplora) senza Zero: la freccia va al bersaglio a terra e dice che cos'è (GROUND, TRUCK o FLAK); poi, senza cartucce, alla pista nostra (BASE, verde).
  //    Solo nel volo libero: nel Dogfight e nelle missioni (s.arena) la freccia cerca soltanto i nemici in volo
  const m = await apri(nome, W, H, tocco, 'esplora');
  await inVolo(m.p, W, H, tocco, () => document.getElementById('vai').click());
  await m.p.evaluate(() => { const s = window.__volo.partita(); window.__senza = setInterval(() => { s.zeri.length = 0; s.stormo.length = 0; s.invulnerabileFino = 1e9; }, 50); });
  await m.p.waitForTimeout(400);
  const tipi = new Set(); const guai2 = [];
  for (let i = 0; i < 6; i++) {
    await m.p.evaluate(a => { const s = window.__volo.partita(); s.pos[0] += Math.cos(a) * 3500; s.pos[2] += Math.sin(a) * 3500; }, i * 1.05);
    await m.p.waitForTimeout(500);
    const L = await leggi(m.p);
    if (L && L.f.tipo) { tipi.add(L.f.tipo); const g = giudica(`a terra (${L.f.tipo})`, L, L.f.tipo); if (g) guai2.push(g); }
  }
  if (process.env.DEBUG) console.log('  stato', JSON.stringify(await m.p.evaluate(() => { const s = window.__volo.partita(); return { modo: window.__volo.modo(), zeri: s.zeri.length, stormo: s.stormo.length, aTerra: s.aTerra.length, mezzi: s.mezzi.length, cont: s.contraerea.length, arena: !!s.arena, mis: !!s.mis, carb: s.carb, pos: s.pos.map(Math.round), freccia: window.__volo.frecciaUltima() && window.__volo.frecciaUltima().tipo }; })));
  console.log('  tipi visti nel volo libero:', [...tipi].join(' '));
  ok(`${nome}: nel volo libero, senza Zero, la freccia indica un bersaglio a terra col suo tipo (GROUND, TRUCK o FLAK), dentro lo schermo`, [...tipi].some(t => ['GROUND', 'TRUCK', 'FLAK'].includes(t)) && guai2.length === 0, guai2.slice(0, 3).join(' | ') || `visti: ${[...tipi].join(' ')}`);
  await m.p.screenshot({ path: `${OUT}/${nome}-terra.png` });
  await m.p.evaluate(() => { const s = window.__volo.partita(); s.cartucce = 0; s.pos[0] += 9000; });
  await m.p.waitForTimeout(700);
  const LB = await leggi(m.p);
  const gB = giudica('pista', LB, 'BASE');
  ok(`${nome}: senza cartucce la freccia indica la pista nostra e dice BASE, in verde`, !gB && !!LB && LB.f.tipo === 'BASE', gB || (LB ? '' : 'nessuna freccia (pista a vista?)'));
  if (LINGUA === 'de' && LB) ok(`${nome}: con ?lingua=de il tipo è tradotto (BASIS)`, LB.f.nome === DE.BASE, LB.f.nome);
  await m.p.screenshot({ path: `${OUT}/${nome}-base.png` });
  await m.p.evaluate(() => { clearInterval(window.__senza); });
  await m.ctx.close();

  // 3) BOMBERS INBOUND senza Zero: la freccia va ai bombardieri nemici e dice BOMBER (una prova per telefono in piedi e per il computer)
  if (nome === 'iphone' || nome === 'pc') {
    const q = await apri(nome, W, H, tocco);
    await inVolo(q.p, W, H, tocco, () => window.__volo.vaiMissione('bombers'));
    await q.p.evaluate(() => { const s = window.__volo.partita(); window.__senza = setInterval(() => { s.zeri.length = 0; s.invulnerabileFino = 1e9; }, 50); });
    // l'incursione entra dopo 15 secondi di gioco (eventi di 'bombers'): si aspetta che i bombardieri siano in scena
    await q.p.waitForFunction(() => window.__volo.partita().stormo.filter(a => a.vivo).length >= 4, null, { timeout: 90000 }).catch(() => {});
    let LQ = null, gQ = '';
    for (let i = 0; i < 8 && !(LQ && LQ.f.tipo === 'BOMBER'); i++) {
      await q.p.evaluate(a => { const s = window.__volo.partita(); s.pos[0] += Math.cos(a) * 2500; s.pos[2] += Math.sin(a) * 2500; }, i * 0.9);
      await q.p.waitForTimeout(500);
      LQ = await leggi(q.p);
    }
    if (process.env.DEBUG) console.log('  stato bombers', JSON.stringify(await q.p.evaluate(() => { const s = window.__volo.partita(); return { zeri: s.zeri.length, stormo: s.stormo.length, vivi: s.stormo.filter(a => a.vivo).length, sq: [...new Set(s.stormo.map(a => a.squadra))], arena: !!s.arena, t: s.passo, freccia: window.__volo.frecciaUltima() && window.__volo.frecciaUltima().tipo }; })));
    gQ = giudica('bombardieri', LQ, 'BOMBER');
    ok(`${nome}: BOMBERS INBOUND senza Zero: la freccia dice BOMBER, dentro lo schermo`, !gQ, gQ || '');
    await q.p.screenshot({ path: `${OUT}/${nome}-bomber.png` });
    await q.ctx.close();
  }
}
await b.close(); srv.close();
console.log(errori ? `\n${errori} controlli falliti` : '\ntutto bene');
process.exit(errori ? 1 : 0);
