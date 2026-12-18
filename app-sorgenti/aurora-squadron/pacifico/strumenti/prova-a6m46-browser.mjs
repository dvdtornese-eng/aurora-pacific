// Aurora Squadron: Pacific 1942 — le foto del A6M ZERO TSU-46 (18/12) nei formati di Davide: iPhone in piedi e di lato, iPad in piedi e di lato, PC.
// Modello: prova-atterraggio-browser.mjs (sito finto con l'accesso fatto, la build in dist/). Si compila prima:
//   npx vite build --config app-sorgenti/aurora-squadron/pacifico/vite.config.js
//   FOTO=/cartella node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-a6m46-browser.mjs [iphone|ipad|desktop] [passi,separati,da,virgola]
// Passi: menu, hangar, volo (inseguimento + visuali + carrello), terra (sulla pista, a ruote giù). Di base tutti. Playwright: $PLAYWRIGHT (strumenti/comune.mjs).
// Motori: WebKit se c'è, altrimenti Chromium col profilo del dispositivo (motoriProva): `[DA VERIFICARE su Safari]` finché non è visto su Safari vero.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { PAC, RAD, cartellaFoto, DISPOSITIVI, motoriProva } from './comune.mjs';

const [famiglia = 'tutti', passiTxt = 'menu,hangar,volo,terra'] = process.argv.slice(2);
const PASSI = new Set(passiTxt.split(','));
const ID = process.env.AEREO || 'a6m46';
const OUT = cartellaFoto('a6m46');

// la carriera di prova (stessa logica del gioco, con un localStorage finto)
const mem = new Map();
globalThis.localStorage = { getItem: k => (mem.has(k) ? mem.get(k) : null), setItem: (k, v) => { mem.set(k, String(v)); }, removeItem: k => { mem.delete(k); } };
const C = await import(path.join(PAC, 'src/carriera.js'));
const { VERSIONE_REGOLE } = await import(path.join(PAC, 'src/registro.js'));
const { AEREI } = await import(path.join(PAC, 'src/sim/aerei-dati.js'));
const { ASSETTO } = await import(path.join(PAC, 'src/sim/pista.js'));
C.cambiaProfilo('Prova', 'TORNY');
const carrieraDi = id => { const c = C.leggi(); c.aereo = id; c.punti = 90000; c.agg = Date.now(); C.sostituisci(c, true); return mem.get('aurora-pacifico:carriera'); };
const REG = JSON.stringify({ v: VERSIONE_REGOLE, seme: 1, modalita: 'dogfight', righe: [[0, 0, 0, 10]], aereo: 'p51' });
const mime = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.webp': 'image/webp', '.png': 'image/png', '.glb': 'model/gltf-binary', '.woff2': 'font/woff2', '.mp3': 'audio/mpeg', '.ogg': 'audio/ogg', '.wasm': 'application/wasm', '.webmanifest': 'application/manifest+json' };
const carrieraServita = carrieraDi(ID);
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
// la pagina con la grafica software (SwiftShader) è lenta: lo scatto ha più tempo e un secondo tentativo
const scatta = async (p, path) => { try { await p.screenshot({ path, timeout: 150000 }); } catch { await p.waitForTimeout(3000); await p.screenshot({ path, timeout: 150000 }); } };
const ok = (c, si, d) => { console.log(`${si ? 'ok  ' : 'NO  '} ${c}${d ? '  ' + d : ''}`); if (!si) errori++; };
const motori = await motoriProva();
console.log('motori:', motori.map(m => m.nome).join(', '), '(WebKit non installabile nel cloud: [DA VERIFICARE su Safari])');

async function apri(browser, d, query = '') {
  const ctx = await browser.newContext({ viewport: { width: d.W, height: d.H }, hasTouch: d.tocco, isMobile: d.tocco, deviceScaleFactor: 1, userAgent: d.ua });
  await ctx.addInitScript(([v, r]) => {
    localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', r);
    localStorage.setItem('aurora-pacifico:scuola2', JSON.stringify({ fatte: [], visto: true }));
  }, [carrieraServita, REG]);
  const p = await ctx.newPage();
  p.on('pageerror', e => { console.error('[pageerror]', e.message); errori++; });
  p.on('console', m => { if (m.type() === 'error') console.error('[console.error]', m.text().slice(0, 200)); });
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&q=bassa&modalita=dogfight&debug${query}`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 180000 });
  await p.waitForTimeout(2500);
  if (await p.evaluate(() => window.__volo.menu.aperto())) { await p.evaluate(() => window.__volo.menu.chiudi()); await p.waitForTimeout(500); }
  return p;
}
async function inVolo(p, d) {
  for (let i = 0; i < 12; i++) { await p.evaluate(() => document.getElementById('vai').click()); await p.waitForTimeout(4000); if (await p.evaluate(() => window.__volo.modo() === 'volo')) break; }
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 120000 });
  if (!d.tocco) { for (let i = 0; i < 3; i++) { await p.waitForTimeout(600); const v = await p.$('#clicca:not([hidden])'); if (!v) break; await p.mouse.click(d.W / 2, d.H / 2); } }
  await p.waitForTimeout(2000);
}

for (const d of DISPOSITIVI.filter(x => famiglia === 'tutti' || x.famiglia === famiglia)) {
  for (const { nome: motore, browser } of motori) {
    const base = `${OUT}/${d.nome}-${motore}`;
    console.log(`--- ${d.nome} (${d.W}x${d.H}, ${motore})`);
    // 1. il menu con l'aereo scelto, e l'hangar
    if (PASSI.has('menu') || PASSI.has('hangar')) {
      const p = await apri(browser, d);
      const quale = await p.evaluate(() => window.__volo.carriera().aereo);
      ok('la carriera di prova ha l\'aereo scelto', quale === ID, quale);
      if (PASSI.has('menu')) { await p.waitForTimeout(1500); await scatta(p, `${base}-1-menu.png`); }
      if (PASSI.has('hangar')) {
        await p.evaluate(() => window.__volo.menu.apriGarage ? window.__volo.menu.apriGarage({ tipo: 'menu' }) : document.querySelector('[data-garage="menu"]').click());
        await p.waitForTimeout(2500);
        await scatta(p, `${base}-2-hangar.png`);
      }
      await p.context().close();
    }
    // 2. in volo: inseguimento, visuali, carrello giù (?carrello), carico a metà
    if (PASSI.has('volo')) {
      const p = await apri(browser, d, '&carrello');
      await inVolo(p, d);
      await scatta(p, `${base}-3-volo-dietro-carrello-giu.png`);
      for (const v of ['cabina', 'muso', 'ala', 'dorso', 'coda', 'passaggio']) {
        await p.evaluate(v => window.__volo.impostaVisuale(v), v); await p.waitForTimeout(900);
        await scatta(p, `${base}-4-volo-${v}.png`);
      }
      await p.evaluate(() => window.__volo.impostaVisuale('dietro'));
      await p.context().close();
    }
    if (PASSI.has('volo')) {
      const p = await apri(browser, d);
      await inVolo(p, d);
      await scatta(p, `${base}-5-volo-dietro-carrello-su.png`);
      await p.context().close();
    }
    // 3. a terra, sulla pista 0: fermo, con le tre ruote a terra
    if (PASSI.has('terra')) {
      const p = await apri(browser, d);
      await inVolo(p, d);
      // come in prova-atterraggio.mjs (il decollo): sulla pista 0 a 40 m dal capo, ferma, sulle tre ruote (quota della pista 2,2 m + ruote)
      await p.evaluate(({ ruote, riposo }) => {
        const s = window.__volo.partita(), pi = s.terreno.piste[0], dx = pi.bx - pi.ax, dz = pi.bz - pi.az, L = Math.hypot(dx, dz), ux = dx / L, uz = dz / L, a = Math.atan2(-ux, -uz);
        s.pos = [pi.ax + ux * 40, 2.2 + ruote, pi.az + uz * 40];
        s.q = [Math.cos(a / 2), 0, Math.sin(a / 2), 0]; s.qv = s.q.slice(); s.rol = 0; s.dir = [ux, 0, uz]; s.vel = 0; s.invulnerabileFino = 1e9;
        s.carrello = 1; s.rulla = 1; s.pistaTerra = 0; s.fiR = riposo; s.hR = -0.06;
      }, { ruote: AEREI[ID].ruote, riposo: ASSETTO[ID].riposo });
      await p.waitForTimeout(2500);
      for (const v of ['dietro', 'ala', 'coda', 'muso']) {
        await p.evaluate(v => window.__volo.impostaVisuale(v), v); await p.waitForTimeout(900);
        await scatta(p, `${base}-6-terra-${v}.png`);
      }
      const st = await p.evaluate(() => { const s = window.__volo.partita(); return { rulla: s.rulla, carrello: s.carrello, vel: s.vel, h: s.pos[1] - s.suolo }; });
      console.log('a terra:', JSON.stringify(st));
      await p.context().close();
    }
  }
}
for (const m of motori) await m.browser.close();
srv.close();
console.log(errori ? `${errori} errori` : 'nessun errore nella pagina');
process.exit(errori ? 1 : 0);
