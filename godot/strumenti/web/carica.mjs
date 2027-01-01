#!/usr/bin/env node
// Mette sul sito la pagina del gioco senza che chi sta giocando trovi file mancanti, e sa tornare alla versione di prima.
//   node godot/strumenti/web/carica.mjs <cartella>            pubblica la cartella scritta da impacchetta.mjs
//   node godot/strumenti/web/carica.mjs <cartella> --prova    dice che cosa farebbe: legge il server e non tocca niente
//   node godot/strumenti/web/carica.mjs --indietro [versione] rimette la pagina della versione di prima (o di quella chiesta)
// Server: FTP_SERVER=… UTENTE=… CHIAVE=… CARTELLA_SITO=/…/gioco/. Con SITO_LOCALE=<cartella> il server è quella cartella (prova-carica.mjs).
// Ordine, sempre questo: 1. salgono solo i file che mancano (il nome è la loro impronta) e la pagina vecchia resta com'è; 2. si controlla che ci
// siano tutti, della misura giusta; 3. index.html cambia in un colpo solo, e una copia resta in versioni/; 4. si tolgono solo i file che nessuna
// delle ultime TENUTE versioni nomina: chi ha il gioco aperto da prima li trova ancora, e «indietro» è lo scambio di un file solo.
// Usa basic-ftp (FTP cifrato): `npm ci --prefix godot/strumenti/web`. Le credenziali arrivano dall'ambiente e non si scrivono mai.
import fs from 'node:fs';
import path from 'node:path';
import { Readable, Writable } from 'node:stream';

export const TENUTE = 3;
const INSIEME = 4;   // collegamenti FTP nello stesso momento
const SOTTO = ['', 'pezzi/', 'presentazione/'];
/** i file col nome fatto dall'impronta: stesso nome, stesso contenuto. Solo questi si possono anche togliere */
const FIRMATI = {
  '': /^((programmi|motore|pagina)-[0-9a-f]{10}\.(js|css)|barlow(-semi)?-condensed-[0-9a-f]{10}\.woff2)$/,
  'pezzi/': /^[a-z0-9_-]+-[0-9a-f]{10}(-br)?(-\d{2,})?\.bin$/,
  'presentazione/': /^(orizzontale|verticale)-[0-9a-f]{10}\.(mp4|webp)$/,
};

// ---------------------------------------------------------------- pazienza
export const ATTESE = [5, 15, 30, 60];   // secondi fra un tentativo e l'altro: Aruba a volte non risponde per un minuto o due
const dormi = (s) => new Promise((fatto) => setTimeout(fatto, s * 1000));
const pulito = (testo) => testo.replace(/\d{1,3}(\.\d{1,3}){3}(:\d+)?/g, '[server]');   // il registro è pubblico
/** fa `fai`; se va male dice perché, `dopo` rimette a posto e riprova aspettando ogni volta di più */
export async function insisti(fai, { volte = ATTESE.length + 1, nome = 'server', dopo = () => {}, pausa = dormi } = {}) {
  for (let volta = 1; ; volta++) {
    try { return await fai(); } catch (e) {
      dopo();
      if (volta >= volte || e.code === 530 || e.code === 550) throw e;   // password o cartella sbagliate: riprovare non serve
      console.log(`${nome}: ${pulito(e.message)}. Riprovo fra ${ATTESE[volta - 1]} s (tentativo ${volta + 1} di ${volte})`);
      await pausa(ATTESE[volta - 1]);
    }
  }
}

// ---------------------------------------------------------------- il server: una cartella (prove) o l'FTP
// leggi(vie): di una cartella ('' o che finisce con «/») l'elenco nome → misura, di un file il contenuto (null se non c'è)
// scambia([[file, testo]]): ogni file cambia in un colpo solo, nell'ordine dato; rende ciò che poi si legge sul server
const eCartella = (v) => v === '' || v.endsWith('/');

function cartella(radice) {
  const via = (f) => path.join(radice, f);
  const elenco = (sotto) => new Map(fs.existsSync(via(sotto)) ? fs.readdirSync(via(sotto), { withFileTypes: true })
    .filter((v) => v.isFile()).map((v) => [v.name, fs.statSync(via(sotto + v.name)).size]) : []);
  const scrivi = (da, a) => { fs.mkdirSync(path.dirname(via(a)), { recursive: true }); fs.copyFileSync(da, via(a)); };
  return {
    leggi: async (vie) => vie.map((v) => (eCartella(v) ? elenco(v) : fs.existsSync(via(v)) ? fs.readFileSync(via(v)) : null)),
    carica: async (lista) => { for (const [da, a] of lista) scrivi(da, a); },
    scambia: async (lista) => lista.map(([a, testo]) => {
      fs.mkdirSync(path.dirname(via(a)), { recursive: true });
      fs.writeFileSync(via(a + '.nuovo'), testo);
      fs.renameSync(via(a + '.nuovo'), via(a));
      return fs.readFileSync(via(a));
    }),
    togli: async (lista) => { for (const f of lista) fs.rmSync(via(f), { force: true }); },
    chiudi: () => {},
  };
}

// Il server è lontano e aprire un collegamento costa qualche secondo: se ne tengono aperti al più INSIEME e ci passa tutto. Con curl no: in FTP
// cifrato ne apre uno nuovo per ogni file (29/12: 100-150 secondi di passo per pochi MB)
function ftp({ FTP_SERVER, UTENTE, CHIAVE, CARTELLA_SITO, ALTRA_MACCHINA }, { pausa } = {}) {
  if (!FTP_SERVER || !UTENTE || !CHIAVE || !CARTELLA_SITO) throw new Error('mancano i dati FTP');
  const [host, porta] = FTP_SERVER.split(':');
  const radice = CARTELLA_SITO.replace(/^\/+/, '');
  const aperti = [];   // un posto per collegamento
  let giro = 0, collegato = false;
  async function apri() {
    const { Client } = await import('basic-ftp');
    const c = new Client(30000);
    try {
      await c.access({ host, port: Number(porta) || 21, user: UTENTE, password: CHIAVE, secure: true, secureOptions: { rejectUnauthorized: false } });
      await c.cd(radice);   // la cartella del gioco deve esserci: da qui le vie sono tutte relative
    } catch (e) { c.close(); e.message = 'il collegamento non si apre: ' + e.message; throw e; }
    collegato = true;
    return c;
  }
  const chiudi = (i) => { aperti[i]?.close(); aperti[i] = null; };
  /** fa una cosa sul collegamento i; se va male lo riapre e riprova */
  // Se il server non ha mai risposto, niente è stato toccato: l'errore porta «muto» (uscita 3). Ad alcune macchine di GitHub non risponde proprio:
  // se ce n'è un'altra da provare (ALTRA_MACCHINA=si) si insiste poco
  const su = (i, fai, volte = !collegato && ALTRA_MACCHINA === 'si' ? 2 : undefined) => insisti(async () => { aperti[i] ||= await apri(); return fai(aperti[i]); },
    { volte, pausa, nome: `collegamento ${i + 1}`, dopo: () => chiudi(i) }).catch((e) => { e.muto = !collegato && e.code !== 530 && e.code !== 550; throw e; });
  const scarica = async (c, f) => {
    const pezzi = [];
    await c.downloadTo(new Writable({ write(pezzo, _, fatto) { pezzi.push(pezzo); fatto(); } }), f);
    return Buffer.concat(pezzi);
  };
  return {
    async leggi(vie) {
      const esito = [];
      let radice;   // l'elenco della cartella del gioco: dice anche quali sottocartelle ci sono (su una che manca ogni server risponde a modo suo)
      const elenco = async (v) => {
        radice ||= await su(0, (c) => c.list(''));
        const voci = v === '' ? radice : radice.some((x) => x.isDirectory && x.name + '/' === v) ? await su(0, (c) => c.list(v)) : [];
        return new Map(voci.filter((x) => x.isFile).map((x) => [x.name, x.size]));
      };
      for (const v of vie) {
        esito.push(eCartella(v) ? await elenco(v) : await su(0, async (c) => {
          try { return await scarica(c, v); } catch (e) { if (e.code === 550) return null; throw e; }   // il file non c'è
        }));
      }
      return esito;
    },
    async carica(lista) {   // più collegamenti insieme; ciò che non sale lo vede il controllo delle misure: qui non ci si ferma
      for (const d of new Set(lista.map(([, a]) => path.posix.dirname(a)))) if (d !== '.') await su(0, (c) => c.sendIgnoringError('MKD ' + d));
      const code = Array.from({ length: Math.min(Math.max(1, INSIEME >> giro++), lista.length) }, () => ({ byte: 0, file: [] }));   // se il server ne rifiuta tanti, poi sono meno
      for (const [da, a, byte] of [...lista].sort((x, y) => y[2] - x[2])) {   // i grandi per primi, ognuno nella coda più vuota
        const c = code.reduce((m, x) => (x.byte < m.byte ? x : m));
        c.byte += byte;
        c.file.push([da, a]);
      }
      await Promise.all(code.map(async (coda, i) => {
        for (const [da, a] of coda.file) {
          try { await su(i, (c) => c.uploadFrom(da, a), i ? 2 : 3); } catch (e) {   // non va: il resto di questa coda al giro dopo
            console.error(`${a}: ${pulito(e.message)}`);
            break;
          }
        }
      }));
      for (let i = 1; i < aperti.length; i++) chiudi(i);
    },
    async scambia(lista) {
      const esito = [];
      for (const [a, testo] of lista) {
        esito.push(await su(0, async (c) => {
          const carica = (f) => c.uploadFrom(Readable.from([Buffer.from(testo)]), f);
          const d = path.posix.dirname(a);
          if (d !== '.') await c.sendIgnoringError('MKD ' + d);
          await carica(a + '.nuovo');   // si scrive accanto e si rinomina sopra
          try { await c.rename(a + '.nuovo', a); } catch {   // un server che non rinomina sopra un file: si scrive direttamente
            console.log(`rinomina non riuscita: scrivo ${a} direttamente`);
            await carica(a);
          }
          const letto = await scarica(c, a);
          if (letto.toString('utf8') !== testo) throw new Error(`${a}: sul server non è quello nuovo`);
          return letto;
        }));
      }
      return esito;
    },
    async togli(lista) {   // un file che non se ne va resta per la volta dopo
      for (const f of lista) await su(0, (c) => c.remove(f, true));
    },
    chiudi: () => { for (let i = 0; i < aperti.length; i++) chiudi(i); },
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
  const nomi = new Set(html.match(/\b(?:(?:programmi|motore|pagina)-[0-9a-f]{10}\.(?:js|css)|barlow(?:-semi)?-condensed-[0-9a-f]{10}\.woff2)\b/g));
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

const manca = (la, html) => [...nomina(html)].filter((f) => { const [s, n] = dove(f); return !la[s]?.has(n); });
const perCartella = (elenchi) => Object.fromEntries(SOTTO.map((s, i) => [s, elenchi[i]]));
async function scambia(sito, lista) {
  const ora = await sito.scambia(lista);
  lista.forEach(([a, testo], i) => { if (ora[i]?.toString('utf8') !== testo) throw new Error(`${a}: sul server non è quello nuovo`); });
}

// ---------------------------------------------------------------- pubblicare

export async function pubblica(sito, locale, { prova = false, impronta = '' } = {}) {
  const inizio = Date.now();
  let pagina = fs.readFileSync(path.join(locale, 'index.html'), 'utf8');
  const qui = [];   // [file, dove va, byte]
  for (const s of SOTTO) {
    if (!fs.existsSync(path.join(locale, s))) continue;
    for (const v of fs.readdirSync(path.join(locale, s), { withFileTypes: true })) {
      if (!v.isFile() || (s === '' && v.name === 'index.html')) continue;
      const da = path.join(locale, s, v.name);
      qui.push([da, s + v.name, fs.statSync(da).size]);
    }
  }
  const firmato = (a) => { const [s, n] = dove(a); return FIRMATI[s].test(n); };
  const altri = qui.filter(([, a]) => !firmato(a));
  const [radice, pezzi, filmati, indice, archivio, ...loro] = await sito.leggi([...SOTTO, 'index.html', 'versioni/', ...altri.map(([, a]) => a)]);
  const la = perCartella([radice, pezzi, filmati]);
  const prima = indice?.toString('utf8') || null;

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
  const sale = qui.filter(([da, a, byte]) => {
    const [s, n] = dove(a);
    return firmato(a) ? la[s].get(n) !== byte : !loro[altri.findIndex((x) => x[1] === a)]?.equals(fs.readFileSync(da));
  });
  const pesa = sale.reduce((n, x) => n + x[2], 0);
  if (prova) {
    console.log(`PROVA: salirebbero ${sale.length} file, ${mb(pesa)} MB; sul server ci sono ${SOTTO.reduce((n, s) => n + la[s].size, 0)} file; programmi da raccogliere: ${registra ? 'sì' : 'no'}`);
    return { sale: sale.length, registra };
  }

  // le versioni da parte, come saranno dopo: la pagina di prima (se non c'è già: la prima volta) e la nuova
  const versioni = [...archivio.keys()].filter((n) => n.endsWith('.html')).sort();
  const nome = `${adesso()}-${nuova.versione}.html`;
  const daParte = vecchia && !versioni.some((n) => versioneDi(n) === vecchia.versione) ? `00000000000000-${vecchia.versione}.html` : '';
  const tieni = [...versioni.filter((n) => versioneDi(n) !== nuova.versione), ...(daParte ? [daParte] : []), nome].sort().slice(-TENUTE);
  const daLeggere = tieni.filter((n) => n !== nome && n !== daParte);

  // 1 e 2: salgono, e si controlla che ci siano tutti
  let restano = sale, ora, tenute, salire = 0;
  for (let giro = 0; giro < 3; giro++) {
    const da = Date.now();
    if (restano.length) await sito.carica(restano);
    salire += Date.now() - da;
    const letti = await sito.leggi([...SOTTO, ...daLeggere.map((n) => 'versioni/' + n)]);
    ora = perCartella(letti);
    tenute = letti.slice(SOTTO.length);
    restano = restano.filter(([, a, byte]) => { const [s, n] = dove(a); return ora[s].get(n) !== byte; });
    if (!restano.length) break;
  }
  if (restano.length) throw new Error(`non sono saliti ${restano.length} file (${restano.slice(0, 5).map((x) => x[1]).join(', ')}): la pagina resta quella di prima`);
  const senza = manca(ora, pagina);
  if (senza.length) throw new Error(`la pagina nomina ${senza.length} file che sul server non ci sono (${senza.slice(0, 5).join(', ')}): resta quella di prima`);

  // 3: le copie da parte, poi lo scambio
  await scambia(sito, [...(daParte ? [['versioni/' + daParte, prima]] : []), ['versioni/' + nome, pagina], ['index.html', pagina]]);
  console.log(`online ${nuova.versione}: saliti ${sale.length} file, ${mb(pesa)} MB; ${((Date.now() - inizio) / 1000).toFixed(0)} s, di cui ${(salire / 1000).toFixed(0)} a caricare`);

  // 4: pulizia. Se anche una sola delle pagine tenute non si legge, non si toglie niente. La pagina è già cambiata: se qui va storto si dice e basta
  try {
    const nominati = new Set([...nomina(pagina), ...(prima ? nomina(prima) : [])]);
    for (const [i, testo] of tenute.entries()) {
      if (!testo) throw new Error(`versioni/${daLeggere[i]} non si legge: non tolgo niente`);
      for (const f of nomina(testo.toString('utf8'))) nominati.add(f);
    }
    const via = [];
    let peso = 0;
    for (const s of SOTTO) {
      for (const [n, byte] of ora[s]) {
        if (FIRMATI[s].test(n) && !nominati.has(s + n)) via.push(s + n);
        else peso += byte;
      }
    }
    const tolti = via.length;
    via.push(...versioni.filter((n) => !tieni.includes(n)).map((n) => 'versioni/' + n));
    if (ora[''].has('index.html.nuovo')) via.push('index.html.nuovo');
    if (via.length) await sito.togli(via);
    console.log(`tolti ${tolti} file di versioni vecchie; sul server ${mb(peso)} MB, ${tieni.length} versioni: ${tieni.map(versioneDi).join(', ')}`);
  } catch (e) {
    console.log(`::warning::pulizia non finita (${pulito(e.message)}): si rifà alla prossima pubblicazione`);
  }
  return { sale: sale.length, registra };
}

// ---------------------------------------------------------------- tornare indietro

export async function indietro(sito, chiesta = '') {
  const [indice, archivio] = await sito.leggi(['index.html', 'versioni/']);
  if (!indice) throw new Error('sul server non c’è index.html');
  const oggi = config(indice.toString('utf8')).versione;
  const versioni = [...archivio.keys()].filter((n) => n.endsWith('.html')).sort();
  const qui = versioni.findIndex((n) => versioneDi(n) === oggi);
  const nome = chiesta ? versioni.find((n) => versioneDi(n) === chiesta)
    : versioni.slice(0, qui < 0 ? versioni.length : qui).reverse().find((n) => versioneDi(n) !== oggi);
  if (!nome) throw new Error(`nessuna versione ${chiesta || 'precedente'} fra quelle tenute: ${versioni.map(versioneDi).join(', ') || 'nessuna'}`);
  const [testo, ...elenchi] = await sito.leggi(['versioni/' + nome, ...SOTTO]);
  const pagina = testo.toString('utf8');
  const senza = manca(perCartella(elenchi), pagina);
  if (senza.length) throw new Error(`${versioneDi(nome)}: mancano ${senza.length} file (${senza.slice(0, 5).join(', ')}): non cambio niente`);
  await scambia(sito, [['index.html', pagina]]);
  console.log(`tornati da ${oggi} a ${versioneDi(nome)}`);
  return versioneDi(nome);
}

// ---------------------------------------------------------------- dal terminale

if (process.argv[1] && path.basename(process.argv[1]) === 'carica.mjs') {
  const arg = process.argv.slice(2), env = process.env;
  let sito;
  try {
    sito = env.SITO_LOCALE ? cartella(path.resolve(env.SITO_LOCALE)) : ftp(env);
    if (arg.includes('--indietro')) await indietro(sito, arg[arg.indexOf('--indietro') + 1] || '');
    else {
      const locale = arg.find((a) => !a.startsWith('--'));
      if (!locale) throw new Error('uso: carica.mjs <cartella> [--prova] | --indietro [versione]');
      const r = await pubblica(sito, path.resolve(locale), { prova: arg.includes('--prova'), impronta: env.IMPRONTA_SHADER || '' });
      if (env.GITHUB_OUTPUT) fs.appendFileSync(env.GITHUB_OUTPUT, `registra=${r.registra ? 'si' : 'no'}\n`);
    }
  } catch (e) {
    console.error('CARICA: FAIL · ' + pulito(e.message));
    process.exit(e.muto ? 3 : 1);
  }
  sito.chiudi();
}

export { cartella, ftp };
