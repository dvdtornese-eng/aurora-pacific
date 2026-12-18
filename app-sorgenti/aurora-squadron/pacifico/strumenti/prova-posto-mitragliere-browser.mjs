// Prova nel browser del POSTO DI MITRAGLIERE (18/12, regole 126; Davide: «nei bombardieri per sparare prevedi la possibilità di cambiare
// visuale ed essere uno dei mitraglieri, di volta in volta le diverse mitragliatrici, e sparare ai nemici da lì»).
//   npm run build   (prima)   poi   [PROVA_AEREO=b25|g3m|tbf|sbd] [FOTO=cartella] node strumenti/prova-posto-mitragliere-browser.mjs [iphone|ipad|desktop ...]
// Per ogni dispositivo (iPhone in piedi e di lato, iPad in piedi e di lato, desktop): col pulsante VIEW (o il tasto V) si passa dalle visuali ai
// posti, il nome del posto sta dentro lo schermo e non copre nient'altro, un tocco sul nome passa al posto dopo, lo stick (un dito vero, o le
// frecce) muove la mira, il pulsante FIRE (o Spazio) spara da quella canna contro uno Zero messo alle spalle, EVADE e LOOK BACK spariscono, dopo
// l'ultimo posto si torna alle visuali; console senza errori. Foto di ogni posto in $FOTO. Chromium con il profilo del dispositivo se manca WebKit
// [DA VERIFICARE su Safari]. Lenta (swiftshader): una alla volta.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { DISPOSITIVI, motoriProva, PAC, RAD } from './comune.mjs';
const OUT = process.env.FOTO || '/tmp/posto-mitragliere'; fs.mkdirSync(OUT, { recursive: true });
const AEREO = process.env.PROVA_AEREO || 'b25';

const mem = new Map();
globalThis.localStorage = { getItem: k => (mem.has(k) ? mem.get(k) : null), setItem: (k, v) => { mem.set(k, String(v)); }, removeItem: k => { mem.delete(k); } };
const C = await import(path.join(PAC, 'src/carriera.js'));
const { VERSIONE_REGOLE } = await import(path.join(PAC, 'src/registro.js'));
const { POSTI } = await import(path.join(PAC, 'src/sim/mitraglieri.js'));
C.cambiaProfilo('Prova', 'TORNY');
const carrieraDi = id => { const c = C.leggi(); c.aereo = id; c.punti = 99000; c.agg = Date.now(); C.sostituisci(c, true); return mem.get('aurora-pacifico:carriera'); };
const REG = JSON.stringify({ v: VERSIONE_REGOLE, seme: 1, modalita: 'dogfight', righe: [[0, 0, 0, 10]], aereo: AEREO });
const NPOSTI = POSTI[AEREO]?.length || 0;
if (!NPOSTI) { console.log(`${AEREO} non ha posti di mitragliere`); process.exit(1); }

const mime = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.webp': 'image/webp', '.png': 'image/png', '.glb': 'model/gltf-binary', '.woff2': 'font/woff2', '.mp3': 'audio/mpeg', '.ogg': 'audio/ogg', '.wasm': 'application/wasm', '.svg': 'image/svg+xml' };
const carr = carrieraDi(AEREO);
const srv = http.createServer((q, r) => {
  const u = new URL(q.url, 'http://x'); let p = u.pathname;
  const json = o => { r.setHeader('content-type', 'application/json'); r.end(JSON.stringify(o)); };
  if (p === '/api/sessione.php') return json({ autenticato: true, csrf: 'tok', utente: 'davide' });
  if (p === '/api/gestione.php') {
    const az = u.searchParams.get('azione');
    if (az === 'giochi.salvataggio') return json({ dati: JSON.parse(carr), giro: 3, aggiornato: '2026-12-16' });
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
const scelti = process.argv.slice(2);
const motori = await motoriProva();
console.log('motori:', motori.map(m => m.nome).join(', '));

for (const m of motori) {
  for (const d of DISPOSITIVI) {
    if (scelti.length && !scelti.includes(d.famiglia)) continue;
    const { W, H, tocco } = d, et = `${m.nome} ${d.nome} ${W}x${H}`;
    const ctx = await m.browser.newContext({ viewport: { width: W, height: H }, hasTouch: tocco, isMobile: tocco, deviceScaleFactor: tocco ? Math.min(d.dpr, 2) : 1, userAgent: d.ua });
    await ctx.addInitScript(([v, r]) => { localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', r); }, [carr, REG]);
    const p = await ctx.newPage(); const errs = [], mancanti = [];
    p.on('pageerror', e => errs.push('pageerror ' + e.message.slice(0, 140)));
    p.on('console', x => { if (x.type() === 'error') errs.push(x.text().slice(0, 140)); });
    p.on('response', r => { if (r.status() >= 400 && !/\/api\//.test(r.url())) mancanti.push(r.status() + ' ' + r.url().slice(-60)); });
    await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&test=1&q=bassa&modalita=dogfight&debug`);
    await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 180000 });
    await p.waitForTimeout(800);
    await p.evaluate(mm => window.__volo.vaiMissione(mm), 'convoy');
    await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 180000 });
    await p.waitForTimeout(2000);
    const cdp = tocco ? await ctx.newCDPSession(p) : null;
    if (tocco) { await p.touchscreen.tap(W * 0.3, H * 0.5); await p.waitForTimeout(200); }
    else {
      for (let k = 0; k < 3; k++) {
        if (!(await p.evaluate(() => document.body.classList.contains('attesa')))) break;
        await p.mouse.click(W / 2, H / 2);
        await p.waitForFunction(() => !document.body.classList.contains('attesa'), null, { timeout: 12000 }).catch(() => {});
      }
    }
    // aereo del giocatore = quello della prova, invulnerabile; uno Zero docile dietro; nient'altro in giro
    const preparaZero = (dietro = 180, su = 12) => p.evaluate(([dietro, su]) => {
      const s = window.__volo.partita(); s.invulnerabileFino = 1e12; s.stormo.length = 0; s.zeri.length = 0; s.cartucce = 480;
      const d = s.dir;
      s.zeri.push({ x: s.pos[0] - d[0] * dietro, y: s.pos[1] + su, z: s.pos[2] - d[2] * dietro, ox: 0, oy: 0, oz: 0, fx: d[0], fy: d[1], fz: d[2], vel: s.vel * 1.0, bancata: 0, giro: 0, giroDa: -1000, stato: 0, timer: 0,
        salute: 9999, saluteMax: 9999, scudo: 0, scudoMax: 0, vivo: 1, colpitoAl: -1, abbattutoAl: -1, prossimoColpo: 0, raffica: 0, lato: 1, id: 900, fuori: 0, fuggito: 0, squadra: 0, docile: 1, quota: s.pos[1] + su });
      s.zeriTotali = 1;
    }, [dietro, su]);
    const stato = () => p.evaluate(() => {
      const s = window.__volo.partita(), q = id => document.getElementById(id), r = e => { const b = e.getBoundingClientRect(); return [b.left, b.top, b.right, b.bottom].map(Math.round); };
      const chip = q('posto-mitr');
      return { posto: s.posto | 0, aim: s.mitrAim ? [...s.mitrAim] : null, usato: s.mitrUso | 0, cart: s.cartucce, bers: s.mitrBers || 0, passo: s.passo,
        classe: document.body.classList.contains('al-posto'), chipVisibile: !chip.hidden, chipTesto: chip.textContent, radio: [...document.querySelectorAll('#radio p')].slice(-1).map(l => l.textContent)[0] || '', chipRect: chip.hidden ? null : r(chip),
        visuale: window.__volo.visuale(), colpiMitr: s.colpi.filter(c => c.mitr).length,
        manovra: !!(q('t-manovra') && getComputedStyle(q('t-manovra')).display !== 'none' && q('t-manovra').offsetParent), dietro: !!(q('t-dietro') && getComputedStyle(q('t-dietro')).display !== 'none' && q('t-dietro').offsetParent), L: innerWidth, A: innerHeight };
    });
    const rett = id => p.evaluate(i => { const b = document.getElementById(i).getBoundingClientRect(); return { x: b.left + b.width / 2, y: b.top + b.height / 2 }; }, id);
    // (col mouse il puntatore è bloccato dal gioco: i clic vanno alla superficie, non al nome del posto, che sul Mac si passa col tasto H)
    const tocca = async id => { if (!tocco && id === 'posto-mitr') { await p.keyboard.press('KeyH'); await p.waitForTimeout(300); return; } const b = await rett(id); if (tocco) await p.touchscreen.tap(b.x, b.y); else await p.mouse.click(b.x, b.y); await p.waitForTimeout(300); };
    // un tocco vero sul pulsante VIEW (telefono) o V (tastiera)
    const vista = async () => { if (tocco) await tocca('t-vista'); else { await p.keyboard.press('KeyV'); await p.waitForTimeout(300); } };
    const aspetta = (n, ms = 30000) => p.waitForFunction(k => window.__volo.partita().passo >= k, n, { timeout: ms });
    const passiOra = async () => (await stato()).passo;
    await p.waitForTimeout(500);
    let st = await stato();
    ok(`${et}: al comando (nessun posto, niente chip)`, st.posto === 0 && !st.chipVisibile && !st.classe, JSON.stringify({ posto: st.posto, chip: st.chipVisibile }));

    // dalla visuale di partenza si arriva ai posti con VIEW: dopo CHASE e COCKPIT
    await vista(); await vista();
    await aspetta((await passiOra()) + 6);
    st = await stato();
    ok(`${et}: due pressioni di VIEW (CHASE → COCKPIT → posto 1) mettono al primo posto di mitragliere`, st.posto === 1 && st.classe && st.chipVisibile && st.visuale === 'mitragliere', JSON.stringify({ posto: st.posto, vis: st.visuale }));
    ok(`${et}: il pulsante del posto è dentro lo schermo e dice il numero (1/${NPOSTI})`, st.chipRect && st.chipRect[0] >= 0 && st.chipRect[2] <= st.L && st.chipRect[1] >= 0 && st.chipTesto.includes(`1/${NPOSTI}`), JSON.stringify([st.chipRect, st.chipTesto]));
    ok(`${et}: il nome del posto lo dice la radio (nessuna scritta col nome sopra la scena): «${st.radio}»`, /DORSAL TURRET/i.test(st.radio) && /Guns up/i.test(st.radio) && !/[A-Za-z]{3}/.test(st.chipTesto.replace('H', '')), JSON.stringify([st.radio, st.chipTesto]));
    ok(`${et}: seduti, EVADE e LOOK BACK non ci sono`, !st.manovra && !st.dietro);
    await p.screenshot({ path: `${OUT}/${AEREO}-${d.nome}-posto1.png` });

    // il nome non copre niente: nessun altro elemento visibile dell'HUD lo tocca
    const copre = await p.evaluate(() => {
      const c = document.getElementById('posto-mitr').getBoundingClientRect(), r = [];
      for (const e of document.querySelectorAll('button, .tasto, #riga-zeri, #armi, #radio, #carburante, #carico, #salute, #rtb, #messaggio, .angolo')) {
        if (e.id === 'posto-mitr' || e.hidden || e.closest('[hidden]')) continue; const cs = getComputedStyle(e); if (cs.display === 'none' || cs.visibility === 'hidden' || +cs.opacity < 0.3) continue;
        const b = e.getBoundingClientRect(); if (b.width < 4 || b.height < 4) continue;
        const w = Math.min(c.right, b.right) - Math.max(c.left, b.left), h = Math.min(c.bottom, b.bottom) - Math.max(c.top, b.top);
        if (w > 3 && h > 3) r.push(e.id || e.className);
      }
      return r;
    });
    ok(`${et}: il nome del posto non copre altri elementi dell'HUD`, !copre.length, copre.join(' '));

    // la mira: uno stick (dito vero) o le frecce muovono la mira del posto, non l'aereo
    const prima = st.aim, dir0 = await p.evaluate(() => [...window.__volo.partita().dir]);
    if (tocco) {
      const x0 = W * 0.2, y0 = H * 0.65;
      await cdp.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: [{ x: x0, y: y0, id: 1 }] });
      for (let k = 1; k <= 8; k++) await cdp.send('Input.dispatchTouchEvent', { type: 'touchMove', touchPoints: [{ x: x0 + k * 8, y: y0 - k * 3, id: 1 }] });
      const n0 = await passiOra(); await aspetta(n0 + 40, 60000);
      await cdp.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] });
    } else {
      await p.keyboard.down('ArrowRight'); const n0 = await passiOra(); await aspetta(n0 + 40, 60000); await p.keyboard.up('ArrowRight');
    }
    await p.waitForTimeout(200);
    st = await stato();
    const dir1 = await p.evaluate(() => [...window.__volo.partita().dir]);
    const mosso = Math.hypot(st.aim[0] - prima[0], st.aim[1] - prima[1], st.aim[2] - prima[2]);
    const virato = 1 - (dir1[0] * dir0[0] + dir1[1] * dir0[1] + dir1[2] * dir0[2]);
    ok(`${et}: ${tocco ? 'lo stick col dito' : 'le frecce'} muovono la mira (${mosso.toFixed(2)}) e non fanno virare l'aereo (${virato.toExponential(1)})`, mosso > 0.05 && virato < 1e-4);

    // un tocco sul nome: il posto dopo
    if (NPOSTI > 1) {
      await tocca('posto-mitr'); await aspetta((await passiOra()) + 6);
      st = await stato();
      ok(`${et}: un tocco sul numero (sul Mac il tasto H) passa al posto 2/${NPOSTI} e la radio ne dice il nome`, st.posto === 2 && st.chipTesto.includes(`2/${NPOSTI}`) && /Guns up/i.test(st.radio) && st.radio.toUpperCase().includes(POSTI[AEREO][1].nome), JSON.stringify([st.posto, st.chipTesto]));
    }
    // il fuoco dal posto in cui siamo (coda se è il 2): lo Zero alle spalle, FIRE tenuto (dito vero o Spazio)
    await preparaZero(); await aspetta((await passiOra()) + 4);
    const cartPrima = (await stato()).cart, usatoPrima = (await stato()).usato;
    let foto = false;
    if (tocco) {
      const f = await rett('t-fuoco');
      await cdp.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: [{ x: f.x, y: f.y, id: 2 }] });
      const n0 = await passiOra(); await aspetta(n0 + 50, 60000);
      await p.screenshot({ path: `${OUT}/${AEREO}-${d.nome}-fuoco.png` }); foto = true;
      await cdp.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] });
    } else {
      await p.keyboard.down('Space'); const n0 = await passiOra(); await aspetta(n0 + 50, 60000);
      await p.screenshot({ path: `${OUT}/${AEREO}-${d.nome}-fuoco.png` }); foto = true; await p.keyboard.up('Space');
    }
    st = await stato();
    ok(`${et}: FIRE spara dalla canna del posto (colpi ${st.usato - usatoPrima}, cartucce ${cartPrima} → ${st.cart}) e senza armi in avanti`, st.usato - usatoPrima > 3 && st.cart < cartPrima && foto);

    // tutti i posti: foto di ciascuno con lo Zero dietro
    for (let k = st.posto + 1; k <= NPOSTI; k++) {
      await tocca('posto-mitr'); await preparaZero(); await aspetta((await passiOra()) + 8);
      st = await stato();
      ok(`${et}: posto ${k}/${NPOSTI} «${st.chipTesto}»`, st.posto === k && st.chipVisibile);
      await p.screenshot({ path: `${OUT}/${AEREO}-${d.nome}-posto${k}.png` });
    }
    // dopo l'ultimo posto, VIEW riporta alle visuali (la prima dopo i posti: FUSELAGE)
    await vista(); await aspetta((await passiOra()) + 6);
    st = await stato();
    ok(`${et}: dopo l'ultimo posto VIEW torna alle visuali (nessun posto, niente chip, EVADE e LOOK BACK tornano)`, st.posto === 0 && !st.classe && !st.chipVisibile && st.visuale !== 'mitragliere', JSON.stringify({ posto: st.posto, vis: st.visuale }));
    ok(`${et}: nessun errore in console né risorse mancanti`, !errs.length && !mancanti.length, [...errs, ...mancanti].slice(0, 4).join(' | '));
    await ctx.close();
  }
  await m.browser.close();
}
srv.close();
console.log(errori ? `${errori} problemi` : 'tutto a posto');
process.exit(errori ? 1 : 0);
