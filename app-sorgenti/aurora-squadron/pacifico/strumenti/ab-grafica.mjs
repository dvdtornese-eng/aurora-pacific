// Aurora Pacific — confronto A/B nella stessa pagina: stessa scena, stesso fotogramma, una cosa sola cambiata.
//
// Per ogni posa: si ferma il mare, si disegna con la variante A e con la B (alternate, più giri), si misura il tempo
// della scheda (K disegni + lettura di un pixel) e si salvano le due foto (le differenze si contano a parte). Così il
// «prima/dopo» non dipende da nuvole o nemici che si sono mossi tra due caricamenti.
//
// Uso: node strumenti/ab-grafica.mjs <url> <cartella> --prova=ordine [--q=media] [--gpu] [--pose=..] [--w --h --dpr --k]
// Le prove (cosa vuol dire A e B) sono in PROVE qui sotto: funzioni che girano nella pagina.
// In qualità alta la grana di pellicola cambia a ogni fotogramma: lì per le foto contano solo le differenze sopra 8 livelli.
import { createRequire } from 'node:module';
import { mkdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

const args = process.argv.slice(2);
const opz = Object.fromEntries(args.filter(a => a.startsWith('--')).map(a => { const [k, v] = a.slice(2).split('='); return [k, v ?? true]; }));
const [base, uscita] = args.filter(a => !a.startsWith('--'));
mkdirSync(uscita, { recursive: true });
const Q = opz.q || 'media', W = +(opz.w || 844), H = +(opz.h || 390), DPR = +(opz.dpr || 1), K = +(opz.k || (opz.gpu ? 30 : 2));
const PROVA = opz.prova || 'ordine';

// ogni prova: imposta(variante) nella pagina; 'A' = com'era, 'B' = la novità
const PROVE = {
  // mare e cielo: A disegnati per primi su tutto lo schermo (com'era), B dopo le cose solide con profondità e stencil
  ordine: `(v) => {
    const { scena } = window.__scena; let mare = null, cielo = null;
    scena.traverse(o => { if (o.material && o.material.uniforms) { if (o.material.uniforms.fondale && o.material.uniforms.scorri) mare = o; else if (o.material.uniforms.zenit && o.geometry && o.geometry.type === 'SphereGeometry') cielo = o; } });
    if (!window.__ordineB) window.__ordineB = { mare: { ...['depthTest','depthFunc','polygonOffset','stencilWrite'].reduce((a, k) => (a[k] = mare.material[k], a), {}), ro: mare.renderOrder }, cielo: { stencilWrite: cielo.material.stencilWrite, ro: cielo.renderOrder } };
    const B = window.__ordineB;
    if (v === 'A') { mare.material.depthTest = false; mare.material.polygonOffset = false; mare.material.stencilWrite = false; mare.renderOrder = -0.5; cielo.material.stencilWrite = false; cielo.renderOrder = -1; }
    else { Object.assign(mare.material, { depthTest: B.mare.depthTest, depthFunc: B.mare.depthFunc, polygonOffset: B.mare.polygonOffset, stencilWrite: B.mare.stencilWrite }); mare.renderOrder = B.mare.ro; cielo.material.stencilWrite = B.cielo.stencilWrite; cielo.renderOrder = B.cielo.ro; }
    mare.material.needsUpdate = true; cielo.material.needsUpdate = true;
  }`,
};

function trovaPlaywright() {
  const req = createRequire(import.meta.url);
  for (const p of [process.env.PLAYWRIGHT, 'playwright', 'playwright-core', '/opt/node-tools/node_modules/playwright/index.js'].filter(Boolean)) { try { return req(p); } catch { /* prossimo */ } }
  throw new Error('playwright non trovato');
}
const { chromium } = trovaPlaywright();
const browser = opz.gpu
  ? await chromium.launch({ channel: 'chrome', headless: false, args: ['--ignore-gpu-blocklist'] })
  : await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await browser.newPage({ viewport: { width: W, height: H }, deviceScaleFactor: DPR });
page.on('pageerror', e => console.log('pageerror', e.message));
if (!opz.gpu) await page.addInitScript(() => { window.AudioContext = window.webkitAudioContext = undefined; });
await page.goto(`${base}/?debug&modalita=dogfight&q=${Q}&meteo=sereno&ora=11&scenario=1&dpr=${DPR}`);
await page.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 240000 });
await page.click('#vai');
await page.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 90000 });
await page.waitForTimeout(opz.gpu ? 5000 : 9000);
await page.evaluate(() => { window.__volo.risparmia(0); for (const id of ['hud', 'strumenti', 'debug', 'radio', 'messaggio', 'avviso', 'stick', 'pulsanti']) { const e = document.getElementById(id); if (e) e.style.visibility = 'hidden'; } });

const POSE = {
  mare600: { x: -2500, z: 0, y: 600, verso: [-8000, 6500], giu: -3 },
  base700: { x: -3300, z: 600, y: 700, verso: [-1500, -200], giu: -12 },
  radente60: { x: -2000, z: -700, y: 60, verso: [3300, -8200], giu: 0 },
  isole1500: { x: 2000, z: 3000, y: 1500, verso: [9000, 12000], giu: -6 },
  riva120: { x: -2600, z: 300, y: 120, verso: [-1200, 0], giu: -4 },
  // dalla cabina il piano vicino è 0.08 m: la profondità è la meno precisa, è lì che una riva può sfarfallare
  cabina60: { x: -2000, z: -700, y: 60, verso: [3300, -8200], giu: 0, vista: 'cabina' },
  cabinaRiva: { x: -2600, z: 300, y: 120, verso: [-1200, 0], giu: -4, vista: 'cabina' },
  cabinaIsole: { x: 2000, z: 3000, y: 300, verso: [9000, 12000], giu: -2, vista: 'cabina' },
};
async function metti(p) {
  for (let k = 0; k < 10; k++) {
    await page.evaluate(({ p }) => {
      const s = window.__volo.partita();
      let fx = p.verso[0] - p.x, fz = p.verso[1] - p.z; const l = Math.hypot(fx, fz); fx /= l; fz /= l;
      const ca = -fz, sa = -fx, ch = Math.sqrt(Math.max(0, (1 + ca) / 2)), sh = ch > 1e-6 ? sa / (2 * ch) : 1;
      const a = p.giu * Math.PI / 360, pw = Math.cos(a), px = Math.sin(a);
      s.pos[0] = p.x; s.pos[1] = p.y; s.pos[2] = p.z; s.q = [ch * pw, ch * px, sh * pw, -sh * px]; s.qv = s.q.slice(); s.salute = 100;
      if (window.__volo.visuale() !== (p.vista || 'dietro')) window.__volo.impostaVisuale(p.vista || 'dietro');
    }, { p });
    await page.waitForTimeout(opz.gpu ? 60 : 120);
  }
}

const righe = [`A/B «${PROVA}» q=${Q} ${W}x${H}@${DPR} ${opz.gpu ? 'Chrome GPU' : 'SwiftShader'} K=${K}`];
for (const nome of (opz.pose ? String(opz.pose).split(',') : Object.keys(POSE))) {
  await metti(POSE[nome]); await page.waitForTimeout(opz.gpu ? 1000 : 3000); await metti(POSE[nome]);
  const r = await page.evaluate(({ K, imposta }) => {
    const { scena, camera, renderer, schermo } = window.__scena; const gl = renderer.getContext(); const px = new Uint8Array(4);
    // la prova è scritta qui sopra in PROVE (questo file), non viene da fuori: eval serve solo a portarla nella pagina
    const fn = eval(imposta);
    let mare = null; scena.traverse(o => { if (o.material && o.material.uniforms && o.material.uniforms.fondale && o.material.uniforms.scorri) mare = o; });
    if (mare && !mare.__fermo) { mare.onBeforeRender(); const u = mare.material.uniforms; const v = { o: u.ora.value, a: u.scorri.value.clone(), b: u.scorri2.value.clone() }; mare.onBeforeRender = () => { u.ora.value = v.o; u.scorri.value.copy(v.a); u.scorri2.value.copy(v.b); }; mare.__fermo = true; }
    const sincro = () => { const prima = renderer.getRenderTarget(); renderer.state.bindFramebuffer(gl.FRAMEBUFFER, null); gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, px); renderer.setRenderTarget(prima); };
    const sch = schermo && schermo();
    const fotogramma = () => { if (sch && sch.acceso()) sch.disegna(1 / 60); else { renderer.setRenderTarget(null); renderer.render(scena, camera); } };
    const soloScena = () => { renderer.setRenderTarget(null); renderer.render(scena, camera); };
    renderer.shadowMap.autoUpdate = true;
    const tempo = f => { f(); sincro(); const t0 = performance.now(); for (let i = 0; i < K; i++) f(); sincro(); return (performance.now() - t0) / K; };
    const out = { A: { f: [], s: [] }, B: { f: [], s: [] } };
    for (const v of ['A', 'B']) { fn(v); fotogramma(); sincro(); }   // compila i due programmi prima di misurare
    for (let giro = 0; giro < 4; giro++) for (const v of (giro % 2 ? ['B', 'A'] : ['A', 'B'])) { fn(v); out[v].f.push(tempo(fotogramma)); out[v].s.push(tempo(soloScena)); }
    // le foto, nello stesso giro del disegno
    for (const v of ['A', 'B']) { fn(v); fotogramma(); out[v].foto = renderer.domElement.toDataURL('image/png'); }
    fn('B');
    const min = a => Math.min(...a);
    return { A: { f: min(out.A.f), s: min(out.A.s), foto: out.A.foto }, B: { f: min(out.B.f), s: min(out.B.s), foto: out.B.foto } };
  }, { K, imposta: PROVE[PROVA] });
  for (const v of ['A', 'B']) writeFileSync(join(uscita, `${PROVA}-${nome}-${v}.png`), Buffer.from(r[v].foto.split(',')[1], 'base64'));
  righe.push(`${nome.padEnd(10)} fotogramma A ${r.A.f.toFixed(2)} ms  B ${r.B.f.toFixed(2)} ms  (${(100 * (r.B.f - r.A.f) / r.A.f).toFixed(1)}%)   sola scena A ${r.A.s.toFixed(2)}  B ${r.B.s.toFixed(2)} (${(100 * (r.B.s - r.A.s) / r.A.s).toFixed(1)}%)`);
  console.log(righe.at(-1));
}
writeFileSync(join(uscita, `${PROVA}.txt`), righe.join('\n') + '\n');
await browser.close();
