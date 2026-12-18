// Prova su più dispositivi (17/12, regola di Davide: ogni modifica va provata su Mac, iPhone e tablet).
//   npm run build   (prima)   poi   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-dispositivi-browser.mjs [iphone|ipad|desktop ...]
// Per ogni dispositivo (iPhone in piedi e di lato, iPad in piedi e di lato, desktop): menu e volo senza errori in console né risorse
// mancanti, niente scorrimento orizzontale, tutto dentro lo schermo, pulsanti e HUD che non si sovrappongono, fps e chiamate di
// disegno nei limiti, service worker registrato. Motori: WebKit se installato (`npx playwright install webkit`), altrimenti Chromium
// con profilo del dispositivo (schermo, tocco, DPR); dice sempre quale ha usato. In ambienti senza rete verso Playwright WebKit non c'è.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { DISPOSITIVI, motoriProva, misuraAereoSchermo } = await import('./comune.mjs');
const INQ = await import(path.join(path.resolve(import.meta.dirname, '..'), 'src/inquadratura.js'));
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const OUT = process.env.FOTO || '/tmp/dispositivi'; fs.mkdirSync(OUT, { recursive: true });

// la carriera di prova (stessa logica del gioco, con un localStorage finto), una per aereo
const mem = new Map();
globalThis.localStorage = { getItem: k => (mem.has(k) ? mem.get(k) : null), setItem: (k, v) => { mem.set(k, String(v)); }, removeItem: k => { mem.delete(k); } };
const C = await import(path.join(PAC, 'src/carriera.js'));
const { VERSIONE_REGOLE } = await import(path.join(PAC, 'src/registro.js'));
const { AEREI_GIOCO } = await import(path.join(PAC, 'src/aerei/index.js'));
C.cambiaProfilo('Prova', 'TORNY');
// PROVA_AEREO=g3m prova il volo con quell'aereo (i bombardieri costano di più: la carriera di prova ha punti per tutti)
const AEREO = process.env.PROVA_AEREO || 'p51';
const carrieraDi = id => { const c = C.leggi(); c.aereo = id; c.punti = process.env.PROVA_AEREO ? 99000 : 9000; c.agg = Date.now(); C.sostituisci(c, true); return mem.get('aurora-pacifico:carriera'); };
const REG = JSON.stringify({ v: VERSIONE_REGOLE, seme: 1, modalita: 'dogfight', righe: [[0, 0, 0, 10]], aereo: AEREO });

const mime = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.webp': 'image/webp', '.png': 'image/png', '.glb': 'model/gltf-binary', '.woff2': 'font/woff2', '.mp3': 'audio/mpeg', '.ogg': 'audio/ogg', '.wasm': 'application/wasm', '.webmanifest': 'application/manifest+json' };
let carrieraServita = carrieraDi(AEREO);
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


let errori = 0;
const ok = (c, si, d) => { console.log(`${si ? 'ok  ' : 'NO  '} ${c}${d ? '  ' + d : ''}`); if (!si) errori++; };

const scelti = process.argv.slice(2);
const motori = await motoriProva();
console.log('motori:', motori.map(m => m.nome).join(', '));
const PRODOTTO = process.env.PROVA_DISP_FPS_MIN ? +process.env.PROVA_DISP_FPS_MIN : 3;   // swiftshader è ~1/3 del reale: soglia bassa, vale il confronto nel tempo
for (const m of motori) {
  for (const d of DISPOSITIVI) {
    if (scelti.length && !scelti.includes(d.famiglia)) continue;
    const { W, H } = d, tocco = d.tocco, etichetta = `${m.nome} ${d.nome} ${W}x${H}`;
    const ctx = await m.browser.newContext({ viewport: { width: W, height: H }, hasTouch: tocco, isMobile: tocco, deviceScaleFactor: d.dpr, userAgent: d.ua });
    const carr = carrieraDi(AEREO);
    await ctx.addInitScript(([v, r]) => { localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', r); }, [carr, REG]);
    // PROVA_BLOCCO=assente|muto|rifiuta: finge un browser senza requestPointerLock, che non risponde, o che dà solo errori (vedi prova-aggancio-puntatore-browser.mjs)
    if (process.env.PROVA_BLOCCO) await ctx.addInitScript(c => {
      if (c === 'assente') delete Element.prototype.requestPointerLock;
      else if (c === 'muto') Element.prototype.requestPointerLock = function () { /* silenzio */ };
      else if (c === 'rifiuta') Element.prototype.requestPointerLock = function () { setTimeout(() => document.dispatchEvent(new Event('pointerlockerror')), 30); };
    }, process.env.PROVA_BLOCCO);
    const p = await ctx.newPage(); const errs = [], mancanti = [];
    p.on('pageerror', e => errs.push('pageerror ' + e.message.slice(0, 140)));
    p.on('console', x => { if (x.type() === 'error') errs.push(x.text().slice(0, 140)); });
    p.on('response', r => { if (r.status() >= 400 && !/\/api\//.test(r.url())) mancanti.push(r.status() + ' ' + r.url().slice(-60)); });
    await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&test=1&q=${process.env.PROVA_Q || 'bassa'}&modalita=dogfight&debug`);
    await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 180000 });
    await p.waitForTimeout(1200);
    const misura = () => p.evaluate(() => {
      const L = innerWidth, A = innerHeight, de = document.documentElement;
      const fuori = [];
      for (const e of document.querySelectorAll('button, .tasto, [id^=hud], #riga-zeri, #armi, #radio, #carburante, #pausa, #salute')) {
        if (e.hidden || !e.offsetParent && getComputedStyle(e).position !== 'fixed') continue;
        const q = e.getBoundingClientRect(); if (!q.width || !q.height) continue;
        const cs = getComputedStyle(e); if (cs.visibility === 'hidden' || cs.display === 'none' || +cs.opacity === 0) continue;
        if (e.closest('[hidden]') || e.closest('[aria-hidden=true]')) continue;
        if (q.left < -1 || q.top < -1 || q.right > L + 1 || q.bottom > A + 1) fuori.push((e.id || e.className || e.tagName) + ' ' + [q.left, q.top, q.right, q.bottom].map(Math.round));
      }
      return { scrollX: de.scrollWidth - L, scrollY: de.scrollHeight - A, fuori: fuori.slice(0, 6) };
    });
    const menu = await misura();
    await p.screenshot({ path: `${OUT}/${m.nome}-${d.nome}-${W}x${H}-menu.png` });
    ok(`${etichetta}: menu senza scorrimento orizzontale`, menu.scrollX <= 1, 'eccesso ' + menu.scrollX);
    ok(`${etichetta}: menu, nulla fuori dallo schermo`, !menu.fuori.length, menu.fuori.join(' | '));
    // (18/12) hangar: il nome di OGNI aereo sta intero (prima «RUSTWING R…», «P-47 THUNDERBOLT» tagliati con i puntini su telefono e iPad per
    // traverso). Si apre l'hangar, si sfoglia tutto il catalogo con la freccia e si misura la scritta; src/adatta-nome.js la rimpicciolisce.
    const nomiHangar = await p.evaluate(async () => {
      const dopo = () => new Promise(r => requestAnimationFrame(() => requestAnimationFrame(() => setTimeout(r, 30))));
      // il menu risponde ai tocchi solo a apertura finita (body.apertura: caricamento e trailer): in WebKit ci mette di più. Si aspetta (al massimo 60 s)
      // e si riprova il clic, senza dare per aperto un hangar che non lo è (prima: 0 aerei misurati su tre schermi su cinque)
      for (let t = 0; t < 600 && document.body.classList.contains('apertura'); t++) await new Promise(r => setTimeout(r, 100));
      for (let t = 0; t < 8 && !document.querySelectorAll('.g-pallini i').length; t++) {
        (document.getElementById('b-hangar') || document.querySelector('[data-garage="menu"]')).click(); await new Promise(r => setTimeout(r, 700));
      }
      await dopo();
      const el = document.getElementById('g-nome'), n = document.querySelectorAll('.g-pallini i').length, righe = [];
      for (let k = 0; k < n; k++) {
        await dopo();
        righe.push({ nome: el.textContent, eccesso: el.scrollWidth - el.clientWidth, corpo: parseFloat(getComputedStyle(el).fontSize), larg: el.clientWidth });
        document.querySelector('.g-giro[data-verso="1"]').click();
      }
      document.getElementById('g-chiudi').click(); await dopo();
      return righe;
    });
    await p.screenshot({ path: `${OUT}/${m.nome}-${d.nome}-${W}x${H}-hangar-fine.png` });
    const tagliati = nomiHangar.filter(r => r.eccesso > 1 || r.larg === 0);
    ok(`${etichetta}: hangar, il nome di tutti gli aerei (${nomiHangar.length}) sta intero, senza puntini`, nomiHangar.length >= 11 && !tagliati.length, tagliati.map(r => `${r.nome} +${r.eccesso}px (corpo ${r.corpo})`).join(' | ') || nomiHangar.map(r => r.corpo).join(','));
    await p.evaluate(mm => window.__volo.vaiMissione(mm), 'convoy');
    await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 180000 });
    await p.waitForTimeout(2500);
    if (tocco) { await p.touchscreen.tap(W * 0.3, H * 0.5); await p.waitForTimeout(200); }
    // (18/12) col mouse il volo aspetta il clic su CLICK TO FLY (vale anche per il giocatore): lo si fa come lo farebbe lui. Prima la prova non
    // cliccava mai sul desktop e in WebKit il volo restava a 0 passi/s. Se il browser non blocca il puntatore (nessuna API, nessuna risposta)
    // il gioco vola a puntatore libero entro un paio di secondi: la prova dice quale strada ha preso.
    if (!tocco) {
      const prima = await p.evaluate(() => ({ attesa: document.body.classList.contains('attesa'), api: 'requestPointerLock' in Element.prototype, fuoco: document.hasFocus(), disp: window.__volo.comandi.stato.dispositivo }));
      if (prima.attesa) {
        // come un giocatore: se il primo clic non basta (il browser rifiuta il blocco una volta) si clicca di nuovo, al massimo tre volte
        let via = false;
        for (let k = 0; k < 3 && !via; k++) {
          await p.mouse.click(W / 2, H / 2);
          via = await p.waitForFunction(() => !document.body.classList.contains('attesa'), null, { timeout: 12000 }).then(() => true, () => false);
        }
        const dopo = await p.evaluate(() => ({ lock: !!document.pointerLockElement, libero: document.body.classList.contains('senza-blocco'), msg: [...document.querySelectorAll('#radio p')].map(r => r.textContent).slice(-1)[0] || '' }));   // (18/12) niente cartelli: l'avviso sul puntatore lo dice la radio
        console.log(`     ${etichetta}: CLICK TO FLY (requestPointerLock ${prima.api ? 'c\'è' : 'manca'}, fuoco ${prima.fuoco}) → ${via ? 'si vola' : 'ANCORA IN ATTESA'}, puntatore ${dopo.lock ? 'bloccato' : dopo.libero ? 'libero' : '?'}${dopo.msg ? ', radio «' + dopo.msg + '»' : ''}`);
        ok(`${etichetta}: dopo il clic su CLICK TO FLY il volo parte (col blocco o a puntatore libero)`, via);
      } else console.log(`     ${etichetta}: nessun CLICK TO FLY da fare (blocco già concesso: ${await p.evaluate(() => !!document.pointerLockElement)})`);
    }
    // fps: passi del gioco e fotogrammi in 4 s
    // (18/12) Il ritmo dipende dalla macchina che esegue (nel workflow un run su due scendeva sotto la soglia per un attimo: 2,4 passi/s a
    // Chromium Mac, poi verde al secondo tentativo). Se la soglia non è raggiunta si misura UNA volta di più e vale la misura migliore:
    // un gioco davvero fermo resta a ~0 in entrambe, quindi il controllo non si allenta.
    const misuraRitmo = async () => {
      const f0 = await p.evaluate(() => ({ t: performance.now(), n: window.__volo.partita().passo }));
      await p.waitForTimeout(4000);
      const f1 = await p.evaluate(() => ({ t: performance.now(), n: window.__volo.partita().passo, f: window.__volo.fps(), info: window.__volo.info() }));
      return { f1, ritmo: (f1.n - f0.n) / ((f1.t - f0.t) / 1000) };
    };
    let { f1, ritmo } = await misuraRitmo();
    if (ritmo <= PRODOTTO) {
      console.log(`     ${etichetta}: ${ritmo.toFixed(1)} passi/s sotto la soglia: misuro un'altra volta (una sola)`);
      const m2 = await misuraRitmo();
      if (m2.ritmo > ritmo) { f1 = m2.f1; ritmo = m2.ritmo; }
    }
    const chiamate = f1.info && (f1.info.chiamate ?? f1.info.calls ?? f1.info.render?.calls);
    console.log(`     ${etichetta}: ${ritmo.toFixed(0)} passi/s (60 = tempo reale), fps ${JSON.stringify(f1.f).slice(0, 120)}, chiamate ${chiamate ?? '?'}`);
    ok(`${etichetta}: il volo gira (passi/s > ${PRODOTTO})`, ritmo > PRODOTTO, ritmo.toFixed(1));
    if (chiamate != null) ok(`${etichetta}: chiamate di disegno < 900`, chiamate < 900, String(chiamate));
    // (18/12, «Fai ripartire tutto ciò che è fermo») fumo e aria nel gioco vero: un incendio 90 m davanti alla camera deve piegarsi col vento
    // (alisei: x meno, z più) e far tremare l'aria (scena.js passa a schermo.calore un punto caldo dentro lo schermo); l'effetto di post-produzione
    // è già compilato (nessun errore di console più sotto) e l'immagine con il fuoco viene salvata in FOTO
    const ariaVia = await p.evaluate(() => {
      const S = window.__scena; if (!S) return null;
      const cam = S.camera, sch = S.schermo(), V = cam.position.constructor, d = new V(), pt = new V();
      if (!sch || !sch.calore) return { senza: true };
      const visti = [], orig = sch.calore; sch.calore = l => { visti.push(l.length ? { n: l.length, x: l[0].x, y: l[0].y, f: l[0].f } : null); return orig(l); };
      // il fuoco sta sempre 90 m davanti alla camera, 8 m sotto (l'aereo corre a 130 m/s: fermo nel mondo sparirebbe in un secondo)
      const giro = setInterval(() => { cam.getWorldDirection(d); pt.copy(cam.position).addScaledVector(d, 90); S.effetti.rogo(pt.x, pt.y - 8, pt.z, 1.6, true); }, 40);
      window.__ariaTest = { visti, giro, orig, sch };
      return { via: true };
    });
    if (ariaVia && ariaVia.via) await p.waitForTimeout(3500);
    if (ariaVia && ariaVia.via) { try { await p.screenshot({ path: path.join(OUT, `aria-${d.nome}.jpg`), type: 'jpeg', quality: 85 }); } catch { /* la foto è un di più */ } }
    const aria = ariaVia && ariaVia.via ? await p.evaluate(() => {
      const A = window.__ariaTest; clearInterval(A.giro); A.sch.calore = A.orig;
      const dentro = A.visti.filter(v => v && v.x > 0 && v.x < 1 && v.y > 0 && v.y < 1 && v.f > 0);
      return { fotogrammi: A.visti.length, conCalore: dentro.length, f: dentro.length ? Math.max(...dentro.map(v => v.f)) : 0 };
    }) : ariaVia;
    if (process.env.PROVA_ARIA_LOG) console.log("     aria:", JSON.stringify(aria));
    if (aria && !aria.senza) {
      ok(`${etichetta}: l'aria trema sopra un incendio davanti alla camera (punto caldo dentro lo schermo in ${aria.conCalore} fotogrammi su ${aria.fotogrammi})`, aria.conCalore > 0 && aria.f > 0, JSON.stringify(aria));
    }
    // (18/12, Davide: «due modelli di aereo uno dentro l'altro») l'aereo del giocatore è UNA sola fusoliera, e nessun altro corpo d'aereo
    // visibile (più di 3.000 triangoli) gli sta dentro (entro 12 m dal suo centro) fuori dal suo gruppo
    // PROVA_DOPPIO=1: mette di proposito una seconda fusoliera uguale nella scena, per vedere che il controllo si accorge
    if (process.env.PROVA_DOPPIO) await p.evaluate(() => { const S = window.__scena; let c; S.aereo.traverse(m => { if (m.name === 'Corpo') c = m; }); const k = c.clone(); k.position.set(0, 0, 0); S.aereo.parent.add(k); k.position.copy(S.aereo.position); });
    const doppio = await p.evaluate(() => {
      const S = window.__scena; if (!S) return 'senza ?debug';
      const g = S.aereo, V = g.position.constructor, c = new V(), w = new V(); g.updateMatrixWorld(true); S.scena.updateMatrixWorld(true); g.getWorldPosition(c);
      let corpi = 0; const altri = [];
      S.scena.traverse(m => {
        if (!m.isMesh || !m.geometry || !m.geometry.attributes.position) return;
        for (let o = m; o; o = o.parent) if (!o.visible) return;
        if (m.layers.mask !== 1 && !(m.layers.mask & 1)) return;   // le sagome d'ombra stanno su uno strato che la camera non disegna
        const tri = m.geometry.index ? m.geometry.index.count / 3 : m.geometry.attributes.position.count / 3;
        let dentro = false; for (let o = m; o; o = o.parent) if (o === g) dentro = true;
        if (dentro) { if (m.name === 'Corpo') corpi++; return; }
        if (tri < 3000) return;
        m.geometry.computeBoundingSphere(); w.copy(m.geometry.boundingSphere.center).applyMatrix4(m.matrixWorld);
        if (w.distanceTo(c) < 12) altri.push((m.name || m.parent?.name || '-') + ' ' + Math.round(tri));
      });
      return corpi === 1 && !altri.length ? '' : `fusoliere del giocatore ${corpi}, altri corpi dentro: ${altri.join(', ') || 'nessuno'}`;
    });
    ok(`${etichetta}: l'aereo del giocatore è uno solo, niente modelli uno dentro l'altro`, doppio === '' || doppio === 'senza ?debug' && false, doppio);
    // (18/12, Davide: «in orizzontale sull'iPhone lo schermo si riempie del culo dell'aereo») da dietro l'aereo sta INTERO nel rettangolo
    // sicuro (src/inquadratura.js): di lato larghezza, altezza e bordi; col telefono dritto vale la regola dell'apertura (≤ 0,75 + margine).
    // Margine di 0,06 per l'inclinazione in virata. PROVA_AEREO=c47 (o b25, g3m) lo prova coi bombardieri.
    const ing = await misuraAereoSchermo(p);
    if (ing) {
      const lato = W > H, tetto = lato ? INQ.larghezzaSicura(W, H) : 0.8, MARGINE = 0.06;
      const dentro = ing.larg <= tetto + MARGINE && (!lato || (ing.alto <= INQ.SICURO.alto + MARGINE && ing.sopra >= INQ.SICURO.sopra - MARGINE && ing.sotto <= INQ.SICURO.sotto + MARGINE));
      console.log(`     ${etichetta}: aereo da dietro larg ${ing.larg.toFixed(2)} alto ${ing.alto.toFixed(2)} sopra ${ing.sopra.toFixed(2)} sotto ${ing.sotto.toFixed(2)} a ${ing.distanza.toFixed(0)} m`);
      ok(`${etichetta}: ${AEREO} visto da dietro sta nel rettangolo sicuro dello schermo (larghezza ≤ ${tetto.toFixed(2)}${lato ? `, altezza ≤ ${INQ.SICURO.alto}, fra ${INQ.SICURO.sopra} e ${INQ.SICURO.sotto} dall'alto` : ''})`, dentro, JSON.stringify(Object.fromEntries(Object.entries(ing).map(([k, x]) => [k, +x.toFixed(2)]))));
    } else ok(`${etichetta}: misura dell'aereo da dietro (serve ?debug)`, false, 'window.__scena o Corpo mancante');
    const volo = await misura();
    await p.screenshot({ path: `${OUT}/${m.nome}-${d.nome}-${W}x${H}-volo.png` });
    ok(`${etichetta}: volo senza scorrimento`, volo.scrollX <= 1 && volo.scrollY <= 1, `x ${volo.scrollX} y ${volo.scrollY}`);
    ok(`${etichetta}: volo, HUD e pulsanti dentro lo schermo`, !volo.fuori.length, volo.fuori.join(' | '));
    // pulsanti che si sovrappongono (tutti accesi: caso peggiore)
    const sov = await p.evaluate(() => {
      document.querySelectorAll('.tasto').forEach(e => { e.hidden = false; });
      const t = [...document.querySelectorAll('.tasto')].map(e => [e.id, e.getBoundingClientRect()]).filter(([, q]) => q.width);
      const r = [];
      for (let i = 0; i < t.length; i++) for (let j = i + 1; j < t.length; j++) { const a = t[i][1], b = t[j][1]; if (!(a.right <= b.left + 1 || b.right <= a.left + 1 || a.bottom <= b.top + 1 || b.bottom <= a.top + 1)) r.push(t[i][0] + '×' + t[j][0]); }
      return r;
    });
    if (tocco) ok(`${etichetta}: pulsanti a schermo non si sovrappongono`, !sov.length, sov.join(' '));
    // elementi dell'HUD fra loro e con i pulsanti (le scritte non si devono coprire)
    const hud = await p.evaluate(() => {
      const ids = ['riga-zeri', 'armi', 'carico', 'carburante', 'radio', 'pausa', 'visuale', 'musica', 'salute', 'ready', 'cartello'];
      const v = [];
      for (const e of document.querySelectorAll(ids.map(i => '#' + i).join(',') + ', .tasto')) {
        if (e.hidden || e.closest('[hidden]')) continue; const cs = getComputedStyle(e); if (cs.display === 'none' || cs.visibility === 'hidden' || +cs.opacity < 0.3) continue;
        const q = e.getBoundingClientRect(); if (q.width > 4 && q.height > 4) v.push([e.id || e.className, q]);
      }
      const r = [];
      for (let i = 0; i < v.length; i++) for (let j = i + 1; j < v.length; j++) {
        const a = v[i][1], b = v[j][1], w = Math.min(a.right, b.right) - Math.max(a.left, b.left), h = Math.min(a.bottom, b.bottom) - Math.max(a.top, b.top);
        if (w > 3 && h > 3) r.push(v[i][0] + '×' + v[j][0]);
      }
      return r;
    });
    ok(`${etichetta}: elementi dell'HUD non si coprono`, !hud.length, hud.join(' '));
    // (18/12, Davide: «basta scritte sovrascritte a schermo: le informazioni rilevanti via radio») si fanno le cose che prima scrivevano un cartello
    // (cambiare visuale, spegnere la musica, una frase in radio): sopra la scena non deve comparire nessun testo oltre a contatori, strumenti, barre,
    // pulsanti, chat della radio e cartello della scuola (l'elenco statico è in prova-regressioni, blocco 44)
    await p.evaluate(() => { document.getElementById('visuale').click(); document.getElementById('musica').click(); window.__volo.radio([['MIDWAY', 'Radio check, Leader.', 0]]); });
    await p.waitForTimeout(500);
    const scritte = await p.evaluate(() => {
      const PERMESSI = '.riga, #armi, #carico, #carburante, #radio, .tasto, #scuola-segno, #debug, #clicca';
      const v = [];
      for (const e of document.querySelectorAll('#hud *, #pulsanti *, body > *')) {
        if (e.closest(PERMESSI) || ['SCRIPT', 'STYLE', 'CANVAS'].includes(e.tagName)) continue;
        const t = [...e.childNodes].filter(n => n.nodeType === 3).map(n => n.textContent.trim()).join('').trim(); if (!t) continue;
        const cs = getComputedStyle(e); if (e.closest('[hidden]') || cs.display === 'none' || cs.visibility === 'hidden' || +cs.opacity < 0.05) continue;
        const q = e.getBoundingClientRect(); if (q.width < 2 || q.height < 2 || q.right < 0 || q.bottom < 0 || q.left > innerWidth || q.top > innerHeight) continue;
        v.push((e.id || e.className || e.tagName) + ': «' + t.slice(0, 40) + '»');
      }
      return v;
    });
    ok(`${etichetta}: in volo nessuna scritta sopra la scena oltre a contatori, strumenti, pulsanti e radio (visuale, musica e radio provate)`, !scritte.length, scritte.slice(0, 4).join(' | '));
    // service worker
    const sw = await p.evaluate(async () => { if (!('serviceWorker' in navigator)) return 'assente'; const r = await navigator.serviceWorker.getRegistration(); return r ? (r.active ? 'attivo' : 'registrato') : 'nessuno'; });
    console.log(`     ${etichetta}: service worker ${sw}`);
    ok(`${etichetta}: nessun errore in console né risorse mancanti`, !errs.length && !mancanti.length, [...errs, ...mancanti].slice(0, 4).join(' | '));
    // (18/12) il TRAILER d'apertura (con ?intro=0 non parte, e finiva senza prova): a passi fissi (?intro=prova) dal primo all'ultimo fotogramma,
    // 36 s, fino al menu: console senza errori né risorse mancanti (che aereo vola lo controlla prova-regressioni)
    // (18/12) La corsa intera costa MINUTI per dispositivo (nel workflow, 10 combinazioni = oltre 20 minuti e il deploy non partiva mai):
    // per ogni motore si fa una volta sola, sul desktop; TRAILER_SU_TUTTI=1 la fa su ogni dispositivo.
    if (!process.env.SENZA_TRAILER && (d.famiglia === 'desktop' || process.env.TRAILER_SU_TUTTI)) {
      // (18/12) La pagina del volo resta accesa e con SwiftShader tiene occupata la CPU: la pagina del trailer non finiva di caricare in 30 s
      // (run 112f648: «page.goto Timeout 30000ms»). Si chiude prima la pagina del volo (qui non serve più) e si dà tempo al caricamento.
      await p.close().catch(() => {});
      const pt = await ctx.newPage(); const e2 = [], m2 = [];
      pt.on('pageerror', e => e2.push('pageerror ' + e.message.slice(0, 140)));
      pt.on('console', x => { if (x.type() === 'error') e2.push(x.text().slice(0, 140)); });
      pt.on('response', r => { if (r.status() >= 400 && !/\/api\//.test(r.url())) m2.push(r.status() + ' ' + r.url().slice(-60)); });
      // (18/12, Davide: «smettila di mettere l'aereo di introduzione nel video giallo grigio»): la livrea VICTORY GOLD è scelta nell'hangar (e
      // rimessa a mano appena parte il trailer, se la carriera di prova non la apre): nel trailer l'aereo ha comunque i colori d'epoca
      await pt.addInitScript(() => { try { localStorage.setItem('aurora-pacifico:hangar', JSON.stringify({ livrea: 'oro' })); } catch { /* niente */ } });
      await pt.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=prova&dt=0.0833&q=bassa&dpr=1`, { timeout: 120000 });
      await pt.waitForFunction(() => window.__apertura && window.__apertura.fase() === 'trailer', null, { timeout: 240000 });
      await pt.waitForFunction(() => { window.__giro = (window.__giro || 0) + 1; window.__inq = window.__inq || []; window.__vern = window.__vern || {}; const i = window.__apertura.inq(); if (!window.__inq.includes(i)) window.__inq.push(i);
        if (window.__apertura.vernice) {
          if (!window.__oroMesso) { window.__oroMesso = true; window.__apertura.vestiLivrea('oro'); }
          if (window.__apertura.fase() === 'trailer') window.__vern[JSON.stringify(window.__apertura.vernice())] = 1;
        }
        return window.__apertura.fase() === 'menu'; }, null, { timeout: 900000 });
      const visti = await pt.evaluate(() => window.__inq.length);
      ok(`${etichetta}: il trailer gira intero fino al menu (${visti} inquadrature viste), console senza errori`, visti >= 16 && !e2.length && !m2.length, [...e2, ...m2].slice(0, 4).join(' | '));
      const vern = (await pt.evaluate(() => Object.keys(window.__vern || {}))).map(x => JSON.parse(x));
      ok(`${etichetta}: nel trailer l'aereo è il Corsair con i colori d'epoca, anche con la livrea oro scelta (nessuna tinta, ${vern.length} stati visti)`,
        vern.length > 0 && vern.every(v => v.livrea === 'std' && v.tinte === 0 && v.aereo === 'f4u'), JSON.stringify(vern).slice(0, 200));
      const dopo = await pt.evaluate(() => window.__apertura.vernice && window.__apertura.vernice());
      ok(`${etichetta}: finito il trailer torna la livrea scelta (oro), non resta persa`, !!dopo && dopo.livrea === 'oro', JSON.stringify(dopo));
      await pt.close();
    }
    await ctx.close();
  }
  await m.browser.close();
}
srv.close();
console.log(errori ? `${errori} problemi` : 'tutto a posto');
process.exit(errori ? 1 : 0);
