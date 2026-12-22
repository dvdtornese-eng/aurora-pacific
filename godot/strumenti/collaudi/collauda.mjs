#!/usr/bin/env node
// Comando unico dei collaudi Godot. Che cosa fa ogni pezzo: CONTRATTO.md.
//   node godot/strumenti/collaudi/collauda.mjs <comando> [--progetto banco] [--formati a,b] [--tappe volo,folla] [--binario FILE] [--approva [tappe]]
//   controprove   i controlli sanno diventare rossi?
//   controlli     script, scene, risorse, modelli, licenze, registro dei difetti (le prove della logica le esegue godot/strumenti/prova.sh)
//   foto          apre il gioco in ogni formato di schermo: foto, misure, errori (con --binario prova l'app esportata)
//   giudica       confronta foto e misure già raccolte in uscite/ e scrive godot-prove/resoconto/index.html (--formati: solo quelli)
//   tutto         controlli, foto, giudica
// Esce con 0 se è tutto verde, 1 se c'è un difetto, 2 se non ha potuto lavorare.
import fs from 'node:fs';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { QUI, USCITE, LAVORO, IMPOSTAZIONI, godot, progetto, prepara, piano, importa, errori, leggiJson, lancia, inParallelo, schermo } from './comune.mjs';

const [comando = 'tutto', ...resto] = process.argv.slice(2);
const op = {};
for (let i = 0; i < resto.length; i++) if (/^--\w+=/.test(resto[i])) op[resto[i].slice(2).split('=')[0]] = resto[i].slice(resto[i].indexOf('=') + 1);
else if (resto[i].startsWith('--')) op[resto[i].slice(2)] = resto[i + 1] && !resto[i + 1].startsWith('--') ? resto[++i] : true;
const RESOCONTO = path.join(USCITE, '../resoconto');
const PIATTAFORMA = { linux: 'linux', darwin: 'macos', win32: 'windows' }[process.platform];
const nomi = String(op.progetto || Object.keys(IMPOSTAZIONI.progetti).join(',')).split(',');

function nodo(file, ...argomenti) {
  const r = spawnSync(process.execPath, [path.join(QUI, file), ...argomenti], { stdio: 'inherit', env: { ...process.env, ...(file.startsWith('controlli/') ? { GODOT: trovaGodot() } : {}) } });
  return r.status ?? 2;
}
let _g;
const trovaGodot = () => (_g ??= godot());
const peggio = (...e) => (e.includes(1) ? 1 : e.find((x) => x) ?? 0);

async function controprove() {
  const env = { ...process.env, GODOT: trovaGodot() };
  const prove = ['prova-motore.mjs', 'controlli/prova-controlli.mjs', 'immagini/prova-immagini.mjs', 'prestazioni/prova-prestazioni.mjs', 'registro/prova-registro.mjs', 'piattaforme/prova-piattaforme.mjs'];
  return peggio(...await inParallelo(prove, 3, async (f) => {
    const r = await lancia([process.execPath, path.join(QUI, f)], { env, limite: 420000 });
    console.log(`\n— ${f}: ${r.stato === 0 ? 'bene' : 'MALE'}\n${r.testo.trim()}`);
    return r.stato ?? 2;
  }));
}

function controlli(p) {
  const dove = prepara(p);
  // strumenti/ non sta nella copia (Godot non la guarda), ma qualche prova ne usa uno script (prova_maglie_strette)
  const attrezzi = path.join(p.via, 'strumenti');
  if (fs.existsSync(attrezzi)) fs.cpSync(attrezzi, path.join(dove, 'strumenti'), { recursive: true, filter: (f) => fs.lstatSync(f).isDirectory() || /\.(gd|gdignore)$/.test(f) });
  const a = nodo('controlli/controlla-progetto.mjs', '--progetto', dove, '--json', path.join(RESOCONTO, 'esito-controlli.json'));
  // le app per telefono non si portano dietro le texture da computer
  const c = fs.existsSync(path.join(p.via, 'export_presets.cfg')) ? nodo('piattaforme/peso-telefono.mjs', '--progetto', p.via) : 0;
  return peggio(a, c, nodo('registro/controlla-registro.mjs'));
}

/** Peso dell'app esportata: tutta la cartella dell'eseguibile, o tutto il pacchetto .app sul Mac. */
function pesoApp(file) {
  const i = file.indexOf('.app/');
  const cartella = i > 0 ? file.slice(0, i + 4) : path.dirname(file);
  const byte = fs.readdirSync(cartella, { recursive: true, withFileTypes: true }).filter((v) => v.isFile()).reduce((s, v) => s + fs.statSync(path.join(v.parentPath, v.name)).size, 0);
  return Math.round(byte / 1e5) / 10;
}

async function foto(p) {
  let base;
  if (op.binario) base = [path.resolve(op.binario)];
  else {
    const g = trovaGodot();
    // --profilo web: la grafica della webapp al posto di quella del formato
    const avvio = piano(p, op.profilo ? { profili: Object.fromEntries(Object.keys(IMPOSTAZIONI.formati).map((n) => [n, op.profilo])) } : {}, op.piano);
    if (op.tappe) avvio.tappe = avvio.tappe.filter((t) => String(op.tappe).split(',').includes(t.nome));   // solo alcune, per provare in fretta
    const dove = prepara(p, { conMotore: true, avvio });
    importa(g, dove);
    base = [g, '--path', dove];
  }
  const formati = op.formati ? String(op.formati).split(',') : Object.keys(IMPOSTAZIONI.formati);
  const uscita = path.join(USCITE, p.nome, PIATTAFORMA);
  fs.rmSync(path.join(uscita, 'finito.txt'), { force: true });
  fs.mkdirSync(uscita, { recursive: true });
  // due formati alla volta solo dove si disegna col processore: lì i tempi non si giudicano
  return peggio(...await inParallelo(formati, process.platform === 'linux' && !op.misura ? 2 : 1, async (f) => {
    const x = IMPOSTAZIONI.formati[f];
    if (!x) throw new Error(`formato sconosciuto: ${f}`);
    fs.rmSync(path.join(uscita, f), { recursive: true, force: true });
    const grafica = op.grafica ? String(op.grafica).split(' ') : ['--rendering-method', x.renderer];
    // passo fisso: stessa foto a ogni giro. Con --misura il tempo scorre davvero, senza aspettare lo schermo.
    // --passo 120: finge uno schermo da 120 fotogrammi al secondo.
    // --piano FILE: altre tappe, per esempio prove/prestazioni/pesi.json (quanto costa ogni parte dell'immagine).
    // --lunga MINUTI: come gioca una persona, con lo schermo che detta il ritmo.
    const lunga = Number(op.lunga || 0);
    const tempo = lunga ? [] : op.misura ? ['--disable-vsync'] : ['--fixed-fps', String(op.passo || 60)];
    // le macchine di GitHub non hanno altoparlanti: il suono si mescola lo stesso, ma non esce
    const suono = process.platform === 'linux' || process.env.CI ? ['--audio-driver', 'Dummy'] : [];
    const { comandi, env } = schermo([...base, ...grafica, ...tempo, ...suono, '--windowed', '--resolution', x.finestra.join('x'), '--position', '0,0',
      '--', `--collaudo-formato=${f}`, `--collaudo-uscita=${uscita}`, `--profilo=${op.profilo || x.profilo}`, ...(op.misura ? [`--collaudo-secondi=${op.misura === true ? 20 : op.misura}`] : []), ...(lunga ? [`--collaudo-lunga=${lunga}`] : []),
      ...(op.minuto ? [`--collaudo-minuto=${op.minuto}`] : []), ...(op.scala ? [`--collaudo-scala=${op.scala}`] : [])]);
    const t0 = Date.now();
    // ogni formato ha la sua cartella user://: due giri insieme si rubavano la cache degli shader
    const dati = path.join(LAVORO, `dati-${p.nome}-${f}`);
    // col processore, sulle macchine di GitHub, il giro «mac» passa i 10 minuti
    const r = await lancia(comandi, { env: process.platform === 'linux' ? { ...env, XDG_DATA_HOME: dati } : env, limite: (process.platform === 'linux' ? 1200000 : 600000) + lunga * 70000 + (op.piano ? 300000 : 0) });
    const diario = r.testo;
    fs.mkdirSync(path.join(uscita, f), { recursive: true });
    fs.writeFileSync(path.join(uscita, f, 'diario.txt'), diario);
    const via = path.join(uscita, f, 'rapporto.json');
    const rap = fs.existsSync(via) ? leggiJson(via) : null;
    if (rap && op.binario) { rap.peso_mb = pesoApp(path.resolve(op.binario)); fs.writeFileSync(via, JSON.stringify(rap, null, 2)); }
    const guai = [...new Set([...(rap?.errori || []).map((e) => `${e.testo} (${e.dove})`), ...errori(diario)])];
    const bene = rap?.finito && !guai.length;
    console.log(`${bene ? 'ok    ' : 'ERRORE'} ${p.nome} ${PIATTAFORMA} ${f}: ${rap ? `${rap.tappe.length} tappe, ${rap.dispositivo.scheda}, ${rap.dispositivo.renderer}` : `non è partito (uscita ${r.stato ?? r.segnale})`}, ${((Date.now() - t0) / 1000).toFixed(0)} s`);
    for (const e of guai.slice(0, 8)) console.log(`       ✗ ${e}`);
    if (lunga && fs.existsSync(path.join(uscita, 'serie.json'))) {
      const serie = path.join(uscita, '../..', `../serie-${p.nome}-${f}.json`);
      fs.renameSync(path.join(uscita, 'serie.json'), serie);
      fs.renameSync(path.join(uscita, 'traccia.json'), serie.replace('serie-', 'traccia-'));
      if (nodo('prestazioni/calore.mjs', serie)) return 1;
    }
    if (!rap) console.log(diario.trim().split('\n').slice(-12).join('\n'));
    return bene ? 0 : 1;
  }));
}

/** Le misure in una tabella leggibile anche nel diario di GitHub. */
function riassunto() {
  if (!fs.existsSync(USCITE)) return;
  const righe = fs.readdirSync(USCITE, { recursive: true }).filter((f) => path.basename(f) === 'rapporto.json').sort().flatMap((f) => {
    const r = leggiJson(path.join(USCITE, f));
    const d = r.dispositivo;
    return [`${r.progetto} · ${r.piattaforma} · ${r.formato} · ${d.scheda} · ${d.renderer} (${d.driver}) · ${d.finestra.join('x')} · texture ${(d.texture_lette || []).map((x) => (d.texture_peso?.[x] > 1.4 ? `${x} aperte (peso ${d.texture_peso[x]})` : x)).join(' ') || '?'} · avvio ${(r.avvio_ms / 1000).toFixed(1)} s`,
      ...r.tappe.map((t) => `    ${t.nome.padEnd(10)} ${String(t.ms.mediano).padStart(8)} ms, p95 ${t.ms.p95} · gpu ${t.gpu_ms?.mediano ?? '—'} · ${t.chiamate} chiamate (scena ${t.chiamate_scena ?? '—'}, ombre ${t.chiamate_ombre ?? '—'}, schermo ${t.chiamate_schermo ?? '—'}) · ${t.triangoli} triangoli · oggetti ${t.oggetti} · video ${t.memoria_video_mb} MB (texture ${t.memoria_texture_mb}, buffer ${t.memoria_buffer_mb ?? '—'}) · audio ${t.audio_db} dB${d.software ? ' · scheda finta: i tempi non contano' : ''}`)];
  });
  if (righe.length) console.log(`\nMisure\n${righe.join('\n')}\n`);
}

function giudica() {
  riassunto();
  const a = nodo('prestazioni/valuta.mjs', '--uscite', USCITE, '--json', path.join(RESOCONTO, 'esito-prestazioni.json'));
  const b = nodo('immagini/confronta.mjs', '--uscite', USCITE, '--riferimenti', path.join(USCITE, '../riferimenti'), '--rapporto', RESOCONTO, ...(op.formati ? ['--solo', String(op.formati).split(',').map((f) => `*/*/${f}`).join(',')] : []), ...(op.approva ? ['--approva', ...(op.approva === true ? [] : ['--tappe', op.approva])] : []));
  console.log(`\nResoconto: ${path.relative(process.cwd(), path.join(RESOCONTO, 'index.html'))}`);
  return peggio(a, b);
}

const perTutti = async (f) => peggio(...await inParallelo(nomi, 1, (n) => f(progetto(n))));
try {
  const giri = {
    controprove, giudica,
    controlli: () => perTutti(controlli), foto: () => perTutti(foto),
    tutto: async () => peggio(await perTutti(controlli), await perTutti(foto), giudica()),
  };
  if (!giri[comando]) throw new Error(`comando sconosciuto: ${comando}. Vedi l'inizio di collauda.mjs`);
  process.exitCode = await giri[comando]();
} catch (e) {
  console.error(`NON VERIFICATO: ${e.message}`);
  process.exitCode = 2;
}
