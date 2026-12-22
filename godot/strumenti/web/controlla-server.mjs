#!/usr/bin/env node
// Dopo il caricamento: ogni file della cartella c'è anche sul server, con la stessa misura, e la pagina è proprio quella nuova.
//   FTP_SERVER=… UTENTE=… CHIAVE=… CARTELLA_SITO=/…/gioco/ node godot/strumenti/web/controlla-server.mjs <cartella locale>
// Usa curl (FTP cifrato); le credenziali passano da un file di configurazione su stdin, non dalla riga di comando.
import fs from 'node:fs';
import path from 'node:path';
import { spawnSync } from 'node:child_process';

const LOCALE = path.resolve(process.argv[2]);
const { FTP_SERVER, UTENTE, CHIAVE, CARTELLA_SITO } = process.env;
if (!FTP_SERVER || !UTENTE || !CHIAVE || !CARTELLA_SITO) { console.error('mancano i dati FTP'); process.exit(2); }
const q = (s) => s.replaceAll('\\', '\\\\').replaceAll('"', '\\"');

function prendi(via) {
  const conf = `user = "${q(UTENTE)}:${q(CHIAVE)}"\nurl = "ftp://${q(FTP_SERVER)}/${q(encodeURI((CARTELLA_SITO + via).replace(/^\/+/, '')))}"\nssl-reqd\ninsecure\nsilent\nshow-error\nmax-time = 60\nretry = 3\n`;
  const r = spawnSync('curl', ['-K', '-'], { input: conf, maxBuffer: 1 << 28 });
  if (r.status !== 0) throw new Error(`${via || 'cartella'}: ${r.stderr.toString().trim()}`);
  return r.stdout;
}
/** nome → misura, dall'elenco del server */
function elenco(via) {
  const m = new Map();
  for (const riga of prendi(via).toString('utf8').split('\n')) {
    const p = riga.trim().match(/^-\S+\s+\d+\s+\S+\s+\S+\s+(\d+)\s+\S+\s+\S+\s+\S+\s+(.+)$/);
    if (p) m.set(p[2], Number(p[1]));
  }
  return m;
}

const guai = [];
let quanti = 0, byte = 0;
for (const sotto of ['', 'pezzi/']) {
  const la = elenco(sotto);
  for (const v of fs.readdirSync(path.join(LOCALE, sotto), { withFileTypes: true })) {
    if (!v.isFile()) continue;
    const qui = fs.statSync(path.join(LOCALE, sotto, v.name)).size;
    quanti++; byte += qui;
    if (la.get(v.name) !== qui) guai.push(`${sotto}${v.name}: qui ${qui}, sul server ${la.get(v.name) ?? 'manca'}`);
  }
}
if (!prendi('index.html').equals(fs.readFileSync(path.join(LOCALE, 'index.html')))) guai.push('index.html sul server non è quello nuovo');
console.log(guai.length ? guai.join('\n') + '\nSERVER: FAIL' : `SERVER: PASS, ${quanti} file, ${(byte / 1e6).toFixed(1)} MB`);
process.exit(guai.length ? 1 : 0);
