#!/usr/bin/env node
// La pagina che ospita il gioco, provata senza Godot (pochi secondi): un motore finto controlla che motore, gioco e pacchetti arrivino
// interi, con le stesse regole di sicurezza di tornil.it e con una linea che cade.
//   node godot/strumenti/web/prova-pagina.mjs [--motore webkit]
// Uscita: 0 tutto bene, 1 almeno un difetto. Playwright: quello del computer, oppure PLAYWRIGHT=<percorso>.
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import http from 'node:http';
import zlib from 'node:zlib';
import crypto from 'node:crypto';
import { createRequire } from 'node:module';
import { execFileSync, spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const QUI = path.dirname(fileURLToPath(import.meta.url));
const richiedi = createRequire(import.meta.url);
const playwright = richiedi(process.env.PLAYWRIGHT || 'playwright');
const MOTORE = process.argv.includes('--motore') ? process.argv[process.argv.indexOf('--motore') + 1] : 'chromium';
const LAVORO = fs.mkdtempSync(path.join(os.tmpdir(), 'pagina-'));
const ESPORTATO = path.join(LAVORO, 'esportato'), SITO = path.join(LAVORO, 'sito');
let guai = 0;
const prova = (nome, va, dettaglio = '') => { console.log(`${va ? '  ok ' : '  NO '} ${nome}${dettaglio ? ' · ' + dettaglio : ''}`); if (!va) guai++; };

// ---------------------------------------------------------------- un'esportazione finta: dati a caso (non si comprimono) e un motore che li conta
fs.mkdirSync(path.join(ESPORTATO, 'pacchetti'), { recursive: true });
const dati = { 'index.wasm': crypto.randomBytes(7e6), 'index.pck': crypto.randomBytes(13e6), 'pacchetti/aerei-f4f.pck': crypto.randomBytes(7e6) };
for (const [f, b] of Object.entries(dati)) fs.writeFileSync(path.join(ESPORTATO, f), b);
fs.writeFileSync(path.join(ESPORTATO, 'index.html'), '<script>\nconst GODOT_CONFIG = {"args":[],"executable":"index","fileSizes":{},"canvasResizePolicy":2};\n</script>');
fs.writeFileSync(path.join(ESPORTATO, 'index.audio.worklet.js'), '');
fs.writeFileSync(path.join(ESPORTATO, 'index.js'), `
class Engine {
	static getMissingFeatures() { return []; }
	constructor(c) { this.c = c; window.__config = c; window.__fs = {}; }
	copyToFS(via, dati) { if (dati) window.__fs[via] = dati; else delete window.__fs[via]; }
	async conta(b) { const h = await crypto.subtle.digest('SHA-256', b); return b.byteLength + ':' + [...new Uint8Array(h)].map((x) => x.toString(16).padStart(2, '0')).join(''); }
	async init(exe) { this.m = await this.conta(await (await fetch(exe + '.wasm')).arrayBuffer()); }
	async preloadFile(dati, via) { this.via = via; this.g = await this.conta(dati); }
	async start(c) {
		window.__argomenti = c.args;
		if (window.__trattieni) { window.auroraPagina.preparo(0.5); await window.__trattieni; }
		window.__arrivati = { 'index.wasm': this.m, [this.via]: this.g };
		new AudioContext();
		this.c.onPrint('SCENA menu');
	}
	copiaVera(path, buffer) { FS.writeFile(path,new Uint8Array(buffer)); }
}`);
execFileSync(process.execPath, [path.join(QUI, 'impacchetta.mjs'), '--da', ESPORTATO, '--in', SITO, '--versione', 'prova'], { stdio: 'inherit' });
// un pacchetto troppo pesante, o di un tipo a cui nessuno ha messo un tetto, non si pubblica
for (const [nome, byte] of [['navi-pesante', 9.2e6], ['mistero', 1000]]) {
	const f = path.join(ESPORTATO, 'pacchetti', nome + '.pck');
	fs.writeFileSync(f, crypto.randomBytes(byte));
	const r = spawnSync(process.execPath, [path.join(QUI, 'impacchetta.mjs'), '--da', ESPORTATO, '--in', SITO + '-pesante'], { encoding: 'utf8' });
	prova(`il peso si controlla: «${nome}» ferma la pubblicazione`, r.status === 1 && r.stderr.includes('PESO: FAIL') && r.stderr.includes(nome));
	fs.rmSync(f); fs.rmSync(SITO + '-pesante', { recursive: true, force: true });
}

// ---------------------------------------------------------------- il sito finto: le regole di sicurezza di gate.php per le app Godot
const CSP = "default-src 'self'; script-src 'self' 'wasm-unsafe-eval'; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob:; media-src 'self' blob:; "
  + "font-src 'self' data:; connect-src 'self' blob:; worker-src 'self' blob:; object-src 'none'; base-uri 'self'; form-action 'self'; frame-ancestors 'self'";
const TIPI = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8', '.css': 'text/css; charset=utf-8', '.png': 'image/png', '.webmanifest': 'application/manifest+json' };
let chiesti = [], guastaLinea = false, senzaAccesso = false, spariti = false;
const rotti = new Set();
const servitore = http.createServer((rq, rs) => {
  const via = decodeURIComponent(rq.url.split('?')[0]);
  if (senzaAccesso && via.includes('/pezzi/')) { rs.writeHead(302, { Location: '/?torna=x' }); rs.end(); return; }
  if (via === '/gioco/apri-brotli') { const parti = []; rq.on('data', (b) => parti.push(b)).on('end', () => rs.end(zlib.brotliDecompressSync(Buffer.concat(parti)))); return; }
  if (via === '/') { rs.writeHead(200, { 'Content-Type': 'text/html' }); rs.end('<h1>ingresso</h1>'); return; }
  if (spariti && via.includes('/pezzi/aerei-f4f')) { rs.writeHead(404); rs.end(); return; }
  const f = path.join(SITO, via === '/gioco/' ? 'index.html' : via.replace(/^\/gioco\//, ''));
  if (!via.startsWith('/gioco/') || !fs.existsSync(f)) { rs.writeHead(404); rs.end(); return; }
  if (via.includes('/pezzi/')) chiesti.push(path.basename(via));
  const b = fs.readFileSync(f), testa = { 'Content-Type': TIPI[path.extname(f)] || 'application/octet-stream', 'Content-Length': b.length };
  if (path.extname(f) === '.html') testa['Content-Security-Policy'] = CSP;
  // linea che cade: ogni pezzo dispari la prima volta si ferma a metà, il primo del motore risponde con un errore
  if (guastaLinea && via.includes('/pezzi/') && !rotti.has(via)) {
    rotti.add(via);
    if (/motore-.*-00/.test(via)) { rs.writeHead(503); rs.end(); return; }
    if (/-0[13]\.bin$/.test(via)) { rs.writeHead(200, testa); rs.write(b.subarray(0, b.length >> 1)); setTimeout(() => rs.destroy(), 60); return; }
  }
  rs.writeHead(200, testa); rs.end(b);
});
await new Promise((r) => servitore.listen(0, '127.0.0.1', r));
const URL_GIOCO = `http://127.0.0.1:${servitore.address().port}/gioco/`;

// un profilo vero su disco, non una finestra anonima: Safari in anonimo non tiene niente tra una pagina e l'altra
let quanti = 0;
const nuovo = (altro = {}) => playwright[MOTORE].launchPersistentContext(path.join(LAVORO, `profilo-${quanti++}`), { viewport: { width: 844, height: 390 }, hasTouch: true, deviceScaleFactor: 3, locale: 'it-IT', ...altro });
const sha = (b) => b.length + ':' + crypto.createHash('sha256').update(b).digest('hex');
const interi = (p) => p.evaluate(() => window.__arrivati);

try {
  const contesto = await nuovo();
  const p = await contesto.newPage();
  const diario = [];
  p.on('console', (m) => { if (m.type() === 'error') diario.push(m.text()); if (/non tenuto/.test(m.text())) console.log('      ' + m.text()); });
  p.on('pageerror', (e) => diario.push(e.message));
  guastaLinea = true;
  await p.goto(URL_GIOCO);
  await p.waitForFunction(() => window.__arrivati, null, { timeout: 40000 });
  let a = await interi(p);
  prova('motore e gioco arrivano interi anche se la linea cade', a['index.wasm'] === sha(dati['index.wasm']) && a['index.pck'] === sha(dati['index.pck']));
  prova('il gioco parte dal suo file', (await p.evaluate(() => window.__argomenti)).join(' ') === '--main-pack index.pck');
  prova('la schermata di attesa se ne va', await p.waitForSelector('#attesa', { state: 'detached', timeout: 5000 }).then(() => true, () => false));
  const sopra = await p.evaluate(() => document.elementFromPoint(100, 60).id);
  prova('sopra il gioco non resta niente che rubi i tocchi', sopra === 'canvas', sopra);
  prova('densità limitata a 2 su uno schermo da 3', await p.evaluate(() => window.devicePixelRatio) === 2);
  const m = await p.evaluate(() => window.auroraPagina.margini());
  // 0x8E4F PROVOKING_VERTEX, 0x8E4D il primo; -1 = questo browser non ha l'estensione
  const primo = await p.evaluate(() => { const g = document.querySelector('canvas').getContext('webgl2'); return !g ? 'niente webgl2' : (g.getExtension('WEBGL_provoking_vertex') ? g.getParameter(0x8E4F) : -1); });
  prova('gli shader «flat» leggono il primo vertice, come le schede Apple', primo === 0x8E4D || primo === -1 || primo === 'niente webgl2', String(primo));
  prova('margini della tacca leggibili', ['sinistra', 'alto', 'destra', 'basso'].every((k) => typeof m[k] === 'number'), JSON.stringify(m));
  prova('regole di sicurezza rispettate', !diario.some((d) => /Content Security Policy|Refused/i.test(d)), diario.filter((d) => /Content Security|Refused/i.test(d)).join(' | '));

  const elenco = JSON.parse(await p.evaluate(() => window.auroraPagina.pacchetti()));
  prova('elenco dei pacchetti', elenco['aerei-f4f'] && elenco['aerei-f4f'].disco === 7e6);
  await p.evaluate(() => { window.auroraPagina.chiediPacchetto('aerei-f4f'); window.auroraPagina.chiediPacchetto('aerei-f4f'); });
  await p.waitForFunction(() => window.auroraPagina.statoPacchetto('aerei-f4f') === 2, null, { timeout: 20000 });
  const pacco = await p.evaluate(async () => { const b = window.__fs[window.auroraPagina.viaPacchetto('aerei-f4f')]; const h = await crypto.subtle.digest('SHA-256', b);
    return b.byteLength + ':' + [...new Uint8Array(h)].map((x) => x.toString(16).padStart(2, '0')).join(''); });
  prova('un pacchetto chiesto dal gioco arriva intero', pacco === sha(dati['pacchetti/aerei-f4f.pck']));
  prova('un pacchetto che non esiste dà -1', await p.evaluate(() => { window.auroraPagina.chiediPacchetto('niente'); return window.auroraPagina.statoPacchetto('niente'); }) === -1);

  prova('un pacchetto lasciato libera la memoria', await p.evaluate(() => { const a = window.auroraPagina; a.lasciaPacchetto('aerei-f4f'); return !(a.viaPacchetto('aerei-f4f') in window.__fs) && a.statoPacchetto('aerei-f4f') < 1; }));
  chiesti = [];
  await p.evaluate(() => window.auroraPagina.chiediPacchetto('aerei-f4f'));
  await p.waitForFunction(() => window.auroraPagina.statoPacchetto('aerei-f4f') === 2, null, { timeout: 20000 });
  prova('e richiesto torna dal disco, intero', await p.evaluate(() => window.__fs[window.auroraPagina.viaPacchetto('aerei-f4f')].byteLength) === 7e6, `${chiesti.length} pezzi riscaricati`);

  // il video della giocata migliore: una tela WebGL che lampeggia di rosso e un suono, registrati e riaperti
  const giocata = await p.evaluate(async () => {
    const a = window.auroraPagina, aspetta = (ms) => new Promise((ok) => setTimeout(ok, ms));
    a.gira(true); a.gira(false);
    if (!window.MediaRecorder) return { niente: true, ha: a.haVideo() };
    a.buttaVideo();
    const c = document.getElementById('canvas'), gl = c.getContext('webgl2') || c.getContext('webgl');
    const giro = () => { gl.clearColor(1, 0, 0, 1); gl.clear(gl.COLOR_BUFFER_BIT); if (!window.__basta) requestAnimationFrame(giro); };
    requestAnimationFrame(giro);
    const audio = new AudioContext(), nota = audio.createOscillator();
    nota.connect(audio.destination); nota.start();
    await Promise.race([audio.resume(), aspetta(500)]);
    a.gira(true);
    await aspetta(1800);
    const prima = a.haVideo();
    a.gira(false);
    window.__basta = true;
    for (let i = 0; i < 40 && !a.haVideo(); i++) await aspetta(50);
    let dato = null;
    navigator.canShare = () => true;
    navigator.share = async (d) => { dato = d.files[0]; };
    const cliccato = HTMLAnchorElement.prototype.click, crea = URL.createObjectURL;
    HTMLAnchorElement.prototype.click = function () { this.scaricato = true; };
    URL.createObjectURL = (f) => { dato = f; return crea.call(URL, f); };
    a.condividiVideo('prova');
    HTMLAnchorElement.prototype.click = cliccato; URL.createObjectURL = crea;
    const r = { prima, ha: a.haVideo(), nome: dato && dato.name, tipo: dato && dato.type, byte: dato && dato.size, suono: audio.state };
    if (dato) {
      const v = document.createElement('video');
      v.muted = true; v.playsInline = true; v.src = URL.createObjectURL(dato);
      await new Promise((ok, no) => { v.onloadeddata = ok; v.onerror = () => no(new Error('non si apre')); });
      await v.play(); await aspetta(700);
      const t = document.createElement('canvas'); t.width = t.height = 8;
      t.getContext('2d').drawImage(v, 0, 0, 8, 8);
      r.colore = [...t.getContext('2d').getImageData(4, 4, 1, 1).data].slice(0, 3);
      r.misura = [v.videoWidth, v.videoHeight];
      r.traccia = v.captureStream ? v.captureStream().getAudioTracks().length : -1;
    }
    a.buttaVideo();
    r.dopo = a.haVideo();
    return r;
  }).catch((e) => ({ errore: e.message }));
  prova('la giocata migliore diventa un video che si apre, si vede e si condivide', giocata.niente ? giocata.ha === false : !giocata.errore && giocata.prima === false && giocata.ha && giocata.dopo === false && /^prova\.(mp4|webm)$/.test(giocata.nome)
    && giocata.colore[0] > 180 && giocata.colore[1] < 60 && Math.max(...giocata.misura) <= 1280 && giocata.misura.every((n) => n % 2 === 0) && (giocata.suono !== 'running' || giocata.traccia !== 0), JSON.stringify(giocata));

  guastaLinea = false;
  const tenuti = () => p.evaluate(async () => (await (await caches.open('aurora-pacific-3d')).keys()).length);
  for (let i = 0; i < 40 && await tenuti() < rotti.size; i++) await p.waitForTimeout(250);   // scrive sul disco mentre si gioca
  const scritti = await tenuti();
  chiesti = [];
  await p.reload();
  await p.waitForFunction(() => window.__arrivati, null, { timeout: 20000 });
  a = await interi(p);
  prova('la seconda volta non si riscarica niente', chiesti.length === 0 && a['index.pck'] === sha(dati['index.pck']), `${scritti} pezzi tenuti, ${chiesti.length} richiesti di nuovo`);

  // esce una versione nuova mentre il gioco è aperto: i pezzi vecchi non ci sono più
  await p.evaluate(async () => { for (const r of await (await caches.open('aurora-pacific-3d')).keys()) if (r.url.includes('aerei-f4f')) await (await caches.open('aurora-pacific-3d')).delete(r); window.__vecchia = true; });
  spariti = true;
  await p.evaluate(() => window.auroraPagina.chiediPacchetto('aerei-f4f'));
  prova('versione nuova sul server: la pagina si riapre da sola', await p.waitForFunction(() => !window.__vecchia && window.__arrivati, null, { timeout: 15000 }).then(() => true, () => false));
  await p.evaluate(() => { window.__vecchia = true; window.auroraPagina.chiediPacchetto('aerei-f4f'); });
  await p.waitForFunction(() => window.auroraPagina.statoPacchetto('aerei-f4f') === -1, null, { timeout: 10000 });
  await p.waitForTimeout(2000);
  prova('ma non gira a vuoto se il pezzo manca davvero', await p.evaluate(() => window.__vecchia === true));
  spariti = false;

  // iPhone: la grafica tolta da iOS si spiega, con un tasto per ripartire
  await p.evaluate(() => document.getElementById('canvas').dispatchEvent(new Event('webglcontextlost', { cancelable: true })));
  prova('grafica persa: avviso, a che punto si era e tasto', await p.isVisible('#riprova') && /\nmenu · \d+ s · \d+ MB · prova$/.test(await p.textContent('#nota')), await p.textContent('#nota'));

  // iOS chiude la pagina di colpo: la volta dopo ci si ferma a dirlo. Uscire o passare ad altro non conta
  // Safari rifiuta di accendere l'audio quando l'uscita non parte: Godot non guarda la risposta, non deve diventare un errore della pagina
  prova('audio che non parte: nessun errore, si riprova al tocco', await p.evaluate(async () => {
    const vero = Object.getPrototypeOf(AudioContext.prototype), prima = vero.resume, rifiuti = [];
    let volte = 0;
    addEventListener('unhandledrejection', (e) => { rifiuti.push(String(e.reason)); });
    vero.resume = () => { volte++; return Promise.reject(new DOMException('The object is in an invalid state.', 'InvalidStateError')); };
    new AudioContext().resume();
    Object.defineProperty(vero, 'state', { get: () => 'suspended', configurable: true });
    dispatchEvent(new Event('touchend'));
    await new Promise((f) => setTimeout(f, 200));
    vero.resume = prima;
    return volte > 1 && !rifiuti.length;
  }));

  await p.goto('about:blank');
  const segnalibro = 'aurora-pacific-3d-diario', attesa = { fase: 'volo', secondi: 74, mega: 285, versione: 'prova' };
  for (const [che, segno, scritto] of [['chiusa di colpo', { ...attesa, dietro: false }, true], ['chiusa mentre stava dietro', { ...attesa, dietro: true }, false]]) {
    const x = await contesto.newPage();
    await x.addInitScript(([k, v]) => { if (!sessionStorage.messo) { sessionStorage.messo = 1; localStorage.setItem(k, v); } }, [segnalibro, JSON.stringify(segno)]);
    await x.goto(URL_GIOCO);
    if (scritto) {
      await x.waitForSelector('#attesa.guasto', { timeout: 15000 }).catch(() => {});
      const nota = await x.textContent('#nota');
      prova(`pagina ${che}: la volta dopo si ferma a dirlo`, nota.endsWith('volo · 74 s · 285 MB · prova') && !(await x.evaluate(() => window.__arrivati)), nota);
      await x.click('#riprova');
    }
    prova(`pagina ${che}: ${scritto ? 'e con un tocco riparte' : 'riparte senza dire niente'}`, await x.waitForFunction(() => window.__arrivati, null, { timeout: 20000 }).then(() => true, () => false));
    prova('  intanto si segna dov’è', JSON.parse(await x.evaluate((k) => localStorage.getItem(k), segnalibro)).fase === 'menu');
    await x.goto(URL_GIOCO.replace('gioco/', ''));
    prova('  e uscendo non lascia segni', await x.evaluate((k) => localStorage.getItem(k), segnalibro) === null);
    await x.close();
  }
  // Safari dell'iPhone: la pagina nuova legge il segno prima che quella vecchia, uscita apposta, faccia in tempo a dirlo
  const svelta = await contesto.newPage();
  await svelta.addInitScript(([k, v]) => { if (sessionStorage.messo) return; sessionStorage.messo = 1; localStorage.setItem(k, v); setTimeout(() => localStorage.setItem(k + '-uscita', '4242'), 350); }, [segnalibro, JSON.stringify({ ...attesa, id: 4242, dietro: false })]);
  await svelta.goto(URL_GIOCO);
  prova('uscire apposta dal volo non sembra una caduta, anche se il biglietto arriva tardi', await svelta.waitForFunction(() => window.__arrivati, null, { timeout: 20000 }).then(() => true, () => false));
  await svelta.goto(URL_GIOCO.replace('gioco/', ''));
  await svelta.close();
  // Safari tiene da parte la pagina lasciata: la grafica si libera, e chi torna indietro trova un gioco che riparte
  const tenuta = await contesto.newPage();
  await tenuta.addInitScript(() => { window.__blocchi = 0; const Vero = window.ArrayBuffer; window.ArrayBuffer = new Proxy(Vero, { construct: (B, a) => { if (a[0] === 32 << 20) window.__blocchi++; return new B(...a); } }); });
  await tenuta.goto(URL_GIOCO);
  await tenuta.waitForFunction(() => window.__arrivati, null, { timeout: 20000 });
  prova('pagina lasciata ma tenuta da parte: libera la grafica senza dire che è un guasto', await tenuta.evaluate(async () => {
    const gl = document.getElementById('canvas').getContext('webgl2');
    window.dispatchEvent(new PageTransitionEvent('pagehide', { persisted: true }));
    await new Promise((f) => setTimeout(f, 300));
    return gl.isContextLost() && !document.querySelector('.guasto');
  }));
  prova('  la prima volta non fa posto a nessuno', await tenuta.evaluate(() => window.__blocchi) === 0);
  await tenuta.evaluate(() => { window.__vecchia = true; window.dispatchEvent(new PageTransitionEvent('pageshow', { persisted: true })); });
  prova('  e tornando indietro il gioco riparte', await tenuta.waitForFunction(() => !window.__vecchia && window.__arrivati, null, { timeout: 20000 }).then(() => true, () => false));
  prova('  e riaperto nella stessa scheda chiede al browser di buttare il motore di prima', await tenuta.evaluate(() => window.__blocchi) === 16);
  // chi se ne va davvero (pagina non tenuta) deve lasciare la scheda grafica lo stesso: è il caso di tornil.it, che dice «no-store»
  prova('pagina lasciata per sempre: libera la grafica', await tenuta.evaluate(async () => {
    const gl = document.getElementById('canvas').getContext('webgl2');
    window.dispatchEvent(new PageTransitionEvent('pagehide', { persisted: false }));
    await new Promise((f) => setTimeout(f, 300));
    return gl.isContextLost() && !document.querySelector('.guasto');
  }));
  await tenuta.goto(URL_GIOCO.replace('gioco/', ''));
  await tenuta.close();
  // nel Portale il gioco sta in un riquadro: uscire porta via la pagina intera. L'icona per la schermata Home sta fuori dall'accesso
  const portale = await contesto.newPage();
  await portale.goto(URL_GIOCO.replace('gioco/', ''));
  await portale.evaluate((u) => { document.body.innerHTML = `<iframe src="${u}" width="800" height="380"></iframe>`; }, URL_GIOCO);
  const riquadro = await (await portale.waitForSelector('iframe')).contentFrame();
  await riquadro.waitForFunction(() => window.__arrivati, null, { timeout: 20000 });
  prova('icona della schermata Home fuori dall’accesso', (await riquadro.getAttribute('link[rel=apple-touch-icon]', 'href')) === '/icona-aurora-pacific-3d.png');
  await portale.evaluate(() => document.querySelector('iframe').remove());
  prova('cambiare pagina nel Portale non sembra una caduta', await portale.evaluate((k) => localStorage.getItem(k), segnalibro) === null);
  await portale.evaluate((u) => { document.body.innerHTML = `<iframe src="${u}" width="800" height="380"></iframe>`; }, URL_GIOCO);
  const dinuovo = await (await portale.waitForSelector('iframe')).contentFrame();
  await dinuovo.waitForFunction(() => window.__arrivati, null, { timeout: 20000 });
  await Promise.all([portale.waitForURL(/\/dashboard#\/app$/, { timeout: 10000 }).catch(() => {}), dinuovo.evaluate(() => window.auroraPagina.esci()).catch(() => {})]);
  prova('uscire dal riquadro del Portale porta via la pagina intera', portale.url().endsWith('/dashboard#/app'), portale.url());
  await portale.close();
  await contesto.close();

  // il video di presentazione: si vede mentre il gioco si scarica e si prepara, quello giusto per come si tiene il telefono, muto
  const cinema = await nuovo({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 2 });
  await cinema.addInitScript(() => { window.__trattieni = new Promise((f) => { window.__lascia = f; }); });
  const c = await cinema.newPage();
  const regole = [];
  c.on('console', (m) => { if (/Content Security Policy|Refused/i.test(m.text())) regole.push(m.text()); });
  await c.goto(URL_GIOCO);
  const film = () => c.evaluate(() => { const v = document.getElementById('presentazione'); return v && { video: v.src.split('/').pop().split('-')[0], foto: v.style.backgroundImage, muto: v.muted, dentro: v.playsInline, sotto: document.getElementById('attesa').className }; });
  const visto = await film();
  prova('in piedi: video verticale, muto, dentro la pagina, con la sua foto sotto', visto.video === 'verticale' && visto.muto && visto.dentro && /verticale-\w+\.webp/.test(visto.foto) && visto.sotto === 'video', JSON.stringify(visto));
  await c.waitForFunction(() => window.__argomenti, null, { timeout: 20000 });
  prova('il video resta finché il menu si prepara, e la barra lo racconta', / · 50%$/.test(await c.textContent('#nota')) && (await film()).sotto === 'video', await c.textContent('#nota'));
  const barra = await c.evaluate(() => { const r = document.getElementById('pista').getBoundingClientRect(), n = document.getElementById('musica').getBoundingClientRect(); return { su: r.top / innerHeight, giu: n.bottom <= innerHeight }; });
  prova('barra e autore della musica in fondo, dentro lo schermo', barra.su > 0.88 && barra.giu, JSON.stringify(barra));
  if (process.env.FOTO) await c.screenshot({ path: path.join(process.env.FOTO, `presentazione-in-piedi-${MOTORE}.png`) });
  await c.setViewportSize({ width: 844, height: 390 });
  await c.waitForFunction(() => /orizzontale/.test(document.getElementById('presentazione').src), null, { timeout: 5000 }).catch(() => {});
  prova('girato il telefono passa a quello largo', (await film()).video === 'orizzontale');
  if (process.env.FOTO) await c.screenshot({ path: path.join(process.env.FOTO, `presentazione-di-lato-${MOTORE}.png`) });
  await c.evaluate(() => window.__lascia());
  prova('pronto il menu, il video se ne va e molla la memoria', await c.waitForFunction(() => !document.getElementById('attesa') && !document.getElementById('presentazione'), null, { timeout: 5000 }).then(() => true, () => false));
  prova('il video rispetta le regole di sicurezza', !regole.length, regole[0]);

  // mentre si guarda il menu ciò che servirà scende sul dispositivo, senza occupare memoria
  const conta = () => c.evaluate(async () => (await (await caches.open('aurora-pacific-3d')).keys()).filter((r) => r.url.includes('aerei-f4f')).length);
  const mancano = () => c.evaluate(() => window.auroraPagina.daScaricare('aerei-f4f')), prima = await mancano();
  await c.evaluate(() => window.auroraPagina.anticipaPacchetti('aerei-f4f,niente'));
  for (let i = 0; i < 60 && await conta() < 2; i++) await c.waitForTimeout(100);
  await c.waitForTimeout(200);
  prova('e il gioco sa che non c’è più niente da scaricare', prima >= 7e6 && await mancano() === 0, `${prima} byte, poi ${await mancano()}`);
  prova('in anticipo scende sul dispositivo e non in memoria', await conta() === 2 && await c.evaluate(() => Object.keys(window.__fs).length) === 0);
  chiesti = [];
  await c.evaluate(() => window.auroraPagina.chiediPacchetto('aerei-f4f'));
  await c.waitForFunction(() => window.auroraPagina.statoPacchetto('aerei-f4f') === 2, null, { timeout: 20000 });
  prova('chiesto davvero è già lì', chiesti.length === 0 && await c.evaluate(() => window.__fs[window.auroraPagina.viaPacchetto('aerei-f4f')].byteLength) === 7e6, `${chiesti.length} pezzi riscaricati`);
  await c.goto(URL_GIOCO + '?scena=volo');
  prova('chi va dritto a una scena non vede il video', await c.evaluate(() => !document.querySelector('#attesa.video')));
  await cinema.close();

  // brotli: dove il browser lo apre (Safari, Firefox) si scarica la copia più leggera. Chromium non sa farlo: qui glielo apre il servitore
  for (const rotto of [false, true]) {
    const leggero = await nuovo(), l = await leggero.newPage();
    await l.addInitScript((rotto) => {
      const Vero = window.DecompressionStream;
      let sa = !rotto;
      try { new Vero('brotli'); } catch (e) { sa = false; }
      window.__vero = sa;
      window.DecompressionStream = function (come) {
        if (come !== 'brotli' || sa) return new Vero(come);
        const parti = [];
        return new TransformStream({ transform(b) { parti.push(b.slice()); }, async flush(via) {
          if (rotto) throw new TypeError('non si apre');
          const r = await new Promise((ok) => { const x = new XMLHttpRequest(); x.open('POST', 'apri-brotli'); x.responseType = 'arraybuffer'; x.onload = () => ok(x.response); x.send(new Blob(parti)); });
          via.enqueue(new Uint8Array(r));
        } });
      };
    }, rotto);
    chiesti = [];
    await l.goto(URL_GIOCO);
    if (rotto) {
      const tasto = l.locator('#attesa.guasto #riprova');
      await tasto.waitFor({ timeout: 20000 });
      prova('se brotli non si apre lo dice', chiesti.some((n) => n.includes('-br-')), await l.textContent('#nota'));
      chiesti = [];
      await tasto.click();
    }
    await l.waitForFunction(() => window.__arrivati, null, { timeout: 30000 });
    const b = await interi(l);
    prova(rotto ? 'e riprovando prende la copia di sempre' : 'chi apre brotli scarica solo la copia leggera, e intera', b['index.wasm'] === sha(dati['index.wasm']) && b['index.pck'] === sha(dati['index.pck'])
      && chiesti.length > 0 && chiesti.every((n) => n.includes('-br-') !== rotto), `${chiesti.length} pezzi${rotto ? '' : await l.evaluate(() => window.__vero) ? ', aperti dal browser' : ', aperti dalla prova'}`);
    await leggero.close();
  }

  // l'iPad vero: Safari dice «Macintosh», solo il tocco lo tradisce
  const ipad = await nuovo({ viewport: { width: 1180, height: 820 }, deviceScaleFactor: 2,
    userAgent: 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.5 Safari/605.1.15' });
  await ipad.addInitScript(() => Object.defineProperty(Navigator.prototype, 'maxTouchPoints', { get: () => 5, configurable: true }));
  const t = await ipad.newPage();
  await t.goto(URL_GIOCO);
  await t.waitForFunction(() => window.__arrivati, null, { timeout: 20000 });
  prova('Godot riconosce l’iPad, che Safari presenta come un Mac', /iPad/.test(await t.evaluate(() => navigator.userAgent)));
  await t.evaluate(() => document.getElementById('canvas').dispatchEvent(new Event('webglcontextlost', { cancelable: true })));
  prova('e l’avviso dice su che dispositivo', (await t.textContent('#nota')).endsWith('iPad 18.5 · prova'), await t.textContent('#nota'));
  await ipad.close();

  const altro = await nuovo();
  const q = await altro.newPage();
  senzaAccesso = true;
  await q.goto(URL_GIOCO);
  await q.waitForSelector('#attesa.guasto', { timeout: 15000 });
  prova('accesso scaduto: lo dice e offre di entrare', (await q.textContent('#riprova')) === 'Entra', await q.textContent('#nota'));
  await Promise.all([q.waitForURL(/torna=/), q.click('#riprova')]);
  prova('il tasto porta all’ingresso e poi di nuovo al gioco', q.url().includes('torna=%2Fgioco%2F'), q.url());
  await altro.close();
} catch (e) {
  prova('la prova è arrivata in fondo', false, e.message.split('\n')[0]);
}
servitore.close();
fs.rmSync(LAVORO, { recursive: true, force: true });
console.log(guai ? `PAGINA: FAIL (${guai})` : 'PAGINA: PASS');
process.exit(guai ? 1 : 0);
