// Prova nel browser dell'HANGAR 3D (18/12, Davide: «l'hangar non è un menu di Windows, l'hangar è un hangar 3D con l'aereo che cambia quando lo cambi»).
// Per ogni formato (iPhone in piedi e di lato, iPad in piedi e di lato, Mac; tocco dove c'è) apre il garage dal menu, nel Dogfight, e controlla:
//   · la scena 3D è accesa (scena.hangarDentro) e ci sono dentro l'edificio Meshy (molte mesh) e l'aereo; nessun errore in console;
//   · il posto libero è la parte grande dello schermo e il quadro non è nero né piatto (pixel del #garage-posto, con sharp);
//   · il pulsante FLY resta in vista, anche se la piastra scorre;
//   · nel Dogfight NESSUN tasto del carico (razzi e bombe sono un'eccezione: Davide, «nel dogfight non c'è niente»);
//   · la camera fa un giro completo senza mai un fotogramma piatto (non attraversa muri né scaffali);
//   · cambiando aereo la scena resta accesa e il nome cambia; la vernice scelta si vede (materiali con la tinta) e si ricorda;
//   · si chiude l'hangar, si va in volo e il mondo si disegna di nuovo (non nero).
// Foto in $FOTO (di base /tmp/hangar3d). SOLO=iphone,iphoneLato,ipad,ipadLato,mac per scegliere i formati.
//   npx vite build --config app-sorgenti/aurora-squadron/pacifico/vite.config.js      (prima si compila il gioco)
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-hangar3d-browser.mjs
// Modello: prova-hangar-browser.mjs (sito finto con l'accesso fatto). Playwright: $PLAYWRIGHT. WebKit vero: solo nel workflow [DA VERIFICARE su Safari].
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
import sharp from 'sharp';
const req = createRequire(import.meta.url); const { chromium } = req(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const MISS = process.env.MISSIONE || 'convoy';
const OUT = process.env.FOTO || '/tmp/hangar3d'; fs.mkdirSync(OUT, { recursive: true });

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



const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--autoplay-policy=no-user-gesture-required'] });
async function apri(W, H, tocco, modalita = 'dogfight') {
  carrieraServita = carrieraDi('p51'); const vera = carrieraServita;
  const ctx = await b.newContext({ viewport: { width: W, height: H }, hasTouch: tocco, isMobile: tocco, deviceScaleFactor: 1 });
  await ctx.addInitScript(([v, r]) => {
    if (sessionStorage.getItem('pronto')) return; sessionStorage.setItem('pronto', '1');
    localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', r);
    localStorage.setItem('aurora-pacifico:scuola2', JSON.stringify({ fatte: [], visto: true }));
  }, [vera, REG]);
  const p = await ctx.newPage();
  p.on('pageerror', e => console.error('[pageerror]', e.message, (e.stack || '').split('\n').slice(0, 4).join(' | ')));
  p.on('console', m => { if (m.type() === 'error') console.error('[console.error]', m.text().slice(0, 200)); });
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&q=${process.env.Q || 'media'}&modalita=${modalita}`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 120000 });
  await p.waitForTimeout(1500);
  if (await p.evaluate(() => window.__volo.menu.aperto())) { await p.evaluate(() => window.__volo.menu.chiudi()); await p.waitForTimeout(500); }
  return p;
}
const FORMATI = { iphone: [390, 844, true], iphoneLato: [844, 390, true], ipad: [820, 1180, true], ipadLato: [1180, 820, true], mac: [1280, 720, false] };
let errori = 0;
const ok = (nome, si, d = '') => { console.log(`${si ? 'ok  ' : 'NO  '} ${nome}${d ? '  ' + d : ''}`); if (!si) errori++; };
// luminosità media e variazione dei pixel di un rettangolo della pagina
async function pixel(p, r) {
  const png = await p.screenshot({ clip: { x: r.x, y: r.y, width: r.width, height: r.height } });
  const { data, info } = await sharp(png).greyscale().raw().toBuffer({ resolveWithObject: true });
  let somma = 0; for (const v of data) somma += v;
  const media = somma / data.length; let q = 0; for (const v of data) q += (v - media) ** 2;
  return { media, dev: Math.sqrt(q / data.length), w: info.width, h: info.height };
}
// il quadro è vivo (né nero né piatto): si riprova qualche volta, perché con la grafica software (swiftshader) la foto può cadere su un fotogramma non ancora composto
async function vivo(p, r) {
  let x;
  for (let i = 0; i < 5; i++) { x = await pixel(p, r); if (x.media > 25 && x.dev > 14) break; await p.waitForTimeout(500); }
  return x;
}
// una foto del quadro: se il fotogramma è vuoto (la cattura di Chromium con grafica software ogni tanto lo prende a metà) si rifà
async function foto(p, file, clip) {
  for (let i = 0; i < 6; i++) {
    const png = await p.screenshot(clip ? { clip } : {});
    const { data } = await sharp(png).greyscale().raw().toBuffer({ resolveWithObject: true });
    let sm = 0; for (const v of data) sm += v; const m = sm / data.length; let q = 0; for (const v of data) q += (v - m) ** 2;
    if (Math.sqrt(q / data.length) > 14 || i === 5) { fs.writeFileSync(file, png); return; }
    await p.waitForTimeout(400);
  }
}
const scelti = (process.env.SOLO || 'iphone,iphoneLato,ipad,ipadLato,mac').split(',');
for (const nome of scelti) {
  const [W, H, t] = FORMATI[nome];
  console.log(`--- ${nome} ${W}x${H}${t ? ' (tocco)' : ''}`);
  const p = await apri(W, H, t, 'dogfight');
  const err = []; p.on('pageerror', e => err.push(e.message)); p.on('console', m => { if (m.type() === 'error') err.push(m.text().slice(0, 120)); });
  await p.evaluate(() => window.__volo.menu.apriGarage({ tipo: 'menu' }));
  await p.waitForFunction(() => window.__volo.scena().hangarDentro(), null, { timeout: 20000 }).catch(() => {});
  // l'edificio Meshy arriva dal file: si aspetta che ci siano le sue mesh
  const conta = () => p.evaluate(() => { const sc = window.__volo.scena().hangarScena(); let m = 0; sc && sc.traverse(o => { if (o.isMesh) m++; }); return m; });
  for (let i = 0; i < 40 && (await conta()) < 30; i++) await p.waitForTimeout(500);
  await p.waitForTimeout(2500);
  ok('la scena 3D dell\'hangar è accesa', await p.evaluate(() => window.__volo.scena().hangarDentro()));
  const mesh = await conta();
  ok('dentro ci sono l\'edificio Meshy e l\'aereo (molte mesh nella scena dell\'hangar)', mesh >= 30, `${mesh} mesh`);
  const posto = await p.evaluate(() => { const r = document.getElementById('garage-posto').getBoundingClientRect(); return { x: r.x, y: r.y, width: r.width, height: r.height }; });
  const quota = posto.width * posto.height / (W * H);
  ok('il posto libero è la parte grande dello schermo (≥ 28%)', quota >= 0.28, `${(quota * 100).toFixed(0)}%`);
  const px = await vivo(p, posto);
  ok('il quadro dell\'hangar non è nero né piatto', px.media > 25 && px.dev > 14, `luce ${px.media.toFixed(0)}, variazione ${px.dev.toFixed(0)}`);
  const via = await p.evaluate(() => { const r = document.getElementById('g-via').getBoundingClientRect(); return { su: r.top, giu: r.bottom }; });
  ok('il pulsante FLY resta in vista', via.su >= 0 && via.giu <= H + 1, `${via.su.toFixed(0)}–${via.giu.toFixed(0)} su ${H}`);
  const chip = await p.evaluate(() => { const e = document.getElementById('g-carichi'); return !e || e.hidden || getComputedStyle(e).display === 'none' ? 0 : e.querySelectorAll('button').length; });
  ok('nel Dogfight nessun tasto del carico (razzi e bombe solo dove la partita li prevede)', chip === 0, `${chip} tasti`);
  const vern = await p.evaluate(() => document.querySelectorAll('#g-livree .g-vernice').length);
  ok('la vernice si sceglie lì: campioni di colore nell\'hangar', vern >= 4, `${vern} campioni`);
  await foto(p, `${OUT}/${nome}-1-hangar.png`);

  // il giro completo della camera (passi di 0,03 rad, più di 360°): non deve mai attraversare un muro, uno scaffale o l'ufficio dell'edificio. Era un difetto vero:
  // con la camera all'80% della sala, una volta per giro (ogni 41 s) lo schermo diventava piatto per 3 fotogrammi. Si leggono i pixel del canvas WebGL dentro la pagina
  await p.evaluate(() => {
    window.__piatti = [];
    const cv = document.getElementById('mondo'), gl = cv.getContext('webgl2') || cv.getContext('webgl'), buf = new Uint8Array(4);
    const passo = () => {
      const W = gl.drawingBufferWidth, H = gl.drawingBufferHeight, v = [];
      for (let i = 1; i <= 6; i++) for (let j = 1; j <= 6; j++) { gl.readPixels(Math.floor(W * i / 7), Math.floor(H * (0.12 + 0.4 * j / 7)), 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, buf); v.push(buf[0] + buf[1] + buf[2]); }
      const m = v.reduce((a, b) => a + b, 0) / v.length, sd = Math.sqrt(v.reduce((a, b) => a + (b - m) ** 2, 0) / v.length);
      if (sd < 6) window.__piatti.push(+window.__volo.scena().vetrinaAngolo().toFixed(2));
      requestAnimationFrame(passo);
    };
    requestAnimationFrame(passo);
    window.__volo.scena().vetrinaGiro(false);
  });
  for (let k = 0; k < 220; k++) { await p.evaluate(() => window.__volo.scena().vetrinaOrbita(0.03)); await p.waitForTimeout(110); }
  const piatti = await p.evaluate(() => window.__piatti);
  ok('giro completo della camera: mai un fotogramma piatto (la camera non attraversa muri né scaffali)', piatti.length === 0, piatti.length ? `angoli ${[...new Set(piatti)].slice(0, 6).join(' ')}` : '');

  // la vernice: toccandone una l'aereo nella sala prende la tinta e la scelta si ricorda
  const tinte = () => p.evaluate(() => { const sc = window.__volo.scena().hangarScena(); let n = 0; sc && sc.traverse(o => { if (o.isMesh && [].concat(o.material).some(x => x && x.userData && x.userData.livrea)) n++; }); return n; });
  const prima = await tinte();
  await p.evaluate(() => document.querySelector('#g-livree .g-vernice[data-id="notte"]:not(:disabled), #g-livree .g-vernice[data-id="mare"]:not(:disabled)').click());
  await p.waitForTimeout(800);
  const dopo = await tinte();
  const salvata = await p.evaluate(() => JSON.parse(localStorage.getItem('aurora-pacifico:hangar') || '{}').livrea);
  ok('una vernice toccata tinge l\'aereo nella sala e si ricorda', prima === 0 && dopo > 0 && salvata && salvata !== 'std', `tinte ${prima}→${dopo}, salvata ${salvata}`);
  await foto(p, `${OUT}/${nome}-2-vernice.png`);
  await p.evaluate(() => document.querySelector('#g-livree .g-vernice[data-id="std"]').click());

  // il cambio d'aereo: la scena resta accesa, il nome cambia, quello nuovo entra
  const nome0 = await p.textContent('#g-nome');
  await p.evaluate(() => document.querySelector('.g-giro[data-verso="1"]').click());
  await p.waitForTimeout(250); await foto(p, `${OUT}/${nome}-3-esce.png`);
  await p.waitForTimeout(500); await foto(p, `${OUT}/${nome}-4-entra.png`);
  await p.waitForTimeout(2200);
  const nome1 = await p.textContent('#g-nome');
  ok('cambiando aereo la scena resta accesa e il nome cambia', await p.evaluate(() => window.__volo.scena().hangarDentro()) && nome1 !== nome0, `${nome0} → ${nome1}`);
  const px2 = await vivo(p, posto);
  ok('il nuovo aereo è entrato: il quadro non è nero', px2.media > 25 && px2.dev > 14, `luce ${px2.media.toFixed(0)}, variazione ${px2.dev.toFixed(0)}`);
  await foto(p, `${OUT}/${nome}-5-nuovo.png`);

  // si esce dall'hangar e si vola: la scena del mondo torna e non è nera
  await p.evaluate(() => document.getElementById('g-via').click());   // FLY · DOGFIGHT: chiude l'hangar e parte
  await p.waitForTimeout(1200);
  ok('chiuso l\'hangar la scena 3D si spegne', !(await p.evaluate(() => window.__volo.scena().hangarDentro())));
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 30000 }).catch(() => {});
  await p.waitForTimeout(3500);
  ok('si va in volo dopo l\'hangar', (await p.evaluate(() => window.__volo.modo())) === 'volo');
  const pv = await vivo(p, { x: 0, y: 0, width: W, height: H });
  ok('in volo il mondo si disegna (non nero, non piatto)', pv.media > 25 && pv.dev > 14, `luce ${pv.media.toFixed(0)}, variazione ${pv.dev.toFixed(0)}`);
  await foto(p, `${OUT}/${nome}-6-volo.png`);
  ok('nessun errore in console', err.length === 0, err.slice(0, 2).join(' | '));
  await p.context().close();
}
await b.close(); srv.close();
console.log(errori ? `\n${errori} controlli falliti` : '\ntutto ok');
process.exit(errori ? 1 : 0);
