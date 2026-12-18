// Prova nel browser dell'hangar (regole 35, 134): il foglio LOADOUT (nastro, pilota; le armi solo per missioni d'attacco e volo libero), il Dogfight
// SENZA razzi né bombe (nessun pulsante, nessun tasto di carico), una missione d'attacco con le bombe pesanti (mirino della bomba, verde sul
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
const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--autoplay-policy=no-user-gesture-required'] });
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
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&q=bassa&modalita=${modalita}`);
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
  // 1. l'hangar a tutto schermo del Dogfight e il foglio LOADOUT. (regole 134, Davide: «nel dogfight non ci sono razzi, non ci sono bombe, non c'è niente»)
  //    niente riga del carico, niente tasti, niente linguetta delle armi: restano nastro, pilota e livrea
  const garage = (da) => p.evaluate(da => window.__volo.menu.apriGarage(da), da);
  const stato = () => p.evaluate(() => ({
    riga: document.getElementById('g-carico-t').textContent, chip: [...document.querySelectorAll('#g-carichi .g-chip')].filter(e => e.offsetParent !== null).map(e => e.textContent),
    armi: !!document.querySelector('#linguette [data-scheda="armi"]'), voci: [...document.querySelectorAll('#carico-foglio .c-voce')].filter(e => ['aria', 'libero', 'attacco'].includes(e.dataset.gruppo)).length,
  }));
  await garage({ tipo: 'menu' });
  await p.waitForTimeout(1500);
  let st = await stato();
  ok('Dogfight, hangar: nessun carico nella riga e nessun tasto di carico (solo nastro e pilota)', !/CLEAN|ROCKETS|BOMBS|BOTH/.test(st.riga) && /STANDARD BELT · YOUR PILOT/.test(st.riga) && st.chip.length === 0, JSON.stringify(st));
  await p.screenshot({ path: `${OUT}/${nome}-1-hangar.png` });
  await p.click('#g-carico');
  await p.waitForTimeout(600);
  st = await stato();
  ok('Dogfight, foglio LOADOUT: niente linguetta delle armi e nessun carico da scegliere', !st.armi && st.voci === 0, JSON.stringify(st));
  await p.screenshot({ path: `${OUT}/${nome}-2-loadout-senza-armi.png` });
  await p.click('.c-voce[data-gruppo="nastro"][data-id="tracer"]');
  await p.screenshot({ path: `${OUT}/${nome}-3-loadout-nastro.png` });
  await p.click('#linguette [data-scheda="pilota"]'); await p.waitForTimeout(300);
  await p.click('.c-voce[data-gruppo="pilota"][data-id="moreno"]');
  await p.screenshot({ path: `${OUT}/${nome}-4-loadout-pilota.png` });
  await p.click('#c-fatto'); await p.waitForTimeout(500);
  ok('dopo DONE si torna all\'hangar con nastro e pilota nuovi, ancora senza carico', /^ALL TRACERS · LT. RAY MORENO$/.test((await p.textContent('#g-carico-t')).trim()), await p.textContent('#g-carico-t'));
  await p.click('#g-chiudi'); await p.waitForTimeout(400);
  // 1b. dal briefing di una missione d'attacco l'hangar ha i tasti e la linguetta delle armi (carico = l'eccezione); da una missione d'aria no
  await garage({ tipo: 'briefing', id: MISS });
  await p.waitForTimeout(1200);
  st = await stato();
  ok('missione d\'attacco, hangar: i quattro tasti del carico (CLEAN, ROCKETS, BOMBS, BOTH)', JSON.stringify(st.chip) === '["CLEAN","ROCKETS","BOMBS","BOTH"]', JSON.stringify(st));
  await p.screenshot({ path: `${OUT}/${nome}-1b-hangar-attacco.png` });
  await p.click('#g-carico');
  await p.waitForTimeout(600);
  st = await stato();
  ok('missione d\'attacco, foglio LOADOUT: la linguetta delle armi c\'è, con OPEN BATTLE e STRIKE MISSIONS (nessun gruppo del Dogfight)', st.armi && st.voci === 12 && (await p.$$('.c-voce[data-gruppo="aria"]')).length === 0, JSON.stringify(st));
  await p.screenshot({ path: `${OUT}/${nome}-2b-loadout-armi.png` });
  await p.click('.c-voce[data-gruppo="attacco"][data-id="heavy"]');
  await p.click('.c-voce[data-gruppo="libero"][data-id="heavy"]');   // (18/12) OPEN BATTLE ha la sua scelta, separata dalle missioni d'attacco
  await p.click('#c-fatto'); await p.waitForTimeout(500);
  ok('dopo DONE: la riga dice HEAVY BOMBS', /HEAVY BOMBS · ALL TRACERS · LT. RAY MORENO/.test(await p.textContent('#g-carico-t')), await p.textContent('#g-carico-t'));
  await p.click('#g-chiudi'); await p.waitForTimeout(400);
  await garage({ tipo: 'briefing', id: 'scramble' });
  await p.waitForTimeout(1200);
  st = await stato();
  ok('missione d\'aria (scramble), hangar: nessun carico e nessun tasto', !/HEAVY|CLEAN|ROCKETS|BOMBS/.test(st.riga) && st.chip.length === 0, JSON.stringify(st));
  await p.click('#g-carico'); await p.waitForTimeout(600);
  st = await stato();
  ok('missione d\'aria (scramble), foglio LOADOUT: niente linguetta delle armi', !st.armi && st.voci === 0, JSON.stringify(st));
  await p.click('#c-fatto'); await p.waitForTimeout(400);
  await p.click('#g-chiudi'); await p.waitForTimeout(400);

  // 2. il Dogfight: nessun razzo, nessuna bomba, nessun pulsante
  await inVolo(p, W, H, tocco, () => document.getElementById('vai').click());
  const d = await p.evaluate(() => { const s = window.__volo.partita(); return { ord: s.ord, carico: s.carico, nastro: s.nastro, pilota: s.pilota, carb: s.carb, reg: window.__volo.registro() }; });
  ok('Dogfight: nessun carico, nastro e pilota scelti, senza carburante (regole 127 e 134)', d.ord === null && d.carico === '' && d.nastro === 'tracer' && d.pilota === 'moreno' && d.carb === -1, JSON.stringify(d.ord) + ' ' + d.nastro + ' ' + d.pilota);
  ok('il registro scrive nastro e pilota, nessun carico', d.reg && d.reg.carico === undefined && d.reg.nastro === 'tracer' && d.reg.pilota === 'moreno');
  ok('Dogfight: nessun pulsante di bombe, grappoli o razzi e nessun blocco LOAD', JSON.stringify(await visibili(p)) === '[]' && (await p.evaluate(() => document.getElementById('carico').hidden)), JSON.stringify(await visibili(p)));
  await aiuto(p, 'facile');
  await metti(p, -2000, 420, 300, 0.55);
  await p.waitForTimeout(900);
  await p.screenshot({ path: `${OUT}/${nome}-5-dogfight-pulito.png` });
  // il tasto 3 e il pulsante dei razzi non fanno niente: nessun ordigno
  if (tocco) await p.evaluate(() => document.getElementById('t-razzi').dispatchEvent(new PointerEvent('pointerdown', { bubbles: true, pointerType: 'touch', pointerId: 7 })));
  else { await p.keyboard.press('Digit3'); await p.keyboard.press('Digit1'); }
  await p.waitForTimeout(400);
  if (tocco) await p.evaluate(() => document.getElementById('t-razzi').dispatchEvent(new PointerEvent('pointerup', { bubbles: true, pointerType: 'touch', pointerId: 7 })));
  ok('nel Dogfight i razzi e le bombe non partono', await p.evaluate(() => { const s = window.__volo.partita(); return s.ord === null && s.ordigni.length === 0; }));
  // (regole 127, Davide: «nel dogfight non prevedere atterraggio, prevedi ammo infinite») il Dogfight non ha carburante né conto dei colpi:
  // niente barre FUEL/AMMO, niente cartello di rientro, e il grilletto non svuota niente
  await metti(p, -1500, 700, 600, 0.05);
  await p.waitForTimeout(1500);
  const hud = await p.evaluate(() => { const s = window.__volo.partita(), v = id => { const e = document.getElementById(id); return !e || e.hidden || getComputedStyle(e).display === 'none'; }; return { carb: s.carb, cartucce: s.cartucce, barre: v('carburante'), rtb: v('rtb'), ammoN: document.getElementById('h-ammo-n').textContent }; });
  ok('Dogfight: niente barre FUEL/AMMO e niente cartello «OUT OF AMMO»', hud.carb === -1 && hud.cartucce === -1 && hud.barre && hud.rtb && hud.ammoN === 'AMMO', JSON.stringify(hud));
  await p.screenshot({ path: `${OUT}/${nome}-5b-dogfight-senza-carburante.png` });
  // il grilletto tenuto premuto: i colpi partono e il conto resta spento (infinite)
  const spari0 = await p.evaluate(() => window.__volo.partita().spari);
  if (tocco) await p.evaluate(() => document.getElementById('t-fuoco').dispatchEvent(new PointerEvent('pointerdown', { bubbles: true, pointerType: 'touch', pointerId: 8 })));
  else await p.keyboard.down('Space');
  await p.waitForTimeout(2500);
  const spari1 = await p.evaluate(() => window.__volo.partita().spari);
  if (tocco) await p.evaluate(() => document.getElementById('t-fuoco').dispatchEvent(new PointerEvent('pointerup', { bubbles: true, pointerType: 'touch', pointerId: 8 })));
  else await p.keyboard.up('Space');
  ok('Dogfight: le mitragliatrici sparano e non si contano (munizioni infinite)', spari1 > spari0 && (await p.evaluate(() => window.__volo.partita().cartucce)) === -1, `${spari0} → ${spari1}`);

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
    // (18/12, Davide: «gli aerei giocano sempre senza equipaggiamento») senza nessuna scelta il volo libero parte PULITO, e solo l'hangar lo carica
    await p.context().close();
    p = await apri(W, H, tocco, 'esplora', null);
    await inVolo(p, W, H, tocco, () => document.getElementById('vai').click());
    const pulito = await p.evaluate(() => { const s = window.__volo.partita(); return { ord: s.ord, mod: s.modalita }; });
    ok('OPEN BATTLE senza scelta: l\'aereo parte pulito (nessun carico)', pulito.ord === null && pulito.mod === 'esplora', JSON.stringify(pulito));
  }
  await p.context().close();
}
await b.close(); srv.close();
console.log(errori ? `${errori} NO` : 'tutto ok');
process.exit(errori ? 1 : 0);
