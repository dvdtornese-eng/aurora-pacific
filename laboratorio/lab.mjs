#!/usr/bin/env node
// Il laboratorio da terminale:
//   node laboratorio/lab.mjs apri [porta]                 la pagina, con «Salva» che scrive in godot/dati
//   node laboratorio/lab.mjs controlla <file…|tutti>      ciò che non torna (esce con 1 solo se ci sono errori)
//   node laboratorio/lab.mjs forze <file>                 chi c'è, e quando arriva ogni ondata
//   node laboratorio/lab.mjs foto <file> <out.png> [--zona=x,z,raggio] [--larga=1600] [--alta=1100]
// <file> è relativo a godot/dati (modi/midway.json, campagna/missioni/op1-m1.json) o un percorso qualsiasi.
import { createServer } from 'node:http';
import { readFileSync, writeFileSync, readdirSync, existsSync, mkdirSync } from 'node:fs';
import { join, dirname, resolve, extname, basename } from 'node:path';
import { fileURLToPath } from 'node:url';
import { gunzipSync } from 'node:zlib';
import { controlla, leggi, tempi, genereFile, contenuto } from './modello.mjs';
import { controllaGioco } from './gioco.mjs';
import { insieme } from './disegno.mjs';

const RADICE = join(dirname(fileURLToPath(import.meta.url)), '..');
const DATI = join(RADICE, 'godot', 'dati');
const nomi = (d, est = '') => readdirSync(join(RADICE, 'godot', d)).filter(n => n.endsWith(est) && !n.startsWith('.')).map(n => n.slice(0, n.length - est.length));
/** gli edifici che il gioco sa disegnare: una cartella per modello, più le file di aerei fermi, che il gioco fa dai modelli degli aerei */
const edifici = () => [...nomi('mezzi/edifici'), ...[...readFileSync(join(RADICE, 'godot', 'mezzi', 'parcheggio', 'vista_parcheggio.gd'), 'utf8')
  .match(/^const TIPI\b[^{]*\{([\s\S]*?)^\}/m)[1].matchAll(/&"(\w+)": \[/g)].map(m => m[1])].sort();
/** la pagina scrive solo bozze: le missioni e gli scenari del gioco non si toccano da qui */
export const SCRIVIBILI = /^bozze\/[a-z0-9_-]+\.json$/;
export const BOZZE = join(RADICE, 'laboratorio', 'bozze');
const bozze = dove => existsSync(dove) ? readdirSync(dove).filter(n => SCRIVIBILI.test(`bozze/${n}`)).sort().map(n => `bozze/${n}`) : [];

const leggiJson = f => JSON.parse(readFileSync(join(DATI, f)));

const MAI_USATE = { porter: 'cacciatorpediniere usa', sims: 'cacciatorpediniere usa', mutsuki: 'cacciatorpediniere giappone', pby_ammarato: 'idrovolante usa' };

/** per la barra degli strumenti: classe e parte di ogni nave, parte e ruolo di ogni aereo, come li usano i file di oggi */
export function catalogo(file = elenco().file) {
  file = file.filter(f => !f.startsWith('bozze/'));
  const usi = new Map(), conta = (chiave, v) => { const m = usi.get(chiave) || usi.set(chiave, new Map()).get(chiave); m.set(v, (m.get(v) || 0) + 1); };
  const solito = chiave => [...(usi.get(chiave) || [])].sort((a, b) => b[1] - a[1])[0]?.[0];
  for (const f of file) {
    const d = leggiJson(f);
    for (const n of d.navi instanceof Array ? d.navi : []) conta(`nave ${n.tipo}`, `${n.classe} ${n.parte}`);
    for (const fl of d.flotte || []) for (const n of fl.navi) conta(`nave ${n.tipo}`, `${n.classe} ${fl.parte}`);
    for (const g of d.gruppi || []) conta(`aereo ${g.tipo}`, g.ruolo);
  }
  // apertura alare di un aereo, lunghezza di una nave: servono alla camera dei filmati dello studio
  const misura = (cartella, id, i) => { try { return leggiJson(`../mezzi/${cartella}/${id}/scheda.json`).misure?.[i]; } catch { return undefined; } };
  return {
    // i mercantili servono a tutte e due le parti; chi non compare ancora in nessun file ha qui la sua classe
    navi: nomi('mezzi/navi').filter(id => id !== 'mezzo_da_sbarco').flatMap(id => {
      if (id === 'trasporto' || id === 'petroliera') return ['usa', 'giappone'].map(parte => ({ id, classe: id, parte }));
      const [classe, parte] = (solito(`nave ${id}`) || MAI_USATE[id] || '').split(' ');
      return parte ? [{ id, classe, parte }] : [];
    }).map(n => ({ ...n, misura: misura('navi', n.id, 2) })),
    aerei: nomi('dati/aerei', '.json').map(id => { const a = leggiJson(`aerei/${id}.json`); return { id, nome: a.nome || id, parte: a.nazione === 'Giappone' ? 'giappone' : 'usa', ruolo: solito(`aereo ${id}`) || (id === 'pby' ? 'ricognitore' : 'caccia'), misura: misura('aerei', id, 0) }; }),
    edifici: edifici(),
  };
}

export function elenco(dove = BOZZE) {
  const scenari = nomi('dati/modi', '.json').map(n => `modi/${n}.json`).filter(f => genereFile(leggiJson(f)));
  const missioni = nomi('dati/campagna/missioni', '.json').map(n => `campagna/missioni/${n}.json`);
  const schede = leggiJson('campagna/campagna.json').operazioni.flatMap(o => o.missioni);
  const titoli = Object.fromEntries([
    ...missioni.map(f => { const id = basename(f, '.json'), sc = schede.find(x => x.id === id); return [f, sc ? `${id} · ${sc.titolo_it}` : id]; }),
    ...bozze(dove).map(f => [f, JSON.parse(readFileSync(join(dove, basename(f)))).titolo || basename(f, '.json')]),
  ]);
  // per «Nuova»: su quali mappe si può scrivere (con quale missione di modello) e con quali aerei si vola in campagna
  const modelli = {}, voti = {}, piloti = new Map();
  for (const f of missioni) {
    const d = leggiJson(f), mappa = d.ambiente.mappa, g = d.giocatore, voto = (g.pos ? 2 : 0) + (g.ruolo === 'caccia' ? 1 : 0);
    if (!(voti[mappa] >= voto)) { voti[mappa] = voto; modelli[mappa] = basename(f, '.json'); }
    piloti.set(g.tipo, g.parte);
  }
  return {
    modelli, piloti: Object.fromEntries(piloti), campagne: bozze(dove).map(f => { try { const { campagna, capitolo } = JSON.parse(readFileSync(join(dove, f.slice(6)))); return { campagna, capitolo }; } catch { return {}; } }),
    file: [...bozze(dove), ...scenari, ...missioni], titoli,
    navi: nomi('mezzi/navi'), aerei: nomi('dati/aerei', '.json'), edifici: edifici(),
    terra: nomi('mezzi/terra'), armi: [...nomi('mezzi/terra'), ...nomi('dati/armi', '.json'), 'cannone_navale_127', 'mitragliere'], mappe: nomi('dati/mappe', '.json'),
  };
}

/** le risorse del gioco per i controlli di un documento */
export function risorse(doc) {
  const r = elenco(), una = id => {
    const meta = JSON.parse(readFileSync(join(DATI, 'mappe', `${id}.json`)));
    let b = readFileSync(join(DATI, 'mappe', meta.file));
    if (b[0] === 0x1f && b[1] === 0x8b) b = gunzipSync(b); // alcune mappe sono compresse (il nome resta .bin)
    const [n, m] = meta.lati, [x0, z0] = meta.rettangolo;
    const quota = (x, z) => {
      const i = Math.floor((x - x0) / meta.passo), j = Math.floor((z - z0) / meta.passo);
      return i < 0 || j < 0 || i >= n || j >= m ? meta.quota_min : meta.quota_min + b.readUInt16LE((j * n + i) * 2) * (meta.quota_max - meta.quota_min) / 65535;
    };
    return { meta, quota };
  };
  const { mappa: id, contorno } = doc.ambiente || {};
  if (id && r.mappe.includes(id)) {
    const t = insieme(una(id), contorno && r.mappe.includes(contorno) ? una(contorno) : null);
    r.mappa = t.meta;
    r.quota = t.quota;
  }
  r.velocita = t => r.aerei.includes(t) ? JSON.parse(readFileSync(join(DATI, 'aerei', `${t}.json`))).volo.vmax_livello_mare_ms : null;
  return r;
}

const trova = f => SCRIVIBILI.test(f) ? join(BOZZE, basename(f)) : existsSync(join(DATI, f)) ? join(DATI, f) : resolve(f);

export function servi(porta = 8765, dati = DATI, esterni = {}, dove = BOZZE) {
  const TIPI = { '.html': 'text/html', '.mjs': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.bin': 'application/octet-stream' };
  const s = createServer((q, r) => {
    const u = new URL(q.url, 'http://localhost');
    const rispondi = (n, tipo, corpo) => { r.writeHead(n, { 'content-type': `${tipo}; charset=utf-8`, 'cache-control': 'no-store' }); r.end(corpo); };
    // solo da questo computer: un altro sito aperto nel browser non deve poter scrivere
    const qui = `127.0.0.1:${s.address().port}`;
    if (q.headers.host !== qui) return rispondi(403, 'text/plain', 'host non ammesso');
    // scrivere e far girare il controllo: solo dalla pagina del laboratorio
    const corpo = fatto => {
      const pezzi = [];
      let lungo = 0;
      q.on('data', p => { lungo += p.length; lungo > 4e6 ? q.destroy() : pezzi.push(p); });
      q.on('end', () => { try { fatto(Buffer.concat(pezzi).toString()); } catch (e) { rispondi(400, 'text/plain', e.message); } });
    };
    if (q.method === 'PUT' && u.pathname === '/salva') {
      const f = u.searchParams.get('file') || '';
      if (q.headers.origin !== `http://${qui}` || !SCRIVIBILI.test(f)) return rispondi(403, 'text/plain', 'non si può scrivere lì');
      return corpo(testo => {
        const d = JSON.parse(testo);
        if (d.studio !== 1 || !d.titolo || !/^[a-z0-9_-]+$/.test(d.base || '') || !genereFile(contenuto(d))) throw new Error('non è una bozza dello studio');
        mkdirSync(dove, { recursive: true });
        const via = join(dove, basename(f));
        if (u.searchParams.has('nuovo') && existsSync(via)) return rispondi(409, 'text/plain', 'esiste già');
        writeFileSync(via, testo);
        rispondi(200, 'text/plain', 'ok');
      });
    }
    if (q.method === 'POST' && u.pathname === '/controlla') {
      if (q.headers.origin !== `http://${qui}`) return rispondi(403, 'text/plain', 'non da qui');
      return corpo(testo => { const { doc, base, come } = JSON.parse(testo); rispondi(200, 'application/json', JSON.stringify(controllaGioco(doc, String(base), come))); });
    }
    if (u.pathname === '/api/elenco') { const e = elenco(dove); return rispondi(200, 'application/json', JSON.stringify({ ...e, cat: catalogo(e.file) })); }
    if (u.pathname === '/') { r.writeHead(302, { location: '/laboratorio/index.html' + u.search }); return r.end(); }
    const m = /^\/(laboratorio|godot\/dati)\/([A-Za-z0-9_/.-]+)$/.exec(u.pathname);
    const via = m && !m[2].includes('..') && (esterni[m[2]] || (m[1] === 'laboratorio' && SCRIVIBILI.test(m[2]) ? join(dove, basename(m[2])) : join(m[1] === 'laboratorio' ? join(RADICE, 'laboratorio') : dati, m[2])));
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
      const intero = JSON.parse(readFileSync(trova(f))), d = contenuto(intero);
      const trovati = controlla(d, risorse(d));
      // le bozze, e un file chiesto per nome, passano anche dal controllo del gioco con la prova automatica
      if (genereFile(d) === 'missione' && (intero.studio || resto[0] !== 'tutti' && resto.length)) {
        const g = controllaGioco(d, intero.base || d.id, { bozza: !!intero.studio, nuova: !!intero.nuova, testi: intero.testi, radio: intero.radio, apertura: intero.apertura });
        trovati.push(...g.errori.map(testo => ({ grado: 'errore', testo })), ...g.avvisi.map(t => ({ grado: 'avviso', testo: `prova automatica: ${t}` })));
        if (g.partite.length) console.log(`${f}: ${g.partite.join(' · ')}`);
      }
      for (const a of trovati) { console.log(`${f}: ${a.grado}: ${a.testo}`); a.grado === 'errore' ? errori++ : avvisi++; }
    }
    console.log(`${file.length} file, ${errori} errori, ${avvisi} avvisi`);
    process.exitCode = errori ? 1 : 0;
  } else if (cosa === 'forze') {
    const d = contenuto(JSON.parse(readFileSync(trova(resto[0])))), r = risorse(d), conta = {};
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
