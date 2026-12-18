// Foto nel gioco vero di un nemico che DECOLLA dalla sua pista (cervello degli aerei, sim/cervello.js, regole 121): corsa sulla
// pista col carrello giù, stacco, salita, carrello su. Si chiama un rinforzo (come fa la battaglia quando un aereo cade) e lo si
// segue con la cinepresa libera di ?debug. Controlla anche, dal vivo, che il carrello si alzi (a.cv.car) e che nessuna copia
// resti col carrello giù in alto. Foto in $FOTO (di base /tmp/cervello). Serve la build: npx vite build --config
// app-sorgenti/aurora-squadron/pacifico/vite.config.js
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/foto-cervello-browser.mjs [W H]    (di base 844 390)    MODELLO=0..12 (indice di MODELLI_BATTAGLIA)
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { PAC, RAD, lanciaBrowser, cartellaFoto } from './comune.mjs';

const [W0, H0] = process.argv.slice(2);
const W = +(W0 || 844), H = +(H0 || 390), tocco = W <= 1180,   // iPhone e iPad (anche di lato) a tocco, il computer col mouse
     OUT = cartellaFoto(process.env.FOTO || 'cervello');
const mem = new Map();
globalThis.localStorage = { getItem: k => (mem.has(k) ? mem.get(k) : null), setItem: (k, v) => { mem.set(k, String(v)); }, removeItem: k => { mem.delete(k); } };
const C = await import(path.join(PAC, 'src/carriera.js'));
const { VERSIONE_REGOLE } = await import(path.join(PAC, 'src/registro.js'));
C.cambiaProfilo('Prova', 'TORNY');
const carriera = (() => { const c = C.leggi(); c.aereo = 'p51'; c.punti = 9000; c.agg = Date.now(); C.sostituisci(c, true); return mem.get('aurora-pacifico:carriera'); })();
const REG = JSON.stringify({ v: VERSIONE_REGOLE, seme: 1, modalita: 'dogfight', righe: [[0, 0, 0, 10]], aereo: 'p51' });
const mime = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.webp': 'image/webp', '.png': 'image/png', '.glb': 'model/gltf-binary', '.woff2': 'font/woff2', '.wasm': 'application/wasm', '.mp3': 'audio/mpeg', '.ogg': 'audio/ogg' };
const srv = http.createServer((q, r) => {
  const u = new URL(q.url, 'http://x'); let p = u.pathname;
  const json = o => { r.setHeader('content-type', 'application/json'); r.end(JSON.stringify(o)); };
  if (p === '/api/sessione.php') return json({ autenticato: true, csrf: 'tok', utente: 'davide' });
  if (p === '/api/gestione.php') {
    const az = u.searchParams.get('azione');
    if (az === 'giochi.salvataggio') return json({ dati: JSON.parse(carriera), giro: 3, aggiornato: '2026-12-18' });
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
const b = await lanciaBrowser({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--autoplay-policy=no-user-gesture-required'] });
const ctx = await b.newContext({ viewport: { width: W, height: H }, hasTouch: tocco, isMobile: tocco, deviceScaleFactor: 1 });
await ctx.addInitScript(([v, r]) => { localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', r); }, [carriera, REG]);
const p = await ctx.newPage();
p.on('pageerror', e => { console.error('[pageerror]', e.message); errori++; });
p.on('console', m => { if (m.type() === 'error') { console.error('[console.error]', m.text().slice(0, 160)); errori++; } });
await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&test=1&q=bassa&modalita=dogfight&debug`);
await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 120000 });
await p.waitForTimeout(1500);
await p.evaluate(() => window.__volo.vaiMissione('scramble'));
await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 120000 });
if (!tocco) { for (let i = 0; i < 3; i++) { await p.waitForTimeout(600); if (!(await p.$('#clicca:not([hidden])'))) break; await p.mouse.click(W / 2, H / 2); } }   // sul computer il CLICK TO FLY
await p.waitForTimeout(1500);
await p.evaluate(() => { window.__volo.partita().invulnerabileFino = 1e9; });

// un rinforzo giapponese (zero, o il modello voluto): la battaglia lo fa partire dalla pista della sua base
const m = +(process.env.MODELLO || 0);
const id = await p.evaluate(m => { const s = window.__volo.partita(); s.rinforzi.push({ squadra: 0, m, ruolo: 0, quando: s.passo + 1 }); return s.prossimoStormo; }, m);   // il numero che avrà
let a = null;
for (let k = 0; k < 60 && !a; k++) {
  await p.waitForTimeout(250);
  a = await p.evaluate(n => { const s = window.__volo.partita(); const x = s.stormo.find(q => q.id >= n && q.cv && q.cv.terra); return x ? { id: x.id, y: x.y, car: x.cv.car } : null; }, id);
}
ok('il rinforzo parte dalla pista col carrello giù', !!a && a.car === 1, JSON.stringify(a));
if (!a) {
  console.log('stato:', JSON.stringify(await p.evaluate(n => { const s = window.__volo.partita(); return { passo: s.passo, rinforzi: s.rinforzi, prossimo: s.prossimoStormo, n, nStormo: s.stormo.length, terra: s.stormo.filter(q => q.cv && q.cv.terra).map(q => q.id), ultimi: s.stormo.slice(-3).map(q => [q.id, q.cv && q.cv.int, q.cv && q.cv.terra, Math.round(q.y)]), modo: window.__volo.modo() }; }, id)));
  await b.close(); srv.close(); process.exit(1);
}
const seguiti = [];
const stato = () => p.evaluate(aid => {
  const s = window.__volo.partita(), x = s.stormo.find(q => q.id === aid);
  if (!x) return null;
  return { x: x.x, y: x.y, z: x.z, fx: x.fx, fy: x.fy, fz: x.fz, vel: x.vel, car: x.cv.car, agl: x.cv.agl, terra: x.cv.terra, int: x.cv.int, vivo: x.vivo };
}, a.id);
// la cinepresa a fianco dell'aereo, 38 m di lato e un po' dietro
// (`anticipo` secondi: l'aereo corre, la foto arriva dopo; la camera aspetta dove sarà)
const guarda = (st, anticipo = 0) => p.evaluate(({ st, anticipo }) => {
  const nx = -st.fz, nz = st.fx;   // il lato (destra dell'aereo)
  const x = st.x + st.fx * st.vel * anticipo, y = st.y + (st.fy || 0) * st.vel * anticipo, z = st.z + st.fz * st.vel * anticipo;
  window.__scena.cinepresa({ pos: [x + nx * 45, y + 5, z + nz * 45], mira: [x, y - 1, z], su: [0, 1, 0], fov: 40, scossa: 0, vento: 0 });
}, { st, anticipo });
let foto = 0, ultima = '';
for (let k = 0; k < 220; k++) {
  const st = await stato(); if (!st) break;
  seguiti.push(st);
  const fase = st.terra ? 'corsa' : st.agl < 25 ? 'stacco' : st.car > 0.5 ? 'salita-giu' : 'su';
  const foto1 = fase !== ultima || (k % 10 === 0 && fase === 'stacco');
  await guarda(st, foto1 ? 0.9 : 0);
  if (foto1) { await p.waitForTimeout(250); await p.screenshot({ path: `${OUT}/${W}x${H}-m${m}-${String(foto++).padStart(2, '0')}-${fase}.png` }); ultima = fase; }
  if (st.car === 0 && !st.terra && st.agl > 150 && fase === 'su') { await guarda(st, 0.9); await p.waitForTimeout(250); await p.screenshot({ path: `${OUT}/${W}x${H}-m${m}-${String(foto++).padStart(2, '0')}-volo.png` }); break; }
  await p.waitForTimeout(400);
}
const ult = seguiti[seguiti.length - 1] || {};
ok('stacca e sale', seguiti.some(s => !s.terra && s.agl > 30), `agl max ${Math.max(...seguiti.map(s => s.agl)).toFixed(0)}`);
ok('il carrello si alza prima dei 150 m di quota', ult.car === 0 && ult.agl > 40, JSON.stringify(ult));
ok('mai col carrello giù oltre i 150 m', !seguiti.some(s => !s.terra && s.agl > 150 && s.car > 0.05));
await b.close(); srv.close();
console.log(errori ? `\n${errori} controlli falliti` : `\nok: decollo di un nemico, foto in ${OUT}`);
process.exit(errori ? 1 : 0);
