// Il semaforo (18/12): regola il flusso di lavoro verso main. Un solo agente alla volta pubblica, e nessuna pubblicazione
// passa senza le regole di Davide. Vedi .claude/agents/semaforo.md e SEMAFORO.json.
//   node strumenti/semaforo.mjs ultimo --da SHA --a CIMA     esce 0 se tra i due cambia solo il lucchetto (il deploy procede)
//   node strumenti/semaforo.mjs chi                        il tuo nome unico: va nel commit come riga «Semaforo: <nome>»
//   node strumenti/semaforo.mjs stato                       luce (SEMAFORO.json) e lucchetto (chi lo tiene)
//   node strumenti/semaforo.mjs prendi [--chi N] [--attendi S] [--scopo T]   prende il lucchetto (S secondi di attesa al massimo)
//   node strumenti/semaforo.mjs tieni [--chi N]             esce 0 solo se il lucchetto è tuo
//   node strumenti/semaforo.mjs rilascia [--chi N] [--forza]   lo rilascia (--forza solo se scaduto)
//   node strumenti/semaforo.mjs solo-lucchetto --da REV --a REV   esce 0 se il tratto tocca solo SEMAFORO-LUCCHETTO.json (l'hook non chiede il lucchetto)
//   node strumenti/semaforo.mjs verifica --da REV --a REV   controlla i commit del tratto (provato su iPhone/iPad/Mac, controllo del difetto)
//   node strumenti/semaforo.mjs cancello --da REV --a REV   quello che gira nel workflow prima di pubblicare: luce + verifica
//   node strumenti/semaforo.mjs --prova                     prova di sé stesso (nella build)
// Il lucchetto è il file SEMAFORO-LUCCHETTO.json su main: git rifiuta il secondo push, quindi due thread non lo prendono insieme.
import os from 'node:os'; import crypto from 'node:crypto'; import fs from 'node:fs'; import path from 'node:path'; import { execFileSync } from 'node:child_process';
const PAC = path.resolve(import.meta.dirname, '..');                    // la cartella del gioco (pacifico/)
const REPO = path.resolve(PAC, '../../..');                              // la radice del repo

const REMOTO = process.env.SEMAFORO_REMOTO || 'origin';
const CONF = path.join(PAC, 'SEMAFORO.json');
const RADICE = path.relative(REPO, PAC).split(path.sep).join('/');
const conf = () => JSON.parse(fs.readFileSync(CONF, 'utf8'));
const arg = (n, d = null) => { const i = process.argv.indexOf(n); return i >= 0 && process.argv[i + 1] && !process.argv[i + 1].startsWith('--') ? process.argv[i + 1] : d; };
const git = (a, o = {}) => execFileSync('git', a, { cwd: o.cwd || REPO, stdio: ['ignore', 'pipe', 'pipe'], env: { ...process.env, GIT_AUTHOR_NAME: 'semaforo', GIT_AUTHOR_EMAIL: 'semaforo@invalid', GIT_COMMITTER_NAME: 'semaforo', GIT_COMMITTER_EMAIL: 'semaforo@invalid' } }).toString();
const prova = (a, o) => { try { return git(a, o); } catch { return null; } };
const dormi = ms => new Promise(r => setTimeout(r, ms));
// Chi sono: un nome UNICO per clone (ramo + codice casuale scritto una volta in .git/semaforo-id), mai uguale a quello di un altro thread.
function chiSono() {
  if (arg('--chi') || process.env.SEMAFORO_CHI) return arg('--chi') || process.env.SEMAFORO_CHI;
  const f = path.join(REPO, '.git', 'semaforo-id');
  try { return fs.readFileSync(f, 'utf8').trim(); } catch { /* prima volta */ }
  const ramo = (prova(['rev-parse', '--abbrev-ref', 'HEAD']) || 'agente').trim().replace(/[^\w.-]/g, '-').slice(0, 40);
  const id = `${ramo}#${crypto.randomBytes(4).toString('hex')}`;
  try { fs.writeFileSync(f, id + '\n'); } catch { /* sola lettura: id per questa sola esecuzione */ }
  return id;
}

// ---- le regole dei commit (valgono per i commit NUOVI del tratto, mai per la storia vecchia) ----
const ESENTI = /^(Revert|Ripristino|Merge)\b/i;                                  // tornare indietro o unire non è una modifica nuova
const DIFETTO = /\b(corregg\w*|ripar\w*|fix\w*|difett\w*|regress\w*|bug|risolt\w*|sistem\w*)\b/i;
const NEL_GIOCO = f => f.startsWith(RADICE + '/src/') || f === RADICE + '/index.html';
const CONTROLLO = f => new RegExp(`^${RADICE}/(strumenti/(prova|controlla)-[^/]+\\.mjs|prova\\.mjs)$`).test(f);
const FLOCK_REL = `${RADICE}/SEMAFORO-LUCCHETTO.json`;
// `lock` = chi teneva il lucchetto nell'albero di quel commit ('' = nessuno); undefined = non controllare (prove vecchie).
// Chi pubblica deve scrivere nel commit la riga «Semaforo: <suo nome>» (`semaforo.mjs chi`) e quel nome deve essere il proprietario del lucchetto.
export function giudica(oggetto, corpo, file, lock) {
  const guai = [];
  if (file.length && file.every(f => f === FLOCK_REL)) return guai;                // prendere o rilasciare il lucchetto
  if (lock !== undefined) {
    const tr = (corpo.match(/^Semaforo:\s*(\S+)/im) || [])[1];
    if (!lock) guai.push('pubblicato senza il lucchetto (semaforo.mjs prendi)');
    else if (tr !== lock) guai.push(`il lucchetto era di ${lock} ma il commit ${tr ? 'dice «Semaforo: ' + tr + '»' : 'non ha la riga «Semaforo: <nome>»'} (il nome si legge con semaforo.mjs chi)`);
  }
  if (ESENTI.test(oggetto)) return guai;
  if (file.some(NEL_GIOCO)) {
    const p = (corpo.match(/^Provato(?: su)?:\s*(.+)$/im) || [])[1] || '';
    const mancano = [['iPhone', /iphone/i], ['iPad/tablet', /ipad|tablet/i], ['Mac/desktop', /mac|desktop/i]].filter(([, re]) => !re.test(p)).map(([n]) => n);
    if (mancano.length) guai.push(`tocca il gioco ma la riga «Provato: …» non cita ${mancano.join(', ')} (regola di Davide: ogni modifica su iPhone, iPad e Mac)`);
    if (DIFETTO.test(oggetto) && !file.some(CONTROLLO)) guai.push('corregge un difetto ma non aggiunge né cambia un controllo automatico (prova-regressioni.mjs, prova-*.mjs o controlla-*.mjs)');
  }
  return guai;
}
function verifica(da, a) {
  const zero = !da || /^0+$/.test(da) || prova(['cat-file', '-e', da + '^{commit}']) === null;
  const tratto = zero ? [`${a}^..${a}`] : [`${da}..${a}`];
  const shas = (prova(['rev-list', '--no-merges', '--reverse', ...tratto]) || '').split('\n').filter(Boolean);
  let rossi = 0;
  for (const s of shas) {
    const oggetto = git(['log', '-1', '--format=%s', s]).trim(), corpo = git(['log', '-1', '--format=%b', s]);
    const file = git(['diff-tree', '--no-commit-id', '--name-only', '-r', '--root', s]).split('\n').filter(Boolean);
    let lock = ''; try { lock = JSON.parse(prova(['show', `${s}:${FLOCK_REL}`]) || '{}').chi || ''; } catch { /* file assente: nessuno */ }
    for (const g of giudica(oggetto, corpo, file, lock)) { rossi++; console.log(`ROSSO ${s.slice(0, 8)} «${oggetto.slice(0, 70)}»: ${g}`); }
  }
  console.log(`${rossi ? 'NO  ' : 'ok  '} ${shas.length} commit controllati (provato su iPhone/iPad/Mac, controllo per ogni difetto)`);
  return rossi === 0;
}

// Il push che prende o rilascia il lucchetto tocca SOLO il suo file: quello non deve chiedere il lucchetto (altrimenti non lo prende nessuno).
export const soloLucchetto = file => file.length > 0 && file.every(f => f === `${RADICE}/SEMAFORO-LUCCHETTO.json`);
function trattoSoloLucchetto(da, a) {
  if (!da || /^0+$/.test(da) || prova(['cat-file', '-e', da + '^{commit}']) === null) return false;
  return soloLucchetto((prova(['diff', '--name-only', da, a]) || '').split('\n').filter(Boolean));
}

// «Questo commit è ancora l'ultimo?» (workflow, prima del caricamento FTP): sì se main non si è mosso, o si è mosso SOLO per il lucchetto
// (quei commit non fanno partire nessuna pubblicazione: se contassero come «più nuovi» non andrebbe online niente).
function ultimo(da, a, cwd) {
  if (!da || !a || da === a) return true;
  const mod = (prova(['diff', '--name-only', da, a], { cwd }) ?? null);
  return mod !== null && (mod.split('\n').filter(Boolean).length === 0 || soloLucchetto(mod.split('\n').filter(Boolean)));
}

// ---- la luce ----
function luce() {
  const c = conf();
  console.log(`${c.stato === 'verde' ? 'ok  ' : 'NO  '} semaforo ${c.stato}${c.stato === 'verde' ? '' : ': ' + c.motivo}`);
  return c.stato === 'verde';
}

// ---- il lucchetto ----
// È il file SEMAFORO-LUCCHETTO.json su main: chi lo prende fa un commit (piccolo, che non fa partire la pubblicazione) e git rifiuta
// il secondo che prova nello stesso momento (main si è mosso). Non servono tag né rami in più (il proxy del cloud li rifiuta).
const FLOCK = FLOCK_REL;
function lettura() {                                                           // { chi, t, scopo } oppure null se libero
  if (prova(['fetch', '-q', REMOTO, 'main']) === null) throw new Error('semaforo: non riesco a leggere main (rete?)');
  const j = JSON.parse(prova(['show', `FETCH_HEAD:${FLOCK}`]) || '{}');
  return j.chi ? j : null;
}
const scaduto = l => Date.now() - l.t > conf().scadenza_minuti * 60000;
function scrivi(contenuto, messaggio) {                                        // un commit solo sul file del lucchetto, sopra main, spinto su main
  const idx = path.join(REPO, '.git', 'semaforo-indice');
  const env = { ...process.env, GIT_INDEX_FILE: idx };
  const g = a => execFileSync('git', a, { cwd: REPO, env: { ...env, GIT_AUTHOR_NAME: 'semaforo', GIT_AUTHOR_EMAIL: 'semaforo@invalid', GIT_COMMITTER_NAME: 'semaforo', GIT_COMMITTER_EMAIL: 'semaforo@invalid' }, stdio: ['pipe', 'pipe', 'pipe'], input: contenuto }).toString().trim();
  try {
    g(['read-tree', 'FETCH_HEAD']);
    const blob = g(['hash-object', '-w', '--stdin']);
    g(['update-index', '--add', '--cacheinfo', `100644,${blob},${FLOCK}`]);
    const c = g(['commit-tree', g(['write-tree']), '-p', 'FETCH_HEAD', '-m', messaggio]);
    try { execFileSync('git', ['push', '-q', REMOTO, `${c}:refs/heads/main`], { cwd: REPO, stdio: ['ignore', 'pipe', 'pipe'] }); return true; }
    catch (e) { const t = String(e.stderr || ''); if (/rejected|non-fast-forward|fetch first|stale/i.test(t)) return false; throw new Error('semaforo: il push su main è stato rifiutato: ' + t.trim().split('\n').slice(-2).join(' ')); }
  } finally { fs.rmSync(idx, { force: true }); }
}
async function prendi() {
  const chi = chiSono(), fine = Date.now() + (+arg('--attendi', 0)) * 1000;
  for (let giro = 0; ; giro++) {
    const l = lettura();
    if (l && l.chi === chi) { console.log(`ok  il lucchetto era già tuo (${chi})`); return 0; }
    if (!l || scaduto(l)) {
      if (l) console.log(`lucchetto di ${l.chi} scaduto (oltre ${conf().scadenza_minuti} min): lo prendo io`);
      if (scrivi(JSON.stringify({ chi, t: Date.now(), scopo: arg('--scopo', '') }, null, 1) + '\n', `Semaforo: lucchetto a ${chi}`)) { console.log(`ok  lucchetto preso da ${chi}: prepara, prova e pubblica su main; poi \`rilascia\``); return 0; }
      if (giro > 20) { console.log('NO  troppi tentativi: main si muove di continuo, riprova'); return 2; }
      continue;                                                                // main si è mosso: si rilegge
    }
    if (Date.now() >= fine) { console.log(`NO  occupato: ${l.chi} (${l.scopo || 'senza scopo'}), da ${Math.round((Date.now() - l.t) / 60000)} min. Aspetta o riprova con --attendi 300`); return 2; }
    await dormi(15000);
  }
}
function rilascia() {
  const l = lettura();
  if (!l) { console.log('ok  il lucchetto era libero'); return 0; }
  if (l.chi !== chiSono() && !(process.argv.includes('--forza') && scaduto(l))) { console.log(`NO  il lucchetto è di ${l.chi}, non tuo (--forza solo se scaduto)`); return 1; }
  for (let i = 0; i < 20; i++) { if (scrivi('{}\n', `Semaforo: lucchetto rilasciato da ${chiSono()}`)) { console.log('ok  lucchetto rilasciato'); return 0; } lettura(); }
  console.log('NO  non sono riuscito a rilasciarlo: riprova'); return 1;
}

// ---- prova di sé stesso ----
function provaMe() {
  let ko = 0; const t = (nome, ok) => { if (!ok) ko++; console.log(`${ok ? 'ok  ' : 'NO  '} ${nome}`); };
  const R = RADICE, P = (s = 'iPhone, iPad, Mac') => `Provato: ${s}`;
  t('modifica del gioco senza «Provato» → rossa', giudica('Nuvole più morbide', '', [`${R}/src/grafica/cielo.js`]).length === 1);
  t('«Provato» senza iPad → rossa', giudica('Nuvole', P('iPhone, Mac'), [`${R}/src/a.js`]).length === 1);
  t('«Provato» completo → verde', giudica('Nuvole', P(), [`${R}/src/a.js`]).length === 0);
  t('correzione senza controllo → rossa', giudica('Corregge le nuvole', P(), [`${R}/src/a.js`]).length === 1);
  t('correzione con controllo → verde', giudica('Corregge le nuvole', P(), [`${R}/src/a.js`, `${R}/strumenti/prova-regressioni.mjs`]).length === 0);
  t('documenti e strumenti senza «Provato» → verdi', giudica('Nota', '', [`${R}/CLAUDE.md`, `${R}/strumenti/x.mjs`]).length === 0);
  t('ripristino della versione → esente', giudica('Ripristino versione di prima', '', [`${R}/src/a.js`]).length === 0);
  t('il push del solo lucchetto non chiede il lucchetto', soloLucchetto([`${R}/SEMAFORO-LUCCHETTO.json`]));
  t('un push che tocca anche altro lo chiede', !soloLucchetto([`${R}/SEMAFORO-LUCCHETTO.json`, `${R}/src/a.js`]) && !soloLucchetto([]));
  t('commit del proprietario del lucchetto → verde', giudica('Nota', 'Semaforo: A#1', [`${R}/CLAUDE.md`], 'A#1').length === 0);
  t('commit di chi non è il proprietario → rosso', giudica('Nota', 'Semaforo: B#2', [`${R}/CLAUDE.md`], 'A#1').length === 1);
  t('commit senza la riga «Semaforo» → rosso', giudica('Nota', '', [`${R}/CLAUDE.md`], 'A#1').length === 1);
  t('commit senza nessun lucchetto → rosso', giudica('Nota', 'Semaforo: A#1', [`${R}/CLAUDE.md`], '').length === 1);
  t('prendere/rilasciare il lucchetto non chiede il lucchetto', giudica('Semaforo: lucchetto', '', [FLOCK_REL], '').length === 0);
  t('due thread nello stesso posto hanno nomi diversi (nome unico, non Claude@vm)', /randomBytes/.test(fs.readFileSync(import.meta.filename, 'utf8')) && !/@vm|HOSTNAME/.test(chiSono.toString()));
  { // il passo «ultimo main» del workflow: uno spostamento di main dovuto solo al lucchetto NON deve fermare il caricamento (bug 18/12 08:45)
    const w = fs.readFileSync(path.join(REPO, '.github/workflows/pubblica.yml'), 'utf8');
    t('workflow: «ultimo main» usa semaforo.mjs ultimo (il lucchetto non ferma il deploy)', /semaforo\.mjs ultimo --da "\$GITHUB_SHA"/.test(w) && !/\[ "\$CIMA" != "\$GITHUB_SHA" \]/.test(w));
    t('workflow: la prova su WebKit blocca la pubblicazione (niente continue-on-error)', !/continue-on-error/.test(w) && /prova-dispositivi-browser\.mjs/.test(w));
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'sem-')), gg = (...a) => execFileSync('git', ['-c', 'user.name=t', '-c', 'user.email=t@t', ...a], { cwd: dir, stdio: ['ignore', 'pipe', 'pipe'] }).toString().trim();
    try {
      gg('init', '-q', '-b', 'main'); fs.mkdirSync(path.join(dir, R), { recursive: true });
      fs.writeFileSync(path.join(dir, 'a.txt'), '1'); gg('add', '-A'); gg('commit', '-qm', 'uno'); const c1 = gg('rev-parse', 'HEAD');
      fs.writeFileSync(path.join(dir, FLOCK_REL), '{}'); gg('add', '-A'); gg('commit', '-qm', 'lucchetto'); const c2 = gg('rev-parse', 'HEAD');
      fs.writeFileSync(path.join(dir, 'a.txt'), '2'); gg('add', '-A'); gg('commit', '-qm', 'due'); const c3 = gg('rev-parse', 'HEAD');
      const u = (a, b) => ultimo(a, b, dir);
      t('main mosso solo dal lucchetto → il deploy procede', u(c1, c2));
      t('main mosso da altro → il deploy cede il posto', !u(c1, c3));
    } finally { fs.rmSync(dir, { recursive: true, force: true }); }
  }
  const hook = fs.readFileSync(path.join(REPO, '.githooks/pre-push'), 'utf8');
  t('l\'hook lascia passare il push del solo lucchetto prima di chiederlo', /solo-lucchetto[^\n]*continue/.test(hook) && hook.indexOf('solo-lucchetto') < hook.indexOf('tieni'));
  return ko;
}

const cmd = process.argv[2];
if (import.meta.filename === process.argv[1]) {
  if (cmd === '--prova') process.exit(provaMe() ? 1 : 0);
  else if (cmd === 'stato') { luce(); const l = lettura(); console.log(l ? `lucchetto: ${l.chi} (${l.scopo || '-'}) da ${Math.round((Date.now() - l.t) / 60000)} min${scaduto(l) ? ' [SCADUTO]' : ''}` : 'lucchetto: libero'); }
  else if (cmd === 'ultimo') { const u = ultimo(arg('--da'), arg('--a')); console.log(u ? 'ok  questo commit è ancora l\'ultimo (o main si è mosso solo per il lucchetto)' : 'NO  su main c\'è un commit più nuovo con altre modifiche'); process.exit(u ? 0 : 1); }
  else if (cmd === 'chi') console.log(chiSono());
  else if (cmd === 'prendi') process.exit(await prendi());
  else if (cmd === 'tieni') { const l = lettura(); const mio = l && l.chi === chiSono() && !scaduto(l); console.log(mio ? 'ok  il lucchetto è tuo' : 'NO  non hai il lucchetto: `semaforo.mjs prendi`'); process.exit(mio ? 0 : 1); }
  else if (cmd === 'rilascia') process.exit(rilascia());
  else if (cmd === 'solo-lucchetto') process.exit(trattoSoloLucchetto(arg('--da'), arg('--a', 'HEAD')) ? 0 : 1);
  else if (cmd === 'verifica') process.exit(verifica(arg('--da'), arg('--a', 'HEAD')) ? 0 : 1);
  else if (cmd === 'cancello') { const v = luce(), c = verifica(arg('--da'), arg('--a', 'HEAD')); process.exit(v && c ? 0 : 1); }
  else { console.log('uso: stato | prendi | tieni | rilascia | verifica --da R --a R | cancello --da R --a R | --prova'); process.exit(1); }
}
