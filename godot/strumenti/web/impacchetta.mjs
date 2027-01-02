#!/usr/bin/env node
// Dall'esportazione «Web» di Godot alla cartella da mettere sul sito.
//   node godot/strumenti/web/impacchetta.mjs --da <cartella con index.js, index.wasm, index.pck [e pacchetti/*.pck]> --in <cartella nuova>
//     [--dispensa <cartella>]   copia brotli anche per ogni pacchetto (in CI); la cartella la tiene tra un giro e l'altro, se no sono minuti
// Motore e pacchetti sono tagliati in tratti, ognuno compresso per conto suo (.bin): un file da 100 MB su un telefono si perde a metà, un
// pezzo si riprende. Il taglio cade dove lo dice il contenuto e il nome del pezzo è la sua impronta: dopo un aggiornamento si riscaricano
// (e si ricaricano sul sito) solo i tratti cambiati, e nessun browser mescola il vecchio col nuovo.
// La pagina esce senza script scritti dentro: le regole di sicurezza di tornil.it li bloccano.
import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';
import crypto from 'node:crypto';
import { promisify } from 'node:util';
import { fileURLToPath } from 'node:url';

const QUI = path.dirname(fileURLToPath(import.meta.url));
// [minimo, bit della parte a sorte, massimo], in byte del file aperto. Fini nel gioco, che cambia a ogni pubblicazione; larghi nei pacchetti,
// se no i file sul sito diventano migliaia; larghissimi nel motore, che cambia di rado e spezzato fine pesa di più. Su una rete che cade si
// perde al più un pezzo, il resto resta sul dispositivo
const FINE = [256 * 1024, 18, 1024 * 1024], LARGO = [1024 * 1024, 20, 3 * 1024 * 1024], MOTORE = [4 * 1024 * 1024, 21, 8 * 1024 * 1024];
const SALE = Uint32Array.from({ length: 256 }, (_, i) => crypto.createHash('sha256').update('taglio' + i).digest().readUInt32LE(0));
/** taglia dove gli ultimi 32 byte hanno una certa impronta: un file cambiato in un punto ritrova uguali tutti gli altri tratti */
function tagli(b, [minimo, bit, massimo]) {
  const tratti = [];
  for (let da = 0; da < b.length;) {
    let a = Math.min(b.length, da + massimo), h = 0;
    for (let i = da + minimo - 32; i < a; i++) {
      h = ((h << 1) + SALE[b[i]]) >>> 0;
      if (i >= da + minimo && h >>> (32 - bit) === 0) { a = i + 1; break; }
    }
    tratti.push(b.subarray(da, a));
    da = a;
  }
  return tratti;
}
const op = {};
for (let i = 2; i < process.argv.length; i += 2) op[process.argv[i].replace(/^--/, '')] = process.argv[i + 1];
if (!op.da || !op.in) { console.error('uso: impacchetta.mjs --da <esportazione> --in <cartella>'); process.exit(2); }
const DA = path.resolve(op.da), IN = path.resolve(op.in);
// Tetti in MB [da scaricare, aperto in memoria], per la partenza e per tipo di pacchetto: Davide gioca dall'iPhone, col telefono in rete e
// poca memoria. Sopra il tetto non si pubblica: si alleggerisce la risorsa, il tetto non si alza per farla passare.
const TETTI = { partenza: [21, 46], volo: [40, 58], campagna: [1.6, 4], interni: [2.4, 3.6], comuni: [0.6, 1], lingua: [0.4, 1.2], mappa: [14.5, 21.5], aerei: [7.5, 11.5], livrea: [1.8, 3.2], navi: [7.6, 9], edifici: [2.8, 3.1], terra: [2.6, 2.8], citta: [1, 1], voci: [1.6, 2], volti: [6, 8.5],
  'edifici-corazzata_in_porto': [7.6, 9] };   // questa è una nave
const gzip = promisify(zlib.gzip), brotli = promisify(zlib.brotliCompress), { BROTLI_PARAM_LGWIN, BROTLI_PARAM_SIZE_HINT } = zlib.constants;
const impronta = (b) => crypto.createHash('sha256').update(b).digest('hex').slice(0, 10);

for (const f of ['index.js', 'index.wasm', 'index.pck']) if (!fs.existsSync(path.join(DA, f))) { console.error('manca ' + path.join(DA, f)); process.exit(1); }
fs.rmSync(IN, { recursive: true, force: true });
fs.mkdirSync(path.join(IN, 'pezzi'), { recursive: true });

// `anche_br`: Safari (dalla 18.4) e Firefox sanno aprire anche brotli, che pesa un decimo in meno di gzip e il motore un terzo in meno:
// per loro c'è una seconda copia, e la pagina sceglie. Per ciò che scaricano tutti si fa sempre; per gli altri pacchetti (missioni,
// battaglie) solo con --dispensa, perché comprimere così è lento: ciò che non cambia si ritrova lì, con l'impronta del contenuto per nome.
// 'se_serve': la copia si tiene solo se vale almeno il 5% (i dati delle mappe sono già compressi: sarebbero file doppi sul server)
const DISPENSA = op.dispensa && path.resolve(op.dispensa), usate = new Set();
const RENDE = 0.95;
async function con_brotli(intero) {
  const tenuta = DISPENSA && path.join(DISPENSA, crypto.createHash('sha256').update(intero).digest('hex') + '.br');
  if (tenuta) usate.add(path.basename(tenuta));
  if (tenuta && fs.existsSync(tenuta)) return fs.readFileSync(tenuta);
  const br = await brotli(intero, { params: { [BROTLI_PARAM_LGWIN]: 24, [BROTLI_PARAM_SIZE_HINT]: intero.length } });
  if (tenuta) { fs.mkdirSync(DISPENSA, { recursive: true }); fs.writeFileSync(tenuta + '.tmp', br); fs.renameSync(tenuta + '.tmp', tenuta); }
  return br;
}
async function spezza(file, etichetta, anche_br = false) {
  const intero = fs.readFileSync(file), tratti = tagli(intero, etichetta === 'gioco' ? FINE : etichetta === 'motore' ? MOTORE : LARGO);
  const nomi = tratti.map(impronta);
  const scrivi = (stretti, coda) => stretti.map((p, i) => {
    const n = `pezzi/${etichetta}-${nomi[i]}${coda}.bin`;
    fs.writeFileSync(path.join(IN, n), p);
    return { nome: n, byte: p.length };
  });
  const [gz, br] = await Promise.all([Promise.all(tratti.map((t) => gzip(t, { level: 9 }))), anche_br && Promise.all(tratti.map(con_brotli))]);
  const somma = (l) => l.reduce((n, p) => n + p.length, 0);
  const tieni = br && (anche_br !== 'se_serve' || somma(br) < somma(gz) * RENDE);
  return { byte: intero.length, pezzi: scrivi(gz, ''), ...(tieni && { br: scrivi(br, '-br') }) };
}

const pacchetti = {};
const altri = path.join(DA, 'pacchetti'), nomi = !fs.existsSync(altri) ? []
  : fs.readdirSync(altri).filter((n) => n.endsWith('.pck')).sort().map((f) => f.slice(0, -4));
const storto = nomi.find((n) => !/^[a-z0-9_-]+$/.test(n));
if (storto) { console.error(`nome di pacchetto non ammesso: ${storto}.pck`); process.exit(1); }
const partono = [spezza(path.join(DA, 'index.wasm'), 'motore', true), spezza(path.join(DA, 'index.pck'), 'gioco', true)];
// i pezzi del volo li scaricano tutti: copia brotli sempre, come per motore e gioco
const delVolo = (n) => n === 'volo' || n.startsWith('volo-');
const volo = nomi.filter(delVolo);
const fatti = {}, fila = nomi.filter((n) => !delVolo(n));
for (const n of volo) partono.push(spezza(path.join(altri, `${n}.pck`), n, true));   // i lunghi subito, gli altri quattro alla volta
await Promise.all([0, 1, 2, 3].map(async () => { for (let n; (n = fila.shift());) fatti[n] = await spezza(path.join(altri, `${n}.pck`), n, DISPENSA ? 'se_serve' : false); }));
const [motore, gioco, ...pezziDelVolo] = await Promise.all(partono);
volo.forEach((n, i) => { fatti[n] = pezziDelVolo[i]; });
// nella dispensa resta solo ciò che questo giro ha usato: senza, crescerebbe a ogni modello cambiato
if (DISPENSA && fs.existsSync(DISPENSA)) for (const f of fs.readdirSync(DISPENSA)) if (!usate.has(f)) fs.rmSync(path.join(DISPENSA, f));
const file = { 'index.wasm': motore, 'index.pck': gioco };
for (const n of nomi) pacchetti[n] = fatti[n];

// ciò che serve al motore, dalla pagina che ha scritto Godot
const pagina = fs.readFileSync(path.join(DA, 'index.html'), 'utf8');
const trovata = pagina.match(/GODOT_CONFIG = (\{.*?\});\s*\n/s);
if (!trovata) { console.error('index.html di Godot è cambiato: non trovo GODOT_CONFIG'); process.exit(1); }
const g = JSON.parse(trovata[1]);
// il video che si vede mentre il gioco si scarica: l'impronta nel nome, come per i pezzi
const presentazione = {}, FILM = op.presentazione ? path.resolve(op.presentazione) : path.join(QUI, 'presentazione');
if (fs.existsSync(FILM)) {
  fs.mkdirSync(path.join(IN, 'presentazione'));
  for (const verso of ['orizzontale', 'verticale']) {
    presentazione[verso] = {};
    // «leggero» è lo stesso video in HEVC, per chi lo apre (iPhone, iPad, Mac): si vede uguale e pesa il 40% in meno
    for (const [che, coda, tipo, tetto] of [['video', '', 'mp4', 6e6], ['leggero', '-hevc', 'mp4', 4e6], ['foto', '', 'webp', 120e3]]) {
      const b = fs.readFileSync(path.join(FILM, `${verso}${coda}.${tipo}`)), n = `presentazione/${verso}-${impronta(b)}.${tipo}`;
      if (b.length > tetto) { console.error(`${verso}.${tipo} pesa ${b.length} byte, il tetto è ${tetto}: si scarica insieme al gioco`); process.exit(1); }
      fs.writeFileSync(path.join(IN, n), b);
      presentazione[verso][che] = n;
    }
  }
}
const config = {
  versione: op.versione || new Date().toISOString().slice(0, 16),
  godot: { ...g, executable: 'index', mainPack: 'index.pck', serviceWorker: '', experimentalVK: true, fileSizes: { 'index.wasm': file['index.wasm'].byte, 'index.pck': file['index.pck'].byte } },
  file, pacchetti, ...(presentazione.orizzontale && { presentazione }),
};
for (const f of fs.readdirSync(DA)) if (/\.worklet\.js$/.test(f)) fs.copyFileSync(path.join(DA, f), path.join(IN, f));
// il motore tiene i file aperti in memoria: gli si cede il blocco scaricato invece di fargliene fare una copia (200 MB in meno all'avvio).
// Senza blocco il file si toglie: serve a lasciaPacchetto()
const js = fs.readFileSync(path.join(DA, 'index.js'), 'utf8'), copia = 'FS.writeFile(path,new Uint8Array(buffer))';
if (!js.includes(copia)) { console.error('index.js di Godot è cambiato: non trovo copy_to_fs'); process.exit(1); }
fs.writeFileSync(path.join(IN, 'motore.js'), js.replace(copia, 'buffer?FS.writeFile(path,new Uint8Array(buffer),{canOwn:true}):FS.unlink(path)'));
for (const f of ['programmi.js', 'pagina.js', 'pagina.css', 'app.webmanifest', 'icona.png']) fs.copyFileSync(path.join(QUI, f), path.join(IN, f));
let html = fs.readFileSync(path.join(QUI, 'pagina.html'), 'utf8');
// il carattere del menu (un peso per famiglia, sottoinsieme latino): accanto alla pagina, con l'impronta nel nome. Copie di quelli del tema
// (interfaccia/tema/font), tenute qui perché chi prova e carica la pagina scarica solo strumenti/; prova-pagina.mjs controlla che siano uguali
let css = fs.readFileSync(path.join(IN, 'pagina.css'), 'utf8');
for (const [nome, file] of [['barlow-condensed', 'barlow-condensed-latin-900-italic.woff2'], ['barlow-semi-condensed', 'barlow-semi-condensed-latin-600-normal.woff2']]) {
  const b = fs.readFileSync(path.join(QUI, 'font', file)), n = `${nome}-${impronta(b)}.woff2`;
  fs.writeFileSync(path.join(IN, n), b);
  for (const t of [css, html]) if (!t.includes(`"${nome}.woff2"`)) throw new Error('pagina.css e pagina.html devono nominare ' + nome + '.woff2');
  css = css.replaceAll(`"${nome}.woff2"`, `"${n}"`);
  html = html.replaceAll(`"${nome}.woff2"`, `"${n}"`);
}
fs.writeFileSync(path.join(IN, 'pagina.css'), css);
const metti = (vecchio, nuovo) => { if (!html.includes(vecchio)) throw new Error('pagina.html: manca ' + vecchio); html = html.replace(vecchio, () => nuovo); };
metti('id="configurazione">{}<', `id="configurazione">${JSON.stringify(config).replaceAll('<', '\\u003c')}<`);
// L'impronta sta nel nome, non dopo un «?»: un file nuovo si carica prima che la pagina nuova lo nomini. Col nome fisso chi apriva durante
// la pubblicazione si teneva per un'ora uno script vecchio o a metà, e il gioco non partiva
for (const f of ['programmi.js', 'motore.js', 'pagina.js', 'pagina.css']) {
  const nome = f.replace('.', `-${impronta(fs.readFileSync(path.join(IN, f)))}.`);
  fs.renameSync(path.join(IN, f), path.join(IN, nome));
  metti(`"${f}"`, `"${nome}"`);
}
fs.writeFileSync(path.join(IN, 'index.html'), html);

const mb = (n) => (n / 1e6).toFixed(1);
const stretto = (f, come = 'pezzi') => f[come].reduce((a, p) => a + p.byte, 0);
const troppi = [], pesa = (chi, tetto, k, aperto) => {
  if (!tetto) troppi.push(`${chi}: tipo di pacchetto senza un tetto (TETTI)`);
  else if (k > tetto[0] * 1e6 || aperto > tetto[1] * 1e6) troppi.push(`${chi}: ${mb(k)} MB da scaricare (tetto ${tetto[0]}), ${mb(aperto)} aperto (tetto ${tetto[1]})`);
};
pesa('partenza', TETTI.partenza, stretto(motore) + stretto(gioco), motore.byte + gioco.byte);
// un mezzo sta in tre pacchetti (modello, sagoma da lontano, immagini piene o ridotte): il tetto è uno per la somma, come quando erano
// insieme
const PARTE = /-(lontano|piene|ridotte)$/, mezzi = {};
for (const [n, f] of Object.entries(pacchetti)) {
  const di = n.replace(PARTE, ''), parte = n.slice(di.length + 1) || 'modello';
  (mezzi[di] ||= {})[parte] = [stretto(f), f.byte];
}
for (const [n, m] of Object.entries(mezzi)) {
  const misure = ['piene', 'ridotte'].filter((s) => m[s]);
  for (const misura of misure.length ? misure : [null]) {
    const parti = [m.modello, m.lontano, misura && m[misura]].filter(Boolean);
    pesa(misura ? `${n}-${misura}` : n, TETTI[n] || TETTI[n.split('-')[0]], parti.reduce((a, x) => a + x[0], 0), parti.reduce((a, x) => a + x[1], 0));
  }
}
console.log(`motore ${mb(stretto(motore))} MB (aperto ${mb(motore.byte)}) · gioco ${mb(stretto(gioco))} MB (aperto ${mb(gioco.byte)})`);
for (const [n, f] of Object.entries(pacchetti)) console.log(`  ${n}: ${mb(stretto(f))} MB (aperto ${mb(f.byte)})`);
const leggeri = Object.values(pacchetti).filter((f) => f.br);
console.log(`brotli: ${leggeri.length} pacchetti su ${nomi.length} con la copia leggera, ${mb(leggeri.reduce((n, f) => n + stretto(f) - stretto(f, 'br'), 0))} MB in meno`);
console.log(`PER PARTIRE ${mb(stretto(motore) + stretto(gioco))} MB, ${mb(stretto(motore, 'br') + stretto(gioco, 'br'))} dove il browser apre brotli (Safari, Firefox) · cartella ${IN}`);
if (troppi.length) { console.error('PESO: FAIL\n  ' + troppi.join('\n  ')); process.exit(1); }
console.log('PESO: PASS');
