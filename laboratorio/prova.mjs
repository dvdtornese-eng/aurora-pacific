// Prove del laboratorio: node laboratorio/prova.mjs [--pagina]   (--pagina prova anche la pagina vera con Playwright; SOLO=parola solo le prove che l'hanno nel nome)
import { readFileSync, writeFileSync, mkdtempSync, mkdirSync, cpSync, symlinkSync, rmSync, readdirSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { tmpdir } from 'node:os';
import { fileURLToPath } from 'node:url';
import assert from 'node:assert/strict';
import { riscrivi, uguale } from './json.mjs';
import { leggi, controlla, genereFile, distanza, contenuto, sciogliRiferimenti } from './modello.mjs';
import { elenco, risorse, servi, catalogo } from './lab.mjs';
import { STRUMENTI, scelte, aggiungi, nuovoAttacco, compitoNuovo, COMPITI } from './strumenti.mjs';
import { IMPOSTAZIONI } from './regole.mjs';
import { differenze, applica } from './differenze.mjs';
import { altezzaSole, disegnoCielo } from './cielo.mjs';
import { insieme } from './online/scene.mjs';
import { controllaGioco } from './gioco.mjs';
import { RIPRESE, inquadrature, durata, soggetti, apertura, nuovaFrase, togliFrase, mie, seNuovo, quandi, radioUsata, corta } from './scena.mjs';
import { nuovaMissione, nemiciPer, obiettiviPer, OBIETTIVI, CARICHI_DI, SGANCI } from './nuova.mjs';
import { TIPI, possibili, riconosci, serve, metti_serve, scrivi, aggiungiObiettivo, togliObiettivo, tieniTutti, tutti as tuttiDi, appesi, paroleUsate, pistaUsata, spostaTutto, principale } from './obiettivi.mjs';
import { controllaApertura, controllaMissione, leggi as dellaCampagna } from '../godot/strumenti/campagna/missione.mjs';

const DATI = join(dirname(fileURLToPath(import.meta.url)), '..', 'godot', 'dati');
let fatte = 0;
const prova = async (nome, f) => { if (process.env.SOLO && !nome.includes(process.env.SOLO)) return; try { await f(); fatte++; } catch (e) { if (process.env.TRACCIA) console.error(e.stack); console.error(`✗ ${nome}\n  ${e.message}`); process.exitCode = 1; } };
const tutti = elenco().file.filter(f => !f.startsWith('bozze/'));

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
    ondate: { giappone: { giro: [{ id: 'w', tipo: 'ufo', dal_largo: ['fuori_uno', 'fuori_due'], da: ['x'], bersagli: ['nessuno'] }] } },
  };
  const testi = controlla(d, risorse(d)).map(a => a.testo).join('\n');
  for (const atteso of [/«arca»/, /sulla terraferma/, /«non_c_e»/, /«ufo»/, /che è del nemico/, /«nessuno» non esiste/, /«fuori_uno» non esiste/, /«fuori_due» non esiste/, /troppo vicine|giro passa/])
    assert.match(testi, atteso);
});

// la barra: ogni strumento, in ogni parte e con ogni scelta, scrive qualcosa che i controlli accettano
const cat = catalogo(tutti);
const vuoto = () => ({ id: 'prova', ambiente: { mappa: 'midway' }, punti: {}, flotte: [], edifici: [] });
const terra = [1850, -400], mare = { usa: [10000, -11500], giappone: [-10500, -10500] };
const dove = (strumento, parte) => ['aeroporto', 'edificio', 'cannone', 'terra'].includes(strumento) ? terra : mare[parte];
const senzaErrori = (d, che) => assert.deepEqual(controlla(d, risorse(d)).filter(a => a.grado === 'errore'), [], che);

await prova('ogni strumento della barra mette qualcosa di valido in uno scenario nuovo', () => {
  const d = vuoto(), ctx = { cat, mappa: risorse(d).mappa };
  for (const parte of ['usa', 'giappone']) {
    for (const composizione of ['portaerei', 'corazzate', 'incrociatori', 'convoglio'])
      assert.ok(aggiungi(d, 'flotta', { parte, composizione, compito: composizione === 'convoglio' ? 'sbarca' : 'pattuglia' }, mare[parte], ctx).dati.navi.length >= 3, `flotta ${composizione} ${parte} senza navi`);
    for (const s of STRUMENTI.filter(x => x.solo !== 'missione' && !['sposta', 'cancella', 'bombardieri', 'flotta'].includes(x.id))) {
      const liste = scelte(d, s.id, parte, cat);
      assert.ok(liste.every(l => l.valori.length), `${s.id} ${parte}: scelta vuota`);
      // ogni voce di ogni tendina almeno una volta
      for (let i = 0; i < Math.max(1, ...liste.map(l => l.valori.length)); i++) {
        const o = { parte, ...Object.fromEntries(liste.map(l => [l.nome, l.valori[i % l.valori.length][0]])) };
        const r = aggiungi(d, s.id, o, dove(s.id, parte), ctx);
        assert.ok(r.dati, `${s.id} ${parte}: ${r.no}`);
      }
    }
  }
  const nemico = { usa: 'giappone', giappone: 'usa' };
  for (const parte of ['usa', 'giappone']) {
    const navi = p => d.flotte.filter(f => f.parte === p).flatMap(f => f.navi);
    const da = [navi(parte).find(n => n.classe === 'portaerei').id];
    for (const compito of COMPITI.ondata) {
      const bersagli = compito === 'mitraglia' ? [d.edifici.find(e => e.parte === nemico[parte]).id] : [navi(nemico[parte])[0].id];
      const r = nuovoAttacco(d, { parte, compito, tipo: scelte(d, 'bombardieri', parte, cat)[0].valori[0][0], quanti: '3' }, da, bersagli, ctx);
      assert.ok(r.dati, r.no);
    }
  }
  assert.equal(d.ondate.usa.giro.length, 4);
  senzaErrori(d, 'scenario costruito con la barra');
});

// lo scenario di Midway cambiato con la barra: resta valido, non perde i campi che la pagina non conosce (il respiro della
// contraerea) e passa nell'involucro che il sito accetta. AGGIORNA=1 riscrive l'esemplare che il gioco vero gioca
await prova('lo scenario di Midway si cambia dallo studio e non perde niente', () => {
  const t = readFileSync(join(DATI, 'modi/midway.json'), 'utf8'), d = JSON.parse(t), ctx = { cat, mappa: risorse(d).mappa };
  d.cannoni.at(-1).respiro = 3;
  const metti = (strumento, o, p) => { const r = aggiungi(d, strumento, { parte: 'usa', ...o }, p, ctx); assert.ok(r.dati, `${strumento}: ${r.no}`); return r.dati; };
  const pezzo = metti('cannone', { arma: 'mitragliere_127' }, [-2900, 300]), gemello = d.cannoni.find(c => c.arma === 'mitragliere_127');
  assert.deepEqual([pezzo.efficacia, pezzo.respiro], [gemello.efficacia, gemello.respiro], 'il pezzo aggiunto non tira come gli altri');
  metti('edificio', { tipo: 'hangar_caccia' }, [-2400, 250]);
  metti('nave', { tipo: cat.navi.find(n => n.parte === 'usa' && n.classe === 'cacciatorpediniere').id }, [9200, -11000]);
  metti('caccia', { tipo: 'f4f' }, [-2700, 200]);
  const bozza = { studio: 1, titolo: 'La mia Midway', base: 'midway', missione: {}, scenario: d };
  assert.equal(contenuto(bozza), d);
  senzaErrori(d, 'Midway cambiata');
  const scritto = JSON.parse(riscrivi(t, bozza));
  assert.equal(scritto.scenario.cannoni.at(-2).respiro, 3);
  const file = join(DATI, '..', 'prove', 'base', 'bozza_midway.json');
  if (process.env.AGGIORNA) writeFileSync(file, JSON.stringify(bozza) + '\n');
});

// «Salva» per chi gioca tiene solo le differenze: rimesse sopra ridanno la scena, e ciò che altri aggiungono dopo resta.
// AGGIORNA=1 riscrive l'esemplare che il gioco rimette sopra con la sua regola (godot/avvio/regia.gd)
await prova('«Salva» per chi gioca: le differenze ridanno la scena e i miglioramenti altrui restano', () => {
  const prima = JSON.parse(readFileSync(join(DATI, 'modi/midway.json'), 'utf8')), d = structuredClone(prima);
  d.ambiente.ora = 9;
  d.flotte[0].navi[0].posto = [321, 123];
  const via = d.edifici.shift().id;
  assert.ok(aggiungi(d, 'edificio', { parte: 'usa', tipo: 'hangar_caccia' }, [-2400, 250], { cat, mappa: risorse(d).mappa }).dati);
  const cambi = differenze(prima, d);
  assert.equal(differenze(prima, structuredClone(prima)), undefined);
  assert.deepEqual(applica(prima, cambi), d);
  assert.ok(JSON.stringify(cambi).length < 2000, `si salva più delle differenze: ${JSON.stringify(cambi).length}`);
  const dopo = structuredClone(prima);
  dopo.ambiente.foschia = .5;
  dopo.flotte[0].navi.push({ ...dopo.flotte[0].navi[1], id: 'nave_di_altri' });
  const q = applica(dopo, cambi);
  assert.deepEqual([q.ambiente.ora, q.ambiente.foschia, q.flotte[0].navi[0].posto, q.flotte[0].navi.at(-1).id, q.edifici.some(e => e.id === via)],
    [9, .5, [321, 123], 'nave_di_altri', false]);
  if (process.env.AGGIORNA) writeFileSync(join(DATI, '..', 'prove', 'base', 'regia_midway.json'), JSON.stringify({ cambi, via }) + '\n');
});

// «Togli»: chiunque si tolga, attacchi, ronde ed episodi non restano appesi. AGGIORNA=1 riscrive l'esemplare che il gioco vola
await prova('togliendo dalla battaglia niente resta appeso', () => {
  const prima = JSON.parse(readFileSync(join(DATI, 'modi/midway.json'), 'utf8'));
  const gravi = d => controlla(d, risorse(d)).filter(a => a.grado === 'errore').map(a => a.testo);
  const liste = d => [d.flotte, ...d.flotte.map(f => f.navi), d.edifici, d.cannoni, d.ronde, d.a_terra].filter(Boolean);
  const nomi = v => [v, ...(v.navi || [])].map(q => q.id).filter(Boolean);
  liste(prima).forEach((l, i) => l.forEach((x, j) => {
    const d = structuredClone(prima);
    liste(d)[i].splice(j, 1);
    sciogliRiferimenti(d, new Set(nomi(x)));
    assert.deepEqual(gravi(d), [], `togliendo ${x.id || `${i}/${j}`}`);
  }));
  // il caso peggiore: via le portaerei giapponesi, i trasporti, una portaerei americana e un edificio su due
  const d = structuredClone(prima);
  const via = [...d.flotte.filter(f => ['nagumo', 'tanaka', 'turner'].includes(f.id)), ...d.edifici.filter((_, i) => i % 2)];
  d.flotte = d.flotte.filter(f => !via.includes(f));
  d.edifici = d.edifici.filter(e => !via.includes(e));
  for (const f of d.flotte) f.navi = f.navi.filter(n => n.id !== 'enterprise' || !via.push(n));
  const spariti = sciogliRiferimenti(d, new Set(via.flatMap(nomi)));
  assert.ok(via.length > 40 && spariti.length > 3, `tolti ${via.length}, spariti ${spariti}`);
  assert.deepEqual(gravi(d), []);
  if (process.env.AGGIORNA) writeFileSync(join(DATI, '..', 'prove', 'base', 'regia_tolti.json'), JSON.stringify({ cambi: differenze(prima, d) }) + '\n');
});

await prova('le scene salvate si mettono insieme: per scenario vale l’ultima, i file guasti si saltano', () => {
  const dir = mkdtempSync(join(tmpdir(), 'scene-'));
  const metti = (nome, testo) => writeFileSync(join(dir, nome), typeof testo === 'string' ? testo : JSON.stringify(testo));
  metti('midway-20261229160000.json', { base: 'midway', cambi: { ambiente: { ora: 12 } } });
  metti('midway-20261229170000.json', { base: 'midway', cambi: {} });
  metti('midway-20261229180000.json', '{ rotto');
  metti('natale-20261229160000.json', { base: 'midway', cambi: {} });
  metti('op3-m1-20261229160000.json', { base: 'op3-m1', cambi: { missione: { ambiente: { ora: 9 } } } });
  metti('LEGGIMI.md', 'niente');
  const avvisi = console.warn;
  console.warn = () => {};
  try { assert.deepEqual(insieme(dir), { scene: { midway: {}, 'op3-m1': { missione: { ambiente: { ora: 9 } } } } }); assert.deepEqual(insieme(join(dir, 'non_c_è')), { scene: {} }); }
  finally { console.warn = avvisi; }
});

await prova('il sole del disegno è quello del gioco (godot/cielo/sole_vero.gd)', () => {
  const a = JSON.parse(readFileSync(join(DATI, 'modi/midway.json'), 'utf8')).ambiente;
  for (const [ora, alto] of [[0, -39.31], [6.6, 20.57], [12, 83.59], [17.05, 19.76]]) assert.ok(Math.abs(altezzaSole({ ...a, ora }) - alto) < .02, `alle ${ora}: ${altezzaSole({ ...a, ora })}`);
  assert.equal(disegnoCielo({ ...a, ora: 12 }).riga, '12:00 · sole a 84° sopra l’orizzonte');
  assert.match(disegnoCielo({ ...a, ora: 0 }).riga, /notte/);
  assert.ok(disegnoCielo({ ...a, ora: 12, livello: 2.5 }).svg.includes('<line'), 'col temporale piove');
});

await prova('gli strumenti valgono anche per le missioni', () => {
  const t = readFileSync(join(DATI, 'campagna/missioni/op3-m1.json'), 'utf8'), d = JSON.parse(t), ctx = { cat, mappa: risorse(d).mappa };
  for (const s of STRUMENTI.filter(x => !x.solo && !['sposta', 'cancella', 'bombardieri'].includes(x.id))) {
    const o = { parte: 'giappone', ...Object.fromEntries(scelte(d, s.id, 'giappone', cat).map(l => [l.nome, l.valori[0][0]])) };
    assert.ok(aggiungi(d, s.id, o, dove(s.id, 'giappone'), ctx).dati, s.id);
  }
  const bersaglio = d.bersagli.find(e => e.parte === 'usa').id;
  for (const compito of COMPITI.ondata) assert.ok(nuovoAttacco(d, { parte: 'giappone', compito, tipo: 'b5n', quanti: '3', pos: mare.giappone }, [], [bersaglio], ctx).dati);
  for (const tipo of COMPITI.gruppo) assert.equal(compitoNuovo(structuredClone(d), tipo, { bersagli: [bersaglio] }).tipo, tipo);
  senzaErrori(d, 'missione con le aggiunte');
  assert.ok(uguale(JSON.parse(riscrivi(t, d)), d), 'riscritta male');
});

const missioneDi = id => JSON.parse(readFileSync(join(DATI, `campagna/missioni/${id}.json`)));

await prova('ciò che la barra aggiunge a una missione è leggibile dal gioco, in tutte le missioni', () => {
  const camp = dellaCampagna('campagna.json'), male = [];
  for (const f of tutti.filter(f => f.startsWith('campagna/'))) {
    const d = JSON.parse(readFileSync(join(DATI, f))), id = d.id, ctx = { cat, mappa: risorse(d).mappa };
    const scheda = camp.operazioni.flatMap(o => o.missioni).find(x => x.id === id), oper = camp.operazioni.find(o => o.missioni.includes(scheda));
    const g = d.giocatore, p = [(g.pos?.[0] ?? 0) + 1500, (g.pos?.[2] ?? 0) + 1500];
    for (const strumento of ['nave', 'edificio', 'aeroporto', 'cannone', 'caccia', 'punto', 'bombardieri']) for (const parte of ['usa', 'giappone']) {
      const o = { parte, ...Object.fromEntries(scelte(d, strumento, parte, cat).map(l => [l.nome, l.valori[0]?.[0]])) };
      if (strumento !== 'bombardieri') { aggiungi(d, strumento, o, p, ctx); continue; }
      const bersagli = [...(d.navi || []), ...(d.bersagli || [])].filter(n => n.parte !== parte).slice(0, 2).map(n => n.id);
      const da = (d.navi || []).filter(n => n.parte === parte && n.classe === 'portaerei').slice(0, 1).map(n => n.id);
      nuovoAttacco(d, { ...o, quanti: '3', pos: p }, da, bersagli, ctx);
    }
    male.push(...controllaMissione(d, dellaCampagna(`testi/${id}.json`), scheda, oper).slice(0, 2));
  }
  assert.deepEqual(male.slice(0, 5), []);
});

await prova('ogni impostazione si scrive, si rilegge e il gioco la accetta', () => {
  for (const id of ['op3-m1', 'op1-s1', 'op5-m1', 'op7-s2']) {
    const origine = missioneDi(id);
    for (const [chiave, v] of [['ora', 21.5], ['tempo', 2.5], ['foschia', .7], ['vento_nodi', 20], ['vento_da', 90], ['bravura', 'asso'], ['quanti', 2], ['quanti', .5], ['attacchi', 4], ['contraerea', 2], ['ricarica', '60'], ['benzina', 'no']]) {
      const d = structuredClone(origine), i = IMPOSTAZIONI.find(x => x.id === chiave);
      if (i.se && !i.se(d)) continue;
      i.metti(d, v, origine);
      assert.equal(i.leggi(d, origine), v, `${id}: ${chiave} scritto ${v}, riletto ${i.leggi(d, origine)}`);
      assert.deepEqual(controllaGioco(d, id).errori, [], `${id}: ${chiave}=${v}`);
    }
  }
});

await prova('la prova automatica dice chi vince, e un errore si legge in chiaro', () => {
  const d = missioneDi('op3-m1'), r = controllaGioco(d, 'op3-m1');
  assert.deepEqual([r.errori, r.avvisi], [[], []]);
  assert.ok(r.partite.some(t => t.startsWith('Un giocatore medio: vittoria')), r.partite.join(' · '));
  d.gruppi[0].esperienza = 'mago';
  assert.match(controllaGioco(d, 'op3-m1').errori.join(), /esperienza/);
});

await prova('senza ciò che serve lo strumento lo dice e non scrive niente', () => {
  const d = vuoto(), ctx = { cat, mappa: null }, prima = JSON.stringify(d);
  assert.match(aggiungi(d, 'terra', { parte: 'usa', cosa: 'sbarco' }, terra, ctx).no, /convoglio/);
  assert.match(aggiungi(d, 'caccia', { parte: 'usa', tipo: 'f4f' }, terra, ctx).no, /portaerei/);
  assert.match(nuovoAttacco(d, { parte: 'usa', compito: 'silura', tipo: 'tbf' }, [], [], ctx).no, /bersaglio/);
  assert.equal(JSON.stringify(d), prima);
});

await prova('«Nuova»: su ogni mappa e per ogni obiettivo una missione che il gioco accetta, con le sue parole e sopra il terreno', () => {
  const e = elenco(), piloti = Object.entries(e.piloti), visti = new Set(), guai = [];
  const fai = (mappa, aereo, obiettivi = null) => {
    const base = e.modelli[mappa], modello = dellaCampagna(`missioni/${base}.json`), r = risorse(modello), esistono = dellaCampagna(`testi/${base}.json`).testi;
    const parte = cat.aerei.find(a => a.id === aereo).parte;
    for (const [obiettivo] of obiettiviPer(aereo, modello, r.mappa, r.quota)) {
      if (obiettivi && !obiettivi.includes(obiettivo)) continue;
      visti.add(obiettivo);
      const loro = nemiciPer(obiettivo, parte, cat);
      for (const nemico of [loro.find(a => a.ruolo === 'caccia') || loro[0], loro.find(a => a.ruolo !== 'caccia') || loro[0]]) for (const quanti of [1, 4]) {
        const { doc, testi } = nuovaMissione(modello, { obiettivo, aereo, nemico: nemico.id, quanti, gregari: 2, bravura: 'asso', ora: 18.25, tempo: .8, mappa: r.mappa, quota: r.quota }, cat);
        const chi = `${mappa} ${obiettivo} ${aereo} contro ${quanti} ${nemico.id}`;
        assert.deepEqual(Object.keys(testi).filter(k => !esistono[k]), [], `${chi}: parole che il gioco rifiuterebbe`);
        const errori = controllaGioco(doc, base, { nuova: true }).errori;
        if (errori.length) guai.push(`${chi}: ${errori.join(' · ')}`);
        if (r.quota) for (const p of [doc.giocatore.pos, ...doc.gruppi.filter(g => g.pos).map(g => g.pos)]) if (obiettivo !== 'atterra') assert.ok(p[1] >= r.quota(p[0], p[2]) + 150, `${chi}: si parte dentro un monte`);
        if (r.quota) for (const n of doc.navi) assert.ok(r.quota(n.pos[0], n.pos[2]) <= 0, `${chi}: la nave sta sulla terra`);
      }
    }
  };
  for (const mappa of Object.keys(e.modelli)) for (const [aereo] of piloti.filter(([id]) => ['sbd', 'a6m'].includes(id))) fai(mappa, aereo);
  for (const [aereo] of piloti) fai('midway', aereo);
  assert.deepEqual(guai.slice(0, 8), [], `${guai.length} missioni rifiutate`);
  assert.deepEqual([...visti].sort(), OBIETTIVI.map(o => o[0]).sort(), 'un obiettivo non si può mai scegliere');
});

// una missione per obiettivo, su Midway: il gioco vero le gioca (godot/prove/base/prova_nuove.gd). Se nuova.mjs cambia:
// AGGIORNA=1 node laboratorio/prova.mjs
await prova('«Nuova»: gli esemplari che il gioco vero gioca sono quelli che lo studio scrive oggi', () => {
  const e = elenco(), base = e.modelli.midway, modello = dellaCampagna(`missioni/${base}.json`), r = risorse(modello);
  for (const [obiettivo, nemico, quanti] of [['abbatti', 'a6m', 3], ['scorta', 'a6m', 3], ['nave', 'b5n', 4], ['campo', 'd3a', 3], ['affonda', 'a6m', 1], ['terra', 'a6m', 1], ['atterra', 'a6m', 0], ['ponte', 'a6m', 0]]) {
    const { doc, testi } = nuovaMissione(modello, { obiettivo, aereo: 'sbd', nemico, quanti, gregari: 1, bravura: 'normale', ora: 10, tempo: .3, mappa: r.mappa, quota: r.quota }, cat);
    const bozza = { studio: 1, titolo: testi[`${base}.titolo`], base, nuova: true, missione: doc, testi };
    const file = join(DATI, '..', 'prove', 'base', `nuova_${obiettivo}.json`);
    if (process.env.AGGIORNA) writeFileSync(file, JSON.stringify(bozza) + '\n');
    assert.deepEqual(JSON.parse(readFileSync(file, 'utf8')), bozza, `nuova_${obiettivo}.json non è più quello che lo studio scrive`);
  }
});

// gli obiettivi scelti nella Regia: ogni cosa che si può chiedere, a chiunque la si possa chiedere, il gioco la accetta e la pagina la rilegge
await prova('obiettivi: ogni scelta possibile, come principale e in più, il gioco la accetta e si rilegge uguale', () => {
  const e = elenco(), visti = new Set(), guai = [];
  const casi = [[e.modelli.midway, 'nave', true], [e.modelli.midway, 'terra', true], [e.modelli.iwo, 'campo', true]];
  for (const id of ['op3-m1', 'op4-m4', 'op6-s2']) casi.push([id, null, false]);
  for (const [base, obiettivo, nuova] of casi) {
    const modello = dellaCampagna(`missioni/${base}.json`), r = risorse(modello), testiDi = dellaCampagna(`testi/${base}.json`).testi;
    const m = !nuova ? structuredClone(modello) : nuovaMissione(modello, { obiettivo, aereo: 'f4f', nemico: 'b5n', quanti: 2, gregari: 2, ora: 10, tempo: .3, mappa: r.mappa, quota: r.quota }, cat).doc;
    for (const [tipo] of possibili(m, r.mappa)) for (const [chi] of TIPI[tipo].chi(m, r.mappa)) for (const in_piu of [true, false]) {
      const solo = { abbatti: tuttiDi(m).nemici, distruggi: tuttiDi(m).aTerra }[tipo]?.length === 1 ? '*' : chi;      // se ce n'è uno, «tutti» è lui
      const d = structuredClone(m), testi = {}, o = in_piu ? aggiungiObiettivo(d, base, testi, r).o : principale(d), scelta = { tipo, chi, n: TIPI[tipo].numero?.parte ?? 0 };
      testi[o.testo] = scrivi(d, o, scelta, r);
      // «nuova» anche per le copie: qui conta che il gioco la legga, i piloti finti sono lenti
      const errori = controllaGioco(d, base, { nuova: true, testi }).errori, dove = `${base} ${tipo} ${chi} ${in_piu ? 'in più' : 'principale'}`;
      // posarsi non sta in una copia d'aria: lo dice il controllo del gioco, e chi crea lo legge
      if (errori.length && !(tipo === 'posati' && !nuova)) guai.push(`${dove}: ${errori.join(' · ')}`);
      assert.deepEqual(riconosci(d, o, r), { ...scelta, chi: solo }, `${dove}: riletto diverso`);
      assert.ok(testi[o.testo] && (in_piu || testiDi[o.testo]), `${dove}: senza parole`);
      assert.equal(serve(d, o.id), true, `${dove}: non serve per vincere`);
      visti.add(tipo);
    }
  }
  assert.deepEqual(guai.slice(0, 6), [], `${guai.length} obiettivi rifiutati`);
  assert.deepEqual([...visti].sort(), Object.keys(TIPI).sort(), 'un obiettivo non si può mai scegliere');
});

await prova('obiettivi: servire o no, «tutti» resta tutti, togliere non lascia niente appeso', () => {
  const m = missioneDi('op3-m1'), prima = JSON.stringify(m.esito), testi = {}, r = risorse(m);
  const { o } = aggiungiObiettivo(m, 'op3-m1', testi, r);
  testi[o.testo] = scrivi(m, o, { tipo: 'abbatti', chi: '*' }, r);
  assert.ok(serve(m, o.id) && JSON.stringify(m.esito.sconfitta).includes(o.id));
  metti_serve(m, o.id, false);
  assert.equal(JSON.stringify(m.esito), prima, 'chi non serve più lascia segni in come finisce la missione');
  metti_serve(m, o.id, true);
  // un nemico in più: chi chiedeva «tutti» chiede anche lui; chi ne chiedeva uno solo resta con quello
  const uno = aggiungiObiettivo(m, 'op3-m1', testi, r).o, solo = tuttiDi(m).nemici[0], ieri = tuttiDi(m);
  scrivi(m, uno, { tipo: 'abbatti', chi: solo }, r);
  m.gruppi.push({ ...structuredClone(m.gruppi.find(g => g.id === solo)), id: 'arrivato' });
  tieniTutti(m, ieri, r);
  assert.ok(o.riesce.gruppo.includes('arrivato') && o.segna.includes('arrivato'), '«tutti» non comprende chi è arrivato');
  assert.equal(uno.riesce.gruppo, solo);
  assert.deepEqual(appesi(m), []);
  m.gruppi = m.gruppi.filter(g => g.id !== solo);
  assert.match(appesi(m).join(), /non c’è più/);
  // una frase alla radio lo aspetta: non si toglie finché lei c'è
  m.inneschi.push({ id: 'dopo', se: { tipo: 'obiettivo', id: o.id, stato: 'riuscito' }, allora: [] });
  assert.equal(togliObiettivo(m, o), false);
  m.inneschi.pop();
  assert.ok(togliObiettivo(m, o) && togliObiettivo(m, uno));
  assert.equal(JSON.stringify(m.esito), prima);
  assert.equal(togliObiettivo(m, principale(m)), false, 'si può restare senza obiettivi');
  assert.deepEqual(paroleUsate(m, testi), {}, 'restano le parole di un obiettivo tolto');
});

// una partita intera fatta nella Regia: portata altrove, con una nave e un secondo obiettivo in più. Il gioco vero la gioca
// (godot/prove/base/prova_nuove.gd). AGGIORNA=1 riscrive l'esemplare
await prova('una partita si porta in un altro posto tutta intera, coi suoi obiettivi, ed è quella che Godot gioca', () => {
  const e = elenco(), base = e.modelli.midway, modello = dellaCampagna(`missioni/${base}.json`), r = risorse(modello);
  const { doc, testi } = nuovaMissione(modello, { obiettivo: 'abbatti', aereo: 'f4f', nemico: 'a6m', quanti: 3, gregari: 1, bravura: 'normale', ora: 12, tempo: .3, mappa: r.mappa, quota: r.quota }, cat);
  const verso = [14000, 6000], posti = d => leggi(d, r.mappa).oggetti.map(o => o.pos()), io = d => [d.giocatore.pos[0], d.giocatore.pos[2]];
  const messa = aggiungi(doc, 'nave', { parte: 'giappone', tipo: 'trasporto' }, [io(doc)[0], io(doc)[1]], { cat, mappa: r.mappa });
  assert.ok(messa.dati, messa.no);
  const prima = posti(doc), da = io(doc);
  spostaTutto(doc, da, verso, r.quota);
  posti(doc).forEach((p, i) => assert.ok(Math.abs(p[0] - prima[i][0] - verso[0] + da[0]) <= 2 && Math.abs(p[1] - prima[i][1] - verso[1] + da[1]) <= 2, `l'oggetto ${i} non ha seguito`));
  for (const g of [doc.giocatore, ...doc.gruppi]) if (g.pos) assert.ok(g.pos[1] >= r.quota(g.pos[0], g.pos[2]) + 299, 'qualcuno vola dentro un monte');
  const { o } = aggiungiObiettivo(doc, base, testi, r);
  testi[o.testo] = scrivi(doc, o, { tipo: 'affonda', chi: messa.dati.id }, r);
  assert.deepEqual(controllaGioco(doc, base, { nuova: true, testi }).errori, []);
  senzaErrori(doc, 'partita spostata');
  // sopra i monti di un'altra mappa ci si alza; chi usa una pista resta dove sta la pista
  const monte = missioneDi('op5-m2'), q = risorse(monte).quota;
  let cima = [0, 0];
  for (let x = -20000; x <= 20000; x += 1000) for (let z = -20000; z <= 20000; z += 1000) if (q(x, z) > q(...cima)) cima = [x, z];
  spostaTutto(monte, io(monte), cima, q);
  assert.ok(q(...cima) > 500 && monte.giocatore.pos[1] >= q(...cima) + 299, 'spostata sopra un monte, si comincia dentro la roccia');
  const pista = nuovaMissione(modello, { obiettivo: 'atterra', aereo: 'f4f', nemico: 'a6m', quanti: 0, ora: 10, tempo: .3, mappa: r.mappa, quota: r.quota }, cat).doc;
  assert.ok(pistaUsata(pista, r.mappa) && !pistaUsata(doc, r.mappa));
  const bozza = { studio: 1, titolo: testi[`${base}.titolo`], base, nuova: true, missione: doc, testi: paroleUsate(doc, testi) };
  const file = join(DATI, '..', 'prove', 'base', 'partita_regia.json');
  if (process.env.AGGIORNA) writeFileSync(file, JSON.stringify(bozza) + '\n');
  assert.deepEqual(JSON.parse(readFileSync(file, 'utf8')), bozza, 'partita_regia.json non è più quella che la Regia scrive');
});

await prova('filmato: ogni ripresa di ogni soggetto, in ogni missione, sta nel quadro e fuori da ciò che inquadra', () => {
  const cat = catalogo(), guai = [];
  for (const f of tutti.filter(x => x.startsWith('campagna/'))) {
    const m = dellaCampagna(f.slice('campagna/'.length)), tipi = Object.keys(RIPRESE);
    const scelte = soggetti(m).flatMap(x => tipi.map(tipo => ({ tipo, chi: x.chi, s: 2.5 })));
    for (let i = 0; i < scelte.length; i += 4) {
      const riprese = scelte.slice(i, i + 4);
      guai.push(...controllaApertura({ ...m, apertura_s: durata(riprese) }, { id: m.id, inquadrature: inquadrature(m, riprese, cat) }));
    }
  }
  assert.deepEqual(guai.slice(0, 6), [], `${guai.length} inquadrature che non vanno`);
});

// una missione nuova con la radio e il filmato scritti nello studio: il gioco vero la gioca (godot/prove/base/prova_bozza.gd)
await prova('radio e filmato: la bozza passa i controlli del gioco ed è quella che Godot gioca', () => {
  const e = elenco(), base = e.modelli.midway, modello = dellaCampagna(`missioni/${base}.json`), r = risorse(modello), cat = catalogo();
  const { doc, testi } = nuovaMissione(modello, { obiettivo: 'affonda', aereo: 'sbd', nemico: 'a6m', quanti: 2, gregari: 1, bravura: 'normale', ora: 10, tempo: .3, mappa: r.mappa, quota: r.quota }, cat);
  const radio = {}, voci = Object.keys(dellaCampagna(`testi/${base}.json`).voci);
  const frasi = ['Eccoli, sotto di noi.', 'Uno è andato.', 'Ci siamo quasi, stai basso.', 'Colpito! Torniamo a casa.'];
  for (const [i, tipo] of ['tempo', 'abbattuti', 'distanza', 'obiettivo'].entries()) {
    assert.ok(quandi(doc).includes(tipo), tipo);
    const chiave = nuovaFrase(doc, base, radio, voci[i % voci.length]);
    doc.inneschi.at(-1).se = seNuovo(doc, tipo);
    radio[chiave].testo = frasi[i];
  }
  const riprese = [{ tipo: 'giro', chi: 'giocatore', s: 3 }, { tipo: 'alto', chi: 'nave_1', s: 3 }, { tipo: 'davanti', chi: 'nemico_1', s: 2.5 }];
  const bozza = { studio: 1, titolo: testi[`${base}.titolo`], base, nuova: true, missione: doc, testi, ...radioUsata(doc, radio), ...apertura(doc, { riprese }, cat) };
  assert.deepEqual(controllaGioco(doc, base, { nuova: true, radio: bozza.radio, apertura: bozza.apertura }).errori, []);
  assert.match(controllaGioco(doc, base, { nuova: true }).errori.join(), /manca «.*radio\.studio_1»/);
  const lunga = { ...radio, [Object.keys(radio)[0]]: { voce: voci[0], testo: 'uno '.repeat(30) } };
  assert.match(controllaGioco(doc, base, { nuova: true, radio: lunga }).errori.join(), /troppo lunga/);
  assert.equal(corta('a  b\nc '), 'a b c');
  assert.equal(corta('uno '.repeat(30)).split(' ').length, 16);
  const file = join(DATI, '..', 'prove', 'base', 'scena_nuova.json');
  if (process.env.AGGIORNA) writeFileSync(file, JSON.stringify(bozza) + '\n');
  assert.deepEqual(JSON.parse(readFileSync(file, 'utf8')), bozza, 'scena_nuova.json non è più quello che lo studio scrive');
  const copia = structuredClone(doc);
  togliFrase(copia, Object.keys(radio)[0]);
  assert.equal(mie(copia).length, 3);
  assert.equal(Object.keys(radioUsata(copia, radio).radio).length, 3, 'resta la riga di una frase tolta');
});

await prova('aeroporto su un’isola stretta: niente finisce in acqua', () => {
  const e = elenco(), modello = dellaCampagna(`missioni/${e.modelli.midway}.json`), r = risorse(modello), cat = catalogo();
  for (const pista of r.mappa.piste) for (const [dx, dz] of [[0, 0], [150, 150], [-120, 100]]) {
    const d = structuredClone(modello), p = [pista.centro[0] + dx, pista.centro[1] + dz];
    if (r.quota(...p) <= 0.5) continue;
    d.area = { ...d.area, centro: [...pista.centro], raggio_m: 8000 };
    const prima = (d.bersagli ||= []).length;
    assert.ok(aggiungi(d, 'aeroporto', { parte: 'usa' }, p, { cat, mappa: r.mappa, quota: r.quota }).dati);
    for (const x of d.bersagli.slice(prima)) assert.ok(r.quota(x.pos[0], x.pos.at(-1)) > 0.3, `${pista.nome} ${dx},${dz}: ${x.tipo} è in acqua`);
  }
});

await prova('mettere poco oltre l’area di volo la allarga; troppo lontano no, e nulla cambia', () => {
  const e = elenco(), modello = dellaCampagna(`missioni/${e.modelli.midway}.json`), r = risorse(modello), cat = catalogo(), ctx = { cat, mappa: r.mappa };
  const d = structuredClone(modello);
  d.area = { ...d.area, centro: [0, 0], raggio_m: 8000 };
  const messa = aggiungi(d, 'nave', { parte: 'giappone', tipo: 'akagi' }, [12000, 0], ctx);
  assert.ok(messa.dati && messa.detto, messa.no);
  assert.equal(d.area.raggio_m, 13000);
  assert.match(aggiungi(d, 'nave', { parte: 'giappone', tipo: 'akagi' }, [28000, 0], ctx).no, /26 km/);
  assert.equal(d.area.raggio_m, 13000);
  assert.match(aggiungi(d, 'bombardieri', { parte: 'usa' }, [20000, 0], ctx).no ?? '', /./);
  assert.equal(d.area.raggio_m, 13000, 'uno strumento che non mette niente ha allargato l’area');
});

await prova('«Nuova»: i carichi sono quelli del motore, con i loro sganci', () => {
  const ordigno = readFileSync(join(DATI, '..', 'nucleo', 'missione', 'ordigno.gd'), 'utf8').split('const CARICHI')[1].split('\n}')[0];
  const veri = Object.fromEntries([...ordigno.matchAll(/&"([a-z0-9_]+)": \[([^\]]*)\]/g)].map(x => [x[1], x[2].split(',').filter(v => v.trim()).length]));
  for (const c of new Set(Object.values(CARICHI_DI).flat())) assert.equal(SGANCI[c], veri[c], `${c}: il motore ne sgancia ${veri[c]}`);
});

if (process.argv.includes('--pagina')) await prova('la pagina: trascinare, copiare, cambiare, provare, mettere oggetti', async () => {
  const tmp = mkdtempSync(join(tmpdir(), 'lab-'));
  for (const d of ['mappe', 'aerei', 'mezzi']) try { symlinkSync(join(DATI, d), join(tmp, d)); } catch { /* non serve */ }
  mkdirSync(join(tmp, 'campagna'));
  cpSync(join(DATI, 'campagna', 'missioni'), join(tmp, 'campagna', 'missioni'), { recursive: true });
  cpSync(join(DATI, 'campagna', 'testi'), join(tmp, 'campagna', 'testi'), { recursive: true });
  cpSync(join(DATI, 'campagna', 'filmati'), join(tmp, 'campagna', 'filmati'), { recursive: true });
  mkdirSync(join(tmp, 'modi'));
  writeFileSync(join(tmp, 'modi', '_prova.json'), '{"id": "_prova", "ambiente": {"mappa": "midway"}, "punti": {}, "flotte": [], "edifici": []}\n');
  const tmpBozze = join(tmp, 'bozze');
  const s = await servi(0, tmp, {}, tmpBozze);
  const base = `http://127.0.0.1:${s.address().port}`;
  const pw = await import(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
  const b = await (pw.chromium || pw.default.chromium).launch();
  try {
    const file = 'campagna/missioni/op1-m1.json', prima = readFileSync(join(tmp, file), 'utf8');
    for (const misura of [{ width: 1400, height: 900 }, { width: 390, height: 844 }]) {
      rmSync(tmpBozze, { recursive: true, force: true });
      const p = await b.newPage({ viewport: misura, hasTouch: misura.width < 500 }), errori = [];
      p.on('pageerror', e => errori.push(e.message));
      p.on('console', m => m.type() === 'error' && errori.push(m.text()));
      await p.addInitScript(() => localStorage.setItem('aurora_regia_guida', '1'));      // la guida la prova la pagina online
      // l'elenco vero più il file di prova, che sta solo nella cartella temporanea
      await p.route('**/api/elenco', async r => { const j = await (await r.fetch()).json(); j.file.push('modi/_prova.json'); await r.fulfill({ json: j }); });
      await p.goto(`${base}/laboratorio/index.html?file=${file}`);
      await p.waitForFunction(() => window.pronto);
      const dove = () => p.evaluate(() => {
        const { s, vista } = window.lab, o = s.oggetti.find(o => o.dati.id === 'hangar_1'), [x, z] = o.pos(), r = document.querySelector('#carta').getBoundingClientRect();
        vista.cx = x; vista.cz = z; vista.k = .3;
        return { x: r.x + r.width / 2, y: r.y + r.height / 2, pos: [x, z] };
      });
      const a = await dove();
      await p.mouse.move(a.x, a.y); await p.mouse.down(); await p.mouse.move(a.x + 60, a.y, { steps: 5 }); await p.mouse.up();
      await p.click('#annulla');
      assert.deepEqual((await dove()).pos, a.pos, 'annulla non riporta indietro');
      const c = await dove();
      await p.mouse.move(c.x, c.y); await p.mouse.down(); await p.mouse.move(c.x + 60, c.y, { steps: 5 }); await p.mouse.up();
      // l'originale non si scrive: «Salva come copia» fa una bozza accanto
      assert.equal(await p.textContent('#salva'), 'Salva come copia');
      await p.click('#salva');
      await p.waitForFunction(() => window.lab.s.file.startsWith('bozze/') && window.pronto);
      assert.equal(readFileSync(join(tmp, file), 'utf8'), prima, 'la missione originale è cambiata');
      const leggiBozza = () => JSON.parse(readFileSync(join(tmpBozze, 'op1-m1-1.json')));
      const bozza = leggiBozza(), origine = JSON.parse(prima);
      assert.equal(bozza.base, 'op1-m1');
      const spostati = origine.bersagli.filter((x, i) => JSON.stringify(x) !== JSON.stringify(bozza.missione.bersagli[i])).map(x => x.id);
      assert.deepEqual(spostati, ['hangar_1']);
      assert.deepEqual({ ...bozza.missione, bersagli: 0 }, { ...origine, bersagli: 0 }, 'nella copia è cambiato altro');
      // le impostazioni della missione, il controllo del gioco e il salvataggio della copia
      await p.selectOption('[data-i=tempo]', '2.5');
      await p.fill('[data-i=ora]', '18.5'); await p.press('[data-i=ora]', 'Tab');
      await p.fill('#titolo', 'Prova al tramonto'); await p.press('#titolo', 'Tab');
      // le parole: si scrivono nei campi, riga vuota e spazi non contano
      const obiettivo = origine.obiettivi[0].testo;
      await p.fill('[data-t="op1-m1.briefing"]', 'Prima frase.\n\n  Seconda frase. '); await p.press('[data-t="op1-m1.briefing"]', 'Tab');
      await p.fill(`[data-t="${obiettivo}"]`, 'Difendi il porto.'); await p.press(`[data-t="${obiettivo}"]`, 'Tab');
      assert.equal(await p.textContent('#salva'), 'Salva');
      await p.click('#salva');
      await p.waitForFunction(() => window.lab.s.gioco?.partite?.length, null, { timeout: 60000 });
      const salvata = leggiBozza();
      assert.deepEqual([salvata.titolo, salvata.missione.ambiente.livello, salvata.missione.ambiente.ora], ['Prova al tramonto', 2.5, 18.5]);
      assert.deepEqual(await p.evaluate(() => window.lab.s.gioco.errori), []);
      assert.deepEqual(salvata.testi, { 'op1-m1.titolo': 'Prova al tramonto', 'op1-m1.briefing': ['Prima frase.', 'Seconda frase.'], [obiettivo]: 'Difendi il porto.' });
      assert.equal(await p.inputValue('[data-t="op1-m1.briefing"]'), 'Prima frase.\nSeconda frase.', 'riaprendo, le parole scritte non ci sono');
      assert.ok(await p.isVisible('#avvisi .partita'), 'l\'esito della prova non si vede');
      await p.screenshot({ path: join(tmpdir(), `lab-bozza-${misura.width}.png`) });
      // una missione da zero: la finestra, poi campagna e parole tue
      await p.click('#nuova');
      await p.selectOption('#crea [name=mappa]', 'midway');
      await p.selectOption('#crea [name=aereo]', 'a6m');
      await p.waitForFunction(() => !document.querySelector('#crea .crea').disabled);
      await p.selectOption('#crea [name=obiettivo]', 'affonda');
      assert.ok(await p.isVisible('#crea [name=nave]'), 'affondando non si sceglie la nave');
      await p.selectOption('#crea [name=obiettivo]', 'atterra');
      assert.equal(await p.inputValue('#crea [name=quanti]'), '0', 'per atterrare partono dei nemici');
      await p.selectOption('#crea [name=obiettivo]', 'abbatti');
      assert.ok(!await p.isVisible('#crea [name=nave]'));
      assert.equal(await p.inputValue('#crea [name=nemico]'), 'f6f', 'cambiando parte i nemici non cambiano');
      await p.selectOption('#crea [name=quanti]', '6');
      await p.fill('#crea [name=titolo]', 'La mia caccia');
      await p.screenshot({ path: join(tmpdir(), `lab-nuova-${misura.width}.png`) });
      await p.click('#crea .crea');
      await p.waitForFunction(() => window.lab.s.bozza?.nuova && window.pronto);
      const nome = await p.evaluate(() => window.lab.s.file.slice(6)), mia = () => JSON.parse(readFileSync(join(tmpBozze, nome)));
      assert.deepEqual([mia().titolo, mia().missione.ambiente.mappa, mia().missione.giocatore.tipo, mia().missione.gruppi.at(-1).quanti], ['La mia caccia', 'midway', 'a6m', 6]);
      await p.fill('[data-c=campagna]', 'Guerra mia'); await p.press('[data-c=campagna]', 'Tab');
      await p.fill('[data-c=capitolo]', 'Primo'); await p.press('[data-c=capitolo]', 'Tab');
      await p.fill('[data-c=numero]', '2'); await p.press('[data-c=numero]', 'Tab');
      const stella = `${mia().base}.stella.1`;
      await p.fill(`[data-t="${stella}"]`, ''); await p.press(`[data-t="${stella}"]`, 'Tab');
      assert.equal(await p.inputValue(`[data-t="${stella}"]`), 'Vinci la missione', 'svuotando un campo compare il testo di un’altra missione');
      await p.click('#salva');
      await p.waitForFunction(() => window.lab.s.gioco?.partite?.length, null, { timeout: 60000 });
      assert.deepEqual([mia().campagna, mia().capitolo, mia().numero, mia().nuova], ['Guerra mia', 'Primo', 2, true]);
      assert.equal(mia().testi[stella], 'Vinci la missione');
      assert.deepEqual(await p.evaluate(() => window.lab.s.gioco.errori), []);
      // gli obiettivi: un secondo che serve per vincere; un nemico in più entra in «tutti»; poi tutta la partita in un altro posto
      await p.click('#obiettivo');
      await p.selectOption('[data-obiettivo="1"]', 'resisti');
      assert.equal(await p.inputValue(`[data-t="${mia().base}.obiettivo.studio_1"]`), 'Resisti per 180 secondi.', 'cambiando obiettivo le parole restano quelle di prima');
      await p.selectOption('[data-obiettivo="1"]', 'abbatti');
      await p.fill(`[data-t="${mia().base}.obiettivo.studio_1"]`, 'Nessuno deve tornare.'); await p.press(`[data-t="${mia().base}.obiettivo.studio_1"]`, 'Tab');
      await p.evaluate(() => document.querySelector('#obiettivi').scrollIntoView());
      await p.screenshot({ path: join(tmpdir(), `lab-obiettivi-${misura.width}.png`) });
      const ora = await p.evaluate(() => window.lab.s.doc.giocatore.pos);
      await p.click('[data-s=tutto]');
      const carta = await p.locator('#carta').boundingBox();
      await p.mouse.click(carta.x + carta.width * .3, carta.y + carta.height * .4);
      const poi = await p.evaluate(() => { const d = window.lab.s.doc; return { io: d.giocatore.pos, loro: d.gruppi.find(g => g.id === 'nemici').pos }; });
      assert.ok(Math.hypot(poi.io[0] - ora[0], poi.io[2] - ora[2]) > 500, 'la partita non si è spostata');
      await p.click('#salva');
      await p.waitForFunction(() => window.lab.s.gioco?.partite?.length || window.lab.s.gioco?.errori?.length, null, { timeout: 60000 });
      assert.deepEqual(await p.evaluate(() => window.lab.s.gioco.errori), []);
      assert.deepEqual([mia().missione.obiettivi.length, mia().testi[`${mia().base}.obiettivo.studio_1`], mia().missione.giocatore.pos, mia().missione.gruppi.find(g => g.id === 'nemici').pos],
        [2, 'Nessuno deve tornare.', poi.io, poi.loro]);
      // la radio e il filmato: si aprono i due cassetti, si scrive una frase e si sceglie una ripresa
      await p.click('#radio summary');
      await p.click('#frase');
      await p.fill('[data-frase=studio_1]', 'uno due tre quattro cinque sei sette otto nove dieci undici dodici tredici quattordici quindici sedici diciassette'); await p.press('[data-frase=studio_1]', 'Tab');
      await p.selectOption('[data-quando=studio_1]', 'abbattuti');
      await p.click('#filmato summary');
      await p.selectOption('[data-filmato=scelta]', 'mio');
      await p.click('#ripresa');
      await p.selectOption('[data-chi="1"]', 'nemico_1');
      await p.screenshot({ path: join(tmpdir(), `lab-scena-${misura.width}.png`) });
      await p.click('#salva');
      await p.waitForFunction(() => window.lab.s.gioco?.partite?.length || window.lab.s.gioco?.errori?.length, null, { timeout: 60000 });
      assert.deepEqual(await p.evaluate(() => window.lab.s.gioco.errori), []);
      const frase = `${mia().base}.radio.studio_1`;
      assert.equal(mia().radio[frase].testo.split(' ').length, 16, 'le parole in più restano');
      assert.equal(mia().missione.inneschi.find(x => x.id === 'studio_1').se.tipo, 'abbattuti');
      assert.deepEqual([mia().apertura.riprese.length, mia().apertura.inquadrature.length, mia().apertura.inquadrature[1].chi], [2, 3, 'nemico_1']);
      // riaprendo, le scelte sono ancora lì
      for (const f of ['campagna/missioni/op1-m1.json', `bozze/${nome}`]) {
        await p.selectOption('#file', f);
        await p.waitForFunction(f => window.lab.s.file === f && window.pronto, f);
      }
      await p.click('#filmato summary');
      assert.equal(await p.inputValue('[data-filmato=scelta]'), 'mio');
      assert.equal(await p.inputValue('[data-chi="1"]'), 'nemico_1');
      assert.ok((await p.inputValue('[data-frase=studio_1]')).startsWith('uno due'));
      assert.equal(await p.textContent('#salva'), 'Salvato', 'riaprendo risulta cambiata');
      // la barra: una nave, un'ondata scelta sulla carta, poi la gomma
      await p.selectOption('#file', 'modi/_prova.json');
      await p.waitForFunction(() => window.lab.s.file === 'modi/_prova.json' && window.pronto);
      // due fotogrammi d'attesa: la carta si rimisura dopo che barra e scelte hanno preso posto
      const su = (x, z) => p.evaluate(async ([x, z]) => { for (let i = 0; i < 2; i++) await new Promise(requestAnimationFrame); const { vista } = window.lab, r = document.querySelector('#carta').getBoundingClientRect();
        return [r.x + r.width / 2 + (x - vista.cx) * vista.k, r.y + r.height / 2 + (z - vista.cz) * vista.k]; }, [x, z]);
      const tocca = async (x, z) => { const q = await su(x, z); await p.mouse.click(...q); };
      const centra = () => p.evaluate(() => { Object.assign(window.lab.vista, { cx: 0, cz: -10000, k: document.querySelector('#carta').clientWidth / 30000 }); });
      const conta = () => p.evaluate(() => { const d = window.lab.s.doc; return [d.flotte.length, d.flotte.flatMap(f => f.navi).length, d.ondate?.usa?.giro.length || 0]; });
      await p.click('#barra [data-s=flotta]'); await centra();
      await tocca(9000, -10000);
      await p.click('#opzioni .parte.giappone'); await centra();
      await tocca(-9000, -10000);
      assert.deepEqual(await conta(), [2, 8, 0]);
      await p.click('#barra [data-s=bombardieri]'); await p.click('#opzioni .parte.usa'); await centra();
      const [nostra, loro] = await p.evaluate(() => ['usa', 'giappone'].map(q => { const o = window.lab.s.oggetti.find(o => o.genere === 'nave' && o.parte === q && o.classe === 'portaerei'); return [o.dati.id, o.pos()]; }));
      await tocca(...nostra[1]); await tocca(...loro[1]);
      await p.click('#opzioni .crea');
      assert.deepEqual(await conta(), [2, 8, 1]);
      assert.deepEqual(await p.evaluate(() => { const w = window.lab.s.doc.ondate.usa.giro[0]; return [w.da, w.bersagli]; }), [[nostra[0]], [loro[0]]]);
      await p.screenshot({ path: join(tmpdir(), `lab-barra-${misura.width}.png`) });
      await p.click('#barra [data-s=cancella]'); await centra();
      await tocca(...loro[1]);
      assert.deepEqual(await conta(), [2, 7, 0], 'l’attacco che aveva solo quel bersaglio doveva sparire con lui');
      await p.click('#annulla');
      assert.deepEqual(await conta(), [2, 8, 1]);
      assert.deepEqual(errori, []);
      assert.ok(await p.evaluate(() => document.documentElement.scrollWidth <= innerWidth), 'la pagina esce di lato');
      await p.screenshot({ path: join(tmpdir(), `lab-${misura.width}.png`) });
      await p.close();
    }
    // col dito, da iPhone diritto e di lato: comandi grandi, niente zoom scrivendo, la carta si gira senza portarsi via le cose
    for (const [width, height] of [[390, 750], [844, 340]]) {
      const c = await b.newContext({ viewport: { width, height }, hasTouch: true, isMobile: true }), p = await c.newPage(), errori = [];
      p.on('pageerror', e => errori.push(e.message));
      await p.addInitScript(() => localStorage.setItem('aurora_regia_guida', '1'));
      await p.goto(`${base}/laboratorio/index.html?file=${file}`);
      await p.waitForFunction(() => window.pronto);
      const piccoli = await p.evaluate(() => {
        const visti = q => [...document.querySelectorAll(q)].filter(e => e.offsetParent);
        return [...visti('input:not([type=checkbox]), select, textarea').filter(e => parseFloat(getComputedStyle(e).fontSize) < 16).map(e => `campo ${e.outerHTML.slice(0, 60)}`),
          ...visti('header button, header select, #barra button, summary').filter(e => e.getBoundingClientRect().height < 40).map(e => `basso ${e.textContent.slice(0, 30)}`)];
      });
      assert.deepEqual(piccoli, [], `${width}x${height}: comandi scomodi col dito`);
      assert.ok(await p.evaluate(() => document.documentElement.scrollWidth <= innerWidth && document.documentElement.scrollHeight <= innerHeight), `${width}x${height}: la pagina esce dallo schermo`);
      assert.ok(await p.evaluate(() => document.querySelector('#carta').clientHeight >= 180 && document.querySelector('#carta').clientWidth >= 300), `${width}x${height}: la carta è troppo piccola`);
      const dove = () => p.evaluate(() => {
        const { s, vista } = window.lab, o = s.oggetti.find(o => o.dati.id === 'hangar_1'), r = document.querySelector('#carta').getBoundingClientRect(), [x, z] = o.pos();
        return { x: r.x + r.width / 2 + (x - vista.cx) * vista.k, y: r.y + r.height / 2 + (z - vista.cz) * vista.k, pos: [x, z], cx: vista.cx, k: vista.k, scelto: s.scelto?.id || '' };
      });
      await p.evaluate(() => { const { s, vista } = window.lab, [x, z] = s.oggetti.find(o => o.dati.id === 'hangar_1').pos(); Object.assign(vista, { cx: x, cz: z, k: .3 }); });
      const dito = await c.newCDPSession(p);
      const tocco = (type, ...punti) => dito.send('Input.dispatchTouchEvent', { type, touchPoints: punti.map(([x, y], id) => ({ x, y, id })) });
      const striscia = async (x, y, di) => { await tocco('touchStart', [x, y]); for (let i = 1; i <= 5; i++) await tocco('touchMove', [x + di * i / 5, y]); await tocco('touchEnd'); };
      const prima = await dove();
      // un po' di lato rispetto al centro: il dito non è preciso
      await striscia(prima.x + 18, prima.y, 60);
      let ora = await dove();
      assert.deepEqual(ora.pos, prima.pos, `${width}x${height}: girando la carta si è spostato un oggetto non scelto`);
      assert.ok(ora.cx < prima.cx && ora.scelto === '', `${width}x${height}: il dito non gira la carta`);
      await tocco('touchStart', [ora.x + 18, ora.y]); await tocco('touchEnd');
      assert.equal((await dove()).scelto, 'hangar_1', `${width}x${height}: il tocco non sceglie`);
      ora = await dove();
      await striscia(ora.x, ora.y, 60);
      const dopo = await dove();
      assert.ok(dopo.pos[0] > ora.pos[0] + 100, `${width}x${height}: l'oggetto scelto non si sposta col dito`);
      // due dita: si allargano e si spostano insieme
      const r = await p.locator('#carta').boundingBox(), mx = r.x + r.width / 2, my = r.y + r.height / 2;
      await tocco('touchStart', [mx - 40, my], [mx + 40, my]);
      await tocco('touchMove', [mx - 50, my], [mx + 110, my]);
      await tocco('touchEnd');
      const stretta = await dove();
      assert.ok(stretta.k > dopo.k * 1.3, `${width}x${height}: due dita non ingrandiscono`);
      assert.ok(stretta.cx !== dopo.cx, `${width}x${height}: due dita non spostano la carta`);
      // il telefono diritto: scrivendo il pannello si allarga, scegliendo uno strumento torna la carta
      if (width < 800 && height > width) {
        const alto = () => p.evaluate(() => document.querySelector('aside').clientHeight);
        await p.click('#barra [data-s=sposta]');
        const stretto = await alto();
        await p.evaluate(() => { window.lab.s.scelto = null; }); await p.click('#barra [data-s=sposta]');
        await p.locator('[data-t$=".briefing"]').focus();
        assert.ok(await alto() > stretto + 100, `${width}x${height}: scrivendo il pannello non si allarga`);
        await p.click('#barra [data-s=nave]');
        assert.ok(await alto() < stretto + 100 && await p.getAttribute('#allarga', 'aria-expanded') === 'false', `${width}x${height}: scegliendo uno strumento la carta non torna`);
        await p.click('#allarga');
        assert.ok(await alto() > stretto + 100, `${width}x${height}: il tasto non allarga il pannello`);
      } else assert.ok(!await p.isVisible('#allarga'), `${width}x${height}: il tasto del pannello si vede dove non serve`);
      assert.deepEqual(errori, []);
      await c.close();
    }
    const scrivi = (f, origin) => fetch(`${base}/salva?file=${f}`, { method: 'PUT', body: JSON.stringify({ studio: 1, titolo: 'x', base: 'op1-m1', missione: JSON.parse(prima) }), headers: { origin } });
    assert.equal((await scrivi('bozze/x.json', 'http://altro.sito')).status, 403);
    assert.equal((await scrivi(file, base)).status, 403, 'la pagina può scrivere sopra una missione del gioco');
    assert.equal((await scrivi('bozze/../x.json', base)).status, 403);
    assert.equal((await fetch(`${base}/godot/dati/../../CLAUDE.md`)).status, 404);
  } finally { await b.close(); s.close(); rmSync(tmp, { recursive: true, force: true }); }
});

console.log(`${fatte} prove passate${process.exitCode ? ', qualcuna no' : ''}`);
