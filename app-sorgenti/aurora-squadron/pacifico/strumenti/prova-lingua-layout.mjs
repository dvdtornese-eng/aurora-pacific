// Prova dei testi a schermo in TUTTE le lingue, su iPhone, iPad e Mac (18/12). Per ogni lingua apre il gioco vero, apre ogni pagina del
// menu (e la HUD in volo) in ogni formato e misura le righe di testo (lingua-misura.mjs): fuori dallo schermo, tagliate, sovrapposte.
// L'inglese è il riferimento: un difetto che in inglese non c'è e in una lingua sì è colpa della traduzione (o di un riquadro troppo
// stretto per la lingua) e ferma la build. I difetti che ci sono già in inglese si elencano soltanto (strumenti/lingua-layout-noti.json
// ha quelli accettati con il motivo; un difetto nuovo in inglese ferma la build anche lui).
// Uso:  node strumenti/prova-lingua-layout.mjs            (tutte le lingue; serve la build in dist/)
//       LINGUE=it,de FORMATI=iphone,ipad VOLO=0 FOTO=/tmp/ll node strumenti/prova-lingua-layout.mjs
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { lanciaBrowser, PAC, RAD } from './comune.mjs';
import { DIZIONARI } from '../src/lingua/dizionari.js';
import { misuraPagina, accendiHud, PAGINE, nomePagina, sembraInglese } from './lingua-misura.mjs';

const LINGUE = (process.env.LINGUE || 'en,it,es,fr,de,ja,pt').split(',');
if (!LINGUE.includes('en')) LINGUE.unshift('en');   // il riferimento c'è sempre
const FAMIGLIE = (process.env.FORMATI || 'iphone,ipad,mac').split(',');
const VOLO = process.env.VOLO !== '0';
const MENU = process.env.MENU !== '0';   // MENU=0: solo la HUD in volo
const OUT = process.env.FOTO || '';
if (OUT) fs.mkdirSync(OUT, { recursive: true });
const FORMATI = [
  { f: 'iphone', nome: 'iphone-390x844', W: 390, H: 844, tocco: true }, { f: 'iphone', nome: 'iphone-844x390', W: 844, H: 390, tocco: true },
  { f: 'ipad', nome: 'ipad-820x1180', W: 820, H: 1180, tocco: true }, { f: 'ipad', nome: 'ipad-1180x820', W: 1180, H: 820, tocco: true },
  { f: 'mac', nome: 'mac-1440x900', W: 1440, H: 900, tocco: false },
].filter(x => FAMIGLIE.includes(x.f));

// la carriera di prova (stessa logica del gioco, con un localStorage finto)
const mem = new Map();
globalThis.localStorage = { getItem: k => (mem.has(k) ? mem.get(k) : null), setItem: (k, v) => { mem.set(k, String(v)); }, removeItem: k => { mem.delete(k); } };
const C = await import(path.join(PAC, 'src/carriera.js'));
const { VERSIONE_REGOLE } = await import(path.join(PAC, 'src/registro.js'));
C.cambiaProfilo('Prova', 'TORNY');
const carriera = (() => { const c = C.leggi(); c.aereo = 'p51'; c.punti = 9000; c.agg = Date.now(); C.sostituisci(c, true); return mem.get('aurora-pacifico:carriera'); })();
const REG = JSON.stringify({ v: VERSIONE_REGOLE, seme: 1, modalita: 'dogfight', righe: [[0, 0, 0, 10]], aereo: 'p51' });

// le tre frasi di radio più lunghe (nella lingua provata): la chat della radio sta sopra la minimappa e non deve coprire nulla
const frasiRadio = [...fs.readFileSync(path.join(PAC, 'src/radio.js'), 'utf8').matchAll(/\[\s*'([A-Z][A-Z0-9 .'-]*)'\s*,\s*('(?:[^'\\]|\\.)*'|"(?:[^"\\]|\\.)*")/g)].map(m => [m[1], (0, eval)(m[2])]);
const radioPiuLunghe = lingua => {
  const d = Object.assign({}, ...(DIZIONARI[lingua] || []));
  return frasiRadio.filter(([, f]) => !f.includes('{}')).map(([chi, f]) => [chi, f, (d[f] || f).length]).sort((a, b) => b[2] - a[2]).slice(0, 3).map(([chi, f]) => [chi, f, false]);
};
const mime = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.webp': 'image/webp', '.png': 'image/png', '.glb': 'model/gltf-binary', '.woff2': 'font/woff2', '.mp3': 'audio/mpeg', '.ogg': 'audio/ogg', '.wasm': 'application/wasm', '.webmanifest': 'application/manifest+json', '.svg': 'image/svg+xml', '.jpg': 'image/jpeg' };
const srv = http.createServer((q, r) => {
  const u = new URL(q.url, 'http://x'); let p = u.pathname;
  const json = o => { r.setHeader('content-type', 'application/json'); r.end(JSON.stringify(o)); };
  if (p === '/api/sessione.php') return json({ autenticato: true, csrf: 'tok', utente: 'davide' });
  if (p === '/api/gestione.php') {
    const az = u.searchParams.get('azione');
    if (az === 'giochi.salvataggio') return json({ dati: JSON.parse(carriera), giro: 3, aggiornato: '2026-12-16' });
    if (az === 'giochi.salva') { q.resume(); return json({ salvato: true, giro: 4 }); }
    r.statusCode = 404; return r.end();
  }
  if (!p.startsWith('/apps/aurora-squadron/pacifico/')) { r.statusCode = 404; return r.end(); }
  p = p.slice('/apps/aurora-squadron/pacifico/'.length) || 'index.html'; const f = path.join(RAD, p);
  if (!f.startsWith(RAD) || !fs.existsSync(f) || fs.statSync(f).isDirectory()) { r.statusCode = 404; return r.end(); }
  r.setHeader('content-type', mime[path.extname(f)] || 'application/octet-stream'); fs.createReadStream(f).pipe(r);
}).listen(0);
const port = srv.address().port;

const b = await lanciaBrowser({ args: ['--no-sandbox', '--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--autoplay-policy=no-user-gesture-required'] });
let errori = 0;
const trovati = {};   // lingua → Map(chiave → riga)
const tuttiMancanti = {};   // lingua → tutte le frasi viste senza traduzione (per vedere cosa resta: MANCANTI=tutte)
const senzaTraduzione = {};   // lingua → Set di frasi che sembrano inglese rimasto
const attesa = ms => new Promise(r => setTimeout(r, ms));

async function giro(lingua, tocco, formati) {
  const f0 = formati[0];
  const ctx = await b.newContext({ viewport: { width: f0.W, height: f0.H }, hasTouch: tocco, isMobile: tocco, deviceScaleFactor: 1 });
  await ctx.addInitScript(([v, r]) => {
    if (sessionStorage.getItem('pronto')) return;
    sessionStorage.setItem('pronto', '1');
    localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', r);
    localStorage.setItem('aurora-pacifico:scuola2', JSON.stringify({ fatte: [], visto: true }));   // niente invito alla scuola
  }, [carriera, REG]);
  const p = await ctx.newPage();
  p.on('pageerror', e => { console.error(`[pageerror ${lingua}]`, e.message.slice(0, 160)); errori++; });
  const t0 = Date.now();
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?lingua=${lingua}&intro=0&test=1&q=bassa&modalita=dogfight`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 180000 });
  await attesa(800);
  if (await p.evaluate(() => window.__volo.menu.aperto())) { await p.evaluate(() => window.__volo.menu.chiudi()); await attesa(300); }
  const carico = Date.now() - t0;
  const mappa = trovati[lingua] ||= new Map();
  const registra = (dove, lista) => { for (const x of lista) { const k = `${dove}|${x.tipo}|${x.k}`; if (!mappa.has(k)) mappa.set(k, { dove, ...x }); } };
  const raccogliMancanti = async () => { const set = senzaTraduzione[lingua] ||= new Set(); const tutte = await p.evaluate(() => window.__lingua?.mancanti() || []); for (const m of tutte) if (!tutte.some(x => x.length > m.length && x.startsWith(m))) (tuttiMancanti[lingua] ||= new Set()).add(m);
    for (const m of tutte) if (sembraInglese(m) && !tutte.some(x => x.length > m.length && x.startsWith(m))) set.add(m); };   // i pezzi che la radio batte a macchina non contano
  for (const f of MENU ? formati : []) {
    await p.setViewportSize({ width: f.W, height: f.H }); await attesa(350);
    for (const pg of PAGINE) {
      await p.evaluate(([pag, o]) => { if (!pag || pag === 'menu') { window.__volo.menu.chiudi(); return; } window.__volo.menu.apri(pag, o || {}); }, pg);
      await attesa(250);
      const nome = nomePagina(pg);
      registra(`${f.nome} ${nome}`, await p.evaluate(misuraPagina));
      await raccogliMancanti();
      if (OUT && lingua !== 'en' && process.env.FOTO_TUTTE) await p.screenshot({ path: `${OUT}/${lingua}-${f.nome}-${nome.replace(':', '-')}.png` });
    }
  }
  let volo = 0;
  if (VOLO) {
    await p.evaluate(() => window.__volo.menu.chiudi()); await attesa(200);
    await p.evaluate(() => window.__volo.vaiMissione('convoy'));
    await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 180000 });
    if (!tocco) for (let i = 0; i < 3; i++) { await attesa(500); if (!(await p.$('#clicca:not([hidden])'))) break; await p.mouse.click(f0.W / 2, f0.H / 2); }
    await attesa(5000);   // un po' di volo: contatori, radio, scritte
    await p.evaluate(el => window.__volo.radio(el), radioPiuLunghe(lingua));
    await p.evaluate(accendiHud);
    for (const f of formati) {
      await p.evaluate(() => document.fullscreenElement && document.exitFullscreen().catch(() => {}));   // il volo su tocco può essere a schermo intero: così non si può cambiare la misura
      await p.setViewportSize({ width: f.W, height: f.H }); await attesa(500);
      registra(`${f.nome} volo`, await p.evaluate(misuraPagina)); volo++; await raccogliMancanti();
      if (OUT && process.env.FOTO_TUTTE) await p.screenshot({ path: `${OUT}/${lingua}-${f.nome}-volo.png` });
    }
  }
  if (VOLO) {
    // la pausa (il menu sopra il volo), poi la fine della missione: epilogo e debriefing con i dati veri
    const misuraTutti = async nome => {
      for (const f of formati) {
        await p.evaluate(() => document.fullscreenElement && document.exitFullscreen().catch(() => {}));
        await p.setViewportSize({ width: f.W, height: f.H }); await attesa(450);
        registra(`${f.nome} ${nome}`, await p.evaluate(misuraPagina)); await raccogliMancanti();
        if (OUT && process.env.FOTO_TUTTE) await p.screenshot({ path: `${OUT}/${lingua}-${f.nome}-${nome}.png` });
      }
    };
    await p.keyboard.press('KeyP'); await attesa(900);
    await misuraTutti('pausa');
    await p.evaluate(() => document.getElementById('vai').click()); await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 30000 }).catch(() => { console.error(`[${lingua}] non riprende dopo la pausa`); errori++; });
    await attesa(600);
    await p.evaluate(() => { const s = window.__volo.partita(); s.esito = 1; s.finitoAl = s.passo; s.eventi.push('finito'); });   // missione vinta: la chiude come la simulazione
    await p.waitForFunction(() => window.__volo.epilogo(), null, { timeout: 60000 }).catch(() => { console.error(`[${lingua}] l'epilogo non è partito`); errori++; });
    await attesa(3200);
    registra(`${formati.at(-1).nome} epilogo`, await p.evaluate(misuraPagina)); await raccogliMancanti();
    await p.waitForFunction(() => !window.__volo.epilogo() && document.getElementById('foglio').dataset.pagina === 'debriefing' && !document.getElementById('foglio').hidden, null, { timeout: 60000 }).catch(() => { console.error(`[${lingua}] il debriefing non è arrivato`); errori++; });
    await attesa(3000);
    await misuraTutti('debriefing');
  }
  await ctx.close();
  console.log(`  ${lingua} ${tocco ? 'tocco' : 'mouse'}: caricato in ${(carico / 1000).toFixed(0)} s, ${formati.length} formati, ${PAGINE.length} pagine${volo ? ' + volo' : ''}, totale ${((Date.now() - t0) / 1000).toFixed(0)} s`);
}

for (const l of LINGUE) {
  const tocco = FORMATI.filter(f => f.tocco), mouse = FORMATI.filter(f => !f.tocco);
  if (tocco.length) await giro(l, true, tocco);
  if (mouse.length) await giro(l, false, mouse);
}
await b.close(); srv.close();

// ---- il confronto con l'inglese ----
const noti = fs.existsSync(path.join(import.meta.dirname, 'lingua-layout-noti.json')) ? JSON.parse(fs.readFileSync(path.join(import.meta.dirname, 'lingua-layout-noti.json'), 'utf8')) : { en: [], tutte: [] };
const accettato = (lingua, k) => [...(noti.tutte || []), ...(noti[lingua] || [])].some(n => k.startsWith(n.k) || k.includes(n.k));
const en = trovati.en || new Map();
console.log(`\nInglese (riferimento): ${en.size} difetti`);
const enNuovi = [...en].filter(([k]) => !accettato('en', k));
for (const [, x] of enNuovi.slice(0, 60)) console.log(`  [en] ${x.dove} | ${x.tipo} | ${x.k} | ${x.v}`);
if (enNuovi.length) { console.log(`  ${enNuovi.length} difetti in inglese non accettati`); errori += enNuovi.length; }
const chiaveSenzaDove = (k, x) => `${x.dove}|${x.tipo}|${x.k}`;
for (const l of LINGUE) {
  if (l === 'en') continue;
  const mappa = trovati[l] || new Map();
  const nuovi = [...mappa].filter(([k, x]) => !en.has(chiaveSenzaDove(k, x)) && !accettato(l, k));
  console.log(`${nuovi.length ? 'NO  ' : 'ok  '} ${l}: ${nuovi.length} difetti che in inglese non ci sono (${mappa.size} in tutto)`);
  for (const [, x] of nuovi.slice(0, 80)) console.log(`     ${x.dove} | ${x.tipo} | ${x.k} | ${x.v}`);
  errori += nuovi.length;
}
if (process.env.MANCANTI === 'tutte') for (const l of LINGUE) { if (l !== 'en') console.log(`\n== ${l}: tutte le frasi viste senza traduzione ==\n` + [...(tuttiMancanti[l] || [])].sort().map(x => JSON.stringify(x)).join('\n')); }
for (const l of LINGUE) {
  if (l === 'en') continue;
  const m = [...(senzaTraduzione[l] || [])].filter(x => !(noti.inglese || []).includes(x));
  if (m.length) { console.log(`NO   ${l}: ${m.length} frasi rimaste in inglese`); m.slice(0, 40).forEach(x => console.log(`     ${JSON.stringify(x)}`)); errori += m.length; }
}
if (OUT) fs.writeFileSync(path.join(OUT, 'layout.json'), JSON.stringify(Object.fromEntries(Object.entries(trovati).map(([l, m]) => [l, [...m.values()]])), null, 1));
console.log(errori ? `${errori} problemi` : 'tutto a posto');
process.exit(errori ? 1 : 0);
