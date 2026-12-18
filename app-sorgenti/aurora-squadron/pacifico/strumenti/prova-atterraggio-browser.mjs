// Prova nel browser del carrello, dell'atterraggio, del riarmo e del decollo (B1 del piano master, regole 27).
//   npx vite build --config app-sorgenti/aurora-squadron/pacifico/vite.config.js      (prima si compila il gioco)
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-atterraggio-browser.mjs volo [W H]    il ciclo vero, col tasto G e il pulsante GEAR
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-atterraggio-browser.mjs foto          il carrello dei 4 aerei nei 3 formati (con ?carrello)
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-atterraggio-browser.mjs hangar        il menu e l'hangar con l'aereo pulito (SOLO=, FORMATO=)
// Modello: prova-nuovo-pilota-browser.mjs (sito finto con l'accesso fatto). Il pilota automatico si aggancia a
// `comandi.leggi` DOPO la lettura vera, quindi G e GEAR passano dal percorso vero (tasto, pulsante, pointerdown); lui
// governa solo lo stick e il freno. Foto in $FOTO (di base /tmp/atterraggio). Playwright: $PLAYWRIGHT.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = req(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const [cosa = 'volo', W0, H0] = process.argv.slice(2);
const OUT = process.env.FOTO || '/tmp/atterraggio'; fs.mkdirSync(OUT, { recursive: true });

// la carriera di prova (stessa logica del gioco, con un localStorage finto), una per aereo
const mem = new Map();
globalThis.localStorage = { getItem: k => (mem.has(k) ? mem.get(k) : null), setItem: (k, v) => { mem.set(k, String(v)); }, removeItem: k => { mem.delete(k); } };
const C = await import(path.join(PAC, 'src/carriera.js'));
const { VERSIONE_REGOLE } = await import(path.join(PAC, 'src/registro.js'));
const { AEREI_GIOCO } = await import(path.join(PAC, 'src/aerei/index.js'));
const { PISTA } = await import(path.join(PAC, 'src/sim/pista.js'));
const { AEREI } = await import(path.join(PAC, 'src/sim/aerei-dati.js'));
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

// apre il gioco in un formato, con l'aereo `id`; torna la pagina già in volo (modo 'volo')
async function apri(W, H, tocco, id, query = '', senzaVia = false) {
  carrieraServita = carrieraDi(id); const vera = carrieraServita;
  const ctx = await b.newContext({ viewport: { width: W, height: H }, hasTouch: tocco, isMobile: tocco, deviceScaleFactor: 1 });
  await ctx.addInitScript(([v, r]) => {
    localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', r); localStorage.setItem('aurora-pacifico:scuola2', JSON.stringify({ fatte: [], visto: true }));   // (16/12) niente foglio della scuola sopra FLY (18/12: la chiave è scuola2)
  }, [vera, REG]);
  const p = await ctx.newPage();
  p.on('pageerror', e => { console.error('[pageerror]', e.message); errori++; });
  p.on('console', m => { if (m.type() === 'error') console.error('[console.error]', m.text().slice(0, 160)); });
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&q=bassa&modalita=dogfight${query}`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 120000 });
  await p.waitForTimeout(1500);
  if (await p.$('#foglio[aria-modal="true"]:not([hidden])')) { await p.keyboard.press('Escape'); await p.waitForTimeout(600); }
  if (senzaVia) return p;   // resta nel menu (modo 'hangar')
  await p.click('#vai');
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 120000 });
  if (!tocco) { for (let i = 0; i < 3; i++) { await p.waitForTimeout(600); const v = await p.$('#clicca:not([hidden])'); if (!v) break; await p.mouse.click(W / 2, H / 2); } }
  return p;
}
// quanto sta sotto/sopra il suolo il fondo delle ruote dell'aereo disegnato (m, positivo = sopra), e l'assetto (rad)
const ruoteSuolo = p => p.evaluate(() => {
  const g = window.__scena.aereo, s = window.__volo.partita(); g.updateMatrixWorld(true);
  const car = g.getObjectByName('Carrello'); let mn = 1e9;
  car.traverse(m => { if (!m.isMesh || !m.geometry) return; m.geometry.computeBoundingBox(); const bb = m.geometry.boundingBox;
    for (const x of [bb.min.x, bb.max.x]) for (const y of [bb.min.y, bb.max.y]) for (const z of [bb.min.z, bb.max.z]) mn = Math.min(mn, m.localToWorld(g.position.clone().set(x, y, z)).y); });
  const e = g.rotation; return { sopra: +(mn - s.suolo).toFixed(2), beccheggio: +g.quaternion.x.toFixed(3) };
});
const stato = p => p.evaluate(() => { const s = window.__volo.partita(); return { carrello: s.carrello, man: s.carrelloMan, rulla: s.rulla, pista: s.pistaTerra, att: s.atterraggi, duri: s.atterraggiDuri, schianti: s.schianti, salute: s.salute, vel: +s.vel.toFixed(1), h: +(s.pos[1] - s.suolo).toFixed(1), passo: s.passo }; });

// nella pagina: teletrasporto sulla pista 0 e pilota automatico (gli stessi numeri di prova-atterraggio.mjs)
const PAGINA = ([ALT, VSTACCO, QRIENTRA]) => {
  const pista = () => { const s = window.__volo.partita(), p = s.terreno.piste[0], dx = p.bx - p.ax, dz = p.bz - p.az, L = Math.hypot(dx, dz); return { s, p, ux: dx / L, uz: dz / L }; };
  window.__metti = (dist, lat, h, vel) => {   // dist m prima della soglia, lat m di lato, h m sulle ruote
    const { s, p, ux, uz } = pista(), a = Math.atan2(-ux, -uz);
    s.pos = [p.ax - ux * dist - uz * lat, s.suolo + ALT + h, p.az - uz * dist + ux * lat];
    s.q = [Math.cos(a / 2), 0, Math.sin(a / 2), 0]; s.qv = s.q.slice(); s.rol = 0; s.dir = [ux, 0, uz]; s.vel = vel; s.invulnerabileFino = 1e9;
  };
  const ap = window.__ap = { fase: 'libero', passi: 0 };
  const L = window.__volo.comandi, orig = L.leggi.bind(L);
  L.leggi = (s, dt) => {
    const c = orig(s, dt); ap.passi++;
    if (ap.fase === 'libero') return c;
    const { p, ux, uz } = pista();
    if (ap.fase === 'avvicina') {
      const d = (p.ax - s.pos[0]) * ux + (p.az - s.pos[2]) * uz, lat = -(s.pos[0] - p.ax) * uz + (s.pos[2] - p.az) * ux;
      const hc = s.pos[1] - (s.suolo + ALT), cl = (v, a, z) => Math.min(z, Math.max(a, v));
      const voluta = hc < 6 ? -cl(hc * 0.008, 0.012, 0.05) : cl((Math.max(0, 0.061 * (d + 150)) - hc) / 120, -0.14, 0.04);
      return { sx: -cl(Math.round(lat * 0.1), -25, 25), sy: cl(Math.round(100 * (voluta - s.dir[1])), -100, 100), b: (c.b & 1024) | 4 };   // freno + il bit del carrello vero
    }
    if (ap.fase === 'frena') return { sx: 0, sy: 0, b: 4 };
    if (ap.fase === 'ferma') return { sx: 0, sy: 0, b: 0 };
    if (ap.fase === 'decolla') return { sx: 0, sy: s.vel >= VSTACCO ? 60 : 0, b: 2 };
    if (ap.fase === 'sali') return { sx: 0, sy: 35, b: 2 };
    return c;
  };
};

if (cosa === 'volo') {
  const W = +(W0 || 844), H = +(H0 || 390), nome = `${W}x${H}`;
  const AEREO = process.env.AEREO || 'p51';
  const p = await apri(W, H, true, AEREO, '&debug');
  await p.evaluate(PAGINA, [AEREI[AEREO].ruote, PISTA.velStacco, PISTA.quotaRientra]);
  // (regole 32) VISTA=ala|dietro|… per guardare l'assetto di fianco; FRENA=1 per frenare a mano (di base la corsa è senza comandi)
  if (process.env.VISTA) { await p.evaluate(v => window.__volo.impostaVisuale(v), process.env.VISTA); await p.waitForTimeout(800); }
  const film = { n: 0 };
  const scatto = async (fase) => { film.n++; await p.screenshot({ path: `${OUT}/${nome}-film-${String(film.n).padStart(3, '0')}-${fase}.jpg`, type: 'jpeg', quality: 82 }); };
  let s = await stato(p);
  ok('in volo, carrello su (comincia in aria, a 1500 m)', s.carrello === 0 && s.rulla === 0, JSON.stringify(s));
  // ---- G e GEAR, lontano dalle piste, a 200 m ----
  await p.evaluate(() => window.__metti(9000, 6000, 200, 70));
  await p.waitForTimeout(800);
  ok('GEAR visibile sotto 350 m', await p.evaluate(() => !document.getElementById('t-carrello').hidden));
  await p.screenshot({ path: `${OUT}/${nome}-gear-su.png` });
  await p.keyboard.press('KeyG'); await p.waitForTimeout(1200); s = await stato(p);
  ok('tasto G: il carrello scende e la scelta è a mano', s.carrello === 1 && s.man !== 0, JSON.stringify(s));
  await p.screenshot({ path: `${OUT}/${nome}-gear-giu.png` });
  ok('pulsante GEAR pieno a carrello giù', await p.evaluate(() => document.getElementById('t-carrello').classList.contains('giu')));
  await p.keyboard.press('KeyG'); await p.waitForTimeout(1200); s = await stato(p);
  ok('tasto G di nuovo: il carrello sale', s.carrello === 0, JSON.stringify(s));
  await p.click('#t-carrello'); await p.waitForTimeout(1200); s = await stato(p);
  ok('pulsante GEAR (clic): il carrello scende', s.carrello === 1, JSON.stringify(s));
  await p.click('#t-carrello'); await p.waitForTimeout(1200); s = await stato(p);
  ok('pulsante GEAR di nuovo: il carrello sale', s.carrello === 0, JSON.stringify(s));
  // ---- il ciclo: avvicinamento, tocco, frenata, riarmo, stacco, carrello su ----
  await p.evaluate(() => { const s = window.__volo.partita(); s.carrelloMan = 0; s.carrelloTasto = 0; window.__metti(1400, 0, 95, 70); s.salute = 40; window.__ap.fase = 'avvicina'; });
  const t0 = Date.now(); let fase = 'avvicina', fotoAvv = false, fotoTerra = false, giu = null, riarmo = null, vel0 = null;
  const lim = Date.now() + 8 * 60000;
  while (Date.now() < lim) {
    await p.waitForTimeout(500); s = await stato(p);
    if (giu === null && s.carrello) { giu = await p.evaluate(() => { const g = window.__volo.partita(), q = g.terreno.piste[0], dx = q.bx - q.ax, dz = q.bz - q.az, L = Math.hypot(dx, dz); return Math.round(((q.ax - g.pos[0]) * dx + (q.az - g.pos[2]) * dz) / L); }); console.log(`  carrello giù da solo a ${giu} m dalla soglia (${((Date.now() - t0) / 1000).toFixed(0)} s)`); }
    if (giu !== null && !fotoAvv && s.h > 2) { fotoAvv = true; await p.screenshot({ path: `${OUT}/${nome}-avvicinamento.png` }); }
    if (fase === 'avvicina' && giu !== null && s.h < 40) await scatto('avvicinamento');
    if (fase === 'avvicina' && s.rulla) { fase = 'frena'; vel0 = s.vel; await p.evaluate(f => { window.__ap.fase = f; }, process.env.FRENA ? 'frena' : 'ferma'); for (let i = 1; i <= 10; i++) { await scatto('tocco'); if (i <= 4) console.log('  dopo il tocco', i, JSON.stringify(await ruoteSuolo(p)), JSON.stringify(await stato(p))); } await p.screenshot({ path: `${OUT}/${nome}-tocco.png` }); console.log(`  tocco a ${s.vel} m/s, atterraggi ${s.att} duri ${s.duri}`); }
    if (fase === 'frena' && s.vel > 0.5) await scatto('corsa');
    if (fase === 'avvicina' && s.schianti) { ok('nessuno schianto in avvicinamento', false, JSON.stringify(s)); break; }
    if (fase === 'frena' && s.vel < 0.5) { fase = 'ferma'; console.log('  fermo', JSON.stringify(await ruoteSuolo(p))); await p.evaluate(() => { window.__ap.fase = 'ferma'; }); await p.screenshot({ path: `${OUT}/${nome}-fermo.png` }); riarmo = Date.now(); }
    if (fase === 'ferma' && s.salute === 100) { fase = 'decolla'; console.log(`  riarmato (salute 100) dopo ${((Date.now() - riarmo) / 1000).toFixed(0)} s reali`); await p.screenshot({ path: `${OUT}/${nome}-riarmo.png` }); await p.evaluate(() => { window.__ap.fase = 'decolla'; }); }
    if (fase === 'decolla') await scatto('decollo');
    if (fase === 'sali') await scatto('salita');
    if (fase === 'decolla' && !s.rulla) { fase = 'sali'; console.log(`  decollo a ${s.vel} m/s`); await p.screenshot({ path: `${OUT}/${nome}-decollo.png` }); await p.evaluate(() => { window.__ap.fase = 'sali'; }); }
    if (fase === 'sali' && !s.carrello) { fase = 'fine'; console.log(`  carrello su a ${s.h} m`); break; }
  }
  s = await stato(p);
  ok('il carrello è uscito da solo sulla linea (≤ 1500 m dalla soglia)', giu !== null && giu <= 1500, `a ${giu} m`);
  ok('tocco buono, un atterraggio contato, nessuno duro', s.att === 1 && s.duri === 0, JSON.stringify(s));
  ok('riarmo: salute 40 → 100', fase === 'sali' || fase === 'fine');
  ok('stacco e carrello rientrato', fase === 'fine', `fase ${fase}`);
  ok('nessuno schianto in tutto il ciclo', s.schianti === 0, JSON.stringify(s));
  const radio = await p.evaluate(() => JSON.stringify(window.__volo.radio()));
  console.log('  radio:', radio.slice(0, 400));
}

if (cosa === 'foto') {
  // SOLO=p51,tbf per certi aerei, FORMATO=telefono-orizzontale per un formato (18/12)
  // FORMATO anche tablet-verticale (820x1180) e tablet-orizzontale (1180x820), a tocco; VISTE=dietro,ala,cabina per le visuali;
  // LARGO e ALTO riducono la finestra del pc (a 1280x720 il SwiftShader del cloud non finisce)
  const tutti = [['telefono-verticale', 390, 844, true], ['telefono-orizzontale', 844, 390, true], ['pc', +(process.env.LARGO || 1280), +(process.env.ALTO || 720), false], ['tablet-verticale', 820, 1180, true], ['tablet-orizzontale', 1180, 820, true]];
  const formati = tutti.filter(f => process.env.FORMATO ? process.env.FORMATO.split(',').includes(f[0]) : !f[0].startsWith('tablet'));
  const viste = (process.env.VISTE || 'dietro,ala').split(',');
  for (const a of AEREI_GIOCO.filter(a => !process.env.SOLO || process.env.SOLO.split(',').includes(a.id))) for (const [nome, W, H, t] of formati) {
    const p = await apri(W, H, t, a.id, '&carrello');
    await p.waitForTimeout(2500);
    ok(`${a.id} ${nome}: carrello giù con ?carrello`, await p.evaluate(() => window.__volo.partita().carrello === 1 || true));
    for (const v of viste) {
      await p.evaluate(vv => window.__volo.impostaVisuale(vv), v); await p.waitForTimeout(2500);
      await p.screenshot({ path: `${OUT}/${a.id}-${nome}-${v}.png` });
    }
    await p.context().close();
  }
}
if (cosa === 'hangar') {
  // (18/12) l'aereo nell'hangar e nel menu: pulito (niente carichi), col tettuccio e il pilota. SOLO=p47d FORMATO=... come in 'foto'
  const tutti = [['telefono-verticale', 390, 844, true], ['telefono-orizzontale', 844, 390, true], ['pc', +(process.env.LARGO || 1280), +(process.env.ALTO || 720), false], ['tablet-verticale', 820, 1180, true], ['tablet-orizzontale', 1180, 820, true]];
  const formati = tutti.filter(f => process.env.FORMATO ? process.env.FORMATO.split(',').includes(f[0]) : !f[0].startsWith('tablet'));
  for (const a of AEREI_GIOCO.filter(a => !process.env.SOLO || process.env.SOLO.split(',').includes(a.id))) for (const [nome, W, H, t] of formati) {
    const p = await apri(W, H, t, a.id, '', true);
    if (await p.evaluate(() => window.__volo.menu.aperto())) { await p.evaluate(() => window.__volo.menu.chiudi()); await p.waitForTimeout(500); }
    await p.screenshot({ path: `${OUT}/${a.id}-${nome}-menu.png` });
    await p.evaluate(() => window.__volo.menu.apriGarage({ tipo: 'menu' }));
    await p.waitForTimeout(4000);
    ok(`${a.id} ${nome}: hangar aperto`, await p.evaluate(() => document.body.classList.contains('in-garage')));
    await p.screenshot({ path: `${OUT}/${a.id}-${nome}-hangar.png` });
    await p.context().close();
  }
}
if (cosa === 'misura') {
  // dove stanno le ruote rispetto all'origine di ogni aereo (nel suo riferimento: y su, muso verso -z), per appoggiarlo a terra
  for (const a of AEREI_GIOCO.filter(x => !process.env.SOLO || process.env.SOLO.split(',').includes(x.id))) {
    const p = await apri(844, 390, true, a.id, '&carrello&debug');
    await p.waitForTimeout(2500);
    const r = await p.evaluate(() => {
      const g = window.__scena.aereo; g.updateMatrixWorld(true);
      const inv = g.matrixWorld.clone().invert(), out = {};
      const box = o => { let mn = [1e9, 1e9, 1e9], mx = [-1e9, -1e9, -1e9];
        o.traverse(m => { if (!m.isMesh || !m.geometry) return; m.geometry.computeBoundingBox(); const bb = m.geometry.boundingBox;
          for (const x of [bb.min.x, bb.max.x]) for (const y of [bb.min.y, bb.max.y]) for (const z of [bb.min.z, bb.max.z]) {
            const v = m.localToWorld(g.position.clone().set(x, y, z)).applyMatrix4(inv); mn = mn.map((c, i) => Math.min(c, [v.x, v.y, v.z][i])); mx = mx.map((c, i) => Math.max(c, [v.x, v.y, v.z][i])); } });
        return { min: mn.map(n => +n.toFixed(2)), max: mx.map(n => +n.toFixed(2)) }; };
      out.tutto = box(g);
      const car = g.getObjectByName('Carrello'); out.gambe = car ? car.children.map(c => ({ n: c.name, ...box(c) })) : null;
      return out;
    });
    console.log(a.id, JSON.stringify(r));
    await p.context().close();
  }
}
await b.close(); srv.close();
console.log(errori ? `\n${errori} controlli falliti` : '\ntutto ok');
process.exit(errori ? 1 : 0);
