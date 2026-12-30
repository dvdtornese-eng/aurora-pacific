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
import { fissaNodi, ordinaUid } from '../pacchetti/stringi.mjs';

const QUI = path.dirname(fileURLToPath(import.meta.url));
const richiedi = createRequire(import.meta.url);
const playwright = richiedi(process.env.PLAYWRIGHT || 'playwright');
const MOTORE = process.argv.includes('--motore') ? process.argv[process.argv.indexOf('--motore') + 1] : 'chromium';
const LAVORO = fs.mkdtempSync(path.join(os.tmpdir(), 'pagina-'));
const ESPORTATO = path.join(LAVORO, 'esportato'), SITO = path.join(LAVORO, 'sito');
let guai = 0;
const prova = (nome, va, dettaglio = '') => { console.log(`${va ? '  ok ' : '  NO '} ${nome}${dettaglio ? ' · ' + dettaglio : ''}`); if (!va) guai++; };

// ---------------------------------------------------------------- un aggiornamento fa riscaricare solo ciò che è cambiato (25/12): due
// esportazioni degli stessi file devono uscire identiche, anche dove Godot tira a sorte
{
	const scena = (...n) => Buffer.concat([Buffer.from('prima\x05\0\0\0\x09\0\0\0node_ids\0', 'latin1'), Buffer.from(Uint32Array.from([32, n.length, ...n]).buffer), Buffer.from('dopo')]);
	const a = scena(911, 17, 5), b = scena(42, 4000000000, 8);
	const toccati = fissaNodi(a, 'x/essex.scn') + fissaNodi(b, 'x/essex.scn');
	prova('i numeri dei nodi, a sorte a ogni esportazione, diventano sempre gli stessi', toccati === 6 && a.equals(b));
	const voce = (id, via) => { const t = Buffer.from(via), capo = Buffer.alloc(12); capo.writeBigUInt64LE(id, 0); capo.writeUInt32LE(t.length, 8); return Buffer.concat([capo, t]); };
	const lista = (...v) => Buffer.concat([Buffer.from(Uint32Array.of(v.length).buffer), ...v]);
	prova('e anche la lista dei file di Godot, ordine e numeri delle traduzioni compresi', ordinaUid(lista(voce(7n, 'res://b.gd'), voce(111n, 'res://a.de.translation')))
		.equals(ordinaUid(lista(voce(999n, 'res://a.de.translation'), voce(7n, 'res://b.gd')))));
}

// ---------------------------------------------------------------- un'esportazione finta: dati a caso (non si comprimono) e un motore che li conta
fs.mkdirSync(path.join(ESPORTATO, 'pacchetti'), { recursive: true });
const dati = { 'index.wasm': crypto.randomBytes(7e6), 'index.pck': crypto.randomBytes(13e6), 'pacchetti/aerei-f4f.pck': crypto.randomBytes(7e6),
  // questo si comprime bene: è l'unico che merita la copia brotli
  'pacchetti/navi-prova.pck': Buffer.from(Array.from({ length: 60000 }, (_, i) => `riga ${i} ${(i * 7919) % 10007} mare calmo\n`).join('')) };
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
const DISPENSA = path.join(LAVORO, 'dispensa');
const impacchetta = () => execFileSync(process.execPath, [path.join(QUI, 'impacchetta.mjs'), '--da', ESPORTATO, '--in', SITO, '--versione', 'prova', '--dispensa', DISPENSA], { stdio: 'inherit' });
impacchetta();
const tenute = () => fs.readdirSync(DISPENSA).sort().map((f) => f + ':' + fs.statSync(path.join(DISPENSA, f)).mtimeMs).join(' ');
const dopoUno = tenute();
fs.writeFileSync(path.join(DISPENSA, 'vecchia.br'), 'x');
impacchetta();
const CONFIG = JSON.parse(/id="configurazione">(.*?)<\/script>/s.exec(fs.readFileSync(path.join(SITO, 'index.html'), 'utf8'))[1]);
prova('la copia brotli si fa per ogni pacchetto che ci guadagna, e solo per quello', !!CONFIG.pacchetti['navi-prova'].br && !CONFIG.pacchetti['aerei-f4f'].br);
prova('ciò che non cambia non si ricomprime, ciò che non serve più si butta', tenute() === dopoUno, fs.readdirSync(DISPENSA).length + ' in dispensa');
// una modifica piccola in mezzo a un file fa riscaricare solo i tratti toccati, anche se tutto ciò che segue scorre
{
	const nomi = () => JSON.parse(/id="configurazione">(.*?)<\/script>/s.exec(fs.readFileSync(path.join(SITO, 'index.html'), 'utf8'))[1]).file['index.pck'].pezzi.map((p) => p.nome);
	const prima = new Set(nomi());
	fs.writeFileSync(path.join(ESPORTATO, 'index.pck'), Buffer.concat([dati['index.pck'].subarray(0, 5e6), Buffer.from('una riga nuova'), dati['index.pck'].subarray(5e6)]));
	impacchetta();
	const nuovi = nomi().filter((n) => !prima.has(n));
	prova('dopo un aggiornamento piccolo restano buoni quasi tutti i pezzi', prima.size > 10 && nuovi.length >= 1 && nuovi.length <= 3, `${nuovi.length} nuovi su ${prima.size}`);
	fs.writeFileSync(path.join(ESPORTATO, 'index.pck'), dati['index.pck']);
	impacchetta();
}
// un pacchetto troppo pesante, o di un tipo a cui nessuno ha messo un tetto, non si pubblica
for (const [nome, byte] of [['navi-pesante', 9.2e6], ['mistero', 1000]]) {
	const f = path.join(ESPORTATO, 'pacchetti', nome + '.pck');
	fs.writeFileSync(f, crypto.randomBytes(byte));
	const r = spawnSync(process.execPath, [path.join(QUI, 'impacchetta.mjs'), '--da', ESPORTATO, '--in', SITO + '-pesante'], { encoding: 'utf8' });
	prova(`il peso si controlla: «${nome}» ferma la pubblicazione`, r.status === 1 && r.stderr.includes('PESO: FAIL') && r.stderr.includes(nome));
	fs.rmSync(f); fs.rmSync(SITO + '-pesante', { recursive: true, force: true });
}
// un mezzo diviso in modello, sagoma e immagini ha un tetto solo: a pezzi piccoli non passa lo stesso
const parti = [['navi-grossa', 4e6], ['navi-grossa-lontano', 2e6], ['navi-grossa-piene', 4e6]].map(([n, byte]) => {
	const f = path.join(ESPORTATO, 'pacchetti', n + '.pck');
	fs.writeFileSync(f, crypto.randomBytes(byte));
	return f;
});
const somma = spawnSync(process.execPath, [path.join(QUI, 'impacchetta.mjs'), '--da', ESPORTATO, '--in', SITO + '-pesante'], { encoding: 'utf8' });
prova('il peso di un mezzo si somma: modello, sagoma e immagini insieme', somma.status === 1 && somma.stderr.includes('navi-grossa-piene'));
parti.forEach((f) => fs.rmSync(f));
fs.rmSync(SITO + '-pesante', { recursive: true, force: true });

// ---------------------------------------------------------------- la pagina d'attesa è dello stesso prodotto del menu (30/12): oro e
// caratteri del tema, in locale
{
  const file = (n) => fs.readdirSync(SITO).find((f) => n.test(f));
  const css = fs.readFileSync(path.join(SITO, file(/^pagina-\w+\.css$/)), 'utf8'), html = fs.readFileSync(path.join(SITO, 'index.html'), 'utf8');
  const TEMA = path.join(QUI, '../../interfaccia/tema');
  // chi scarica solo strumenti/ (il lavoro «Pagina da sola» su GitHub) il tema non lo ha: l'oro atteso resta scritto qui
  const tema = fs.existsSync(path.join(TEMA, 'tema_ui.gd')) && fs.readFileSync(path.join(TEMA, 'tema_ui.gd'), 'utf8');
  const AMBRA = tema ? '#' + /const AMBRA: Color = Color\("([0-9a-f]{6})"\)/.exec(tema)[1] : '#ffb53d';
  prova('l’oro della pagina è l’AMBRA del tema, uno solo', css.includes(`#barra { width: 100%; height: 100%; background: ${AMBRA};`) && !/#d9a441/i.test(css), AMBRA + (tema ? '' : ' (tema non scaricato)'));
  const font = [...css.matchAll(/url\("([^"]+)"\)/g)].map((m) => m[1]).filter((u) => u.endsWith('.woff2'));
  prova('i due caratteri stanno accanto alla pagina, con l’impronta nel nome, chiesti subito', font.length === 2 && font.every((u) => /^barlow(-semi)?-condensed-[0-9a-f]{10}\.woff2$/.test(u) && fs.existsSync(path.join(SITO, u)) && html.includes(`href="${u}" as="font"`)), font.join(' '));
  prova('nessun carattere né risorsa di rete', !/url\(\s*["']?(https?:)?\/\/|@import/.test(css) && !/<link[^>]+href="(https?:)?\/\//.test(html));
  const copie = fs.readdirSync(path.join(QUI, 'font')).filter((f) => f.endsWith('.woff2'));
  if (tema) prova('e sono gli stessi file del tema', copie.every((f) => fs.readFileSync(path.join(QUI, 'font', f)).equals(fs.readFileSync(path.join(TEMA, 'font', f)))), copie.join(' '));
}

// ---------------------------------------------------------------- il sito finto: le regole di sicurezza di gate.php per le app Godot
const CSP = "default-src 'self'; script-src 'self' 'wasm-unsafe-eval'; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob:; media-src 'self' blob:; "
  + "font-src 'self' data:; connect-src 'self' blob:; worker-src 'self' blob:; object-src 'none'; base-uri 'self'; form-action 'self'; frame-ancestors 'self'";
const TIPI = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8', '.css': 'text/css; charset=utf-8', '.png': 'image/png', '.webmanifest': 'application/manifest+json', '.woff2': 'font/woff2' };
let chiesti = [], guastaLinea = false, senzaAccesso = false, spariti = false, lenta = false, muta = false, senzaMotore = false, serverGiu = false;
const rotti = new Set(), ammutoliti = new Set();
const servitore = http.createServer((rq, rs) => {
  const via = decodeURIComponent(rq.url.split('?')[0]);
  if (senzaAccesso && via.includes('/pezzi/')) { rs.writeHead(302, { Location: '/?torna=x' }); rs.end(); return; }
  // il server in affanno risponde con la sua pagina d'errore: non è l'accesso perso
  if (serverGiu && via.includes('/pezzi/')) { rs.writeHead(503, { 'Content-Type': 'text/html' }); rs.end('<h1>torna tra poco</h1>'); return; }
  if (via === '/gioco/apri-brotli') { const parti = []; rq.on('data', (b) => parti.push(b)).on('end', () => rs.end(zlib.brotliDecompressSync(Buffer.concat(parti)))); return; }
  if (via === '/') { rs.writeHead(200, { 'Content-Type': 'text/html' }); rs.end('<h1>ingresso</h1>'); return; }
  if (spariti && via.includes('/pezzi/aerei-f4f')) { rs.writeHead(404); rs.end(); return; }
  const f = path.join(SITO, via === '/gioco/' ? 'index.html' : via.replace(/^\/gioco\//, ''));
  if (!via.startsWith('/gioco/') || !fs.existsSync(f)) { rs.writeHead(404); rs.end(); return; }
  if (via.includes('/pezzi/')) chiesti.push(path.basename(via));
  if (senzaMotore && /\/motore-[0-9a-f]+\.js$/.test(via)) { rs.writeHead(503); rs.end(); return; }
  let b = fs.readFileSync(f);
  // con la linea muta la scadenza sul silenzio si accorcia, se no la prova dura minuti
  if (muta && via === '/gioco/') b = Buffer.from(b.toString().replace('"versione":', '"silenzio":1500,"versione":'));
  const testa = { 'Content-Type': TIPI[path.extname(f)] || 'application/octet-stream', 'Content-Length': b.length };
  if (path.extname(f) === '.html') testa['Content-Security-Policy'] = CSP;
  // linea che cade: un pezzo su due la prima volta si ferma a metà, il primo del motore risponde con un errore
  if (guastaLinea && via.includes('/pezzi/') && !rotti.has(via)) {
    rotti.add(via);
    if (via.includes('motore-') && ![...rotti].slice(0, -1).some((v) => v.includes('motore-'))) { rs.writeHead(503); rs.end(); return; }
    if (rotti.size % 2) { rs.writeHead(200, testa); rs.write(b.subarray(0, b.length >> 1)); setTimeout(() => rs.destroy(), 60); return; }
  }
  // linea muta, senza nessun errore (rete debole): un pezzo non risponde mai, l'altro si ferma a metà e resta aperto
  if (muta && via.includes('/pezzi/') && !ammutoliti.has(via)) {
    ammutoliti.add(via);
    if (!(ammutoliti.size % 2)) rs.writeHead(200, testa), rs.write(b.subarray(0, b.length >> 1));
    return;
  }
  rs.writeHead(200, testa);
  // rete lenta: circa 100 KB al secondo per richiesta (fino a sei insieme: sotto la soglia della pagina); appena torna buona scende il resto
  if (lenta && via.includes('/pezzi/')) {
    let n = 0;
    const goccia = setInterval(() => {
      if (!lenta) { clearInterval(goccia); rs.end(b.subarray(n)); return; }
      rs.write(b.subarray(n, n += 10000));
    }, 100);
    rs.on('close', () => clearInterval(goccia));
    return;
  }
  rs.end(b);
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
  const via = await p.waitForSelector('#attesa', { state: 'detached', timeout: 5000 }).then(() => true, () => false);
  prova('la schermata di attesa se ne va', via, via ? '' : await p.evaluate(() => JSON.stringify({ classi: document.getElementById('attesa')?.className, video: !!document.getElementById('presentazione') })) + ' ' + diario.join(' | ').slice(0, 300));
  const sopra = await p.evaluate(() => document.elementFromPoint(100, 60).id);
  prova('sopra il gioco non resta niente che rubi i tocchi', sopra === 'canvas', sopra);
  prova('densità limitata a 2 su uno schermo da 3', await p.evaluate(() => window.devicePixelRatio) === 2);
  const m = await p.evaluate(() => window.auroraPagina.margini());
  // 0x8E4F PROVOKING_VERTEX, 0x8E4D il primo; -1 = questo browser non ha l'estensione
  const primo = await p.evaluate(() => { const g = document.querySelector('canvas').getContext('webgl2'); return !g ? 'niente webgl2' : (g.getExtension('WEBGL_provoking_vertex') ? g.getParameter(0x8E4F) : -1); });
  prova('gli shader «flat» leggono il primo vertice, come le schede Apple', primo === 0x8E4D || primo === -1 || primo === 'niente webgl2', String(primo));
  prova('margini della tacca leggibili', ['sinistra', 'alto', 'destra', 'basso'].every((k) => typeof m[k] === 'number'), JSON.stringify(m));
  // le misure di chi gioca: contate da sole, visibili solo col permesso, tutte in uno schermo da fotografare
  prova('le misure non si aprono senza permesso', await p.evaluate(() => window.auroraPagina.misureVisibili()) === false);
  const lati = p.viewportSize();
  for (const [width, height] of [[390, 844], [844, 390]]) {
    await p.setViewportSize({ width, height });
    await p.evaluate(() => { window.auroraPagina.permettiMisure(); window.auroraPagina.misure(); });
    const testo = (await p.locator('#misure').innerText()).replace(/\s+/g, ' ');
    prova(`le misure dicono apertura, fotogrammi, memoria e riaperture (${width}×${height})`,
      /Apertura fino al menu ultima [\d.]+ s/.test(testo) && /Nel menu \d+ al secondo/.test(testo) && /Aperture 1 · chiuso dal telefono: 0/.test(testo), testo.slice(0, 400));
    const fuori = await p.evaluate(() => [...document.querySelectorAll('#misure *')].filter((x) => { const r = x.getBoundingClientRect(); return r.top < 0 || r.bottom > innerHeight + 0.5 || r.left < 0 || r.right > innerWidth + 0.5; }).map((x) => x.tagName));
    prova(`e stanno in uno schermo (${width}×${height})`, fuori.length === 0, fuori.join(' '));
    await p.getByRole('button', { name: 'Chiudi' }).click();
    prova('la schermata si chiude', await p.locator('#misure').count() === 0);
  }
  await p.setViewportSize(lati);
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
  // la stessa cosa a volo aperto: non si ricarica sotto le mani di chi gioca, si aspetta la fine del volo
  await p.evaluate(() => { sessionStorage.clear(); window.__config.onPrint('SCENA volo'); window.auroraPagina.chiediPacchetto('aerei-f4f'); });
  await p.waitForFunction(() => window.auroraPagina.statoPacchetto('aerei-f4f') === -1, null, { timeout: 10000 });
  await p.waitForTimeout(2000);
  prova('versione nuova a volo aperto: il volo non si interrompe', await p.evaluate(() => window.__vecchia === true));
  await p.evaluate(() => window.__config.onPrint('SCENA menu'));
  prova('finito il volo la pagina si riapre', await p.waitForFunction(() => !window.__vecchia && window.__arrivati, null, { timeout: 15000 }).then(() => true, () => false));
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

  // senza video (una scena diretta, un avviso): l'attesa resta finché il gioco non ha disegnato, poi sfuma. Prima si toglieva appena acceso il
  // motore e restava la tela nera
  const diretta = await nuovo();
  await diretta.addInitScript(() => { window.__trattieni = new Promise((f) => { window.__lascia = f; }); });
  const d = await diretta.newPage();
  await d.goto(URL_GIOCO + '?scena=menu');
  await d.waitForFunction(() => window.__argomenti, null, { timeout: 20000 });
  const lettere = await d.evaluate(async () => { await document.fonts.ready; return [...document.fonts].filter((f) => f.status === 'loaded').map((f) => f.family.replace(/"/g, '')).sort().join(', '); });
  prova('il browser usa i caratteri del menu', lettere === 'Barlow Condensed, Barlow Semi Condensed', lettere);
  prova('col motore acceso e il menu non ancora pronto l’attesa resta', await d.evaluate(() => !!document.getElementById('attesa') && !document.getElementById('attesa').classList.contains('via')));
  const sfuma = d.waitForFunction(() => document.getElementById('attesa')?.classList.contains('via'), null, { polling: 'raf', timeout: 5000 }).then(() => true, () => false);
  await d.evaluate(() => window.__lascia());
  prova('pronto il menu, sfuma e se ne va', await sfuma && await d.waitForSelector('#attesa', { state: 'detached', timeout: 5000 }).then(() => true, () => false));
  await diretta.close();

  // il video di presentazione: si vede mentre il gioco si scarica e si prepara, quello giusto per come si tiene il telefono, muto
  const cinema = await nuovo({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 2 });
  await cinema.addInitScript(() => { window.__trattieni = new Promise((f) => { window.__lascia = f; }); });
  const c = await cinema.newPage();
  const regole = [];
  c.on('console', (m) => { if (/Content Security Policy|Refused/i.test(m.text())) regole.push(m.text()); });
  await c.goto(URL_GIOCO);
  const film = () => c.evaluate(() => { const v = document.getElementById('presentazione'); return v && { video: v.src.split('/').pop().split('-')[0], foto: v.style.backgroundImage, muto: v.muted, dentro: v.playsInline, sotto: document.getElementById('attesa').className }; });
  await c.waitForFunction(() => document.getElementById('presentazione')?.getAttribute('src'), null, { timeout: 5000 }).catch(() => {});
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
  const daLi = Date.now();
  await c.evaluate(() => window.__lascia());
  const andato = await c.waitForFunction(() => !document.getElementById('attesa') && !document.getElementById('presentazione'), null, { timeout: 5000 }).then(() => true, () => false);
  prova('pronto il menu, il video se ne va e molla la memoria', andato, andato ? '' : `dopo ${Date.now() - daLi} ms ` + await c.evaluate(() => JSON.stringify({ classi: document.getElementById('attesa')?.className, video: !!document.getElementById('presentazione') })));
  prova('il video rispetta le regole di sicurezza', !regole.length, regole[0]);

  // mentre si guarda il menu ciò che servirà scende sul dispositivo, senza occupare memoria
  const conta = () => c.evaluate(async () => (await (await caches.open('aurora-pacific-3d')).keys()).filter((r) => r.url.includes('aerei-f4f')).length);
  const mancano = () => c.evaluate(() => window.auroraPagina.daScaricare('aerei-f4f')), prima = await mancano();
  await c.evaluate(() => window.auroraPagina.anticipaPacchetti('aerei-f4f,niente'));
  const quanti_pezzi = CONFIG.pacchetti['aerei-f4f'].pezzi.length;
  for (let i = 0; i < 100 && await conta() < quanti_pezzi; i++) await c.waitForTimeout(100);
  await c.waitForTimeout(200);
  prova('e il gioco sa che non c’è più niente da scaricare', prima >= 7e6 && await mancano() === 0, `${prima} byte, poi ${await mancano()}`);
  prova('in anticipo scende sul dispositivo e non in memoria', await conta() === quanti_pezzi && await c.evaluate(() => Object.keys(window.__fs).length) === 0);
  chiesti = [];
  await c.evaluate(() => window.auroraPagina.chiediPacchetto('aerei-f4f'));
  await c.waitForFunction(() => window.auroraPagina.statoPacchetto('aerei-f4f') === 2, null, { timeout: 20000 });
  prova('chiesto davvero è già lì', chiesti.length === 0 && await c.evaluate(() => window.__fs[window.auroraPagina.viaPacchetto('aerei-f4f')].byteLength) === 7e6, `${chiesti.length} pezzi riscaricati`);
  await c.goto(URL_GIOCO + '?scena=volo');
  prova('chi va dritto a una scena non vede il video', await c.evaluate(() => !document.querySelector('#attesa.video')));
  await cinema.close();

  // chi sa aprire l'HEVC (iPhone, iPad, Mac) prende la copia leggera; se poi non parte, passa a quella di sempre
  const mela = await nuovo({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 2 });
  await mela.addInitScript(() => {
    window.__trattieni = new Promise(() => {});
    const M = HTMLMediaElement.prototype, vero = M.canPlayType;
    M.canPlayType = function (t) { return /hvc1/.test(t) ? 'probably' : vero.call(this, t); };
  });
  const mp = await mela.newPage(), presi = [];
  mp.on('request', (r) => { if (/\.mp4/.test(r.url())) presi.push(r.url().split('/').pop()); });
  await mp.goto(URL_GIOCO);
  await mp.waitForTimeout(3000);
  const { video: solito, leggero } = CONFIG.presentazione.verticale;
  prova('chi apre l’HEVC prende la copia leggera, che pesa meno', presi[0] === leggero.split('/').pop() && fs.statSync(path.join(SITO, leggero)).size < 0.7 * fs.statSync(path.join(SITO, solito)).size, presi.join(' '));
  if (MOTORE === 'chromium') prova('se l’HEVC non parte si passa al video di sempre', presi.includes(solito.split('/').pop()), presi.join(' '));
  await mela.close();

  // rete lenta (Davide, 23/12): il video non scende insieme al gioco, resta la sua foto, e il gioco arriva lo stesso
  const piano = await nuovo({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 2 });
  const l = await piano.newPage();
  const filmati = [];
  l.on('request', (r) => { if (/\.mp4/.test(r.url())) filmati.push(r.url()); });
  lenta = true;
  await l.goto(URL_GIOCO);
  await l.waitForTimeout(4000);
  const fermo = await l.evaluate(() => { const v = document.getElementById('presentazione'); return { src: v.getAttribute('src') || '', foto: v.style.backgroundImage, visto: !v.hidden }; });
  prova('con la rete lenta resta la foto e il video non si scarica', !fermo.src && fermo.visto && /verticale-\w+\.webp/.test(fermo.foto) && !filmati.length, JSON.stringify(fermo) + ' richieste ' + filmati.length);
  lenta = false;
  prova('e il gioco arriva lo stesso', await l.waitForFunction(() => !document.getElementById('attesa'), null, { timeout: 30000 }).then(() => true, () => false) && !filmati.length);
  await piano.close();

  // la musica (Davide, 23/12: «non c’è musica»): il browser non fa suonare niente prima di un gesto. Il primo tocco in un punto qualunque
  // la accende, e il suono si misura davvero: un lettore «acceso» ma muto qui non passa
  const severo = { viewport: { width: 390, height: 844 }, deviceScaleFactor: 2, args: MOTORE === 'chromium' ? ['--autoplay-policy=document-user-activation-required'] : [] };   // la regola vera di Chrome
  const sala = await nuovo(severo);
  await sala.addInitScript(() => {
    window.__trattieni = new Promise((f) => { window.__lascia = f; });
    // diario di chi muta e di che cosa rifiuta play(): si stampa solo se una prova va male
    window.__diario = [];
    const M = HTMLMediaElement.prototype, gioca = M.play, muto = Object.getOwnPropertyDescriptor(M, 'muted');
    M.play = function () { const r = gioca.call(this); r.catch((e) => window.__diario.push('play rifiutato ' + e.name)); return r; };
    Object.defineProperty(M, 'muted', { configurable: true, get() { return muto.get.call(this); }, set(x) { window.__diario.push('muto=' + x); muto.set.call(this, x); } });
  });
  const sp = await sala.newPage();
  await sp.goto(URL_GIOCO);
  // il WebKit di prova su Linux può non avere i codec del filmato: lì si controlla ciò che si può, l'orecchio lo mette Chromium
  const gira = await sp.waitForSelector('#audio:not([hidden])', { timeout: 15000 }).then(() => true, () => false);
  const ilTasto = () => sp.evaluate(() => { const b = document.getElementById('audio'), v = document.getElementById('presentazione'), r = b.getBoundingClientRect();
    return { visto: !b.hidden && r.width > 0, testo: b.textContent, invita: b.classList.contains('invita'), muto: v.muted, suona: v.canPlayType('video/mp4; codecs="avc1.42E01E,mp4a.40.2"') }; });
  const mutoPrima = await ilTasto();
  if (MOTORE !== 'chromium' && (!gira || !mutoPrima.suona)) console.log(`  --  ${MOTORE} di prova non fa girare il filmato: le prove della musica le fa Chromium`);
  else {
    prova('prima di ogni gesto: video muto e invito in vista («Tocca per la musica»)', mutoPrima.visto && mutoPrima.invita && mutoPrima.muto && /musica/i.test(mutoPrima.testo), JSON.stringify(mutoPrima));
    await sp.evaluate(() => { const v = document.getElementById('presentazione'); v.currentTime = v.duration - 0.3; });
    prova('il video gira in tondo finché il gioco non è pronto', await sp.waitForFunction(() => { const v = document.getElementById('presentazione'); return v.currentTime < 5 && !v.paused && !v.ended; }, null, { timeout: 8000 }).then(() => true, () => false));
    if (process.env.FOTO) await sp.screenshot({ path: path.join(process.env.FOTO, `musica-invito-${MOTORE}.png`) });
    await sp.touchscreen.tap(195, 300);
    const acceso = await ilTasto();
    prova('un tocco in un punto qualunque accende la musica', !acceso.muto && !acceso.invita, JSON.stringify(acceso));
    // l’orecchio: ciò che esce davvero dal video
    const orecchio = () => sp.evaluate(async () => {
      if (!window.__orecchio) {
        const ctx = new AudioContext(), an = ctx.createAnalyser(); an.fftSize = 2048;
        ctx.createMediaElementSource(document.getElementById('presentazione')).connect(an); an.connect(ctx.destination);
        window.__orecchio = { ctx, an };
      }
      await window.__orecchio.ctx.resume();
      const b = new Float32Array(2048); let alto = 0;
      for (let i = 0; i < 40; i++) { await new Promise((f) => setTimeout(f, 60)); window.__orecchio.an.getFloatTimeDomainData(b); let q = 0; for (const x of b) q += x * x; alto = Math.max(alto, Math.sqrt(q / b.length)); }
      return alto;
    });
    const forteCosi = await orecchio();
    const quanto = `${(20 * Math.log10(forteCosi || 1e-9)).toFixed(1)} dB`;
    if (MOTORE === 'chromium') prova('e si sente davvero (suono misurato all’uscita del video)', forteCosi > 0.02, quanto);
    else console.log(`  --  suono misurato in ${MOTORE}: ${quanto} (annotato, non giudicato)`);
    await sp.evaluate(() => { const b = document.getElementById('audio'), v = document.getElementById('presentazione'); window.__eventi = [];
      for (const t of ['touchend', 'pointerup', 'mouseup', 'click']) window.addEventListener(t, (e) => window.__eventi.push(`${t}>${e.target.id || e.target.nodeName}:${v.muted ? 'muto' : 'suona'}`), true); });
    await sp.click('#audio');
    await sp.touchscreen.tap(195, 300);
    const spento = await ilTasto();
    prova('chi lo spegne col tasto resta nel silenzio anche toccando', spento.muto && !spento.invita, JSON.stringify(spento) + ' ' + (spento.muto ? '' : await sp.evaluate(() => window.__eventi.join(' ') + ' · ' + window.__diario.join(', '))));
    await sp.click('#audio');
    prova('e il tasto lo riaccende', !(await ilTasto()).muto);
    await sp.evaluate(() => window.__lascia());
    prova('col menu pronto e l’audio già acceso nessun invito resta a coprire il gioco', await sp.waitForFunction(() => !document.getElementById('attesa') && !document.getElementById('invito'), null, { timeout: 8000 }).then(() => true, () => false));
  }
  await sala.close();
  // chi non tocca niente: finito il video il gioco nascerebbe muto, e la pagina lo dice. Qui niente «evaluate» prima: varrebbe da gesto
  if (MOTORE === 'chromium') {
    const zitta = await nuovo(severo);
    await zitta.addInitScript(() => { window.__trattieni = new Promise((f) => setTimeout(f, 2000)); });
    const z = await zitta.newPage();
    await z.goto(URL_GIOCO);
    await z.waitForTimeout(8000);
    const invito = await z.waitForSelector('#invito', { timeout: 20000 }).catch(() => null);
    prova('senza nessun tocco, nel menu resta scritto «Tocca per la musica»', !!invito && /musica/i.test(await invito.textContent()));
    if (process.env.FOTO) await z.screenshot({ path: path.join(process.env.FOTO, `musica-nel-menu-${MOTORE}.png`) });
    await z.touchscreen.tap(195, 300);
    prova('e toccando l’invito se ne va: l’audio del gioco è partito', await z.waitForSelector('#invito', { state: 'detached', timeout: 8000 }).then(() => true, () => false));
    await z.reload();                    // chi ha già aperto il gioco: la pagina nuova riparte senza gesti e lo dice di nuovo
    await z.waitForTimeout(8000);
    prova('anche alla seconda apertura, senza tocchi, l’invito c’è', !!await z.waitForSelector('#invito', { timeout: 20000 }).catch(() => null));
    await zitta.close();
    // chi il filmato non lo vede (risparmio dati, meno animazioni): l’invito arriva col menu
    const ferma = await nuovo({ ...severo, reducedMotion: 'reduce' });
    await ferma.addInitScript(() => { window.__trattieni = new Promise((f) => setTimeout(f, 2000)); });
    const f = await ferma.newPage();
    await f.goto(URL_GIOCO);
    await f.waitForTimeout(8000);
    prova('senza filmato l’invito compare nel menu', !!await f.waitForSelector('#invito', { timeout: 20000 }).catch(() => null));
    await f.touchscreen.tap(195, 300);
    prova('  e un tocco accende', await f.waitForSelector('#invito', { state: 'detached', timeout: 8000 }).then(() => true, () => false));
    await ferma.close();
  }

  // sul Mac non si tocca: clic e tasto, e la scritta lo dice. Chi ha già aperto il gioco fa la stessa strada
  if (MOTORE === 'chromium') for (const [come, gesto] of [['un clic', (x) => x.mouse.click(640, 300)], ['un tasto', (x) => x.keyboard.press('Space')]]) {
    const mac = await nuovo({ ...severo, viewport: { width: 1280, height: 800 }, deviceScaleFactor: 1, hasTouch: false });
    await mac.addInitScript(() => { window.__trattieni = new Promise((f) => setTimeout(f, 9000)); });
    const x = await mac.newPage();
    await x.goto(URL_GIOCO);
    await x.waitForSelector('#audio:not([hidden])', { timeout: 15000 }).catch(() => {});
    const testo = await x.textContent('#audio');
    await gesto(x);
    const dopoGesto = await x.evaluate(() => { const v = document.getElementById('presentazione'); return { muto: v.muted, fermo: v.paused }; });
    prova(`sul computer si legge «Clicca per la musica» e ${come} la accende`, testo === 'Clicca per la musica' && !dopoGesto.muto && !dopoGesto.fermo, `${testo} · ${JSON.stringify(dopoGesto)}`);
    prova(`  e nel menu nessun invito: l’audio del gioco è partito`, await x.waitForFunction(() => !document.getElementById('attesa') && !document.getElementById('invito'), null, { timeout: 20000 }).then(() => true, () => false));
    await mac.close();
  }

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
      prova('se brotli non si apre lo dice', chiesti.some((n) => n.endsWith('-br.bin')), await l.textContent('#nota'));
      // i pezzi brotli del primo tentativo possono essere ancora in viaggio: si azzera quando tacciono, se no si contano nel secondo
      for (let n = -1; n !== chiesti.length;) { n = chiesti.length; await l.waitForTimeout(500); }
      chiesti = [];
      await tasto.click();
    }
    await l.waitForFunction(() => window.__arrivati, null, { timeout: 30000 });
    const b = await interi(l);
    prova(rotto ? 'e riprovando prende la copia di sempre' : 'chi apre brotli scarica solo la copia leggera, e intera', b['index.wasm'] === sha(dati['index.wasm']) && b['index.pck'] === sha(dati['index.pck'])
      && chiesti.length > 0 && chiesti.every((n) => n.endsWith('-br.bin') !== rotto), `${chiesti.length} pezzi${rotto ? '' : await l.evaluate(() => window.__vero) ? ', aperti dal browser' : ', aperti dalla prova'}`);
    await leggero.close();
  }

  // un pacchetto preso in gzip quando la copia brotli non c'era resta buono: non si riscarica
  {
    const contesto = await nuovo(), l = await contesto.newPage();
    await l.addInitScript(() => {
      const Vero = window.DecompressionStream;
      // come un browser che apre brotli: qui le copie non si aprono mai, servono solo i nomi
      window.DecompressionStream = function (come) { return come === 'brotli' ? new TransformStream() : new Vero(come); };
      if (location.search.includes('prima')) localStorage.setItem('aurora-pacific-3d-gzip', '1'); else localStorage.removeItem('aurora-pacific-3d-gzip');
    });
    await l.goto(URL_GIOCO + '?prima&scena=menu');
    await l.waitForFunction(() => window.auroraPagina && window.__fs, null, { timeout: 30000 });
    await l.evaluate(() => window.auroraPagina.chiediPacchetto('navi-prova'));
    await l.waitForFunction(() => window.auroraPagina.statoPacchetto('navi-prova') === 2, null, { timeout: 20000 });
    await l.waitForTimeout(500);
    await l.goto(URL_GIOCO + '?scena=volo');
    await l.waitForTimeout(500);
    const resta = await l.evaluate(() => window.auroraPagina.daScaricare('navi-prova'));
    prova('il pacchetto già sul dispositivo non si riscarica nella copia nuova', resta === 0, resta + ' byte');
    await contesto.close();
  }

  // il ritmo fisso della battaglia: solo sull'iPhone, e fra due giri del gioco passano almeno i due quadri
  {
    const contesto = await nuovo({ userAgent: 'Mozilla/5.0 (iPhone; CPU iPhone OS 18_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.5 Mobile/15E148 Safari/604.1' });
    const l = await contesto.newPage();
    await l.goto(URL_GIOCO);
    await l.waitForFunction(() => window.auroraPagina);
    const esito = await l.evaluate(() => new Promise((fine) => {
      const messo = window.auroraPagina.ritmo(30), ore = [];
      const giro = (ora) => {
        ore.push(ora);
        if (ore.length < 20) return window.requestAnimationFrame(giro);
        fine({ messo, minimo: Math.min(...ore.slice(1).map((o, i) => o - ore[i])), tolto: window.auroraPagina.ritmo(0) });
      };
      window.requestAnimationFrame(giro);
    }));
    prova('sull’iPhone il ritmo fisso tiene 33 ms fra un giro e l’altro', esito.messo === 30 && esito.minimo >= 27 && esito.tolto === 0, JSON.stringify(esito));
    await contesto.close();
  }

  // l'iPad vero: Safari dice «Macintosh», solo il tocco lo tradisce
  const ipad = await nuovo({ viewport: { width: 1180, height: 820 }, deviceScaleFactor: 2,
    userAgent: 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.5 Safari/605.1.15' });
  await ipad.addInitScript(() => Object.defineProperty(Navigator.prototype, 'maxTouchPoints', { get: () => 5, configurable: true }));
  const t = await ipad.newPage();
  await t.goto(URL_GIOCO);
  await t.waitForFunction(() => window.__arrivati, null, { timeout: 20000 });
  prova('Godot riconosce l’iPad, che Safari presenta come un Mac', /iPad/.test(await t.evaluate(() => navigator.userAgent)));
  prova('l’iPad non è un telefono: ha tutto pieno', (await t.evaluate(() => window.auroraPagina.telefono())) === false);
  prova('sull’iPad nessun ritmo fisso', (await t.evaluate(() => window.auroraPagina.ritmo(30))) === 0);
  await t.evaluate(() => document.getElementById('canvas').dispatchEvent(new Event('webglcontextlost', { cancelable: true })));
  prova('e l’avviso dice su che dispositivo', (await t.textContent('#nota')).endsWith('iPad 18.5 · prova'), await t.textContent('#nota'));
  await ipad.close();

  // chi è un telefono (immagini ridotte per i mezzi degli altri, sagome che si completano in volo) e chi no
  for (const [chi, si, userAgent] of [
    ['un iPhone', true, 'Mozilla/5.0 (iPhone; CPU iPhone OS 18_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.5 Mobile/15E148 Safari/604.1'],
    ['un telefono Android', true, 'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0 Mobile Safari/537.36'],
    ['un tablet Android', false, 'Mozilla/5.0 (Linux; Android 14; SM-X710) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0 Safari/537.36'],
    ['un computer', false, 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.5 Safari/605.1.15']]) {
    const c = await nuovo({ userAgent });
    const u = await c.newPage();
    await u.goto(URL_GIOCO);
    await u.waitForFunction(() => window.auroraPagina, null, { timeout: 20000 });
    prova(`${chi} ${si ? 'è' : 'non è'} un telefono`, (await u.evaluate(() => window.auroraPagina.telefono())) === si);
    await c.close();
  }

  // la sessione scade a gioco aperto: il pacchetto della missione non arriva e «riprova» dal gioco non basterebbe mai
  const lunga = await nuovo();
  const z = await lunga.newPage();
  await z.goto(URL_GIOCO);
  await z.waitForSelector('#attesa', { state: 'detached', timeout: 20000 });
  senzaAccesso = true;
  await z.evaluate(() => window.auroraPagina.chiediPacchetto('aerei-f4f'));
  const chiede = await z.waitForSelector('#attesa.guasto', { timeout: 10000 }).then(() => true, () => false);
  prova('accesso scaduto mentre si gioca: la pagina chiede di rientrare', chiede && (await z.textContent('#riprova')) === 'Entra' && await z.isVisible('#riprova') && await z.evaluate(() => window.auroraPagina.statoPacchetto('aerei-f4f')) === -1,
    chiede ? await z.textContent('#nota') : 'nessun avviso');
  await lunga.close();
  senzaAccesso = false;

  const affanno = await nuovo();
  const va = await affanno.newPage();
  await va.goto(URL_GIOCO);
  await va.waitForSelector('#attesa', { state: 'detached', timeout: 20000 });
  serverGiu = true;
  await va.evaluate(() => window.auroraPagina.chiediPacchetto('aerei-f4f'));
  await va.waitForTimeout(2500);
  serverGiu = false;
  const passato = await va.waitForFunction(() => window.auroraPagina.statoPacchetto('aerei-f4f') === 2, null, { timeout: 30000 }).then(() => true, () => false);
  prova('errore del server a gioco aperto: non chiede di rientrare e riprova da sé', passato && !(await va.$('#attesa.guasto')), String(await va.evaluate(() => window.auroraPagina.statoPacchetto('aerei-f4f'))));
  await affanno.close();

  const altro = await nuovo();
  const q = await altro.newPage();
  senzaAccesso = true;
  await q.goto(URL_GIOCO);
  await q.waitForSelector('#attesa.guasto', { timeout: 15000 });
  prova('accesso scaduto: lo dice e offre di entrare', (await q.textContent('#riprova')) === 'Entra', await q.textContent('#nota'));
  await Promise.all([q.waitForURL(/torna=/), q.click('#riprova')]);
  prova('il tasto porta all’ingresso e poi di nuovo al gioco', q.url().includes('torna=%2Fgioco%2F'), q.url());
  await altro.close();

  // Davide, 25/12: «si blocca il caricamento». Su una rete debole una richiesta può tacere per sempre senza dare errore
  senzaAccesso = false;
  muta = true;
  const appesa = await nuovo();
  const y = await appesa.newPage();
  await y.goto(URL_GIOCO);
  const passa = await y.waitForFunction(() => window.__arrivati, null, { timeout: 30000 }).then(() => true, () => false);
  const e = passa && await interi(y);
  prova('richieste che tacciono senza errore: si abbandonano e si richiedono', passa && e['index.wasm'] === sha(dati['index.wasm']) && e['index.pck'] === sha(dati['index.pck']),
    passa ? ammutoliti.size + ' richieste ammutolite' : 'ferma a «' + await y.textContent('#nota') + '»');
  ammutoliti.clear();
  await y.evaluate(() => window.auroraPagina.chiediPacchetto('aerei-f4f'));
  prova('anche un pacchetto chiesto a gioco aperto, se la linea tace, arriva lo stesso',
    await y.waitForFunction(() => window.auroraPagina.statoPacchetto('aerei-f4f') === 2, null, { timeout: 30000 }).then(() => true, () => false));
  await appesa.close();
  muta = false;

  // gli script della pagina non arrivano: prima restava ferma e muta
  senzaMotore = true;
  const monca = await nuovo();
  const w = await monca.newPage();
  await w.goto(URL_GIOCO);
  const detto = await w.waitForSelector('#attesa.guasto #riprova', { timeout: 10000 }).then(() => true, () => false);
  prova('il motore non arriva: la pagina lo dice e offre di riprovare', detto, detto ? await w.textContent('#nota') : 'nessun avviso');
  senzaMotore = false;
  if (detto) await w.click('#riprova');
  prova('e al tocco riparte', await w.waitForFunction(() => window.__arrivati, null, { timeout: 20000 }).then(() => true, () => false));
  await monca.close();
  const nuda = await nuovo();
  const k = await nuda.newPage();
  await k.route('**/pagina-*.js', (r) => r.abort());
  await k.goto(URL_GIOCO);
  await k.waitForTimeout(1000);
  prova('neanche pagina.js: il tasto di riserva c’è, nascosto finché non è ora', await k.evaluate(() => getComputedStyle(document.getElementById('soccorso')).animationDelay === '30s' && getComputedStyle(document.getElementById('soccorso')).visibility === 'hidden'));
  await nuda.close();
  prova('col gioco aperto il tasto di riserva non c’è più', await (async () => { const c = await nuovo(); const x = await c.newPage(); await x.goto(URL_GIOCO); await x.waitForFunction(() => window.__arrivati, null, { timeout: 20000 }); const si = await x.evaluate(() => !document.getElementById('soccorso')); await c.close(); return si; })());
} catch (e) {
  prova('la prova è arrivata in fondo', false, e.message.split('\n')[0]);
}
servitore.close();
fs.rmSync(LAVORO, { recursive: true, force: true });
console.log(guai ? `PAGINA: FAIL (${guai})` : 'PAGINA: PASS');
process.exit(guai ? 1 : 0);
