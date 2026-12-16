// Aurora Pacific — misura degli scatti (7/12). Davide: «la visuale che insegue l'aereo scattava in ogni condizione, con
// ogni risoluzione». Gli strumenti di audit misurano pose ferme; qui si misura un VOLO: per ogni fotogramma quanto dura
// il lavoro del gioco (JavaScript + chiamate WebGL), quanta memoria nuova chiede (i rifiuti che poi il browser deve
// raccogliere: le pause del «garbage collector» sono scatti), e cosa manda alla scheda grafica (shader compilati,
// texture e buffer caricati: sul telefono ogni caricamento a metà volo è un possibile scatto).
//
// Il tempo del gioco è finto e fisso (1/60 s a fotogramma: un passo di simulazione a fotogramma, come un telefono a 60
// fotogrammi al secondo), la durata si misura con l'orologio vero. I comandi sono una sequenza fissa di virate, cabrate e
// raffiche. Con --vero il tempo è quello vero (serve la scheda grafica vera, --gpu, sul Mac): allora contano anche gli
// intervalli fra un fotogramma e l'altro.
//
// Uso: node strumenti/scatti.mjs <url-del-gioco> <uscita.json> [--gpu] [--q=media] [--fotogrammi=1800]
//        [--w=956 --h=440 --dpr=3] [--vero] [--pc] [--attesa=20] [--dprFisso=2] [--profilo=cartella]
//   --attesa: secondi fermi nel menu prima del via (lascia arrivare i modelli che si caricano dopo l'avvio)
//   --profilo: salva anche il profilo del processore e quello delle allocazioni (chi chiede la memoria)
//   PLAYWRIGHT=/percorso/di/playwright se non si trova da solo
// Poi: node strumenti/scatti.mjs --leggi a.json [b.json …] stampa il riassunto (e il confronto).
import { createRequire } from 'node:module';
import { writeFileSync, readFileSync, mkdirSync } from 'node:fs';
import { join } from 'node:path';

const args = process.argv.slice(2);
const opz = Object.fromEntries(args.filter(a => a.startsWith('--')).map(a => { const [k, v] = a.slice(2).split('='); return [k, v ?? true]; }));
const liberi = args.filter(a => !a.startsWith('--'));

// ---------------------------------------------------------------- riassunto
function riassumi(file) {
  const d = JSON.parse(readFileSync(file, 'utf8')), K = d.chiavi, col = n => d.f.map(r => r[K.indexOf(n)]);
  const ord = a => [...a].sort((x, y) => x - y), pct = (a, p) => { const s = ord(a); return s[Math.min(s.length - 1, Math.floor(s.length * p))]; };
  const somma = a => a.reduce((x, y) => x + y, 0), media = a => somma(a) / Math.max(1, a.length);
  const ms = col('ms'), heap = col('heapDelta'), n = ms.length;
  const cresce = heap.filter(h => h > 0), cala = heap.filter(h => h < -200000);
  const r = {
    file, fotogrammi: n, scheda: d.gpu,
    'lavoro ms (mediana)': +pct(ms, 0.5).toFixed(2), 'lavoro ms (95%)': +pct(ms, 0.95).toFixed(2), 'lavoro ms (99%)': +pct(ms, 0.99).toFixed(2), 'lavoro ms (max)': +Math.max(...ms).toFixed(1),
    'fotogrammi oltre 3× la mediana': ms.filter(x => x > 3 * pct(ms, 0.5)).length,
    'memoria nuova KB/fotogramma': +(media(cresce) / 1024).toFixed(1),
    'memoria nuova MB/s a 60': +(media(cresce) * 60 / 1048576).toFixed(1),
    'raccolte viste (heap giù di colpo)': cala.length,
    'buffer rimandati/fotogramma': +media(col('sub')).toFixed(1), 'KB di buffer/fotogramma': +(media(col('subBytes')) / 1024).toFixed(1),
    'buffer rifatti (bufferData) in volo': somma(col('buf')), 'KB': +(somma(col('bufBytes')) / 1024).toFixed(0),
    'texture caricate in volo': somma(col('tex')), 'MB di texture': +(somma(col('texBytes')) / 1048576).toFixed(1),
    'shader compilati in volo': somma(col('compila')), 'programmi collegati in volo': somma(col('collega')),
    'chiamate di disegno (mediana)': pct(col('disegni'), 0.5),
  };
  if (K.includes('raf')) {
    const t = col('raf'), dt = t.slice(1).map((x, i) => x - t[i]);
    if (d.vero) Object.assign(r, { 'intervallo ms (mediana)': +pct(dt, 0.5).toFixed(2), 'intervallo ms (95%)': +pct(dt, 0.95).toFixed(2), 'intervallo ms (99%)': +pct(dt, 0.99).toFixed(2), 'intervallo ms (max)': +Math.max(...dt).toFixed(1), 'fotogrammi saltati (oltre 1,5× la mediana)': dt.filter(x => x > 1.5 * pct(dt, 0.5)).length });
  }
  // quando succedono i caricamenti a metà volo (numero del fotogramma)
  const quando = nome => d.f.map((x, i) => (x[K.indexOf(nome)] > 0 ? i : -1)).filter(i => i >= 0);
  r['fotogrammi con shader'] = quando('compila').join(',');
  r['fotogrammi con texture'] = quando('tex').slice(0, 60).join(',');
  r['fotogrammi con buffer rifatti'] = quando('buf').slice(0, 60).join(',');
  return r;
}
if (opz.leggi) {
  const tutti = [opz.leggi === true ? null : opz.leggi, ...liberi].filter(Boolean).map(riassumi);
  for (const k of Object.keys(tutti[0])) console.log(k.padEnd(44), tutti.map(r => String(r[k]).slice(0, 70).padStart(18)).join('  '));
  process.exit(0);
}

// ---------------------------------------------------------------- misura
const [base, uscita] = liberi;
if (!base || !uscita) { console.error('uso: node scatti.mjs <url> <uscita.json> [--gpu] [--q=media] …  |  node scatti.mjs --leggi a.json [b.json]'); process.exit(1); }
const Q = opz.q || 'media', W = +(opz.w || 956), H = +(opz.h || 440), DPR = +(opz.dpr || 3), N = +(opz.fotogrammi || 1800);
function trovaPlaywright() {
  const req = createRequire(import.meta.url);
  for (const p of [process.env.PLAYWRIGHT, 'playwright', 'playwright-core', '/opt/node-tools/node_modules/playwright/index.js'].filter(Boolean)) { try { return req(p); } catch { /* prossimo */ } }
  throw new Error('playwright non trovato: PLAYWRIGHT=/percorso/node_modules/playwright');
}
const { chromium } = trovaPlaywright();
const comuni = ['--enable-precise-memory-info', '--autoplay-policy=no-user-gesture-required'];
const browser = opz.gpu
  ? await chromium.launch({ channel: 'chrome', headless: false, args: ['--ignore-gpu-blocklist', '--disable-background-timer-throttling', '--disable-renderer-backgrounding', '--disable-backgrounding-occluded-windows', ...comuni] })
  : await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', ...comuni] });
const ctx = await browser.newContext({ viewport: { width: W, height: H }, deviceScaleFactor: DPR, hasTouch: !opz.pc, isMobile: !opz.pc });
const page = await ctx.newPage();
page.on('pageerror', e => console.log('pageerror', e.message));
const T0 = Date.now(); const dice = m => console.log(((Date.now() - T0) / 1000).toFixed(1) + 's', m);

await page.addInitScript(({ virtuale }) => {
  const vero = performance.now.bind(performance);
  const M = window.__mis = { f: [], attivo: false, n: 0, dopo: null };
  // i contatori WebGL: cosa si manda alla scheda
  const C = { compila: 0, collega: 0, texBytes: 0, tex: 0, bufBytes: 0, buf: 0, subBytes: 0, sub: 0, leggi: 0, disegni: 0, stato: 0 };
  const P = WebGL2RenderingContext.prototype;
  const avvolgi = (nome, f) => { const o = P[nome]; if (!o) return; P[nome] = function (...a) { f(a); return o.apply(this, a); }; };
  avvolgi('compileShader', () => { C.compila++; });
  avvolgi('linkProgram', () => { C.collega++; });
  const pixel = (a, i) => { const s = a[a.length - 1]; return a.length >= 9 ? a[i] * a[i + 1] * 4 : s && s.width ? s.width * s.height * 4 : 0; };
  avvolgi('texImage2D', a => { C.tex++; C.texBytes += pixel(a, 3); });
  avvolgi('texSubImage2D', a => { C.tex++; C.texBytes += pixel(a, 4); });
  avvolgi('texImage3D', a => { C.tex++; C.texBytes += a[3] * a[4] * a[5] * 4; });
  avvolgi('texSubImage3D', a => { C.tex++; C.texBytes += a[5] * a[6] * a[7] * 4; });
  avvolgi('compressedTexImage2D', () => { C.tex++; });
  avvolgi('bufferData', a => { C.buf++; const d = a[1]; C.bufBytes += typeof d === 'number' ? d : d ? d.byteLength : 0; });
  avvolgi('bufferSubData', a => { C.sub++; const d = a[2]; C.subBytes += a.length >= 5 ? a[4] * (d.BYTES_PER_ELEMENT || 1) : d ? d.byteLength : 0; });
  avvolgi('readPixels', () => { C.leggi++; });
  for (const n of ['drawElements', 'drawArrays', 'drawElementsInstanced', 'drawArraysInstanced', 'drawRangeElements']) avvolgi(n, () => { C.disegni++; });
  for (const n of ['getProgramParameter', 'getShaderParameter', 'getProgramInfoLog', 'getError', 'checkFramebufferStatus']) avvolgi(n, () => { C.stato++; });
  M.chiavi = ['ms', 'heapDelta', 'heap', ...Object.keys(C), 'raf'];
  // il tempo finto: dal via ogni fotogramma vale 1/60 s
  const raf = window.requestAnimationFrame.bind(window), base = vero();
  let t = 0, parti = false;
  M.parti = () => { parti = virtuale; t = vero() - base; };
  if (virtuale) performance.now = () => (parti ? t : vero() - base);
  window.requestAnimationFrame = f => raf(tv => {
    if (parti) t += 1000 / 60;
    const c0 = { ...C }, h0 = performance.memory ? performance.memory.usedJSHeapSize : 0, a = vero();
    f(parti ? t : virtuale ? vero() - base : tv);
    const b = vero();
    if (!M.attivo) return;
    const h1 = performance.memory ? performance.memory.usedJSHeapSize : 0;
    const r = [+(b - a).toFixed(3), h1 - h0, h1];
    for (const k in C) r.push(C[k] - c0[k]);
    r.push(+tv.toFixed(2));
    M.f.push(r); M.n++;
    if (M.dopo) M.dopo(M.n);
  });
}, { virtuale: !opz.vero });

const url = `${base}${base.includes('?') ? '&' : '?'}debug&modalita=${opz.modalita || 'dogfight'}&q=${Q}${opz.dprFisso ? `&dpr=${opz.dprFisso}` : ''}${opz.extra ? `&${opz.extra}` : ''}`;
dice('apro ' + url);
await page.goto(url, { waitUntil: 'load' });
await page.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 600000, polling: 500 });
if (opz.attesa) { dice(`pronto, aspetto ${opz.attesa} s nel menu`); await page.waitForTimeout(+opz.attesa * 1000); }
let cdp = null;
if (opz.profilo) {
  mkdirSync(opz.profilo, { recursive: true });
  cdp = await ctx.newCDPSession(page);
  await cdp.send('Profiler.enable'); await cdp.send('Profiler.setSamplingInterval', { interval: 200 });
  await cdp.send('HeapProfiler.enable');
}
dice('via');
await page.evaluate(() => { window.__mis.parti(); document.getElementById('vai').click(); });
await page.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 120000, polling: 200 });
if (opz.visuale) await page.evaluate(v => window.__volo.impostaVisuale(v), opz.visuale);
if (cdp) { await cdp.send('Profiler.start'); await cdp.send('HeapProfiler.startSampling', { samplingInterval: 4096, includeObjectsCollectedByMajorGC: true, includeObjectsCollectedByMinorGC: true }); }
// i comandi: una sequenza fissa, legata al numero del fotogramma (uguale per ogni compilazione)
await page.evaluate(({ N, salta }) => {
  const M = window.__mis; M.attivo = true;
  const tasto = (code, giu) => window.dispatchEvent(new KeyboardEvent(giu ? 'keydown' : 'keyup', { code, key: code, bubbles: true }));
  const piano = [[60, 'KeyA', 150], [240, 'KeyD', 200], [470, 'KeyS', 90], [600, 'KeyA', 240], [900, 'KeyW', 60], [1000, 'KeyD', 300], [1400, 'KeyA', 200], [1700, 'KeyS', 120], [1900, 'KeyD', 260], [2200, 'KeyA', 150]];
  M.dopo = n => {
    for (const [da, code, per] of piano) { if (n === da) tasto(code, true); if (n === da + per) tasto(code, false); }
    if (n % 600 === 300) tasto('Space', true);
    if (n % 600 === 420) tasto('Space', false);
    if (n >= N) M.attivo = false;
  };
}, { N });
for (let ultimo = -1; ;) {
  await page.waitForTimeout(5000);
  const st = await page.evaluate(() => ({ n: window.__mis.n, attivo: window.__mis.attivo, modo: window.__volo.modo(), fps: window.__volo.fps(), info: window.__volo.info(), passo: window.__volo.partita().passo }));
  dice(`fotogrammi ${st.n}  ${st.modo}  passo ${st.passo}  dpr ${st.fps.dpr} risp ${st.fps.risparmio}  chiamate ${st.info.chiamate}  triangoli ${st.info.triangoli}`);
  if (!st.attivo || st.modo !== 'volo' || st.n === ultimo) break;
  ultimo = st.n;
}
if (cdp) {
  const { profile } = await cdp.send('Profiler.stop');
  writeFileSync(join(opz.profilo, 'processore.cpuprofile'), JSON.stringify(profile));
  const { profile: mem } = await cdp.send('HeapProfiler.stopSampling');
  writeFileSync(join(opz.profilo, 'memoria.heapprofile'), JSON.stringify(mem));
}
const dati = await page.evaluate(() => ({
  chiavi: window.__mis.chiavi, f: window.__mis.f, fps: window.__volo.fps(), info: window.__volo.info(), ua: navigator.userAgent,
  gpu: (() => { try { const g = document.createElement('canvas').getContext('webgl2'), e = g.getExtension('WEBGL_debug_renderer_info'); return e ? g.getParameter(e.UNMASKED_RENDERER_WEBGL) : ''; } catch { return ''; } })(),
}));
dati.vero = !!opz.vero; dati.opzioni = opz; dati.url = url;
writeFileSync(uscita, JSON.stringify(dati));
dice(`scritto ${uscita}: ${dati.f.length} fotogrammi (${dati.gpu})`);
await browser.close();
