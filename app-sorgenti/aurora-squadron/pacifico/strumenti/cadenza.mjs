// Aurora Pacific — prova della cadenza (7/12). Davide: «la visuale che insegue l'aereo scattava in ogni condizione».
// La simulazione va a passi fissi di 1/60 s, lo schermo no: sull'iPhone l'orologio che il browser passa al gioco è a
// millisecondi interi (16, 17, 17… invece di 16,67), col risparmio energetico i fotogrammi sono 30 al secondo, su un
// monitor veloce 120, e quando la scheda grafica non ce la fa ne salta qualcuno. Qui il tempo è finto: per ogni cadenza
// si fa lo stesso volo (stessi comandi agli stessi istanti) e a ogni fotogramma si legge quanti passi di simulazione
// sono partiti, dove guarda la camera e dove sta l'aereo sullo schermo. Se tutto quello che si vede è interpolato bene,
// la velocità sullo schermo cambia poco da un fotogramma all'altro con QUALSIASI cadenza: il «sobbalzo» qui sotto è la
// differenza di velocità fra due fotogrammi di fila, riportata a un fotogramma di 1/60 s (pixel per l'aereo,
// millesimi di radiante per la camera). Un valore alto con una cadenza e basso con «60» è uno scatto che viene dal
// ciclo di gioco, non dalla scheda grafica.
//
// Uso: node strumenti/cadenza.mjs <url-del-gioco> [uscita.json] [--cadenze=60,60cr,60ms,60tr,30ms,120,45ms,salti] [--secondi=12]
//        [--w=844 --h=390] [--q=bassa] [--modalita=esplora]
//   PLAYWRIGHT=/percorso/di/playwright se non si trova da solo
import { createRequire } from 'node:module';
import { writeFileSync } from 'node:fs';

const args = process.argv.slice(2);
const opz = Object.fromEntries(args.filter(a => a.startsWith('--')).map(a => { const [k, v] = a.slice(2).split('='); return [k, v ?? true]; }));
const [base, uscita] = args.filter(a => !a.startsWith('--'));
if (!base) { console.error('uso: node cadenza.mjs <url> [uscita.json] [--cadenze=60,60cr,60ms,60tr,30ms,120,45ms,salti] [--secondi=12]'); process.exit(1); }
const W = +(opz.w || 844), H = +(opz.h || 390), SECONDI = +(opz.secondi || 12);

// le cadenze: gli intervalli veri fra i fotogrammi (ms, a ripetizione) e se l'orologio dato al gioco è a ms interi
const F = 1000 / 60;
export const CADENZE = {
  '60': { nome: '60 al secondo, orologio preciso (Chrome)', passi: [F], interi: false },
  '60cr': { nome: '60 al secondo, orologio preciso con ±0,05 ms di tremolio (Chrome vero)', passi: [F], interi: false, tremolio: 0.05 },
  '60ms': { nome: '60 al secondo, orologio a ms interi (iPhone)', passi: [F], interi: true },
  '60tr': { nome: '60 al secondo, ms interi e chiamata che arriva con ±0,4 ms di tremolio (iPhone vero)', passi: [F], interi: true, tremolio: 0.4 },
  '30ms': { nome: '30 al secondo, ms interi (iPhone in risparmio energetico o caldo)', passi: [2 * F], interi: true, tremolio: 0.4 },
  '120': { nome: '120 al secondo, orologio preciso (monitor veloce)', passi: [F / 2], interi: false },
  '45ms': { nome: 'circa 45 al secondo: la scheda salta un fotogramma su tre, ms interi', passi: [F, F, 2 * F], interi: true, tremolio: 0.4 },
  salti: { nome: '60 al secondo con un fotogramma saltato ogni 37, ms interi', passi: [...Array(36).fill(F), 2 * F], interi: true, tremolio: 0.4 },
};
const scelte = String(opz.cadenze || Object.keys(CADENZE).join(',')).split(',').filter(c => CADENZE[c]);

function trovaPlaywright() {
  const req = createRequire(import.meta.url);
  for (const p of [process.env.PLAYWRIGHT, 'playwright', 'playwright-core', '/opt/node-tools/node_modules/playwright/index.js'].filter(Boolean)) { try { return req(p); } catch { /* prossimo */ } }
  throw new Error('playwright non trovato: PLAYWRIGHT=/percorso/node_modules/playwright');
}
const { chromium } = trovaPlaywright();
const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--autoplay-policy=no-user-gesture-required'] });

async function vola(sigla) {
  const cad = CADENZE[sigla];
  const ctx = await browser.newContext({ viewport: { width: W, height: H }, deviceScaleFactor: 1, hasTouch: true, isMobile: true });
  const page = await ctx.newPage();
  page.on('pageerror', e => console.log('pageerror', e.message));
  await page.addInitScript(({ passi, interi, tremolio }) => {
    // niente scossa dello schermo: qui si misura solo il ciclo di gioco
    try { localStorage.setItem('aurora-pacifico:pref', JSON.stringify({ scossa: 'spenta' })); } catch { /* pazienza */ }
    // L'orologio finto parte col caricamento della pagina, come in un browser vero: lì ogni fotogramma arriva a un
    // multiplo esatto dell'intervallo dello schermo, e il resto del conto del gioco (quanto manca al prossimo passo
    // di simulazione) resta sempre a cavallo dello zero. È il caso peggiore, ed è quello di tutti i giorni.
    const raf = window.requestAnimationFrame.bind(window);
    const M = window.__cad = { f: [], attivo: false, t: 1000, k: 0, dopo: null, da: -1 };
    // il browser non chiama il gioco sempre allo stesso punto del fotogramma: un tremolio (ms) a caso ma ripetibile
    let seme = 12345, sporco = 0;
    const caso = () => { seme = (seme * 1664525 + 1013904223) >>> 0; return seme / 4294967296 - 0.5; };
    const orologio = () => (interi ? Math.round(M.t + sporco) : M.t + sporco);
    performance.now = orologio;
    window.requestAnimationFrame = f => raf(() => {
      M.t += passi[M.k % passi.length]; M.k++; sporco = tremolio * 2 * caso();
      f(orologio());
      if (M.attivo && M.misura) M.misura(M.t);
      if (M.dopo) M.dopo(M.t);
    });
  }, { passi: cad.passi, interi: cad.interi, tremolio: cad.tremolio || 0 });
  await page.goto(`${base}${base.includes('?') ? '&' : '?'}debug&dpr=1&modalita=${opz.modalita || 'esplora'}&q=${opz.q || 'bassa'}&scenario=1&meteo=sereno&ora=11`, { waitUntil: 'load' });
  await page.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 600000, polling: 500 });
  await page.evaluate(() => document.getElementById('vai').click());
  await page.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 120000, polling: 200 });
  await page.evaluate(({ H, durata }) => {
    const M = window.__cad, sc = window.__scena, c = sc.camera, V = c.position.constructor, d = new V(), o = new V();
    const tasto = (code, giu) => window.dispatchEvent(new KeyboardEvent(giu ? 'keydown' : 'keyup', { code, key: code, bubbles: true }));
    // i comandi, a istanti fissi del tempo di gioco (ms dall'inizio della misura): cabrata, virate, picchiata
    const piano = [[1500, 'KeyS', 1500], [3500, 'KeyA', 2000], [6000, 'KeyW', 1200], [7500, 'KeyD', 2500], [10500, 'KeyS', 1000]];
    const fatti = new Set();
    let da = -1;
    M.misura = t => {
      if (da < 0) da = t;
      c.getWorldDirection(d); sc.aereo.getWorldPosition(o); o.project(c);
      M.f.push([+(t - da).toFixed(3), window.__volo.partita().passo, d.x, d.y, d.z, o.x * 0.5 * c.aspect * H, -o.y * 0.5 * H]);
    };
    M.dopo = t => {
      if (da < 0) return;
      for (const [quando, code, per] of piano) {
        if (t - da >= quando && !fatti.has(quando)) { fatti.add(quando); tasto(code, true); }
        if (t - da >= quando + per && !fatti.has(-quando)) { fatti.add(-quando); tasto(code, false); }
      }
      if (t - da >= durata) M.attivo = false;
    };
    // mezzo secondo perché la camera si assesti dopo il via, poi si misura
    setTimeout(() => { M.attivo = true; }, 0);
  }, { H, durata: SECONDI * 1000 });
  for (let ultimo = -1; ;) {
    await page.waitForTimeout(3000);
    const st = await page.evaluate(() => ({ n: window.__cad.f.length, attivo: window.__cad.attivo, modo: window.__volo.modo() }));
    if (!st.attivo || st.modo !== 'volo' || st.n === ultimo) break;
    ultimo = st.n;
  }
  const f = await page.evaluate(() => window.__cad.f);
  if (opz.grezzi) writeFileSync(`${opz.grezzi}-${sigla}.json`, JSON.stringify(f));
  await ctx.close();
  return f;
}

// ---------------------------------------------------------------- conti
const rms = a => Math.sqrt(a.reduce((s, x) => s + x * x, 0) / Math.max(1, a.length));
const pct = (a, p) => { const s = [...a].map(Math.abs).sort((x, y) => x - y); return s[Math.min(s.length - 1, Math.floor(s.length * p))] || 0; };
function conti(f) {
  // si scarta il primo secondo (la camera che si assesta dopo il via)
  const g = f.filter(r => r[0] >= 1000);
  const passi = {}; const sob = { camera: [], aereo: [] };
  let vPrec = null;
  for (let i = 1; i < g.length; i++) {
    const a = g[i - 1], b = g[i], dt = b[0] - a[0];
    const n = b[1] - a[1]; passi[n] = (passi[n] || 0) + 1;
    // la direzione in cui guarda la camera è un vettore lungo 1: la sua velocità è in radianti al millisecondo
    const v = [(b[2] - a[2]) / dt, (b[3] - a[3]) / dt, (b[4] - a[4]) / dt, (b[5] - a[5]) / dt, (b[6] - a[6]) / dt];
    if (vPrec) {
      sob.camera.push(Math.hypot(v[0] - vPrec[0], v[1] - vPrec[1], v[2] - vPrec[2]) * F * 1000);   // mrad per fotogramma di 1/60 s
      sob.aereo.push(Math.hypot(v[3] - vPrec[3], v[4] - vPrec[4]) * F);                            // pixel per fotogramma di 1/60 s
    }
    vPrec = v;
  }
  return {
    fotogrammi: g.length, passi,
    'camera: sobbalzo medio (mrad)': +rms(sob.camera).toFixed(3), 'camera: 99% (mrad)': +pct(sob.camera, 0.99).toFixed(3),
    'aereo: sobbalzo medio (px)': +rms(sob.aereo).toFixed(3), 'aereo: 99% (px)': +pct(sob.aereo, 0.99).toFixed(3), 'aereo: massimo (px)': +pct(sob.aereo, 1).toFixed(2),
  };
}

const risultati = {};
for (const sigla of scelte) {
  const f = await vola(sigla);
  const r = risultati[sigla] = { nome: CADENZE[sigla].nome, ...conti(f) };
  console.log(`\n${sigla}: ${r.nome}`);
  console.log(`  fotogrammi ${r.fotogrammi} · passi di simulazione per fotogramma: ${Object.entries(r.passi).map(([k, v]) => `${k}→${v}`).join('  ')}`);
  console.log(`  camera: sobbalzo medio ${r['camera: sobbalzo medio (mrad)']} mrad, 99% ${r['camera: 99% (mrad)']} · aereo: medio ${r['aereo: sobbalzo medio (px)']} px, 99% ${r['aereo: 99% (px)']}, massimo ${r['aereo: massimo (px)']}`);
  if (uscita) writeFileSync(uscita, JSON.stringify({ url: base, opzioni: opz, risultati }, null, 1));
}
await browser.close();
