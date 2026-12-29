// Prova la pagina costruita (pubblica.mjs) come su tornil.it, con un sito finto: stessa CSP, API studio.* in memoria.
//   node laboratorio/online/prova-pagina.mjs <cartella costruita> [chromium webkit]
// Su iPhone e iPad: si apre, si riscrive il briefing, si salva la copia, «Pubblica», «Gioca» apre il gioco con la bozza,
// «‹ Gioco» torna al gioco di sempre. Poi la Battaglia aperta («Salva» per chi gioca), le campagne (nuova, pubblica, ordine,
// ritira) e da ultimo chi non è l'amministratore. Con FOTO=<cartella> lascia due immagini della finestra «Campagne».
import fs from 'node:fs';
import http from 'node:http';
import os from 'node:os';
import path from 'node:path';
import assert from 'node:assert/strict';
import { missioni as inRete } from './scene.mjs';

const IN = path.resolve(process.argv[2] || 'uscita-studio');
const MOTORI = process.argv.slice(3).length ? process.argv.slice(3) : ['chromium'];
const pw = await import(process.env.PLAYWRIGHT || 'playwright');
const CSP = "default-src 'self'; script-src 'self' 'wasm-unsafe-eval'; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob:; connect-src 'self' blob:; object-src 'none'; base-uri 'self'";
const TIPI = { '.html': 'text/html; charset=utf-8', '.mjs': 'text/javascript', '.css': 'text/css', '.bin': 'application/octet-stream' };
const STUDIO = '/apps/aurora-pacific-3d/studio/', GIOCO = '/apps/aurora-pacific-3d/gioco/';

let missioni = [], lettore = false, scene = {};       // lettore: chi non è l'amministratore, per cui le azioni studio.* non esistono
let repo = fs.mkdtempSync(path.join(os.tmpdir(), 'repo-'));   // regia/missioni/ come sarebbe dopo le conferme su GitHub
const sito = http.createServer(async (q, r) => {
  const u = new URL(q.url, 'http://x');
  const json = d => { r.writeHead(200, { 'content-type': 'application/json' }); r.end(JSON.stringify(d)); };
  if (u.pathname === '/apps/aurora-pacific-3d/scene/scene.txt') return json({ scene });
  if (u.pathname === '/apps/aurora-pacific-3d/scene/missioni.txt') return json(inRete(repo));
  if (u.pathname === '/api/sessione.php') return json({ autenticato: true, utente: 'prova', csrf: 'x' });
  if (u.pathname === '/api/gestione.php') {
    if (lettore) { r.writeHead(404, { 'content-type': 'application/json' }); return r.end(JSON.stringify({ ok: false, errore: 'Azione sconosciuta.' })); }
    let corpo = '';
    for await (const p of q) corpo += p;
    const d = corpo ? JSON.parse(corpo) : {}, azione = u.searchParams.get('azione');
    const m = missioni.find(x => x.id === Number(d.id || u.searchParams.get('id')));
    if (azione === 'studio.elenco') return json({ ok: true, missioni: missioni.map(x => { const d = JSON.parse(x.documento); return { id: x.id, titolo: d.titolo, campagna: d.campagna || '', capitolo: d.capitolo || '', pubblicata: 0 }; }) });
    if (azione === 'studio.leggi') return json({ ok: true, ...m });
    if (azione === 'studio.salva') {
      const x = m || missioni[missioni.push({ id: missioni.length + 1, giro: 0 }) - 1];
      x.documento = d.documento; x.giro++;
      return json({ ok: true, id: x.id, giro: x.giro });
    }
  }
  if (u.pathname.startsWith(GIOCO)) { r.writeHead(200, { 'content-type': 'text/html' }); return r.end('<!DOCTYPE html><title>gioco</title>'); }
  const f = u.pathname.startsWith(STUDIO) && path.join(IN, path.normalize('/' + (u.pathname.slice(STUDIO.length) || 'index.html')));
  if (!f || !fs.existsSync(f)) { r.writeHead(404); return r.end(); }
  r.writeHead(200, { 'content-type': TIPI[path.extname(f)] || 'application/octet-stream', 'content-security-policy': CSP });
  fs.createReadStream(f).pipe(r);
});
await new Promise(ok => sito.listen(0, '127.0.0.1', ok));
const base = `http://127.0.0.1:${sito.address().port}`;

// col dito (gli eventi di un tocco, uguali in WebKit e Chrome): si sceglie, si sposta, «Togli»; la freccia di un attacco si tocca
async function colDito(p) {
  await p.evaluate(() => { HTMLCanvasElement.prototype.setPointerCapture = () => {}; });
  const dito = (tipo, [x, y]) => p.evaluate(([tipo, x, y]) => document.querySelector('#carta')
    .dispatchEvent(new PointerEvent(tipo, { pointerId: 7, pointerType: 'touch', clientX: x, clientY: y, bubbles: true })), [tipo, x, y]);
  const tocca = async q => { await dito('pointerdown', q); await dito('pointerup', q); };
  const nave = await p.evaluate(() => {
    const { s, vista } = window.lab, o = s.oggetti.find(q => q.genere === 'nave'), [x, z] = o.pos(), r = document.querySelector('#carta').getBoundingClientRect();
    Object.assign(vista, { cx: x, cz: z, k: .4 });
    return { id: o.dati.id, x, qui: [r.x + r.width / 2, r.y + r.height / 2] };
  });
  const dov = () => p.evaluate(id => window.lab.s.oggetti.find(q => q.dati.id === id)?.pos()[0], nave.id);
  await tocca(nave.qui);
  assert.equal(await p.evaluate(() => window.lab.s.scelto?.id), nave.id, 'col dito la nave non si sceglie');
  await dito('pointerdown', nave.qui);
  await dito('pointermove', [nave.qui[0] + 60, nave.qui[1]]);
  await dito('pointerup', [nave.qui[0] + 60, nave.qui[1]]);
  assert.ok(Math.abs(await dov() - nave.x - 150) < 20, 'col dito la nave non si sposta');
  await p.locator('#scelta button', { hasText: 'Togli' }).tap();
  assert.deepEqual([await dov(), await p.isVisible('#scelta')], [undefined, false], '«Togli» sulla carta non toglie');
  // a metà di un attacco, dove non c'è nient'altro
  const onda = await p.evaluate(() => {
    const { s, vista } = window.lab, r = document.querySelector('#carta').getBoundingClientRect();
    for (const sorgente of new Set(s.frecce.map(f => f.sorgente).filter(q => q?.bersagli))) {
      const sue = s.frecce.filter(f => f.sorgente === sorgente), [x, z] = [0, 1].map(i => sue.reduce((n, f) => n + (f.da[i] + f.a[i]) / 2, 0) / sue.length);
      if (s.oggetti.some(o => o.genere !== 'area' && Math.hypot(o.pos()[0] - x, o.pos()[1] - z) * .4 < 60)) continue;
      Object.assign(vista, { cx: x, cz: z, k: .4 });
      return { id: sorgente.id, qui: [r.x + r.width / 2, r.y + r.height / 2] };
    }
  });
  const quante = () => p.evaluate(() => window.lab.s.frecce.length);
  const prima = await quante();
  await tocca(onda.qui);
  assert.equal(await p.evaluate(() => window.lab.s.scelto?.bersagli && window.lab.s.scelto.id), onda.id, 'la freccia di un attacco non si tocca');
  await p.locator('#scelta button', { hasText: 'Togli' }).tap();
  assert.ok(await quante() < prima, 'l’attacco non si toglie');
}

/** niente scorrimento di lato e tasti da almeno 40 px, nella finestra «Campagne» */
async function misure(p) {
  assert.deepEqual(await p.evaluate(() => {
    const d = document.querySelector('#campagne-finestra'), r = d.getBoundingClientRect();
    return {
      lato: document.documentElement.scrollWidth > innerWidth || d.scrollWidth > d.clientWidth || r.left < 0 || r.right > innerWidth,
      piccoli: [...d.querySelectorAll('button, select, input')].filter(e => { const q = e.getBoundingClientRect(); return q.width < 39.5 || q.height < 39.5; }).map(e => e.textContent || e.name),
    };
  }), { lato: false, piccoli: [] });
}

/** campagna nuova, due missioni pubblicate, ordine, ritiro: con ciò che il lavoro della repo metterebbe sul sito */
async function campagne(p, { motore, nome, width, height, pronta, suGitHub, pubblica }) {
  const foto = async che => process.env.FOTO && p.screenshot({ path: path.join(process.env.FOTO, `${motore}-${nome.replaceAll(' ', '-')}-${che}.png`) });
  const finestra = async () => { await p.click('#campagne'); await p.waitForSelector('#campagne-finestra[open]'); };
  const bozza = id => JSON.parse(missioni[id - 1].documento);
  const sue = () => inRete(repo).missioni.filter(m => m.campagna).map(m => [m.titolo, m.campagna, m.numero]);
  const crea = async (titolo, file) => {
    assert.equal(await p.inputValue('#crea [name=campagna]'), 'Isole');
    await p.fill('#crea [name=titolo]', titolo);
    await p.click('#crea .crea');
    await p.waitForFunction(f => window.lab.s.file === f && window.pronto, file);
  };
  await p.goto(base + STUDIO);
  await pronta();
  assert.ok(await p.evaluate(() => matchMedia('(pointer: coarse)').matches), 'non è una prova col dito');
  await finestra();
  await misure(p);
  await p.fill('#campagne-finestra [name=nome]', 'Isole');
  await p.click('#campagne-finestra form button');
  await crea('Prima', 'bozze/3');
  assert.deepEqual([bozza(3).campagna, bozza(3).numero, bozza(3).chiave], ['Isole', 1, undefined]);
  await p.waitForTimeout(1100);
  await pubblica();
  await finestra();
  await p.click('[data-campagna=Isole] .aggiunta');
  await crea('Seconda', 'bozze/4');
  assert.equal(bozza(4).numero, 2);
  await p.waitForTimeout(1100);
  await pubblica();
  assert.notEqual(bozza(3).chiave, bozza(4).chiave);
  assert.deepEqual(sue(), [['Prima', 'Isole', 1], ['Seconda', 'Isole', 2]]);
  // l'ordine: una sola conferma per tutte e due
  await finestra();
  assert.deepEqual(await p.locator('[data-campagna=Isole] li small').allTextContents(), ['pubblicata', 'pubblicata']);
  assert.ok(await p.isDisabled('#campagne-finestra .salva'), 'niente da salvare, ma il tasto è acceso');
  await p.click('[data-file="bozze/3"] [aria-label="Sposta giù"]');
  await misure(p);
  await foto('campagne');
  await p.click('#campagne-finestra .salva');
  const ordine = await suGitHub(/^regia\/missioni\/ordine-\d{14}\.json$/);
  assert.deepEqual(ordine.ordine, { [bozza(3).chiave]: { campagna: 'Isole', capitolo: '', numero: 2 }, [bozza(4).chiave]: { campagna: 'Isole', capitolo: '', numero: 1 } });
  assert.deepEqual([bozza(3).numero, bozza(4).numero, await p.evaluate(() => window.lab.s.bozza.numero)], [2, 1, 1]);
  assert.deepEqual(sue(), [['Seconda', 'Isole', 1], ['Prima', 'Isole', 2]]);
  await p.reload();
  await pronta();
  assert.equal(await p.textContent('#file option[value="bozze/3"]'), 'pubblicata: Prima');
  // nome nuovo, fuori e di nuovo dentro; chiudere senza salvare chiede conferma e non scrive niente
  await p.setViewportSize({ width: 844, height: 390 });
  await finestra();
  assert.ok(await p.isDisabled('#campagne-finestra .salva'));
  p.once('dialog', d => d.accept('Arcipelago'));
  await p.click('[data-campagna=Isole] .rinomina');
  await p.click('[data-file="bozze/3"] [aria-label="Togli dalla campagna"]');
  assert.equal(await p.locator('#campagne-finestra .singole [data-file="bozze/3"]').count(), 1);
  await p.selectOption('[data-campagna=Arcipelago] select', 'bozze/3');
  assert.equal(await p.locator('[data-campagna=Arcipelago] li').count(), 2);
  await misure(p);
  await foto('di-lato');
  p.once('dialog', d => d.dismiss());
  await p.click('#campagne-finestra .piede button:not(.salva)');
  assert.ok(await p.isVisible('#campagne-finestra'));
  p.once('dialog', d => d.accept());
  await p.click('#campagne-finestra .piede button:not(.salva)');
  assert.deepEqual([await p.locator('#campagne-finestra').count(), bozza(3).campagna, bozza(4).campagna], [0, 'Isole', 'Isole']);
  await p.setViewportSize({ width, height });
  // la copia è un'altra missione; «Ritira» toglie solo quella scelta
  await p.selectOption('#file', 'bozze/4');
  await pronta();
  await p.click('#copia');
  await p.waitForFunction(() => window.lab.s.file === 'bozze/5' && window.pronto);
  assert.deepEqual([bozza(5).chiave, await p.isVisible('#ritira')], [undefined, false]);
  await p.selectOption('#file', 'bozze/3');
  await pronta();
  await p.waitForTimeout(1100);
  await p.click('#ritira');
  assert.deepEqual(await suGitHub(/^regia\/missioni\/m\d{14}-\d{14}\.json$/), { studio: 1, chiave: bozza(3).chiave, via: true });
  assert.deepEqual([sue(), await p.isVisible('#ritira'), await p.textContent('#file option[value="bozze/3"]')], [[['Seconda', 'Isole', 1]], false, 'bozza: Prima']);
}

let guai = 0;
for (const motore of MOTORI) {
  const browser = await (pw[motore] || pw.default[motore]).launch();
  for (const [nome, width, height] of [['iPhone', 390, 844], ['iPad di lato', 1180, 820]]) {
    missioni = [];
    scene = {};
    fs.rmSync(repo, { recursive: true, force: true });
    repo = fs.mkdtempSync(path.join(os.tmpdir(), 'repo-'));
    const p = await browser.newPage({ viewport: { width, height }, hasTouch: true }), errori = [];
    p.on('pageerror', e => errori.push(e.message));
    p.on('console', m => m.type() === 'error' && errori.push(m.text()));
    const pronta = () => p.waitForFunction(() => window.pronto, null, { timeout: 120000 });
    await p.addInitScript(() => localStorage.setItem('aurora_regia_guida', '1'));
    await p.context().route('https://github.com/**', x => x.abort());
    /** la finestra «Ultimo passo su GitHub»: controlla il nome del file, conferma e ritorna che cosa c'è scritto */
    const suGitHub = async atteso => {
      await p.waitForSelector('#github[open]', { timeout: 120000 });
      const u = new URL(await p.getAttribute('#github-vai', 'href')), file = u.searchParams.get('filename');
      assert.match(file, atteso);
      const testo = u.searchParams.get('value') ?? await p.inputValue('#github-testo');   // troppo lungo: si copia e incolla
      const [nuova] = await Promise.all([p.waitForEvent('popup'), p.click('#github-vai')]);
      await nuova.close();
      if (file.startsWith('regia/missioni/')) fs.writeFileSync(path.join(repo, path.basename(file)), testo);
      return JSON.parse(testo);
    };
    const pubblica = async () => { await p.click('#pubblica'); return suGitHub(/^regia\/missioni\/m\d{14}-\d{14}\.json$/); };
    try {
      await p.goto(base + STUDIO);
      await pronta();
      await p.selectOption('#file', 'campagna/missioni/op3-m1.json');
      await pronta();
      await p.fill('[data-t="op3-m1.briefing"]', 'Prima frase.\nSeconda frase.');
      await p.press('[data-t="op3-m1.briefing"]', 'Tab');
      // una frase alla radio e un filmato con una ripresa scelta: il controllo nel browser li legge
      await p.click('#radio summary');
      await p.click('#frase');
      await p.fill('[data-frase=studio_1]', 'Eccoli.'); await p.press('[data-frase=studio_1]', 'Tab');
      await p.click('#filmato summary');
      await p.selectOption('[data-filmato=scelta]', 'mio');
      await p.click('#copia');                                 // «Salva» qui cambierebbe la missione per tutti
      await p.waitForFunction(() => window.lab.s.file === 'bozze/1' && window.pronto);
      await p.click('#prova');
      await p.waitForFunction(() => window.lab.s.gioco && !window.lab.s.gioco.attesa, null, { timeout: 120000 });
      assert.deepEqual(await p.evaluate(() => window.lab.s.gioco.errori), []);
      const prima_in_rete = await pubblica();
      assert.deepEqual([prima_in_rete.base, prima_in_rete.chiave, !!prima_in_rete.missione], ['op3-m1', JSON.parse(missioni[0].documento).chiave, true]);
      await p.click('#gioca');
      await p.waitForURL(`${base}${GIOCO}?bozza=1`);
      const bozza = await p.evaluate(() => JSON.parse(localStorage.getItem('aurora_bozza')));
      assert.deepEqual(bozza.testi, { 'op3-m1.briefing': ['Prima frase.', 'Seconda frase.'] });
      assert.equal(bozza.base, 'op3-m1');
      assert.deepEqual([bozza.radio['op3-m1.radio.studio_1'].testo, bozza.apertura.inquadrature.length], ['Eccoli.', 2]);
      await p.goto(base + STUDIO);
      await pronta();
      assert.equal(await p.inputValue('[data-t="op3-m1.briefing"]'), 'Prima frase.\nSeconda frase.');
      // la battaglia aperta: «Salva» porta su GitHub col file della scena; pubblicato, si riapre così; «Torna all'originale»
      const scena = () => suGitHub(/^regia\/scene\/midway-\d{14}\.json$/);
      await p.selectOption('#file', 'modi/midway.json');
      await pronta();
      const prima = await p.evaluate(() => { const d = window.lab.s.doc; d.flotte[0].navi[0].posto = [321, 123]; return { ora: d.ambiente.ora, flotta: d.flotte[0].id }; });
      assert.match(await p.textContent('#cielo'), /12:00 · sole a 84°/);      // la Battaglia aperta parte a mezzogiorno
      await p.fill('[data-i=ora]', '15');
      assert.match(await p.textContent('#cielo'), /15:00 · sole a 46°/);
      await p.click('#salva');
      const scritta = await scena();
      assert.deepEqual([scritta.base, scritta.cambi.ambiente, Object.keys(scritta.cambi.flotte['§id'].per), missioni.length], ['midway', { ora: 15 }, [prima.flotta], 1]);
      scene = { midway: scritta.cambi };                       // ciò che il lavoro della repo metterebbe sul sito
      await p.reload();
      await pronta();
      assert.deepEqual(await p.evaluate(() => [window.lab.s.file, window.lab.s.doc.ambiente.ora]), ['modi/midway.json', 15]);
      await p.click('#gioca');
      await p.waitForURL(`${base}${GIOCO}?bozza=1`);
      const scenario = await p.evaluate(() => JSON.parse(localStorage.getItem('aurora_bozza')));
      assert.deepEqual([scenario.base, scenario.scenario.ambiente.ora, !!scenario.missione], ['midway', 15, true]);
      await p.goto(base + STUDIO);
      await pronta();
      await p.click('#ritira');
      assert.deepEqual(await scena(), { base: 'midway', cambi: {} });
      await p.waitForFunction(ora => window.lab.s.doc.ambiente.ora === ora, prima.ora);
      assert.equal(await p.isVisible('#ritira'), false);
      scene = {};
      // una missione di campagna: «Salva» vale per chi la gioca (ora e parole), si riapre così, «Torna all'originale» la rende
      const missione = () => suGitHub(/^regia\/scene\/op3-m1-\d{14}\.json$/);
      await p.selectOption('#file', 'campagna/missioni/op3-m1.json');
      await pronta();
      const comera = await p.evaluate(() => { const d = window.lab.s.doc, ora = d.ambiente.ora; d.ambiente.ora = ora === 9 ? 10 : 9; return ora; });
      await p.fill('[data-t="op3-m1.briefing"]', 'Per tutti.');
      await p.press('[data-t="op3-m1.briefing"]', 'Tab');
      await p.click('#salva');
      const salvata = await missione();
      assert.deepEqual([salvata.base, salvata.cambi.missione, salvata.cambi.testi, 'apertura' in salvata.cambi],
        ['op3-m1', { ambiente: { ora: comera === 9 ? 10 : 9 } }, { 'op3-m1.briefing': ['Per tutti.'] }, false]);
      scene = { 'op3-m1': salvata.cambi };
      await p.reload();
      await pronta();
      assert.deepEqual([await p.inputValue('[data-t="op3-m1.briefing"]'), await p.evaluate(() => window.lab.s.doc.ambiente.ora), await p.isVisible('#ritira')],
        ['Per tutti.', comera === 9 ? 10 : 9, true]);
      await p.click('#ritira');
      assert.deepEqual(await missione(), { base: 'op3-m1', cambi: {} });
      await p.waitForFunction(ora => window.lab.s.doc.ambiente.ora === ora, comera);
      assert.notEqual(await p.inputValue('[data-t="op3-m1.briefing"]'), 'Per tutti.');
      scene = {};
      // «Nuova» a Midway: un aeroporto sull'isola (l'area di volo si allarga fin lì), poi «Pubblica»
      await p.click('#nuova');
      await p.selectOption('#crea [name=mappa]', 'midway');
      await p.click('#crea .crea');
      await p.waitForFunction(() => window.lab.s.file === 'bozze/2' && window.pronto);
      await p.click('#barra [data-s=aeroporto]');
      const dove = await p.evaluate(async () => { const { s, vista } = window.lab, [x, z] = s.mappa.meta.piste[0].centro; Object.assign(vista, { cx: x + 150, cz: z + 150, k: .25 });
        for (let i = 0; i < 3; i++) await new Promise(requestAnimationFrame); const r = document.querySelector('#carta').getBoundingClientRect(); return [r.x + r.width / 2, r.y + r.height / 2]; });
      await p.touchscreen.tap(...dove);
      await p.waitForFunction(() => window.lab.s.doc.bersagli?.length === 5);
      assert.ok(await p.evaluate(() => window.lab.s.doc.bersagli.every(b => window.lab.s.mappa.quota(b.pos[0], b.pos.at(-1)) > 0.3)), 'un pezzo dell’aeroporto è in acqua');
      await p.click('#salva');
      await p.waitForFunction(() => document.querySelector('#salva').textContent === 'Salvato');
      await p.waitForTimeout(1100);                          // la chiave è fatta con l'ora, al secondo
      await pubblica();
      await p.click('#al-gioco');
      await p.waitForURL(base + GIOCO);
      await campagne(p, { motore, nome, width, height, pronta, suGitHub, pubblica });
      assert.deepEqual(errori, []);
      // chi non è l'amministratore: la guida la prima volta, le bozze nel suo browser, niente «Pubblica», niente scritto sul sito
      const quante = missioni.length, c = await browser.newContext({ viewport: { width, height }, hasTouch: true }), q = await c.newPage(), guasti = [];
      q.on('pageerror', e => guasti.push(e.message));
      const aperta = () => q.waitForFunction(() => window.pronto, null, { timeout: 120000 });
      lettore = true;
      await q.goto(base + STUDIO);
      await aperta();
      await q.click('#guida button');
      await q.selectOption('#file', 'modi/midway.json');
      await aperta();
      await colDito(q);
      await q.click('#salva');
      await q.waitForFunction(() => window.lab.s.file === 'bozze/1' && window.pronto);
      assert.equal(await q.isVisible('#pubblica'), false, 'il lettore vede «Pubblica»');
      await q.reload();
      await aperta();
      assert.deepEqual([await q.isVisible('#guida'), await q.inputValue('#file'), await q.evaluate(() => window.lab.s.doc.flotte.length > 0)], [false, 'bozze/1', true], 'la bozza del lettore non si ritrova');
      await q.click('#gioca');
      await q.waitForURL(`${base}${GIOCO}?bozza=1`);
      await q.goto(base + STUDIO);
      await aperta();
      await q.click('#campagne');
      await q.waitForSelector('#campagne-finestra[open] [data-file="bozze/1"]');
      assert.deepEqual([missioni.length, guasti], [quante, []]);
      await c.close();
      lettore = false;
      console.log(`ok   ${motore}, ${nome}`);
    } catch (e) {
      guai++;
      console.log(`✗ ${motore}, ${nome}: ${e.message.slice(0, 600)}\n  ${errori.slice(0, 3).join(' | ')}`);
    }
    await p.close();
  }
  await browser.close();
}
sito.close();
fs.rmSync(repo, { recursive: true, force: true });
process.exit(guai ? 1 : 0);
