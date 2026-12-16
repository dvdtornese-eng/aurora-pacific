// Aurora Pacific — audit del rendering: misura, non stima.
//
// Davide (5/12): «Non basarti su supposizioni: misura». Questo script apre il gioco in un browser vero, mette l'aereo in
// pose fisse (stessa camera, scenario, meteo e ora), ferma il mare e per ogni posa misura:
//   - il tempo della scheda grafica di un fotogramma intero (scena + post-produzione) e della sola scena
//   - quanto costa ogni passaggio della post-produzione e la mappa delle ombre
//   - quanto costa ogni gruppo della scena (mare, cielo, nuvole, isole, aerei, effetti…): lo si spegne e si rimisura
//   - chiamate di disegno e triangoli, totali e per gruppo
//   - overdraw: quante volte in media si colora lo stesso pixel, e chi lo fa
//   - letture di texture per pixel di ogni shader (contate nel sorgente compilato)
//   - memoria della scheda grafica: texture, immagini di lavoro e buffer, contati alla fonte (le chiamate WebGL)
//   - tempo del processore: quanto JavaScript gira in un fotogramma e quanto di questo è il disegno
// e fotografa ogni posa (per i confronti prima/dopo).
//
// Il tempo della scheda: K disegni uno dopo l'altro, poi la lettura di un pixel dello schermo (aspetta che la scheda
// abbia finito tutto). Le «timer query» non sono affidabili su Chrome Metal (vedi memoria aurora-leggero-0512).
// In SwiftShader (il disegno fatto dal processore, nel cloud) i tempi assoluti non valgono per un telefono: contano le
// proporzioni. Sul Mac (Chrome, scheda vera) i tempi sono veri.
//
// Uso:
//   node strumenti/audit-grafica.mjs <url-del-gioco> <cartella-uscita> [--q=media] [--gpu] [--pose=a,b] [--w=844 --h=390 --dpr=2]
//   --gpu: Chrome installato con la scheda grafica vera (sul Mac), altrimenti Chromium con SwiftShader
//   PLAYWRIGHT=/percorso/di/playwright se non si trova da solo
import { createRequire } from 'node:module';
import { mkdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

const args = process.argv.slice(2);
const opz = Object.fromEntries(args.filter(a => a.startsWith('--')).map(a => { const [k, v] = a.slice(2).split('='); return [k, v ?? true]; }));
const [base, uscita] = args.filter(a => !a.startsWith('--'));
if (!base || !uscita) { console.error('uso: node audit-grafica.mjs <url> <cartella> [--q=media] [--gpu]'); process.exit(1); }
mkdirSync(uscita, { recursive: true });
const Q = opz.q || 'media', W = +(opz.w || 844), H = +(opz.h || 390), DPR = +(opz.dpr || 2);
const K = +(opz.k || (opz.gpu ? 20 : 2));   // disegni per misura (SwiftShader è lento: pochi)

function trovaPlaywright() {
  const prove = [process.env.PLAYWRIGHT, 'playwright', 'playwright-core', '/opt/node-tools/node_modules/playwright/index.js'].filter(Boolean);
  const req = createRequire(import.meta.url);
  for (const p of prove) { try { return req(p); } catch { /* prossimo */ } }
  throw new Error('playwright non trovato: PLAYWRIGHT=/percorso/node_modules/playwright');
}
const { chromium } = trovaPlaywright();
const browser = opz.gpu
  ? await chromium.launch({ channel: 'chrome', headless: false, args: ['--ignore-gpu-blocklist', '--disable-background-timer-throttling', '--disable-renderer-backgrounding'] })
  : await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await browser.newPage({ viewport: { width: W, height: H }, deviceScaleFactor: DPR });
page.on('pageerror', e => console.log('pageerror', e.message));
const T0 = Date.now(); page.on('crash', () => console.log('CRASH a', ((Date.now() - T0) / 1000).toFixed(1), 's'));
const passo = m => console.log(((Date.now() - T0) / 1000).toFixed(1) + 's', m);

// ---------------------------------------------------------------- contatori WebGL (prima che parta il gioco)
// Ogni texture, immagine di lavoro (renderbuffer) e buffer si conta quando la scheda la crea, con i suoi byte veri
// la proposta della scuola di volo coprirebbe FLY: per le misure è già «vista»
await page.addInitScript(() => { try { localStorage.setItem('aurora-pacifico:scuola2', JSON.stringify({ fatte: [], visto: true })); } catch { /* niente */ } });
if (opz['senza-audio']) await page.addInitScript(() => { window.AudioContext = window.webkitAudioContext = undefined; });
await page.addInitScript(() => {
  const P = WebGL2RenderingContext.prototype;
  const BPP = {
    0x8058: 4, 0x8C43: 4, 0x1908: 4, 0x8051: 4, 0x1907: 4, 0x822B: 2, 0x8227: 2, 0x8229: 1, 0x1903: 1, 0x1909: 1, 0x190A: 2,
    0x881A: 8, 0x881B: 8, 0x822F: 4, 0x822D: 2, 0x8814: 16, 0x8815: 16, 0x8230: 8, 0x822E: 4, 0x88F0: 4, 0x81A6: 4,
    0x81A5: 2, 0x8CAC: 4, 0x8C3D: 4, 0x8C3A: 4, 0x8D48: 1, 0x81A7: 4, 0x8CAD: 8, 0x8D62: 2, 0x8056: 2, 0x8057: 4, 0x8059: 4,
  };
  const bpp = (f, tipo) => {
    let b = BPP[f] ?? 4;
    if ((f === 0x1908 || f === 0x1907) && (tipo === 0x140B || tipo === 0x8D61)) b = 8;   // RGBA mezzo float
    if ((f === 0x1908 || f === 0x1907) && tipo === 0x1406) b = 16;
    return b;
  };
  const M = window.__memGL = { tex: new Map(), rb: new Map(), buf: new Map() };
  let unita = 0; const legati = {}; const lb = {}; let rbLegato = null;
  const chiave = t => (t >= 0x8515 && t <= 0x851A) ? 0x8513 : t;   // facce del cubo -> il cubo
  const tex = target => (legati[unita] || {})[chiave(target)];
  const conta = (t, livello, byte, info) => {
    if (!t) return; const e = M.tex.get(t) || { liv: {}, info: '' };
    e.liv[livello] = (e.liv[livello] || 0) + byte; if (info) e.info = info; M.tex.set(t, e);
  };
  const avvolgi = (n, f) => { const o = P[n]; P[n] = function (...a) { f.call(this, a); return o.apply(this, a); }; };
  avvolgi('activeTexture', a => { unita = a[0]; });
  avvolgi('bindTexture', a => { (legati[unita] = legati[unita] || {})[a[0]] = a[1]; });
  avvolgi('texStorage2D', a => {
    const [target, livelli, f, w, h] = a; const t = tex(target); const facce = target === 0x8513 ? 6 : 1;
    if (t) { const e = { liv: {}, info: `${w}x${h} f${f.toString(16)} mip${livelli}${facce > 1 ? ' cubo' : ''}` };
      for (let l = 0; l < livelli; l++) e.liv[l] = Math.max(1, w >> l) * Math.max(1, h >> l) * bpp(f) * facce; M.tex.set(t, e); }
  });
  avvolgi('texStorage3D', a => {
    const [target, livelli, f, w, h, d] = a; const t = tex(target);
    if (t) { const e = { liv: {}, info: `${w}x${h}x${d} f${f.toString(16)} mip${livelli}` };
      for (let l = 0; l < livelli; l++) e.liv[l] = Math.max(1, w >> l) * Math.max(1, h >> l) * (target === 0x8C1A ? d : Math.max(1, d >> l)) * bpp(f); M.tex.set(t, e); }
  });
  avvolgi('texImage2D', a => {
    const target = a[0], livello = a[1], f = a[2]; let w, h, tipo;
    if (a.length >= 8) { w = a[3]; h = a[4]; tipo = a[7]; } else { const s = a[5]; w = s.width || s.videoWidth || 0; h = s.height || s.videoHeight || 0; tipo = a[4]; }
    conta(tex(target), livello + (target !== chiave(target) ? '_' + target : ''), w * h * bpp(f, tipo), livello === 0 ? `${w}x${h} f${f.toString(16)} (texImage)` : '');
  });
  avvolgi('texImage3D', a => { const [target, livello, f, w, h, d] = a; conta(tex(target), livello, w * h * d * bpp(f, a[8]), `${w}x${h}x${d} f${f.toString(16)}`); });
  avvolgi('generateMipmap', a => { const t = tex(a[0]); const e = t && M.tex.get(t); if (e && Object.keys(e.liv).length === 1) { e.liv.mip = Object.values(e.liv)[0] / 3; e.info += ' +mip'; } });
  avvolgi('deleteTexture', a => { M.tex.delete(a[0]); });
  avvolgi('bindRenderbuffer', a => { rbLegato = a[1]; });
  avvolgi('renderbufferStorage', a => { if (rbLegato) M.rb.set(rbLegato, { byte: a[2] * a[3] * bpp(a[1]), info: `${a[2]}x${a[3]} f${a[1].toString(16)}` }); });
  avvolgi('renderbufferStorageMultisample', a => { if (rbLegato) M.rb.set(rbLegato, { byte: a[3] * a[4] * bpp(a[2]) * Math.max(1, a[1]), info: `${a[3]}x${a[4]} f${a[2].toString(16)} x${a[1]}` }); });
  avvolgi('deleteRenderbuffer', a => { M.rb.delete(a[0]); });
  avvolgi('bindBuffer', a => { lb[a[0]] = a[1]; });
  avvolgi('bufferData', a => { const b = lb[a[0]]; if (b) M.buf.set(b, typeof a[1] === 'number' ? a[1] : (a[1] ? a[1].byteLength : 0)); });
  avvolgi('deleteBuffer', a => { M.buf.delete(a[0]); });
  // i sorgenti degli shader, per contare le letture di texture (getShaderSource dopo il link può far cadere la pagina)
  const sorgenti = new WeakMap(); window.__shaderDi = new WeakMap();
  avvolgi('shaderSource', a => { sorgenti.set(a[0], a[1]); });
  avvolgi('attachShader', a => { const l = window.__shaderDi.get(a[0]) || []; l.push(sorgenti.get(a[1]) || ''); window.__shaderDi.set(a[0], l); });

  // tempo del processore: quanto dura ogni giro del ciclo del gioco e quanto di esso è il disegno (renderer.render)
  const raf = window.requestAnimationFrame.bind(window);
  window.__cpu = { giri: [], attivo: false };
  window.requestAnimationFrame = cb => raf(t => {
    if (!window.__cpu.attivo) return cb(t);
    window.__cpu.disegno = 0; const t0 = performance.now(); cb(t);
    window.__cpu.giri.push([performance.now() - t0, window.__cpu.disegno]);
  });
});

const url = `${base}${base.includes('?') ? '&' : '/?'}debug&modalita=dogfight&q=${Q}&meteo=sereno&ora=11&scenario=1&dpr=${DPR}&intro=0`;
console.log('apro', url, opz.gpu ? '(Chrome, scheda vera)' : '(SwiftShader)');
await page.goto(url);
await page.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 240000 });
await page.click('#vai');
await page.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 90000 });
await page.waitForTimeout(opz.gpu ? 6000 : 10000);
await page.evaluate(() => {
  window.__volo.risparmia(0);
  for (const id of ['hud', 'strumenti', 'debug', 'radio', 'messaggio', 'avviso', 'stick', 'pulsanti']) { const e = document.getElementById(id); if (e) e.style.visibility = 'hidden'; }
  // il renderer.render si cronometra (lato processore) per il conto del ciclo
  const r = window.__scena.renderer, orig = r.render.bind(r);
  r.render = (s, c) => { const t0 = performance.now(); orig(s, c); window.__cpu.disegno += performance.now() - t0; };
  r.__renderOriginale = orig;
});

// ---------------------------------------------------------------- tempo del processore (gioco in moto, 4 s)
await page.evaluate(() => { window.__cpu.giri = []; window.__cpu.attivo = true; });
await page.waitForTimeout(4000);
const cpu = await page.evaluate(() => {
  window.__cpu.attivo = false; const g = window.__cpu.giri.slice(5);
  const med = a => { const s = [...a].sort((x, y) => x - y); return s[Math.floor(s.length / 2)] || 0; };
  return { giri: g.length, totaleMs: med(g.map(x => x[0])), disegnoMs: med(g.map(x => x[1])), restoMs: med(g.map(x => x[0] - x[1])),
    heapMB: performance.memory ? performance.memory.usedJSHeapSize / 1048576 : null, info: window.__volo.info && window.__volo.info() };
});

// ---------------------------------------------------------------- pose
const POSE = {
  // mare aperto verso l'orizzonte: quasi solo mare e cielo
  mare600: { x: -2500, z: 0, y: 600, verso: [-8000, 6500], giu: -3 },
  // sopra la base di Eastern Island: la vista con più oggetti
  base700: { x: -3300, z: 600, y: 700, verso: [-1500, -200], giu: -12 },
  // radente sul mare verso il sole: dove il riflesso è più sensibile
  radente60: { x: -2000, z: -700, y: 60, verso: [3300, -8200], giu: 0 },
  // isole lontane all'orizzonte (vulcano, atolli) a quota media
  isole1500: { x: 2000, z: 3000, y: 1500, verso: [9000, 12000], giu: -6 },
};
const scelte = opz.pose ? String(opz.pose).split(',') : Object.keys(POSE);

async function metti(p) {
  for (let k = 0; k < 10; k++) {
    await page.evaluate(({ p }) => {
      const s = window.__volo.partita();
      let fx = p.verso[0] - p.x, fz = p.verso[1] - p.z; const l = Math.hypot(fx, fz); fx /= l; fz /= l;
      const ca = -fz, sa = -fx, ch = Math.sqrt(Math.max(0, (1 + ca) / 2)), sh = ch > 1e-6 ? sa / (2 * ch) : 1;
      const a = p.giu * Math.PI / 360, pw = Math.cos(a), px = Math.sin(a);
      s.pos[0] = p.x; s.pos[1] = p.y; s.pos[2] = p.z; s.q = [ch * pw, ch * px, sh * pw, -sh * px]; s.qv = s.q.slice(); s.salute = 100;
    }, { p });
    await page.waitForTimeout(opz.gpu ? 60 : 120);
  }
}

const risultati = { quando: new Date().toISOString(), url, q: Q, tela: null, gpu: !!opz.gpu, K, cpu, pose: {} };

for (const nome of scelte) {
  const p = POSE[nome]; if (!p) continue;
  console.log('posa', nome);
  await metti(p);
  await page.waitForTimeout(opz.gpu ? 1500 : 4000);
  await metti(p);
  const r = await page.evaluate(({ K, nome, salta }) => {
    const { scena, camera, renderer, schermo } = window.__scena;
    const disegna = renderer.__renderOriginale;
    const gl = renderer.getContext();
    const px = new Uint8Array(4);
    const st = renderer.state;
    // il mare fermo (stesse onde a ogni misura e in ogni foto)
    let mare = null; scena.traverse(o => { if (o.material && o.material.uniforms && o.material.uniforms.fondale && o.material.uniforms.scorri) mare = o; });
    if (mare && !mare.__fermo) {
      mare.onBeforeRender(); const u = mare.material.uniforms; const v = { o: u.ora.value, a: u.scorri.value.clone(), b: u.scorri2.value.clone() };
      mare.onBeforeRender = () => { u.ora.value = v.o; u.scorri.value.copy(v.a); u.scorri2.value.copy(v.b); }; mare.__fermo = true;
    }
    const sincro = () => { const prima = renderer.getRenderTarget(); st.bindFramebuffer(gl.FRAMEBUFFER, null); gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, px); renderer.setRenderTarget(prima); };
    const sch = schermo && schermo();
    const fotogramma = () => { if (sch && sch.acceso()) sch.disegna(1 / 60); else { renderer.setRenderTarget(null); disegna(scena, camera); } };
    const soloScena = () => { renderer.setRenderTarget(null); disegna(scena, camera); };
    // tempo: un giro di riscaldamento, poi K disegni e la sincronizzazione. Il minimo di tre prove (il rumore va solo in su)
    function tempo(f, prove = 3) {
      f(); sincro(); let m = Infinity;
      for (let j = 0; j < prove; j++) { const t0 = performance.now(); for (let i = 0; i < K; i++) f(); sincro(); m = Math.min(m, (performance.now() - t0) / K); }
      return m;
    }
    function conta(f) { renderer.info.reset(); f(); return { calls: renderer.info.render.calls, tri: renderer.info.render.triangles, punti: renderer.info.render.points, linee: renderer.info.render.lines }; }
    const ombre = renderer.shadowMap.enabled;
    const ombraSi = () => { renderer.shadowMap.autoUpdate = true; renderer.shadowMap.needsUpdate = true; };
    const ombraNo = () => { renderer.shadowMap.autoUpdate = false; renderer.shadowMap.needsUpdate = false; };
    ombraSi();
    const out = { tela: [renderer.domElement.width, renderer.domElement.height], post: !!(sch && sch.acceso()), bordi: sch && sch.bordi };
    out.fotogrammaMs = tempo(fotogramma);
    out.scenaMs = tempo(soloScena);
    out.contaFotogramma = conta(fotogramma);
    out.contaScena = conta(soloScena);
    if (ombre) { ombraNo(); out.scenaSenzaOmbraMs = tempo(soloScena); out.contaScenaSenzaOmbra = conta(soloScena); ombraSi(); }

    // ogni passaggio della post-produzione, cronometrato da solo (renderer.render avvolto con la sincronizzazione)
    if (out.post && !salta.includes('passi')) {
      const passi = []; const orig = renderer.render;
      renderer.render = (s, c) => {
        const rt = renderer.getRenderTarget();
        const m = s === scena ? null : (s.children.find(o => o.material) || {}).material;
        const nomeP = s === scena ? 'SCENA (con ombre)' : (m && (m.name || m.type || m.constructor.name)) || '?';
        sincro(); const t0 = performance.now(); disegna(s, c); sincro();
        passi.push({ nome: nomeP, ms: performance.now() - t0, a: rt ? `${rt.width}x${rt.height}` : 'schermo' });
      };
      const giri = [];
      for (let j = 0; j < 4; j++) { passi.length = 0; fotogramma(); giri.push(passi.map(x => ({ ...x }))); }
      renderer.render = orig;
      // il minimo per passaggio sugli ultimi tre giri
      out.passi = giri[1].map((x, i) => ({ ...x, ms: Math.min(...giri.slice(1).map(g => (g[i] || x).ms)) }));
    }

    // ogni gruppo della scena: spento lui, quanto si risparmia (tempo, chiamate, triangoli), ombre comprese
    const nomeDi = o => {
      let n = o.name || ''; const tipi = new Set(); let mesh = 0, uni = '', dt = '';
      o.traverse(c => { if (c.isMesh || c.isPoints || c.isLine) { mesh++; const m = Array.isArray(c.material) ? c.material[0] : c.material; if (m) { tipi.add((m.name || m.type || '').replace('Material', ''));
        if (!uni && m.uniforms) uni = Object.keys(m.uniforms).slice(0, 5).join('/');
        if (!dt) dt = `${m.depthTest ? 'T' : '-'}${m.depthWrite ? 'W' : '-'}${m.transparent ? 'tr' : ''} ro${c.renderOrder}`; } } });
      if (!n && o.isMesh && o.material && o.material.uniforms) n = o.material.uniforms.fondale ? 'MARE' : 'shader';
      return `${n || o.type}#${scena.children.indexOf(o)} [${mesh} mesh: ${[...tipi].slice(0, 4).join(',')}${uni ? ' {' + uni + '}' : ''} ${dt}]`;
    };
    const baseS = { ms: out.scenaMs, ...out.contaScena };
    out.gruppi = [];
    for (const c of salta.includes('gruppi') ? [] : scena.children) {
      if (!c.visible) continue;
      let n = 0; c.traverse(o => { if (o.isMesh || o.isPoints || o.isLine || o.isSprite) n++; }); if (!n) continue;
      c.visible = false;
      const ms = tempo(soloScena, 2), k = conta(soloScena);
      c.visible = true;
      out.gruppi.push({ nome: nomeDi(c), risparmioMs: baseS.ms - ms, calls: baseS.calls - k.calls, tri: baseS.tri - k.tri });
    }
    out.gruppi.sort((a, b) => b.risparmioMs - a.risparmioMs);

    // foto della posa (fotogramma vero, con la post-produzione), nello stesso giro del disegno
    fotogramma();
    out.foto = salta.includes('foto') ? null : renderer.domElement.toDataURL('image/png');
    return out;
  }, { K, nome, salta: String(opz.salta || '') });

  // overdraw: ogni materiale scrive +1 dove passa (stessi test di profondità, stesse facce, stessi scarti)
  const od = !opz.overdraw ? { strati: null, istogramma: null, gruppi: null } : await page.evaluate(() => {
    const { scena, camera, renderer } = window.__scena; const disegna = renderer.__renderOriginale;
    const gl = renderer.getContext();
    const w = renderer.domElement.width, h = renderer.domElement.height;
    const RT = renderer.getRenderTarget() && renderer.getRenderTarget().constructor;
    // il costruttore del render target si prende da quello della mappa delle ombre (three non è sulla finestra)
    let luceOmbra = null; scena.traverse(o => { if (o.isLight && o.castShadow && o.shadow.map) luceOmbra = o; });
    const Ctor = luceOmbra ? luceOmbra.shadow.map.constructor : RT;
    if (!Ctor) return { errore: 'nessun costruttore di render target' };
    const rt = new Ctor(w, h, { depthBuffer: true });
    const mats = new Map();
    scena.traverse(o => { if (!o.material) return; for (const m of (Array.isArray(o.material) ? o.material : [o.material])) mats.set(m, null); });
    for (const m of mats.keys()) {
      mats.set(m, { obc: m.onBeforeCompile, key: m.customProgramCacheKey, bl: m.blending, bs: m.blendSrc, bd: m.blendDst, be: m.blendEquation, bsa: m.blendSrcAlpha, bda: m.blendDstAlpha, bea: m.blendEquationAlpha, tm: m.toneMapped });
      const prima = m.onBeforeCompile;
      m.onBeforeCompile = (sh, r) => { if (prima) prima.call(m, sh, r); sh.fragmentShader = sh.fragmentShader.replace(/\}\s*$/, '\n gl_FragColor = vec4(1.0 / 255.0); }\n'); };
      m.customProgramCacheKey = () => 'overdraw' + m.uuid;
      // CustomBlending = 5, OneFactor = 201, AddEquation = 100 (costanti di three r187): ogni frammento somma 1/255
      m.blending = 5; m.blendSrc = 201; m.blendDst = 201; m.blendEquation = 100; m.blendSrcAlpha = 201; m.blendDstAlpha = 201; m.blendEquationAlpha = 100;
      m.needsUpdate = true;
    }
    const sfondo = scena.background, nebbia = scena.fog; scena.background = null;
    let Colore = null; scena.traverse(o => { if (!Colore && o.material && o.material.color && o.material.color.isColor) Colore = o.material.color.constructor; });
    const cc = renderer.getClearAlpha(); const col = renderer.getClearColor(new Colore()); renderer.setClearColor(0x000000, 0);
    const au = renderer.shadowMap.autoUpdate; renderer.shadowMap.autoUpdate = false;
    const leggi = () => {
      renderer.setRenderTarget(rt); renderer.clear(); disegna(scena, camera);
      const b = new Uint8Array(w * h * 4); renderer.readRenderTargetPixels(rt, 0, 0, w, h, b);
      let somma = 0; const ist = new Array(10).fill(0);
      for (let i = 0; i < b.length; i += 4) { const v = b[i]; somma += v; ist[Math.min(9, v)]++; }
      return { media: somma / (w * h), ist: ist.map(x => +(100 * x / (w * h)).toFixed(2)) };
    };
    const tot = leggi();
    const gruppi = [];
    for (const c of scena.children) {
      if (!c.visible) continue; let n = 0; c.traverse(o => { if (o.material) n++; }); if (!n) continue;
      c.visible = false; const x = leggi(); c.visible = true;
      gruppi.push({ i: scena.children.indexOf(c), nome: c.name || c.type, strati: +(tot.media - x.media).toFixed(3) });
    }
    gruppi.sort((a, b) => b.strati - a.strati);
    // si rimette tutto com'era
    for (const [m, s] of mats) { m.onBeforeCompile = s.obc; m.customProgramCacheKey = s.key; m.blending = s.bl; m.blendSrc = s.bs; m.blendDst = s.bd; m.blendEquation = s.be; m.blendSrcAlpha = s.bsa; m.blendDstAlpha = s.bda; m.blendEquationAlpha = s.bea; m.needsUpdate = true; }
    scena.background = sfondo; scena.fog = nebbia; renderer.setClearColor(col, cc); renderer.shadowMap.autoUpdate = au; renderer.setRenderTarget(null); rt.dispose();
    return { strati: +tot.media.toFixed(3), istogramma: tot.ist, gruppi: gruppi.slice(0, 12) };
  });

  passo('posa misurata');
  const foto = r.foto; delete r.foto;
  if (foto) writeFileSync(join(uscita, `${nome}.png`), Buffer.from(foto.split(',')[1], 'base64'));
  risultati.tela = r.tela;
  risultati.pose[nome] = { ...r, overdraw: od };
  writeFileSync(join(uscita, `posa-${nome}.json`), JSON.stringify(risultati.pose[nome], null, 1));   // subito: se poi la pagina cade, la posa resta
}

// ---------------------------------------------------------------- shader: letture di texture per pixel, programmi
const shader = await page.evaluate(() => {
  const { renderer } = window.__scena; const gl = renderer.getContext();
  const out = [];
  for (const p of renderer.info.programs) {
    const [vs = '', fs = ''] = window.__shaderDi.get(p.program) || [];
    // dopo i #define di three, texture2D diventa texture: si contano tutte e due (le righe di #define escluse)
    const corpo = s => s.split('\n').filter(l => !/^\s*#/.test(l)).join('\n');
    const letture = s => (corpo(s).match(/\btexture(2D|Cube|Lod|2DLodEXT|Grad|Offset|Proj)?\s*\(/g) || []).length;
    out.push({ nome: p.name || String(p.cacheKey).slice(0, 60), fs: letture(fs), vs: letture(vs), righeFs: corpo(fs).split('\n').length, usi: p.usedTimes });
  }
  out.sort((a, b) => b.fs - a.fs);
  return out;
});
risultati.shader = shader;

// ---------------------------------------------------------------- memoria della scheda grafica
const memoria = await page.evaluate(() => {
  const M = window.__memGL; const { scena, renderer } = window.__scena;
  // il nome delle texture di three (immagine sorgente, uniforme) sul loro oggetto WebGL
  const nomi = new Map();
  const segna = (t, dove) => { if (!t || !t.isTexture) return; const w = renderer.properties.get(t).__webglTexture; if (w && !nomi.has(w)) nomi.set(w, `${dove}${t.name ? ' «' + t.name + '»' : ''}${t.image && t.image.src ? ' ' + String(t.image.src).split('/').pop().slice(0, 40) : ''}`); };
  scena.traverse(o => {
    for (const m of (Array.isArray(o.material) ? o.material : o.material ? [o.material] : [])) {
      for (const k of Object.keys(m)) if (m[k] && m[k].isTexture) segna(m[k], `${o.name || o.type}.${k}`);
      if (m.uniforms) for (const [k, u] of Object.entries(m.uniforms)) if (u && u.value && u.value.isTexture) segna(u.value, `${o.name || o.type}.${k}`);
    }
    if (o.isLight && o.shadow && o.shadow.map) segna(o.shadow.map.texture, 'ombra ' + o.type);
  });
  if (scena.background && scena.background.isTexture) segna(scena.background, 'sfondo');
  if (scena.environment) segna(scena.environment, 'ambiente');
  const tex = [...M.tex.entries()].map(([t, e]) => ({ byte: Object.values(e.liv).reduce((a, b) => a + b, 0), info: e.info, nome: nomi.get(t) || '(immagine di lavoro / altro)' }));
  tex.sort((a, b) => b.byte - a.byte);
  const somma = a => a.reduce((s, x) => s + x, 0) / 1048576;
  return {
    textureMB: +somma(tex.map(x => x.byte)).toFixed(1), nTexture: tex.length,
    renderbufferMB: +somma([...M.rb.values()].map(x => x.byte)).toFixed(1), renderbuffer: [...M.rb.values()].map(x => x.info),
    bufferMB: +somma([...M.buf.values()]).toFixed(1), nBuffer: M.buf.size,
    topTexture: tex.slice(0, 30).map(x => ({ MB: +(x.byte / 1048576).toFixed(2), info: x.info, nome: x.nome })),
    infoThree: renderer.info.memory,
    maxAniso: renderer.capabilities.getMaxAnisotropy(), maxSamples: renderer.capabilities.maxSamples,
    scheda: (() => { const gl = renderer.getContext(); const e = gl.getExtension('WEBGL_debug_renderer_info'); return e ? gl.getParameter(e.UNMASKED_RENDERER_WEBGL) : '?'; })(),
  };
});
risultati.memoria = memoria;
const etichetta = scelte.join('+');
writeFileSync(join(uscita, `audit-${etichetta}.json`), JSON.stringify(risultati, null, 1));

// ---------------------------------------------------------------- riassunto leggibile
const L = [];
L.push(`AUDIT ${risultati.quando} q=${Q} tela ${risultati.tela && risultati.tela.join('x')} ${opz.gpu ? 'Chrome GPU' : 'SwiftShader'} — scheda: ${memoria.scheda}`);
L.push(`CPU (gioco in moto): ciclo ${cpu.totaleMs.toFixed(2)} ms, di cui disegno (lato processore) ${cpu.disegnoMs.toFixed(2)} ms, resto (simulazione, aggiornamenti) ${cpu.restoMs.toFixed(2)} ms; heap JS ${cpu.heapMB && cpu.heapMB.toFixed(0)} MB`);
L.push(`MEMORIA GPU: texture ${memoria.textureMB} MB (${memoria.nTexture}), renderbuffer ${memoria.renderbufferMB} MB, buffer ${memoria.bufferMB} MB (${memoria.nBuffer})`);
for (const t of memoria.topTexture.slice(0, 15)) L.push(`   ${String(t.MB).padStart(7)} MB  ${t.info.padEnd(34)} ${t.nome}`);
for (const [nome, r] of Object.entries(risultati.pose)) {
  L.push(`\n== ${nome}: fotogramma ${r.fotogrammaMs.toFixed(2)} ms (${r.contaFotogramma.calls} chiamate, ${r.contaFotogramma.tri} tri) | sola scena ${r.scenaMs.toFixed(2)} ms (${r.contaScena.calls} ch, ${r.contaScena.tri} tri)` +
    (r.scenaSenzaOmbraMs != null ? ` | scena senza rifare l'ombra ${r.scenaSenzaOmbraMs.toFixed(2)} ms → ombra ${(r.scenaMs - r.scenaSenzaOmbraMs).toFixed(2)} ms, ${r.contaScena.calls - r.contaScenaSenzaOmbra.calls} ch, ${r.contaScena.tri - r.contaScenaSenzaOmbra.tri} tri` : ''));
  if (r.post) L.push(`   post-produzione ≈ ${(r.fotogrammaMs - r.scenaMs).toFixed(2)} ms (${(100 * (r.fotogrammaMs - r.scenaMs) / r.fotogrammaMs).toFixed(0)}% del fotogramma)`);
  if (r.passi) for (const p of r.passi) L.push(`     ${p.ms.toFixed(2).padStart(7)} ms  ${p.nome.padEnd(28)} → ${p.a}`);
  L.push(`   overdraw medio ${r.overdraw.strati} strati per pixel; % pixel con 0..9+ strati: ${r.overdraw.istogramma && r.overdraw.istogramma.join(' ')}`);
  if (r.overdraw.gruppi) L.push('   chi aggiunge strati: ' + r.overdraw.gruppi.slice(0, 6).map(g => `#${g.i} ${g.nome} ${g.strati}`).join(', '));
  for (const g of r.gruppi.slice(0, 14)) L.push(`     ${g.risparmioMs.toFixed(2).padStart(7)} ms ${String(g.calls).padStart(4)} ch ${String(g.tri).padStart(8)} tri  ${g.nome}`);
}
L.push('\nSHADER con più letture di texture (fragment):');
for (const s of shader.slice(0, 14)) L.push(`   ${String(s.fs).padStart(3)} letture fs, ${String(s.vs).padStart(2)} vs, ${String(s.righeFs).padStart(5)} righe  ${s.nome}`);
writeFileSync(join(uscita, `audit-${etichetta}.txt`), L.join('\n') + '\n');
console.log(L.join('\n'));
await browser.close();
