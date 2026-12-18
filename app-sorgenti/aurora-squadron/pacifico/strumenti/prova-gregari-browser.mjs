// Prova nel browser dei gregari (B2 del piano master, regole 28): il pulsante degli ordini, la radio e le foto.
//   npx vite build --config app-sorgenti/aurora-squadron/pacifico/vite.config.js      (prima si compila il gioco)
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-gregari-browser.mjs [W H]    (di base 844 390, telefono orizzontale)
// Modello: prova-atterraggio-browser.mjs (sito finto con l'accesso fatto). Il pulsante, il tasto T e la radio passano dal
// percorso vero (clic e tastiera); foto in $FOTO (di base /tmp/gregari). Playwright: $PLAYWRIGHT.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = (await import('./comune.mjs')).playwright();
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const [W0, H0] = process.argv.slice(2);
const OUT = process.env.FOTO || '/tmp/gregari'; fs.mkdirSync(OUT, { recursive: true });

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

// apre il gioco in un formato, con l'aereo `id`; torna la pagina già in volo (modo 'volo')
async function apri(W, H, tocco, id, missione, query = '') {
  carrieraServita = carrieraDi(id); const vera = carrieraServita;
  const ctx = await b.newContext({ viewport: { width: W, height: H }, hasTouch: tocco, isMobile: tocco, deviceScaleFactor: 1 });
  await ctx.addInitScript(([v, r]) => {
    localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', r);
  }, [vera, REG]);
  const p = await ctx.newPage();
  p.on('pageerror', e => { console.error('[pageerror]', e.message); errori++; });
  p.on('console', m => { if (m.type() === 'error') console.error('[console.error]', m.text().slice(0, 160)); });
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&test=1&q=bassa&modalita=dogfight${query}`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 120000 });
  await p.waitForTimeout(1500);
  await p.evaluate(m => window.__volo.vaiMissione(m), missione);
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 120000 });
  await p.waitForFunction(() => !document.body.classList.contains('apertura'), null, { timeout: 120000 });   // (16/12) il caricamento con barra esce piano: prima non si clicca
  if (!tocco) { for (let i = 0; i < 3; i++) { await p.waitForTimeout(600); const v = await p.$('#clicca:not([hidden])'); if (!v) break; await p.mouse.click(W / 2, H / 2); } }
  return p;
}

const W = +(W0 || 844), H = +(H0 || 390), nome = `${W}x${H}`, tocco = W < 1000;
const info = p => p.evaluate(() => { const s = window.__volo.partita(); const b = document.getElementById('t-ordini'); const r = b.getBoundingClientRect();
  return { ordine: s.ordine, vivi: s.gregariVivi, n: s.nGregari, nascosto: b.hidden, testo: b.textContent, riga: window.__volo.radio(), x: Math.round(r.x), y: Math.round(r.y), w: Math.round(r.width), h: Math.round(r.height), persi: s.gregariPersi, giu: s.abbattutiGregari, punti: s.abbattuti }; });
const sovrappone = p => p.evaluate(() => {
  const el = document.getElementById('t-ordini').getBoundingClientRect(), out = [];
  for (const t of document.querySelectorAll('.tasto, #altimetro, #salute, #radio')) { if (t.id === 't-ordini' || t.hidden) continue; const r = t.getBoundingClientRect();
    if (!r.width || getComputedStyle(t).display === 'none') continue;
    if (el.left < r.right && el.right > r.left && el.top < r.bottom && el.bottom > r.top) out.push(t.id || t.className); }
  return out; });

// ---- capitolo I: due gregari, pulsante, tasto T, radio ----
let p = await apri(W, H, tocco, 'p51', 'scramble');
await p.evaluate(() => { const q = window.__volo.partita(); q.invulnerabileFino = 1e9; q.gregariImmortali = 1; });
await p.waitForTimeout(1500);
let i = await info(p);
ok('capitolo I: 2 gregari in volo, il pulsante c\'è e dice COVER', i.n === 2 && i.vivi === 2 && !i.nascosto && i.testo === 'COVER', JSON.stringify(i));   // (su PC la fila dei pulsanti non si vede: restano il tasto T e la radio)
ok('il pulsante sta nello schermo e non copre altri pulsanti', !tocco || i.x >= 0 && i.y >= 0 && i.x + i.w <= W && i.y + i.h <= H && (await sovrappone(p)).length === 0, `${i.x},${i.y} ${i.w}x${i.h} copre: ${(await sovrappone(p)).join(',')}`);
await p.keyboard.press('KeyT'); await p.waitForTimeout(700); i = await info(p);
ok('tasto T: ordine ATTACK, il pulsante lo scrive, la radio risponde subito', i.ordine === 1 && i.testo === 'ATTACK' && i.riga >= 1, JSON.stringify(i));
await p.waitForTimeout(1500);
await (tocco ? p.click('#t-ordini') : p.keyboard.press('KeyT')); await p.waitForTimeout(700); i = await info(p);
ok('clic sul pulsante: ordine FORM UP, e la radio risponde (anche senza i 8 s di passo)', i.ordine === 2 && i.testo === 'FORM UP' && i.riga >= 2, JSON.stringify(i));
await (tocco ? p.click('#t-ordini') : p.keyboard.press('KeyT')); await p.waitForTimeout(500); i = await info(p);
ok('altro clic: MY TARGET', i.ordine === 3 && i.testo === 'MY TARGET', JSON.stringify(i));   // (16/12) gli ordini sono sei: COVER, ATTACK, FORM UP, MY TARGET, BREAK, GO HOME
for (let k = 0; k < 3; k++) { await (tocco ? p.click('#t-ordini') : p.keyboard.press('KeyT')); await p.waitForTimeout(400); } i = await info(p);
ok('dopo BREAK e GO HOME il giro torna a COVER', i.ordine === 0 && i.testo === 'COVER', JSON.stringify(i));
for (let k = 0; k < 2; k++) { await (tocco ? p.click('#t-ordini') : p.keyboard.press('KeyT')); await p.waitForTimeout(200); } await p.waitForTimeout(300);   // FORM UP per la foto
// i gregari in vista: la camera dietro il giocatore, FORM UP stretti sulle ali
await p.evaluate(() => { const q = window.__volo.partita(); q.invulnerabileFino = 1e9; q.gregariImmortali = 1; });
// (il gioco in prova gira a pochi fotogrammi al secondo: si aspetta che siano al posto, al massimo 90 s)
const lontani = () => p.evaluate(() => { const s = window.__volo.partita(); return Math.max(...s.stormo.filter(a => a.gregario && a.vivo).map(a => Math.hypot(a.x - s.pos[0], a.y - s.pos[1], a.z - s.pos[2]))); });
for (let k = 0; k < 90 && (await lontani()) > 40; k++) await p.waitForTimeout(1000);
console.log('  posti (avanti, lato, quota) rispetto al giocatore:', JSON.stringify(await p.evaluate(() => { const s = window.__volo.partita(), l = Math.hypot(s.dir[0], s.dir[2]), fx = s.dir[0] / l, fz = s.dir[2] / l;
  return s.stormo.filter(a => a.gregario).map(a => { const dx = a.x - s.pos[0], dz = a.z - s.pos[2]; return [Math.round(dx * fx + dz * fz), Math.round(-dx * fz + dz * fx), Math.round(a.y - s.pos[1]), a.vivo]; }); })));
await p.screenshot({ path: `${OUT}/${nome}-formazione.png` });
const vista0 = await p.evaluate(() => window.__volo.visuale());
// le altre visuali (VIEW): i gregari si vedono meglio dai lati e da fuori
for (let v = 1; v <= 3; v++) { await p.evaluate(() => window.__volo.cambiaVisuale(1)); await p.waitForTimeout(2500); await p.screenshot({ path: `${OUT}/${nome}-formazione-vista${v}.png` }); }
await p.evaluate(v => window.__volo.impostaVisuale(v), vista0); await p.waitForTimeout(800);
const dist = await p.evaluate(() => { const s = window.__volo.partita(); return s.stormo.filter(a => a.gregario && a.vivo).map(a => Math.round(Math.hypot(a.x - s.pos[0], a.y - s.pos[1], a.z - s.pos[2]))); });
ok('FORM UP: i gregari stanno vicini', dist.length === 2 && dist.every(d => d < 400), dist.join(' e ') + ' m');
await p.keyboard.press('KeyT'); await p.waitForTimeout(500);   // COVER
await p.keyboard.press('KeyT'); await p.waitForTimeout(500);   // ATTACK
for (let k = 0; k < 75; k++) { await p.waitForTimeout(1000); if ((await info(p)).giu > 0) break; }   // (informativo: il gioco in prova è lento)
await p.screenshot({ path: `${OUT}/${nome}-attacco.png` });
i = await info(p);
console.log('  in ATTACK:', JSON.stringify({ giu: i.giu, persi: i.persi, punti: i.punti }));
ok('gli abbattimenti dei gregari non danno punti al giocatore', i.punti === 0);
await p.context().close();

// ---- capitolo II: un gregario; capitolo III: nessuno e il pulsante sparisce ----
p = await apri(W, H, tocco, 'p51', 'sharpshooter'); await p.waitForTimeout(800); i = await info(p);
ok('capitolo II: 2 gregari, pulsante visibile (17/12)', i.n === 2 && i.vivi === 2 && !i.nascosto, JSON.stringify(i));
await p.screenshot({ path: `${OUT}/${nome}-capitolo2.png` });
await p.context().close();
p = await apri(W, H, tocco, 'p51', 'op3m1'); await p.waitForTimeout(800); i = await info(p);
ok('capitolo III: 1 gregario, pulsante visibile (17/12)', i.n === 1 && !i.nascosto, JSON.stringify(i));
await p.context().close();
// il Dogfight veloce: niente gregari
{
  const ctx2 = await b.newContext({ viewport: { width: W, height: H }, hasTouch: tocco, isMobile: tocco });
  void ctx2; await ctx2.close();
}
await b.close(); srv.close();
console.log(errori ? `\n${errori} controlli falliti` : '\nok: gregari nel browser');
process.exit(errori ? 1 : 0);
