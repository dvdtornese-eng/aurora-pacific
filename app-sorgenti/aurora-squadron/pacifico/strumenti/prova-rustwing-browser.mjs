// Prova nel browser del RUSTWING RELIC su tutti i dispositivi (18/12, Icaro): l'hangar con l'aereo scelto e, in volo, le sei visuali
// (dietro, cabina, dorso, ala, muso, coda) con il carrello su e giù. Foto in $FOTO (di base la cartella temporanea del sistema).
//   npx vite build --config app-sorgenti/aurora-squadron/pacifico/vite.config.js      (prima si compila il gioco)
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-rustwing-browser.mjs [iphone|ipad|desktop] [AEREO=rustwing]
// Chromium con il profilo del dispositivo (strumenti/comune.mjs: DISPOSITIVI, motoriProva): WebKit nel cloud non c'è, [DA VERIFICARE su Safari].
// Modello: prova-atterraggio-browser.mjs (sito finto con l'accesso fatto, carriera di prova col localStorage finto).
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { PAC, RAD, cartellaFoto, DISPOSITIVI, motoriProva } from './comune.mjs';

const famiglia = process.argv[2] && !process.argv[2].includes('=') ? process.argv[2] : null;
const AEREO = (process.argv.find(a => a.startsWith('AEREO=')) || '').slice(6) || process.env.AEREO || 'rustwing';
const OUT = cartellaFoto('rustwing-dispositivi');

const mem = new Map();
globalThis.localStorage = { getItem: k => (mem.has(k) ? mem.get(k) : null), setItem: (k, v) => { mem.set(k, String(v)); }, removeItem: k => { mem.delete(k); } };
const C = await import(path.join(PAC, 'src/carriera.js'));
const { VERSIONE_REGOLE } = await import(path.join(PAC, 'src/registro.js'));
const { MODELLO_GREGARIO } = await import(path.join(PAC, 'src/lato.js'));
C.cambiaProfilo('Prova', 'TORNY');
const carrieraDi = id => { const c = C.leggi(); c.aereo = id; c.punti = 20000; c.agg = Date.now(); C.sostituisci(c, true); return mem.get('aurora-pacifico:carriera'); };
const REG = JSON.stringify({ v: VERSIONE_REGOLE, seme: 1, modalita: 'dogfight', righe: [[0, 0, 0, 10]], aereo: 'p51' });

const mime = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.webp': 'image/webp', '.png': 'image/png', '.glb': 'model/gltf-binary', '.woff2': 'font/woff2', '.mp3': 'audio/mpeg', '.ogg': 'audio/ogg', '.webmanifest': 'application/manifest+json', '.svg': 'image/svg+xml', '.wasm': 'application/wasm' };
const carriera = carrieraDi(AEREO);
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

let errori = 0;
const ok = (c, si, d) => { console.log(`${si ? 'ok  ' : 'NO  '} ${c}${d ? '  ' + d : ''}`); if (!si) errori++; };
const motori = await motoriProva();
console.log('motori:', motori.map(m => m.nome).join(', '), motori.some(m => m.nome === 'webkit') ? '' : ' (WebKit non c\'è: [DA VERIFICARE su Safari])');
const { browser, nome: motore } = { browser: motori[0].browser, nome: motori[0].nome };

for (const d of DISPOSITIVI.filter(d => !famiglia || d.famiglia === famiglia)) {
  console.log(`--- ${d.nome} ${d.W}x${d.H} (${motore})`);
  const ctx = await browser.newContext({ viewport: { width: d.W, height: d.H }, hasTouch: d.tocco, isMobile: d.tocco, deviceScaleFactor: 1, userAgent: d.ua });
  await ctx.addInitScript(([v, r]) => {
    localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', r); localStorage.setItem('aurora-pacifico:scuola2', JSON.stringify({ fatte: [], visto: true }));
  }, [carriera, REG]);
  const p = await ctx.newPage();
  const messaggi = [];
  p.on('pageerror', e => { console.error('[pageerror]', e.message); messaggi.push(e.message); });
  p.on('console', m => { if (m.type() === 'error') { console.error('[console.error]', m.text().slice(0, 160)); messaggi.push(m.text()); } });
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&test=1&q=bassa&modalita=dogfight&debug`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 180000 });
  await p.waitForTimeout(1500);
  if (await p.evaluate(() => window.__volo.menu.aperto())) { await p.evaluate(() => window.__volo.menu.chiudi()); await p.waitForTimeout(500); }
  // 1. l'hangar con l'aereo scelto
  await p.evaluate(() => window.__volo.menu.apriGarage ? window.__volo.menu.apriGarage({ tipo: 'menu' }) : document.querySelector('[data-garage="menu"]').click());
  await p.waitForTimeout(2500);
  // l'invito alla scuola può arrivare sopra l'hangar: si chiude con «NOT NOW» (il foglio, non l'hangar)
  const non = await p.$('#foglio:not([hidden]) button:has-text("NOT NOW")');
  if (non) { await non.click(); await p.waitForTimeout(800); }
  await p.screenshot({ path: `${OUT}/${d.nome}-1-hangar.png` });
  ok(`${d.nome}: l'hangar si apre col ${AEREO}`, await p.evaluate(a => (document.body.textContent || '').includes('RUSTWING') || a !== 'rustwing', AEREO));
  await p.evaluate(() => window.__volo.menu.chiudi && window.__volo.menu.chiudi()); await p.waitForTimeout(600);
  // 2. in volo
  await p.click('#vai').catch(async () => { await p.evaluate(() => document.getElementById('vai').click()); });
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 180000 });
  if (!d.tocco) { for (let i = 0; i < 3; i++) { await p.waitForTimeout(600); const v = await p.$('#clicca:not([hidden])'); if (!v) break; await p.mouse.click(d.W / 2, d.H / 2); } }
  await p.waitForTimeout(2500);
  ok(`${d.nome}: l'aereo in volo è il ${AEREO}`, await p.evaluate(a => window.__volo.partita().aereo === a, AEREO));
  for (const v of ['dietro', 'cabina', 'dorso', 'ala', 'muso', 'coda']) {
    await p.evaluate(vv => window.__volo.impostaVisuale(vv), v); await p.waitForTimeout(1800);
    await p.screenshot({ path: `${OUT}/${d.nome}-2-${v}.png` });
  }
  // il carrello giù, dietro e dall'ala
  await p.evaluate(() => { const s = window.__volo.partita(); s.carrelloMan = 1; s.carrello = 1; });
  for (const v of ['dietro', 'ala']) {
    await p.evaluate(vv => window.__volo.impostaVisuale(vv), v); await p.waitForTimeout(2200);
    await p.screenshot({ path: `${OUT}/${d.nome}-3-carrello-${v}.png` });
  }
  // il gregario (battaglia, aereo-rustwing.glb): uno stormo amico messo davanti al giocatore, un po' a sinistra e sopra, visto dalla camera dietro e dalla cabina
  await p.evaluate(([m]) => {
    const s = window.__volo.partita(); s.carrelloMan = 0; s.carrello = 0;
    const dx = s.dir[0], dz = s.dir[2], l = Math.hypot(dx, dz) || 1, fx = dx / l, fz = dz / l;
    const x = s.pos[0] + fx * 30 - fz * 9, z = s.pos[2] + fz * 30 + fx * 9, y = s.pos[1] + 3;
    s.stormo.push({ id: s.prossimoStormo++, squadra: 1, m, ruolo: 0, x, y, z, ox: x, oy: y, oz: z, fx, fy: 0, fz, vel: s.vel, bancata: 0, salute: 100, saluteMax: 100, scudo: 0, scudoMax: 0,
      vivo: 1, bersaglio: -1, prossimo: 0, obiettivo: 0, lato: 1, colpitoAl: -1, sciolta: 0, gregario: 1, posto: 0, missione: 1, raffica: 0 });
  }, [Number(process.env.GREG ?? MODELLO_GREGARIO[AEREO])]);
  for (const [v, avanti, lato, su] of [['dietro', 16, -10, 2], ['cabina', 45, -6, 3]]) {
    await p.evaluate(vv => window.__volo.impostaVisuale(vv), v); await p.waitForTimeout(1000);
    // lo si rimette vicino un attimo prima della foto: l'IA lo manda per conto suo
    await p.evaluate(([avanti, lato, su]) => { const s = window.__volo.partita(), a = s.stormo.find(q => q.gregario); if (!a) return; const dx = s.dir[0], dz = s.dir[2], l = Math.hypot(dx, dz) || 1, fx = dx / l, fz = dz / l;
      a.x = a.ox = s.pos[0] + fx * avanti - fz * lato * -1; a.z = a.oz = s.pos[2] + fz * avanti + fx * lato * -1; a.y = a.oy = s.pos[1] + su; a.fx = fx; a.fz = fz; a.vel = s.vel; }, [avanti, lato, su]);
    await p.waitForTimeout(250);
    console.log('  stormo:', JSON.stringify(await p.evaluate(() => { const s = window.__volo.partita(); return { n: s.stormo.length, g: s.stormo.filter(a => a.gregario).map(a => ({ m: a.m, vivo: a.vivo, d: Math.round(Math.hypot(a.x - s.pos[0], a.y - s.pos[1], a.z - s.pos[2])) })) }; })));
    if (process.env.DEPURA) console.log('  istanze:', JSON.stringify(await p.evaluate(() => { const o = []; window.__scena.scena.traverse(m => { if (m.isInstancedMesh && m.count > 0 && m.visible) o.push([m.count, m.geometry.index ? m.geometry.index.count / 3 : 0]); }); const s = window.__volo.partita(); return { istanze: o.slice(0, 12), pos: s.pos.map(Math.round), dir: s.dir.map(q => +q.toFixed(2)), g: s.stormo.map(a => [Math.round(a.x), Math.round(a.y), Math.round(a.z), a.fx, a.fy, a.fz, a.ox === a.x]) }; })));
    await p.screenshot({ path: `${OUT}/${d.nome}-4-gregario-${v}.png` });
  }
  ok(`${d.nome}: nessun errore nella pagina`, messaggi.length === 0, messaggi.slice(0, 2).join(' | '));
  await ctx.close();
}
for (const m of motori) await m.browser.close();
srv.close();
console.log(`foto in ${OUT}`);
console.log(errori ? `\n${errori} controlli falliti` : '\ntutto ok');
process.exit(errori ? 1 : 0);
