// Controlla la struttura del progetto Godot, senza Godot (un secondo). Uso: node godot/strumenti/controlla-struttura.mjs
//   --di <file>   dice di chi è un file          --radice <cartella>   controlla un'altra copia (serve alle prove)
// Ferma la build se: un file non ha un'area; due classi hanno lo stesso nome; il nucleo usa nodi o matematica non deterministica;
// un modello 3D è costruito in codice; un percorso res:// non esiste; un JSON è rotto; una risorsa non ha una licenza che ne
// permette la pubblicazione (il repository è pubblico, scelta di Davide del 22/12); un file pesa troppo o contiene una chiave.
import fs from 'node:fs';
import path from 'node:path';
import vm from 'node:vm';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { fuoriTetto } from './pacchetti/rilievi.mjs';
import { difettiMotore } from './web/motore/controlla-motore.mjs';

const arg = n => { const i = process.argv.indexOf(n); return i > 0 ? process.argv[i + 1] : null; };
const RAD = path.resolve(arg('--radice') || path.join(import.meta.dirname, '..'));
const leggi = f => fs.readFileSync(path.join(RAD, f), 'utf8');

const glob = g => new RegExp('^' + g.replace(/[.+^${}()|[\]\\]/g, '\\$&').replace(/\*\*|\*/g, m => (m === '**' ? '.*' : '[^/]*')) + '$');
const prop = JSON.parse(leggi('PROPRIETA.json'));
const regole = prop.regole.flatMap(([area, gg]) => gg.map(g => ({ area, re: glob(g) })));
const proprietario = f => regole.find(r => r.re.test(f))?.area || null;
if (arg('--di')) { console.log(proprietario(path.relative(RAD, path.resolve(arg('--di')))) || 'NESSUNO'); process.exit(0); }

const file = [];
(function giro(c) {
  for (const e of fs.readdirSync(path.join(RAD, c), { withFileTypes: true })) {
    const f = c ? c + '/' + e.name : e.name;
    if (['.godot', 'uscite', 'android', '.DS_Store'].includes(e.name)) continue;
    if (e.isDirectory()) giro(f); else file.push(f);
  }
})('');

let male = 0;
const esito = (bene, che, elenco = []) => {
  if (!bene) male++;
  console.log(`${bene ? 'ok  ' : 'NO  '} ${che}`);
  for (const r of elenco.slice(0, 15)) console.log(`       ${r}`);
  if (elenco.length > 15) console.log(`       … e altri ${elenco.length - 15}`);
};
const controlla = (che, elenco) => esito(elenco.length === 0, che, elenco);

const terzi = f => f.startsWith('addons/');
const gd = file.filter(f => f.endsWith('.gd') && !terzi(f));
// righe di codice senza commenti né stringhe (basta per cercare nomi di funzioni e classi)
const codice = f => leggi(f).split('\n').map(r => r.replace(/"(?:[^"\\]|\\.)*"/g, '""').replace(/#.*$/, ''));
const cerca = (elenco, re) => elenco.flatMap(f => codice(f).flatMap((r, i) => (re.test(r) ? [`${f}:${i + 1}  ${r.trim().slice(0, 90)}`] : [])));

controlla('ogni file ha un\'area in PROPRIETA.json', file.filter(f => !proprietario(f)));
controlla('nomi dei file: minuscole, cifre, trattini, niente spazi o accenti', file.filter(f => !/^[A-Za-z0-9_.\-/]+$/.test(f) || (f.endsWith('.gd') && /[A-Z-]/.test(f))));

const classi = new Map(), doppie = [];
for (const f of gd) for (const r of codice(f)) {
  const n = r.match(/^\s*(?:@abstract\s+)?class_name\s+(\w+)/)?.[1];
  if (!n) continue;
  if (classi.has(n)) doppie.push(`${n}: ${classi.get(n)} e ${f}`); else classi.set(n, f);
}
const autoload = [...(leggi('project.godot').match(/\[autoload\]([\s\S]*?)(\n\[|$)/)?.[1] || '').matchAll(/^(\w+)="\*?(res:\/\/[^"]+)"/gm)];
for (const [, n] of autoload) if (classi.has(n)) doppie.push(`${n}: è sia un autoload sia la classe di ${classi.get(n)}`);
controlla('ogni class_name è unica e non copre un autoload', doppie);

// su una copia appena scaricata (GitHub) l'elenco delle classi non c'è: uno strumento lanciato con «godot -s» che le chiama per nome lì
// non si compila. Deve prenderle per percorso, con preload
const nomiClassi = new RegExp(`\\b(${[...classi.keys()].join('|')})\\b(?=\\.|\\s*=|\\])`);
controlla('gli strumenti dei pacchetti, lanciati da soli, prendono le classi per percorso', cerca(gd.filter(f => f.startsWith('strumenti/pacchetti/') && /^extends SceneTree/m.test(leggi(f))), nomiClassi));

const nucleo = gd.filter(f => f.startsWith('nucleo/'));
controlla('nucleo: solo numeri deterministici (Numeri, Caso), mai la matematica del sistema', cerca(nucleo,
  /(?<![\w.])(sin|cos|tan|asin|acos|atan|atan2|sinh|cosh|tanh|exp|log|pow|randf|randi|randf_range|randi_range|randfn|randomize|smoothstep|ease)\s*\(|\*\*|\b(Time|OS|Engine|Input)\.|\.(rotated|slerp|slerpni|angle_to|signed_angle_to|looking_at|get_euler|shuffle|pick_random)\(|\bQuaternion\.from_euler|\bBasis\.from_euler/));
controlla('nucleo: niente nodi, scene o autoload', cerca(nucleo, new RegExp(`^\\s*extends\\s+(Node|Control|Resource|MainLoop|SceneTree)|get_tree\\(|\\b(${['RenderingServer', 'PhysicsServer3D', 'AudioServer', ...autoload.map(a => a[1])].join('|')})\\.`)));

const FORMA_LIBERA = /^(cielo|oceano|nuvole|isole|effetti|prove|strumenti)\//;
controlla('nessun modello 3D costruito in codice (solo acqua, terreno, cielo ed effetti)', [
  ...cerca(gd.filter(f => !FORMA_LIBERA.test(f)), /\b(SurfaceTool|ArrayMesh|ImmediateMesh|BoxMesh|SphereMesh|CylinderMesh|CapsuleMesh|TorusMesh|PrismMesh|TubeTrailMesh|RibbonTrailMesh|CSG\w+)\b/),
  ...file.filter(f => f.endsWith('.tscn') && !FORMA_LIBERA.test(f) && !terzi(f) && /type="(BoxMesh|SphereMesh|CylinderMesh|CapsuleMesh|TorusMesh|PrismMesh|CSG\w+)"/.test(leggi(f))),
]);

const via = [];
for (const f of file.filter(f => /\.(gd|tscn|tres|gdshader|gdshaderinc|godot)$/.test(f) && !terzi(f))) {
  leggi(f).split('\n').forEach((r, i) => {
    if (/^\s*(#|\/\/)/.test(r)) return;
    for (const m of r.matchAll(/(?:path=|include\s+|load\(|preload\()"(res:\/\/[^"%]+\.\w+)"/g)) if (!fs.existsSync(path.join(RAD, m[1].slice(6)))) via.push(`${f}:${i + 1}  ${m[1]}`);
  });
}
for (const [, n, v] of autoload) if (!fs.existsSync(path.join(RAD, v.slice(6)))) via.push(`autoload ${n}: ${v}`);
controlla('i percorsi res:// scritti nei file esistono', via);

// (22/12) unendo due rami git può tenere due volte la stessa riga: le funzioni risultano doppie e quello shader non si compila più
controlla('ogni shader include un file una volta sola', file.filter(f => /\.(gdshader|gdshaderinc)$/.test(f) && !terzi(f)).flatMap(f => {
  const inclusi = [...leggi(f).matchAll(/^\s*#include\s+"([^"]+)"/gm)].map(m => m[1]);
  return inclusi.filter((v, i) => inclusi.indexOf(v) !== i).map(v => `${f}: ${v}`);
}));

const json = [], rotti = [];
for (const f of file.filter(f => f.endsWith('.json') && !terzi(f))) try { json.push([f, JSON.parse(leggi(f))]); } catch (e) { rotti.push(`${f}: ${e.message}`); }
controlla('i JSON si leggono', rotti);

// ogni risorsa non scritta da noi (modelli, immagini, suoni, font) è dichiarata nel RISORSE.json della sua cartella o di una sopra
const BUONE = /^(propria|meshy|cc0|cc-by-4\.0|cc-by-3\.0|ofl-1\.1|mit|bsd|apache-2\.0|pubblico dominio)$/i;
const dichiarate = [];
const maldette = [];
const senzaCompressione = [];   // file che hanno una ragione scritta (campo senza_compressione) per non essere compressi
for (const [f, d] of json.filter(([f]) => path.basename(f) === 'RISORSE.json')) for (const r of d.risorse || []) {
  const base = path.dirname(f) === '.' ? '' : path.dirname(f) + '/';
  if (!r.file || !r.origine || !r.licenza) maldette.push(`${f}: a «${r.file || '?'}» manca file, origine o licenza`);
  else if (!BUONE.test(r.licenza)) maldette.push(`${f}: «${r.licenza}» per ${r.file} non permette di pubblicare il file in un repository pubblico, o non è nell'elenco`);
  else if (/^cc-by/i.test(r.licenza) && !r.autore) maldette.push(`${f}: ${r.file} è ${r.licenza} e deve dire l'autore`);
  else { dichiarate.push(glob(base + r.file)); if (r.senza_compressione) senzaCompressione.push(glob(base + r.file)); }
}
controlla('RISORSE.json: origine, autore e licenza pubblicabile', maldette);
// 22/12: due rami avevano dato lo stesso nome a due cose diverse in pagina.js: uniti, il gioco nel browser non partiva
controlla('gli script della pagina web si leggono', file.filter(f => /^strumenti\/web\/.*\.js$/.test(f)).flatMap(f => { try { new vm.Script(leggi(f)); return []; } catch (e) { return [`${f}: ${e.message}`]; } }));
// 22/12: nelle unioni CREDITS.md restava indietro e il Wildcat e il Devastator uscivano senza il nome di chi li ha fatti
const CREDITI = path.join(path.dirname(fileURLToPath(import.meta.url)), '../../app-sorgenti/aurora-squadron/pacifico/CREDITS.md');
const crediti = fs.existsSync(CREDITI) ? fs.readFileSync(CREDITI, 'utf8') : '';
const senzaNome = new Set(json.filter(([f]) => path.basename(f) === 'RISORSE.json').flatMap(([f, d]) => (d.risorse || []).flatMap(r =>
  (String(r.origine).match(/https:\/\/(sketchfab\.com\/3d-models|www\.meshy\.ai)\/[^\s",)»;]+/g) || []).map(u => u.replace(/\.$/, '')).filter(u => !crediti.includes(u)).map(u => `${f}: ${u}`))));
controlla(crediti ? 'CREDITS.md nomina ogni modello preso da altri' : 'CREDITS.md non è qui accanto: gli autori dei modelli NON sono verificati', crediti ? [...senzaNome] : []);
controlla('ogni modello, immagine, suono e font è dichiarato in un RISORSE.json', file.filter(f => /\.(glb|gltf|blend|png|jpe?g|webp|svg|bin|exr|hdr|ktx2?|dds|wav|ogg|mp3|mp4|ttf|otf|woff2?|efkefc)$/i.test(f) && !terzi(f) && !dichiarate.some(re => re.test(f))));

// (23/12, controllo delle licenze) i pezzi degli aerei abbattuti sono ritagli dei modelli: stesso autore e stessa licenza del loro aereo
// (il credito di helijah per F6F e B5N era andato a un altro, e 48 file non avevano nessuna riga)
const voci = json.filter(([f]) => path.basename(f) === 'RISORSE.json').flatMap(([f, d]) => (d.risorse || []).map(r => (
  { r, re: glob((path.dirname(f) === '.' ? '' : path.dirname(f) + '/') + r.file) })));
const voceDi = f => voci.find(v => v.re.test(f))?.r;
controlla("i pezzi degli aerei abbattuti portano autore e licenza del loro aereo", file.filter(f => /^effetti\/rottami\/maglie\/.+\.res$/.test(f)).flatMap(f => {
  const id = path.basename(f, '.res').replace(/_telefono$/, '');
  const suo = voceDi(f), aereo = voceDi(`mezzi/aerei/${id}/${id}.glb`);
  return suo && aereo && suo.licenza === aereo.licenza && suo.autore === aereo.autore ? [] : [`${f}: diverso da mezzi/aerei/${id}`];
}));
// (23/12) le voci erano passate a Qwen3-TTS e i crediti dicevano ancora Kokoro
const MOTORI = { qwen: 'Qwen3-TTS', kokoro: 'Kokoro' };
const motori = new Set(json.filter(([f]) => /^strumenti\/personaggi\/movimenti\/.+\.json$/.test(f)).map(([, d]) => d.motore).filter(Boolean));
const parlate = voceDi('personaggi/voci/en/una.ogg');
controlla('i crediti delle voci nominano il motore che le ha fatte', [...motori].filter(m => !parlate?.origine?.includes(MOTORI[m] ?? m)));
// (23/12) OFL e MIT chiedono di mostrare la riga di copyright: sta nel campo «avviso», che la scheda Riconoscimenti stampa
controlla('caratteri e icone di altri hanno la riga di copyright («avviso»)', voci.map(v => v.r).filter(r => /^(ofl-1\.1|mit)$/i.test(r.licenza) && /\.(woff2?|ttf|otf|svg)$/i.test(r.file) && !r.avviso).map(r => r.file));

// (22/12, trovato dal thread dei personaggi) le texture tirate fuori da un .glb nascono senza compressione per la scheda grafica:
// circa cinque volte la memoria video. Modelli e mondo: compress/mode 2 (VRAM); le normali anche normal_map=1.
const importa = file.filter(f => /\.(png|jpe?g|webp|tga)\.import$/i.test(f) && /^(mezzi|personaggi|isole|oceano|cielo|nuvole|effetti)\//.test(f) && /importer="texture"/.test(leggi(f)));
controlla('texture del mondo e dei modelli compresse per la scheda grafica (compress/mode=2)', importa.filter(f => !/^compress\/mode=2$/m.test(leggi(f)) && !senzaCompressione.some(re => re.test(f.replace(/\.import$/, '')))));

// (22/12) la carta della campagna non è una foto: nei suoi colori ci sono distanze. Compressa con perdita sposta le coste di due punti
controlla('le immagini che portano misure restano esatte (compress/mode=0)', ['interfaccia/campagna/carta.png.import'].filter(f => !/^compress\/mode=0$/m.test(leggi(f))));

// (22/12) nel browser e sul telefono il rilievo di un aereo pesava il doppio del suo colore: ogni .import ha il suo tetto
controlla('rilievi e materiali dei mezzi entro il tetto del browser (node strumenti/pacchetti/rilievi.mjs --scrivi)', fuoriTetto(RAD).map(([f, t]) => `${path.relative(RAD, f)}: tetto ${t}`));

// (22/12) il motore del browser è compilato senza le parti che il gioco non usa: chi ne usa una nuova deve saperlo qui, non sul telefono
controlla('il gioco usa solo classi che il motore del browser ha (strumenti/web/motore)', difettiMotore(null, RAD));

// (29/12) Mac, iPhone e iPad leggono 16 immagini per disegno e il motore se ne tiene 4: la tredicesima di un materiale si posa su quella da cui
// il cielo legge ora e meteo, e il cielo diventa nero. Era successo al mare di Midway, e nelle prove su Linux (32 immagini) non si vedeva
const IMMAGINI = 12;
const intero = (f, visti = new Set()) => {
  if (visti.has(f) || !file.includes(f)) return '';
  visti.add(f);
  return leggi(f).replace(/\/\*[\s\S]*?\*\//g, '').replace(/(^|[^:])\/\/.*$/gm, '$1').replace(/#include\s+"res:\/\/([^"]+)"/g, (_, g) => intero(g, visti));
};
controlla(`nessun materiale legge più di ${IMMAGINI} immagini: con una in più il cielo è nero su Mac e iPhone`, file.filter(f => f.endsWith('.gdshader')).flatMap(f => {
  // lo stesso nome in due rami di un #ifdef è un'immagine sola; schermo e profondità hanno un posto loro nel motore
  const nomi = new Map([...intero(f).matchAll(/uniform\s+(?:(?:high|medium|low)p\s+)?sampler\w+\s+(\w+)\s*(?:\[\s*(\d+)\s*\])?([^;]*);/g)]
    .filter(m => !/hint_(screen|depth|normal_roughness)_texture/.test(m[3])).map(m => [m[1], Number(m[2] || 1)]));
  const n = [...nomi.values()].reduce((s, q) => s + q, 0);
  return n > IMMAGINI ? [`${f}: ${n}`] : [];
}));

const MB = f => fs.statSync(path.join(RAD, f)).size / 1048576;
controlla('nessun file sopra 25 MB (gli originali stanno nelle Release, non in git)', file.filter(f => MB(f) > 25).map(f => `${f}  ${MB(f).toFixed(1)} MB`));
controlla("nessun segno di conflitto lasciato da un'unione", file.filter(f => /\.(gd|gdshader|gdshaderinc|cfg|csv|json|md|sh|mjs|py|tres|tscn|godot|yml|html)$/.test(f)).flatMap(f =>
  leggi(f).split('\n').flatMap((r, i) => /^(<{7}|>{7}) /.test(r) ? [`${f}:${i + 1}  ${r.slice(0, 40)}`] : [])));
controlla('nessuna chiave o password nei file', file.filter(f => /\.(gd|cfg|json|md|sh|mjs|py|tres|tscn|godot|yml)$/.test(f)).filter(f =>
  /-----BEGIN [A-Z ]*PRIVATE KEY|gh[pousr]_[A-Za-z0-9]{30,}|AKIA[0-9A-Z]{16}|sk-[A-Za-z0-9_-]{24,}|(password|passwd|api_?key|secret|token)\s*[:=]\s*["'][^"'\s]{12,}["']/i.test(leggi(f))));

// la Regia (laboratorio/) controlla prima di salvare: un tipo o un campo nuovo dei dati che lei non conosce spegne «Salva» sul sito
const regia = path.join(RAD, '..', 'laboratorio', 'lab.mjs');
if (fs.existsSync(regia)) {
  const r = spawnSync(process.execPath, [regia, 'controlla', 'tutti'], { encoding: 'utf8' });
  esito(r.status === 0, 'la Regia salva ogni scena e missione del gioco (node laboratorio/lab.mjs controlla tutti)',
    `${r.stdout}${r.stderr}`.split('\n').filter(x => x.includes(': errore: ') || /Error/.test(x)));
}

const peso = file.reduce((s, f) => s + MB(f), 0);
console.log(`STRUTTURA: ${male ? 'FAIL' : 'PASS'} · ${file.length} file, ${gd.length} script, ${classi.size} classi, ${peso.toFixed(1)} MB${male ? `, ${male} controlli falliti` : ''}`);
process.exit(male ? 1 : 0);
