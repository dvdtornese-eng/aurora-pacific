// Prova nel browser del cinegiornale di fine operazione (rientrato il 18/12). Si compila il gioco, poi:  FOTO=/tmp/cg node strumenti/prova-cinegiornale.mjs
// (SOLO=verticale|orizzontale|pc; LINGUA=it per vederlo tradotto). Si finisce la prima operazione vincendo l'ultima missione con due voli ricordati: partono il velo
// in bianco e nero, le schede di titolo e la voce a schermo, SKIP lo chiude e il debriefing arriva dopo; sul Mac il giro è intero. Foto in FOTO. Playwright: $PLAYWRIGHT.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = req(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const OUT = process.env.FOTO || '/tmp/interfaccia'; fs.mkdirSync(OUT, { recursive: true });

// la carriera di prova (stessa logica del gioco, con un localStorage finto), una per aereo
const mem = new Map();
globalThis.localStorage = { getItem: k => (mem.has(k) ? mem.get(k) : null), setItem: (k, v) => { mem.set(k, String(v)); }, removeItem: k => { mem.delete(k); } };
const C = await import(path.join(PAC, 'src/carriera.js'));
const { VERSIONE_REGOLE } = await import(path.join(PAC, 'src/registro.js'));
const { AEREI_GIOCO } = await import(path.join(PAC, 'src/aerei/index.js'));
const { MISSIONI } = await import(path.join(PAC, 'src/sim/missioni.js'));
C.cambiaProfilo('Prova', 'TORNY');
// la carriera di prova: le prime due isole prese (20 missioni a una stella), la terza a metà, un po' di pressione dove si è perso tempo.
// Lo stesso avanzamento sta nei due lati (americano e giapponese), come una carriera giocata da entrambe le parti.
const carrieraDi = (id, persa = false) => {
  const c = C.leggi(); c.lato = 'usa';
  const fatta = { stelle: [1, 1, 0], volte: 1, riuscite: 1, tempo: 120, sfide: [0, 0] };
  const prese = MISSIONI.filter(m => m.capitolo <= 2 || (m.capitolo === 3 && MISSIONI.filter(x => x.capitolo === 3).indexOf(m) < 9));
  c.missioni = Object.fromEntries(prese.map(m => [m.id, { ...fatta }]));
  c.altro = { missioni: Object.fromEntries(prese.slice(0, 14).map(m => [m.id, { ...fatta }])), fronte: { pen: [0, 12, 0, 0, 0, 0, 0, 0, 0, 0] } };
  c.fronte = { pen: [persa ? 45 : 0, 0, 6, 0, 0, 0, 0, 0, 0, 0] };
  c.aereo = id; c.punti = 9000; c.agg = Date.now(); C.sostituisci(c, true); return mem.get('aurora-pacifico:carriera');
};
const REG = JSON.stringify({ v: VERSIONE_REGOLE, seme: 1, modalita: 'dogfight', righe: [[0, 0, 0, 10]], aereo: 'p51' });

const mime = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.webp': 'image/webp', '.png': 'image/png', '.glb': 'model/gltf-binary', '.woff2': 'font/woff2', '.mp3': 'audio/mpeg', '.ogg': 'audio/ogg', '.wasm': 'application/wasm', '.webmanifest': 'application/manifest+json' };
let carrieraServita = carrieraDi('p51');
const srv = http.createServer((q, r) => {
  const u = new URL(q.url, 'http://x'); let p = u.pathname;
  const json = o => { r.setHeader('content-type', 'application/json'); r.end(JSON.stringify(o)); };
  if (p === '/api/sessione.php') return json({ autenticato: true, csrf: 'tok', utente: 'davide' });
  if (p === '/api/gestione.php') {
    const az = u.searchParams.get('azione');
    if (az === 'giochi.salvataggio') return json({ dati: JSON.parse(carrieraServita), giro: 3, aggiornato: '2026-12-16' });
    if (az === 'giochi.salva') { q.resume(); return json({ salvato: true, giro: 4 }); }
    r.statusCode = 404; return r.end();
  }
  if (!p.startsWith('/apps/aurora-squadron/pacifico/')) { r.statusCode = 404; return r.end(); }
  p = p.slice('/apps/aurora-squadron/pacifico/'.length) || 'index.html'; const f = path.join(RAD, p);
  if (!f.startsWith(RAD) || !fs.existsSync(f) || fs.statSync(f).isDirectory()) { r.statusCode = 404; return r.end(); }
  r.setHeader('content-type', mime[path.extname(f)] || 'application/octet-stream'); fs.createReadStream(f).pipe(r);
}).listen(0);
const port = srv.address().port;



async function apri(W, H, tocco, aereo, modalita = 'dogfight', hangar = null, persa = false) {
  carrieraServita = carrieraDi(aereo, persa); const vera = carrieraServita;
  const ctx = await b.newContext({ viewport: { width: W, height: H }, hasTouch: tocco, isMobile: tocco, deviceScaleFactor: 1 });
  await ctx.addInitScript(([v, r, h]) => {
    if (sessionStorage.getItem('pronto')) return;   // solo alla prima apertura: le scelte dell'hangar devono restare
    sessionStorage.setItem('pronto', '1');
    localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', r);
    if (h) localStorage.setItem('aurora-pacifico:hangar', h);
    localStorage.setItem('aurora-pacifico:scuola2', JSON.stringify({ fatte: [], visto: true }));   // niente invito alla scuola
  }, [vera, REG, hangar && JSON.stringify(hangar)]);
  const p = await ctx.newPage();
  p.on('pageerror', e => { console.error('[pageerror]', e.message); errori++; });
  p.on('console', m => { if (m.type() === 'error') console.error('[console.error]', m.text().slice(0, 160)); });
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&q=bassa&modalita=${modalita}${process.env.LINGUA ? `&lingua=${process.env.LINGUA}` : ""}`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 120000 });
  await p.waitForTimeout(1500);
  if (await p.evaluate(() => window.__volo.menu.aperto())) { await p.evaluate(() => window.__volo.menu.chiudi()); await p.waitForTimeout(500); }   // l'invito alla scuola
  if (LING) base.set(p, new Set(await p.evaluate(() => window.__lingua.mancanti())));
  return p;
}


const LING = process.env.LINGUA || '', AEREO = process.env.AEREO || 'p51', GIAP = ['a6m', 'jfight'].includes(AEREO); const base = new WeakMap();   // AEREO=a6m: il cinegiornale della Marina imperiale
const OP = 1, ULTIMA = MISSIONI.filter(m => m.operazione === OP).at(-1).id;
const volo = () => ({ v: VERSIONE_REGOLE, seme: 1, modalita: 'dogfight', righe: [[0, 0, 0, 4000]], passi: 4000, aereo: 'p51', momenti: [[900, 1], [1500, 4], [2400, 2], [3300, 3]] });
const ricordati = JSON.stringify({ [OP]: [{ id: 'm1', nome: 'FIRST STRIKE', reg: volo() }, { id: 'm2', nome: 'SECOND WAVE', reg: volo() }] });
const FORMATI = [['verticale-390x844', 390, 844, true], ['orizzontale-844x390', 844, 390, true], ['pc-1280x720', 1280, 720, false]].filter(f => !process.env.SOLO || f[0].startsWith(process.env.SOLO));
const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--autoplay-policy=no-user-gesture-required'] });
let errori = 0;
const prova = (nome, ok, dettaglio = '') => { console.log(`${ok ? 'ok  ' : 'NO  '} ${nome}${dettaglio ? '  ' + dettaglio : ''}`); if (!ok) errori++; };
const stato = p => p.evaluate(() => {
  const g = id => document.getElementById(id), s = g('cg-scheda'), v = g('cg-voce');
  return { vis: !g('cinegiornale').hidden, body: document.body.classList.contains('cinegiornale'), scheda: !s.hidden, r1: g('cg-riga1').textContent, r2: g('cg-riga2').textContent, r3: g('cg-riga3').textContent,
    voce: v.hidden ? '' : v.textContent, grigio: /grayscale/.test(getComputedStyle(g('mondo')).filter), modo: window.__volo.modo(), consiglio: /to steer|red marker|in the ring|finish the rest|Bomb run|Rockets fly straight|Head for the carrier/.test(g('radio').textContent) };   // (18/12) i consigli li dice la radio
});
// l'operazione I è vinta con l'ultima missione: si arriva fino al cinegiornale col volo vero, poi si conta quel che si vede
async function giro(nome, W, H, tocco, salta) {
  console.log(`--- ${nome} ${salta ? '(SKIP)' : '(giro intero)'}`);
  const p = await apri(W, H, tocco, AEREO);
  await p.evaluate(v => localStorage.setItem('aurora-pacifico:cinegiornale', v), ricordati);
  await p.evaluate(id => window.__volo.vaiMissione(id), ULTIMA);
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 120000 });
  await p.waitForTimeout(2500);
  await p.evaluate(() => { const s = window.__volo.partita(); s.esito = 1; s.finitoAl = s.passo; });
  await p.waitForFunction(() => !document.getElementById('cinegiornale').hidden, null, { timeout: 90000 });
  const schede = new Set(); let foto = 0, voce = '', grigio = false, consiglio = false, giri = 0, marca = '';
  for (let i = 0; i < 240; i++) {
    const c = await stato(p); if (!c.vis) break;
    giri++; if (c.scheda) schede.add(`${c.r1}|${c.r2}|${c.r3}`);
    if (c.voce && c.voce.length > 12) { voce = c.voce; marca = await p.evaluate(() => document.getElementById('cg-marca').textContent); }
    if (c.consiglio) consiglio = true;
    if (c.body && !c.scheda && !grigio) grigio = c.grigio;
    if (c.scheda && foto === 0) { await p.screenshot({ path: `${OUT}/${nome}-1-titolo.png` }); foto = 1; }
    if (c.voce.length > 24 && foto === 1) { await p.screenshot({ path: `${OUT}/${nome}-2-voce.png` }); foto = 2; }
    if (salta && (foto === 2 || i === 80)) { if (tocco) await p.tap('#cg-salta'); else await p.click('#cg-salta'); }   // si salta in mezzo alle riprese, con la voce a schermo
    await p.waitForTimeout(500);
  }
  const lista = [...schede];
  console.log('schede:', lista.join(' ¦ '));
  prova(`${nome}: la prima scheda presenta l'operazione`, lista.length > 0 && (LING ? !/presents/.test(lista[0]) : (GIAP ? /Imperial Navy News presents\|Operation I\|/ : /Aurora News presents\|Operation I\|/).test(lista[0])), lista[0] || '');
  if (!salta) {
    prova(`${nome}: una scheda per ogni missione ricordata`, LING ? lista.length >= 4 : lista.filter(x => /FIRST STRIKE|SECOND WAVE/.test(x)).length === 2, '');
    prova(`${nome}: la scheda finale chiude l'operazione`, LING ? lista.length >= 4 : lista.some(x => /Operation I complete\|/.test(x)));
    prova(`${nome}: la voce fuori campo compare a schermo`, voce.length > 12, voce);
    if (LING) prova(`${nome}: la voce fuori campo è già tradotta (frase intera, non a pezzi)`, !/^(Another|The |One less|A Japanese|Her guns|A close|Too close|An American)/.test(voce), voce);
    prova(`${nome}: le riprese sono in bianco e nero`, grigio);
    prova(`${nome}: la marca in alto è quella del lato`, marca === (LING ? marca : GIAP ? 'IMPERIAL NAVY NEWS' : 'AURORA NEWS') && marca.length > 3, marca);
  }
  prova(`${nome}: i consigli del volo tacciono durante il cinegiornale`, !consiglio);
  await p.waitForFunction(() => document.getElementById('cinegiornale').hidden, null, { timeout: 8000 }).catch(() => {});
  await p.waitForTimeout(1800);
  const fine = await p.evaluate(() => ({ vis: !document.getElementById('cinegiornale').hidden, body: document.body.classList.contains('cinegiornale'), modo: window.__volo.modo(), deb: !!document.querySelector('#schermo .debriefing, #debriefing, .m-debriefing, .d-fronte') }));
  prova(`${nome}: finito: velo chiuso, classe tolta, si è nel menu di fine volo`, !fine.vis && !fine.body && fine.modo === 'fine', JSON.stringify(fine));
  await p.screenshot({ path: `${OUT}/${nome}-3-dopo.png` });
  // il comandante del debriefing parla (la frase si batte a macchina, già tradotta) e sta dentro lo schermo
  await p.waitForFunction(() => (document.querySelector('.cmd-testo')?.textContent || '').length > 30, null, { timeout: 25000 }).catch(() => {});
  const cmd = await p.evaluate(() => { const t = document.querySelector('.cmd-testo'), r = document.querySelector('.cmd-ritratto'), q = r?.getBoundingClientRect(); return { testo: t?.textContent || '', ritratto: !!r, dentro: !!q && q.left >= 0 && q.right <= innerWidth, largo: document.documentElement.scrollWidth <= innerWidth + 1 }; });
  prova(`${nome}: il comandante ha il ritratto e la sua frase`, cmd.ritratto && cmd.testo.length > 30, cmd.testo.slice(0, 70));
  prova(`${nome}: il ritratto del comandante sta dentro lo schermo, la pagina non scorre di lato`, cmd.dentro && cmd.largo);
  if (LING) prova(`${nome}: la frase del comandante è già tradotta`, !/^(Well|Nice|Good work|Tough|A hard|Excellent|Rest|Eat|The Emperor)/.test(cmd.testo), cmd.testo.slice(0, 50));
  await p.waitForTimeout(2500); await p.screenshot({ path: `${OUT}/${nome}-4-comandante.png` });
  await p.context().close();
}
for (const [nome, W, H, tocco] of FORMATI) await giro(nome, W, H, tocco, tocco);   // sul telefono si prova SKIP (il giro intero è lo stesso codice), sul Mac l'intero
await b.close(); srv.close();
console.log(errori ? `${errori} NO` : 'tutto ok');
process.exit(errori ? 1 : 0);
