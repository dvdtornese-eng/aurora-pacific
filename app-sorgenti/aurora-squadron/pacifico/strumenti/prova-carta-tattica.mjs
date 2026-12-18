// Prova della carta tattica e del foglio degli obiettivi in pausa (rientrati il 18/12). Si compila il gioco, poi:  FOTO=/tmp/carta node strumenti/prova-carta-tattica.mjs
// (SOLO=verticale|orizzontale|pc). Per ogni formato (iPhone in piedi e di lato, Mac): in volo un tocco breve sulla minimappa (N sul Mac) la ingrandisce e di nuovo
// la rimpicciolisce; un tocco LUNGO sulla stessa zona fa partire lo stick e non cambia la carta (la carta non porta via il pollice); in pausa il foglio degli
// obiettivi sta dentro lo schermo e non copre i pulsanti. Foto in FOTO. Modello: foto-fronte.mjs. Playwright: $PLAYWRIGHT.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = req(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const OUT = process.env.FOTO || '/tmp/interfaccia'; fs.mkdirSync(OUT, { recursive: true });

// la carriera di prova (stessa logica del gioco, con un localStorage finto), una per aereo
const mem = new Map();
globalThis.localStorage = { getItem: k => (mem.has(k) ? mem.get(k) : null), setItem: (k, v) => { mem.set(k, String(v)); }, removeItem: k => { mem.delete(k); } };
const C = await import(path.join(PAC, 'src/carriera.js'));
const { VERSIONE_REGOLE } = await import(path.join(PAC, 'src/registro.js'));
const { AEREI_GIOCO } = await import(path.join(PAC, 'src/aerei/index.js'));
const { MISSIONI } = await import(path.join(PAC, 'src/sim/missioni.js'));
C.cambiaProfilo('Prova', 'TORNY');
// la carriera di prova: le prime due isole prese (20 missioni a una stella), la terza a metà, un po' di pressione dove si è perso tempo.
// Lo stesso avanzamento sta nei due lati (americano e giapponese), come una carriera giocata da entrambe le parti.
const carrieraDi = (id, persa = false) => {
  const c = C.leggi(); c.lato = 'usa';
  const fatta = { stelle: [1, 1, 0], volte: 1, riuscite: 1, tempo: 120, sfide: [0, 0] };
  const prese = MISSIONI.filter(m => m.capitolo <= 2 || (m.capitolo === 3 && MISSIONI.filter(x => x.capitolo === 3).indexOf(m) < 9));
  c.missioni = Object.fromEntries(prese.map(m => [m.id, { ...fatta }]));
  c.altro = { missioni: Object.fromEntries(prese.slice(0, 14).map(m => [m.id, { ...fatta }])), fronte: { pen: [0, 12, 0, 0, 0, 0, 0, 0, 0, 0] } };
  c.fronte = { pen: [persa ? 45 : 0, 0, 6, 0, 0, 0, 0, 0, 0, 0] };
  c.aereo = id; c.punti = 9000; c.agg = Date.now(); C.sostituisci(c, true); return mem.get('aurora-pacifico:carriera');
};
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



async function apri(W, H, tocco, aereo, modalita = 'dogfight', hangar = null, persa = false) {
  carrieraServita = carrieraDi(aereo, persa); const vera = carrieraServita;
  const ctx = await b.newContext({ viewport: { width: W, height: H }, hasTouch: tocco, isMobile: tocco, deviceScaleFactor: 1 });
  await ctx.addInitScript(([v, r, h]) => {
    if (sessionStorage.getItem('pronto')) return;   // solo alla prima apertura: le scelte dell'hangar devono restare
    sessionStorage.setItem('pronto', '1');
    localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', r);
    if (h) localStorage.setItem('aurora-pacifico:hangar', h);
    localStorage.setItem('aurora-pacifico:scuola2', JSON.stringify({ fatte: [], visto: true }));   // niente invito alla scuola
  }, [vera, REG, hangar && JSON.stringify(hangar)]);
  const p = await ctx.newPage();
  p.on('pageerror', e => { console.error('[pageerror]', e.message); errori++; });
  p.on('console', m => { if (m.type() === 'error') console.error('[console.error]', m.text().slice(0, 160)); });
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&q=bassa&modalita=${modalita}${process.env.LINGUA ? `&lingua=${process.env.LINGUA}` : ""}`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 120000 });
  await p.waitForTimeout(1500);
  if (await p.evaluate(() => window.__volo.menu.aperto())) { await p.evaluate(() => window.__volo.menu.chiudi()); await p.waitForTimeout(500); }   // l'invito alla scuola
  if (LING) base.set(p, new Set(await p.evaluate(() => window.__lingua.mancanti())));
  return p;
}

const LING = false; const base = new WeakMap();
const FORMATI = [['verticale-390x844', 390, 844, true], ['orizzontale-844x390', 844, 390, true], ['pc-1280x720', 1280, 720, false]].filter(f => !process.env.SOLO || f[0].startsWith(process.env.SOLO));
const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--autoplay-policy=no-user-gesture-required'] });
let errori = 0;
const prova = (nome, ok, dettaglio = '') => { console.log(`${ok ? 'ok  ' : 'NO  '} ${nome}${dettaglio ? '  ' + dettaglio : ''}`); if (!ok) errori++; };
const carta = p => p.evaluate(() => ({ ...window.__volo.cartaTattica(), classe: document.body.classList.contains('carta-grande') }));
for (const [nome, W, H, tocco] of FORMATI) {
  console.log('---', nome);
  const p = await apri(W, H, tocco, 'p51');
  await p.evaluate(id => window.__volo.vaiMissione(id), MISSIONI[0].id);
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 120000 });
  await p.waitForTimeout(2500);
  let c = await carta(p);
  prova(`${nome}: la carta parte piccola`, !c.grande && !c.classe, `raggio ${c.r}`);
  await p.screenshot({ path: `${OUT}/${nome}-1-carta-piccola.png` });
  if (tocco) {
    // un tocco breve e fermo dentro la minimappa
    await p.touchscreen.tap(c.x, c.y); await p.waitForTimeout(700);
    let g = await carta(p);
    prova(`${nome}: un tocco breve sulla minimappa la ingrandisce`, g.grande && g.classe && g.r > c.r, `raggio ${c.r} → ${g.r}`);
    await p.screenshot({ path: `${OUT}/${nome}-2-carta-grande.png` });
    await p.touchscreen.tap(g.x, g.y); await p.waitForTimeout(700);
    prova(`${nome}: un secondo tocco la rimpicciolisce`, !(await carta(p)).grande);
    // un tocco lungo sulla stessa zona (lo stick compare, la carta non cambia)
    const cdp = await p.context().newCDPSession(p);
    c = await carta(p);
    await cdp.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: [{ x: c.x, y: c.y, id: 1 }] });
    await p.waitForTimeout(150);
    await cdp.send('Input.dispatchTouchEvent', { type: 'touchMove', touchPoints: [{ x: c.x + 30, y: c.y - 10, id: 1 }] });
    await p.waitForTimeout(550);
    const stick = await p.evaluate(() => !document.getElementById('stick').hidden);
    await cdp.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] });
    await p.waitForTimeout(400);
    prova(`${nome}: un tocco lungo sulla minimappa fa partire lo stick`, stick);
    prova(`${nome}: …e non cambia la carta`, !(await carta(p)).grande);
  } else {
    await p.keyboard.press('n'); await p.waitForTimeout(700);
    let g = await carta(p);
    prova(`${nome}: il tasto N ingrandisce la carta`, g.grande && g.classe && g.r > c.r, `raggio ${c.r} → ${g.r}`);
    await p.screenshot({ path: `${OUT}/${nome}-2-carta-grande.png` });
    await p.keyboard.press('n'); await p.waitForTimeout(500);
    prova(`${nome}: il tasto N la rimpicciolisce`, !(await carta(p)).grande);
  }
  // la carta grande non deve coprire i pulsanti a schermo né uscire dallo schermo
  if (tocco) {
    await p.evaluate(() => window.__volo.menu && 0);
    await p.touchscreen.tap(c.x, c.y); await p.waitForTimeout(700);
    const dentro = await p.evaluate(() => {
      const q = window.__volo.cartaTattica(), r = q.r, f = 20;   // la legenda sta sotto la carta: ~20 px
      const bt = [...document.querySelectorAll('#pulsanti button, #t-fuoco, #t-turbo, #t-freno')].filter(e => e.offsetParent && getComputedStyle(e).visibility !== 'hidden').map(e => e.getBoundingClientRect());
      const incrocia = bt.filter(x => !(x.right < q.x - r || x.left > q.x + r || x.bottom < q.y - r || x.top > q.y + r + f)).length;
      return { fuori: q.x - r < 0 || q.y - r < 0 || q.x + r > innerWidth || q.y + r + f > innerHeight, incrocia };
    });
    prova(`${nome}: la carta grande sta nello schermo`, !dentro.fuori);
    prova(`${nome}: la carta grande non copre i pulsanti`, dentro.incrocia === 0, `${dentro.incrocia} pulsanti`);
    await p.touchscreen.tap((await carta(p)).x, (await carta(p)).y); await p.waitForTimeout(400);
  }
  // la pausa col foglio degli obiettivi
  await p.evaluate(() => document.getElementById('pausa').click());
  await p.waitForFunction(() => window.__volo.modo() === 'pausa', null, { timeout: 10000 });
  await p.waitForTimeout(1500);
  const po = await p.evaluate(() => {
    const e = document.getElementById('pausa-obiettivi'); if (!e || e.hidden) return null;
    const r = e.getBoundingClientRect(), v = [...document.querySelectorAll('#riprendi, #vai, #rivedi, .menu .barra-pausa button, #schermo button')].filter(x => x.offsetParent && x !== e && !e.contains(x));
    const sopra = v.filter(x => { const q = x.getBoundingClientRect(); return q.width > 0 && !(q.right <= r.left || q.left >= r.right || q.bottom <= r.top || q.top >= r.bottom); }).map(x => x.id || x.textContent.trim().slice(0, 20));
    return { x: r.left, y: r.top, w: r.width, h: r.height, vw: innerWidth, vh: innerHeight, testo: e.innerText.slice(0, 120).replace(/\s+/g, ' '), sopra };
  });
  await p.screenshot({ path: `${OUT}/${nome}-3-pausa-obiettivi.png` });
  prova(`${nome}: la pausa mostra il foglio degli obiettivi`, !!po && /OBJECTIVES/.test(po.testo), po ? po.testo.slice(0, 60) : 'assente');
  if (po) {
    prova(`${nome}: il foglio sta dentro lo schermo`, po.x >= 0 && po.y >= 0 && po.x + po.w <= po.vw + 1 && po.y + po.h <= po.vh + 1, `${Math.round(po.x)},${Math.round(po.y)} ${Math.round(po.w)}x${Math.round(po.h)} su ${po.vw}x${po.vh}`);
    prova(`${nome}: il foglio non copre pulsanti`, po.sopra.length === 0, po.sopra.join(', '));
  }
  // si riprende e il foglio sparisce; in Dogfight non c'è
  await p.evaluate(() => document.getElementById('riprendi').click());
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 10000 });
  prova(`${nome}: ripreso il volo, il foglio non c'è più`, await p.evaluate(() => document.getElementById('pausa-obiettivi').hidden));
  await p.context().close();
}
await b.close(); srv.close();
console.log(errori ? `${errori} errori` : 'carta tattica e obiettivi in pausa: tutto a posto, foto in ' + OUT);
process.exit(errori ? 1 : 0);
