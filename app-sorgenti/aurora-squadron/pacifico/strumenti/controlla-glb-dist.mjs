// Aurora Squadron: Pacific 1942 — controlla i modelli CHE ARRIVANO ONLINE (la build in dist/), dopo `vite build`.
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/controlla-glb-dist.mjs
// Parte da `npm run build` (e quindi dal workflow): se un controllo fallisce la pubblicazione si ferma.
//
// Difetto da cui nasce (Davide, 18/12: «vedo i modelli a blocchi tuoi e non più quelli di prima», nel menu e in volo):
// il 16/12 sera una build comprimeva i modelli con meshopt DOPO che Vite aveva scelto il nome del file (nome = impronta del
// file originale), e un service worker li teneva in memoria per nome. Tornati alla versione senza compressione, i nomi erano gli
// stessi ma il contenuto no: il browser serviva alla pagina nuova i modelli compressi vecchi, che non sa leggere, e ogni
// modello ripiegava su quello fatto in codice. Qui si controlla che non possa più succedere:
//   1. ogni .glb di dist/assets è IDENTICO al suo sorgente (nome uguale = contenuto uguale: nessuna trasformazione dopo l'impronta);
//   2. nessun .glb richiede un decoder (meshopt, draco, basis) che il gioco non ha: lo leggerebbe solo con un'estensione in più;
//   3. un sw.js in dist/ è solo lo «spegnitore» (public/sw.js): niente `fetch`, niente memoria; il gioco non registra
//      service worker finché non si cambia questo controllo apposta (cache per nome + modelli che cambiano = modelli vecchi).
import fs from 'node:fs'; import path from 'node:path'; import crypto from 'node:crypto';
import { PAC, RAD } from './comune.mjs';

let errori = 0;
const ok = (nome, si, d = '') => { console.log(`${si ? 'ok  ' : 'NO  '} ${nome}${d ? '  ' + d : ''}`); if (!si) errori++; };
const sha = b => crypto.createHash('sha256').update(b).digest('hex');

const ASSETS = path.join(RAD, 'assets');
if (!fs.existsSync(ASSETS)) { console.log('NO   dist/assets non c\'è: lanciare prima vite build'); process.exit(1); }

// ---- i sorgenti: src/**/<nome>.glb ----
const sorgenti = new Map();   // nome senza estensione → percorso
(function cerca(d) {
  for (const e of fs.readdirSync(d, { withFileTypes: true })) {
    const p = path.join(d, e.name);
    if (e.isDirectory()) cerca(p);
    else if (e.name.endsWith('.glb')) sorgenti.set(e.name.slice(0, -4), p);
  }
})(path.join(PAC, 'src'));

// ---- intestazione JSON di un .glb ----
function intestazione(b) {
  if (b.readUInt32LE(0) !== 0x46546c67) throw new Error('non è un GLB');
  const lung = b.readUInt32LE(12);
  return JSON.parse(b.subarray(20, 20 + lung).toString('utf8'));
}

// decoder che il gioco sa davvero usare: cercati nel codice
const codice = (() => { let t = ''; (function cerca(d) { for (const e of fs.readdirSync(d, { withFileTypes: true })) { const p = path.join(d, e.name); if (e.isDirectory()) { if (e.name !== 'vendor') cerca(p); } else if (/\.(js|mjs)$/.test(e.name)) t += fs.readFileSync(p, 'utf8') + '\n'; } })(path.join(PAC, 'src')); return t; })();
const DECODER = { EXT_meshopt_compression: /setMeshoptDecoder/, KHR_draco_mesh_compression: /setDRACOLoader/, KHR_texture_basisu: /setKTX2Loader/ };

const glb = fs.readdirSync(ASSETS).filter(f => f.endsWith('.glb'));
ok('dist: ci sono modelli .glb', glb.length >= 40, `${glb.length} file`);
let senzaSorgente = [], diversi = [], conDecoder = [];
for (const f of glb) {
  const nome = f.replace(/-[A-Za-z0-9_-]{8}\.glb$/, '');
  const b = fs.readFileSync(path.join(ASSETS, f));
  const src = sorgenti.get(nome);
  if (!src) senzaSorgente.push(f);
  else if (sha(b) !== sha(fs.readFileSync(src))) diversi.push(f);
  let h; try { h = intestazione(b); } catch (e) { diversi.push(`${f} (${e.message})`); continue; }
  for (const x of h.extensionsRequired || []) if (DECODER[x] && !DECODER[x].test(codice)) conDecoder.push(`${f}: ${x}`);
}
ok('dist: ogni modello è identico al suo sorgente (nome uguale = contenuto uguale: niente compressione dopo l\'impronta)', senzaSorgente.length === 0 && diversi.length === 0,
  [senzaSorgente.length ? `senza sorgente: ${senzaSorgente.slice(0, 4).join(', ')}` : '', diversi.length ? `diversi: ${diversi.slice(0, 4).join(', ')}` : ''].filter(Boolean).join('; '));
ok('dist: nessun modello richiede un decoder che il gioco non ha (meshopt, draco, basis)', conDecoder.length === 0, conDecoder.slice(0, 4).join('; '));

// ---- service worker ----
const sw = path.join(RAD, 'sw.js');
if (fs.existsSync(sw)) {
  const t = fs.readFileSync(sw, 'utf8');
  ok('dist/sw.js è solo lo «spegnitore»: si cancella e svuota la memoria, non intercetta richieste', /unregister\(\)/.test(t) && /caches\.delete/.test(t) && !/addEventListener\(\s*['"]fetch['"]/.test(t) && !/respondWith/.test(t));
} else {
  ok('dist/sw.js (lo «spegnitore» dei service worker del 16/12) c\'è', false, 'manca public/sw.js: i browser con il vecchio service worker continuano a servire modelli vecchi');
}
const registra = /serviceWorker\s*\.\s*register\s*\(/.test(codice);
ok('il gioco non registra service worker (la memoria per nome + modelli che cambiano = modelli vecchi; si cambia questo controllo solo apposta)', !registra);

console.log(errori ? `\n${errori} controlli falliti` : '\nmodelli online: ok');
process.exit(errori ? 1 : 0);
