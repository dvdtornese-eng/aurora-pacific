#!/usr/bin/env node
// Mette sul sito la pagina del gioco senza che chi sta giocando trovi file mancanti, e sa tornare alla versione di prima.
//   node godot/strumenti/web/carica.mjs <cartella>            pubblica la cartella scritta da impacchetta.mjs
//   node godot/strumenti/web/carica.mjs <cartella> --prova    dice che cosa farebbe: legge il server e non tocca niente
//   node godot/strumenti/web/carica.mjs --indietro [versione] rimette la pagina della versione di prima (o di quella chiesta)
// Server: FTP_SERVER=… UTENTE=… CHIAVE=… CARTELLA_SITO=/…/gioco/. Con SITO_LOCALE=<cartella> il server è quella cartella (prova-carica.mjs).
// Ordine, sempre questo: 1. salgono solo i file che mancano (il nome è la loro impronta) e la pagina vecchia resta com'è; 2. si controlla che ci
// siano tutti, della misura giusta; 3. index.html cambia in un colpo solo, e una copia resta in versioni/; 4. si tolgono solo i file che nessuna
// delle ultime TENUTE versioni nomina: chi ha il gioco aperto da prima li trova ancora, e «indietro» è lo scambio di un file solo.
// Usa curl (FTP cifrato); le credenziali passano da un file di configurazione su stdin, non dalla riga di comando, e non si scrivono mai.
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { spawn, spawnSync } from 'node:child_process';

export const TENUTE = 3;
const INSIEME = 4;   // collegamenti FTP nello stesso momento
const SOTTO = ['', 'pezzi/', 'presentazione/'];
/** i file col nome fatto dall'impronta: stesso nome, stesso contenuto. Solo questi si possono anche togliere */
const FIRMATI = {
  '': /^(programmi|motore|pagina)-[0-9a-f]{10}\.(js|css)$/,
  'pezzi/': /^[a-z0-9_-]+-[0-9a-f]{10}(-br)?(-\d{2,})?\.bin$/,
  'presentazione/': /^(orizzontale|verticale)-[0-9a-f]{10}\.(mp4|webp)$/,
};

// ---------------------------------------------------------------- il server: una cartella (prove) o l'FTP

function cartella(radice) {
  const via = (f) => path.join(radice, f);
  return {
    elenco: async (sotto) => new Map(fs.existsSync(via(sotto)) ? fs.readdirSync(via(sotto), { withFileTypes: true })
      .filter((v) => v.isFile()).map((v) => [v.name, fs.statSync(via(sotto + v.name)).size]) : []),
    leggi: async (f) => (fs.existsSync(via(f)) ? fs.readFileSync(via(f)) : null),
    carica: async (lista) => { for (const [da, a] of lista) { fs.mkdirSync(path.dirname(via(a)), { recursive: true }); fs.copyFileSync(da, via(a)); } },
    scambia: async (da, a) => { fs.mkdirSync(path.dirname(via(a)), { recursive: true }); fs.copyFileSync(da, via(a + '.nuovo')); fs.renameSync(via(a + '.nuovo'), via(a)); },
    togli: async (sotto, nomi) => { for (const n of nomi) fs.rmSync(via(sotto + n), { force: true }); },
  };
}

function ftp({ FTP_SERVER, UTENTE, CHIAVE, CARTELLA_SITO }) {
  if (!FTP_SERVER || !UTENTE || !CHIAVE || !CARTELLA_SITO) throw new Error('mancano i dati FTP');
  const q = (s) => s.replaceAll('\\', '\\\\').replaceAll('"', '\\"');
  const url = (f) => `ftp://${q(FTP_SERVER)}/${q(encodeURI((CARTELLA_SITO + f).replace(/^\/+/, '')))}`;
  const testa = `user = "${q(UTENTE)}:${q(CHIAVE)}"\nssl-reqd\ninsecure\nsilent\nshow-error\nconnect-timeout = 30\nspeed-limit = 500\nspeed-time = 60\nmax-time = 900\n`;
  // si riprova fino a tre volte; ciò che può mancare (ammessi) no: è una risposta, non un guasto
  const curl = (righe, ammessi = []) => {
    for (let giro = 1; ; giro++) {
      const r = spawnSync('curl', ['-K', '-'], { input: testa + righe, maxBuffer: 1 << 28 });
      if (r.status === 0) return r.stdout;
      if (ammessi.includes(r.status)) return null;
      if (giro === 3) throw new Error(`curl ${r.status}: ${r.stderr.toString().trim().split('\n').at(-1)}`);
      spawnSync('sleep', ['3']);
    }
  };
  const insieme = (lista, quanti) => new Promise((fatto) => {
    if (!lista.length) return fatto();
    const code = Array.from({ length: Math.min(quanti, lista.length) }, () => ({ byte: 0, righe: '' }));
    for (const [da, a, byte] of [...lista].sort((x, y) => y[2] - x[2])) {   // i grandi per primi, ognuno nella coda più vuota
      const c = code.reduce((m, x) => (x.byte < m.byte ? x : m));
      c.byte += byte;
      c.righe += `upload-file = "${q(da)}"\nurl = "${url(a)}"\n`;
    }
    let restano = code.length;
    for (const c of code) {   // ciò che non sale lo vede il controllo delle misure: qui non ci si ferma
      const p = spawn('curl', ['-K', '-'], { stdio: ['pipe', 'ignore', 'pipe'] });
      p.stderr.on('data', (d) => process.stderr.write(d));
      p.on('close', () => { if (!--restano) fatto(); });
      p.stdin.end(testa + 'retry = 3\nretry-delay = 3\nretry-all-errors\nftp-create-dirs\n' + c.righe);
    }
  });
  let giro = 0;
  return {
    async elenco(sotto) {
      const out = curl(`url = "${url(sotto)}"\n`, sotto ? [9] : []);
      const m = new Map();
      for (const riga of (out || '').toString('utf8').split('\n')) {
        const p = riga.trim().match(/^-\S+\s+\d+\s+\S+\s+\S+\s+(\d+)\s+\S+\s+\S+\s+\S+\s+(.+)$/);
        if (p) m.set(p[2], Number(p[1]));
      }
      return m;
    },
    leggi: async (f) => curl(`url = "${url(f)}"\n`, [9, 78]),
    async carica(lista) { await insieme(lista, Math.max(1, INSIEME >> giro++)); },   // se il server ne rifiuta tanti, al giro dopo sono meno
    async scambia(da, a) {
      const nome = path.posix.basename(a);
      try {
        curl(`ftp-create-dirs\nupload-file = "${q(da)}"\nurl = "${url(a + '.nuovo')}"\nquote = "-RNFR ${q(nome)}.nuovo"\nquote = "-RNTO ${q(nome)}"\n`);
      } catch (e) {   // un server che non rinomina sopra un file: si scrive direttamente
        console.log(`rinomina non riuscita (${e.message}): scrivo ${nome} direttamente`);
        curl(`ftp-create-dirs\nupload-file = "${q(da)}"\nurl = "${url(a)}"\n`);
      }
    },
    async togli(sotto, nomi) {
      for (let i = 0; i < nomi.length; i += 100) curl(`url = "${url(sotto)}"\n` + nomi.slice(i, i + 100).map((n) => `quote = "-*DELE ${q(n)}"\n`).join(''));
    },
  };
}

// ---------------------------------------------------------------- la pagina e ciò che nomina

const CONFIG = /(id="configurazione">)(\{.*?\})(<)/s;
export function config(html) {
  const t = html.match(CONFIG);
  if (!t) throw new Error('index.html: non trovo la configurazione');
  return JSON.parse(t[2]);
}
const conConfig = (html, c) => html.replace(CONFIG, (_, a, __, z) => a + JSON.stringify(c).replaceAll('<', '\\u003c') + z);

/** tutti i file che una pagina chiede: i pezzi e il video nella configurazione, gli script e lo stile nella pagina */
export function nomina(html) {
  const nomi = new Set(html.match(/\b(?:programmi|motore|pagina)-[0-9a-f]{10}\.(?:js|css)\b/g));
  (function cerca(v) {
    if (typeof v === 'string') { if (/^(pezzi|presentazione)\//.test(v)) nomi.add(v); }
    else if (v && typeof v === 'object') Object.values(v).forEach(cerca);
  })(config(html));
  return nomi;
}

const dove = (f) => (f.includes('/') ? [f.slice(0, f.indexOf('/') + 1), f.slice(f.indexOf('/') + 1)] : ['', f]);
const versioneDi = (nome) => nome.replace(/^\d+-/, '').replace(/\.html$/, '');
const adesso = () => new Date().toISOString().replace(/\D/g, '').slice(0, 14);
const mb = (n) => (n / 1e6).toFixed(1);

async function elenchi(sito) {
  const tutti = {};
  for (const s of SOTTO) tutti[s] = await sito.elenco(s);
  return tutti;
}
const manca = (la, html) => [...nomina(html)].filter((f) => { const [s, n] = dove(f); return !la[s]?.has(n); });

function scrivi(testo) {
  const f = path.join(fs.mkdtempSync(path.join(os.tmpdir(), 'carica-')), 'index.html');
  fs.writeFileSync(f, testo);
  return f;
}
async function scambiaPagina(sito, a, testo) {
  await sito.scambia(scrivi(testo), a);
  const ora = await sito.leggi(a);
  if (!ora || ora.toString('utf8') !== testo) throw new Error(`${a}: sul server non è quello nuovo`);
}

// ---------------------------------------------------------------- pubblicare

export async function pubblica(sito, locale, { prova = false, impronta = '' } = {}) {
  const inizio = Date.now();
  let pagina = fs.readFileSync(path.join(locale, 'index.html'), 'utf8');
  const la = await elenchi(sito);
  const prima = (await sito.leggi('index.html'))?.toString('utf8') || null;

  // i programmi della scheda grafica (per chi apre la prima volta) si raccolgono giocando la pagina: se questa non li ha ancora, tiene quelli
  // di prima, che stanno già sul server. L'impronta dice con quali shader sono stati raccolti
  const nuova = config(pagina), vecchia = prima && config(prima);
  const suoi = !!(nuova.programmi?.webkit && nuova.programmi?.chromium);
  for (const [motore, f] of Object.entries(vecchia?.programmi || {})) {
    const [s, n] = dove(f);
    if (!nuova.programmi?.[motore] && la[s]?.has(n)) nuova.programmi = { ...nuova.programmi, [motore]: f };
  }
  const raccolti = suoi ? impronta : vecchia?.programmiImpronta;
  if (raccolti && nuova.programmi) nuova.programmiImpronta = raccolti;
  const registra = !nuova.programmi?.webkit || !nuova.programmi?.chromium || (!!impronta && nuova.programmiImpronta !== impronta);
  pagina = conConfig(pagina, nuova);

  // ciò che sale: i file firmati che mancano (o rimasti a metà) e, fra gli altri, quelli cambiati
  const sale = [];
  for (const s of SOTTO) {
    const qui = path.join(locale, s);
    if (!fs.existsSync(qui)) continue;
    for (const v of fs.readdirSync(qui, { withFileTypes: true })) {
      if (!v.isFile() || (s === '' && v.name === 'index.html')) continue;
      const da = path.join(qui, v.name), byte = fs.statSync(da).size;
      if (la[s].get(v.name) === byte) {
        if (FIRMATI[s]?.test(v.name)) continue;
        if ((await sito.leggi(s + v.name))?.equals(fs.readFileSync(da))) continue;
      }
      sale.push([da, s + v.name, byte]);
    }
  }
  const pesa = sale.reduce((n, x) => n + x[2], 0);
  if (prova) {
    console.log(`PROVA: salirebbero ${sale.length} file, ${mb(pesa)} MB; sul server ci sono ${SOTTO.reduce((n, s) => n + la[s].size, 0)} file; programmi da raccogliere: ${registra ? 'sì' : 'no'}`);
    return { sale: sale.length, registra };
  }

  // 1 e 2: salgono, e si controlla che ci siano tutti
  let restano = sale;
  for (let giro = 0; restano.length && giro < 3; giro++) {
    await sito.carica(restano);
    const ora = await elenchi(sito);
    restano = restano.filter(([, a, byte]) => { const [s, n] = dove(a); return ora[s].get(n) !== byte; });
  }
  if (restano.length) throw new Error(`non sono saliti ${restano.length} file (${restano.slice(0, 5).map((x) => x[1]).join(', ')}): la pagina resta quella di prima`);
  const ora = await elenchi(sito);
  const senza = manca(ora, pagina);
  if (senza.length) throw new Error(`la pagina nomina ${senza.length} file che sul server non ci sono (${senza.slice(0, 5).join(', ')}): resta quella di prima`);

  // 3: la pagina di prima resta da parte (la prima volta non c'è ancora), poi lo scambio
  let versioni = [...(await sito.elenco('versioni/')).keys()].filter((n) => n.endsWith('.html')).sort();
  if (vecchia && !versioni.some((n) => versioneDi(n) === vecchia.versione)) {
    const nome = `00000000000000-${vecchia.versione}.html`;
    await sito.carica([[scrivi(prima), 'versioni/' + nome, Buffer.byteLength(prima)]]);
    versioni.unshift(nome);
  }
  const nome = `${adesso()}-${nuova.versione}.html`;
  await scambiaPagina(sito, 'versioni/' + nome, pagina);
  await scambiaPagina(sito, 'index.html', pagina);
  const doppie = versioni.filter((n) => versioneDi(n) === nuova.versione && n !== nome);
  versioni = [...versioni.filter((n) => !doppie.includes(n) && n !== nome), nome].sort();
  console.log(`online ${nuova.versione}: saliti ${sale.length} file, ${mb(pesa)} MB in ${((Date.now() - inizio) / 1000).toFixed(0)} s`);

  // 4: pulizia. Se anche una sola delle pagine tenute non si legge, non si toglie niente
  const tieni = versioni.slice(-TENUTE);
  const nominati = new Set([...nomina(pagina), ...(prima ? nomina(prima) : [])]);
  for (const n of tieni) {
    const testo = await sito.leggi('versioni/' + n);
    if (!testo) throw new Error(`versioni/${n} non si legge: non tolgo niente`);
    for (const f of nomina(testo.toString('utf8'))) nominati.add(f);
  }
  let tolti = 0, peso = 0;
  for (const s of SOTTO) {
    const via = [...ora[s].keys()].filter((n) => FIRMATI[s].test(n) && !nominati.has(s + n));
    for (const [n, byte] of ora[s]) if (!via.includes(n)) peso += byte;
    if (via.length) await sito.togli(s, via);
    tolti += via.length;
  }
  await sito.togli('versioni/', [...doppie, ...versioni.slice(0, -TENUTE)]);
  await sito.togli('', ['.ftp-deploy-sync-state.json', 'index.html.nuovo']);   // l'appunto di chi caricava prima
  console.log(`tolti ${tolti} file di versioni vecchie; sul server ${mb(peso)} MB, ${tieni.length} versioni: ${tieni.map(versioneDi).join(', ')}`);
  return { sale: sale.length, registra };
}

// ---------------------------------------------------------------- tornare indietro

export async function indietro(sito, chiesta = '') {
  const ora = (await sito.leggi('index.html'))?.toString('utf8');
  if (!ora) throw new Error('sul server non c’è index.html');
  const oggi = config(ora).versione;
  const versioni = [...(await sito.elenco('versioni/')).keys()].filter((n) => n.endsWith('.html')).sort();
  const qui = versioni.findIndex((n) => versioneDi(n) === oggi);
  const nome = chiesta ? versioni.find((n) => versioneDi(n) === chiesta)
    : versioni.slice(0, qui < 0 ? versioni.length : qui).reverse().find((n) => versioneDi(n) !== oggi);
  if (!nome) throw new Error(`nessuna versione ${chiesta || 'precedente'} fra quelle tenute: ${versioni.map(versioneDi).join(', ') || 'nessuna'}`);
  const pagina = (await sito.leggi('versioni/' + nome)).toString('utf8');
  const senza = manca(await elenchi(sito), pagina);
  if (senza.length) throw new Error(`${versioneDi(nome)}: mancano ${senza.length} file (${senza.slice(0, 5).join(', ')}): non cambio niente`);
  await scambiaPagina(sito, 'index.html', pagina);
  console.log(`tornati da ${oggi} a ${versioneDi(nome)}`);
  return versioneDi(nome);
}

// ---------------------------------------------------------------- dal terminale

if (process.argv[1] && path.basename(process.argv[1]) === 'carica.mjs') {
  const arg = process.argv.slice(2), env = process.env;
  try {
    const sito = env.SITO_LOCALE ? cartella(path.resolve(env.SITO_LOCALE)) : ftp(env);
    if (arg.includes('--indietro')) await indietro(sito, arg[arg.indexOf('--indietro') + 1] || '');
    else {
      const locale = arg.find((a) => !a.startsWith('--'));
      if (!locale) throw new Error('uso: carica.mjs <cartella> [--prova] | --indietro [versione]');
      const r = await pubblica(sito, path.resolve(locale), { prova: arg.includes('--prova'), impronta: env.IMPRONTA_SHADER || '' });
      if (env.GITHUB_OUTPUT) fs.appendFileSync(env.GITHUB_OUTPUT, `registra=${r.registra ? 'si' : 'no'}\n`);
    }
  } catch (e) {
    console.error('CARICA: FAIL · ' + e.message);
    process.exit(1);
  }
}

export { cartella, ftp };
