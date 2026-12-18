// Gancio d'arresto attaccato alla coda (18/12, collaudo di Guardia: «il gancio pende staccato sotto la coda» col carrello fuori).
//   npm run build   (prima)   poi   PLAYWRIGHT=... node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-gancio-browser.mjs [id ...]
// Per ogni aereo del giocatore: si vola con `?carrello&gancio` (carrello e gancio sempre giù), si prende il punto d'attacco del gruppo «Gancio» (la sua
// origine) e se ne misura la distanza dal vertice più vicino dell'aereo (gambe e gancio esclusi). Attaccato = a meno di 0,3 m. Misurato il 18/12 sulla
// build 1dcaba9: P-51D 0,13 m; TBF 0,93 m e SBD 0,82 m (staccati: `creaGancio` in src/grafica/carrello.js lo mette al fondo della scatola dell'aereo,
// ma sui velivoli con la coda alta il fondo è la pancia). Lento (un caricamento per aereo): una prova da lanciare a mano, non nella build.
// Proprietario del difetto: Icaro (volo, src/grafica/carrello.js).
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
const { DISPOSITIVI, motoriProva, PAC, RAD } = await import('./comune.mjs');
const mem = new Map();
globalThis.localStorage = { getItem: k => (mem.has(k) ? mem.get(k) : null), setItem: (k, v) => { mem.set(k, String(v)); }, removeItem: k => { mem.delete(k); } };
const C = await import(path.join(PAC, 'src/carriera.js'));
const { VERSIONE_REGOLE } = await import(path.join(PAC, 'src/registro.js'));
const { AEREI_GIOCO } = await import(path.join(PAC, 'src/aerei/index.js'));
C.cambiaProfilo('Prova', 'TORNY');
const carrieraDi = id => { const c = C.leggi(); c.aereo = id; c.punti = 9000; c.agg = Date.now(); C.sostituisci(c, true); return mem.get('aurora-pacifico:carriera'); };
const REG = JSON.stringify({ v: VERSIONE_REGOLE, seme: 1, modalita: 'dogfight', righe: [[0, 0, 0, 10]], aereo: 'p51' });
const mime = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.webp': 'image/webp', '.png': 'image/png', '.glb': 'model/gltf-binary', '.woff2': 'font/woff2', '.mp3': 'audio/mpeg', '.ogg': 'audio/ogg', '.wasm': 'application/wasm', '.webmanifest': 'application/manifest+json' };
let carr = carrieraDi('p51');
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
  if (!p.startsWith('/apps/aurora-squadron/pacifico/')) { r.statusCode = 404; return r.end(); }
  p = p.slice('/apps/aurora-squadron/pacifico/'.length) || 'index.html'; const f = path.join(RAD, p);
  if (!f.startsWith(RAD) || !fs.existsSync(f) || fs.statSync(f).isDirectory()) { r.statusCode = 404; return r.end(); }
  r.setHeader('content-type', mime[path.extname(f)] || 'application/octet-stream'); fs.createReadStream(f).pipe(r);
}).listen(0);
const port = srv.address().port;

let errori = 0;
const ok = (c, si, d) => { console.log(`${si ? 'ok  ' : 'NO  '} ${c}${d ? '  ' + d : ''}`); if (!si) errori++; };
const ids = process.argv.slice(2).length ? process.argv.slice(2) : AEREI_GIOCO.map(a => a.id);
const [m] = await motoriProva();
const d = DISPOSITIVI.find(x => x.nome === 'iphone-di-lato') || DISPOSITIVI[0];
for (const id of ids) {
  carr = carrieraDi(id);
  const ctx = await m.browser.newContext({ viewport: { width: d.W, height: d.H }, hasTouch: d.tocco, isMobile: d.tocco, deviceScaleFactor: 1, userAgent: d.ua });
  await ctx.addInitScript(([v, r]) => { localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', r); }, [carr, REG]);
  const p = await ctx.newPage();
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&test=1&q=bassa&debug&carrello&gancio&modalita=dogfight`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 300000 });
  await p.waitForTimeout(800);
  await p.evaluate(() => window.__volo.vaiMissione('convoy'));
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 300000 });
  await p.waitForTimeout(2500);
  const r = await p.evaluate(() => {
    const g = window.__scena.aereo; g.updateMatrixWorld(true);
    const gan = g.getObjectByName('Gancio'); if (!gan) return { nessuno: true };
    const car = g.getObjectByName('Carrello');
    const V = g.position.constructor, ancora = new V(), v = new V(); gan.getWorldPosition(ancora);
    let minD = Infinity;
    g.traverse(o => {
      if (!o.isMesh || !o.geometry || !o.geometry.attributes.position) return;
      for (let q = o; q && q !== g; q = q.parent) if (q === gan || q === car) return;
      const pos = o.geometry.attributes.position;
      for (let i = 0; i < pos.count; i += 2) { v.fromBufferAttribute(pos, i).applyMatrix4(o.matrixWorld); const dd = v.distanceTo(ancora); if (dd < minD) minD = dd; }
    });
    return { minD, visibile: gan.visible };
  });
  if (r.nessuno) ok(`${id}: ha il gancio`, false, 'gruppo «Gancio» non trovato (aereo senza carrello?)');
  else ok(`${id}: il gancio è attaccato alla coda (≤ 0,3 m dalla carlinga)`, r.visibile && r.minD <= 0.3, `distanza ${r.minD.toFixed(2)} m`);
  await ctx.close();
}
await m.browser.close(); srv.close();
console.log(errori ? `\n${errori} aerei col gancio staccato` : '\ntutto ok');
process.exit(errori ? 1 : 0);
