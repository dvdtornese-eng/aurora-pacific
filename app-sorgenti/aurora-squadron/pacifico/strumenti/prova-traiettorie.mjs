// Aurora Pacific — foto delle linee di traiettoria dell'HUD (nemico puntato, colpi, frecce di virata), 15/12.
//
// Serve a confrontare due compilazioni del gioco, «prima» e «dopo» le linee, negli stessi istanti e con lo stesso
// nemico nella stessa posizione. Come prova-spari.mjs: server statico sul gioco compilato, chromium con swiftshader,
// orologio finto di Playwright (page.clock: ogni fotogramma vale 1/60 s e il tempo avanza solo quando lo si fa
// avanzare), Math.random con il seme e lo stesso indirizzo (?modalita=dogfight&q=media&meteo=sereno&ora=11&intro=0).
//
// La messa in scena sta solo qui, nella pagina di prova (il codice del gioco non si tocca): dopo il via si aspetta la
// prima ondata, si tiene UNO Zero (gli altri si tolgono dalla vista: tornerebbero ad attaccare) e lo si mette davanti
// al muso, un po' a sinistra e un po' più in alto, di traverso rispetto alla linea di vista, così si vede la sua virata.
// L'IA lo fa virare da sola; se la virata lo porta fuori dal cono del collimatore lo si rimette com'era e si lascia
// girare mezzo secondo prima della foto (la grafica stima la virata dal cambio di direzione tra un passo e l'altro).
// Lo Zero di prova è indistruttibile e non spara (così le foto non cambiano per un colpo di fortuna).
//
//   node strumenti/prova-traiettorie.mjs <gioco-compilato> <cartella-foto> [--livello=facile|medio|difficile]
//        [--solo=telefono-verticale|telefono-orizzontale|pc[,altro]] [--dpr=2] [--visuale=dietro] [--seriale]
//   node strumenti/prova-traiettorie.mjs --unisci <cartella-prima> <cartella-dopo> <uscita> [--scatto=2|1|3|lontano|vicino|tutti]
//
// <gioco-compilato>: la cartella con index.html (di solito dist/_privato/apps/aurora-squadron/pacifico, oppure una copia
// per il «prima», per esempio /tmp/pacifico-prima). Foto: <formato>-1.png, -2.png, -3.png (0,6 s una dall'altra),
// <formato>-lontano.png (nemico a ~1100 m: la previsione lunga) e <formato>-vicino.png (a ~300 m).
// --livello sceglie l'aiuto alla mira nelle impostazioni prima del via (di base facile, il fuoco automatico è acceso e i colpi veri
// compaiono nelle foto; con difficile le linee, il rombo e il fuoco automatico devono sparire: prova dello spegnimento).
// I formati girano insieme (swiftshader è lento: un fotogramma a 1170×2532 costa un secondo); --seriale li fa uno alla volta.
// Accanto a ogni foto c'è un .json: dove sta il collimatore sullo schermo e come stava lo Zero (serve a --unisci).
// --unisci scrive <uscita>/confronto.jpg (o confronto-<scatto>.jpg): righe = formati, colonne = prima | dopo, foto
// ritagliate attorno al collimatore (il 60% della larghezza, centrate sull'anello: nella visuale da dietro sta in alto,
// non al centro dello schermo; senza il .json si prende il centro).
import { createRequire } from 'node:module';
import { createServer } from 'node:http';
import { mkdirSync, readFileSync, writeFileSync, existsSync, statSync } from 'node:fs';
import { join, extname, resolve, normalize } from 'node:path';

const args = process.argv.slice(2);
const opz = Object.fromEntries(args.filter(a => a.startsWith('--')).map(a => { const [k, ...v] = a.slice(2).split('='); return [k, v.length ? v.join('=') : true]; }));
const posizionali = args.filter(a => !a.startsWith('--'));

// i tre formati: telefono in piedi e in orizzontale (a tocco, dpr 3 se regge) e computer (dpr 1)
const FORMATI = {
  'telefono-verticale': { w: 390, h: 844, telefono: true, dpr: 3 },
  'telefono-orizzontale': { w: 844, h: 390, telefono: true, dpr: 3 },
  'pc': { w: 1440, h: 810, telefono: false, dpr: 1 },
};
// gli scatti: dopo la messa in posizione, la distanza dello Zero dal muso e quanto aspettare prima della foto
const SCATTI = [
  { nome: '1', dist: 720, messa: true, attesa: 500 },
  { nome: '2', dist: 720, messa: false, attesa: 600 },
  { nome: '3', dist: 720, messa: false, attesa: 600 },
  { nome: 'lontano', dist: 1100, messa: true, attesa: 500 },
  { nome: 'vicino', dist: 300, messa: true, attesa: 500 },
];
// fuori da questo intervallo di distanza (frazione di quella voluta) o di angolo dal muso lo Zero non è più «ben in vista»
const D_MIN = 0.55, D_MAX = 1.35, ANG_MAX = 9.5;

// ------------------------------------------------------------------------------------------------ foglio di confronto
if (opz.unisci) {
  const [prima, dopo, uscita] = posizionali;
  if (!prima || !dopo || !uscita) { console.error('uso: --unisci <cartella-prima> <cartella-dopo> <uscita> [--scatto=2|1|3|lontano|vicino|tutti]'); process.exit(1); }
  const sharp = createRequire(import.meta.url)('sharp');
  mkdirSync(uscita, { recursive: true });
  const taglio = Math.min(0.9, Math.max(0.2, parseFloat(opz.ritaglio) || 0.6));   // quanta larghezza dello schermo si tiene
  const quali = opz.scatto === 'tutti' ? SCATTI.map(c => c.nome) : [opz.scatto && opz.scatto !== true ? String(opz.scatto) : '2'];
  const W = 480, ET = 26;   // larghezza di una cella e altezza della riga con la scritta
  for (const scatto of quali) {
    const righe = [];
    for (const formato of Object.keys(FORMATI)) {
      const f = [prima, dopo].map(c => join(c, `${formato}-${scatto}.png`));
      if (!f.every(existsSync)) continue;
      const m = await sharp(f[0]).metadata();
      // il ritaglio: 60% della larghezza; l'altezza segue la forma dello schermo (in piedi più alto), mai più dello schermo
      const cw = Math.round(m.width * taglio), ch = Math.min(m.height, Math.round(Math.min(m.height * taglio, cw * 1.25)));
      // dove sta il collimatore (lo dice il .json della foto «prima», lo stesso posto per entrambe: lo Zero parte uguale);
      // un po' più in basso, perché i colpi partono dall'aereo, sotto l'anello
      const j = join(prima, `${formato}-${scatto}.json`);
      const mir = existsSync(j) ? JSON.parse(readFileSync(j, 'utf8')).mirino : null;
      const cx = mir ? mir.x * m.width / mir.w : m.width / 2, cy = (mir ? mir.y * m.height / mir.h : m.height / 2) + (mir ? 0.1 * ch : 0);
      const lx = Math.min(Math.max(0, Math.round(cx - cw / 2)), m.width - cw), ty = Math.min(Math.max(0, Math.round(cy - ch / 2)), m.height - ch);
      const celle = [];
      for (const file of f) celle.push(await sharp(file).extract({ left: lx, top: ty, width: cw, height: ch }).resize(W, Math.round(W * ch / cw)).png().toBuffer());
      righe.push({ formato, celle, h: Math.round(W * ch / cw) });
    }
    if (!righe.length) { console.log(`scatto ${scatto}: niente da unire (mancano le foto in ${prima} o ${dopo})`); continue; }
    const pezzi = [];
    let y = 0;
    for (const r of righe) {
      ['prima', 'dopo'].forEach((nome, c) => {
        pezzi.push({ input: Buffer.from(`<svg width="${W}" height="${ET}"><rect width="100%" height="100%" fill="#111"/><text x="8" y="18" font-family="sans-serif" font-size="15" fill="#eee">${r.formato} · ${nome} · scatto ${scatto}</text></svg>`), left: c * (W + 4), top: y });
        pezzi.push({ input: r.celle[c], left: c * (W + 4), top: y + ET });
      });
      y += ET + r.h + 4;
    }
    const nomeFile = opz.scatto === undefined ? 'confronto.jpg' : `confronto-${scatto}.jpg`;
    await sharp({ create: { width: 2 * W + 4, height: y, channels: 3, background: '#111' } }).composite(pezzi).jpeg({ quality: 90 }).toFile(join(uscita, nomeFile));
    console.log(`foglio ${join(uscita, nomeFile)} (${righe.map(r => r.formato).join(', ')})`);
  }
  process.exit(0);
}

// ------------------------------------------------------------------------------------------------------ le foto
const [dirGioco, dirFoto] = posizionali;
if (!dirGioco || !dirFoto) { console.error('uso: node strumenti/prova-traiettorie.mjs <gioco-compilato> <cartella-foto> [--livello=facile|medio|difficile] [--solo=formato] [--dpr=N] [--visuale=nome]\n     node strumenti/prova-traiettorie.mjs --unisci <prima> <dopo> <uscita>'); process.exit(1); }
const RADICE = resolve(dirGioco);
if (!existsSync(join(RADICE, 'index.html'))) { console.error('manca la compilazione in', RADICE); process.exit(1); }
const solo = opz.solo && opz.solo !== true ? opz.solo.split(',') : Object.keys(FORMATI);
for (const n of solo) if (!FORMATI[n]) { console.error(`formato sconosciuto: ${n} (ci sono: ${Object.keys(FORMATI).join(', ')})`); process.exit(1); }
// il livello di aiuto alla mira (D9): facile (di base qui: le linee si vedono), medio (solo il rombo) o difficile (niente)
const livello = opz.livello && opz.livello !== true ? opz.livello : 'facile';
if (!['facile', 'medio', 'difficile'].includes(livello)) { console.error('--livello: facile, medio o difficile'); process.exit(1); }
const difficile = livello === 'difficile';
const visuale = opz.visuale && opz.visuale !== true ? opz.visuale : 'dietro';
mkdirSync(dirFoto, { recursive: true });

const TIPI = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.wasm': 'application/wasm', '.json': 'application/json',
  '.glb': 'model/gltf-binary', '.mp3': 'audio/mpeg', '.webp': 'image/webp', '.png': 'image/png', '.jpg': 'image/jpeg',
  '.svg': 'image/svg+xml', '.woff2': 'font/woff2', '.webmanifest': 'application/manifest+json' };
const server = createServer((req, res) => {
  let p = decodeURIComponent(new URL(req.url, 'http://x').pathname);
  if (p.endsWith('/')) p += 'index.html';
  const f = normalize(join(RADICE, p));
  if (!f.startsWith(RADICE) || !existsSync(f) || statSync(f).isDirectory()) { res.writeHead(404); res.end(); return; }
  res.writeHead(200, { 'Content-Type': TIPI[extname(f)] || 'application/octet-stream', 'Content-Length': statSync(f).size });
  res.end(readFileSync(f));
});
await new Promise(r => server.listen(0, '127.0.0.1', r));

function trovaPlaywright() {
  const req = createRequire(import.meta.url);
  for (const p of [process.env.PLAYWRIGHT, 'playwright', 'playwright-core', '/opt/node-tools/node_modules/playwright/index.js'].filter(Boolean)) { try { return req(p); } catch { /* prossimo */ } }
  throw new Error('playwright non trovato');
}
const sharp = createRequire(import.meta.url)('sharp');
const { chromium } = trovaPlaywright();

// ---- cose che girano DENTRO la pagina (solo per la messa in scena: niente di questo sta nel gioco) ----

// mette UNO Zero a `dist` metri davanti al muso, `sx` metri a sinistra e `su` più in alto, di traverso alla linea di
// vista (verso il centro), indistruttibile e senza colpi; gli altri si tolgono. Restituisce null se non c'è uno Zero vivo
function messaInScena({ dist, sx, su }) {
  const s = window.__volo.partita();
  const z = s.zeri.find(q => q.vivo && q.stato !== 4);
  if (!z) return null;
  s.zeri.length = 0; s.zeri.push(z);
  const F = s.dir;
  let Rx = -F[2], Rz = F[0]; const lr = Math.hypot(Rx, Rz) || 1; Rx /= lr; Rz /= lr;   // la destra del muso, orizzontale
  z.x = s.pos[0] + F[0] * dist - Rx * sx; z.y = s.pos[1] + F[1] * dist + su; z.z = s.pos[2] + F[2] * dist - Rz * sx;
  // di traverso: perpendicolare alla linea di vista (orizzontale) verso destra, cioè verso il centro dello schermo, e un
  // filo in allontanamento perché la virata si veda di lato
  const dx = z.x - s.pos[0], dy = z.y - s.pos[1], dz = z.z - s.pos[2], d = Math.hypot(dx, dy, dz) || 1;
  const ux = dx / d, uz = dz / d, lh = Math.hypot(ux, uz) || 1;
  let fx = -uz / lh * 0.96 + ux / lh * 0.28, fz = ux / lh * 0.96 + uz / lh * 0.28;
  const lf = Math.hypot(fx, fz) || 1; fx /= lf; fz /= lf;
  z.fx = fx; z.fy = 0; z.fz = fz; z.vel = 92; z.bancata = 0; z.carico = 1;
  z.ox = z.x; z.oy = z.y; z.oz = z.z;                       // niente salti d'interpolazione
  z.salute = z.saluteMax = z.scudo = z.scudoMax = 1e6;      // non si abbatte
  z.prossimoColpo = 1e9; z.raffica = 0;                     // non spara
  return true;
}
// com'è messo lo Zero rispetto al muso: distanza, angolo dal muso, se è vivo e quanti ce ne sono
function stato() {
  const s = window.__volo.partita();
  const z = s.zeri.find(q => q.vivo && q.stato !== 4);
  if (!z) return { quanti: s.zeri.length, vivo: false };
  const dx = z.x - s.pos[0], dy = z.y - s.pos[1], dz = z.z - s.pos[2], d = Math.hypot(dx, dy, dz) || 1;
  const F = s.dir, c = (dx * F[0] + dy * F[1] + dz * F[2]) / d;
  return { quanti: s.zeri.length, vivo: true, dist: d, ang: Math.acos(Math.max(-1, Math.min(1, c))) * 180 / Math.PI, stato: z.stato, vel: s.vel, miraD: s.miraD, passo: s.passo };
}

// l'intervallo di distanza in cui lo Zero è ben in vista (il principale arriva a 1,5 km)
const FORMATI_LIM = d => ({ min: d * D_MIN, max: Math.min(1450, d * D_MAX) });

// ---- le foto di un formato ----
const errori = [];
const righe = [];
async function giraFormato(nome, browser) {   // un browser per formato: ognuno ha il suo processo grafico, così girano davvero insieme
  const F = FORMATI[nome];
  const dpr = opz.dpr && opz.dpr !== true ? parseFloat(opz.dpr) : F.dpr;
  const ctx = await browser.newContext({ viewport: { width: F.w, height: F.h }, deviceScaleFactor: dpr, isMobile: F.telefono, hasTouch: F.telefono });
  const page = await ctx.newPage();
  page.on('pageerror', e => errori.push(`[${nome}] ${e.message}`));
  page.on('console', m => { if (m.type() === 'error') errori.push(`[${nome}] console: ${m.text()}`); });
  page.on('response', r => { if (r.status() >= 400) errori.push(`[${nome}] ${r.status()} ${r.url().replace(/^http:\/\/127\.0\.0\.1:\d+/, '')}`); });
  await page.addInitScript(() => {
    window.AudioContext = window.webkitAudioContext = undefined;
    // lo stesso seme ogni volta (mulberry32): nemici, scie e lampi cadono uguali in prima e dopo
    let s = 7;
    Math.random = () => { s |= 0; s = s + 0x6D2B79F5 | 0; let t = Math.imul(s ^ s >>> 15, 1 | s); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
    // dove sta il collimatore sullo schermo: l'HUD lo disegna con un arco di raggio 24 al centro della sua matrice
    // (hud.js, ANELLO_MIRA); lo si segna ogni volta, in pixel dello schermo (css)
    const arco = CanvasRenderingContext2D.prototype.arc;
    CanvasRenderingContext2D.prototype.arc = function (x, y, r, ...resto) {
      if (r === 24 && x === 0 && y === 0) { const m = this.getTransform(); if (m.a > 0) window.__mirino = { x: m.e / m.a, y: m.f / m.a, w: innerWidth, h: innerHeight }; }
      return arco.call(this, x, y, r, ...resto);
    };
  });
  await page.clock.install();
  await page.goto(`http://127.0.0.1:${server.address().port}/?modalita=dogfight&q=${opz.q || 'media'}&meteo=sereno&ora=11&dpr=${dpr}&intro=0`);
  await page.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 300000 });
  // impostazioni (il menu le tiene nascoste, ma il valore si cambia lo stesso: come farebbe il giocatore)
  await page.evaluate(liv => {
    const sel = document.getElementById('o-aiuto');
    sel.value = liv; sel.dispatchEvent(new Event('change', { bubbles: true }));
  }, livello);
  await page.click('#vai', { timeout: 240000 });
  await page.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 120000 });
  // da qui il tempo lo comando solo io: fermo l'orologio, così le foto non dipendono da quanto è veloce la macchina
  // (il tempo finto scorre anche da solo finché non lo fermo: se la macchina è carica, tra la lettura e lo stop passa
  // di più, e allora si riprova più avanti)
  for (let margine = 3000; ; margine *= 3) {
    const adesso = await page.evaluate(() => Date.now());
    try { await page.clock.pauseAt(adesso + margine); break; } catch (e) { if (margine > 100000) throw e; }
  }
  await page.evaluate(v => window.__volo.impostaVisuale(v), visuale);
  // l'attesa lunga va a salti di 0,1 s (un solo fotogramma ogni salto: la simulazione fa 6 passi e il disegno costa
  // 6 volte meno); le foto no, quelle si preparano sempre a fotogrammi veri da 16 ms (vedi sotto)
  let atteso = 0;
  const salta = async ms => { for (let t = 0; t < ms; t += 100) await page.clock.fastForward(100); atteso += ms; };
  await salta(2500);   // la camera si posa dietro l'aereo
  // si aspetta la prima ondata (nel Dogfight arriva dopo pochi secondi)
  while (!(await page.evaluate(() => window.__volo.partita().zeri.some(z => z.vivo))) && atteso < 30000) await salta(100);
  if (!(await page.evaluate(() => window.__volo.partita().zeri.length))) throw new Error(`${nome}: nessuno Zero dopo ${atteso} ms`);
  await salta(3000);   // il cartello «ZEROS INBOUND» se ne va dal collimatore
  await page.clock.runFor(500);

  for (const sc of SCATTI) {
    // angoli fissi (sinistra 5,5°, su 3,5°): la distanza cambia la scala, non la posizione sullo schermo
    const mis = { dist: sc.dist, sx: Math.round(sc.dist * Math.tan(5.5 * Math.PI / 180) * 10) / 10, su: Math.round(sc.dist * Math.tan(3.5 * Math.PI / 180) * 10) / 10 };
    const lim = FORMATI_LIM(sc.dist);
    let rimesso = 0, st;
    if (sc.messa) { await page.evaluate(messaInScena, mis); await page.clock.runFor(sc.attesa); }
    else await page.clock.runFor(sc.attesa);
    for (;;) {
      st = await page.evaluate(stato);
      if (st.vivo && st.dist >= lim.min && st.dist <= lim.max && st.ang <= ANG_MAX) break;
      if (rimesso >= 4) break;
      rimesso++;
      await page.evaluate(messaInScena, mis);
      await page.clock.runFor(500);
    }
    const file = join(dirFoto, `${nome}-${sc.nome}.png`);
    await page.screenshot({ path: file });
    // il rosso del rombo al centro dello schermo: una verifica in più (il rosso del gioco è #ff3b30)
    const mirino = await page.evaluate(() => window.__mirino || null);
    // si cerca il rosso attorno al collimatore (o al centro, se non si è visto): il rombo, vuoto o pieno, dello Zero
    const L = Math.round(F.w * dpr * 0.3), cxp = Math.round((mirino ? mirino.x : F.w / 2) * dpr), cyp = Math.round((mirino ? mirino.y : F.h / 2) * dpr);
    const x0 = Math.max(0, Math.min(F.w * dpr - 2 * L, cxp - L)), y0 = Math.max(0, Math.min(F.h * dpr - 2 * L, cyp - L));
    const { data, info } = await sharp(file).extract({ left: x0, top: y0, width: Math.min(2 * L, Math.round(F.w * dpr)), height: Math.min(2 * L, Math.round(F.h * dpr)) }).raw().toBuffer({ resolveWithObject: true });
    let rossi = 0;
    for (let i = 0; i < data.length; i += info.channels) if (data[i] > 215 && data[i + 1] > 20 && data[i + 1] < 105 && data[i + 2] < 95) rossi++;
    const ok = st.vivo && st.dist >= lim.min && st.dist <= lim.max && st.ang <= ANG_MAX;
    writeFileSync(join(dirFoto, `${nome}-${sc.nome}.json`), JSON.stringify({ formato: nome, scatto: sc.nome, dpr, livello, mirino, zero: st, pixelRossi: rossi, rimesso }, null, 1));
    righe.push(`${nome}-${sc.nome}: ${st.vivo ? `Zero a ${Math.round(st.dist)} m, ${st.ang.toFixed(1)}° dal muso, stato ${st.stato}` : 'NESSUNO ZERO VIVO'}, collimatore ${mirino ? `a ${Math.round(mirino.x)},${Math.round(mirino.y)}` : 'NON VISTO'}, pixel rossi attorno ${rossi}${rimesso ? `, rimesso ${rimesso} volte` : ''}${ok ? '' : '  <-- FUORI DAL CONO'}`);
  }
  await ctx.close();
}
const ARGOMENTI = ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'];
const t0 = Date.now();
const uno = async nome => {
  const t = Date.now(), browser = await chromium.launch({ args: ARGOMENTI });
  try { await giraFormato(nome, browser); console.log(`${nome}: fatto in ${Math.round((Date.now() - t) / 1000)} s`); }
  catch (e) { errori.push(`[${nome}] ${e.message.split('\n')[0]}`); console.error(`${nome}: ERRORE ${e.message}`); }
  await browser.close();
};
if (opz.seriale) for (const nome of solo) await uno(nome);
else await Promise.all(solo.map(uno));
server.close();
console.log(`\nfoto in ${resolve(dirFoto)} (${solo.length} formati, livello ${livello}, ${Math.round((Date.now() - t0) / 1000)} s)`);
righe.sort();
for (const r of righe) console.log('  ' + r);
console.log(`errori della pagina: ${errori.length ? '\n  ' + errori.join('\n  ') : 'nessuno'}`);
