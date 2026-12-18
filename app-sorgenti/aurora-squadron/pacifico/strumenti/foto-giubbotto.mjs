// Foto dell'interfaccia di Pacific (16/12): menu, hangar, loadout, mappa della campagna, briefing, debriefing, fine missione,
// nei tre formati. Uso: compilare il gioco, poi  FOTO=/tmp/prima node strumenti/foto-interfaccia.mjs  (SOLO=390 per un formato).
// Modello: prova-hangar-browser.mjs (sito finto con l'accesso fatto). Playwright: $PLAYWRIGHT.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = req(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const MISS = process.env.MISSIONE || 'convoy';
const OUT = process.env.FOTO || '/tmp/carriera'; fs.mkdirSync(OUT, { recursive: true });

// la carriera di prova (stessa logica del gioco, con un localStorage finto), una per aereo
const mem = new Map();
globalThis.localStorage = { getItem: k => (mem.has(k) ? mem.get(k) : null), setItem: (k, v) => { mem.set(k, String(v)); }, removeItem: k => { mem.delete(k); } };
const C = await import(path.join(PAC, 'src/carriera.js'));
const { VERSIONE_REGOLE } = await import(path.join(PAC, 'src/registro.js'));
const { AEREI_GIOCO } = await import(path.join(PAC, 'src/aerei/index.js'));
C.cambiaProfilo('Prova', 'TORNY');
{ const c = C.leggi(); Object.assign(c, { voli: 27, vittorie: 24, navi: 6, portaerei: 0, appontaggi: 3, atterraggi: 9, abbattuto: 2, bombardieri: 4, terra: 9, secondi: 9000, punti: 4200, migliore: 7 });
  c.medaglie = { campagna: '2026-12-10', air: '2026-12-12', cuore: '2026-12-14' }; C.sostituisci(c, true); }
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
  const ctx = await b.newContext({ viewport: { width: W, height: H }, hasTouch: tocco, isMobile: tocco, deviceScaleFactor: 4 });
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
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?debug&intro=0&q=bassa&modalita=${modalita}`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 120000 });
  await p.waitForTimeout(1500);
  if (await p.evaluate(() => window.__volo.menu.aperto())) { await p.evaluate(() => window.__volo.menu.chiudi()); await p.waitForTimeout(500); }   // l'invito alla scuola
  return p;
}

const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
let errori = 0;
const p = await apri(1280, 720, false);
await p.evaluate(() => window.__volo.menu.apriGarage({ tipo: 'menu' })); await p.waitForTimeout(3500);
const r0 = await p.evaluate(() => {
  const g = window.__scena?.aereo; if (!g) return 'no scena';
  let toppa = null, pilota = null; g.traverse(o => { if (o.name === 'GradoGiubbotto') toppa = o; if (o.name === 'PilotaVivo') pilota = o; });
  if (!toppa || !pilota) return { toppa: !!toppa, pilota: !!pilota };
  const T = window.__scena.aereo; T.updateMatrixWorld(true);
  const pos = toppa.getWorldPosition(new toppa.position.constructor());
  const inv = pilota.parent.matrixWorld.clone().invert();
  const loc = pos.clone().applyMatrix4(inv);
  const bb = pilota.geometry.boundingBox || (pilota.geometry.computeBoundingBox(), pilota.geometry.boundingBox);
  return { toppaLocale: loc.toArray().map(x => +x.toFixed(3)), corpo: [bb.min.toArray(), bb.max.toArray()].map(a => a.map(x => +x.toFixed(3))), visibile: toppa.visible, mat: toppa.material.map && toppa.material.map.image.width };
});
const url = await p.evaluate(() => {
  const S = window.__scena, g = S.aereo; let pilota = null, toppa = null; g.traverse(o => { if (o.name === 'PilotaVivo') pilota = o; if (o.name === 'GradoGiubbotto') toppa = o; });
  g.updateMatrixWorld(true);
  const tieni = new Set(); for (const o of [pilota, toppa]) { o.traverse(x => tieni.add(x)); let a = o; while (a) { tieni.add(a); a = a.parent; } }
  const nascosti = []; S.scena.traverse(o => { if (!tieni.has(o) && o.visible && (o.isMesh || o.isPoints || o.isLine || o.isSprite)) { o.visible = false; nascosti.push(o); } });
  const cam = new S.camera.constructor(40, 1, 0.01, 50);
  const V = new toppa.position.constructor();
  const c0 = toppa.getWorldPosition(V.clone());
  const q = new g.quaternion.constructor(); toppa.getWorldQuaternion(q);
  const avanti = new V.constructor(0, 0, 1).applyQuaternion(q);   // la normale della toppa
  cam.position.copy(c0).addScaledVector(avanti, 0.7).add(new V.constructor(0, 0.05, 0));
  cam.lookAt(c0.clone().add(new V.constructor(0, 0.03, 0)));
  const r = S.renderer;
  r.render(S.scena, cam);
  const out = r.domElement.toDataURL('image/png');
  nascosti.forEach(o => { o.visible = true; });
  return out;
});
fs.writeFileSync(process.env.FOTO + '/giubbotto-vicino.png', Buffer.from(url.split(',')[1], 'base64'));
await b.close(); srv.close();
