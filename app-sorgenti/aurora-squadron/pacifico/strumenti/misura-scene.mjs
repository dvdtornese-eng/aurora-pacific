// Aurora Pacific — le misure delle scene di riferimento (12/12, piano del grande aggiornamento W13, regola 12 di
// REGOLE-GRAFICA.md: «si misura sempre prima e dopo, con lo stesso seme»).
//
// Apre il gioco in Chromium (SwiftShader nel cloud, o il Chrome vero con --gpu) e misura, in tre formati, le scene di
// riferimento del piano: per ognuna triangoli e chiamate di disegno del fotogramma intero (scena, ombre e
// post-produzione), particelle vive e memoria della scheda grafica (texture, immagini di lavoro e buffer, contati quando
// il gioco li crea, come in audit-grafica.mjs). Poi le confronta col budget di REGOLE-GRAFICA.md e, se gli si dà una
// base, con le misure di prima.
//
//   dogfight  il primo fotogramma del Dogfight dopo FLY (la simulazione resta ferma: col mouse il volo aspetta il clic)
//   eastern   passaggio basso, 120 m, sopra Eastern Island verso ovest: la vista con più oggetti del gioco
//   alto250 / alto500   a 250 e 500 m sopra Midway, in picchiata dolce verso Eastern Island (16/12)
//   flotta    attacco in picchiata alle due portaerei giapponesi da 1,5 km, 500 m di quota (volo libero)
//   trailer   tutto il trailer in prova (?intro=prova, tempo finto a passi di 1/12 s): il picco di ogni inquadratura
//             (la «picchiata» è la scena del piano; il picco vero può stare altrove)
//
// Le pose sono fisse, la simulazione è ferma e la camera si rimette subito dietro l'aereo: due giri sulla stessa
// versione danno la stessa memoria e triangoli e chiamate entro pochi per mille (nuvole e piante che sfumano tra due
// fasce; 12/12: 4 giri, Eastern 88.7-88.9 mila triangoli, 112-114 chiamate). I tempi in SwiftShader non valgono e qui
// non si scrivono. Mentre misura, non salvare file del gioco: Vite ricarica la pagina e il giro si ferma.
//
// Uso (dalla radice del repository, col gioco servito da un server qualunque):
//   NODE_PATH=$(npm root -g) node app-sorgenti/aurora-squadron/pacifico/strumenti/misura-scene.mjs <url> [opzioni]
//   --formati=telefono,traverso,pc   quali formati (telefono 390×844 media, traverso 844×390 media, pc 1280×720 alta)
//   --scene=dogfight,eastern,flotta,trailer
//   --trailer=0-36.2                 il tratto del trailer da misurare (secondi)
//   --scrivi=strumenti/misure-base.json   dove scrivere le misure (la base nuova)
//   --confronta=strumenti/misure-base.json  la base con cui confrontare
//   --foto=cartella                  una foto per scena e formato (per controllare le pose)
//   --gpu                            Chrome installato con la scheda grafica vera (sul Mac)
// Esce con 2 se una scena sta fuori dal budget o la memoria della scheda supera di oltre il 15% quella della base.
import { createRequire } from 'node:module';
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { execFileSync } from 'node:child_process';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';

const args = process.argv.slice(2);
const opz = Object.fromEntries(args.filter(a => a.startsWith('--')).map(a => { const [k, v] = a.slice(2).split('='); return [k, v ?? true]; }));
const [base] = args.filter(a => !a.startsWith('--'));
if (!base) { console.error('uso: node misura-scene.mjs <url> [--formati=…] [--scene=…] [--scrivi=file] [--confronta=file] [--foto=cartella]'); process.exit(1); }

// il budget per fotogramma (REGOLE-GRAFICA.md §1): media = telefono, alta = tablet e PC
const BUDGET = {
  media: { triangoli: 250000, chiamate: 150, particelle: 1500 },
  alta: { triangoli: 450000, chiamate: 220, particelle: 4000 },
};
const MEMORIA_IN_PIU = 0.15;   // nessuna modifica oltre +15% di memoria della scheda rispetto alla base
const FORMATI = {
  telefono: { w: 390, h: 844, q: 'media' },
  traverso: { w: 844, h: 390, q: 'media' },
  pc: { w: 1280, h: 720, q: 'alta' },
};
const SCENE = ['dogfight', 'eastern', 'flotta', 'trailer', 'alto250', 'alto500', 'posa', 'temporale'];
const formati = (opz.formati ? String(opz.formati).split(',') : Object.keys(FORMATI)).filter(f => FORMATI[f]);
const scene = (opz.scene ? String(opz.scene).split(',') : SCENE).filter(s => SCENE.includes(s));
const [TRAILER_DA, TRAILER_A] = String(opz.trailer || '0-36.2').split('-').map(Number);
const ATTESA = 40, CAMPIONI = 24;   // fotogrammi per assestare la camera dopo una posa, fotogrammi misurati
// lo stesso mondo, lo stesso cielo, la stessa risoluzione (?dpr fisso: niente scala né risparmio)
const FISSI = 'debug&scenario=1&meteo=sereno&ora=11&dpr=1';

// i nomi delle inquadrature del trailer, nell'ordine del copione (regia.inquadratura() dà l'indice)
const NOMI_TRAILER = (() => {
  try {
    const testo = readFileSync(new URL('../src/apertura/copione.js', import.meta.url), 'utf8');
    const nomi = [...testo.matchAll(/\bda: [\w.]+, a: [\w.+ ]+, nome: '([^']+)'/g)].map(m => m[1]);
    const fine = nomi.indexOf('menu');
    return fine > 0 ? nomi.slice(0, fine) : nomi;
  } catch { return []; }
})();

// (16/12) sceglie il primo Playwright che ha davvero un Chromium installato (quello del repository, senza `npx playwright install
// chromium`, non basta: prima questo dava un errore oscuro dentro l'avvio del browser)
import { existsSync } from 'node:fs';
function trovaPlaywright() {
  const req = createRequire(import.meta.url);
  const trovati = [];
  for (const p of [process.env.PLAYWRIGHT, 'playwright', 'playwright-core', '/opt/node-tools/node_modules/playwright/index.js'].filter(Boolean)) {
    try {
      const pw = req(p);
      let percorso = ''; try { percorso = pw.chromium.executablePath(); } catch { /* niente */ }
      if (opz.gpu || (percorso && existsSync(percorso))) return pw;
      trovati.push(`${p} (manca il Chromium: npx playwright install chromium)`);
    } catch { /* prossimo */ }
  }
  throw new Error(`Playwright con Chromium non trovato${trovati.length ? ': ' + trovati.join('; ') : ''}. Installalo (npm ci && npx playwright install chromium) o punta PLAYWRIGHT=/percorso/node_modules/playwright/index.js`);
}
const { chromium } = trovaPlaywright();
const browser = opz.gpu
  ? await chromium.launch({ channel: 'chrome', headless: false, args: ['--ignore-gpu-blocklist', '--disable-background-timer-throttling', '--disable-renderer-backgrounding'] })
  : await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const T0 = Date.now();
const passo = m => console.log(`${((Date.now() - T0) / 1000).toFixed(0).padStart(4)} s  ${m}`);
if (opz.foto) mkdirSync(opz.foto, { recursive: true });

// ---------------------------------------------------------------- nella pagina, prima che parta il gioco
// La memoria della scheda: ogni texture, immagine di lavoro e buffer si conta quando nasce, con i suoi byte (lo stesso
// conto di audit-grafica.mjs, ridotto ai totali). Poi un contatore che legge renderer.info dopo ogni fotogramma.
function preparaPagina() {
  // senza il blocco del puntatore, dopo FLY il volo col mouse aspetta il clic (CLICK TO FLY): la simulazione resta
  // ferma e la scena si disegna lo stesso. Così una posa resta quella, e le misure non dipendono da quanto è lento il
  // processore (comandi.js lo chiede solo se esiste)
  delete Element.prototype.requestPointerLock;
  const P = WebGL2RenderingContext.prototype;
  const BPP = { 0x8058: 4, 0x8C43: 4, 0x1908: 4, 0x8051: 3, 0x1907: 3, 0x822B: 2, 0x8227: 2, 0x8229: 1, 0x1903: 1, 0x1909: 1, 0x190A: 2,
    0x881A: 8, 0x881B: 6, 0x822F: 4, 0x822D: 2, 0x8814: 16, 0x8815: 12, 0x8230: 8, 0x822E: 4, 0x88F0: 4, 0x81A6: 4, 0x81A5: 2,
    0x8CAC: 4, 0x8C3D: 4, 0x8C3A: 4, 0x8D48: 1, 0x81A7: 4, 0x8CAD: 8, 0x8D62: 2, 0x8056: 2, 0x8057: 2, 0x8059: 4 };
  const bpp = (f, tipo) => {
    if ((f === 0x1908 || f === 0x1907) && (tipo === 0x140B || tipo === 0x8D61)) return f === 0x1908 ? 8 : 6;   // mezzo float
    if ((f === 0x1908 || f === 0x1907) && tipo === 0x1406) return f === 0x1908 ? 16 : 12;
    return BPP[f] ?? 4;
  };
  const M = window.__memGL = { tex: new Map(), rb: new Map(), buf: new Map() };
  let unita = 0, rbLegato = null; const legati = {}, lb = {};
  const chiave = t => (t >= 0x8515 && t <= 0x851A) ? 0x8513 : t;   // facce del cubo → il cubo
  const tex = target => (legati[unita] || {})[chiave(target)];
  const avvolgi = (n, f) => { const o = P[n]; P[n] = function (...a) { f.call(this, a); return o.apply(this, a); }; };
  avvolgi('activeTexture', a => { unita = a[0]; });
  avvolgi('bindTexture', a => { (legati[unita] = legati[unita] || {})[a[0]] = a[1]; });
  avvolgi('texStorage2D', a => { const [target, livelli, f, w, h] = a; const t = tex(target); if (!t) return;
    let b = 0; for (let l = 0; l < livelli; l++) b += Math.max(1, w >> l) * Math.max(1, h >> l) * bpp(f); M.tex.set(t, b * (target === 0x8513 ? 6 : 1)); });
  avvolgi('texStorage3D', a => { const [target, livelli, f, w, h, d] = a; const t = tex(target); if (!t) return;
    let b = 0; for (let l = 0; l < livelli; l++) b += Math.max(1, w >> l) * Math.max(1, h >> l) * (target === 0x8C1A ? d : Math.max(1, d >> l)) * bpp(f); M.tex.set(t, b); });
  // texImage2D: ogni livello e ogni faccia si somma (il livello 0 rifatto sostituisce il conto)
  const livelli = new Map();
  avvolgi('texImage2D', a => {
    const target = a[0], livello = a[1], f = a[2]; let w, h, tipo;
    if (a.length >= 8) { w = a[3]; h = a[4]; tipo = a[7]; } else { const s = a[5]; w = s.width || s.videoWidth || 0; h = s.height || s.videoHeight || 0; tipo = a[4]; }
    const t = tex(target); if (!t) return;
    const l = livelli.get(t) || {}; l[livello + ':' + target] = w * h * bpp(f, tipo); livelli.set(t, l);
    M.tex.set(t, Object.values(l).reduce((x, y) => x + y, 0));
  });
  avvolgi('generateMipmap', a => { const t = tex(a[0]); if (t && M.tex.has(t)) M.tex.set(t, M.tex.get(t) * 4 / 3); });
  avvolgi('deleteTexture', a => { M.tex.delete(a[0]); livelli.delete(a[0]); });
  avvolgi('bindRenderbuffer', a => { rbLegato = a[1]; });
  avvolgi('renderbufferStorage', a => { if (rbLegato) M.rb.set(rbLegato, a[2] * a[3] * bpp(a[1])); });
  avvolgi('renderbufferStorageMultisample', a => { if (rbLegato) M.rb.set(rbLegato, a[3] * a[4] * bpp(a[2]) * Math.max(1, a[1])); });
  avvolgi('deleteRenderbuffer', a => { M.rb.delete(a[0]); });
  avvolgi('bindBuffer', a => { lb[a[0]] = a[1]; });
  avvolgi('bufferData', a => { const b = lb[a[0]]; if (b) M.buf.set(b, typeof a[1] === 'number' ? a[1] : (a[1] ? a[1].byteLength : 0)); });
  avvolgi('deleteBuffer', a => { M.buf.delete(a[0]); });
  const somma = m => { let s = 0; for (const v of m.values()) s += v; return s / 1048576; };
  window.__memoriaMB = () => ({ texture: somma(M.tex), immagini: somma(M.rb), buffer: somma(M.buf) });

  // il contatore: un giro di requestAnimationFrame registrato dopo quello del gioco legge il fotogramma appena
  // disegnato (scena.disegna azzera renderer.info all'inizio di ogni fotogramma: qui c'è il fotogramma intero)
  const raf = window.requestAnimationFrame.bind(window);
  const C = window.__conta = { fotogrammi: 0, campioni: null, attesa: [] };
  window.__contaAvvia = () => {
    if (C.avviato) return; C.avviato = true;
    const giro = () => {
      raf(giro); C.fotogrammi++;
      for (let i = C.attesa.length - 1; i >= 0; i--) if (C.fotogrammi >= C.attesa[i][0]) { C.attesa[i][1](); C.attesa.splice(i, 1); }
      if (!C.campioni || !window.__scena) return;
      const r = window.__scena.renderer.info.render, ap = window.__apertura;
      C.campioni.push({ tri: r.triangles, chiamate: r.calls, particelle: window.__scena.effetti.quanti(),
        t: ap ? +ap.t.toFixed(3) : null, inq: ap ? ap.inq() : null });
    };
    raf(giro);
  };
  window.__fotogrammi = n => new Promise(ok => C.attesa.push([C.fotogrammi + n, ok]));
}

// ---------------------------------------------------------------- una pagina del gioco
let meteoOra = String(opz.meteo || 'sereno');   // --meteo=temporale: il cielo fisso di tutte le scene (la scena `temporale` lo mette da sola)
async function apri(formato, extra) {
  const F = FORMATI[formato];
  const ctx = await browser.newContext({ viewport: { width: F.w, height: F.h }, deviceScaleFactor: 1 });
  const page = await ctx.newPage();
  page.on('pageerror', e => console.log('  [pageerror]', e.message));
  page.on('crash', () => console.log('  [CRASH]'));
  await page.addInitScript(preparaPagina);
  // la proposta della scuola di volo (fase C) coprirebbe il tasto FLY: per le misure è già «vista»
  await page.addInitScript(() => { try { localStorage.setItem('aurora-pacifico:scuola2', JSON.stringify({ fatte: [], visto: true })); } catch { /* niente */ } });
  const url = `${base}${base.includes('?') ? '&' : '?'}${FISSI.replace('meteo=sereno', `meteo=${meteoOra}`)}&q=${F.q}&${extra}`;
  await page.goto(url);
  return { ctx, page, url };
}

const mediana = a => { const s = [...a].sort((x, y) => x - y); return s.length ? s[Math.floor(s.length / 2)] : 0; };
const tondo = (x, k = 1) => Math.round(x * k) / k;
async function memoria(page) {
  return page.evaluate(() => {
    const m = window.__memoriaMB(), r = window.__scena.renderer.info.memory;
    const r1 = x => Math.round(x * 10) / 10;
    return { textureMB: r1(m.texture), immaginiMB: r1(m.immagini), bufferMB: r1(m.buffer), totaleMB: r1(m.texture + m.immagini + m.buffer),
      geometrie: r.geometries, texture: r.textures, heapMB: performance.memory ? r1(performance.memory.usedJSHeapSize / 1048576) : null };
  });
}
// N fotogrammi misurati: il picco e la mediana
async function campiona(page, n = CAMPIONI) {
  await page.evaluate(() => { window.__conta.campioni = []; });
  await page.evaluate(n => window.__fotogrammi(n), n);
  const c = await page.evaluate(() => { const c = window.__conta.campioni; window.__conta.campioni = null; return c; });
  return {
    fotogrammi: c.length,
    triangoli: { picco: Math.max(...c.map(x => x.tri)), mediana: mediana(c.map(x => x.tri)) },
    chiamate: { picco: Math.max(...c.map(x => x.chiamate)), mediana: mediana(c.map(x => x.chiamate)) },
    particelle: { picco: Math.max(...c.map(x => x.particelle)) },
  };
}

// una posa fissa: l'aereo in (x, y, z), muso verso (verso[0], verso[1]) in pianta, giu gradi in su (+) o in giù (−)
async function metti(page, p) {
  await page.evaluate(p => {
    const s = window.__volo.partita();
    let x = p.x, z = p.z, vx = p.verso[0], vz = p.verso[1];
    if (p.flotta) {
      // le due portaerei giapponesi (flottiglia 0, al centro della formazione): l'aereo a p.da metri a ovest del punto in mezzo
      const pa = s.navi.filter(n => n.flottiglia === 0 && n.avanti === 0 && Math.abs(n.destra) === 380);
      vx = pa.reduce((a, n) => a + n.x, 0) / pa.length; vz = pa.reduce((a, n) => a + n.z, 0) / pa.length;
      x = vx - p.da; z = vz;
    }
    let fx = vx - x, fz = vz - z; const l = Math.hypot(fx, fz); fx /= l; fz /= l;
    const ca = -fz, sa = -fx, ch = Math.sqrt(Math.max(0, (1 + ca) / 2)), sh = ch > 1e-6 ? sa / (2 * ch) : 1;
    const a = p.giu * Math.PI / 360, pw = Math.cos(a), px = Math.sin(a);
    s.pos[0] = x; s.pos[1] = p.y; s.pos[2] = z; s.q = [ch * pw, ch * px, sh * pw, -sh * px]; s.qv = s.q.slice(); s.salute = 100;
    // la camera riparte già dietro l'aereo (come dopo un cambio di visuale), senza volare fin lì con la molla: in volo
    // attraverserebbe il mondo a una velocità che dipende da quanto è lento il disegno, e ogni cosa vista per strada
    // lascerebbe le sue texture nella scheda (giri diversi davano fino a 22 MB di differenza)
    window.__volo.impostaVisuale('dietro');
  }, p);
}
const POSE = {
  // --posa=x,z,y,verso_x,verso_z,giu: una posa a piacere (16/12), per cercare dove la scena pesa di più
  // (16/12) al largo nel temporale (meteo temporale), 300 m, verso ovest: nuvole nere, tende di pioggia e navi lontane; la posa è quella di --posa se c'è
  temporale: (() => { const [x, z, y, vx, vz, giu] = String(opz.posa || '-1500,-6000,300,-1000,0,-8').split(',').map(Number); return { x, z, y, verso: [vx, vz], giu }; })(),
  posa: (() => { const [x, z, y, vx, vz, giu] = String(opz.posa || '700,250,300,-1100,-100,-10').split(',').map(Number); return { x, z, y, verso: [vx, vz], giu }; })(),
  eastern: { x: 1500, z: 300, y: 120, verso: [-1100, -100], giu: -3 },
  flotta: { flotta: true, da: 1500, y: 500, verso: [0, 0], giu: -18 },
  // (16/12) a 250 e 500 m sopra Midway e le sue basi, guardando in giù verso Eastern Island (il caso che portava il telefono a 190-205 chiamate)
  alto250: { x: 700, z: 250, y: 250, verso: [-1100, -100], giu: -10 },
  alto500: { x: 700, z: 250, y: 500, verso: [-1100, -100], giu: -18 },
};

async function volo(formato, modalita, nomi) {
  const { ctx, page } = await apri(formato, `intro=0&modalita=${modalita}`);
  const out = {};
  try {
    await page.waitForFunction(() => window.__volo && window.__scena && !document.getElementById('vai').disabled, null, { timeout: 300000 });
    // sul Chrome vero (--gpu) il menu si anima e il primo clic può andare perso: si riprova finché il volo parte
    for (let k = 0; k < 6; k++) {
      await page.waitForTimeout(k ? 2000 : 8000);
      await page.click('#vai').catch(() => {});
      if (await page.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 15000 }).then(() => true, () => false)) break;
    }
    await page.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 120000 });
    // la fisica dei rottami (Jolt) arriva qualche secondo dopo il via e porta con sé i suoi buffer: si aspetta che sia
    // arrivata (o rinunciata), se no la memoria cambia da un giro all'altro
    await page.waitForFunction(() => !['fermo', 'carica'].includes(window.__volo.rottami().info().stato), null, { timeout: 120000 })
      .catch(() => passo(`${formato}: i rottami di Jolt non sono arrivati, si misura lo stesso`));
    await page.evaluate(() => window.__contaAvvia());
    for (const nome of nomi) {
      // la posa si rimette per tutta l'attesa: la camera insegue l'aereo con una molla e deve arrivare
      if (POSE[nome]) for (let k = 0; k < 4; k++) { await metti(page, POSE[nome]); await page.evaluate(n => window.__fotogrammi(n), ATTESA / 4); }
      else await page.evaluate(n => window.__fotogrammi(n), ATTESA);
      out[nome] = { ...(await campiona(page)), memoria: await memoria(page) };
      if (opz.profilo) passo(`${formato} ${nome} profilo (triangoli, chiamate per gruppo):\n` + (await profilo(page)));
      if (opz.foto) await page.screenshot({ path: join(opz.foto, `${formato}-${nome}.png`) });
      passo(`${formato} ${nome}: ${out[nome].triangoli.picco} triangoli, ${out[nome].chiamate.picco} chiamate, ${out[nome].memoria.totaleMB} MB`);
    }
  } finally { await ctx.close(); }
  return out;
}

// --profilo: per ogni gruppo della scena (e per i figli del gruppo «terra»), i triangoli e le chiamate che disegna da solo
// (si nascondono tutti gli altri e si disegna un fotogramma). Serve a trovare cosa pesa in una posa.
async function profilo(page) {
  return page.evaluate(() => {
    const { scena, camera, renderer } = window.__scena;
    const tutti = [];
    const etic = o => { let t = o.name || o.type; const m = o.isMesh && o.geometry ? o : null; if (m) { const g = m.geometry; if (!g.boundingSphere) g.computeBoundingSphere(); const c = g.boundingSphere.center.clone().applyMatrix4(m.matrixWorld); t += ` ${m.material?.color ? '#' + m.material.color.getHexString() : ''} t${Math.round((g.index ? g.index.count : (g.attributes.position?.count || 0)) / 3)}${m.isInstancedMesh ? ' x' + m.count : ''} r${Math.round(g.boundingSphere.radius)} @${Math.round(c.x)},${Math.round(c.y)},${Math.round(c.z)}`; } t += ' {' + Object.keys(o.userData || {}).slice(0, 4).join(',') + '}' + (o.material && o.material.name ? ' mat:' + o.material.name : ''); return t; };
    const raccogli = (g, pre) => { for (const o of g.children) { tutti.push([pre + etic(o), o]); } };
    raccogli(scena, '');
    const righe = [];
    const misura = (nome, oggetti) => {
      const prima = new Map();
      scena.traverse(o => prima.set(o, o.visible));
      scena.traverse(o => { if (o !== scena) o.visible = false; });
      for (const o of oggetti) { let a = o; while (a && a !== scena) { a.visible = true; a = a.parent; } o.traverse(x => { x.visible = prima.get(x); }); }
      renderer.info.reset(); renderer.render(scena, camera);
      const r = renderer.info.render;
      righe.push([r.triangles, r.calls, nome]);
      for (const [o, v] of prima) o.visible = v;
    };
    for (const [nome, o] of tutti) {
      if (!o.children.length || o.children.length > 40) { misura(nome, [o]); continue; }
      misura(nome + ' (tutto)', [o]);
      for (const f of o.children) misura(`  ${nome}/${etic(f)}`, [f]);
    }
    return righe.filter(r => r[0] > 1500 || r[1] > 3).sort((a, b) => b[0] - a[0]).slice(0, 40).map(r => `${String(r[0]).padStart(7)} tri ${String(r[1]).padStart(3)} ch  ${r[2]}`).join('\n');
  });
}

async function trailer(formato) {
  const { ctx, page } = await apri(formato, `intro=prova&dt=0.0833333&da=${TRAILER_DA}`);
  try {
    await page.waitForFunction(() => window.__apertura && window.__scena && window.__apertura.fase() === 'trailer', null, { timeout: 300000 });
    await page.evaluate(() => { window.__contaAvvia(); window.__conta.campioni = []; });
    // fino al tempo chiesto o alla fine dell'uscita (il menu compare sopra le ultime immagini: contano anche quelle)
    await page.waitForFunction(a => !['trailer', 'uscita'].includes(window.__apertura.fase()) || window.__apertura.t >= a, TRAILER_A, { timeout: 1800000, polling: 1000 });
    const mem = await memoria(page);
    const c = await page.evaluate(() => { const c = window.__conta.campioni; window.__conta.campioni = null; return c; });
    if (opz.foto) await page.screenshot({ path: join(opz.foto, `${formato}-trailer-fine.png`) });
    const per = {};
    for (const x of c) {
      const nome = NOMI_TRAILER[x.inq] || `#${x.inq}`;
      const p = per[nome] || (per[nome] = { da: x.t, a: x.t, fotogrammi: 0, triangoli: 0, chiamate: 0, particelle: 0 });
      p.a = x.t; p.fotogrammi++;
      p.triangoli = Math.max(p.triangoli, x.tri); p.chiamate = Math.max(p.chiamate, x.chiamate); p.particelle = Math.max(p.particelle, x.particelle);
    }
    const top = k => c.reduce((m, x) => (x[k] > m[k] ? x : m), c[0]);
    const pt = top('tri');
    const out = {
      tratto: [TRAILER_DA, TRAILER_A], fotogrammi: c.length,
      triangoli: { picco: pt.tri, dove: `${NOMI_TRAILER[pt.inq] || pt.inq} ${pt.t} s`, mediana: mediana(c.map(x => x.tri)) },
      chiamate: { picco: top('chiamate').chiamate, mediana: mediana(c.map(x => x.chiamate)) },
      particelle: { picco: top('particelle').particelle },
      memoria: mem, inquadrature: per,
    };
    passo(`${formato} trailer: picco ${out.triangoli.picco} triangoli (${out.triangoli.dove}), ${out.chiamate.picco} chiamate, ${out.particelle.picco} particelle`);
    return out;
  } finally { await ctx.close(); }
}

// ---------------------------------------------------------------- il giro
// la versione misurata: il commit, con «+modifiche» se il gioco ha cambiamenti non ancora salvati in un commit
let commit = null;
try {
  const git = (...a) => execFileSync('git', a, { cwd: fileURLToPath(new URL('..', import.meta.url)), stdio: ['ignore', 'pipe', 'ignore'] }).toString().trim();
  commit = git('rev-parse', '--short', 'HEAD') + (git('status', '--porcelain', '--', '.') ? '+modifiche' : '');
} catch { /* fuori da git */ }
const risultati = { quando: new Date().toISOString(), commit, url: base, parametri: FISSI, gpu: !!opz.gpu, budget: BUDGET, formati: {} };
for (const f of formati) {
  const r = risultati.formati[f] = { schermo: `${FORMATI[f].w}x${FORMATI[f].h}`, q: FORMATI[f].q, scene: {} };
  passo(`${f} (${r.schermo}, ${r.q})`);
  if (scene.includes('dogfight')) Object.assign(r.scene, await volo(f, 'dogfight', ['dogfight']));
  const libere = scene.filter(s => ['eastern', 'flotta', 'alto250', 'alto500', 'posa'].includes(s));
  if (libere.length) Object.assign(r.scene, await volo(f, 'esplora', libere));
  if (scene.includes('temporale')) { const prima = meteoOra; meteoOra = 'temporale'; Object.assign(r.scene, await volo(f, 'esplora', ['temporale'])); meteoOra = prima; }
  if (scene.includes('trailer')) r.scene.trailer = await trailer(f);
}
await browser.close();

// ---------------------------------------------------------------- budget e confronto
let vecchia = null;
if (opz.confronta) { try { vecchia = JSON.parse(readFileSync(opz.confronta, 'utf8')); } catch (e) { console.log(`base ${opz.confronta} non letta: ${e.message}`); } }
let fuori = 0;
const delta = (n, v) => (v == null ? '' : ` (${n - v >= 0 ? '+' : ''}${tondo(n - v)}${v ? `, ${n >= v ? '+' : ''}${tondo((n / v - 1) * 100)}%` : ''})`);
console.log(`\nmisure${commit ? ' di ' + commit : ''}${vecchia ? ` confrontate con ${vecchia.commit || vecchia.quando}` : ''}`);
for (const [f, r] of Object.entries(risultati.formati)) {
  const B = BUDGET[r.q];
  console.log(`\n${f} ${r.schermo} ${r.q} (budget ${B.triangoli} triangoli, ${B.chiamate} chiamate, ${B.particelle} particelle)`);
  for (const [s, m] of Object.entries(r.scene)) {
    const v = vecchia?.formati?.[f]?.scene?.[s];
    const no = [];
    if (m.triangoli.picco > B.triangoli) no.push('triangoli');
    if (m.chiamate.picco > B.chiamate) no.push('chiamate');
    if (m.particelle.picco > B.particelle) no.push('particelle');
    if (v && m.memoria.totaleMB > v.memoria.totaleMB * (1 + MEMORIA_IN_PIU)) no.push('memoria +15%');
    fuori += no.length;
    console.log(`  ${s.padEnd(9)} triangoli ${String(m.triangoli.picco).padStart(7)}${delta(m.triangoli.picco, v?.triangoli.picco)}` +
      `  chiamate ${String(m.chiamate.picco).padStart(4)}${delta(m.chiamate.picco, v?.chiamate.picco)}` +
      `  particelle ${String(m.particelle.picco).padStart(4)}  memoria ${m.memoria.totaleMB} MB${delta(m.memoria.totaleMB, v?.memoria.totaleMB)}` +
      (m.triangoli.dove ? `  picco: ${m.triangoli.dove}` : '') + (no.length ? `  FUORI: ${no.join(', ')}` : ''));
  }
}
if (opz.scrivi) { writeFileSync(opz.scrivi, JSON.stringify(risultati, null, 1) + '\n'); console.log(`\nscritto ${opz.scrivi}`); }
console.log(fuori ? `\n${fuori} voci fuori dal budget` : '\ntutto dentro il budget');
process.exit(fuori ? 2 : 0);
