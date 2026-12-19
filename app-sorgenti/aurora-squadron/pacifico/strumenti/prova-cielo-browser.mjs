// Prova nel browser dei cielo (16/12): arcobaleno fuori asse, raggi di lato, rivoli sul tettuccio, fulmine che accende le nuvole,
// ombre dei cumuli sulle isole, scie di condensa. Foto in $FOTO (di base /tmp/cielo).
//   npx vite build --config app-sorgenti/aurora-squadron/pacifico/vite.config.js   (prima si compila il gioco)
// Modello: prova-meteo-browser.mjs (sito finto con l'accesso fatto). Playwright: $PLAYWRIGHT.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = (await import('./comune.mjs')).playwright();
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const OUT = process.env.FOTO || '/tmp/cielo'; fs.mkdirSync(OUT, { recursive: true });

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
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&q=${process.env.Q || 'media'}&modalita=dogfight${extra}`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 120000 });
  await p.waitForTimeout(1500);
  await p.evaluate(m => window.__volo.vaiMissione(m), missione);
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 120000 });
  if (!tocco) { for (let i = 0; i < 3; i++) { await p.waitForTimeout(600); const v = await p.$('#clicca:not([hidden])'); if (!v) break; await p.mouse.click(W / 2, H / 2); } }
  await p.waitForTimeout(2500);
  return p;
}
// [nome, parametri forzati, quota del volo (m), verso dove si guarda: 'sole' | 'anti' (opposto al sole) | null]
const CASI = [['arcobaleno-fuori-asse', '&ora=16.8&meteo=0&arcobaleno=1', 700, 'anti', 25], ['raggi-di-lato', '&ora=7.6&meteo=1&raggi=1&nebbia=0', 500, 'sole', 70], ['cabina-pioggia', '&ora=11&meteo=2', 700, null, 0, 'cabina'], ['fulmine-nuvole', '&ora=15&meteo=3&debug', 600, null, 0], ['scia-alta', '&ora=11&meteo=0', 1560, null, 0], ['ombre-isole', '&ora=10.5&meteo=0', 420, null, 0], ['ombre-alto', '&ora=10.5&meteo=0', 1100, null, 0]];
for (const [W, H, tocco, tag] of [[844, 390, true, 'tel'], [1280, 720, false, 'pc']]) {
  for (const [nome, extra, quota, verso, fuori, visuale] of CASI) {
    
    const p = await apri(W, H, tocco, 'ironwall', extra);
    await p.evaluate(([q, verso, ora, fuori]) => {
      const s = window.__volo.partita(); s.invulnerabileFino = 1e9; s.pos[1] = q;
      if (verso) {   // la direzione del sole come in meteo.js (direzioneSole), girata verso o contro di lui
        const a = Math.PI * (ora - 6) / 12, x = Math.cos(a), z = -0.35 * Math.abs(Math.cos(a)) + 0.25 * Math.sin(a), g = verso === 'sole' ? 1 : -1;
        const th = Math.atan2(-g * x, -g * z) + fuori * Math.PI / 180; s.q[0] = Math.cos(th / 2); s.q[1] = 0; s.q[2] = Math.sin(th / 2); s.q[3] = 0; s.qv = s.q.slice();
      }
    }, [quota, verso, +/ora=([\d.]+)/.exec(extra)[1], fuori || 0]);
    await p.waitForFunction(() => !document.querySelector('#caricamento:not([hidden])') , null, { timeout: 60000 }).catch(() => {}); await p.waitForTimeout(14000);
    const f = await p.evaluate(() => ({ info: window.__volo.info() }));
    if (visuale) { await p.evaluate(v => window.__volo.impostaVisuale(v), visuale); await p.waitForTimeout(6000); }
    if (nome === 'fulmine-nuvole') { await p.evaluate(() => window.__meteo.fulmineOra()); await p.waitForTimeout(700); }
    await p.screenshot({ path: `${OUT}/${tag}-${nome}.png` });
    console.log(`${tag} ${nome}: chiamate ${f.info.chiamate}`);
    if (nome.startsWith('ombre')) {   // la mappa d'ombra dei cumuli è arrivata al suolo (ombra-nuvole.js) e il sole la accende
      const om = await p.evaluate(() => { const o = window.__scena.ombra; const im = o.ombraNuv.value.image; return { forza: o.forzaOmbra.value, lato: o.riqOmbra.value.z, larga: im && im.width }; });
      ok(`${tag} ${nome}: la mappa d'ombra dei cumuli c'è (${om.larga} punti su ${Math.round(om.lato)} m) e la forza col sole alto è ${om.forza.toFixed(2)}`, om.larga > 1 && om.lato > 1 && om.forza > 0.5);
    }
    await p.context().close();
  }
}
await b.close(); srv.close();
console.log(errori ? `${errori} NO` : 'tutto ok');
process.exit(errori ? 1 : 0);
