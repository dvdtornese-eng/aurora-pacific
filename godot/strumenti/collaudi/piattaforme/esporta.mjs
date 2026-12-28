#!/usr/bin/env node
// Esporta un progetto con dentro il motore di collaudo, per provarlo davvero su Mac, Windows, simulatori ed emulatore.
//   node godot/strumenti/collaudi/piattaforme/esporta.mjs --progetto banco --per mac,windows,ios,android,linux
// Scrive godot-prove/pacchi/<progetto>-<piattaforma>.tar.gz (un tar: gli artefatti di GitHub perdono i permessi di esecuzione).
// --rilascio true usa i motori definitivi (veloci, per misurare); --impacchetta false lascia solo la cartella.
// --shader true prepara gli shader dentro l'app (prima apertura più veloce). Serve una finestra: con --headless Godot lo salta
// senza dirlo. Per Metal (Mac, iPhone) in Godot 4.8.0 NON conviene: provato su un Mac vero il 22/12, prima apertura da 32 a 26 s e 28 errori
// all'avvio. Sono difetti di Godot: #126543 (corretto per la 4.9) e #123266. Da riprovare quando si cambia versione.
// Con --leggero true l'app per Mac porta una misura sola di ogni immagine (vestito.gd e scoppi.gd usano quella che trovano): la grande per
// aerei, navi ed effetti, quella da telefono per gli edifici, che si vedono dall'alto. Serve perché i file del progetto non accettano più
// di 500 MB. Solo Apple Silicon non conviene: Godot aggiunge ETC2 e ASTC, +500 MB.
// Con --missione op3-m1 il pacchetto porta solo quella missione: la sua mappa, i suoi mezzi, le sue voci (serve al browser, dove si scarica tutto).
// Con --zip true scrive solo le risorse, già convertite, in risorse.zip: le legge godot/strumenti/pacchetti/ per dividerle in pezzi da scaricare.
// Con --puro true esporta invece l'app per i giocatori: niente motore di collaudo, renderer del progetto, Android per telefoni veri.
import fs from 'node:fs';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { RADICE, LAVORO, IMPOSTAZIONI, godot, progetto, prepara, piano, importa, errori, schermo } from '../comune.mjs';

const op = {};
for (let i = 2; i < process.argv.length; i += 2) op[process.argv[i].replace(/^--/, '')] = process.argv[i + 1];
const PER = {
  mac: { modello: 'Mac', file: 'AuroraPacific3D.zip' },
  windows: { modello: 'Windows', file: 'AuroraPacific3D.exe' },
  linux: { modello: 'Linux', file: 'AuroraPacific3D.x86_64' },
  // nel simulatore di Apple Godot disegna solo con OpenGL, e lo decide questa impostazione: un argomento non basta
  ios: { modello: 'iPhone e iPad', file: 'AuroraPacific3D.xcodeproj', impostazioni: [['rendering', 'renderer/rendering_method.mobile', '"gl_compatibility"']] },
  android: { modello: 'Android emulatore', file: 'AuroraPacific3D.apk', emulatore: true },
  web: { modello: 'Web', file: 'index.html' },
};
const PACCHI = path.join(RADICE, 'godot-prove/pacchi');

const PURO = op.puro === 'true';
if (PURO || op['renderer-vero'] === 'true') PER.ios.impostazioni = [];   // su un iPhone vero si disegna con Metal
if (PURO) { PER.android = { modello: 'Android', file: 'AuroraPacific3D.apk' }; }

// Nel browser si scarica tutto e un iPhone chiude la pagina che occupa troppa memoria: immagini al massimo di questi lati, la prima regola che vale.
// La vernice degli aerei resta com'è, è ciò che si guarda sempre da vicino.
const LATI_WEB = [
  [/_lontano_/, 512], [/^mezzi\/(edifici|terra|ordigni)\//, 512], [/^mezzi\/.*_(normali|orm)/, 1024],
  // chi si lancia col paracadute si vede da lontano; l'atlante delle nuvole a sagome a metà dà la stessa immagine anche da vicino (misurato: al più 4 su 255)
  [/^personaggi\/paracadute\//, 512], [/^nuvole\/risorse\/atlante_/, 1024],
  [/^mezzi\/navi\//, 1024], [/^personaggi\//, 1024], [/^icona\.png/, 256],
  // le mappe grandi: i colori interi (più piccoli sfocano campi e crateri), maschere e normali no: a 1024 non si nota e ogni mappa pesa 5-7 MB in meno
  [/^isole\/dati\/.*\/(maschera|normali)_/, 1024],
];
// il nome porta l'impronta: se lo strumento cambia, Godot importa da capo i modelli invece di tenere quelli di prima
const MAGLIE = 'godot/strumenti/pacchetti/maglie_strette.gd';
const MAGLIE_QUI = `strumenti/pacchetti/maglie_strette_${createHash('sha256').update(fs.readFileSync(path.join(RADICE, MAGLIE))).digest('hex').slice(0, 8)}.gd`;
const rimpicciolisci = (f, testo) => {
  // le maglie nel formato stretto: un quinto in meno da scaricare e da tenere sulla scheda grafica, uguali a vedersi
  if (f.endsWith('.glb.import')) return testo.replace('import_script/path=""', `import_script/path="res://${MAGLIE_QUI}"`);
  const lato = LATI_WEB.find(([re]) => re.test(f))?.[1];
  return lato ? testo.replace('process/size_limit=0', `process/size_limit=${lato}`) : testo;
};
// ciò che nel browser non si usa mai: le nuvole a volume (vogliono RenderingDevice), i volti pieni e le maglie grandi dei rottami che hanno la gemella piccola
function maiNelBrowser(dove) {
  const maglie = 'effetti/rottami/maglie', ci = fs.existsSync(path.join(dove, maglie)) ? fs.readdirSync(path.join(dove, maglie)) : [];
  // dei volti basta il modello leggero (personaggio.gd usa quello che trova); occhi e iride sono gli stessi per tutti e due
  const volti = ['pilota-usa', 'pilota-giap'].filter((c) => fs.existsSync(path.join(dove, `personaggi/${c}/${c}_leggero.glb`)))
    .flatMap((c) => ['.glb', ...['colore', 'normali', 'orm', 'bocca', 'denti'].map((x) => `_${x}.webp`)].map((x) => `personaggi/${c}/${c}${x}`));
  // delle increspature corte il profilo del browser tiene un fotogramma solo (dentro onde.bin): la pila intera è per chi ne ha tre
  const profilo = path.join(dove, 'profili/web.tres'), duecascate = fs.existsSync(profilo) && /^mare_cascate = 2$/m.test(fs.readFileSync(profilo, 'utf8'));
  return [...volti, ...(duecascate ? ['oceano/dati/pend2.png'] : []), 'nuvole/volume/*', 'nuvole/risorse/forme.bin', 'nuvole/risorse/rumore_base.bin', ...ci.filter((f) => ci.includes(f.replace('.res', '_telefono.res'))).map((f) => `${maglie}/${f}`)];
}

// tutto ciò che una missione non usa: mezzi che non nomina, altre mappe, altre missioni con i loro testi, filmati e voci
function nonServe(dove, id) {
  const missione = path.join(dove, 'dati/campagna/missioni', `${id}.json`);
  if (!fs.existsSync(missione)) throw new Error(`missione sconosciuta: ${id}`);
  const testo = fs.readFileSync(missione, 'utf8'), mappa = JSON.parse(testo).ambiente?.mappa;
  if (!mappa) throw new Error(`${id}: manca ambiente.mappa`);
  const usati = testo + fs.readFileSync(path.join(dove, 'dati/mappe', `${mappa}.json`), 'utf8');
  const cartelle = (c) => fs.readdirSync(path.join(dove, c), { withFileTypes: true }).filter((x) => x.isDirectory()).map((x) => x.name);
  const via = ['aerei', 'navi', 'terra', 'edifici', 'ordigni'].flatMap((c) => cartelle(`mezzi/${c}`).filter((m) => !usati.includes(`"${m}"`)).map((m) => `mezzi/${c}/${m}/*`));
  via.push(...cartelle('mezzi/aerei').filter((m) => !usati.includes(`"${m}"`)).map((m) => `effetti/rottami/maglie/${m}*`));
  via.push(...cartelle('isole/dati').filter((m) => m !== mappa).map((m) => `isole/dati/${m}/*`));
  via.push(...cartelle('isole/dati').filter((m) => m !== mappa).map((m) => `dati/mappe/${m}.*`));
  // chi parla in volto nel briefing: le battute di tutti stanno in un file solo, «id» comincia con la missione
  const parla = JSON.stringify(Object.entries(JSON.parse(fs.readFileSync(path.join(dove, 'personaggi/voci/battute.json'), 'utf8')).battute).filter(([, b]) => JSON.stringify(b).includes(id)));
  via.push(...['pilota-usa', 'pilota-giap'].filter((c) => !parla.includes(`"${c}"`)).map((c) => `personaggi/${c}/*`));
  for (const f of fs.readdirSync(path.join(dove, 'dati/campagna/missioni')).filter((f) => f.endsWith('.json') && f !== `${id}.json`)) {
    const altra = f.replace('.json', '');
    via.push(`dati/campagna/*/${f}`, `personaggi/voci/*/${altra}_*`);
  }
  return via;
}

function esporta(p, per, g) {
  const x = op.zip === 'true' ? { ...PER[per], file: 'risorse.zip' } : PER[per];
  if (!PER[per]) throw new Error(`piattaforma sconosciuta: ${per} (ci sono ${Object.keys(PER).join(', ')})`);
  if (per === 'web') {   // una copia sua: le immagini rimpicciolite non devono finire nelle altre app
    const copia = path.join(LAVORO, `${p.nome}-web`), madre = path.join(LAVORO, p.nome);
    if (!fs.existsSync(copia) && fs.existsSync(madre)) fs.cpSync(madre, copia, { recursive: true, preserveTimestamps: true });
    // strumenti/ non fa parte del gioco: di lì serve solo chi stringe le maglie mentre si importa (nei pacchetti non entra)
    p = { ...p, nome: `${p.nome}-web`, prestiti: [...p.prestiti, { a: MAGLIE_QUI, da: MAGLIE }] };
  }
  const ritocca = per === 'web' ? rimpicciolisci : null;
  const dove = prepara(p, PURO ? { ritocca } : { ritocca, conMotore: true, avvio: piano(p, { impostazioni: x.impostazioni || [], emulatore: Boolean(x.emulatore) }) });
  importa(g, dove);
  if (per === 'web') {
    const q = spawnSync(g, ['--headless', '--path', dove, '-s', path.join(RADICE, 'godot/strumenti/pacchetti/quote_strette.gd')], { encoding: 'utf8', timeout: 600000 });
    if (q.status !== 0) throw new Error(`le quote delle mappe non si stringono: ${`${q.stdout}${q.stderr}`.split('\n').filter((r) => /QUOTE|ERROR/.test(r)).slice(0, 5).join(' ')}`);
  }
  // l'app di prova porta con sé prove/: le tappe del piano possono usare i suoi piloti finti. Quella dei giocatori no
  if (!PURO) { const f = path.join(dove, 'export_presets.cfg'); fs.writeFileSync(f, fs.readFileSync(f, 'utf8').replaceAll('exclude_filter="prove/*, ', 'exclude_filter="')); }
  const shader = op.shader === 'true';
  if (shader) { const f = path.join(dove, 'export_presets.cfg'); fs.writeFileSync(f, fs.readFileSync(f, 'utf8').replaceAll('shader_baker/enabled=false', 'shader_baker/enabled=true')); }
  if (op.leggero === 'true') {
    if (per !== 'mac') throw new Error('--leggero vale solo per mac');
    const f = path.join(dove, 'export_presets.cfg');
    const prima = fs.readFileSync(f, 'utf8');
    const [capo, ...altri] = prima.split(/(?=^\[preset\.1\])/m);   // solo il primo: «Mac»
    const cerca = (c) => fs.readdirSync(path.join(dove, c), { recursive: true }).map((f) => path.join(c, f)).filter((f) => f.endsWith('_telefono.webp'));
    const doppie = ['mezzi', 'effetti', 'personaggi'].flatMap(cerca), via = doppie.map((f) => {
      const grande = f.replace('_telefono.webp', '.webp');
      if (!fs.existsSync(path.join(dove, grande))) return '';   // esiste in una misura sola: resta
      return f.startsWith('mezzi/edifici/') ? grande : f;
    }).filter(Boolean);
    const dopo = capo.replace(/^exclude_filter="/m, `exclude_filter="${via.join(', ')}, `);
    if (!capo.includes('name="Mac"') || dopo === capo || !via.length) throw new Error('--leggero: il modello «Mac» di export_presets.cfg è cambiato');
    fs.writeFileSync(f, [dopo, ...altri].join(''));
  }
  const inutili = [...(per === 'web' ? maiNelBrowser(dove) : []), ...(op.missione ? nonServe(dove, op.missione) : [])];
  if (inutili.length) {
    const f = path.join(dove, 'export_presets.cfg'), via = inutili.join(', ');
    fs.writeFileSync(f, fs.readFileSync(f, 'utf8').replaceAll('exclude_filter="', `exclude_filter="${via}, `));
  }
  const uscita = path.join(PACCHI, `${p.nome.replace(/-web$/, '')}-${per}${PURO ? '-app' : ''}${op.leggero === 'true' ? '-leggera' : ''}${op.missione ? `-${op.missione}` : ''}${op.zip === 'true' ? '-zip' : ''}`);
  fs.rmSync(uscita, { recursive: true, force: true });
  fs.mkdirSync(uscita, { recursive: true });
  const { comandi, env } = shader ? schermo([g, '--audio-driver', 'Dummy']) : { comandi: [g, '--headless'], env: process.env };
  const r = spawnSync(comandi[0], [...comandi.slice(1), '--path', dove, op.zip === 'true' ? '--export-pack' : op.rilascio === 'true' ? '--export-release' : '--export-debug', x.modello, path.join(uscita, x.file)], { encoding: 'utf8', env, timeout: 900000, maxBuffer: 1 << 28 });
  const testo = `${r.stdout}\n${r.stderr}`;
  // con la finestra aperta l'editor legge anche i passi delle particelle che non esistono, e prova ad aprire i .csv delle lingue
  // come traduzioni (quelle vere, .translation, nel pacchetto ci sono): è un suo rumore, non un difetto dell'app
  const guai = errori(testo).filter((e) => !(shader && /Index p_pass = \d+ is out of bounds|expected type: Translation|Failed loading resource: res:\/\/\S+\.csv|"res\.is_null\(\)" is true\. Returning: p_path/.test(e)));
  if (shader && !testo.includes('baking_shaders')) guai.push('gli shader non sono stati preparati: manca «baking_shaders» nel diario');
  const fatti = fs.readdirSync(uscita);
  if (r.status !== 0 || guai.length || !fatti.includes(x.file)) {
    console.log(`ERRORE ${p.nome} ${per}: uscita ${r.status ?? r.signal}`);
    console.log(guai.slice(0, 10).join('\n') || testo.split('\n').slice(-25).join('\n'));
    return 1;
  }
  if (per === 'mac' && op.zip !== 'true') spawnSync('unzip', ['-oq', path.join(uscita, x.file), '-d', uscita]).status === 0 && fs.rmSync(path.join(uscita, x.file));
  if (op.impacchetta === 'false') { console.log(`ok     ${p.nome} ${per}: ${uscita}`); return 0; }
  const tar = `${uscita}.tar.gz`;
  const t = spawnSync('tar', ['-czf', tar, '-C', PACCHI, path.basename(uscita)], { encoding: 'utf8' });
  if (t.status !== 0) throw new Error(`tar: ${t.stderr}`);
  console.log(`ok     ${p.nome} ${per}: ${(fs.statSync(tar).size / 1e6).toFixed(0)} MB, ${fatti.join(', ')}`);
  return 0;
}

try {
  const g = godot();
  let esito = 0;
  for (const n of String(op.progetto || Object.keys(IMPOSTAZIONI.progetti).join(',')).split(','))
    for (const per of String(op.per || 'linux').split(',')) esito = Math.max(esito, esporta(progetto(n), per, g));
  process.exitCode = esito;
} catch (e) {
  console.error(`NON VERIFICATO: ${e.message}`);
  process.exitCode = 2;
}
