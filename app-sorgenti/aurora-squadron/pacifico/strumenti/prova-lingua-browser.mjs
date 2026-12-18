// Prova della lingua italiana (16/12): apre le schermate del gioco con ?lingua=it nei tre formati, elenca le frasi rimaste senza
// traduzione (window.__lingua.mancanti) e i testi che escono dal loro riquadro. Uso: compilare il gioco, poi
//   FOTO=/tmp/lingua node strumenti/prova-lingua-browser.mjs   (SOLO=390 per un formato; LINGUA=en per il confronto)
// Modello: prova-hangar-browser.mjs (sito finto con l'accesso fatto). Playwright: $PLAYWRIGHT.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = (await import('./comune.mjs')).playwright();
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const MISS = process.env.MISSIONE || 'convoy';
const LING = process.env.LINGUA || 'it';
const OUT = process.env.FOTO || '/tmp/interfaccia'; fs.mkdirSync(OUT, { recursive: true });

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
  p.on('request', q => { if (/noto-sans-jp/.test(q.url())) fontJp.add(q.url().split('/').pop()); });
  p.on('pageerror', e => { console.error('[pageerror]', e.message); errori++; });
  p.on('console', m => { if (m.type() === 'error') console.error('[console.error]', m.text().slice(0, 160)); });
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?lingua=${LING}&intro=0&q=bassa&modalita=${modalita}`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 120000 });
  await p.waitForTimeout(1500);
  if (await p.evaluate(() => window.__volo.menu.aperto())) { await p.evaluate(() => window.__volo.menu.chiudi()); await p.waitForTimeout(500); }   // l'invito alla scuola
  return p;
}

const FORMATI = [['verticale-390x844', 390, 844, true], ['orizzontale-844x390', 844, 390, true], ['ipad-820x1180', 820, 1180, true], ['ipad-1180x820', 1180, 820, true], ['pc-1280x720', 1280, 720, false]].filter(f => !process.env.SOLO || f[0].startsWith(process.env.SOLO));
const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--autoplay-policy=no-user-gesture-required'] });
let errori = 0;
const fontJp = new Set();   // i file del font giapponese scaricati (devono esserci solo con LINGUA=ja)
const mancanti = new Set(); const fuori = [];
// i testi che escono dal riquadro: un elemento visibile il cui contenuto è più largo/alto di lui (con overflow nascosto o testo a capo
// impossibile), o che sfora lo schermo
const controllo = (p, dove) => p.evaluate(([dove, W, H]) => {
  const r = [];
  for (const el of document.querySelectorAll('button, .m-btn, label, select, summary, h1, h2, h3, [role=tab], .linguetta, .piastra *')) {
    if (!el.offsetParent && getComputedStyle(el).position !== 'fixed') continue;
    const bb = el.getBoundingClientRect(); if (bb.width < 4 || bb.height < 4) continue;
    if (el.closest('[hidden]')) continue;
    const txt = (el.innerText || '').trim().slice(0, 60); if (!txt) continue;
    const st = getComputedStyle(el);
    const sfora = bb.right > W + 1 || bb.left < -1;
    const dentro = el.scrollWidth > el.clientWidth + 2 && st.overflowX !== 'visible' && el.clientWidth > 0 && !['select'].includes(el.tagName.toLowerCase());
    const alto = el.scrollHeight > el.clientHeight + 3 && (st.overflowY === 'hidden') && el.clientHeight > 0;
    if (sfora || dentro || alto) r.push(`${dove} | ${el.tagName.toLowerCase()}${el.id ? '#' + el.id : ''} | ${sfora ? 'FUORI-SCHERMO ' : ''}${dentro ? 'LARGO ' : ''}${alto ? 'ALTO ' : ''}| ${txt}`);
  }
  return r;
}, [dove, p.viewportSize().width, p.viewportSize().height]);
const raccogli = async (p, dove) => { const m = await p.evaluate(() => window.__lingua?.mancanti() || []); m.forEach(x => mancanti.add(x)); for (const x of await controllo(p, dove)) fuori.push(x); };
for (const [nome, W, H, tocco] of FORMATI) {
  console.log('---', nome);
  const p = await apri(W, H, tocco);
  const schermate = [['menu', null], ['opzioni', { scheda: 'volo' }], ['opzioni', { scheda: 'comandi' }], ['opzioni', { scheda: 'video' }], ['opzioni', { scheda: 'audio' }],
    ['comandi', null], ['hangar', null], ['pilota', null], ['crediti', null], ['scuola', null], ['sopravvivenza', null], ['campagna', null], ['carico', {}],
    ['missione', { id: 'convoy' }], ['missione', { id: 'scramble' }], ['missione', { id: 'op10final' }], ['missione', { id: 'op3final' }], ['missione', { id: 'op5m3' }], ['missione', { id: 'op2m7' }], ['lascia', null], ['accedi', null]];
  for (const [pag, o] of schermate) {
    await p.evaluate(([pag, o]) => { if (!pag || pag === 'menu') { window.__volo.menu.chiudi(); return; } window.__volo.menu.apri(pag, o || {}); }, [pag, o]);
    await p.waitForTimeout(700);
    const tag = `${pag}${o?.scheda ? ':' + o.scheda : ''}${o?.id ? ':' + o.id : ''}`;
    await raccogli(p, `${nome} ${tag}`);
    if (process.env.FOTO_TUTTE) await p.screenshot({ path: `${OUT}/${nome}-${tag.replace(':', '-')}.png` });
  }
  // un volo vero: HUD, radio, pausa
  await p.evaluate(() => window.__volo.menu.chiudi()); await p.waitForTimeout(300);
  await p.evaluate(() => window.__volo.vaiMissione('convoy'));
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 120000 });
  if (!tocco) { for (let i = 0; i < 3; i++) { await p.waitForTimeout(600); if (!(await p.$('#clicca:not([hidden])'))) break; await p.mouse.click(W / 2, H / 2); } }
  await p.waitForTimeout(9000); await raccogli(p, `${nome} volo`);
  await p.screenshot({ path: `${OUT}/${nome}-volo.png` });
  await p.keyboard.press('KeyP'); await p.waitForTimeout(1500); await raccogli(p, `${nome} pausa`);
  await p.screenshot({ path: `${OUT}/${nome}-pausa.png` });
  await p.context().close();
}
await b.close(); srv.close();
console.log('\n== SENZA TRADUZIONE (' + mancanti.size + ') =='); [...mancanti].sort().forEach(x => console.log(JSON.stringify(x)));
console.log('\n== FUORI DAL RIQUADRO (' + fuori.length + ') =='); [...new Set(fuori)].forEach(x => console.log(x));
console.log('font giapponese scaricato:', fontJp.size ? [...fontJp].join(', ') : 'no');
fs.writeFileSync(`${OUT}/risultati-${LING}.json`, JSON.stringify({ lingua: LING, mancanti: [...mancanti].sort(), fuori: [...new Set(fuori)] }, null, 1));
console.log(errori ? `${errori} errori` : 'fatto, foto in ' + OUT);
