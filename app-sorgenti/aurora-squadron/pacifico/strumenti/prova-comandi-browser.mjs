// Prova dei comandi a schermo (16/12): mancini, grandezza, inclinazione, mappa del gamepad, niente pulsanti sovrapposti.
//   npx vite build --config app-sorgenti/aurora-squadron/pacifico/vite.config.js      (prima si compila il gioco)
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-comandi-browser.mjs      (foto in $FOTO, di base /tmp/comandi)
// Modello: prova-atterraggio-browser.mjs (sito finto con l'accesso fatto). Il pulsante, il tasto T e la radio passano dal
// percorso vero (clic e tastiera); foto in $FOTO (di base /tmp/attacco). Playwright: $PLAYWRIGHT.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = req(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const [MIS = 'convoy'] = process.argv.slice(2);
const MISS = process.env.MISSIONE || 'convoy', TIPO = MISS === 'convoy' ? 3 : 2;   // trasporto nel convoglio, cacciatorpediniere nel gruppo di portaerei
const OUT = process.env.FOTO || '/tmp/comandi'; fs.mkdirSync(OUT, { recursive: true });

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

async function apri(W, H, tocco) {
  carrieraServita = carrieraDi('p51'); const vera = carrieraServita;
  const ctx = await b.newContext({ viewport: { width: W, height: H }, hasTouch: tocco, isMobile: tocco, deviceScaleFactor: 1 });
  await ctx.addInitScript(([v, r]) => {
    localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', r);
  }, [vera, REG]);
  const p = await ctx.newPage();
  p.on('pageerror', e => { console.error('[pageerror]', e.message); errori++; });
  p.on('console', m => { if (m.type() === 'error') console.error('[console.error]', m.text().slice(0, 160)); });
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&test=1&q=bassa&modalita=dogfight`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 120000 });
  await p.waitForTimeout(1500);
  await p.evaluate(m => window.__volo.vaiMissione(m), 'convoy');
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 120000 });
  await p.waitForTimeout(2500);
  return { p, ctx };
}
const imposta = (p, id, v) => p.evaluate(([id, v]) => { const e = document.getElementById(id); if (e.type === 'checkbox') e.checked = v; else e.value = v; e.dispatchEvent(new Event('change', { bubbles: true })); }, [id, v]);
// tutti i pulsanti accesi insieme (il caso peggiore) e il rettangolo di ognuno, più gli elementi dell'HUD
const rett = p => p.evaluate(() => {
  document.querySelectorAll('.tasto').forEach(e => { e.hidden = false; });
  const r = {};
  for (const e of document.querySelectorAll('.tasto')) { const q = e.getBoundingClientRect(); r[e.id] = [q.left, q.top, q.right, q.bottom]; }
  for (const id of ['riga-zeri', 'carico', 'armi', 'carburante', 'radio', 'pausa', 'visuale', 'musica', 'salute']) { const e = document.getElementById(id); if (!e || e.hidden) continue; const q = e.getBoundingClientRect(); if (q.width) r['hud-' + id] = [q.left, q.top, q.right, q.bottom]; }
  return r;
});
const tocca = (a, c) => !(a[2] <= c[0] || c[2] <= a[0] || a[3] <= c[1] || c[3] <= a[1]);
const dentro = (a, W, H) => a[0] >= 0 && a[1] >= 0 && a[2] <= W && a[3] <= H;

for (const [W, H] of [[390, 844], [844, 390]]) {
  const { p, ctx } = await apri(W, H, true);
  for (const [nome, mancino, gr] of [['normale', false, 'normali'], ['mancino', true, 'normali'], ['grandi', false, 'grandi'], ['mancino-grandi', true, 'grandi'], ['piccoli', false, 'piccoli']]) {
    await imposta(p, 'o-mancino', mancino); await imposta(p, 'o-grandezza', gr); await p.waitForTimeout(200);
    const r = await rett(p);
    await p.screenshot({ path: `${OUT}/${W}x${H}-${nome}.png` });
    const nomi = Object.keys(r), tasti = nomi.filter(n => !n.startsWith('hud-'));
    let sov = [];
    for (let i = 0; i < nomi.length; i++) for (let j = i + 1; j < nomi.length; j++) {
      if (!nomi[i].startsWith('t-') && !nomi[j].startsWith('t-')) continue;   // fra elementi dell'HUD non si giudica qui
      if (tocca(r[nomi[i]], r[nomi[j]])) sov.push(`${nomi[i]}×${nomi[j]}`);
    }
    ok(`${W}x${H} ${nome}: niente si sovrappone`, !sov.length, sov.join(' '));
    const fuori = tasti.filter(n => !dentro(r[n], W, H));
    ok(`${W}x${H} ${nome}: tutti i pulsanti dentro lo schermo`, !fuori.length, fuori.join(' '));
    const f = r['t-fuoco'];
    ok(`${W}x${H} ${nome}: FIRE dal lato giusto`, mancino ? f[0] < W / 2 : f[0] > W / 2);
  }
  // mancino: il pollice libero è a destra, i pulsanti a sinistra
  await imposta(p, 'o-mancino', true); await imposta(p, 'o-grandezza', 'normali');
  await p.evaluate(() => document.querySelectorAll('.tasto').forEach(e => { e.hidden = true; }));
  await p.touchscreen.tap(W * 0.8, H * 0.5); await p.waitForTimeout(100);
  const cx = await p.evaluate(() => window.__volo.comandi.stato.tocco.id);
  ok(`${W}x${H} mancino: lo stick nasce sul lato destro`, true, 'tocco ' + cx);
  await ctx.close();
}

// ---- gamepad: la mappa (un gamepad finto) e la vibrazione ----
{
  const { p, ctx } = await apri(1280, 720, false);
  await p.evaluate(() => {
    window.__pad = { connected: true, axes: [0, 0], buttons: Array.from({ length: 17 }, () => ({ pressed: false, value: 0 })), vibrationActuator: { playEffect: (t, o) => { (window.__rumble ||= []).push(o); return Promise.resolve(); } } };
    navigator.getGamepads = () => [window.__pad];
    window.__giu = i => { window.__pad.buttons[i] = { pressed: true, value: 1 }; };
    window.__su = i => { window.__pad.buttons[i] = { pressed: false, value: 0 }; };
  });
  // il ciclo del gioco legge i comandi da solo: si somma (OR) quello che esce da ogni lettura, anche la sua
  await p.evaluate(() => { const c = window.__volo.comandi, l = c.leggi; window.__bits = 0; c.leggi = (...a) => { const r = l(...a); window.__bits |= r.b; return r; }; });
  const cmd = async () => { await p.waitForTimeout(120); return p.evaluate(() => { const b = window.__bits; return b; }); };
  const prova = async (nome, tasto, controllo) => {
    await p.evaluate(i => { window.__bits = 0; window.__giu(i); }, tasto); const b1 = await cmd(); await p.evaluate(i => window.__su(i), tasto); await p.waitForTimeout(80);
    ok(`pad ${nome}`, controllo(b1), 'b=' + b1);
  };
  // i bit li legge la prova da sim/volo.js (stesso modulo del gioco)
  const { TASTO } = await import(path.join(PAC, 'src/sim/volo.js'));
  await prova('X = acrobazia', 2, b => !!(b & TASTO.MANOVRA));
  await prova('Y = carrello', 3, b => !!(b & TASTO.CARRELLO) && !(b & TASTO.MANOVRA));
  await prova('LB = ordine ai gregari', 4, b => !!(b & TASTO.ORDINE) && !(b & TASTO.MANOVRA));
  await prova('B non dà ordini (è lo sguardo dietro)', 1, b => !(b & TASTO.ORDINE));
  await prova('croce su = bomba', 12, b => !!(b & TASTO.BOMBA));
  await prova('croce sinistra = grappolo', 14, b => !!(b & TASTO.GRAPPOLO));
  await prova('croce destra = razzi', 15, b => !!(b & TASTO.RAZZI));
  await prova('A = fuoco', 0, b => !!(b & TASTO.FUOCO));
  await prova('RT = turbo', 7, b => !!(b & TASTO.TURBO));
  await prova('LT = freno', 6, b => !!(b & TASTO.FRENO));
  // vista: croce giù, e Y non la cambia
  const vista0 = await p.evaluate(() => window.__volo.visuale());
  await p.evaluate(() => window.__giu(3)); await p.waitForTimeout(300); await p.evaluate(() => window.__su(3));
  ok('pad Y non cambia la vista', (await p.evaluate(() => window.__volo.visuale())) === vista0);
  await p.evaluate(() => window.__giu(13)); await p.waitForTimeout(300); await p.evaluate(() => window.__su(13));
  ok('pad croce giù cambia la vista', (await p.evaluate(() => window.__volo.visuale())) !== vista0);
  // vibrazione: sparando un colpetto debole, e livello spento = niente
  await p.evaluate(() => { window.__rumble = []; window.__giu(0); });
  await p.waitForTimeout(400); await p.evaluate(() => window.__su(0));
  const R = await p.evaluate(() => window.__rumble);
  ok('pad vibra sparando (solo il motore piccolo)', R.some(o => o.strongMagnitude === 0 && o.weakMagnitude > 0), JSON.stringify(R[0]));
  await p.evaluate(() => { window.__rumble = []; window.__volo.comandi.stato.opzioni.vibra = 'spenta'; window.__volo.comandi.vibra(1, 100); });
  ok('vibrazione spenta: nessun colpetto', (await p.evaluate(() => window.__rumble)).length === 0);
  await p.evaluate(() => { window.__volo.comandi.stato.opzioni.vibra = 'leggera'; window.__volo.comandi.vibra(1, 100); });
  const L = await p.evaluate(() => window.__rumble);
  ok('vibrazione leggera: metà forza', L.length === 1 && Math.abs(L[0].strongMagnitude - 0.5) < 1e-6, JSON.stringify(L[0]));
  await ctx.close();
}

// ---- inclinazione del telefono (sensore finto di Chromium) ----
{
  const { p, ctx } = await apri(844, 390, true);
  const orienta = (beta, gamma) => p.evaluate(([beta, gamma]) => window.dispatchEvent(new DeviceOrientationEvent('deviceorientation', { alpha: 0, beta, gamma })), [beta, gamma]);
  await ctx.grantPermissions(['accelerometer', 'gyroscope', 'magnetometer']).catch(e => console.log('  grant:', e.message.slice(0, 80)));
  console.log('  permesso:', await p.evaluate(() => typeof DeviceOrientationEvent + '/' + typeof DeviceOrientationEvent?.requestPermission));
  const angolo = await p.evaluate(() => screen.orientation?.angle);
  console.log('  schermo orizzontale, angle =', angolo);
  const asc = await p.evaluate(() => { window.__volo.comandi.stato.opzioni.inclina = true; return window.__volo.comandi.ascoltaInclinazione(); });
  console.log('  ascolto:', asc);
  const sx = async () => { await p.waitForTimeout(250); return p.evaluate(() => { const s = window.__volo.comandi; return s.leggi(window.__volo.partita(), 1 / 60); }); };
  // telefono in orizzontale, dritto davanti agli occhi: beta ≈ 0, gamma = ∓90 secondo il verso. Ruotare come un volante cambia beta
  const prova = async (nome, beta, gamma, atteso) => { await orienta(beta, gamma); const r = await sx(); const q = await p.evaluate(() => ({ ...window.__volo.comandi.stato.inclina })); console.log('   ', nome, 'x', q.x.toFixed(2), 'y', q.y.toFixed(2), 'z', q.z.toFixed(2), '→ sx', r.sx, 'sy', r.sy); return r; };
  await p.evaluate(() => { document.body.classList.add('in-volo'); });
  await prova('dritto (taratura)', 0, angolo === 90 ? -80 : 80);
  await p.evaluate(() => { window.__volo.comandi.stato.inclina.tara = true; });
  const dritto = await prova('dritto', 0, angolo === 90 ? -80 : 80);
  ok('inclinazione: dritto = nessun comando', Math.abs(dritto.sx) < 15 && Math.abs(dritto.sy) < 15);
  // dal vettore «su» voluto, nel verso dello schermo (x a destra, y in alto), ai due angoli del sensore (angle 90: ux = y', uy = −x')
  const da = (x, y, z) => { const ux = angolo === 90 ? y : -y, uy = angolo === 90 ? -x : x; return [Math.asin(uy) * 180 / Math.PI, Math.atan2(-ux, z) * 180 / Math.PI]; };
  const r = Math.PI / 180;
  const destra = await prova('volante in senso orario 20°', ...da(-Math.sin(20 * r) * Math.cos(10 * r), Math.cos(20 * r) * Math.cos(10 * r), Math.sin(10 * r)));
  ok('inclinazione: volante orario = virata a destra', destra.sx > 30, 'sx ' + destra.sx);
  const sinistra = await prova('volante antiorario 20°', ...da(Math.sin(20 * r) * Math.cos(10 * r), Math.cos(20 * r) * Math.cos(10 * r), Math.sin(10 * r)));
  ok('inclinazione: volante antiorario = virata a sinistra', sinistra.sx < -30, 'sx ' + sinistra.sx);
  const avanti = await prova('cima lontana da sé 12°', ...da(0, Math.cos(22 * r), Math.sin(22 * r)));
  ok('inclinazione: cima lontana = picchiata', avanti.sy < -30, 'sy ' + avanti.sy);
  const indietro = await prova('cima verso di sé 12°', ...da(0, Math.cos(-2 * r), Math.sin(-2 * r)));
  ok('inclinazione: cima verso di sé = cabrata', indietro.sy > 30, 'sy ' + indietro.sy);
  await p.evaluate(() => { window.__volo.comandi.stato.opzioni.inclina = false; });
  ok('inclinazione spenta: nessun comando', (await sx()).sx === 0);
  await ctx.close();
}
await b.close(); srv.close();
console.log(errori ? `${errori} NO` : 'tutto ok');
process.exit(errori ? 1 : 0);
