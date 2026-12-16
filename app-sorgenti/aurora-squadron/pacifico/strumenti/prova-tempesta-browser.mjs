// Prova nel browser dei temporali (16/12, regole 62): tende di pioggia, mare mosso, celle con turbolenza. Foto in $FOTO (di base /tmp/tempesta).
//   npx vite build --config app-sorgenti/aurora-squadron/pacifico/vite.config.js   (prima si compila il gioco)
// Modello: prova-meteo-browser.mjs (sito finto con l'accesso fatto). Playwright: $PLAYWRIGHT.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = req(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const OUT = process.env.FOTO || '/tmp/tempesta'; fs.mkdirSync(OUT, { recursive: true });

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

async function apri(W, H, tocco, missione, extra = '') {
  carrieraServita = carrieraDi('p51'); const vera = carrieraServita;
  const ctx = await b.newContext({ viewport: { width: W, height: H }, hasTouch: tocco, isMobile: tocco, deviceScaleFactor: 1 });
  await ctx.addInitScript(([v, r]) => {
    localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', r);
  }, [vera, REG]);
  const p = await ctx.newPage();
  p.on('pageerror', e => { console.error('[pageerror]', e.message); errori++; });
  p.on('console', m => { if (m.type() === 'error') console.error('[console.error]', m.text().slice(0, 160)); });
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&test=1&q=${process.env.Q || 'media'}&modalita=dogfight${extra}`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 120000 });
  await p.waitForTimeout(1500);
  await p.evaluate(m => window.__volo.vaiMissione(m), missione);
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 120000 });
  await p.waitForFunction(() => !document.body.classList.contains('apertura'), null, { timeout: 120000 });   // (16/12) il caricamento con barra esce piano: prima non si clicca
  if (!tocco) { for (let i = 0; i < 3; i++) { await p.waitForTimeout(600); const v = await p.$('#clicca:not([hidden])'); if (!v) break; await p.mouse.click(W / 2, H / 2); } }
  await p.waitForTimeout(2500);
  return p;
}
// foto: [nome, dove (distanza dal centro della cella 0 in m, 0 = dentro), vista]
for (const [W, H, tocco, tag] of [[844, 390, true, 'tel'], [1280, 720, false, 'pc']]) {
  for (const [nome, lontano] of [['lontano', 2600], ['dentro', 0]]) {
    if (tag === 'pc' && nome === 'dentro') continue;
    const p = await apri(W, H, tocco, 'ironwall', '&debug');
    const st = await p.evaluate(l => {
      const s = window.__volo.partita(); s.invulnerabileFino = 1e9;
      const c = s.tempesta[0]; s.pos[0] = c.x - s.dir[0] * l; s.pos[2] = c.z - s.dir[2] * l; s.pos[1] = 500;   // l metri prima della cella, lungo la rotta: la cella resta davanti
      return { celle: s.tempesta.length, meteo: window.__volo.meteo() };
    }, lontano);
    await p.waitForTimeout(4000);
    const f = await p.evaluate(() => ({ turb: window.__volo.partita().turb, info: window.__volo.info() }));
    await p.screenshot({ path: `${OUT}/${tag}-${nome}.png` });
    console.log(`${tag} ${nome}: livello ${st.meteo.livello.toFixed(2)} celle ${st.celle} turb ${f.turb.toFixed(2)} chiamate ${f.info.chiamate}`);
    ok(`${tag} ${nome}: tempesta accesa`, st.meteo.livello > 2.5 && st.celle === 3);
    if (nome === 'dentro') {
      ok('turbolenza dentro la cella', f.turb > 0.5);
      // l'evento per l'audio: aurora:fulmine con distanza, ritardo, forza e intensità della pioggia
      const ev = await p.evaluate(async () => { let e = null; window.addEventListener('aurora:fulmine', x => { e = x.detail; }, { once: true }); window.__meteo.fulmineOra(); await new Promise(r => setTimeout(r, 2500)); return e; });
      ok('evento aurora:fulmine', !!ev && ev.distanza > 0 && ev.intensita > 0.5, JSON.stringify(ev));
    }
    await p.context().close();
  }
}
await b.close(); srv.close();
console.log(errori ? `${errori} NO` : 'tutto ok');
process.exit(errori ? 1 : 0);
