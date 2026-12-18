// Il semaforo (18/12): regola il flusso di lavoro verso main. Un solo agente alla volta pubblica, e nessuna pubblicazione
// passa senza le regole di Davide. Vedi .claude/agents/semaforo.md e SEMAFORO.json.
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
// Un controllo nuovo della prova su dispositivi (e comune.mjs) deve essere passato su WebKit in CI PRIMA di entrare su main (18/12: tre run di fila
// rossi per un controllo che in WebKit misurava 0 aerei). Il commit scrive «WebKit: <sha>» di un commit già provato nel workflow «Prova WebKit».
const FILE_WEBKIT = f => new RegExp(`^${RADICE}/strumenti/(prova-dispositivi[^/]*\\.mjs|comune\\.mjs)$`).test(f);
export function giudicaWebkit(oggetto, corpo, file, ctx) {                       // ctx: { trovato, stessiFile, runVerde } (null = non controllabile qui)
  if (!file.some(FILE_WEBKIT) || ESENTI.test(oggetto)) return [];
  const sha = (corpo.match(/^WebKit:\s*([0-9a-f]{7,40})/im) || [])[1];
  if (!sha) return ['cambia la prova su dispositivi ma non ha la riga «WebKit: <sha>» (prima va provata in CI: git push origin HEAD:claude/webkit-<nome>, aspetta «Prova WebKit» verde)'];
  if (!ctx) return [];
  if (!ctx.trovato) return [`«WebKit: ${sha}» non è un commit che conosco: spingilo prima su un ramo claude/**`];
  if (!ctx.stessiFile) return [`i file della prova su dispositivi sono diversi da quelli provati in «WebKit: ${sha}»: rifai la prova dopo l'ultima modifica`];
  if (ctx.runVerde === false) return [`il workflow «Prova WebKit» non è verde per ${sha}`];
  return [];
}
function contestoWebkit(commit, sha, file) {
  if (!sha) return null;
  const pieno = prova(['rev-parse', '--verify', '--quiet', sha + '^{commit}']);
  if (!pieno) return { trovato: false };
  const P = pieno.trim();
  const stessi = file.filter(FILE_WEBKIT).every(f => prova(['rev-parse', `${P}:${f}`]) === prova(['rev-parse', `${commit}:${f}`]));
  let runVerde = null;
  if (process.env.GITHUB_ACTIONS && process.env.GITHUB_REPOSITORY) {              // nel workflow si chiede a GitHub; in locale si controllano solo riga e file
    try { runVerde = +execFileSync('gh', ['api', `repos/${process.env.GITHUB_REPOSITORY}/actions/workflows/prova-webkit.yml/runs?head_sha=${P}&per_page=20`, '--jq', '[.workflow_runs[]|select(.conclusion=="success")]|length'], { stdio: ['ignore', 'pipe', 'pipe'] }).toString().trim() > 0; } catch { runVerde = false; }
  }
  return { trovato: true, stessiFile: stessi, runVerde };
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
    const wk = (corpo.match(/^WebKit:\s*([0-9a-f]{7,40})/im) || [])[1];
    for (const g of [...giudica(oggetto, corpo, file, lock), ...giudicaWebkit(oggetto, corpo, file, file.some(FILE_WEBKIT) ? contestoWebkit(s, wk, file) : null)]) { rossi++; console.log(`ROSSO ${s.slice(0, 8)} «${oggetto.slice(0, 70)}»: ${g}`); }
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
function leggiTutto() {                                                        // { chi?, t?, scopo?, coda: [{chi, t}] }
  if (prova(['fetch', '-q', REMOTO, 'main']) === null) throw new Error('semaforo: non riesco a leggere main (rete?)');
  let j = {}; try { j = JSON.parse(prova(['show', `FETCH_HEAD:${FLOCK}`]) || '{}'); } catch { /* file rovinato: come libero */ }
  return { ...j, coda: Array.isArray(j.coda) ? j.coda : [] };
}
const lettura = () => { const j = leggiTutto(); return j.chi ? j : null; };    // { chi, t, scopo, coda } oppure null se libero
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
// La coda (18/12): chi aspetta si mette in `coda` e il lucchetto libero lo prende SOLO il primo (prima passava a chi sondava per primo: uno
// è rimasto fuori per 25 minuti). Le voci scadono dopo `scadenza_minuti`. Funzione pura: { mossa: 'gia'|'prendi'|'accoda'|'attendi', coda }.
export function prossimaMossa(stato, chi, ora, scadMin) {
  const coda = (stato.coda || []).filter(e => ora - e.t < scadMin * 60000);
  const libero = !stato.chi || ora - stato.t > scadMin * 60000;
  const inCoda = coda.some(e => e.chi === chi);
  if (stato.chi === chi) return { mossa: 'gia', coda };
  if (libero && (coda.length === 0 || coda[0].chi === chi)) return { mossa: 'prendi', coda: coda.filter(e => e.chi !== chi) };
  return { mossa: inCoda ? 'attendi' : 'accoda', coda };
}
async function prendi() {
  const chi = chiSono(), fine = Date.now() + (+arg('--attendi', 0)) * 1000, scad = conf().scadenza_minuti;
  for (let giro = 0; ; giro++) {
    const st = leggiTutto(), m = prossimaMossa(st, chi, Date.now(), scad);
    if (m.mossa === 'gia') { console.log(`ok  il lucchetto era già tuo (${chi})`); return 0; }
    if (m.mossa === 'prendi') {
      if (st.chi) console.log(`lucchetto di ${st.chi} scaduto (oltre ${scad} min): lo prendo io`);
      if (scrivi(JSON.stringify({ chi, t: Date.now(), scopo: arg('--scopo', ''), coda: m.coda }, null, 1) + '\n', `Semaforo: lucchetto a ${chi}`)) { console.log(`ok  lucchetto preso da ${chi}: prepara, prova e pubblica su main; poi \`rilascia\``); return 0; }
      if (giro > 20) { console.log('NO  troppi tentativi: main si muove di continuo, riprova'); return 2; }
      continue;                                                                // main si è mosso: si rilegge
    }
    if (m.mossa === 'accoda') {                                                // mi metto in fila (un commit sul solo file del lucchetto)
      const nuovo = { ...(st.chi ? { chi: st.chi, t: st.t, scopo: st.scopo } : {}), coda: [...m.coda, { chi, t: Date.now() }] };
      if (scrivi(JSON.stringify(nuovo, null, 1) + '\n', `Semaforo: ${chi} in coda`)) console.log(`in coda: ${chi} (posto ${nuovo.coda.length})`);
      continue;
    }
    if (Date.now() >= fine) { const o = st.chi ? `occupato: ${st.chi} (${st.scopo || 'senza scopo'}), da ${Math.round((Date.now() - st.t) / 60000)} min` : `libero ma prima di te c'è ${m.coda[0].chi}`; console.log(`NO  ${o}; sei ${m.coda.findIndex(e => e.chi === chi) + 1}° in coda. Riprova con --attendi 540: il tuo posto resta`); return 2; }
    await dormi(+process.env.SEMAFORO_ATTESA_MS || 10000);
  }
}
function rilascia() {
  const l = lettura();
  if (!l) { console.log('ok  il lucchetto era libero'); return 0; }
  if (l.chi !== chiSono() && !(process.argv.includes('--forza') && scaduto(l))) { console.log(`NO  il lucchetto è di ${l.chi}, non tuo (--forza solo se scaduto)`); return 1; }
  for (let i = 0; i < 20; i++) { if (scrivi(JSON.stringify({ coda: leggiTutto().coda }, null, 1) + '\n', `Semaforo: lucchetto rilasciato da ${chiSono()}`)) { console.log('ok  lucchetto rilasciato'); return 0; } lettura(); }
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
  { // (18/12) un deploy non deve MAI saltare perché main è avanti: con run da 10 minuti non andava online niente. Ordine garantito dalla coda.
    const w = fs.readFileSync(path.join(REPO, '.github/workflows/pubblica.yml'), 'utf8');
    t('workflow: nessun salto «c\'è un commit più nuovo» (il deploy parte sempre)', !/FETCH_HEAD|più nuovo|semaforo\.mjs ultimo/.test(w.replace(/#.*$/gm, '')));
    t('workflow: i deploy fanno la coda e non si interrompono (cancel-in-progress false)', /group: pubblica-gioco\s+cancel-in-progress: false/.test(w));
    t('workflow: la prova su WebKit blocca la pubblicazione (niente continue-on-error)', !/continue-on-error/.test(w) && /prova-dispositivi-browser\.mjs/.test(w));
  }
  { const ag = fs.readFileSync(path.join(REPO, '.claude/agents/semaforo.md'), 'utf8'), rg = fs.readFileSync(path.join(REPO, '.claude/REGOLE-AGENTI.md'), 'utf8'), dt = fs.readFileSync(path.join(PAC, 'SEMAFORO-REGOLE.md'), 'utf8');
    t('regole: nessun thread annulla i run altrui (agente Semaforo, regole comuni, dettaglio)', /Mai annullare i run altrui/.test(ag) && /Mai annullare/.test(rg) && /Mai annullare i run altrui/.test(dt)); }
  { const pd = [`${R}/strumenti/prova-dispositivi-browser.mjs`], K = { trovato: true, stessiFile: true, runVerde: true };
    t('prova dispositivi cambiata senza «WebKit:» → rossa', giudicaWebkit('Nota', '', pd, null).length === 1);
    t('prova dispositivi con «WebKit: sha» provato e verde → verde', giudicaWebkit('Nota', 'WebKit: abcdef1', pd, K).length === 0);
    t('«WebKit: sha» sconosciuto → rosso', giudicaWebkit('Nota', 'WebKit: abcdef1', pd, { trovato: false }).length === 1);
    t('file cambiati dopo la prova WebKit → rosso', giudicaWebkit('Nota', 'WebKit: abcdef1', pd, { ...K, stessiFile: false }).length === 1);
    t('run WebKit non verde → rosso', giudicaWebkit('Nota', 'WebKit: abcdef1', pd, { ...K, runVerde: false }).length === 1);
    t('commit che non tocca la prova dispositivi non chiede WebKit', giudicaWebkit('Nota', '', [`${R}/src/a.js`], null).length === 0);
    const wf = fs.readFileSync(path.join(REPO, '.github/workflows/prova-webkit.yml'), 'utf8'), pub = fs.readFileSync(path.join(REPO, '.github/workflows/pubblica.yml'), 'utf8');
    t('workflow Prova WebKit: parte su rami claude/** quando cambia la prova dispositivi', /claude\/\*\*/.test(wf) && /prova-dispositivi\*\.mjs/.test(wf) && /prova-dispositivi-browser\.mjs/.test(wf));
    t('pubblica.yml: il cancello può leggere i run (GH_TOKEN, actions: read)', /GH_TOKEN: \$\{\{ github\.token \}\}/.test(pub) && /actions: read/.test(pub)); }
  { const ag = fs.readFileSync(path.join(REPO, '.claude/agents/semaforo.md'), 'utf8'), dt = fs.readFileSync(path.join(PAC, 'SEMAFORO-REGOLE.md'), 'utf8');
    t('regole: i controlli nuovi su dispositivi passano prima da WebKit in CI (agente, regole comuni, dettaglio)', /WebKit in CI/.test(ag) && /WebKit: <sha>/.test(fs.readFileSync(path.join(REPO, '.claude/REGOLE-AGENTI.md'), 'utf8')) && /prima WebKit in CI/.test(dt)); }
  { const tt = (n, st, chi) => prossimaMossa(st, chi, 1e9, 45).mossa, ora = 1e9, K = { chi: 'A', t: ora - 60000, scopo: 'x' };
    t('coda: occupato e non in coda → mi accodo', prossimaMossa({ ...K, coda: [] }, 'B', ora, 45).mossa === 'accoda');
    t('coda: già in coda e occupato → attendo', prossimaMossa({ ...K, coda: [{ chi: 'B', t: ora }] }, 'B', ora, 45).mossa === 'attendi');
    t('coda: libero con altri in fila → solo il primo prende', prossimaMossa({ coda: [{ chi: 'B', t: ora - 1000 }, { chi: 'C', t: ora }] }, 'C', ora, 45).mossa === 'attendi' && prossimaMossa({ coda: [{ chi: 'B', t: ora - 1000 }, { chi: 'C', t: ora }] }, 'B', ora, 45).mossa === 'prendi');
    t('coda: libero e coda vuota → prendo', prossimaMossa({ coda: [] }, 'B', ora, 45).mossa === 'prendi');
    t('coda: il primo in fila scaduto non blocca gli altri', prossimaMossa({ coda: [{ chi: 'B', t: ora - 46 * 60000 }, { chi: 'C', t: ora }] }, 'C', ora, 45).mossa === 'prendi');
    t('coda: lucchetto scaduto → il primo in fila lo prende', prossimaMossa({ chi: 'A', t: ora - 46 * 60000, coda: [{ chi: 'B', t: ora }] }, 'B', ora, 45).mossa === 'prendi'); }
  const hook = fs.readFileSync(path.join(REPO, '.githooks/pre-push'), 'utf8');
  t('l\'hook lascia passare il push del solo lucchetto prima di chiederlo', /solo-lucchetto[^\n]*continue/.test(hook) && hook.indexOf('solo-lucchetto') < hook.indexOf('tieni'));
  return ko;
}

const cmd = process.argv[2];
if (import.meta.filename === process.argv[1]) {
  if (cmd === '--prova') process.exit(provaMe() ? 1 : 0);
  else if (cmd === 'stato') { luce(); const l = lettura(); console.log(l ? `lucchetto: ${l.chi} (${l.scopo || '-'}) da ${Math.round((Date.now() - l.t) / 60000)} min${scaduto(l) ? ' [SCADUTO]' : ''}` : 'lucchetto: libero'); }
  else if (cmd === 'chi') console.log(chiSono());
  else if (cmd === 'prendi') process.exit(await prendi());
  else if (cmd === 'tieni') { const l = lettura(); const mio = l && l.chi === chiSono() && !scaduto(l); console.log(mio ? 'ok  il lucchetto è tuo' : 'NO  non hai il lucchetto: `semaforo.mjs prendi`'); process.exit(mio ? 0 : 1); }
  else if (cmd === 'rilascia') process.exit(rilascia());
  else if (cmd === 'solo-lucchetto') process.exit(trattoSoloLucchetto(arg('--da'), arg('--a', 'HEAD')) ? 0 : 1);
  else if (cmd === 'verifica') process.exit(verifica(arg('--da'), arg('--a', 'HEAD')) ? 0 : 1);
  else if (cmd === 'cancello') { const v = luce(), c = verifica(arg('--da'), arg('--a', 'HEAD')); process.exit(v && c ? 0 : 1); }
  else { console.log('uso: stato | prendi | tieni | rilascia | verifica --da R --a R | cancello --da R --a R | --prova'); process.exit(1); }
}
