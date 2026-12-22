// Funzioni comuni dei collaudi Godot: impostazioni, percorsi, copia di lavoro del progetto.
import fs from 'node:fs';
import path from 'node:path';
import { spawn, spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

export const QUI = path.dirname(fileURLToPath(import.meta.url));
export const RADICE = path.resolve(QUI, '../../..');
// fuori da godot/: copie, foto e misure non sono parte del gioco
export const USCITE = path.join(RADICE, 'godot-prove/uscite');
export const LAVORO = path.join(RADICE, 'godot-prove/.lavoro');
export const leggiJson = (p) => JSON.parse(fs.readFileSync(p, 'utf8'));
export const IMPOSTAZIONI = leggiJson(path.join(QUI, 'collaudi.json'));

/** Il programma Godot: GODOT=, poi il PATH, poi il posto solito sul Mac. */
export function godot() {
  const posti = [process.env.GODOT, process.env.GODOT_BIN, 'godot', '/Applications/Godot.app/Contents/MacOS/Godot'].filter(Boolean);
  for (const p of posti) {
    const r = spawnSync(p, ['--version'], { encoding: 'utf8', timeout: 60000 });
    if (r.status === 0) {
      const v = r.stdout.trim().split('\n').pop();
      if (!v.startsWith(IMPOSTAZIONI.godot)) throw new Error(`${p} è Godot ${v}, serve ${IMPOSTAZIONI.godot}`);
      return p;
    }
  }
  throw new Error('Godot non trovato: metti il percorso in GODOT=');
}

/** Un progetto per nome (collaudi.json) o per cartella. */
export function progetto(nome) {
  const p = IMPOSTAZIONI.progetti[nome] || { via: nome };
  const via = path.resolve(RADICE, p.via);
  if (!fs.existsSync(path.join(via, 'project.godot'))) throw new Error(`${nome}: non c'è un progetto Godot in ${p.via}`);
  return { nome: IMPOSTAZIONI.progetti[nome] ? nome : path.basename(via), via, prestiti: p.prestiti || [], piano: p.piano || 'collaudo/piano.json', attesaDi: p.attesa_di || '' };
}

function copiaSeCambia(da, a) {
  const s = fs.statSync(da);
  if (fs.existsSync(a)) { const d = fs.statSync(a); if (d.size === s.size && Math.abs(d.mtimeMs - s.mtimeMs) < 2) return; }
  fs.mkdirSync(path.dirname(a), { recursive: true });
  fs.copyFileSync(da, a);
  fs.utimesSync(a, s.atime, s.mtime);
  // un'importazione fallita resta segnata nel file .import e Godot non ci riprova: file nuovo, importazione nuova
  if (!fs.existsSync(`${da}.import`)) fs.rmSync(`${a}.import`, { force: true });
}

function elenco(cartella, rel = '') {
  return fs.readdirSync(path.join(cartella, rel), { withFileTypes: true }).flatMap((v) => {
    const r = path.join(rel, v.name);
    if (['.godot', '.git', 'uscite', 'android'].includes(v.name) || v.isSymbolicLink()) return [];
    // le cartelle che Godot non guarda (.gdignore) non servono alla copia
    if (v.isDirectory()) return fs.existsSync(path.join(cartella, r, '.gdignore')) ? [] : elenco(cartella, r);
    return [r];
  });
}

/**
 * Copia di lavoro del progetto, con i file in prestito. L'importazione (.godot) resta da un giro all'altro.
 * conMotore: aggiunge addons/collaudo; avvio: accende il motore e gli passa il piano.
 */
export function prepara(p, { conMotore = false, avvio = null, ritocca = null } = {}) {
  const dove = path.join(LAVORO, p.nome);
  fs.mkdirSync(dove, { recursive: true });
  // una copia, un collaudo per volta: un altro comando toglierebbe il motore di prova sotto il gioco aperto, che non finirebbe più
  const occupata = path.join(LAVORO, `${p.nome}.occupata`), altro = fs.existsSync(occupata) ? Number(fs.readFileSync(occupata, 'utf8')) : 0;
  if (altro && ![process.pid, process.ppid].includes(altro) && vivo(altro)) throw new Error(`«${p.nome}» è già in prova (processo ${altro}): aspetta che finisca`);
  fs.writeFileSync(occupata, String(process.pid));
  const voluti = new Map(elenco(p.via).map((f) => [f, path.join(p.via, f)]));
  if (!voluti.has('export_presets.cfg')) voluti.set('export_presets.cfg', path.join(RADICE, 'godot/export_presets.cfg'));
  for (const x of p.prestiti) voluti.set(path.normalize(x.a), path.join(RADICE, x.da));
  if (conMotore) for (const f of elenco(path.join(QUI, 'motore'))) voluti.set(path.join('addons/collaudo', f), path.join(QUI, 'motore', f));
  // via i file messi da noi che non servono più; quelli creati da Godot (.import, .uid, texture tolte dai .glb) restano
  const nota = path.join(LAVORO, `${p.nome}.elenco.json`);
  for (const f of fs.existsSync(nota) ? leggiJson(nota) : []) if (!voluti.has(f)) for (const x of [f, `${f}.import`, `${f}.uid`]) fs.rmSync(path.join(dove, x), { force: true });
  fs.writeFileSync(nota, JSON.stringify([...voluti.keys()]));
  for (const [f, da] of voluti) {
    if (f === 'project.godot') continue;
    // ritocca(file, testo) cambia le regole d'importazione solo nella copia (il browser vuole immagini più piccole)
    const testo = ritocca && f.endsWith('.import') ? fs.readFileSync(da, 'utf8') : null, nuovo = testo && ritocca(f, testo), a = path.join(dove, f);
    if (!nuovo || nuovo === testo) copiaSeCambia(da, a);
    else if (!fs.existsSync(a) || fs.readFileSync(a, 'utf8') !== nuovo) { fs.mkdirSync(path.dirname(a), { recursive: true }); fs.writeFileSync(a, nuovo); }
  }
  let pg = fs.readFileSync(path.join(p.via, 'project.godot'), 'utf8');
  if (avvio) {
    // primo tra i nodi automatici, così la tacca finta c'è già quando si apre il gioco
    const riga = 'Collaudo="*res://addons/collaudo/collaudo.gd"';
    pg = /^\[autoload\]\s*$/m.test(pg) ? pg.replace(/^\[autoload\]\s*$/m, `[autoload]\n\n${riga}`) : `${pg}\n[autoload]\n\n${riga}\n`;
    fs.writeFileSync(path.join(dove, 'addons/collaudo/piano.json'), JSON.stringify(avvio, null, 2));
  }
  for (const [sezione, chiave, valore] of avvio?.impostazioni || []) pg = imposta(pg, sezione, chiave, valore);
  const file = path.join(dove, 'project.godot');
  if (!fs.existsSync(file) || fs.readFileSync(file, 'utf8') !== pg) fs.writeFileSync(file, pg);
  return dove;
}

function vivo(pid) {
  try { process.kill(pid, 0); return true; } catch { return false; }
}

/** Scrive un'impostazione in project.godot, sostituendo quella che c'è. */
export function imposta(testo, sezione, chiave, valore) {
  const riga = `${chiave}=${valore}`;
  const parti = testo.split(/^(?=\[[\w]+\]\s*$)/m);
  const i = parti.findIndex((x) => x.startsWith(`[${sezione}]`));
  if (i < 0) return `${testo.trimEnd()}\n\n[${sezione}]\n\n${riga}\n`;
  const re = new RegExp(`^${chiave.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')}=.*$`, 'm');
  parti[i] = re.test(parti[i]) ? parti[i].replace(re, riga) : `${parti[i].trimEnd()}\n${riga}\n\n`;
  return parti.join('');
}

/** Il piano del progetto più ciò che serve al motore. */
export function piano(p, altro = {}, altroPiano = '') {
  const via = path.join(p.via, altroPiano || p.piano);
  if (!fs.existsSync(via)) throw new Error(`${p.nome}: manca ${altroPiano || p.piano} (le tappe da fotografare e misurare)`);
  const f = Object.entries(IMPOSTAZIONI.formati);
  return {
    attesa_di: p.attesaDi, ...leggiJson(via), progetto: p.nome,
    profili: Object.fromEntries(f.map(([n, x]) => [n, x.profilo])), tacche: Object.fromEntries(f.map(([n, x]) => [n, x.tacca])), ...altro,
  };
}

/** Errori scritti da Godot: può uscire con 0 e averne. */
export const errori = (testo) => testo.replace(/\x1b\[[0-9;]*m/g, '').split(/\r?\n/)
  .filter((r) => /^\s*(SCRIPT ERROR|SHADER ERROR|USER ERROR|USER SCRIPT ERROR|ERROR):/.test(r));

/**
 * Importa le risorse. Quando cambiano le lingue (.csv) Godot 4.8, che importa in parallelo, a volte cade (SIGABRT «double free», SIGILL) o perde di vista
 * il file che sta importando (22/12, due lavori su nove): solo in quei due casi un secondo giro riprende da dov'era. Ogni altro errore resta un errore.
 */
export function importa(g, dove) {
  const giro = () => {
    const r = spawnSync(g, ['--headless', '--path', dove, '--import'], { encoding: 'utf8', timeout: 1200000, maxBuffer: 1 << 28 });
    return { r, e: errori(`${r.stdout}\n${r.stderr}`) };
  };
  let { r, e } = giro();
  const caduto = ['SIGABRT', 'SIGSEGV', 'SIGILL'].includes(r.signal) || r.status > 128, perso = e.length > 0 && e.every((x) => /Can't find file '.*' during file reimport/.test(x));
  if (caduto || perso) {
    console.log(`Godot è caduto o si è perso mentre importava (${r.signal ?? r.status}${perso ? `, ${e[0]}` : ''}): secondo giro`);
    // l'elenco dei file rimasto a metà fa sbagliare anche il secondo giro (visto su GitHub il 22/12): si rifà da capo, le importazioni finite restano
    const editor = path.join(dove, '.godot/editor');
    for (const f of fs.existsSync(editor) ? fs.readdirSync(editor) : []) if (f.startsWith('filesystem_cache')) fs.rmSync(path.join(editor, f));
    ({ r, e } = giro());
  }
  if (r.status !== 0 || e.length) throw new Error(`importazione non riuscita (uscita ${r.status ?? r.signal})\n${e.slice(0, 10).join('\n')}`);
}

/** Lancia un programma senza fermare gli altri. A tempo scaduto lo chiude con i suoi figli (xvfb-run ne ha). */
export function lancia(comandi, { env = process.env, limite = 300000 } = {}) {
  return new Promise((fatto) => {
    const gruppo = process.platform !== 'win32';
    const p = spawn(comandi[0], comandi.slice(1), { env, detached: gruppo, stdio: ['ignore', 'pipe', 'pipe'] });
    const pezzi = [];
    p.stdout.on('data', (d) => pezzi.push(d));
    p.stderr.on('data', (d) => pezzi.push(d));
    const sveglia = setTimeout(() => { pezzi.push(Buffer.from(`\nTEMPO SCADUTO dopo ${limite / 1000} s\n`)); try { gruppo ? process.kill(-p.pid, 'SIGKILL') : p.kill('SIGKILL'); } catch { /* già chiuso */ } }, limite);
    const fine = (stato, segnale) => { clearTimeout(sveglia); fatto({ stato, segnale, testo: Buffer.concat(pezzi).toString('utf8') }); };
    p.on('error', (e) => { pezzi.push(Buffer.from(e.message)); fine(null, 'errore'); });
    p.on('close', fine);
  });
}

/** Esegue f su ogni voce, al massimo n alla volta; restituisce i risultati in ordine. */
export async function inParallelo(voci, n, f) {
  const esiti = new Array(voci.length);
  let i = 0;
  await Promise.all(Array.from({ length: Math.min(n, voci.length) }, async () => { while (i < voci.length) { const k = i++; esiti[k] = await f(voci[k]); } }));
  return esiti;
}

/** Su Linux senza scheda grafica si disegna col processore (lavapipe) dentro uno schermo finto. */
export function schermo(comandi) {
  if (process.platform !== 'linux' || process.env.DISPLAY) return { comandi, env: process.env };
  const env = { ...process.env };
  const icd = ['/opt/lavapipe/lvp_icd.json', '/usr/share/vulkan/icd.d/lvp_icd.json', '/usr/share/vulkan/icd.d/lvp_icd.x86_64.json'].find((f) => fs.existsSync(f));
  if (!fs.existsSync('/dev/dri') && icd) env.VK_ICD_FILENAMES ||= icd;
  return { comandi: ['xvfb-run', '-a', '-s', '-screen 0 1600x1300x24', ...comandi], env };
}
