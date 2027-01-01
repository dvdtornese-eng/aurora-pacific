#!/usr/bin/env node
// Il caricamento sul sito non deve lasciare chi gioca senza un file, e si deve poter tornare indietro (carica.mjs). Il «server» è una cartella.
//   npm ci --prefix godot/strumenti/web && node godot/strumenti/web/prova-carica.mjs
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { cartella, ftp, pubblica, indietro, nomina, config, insisti } from './carica.mjs';

const base = fs.mkdtempSync(path.join(os.tmpdir(), 'prova-carica-'));
const SERVER = path.join(base, 'server');
const h = (n) => String(n).padStart(10, '0');
const zitto = console.log;

/** una pagina finta: un pezzo suo, uno che non cambia mai, lo script col nome firmato */
function pagina(v, { programmi, senzaPezzo } = {}) {
  const dir = path.join(base, `v${v}`);
  fs.rmSync(dir, { recursive: true, force: true });
  fs.mkdirSync(path.join(dir, 'pezzi'), { recursive: true });
  const pezzi = [`pezzi/gioco-${h(v)}.bin`, `pezzi/motore-${h(0)}.bin`];
  for (const f of pezzi) if (!(senzaPezzo && f.includes(h(v)))) fs.writeFileSync(path.join(dir, f), f);
  fs.writeFileSync(path.join(dir, `pagina-${h(v)}.js`), 'script ' + v);
  fs.writeFileSync(path.join(dir, `barlow-semi-condensed-${h(v)}.woff2`), 'carattere ' + v);
  fs.writeFileSync(path.join(dir, 'app.webmanifest'), 'uguale sempre');
  const c = { versione: 'v' + v, file: { 'index.pck': { pezzi: pezzi.map((nome) => ({ nome })) } } };
  if (programmi) {
    c.programmi = {};
    for (const m of ['webkit', 'chromium']) {
      c.programmi[m] = `pezzi/programmi-${m}-${h(v)}.bin`;
      fs.writeFileSync(path.join(dir, c.programmi[m]), 'p' + v);
    }
  }
  fs.writeFileSync(path.join(dir, 'index.html'), `<link rel="preload" href="barlow-semi-condensed-${h(v)}.woff2"><script src="pagina-${h(v)}.js"></script><script type="application/json" id="configurazione">${JSON.stringify(c)}</script>`);
  return dir;
}
const sito = cartella(SERVER);
const online = () => fs.readFileSync(path.join(SERVER, 'index.html'), 'utf8');
const ci = (f) => fs.existsSync(path.join(SERVER, f));
const tutto = (html) => [...nomina(html)].filter((f) => !ci(f));
const quieto = async (f) => { console.log = () => {}; try { return await f(); } finally { console.log = zitto; } };

// un server com'era prima: la pagina e i suoi file, senza versioni/
fs.cpSync(pagina(1, { programmi: true }), SERVER, { recursive: true });
const prima = online();

await quieto(async () => {
  let r = await pubblica(sito, pagina(2), { impronta: 'a' });
  assert.equal(config(online()).versione, 'v2');
  assert.deepEqual(tutto(prima), [], 'chi ha aperto la versione di prima trova ancora tutto');
  assert.deepEqual(tutto(online()), [], 'la pagina nuova ha tutti i suoi file');
  assert.equal(config(online()).programmi.webkit, `pezzi/programmi-webkit-${h(1)}.bin`, 'i programmi di prima restano');
  assert.equal(r.registra, true, 'shader di un’impronta mai vista: si raccolgono');
  r = await pubblica(sito, pagina(2, { programmi: true }), { impronta: 'a' });
  assert.equal(r.registra, false);
  assert.equal(config(online()).programmiImpronta, 'a');

  // un pezzo che non sale: la pagina non cambia
  const resta = online();
  await assert.rejects(pubblica(sito, pagina(3, { senzaPezzo: true }), { impronta: 'a' }), /non ci sono/);
  assert.equal(online(), resta);

  r = await pubblica(sito, pagina(3), { impronta: 'a' });
  assert.equal(r.registra, false, 'shader uguali: non si raccoglie di nuovo');
  const tre = online();
  await pubblica(sito, pagina(4), { impronta: 'a' });
  assert.deepEqual(tutto(tre), []);
  assert.ok(!ci(`pezzi/gioco-${h(1)}.bin`) && !ci(`pagina-${h(1)}.js`), 'la quarta versione indietro se ne va');
  assert.ok(!ci(`barlow-semi-condensed-${h(1)}.woff2`) && ci(`barlow-semi-condensed-${h(2)}.woff2`), 'i caratteri seguono la stessa sorte della pagina');
  assert.ok(ci(`pezzi/gioco-${h(2)}.bin`) && ci(`pezzi/motore-${h(0)}.bin`));
  assert.equal(fs.readdirSync(path.join(SERVER, 'versioni')).length, 3);

  assert.equal(await indietro(sito), 'v3');
  assert.equal(online(), tre);
  assert.equal(await indietro(sito), 'v2');
  assert.deepEqual(tutto(online()), []);
  await assert.rejects(indietro(sito, 'v9'), /nessuna versione/);
  // dopo essere tornati indietro si pubblica ancora, e la pagina che si stava giocando resta intera
  const due = online();
  await pubblica(sito, pagina(5), { impronta: 'a' });
  assert.deepEqual(tutto(due), []);

  // la pulizia che non riesce non fa fallire una pubblicazione già avvenuta
  await pubblica({ ...sito, togli: async () => { throw new Error('Timeout (control socket)'); } }, pagina(6), { impronta: 'a' });
  assert.equal(config(online()).versione, 'v6');
  assert.deepEqual(tutto(online()), []);

  // il server che per un po' non risponde: si aspetta ogni volta di più; con la password sbagliata non si insiste
  const attese = [], pausa = async (s) => attese.push(s);
  let volte = 0;
  assert.equal(await insisti(async () => { if (++volte < 4) throw new Error('Timeout (control socket)'); return 'fatto'; }, { pausa }), 'fatto');
  assert.deepEqual(attese, [5, 15, 30]);
  volte = 0;
  await assert.rejects(insisti(async () => { volte++; throw Object.assign(new Error('530 Login incorrect'), { code: 530 }); }, { pausa }), /530/);
  assert.equal(volte, 1);
  volte = 0;
  await assert.rejects(insisti(async () => { volte++; throw new Error('Timeout (control socket)'); }, { pausa }), /Timeout/);
  assert.equal(volte, 5);

  // un server che a questa macchina non risponde mai: l'errore dice che niente è stato toccato, e si rifà da un'altra
  for (const [ALTRA_MACCHINA, tentativi] of [['si', 1], ['', 4]]) {
    attese.length = 0;
    const muto = ftp({ FTP_SERVER: '127.0.0.1:9', UTENTE: 'u', CHIAVE: 'x', CARTELLA_SITO: 'g/', ALTRA_MACCHINA }, { pausa });
    await assert.rejects(muto.leggi(['index.html']), (e) => e.muto === true && /il collegamento non si apre/.test(e.message));
    assert.equal(attese.length, tentativi, 'se c’è un’altra macchina si insiste poco');
  }
});

fs.rmSync(base, { recursive: true, force: true });
console.log('CARICA: PASS · i file di prima restano, la pagina cambia solo se è tutto salito, si torna indietro');
