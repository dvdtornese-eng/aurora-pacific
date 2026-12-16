// Foto delle isole e delle basi (16/12): prima/dopo. Dopo la build di Vite: FOTO=/tmp/basi node strumenti/foto-basi-browser.mjs [prefisso] [qualita]
// governa solo lo stick e il freno. Foto in $FOTO (di base /tmp/basi). Playwright: $PLAYWRIGHT.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = req(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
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
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 300000 });
  await p.waitForTimeout(1500);
  for (let k = 0; k < 8 && await p.$('#foglio[aria-modal="true"]:not([hidden])'); k++) { const no = await p.$('#scuola-dopo'); if (no) await no.click(); else await p.keyboard.press('Escape'); await p.waitForTimeout(700); }   // il foglio può arrivare in ritardo
  for (let k = 0; k < 10; k++) {   // il foglio della scuola può arrivare proprio ora: si chiude e si riprova
    const no = await p.$('#scuola-dopo'); if (no && await no.isVisible()) await no.click({ timeout: 3000 }).catch(() => {});
    if (await p.click('#vai', { timeout: 2500 }).then(() => true, () => false)) break;
  }
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 300000 });
  if (!tocco) { for (let i = 0; i < 3; i++) { await p.waitForTimeout(600); const v = await p.$('#clicca:not([hidden])'); if (!v) break; await p.mouse.click(W / 2, H / 2); } }
  return p;
}
const PRE = process.argv[2] || 'x';
const TEA = `&teatro=${process.env.TEATRO || 0}&scenario=1&ora=${process.env.ORA || 10}&meteo=0`;   // sempre lo stesso mondo, se no le coordinate cambiano
const p = await apri(1280, 720, false, 'p51', `&debug${TEA}`);
await p.evaluate(() => { const s = window.__volo.partita(); s.invulnerabileFino = 1e9; s.vel = 0; });
// i centri dei gruppi di hangar delle due basi (nemica: x > 3000)
const B = await p.evaluate(() => {
  const l = window.__scena.edifici().filter(e => e.h === 14), med = f => { const a = l.filter(f); return { x: a.reduce((t, e) => t + e.x, 0) / a.length, z: a.reduce((t, e) => t + e.z, 0) / a.length, y: a[0].y, n: a.length }; };
  return { est: med(e => e.x < 1000 && e.x !== 130), nem: med(e => e.x > 2000), tutti: l.map(e => [Math.round(e.x), Math.round(e.z)]) };
});
console.log(JSON.stringify(B));
const ferma = (pos, mira, fov = 55) => p.evaluate(a => window.__scena.cinepresa(a), { pos, mira, fov });
const COST = process.env.COSTA ? JSON.parse(process.env.COSTA) : await p.evaluate(() => {   // due punti di costa: uno di Eastern Island (x < 1000), uno della base nemica, con il verso del mare
  const r = window.__scena.scena.getObjectByName('risacca'), pos = r.geometry.attributes.position, tra = r.geometry.attributes.traverso, out = {};
  for (let i = 0; i < pos.count; i += 3) {
    const x = pos.getX(i), z = pos.getZ(i), k = x > 2000 ? 'nem' : (x < 1000 && x > -400 ? 'est' : null);
    if (k && !out[k]) out[k] = [x, z, pos.getX(i + 2) - x, pos.getZ(i + 2) - z];   // vertice a terra e direzione verso il largo
  }
  return out;
});
console.log("COSTA=" + JSON.stringify(COST));
const costaDi = (c, d, h) => { const l = Math.hypot(c[2], c[3]) || 1; return [[c[0] + c[2] / l * d, h, c[1] + c[3] / l * d], [c[0] - c[2] / l * 25, 0.5, c[1] - c[3] / l * 25]]; };
const H = process.env.TEATRO ? await p.evaluate(() => window.__scena.edifici().filter(e => e.h === 14 && e.x < 1500).slice(0, 3).map(e => [e.x, e.z])) : null;
const PT = await p.evaluate(() => { const q = window.__volo.partita().terreno.piste[3], L = Math.hypot(q.bx - q.ax, q.bz - q.az); return { ax: q.ax, az: q.az, ux: (q.bx - q.ax) / L, uz: (q.bz - q.az) / L, cx: (q.ax + q.bx) / 2, cz: (q.az + q.bz) / 2 }; });
const SCATTI = H ? [
  ['hangar-vicino', [H[0][0] - 70, 17, H[0][1] + 60], [H[0][0], 6, H[0][1]]],
  ['hangar-alto', [H[0][0] - 240, 90, H[0][1] + 220], [H[0][0], 4, H[0][1]]],
  ['riva', ...costaDi(COST.est, 55, 14)], ['riva-bassa', ...costaDi(COST.est, 28, 4)],
] : [
  ['hangar-vicino', [-135, 17, 45], [-67, 6, -13]],
  ['hangar-alto', [-300, 90, 230], [-67, 4, -13]],
  ['nemica-vicino', [4728, 18, -364], [4808, 6, -444]],
  ['nemica-alto', [4500, 110, -150], [4700, 4, -480]],
  ['pista-terra', [PT.ax - PT.ux * 60, 9, PT.az - PT.uz * 60], [PT.cx, 3, PT.cz]],
  ['pista-terra-alta', [PT.ax - PT.ux * 90 + PT.uz * 30, 70, PT.az - PT.uz * 90 - PT.ux * 30], [PT.cx, 2, PT.cz]],
  ['riva-palme', ...costaDi(COST.est, 70, 7)],
  ['vicino-palme', ...costaDi(COST.est, 45, 6)],
  ['vicino-scogli', ...costaDi(COST.est, 30, 4)],
  ['vicino-scogli-nem', ...costaDi(COST.nem, 32, 4)],
  ['vicino-pista', [PT.ax + PT.ux * 30 + PT.uz * 6, 3.2, PT.az + PT.uz * 30 - PT.ux * 6], [PT.ax + PT.ux * 80, 2.3, PT.az + PT.uz * 80]],
  ['riva-nem-bassa', ...costaDi(COST.nem, 35, 5)],
  ['riva-est', ...costaDi(COST.est, 55, 14)],
  ['riva-est-bassa', ...costaDi(COST.est, 28, 4)],
  ['riva-nem', ...costaDi(COST.nem, 60, 16)],
];
const solo = process.env.SOLO ? process.env.SOLO.split(',') : null;
const [BX, BZ] = H ? H[0] : [-67, -13];
const scatta = async (n, pos, mira) => { await ferma(pos, mira); await p.waitForTimeout(2200); await p.screenshot({ path: `${OUT}/${PRE}-${n}.png` }); console.log('foto', n); };
for (const [n, pos, mira] of SCATTI) if (!solo || solo.includes(n)) await scatta(n, pos, mira);
if (!solo || solo.includes('traffico')) {   // un soldato e un mezzo: la camera si mette a 14 m da loro
  const T = await p.evaluate(() => { const g = window.__scena.traffico(), r = {}; g.children.forEach((im, k) => { const e = im.instanceMatrix.array; r[k] = [e[12], e[13], e[14], im.count]; }); return r; });
  console.log('TRAFFICO', JSON.stringify(T));
  for (const k of Object.keys(T)) await scatta('traffico' + k, [T[k][0] - 12, T[k][1] + 5, T[k][2] + 12], [T[k][0], T[k][1] + 1, T[k][2]]);
}
if (!solo || solo.includes('relitti')) {   // i relitti: uno per tipo, da 35 m
  const R = await p.evaluate(() => { const m = window.__scena.scena.getObjectByName('relitti'); if (!m || !m.geometry) return null; const b = m.geometry.boundingBox || (m.geometry.computeBoundingBox(), m.geometry.boundingBox); const per = {}; for (const e of m.userData.elenco) if (!per[e.tipo]) per[e.tipo] = e; return { tris: m.geometry.attributes.position.count / 3, quanti: m.userData.quanti, per }; });
  console.log('RELITTI', JSON.stringify(R));
  if (R) for (const [n, e] of Object.entries(R.per)) await scatta('relitto-' + n, [e.x - 28, Math.max(e.y, 0) + 9, e.z + 30], [e.x, Math.max(e.y, 0) + 1, e.z]);
}
if (!solo || solo.includes('terreno')) {   // sentieri, crateri coperti d'erba, sacchi lungo le piste (16/12)
  const T = await p.evaluate(() => { let d = null; window.__scena.scena.traverse(o => { if (o.userData && o.userData.dettagli) d = o.userData.dettagli; }); if (!d) return null; const y = (a, f) => a.find(f); return { n: [d.sentieri.length, d.crateri.length, d.sacchi.length], sac: y(d.sacchi, e => e.sq !== 1 && e.x < 1000) || d.sacchi[0], cra: y(d.crateri, e => e.x < 1000) || d.crateri[0], sen: y(d.sentieri, e => e.x < 1000) || d.sentieri[0] }; });
  console.log('TERRENO', JSON.stringify(T));
  if (T) for (const [n, e] of [['sacchi', T.sac], ['cratere', T.cra], ['sentiero', T.sen]]) if (e) await scatta('terreno-' + n, [e.x - 22, 14, e.z + 22], [e.x, 0, e.z]);
}
if (!solo || solo.includes('vita')) {   // bandiere, fumo e luci (16/12): uno per tipo e squadra; con ORA=22 le luci di notte
  const V = await p.evaluate(() => { const t = window.__scena.traffico(); const m = t && t.userData.vita; if (!m) return null; const per = {}; for (const e of m.userData.elenco) { const k = e.tipo + (e.x > 2000 ? '-nem' : '-est'); if (!per[k]) per[k] = e; } return { n: m.userData.elementi, tris: m.geometry.attributes.position.count / 3, per }; });
  console.log('VITA', JSON.stringify(V));
  if (V) for (const [n, e] of Object.entries(V.per)) await scatta('vita-' + n, [e.x - 24, e.y + (n.startsWith('fumo') ? 12 : n.startsWith('luce') ? 14 : 3), e.z + 26], [e.x, e.y + (n.startsWith('fumo') ? 14 : 0), e.z]);
}
if (!solo || solo.includes('difese')) {   // reti mimetiche, bunker e trincee: prima e dopo le bombe
  const D = await p.evaluate(() => { const l = window.__scena.edifici(); const f = (r, h) => l.find(e => e.r === r && e.h === h && e.x < 1500); return { rete: f(5, 3), bunker: f(6, 3.4), trincea: f(15, 1.1) }; });
  console.log('DIFESE', JSON.stringify(D));
  for (const [n, e] of Object.entries(D)) if (e) await scatta('difesa-' + n, [e.x - 30, e.y + 11, e.z + 30], [e.x, e.y + 1, e.z]);
  await p.evaluate(D => { const l = []; for (const e of Object.values(D)) if (e) l.push({ tipo: 'bomba', x: e.x, y: e.y, z: e.z }); window.__volo.lampi(l); }, D);
  await p.waitForTimeout(3000);
  for (const [n, e] of Object.entries(D)) if (e) await scatta('difesa-' + n + '-dopo', [e.x - 30, e.y + 11, e.z + 30], [e.x, e.y + 1, e.z]);
}
// l'attacco: sei bombe sul gruppo di hangar, poi si guarda dopo qualche secondo
if (!solo || solo.includes('bombe')) {
  await p.evaluate(([BX, BZ]) => { const l = []; for (let k = 0; k < 7; k++) l.push({ tipo: 'bomba', x: BX + (k - 3) * 30 + (k % 2) * 9, y: 5, z: BZ + ((k * 37) % 50) - 25 }); window.__volo.lampi(l); }, [BX, BZ]);
  await p.waitForTimeout(6000);
  await scatta('bombe-vicino', [BX - 80, 24, BZ + 60], [BX, 4, BZ]);
  await scatta('bombe-alto', [BX - 230, 90, BZ + 240], [BX, 4, BZ]);
  await p.waitForTimeout(25000);
  await scatta('bombe-dopo30s', [BX - 80, 30, BZ + 70], [BX, 4, BZ]);
  await scatta('crateri-alto', [BX, 130, BZ + 60], [BX, 0, BZ]);
}
await b.close(); srv.close(); process.exit(errori ? 1 : 0);
