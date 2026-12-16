// Aurora Pacific — confronto A/B fra due compilazioni (A = com'era, B = la novità), quando la novità è dentro uno
// shader e non si può accendere e spegnere nella stessa pagina (per quello c'è ab-grafica.mjs).
//
// Le due pagine stanno aperte insieme nello stesso browser. Per ogni posa: l'aereo va nello stesso punto in tutte e
// due, il mare si ferma sullo stesso istante (ora e scorrimenti fissi, uguali in A e in B), il ciclo del gioco si
// sospende e si misurano a turno A e B (K disegni + lettura di un pixel, più giri, il minimo). Si misura il fotogramma
// intero, la sola scena e il solo mare (tutto il resto nascosto); poi le foto. Nemici e nuvole possono stare in posti
// diversi nelle due pagine: per il mare vale la foto «solo mare», che è identica fuori da quello che è cambiato.
//
// Uso: node strumenti/ab-build.mjs <url A> <url B> <cartella> [--q=media] [--gpu] [--pose=..] [--w --h --dpr --k] [--ora=11] [--meteo=sereno]
import { createRequire } from 'node:module';
import { mkdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

const args = process.argv.slice(2);
const opz = Object.fromEntries(args.filter(a => a.startsWith('--')).map(a => { const [k, v] = a.slice(2).split('='); return [k, v ?? true]; }));
const [urlA, urlB, uscita] = args.filter(a => !a.startsWith('--'));
mkdirSync(uscita, { recursive: true });
const Q = opz.q || 'media', W = +(opz.w || 844), H = +(opz.h || 390), DPR = +(opz.dpr || 1), K = +(opz.k || (opz.gpu ? 30 : 2));

function trovaPlaywright() {
  const req = createRequire(import.meta.url);
  for (const p of [process.env.PLAYWRIGHT, 'playwright', 'playwright-core', '/opt/node-tools/node_modules/playwright/index.js'].filter(Boolean)) { try { return req(p); } catch { /* prossimo */ } }
  throw new Error('playwright non trovato');
}
const { chromium } = trovaPlaywright();
const browser = opz.gpu
  ? await chromium.launch({ channel: 'chrome', headless: false, args: ['--ignore-gpu-blocklist'] })
  : await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });

async function apri(url) {
  const page = await browser.newPage({ viewport: { width: W, height: H }, deviceScaleFactor: DPR });
  page.on('pageerror', e => console.log('pageerror', e.message));
  // gli shader che non si compilano three.js li segnala come errore in console, non come pageerror
  page.on('console', m => { if (m.type() === 'error') console.log(`console ${url.slice(-5)}`, m.text().slice(0, 400)); });
  // il ciclo del gioco si può sospendere: le richieste di fotogramma si tengono da parte e si ridanno alla ripresa
  await page.addInitScript(() => {
    const vero = window.requestAnimationFrame.bind(window), attese = [];
    window.__pausa = false;
    window.requestAnimationFrame = f => { if (window.__pausa) { attese.push(f); return 0; } return vero(f); };
    window.__riprendi = () => { window.__pausa = false; while (attese.length) vero(attese.shift()); };
  });
  if (!opz.gpu) await page.addInitScript(() => { window.AudioContext = window.webkitAudioContext = undefined; });
  await page.goto(`${url}/?debug&modalita=dogfight&q=${Q}&meteo=${opz.meteo || 'sereno'}&ora=${opz.ora || 11}&scenario=1&dpr=${DPR}`);
  await page.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 240000 });
  await page.click('#vai');
  await page.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 90000 });
  return page;
}
const pagine = { A: await apri(urlA), B: await apri(urlB) };
for (const page of Object.values(pagine)) {
  await page.waitForTimeout(opz.gpu ? 4000 : 8000);
  await page.evaluate(() => { window.__volo.risparmia(0); for (const id of ['hud', 'strumenti', 'debug', 'radio', 'messaggio', 'avviso', 'stick', 'pulsanti']) { const e = document.getElementById(id); if (e) e.style.visibility = 'hidden'; } });
}

const POSE = {
  mare600: { x: -2500, z: 0, y: 600, verso: [-8000, 6500], giu: -3 },
  sudovest60: { x: -2500, z: 0, y: 60, verso: [-8000, 6500], giu: 0 },
  radente60: { x: -2000, z: -700, y: 60, verso: [3300, -8200], giu: 0 },
  sole300: { x: -2000, z: -700, y: 300, verso: [3300, -8200], giu: -2 },
  base700: { x: -3300, z: 600, y: 700, verso: [-1500, -200], giu: -12 },
  isole1500: { x: 2000, z: 3000, y: 1500, verso: [9000, 12000], giu: -6 },
  riva120: { x: -2600, z: 300, y: 120, verso: [-1200, 0], giu: -4 },
  // (6/12) Eastern Island come la vede chi combatte sopra Midway: 1500 m, ~3 km, muso giù (isola che tremava)
  midway1500: { x: -4200, z: 1400, y: 1500, verso: [-1500, -200], giu: -24 },
  cabina60: { x: -2000, z: -700, y: 60, verso: [3300, -8200], giu: 0, vista: 'cabina' },
  // il mare intorno all'aereo, da vicino: qui il disegno delle onde non deve cambiare
  basso30: { x: -2500, z: 0, y: 30, verso: [-8000, 6500], giu: -8 },
  sole30: { x: -2000, z: -700, y: 30, verso: [3300, -8200], giu: -6 },
  // controsole: si guarda verso il sole dell'ora scelta (--ora), per la foschia col bagliore (verso: 'sole')
  controsole60: { x: -2000, z: -700, y: 60, verso: 'sole', giu: 0 },
  controsole400: { x: -2000, z: -700, y: 400, verso: 'sole', giu: -3 },
};
async function metti(page, p) {
  await page.evaluate(() => window.__riprendi());
  for (let k = 0; k < 10; k++) {
    await page.evaluate(({ p }) => {
      const s = window.__volo.partita();
      let fx, fz;
      if (p.verso === 'sole') {   // la direzione del sole la sa il cielo (uniform soleDir)
        let d = null; window.__scena.scena.traverse(o => { if (!d && o.material && o.material.uniforms && o.material.uniforms.soleDir) d = o.material.uniforms.soleDir.value; });
        fx = d.x; fz = d.z;
      } else { fx = p.verso[0] - p.x; fz = p.verso[1] - p.z; }
      const l = Math.hypot(fx, fz); fx /= l; fz /= l;
      const ca = -fz, sa = -fx, ch = Math.sqrt(Math.max(0, (1 + ca) / 2)), sh = ch > 1e-6 ? sa / (2 * ch) : 1;
      const a = p.giu * Math.PI / 360, pw = Math.cos(a), px = Math.sin(a);
      s.pos[0] = p.x; s.pos[1] = p.y; s.pos[2] = p.z; s.q = [ch * pw, ch * px, sh * pw, -sh * px]; s.qv = s.q.slice(); s.salute = 100;
      if (window.__volo.visuale() !== (p.vista || 'dietro')) window.__volo.impostaVisuale(p.vista || 'dietro');
    }, { p });
    await page.waitForTimeout(opz.gpu ? 60 : 120);
  }
  await page.evaluate(() => { window.__pausa = true; });
  await page.waitForTimeout(opz.gpu ? 200 : 600);
}

// nella pagina: ferma il mare sullo stesso istante, poi misura una variante del disegno
const MISURA = ({ K, cosa }) => {
  const { scena, camera, renderer, schermo } = window.__scena; const gl = renderer.getContext(); const px = new Uint8Array(4);
  let mare = null; scena.traverse(o => { if (o.material && o.material.uniforms && o.material.uniforms.fondale && o.material.uniforms.scorri) mare = o; });
  if (!mare.__fermo) {
    const u = mare.material.uniforms;
    mare.onBeforeRender = () => { u.ora.value = 50; u.scorri.value.set(0.13, 0.27, 0.41, 0.05); u.scorri2.value.set(0.33, 0.71, 0.2, 0.6); };
    mare.__fermo = true;
  }
  const sincro = () => { const prima = renderer.getRenderTarget(); renderer.state.bindFramebuffer(gl.FRAMEBUFFER, null); gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, px); renderer.setRenderTarget(prima); };
  const sch = schermo && schermo();
  const fotogramma = () => { if (sch && sch.acceso()) sch.disegna(1 / 60); else { renderer.setRenderTarget(null); renderer.render(scena, camera); } };
  const soloScena = () => { renderer.setRenderTarget(null); renderer.render(scena, camera); };
  // solo il mare: si nasconde tutto il resto per il tempo del disegno
  const soloMare = () => {
    const nascosti = []; for (const o of scena.children) if (o !== mare && o.visible) { o.visible = false; nascosti.push(o); }
    renderer.setRenderTarget(null); renderer.render(scena, camera);
    for (const o of nascosti) o.visible = true;
  };
  const f = cosa === 'fotogramma' ? fotogramma : cosa === 'scena' ? soloScena : soloMare;
  if (cosa === 'foto' || cosa === 'fotoMare') { (cosa === 'fotoMare' ? soloMare : fotogramma)(); return renderer.domElement.toDataURL('image/png'); }
  f(); sincro(); const t0 = performance.now(); for (let i = 0; i < K; i++) f(); sincro(); return (performance.now() - t0) / K;
};

const righe = [`A/B fra compilazioni q=${Q} ${W}x${H}@${DPR} ${opz.gpu ? 'Chrome GPU' : 'SwiftShader'} K=${K}`, `A ${urlA}`, `B ${urlB}`];
const nomi = opz.pose ? String(opz.pose).split(',') : Object.keys(POSE);
// Le due pagine girano ognuna col suo ritmo: fra l'ultima posa e la pausa l'aereo vola ancora qualche metro e la
// camera, che lo segue con una molla, resta indietro di poco e in modo diverso in A e in B. Per confrontare pixel con
// pixel, B prende la camera e l'aereo esattamente come sono in A (posizione e rotazione locali, stessi genitori).
async function allinea() {
  const p = await pagine.A.evaluate(() => { const { camera, aereo } = window.__scena; return { c: [...camera.position.toArray(), ...camera.quaternion.toArray()], fov: camera.fov, a: [...aereo.position.toArray(), ...aereo.quaternion.toArray()] }; });
  await pagine.B.evaluate(p => {
    const { camera, aereo } = window.__scena;
    aereo.position.fromArray(p.a, 0); aereo.quaternion.fromArray(p.a, 3); aereo.updateMatrixWorld(true);
    camera.position.fromArray(p.c, 0); camera.quaternion.fromArray(p.c, 3); camera.fov = p.fov; camera.updateProjectionMatrix(); camera.updateMatrixWorld(true);
  }, p);
}
for (const nome of nomi) {
  for (const page of Object.values(pagine)) await metti(page, POSE[nome]);
  await allinea();
  const t = { A: { fotogramma: [], scena: [], mare: [] }, B: { fotogramma: [], scena: [], mare: [] } };
  // con la GPU vera la finestra misurata sta davanti: Chrome può dare meno GPU a una finestra coperta
  const misura = async (v, cosa) => { if (opz.gpu) await pagine[v].bringToFront(); return pagine[v].evaluate(MISURA, { K, cosa }); };
  for (const v of ['A', 'B']) await misura(v, 'fotoMare');   // compila e scalda
  // --solofoto: niente tempi, solo le foto (per provare in fretta una variante dell'aspetto)
  if (!opz.solofoto) for (let giro = 0; giro < 4; giro++) for (const v of (giro % 2 ? ['B', 'A'] : ['A', 'B'])) for (const cosa of ['fotogramma', 'scena', 'mare']) t[v][cosa].push(await misura(v, cosa));
  for (const v of ['A', 'B']) for (const cosa of ['foto', 'fotoMare']) {
    const url = await misura(v, cosa);
    writeFileSync(join(uscita, `${nome}-${cosa === 'foto' ? 'tutto' : 'mare'}-${v}.png`), Buffer.from(url.split(',')[1], 'base64'));
  }
  const min = a => Math.min(...a), pc = (a, b) => `${(100 * (b - a) / a).toFixed(1)}%`;
  const r = k => `${k} A ${min(t.A[k]).toFixed(2)} B ${min(t.B[k]).toFixed(2)} (${pc(min(t.A[k]), min(t.B[k]))})`;
  righe.push(opz.solofoto ? `${nome.padEnd(11)} foto scritte` : `${nome.padEnd(11)} ${r('fotogramma')}   ${r('scena')}   ${r('mare')}`);
  console.log(righe.at(-1));
}
writeFileSync(join(uscita, 'ab-build.txt'), righe.join('\n') + '\n');
await browser.close();
