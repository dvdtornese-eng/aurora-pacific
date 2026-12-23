#!/usr/bin/env node
// Il laboratorio da terminale:
//   node laboratorio/lab.mjs apri [porta]                 la pagina, con «Salva» che scrive in godot/dati
//   node laboratorio/lab.mjs controlla <file…|tutti>      ciò che non torna (esce con 1 solo se ci sono errori)
//   node laboratorio/lab.mjs forze <file>                 chi c'è, e quando arriva ogni ondata
//   node laboratorio/lab.mjs foto <file> <out.png> [--zona=x,z,raggio] [--larga=1600] [--alta=1100]
// <file> è relativo a godot/dati (modi/midway.json, campagna/missioni/op1-m1.json) o un percorso qualsiasi.
import { createServer } from 'node:http';
import { readFileSync, writeFileSync, readdirSync, existsSync } from 'node:fs';
import { join, dirname, resolve, extname, basename } from 'node:path';
import { fileURLToPath } from 'node:url';
import { gunzipSync } from 'node:zlib';
import { controlla, leggi, tempi, genereFile } from './modello.mjs';

const RADICE = join(dirname(fileURLToPath(import.meta.url)), '..');
const DATI = join(RADICE, 'godot', 'dati');
const nomi = (d, est = '') => readdirSync(join(RADICE, 'godot', d)).filter(n => n.endsWith(est) && !n.startsWith('.')).map(n => n.slice(0, n.length - est.length));
export const SCRIVIBILI = /^(modi|campagna\/missioni)\/[a-z0-9_-]+\.json$/;

export function elenco() {
  const scenari = nomi('dati/modi', '.json').map(n => `modi/${n}.json`).filter(f => genereFile(JSON.parse(readFileSync(join(DATI, f)))));
  return {
    file: [...scenari, ...nomi('dati/campagna/missioni', '.json').map(n => `campagna/missioni/${n}.json`)],
    navi: nomi('mezzi/navi'), aerei: nomi('dati/aerei', '.json'), edifici: nomi('mezzi/edifici'),
    terra: nomi('mezzi/terra'), armi: [...nomi('mezzi/terra'), ...nomi('dati/armi', '.json'), 'cannone_navale_127', 'mitragliere'], mappe: nomi('dati/mappe', '.json'),
  };
}

/** le risorse del gioco per i controlli di un documento */
export function risorse(doc) {
  const r = elenco(), id = doc.ambiente?.mappa;
  if (id && r.mappe.includes(id)) {
    const meta = JSON.parse(readFileSync(join(DATI, 'mappe', `${id}.json`)));
    let b = readFileSync(join(DATI, 'mappe', meta.file));
    if (b[0] === 0x1f && b[1] === 0x8b) b = gunzipSync(b); // alcune mappe sono compresse (il nome resta .bin)
    const [n, m] = meta.lati, [x0, z0] = meta.rettangolo;
    r.mappa = meta;
    r.quota = (x, z) => {
      const i = Math.floor((x - x0) / meta.passo), j = Math.floor((z - z0) / meta.passo);
      return i < 0 || j < 0 || i >= n || j >= m ? meta.quota_min : meta.quota_min + b.readUInt16LE((j * n + i) * 2) * (meta.quota_max - meta.quota_min) / 65535;
    };
  }
  r.velocita = t => r.aerei.includes(t) ? JSON.parse(readFileSync(join(DATI, 'aerei', `${t}.json`))).volo.vmax_livello_mare_ms : null;
  return r;
}

const trova = f => existsSync(join(DATI, f)) ? join(DATI, f) : resolve(f);

export function servi(porta = 8765, dati = DATI, esterni = {}) {
  const TIPI = { '.html': 'text/html', '.mjs': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.bin': 'application/octet-stream' };
  const s = createServer((q, r) => {
    const u = new URL(q.url, 'http://localhost');
    const rispondi = (n, tipo, corpo) => { r.writeHead(n, { 'content-type': `${tipo}; charset=utf-8`, 'cache-control': 'no-store' }); r.end(corpo); };
    // solo da questo computer: un altro sito aperto nel browser non deve poter scrivere
    const qui = `127.0.0.1:${s.address().port}`;
    if (q.headers.host !== qui) return rispondi(403, 'text/plain', 'host non ammesso');
    if (q.method === 'PUT' && u.pathname === '/salva') {
      const f = u.searchParams.get('file') || '';
      if (q.headers.origin !== `http://${qui}` || !SCRIVIBILI.test(f)) return rispondi(403, 'text/plain', 'non si può scrivere lì');
      const pezzi = [];
      q.on('data', p => pezzi.push(p));
      q.on('end', () => {
        const testo = Buffer.concat(pezzi).toString();
        try { if (!genereFile(JSON.parse(testo))) throw new Error('non è uno scenario né una missione'); }
        catch (e) { return rispondi(400, 'text/plain', e.message); }
        writeFileSync(join(dati, f), testo);
        rispondi(200, 'text/plain', 'ok');
      });
      return;
    }
    if (u.pathname === '/api/elenco') return rispondi(200, 'application/json', JSON.stringify(elenco()));
    if (u.pathname === '/') { r.writeHead(302, { location: '/laboratorio/index.html' + u.search }); return r.end(); }
    const m = /^\/(laboratorio|godot\/dati)\/([A-Za-z0-9_/.-]+)$/.exec(u.pathname);
    const via = m && !m[2].includes('..') && (esterni[m[2]] || join(m[1] === 'laboratorio' ? join(RADICE, 'laboratorio') : dati, m[2]));
    if (!via || !existsSync(via) || !TIPI[extname(via)]) return rispondi(404, 'text/plain', 'non c\'è');
    rispondi(200, TIPI[extname(via)], readFileSync(via));
  });
  return new Promise((ok, no) => s.on('error', no).listen(porta, '127.0.0.1', () => ok(s)));
}

async function foto(file, uscita, opz) {
  // un file fuori da godot/dati si guarda lo stesso (per esempio quello di un altro ramo)
  const fuori = existsSync(join(DATI, file)) ? null : `esterno/${basename(file)}`;
  const s = await servi(0, DATI, fuori ? { [fuori]: resolve(file) } : {});
  if (fuori) file = fuori;
  const moduli = [process.env.PLAYWRIGHT, '/opt/node-tools/node_modules/playwright/index.js', 'playwright'].filter(Boolean);
  let pw;
  for (const m of moduli) { try { pw = await import(m); break; } catch { /* il prossimo */ } }
  if (!pw) throw new Error('manca Playwright');
  const b = await (pw.chromium || pw.default.chromium).launch();
  const p = await b.newPage({ viewport: { width: +(opz.larga || 1600), height: +(opz.alta || 1100) } });
  const errori = [];
  p.on('pageerror', e => errori.push(e.message));
  await p.goto(`http://127.0.0.1:${s.address().port}/laboratorio/index.html?foto=1&file=${encodeURIComponent(file)}${opz.zona ? `&zona=${opz.zona}` : ''}`);
  await p.waitForFunction('window.pronto === true', null, { timeout: 30000 }).catch(() => { throw new Error('la pagina non si è disegnata: ' + errori.join('; ')); });
  await p.screenshot({ path: uscita });
  await b.close(); s.close();
}

async function comando([cosa, ...argomenti]) {
  const opz = Object.fromEntries(argomenti.filter(a => a.startsWith('--')).map(a => a.slice(2).split('=')));
  const resto = argomenti.filter(a => !a.startsWith('--'));
  if (cosa === 'apri') {
    const s = await servi(+(resto[0] || 8765));
    console.log(`Laboratorio: http://127.0.0.1:${s.address().port}/`);
  } else if (cosa === 'controlla') {
    const file = resto[0] === 'tutti' || !resto.length ? elenco().file : resto;
    let errori = 0, avvisi = 0;
    for (const f of file) {
      const d = JSON.parse(readFileSync(trova(f)));
      for (const a of controlla(d, risorse(d))) { console.log(`${f}: ${a.grado}: ${a.testo}`); a.grado === 'errore' ? errori++ : avvisi++; }
    }
    console.log(`${file.length} file, ${errori} errori, ${avvisi} avvisi`);
    process.exitCode = errori ? 1 : 0;
  } else if (cosa === 'forze') {
    const d = JSON.parse(readFileSync(trova(resto[0]))), r = risorse(d), conta = {};
    for (const o of leggi(d, r.mappa).oggetti) if (!['punto', 'area'].includes(o.genere)) {
      const k = `${o.parte || '-'} ${o.genere}`;
      (conta[k] ||= []).push(o.tipo || o.nome);
    }
    for (const [k, v] of Object.entries(conta).sort()) console.log(`${k} (${v.length}): ${Object.entries(v.reduce((a, t) => (a[t] = (a[t] || 0) + 1, a), {})).map(([t, n]) => n > 1 ? `${n}×${t}` : t).join(', ')}`);
    for (const t of tempi(d, r)) console.log(`ondata ${t.parte} ${t.id}: ${t.tipo}, ${t.da?.join('/')} → ${t.bersagli?.join('/')}, ${t.km} km, ${t.minuti} min`);
  } else if (cosa === 'foto') {
    await foto(resto[0], resolve(resto[1] || 'scenario.png'), opz);
    console.log(resto[1] || 'scenario.png');
  } else console.log('uso: node laboratorio/lab.mjs apri | controlla <file|tutti> | forze <file> | foto <file> <out.png>');
}

if (process.argv[1] === fileURLToPath(import.meta.url)) await comando(process.argv.slice(2));
