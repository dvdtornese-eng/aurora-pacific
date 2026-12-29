// Prova la pagina costruita (pubblica.mjs) come su tornil.it, con un sito finto: stessa CSP, API studio.* in memoria.
//   node laboratorio/online/prova-pagina.mjs <cartella costruita> [chromium webkit]
// Su iPhone e iPad: si apre, si riscrive il briefing, si salva la copia, «Pubblica», «Gioca» apre il gioco con la bozza,
// «‹ Gioco» torna al gioco di sempre. Poi la Battaglia aperta («Salva» per chi gioca), e da ultimo chi non è l'amministratore.
import fs from 'node:fs';
import http from 'node:http';
import path from 'node:path';
import assert from 'node:assert/strict';

const IN = path.resolve(process.argv[2] || 'uscita-studio');
const MOTORI = process.argv.slice(3).length ? process.argv.slice(3) : ['chromium'];
const pw = await import(process.env.PLAYWRIGHT || 'playwright');
const CSP = "default-src 'self'; script-src 'self' 'wasm-unsafe-eval'; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob:; connect-src 'self' blob:; object-src 'none'; base-uri 'self'";
const TIPI = { '.html': 'text/html; charset=utf-8', '.mjs': 'text/javascript', '.css': 'text/css', '.bin': 'application/octet-stream' };
const STUDIO = '/apps/aurora-pacific-3d/studio/', GIOCO = '/apps/aurora-pacific-3d/gioco/';

let missioni = [], lettore = false, scene = {};       // lettore: chi non è l'amministratore, per cui le azioni studio.* non esistono
const sito = http.createServer(async (q, r) => {
  const u = new URL(q.url, 'http://x');
  const json = d => { r.writeHead(200, { 'content-type': 'application/json' }); r.end(JSON.stringify(d)); };
  if (u.pathname === '/apps/aurora-pacific-3d/scene/scene.txt') return json({ scene });
  if (u.pathname === '/api/sessione.php') return json({ autenticato: true, utente: 'prova', csrf: 'x' });
  if (u.pathname === '/api/gestione.php') {
    if (lettore) { r.writeHead(404, { 'content-type': 'application/json' }); return r.end(JSON.stringify({ ok: false, errore: 'Azione sconosciuta.' })); }
    let corpo = '';
    for await (const p of q) corpo += p;
    const d = corpo ? JSON.parse(corpo) : {}, azione = u.searchParams.get('azione');
    const m = missioni.find(x => x.id === Number(d.id || u.searchParams.get('id')));
    if (azione === 'studio.elenco') return json({ ok: true, missioni: missioni.map(x => { const d = JSON.parse(x.documento); return { id: x.id, titolo: d.titolo, campagna: d.campagna || '', capitolo: d.capitolo || '', pubblicata: x.pubblicata }; }) });
    if (azione === 'studio.leggi') return json({ ok: true, ...m });
    if (azione === 'studio.salva') {
      const x = m || missioni[missioni.push({ id: missioni.length + 1, giro: 0, pubblicata: 0 }) - 1];
      x.documento = d.documento; x.giro++;
      return json({ ok: true, id: x.id, giro: x.giro });
    }
    if (azione === 'studio.pubblica') return json({ ok: true, versione: ++m.pubblicata });
    if (azione === 'studio.ritira') { m.pubblicata = 0; return json({ ok: true }); }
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

let guai = 0;
for (const motore of MOTORI) {
  const browser = await (pw[motore] || pw.default[motore]).launch();
  for (const [nome, width, height] of [['iPhone', 390, 844], ['iPad di lato', 1180, 820]]) {
    missioni = [];
    scene = {};
    const p = await browser.newPage({ viewport: { width, height }, hasTouch: true }), errori = [];
    p.on('pageerror', e => errori.push(e.message));
    p.on('console', m => m.type() === 'error' && errori.push(m.text()));
    const pronta = () => p.waitForFunction(() => window.pronto, null, { timeout: 120000 });
    await p.addInitScript(() => localStorage.setItem('aurora_regia_guida', '1'));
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
      await p.click('#salva');
      await p.waitForFunction(() => window.lab.s.file === 'bozze/1' && window.pronto);
      await p.click('#prova');
      await p.waitForFunction(() => window.lab.s.gioco && !window.lab.s.gioco.attesa, null, { timeout: 120000 });
      assert.deepEqual(await p.evaluate(() => window.lab.s.gioco.errori), []);
      await p.click('#pubblica');
      await p.waitForFunction(() => document.querySelector('#messaggio').textContent.startsWith('Pubblicata'), null, { timeout: 120000 });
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
      await p.context().route('https://github.com/**', x => x.abort());
      const suGitHub = async () => {
        const u = new URL(await p.getAttribute('#github-vai', 'href'));
        assert.match(u.searchParams.get('filename'), /^regia\/scene\/midway-\d{14}\.json$/);
        const [nuova] = await Promise.all([p.waitForEvent('popup'), p.click('#github-vai')]);
        await nuova.close();
        return JSON.parse(u.searchParams.get('value'));
      };
      await p.selectOption('#file', 'modi/midway.json');
      await pronta();
      const prima = await p.evaluate(() => { const d = window.lab.s.doc; d.flotte[0].navi[0].posto = [321, 123]; return { ora: d.ambiente.ora, flotta: d.flotte[0].id }; });
      await p.fill('[data-i=ora]', '12');
      assert.match(await p.textContent('#cielo'), /12:00 · sole a 84°/);
      await p.click('#salva');
      const scritta = await suGitHub();
      assert.deepEqual([scritta.base, scritta.cambi.ambiente, Object.keys(scritta.cambi.flotte['§id'].per), missioni.length], ['midway', { ora: 12 }, [prima.flotta], 1]);
      scene = { midway: scritta.cambi };                       // ciò che il lavoro della repo metterebbe sul sito
      await p.reload();
      await pronta();
      assert.deepEqual(await p.evaluate(() => [window.lab.s.file, window.lab.s.doc.ambiente.ora]), ['modi/midway.json', 12]);
      await p.click('#gioca');
      await p.waitForURL(`${base}${GIOCO}?bozza=1`);
      const scenario = await p.evaluate(() => JSON.parse(localStorage.getItem('aurora_bozza')));
      assert.deepEqual([scenario.base, scenario.scenario.ambiente.ora, !!scenario.missione], ['midway', 12, true]);
      await p.goto(base + STUDIO);
      await pronta();
      await p.click('#ritira');
      assert.deepEqual(await suGitHub(), { base: 'midway', cambi: {} });
      await p.waitForFunction(ora => window.lab.s.doc.ambiente.ora === ora, prima.ora);
      assert.equal(await p.isVisible('#ritira'), false);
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
      await p.click('#pubblica');
      await p.waitForFunction(() => document.querySelector('#messaggio').textContent.startsWith('Pubblicata'), null, { timeout: 120000 });
      await p.click('#al-gioco');
      await p.waitForURL(base + GIOCO);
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
process.exit(guai ? 1 : 0);
