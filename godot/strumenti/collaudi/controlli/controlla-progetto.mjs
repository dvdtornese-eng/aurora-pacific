#!/usr/bin/env node
// Controlli su un progetto Godot senza disegnarlo.
// Uso: node godot/strumenti/collaudi/controlli/controlla-progetto.mjs --progetto <cartella> [--json <file>]
//      facoltativi: --permessi <file>
// Esce con 0 (verde), 1 (difetti), 2 (non ha potuto lavorare). Il progetto non viene mai modificato.
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const QUI = path.dirname(fileURLToPath(import.meta.url));
const RADICE = path.resolve(QUI, '../../../..');
const opzioni = {};
for (let i = 2; i < process.argv.length; i += 2) opzioni[process.argv[i].replace(/^--/, '')] = process.argv[i + 1];

const NOMI = ['importazione', 'script', 'shader', 'scene e risorse', 'riferimenti', '3D costruito in codice', 'modelli 3D',
  'progetto Godot', 'segreti', 'percorsi del computer', 'file grandi', 'conflitti git', 'audio e font'];
const righe = new Map(NOMI.map((n) => [n, { difetti: [], note: [], contati: 0, mancato: '' }]));
const difetto = (riga, testo) => { const d = righe.get(riga).difetti; if (!d.includes(testo)) d.push(testo); };
const nota = (riga, testo) => righe.get(riga).note.push(testo);
const conta = (riga, n = 1) => { righe.get(riga).contati += n; };
const mancato = (riga, perche) => { righe.get(riga).mancato = perche; };

function chiudi(titolo) {
  const uscita = [...righe].map(([nome, r]) => {
    const esito = r.difetti.length ? 'rosso' : (r.mancato || !r.contati) ? 'non verificato' : 'verde';
    const parti = r.difetti.length ? r.difetti : r.mancato ? [r.mancato] : r.contati ? [`controllati: ${r.contati}`] : ['nessun elemento di questo tipo'];
    const troppi = parti.length > 25 ? [`… e altri ${parti.length - 25}`] : [];
    return { nome, esito, dettaglio: [...parti.slice(0, 25), ...troppi, ...r.note].join('; ') };
  });
  const bloccato = [...righe.values()].some((r) => r.mancato) || ![...righe.values()].some((r) => r.contati);
  const esito = uscita.some((r) => r.esito === 'rosso') ? 'rosso' : bloccato ? 'non verificato' : 'verde';
  const rapporto = { titolo, esito, righe: uscita };
  if (opzioni.json) {
    fs.mkdirSync(path.dirname(path.resolve(opzioni.json)), { recursive: true });
    fs.writeFileSync(opzioni.json, JSON.stringify(rapporto, null, 2) + '\n');
  }
  console.log(`${titolo}: ${esito.toUpperCase()}`);
  for (const r of uscita) console.log(`  [${r.esito}] ${r.nome}: ${r.dettaglio}`);
  process.exit(esito === 'verde' ? 0 : esito === 'rosso' ? 1 : 2);
}

const progetto = path.resolve(opzioni.progetto || '');
if (!opzioni.progetto || !fs.existsSync(path.join(progetto, 'project.godot'))) {
  console.error('Manca --progetto <cartella con project.godot>. Non verificato.');
  process.exit(2);
}

// ---------- elenco dei file (tutto tranne .godot e .git) ----------
const file = [];      // percorsi relativi con la barra /
const cartelle = [''];
const ignorate = [];  // cartelle con .gdignore: Godot non le vede
(function gira(rel) {
  const voci = fs.readdirSync(path.join(progetto, rel), { withFileTypes: true });
  if (voci.some((v) => v.name === '.gdignore')) ignorate.push(rel + '/');
  for (const v of voci) {
    const r = rel ? `${rel}/${v.name}` : v.name;
    if (v.name === '.godot' || v.name === '.git') continue;
    if (v.isSymbolicLink()) difetto('file grandi', `collegamento simbolico, non portabile: ${r}`);
    else if (v.isDirectory()) { cartelle.push(r); gira(r); }
    else if (v.isFile()) file.push(r);
  }
})('');
const visto = file.filter((f) => !ignorate.some((c) => f.startsWith(c)));
const est = (f) => path.extname(f).slice(1).toLowerCase();
const leggi = (f) => fs.readFileSync(path.join(progetto, f), 'utf8');
const json = (p, riga) => { try { return JSON.parse(fs.readFileSync(p, 'utf8')); } catch (e) { if (fs.existsSync(p)) difetto(riga, `file JSON illeggibile: ${path.basename(p)}`); return null; } };

const permessi = json(opzioni.permessi || path.join(QUI, 'permessi.json'), '3D costruito in codice') || {};
const relProgetto = path.relative(RADICE, progetto).split(path.sep).join('/');

// ---------- lettura del testo: stringhe e codice senza commenti ----------
function scomponi(testo, commento) {
  const stringhe = [];
  let codice = '';
  let i = 0;
  while (i < testo.length) {
    const c = testo[i];
    if (commento === '#' && c === '#') { while (i < testo.length && testo[i] !== '\n') i++; continue; }
    if (commento === '//' && testo.startsWith('//', i)) { while (i < testo.length && testo[i] !== '\n') i++; continue; }
    if (commento === '//' && testo.startsWith('/*', i)) { const f = testo.indexOf('*/', i + 2); i = f < 0 ? testo.length : f + 2; codice += ' '; continue; }
    if (c === '"' || (commento === '#' && c === "'")) {
      const tre = testo.startsWith(c.repeat(3), i) ? c.repeat(3) : c;
      let j = i + tre.length;
      while (j < testo.length && !testo.startsWith(tre, j)) j += testo[j] === '\\' ? 2 : 1;
      const riga = testo.slice(testo.lastIndexOf('\n', i) + 1, (testo.indexOf('\n', j) + 1 || testo.length + 1) - 1);
      stringhe.push({ s: testo.slice(i + tre.length, j), dopo: testo.slice(j + tre.length, j + tre.length + 8), riga });
      codice += testo.slice(i, j + tre.length);
      i = j + tre.length;
      continue;
    }
    codice += c;
    i++;
  }
  return { stringhe, codice };
}

// ---------- riferimenti res:// e uid:// ----------
const esistenti = new Set([...file, ...cartelle]);
const minuscole = new Map([...esistenti].map((f) => [f.toLowerCase(), f]));
const perNome = new Map();
for (const f of file) {
  const k = f.toLowerCase();
  if (perNome.has(k)) difetto('riferimenti', `due file uguali salvo le maiuscole: ${perNome.get(k)} e ${f}`);
  perNome.set(k, f);
}
const uidUsati = new Map();
const attesi = new Set();
const usati = new Set();   // file e cartelle nominati dagli script del gioco
const forse = new Set(visto.filter((f) => est(f) === 'gd' && /\b(ResourceLoader\.exists|file_exists|dir_exists\w*)\(/.test(leggi(f))));
function riferimento(da, s, dopo = '', riga = '') {
  if (s.startsWith('uid://')) { if (/^uid:\/\/[a-z0-9]+$/.test(s)) uidUsati.set(s, da); return; }
  let p = s.replace(/^\*/, '');
  if (!p.startsWith('res://')) return;
  conta('riferimenti');
  p = p.slice(6).split('::')[0];
  if (p.startsWith('.godot/')) return;
  // percorso composto a runtime: si controlla solo la parte fissa
  const variabile = p.search(/%[-0-9.]*[sdvf]|\{/);
  if (variabile >= 0) p = p.slice(0, p.lastIndexOf('/', variabile) + 1);
  else if (/^\s*[+%]/.test(dopo) && !esistenti.has(p)) p = p.slice(0, p.lastIndexOf('/') + 1);
  p = p.replace(/\/+$/, '');
  if (esistenti.has(p)) { if (est(da) === 'gd' && !da.startsWith('prove/')) usati.add(p); return; }
  if (/\b(WRITE|save\w*|make_dir\w*)\b/.test(riga)) return; // file o cartella che il programma crea
  const giusto = minuscole.get(p.toLowerCase());
  // pezzi che arrivano dopo: una cartella ancora vuota (git non la tiene) o un file che lo script cerca prima con exists()
  if (!giusto && est(da) === 'gd' && (/\/$/.test(s) || forse.has(da) || da.startsWith('prove/'))) { attesi.add(`res://${p}`); return; }
  difetto('riferimenti', giusto ? `maiuscole/minuscole sbagliate in ${da}: res://${p} (il file è res://${giusto}; su Android e iPhone non si trova)`
    : `riferimento rotto in ${da}: res://${p}`);
}
const CON_RIFERIMENTI = new Set(['gd', 'tscn', 'tres', 'json', 'cfg', 'godot', 'gdshader', 'gdshaderinc', 'gdextension']);
const scomposti = new Map();
for (const f of visto) {
  if (!CON_RIFERIMENTI.has(est(f))) continue;
  const testo = leggi(f);
  const commento = est(f) === 'gd' ? '#' : est(f).startsWith('gdshader') ? '//' : '';
  const parti = scomponi(testo, commento);
  scomposti.set(f, parti);
  for (const t of parti.stringhe) riferimento(f, t.s, est(f) === 'gd' ? t.dopo : '', est(f) === 'gd' ? t.riga : '');
}

// Godot mette nell'app solo ciò che riconosce come risorsa: gli altri file letti dagli script vanno nominati nel filtro di esportazione.
// Nell'editor funziona tutto lo stesso, il difetto si vede solo nell'app (22/12: le nuvole su Windows e Mac).
const RISORSE_NOTE = new Set(['gd', 'tscn', 'scn', 'tres', 'res', 'gdshader', 'gdshaderinc', 'translation', 'material', 'mesh', 'gdextension',
  'wav', 'ogg', 'mp3', 'png', 'jpg', 'jpeg', 'webp', 'svg', 'hdr', 'exr', 'glb', 'gltf', 'ttf', 'otf', 'woff', 'woff2', 'csv']);   // questi li importa Godot
const modelli = file.includes('export_presets.cfg') ? leggi('export_presets.cfg') : '';
const filtri = [...modelli.matchAll(/^include_filter="(.*)"$/gm)].map((m) => m[1].split(',').map((x) => x.trim()).filter(Boolean)
  .map((x) => new RegExp(`(^|/)${x.replace(/[.+^${}()|[\]\\]/g, '\\$&').replace(/\*/g, '.*')}$`)));
for (const f of filtri.length ? visto : []) {
  if (RISORSE_NOTE.has(est(f)) || file.includes(`${f}.import`) || !/\.\w+$/.test(f) || ['uid', 'import', 'md', 'py'].includes(est(f)) || path.posix.basename(f) === 'RISORSE.json' || /^(\.|LICENZA|LICENSE|OFL)/i.test(path.posix.basename(f))) continue;
  if (![...usati].some((u) => u === f || (u && f.startsWith(`${u}/`)))) continue;
  if (!filtri.every((e) => e.some((re) => re.test(f)))) difetto('riferimenti', `${f}: gli script lo leggono ma export_presets.cfg non lo mette nell'app (include_filter)`);
}
if (attesi.size) nota('riferimenti', `non ancora presenti, cercati con exists() o cartelle vuote: ${[...attesi].join(', ')}`);

// ---------- regola: mai modelli 3D costruiti in codice ----------
const VIETATI = /\b(CSG(?:Box|Sphere|Cylinder|Torus|Polygon|Mesh|Combiner|Shape|Primitive)3D|(?:Box|Cylinder|Capsule|Prism|Sphere|Torus)Mesh|SurfaceTool|ArrayMesh|MeshDataTool|ImmediateMesh)\b/g;
// negli script conta chi costruisce, non chi legge la maglia di un modello
const COSTRUISCE = new RegExp(`${VIETATI.source}(?=\\s*\\.\\s*new\\b)|\\badd_surface_from_(?:arrays|mesh_data)\\b|\\bcreate_from_mesh_arrays\\b`, 'g');
const voci3d = (permessi.codice3d || []).filter((v) => {
  const ok = v.percorso?.startsWith('res://') && v.percorso !== 'res://' && String(v.perche || '').trim();
  if (!ok) difetto('3D costruito in codice', `voce di permessi.json senza percorso valido o senza «perche»: ${JSON.stringify(v)}`);
  return ok && (!v.progetto || v.progetto === relProgetto);
});
const permesso = (f) => voci3d.find((v) => { const p = v.percorso.slice(6); return p.endsWith('/') ? f.startsWith(p) : f === p; });
function solidi(f, classi) {
  const v = permesso(f);
  if (v) nota('3D costruito in codice', `ammesso ${f} (${v.perche})`);
  else difetto('3D costruito in codice', `${f} usa ${[...new Set(classi)].join(', ')} e non è in permessi.json`);
}
// Le prove usano sagome finte al posto dei modelli: vanno bene finché nessuna app esportata contiene prove/
const senzaProve = [...modelli.matchAll(/^exclude_filter="(.*)"$/gm)].map((m) => m[1].split(',').some((x) => x.trim() === 'prove/*'));
const perBrowser = /^platform="Web"$/m.test(modelli);
const proveFuori = senzaProve.length > 0 && senzaProve.every(Boolean);
for (const f of visto) {
  if (!['gd', 'tscn', 'tres', 'cs'].includes(est(f)) || (proveFuori && f.startsWith('prove/'))) continue;
  conta('3D costruito in codice');
  const testo = scomposti.get(f)?.codice ?? leggi(f);
  const trovati = est(f) === 'tscn' || est(f) === 'tres'
    ? [...testo.matchAll(/(?:type=|"type":\s*)"(\w+)"/g)].map((m) => m[1]).filter((t) => t.match(VIETATI))
    : testo.match(COSTRUISCE);
  if (trovati?.length) solidi(f, trovati);
  // nel browser queste classi non esistono: scritte come tipo fermano tutto lo script (22/12: il gioco non partiva). nuvole/volume non ci va
  if (est(f) === 'gd' && perBrowser && !/^(prove|strumenti|addons|nuvole\/volume)\//.test(f)) {
    const solo = testo.replace(/"[^"\n]*"/g, '').match(/\b(RenderingDevice|RD(?=[A-Z][a-z])\w+|RenderSceneBuffersRD|RenderDataRD|UniformSetCacheRD|get_rendering_device)\b/);
    if (solo) difetto('script', `${f}: nomina ${solo[0]}, che nel browser non esiste (si chiama per nome: RenderingServer.call, ClassDB.class_exists)`);
  }
  if (est(f) === 'gd' && /@warning_ignore\w*\([^)]*untyped_declaration/.test(testo)) difetto('script', `${f}: spegne l'avviso sui tipi con @warning_ignore`);
}

// ---------- modelli 3D ----------
function misure(b) {
  if (b.length > 24 && b.readUInt32BE(0) === 0x89504e47) return [b.readUInt32BE(16), b.readUInt32BE(20)];
  if (b[0] === 0xff && b[1] === 0xd8) {
    for (let i = 2; i + 9 < b.length;) {
      if (b[i] !== 0xff) { i++; continue; }
      const m = b[i + 1];
      if (m >= 0xc0 && m <= 0xcf && ![0xc4, 0xc8, 0xcc].includes(m)) return [b.readUInt16BE(i + 7), b.readUInt16BE(i + 5)];
      if (m === 0xff) i++; else if (m === 0x01 || (m >= 0xd0 && m <= 0xd9)) i += 2; else i += 2 + b.readUInt16BE(i + 2);
    }
  }
  if (b.length > 30 && b.toString('latin1', 8, 12) === 'WEBP') {
    const t = b.toString('latin1', 12, 16);
    if (t === 'VP8X') return [b.readUIntLE(24, 3) + 1, b.readUIntLE(27, 3) + 1];
    if (t === 'VP8L') { const v = b.readUInt32LE(21); return [(v & 0x3fff) + 1, ((v >>> 14) & 0x3fff) + 1]; }
    if (t === 'VP8 ') return [b.readUInt16LE(26) & 0x3fff, b.readUInt16LE(28) & 0x3fff];
  }
  if (b.length > 28 && b.toString('latin1', 1, 7) === 'KTX 20') return [b.readUInt32LE(20), b.readUInt32LE(24)];
  return null;
}
function analizza(f) {
  const tutto = fs.readFileSync(path.join(progetto, f));
  let g; let bin = null;
  if (est(f) === 'glb') {
    if (tutto.toString('latin1', 0, 4) !== 'glTF') throw new Error('non è un file glb (forse è un puntatore git-lfs)');
    const lungo = tutto.readUInt32LE(12);
    g = JSON.parse(tutto.toString('utf8', 20, 20 + lungo));
    if (20 + lungo + 8 <= tutto.length) bin = tutto.subarray(28 + lungo);
  } else g = JSON.parse(tutto.toString('utf8'));
  let triangoli = 0;
  for (const m of g.meshes || []) for (const p of m.primitives) {
    const n = g.accessors[p.indices ?? p.attributes.POSITION].count;
    const modo = p.mode ?? 4;
    triangoli += modo === 4 ? n / 3 : modo === 5 || modo === 6 ? Math.max(0, n - 2) : 0;
  }
  let lato = 0;
  for (const [i, im] of (g.images || []).entries()) {
    let dati = null;
    if (im.bufferView !== undefined && bin) { const v = g.bufferViews[im.bufferView]; dati = bin.subarray(v.byteOffset || 0, (v.byteOffset || 0) + v.byteLength); }
    else if (im.uri?.startsWith('data:')) dati = Buffer.from(im.uri.split(',')[1], 'base64');
    else if (im.uri) { const q = path.join(progetto, path.dirname(f), decodeURIComponent(im.uri)); if (fs.existsSync(q)) dati = fs.readFileSync(q); else difetto('modelli 3D', `${f}: manca la texture ${im.uri}`); }
    const d = dati && misure(dati);
    if (!d) { nota('modelli 3D', `${f}: misura della texture ${i} non letta`); continue; }
    lato = Math.max(lato, ...d);
    if (Math.max(...d) > 4096) difetto('modelli 3D', `${f}: texture ${i} di ${d[0]}×${d[1]}, oltre 4096`);
    if (d[0] % 4 || d[1] % 4) difetto('modelli 3D', `${f}: texture ${i} di ${d[0]}×${d[1]}, non multipla di 4 (compressione ETC2/ASTC/BC)`);
  }
  return `${f} ${Math.round(triangoli)} tri, ${(g.materials || []).length} mat, ${(g.textures || []).length} tex, lato ${lato}`;
}
// provenienza: RISORSE.json nella cartella della risorsa o in una sopra (godot/CONTRATTI.md): file, origine, licenza, autore
const risorseDette = file.filter((f) => path.posix.basename(f) === 'RISORSE.json').flatMap((f) => {
  const base = path.posix.dirname(f) === '.' ? '' : `${path.posix.dirname(f)}/`;
  return (json(path.join(progetto, f), 'audio e font')?.risorse || []).map((r) => ({ ...r, da: f, re: new RegExp(`^${(base + r.file).replace(/[.+^${}()|[\]\\]/g, '\\$&').replace(/\*\*|\*/g, (m) => (m === '**' ? '.*' : '[^/]*'))}$`) }));
});
function provenienza(riga, f) {
  const v = risorseDette.find((r) => r.re.test(f));
  if (!v) return difetto(riga, `${f}: provenienza non dichiarata in nessun RISORSE.json`);
  const vuoti = ['origine', 'licenza'].filter((c) => !String(v[c] || '').trim());
  if (vuoti.length) return difetto(riga, `${f}: in ${v.da} mancano ${vuoti.join(', ')}`);
  if (/^cc-by/i.test(v.licenza) && !v.autore) return difetto(riga, `${f}: è ${v.licenza} e ${v.da} non dice l'autore`);
  if (/\b(nc|nd)\b|pixabay/i.test(v.licenza)) return difetto(riga, `${f}: la licenza ${v.licenza} non permette di pubblicarlo in un gioco in vendita o in un repository pubblico`);
  return null;
}
const schede = [];
for (const f of file.filter((x) => ['glb', 'gltf', 'fbx', 'obj', 'dae', 'blend'].includes(est(x)))) {
  conta('modelli 3D');
  provenienza('modelli 3D', f);
  if (est(f) === 'glb' || est(f) === 'gltf') try { schede.push(analizza(f)); } catch (e) { difetto('modelli 3D', `${f}: illeggibile (${e.message})`); }
}
if (schede.length) nota('modelli 3D', schede.join(' | '));

// ---------- project.godot ----------
const pg = leggi('project.godot');
const chiavi = {};
let sezione = '';
for (const r of pg.split(/\r?\n/)) {
  const s = r.match(/^\[(\w+)\]$/);
  if (s) { sezione = s[1]; continue; }
  const k = r.match(/^([\w/.]+)=(.*)$/);
  if (k) chiavi[`${sezione}/${k[1]}`] = k[2];
}
const testo = (k) => (chiavi[k] || '').replace(/^"|"$/g, '');
const titolo = `Controlli del progetto «${testo('application/config/name') || path.basename(progetto)}»`;
conta('progetto Godot');
const attesa = (json(path.join(QUI, '../collaudi.json'), 'progetto Godot')?.godot || '4.8.stable').split('.').slice(0, 2).join('.');
const funzioni = chiavi['application/config/features'] || '';
if (!funzioni.includes(`"${attesa}"`)) difetto('progetto Godot', `versione attesa ${attesa}, in config/features c'è: ${funzioni || 'niente'}`);
if (chiavi['rendering/textures/vram_compression/import_etc2_astc'] !== 'true') difetto('progetto Godot', 'textures/vram_compression/import_etc2_astc non è true: iPhone e Android non si esportano');
const reso = testo('rendering/renderer/rendering_method.mobile') || testo('rendering/renderer/rendering_method') || 'mobile';
if (!['mobile', 'gl_compatibility'].includes(reso)) difetto('progetto Godot', `sul telefono il renderer è «${reso}», serve mobile`);
const verso = chiavi['display/window/handheld/orientation'] ?? '0';
if (!/^[0-6]$/.test(verso)) difetto('progetto Godot', `orientamento non valido: ${verso}`);
nota('progetto Godot', `renderer telefono ${reso}, orientamento ${['orizzontale', 'verticale', 'orizzontale rovesciato', 'verticale rovesciato', 'orizzontale sensore', 'verticale sensore', 'sensore'][verso] || verso}`);
const dichiarati = new Set((permessi.plugin || []).filter((v) => String(v.perche || '').trim()).map((v) => v.nome));
const addon = new Set(file.filter((f) => /^addons\/[^/]+\/(plugin\.cfg|.*\.gdextension)$/.test(f)).map((f) => f.split('/')[1]));
for (const m of (chiavi['editor_plugins/enabled'] || '').matchAll(/res:\/\/addons\/([^/"]+)/g)) addon.add(m[1]);
for (const a of addon) if (!dichiarati.has(a)) difetto('progetto Godot', `plugin non dichiarato in permessi.json: addons/${a}`);

// ---------- segreti, percorsi del computer, file grandi, conflitti ----------
const SEGRETI = [
  [/-----BEGIN [A-Z ]*PRIVATE KEY-----/, 'chiave privata'],
  [/\b(ghp|gho|ghs|github_pat|gsk)_[A-Za-z0-9_]{20,}/, 'token'],
  [/\b(sk-[A-Za-z0-9_-]{24,}|AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_-]{35}|msy_[A-Za-z0-9]{20,})/, 'chiave di un servizio'],
  [/(password|passwd|secret|api_?key|token|chiave_api)\w*["']?\s*(?::\s*String\s*)?:?[=:]\s*["'](?!res:|user:|uid:)[^"'\s%{}<>]{8,}["']/i, 'password o token scritto nel file'],
  [/keystore\/\w*(password|user)="[^"]+"/, 'dati della firma Android'],
];
const COMPUTER = /(?<![\w./:])(\/home\/[\w.-]+\/|\/Users\/[\w.-]+\/|\/mnt\/project-files\b|[A-Za-z]:(?:\\\\?|\/)Users(?:\\\\?|\/))/;
for (const f of file) {
  const peso = fs.statSync(path.join(progetto, f)).size;
  for (const r of ['segreti', 'percorsi del computer', 'file grandi', 'conflitti git']) conta(r);
  if (peso > 50 * 1024 * 1024) { difetto('file grandi', `${f}: ${(peso / 1048576).toFixed(0)} MB, oltre 50`); continue; }
  if (['p8', 'p12', 'pfx', 'keystore', 'jks', 'mobileprovision', 'pem', 'key'].includes(est(f)) || /(^|\/)(\.env(\..+)?|export_credentials\.cfg)$/.test(f))
    difetto('segreti', `file che non deve stare nel repository: ${f}`);
  const dati = fs.readFileSync(path.join(progetto, f));
  const t = dati.toString('latin1');
  const luogo = t.match(COMPUTER);
  if (luogo) difetto('percorsi del computer', `${f}: ${luogo[1]}…`);
  if (dati.subarray(0, 4096).includes(0)) continue; // file binario
  for (const [re, cosa] of SEGRETI) if (re.test(t)) difetto('segreti', `${f}: ${cosa}`);
  if (/^(<{7}|>{7})( |\r?$)/m.test(t)) difetto('conflitti git', `${f}: segni di conflitto`);
}

// ---------- audio e font ----------
for (const f of file.filter((x) => ['wav', 'ogg', 'mp3', 'flac', 'aac', 'm4a', 'opus', 'ttf', 'otf', 'ttc', 'woff', 'woff2', 'fnt'].includes(est(x)))) {
  conta('audio e font');
  provenienza('audio e font', f);
}

// ---------- Godot: importazione e caricamento nella copia ----------
const script = visto.filter((f) => est(f) === 'gd' && !f.startsWith('addons/'));
const shader = visto.filter((f) => est(f) === 'gdshader');
const inclusi = visto.filter((f) => est(f) === 'gdshaderinc');
const risorse = visto.filter((f) => ['tscn', 'scn', 'tres', 'res', 'glb', 'gltf', 'json'].includes(est(f)) || (file.includes(`${f}.import`)));
conta('script', script.length);
conta('shader', shader.length + inclusi.length);
conta('scene e risorse', risorse.length);

// shader: le variabili globali usate devono essere dichiarate (Godot senza schermo non lo controlla)
const aggiunte = [...scomposti].filter(([f]) => est(f) === 'gd').flatMap(([, p]) => [...p.codice.matchAll(/global_shader_parameter_add\(\s*&?["'](\w+)/g)].map((m) => m[1]));
const globali = new Set([...aggiunte, ...[...(pg.split(/^\[shader_globals\]$/m)[1]?.split(/^\[\w+\]$/m)[0] || '').matchAll(/^(\w+)=\{/gm)].map((m) => m[1])]);
for (const f of [...shader, ...inclusi]) for (const m of scomposti.get(f).codice.matchAll(/\bglobal\s+uniform\s+\w+\s+(\w+)/g))
  if (!globali.has(m[1])) difetto('shader', `${f}: usa la variabile globale «${m[1]}», non dichiarata in project.godot [shader_globals]`);

const godot = process.env.GODOT || 'godot';
const temp = fs.mkdtempSync(path.join(os.tmpdir(), 'controlli-'));
process.on('exit', () => fs.rmSync(temp, { recursive: true, force: true }));
const copia = path.join(temp, 'progetto');
// di strumenti/ viaggiano solo gli script: qualche prova ne usa uno (prova_maglie_strette)
const attrezzo = (p) => path.relative(progetto, p).split(path.sep)[0] === 'strumenti';
fs.cpSync(progetto, copia, { recursive: true, filter: (p) => {
  const s = fs.lstatSync(p);
  return !['.godot', '.git', 'uscite'].includes(path.basename(p)) && !s.isSymbolicLink() && (s.isDirectory() || !attrezzo(p) || /\.(gd|gdignore)$/.test(p));
} });

function esegui(argomenti, limite = 120000) {
  // stdout e stderr nello stesso file, così l'ordine delle righe resta quello vero
  const diario = path.join(temp, 'diario.txt');
  const d = fs.openSync(diario, 'w');
  const casa = path.join(temp, 'casa');
  const r = spawnSync(godot, ['--headless', '--path', copia, ...argomenti], {
    stdio: ['ignore', d, d], timeout: limite, killSignal: 'SIGKILL',
    env: { ...process.env, XDG_DATA_HOME: casa, XDG_CONFIG_HOME: casa, XDG_CACHE_HOME: casa },
  });
  fs.closeSync(d);
  return { r, righe: fs.readFileSync(diario, 'utf8').replace(/\x1b\[[0-9;]*m/g, '').split(/\r?\n/) };
}
const ERRORE = /^\s*(SCRIPT ERROR|SHADER ERROR|USER SCRIPT ERROR|USER ERROR|ERROR): (.*)$/;
function errori(uscita) {
  const trovati = [];
  let fase = ''; let via = '';
  for (const [i, riga] of uscita.entries()) {
    const c = riga.match(/^@@CTL (\S+) (.*)$/);
    if (c) { trovati.push({ marcatore: c[1], via: c[2] }); [fase, via] = [c[1], c[2]]; continue; }
    const e = riga.match(ERRORE) || riga.match(/^\s*(WARNING): (.*invalid UID.*)$/);
    if (!e) continue;
    const dove = (uscita[i + 1] || '').match(/^\s*at: .*?\((res:\/\/[^)]+?)(?::(\d+))?\)/);
    trovati.push({ tipo: e[1], testo: e[2], fase, via, dove: dove ? dove[1] + (dove[2] ? `:${dove[2]}` : '') : '' });
  }
  return trovati;
}

const prova = spawnSync(godot, ['--version'], { encoding: 'utf8', timeout: 30000 });
const righeGodot = ['importazione', 'script', 'shader', 'scene e risorse'];
if (prova.status !== 0) {
  for (const r of righeGodot) mancato(r, 'Godot non trovato: imposta la variabile GODOT');
  chiudi(titolo);
}
if (!prova.stdout.startsWith(attesa)) difetto('progetto Godot', `il Godot usato è ${prova.stdout.trim()}, atteso ${attesa}`);

// Importare da zero dura minuti. In locale si riparte dalle risorse già importate accanto al progetto: Godot confronta le impronte e rifà
// solo ciò che è cambiato. Su GitHub si importa tutto da zero, tranne per un candidato (RIUSA_IMPORTATE): da zero sono 9 minuti su 10 (22/12).
const pronte = path.join(progetto, '.godot/imported');
if ((!process.env.CI || process.env.RIUSA_IMPORTATE) && fs.existsSync(pronte)) {
  fs.cpSync(pronte, path.join(copia, '.godot/imported'), { recursive: true });
  console.log('  risorse già importate riusate (da zero le importa GitHub a ogni push)');
}
const IMPORTA = 900000;   // con i modelli di Midway passano i 2 minuti che bastano al resto
let imp = esegui(['--import'], IMPORTA);
if (imp.r.signal || imp.r.status > 128) {        // a volte Godot 4.8 cade mentre importa in parallelo (22/12, SIGABRT su un cambio di lingua): si riprova una volta
  console.log(`  Godot è caduto mentre importava (${imp.r.signal ?? imp.r.status}): secondo giro`);
  imp = esegui(['--import'], IMPORTA);
}
conta('importazione');
if (imp.r.status !== 0) difetto('importazione', imp.r.error ? `Godot interrotto: ${imp.r.error.code}` : `Godot è uscito con ${imp.r.status ?? imp.r.signal}`);
for (const e of errori(imp.righe).filter((x) => x.tipo)) difetto('importazione', `${e.testo}${e.dove ? ` (${e.dove})` : ''}`);

// per il caricamento: avvisi sui tipi alzati a errore, solo nella copia
fs.appendFileSync(path.join(copia, 'project.godot'), '\n[debug]\n\ngdscript/warnings/enable=true\ngdscript/warnings/untyped_declaration=2\n'
  + 'gdscript/warnings/directory_rules={\n"res://addons": 0,\n"res://__controlli": 0\n}\n');
fs.mkdirSync(path.join(copia, '__controlli'));
fs.copyFileSync(path.join(QUI, 'valida.gd'), path.join(copia, '__controlli/valida.gd'));
const incluse = new Set([...scomposti].filter(([f]) => est(f).startsWith('gdshader')).flatMap(([f, p]) =>
  [...p.codice.matchAll(/#include\s+"([^"]+)"/g)].map((m) => m[1].startsWith('res://') ? m[1].slice(6) : path.posix.join(path.posix.dirname(f), m[1]))));
const res = (l) => l.map((f) => `res://${f}`);
fs.writeFileSync(path.join(copia, '__controlli/elenco.json'), JSON.stringify({
  script: res(script), shader: res(shader), inclusi: res(inclusi.filter((f) => !incluse.has(f))), risorse: res(risorse), uid: [...uidUsati.keys()],
}));

const val = esegui(['--script', 'res://__controlli/valida.gd']);
const tutti = errori(val.righe);
const fine = tutti.findIndex((x) => x.marcatore === 'fine');
if (fine < 0) {
  const perche = `il caricamento non è arrivato in fondo (${val.r.error?.code || val.r.status || val.r.signal}): ${tutti.filter((x) => x.tipo).slice(0, 3).map((x) => x.testo).join(' / ')}`;
  for (const r of ['script', 'shader', 'scene e risorse']) mancato(r, perche);
}
const inclusiProvati = new Map(); // via -> { tipo di shader -> errore }
for (const x of tutti.slice(0, fine < 0 ? tutti.length : fine)) {
  if (x.marcatore) {
    if (x.marcatore === 'nonva') {
      const riga = x.via.endsWith('.gd') ? 'script' : 'scene e risorse';
      const v = x.via.slice(6);
      if (!righe.get(riga).difetti.some((d) => d.includes(v))) difetto(riga, `${v}: non si ${riga === 'script' ? 'compila' : 'carica'}`);
    } else if (x.marcatore === 'manca') difetto('scene e risorse', `dipendenza mancante: ${x.via}`);
    else if (x.marcatore === 'uid') difetto('riferimenti', `uid rotto in ${uidUsati.get(x.via)}: ${x.via}`);
    else if (x.marcatore === 'solido') { const [f, classe] = x.via.split(' '); solidi(f.slice(6), [classe]); }
    else if (x.marcatore.startsWith('incluso-')) { if (!inclusiProvati.has(x.via)) inclusiProvati.set(x.via, {}); inclusiProvati.get(x.via)[x.marcatore.slice(8)] ||= ''; }
    continue;
  }
  const file_ = x.dove || x.via;
  if (x.fase.startsWith('incluso-') && x.tipo !== 'WARNING') { if (x.tipo === 'SHADER ERROR') inclusiProvati.get(x.via)[x.fase.slice(8)] = x.testo; continue; }
  if (x.tipo === 'SHADER ERROR') difetto('shader', `${x.via}: ${x.testo}`);
  else if (/Shader compilation failed/.test(x.testo)) continue;
  else if (/Parse Error|Compile Error/.test(x.testo)) difetto('script', `${file_}: ${x.testo.replace('Parse Error: ', '')}`);
  else if (/Failed to load script/.test(x.testo)) continue;
  else difetto('scene e risorse', `${file_}: ${x.testo}`);
}
for (const [v, tipi] of inclusiProvati) {
  const esiti = Object.values(tipi);
  if (esiti.every(Boolean)) difetto('shader', `${v.slice(6)} (non incluso da nessuno) non compila: ${esiti[0]}`);
}
chiudi(titolo);
