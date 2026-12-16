// (6/12) «C'era una delle isole che tremava su e giù con il mare» (Davide, iPhone): misura se il mare copre la riva
// di un'isola vicina e se la riva si sposta da un fotogramma all'altro, con lo stesso volo in due browser diversi
// (Chromium e WebKit, il motore di Safari: sul Mac usa la scheda Apple come l'iPhone).
//
// Ogni fotogramma (camera del gioco, mare fermo) si disegna tre volte:
//   A  la scena com'è
//   B  senza il mare
//   C  senza il mare e senza le isole fatte col codice (Midway)
// isola = dove B e C differiscono (l'isola vista senza il mare); coperta = punti dell'isola dove A e B differiscono:
// lì il mare ha vinto sulla riva (con la camera sopra l'acqua non dovrebbe mai succedere). Poi la riva di A e di B
// si riporta su una mappa vista dall'alto (piano y = 0, PASSO metri per cella): quante celle cambiano da un
// fotogramma al successivo. B misura il solo ricampionamento (stesso volo, nessuna gara col mare); A − B è quanto
// aggiunge il mare.
//
// Uso: node trema-riva.mjs <url> <cartella> [--browser=chromium|webkit] [--volo=virata|picchiata] [--n=240]
//      [--isola=Eastern Island] [--passo=3] [--dpr=1] [--q=media] [--spinta=f,u] [--gpu] [--foto=60]
//   --spinta  forza la spinta del mare (polygonOffset factor,units) per vedere quanto conta
//   --gpu     Chromium con la scheda vera (sul Mac); senza, Chromium usa SwiftShader (nel cloud)
//   --foto    ogni quanti fotogrammi salvare una foto intera (A); i ritagli dell'isola si salvano sempre
import { createRequire } from 'node:module';
import { mkdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
const args = process.argv.slice(2);
const opz = Object.fromEntries(args.filter(a => a.startsWith('--')).map(a => { const [k, v] = a.slice(2).split('='); return [k, v ?? true]; }));
const [url, uscita] = args.filter(a => !a.startsWith('--'));
mkdirSync(join(uscita, 'ritagli'), { recursive: true });
const N = +(opz.n || 240), NOME = opz.isola || 'Eastern Island', PASSO = +(opz.passo || 3), VOLO = opz.volo || 'virata';
const BROWSER = opz.browser || 'chromium', FOTO = +(opz.foto || 60);
const pw = createRequire(import.meta.url)(process.env.PLAYWRIGHT || 'playwright');
const lancio = BROWSER === 'webkit' ? {} : { args: opz.gpu ? ['--ignore-gpu-blocklist'] :
  ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--disable-dev-shm-usage'] };
const browser = await pw[BROWSER].launch(lancio);
const page = await browser.newPage({ viewport: { width: 844, height: 390 }, deviceScaleFactor: +(opz.dpr || 1) });
page.on('pageerror', e => console.log('pageerror', e.message));
page.on('console', m => { if (m.type() === 'error') console.log('console', m.text().slice(0, 300)); });
await page.addInitScript(() => {
  const vero = window.requestAnimationFrame.bind(window), attese = [];
  window.__mano = false; let t = 0;
  window.requestAnimationFrame = f => { if (window.__mano) { attese.push(f); return 1; } return vero(f); };
  window.__passo = () => { t += 1000 / 60; const fs = attese.splice(0); for (const f of fs) f(window.__t0 + t); };
  window.AudioContext = window.webkitAudioContext = undefined;
});
await page.goto(`${url}/?debug&modalita=dogfight&q=${opz.q || 'media'}&meteo=sereno&ora=11&scenario=1&dpr=${opz.dpr || 1}`);
await page.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 240000 });
await page.evaluate(() => document.getElementById('vai').click());
await page.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 90000 });
await page.waitForTimeout(6000);
const scheda = await page.evaluate(() => {
  const gl = window.__scena.renderer.getContext(), d = gl.getExtension('WEBGL_debug_renderer_info');
  return { renderer: d ? gl.getParameter(d.UNMASKED_RENDERER_WEBGL) : gl.getParameter(gl.RENDERER), ua: navigator.userAgent,
    profondita: gl.getParameter(gl.DEPTH_BITS), stencil: gl.getParameter(gl.STENCIL_BITS) };
});
console.log('scheda', JSON.stringify(scheda));
await page.evaluate(() => { window.__volo.risparmia(0); for (const id of ['hud', 'strumenti', 'debug', 'radio', 'messaggio', 'avviso', 'stick', 'pulsanti']) { const e = document.getElementById(id); if (e) e.style.visibility = 'hidden'; } });
const isola = await page.evaluate(n => window.__volo.partita().terreno.isole.find(i => i.nome === n).box, NOME);
const cx = (isola.x0 + isola.x1) / 2, cz = (isola.z0 + isola.z1) / 2;
// il volo. virata: zig-zag verso l'isola a 1500 m, da 3,2 km fino a ~2,7 km in 4 s, muso su e giù di ±4° e camera
// che rolla di ±50°: la riva si vede di sbieco in tutti i modi. picchiata: come rett.mjs, 25° giù da 2,6 km e 1800 m.
const mettiAereo = k => page.evaluate(({ k, cx, cz, VOLO }) => {
  const s = window.__volo.partita(), t = k / 60, v = 140;
  let yaw, pitch, roll;
  if (VOLO === 'picchiata') {
    let ux = cx + 2000, uz = cz + 700; { const l = Math.hypot(ux, uz); if (l < 300) { ux = 1; uz = 0; } else { ux /= l; uz /= l; } }
    const pm = -25 * Math.PI / 180, oriz = v * t * Math.cos(pm);
    s.pos[0] = cx - ux * 2600 + ux * oriz; s.pos[2] = cz - uz * 2600 + uz * oriz; s.pos[1] = 1800 + v * t * Math.sin(pm) + 6 * Math.cos(2 * Math.PI * t / 2.3);
    yaw = Math.atan2(-ux, -uz);
    pitch = -(25 + 3 * Math.sin(2 * Math.PI * t / 2.3)) * Math.PI / 180; roll = 8 * Math.sin(2 * Math.PI * t / 3.1) * Math.PI / 180;
  } else {
    // si avvicina all'isola da 3,2 km, a 1500 m, puntando un punto 900 m a lato; il muso guarda l'isola con uno
    // zig-zag di ±18° e l'aereo si inclina da una parte e dall'altra (±50°): la camera rolla con lui
    let ux = cx + 2000, uz = cz + 700; { const l = Math.hypot(ux, uz); if (l < 300) { ux = 1; uz = 0; } else { ux /= l; uz /= l; } }
    const lx = -uz, lz = ux;                                          // di lato
    const sx = cx - ux * 3200, sz = cz - uz * 3200, mx = cx + lx * 900, mz = cz + lz * 900;
    const L = Math.hypot(mx - sx, mz - sz), f = Math.min(1, v * t / L);
    s.pos[0] = sx + (mx - sx) * f; s.pos[2] = sz + (mz - sz) * f; s.pos[1] = 1500 + 8 * Math.sin(2 * Math.PI * t / 2.3);
    const dx = cx - s.pos[0], dz = cz - s.pos[2], dh = Math.hypot(dx, dz);
    yaw = Math.atan2(-dx, -dz) + 18 * Math.sin(2 * Math.PI * t / 3.1) * Math.PI / 180;
    pitch = -(Math.atan2(s.pos[1], dh) * 180 / Math.PI - 10 + 4 * Math.sin(2 * Math.PI * t / 2.3)) * Math.PI / 180;
    roll = -50 * Math.sin(2 * Math.PI * t / 3.1) * Math.PI / 180;
  }
  const cy = Math.cos(yaw / 2), sy = Math.sin(yaw / 2), cp = Math.cos(pitch / 2), sp = Math.sin(pitch / 2), cr = Math.cos(roll / 2), sr = Math.sin(roll / 2);
  const mul = (a, b) => [a[0] * b[0] - a[1] * b[1] - a[2] * b[2] - a[3] * b[3], a[0] * b[1] + a[1] * b[0] + a[2] * b[3] - a[3] * b[2], a[0] * b[2] - a[1] * b[3] + a[2] * b[0] + a[3] * b[1], a[0] * b[3] + a[1] * b[2] - a[2] * b[1] + a[3] * b[0]];
  const qv = mul([cy, 0, sy, 0], [cp, sp, 0, 0]);
  s.q = mul(qv, [cr, 0, 0, sr]); s.qv = VOLO === 'picchiata' ? qv : s.q.slice(); s.salute = 100;
}, { k, cx, cz, VOLO });
for (let k = 0; k < 15; k++) { await mettiAereo(0); await page.waitForTimeout(120); }
await page.evaluate(() => { window.__t0 = performance.now(); window.__mano = true; });
await page.waitForTimeout(300);
const spinta = opz.spinta ? String(opz.spinta).split(',').map(Number) : null;
const trovati = await page.evaluate(({ spinta }) => {
  const { scena } = window.__scena;
  let mare = null, codice = null;
  scena.traverse(o => {
    if (o.material && o.material.uniforms && o.material.uniforms.fondale && o.material.uniforms.scorri) mare = o;
    if (o.userData && o.userData.aggiorna && o.children.length >= 2 && o.children[0].geometry && o.children[0].geometry.getAttribute && o.children[0].geometry.getAttribute('tipo')) codice = o;
  });
  window.__mare = mare; window.__codice = codice;
  // mare fermo: le onde non cambiano fra un fotogramma e l'altro, cambia solo il punto di vista
  const u = mare.material.uniforms;
  mare.onBeforeRender = () => { u.ora.value = 50; u.scorri.value.set(0.13, 0.27, 0.41, 0.05); u.scorri2.value.set(0.33, 0.71, 0.2, 0.6); };
  if (spinta) { mare.material.polygonOffsetFactor = spinta[0]; mare.material.polygonOffsetUnits = spinta[1]; }
  return { mare: !!mare, codice: !!codice, spinta: [mare.material.polygonOffsetFactor, mare.material.polygonOffsetUnits] };
}, { spinta });
console.log('trovati', JSON.stringify(trovati));
for (let k = 0; k < 20; k++) { await mettiAereo(k); await page.evaluate(() => window.__passo()); }
const M = { x0: isola.x0 - 150, z0: isola.z0 - 150, x1: isola.x1 + 150, z1: isola.z1 + 150, passo: PASSO };
M.w = Math.ceil((M.x1 - M.x0) / PASSO); M.h = Math.ceil((M.z1 - M.z0) / PASSO);
const righe = [];
let prevA = null, prevB = null;
const conta = (a, b, va, vb) => { let n = 0; for (let i = 0; i < a.length; i++) if (va[i] && vb[i] && a[i] !== b[i]) n++; return n; };
for (let k = 0; k < N; k++) {
  await mettiAereo(20 + k);
  const r = await page.evaluate(({ M, T }) => {
    window.__passo();
    const { scena, renderer, camera } = window.__scena; const gl = renderer.getContext();
    const W = gl.drawingBufferWidth, H = gl.drawingBufferHeight;
    const buf = n => (window[n] = window[n] && window[n].length === W * H * 4 ? window[n] : new Uint8Array(W * H * 4));
    const A = buf('__A'), B = buf('__B'), C = buf('__C');
    window.__scena.aereo.visible = false;
    renderer.setRenderTarget(null);
    renderer.render(scena, camera); gl.readPixels(0, 0, W, H, gl.RGBA, gl.UNSIGNED_BYTE, A);
    window.__mare.visible = false;
    renderer.render(scena, camera); gl.readPixels(0, 0, W, H, gl.RGBA, gl.UNSIGNED_BYTE, B);
    window.__codice.visible = false;
    renderer.render(scena, camera); gl.readPixels(0, 0, W, H, gl.RGBA, gl.UNSIGNED_BYTE, C);
    window.__codice.visible = true; window.__mare.visible = true;
    renderer.render(scena, camera);   // di nuovo A, così la foto (screenshot) mostra la scena com'è
    window.__scena.aereo.visible = true;
    const diff = (P, Q, i) => Math.abs(P[i] - Q[i]) + Math.abs(P[i + 1] - Q[i + 1]) + Math.abs(P[i + 2] - Q[i + 2]) > T;
    // sullo schermo: punti dell'isola e punti dell'isola coperti dal mare
    let isolaPx = 0, coperti = 0;
    const cop = new Uint8Array(W * H);
    for (let p = 0, i = 0; p < W * H; p++, i += 4) if (diff(B, C, i)) { isolaPx++; if (diff(A, B, i)) { coperti++; cop[p] = 1; } }
    // la mappa dall'alto: per ogni cella, il punto dello schermo più vicino; terra in A (isola e non coperta) e in B
    camera.updateMatrixWorld(true);
    const e = camera.projectionMatrix.clone().multiply(camera.matrixWorldInverse).elements;
    const tA = new Uint8Array(M.w * M.h), tB = new Uint8Array(M.w * M.h), vis = new Uint8Array(M.w * M.h);
    for (let j = 0; j < M.h; j++) for (let i = 0; i < M.w; i++) {
      const x = M.x0 + (i + 0.5) * M.passo, z = M.z0 + (j + 0.5) * M.passo;
      const cw = e[3] * x + e[11] * z + e[15];
      if (cw <= 1) continue;
      const sx = (e[0] * x + e[8] * z + e[12]) / cw, sy = (e[1] * x + e[9] * z + e[13]) / cw;
      const px = Math.round((sx * 0.5 + 0.5) * W - 0.5), py = Math.round((sy * 0.5 + 0.5) * H - 0.5);
      if (px < 0 || py < 0 || px >= W || py >= H) continue;
      const p = py * W + px, c = j * M.w + i;
      vis[c] = 1;
      if (diff(B, C, p * 4)) { tB[c] = 1; if (!cop[p]) tA[c] = 1; }
    }
    // il riquadro dell'isola sullo schermo, per il ritaglio
    let r0 = H, r1 = -1, c0 = W, c1 = -1;
    for (const [x, z] of [[M.x0, M.z0], [M.x1, M.z0], [M.x0, M.z1], [M.x1, M.z1]]) {
      const cw = e[3] * x + e[11] * z + e[15]; if (cw <= 1) continue;
      const px = ((e[0] * x + e[8] * z + e[12]) / cw * 0.5 + 0.5) * W, py = ((e[1] * x + e[9] * z + e[13]) / cw * 0.5 + 0.5) * H;
      c0 = Math.min(c0, px); c1 = Math.max(c1, px); r0 = Math.min(r0, py); r1 = Math.max(r1, py);
    }
    const b64 = u => { let t = ''; for (let i = 0; i < u.length; i += 32768) t += String.fromCharCode.apply(null, u.subarray(i, i + 32768)); return btoa(t); };
    const s = window.__volo.partita();
    return { isolaPx, coperti, tA: b64(tA), tB: b64(tB), vis: b64(vis), W, H,
      riq: [Math.max(0, Math.floor(c0)), Math.max(0, Math.floor(H - r1)), Math.min(W, Math.ceil(c1)), Math.min(H, Math.ceil(H - r0))],
      lod: window.__codice.children.map(ch => ch.visible ? 1 : 0).join(''), quota: Math.round(s.pos[1]),
      dist: Math.round(Math.hypot(camera.position.x - (M.x0 + M.x1) / 2, camera.position.y, camera.position.z - (M.z0 + M.z1) / 2)) };
  }, { M, T: 6 });
  const tA = Buffer.from(r.tA, 'base64'), tB = Buffer.from(r.tB, 'base64'), vis = Buffer.from(r.vis, 'base64');
  const riga = { k, isolaPx: r.isolaPx, coperti: r.coperti, lod: r.lod, quota: r.quota, dist: r.dist };
  if (prevA) { riga.cambiA = conta(tA, prevA.t, vis, prevA.v); riga.cambiB = conta(tB, prevB.t, vis, prevB.v); }
  prevA = { t: tA, v: vis }; prevB = { t: tB, v: vis };
  righe.push(riga);
  // ritaglio dell'isola (foto A, come la vede il giocatore) e ogni FOTO fotogrammi la foto intera
  const [x0, y0, x1, y1] = r.riq;
  if (x1 - x0 > 8 && y1 - y0 > 8) await page.screenshot({ path: join(uscita, 'ritagli', `${String(k).padStart(3, '0')}.png`), clip: { x: x0 / +(opz.dpr || 1), y: y0 / +(opz.dpr || 1), width: (x1 - x0) / +(opz.dpr || 1), height: (y1 - y0) / +(opz.dpr || 1) } }).catch(() => {});
  if (k % FOTO === 0) await page.screenshot({ path: join(uscita, `intera${String(k).padStart(3, '0')}.png`) });
  if (k % 20 === 0) console.log(JSON.stringify(riga));
}
// riassunto: mediane e massimi, a parte i fotogrammi dove l'isola cambia dettaglio (lod)
const med = a => { const b = [...a].sort((x, y) => x - y); return b.length ? b[Math.floor(b.length / 2)] : 0; };
const p95 = a => { const b = [...a].sort((x, y) => x - y); return b.length ? b[Math.floor(b.length * 0.95)] : 0; };
const fermi = righe.filter((r, i) => i > 0 && r.lod === righe[i - 1].lod);
const riass = {
  browser: BROWSER, scheda, volo: VOLO, isola: NOME, n: N, spinta: trovati.spinta, passo: PASSO,
  copertiMediana: med(righe.map(r => r.coperti)), copertiMax: Math.max(...righe.map(r => r.coperti)),
  fotogrammiConCoperti: righe.filter(r => r.coperti > 0).length, isolaPxMediana: med(righe.map(r => r.isolaPx)),
  cambiA: { mediana: med(fermi.map(r => r.cambiA)), p95: p95(fermi.map(r => r.cambiA)), max: Math.max(...fermi.map(r => r.cambiA)) },
  cambiB: { mediana: med(fermi.map(r => r.cambiB)), p95: p95(fermi.map(r => r.cambiB)), max: Math.max(...fermi.map(r => r.cambiB)) },
  cambiLod: righe.filter((r, i) => i > 0 && r.lod !== righe[i - 1].lod).map(r => r.k),
};
writeFileSync(join(uscita, 'righe.json'), JSON.stringify(righe));
writeFileSync(join(uscita, 'riassunto.json'), JSON.stringify(riass, null, 1));
console.log('RIASSUNTO', JSON.stringify(riass));
await browser.close();
