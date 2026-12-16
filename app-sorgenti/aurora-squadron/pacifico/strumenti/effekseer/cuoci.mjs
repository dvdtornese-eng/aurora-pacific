// Converte i progetti di Effekseer (src/grafica/fx/effetti/*.efkproj o *.efkefc) nei .efk che il gioco carica, con il
// convertitore dell'editor (riga di comando, senza finestra).
//
// Che file legge: l'editor 1.80 con Cmd+S scrive SEMPRE il suo formato binario (comincia con «EFKE»), anche sopra un
// .efkproj; genera-effetti.mjs invece scrive XML. Il formato si riconosce dal contenuto, non dall'estensione. Se per
// un effetto ci sono due file (nome.efkproj e nome.efkefc) vale quello salvato dall'editor (binario, o XML senza il
// segno GENERATO di genera-effetti.mjs); se lo sono entrambi, il più recente, con un avviso.
//
//   node strumenti/effekseer/cuoci.mjs              → tutti
//   node strumenti/effekseer/cuoci.mjs scoppio      → solo quello
//
// L'editor: EFFEKSEER_EDITOR=/percorso/dell/eseguibile, altrimenti lo cerca nei posti noti (sotto). Su Linux senza
// schermo (il cloud) gira dentro xvfb-run e vuole le librerie libopengl0 e libglu1-mesa.
//
// Due cose che fa oltre a chiamare l'editor:
// 1. i COLORI: nel progetto sono come si vedono (sRGB, quelli che Davide sceglie nell'editor); il gioco disegna in luce
//    lineare e Effekseer scrive i numeri così come sono, quindi la copia passata al convertitore ha R, G, B convertiti
//    in lineare (l'alfa no). Senza questo passaggio un arancio diventa giallo chiaro e il fumo grigio chiaro.
//    Vale per i colori fissi, casuali e a passaggi (Easing), per le curve (FCurve: valori e maniglie) e per le
//    sfumature (Gradient: ColorR/G/B da 0 a 1, l'intensità no). I colori in HSV si fermano con un messaggio: un
//    intervallo casuale in HSV non ha un equivalente lineare; nell'editor basta passare quel colore in RGB.
// 2. il CONTROLLO: un nome sbagliato nell'XML l'editor lo ignora senza dire niente. Il convertitore riscrive anche il
//    progetto come l'ha capito (.efkefc, blocco EDIT): lo rileggo e controllo che ogni valore scritto sia arrivato.
//    Un valore che manca ed è uguale a quello di partenza dell'editor è normale (l'editor salva solo ciò che cambia);
//    gli altri fermano la cottura.

import { readFileSync, writeFileSync, readdirSync, existsSync, mkdtempSync, symlinkSync, rmSync, statSync, copyFileSync } from 'node:fs';
import { dirname, join, basename } from 'node:path';
import { tmpdir, platform, homedir } from 'node:os';
import { fileURLToPath } from 'node:url';
import { spawnSync } from 'node:child_process';
import { inflateRawSync, inflateSync } from 'node:zlib';

const QUI = dirname(fileURLToPath(import.meta.url));
const CARTELLA = join(QUI, '../../src/grafica/fx/effetti');
const soli = process.argv.slice(2).filter((a) => !a.startsWith('-'));

// ---------------------------------------------------------------- l'editor
const POSTI = [
  process.env.EFFEKSEER_EDITOR,
  '/tmp/efk-linux/x/Effekseer1.80.8Linux/Tool/Effekseer',                       // il cloud (scaricato da GitHub)
  join(homedir(), 'CLAUDE CODE/STRUMENTI-CLAUDE/Effekseer-1.80.8/Effekseer.app/Contents/MacOS/EffekseerLauncher'),   // il Mac di Davide (13/12)
  '/Applications/Effekseer/Effekseer.app/Contents/MacOS/Effekseer',             // Mac [DA VERIFICARE]
  '/Applications/Effekseer.app/Contents/MacOS/Effekseer',                       // Mac [DA VERIFICARE]
].filter(Boolean);
const EDITOR = POSTI.find((p) => existsSync(p));
if (!EDITOR) {
  console.error('Non trovo l\'editor di Effekseer 1.80.8. Indica dov\'è con EFFEKSEER_EDITOR=/percorso/Effekseer');
  process.exit(1);
}

function converti(dentro, efk, efkefc) {
  const argomenti = ['-cui', '-in', dentro, '-e', efk, '-o', efkefc];
  const r = platform() === 'linux' && !process.env.DISPLAY
    ? spawnSync('xvfb-run', ['-a', '-s', '-screen 0 1280x720x24', EDITOR, ...argomenti], { encoding: 'utf8', timeout: 180000 })
    : spawnSync(EDITOR, argomenti, { encoding: 'utf8', timeout: 180000 });
  return `${r.stdout || ''}${r.stderr || ''}`.trim();
}

// ---------------------------------------------------------------- XML minimo (niente attributi: è il formato dell'editor)
function leggiXml(testo) {
  testo = testo.replace(/<\?xml[^>]*\?>/, '').replace(/<!--[\s\S]*?-->/g, '');
  const radice = { nome: '#', figli: [], testo: '' };
  const pila = [radice];
  const re = /<(\/?)([A-Za-z_][\w.-]*)\s*(\/?)>|([^<]+)/g;
  let m;
  while ((m = re.exec(testo))) {
    const cima = pila[pila.length - 1];
    if (m[4] !== undefined) { cima.testo += m[4]; continue; }
    if (m[1]) { pila.pop(); continue; }
    const el = { nome: m[2], figli: [], testo: '' };
    cima.figli.push(el);
    if (!m[3]) pila.push(el);
  }
  return radice.figli[0];
}
const decodifica = (s) => s.replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&quot;/g, '"').replace(/&apos;/g, "'").replace(/&amp;/g, '&');
function scriviXml(el, rientro = '') {
  if (!el.figli.length) return `${rientro}<${el.nome}>${el.testo.trim()}</${el.nome}>`;
  return `${rientro}<${el.nome}>\n${el.figli.map((f) => scriviXml(f, rientro + '  ')).join('\n')}\n${rientro}</${el.nome}>`;
}

// ---------------------------------------------------------------- il blocco EDIT di un .efkefc
const GENERATO = 'GENERATO da strumenti/effekseer/genera-effetti.mjs';
const eBinario = (d) => d.length >= 4 && d.toString('latin1', 0, 4) === 'EFKE';
// salvato dall'editor = binario, oppure XML senza il segno del generatore
const dallEditor = (file) => { const d = readFileSync(file); return eBinario(d) || !d.toString('utf8').includes(GENERATO); };
// legge un progetto dal contenuto: binario dell'editor (EFKE, blocco EDIT) o XML
function leggiProgetto(file) {
  const d = readFileSync(file);
  return eBinario(d) ? leggiEfkefc(d, file) : leggiXml(d.toString('utf8').replace(/^\uFEFF/, ''));
}

function leggiEfkefc(d, file) {
  if (!eBinario(d)) throw new Error(`${file}: non è un file binario dell'editor (EFKE)`);
  let p = 8, edit = null;
  while (p < d.length) {
    const cc = d.toString('latin1', p, p + 4), n = d.readUInt32LE(p + 4); p += 8;
    if (cc === 'EDIT') edit = d.subarray(p, p + n);
    p += n;
  }
  if (!edit) throw new Error(`${file}: manca il blocco EDIT`);
  let b;
  try { b = inflateRawSync(edit.subarray(2)); } catch { b = inflateSync(edit); }
  let q = 0;
  const i16 = () => { const v = b.readInt16LE(q); q += 2; return v; };
  const i32 = () => { const v = b.readInt32LE(q); q += 4; return v; };
  const str = () => { const n = i16(); const v = b.toString('utf8', q, q + n); q += n; return v; };
  const chiavi = {}, valori = {};
  for (let k = i16(); k > 0; k--) { const s = str(); chiavi[i16()] = s; }
  for (let k = i16(); k > 0; k--) { const s = str(); valori[i16()] = s; }
  const leggi = (padre) => {
    for (let k = i16(); k > 0; k--) {
      const el = { nome: chiavi[i16()], figli: [], testo: '' };
      if (i32()) el.testo = valori[i16()];
      if (i32()) leggi(el);
      padre.figli.push(el);
    }
  };
  const radice = { nome: '#', figli: [], testo: '' };
  leggi(radice);
  return radice.figli[0];
}

// ---------------------------------------------------------------- colori sRGB → lineari
const lineare1 = (c) => (c <= 0.04045 ? c / 12.92 : ((Math.max(c, 0) + 0.055) / 1.055) ** 2.4);   // 0..1 (anche oltre 1)
const lineare255 = (c) => 255 * lineare1(c / 255);
const lineare = (c) => Math.round(lineare255(c));                                                     // intero 0..255
const decimali = (x, k) => String(Math.round(x * 10 ** k) / 10 ** k);
const RGB = ['R', 'G', 'B'];
// il nome di un nodo, per i messaggi: «Fumo › ColorAll › Easing › Start»
function dove(pila) {
  return pila.map((e) => (e.nome === 'Node' ? (e.figli.find((f) => f.nome === 'Name')?.testo.trim() || 'Node') : e.nome))
    .filter((n) => !['#', 'EffekseerProject', 'Root', 'Children', 'NodeRoot'].includes(n)).join(' › ');
}
function linearizza(el, pila = []) {
  const qui = [...pila, el];
  let n = 0;
  // i dati per i materiali (CustomData) non sono colori da vedere: restano come sono
  if (el.nome === 'CustomData' || /^CustomData\d/.test(el.nome)) return 0;
  // sfumatura (Gradient): ColorMarkers/Key/ColorR|ColorG|ColorB da 0 a 1; l'intensità e l'alfa restano
  if (el.nome === 'ColorMarkers') {
    for (const k of el.figli) for (const c of k.figli) if (/^Color[RGB]$/.test(c.nome)) { c.testo = decimali(lineare1(Number(c.testo)), 6); n++; }
    return n;
  }
  // curva di colore (FCurve): Keys/R|G|B/KeyN/Value (intero 0..255), LeftY e RightY (le maniglie, stessa unità);
  // OffsetMax/OffsetMin (lo scarto casuale sommato alla curva) si convertono attorno al valore medio della curva
  if (el.nome === 'Keys' && el.figli.some((f) => RGB.includes(f.nome) && f.figli.some((k) => /^Key\d+$/.test(k.nome)))) {
    for (const c of el.figli.filter((f) => RGB.includes(f.nome))) {
      const chiavi = c.figli.filter((k) => /^Key\d+$/.test(k.nome));
      const valori = chiavi.map((k) => Number(k.figli.find((v) => v.nome === 'Value')?.testo ?? 255));
      const medio = valori.length ? valori.reduce((a, b) => a + b, 0) / valori.length : 255;
      for (const k of chiavi) {
        for (const v of k.figli) {
          if (v.nome === 'Value') { v.testo = String(lineare(Number(v.testo))); n++; }
          else if (v.nome === 'LeftY' || v.nome === 'RightY') { v.testo = decimali(lineare255(Number(v.testo)), 3); n++; }
        }
      }
      for (const o of c.figli) {
        if (/^Offset(Max|Min)$/.test(o.nome) && Number(o.testo)) { o.testo = decimali(lineare255(medio + Number(o.testo)) - lineare255(medio), 3); n++; }
      }
    }
    return n;
  }
  // colore a numeri (Color o ColorWithRandom): R, G, B fissi o con Center/Max/Min
  const canali = el.figli.filter((f) => RGB.includes(f.nome));
  if (canali.length) {
    const altri = el.figli.filter((f) => !['R', 'G', 'B', 'A', 'ColorSpace', 'DrawnAs'].includes(f.nome));
    if (altri.length) throw new Error(`${dove(qui)}: colore in un formato che non conosco (${altri.map((f) => f.nome).join(', ')})`);
    if (el.figli.some((f) => f.nome === 'ColorSpace' && f.testo.trim() === '1')) {
      throw new Error(`${dove(qui)}: colore in HSV. Nell'editor passa questo colore in RGB e salva di nuovo`);
    }
    for (const c of canali) {
      const voci = c.figli.length ? c.figli.filter((f) => ['Center', 'Max', 'Min'].includes(f.nome)) : [c];
      if (c.figli.length && voci.length !== c.figli.length) throw new Error(`${dove(qui)} › ${c.nome}: formato che non conosco`);
      for (const v of voci) { v.testo = String(lineare(Number(v.testo))); n++; }
    }
    return n;
  }
  for (const f of el.figli) n += linearizza(f, qui);
  return n;
}

// ---------------------------------------------------------------- confronto: ogni foglia scritta è arrivata?
function foglie(el, via = '', mappa = new Map()) {
  const conta = {};
  for (const f of el.figli) {
    const i = (conta[f.nome] = (conta[f.nome] ?? -1) + 1);
    const p = `${via}/${f.nome}${f.nome === 'Node' ? `[${i}]` : ''}`;
    if (f.figli.length) foglie(f, p, mappa); else mappa.set(p, decodifica(f.testo.trim()));
  }
  return mappa;
}
// valori di partenza dell'editor che non vengono salvati (la lista è corta di proposito: tutto il resto deve arrivare)
function diPartenza(via, v) {
  if (/\/(R|G|B|A)\/(Center|Max|Min)$/.test(via) && v === '255') return true;
  if (/\/(Center|Max|Min|X|Y)$/.test(via) && Number(v) === 0) return true;
  if (/MaxGeneration\/Value$/.test(via) && v === '1') return true;
  if (/Sprite\/Billboard$/.test(via) && v === '0') return true;
  if (/DrawingValues\/Type$/.test(via) && v === '2') return true;
  if (/\/ScalingValues\/.*\/(Center|Max|Min)$/.test(via) && v === '1') return true;    // scala 1
  if (/RendererCommonValues\/AlphaBlend$/.test(via) && v === '1') return true;          // alfa normale
  if (/AnimationParams\/LoopType$/.test(via) && v === '0') return true;                 // una volta sola
  return false;
}
// valori che l'editor ricalcola o che non entrano nel .efk: non si confrontano
const ignora = (via) =>
  /StartSheet\/Center$/.test(via) ||                        // il centro di un intero casuale: conta solo min e max
  /\/(ToolVersion|Version|StartFrame|EndFrame|IsLoop)$/.test(via);   // anteprima dell'editor (il convertitore salva IsLoop True)
function controlla(scritto, letto) {
  const a = foglie(scritto), b = foglie(letto), errori = [];
  for (const [via, v] of a) {
    if (ignora(via)) continue;
    if (!b.has(via)) { if (!diPartenza(via, v)) errori.push(`manca ${via} = ${v}`); continue; }
    const w = b.get(via);
    if (w !== v && !(Number.isFinite(Number(v)) && Math.abs(Number(w) - Number(v)) < 1e-4)) errori.push(`${via}: scritto ${v}, letto ${w}`);
  }
  return errori;
}

// ---------------------------------------------------------------- via
const tutti = readdirSync(CARTELLA).filter((f) => /\.(efkproj|efkefc)$/.test(f));
// un file per effetto: prima quello salvato dall'editor, poi (se lo sono tutti e due) il più recente
const candidati = new Map();
for (const f of tutti) {
  const nome = f.replace(/\.(efkproj|efkefc)$/, '');
  candidati.set(nome, [...(candidati.get(nome) ?? []), f]);
}
const perNome = new Map();
const daEditor = new Set();
for (const [nome, files] of candidati) {
  const info = files.map((f) => ({ f, editor: dallEditor(join(CARTELLA, f)), quando: statSync(join(CARTELLA, f)).mtimeMs }));
  info.sort((a, b) => (b.editor - a.editor) || (b.quando - a.quando));
  if (info.length > 1 && info[0].editor && info[1].editor) {
    console.warn(`! ${nome}: due file salvati dall'editor (${info.map((i) => i.f).join(', ')}), uso il più recente: ${info[0].f}. Cancella l'altro.`);
  }
  perNome.set(nome, info[0].f);
  if (info[0].editor) daEditor.add(nome);
}
let sbagliati = 0;
for (const [nome, file] of perNome) {
  if (soli.length && !soli.includes(nome)) continue;
  const lavoro = mkdtempSync(join(tmpdir(), 'cuoci-efk-'));
  try {
    symlinkSync(join(CARTELLA, 'tex'), join(lavoro, 'tex'));
    const progetto = leggiProgetto(join(CARTELLA, file));
    const n = linearizza(progetto);
    const dentro = join(lavoro, `${nome}.efkproj`);
    writeFileSync(dentro, `<?xml version="1.0" encoding="utf-8"?>\n${scriviXml(progetto)}\n`);
    const efk = join(lavoro, `${nome}.efk`), efkefc = join(lavoro, `${nome}.efkefc`);
    const uscita = converti(dentro, efk, efkefc);
    if (!existsSync(efk) || !existsSync(efkefc)) {
      console.error(`✗ ${nome}: il convertitore non ha scritto niente\n${uscita}`);
      sbagliati++;
      continue;
    }
    const errori = controlla(progetto, leggiProgetto(efkefc));
    if (errori.length) {
      console.error(`✗ ${nome}: ${errori.length} valori non arrivati all'editor\n  ${errori.join('\n  ')}`);
      sbagliati++;
      continue;
    }
    copyFileSync(efk, join(CARTELLA, `${nome}.efk`));
    const origine = daEditor.has(nome) ? 'salvato dall\'editor' : 'generato';
    console.log(`✓ ${nome}.efk ${statSync(efk).size} byte (da ${file}, ${origine}, ${n} valori di colore in lineare, tutti i valori arrivati)`);
  } catch (e) {
    console.error(`✗ ${nome}: ${e.message}`);
    sbagliati++;
  } finally {
    rmSync(lavoro, { recursive: true, force: true });
  }
}
process.exit(sbagliati ? 1 : 0);
