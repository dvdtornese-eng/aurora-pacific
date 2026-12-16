// Prova nel browser dell'hangar (regole 35): il foglio LOADOUT (armi, nastro, pilota) dall'hangar e dal briefing, il Dogfight
// coi razzi (solo il pulsante R, mirino dei razzi), una missione d'attacco con le bombe pesanti (mirino della bomba, verde sul
// bersaglio al livello Facile, niente al Difficile), e sul PC il volo libero: carburante in riserva con l'anello verde su
// Midway, il pieno sulla pista (SERVICE). Foto nei tre formati.
//   npx vite build --config app-sorgenti/aurora-squadron/pacifico/vite.config.js      (prima si compila il gioco)
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-hangar-browser.mjs       (foto in $FOTO, di base /tmp/hangar)
// Modello: prova-attacco-browser.mjs (sito finto con l'accesso fatto). Playwright: $PLAYWRIGHT.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = req(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const MISS = process.env.MISSIONE || 'convoy';
const OUT = process.env.FOTO || '/tmp/hangar'; fs.mkdirSync(OUT, { recursive: true });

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
// (16/12) il foglio del carico si ridisegna appena aperto: sotto carico (swiftshader) il primo clic può cadere sul foglio vecchio, si riprova finché la voce è scelta
const scegli = async (p, sel) => { for (let i = 0; i < 6; i++) { await p.click(sel); await p.waitForTimeout(250); if (await p.evaluate(s => document.querySelector(s) && document.querySelector(s).getAttribute('aria-pressed') === 'true', sel)) return; } };
const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--autoplay-policy=no-user-gesture-required'] });
// clic su una voce del carico e attesa che risulti scelta: sulla macchina carica (due prove insieme) il primo clic può cadere
// mentre il foglio si ridisegna e va perso, e il carico scelto resta quello di base (causa dell'intermittenza, 16/12)
async function scegli(p, sel) {
  for (let i = 0; i < 4; i++) {
    await p.click(sel);
    try { await p.waitForFunction(q => document.querySelector(q)?.classList.contains('scelta'), sel, { timeout: 1500 }); return; } catch { await p.waitForTimeout(300); }
  }
  console.error('clic perso su', sel);
}
const attendi = ms => new Promise(r => setTimeout(r, ms));

async function apri(W, H, tocco, modalita = 'dogfight', hangar = null) {
  carrieraServita = carrieraDi('p51'); const vera = carrieraServita;
  const ctx = await b.newContext({ viewport: { width: W, height: H }, hasTouch: tocco, isMobile: tocco, deviceScaleFactor: 1 });
  await ctx.addInitScript(([v, r, h]) => {
    if (sessionStorage.getItem('pronto')) return;   // solo alla prima apertura: le scelte dell'hangar devono restare
    sessionStorage.setItem('pronto', '1');
    localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', r);
    if (h) localStorage.setItem('aurora-pacifico:hangar', h);
    localStorage.setItem('aurora-pacifico:scuola2', JSON.stringify({ fatte: [], visto: true }));   // niente invito alla scuola
  }, [vera, REG, hangar && JSON.stringify(hangar)]);
  const p = await ctx.newPage();
  p.on('pageerror', e => { console.error('[pageerror]', e.message, (e.stack || '').split('\n').slice(0, 4).join(' | ')); errori++; });
  p.on('console', m => { if (m.type() === 'error') console.error('[console.error]', m.text().slice(0, 160)); });
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&test=1&q=bassa&modalita=${modalita}`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 120000 });
  await p.waitForTimeout(1500);
  if (await p.evaluate(() => window.__volo.menu.aperto())) { await p.evaluate(() => window.__volo.menu.chiudi()); await p.waitForTimeout(500); }   // l'invito alla scuola
  return p;
}
async function inVolo(p, W, H, tocco, avvia, arg) {
  // il via può arrivare prima che gli aerei siano pronti (vai() allora non parte): si riprova per un po'
  for (let i = 0; i < 12; i++) { await p.evaluate(avvia, arg); await p.waitForTimeout(4000); if (await p.evaluate(() => window.__volo.modo() === 'volo')) break; }
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 120000 }).catch(async e => {
    console.error('modo', await p.evaluate(() => [window.__volo.modo(), window.__volo.menu.aperto(), document.getElementById('foglio').dataset.pagina, window.__volo.modalita()]));
    await p.screenshot({ path: `${OUT}/errore.png` }); throw e;
  });
  if (!tocco) { for (let i = 0; i < 3; i++) { await p.waitForTimeout(600); const v = await p.$('#clicca:not([hidden])'); if (!v) break; await p.mouse.click(W / 2, H / 2); } }
  await p.waitForTimeout(2000);
}
const aiuto = (p, l) => p.evaluate(l => { const s = document.getElementById('o-aiuto'); s.value = l; s.dispatchEvent(new Event('change')); }, l);
const visibili = p => p.evaluate(() => ['t-bomba', 't-grappolo', 't-razzi'].filter(id => !document.getElementById(id).hidden));
// mette l'aereo in (x, y, z) con la rotta −z e il muso giù di `giu` radianti (anche la direzione di marcia)
const metti = (p, x, y, z, giu = 0) => p.evaluate(([x, y, z, giu]) => {
  const s = window.__volo.partita(), c = Math.cos(-giu / 2), n = Math.sin(-giu / 2);
  s.pos[0] = x; s.pos[1] = y; s.pos[2] = z; s.q = [c, n, 0, 0]; s.qv = s.q.slice(); s.rol = 0;
  s.dir[0] = 0; s.dir[1] = -Math.sin(giu); s.dir[2] = -Math.cos(giu); s.invulnerabileFino = 1e9; s.salute = 9999; s.wR = s.wP = s.wY = 0;
}, [x, y, z, giu]);

const FORMATI = [['verticale-390x844', 390, 844, true], ['orizzontale-844x390', 844, 390, true], ['pc-1280x720', 1280, 720, false]].filter(f => !process.env.SOLO || f[0].startsWith(process.env.SOLO));
for (const [nome, W, H, tocco] of FORMATI) {
  console.log(`--- ${nome}`);
  let p = await apri(W, H, tocco);
  // 1. l'hangar a tutto schermo e il foglio LOADOUT
  await p.evaluate(() => window.__volo.menu.apriGarage ? window.__volo.menu.apriGarage({ tipo: 'menu' }) : document.querySelector('[data-garage="menu"]').click());
  await p.waitForTimeout(1500);
  ok('l\'hangar mostra la riga del carico', /CLEAN/.test(await p.textContent('#g-carico-t')), await p.textContent('#g-carico-t'));
  await p.screenshot({ path: `${OUT}/${nome}-1-hangar.png` });
  await p.click('#g-carico');
  await p.waitForTimeout(600);
  await p.screenshot({ path: `${OUT}/${nome}-2-loadout-armi.png` });
  await scegli(p, '.c-voce[data-gruppo="aria"][data-id="r8"]');
  await scegli(p, '.c-voce[data-gruppo="attacco"][data-id="heavy"]');
  await p.click('#linguette [data-scheda="nastro"]'); await p.waitForTimeout(300);
  await scegli(p, '.c-voce[data-gruppo="nastro"][data-id="tracer"]');
  await p.screenshot({ path: `${OUT}/${nome}-3-loadout-nastro.png` });
  await p.click('#linguette [data-scheda="pilota"]'); await p.waitForTimeout(300);
  await scegli(p, '.c-voce[data-gruppo="pilota"][data-id="moreno"]');
  await p.screenshot({ path: `${OUT}/${nome}-4-loadout-pilota.png` });
  await p.click('#c-fatto'); await p.waitForTimeout(500);
  ok('dopo DONE si torna all\'hangar con il carico nuovo', /8 HVAR ROCKETS · ALL TRACERS · LT. RAY MORENO/.test(await p.textContent('#g-carico-t')), await p.textContent('#g-carico-t'));
  await p.click('#g-chiudi'); await p.waitForTimeout(400);

  // 2. il Dogfight coi razzi
  await inVolo(p, W, H, tocco, () => document.getElementById('vai').click());
  const d = await p.evaluate(() => { const s = window.__volo.partita(); return { ord: s.ord && [s.ord.b, s.ord.g, s.ord.r], nastro: s.nastro, pilota: s.pilota, carb: s.carb, reg: window.__volo.registro() }; });
  ok('Dogfight: 8 razzi, nastro e pilota scelti, serbatoio pieno (regole 36)', JSON.stringify(d.ord) === '[0,0,8]' && d.nastro === 'tracer' && d.pilota === 'moreno' && d.carb > 0.99, JSON.stringify(d.ord) + ' ' + d.nastro + ' ' + d.pilota);
  ok('il registro scrive le scelte', d.reg && d.reg.carico === 'r8' && d.reg.nastro === 'tracer' && d.reg.pilota === 'moreno');
  if (tocco) ok('sul telefono solo il pulsante dei razzi', JSON.stringify(await visibili(p)) === '["t-razzi"]', JSON.stringify(await visibili(p)));
  await aiuto(p, 'facile');
  await metti(p, -2000, 420, 300, 0.55);
  await p.waitForTimeout(900);
  await p.screenshot({ path: `${OUT}/${nome}-5-dogfight-mirino-razzi.png` });
  // spara una salva: il razzo parte e il carico scende a 6
  if (tocco) await p.evaluate(() => document.getElementById('t-razzi').dispatchEvent(new PointerEvent('pointerdown', { bubbles: true, pointerType: 'touch', pointerId: 7 })));
  else await p.keyboard.press('Digit3');
  await p.waitForTimeout(400);
  if (tocco) await p.evaluate(() => document.getElementById('t-razzi').dispatchEvent(new PointerEvent('pointerup', { bubbles: true, pointerType: 'touch', pointerId: 7 })));
  ok('i razzi partono nel Dogfight', (await p.evaluate(() => window.__volo.partita().ord.r)) === 6);
  // (36) il carburante nel Dogfight: riserva, poi fermi sulla pista 0 di Midway (dentro l'arena) il pieno e i razzi rifatti
  await p.evaluate(() => { const s = window.__volo.partita(); s.carb = 0.2; s.cartucce = 0; });
  await metti(p, -1500, 700, 600, 0.05);
  await p.waitForTimeout(1200);
  ok('Dogfight in riserva: barra ambra', await p.evaluate(() => document.getElementById('carburante').classList.contains('riserva')));
  ok('(39) mitragliatrici scariche: NO AMMO in rosso', await p.evaluate(() => { const n = document.getElementById('h-ammo-n'); return n.textContent === 'NO AMMO' && n.classList.contains('secco') && !n.hidden; }));
  await p.screenshot({ path: `${OUT}/${nome}-5b-dogfight-riserva.png` });
  // (39) di spalle alla base: la freccia fuori schermo diventa verde e indica la pista
  await metti(p, -75, 700, -1900, 0.05);
  await p.waitForTimeout(1200);
  await p.screenshot({ path: `${OUT}/${nome}-5d-freccia-verde.png` });
  await p.evaluate(() => {
    const s = window.__volo.partita(), q = s.terreno.piste[0], L = Math.hypot(q.bx - q.ax, q.bz - q.az), ux = (q.bx - q.ax) / L, uz = (q.bz - q.az) / L, a = Math.atan2(-ux, -uz);
    s.pos = [q.ax + ux * 300, 2.2 + 2.44, q.az + uz * 300]; s.q = [Math.cos(a / 2), 0, Math.sin(a / 2), 0]; s.qv = s.q.slice(); s.rol = 0; s.dir = [ux, 0, uz]; s.vel = 0;
    s.carrello = 1; s.rulla = 1; s.pistaTerra = 0; s.hR = -0.06; s.riarmo = 0;
  });
  await p.waitForFunction(() => document.getElementById('carburante').classList.contains('servizio'), null, { timeout: 60000 });
  await p.screenshot({ path: `${OUT}/${nome}-5c-dogfight-pieno.png` });
  await p.waitForFunction(() => window.__volo.partita().carb === 1, null, { timeout: 120000 });
  ok('Dogfight: pieno e razzi rifatti sulla pista di Midway', (await p.evaluate(() => window.__volo.partita().ord.r)) === 8);
  ok('(39) e le mitragliatrici di nuovo cariche', await p.evaluate(() => window.__volo.partita().cartucce === 480 && document.getElementById('h-ammo-n').textContent === 'AMMO'));

  // 3. una missione d'attacco con le bombe pesanti (dal menu, come dal briefing): mirino della bomba sopra un trasporto
  const scelte = await p.evaluate(() => localStorage.getItem('aurora-pacifico:hangar'));
  await p.context().close();
  p = await apri(W, H, tocco, 'dogfight', JSON.parse(scelte));
  await inVolo(p, W, H, tocco, m => window.__volo.vaiMissione(m), MISS);
  const a = await p.evaluate(() => { const o = window.__volo.partita().ord; return [o.b, o.g, o.r]; });
  ok('missione d\'attacco: 6 bombe e 4 razzi', JSON.stringify(a) === '[6,0,4]', JSON.stringify(a));
  if (tocco) ok('pulsanti: bomba e razzi, niente grappolo', JSON.stringify(await visibili(p)) === '["t-bomba","t-razzi"]', JSON.stringify(await visibili(p)));
  // sopra la nave, a 300 m, nel punto da cui la bomba la prende (la nave avanza di 6 m/s)
  const pos = await p.evaluate(() => {
    const s = window.__volo.partita(), A = s.arena, d = n => Math.hypot(n.x - A.cx, n.z - A.cz), n = s.navi.filter(n => n.squadra === 0 && n.vivo).sort((a, b) => d(a) - d(b))[0], h = 650, t = Math.sqrt(2 * (h - 2.5) / 9.8);
    return [n.x, h, n.z + s.vel * t];   // la bomba cadrebbe dove sta la nave adesso: al Facile il punto è verde
  });
  await aiuto(p, 'facile'); await metti(p, ...pos, 0); await p.waitForTimeout(250);
  const verde = await p.evaluate(() => { const s = window.__volo.partita(); return { x: s.pos[0], z: s.pos[2] }; });
  await p.screenshot({ path: `${OUT}/${nome}-6-bomba-facile.png` });
  await aiuto(p, 'medio'); await metti(p, ...pos, 0); await p.waitForTimeout(250);
  await p.screenshot({ path: `${OUT}/${nome}-7-bomba-medio.png` });
  await aiuto(p, 'difficile'); await metti(p, ...pos, 0); await p.waitForTimeout(250);
  await p.screenshot({ path: `${OUT}/${nome}-8-bomba-difficile.png` });
  await aiuto(p, 'medio');
  console.log('  sopra la nave a', JSON.stringify(verde));

  // 4. sul PC: il volo libero, carburante e pieno
  if (!tocco) {
    await p.context().close();
    p = await apri(W, H, tocco, 'esplora', JSON.parse(scelte));
    await inVolo(p, W, H, tocco, () => document.getElementById('vai').click());
    const e = await p.evaluate(() => { const s = window.__volo.partita(); return { ord: [s.ord.b, s.ord.g, s.ord.r], carb: s.carb, mod: s.modalita }; });
    ok('OPEN BATTLE: bombe pesanti e serbatoio pieno', JSON.stringify(e.ord) === '[6,0,4]' && e.carb > 0.99, JSON.stringify(e));
    await p.evaluate(() => { window.__volo.partita().carb = 0.2; });
    await metti(p, 2200, 900, 2600, 0.05);
    await p.waitForTimeout(1200);
    ok('in riserva la barra è ambra', await p.evaluate(() => document.getElementById('carburante').classList.contains('riserva')));
    await p.screenshot({ path: `${OUT}/${nome}-9-riserva.png` });
    // fermi sulla pista 0 di Midway: il pieno
    await p.evaluate(() => {
      const s = window.__volo.partita(), q = s.terreno.piste[0], L = Math.hypot(q.bx - q.ax, q.bz - q.az), ux = (q.bx - q.ax) / L, uz = (q.bz - q.az) / L, a = Math.atan2(-ux, -uz);
      s.pos = [q.ax + ux * 300, 2.2 + 2.44, q.az + uz * 300]; s.q = [Math.cos(a / 2), 0, Math.sin(a / 2), 0]; s.qv = s.q.slice(); s.rol = 0; s.dir = [ux, 0, uz]; s.vel = 0;
      s.carrello = 1; s.rulla = 1; s.pistaTerra = 0; s.hR = -0.06; s.riarmo = 0;
    });
    await p.waitForFunction(() => document.getElementById('carburante').classList.contains('servizio'), null, { timeout: 60000 });
    await p.screenshot({ path: `${OUT}/${nome}-10-pieno-in-corso.png` });
    await p.waitForFunction(() => window.__volo.partita().carb === 1, null, { timeout: 120000 });
    ok('fermi sulla pista: pieno fatto', true);
    await p.waitForTimeout(600);
    await p.screenshot({ path: `${OUT}/${nome}-11-pieno-fatto.png` });
  }
  await p.context().close();
}
await b.close(); srv.close();
console.log(errori ? `${errori} NO` : 'tutto ok');
process.exit(errori ? 1 : 0);
