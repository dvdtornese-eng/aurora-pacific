// Foto del mondo 3D (17/12): isole, erba, navi, prima/dopo. Dopo la build di Vite: FOTO=/tmp/mondo node strumenti/foto-mondo-browser.mjs [prefisso] [qualita]
// governa solo lo stick e il freno. Foto in $FOTO (di base /tmp/mondo). Playwright: $PLAYWRIGHT.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = req(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = process.env.DIST || path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const [cosa = 'volo', W0, H0] = process.argv.slice(2);
const OUT = process.env.FOTO || '/tmp/basi'; fs.mkdirSync(OUT, { recursive: true });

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
async function apri(W, H, tocco, id, query = '') {
  carrieraServita = carrieraDi(id); const vera = carrieraServita;
  const ctx = await b.newContext({ viewport: { width: W, height: H }, hasTouch: tocco, isMobile: tocco, deviceScaleFactor: 1 });
  await ctx.addInitScript(([v, r]) => {
    localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', r); localStorage.setItem('aurora-pacifico:scuola', JSON.stringify({ fatte: [], visto: true }));   // (16/12) niente foglio della scuola sopra FLY
  }, [vera, REG]);
  const p = await ctx.newPage();
  p.on('pageerror', e => { console.error('[pageerror]', e.message); errori++; });
  p.on('console', m => { if (m.type() === 'error') console.error('[console.error]', m.text().slice(0, 160)); });
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&test=1&q=${process.env.QUAL || "bassa"}&modalita=dogfight${query}`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 900000 });
  await p.waitForTimeout(1500);
  for (let k = 0; k < 8 && await p.$('#foglio[aria-modal="true"]:not([hidden])'); k++) { const no = await p.$('#scuola-dopo'); if (no) await no.click(); else await p.keyboard.press('Escape'); await p.waitForTimeout(700); }   // il foglio può arrivare in ritardo
  for (let k = 0; k < 10; k++) {   // il foglio della scuola può arrivare proprio ora: si chiude e si riprova
    const no = await p.$('#scuola-dopo'); if (no && await no.isVisible()) await no.click({ timeout: 3000 }).catch(() => {});
    if (await p.click('#vai', { timeout: 2500 }).then(() => true, () => false)) break;
  }
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 900000 });
  if (!tocco) { for (let i = 0; i < 3; i++) { await p.waitForTimeout(600); const v = await p.$('#clicca:not([hidden])'); if (!v) break; await p.mouse.click(W / 2, H / 2); } }
  return p;
}
const PRE = process.argv[2] || 'x';
const TEA = process.env.TEA ?? `&teatro=${process.env.TEATRO || 0}&scenario=1&ora=${process.env.ORA || 10}&meteo=0`;   // sempre lo stesso mondo, se no le coordinate cambiano
const p = await apri(+(process.env.LARGO || 1280), +(process.env.ALTO || 720), false, 'p51', `&debug${TEA}`);
await p.evaluate(v => { const s = window.__volo.partita(); s.invulnerabileFino = 1e9; if (!v) s.vel = 0; }, !!process.env.VIVO);
await p.evaluate(v => { const s = window.__volo.partita(); s.invulnerabileFino = 1e9; if (!v) s.vel = 0; }, !!process.env.VIVO);
// i centri dei gruppi di hangar delle due basi (nemica: x > 3000)
const B = await p.evaluate(() => {
  const l = window.__scena.edifici().filter(e => e.h === 14), med = f => { const a = l.filter(f); return { x: a.reduce((t, e) => t + e.x, 0) / a.length, z: a.reduce((t, e) => t + e.z, 0) / a.length, y: a[0].y, n: a.length }; };
  return { est: med(e => e.x < 1000 && e.x !== 130), nem: med(e => e.x > 2000), tutti: l.map(e => [Math.round(e.x), Math.round(e.z)]) };
});
console.log(JSON.stringify(B));
const ferma = (pos, mira, fov = 55) => p.evaluate(a => window.__scena.cinepresa(a), { pos, mira, fov });
// luminosità, contrasto e colore del terzo centrale basso dell'immagine (mare/isole), 0..1
const misura = async buf => p.evaluate(async b64 => {
  const im = await createImageBitmap(await (await fetch('data:image/png;base64,' + b64)).blob()), c = new OffscreenCanvas(im.width, im.height), x = c.getContext('2d');
  x.drawImage(im, 0, 0); const w = im.width, h = im.height, d = x.getImageData(w * 0.2, h * 0.55, w * 0.6, h * 0.4).data;
  let n = 0, s = 0, s2 = 0, sat = 0, bianchi = 0;
  for (let i = 0; i < d.length; i += 16) { const r = d[i] / 255, g = d[i + 1] / 255, bl = d[i + 2] / 255, y = 0.2126 * r + 0.7152 * g + 0.0722 * bl, mx = Math.max(r, g, bl), mn = Math.min(r, g, bl);
    n++; s += y; s2 += y * y; sat += mx ? (mx - mn) / mx : 0; if (y > 0.92) bianchi++; }
  const m = s / n; return { luma: m, dev: Math.sqrt(Math.max(0, s2 / n - m * m)), sat: sat / n, bianchi: bianchi / n };
}, buf.toString('base64'));
const MISURE = {};
const scatta = async (n, pos, mira, fov) => { await ferma(pos, mira, fov); await p.waitForTimeout(2200); const buf = await p.screenshot({ path: `${OUT}/${PRE}-${n}.png` }); MISURE[n] = await misura(buf); console.log('foto', n, JSON.stringify(MISURE[n])); };
const solo = process.env.SOLO ? process.env.SOLO.split(',') : null, vuole = k => !solo || solo.includes(k);
// ---- navi: una per tipo, di fianco (a 1,1 volte la lunghezza) e da vicino sul ponte
const navi = await p.evaluate(() => window.__volo.partita().navi.map((n, i) => [i, n.tipo, n.squadra, n.x, n.z, n.fx, n.fz]));
console.log('NAVI', JSON.stringify(navi));
if (vuole('navi')) {
  const visti = new Set();
  for (const [i, tipo, sq, x, z, fx, fz] of navi) {
    const k = tipo + '-' + sq; if (visti.has(k)) continue; visti.add(k);
    const L = [250, 190, 130, 120, 100][Math.min(4, tipo)] || 150;
    const dx = -fz, dz = fx;   // a dritta
    await scatta(`nave${k}-fianco`, [x + dx * L * 0.9, 45, z + dz * L * 0.9], [x, 12, z], 50);
    await scatta(`nave${k}-alto`, [x + dx * L * 0.35 - fx * L * 0.3, 85, z + dz * L * 0.35 - fz * L * 0.3], [x, 8, z], 55);
  }
}
// ---- terreno: l'isola vera (Eastern, x<1000) da quota di volo, da vicino, da lontano (isole sullo sfondo)
if (vuole('terreno')) {
  const SC = [['volo-100', [-900, 110, 700], [-100, 0, -100]], ['volo-60', [-500, 60, 420], [-120, 0, -60]], ['basso-25', [-330, 22, 160], [-150, 2, -40]], ['erba-8', [-300, 9, 120], [-200, 2, 40]],
    ['lontano', [-1800, 150, 1500], [4000, 100, -300]], ['monti', [3400, 140, 700], [4700, 120, -400]],
    ...(process.env.TEATRO === '1' ? [['interno', [0, 70, -700], [450, 60, -1250]], ['sand', [-3600, 90, 350], [-4350, 60, -150]]] : [])];   // giungla: dentro l'isola, sul monte
  for (const [n, pos, mira] of SC) await scatta('terra-' + n, pos, mira, 60);
}
if (vuole('base')) {   // la portaerei amica della laguna: da fianco, dall'alto, da vicino sul ponte
  const N = await p.evaluate(() => window.__scena.nave());
  console.log('NAVE', JSON.stringify(N));
  const fx = -Math.sin(N.psi), fz = -Math.cos(N.psi), dx = -fz, dz = fx, Q = N.q;
  await scatta('base-fianco', [N.x + dx * 200, 40, N.z + dz * 200], [N.x, Q * 0.5, N.z], 50);
  await scatta('base-alto', [N.x + dx * 60 - fx * 60, 130, N.z + dz * 60 - fz * 60], [N.x, Q * 0.6, N.z], 60);
  await scatta('base-ponte', [N.x - fx * 140 + dx * 10, Q + 14, N.z - fz * 140 + dz * 10], [N.x + fx * 20, Q, N.z + fz * 20], 60);
  await scatta('base-isola', [N.x + dx * 70 + fx * 40, Q + 30, N.z + dz * 70 + fz * 40], [N.x + dx * 25, Q + 15, N.z + dz * 25], 60);
}
if (vuole('vivo')) {   // il gioco com'è, senza ritocchi: il fotogramma di chi gioca (Davide, 17/12: scena sbiadita)
  for (const t of [1, 4, 9]) { await p.waitForTimeout(t === 1 ? 1500 : 4000); await p.screenshot({ path: `${OUT}/${PRE}-vivo-${t}.png` }); console.log('foto vivo', t, JSON.stringify(await p.evaluate(() => { const s = window.__volo.partita(); return [s.pos.map(Math.round), window.__meteo && window.__meteo.stato ? window.__meteo.stato() : null]; }))); }
}
if (vuole('sole')) {   // contro il sole basso del mattino (screenshot di Davide, 17/12): camera a 1200 m, rotta 110°, giù di 6° e di 14°
  const A = [-700, 1200, -700], az = (+(process.env.ROTTA || 110)) * Math.PI / 180;
  for (const gi of [2, 8, 16]) { const dx = Math.sin(az), dz = -Math.cos(az), pt = gi * Math.PI / 180;
    await scatta('sole-giu' + gi, A, [A[0] + dx * 3000, A[1] - Math.tan(pt) * 3000, A[2] + dz * 3000], 60); }
  await p.waitForTimeout(500);
}
if (vuole('bruciato')) {   // il bruciato a terra dopo gli scoppi (17/12): 3 aerei schiantati e 4 scoppi vicini, poi l'isola da bassa quota
  await p.evaluate(() => { const L = [[-200, 5, 0, 1, 0.6, -0.8], [-240, 4, 30, 1, 0.9, 0.2], [-170, 4, -35, 1, -0.5, -0.85], [-215, 4, -15, 0], [-185, 4, 15, 0], [-260, 4, -5, 0], [-150, 4, 5, 0]];
    window.__scena.lampi(L.map(([x, y, z, a, fx, fz]) => ({ tipo: 'esplosione', x, y, z, aereo: a, fx, fz }))); });
  await scatta('bruciato-basso', [-330, 22, 160], [-200, 2, 0], 60);
  await scatta('bruciato-alto', [-120, 70, 140], [-210, 0, 0], 60);
  const q = await p.evaluate(() => window.__scena.scena.getObjectByName('crateri').userData.quanti());
  ok('bruciato: le chiazze ci sono nella scena (' + JSON.stringify(q) + ')', q.chiazze >= 5);
}
if (vuole('contrasto')) {   // CONTROLLO (17/12, scena sbiadita): da 1200 m, di mattina, il mare non deve essere un velo bianco
  const A = [-700, 1200, -700], az = 110 * Math.PI / 180;
  for (const gi of [8, 16]) { const dx = Math.sin(az), dz = -Math.cos(az), pt = gi * Math.PI / 180;
    await scatta('contrasto-giu' + gi, A, [A[0] + dx * 3000, A[1] - Math.tan(pt) * 3000, A[2] + dz * 3000], 60);
    const m = MISURE['contrasto-giu' + gi];
    ok(`contrasto giù ${gi}°: luminosità ≤ 0,72`, m.luma <= 0.72, m.luma.toFixed(2));
    ok(`contrasto giù ${gi}°: dev. standard ≥ 0,08`, m.dev >= 0.08, m.dev.toFixed(3));
    ok(`contrasto giù ${gi}°: pixel quasi bianchi ≤ 8%`, m.bianchi <= 0.08, (m.bianchi * 100).toFixed(1) + '%'); }
}
if (vuole('quote')) {   // CONTROLLO (17/12, mare di latte): da 300, 800, 1500 e 2500 m, mattina con nebbia al massimo, il mare non deve essere un velo
  const az = 110 * Math.PI / 180, dx = Math.sin(az), dz = -Math.cos(az);
  for (const Q of [300, 800, 1500, 2500]) for (const gi of [10, 20]) { const A = [-700, Q, -700], pt = gi * Math.PI / 180;
    await scatta(`quota${Q}-giu${gi}`, A, [A[0] + dx * 3000, A[1] - Math.tan(pt) * 3000, A[2] + dz * 3000], 60);
    const m = MISURE[`quota${Q}-giu${gi}`];
    ok(`${Q} m, giù ${gi}°: luminosità ≤ 0,72`, m.luma <= 0.72, m.luma.toFixed(2));
    ok(`${Q} m, giù ${gi}°: dev. standard ≥ 0,08`, m.dev >= 0.08, m.dev.toFixed(3));
    ok(`${Q} m, giù ${gi}°: pixel quasi bianchi ≤ 8%`, m.bianchi <= 0.08, (m.bianchi * 100).toFixed(1) + '%'); }
}
if (vuole('nube')) {   // CONTROLLO (17/12): dentro e accanto a un cumulo il mondo non diventa un muro bianco (≤ 8% pixel bianchi, luminosità ≤ 0,85)
  const L = await p.evaluate(() => window.__scena.nuvole().lista());
  const c = L.filter(n => n.famiglia === 'piccole').sort((a, b) => a.largo - b.largo)[3] || L[0];
  console.log('NUVOLA', JSON.stringify(c));
  const pt = [[`fuori-vicino`, c.x - c.largo * 0.9, c.y + c.alto * 0.4, c.z], [`fuori-lontano`, c.x - c.largo * 3, c.y + c.alto * 0.5, c.z], [`dentro`, c.x, c.y + c.alto * 0.4, c.z], [`sopra`, c.x - c.largo * 0.8, c.y + c.alto * 1.6, c.z]];
  for (const [n, x, y, z] of pt) {
    await scatta('nube-' + n, [x, y, z], [c.x + c.largo, c.y + c.alto * 0.3, c.z + 40], 60);
    const m = MISURE['nube-' + n];
    ok(`nube ${n}: luminosità ≤ 0,85`, m.luma <= 0.85, m.luma.toFixed(2));
    ok(`nube ${n}: pixel quasi bianchi ≤ 8%`, m.bianchi <= 0.08, (m.bianchi * 100).toFixed(1) + '%');
  }
}
await b.close(); process.exit(errori ? 1 : 0);
