// Prova nel browser della MUSICA (16/12): strati dell'asso e del boss, silenzio della kill cam, menu dalla parte del Giappone: il gioco vero con ?meteo=temporale, e l'audio reale della pagina registrato
// con un MediaRecorder sul bus principale (si aggancia ad ogni nodo collegato alla destinazione). Uso: node prova-audio-musica-browser.mjs volo|menu-giap|menu-usa. Scrive $FOTO/musica-<cosa>.webm (di base /tmp/tempesta).
//   npx vite build --config app-sorgenti/aurora-squadron/pacifico/vite.config.js   poi   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-tempesta-browser.mjs
// Foto in $FOTO (di base /tmp/tempesta). Sito finto come prova-atterraggio-browser.mjs. Playwright: $PLAYWRIGHT.
// governa solo lo stick e il freno. Foto in $FOTO (di base /tmp/tempesta). Playwright: $PLAYWRIGHT.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = (await import('./comune.mjs')).playwright();
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const [cosa = 'volo', W0, H0] = process.argv.slice(2);
const OUT = process.env.FOTO || '/tmp/tempesta'; fs.mkdirSync(OUT, { recursive: true });

// la carriera di prova (stessa logica del gioco, con un localStorage finto), una per aereo
const mem = new Map();
globalThis.localStorage = { getItem: k => (mem.has(k) ? mem.get(k) : null), setItem: (k, v) => { mem.set(k, String(v)); }, removeItem: k => { mem.delete(k); } };
const C = await import(path.join(PAC, 'src/carriera.js'));
const { VERSIONE_REGOLE } = await import(path.join(PAC, 'src/registro.js'));
const { AEREI_GIOCO } = await import(path.join(PAC, 'src/aerei/index.js'));
const { PISTA } = await import(path.join(PAC, 'src/sim/pista.js'));
const { AEREI } = await import(path.join(PAC, 'src/sim/aerei-dati.js'));
C.cambiaProfilo('Prova', 'TORNY');
const carrieraDi = id => { const c = C.leggi(); c.aereo = id; c.punti = 30000; c.agg = Date.now(); C.sostituisci(c, true); return mem.get('aurora-pacifico:carriera'); };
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
  await ctx.addInitScript(() => {
    const AC = window.AudioContext;
    window.AudioContext = class extends AC { constructor(...a) { super(...a); window.__ctx = this; window.__dest = this.createMediaStreamDestination(); } };
    // (17/12) stato del grafo audio dal vivo: sorgenti accese, riduzione dei compressori, ogni secondo (window.__grafo)
    if (location.search.includes('senzafirma')) window.__SENZA_FIRMA = true;
    window.__grafo = []; window.__srcV = []; window.__starts = []; window.__bufId = new WeakMap(); let __nb = 0; window.__dcV = [];
    for (const nome of ['createBufferSource', 'createOscillator']) {
      const o = AC.prototype[nome];
      AC.prototype[nome] = function () { const n = o.call(this); const r = { t0: Infinity, fine: Infinity, nome, pila: (new Error().stack || '').split('\n').slice(2, 4).map(l => l.trim().replace(/.*\//, '')).join(' < ') }; window.__srcV.push(r); const st = n.start, sp = n.stop;
        n.start = function (t = 0, off, dur) { r.t0 = Math.max(t, 0); if (n.buffer && !n.loop) { if (!window.__bufId.has(n.buffer)) window.__bufId.set(n.buffer, ++__nb); window.__starts.push([r.t0, window.__bufId.get(n.buffer), Math.round((off || 0) * 1000)]); } r.loop = n.loop; r.n = n; if (dur !== undefined) r.fine = r.t0 + dur; else if (!n.loop && n.buffer) r.fine = r.t0 + n.buffer.duration / Math.max(0.01, n.playbackRate.value); return st.apply(n, arguments); };
        n.stop = function (t = 0) { r.fine = Math.min(r.fine, t); return sp.apply(n, arguments); }; return n; };
    }
    const cd = AC.prototype.createDynamicsCompressor; AC.prototype.createDynamicsCompressor = function () { const n = cd.call(this); window.__dcV.push(n); return n; };
    setInterval(() => { const c = window.__ctx; if (!c) return; const t = c.currentTime; let a = 0, l = 0, osc = 0; for (const r of window.__srcV) if (r.t0 <= t && t < r.fine) { a++; if (r.loop) l++; if (r.nome === 'createOscillator') osc++; } window.__grafo.push({ osc2: t > 20 && t < 22 ? window.__srcV.filter(r => r.t0 <= t && t < r.fine && r.nome === 'createOscillator').map(r => Math.round(r.n.frequency.value) + ' ' + r.n.type + ' ' + r.pila) : undefined, f: window.__srcV.filter(r => r.t0 <= t && t < r.fine && r.nome === 'createOscillator').map(r => Math.round(r.n.frequency.value)).sort((a, b) => a - b).join(','), t: +t.toFixed(1), attive: a, loop: l, osc, rid: window.__dcV.map(n => +n.reduction.toFixed(1)) }); window.__srcV = window.__srcV.filter(r => t < r.fine + 1); }, 1000);
    const oc = AudioNode.prototype.connect;
    AudioNode.prototype.connect = function (t, ...r) { const res = oc.call(this, t, ...r); if (window.__ctx && t === window.__ctx.destination) oc.call(this, window.__dest); return res; };
  });
  await ctx.addInitScript(([v, r]) => {
    localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', r); localStorage.setItem('aurora-pacifico:scuola2', JSON.stringify({ fatte: [], visto: true }));   // (16/12) niente foglio della scuola sopra FLY
  }, [vera, REG]);
  const p = await ctx.newPage();
  p.on('pageerror', e => { console.error('[pageerror]', e.message); errori++; });
  p.on('console', m => { if (m.type() === 'error') console.error('[console.error]', m.text().slice(0, 160)); });
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&q=bassa&modalita=dogfight${query}`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 120000 });
  await p.waitForTimeout(1500);
  await p.waitForTimeout(2000);
  if (senzaVia) { await p.mouse.click(W - 40, H / 2); return p; }
  await p.click('#vai');   // (16/12) un solo clic: con scuola2 già «vista» il foglio non si apre; cliccare ancora rimetterebbe in menu
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 30000 }).catch(() => {});
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 60000 }).catch(async e => { await p.screenshot({ path: `${OUT}/errore-avvio.png` }); throw e; });
  if (!tocco) { for (let i = 0; i < 3; i++) { await p.waitForTimeout(600); const v = await p.$('#clicca:not([hidden])'); if (!v) break; await p.mouse.click(W / 2, H / 2); } }
  return p;
}

const LW = 1280, LH = 720;
const p = await apri(process.env.TOCCO ? 844 : LW, process.env.TOCCO ? 390 : LH, !!process.env.TOCCO, cosa === 'menu-giap' ? 'a6m' : 'p51', (cosa === 'ui' || cosa === 'mix' ? '&debug&soloeffetti' : '&debug') + (process.env.SENZAFIRMA ? '&senzafirma' : ''), cosa.startsWith('menu') || cosa === 'ui');
await p.evaluate(() => {
  window.__chunks = [];
  // due registrazioni: tutto il bus (effetti compresi) e la sola MUSICA (si aggancia all'uscita della musica: suoni.prese().musica)
  window.__rec = new MediaRecorder(window.__dest.stream, { mimeType: 'audio/webm;codecs=opus' });
  window.__rec.ondataavailable = e => window.__chunks.push(e.data);
  const pr = window.__volo.suoni.prese(), d2 = pr.ctx.createMediaStreamDestination(); (new URLSearchParams(location.search).has('soloeffetti') ? pr.effetti : pr.musica).connect(d2);
  window.__chunks2 = []; window.__rec2 = new MediaRecorder(d2.stream, { mimeType: 'audio/webm;codecs=opus' });
  window.__rec2.ondataavailable = e => window.__chunks2.push(e.data);
  if (window.__volo.audio?.nodoRadio) { const d3 = pr.ctx.createMediaStreamDestination(); window.__volo.audio.nodoRadio()?.connect(d3); window.__chunks3 = []; window.__rec3 = new MediaRecorder(d3.stream, { mimeType: 'audio/webm;codecs=opus' }); window.__rec3.ondataavailable = e => window.__chunks3.push(e.data); window.__rec3.start(500); }
  window.__rec.start(500); window.__rec2.start(500); window.__t0 = Date.now(); window.__marche = [];
});
const marca = nome => p.evaluate(n => window.__marche.push([n, (Date.now() - window.__t0) / 1000]), nome);
const attesa = s => p.waitForTimeout(s * 1000);
const stato = () => p.evaluate(() => ({ modo: window.__volo.modo(), kc: window.__volo.killcam.attiva() }));
if (cosa === 'volo') {
  // il tempo: 0-8 volo normale · 8-20 asso · 20-32 boss · 32-38 senza · 38-43 kill cam (la portaerei: 3,4 s) · 43-52 dopo
  const segna = (k, v) => p.evaluate(([k, v]) => { const z = window.__volo.partita().zeri.filter(z => z.vivo); z.forEach(a => { a.asso = 0; a.boss = 0; }); if (k && z[0]) z[0][k] = v; return z.length; }, [k, v]);
  await attesa(8); await marca('asso'); await segna('asso', 1); await attesa(12); await marca('boss'); await segna('boss', 1); await attesa(12); await marca('senza'); await segna(null);
  await attesa(6); await marca('killcam');
  const kc = await p.evaluate(() => { const v = window.__volo, s = v.partita(); return v.killcam.proponi('portaerei', { x: s.pos[0] + 300, y: 40, z: s.pos[2] + 800 }, s, 999, {}); });
  ok('la kill cam parte', kc, JSON.stringify(await stato()));
  for (let i = 0; i < 60 && (await stato()).kc; i++) await attesa(0.25);
  await marca('killcam-fine'); ok('la kill cam è finita', !(await stato()).kc);
  await attesa(9);
} else if (cosa === 'ab') {
  // A/B dello strato col combattimento in corso: la chiamata a ogni fotogramma si spegne e lo strato si comanda qui. 8 s senza, 8 s boss, 8 s senza, 8 s boss, 8 s asso
  await p.evaluate(() => { window.__sm = window.__volo.suoni.stratoMusica.bind(window.__volo.suoni); window.__volo.suoni.stratoMusica = () => {}; });
  await attesa(6);
  for (const q of [null, 'boss', null, 'boss', 'asso', null]) { await marca(String(q)); await p.evaluate(q => window.__sm(q), q); await attesa(9); }
} else if (cosa === 'mix') {
  // il mix complessivo: combattimento pieno (fuoco a raffiche, nemici, musica) e tre scariche della radio (la durata 1,4 s) a 14, 24 e 34 s
  await attesa(8); await marca('combattimento');
  const fuoco = async () => { for (let i = 0; i < 40 && !fine; i++) { await p.keyboard.down('Space'); await attesa(1.6); await p.keyboard.up('Space'); await attesa(0.8); } };
  let fine = false; const f = fuoco().catch(() => {}).then(() => { fine = true; });
  const radio = [8, 18, 28]; let k = 0;
  const t0 = Date.now();
  while ((Date.now() - t0) / 1000 < 42) {
    const q = (Date.now() - t0) / 1000;
    if (k < radio.length && q >= radio[k]) { await marca('radio'); await p.evaluate(() => window.__volo.audio.radio({ urgente: true, durata: 1.4 })); k++; }
    await attesa(0.2);
  }
  fine = true; await p.keyboard.up('Space'); await f;
  await marca('fine');
} else if (cosa === 'ui') {
  // i suoni dell'interfaccia sul bus degli effetti: ogni gesto con la sua marca (la musica del menu non entra: si registra solo il bus effetti)
  const gesto = async (nome, f, pausa = 1.6) => { await marca(nome); await f(); await attesa(pausa); };
  await attesa(1.5);
  await gesto('clic-menu', () => p.getByText('SETTINGS', { exact: true }).first().click());                       // apre il foglio: clic + fruscio
  await gesto('scheda', () => p.locator('#linguette [role=tab]').nth(1).click().catch(() => {}));
  await gesto('interruttore', () => p.evaluate(() => { const e = document.getElementById('o-killcam'); e.value = 'no'; e.dispatchEvent(new Event('change', { bubbles: true })); }));
  await gesto('cursore', async () => { for (const v of [40, 60, 80]) { await p.evaluate(v => { const e = document.getElementById('o-radio'); e.value = v; e.dispatchEvent(new Event('input', { bubbles: true })); }, v); await attesa(0.15); } });
  await gesto('chiudi', () => p.locator('#foglio-chiudi, #foglio .chiudi, #foglio button').first().click().catch(() => p.keyboard.press('Escape')));
  await gesto('mappa-campagna', () => p.getByText('CAMPAIGN', { exact: true }).first().click(), 2.5);
  await gesto('chiudi2', () => p.keyboard.press('Escape'));
  await gesto('timbro-vittoria', () => p.evaluate(() => window.__volo.suoniUI.timbro(true)));
  await gesto('timbro-sconfitta', () => p.evaluate(() => window.__volo.suoniUI.timbro(false)));
  await gesto('telegrafo', () => p.evaluate(() => window.__volo.suoniUI.telegrafo('...---...')), 2.5);
  await gesto('fly', () => p.click('#vai'), 3);
} else await attesa(24);
{ // suoni identici (stesso buffer e stesso pezzo) che partono insieme (entro 25 ms): sommati sono molto più forti, e sul telefono lento capitano a raffiche
  const st = await p.evaluate(() => window.__starts.slice().sort((a, b) => a[0] - b[0])); let peggio = 0, coppie = 0;
  for (let i = 0; i < st.length; i++) { let n = 1; for (let j = i + 1; j < st.length && st[j][0] - st[i][0] < 0.025; j++) if (st[j][1] === st[i][1] && st[j][2] === st[i][2]) n++; if (n > 1) coppie++; peggio = Math.max(peggio, n); }
  console.log('GEMELLI', JSON.stringify({ partenze: st.length, gemelliInsieme: coppie, peggio }));
}
console.log('GRAFO', JSON.stringify(await p.evaluate(() => window.__grafo)));
const blob64 = await p.evaluate(() => new Promise(ok => {
  window.__rec.onstop = () => { const r = new FileReader(); r.onload = () => ok(String(r.result).split(',')[1]); r.readAsDataURL(new Blob(window.__chunks, { type: 'audio/webm' })); };
  window.__rec.stop();
}));
fs.writeFileSync(`${OUT}/musica-${cosa}.webm`, Buffer.from(blob64, 'base64'));
const blob2 = await p.evaluate(() => new Promise(ok => {
  window.__rec2.onstop = () => { const r = new FileReader(); r.onload = () => ok(String(r.result).split(',')[1]); r.readAsDataURL(new Blob(window.__chunks2, { type: 'audio/webm' })); };
  window.__rec2.stop();
}));
fs.writeFileSync(`${OUT}/solo-musica-${cosa}.webm`, Buffer.from(blob2, 'base64'));
if (await p.evaluate(() => !!window.__rec3)) {
  const blob3 = await p.evaluate(() => new Promise(ok => { window.__rec3.onstop = () => { const r = new FileReader(); r.onload = () => ok(String(r.result).split(',')[1]); r.readAsDataURL(new Blob(window.__chunks3, { type: 'audio/webm' })); }; window.__rec3.stop(); }));
  fs.writeFileSync(`${OUT}/solo-radio-${cosa}.webm`, Buffer.from(blob3, 'base64'));
}
fs.writeFileSync(`${OUT}/marche-${cosa}.json`, JSON.stringify(await p.evaluate(() => window.__marche)));
ok('audio registrato', blob64.length > 20000, `${(blob64.length * 0.75 / 1024).toFixed(0)} KB`);
console.log(errori ? `${errori} errori` : 'musica: tutto in regola'); await b.close(); srv.close(); process.exit(errori ? 1 : 0);
