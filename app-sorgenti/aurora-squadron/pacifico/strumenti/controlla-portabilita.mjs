// Controllo di portabilità (18/12): il gioco deve comportarsi in modo identico ovunque stia la cartella.
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/controlla-portabilita.mjs [--senza-browser]
// Gira in `npm run build` DOPO la compilazione (e nel workflow). Cinque controlli, ognuno dice cosa protegge:
//  1. Nei sorgenti del gioco nessun percorso del computer (/Users, /home, C:\...) né indirizzo di sviluppo (localhost).
//  2. Nei sorgenti e nella build nessun indirizzo «dalla radice» (/modelli/x.glb) per le risorse: solo relativi.
//     Fanno eccezione i soli indirizzi del SERVER del sito (ELENCO_SERVER qui sotto): non sono nel gioco, sono il contratto con tornil.
//  3. Il repo viene COPIATO in una cartella con altro nome e con uno spazio nel percorso, e compilato lì: ogni file della build
//     deve essere identico (stesso nome, stessi byte) a quello compilato nel posto vero.
//  4. La build non contiene il percorso del computer che l'ha compilata.
//  5. (se c'è un browser) la build si apre da due indirizzi diversi, uno alla radice e uno dentro cartelle con nome strano: stesse
//     risorse richieste, nessun errore di pagina, nessuna risorsa mancante. Senza browser si salta e lo si dice.
import fs from 'node:fs'; import path from 'node:path'; import os from 'node:os'; import http from 'node:http';
import crypto from 'node:crypto'; import { execFileSync } from 'node:child_process';
import { PAC, REPO, RAD, lanciaBrowser } from './comune.mjs';

let errori = 0;
const ok = (nome, si, d = '') => { console.log(`${si ? 'ok  ' : 'NO  '} ${nome}${d ? '  ' + d : ''}`); if (!si) errori++; };
const senzaBrowser = process.argv.includes('--senza-browser');

// Gli unici indirizzi dalla radice del SITO che il gioco può usare: parlano col server (repo privato tornil), non con file del gioco.
const ELENCO_SERVER = [/^\/api\//, /^\/dashboard/, /^\/\?torna=/, /^\/p\//, /^\/apps\/aurora-squadron\/pacifico\/$/, /^\/$/];

function elenca(dir, filtro = () => true, base = dir, fuori = []) {
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    const f = path.join(dir, e.name);
    if (e.isDirectory()) elenca(f, filtro, base, fuori); else if (filtro(f)) fuori.push(path.relative(base, f).split(path.sep).join('/'));
  }
  return fuori;
}
const SALTA_SRC = /[\\/](vendor|node_modules)[\\/]/;
const sorgenti = elenca(PAC, f => /\.(js|mjs|html|css|json)$/.test(f) && !SALTA_SRC.test(f) && !/[\\/]strumenti[\\/]/.test(f) && !/[\\/]public[\\/]modelli[\\/]/.test(f));

// 1. percorsi del computer
{
  const re = /(?:["'`(])(\/Users\/|\/home\/[a-z]|[A-Za-z]:\\\\|\/mnt\/|\/opt\/|\/tmp\/|localhost[:/]|127\.0\.0\.1)/;
  const male = [];
  for (const f of sorgenti) { const t = fs.readFileSync(path.join(PAC, f), 'utf8'); t.split('\n').forEach((r, i) => { if (re.test(r)) male.push(`${f}:${i + 1}`); }); }
  ok('sorgenti del gioco: nessun percorso del computer né localhost', male.length === 0, male.slice(0, 5).join(' '));
}

// 2. indirizzi dalla radice
function radiciAssolute(testo) {
  const trovati = [];
  // src="/x", href="/x", url(/x), fetch('/x'), new URL('/x'), new Audio('/x'), import('/x'), con apice o virgolette
  const re = /(?:\b(?:src|href|action|poster)=|url\(|fetch\(|new URL\(|new Audio\(|import\(|\.load\(|\.loadAsync\(|\.src\s*=\s*)\s*["'`]?(\/[^\s"'`)>]*)/g;
  for (const m of testo.matchAll(re)) { const u = m[1]; if (u.startsWith('//')) continue; if (!ELENCO_SERVER.some(r => r.test(u))) trovati.push(u); }
  return trovati;
}
{
  const male = [];
  for (const f of sorgenti.filter(f => !f.startsWith('src/lingua/'))) { for (const u of radiciAssolute(fs.readFileSync(path.join(PAC, f), 'utf8'))) if (!(f === 'index.html' && fs.existsSync(path.join(PAC, 'public', u.split(/[?#]/)[0])))) male.push(`${f}: ${u}`); }  // index.html può chiamare i file di public/ con /nome: il compilatore li rende relativi
  ok('sorgenti: nessuna risorsa chiamata «dalla radice» (solo indirizzi relativi)', male.length === 0, male.slice(0, 5).join(' | '));
  const dist = elenca(RAD, f => /\.(js|css|html)$/.test(f));
  const maleDist = [];
  for (const f of dist) { for (const u of radiciAssolute(fs.readFileSync(path.join(RAD, f), 'utf8'))) maleDist.push(`${f}: ${u}`); }
  ok('build: nessuna risorsa chiamata «dalla radice»', maleDist.length === 0, maleDist.slice(0, 5).join(' | '));
  const idx = fs.readFileSync(path.join(RAD, 'index.html'), 'utf8');
  ok('build: index.html usa solo percorsi relativi per script e stili', !/(?:src|href)="\/(?!\/)/.test(idx.replace(/<a [^>]*>/g, '')));
}

// 3. copia in un'altra cartella, compilata lì, identica
function manifesto(dir) {
  const m = new Map();
  for (const f of elenca(dir)) m.set(f, crypto.createHash('sha256').update(fs.readFileSync(path.join(dir, f))).digest('hex'));
  return m;
}
const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'portabilita con spazio-'));
let copiaRAD = null;
try {
  const radice = path.join(tmp, 'un-altro-nome', 'gioco spostato');
  const escludi = new Set(['node_modules', 'dist', '.git']);
  fs.cpSync(REPO, radice, { recursive: true, filter: s => !escludi.has(path.basename(s)) });
  // node_modules COPIATO (non un collegamento: con un collegamento il compilatore vede un altro percorso e cambia i nomi dei file).
  // Con `cp -al` sono collegamenti rigidi: istantaneo e senza spazio; se non si può (altro disco, Windows) si copia davvero.
  try { execFileSync('cp', ['-al', path.join(REPO, 'node_modules'), path.join(radice, 'node_modules')], { stdio: 'ignore' }); }
  catch { fs.cpSync(path.join(REPO, 'node_modules'), path.join(radice, 'node_modules'), { recursive: true }); }
  let versione = 'dev'; try { versione = execFileSync('git', ['rev-parse', '--short', 'HEAD'], { cwd: REPO, stdio: ['ignore', 'pipe', 'ignore'] }).toString().trim() || 'dev'; } catch { /* niente git */ }
  const viteBin = path.join(REPO, 'node_modules/vite/bin/vite.js');
  const conf = path.relative(REPO, path.join(PAC, 'vite.config.js'));
  let compilata = true;
  try { execFileSync(process.execPath, [viteBin, 'build', '--config', conf], { cwd: radice, env: { ...process.env, AURORA_VERSIONE: versione }, stdio: ['ignore', 'pipe', 'pipe'] }); }
  catch (e) { compilata = false; ok('copia spostata: la compilazione riesce', false, String(e.stderr || e.message).split('\n').slice(-3).join(' ')); }
  copiaRAD = path.join(radice, path.relative(REPO, RAD));
  if (compilata) {
    ok('copia spostata (altro nome, spazio nel percorso): la compilazione riesce', fs.existsSync(path.join(copiaRAD, 'index.html')));
    const a = manifesto(RAD), b = manifesto(copiaRAD);
    const diversi = [...new Set([...a.keys(), ...b.keys()])].filter(f => a.get(f) !== b.get(f));
    ok(`copia spostata: ${a.size} file identici alla build originale`, diversi.length === 0 && a.size === b.size, diversi.slice(0, 5).join(' '));
    // 4. nessun percorso del computer dentro la build
    const cercati = [REPO, radice, tmp, os.homedir()].filter(p => p.length > 4);
    const presenti = [];
    for (const f of elenca(RAD, f => /\.(js|css|html|json|mjs)$/.test(f))) { const t = fs.readFileSync(path.join(RAD, f), 'utf8'); for (const c of cercati) if (t.includes(c)) presenti.push(`${f} (${c})`); }
    ok('build: nessun percorso del computer che l\'ha compilata', presenti.length === 0, presenti.slice(0, 3).join(' | '));
  }

  // 5. stesso comportamento da due indirizzi diversi (se c'è un browser)
  if (senzaBrowser) console.log('salta 5: --senza-browser');
  else {
    let browser = null;
    try { browser = await lanciaBrowser({ args: ['--no-sandbox', '--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] }); }
    catch (e) { console.log(`salta 5: nessun browser disponibile (${String(e.message).split('\n')[0]})`); }
    if (browser) {
      const mime = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.webp': 'image/webp', '.png': 'image/png', '.jpg': 'image/jpeg', '.glb': 'model/gltf-binary', '.woff2': 'font/woff2', '.wasm': 'application/wasm', '.mp3': 'audio/mpeg', '.svg': 'image/svg+xml', '.webmanifest': 'application/manifest+json' };
      const servi = (cartella, prefisso) => new Promise(res => {
        const s = http.createServer((q, r) => {
          let p; try { p = decodeURIComponent(new URL(q.url, 'http://x').pathname); } catch { r.statusCode = 400; return r.end(); }
          if (!p.startsWith(prefisso)) { r.statusCode = 404; return r.end(); }
          p = p.slice(prefisso.length) || 'index.html'; const f = path.join(cartella, p);
          if (!f.startsWith(cartella) || !fs.existsSync(f) || fs.statSync(f).isDirectory()) { r.statusCode = 404; return r.end(); }
          r.setHeader('content-type', mime[path.extname(f)] || 'application/octet-stream'); fs.createReadStream(f).pipe(r);
        }).listen(0, () => res(s));
      });
      const prova = async (cartella, prefisso) => {
        const s = await servi(cartella, prefisso); const porta = s.address().port;
        const ctx = await browser.newContext({ viewport: { width: 844, height: 390 } }); const pag = await ctx.newPage();
        const richieste = new Set(), mancanti = new Set(), errPag = [];
        pag.on('response', r => { if (/^(blob|data):/.test(r.url())) return; const u = new URL(r.url()); if (u.origin !== `http://localhost:${porta}` && u.origin !== `http://127.0.0.1:${porta}`) return; const ass = decodeURIComponent(u.pathname); if (ass === '/favicon.ico' || ass.startsWith('/api/')) return;   // /api/ è il server del sito (tornil), non c'è in prova
           if (!ass.startsWith(prefisso)) { mancanti.add(`FUORI dalla cartella del gioco: ${ass} (${r.status()})`); return; } const rel = ass.slice(prefisso.length); if (rel.startsWith('api/')) return; richieste.add(rel); if (r.status() >= 400) mancanti.add(`${rel} (${r.status()})`); });
        let inVolo = 0, richiesteTotali = 0;
        pag.on('request', () => { inVolo++; richiesteTotali++; }); pag.on('requestfinished', () => { inVolo--; }); pag.on('requestfailed', () => { inVolo--; });
        pag.on('pageerror', e => errPag.push(String(e.message).split('\n')[0]));
        await pag.goto(`http://127.0.0.1:${porta}${prefisso}?intro=0&test=1`, { waitUntil: 'load', timeout: 60000 }).catch(e => errPag.push('goto: ' + e.message));
        // Si aspetta che la pagina smetta di chiedere risorse (nessuna richiesta in corso e nessuna nuova per 2,5 s, al massimo 45 s):
        // un tempo fisso rendeva il controllo instabile, perché le risorse caricate «con calma» arrivano in momenti diversi.
        await pag.waitForTimeout(500);
        for (let fermo = 0, t0 = Date.now(); fermo < 2500 && Date.now() - t0 < 45000;) {
          const prima = richiesteTotali; await pag.waitForTimeout(250);
          fermo = (inVolo === 0 && richiesteTotali === prima) ? fermo + 250 : 0;
        }
        await ctx.close(); s.close();
        return { richieste: [...richieste].filter(x => x !== '').sort(), mancanti: [...mancanti].sort(), errPag };
      };
      try {
        const A = await prova(RAD, '/apps/aurora-squadron/pacifico/');
        const B = await prova(copiaRAD, '/un/altro posto/qualsiasi/g/');
        ok('browser: la pagina si apre senza errori (indirizzo del sito)', A.errPag.length === 0 && A.richieste.length > 3, A.errPag.slice(0, 2).join(' | ') || `${A.richieste.length} risorse`);
        ok('browser: la pagina si apre senza errori (copia in cartelle con nome strano)', B.errPag.length === 0 && B.richieste.length > 3, B.errPag.slice(0, 2).join(' | ') || `${B.richieste.length} risorse`);
        ok('browser: nessuna risorsa mancante da nessuno dei due indirizzi', A.mancanti.length === 0 && B.mancanti.length === 0, [...A.mancanti, ...B.mancanti].slice(0, 4).join(' | '));
        // Una risorsa chiesta da un solo indirizzo può dipendere dal momento in cui il gioco la carica (a calma): conta che ESISTA nella
        // build di entrambi (le due cartelle sono già verificate identiche byte per byte) e che nessuna manchi (controllo sopra).
        const diff = [...new Set([...A.richieste, ...B.richieste])].filter(x => !(A.richieste.includes(x) && B.richieste.includes(x)));
        const mancaDove = diff.filter(x => !fs.existsSync(path.join(RAD, x)) || !fs.existsSync(path.join(copiaRAD, x)));
        ok('browser: le risorse richieste esistono in entrambe le cartelle', mancaDove.length === 0, mancaDove.slice(0, 4).join(' | ') || `${A.richieste.length} e ${B.richieste.length} richieste${diff.length ? `, ${diff.length} solo da un lato per i tempi di caricamento` : ', uguali'}`);
      } finally { await browser.close(); }
    }
  }
} finally { fs.rmSync(tmp, { recursive: true, force: true }); }

console.log(errori ? `\n${errori} controlli di portabilità NON passati.` : '\nPortabilità: tutto a posto.');
process.exit(errori ? 1 : 0);
