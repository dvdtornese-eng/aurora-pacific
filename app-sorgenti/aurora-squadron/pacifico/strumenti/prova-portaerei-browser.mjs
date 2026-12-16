// Prova nel browser della portaerei (regole 36): avvicinamento al ponte, palla e segnalatore, tocco e cavo, riarmo, catapulta e decollo.
// Stesso impianto di prova-atterraggio-browser.mjs (sito finto con l'accesso fatto, pilota automatico agganciato a comandi.leggi).
//   npx vite build --config app-sorgenti/aurora-squadron/pacifico/vite.config.js      (prima si compila il gioco)
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-portaerei-browser.mjs [W H]     il ciclo: da 1,4 km al cavo, riarmo, catapulta; foto in $FOTO (di base /tmp/portaerei)
// Modello: prova-nuovo-pilota-browser.mjs (sito finto con l'accesso fatto). Il pilota automatico si aggancia a
// `comandi.leggi` DOPO la lettura vera, quindi G e GEAR passano dal percorso vero (tasto, pulsante, pointerdown); lui
// governa solo lo stick e il freno. Foto in $FOTO (di base /tmp/atterraggio). Playwright: $PLAYWRIGHT.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = req(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const [W0, H0] = process.argv.slice(2);
const OUT = process.env.FOTO || '/tmp/portaerei'; fs.mkdirSync(OUT, { recursive: true });

// la carriera di prova (stessa logica del gioco, con un localStorage finto), una per aereo
const mem = new Map();
globalThis.localStorage = { getItem: k => (mem.has(k) ? mem.get(k) : null), setItem: (k, v) => { mem.set(k, String(v)); }, removeItem: k => { mem.delete(k); } };
const C = await import(path.join(PAC, 'src/carriera.js'));
const { VERSIONE_REGOLE } = await import(path.join(PAC, 'src/registro.js'));
const { AEREI_GIOCO } = await import(path.join(PAC, 'src/aerei/index.js'));
const { PISTA } = await import(path.join(PAC, 'src/sim/pista.js'));
const { AEREI } = await import(path.join(PAC, 'src/sim/aerei-dati.js'));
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

// apre il gioco in un formato, con l'aereo `id`; torna la pagina già in volo (modo 'volo')
async function apri(W, H, tocco, id, query = '') {
  carrieraServita = carrieraDi(id); const vera = carrieraServita;
  const ctx = await b.newContext({ viewport: { width: W, height: H }, hasTouch: tocco, isMobile: tocco, deviceScaleFactor: 1 });
  await ctx.addInitScript(([v, r]) => {
    localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', r); localStorage.setItem('aurora-pacifico:scuola', JSON.stringify({ fatte: [], visto: true })); localStorage.setItem('aurora-pacifico:scuola2', JSON.stringify({ fatte: [], visto: true }));   // (16/12) niente foglio della scuola sopra FLY
  }, [vera, REG]);
  const p = await ctx.newPage();
  p.on('pageerror', e => { console.error('[pageerror]', e.message); errori++; });
  p.on('console', m => { if (m.type() === 'error') console.error('[console.error]', m.text().slice(0, 160)); });
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&test=1&q=bassa&modalita=dogfight${query}`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 120000 });
  await p.waitForFunction(() => !document.body.classList.contains('apertura'), null, { timeout: 120000 });   // il caricamento con la barra ha un'uscita lenta: il menu si vede solo dopo
  await p.waitForTimeout(1500);
  if (await p.$('#foglio[aria-modal="true"]:not([hidden])')) { await p.keyboard.press('Escape'); await p.waitForTimeout(600); }
  await p.waitForSelector('#vai', { state: 'visible', timeout: 120000 });   // (16/12) il menu aspetta il caricamento della flotta
  await p.click('#vai');
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 120000 });
  await p.evaluate(() => { const s = window.__volo.partita(); s.vento = { vx: 4, vz: 0, forza: 4 }; s.cielo = Object.assign({}, s.cielo, { livello: 0 }); });   // (16/12) anche il livello del cielo è a caso (temporale = mare 0,9 e ponte che balla): fisso a sereno. (regole 65) il vento viene dal seme del cielo, a caso a ogni volo: la prova lo fissa (da ovest, 4 m/s)
  if (!tocco) { for (let i = 0; i < 3; i++) { await p.waitForTimeout(600); const v = await p.$('#clicca:not([hidden])'); if (!v) break; await p.mouse.click(W / 2, H / 2); } }
  return p;
}
// quanto sta sotto/sopra il suolo il fondo delle ruote dell'aereo disegnato (m, positivo = sopra), e l'assetto (rad)
const ruoteSuolo = p => p.evaluate(() => {
  const g = window.__scena.aereo, s = window.__volo.partita(); g.updateMatrixWorld(true);
  const car = g.getObjectByName('Carrello'); let mn = 1e9;
  car.traverse(m => { if (!m.isMesh || !m.geometry) return; m.geometry.computeBoundingBox(); const bb = m.geometry.boundingBox;
    for (const x of [bb.min.x, bb.max.x]) for (const y of [bb.min.y, bb.max.y]) for (const z of [bb.min.z, bb.max.z]) mn = Math.min(mn, m.localToWorld(g.position.clone().set(x, y, z)).y); });
  const e = g.rotation; return { sopra: +(mn - s.suolo).toFixed(2), beccheggio: +g.quaternion.x.toFixed(3) };
});
const stato = p => p.evaluate(() => { const s = window.__volo.partita(); return { carrello: s.carrello, man: s.carrelloMan, rulla: s.rulla, pista: s.pistaTerra, att: s.atterraggi, duri: s.atterraggiDuri, schianti: s.schianti, salute: s.salute, vel: +s.vel.toFixed(1), h: +(s.pos[1] - s.suolo).toFixed(1), passo: s.passo, mare: +(s.rotta.mare || 0).toFixed(2), vento: +s.vento.forza.toFixed(1), cielo: s.cielo ? s.cielo.livello : -1, psi: +s.rotta.psi.toFixed(2) }; });

// nella pagina: pilota automatico sul ponte (la stessa linea di strumenti/prova-portaerei.mjs: niente richiamata, si tiene la discesa)
const PAGINA = ([RUOTE]) => {
  const g = () => { const s = window.__volo.partita(), p = s.terreno.piste[4], dx = p.bx - p.ax, dz = p.bz - p.az, L = Math.hypot(dx, dz); return { s, p, ux: dx / L, uz: dz / L }; };
  window.__metti = (dist, lat, quota, vel) => {   // dist m prima del bordo di poppa, quota m sul ponte
    const { s, p, ux, uz } = g(), a = Math.atan2(-ux, -uz);
    s.pos = [p.ax - ux * dist - uz * lat, p.quota + RUOTE + quota, p.az - uz * dist + ux * lat];
    s.q = [Math.cos(a / 2), 0, Math.sin(a / 2), 0]; s.qv = s.q.slice(); s.rol = 0; s.dir = [ux, 0, uz]; s.vel = vel; s.invulnerabileFino = 1e9;
  };
  const ap = window.__ap = { fase: 'libero' };
  const L = window.__volo.comandi, orig = L.leggi.bind(L);
  L.leggi = (s, dt) => {
    const c = orig(s, dt);
    if (ap.fase === 'libero') return c;
    const { p, ux, uz } = g();
    if (ap.fase === 'avvicina') {
      const d = (p.ax - s.pos[0]) * ux + (p.az - s.pos[2]) * uz, lat = -(s.pos[0] - p.ax) * uz + (s.pos[2] - p.az) * ux, hc = s.pos[1] - (p.quota + RUOTE);
      const cl = (v, a, z) => Math.min(z, Math.max(a, v));
      const voluta = cl(-0.0612 + (Math.max(0, 0.0612 * (d + 66)) - hc) / 120, -0.14, 0.04);
      const rot = s.dir[0] * uz - s.dir[2] * ux, v2 = cl(0.004 * lat, -0.12, 0.12);   // (regole 38) la nave gira: rotta voluta verso la linea
      return { sx: cl(Math.round(150 * (rot - v2)), -60, 60), sy: cl(Math.round(100 * (voluta - s.dir[1])), -100, 100), b: c.b & 1024 };
    }
    if (ap.fase === 'ferma') return { sx: 0, sy: 0, b: 0 };
    if (ap.fase === 'decolla') return { sx: 0, sy: s.vel >= 38 ? 60 : 0, b: 2 };
    return c;
  };
};
const ruote = 1.5;

{
  const W = +(W0 || 844), H = +(H0 || 390), nome = `${W}x${H}`;
  const AEREO = process.env.AEREO || 'p51';
  const p = await apri(W, H, true, AEREO, '&debug');
  await p.evaluate(PAGINA, [AEREI[AEREO].ruote]);
  const foto = async (n) => { await p.screenshot({ path: `${OUT}/${nome}-${n}.png` }); };
  const info = await p.evaluate(() => { const s = window.__volo.partita(), q = s.terreno.piste[4]; return { n: s.terreno.piste.length, ponte: q.ponte, quota: q.quota, ax: q.ax, az: q.az, bx: q.bx, bz: q.bz }; });
  ok('il mondo ha la portaerei come quinta pista', info.n === 5 && info.ponte === 1, JSON.stringify(info));
  // ---- la nave da lontano e da vicino, a mano: la camera a 600 m, a 200 m e sul ponte ----
  await p.evaluate(() => { window.__ap.fase = 'libero'; });
  await p.evaluate(() => window.__metti(700, 150, 120, 70)); await p.waitForTimeout(1500); await foto('nave-lontana');
  await p.evaluate(() => window.__metti(220, 40, 40, 70)); await p.waitForTimeout(1500); await foto('nave-vicina');
  await p.evaluate(() => window.__volo.impostaVisuale('ala')); await p.evaluate(() => window.__metti(180, 0, 22, 62)); await p.waitForTimeout(1200); await foto('ala-avvicinamento');
  await p.evaluate(() => window.__volo.impostaVisuale('dietro'));
  // la palla (a sinistra della pista) e la nave dall'alto e di fianco: l'aereo teletrasportato, fermo il pilota automatico
  await p.evaluate(() => window.__metti(110, 24, 16, 62)); await p.waitForTimeout(1200); await foto('palla-da-dietro');
  await p.evaluate(() => window.__metti(60, 24, 6, 55)); await p.waitForTimeout(900); await foto('palla-vicina');
  await p.evaluate(() => window.__metti(-10, 12, 22, 45)); await p.waitForTimeout(1200); await foto('ponte-prua');
  // (regole 38) il personale di coperta e l'ascensore di dritta: foto a tre momenti del ciclo (30 s: aereo su, pozzo vuoto, di nuovo su)
  for (const n of ['1', '2', '3']) { await p.evaluate(() => window.__metti(70, 0, 38, 30)); await p.waitForTimeout(900); await foto('personale-ascensore-' + n); await p.waitForTimeout(8000); }
  // (16/12) la scorta (incrociatore e due cacciatorpediniere) e il personale da lontano, di giorno
  for (const [n, d, l, q] of [['scorta-a', 150, -260, 260], ['scorta-b', 150, 260, 260], ['personale-lontano', 700, 0, 90], ['personale-medio', 330, 20, 60]]) { await p.evaluate(a => window.__metti(...a), [d, l, q, 62]); await p.waitForTimeout(1200); await foto(n); }
  // (16/12) il personale di coperta da 60, 250 e 600 m: la cinepresa libera staccata dall'aereo (scena.cinepresa), puntata sugli aerei di prua
  for (const d of [60, 250, 600]) {
    await p.evaluate(dist => {
      const S = window.__scena, N = S.nave(), c = Math.cos(N.psi), n = Math.sin(N.psi), al = (X, Z) => [N.x + X * c + Z * n, N.z - X * n + Z * c];
      const [cx, cz] = al(-dist * 0.9, -60 + dist * 0.3), [tx, tz] = al(16, -72);
      S.cinepresa({ pos: [cx, N.q + 6 + dist * 0.25, cz], mira: [tx, N.q + 2, tz], fov: 40 });
    }, d);
    await p.waitForTimeout(700); await foto('personale-' + d + 'm');
  }
  // (regole 58) la manica a vento sull'isola (X 31, Z 4, 36 m sul ponte): da 35 m di lato, col vento di partenza da ovest 4 m/s
  await p.evaluate(() => {
    const S = window.__scena, N = S.nave(), c = Math.cos(N.psi), n = Math.sin(N.psi), al = (X, Z) => [N.x + X * c + Z * n, N.z - X * n + Z * c];
    const [cx, cz] = al(-45, 18), [tx, tz] = al(31, 4);
    S.cinepresa({ pos: [cx, N.q + 52, cz], mira: [tx, N.q + 36, tz], fov: 28 });
  });
  await p.waitForTimeout(700); await foto('manica-a-vento');
  await p.evaluate(() => window.__scena.cinepresa(null));
  // (regole 65) il traffico attorno alla nave: la cinepresa libera da poppa e in alto guarda la nave (circuito a 1600 m, avvicinamento
  // e partenza). SOLO=traffico fa solo questo, una foto ogni 8 s per 90 s (il ciclo è di 100 s); nel test normale una sola foto
  {
    const guarda = () => p.evaluate(() => {
      const S = window.__scena, N = S.nave(), c = Math.cos(N.psi), n = Math.sin(N.psi), al = (X, Z) => [N.x + X * c + Z * n, N.z - X * n + Z * c];
      const [cx, cz] = al(-300, 520), [tx, tz] = al(0, 40);
      S.cinepresa({ pos: [cx, N.q + 140, cz], mira: [tx, N.q + 40, tz], fov: 62 });
    });
    await p.evaluate(() => window.__metti(700, 150, 120, 70));
    if (process.env.SOLO === 'traffico') {
      for (let k = 0; k < 12; k++) { await guarda(); await p.waitForTimeout(k % 2 ? 7000 : 3000);
        // a ogni foto dispari la cinepresa va vicino a un aereo del traffico (di preferenza chi atterra o parte)
        if (k % 2 === 0) await p.evaluate(() => { const T = window.__traffico || [], a = T.find(x => x[0] === 7010) || T.find(x => x[0] === 7011) || T[0]; if (!a) return; { const P = window.__volo.partita(); P.invulnerabileFino = 1e9; P.pos = [a[1] + 55, a[2] + 14, a[3] + 40]; P.vel = 0.1; } window.__scena.cinepresa({ pos: [a[1] + 55, a[2] + 14, a[3] + 40], mira: [a[1], a[2], a[3]], fov: 40 }); }), await p.waitForTimeout(600); await foto('traffico-' + String(k + 1).padStart(2, '0')); }
      await b.close(); process.exit(0);
    }
    await guarda(); await p.waitForTimeout(1500); await foto('traffico'); await p.evaluate(() => window.__scena.cinepresa(null));
  }
  // (regole 65) la barricata alzata per un guasto (gancio che non scende): rete di traverso al ponte, vista da poppa
  await p.evaluate(() => { window.__volo.partita().guasto = 1; });
  await p.evaluate(() => {
    const S = window.__scena, N = S.nave(), c = Math.cos(N.psi), n = Math.sin(N.psi), al = (X, Z) => [N.x + X * c + Z * n, N.z - X * n + Z * c];
    const [cx, cz] = al(-70, 30), [tx, tz] = al(-13, 4);   // da babordo e in alto: la rete di traverso al ponte, a 122 m da poppa
    S.cinepresa({ pos: [cx, N.q + 25, cz], mira: [tx, N.q + 2, tz], fov: 50 });
  });
  await p.waitForTimeout(1200);
  await foto('barricata');
  await p.evaluate(() => { window.__volo.partita().guasto = 0; window.__scena.cinepresa(null); });
  // (regole 63) il mare mosso: vento forte, la nave beccheggia; foto del ponte di lato da 120 m, e di notte l'LSO con la palla
  await p.evaluate(() => { const s = window.__volo.partita(); s.vento = { vx: 9, vz: 0, forza: 9 }; });
  await p.waitForTimeout(2500);
  await p.evaluate(() => {
    const S = window.__scena, N = S.nave(), c = Math.cos(N.psi), n = Math.sin(N.psi), al = (X, Z) => [N.x + X * c + Z * n, N.z - X * n + Z * c];
    const [cx, cz] = al(150, 20), [tx, tz] = al(0, 0);
    S.cinepresa({ pos: [cx, N.q + 12, cz], mira: [tx, N.q + 4, tz], fov: 45 });
  });
  await p.waitForTimeout(1500); await foto('mare-mosso-a');
  await p.waitForTimeout(3000); await foto('mare-mosso-b');
  // (regole 65) la prua nel mare grosso: spruzzi e fili d'acqua dagli spigoli, da 120 m davanti e di lato, a 6 m sull'acqua
  for (let k = 0; k < 3; k++) {
    await p.evaluate(() => {
      const S = window.__scena, N = S.nave(), c = Math.cos(N.psi), n = Math.sin(N.psi), al = (X, Z) => [N.x + X * c + Z * n, N.z - X * n + Z * c];
      const [cx, cz] = al(60, -200), [tx, tz] = al(0, -140);
      S.cinepresa({ pos: [cx, 7, cz], mira: [tx, 8, tz], fov: 55 });
    });
    await p.waitForTimeout(k ? 2500 : 4000); await foto('prua-mare-' + (k + 1));
  }
  await p.evaluate(() => window.__scena.cinepresa(null));
  // (16/12) la scia di poppa, le onde lungo la fiancata e la scorta in formazione: tre viste dall'alto e da lontano, con la cinepresa libera
  for (const [n, X, Z, q, tX, tZ, fov] of [['scia-poppa', 90, 420, 130, 0, 330, 60], ['fiancata', 150, -20, 45, 20, -20, 55], ['scorta-formazione', 2200, 1800, 900, 0, 0, 70], ['scorta-vicina', 1500, -900, 120, 950, -250, 55]]) {
    await p.evaluate(a => {
      const [X, Z, q, tX, tZ, fov] = a, S = window.__scena, N = S.nave(), c = Math.cos(N.psi), s = Math.sin(N.psi), al = (x, z) => [N.x + x * c + z * s, N.z - x * s + z * c];
      const [cx, cz] = al(X, Z), [mx, mz] = al(tX, tZ);
      S.cinepresa({ pos: [cx, q, cz], mira: [mx, 5, mz], fov });
    }, [X, Z, q, tX, tZ, fov]);
    await p.waitForTimeout(2500); await foto(n);
  }
  await p.evaluate(() => window.__scena.cinepresa(null));
  // (16/12) di notte: le luci del ponte (ora 22 forzata col meteo di debug), da 1,5 km, da 250 m e sul ponte
  await p.evaluate(() => window.__meteo.reimposta(1, { ora: 22 })); await p.waitForTimeout(800);
  for (const [n, d, l, q] of [['notte-lontana', 1500, 0, 160], ['notte-finale', 250, 0, 22], ['notte-ponte', 40, 0, 14]]) { await p.evaluate(a => window.__metti(...a), [d, l, q, 62]); await p.waitForTimeout(1200); await foto(n); }
  // (16/12) il segnalatore con le palette luminose, di notte: la cinepresa dietro e a sinistra della piattaforma, il giocatore in finale che arriva basso (wave off)
  await p.evaluate(() => window.__metti(180, 0, 12, 62)); await p.waitForTimeout(800);
  await p.evaluate(() => {
    const S = window.__scena, N = S.nave(), c = Math.cos(N.psi), s = Math.sin(N.psi), al = (x, z) => [N.x + x * c + z * s, N.z - x * s + z * c];
    const [cx, cz] = al(-27, 82), [mx, mz] = al(-28.7, 65);
    S.cinepresa({ pos: [cx, N.q + 2.6, cz], mira: [mx, N.q + 1.6, mz], fov: 32 });
  });
  await p.waitForTimeout(1200); await foto('notte-palette'); await p.evaluate(() => window.__scena.cinepresa(null));
  await p.evaluate(() => window.__meteo.reimposta(1, {}));
  if (process.env.VISTE) {   // di fianco, a una cinquantina di metri sul mare dai due lati: il ponte con gli aerei parcheggiati e l'isola
    for (const [lat, n] of [[-90, 'fianco-a'], [90, 'fianco-b']]) {
      await p.evaluate(l => window.__metti(-70, l, 36, 40), lat); await p.waitForTimeout(1500); await foto(n);
    }
  }
  // gli aerei sul ponte di prua: le istanze con una copia dentro il riquadro della nave (±130 m, a 24-27 m sul mare)
  await p.evaluate(() => window.__metti(220, 40, 40, 70)); await p.waitForTimeout(1200);   // vicino alla nave: lontano le istanze si tolgono (ritaglio)
  const sulPonte = await p.evaluate(() => {
    const C = window.__volo.partita().terreno.piste[4], x0 = (C.ax + C.bx) / 2, z0 = (C.az + C.bz) / 2, out = [];
    window.__scena.scena.traverse(o => {
      if (!o.isInstancedMesh || o.count > 4 || o.count < 1) return;
      const m = new o.matrix.constructor(); for (let i = 0; i < o.count; i++) { o.getMatrixAt(i, m); const e = m.elements; if (Math.hypot(e[12] - x0, e[14] - z0) < 170 && e[13] > 20 && e[13] < 40) out.push([+e[12].toFixed(0), +e[13].toFixed(1), +e[14].toFixed(0)]); }
    });
    return out;
  });
  ok('almeno 3 aerei parcheggiati sul ponte di prua', sulPonte.length >= 3, JSON.stringify(sulPonte));
  // ---- il ciclo: avvicinamento da 1,4 km, tocco, cavo, riarmo, catapulta, decollo ----
  await p.evaluate(() => { const s = window.__volo.partita(); s.carrelloMan = 0; s.carrelloTasto = 0; window.__metti(1400, 0, 0.0612 * 1466 + 4, 62); s.salute = 40; s.guastoDeciso = 1; window.__ap.fase = 'avvicina'; });
  // (16/12) il ciclo vero parte con il vento di partenza (4 m/s): le foto del mare mosso l'avevano lasciato a 9 (mare 0,9, ponte che balla), e la prova falliva a caso
  await p.evaluate(() => { window.__volo.partita().vento = { vx: 4, vz: 0, forza: 4 }; });
  let contoFoto = false, catFoto = 0, s = await stato(p), fase = 'avvicina', scatti = 0, tocco = false, ferma = false, riarmato = false, decollo = false;
  const radioVista = new Set();
  const lim = Date.now() + 6 * 60000;
  while (Date.now() < lim) {
    await p.waitForTimeout(400); s = await stato(p);
    for (const r of await p.evaluate(() => [...document.querySelectorAll('#radio p')].map(e => e.textContent))) radioVista.add(r);
    const d = await p.evaluate(() => { const g = window.__volo.partita(), q = g.terreno.piste[4], dx = q.bx - q.ax, dz = q.bz - q.az, L = Math.hypot(dx, dz); return Math.round(((q.ax - g.pos[0]) * dx + (q.az - g.pos[2]) * dz) / L); });
    if (fase === 'avvicina' && !s.rulla && d < 700 && d > 0 && scatti < 6 && s.passo % 7 === 0) { scatti++; await foto(`final-${String(scatti).padStart(2, '0')}`); }
    if (fase === 'avvicina' && s.rulla) { fase = 'ferma'; tocco = true; await foto('tocco'); await p.waitForTimeout(300); await foto('cavo'); await p.evaluate(() => { window.__ap.fase = 'ferma'; }); }
    if (fase === 'ferma' && s.vel < 0.5 && !ferma) { ferma = true; await foto('fermo'); await p.evaluate(() => window.__volo.impostaVisuale('ala')); await p.waitForTimeout(500); await foto('fermo-ala'); await p.evaluate(() => window.__volo.impostaVisuale('dietro')); }
    if (fase === 'ferma' && s.salute === 100) { fase = 'decolla'; riarmato = true; await foto('riarmato'); await p.evaluate(() => { window.__ap.fase = 'decolla'; }); }
    if (fase === 'decolla' && !contoFoto && await p.evaluate(() => window.__volo.partita().cataConto > 88)) { contoFoto = true; await foto('conto-catapulta'); }
    if (fase === 'decolla' && catFoto < 3 && await p.evaluate(() => window.__volo.partita().cata)) { catFoto++; await foto('catapulta-' + catFoto); }
    if (fase === 'decolla' && !s.rulla) { fase = 'sali'; decollo = true; await foto('decollo'); await p.waitForTimeout(800); await foto('decollo-2'); break; }
    if (s.schianti) { ok('nessuno schianto nel ciclo', false, JSON.stringify(s)); break; }
  }
  s = await stato(p);
  ok('tocco sul ponte, un atterraggio contato', tocco && s.att === 1 && s.duri === 0, JSON.stringify(s));
  ok('fermo sul ponte (cavo)', ferma);
  ok('riarmato e col pieno: salute 40 → 100', riarmato);
  ok('catapulta e decollo dal ponte', decollo);
  ok('foto della catapulta scattate (navetta e vapore)', catFoto > 0, 'foto ' + catFoto);
  ok('nessuno schianto in tutto il ciclo', s.schianti === 0, JSON.stringify(s));
  console.log('  radio vista:', JSON.stringify([...radioVista]).slice(0, 700));
}
await b.close(); srv.close();
console.log(errori ? `\n${errori} controlli falliti` : '\ntutto ok');
process.exit(errori ? 1 : 0);
