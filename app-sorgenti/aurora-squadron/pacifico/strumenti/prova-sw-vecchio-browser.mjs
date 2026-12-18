// Prova nel browser: un browser che ha ancora il VECCHIO service worker del 16/12 con modelli compressi in memoria deve tornare a
// vedere i modelli di Davide (Meshy), non quelli fatti in codice (18/12: «vedo i modelli a blocchi tuoi e non più quelli di prima»).
//   npx vite build --config app-sorgenti/aurora-squadron/pacifico/vite.config.js      (prima si compila il gioco)
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-sw-vecchio-browser.mjs [iphone|ipad|desktop ...]
// Ricostruisce il difetto: fase A = una pagina qualsiasi dello stesso indirizzo registra il vecchio service worker (cache-first,
// memoria `pacifico-assets`, stesso codice di allora) e lo riempie con i modelli COMPRESSI con meshopt (come il plugin di allora);
// fase B = il sito serve la build di oggi (modelli non compressi, niente decoder) e si apre il gioco. Tre scenari:
//   spegnitore  il server serve public/sw.js (lo «spegnitore»): il browser lo installa, svuota la memoria e si cancella
//   senza-sw    sw.js dà 404 (com'era online): ci pensa il gioco (src/grafica/cache-vecchia.js) a pulire
//   controllo   (solo desktop) il gioco NON può pulire (finto): il difetto DEVE vedersi — serve a provare che la prova sa vederlo
// Esito: nessun «non arrivato»/«non caricato» in console, memoria e service worker spariti, e il file di un modello letto dal
// browser è quello vero (non compresso). Modello: prova-dispositivi-browser.mjs (sito finto con l'accesso fatto).
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path'; import os from 'node:os';
import { createRequire } from 'node:module';
import { DISPOSITIVI, motoriProva, RAD, REPO } from './comune.mjs';

const PAC = path.resolve(import.meta.dirname, '..');
const BASE = '/apps/aurora-squadron/pacifico/';
const mem = new Map();
globalThis.localStorage = { getItem: k => (mem.has(k) ? mem.get(k) : null), setItem: (k, v) => { mem.set(k, String(v)); }, removeItem: k => { mem.delete(k); } };
const C = await import(path.join(PAC, 'src/carriera.js'));
const { VERSIONE_REGOLE } = await import(path.join(PAC, 'src/registro.js'));
C.cambiaProfilo('Prova', 'TORNY');
const carr = (() => { const c = C.leggi(); c.aereo = 'p51'; c.punti = 9000; c.agg = Date.now(); C.sostituisci(c, true); return mem.get('aurora-pacifico:carriera'); })();
const REG = JSON.stringify({ v: VERSIONE_REGOLE, seme: 1, modalita: 'dogfight', righe: [[0, 0, 0, 10]], aereo: 'p51' });

// ---- i modelli compressi di allora (meshopt, come strumenti/plugin-meshopt.mjs del 16/12), tenuti in /tmp tra una prova e l'altra ----
const requireRepo = createRequire(path.join(REPO, 'package.json'));
const assets = path.join(RAD, 'assets');
if (!fs.existsSync(assets)) { console.log('NO   dist/assets non c\'è: prima vite build'); process.exit(1); }
const nomiGlb = fs.readdirSync(assets).filter(f => f.endsWith('.glb') && !/^pilota-/.test(f));
const CACHE_COMPRESSI = path.join(os.tmpdir(), 'glb-compressi-sw-vecchio'); fs.mkdirSync(CACHE_COMPRESSI, { recursive: true });
const compressi = new Map();
{
  const { NodeIO } = requireRepo('@gltf-transform/core'); const { ALL_EXTENSIONS } = requireRepo('@gltf-transform/extensions');
  const { meshopt } = requireRepo('@gltf-transform/functions'); const { MeshoptEncoder, MeshoptDecoder } = requireRepo('meshoptimizer');
  await MeshoptEncoder.ready; await MeshoptDecoder.ready;
  const io = new NodeIO().registerExtensions(ALL_EXTENSIONS).registerDependencies({ 'meshopt.encoder': MeshoptEncoder, 'meshopt.decoder': MeshoptDecoder });
  for (const f of nomiGlb) {
    const orig = fs.readFileSync(path.join(assets, f));
    const memo = path.join(CACHE_COMPRESSI, `${orig.length}-${f}`);
    if (fs.existsSync(memo)) { compressi.set(f, fs.readFileSync(memo)); continue; }
    try {
      const doc = await io.readBinary(orig);
      if (doc.getRoot().listSkins().length) continue;
      await doc.transform(meshopt({ encoder: MeshoptEncoder, level: 'medium' }));
      const nuovo = Buffer.from(await io.writeBinary(doc));
      if (nuovo.length >= orig.length) continue;
      fs.writeFileSync(memo, nuovo); compressi.set(f, nuovo);
    } catch (e) { /* resta com'è */ }
  }
}
console.log(`modelli compressi come il 16/12: ${compressi.size} su ${nomiGlb.length}`);

// ---- il vecchio service worker, identico a quello generato allora (strumenti/plugin-sw.mjs del 16/12) ----
const FILE_ASSETS = fs.readdirSync(assets).map(f => 'assets/' + f);
const SW_VECCHIO = `const MEMORIA = 'pacifico-assets';
const FILE = new Set(${JSON.stringify(FILE_ASSETS)});
const nome = u => { const i = u.pathname.indexOf('/assets/'); return i < 0 ? '' : u.pathname.slice(i + 1); };
self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', e => e.waitUntil((async () => {
  const m = await caches.open(MEMORIA);
  for (const r of await m.keys()) if (!FILE.has(nome(new URL(r.url)))) await m.delete(r);
  await self.clients.claim();
})()));
self.addEventListener('fetch', e => {
  const q = e.request, u = new URL(q.url);
  if (q.method !== 'GET' || u.origin !== location.origin || q.headers.has('range') || !FILE.has(nome(u))) return;
  e.respondWith((async () => {
    const m = await caches.open(MEMORIA);
    const dentro = await m.match(q.url);
    if (dentro) return dentro;
    const r = await fetch(q);
    if (r.ok && r.status === 200 && r.type === 'basic' && !/text\\/html/.test(r.headers.get('content-type') || '')) m.put(q.url, r.clone()).catch(() => {});
    return r;
  })());
});
`;

const mime = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.webp': 'image/webp', '.png': 'image/png', '.glb': 'model/gltf-binary', '.woff2': 'font/woff2', '.mp3': 'audio/mpeg', '.wasm': 'application/wasm', '.webmanifest': 'application/manifest+json' };
const modo = { glb: 'normale', sw: 'assente' };   // glb: normale | compresso; sw: vecchio | spegnitore | assente
const srv = http.createServer((q, r) => {
  const u = new URL(q.url, 'http://x'); let p = u.pathname;
  const json = o => { r.setHeader('content-type', 'application/json'); r.end(JSON.stringify(o)); };
  if (p === '/api/sessione.php') return json({ autenticato: true, csrf: 'tok', utente: 'davide' });
  if (p === '/api/gestione.php') {
    const az = u.searchParams.get('azione');
    if (az === 'giochi.salvataggio') return json({ dati: JSON.parse(carr), giro: 3, aggiornato: '2026-12-16' });
    if (az === 'giochi.salva') { q.resume(); return json({ salvato: true, giro: 4 }); }
    r.statusCode = 404; return r.end();
  }
  if (!p.startsWith(BASE)) { r.statusCode = 404; return r.end(); }
  p = p.slice(BASE.length) || 'index.html';
  r.setHeader('cache-control', 'no-store');
  if (p === 'veleno.html') { r.setHeader('content-type', 'text/html'); return r.end('<!doctype html><title>veleno</title>'); }
  if (p === 'sw.js') {
    if (modo.sw === 'vecchio') { r.setHeader('content-type', 'text/javascript'); return r.end(SW_VECCHIO); }
    if (modo.sw === 'spegnitore') { r.setHeader('content-type', 'text/javascript'); return fs.createReadStream(path.join(RAD, 'sw.js')).pipe(r); }
    r.statusCode = 404; return r.end('Not found');
  }
  if (p.startsWith('assets/') && p.endsWith('.glb') && modo.glb === 'compresso' && compressi.has(p.slice(7))) { r.setHeader('content-type', mime['.glb']); return r.end(compressi.get(p.slice(7))); }
  const f = path.join(RAD, p);
  if (!f.startsWith(RAD) || !fs.existsSync(f) || fs.statSync(f).isDirectory()) { r.statusCode = 404; return r.end(); }
  r.setHeader('content-type', mime[path.extname(f)] || 'application/octet-stream'); fs.createReadStream(f).pipe(r);
}).listen(0);
const port = srv.address().port;

let errori = 0;
const ok = (c, si, d) => { console.log(`${si ? 'ok  ' : 'NO  '} ${c}${d ? '  ' + d : ''}`); if (!si) errori++; };

const scelti = process.argv.slice(2);
const motori = await motoriProva();
console.log('motori:', motori.map(m => m.nome).join(', '));
const PRIMO = 'aereo-p51-', modelloDaProvare = nomiGlb.find(f => f.startsWith(PRIMO));

async function scenario(m, d, nome, { rimedio = true } = {}) {
  const { W, H, tocco } = d, et = `${m.nome} ${d.nome} ${W}x${H} · ${nome}`;
  const ctx = await m.browser.newContext({ viewport: { width: W, height: H }, hasTouch: tocco, isMobile: tocco, deviceScaleFactor: 1, userAgent: d.ua });
  const page = await ctx.newPage();
  const url = `http://127.0.0.1:${port}${BASE}`;
  try {
    // fase A: il vecchio service worker e la sua memoria piena di modelli compressi
    modo.glb = 'compresso'; modo.sw = 'vecchio';
    await page.goto(url + 'veleno.html');
    const elenco = nomiGlb.filter(f => compressi.has(f));
    const veleno = await page.evaluate(async ([elenco, base]) => {
      await navigator.serviceWorker.register(base + 'sw.js', { scope: base }); await navigator.serviceWorker.ready;
      for (let i = 0; i < 50 && !navigator.serviceWorker.controller; i++) await new Promise(r => setTimeout(r, 100));
      for (const f of elenco) await (await fetch(base + 'assets/' + f)).arrayBuffer();
      const c = await caches.open('pacifico-assets');
      return { dentro: (await c.keys()).length, controllata: !!navigator.serviceWorker.controller };
    }, [elenco, BASE]);
    ok(`${et}: il difetto è ricostruito (service worker vecchio attivo, ${veleno.dentro} modelli compressi in memoria)`, veleno.controllata && veleno.dentro >= 30, JSON.stringify(veleno));

    // fase B: il sito di oggi (modelli veri) e il gioco
    modo.glb = 'normale'; modo.sw = nome === 'spegnitore' ? 'spegnitore' : 'assente';
    const avvisi = [];
    page.on('console', c => { const t = c.text(); if (/non arrivat|non caricat|Meshopt|setMeshoptDecoder/i.test(t)) avvisi.push(t.slice(0, 120)); });
    if (!rimedio) await page.addInitScript(() => {   // il «gioco senza rimedio»: non può cancellare né service worker né memoria
      ServiceWorkerRegistration.prototype.unregister = async () => true; CacheStorage.prototype.delete = async () => false;
    });
    await ctx.addInitScript(([v, r]) => { localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', r); }, [carr, REG]);
    await page.goto(url + '?intro=0&test=1', { waitUntil: 'load' });
    // aspetta che il gioco finisca di caricare i modelli (o di provarci) e che lo spegnitore (se c'è) faccia il suo giro
    await page.waitForTimeout(rimedio ? 25000 : 18000);
    const stato = await page.evaluate(async ([base, f]) => {
      const regs = (await navigator.serviceWorker.getRegistrations()).filter(r => r.scope.endsWith(base));
      const ext = async buf => { const dv = new DataView(buf); return (JSON.parse(new TextDecoder().decode(new Uint8Array(buf, 20, dv.getUint32(12, true)))).extensionsRequired || []); };
      // la memoria può esistere (il vecchio service worker, ancora attivo durante il caricamento, la riapre vuota o con file veri): conta che non ci siano più file compressi
      let compressiInMemoria = 0, inMemoria = 0;
      if ((await caches.keys()).includes('pacifico-assets')) {
        const c = await caches.open('pacifico-assets');
        for (const k of await c.keys()) { if (!/\.glb$/.test(k.url)) continue; inMemoria++; if ((await ext(await (await c.match(k)).arrayBuffer())).includes('EXT_meshopt_compression')) compressiInMemoria++; }
      }
      const b = await (await fetch(base + 'assets/' + f, { cache: 'no-store' })).arrayBuffer();
      return { regs: regs.length, inMemoria, compressiInMemoria, compresso: (await ext(b)).includes('EXT_meshopt_compression'), byte: b.byteLength };
    }, [BASE, modelloDaProvare]);
    if (rimedio) {
      ok(`${et}: nessun modello «non arrivato» in console (i modelli di Meshy si leggono)`, avvisi.length === 0, avvisi.slice(0, 2).join(' | '));
      ok(`${et}: il vecchio service worker non c'è più`, stato.regs === 0, `registrazioni ${stato.regs}`);
      ok(`${et}: nella memoria del browser non resta nessun modello compresso`, stato.compressiInMemoria === 0, `${stato.inMemoria} modelli in memoria, compressi ${stato.compressiInMemoria}`);
      ok(`${et}: il browser legge il modello vero (non compresso)`, !stato.compresso, `${modelloDaProvare} ${stato.byte} byte`);
    } else {
      ok(`${et}: controllo — senza il rimedio il difetto SI VEDE (la prova sa vederlo)`, avvisi.some(t => /Meshopt/i.test(t)) && stato.compresso, `${avvisi.length} avvisi, compresso=${stato.compresso}`);
    }
  } catch (e) { ok(`${et}: la prova è andata avanti`, false, String(e.message).split('\n')[0]); }
  await ctx.close();
}

for (const m of motori) {
  for (const d of DISPOSITIVI) {
    if (scelti.length && !scelti.includes(d.famiglia)) continue;
    if (d.nome === 'iphone-di-lato' || d.nome === 'ipad-di-lato') continue;   // il difetto non dipende dalla rotazione: in piedi basta (il resto lo copre prova-dispositivi)
    await scenario(m, d, 'spegnitore');
    await scenario(m, d, 'senza-sw');
    if (d.famiglia === 'desktop') await scenario(m, d, 'controllo', { rimedio: false });
  }
  await m.browser.close();
}
srv.close();
console.log(errori ? `\n${errori} controlli falliti` : '\nservice worker vecchio: ok');
process.exit(errori ? 1 : 0);
