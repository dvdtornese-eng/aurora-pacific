#!/usr/bin/env node
// Gli effetti dentro un browser vero: esporta le sole inquadrature di prove/effetti, apre la pagina, fa scoppiare e bruciare, guarda i colori.
//   node godot/strumenti/effetti/prova-browser.mjs [--motore chromium|webkit] [--formati iphone-lato,iphone,ipad] [--inquadrature scoppia,cade]
//        [--da CARTELLA]     un progetto già importato da copiare (più svelto): in GitHub la copia che ha fatto esporta.mjs --per web
//        [--esporta no]      riusa il pacchetto dell'ultima volta
// «webkit» è il motore di Safari, ma su Linux e senza scheda grafica: dice se gli effetti si vedono, non quanto corrono su un iPhone.
// Foto, console e resoconto.json in godot-prove/uscite/effetti-<motore>/. Uscite: 0 bene, 1 difetto, 2 non verificato.
import fs from 'node:fs';
import http from 'node:http';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { createRequire } from 'node:module';
import { RADICE, godot } from '../collaudi/comune.mjs';

const op = {};
for (let i = 2; i < process.argv.length; i += 2) op[process.argv[i].replace(/^--/, '')] = process.argv[i + 1];
const SCHERMI = { iphone: [390, 844], 'iphone-lato': [844, 390], ipad: [820, 1180], 'ipad-lato': [1180, 820], mac: [1440, 900] };
const GIOCO = path.join(RADICE, 'godot'), COPIA = path.join(RADICE, 'godot-prove/.lavoro/effetti-web'), PACCO = path.join(RADICE, 'godot-prove/pacchi/effetti-web');
const AEREI = ['a6m', 'f6f'];         // quelli delle inquadrature che si guardano nel browser
const TIPI = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png' };

/** Il preset «Web» del gioco, senza ciò che le foto degli effetti non usano. */
function preset() {
  const pezzi = fs.readFileSync(path.join(GIOCO, 'export_presets.cfg'), 'utf8').split(/(?=^\[preset\.)/m), n = pezzi.find((p) => /^platform="Web"/m.test(p)).match(/^\[preset\.(\d+)\]/)[1];
  const via = ['isole/dati/*', 'dati/mappe/*', 'nuvole/volume/*', 'android/*', 'uscite/*', '*.md', 'PROPRIETA.json', 'audio/*.ogg', 'personaggi/*.ogg'];
  via.push(...['personaggi', 'interfaccia'].flatMap((c) => ['webp', 'png', 'glb'].map((x) => `${c}/*.${x}`)), ...['terra', 'ordigni', 'navi', 'edifici'].map((c) => `mezzi/${c}/*`));
  via.push(...fs.readdirSync(path.join(GIOCO, 'mezzi/aerei'), { withFileTypes: true }).filter((d) => d.isDirectory() && !AEREI.includes(d.name)).map((d) => `mezzi/aerei/${d.name}/*`));
  for (const c of ['effetti', ...AEREI.map((a) => `mezzi/aerei/${a}`)]) {      // il browser usa le immagini da telefono: le altre restano a casa
    const f = fs.readdirSync(path.join(GIOCO, c), { recursive: true });
    via.push(...f.filter((x) => x.endsWith('_telefono.webp')).map((x) => x.replace('_telefono.webp', '.webp')).filter((x) => f.includes(x)).map((x) => `${c}/${x}`));
  }
  return pezzi.filter((p) => p.startsWith(`[preset.${n}]`) || p.startsWith(`[preset.${n}.`)).join('').replaceAll(`[preset.${n}`, '[preset.0').replace(/^exclude_filter=.*$/m, `exclude_filter="${via.join(', ')}"`);
}

function esporta() {
  const copia = (da, a) => { const r = spawnSync('cp', ['-ru', `${da}/.`, a]); if (r.status) throw new Error(`cp: ${r.stderr}`); };
  fs.mkdirSync(COPIA, { recursive: true });
  if (op.da) copia(path.resolve(op.da), COPIA);
  for (const c of op.da ? ['prove', 'effetti'] : ['.']) { fs.mkdirSync(path.join(COPIA, c), { recursive: true }); copia(path.join(GIOCO, c), path.join(COPIA, c)); }
  fs.writeFileSync(path.join(COPIA, 'export_presets.cfg'), preset());
  fs.writeFileSync(path.join(COPIA, 'project.godot'), fs.readFileSync(path.join(GIOCO, 'project.godot'), 'utf8').replace(/^run\/main_scene=.*$/m, 'run/main_scene="res://prove/effetti/foto.tscn"'));
  fs.mkdirSync(PACCO, { recursive: true });
  for (const passo of [['--import'], ['--export-release', 'Web', path.join(PACCO, 'index.html')]]) {
    const r = spawnSync(godot(), ['--headless', '--path', COPIA, ...passo], { encoding: 'utf8', maxBuffer: 1 << 28 });
    if (r.status !== 0) throw new Error(`Godot ${passo[0]}: ${(r.stdout + r.stderr).split('\n').filter((x) => /ERROR/.test(x)).slice(0, 5).join(' | ')}`);
  }
}

function servi() {
  const s = http.createServer((q, r) => {
    const u = new URL(q.url, 'http://x'), f = path.join(PACCO, u.pathname === '/' ? 'index.html' : path.normalize(u.pathname));
    if (!fs.existsSync(f)) { r.writeHead(204); return r.end(); }
    r.writeHead(200, { 'content-type': TIPI[path.extname(f)] || 'application/octet-stream' });
    if (path.basename(f) !== 'index.html') return fs.createReadStream(f).pipe(r);
    return r.end(fs.readFileSync(f, 'utf8').replace('"args":[]', `"args":${JSON.stringify(['--fixed-fps', '15', '--', ...u.searchParams.getAll('a')])}`));
  });
  return new Promise((fatto) => { s.listen(0, '127.0.0.1', () => fatto(s)); });
}

async function apri(motore, nome, porta, dove, scelte) {
  const [width, height] = SCHERMI[nome], righe = [], difetti = [], prese = new Set(), t0 = Date.now();
  const pw = createRequire(import.meta.url)(process.env.PLAYWRIGHT || 'playwright');
  const browser = motore === 'webkit' ? await pw.webkit.launch() : await pw.chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  const pagina = await (await browser.newContext({ viewport: { width, height }, hasTouch: true, isMobile: true })).newPage();
  let chiusa = false;
  pagina.on('console', (m) => righe.push(m.text()));
  pagina.on('pageerror', (e) => difetti.push(`errore della pagina: ${e.message.slice(0, 200)}`));
  pagina.on('crash', () => { chiusa = true; });
  const args = ['--profilo=web', '--giudica', '--misura', '--foto=user://f', `--larga=${Math.min(width, 450)}`, `--inquadrature=${scelte.join(',')}`];
  await pagina.goto(`http://127.0.0.1:${porta}/?${args.map((a) => `a=${encodeURIComponent(a)}`).join('&')}`);
  while (!chiusa && prese.size < scelte.length && Date.now() - t0 < Number(op.attesa || 420) * 1000) {
    await new Promise((f) => { setTimeout(f, 1000); });
    for (const [n, dati] of Object.entries(await pagina.evaluate(() => window.foto || {}).catch(() => ({})))) {
      if (!prese.has(n)) { prese.add(n); fs.writeFileSync(path.join(dove, `${nome}-${n}`), Buffer.from(dati, 'base64')); }
    }
  }
  if (chiusa) difetti.push('la pagina si è chiusa da sola');
  if (prese.size < scelte.length) difetti.push(`arrivate ${prese.size} inquadrature su ${scelte.length}`);
  difetti.push(...righe.filter((r) => /^NO  /.test(r)));
  // la pagina di tornil.it qui non c'è: che manchi è giusto
  for (const r of new Set(righe)) if (/ERROR:|CONTEXT_LOST|out of memory/i.test(r) && !r.includes('auroraPagina')) difetti.push(r.split('\n')[0].slice(0, 200));
  if (!righe.some((r) => /^ok  /.test(r))) difetti.push('nessun colore controllato');
  fs.writeFileSync(path.join(dove, `${nome}.txt`), righe.join('\n'));
  await browser.close().catch(() => {});
  const chiamate = Math.max(0, ...righe.map((r) => Number(r.match(/chiamate (\d+)/)?.[1] || 0)));
  return { schermo: nome, secondi: Math.round((Date.now() - t0) / 1000), chiamate, visti: righe.filter((r) => /^ok  /.test(r)).length, difetti };
}

try {
  const motore = op.motore || 'chromium', dove = path.join(RADICE, 'godot-prove/uscite', `effetti-${motore}`), scelte = (op.inquadrature || 'scoppia,cade,bomba-nave,fuma').split(',');
  if (op.esporta !== 'no') esporta();
  fs.rmSync(dove, { recursive: true, force: true }); fs.mkdirSync(dove, { recursive: true });
  const server = await servi(), esiti = [];
  for (const nome of (op.formati || 'iphone-lato,iphone').split(',')) {
    const e = await apri(motore, nome, server.address().port, dove, scelte);
    esiti.push(e);
    console.log(`${e.difetti.length ? 'ERRORE' : 'ok    '} effetti ${motore} ${nome}: ${e.visti} colori giusti, al massimo ${e.chiamate} chiamate di disegno, ${e.secondi} s`);
    for (const d of e.difetti.slice(0, 12)) console.log(`       ${d}`);
  }
  fs.writeFileSync(path.join(dove, 'resoconto.json'), JSON.stringify({ motore, esiti }, null, 2));
  process.exit(esiti.some((e) => e.difetti.length) ? 1 : 0);
} catch (e) {
  console.error(`NON VERIFICATO: ${e.message}`);
  process.exit(2);
}
