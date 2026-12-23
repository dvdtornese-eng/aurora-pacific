// Prove del laboratorio: node laboratorio/prova.mjs [--pagina]   (--pagina prova anche la pagina vera con Playwright)
import { readFileSync, writeFileSync, mkdtempSync, mkdirSync, cpSync, symlinkSync, rmSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { tmpdir } from 'node:os';
import { fileURLToPath } from 'node:url';
import assert from 'node:assert/strict';
import { riscrivi, uguale } from './json.mjs';
import { leggi, controlla, genereFile, distanza } from './modello.mjs';
import { elenco, risorse, servi } from './lab.mjs';

const DATI = join(dirname(fileURLToPath(import.meta.url)), '..', 'godot', 'dati');
let fatte = 0;
const prova = async (nome, f) => { try { await f(); fatte++; } catch (e) { console.error(`✗ ${nome}\n  ${e.message}`); process.exitCode = 1; } };
const tutti = elenco().file;

await prova('salvare senza cambiare non tocca un solo carattere', () => {
  for (const f of tutti) { const t = readFileSync(join(DATI, f), 'utf8'); assert.equal(riscrivi(t, JSON.parse(t)), t, f); }
});

await prova('spostare un oggetto cambia il file e si rilegge dove lo si è messo', () => {
  for (const f of tutti) {
    const t = readFileSync(join(DATI, f), 'utf8'), d = JSON.parse(t);
    for (const genere of ['nave', 'edificio', 'aereo', 'cannone']) {
      const o = leggi(d).oggetti.find(x => x.genere === genere && !x.legato);
      if (!o) continue;
      const [x, z] = o.pos();
      o.sposta(x + 300, z - 200);
      const t2 = riscrivi(t, d), d2 = JSON.parse(t2);
      assert.ok(uguale(d, d2), `${f}: riscritto male`);
      const o2 = leggi(d2).oggetti.find(x2 => x2.genere === genere && x2.nome === o.nome);
      assert.ok(distanza(o2.pos(), [x + 300, z - 200]) < 2, `${f} ${o.nome}: finito a ${o2.pos()}`);
    }
  }
});

await prova('aggiungere e togliere una voce lascia le altre com\'erano scritte', () => {
  const t = '{\n  "a": [\n    {"id": "uno", "n": 1.0},\n    {"id": "due",  "n": 2}\n  ],\n  "b": 1.50\n}\n', d = JSON.parse(t);
  d.a.splice(0, 0, { id: 'zero', n: 0 });
  assert.equal(riscrivi(t, d), '{\n  "a": [\n    {"id": "zero", "n": 0},\n    {"id": "uno", "n": 1.0},\n    {"id": "due",  "n": 2}\n  ],\n  "b": 1.50\n}\n');
  d.a.splice(1, 1); d.b = 2;
  assert.equal(riscrivi(t, d), '{\n  "a": [\n    {"id": "zero", "n": 0},\n    {"id": "due",  "n": 2}\n  ],\n  "b": 2\n}\n');
});

await prova('nelle missioni e negli scenari di oggi non ci sono errori', () => {
  for (const f of tutti) {
    const d = JSON.parse(readFileSync(join(DATI, f), 'utf8'));
    assert.deepEqual(controlla(d, risorse(d)).filter(a => a.grado === 'errore'), [], f);
  }
});

await prova('i controlli vedono gli sbagli', () => {
  const d = {
    ambiente: { mappa: 'midway' }, punti: {},
    flotte: [{ id: 'a', parte: 'usa', inizio: [2000, -300], punto: [2000, -300], rotta: 0, navi: [{ id: 'x', tipo: 'arca', posto: [0, 0] }] },
      { id: 'b', parte: 'giappone', inizio: [5000, -3000], punto: [5000, -3000], rotta: 0, navi: [] }],
    a_terra: [{ id: 'm', punto: 'non_c_e' }],
    ondate: { giappone: { giro: [{ id: 'w', tipo: 'ufo', da: ['x'], bersagli: ['nessuno'] }] } },
  };
  const testi = controlla(d, risorse(d)).map(a => a.testo).join('\n');
  for (const atteso of [/«arca»/, /sulla terraferma/, /«non_c_e»/, /«ufo»/, /che è del nemico/, /«nessuno» non esiste/, /troppo vicine|giro passa/])
    assert.match(testi, atteso);
});

if (process.argv.includes('--pagina')) await prova('la pagina: trascinare, salvare, annullare', async () => {
  const tmp = mkdtempSync(join(tmpdir(), 'lab-'));
  for (const d of ['mappe', 'aerei', 'mezzi']) try { symlinkSync(join(DATI, d), join(tmp, d)); } catch { /* non serve */ }
  mkdirSync(join(tmp, 'campagna'));
  cpSync(join(DATI, 'campagna', 'missioni'), join(tmp, 'campagna', 'missioni'), { recursive: true });
  const s = await servi(0, tmp);
  const base = `http://127.0.0.1:${s.address().port}`;
  const pw = await import(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
  const b = await (pw.chromium || pw.default.chromium).launch();
  try {
    const file = 'campagna/missioni/op1-m1.json', prima = readFileSync(join(tmp, file), 'utf8');
    for (const misura of [{ width: 1400, height: 900 }, { width: 390, height: 844 }]) {
      writeFileSync(join(tmp, file), prima);
      const p = await b.newPage({ viewport: misura, hasTouch: misura.width < 500 }), errori = [];
      p.on('pageerror', e => errori.push(e.message));
      p.on('console', m => m.type() === 'error' && errori.push(m.text()));
      await p.goto(`${base}/laboratorio/index.html?file=${file}`);
      await p.waitForFunction(() => window.lab?.s.sfondo);
      const dove = () => p.evaluate(() => {
        const { s, vista } = window.lab, o = s.oggetti.find(o => o.dati.id === 'hangar_1'), [x, z] = o.pos(), r = document.querySelector('#carta').getBoundingClientRect();
        vista.cx = x; vista.cz = z; vista.k = .3;
        return { x: r.x + r.width / 2, y: r.y + r.height / 2, pos: [x, z] };
      });
      const a = await dove();
      await p.mouse.move(a.x, a.y); await p.mouse.down(); await p.mouse.move(a.x + 60, a.y, { steps: 5 }); await p.mouse.up();
      await p.click('#salva');
      await p.waitForFunction(() => document.querySelector('#messaggio').textContent.startsWith('Salvato'));
      const dopo = readFileSync(join(tmp, file), 'utf8').split('\n'), righe = prima.split('\n');
      const cambiate = righe.filter((r, i) => r !== dopo[i]);
      assert.equal(dopo.length, righe.length);
      assert.equal(cambiate.length, 1, `righe cambiate: ${cambiate.length}`);
      assert.match(cambiate[0], /hangar_1/);
      await p.click('#annulla');
      assert.deepEqual((await dove()).pos, a.pos, 'annulla non riporta indietro');
      assert.deepEqual(errori, []);
      assert.ok(await p.evaluate(() => document.documentElement.scrollWidth <= innerWidth), 'la pagina esce di lato');
      await p.screenshot({ path: join(tmpdir(), `lab-${misura.width}.png`) });
      await p.close();
    }
    const vietato = await fetch(`${base}/salva?file=${file}`, { method: 'PUT', body: prima, headers: { origin: 'http://altro.sito' } });
    assert.equal(vietato.status, 403);
    assert.equal((await fetch(`${base}/godot/dati/../../CLAUDE.md`)).status, 404);
  } finally { await b.close(); s.close(); rmSync(tmp, { recursive: true, force: true }); }
});

console.log(`${fatte} prove passate${process.exitCode ? ', qualcuna no' : ''}`);
