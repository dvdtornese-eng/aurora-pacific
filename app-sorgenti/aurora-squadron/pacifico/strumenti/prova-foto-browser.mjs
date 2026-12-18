// Prova nel browser della MODALITÀ FOTO (18/12): col mouse vero e col tocco vero, su iPhone (in piedi e di lato), iPad (in piedi e di lato) e Mac.
// Davide: «con il modo foto posso orientare la telecamera ma non posso usare il mouse per scattare foto o fare altro o addirittura salvare la foto».
// La prova vecchia premeva i pulsanti da codice (`.click()`) e non vedeva il difetto: dopo il primo trascinamento il puntatore veniva bloccato e i pulsanti
// non si potevano più cliccare. Qui ogni gesto è quello di una persona: clic, trascinamento, rotella, tocco, pizzico, tasti.
//   npm run build   (prima)   poi   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-foto-browser.mjs [iphone|ipad|desktop ...]
//   FOTO=/cartella  dove si salvano gli schermi e le foto scattate (di base una cartella temporanea)
//   LINGUA=de|ja|it|es|fr|pt  la prova in un'altra lingua (le scritte più lunghe non devono uscire dallo schermo né sovrapporsi)
//   SENZA_BLOCCO=0  salta il secondo giro del Mac col browser senza requestPointerLock (puntatore libero)
// Per ogni dispositivo: PHOTO MODE → comandi dentro lo schermo e senza sovrapposizioni, HUD e menu spenti, pulsanti ≥ 44 px (tocco) → trascina per girare
// (il puntatore NON si blocca, lo stick non compare) → rotella/pizzico per avvicinare → un filtro → TAKE PHOTO → anteprima (foto alla risoluzione dello
// schermo) → SAVE: sul Mac scarica un jpg vero (se ne legge la misura), su iPhone/iPad apre il foglio di condivisione col file e, se lo si rifiuta, scarica
// → TAKE ANOTHER → FOCUS BLUR (profondità di campo: stessa inquadratura con e senza, lo sfondo si ammorbidisce e l'aereo no) → DONE → RESUME. Motori: WebKit se installato, altrimenti Chromium col profilo del dispositivo [DA VERIFICARE su Safari].
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { DISPOSITIVI, motoriProva, cartellaFoto, PAC, RAD } from './comune.mjs';
const OUT = cartellaFoto('foto-modo');

// la carriera di prova (stessa logica del gioco, con un localStorage finto)
const mem = new Map();
globalThis.localStorage = { getItem: k => (mem.has(k) ? mem.get(k) : null), setItem: (k, v) => { mem.set(k, String(v)); }, removeItem: k => { mem.delete(k); } };
const C = await import(path.join(PAC, 'src/carriera.js'));
const { VERSIONE_REGOLE } = await import(path.join(PAC, 'src/registro.js'));
C.cambiaProfilo('Prova', 'TORNY');
const carrieraP51 = () => { const c = C.leggi(); c.aereo = 'p51'; c.punti = 9000; c.agg = Date.now(); C.sostituisci(c, true); return mem.get('aurora-pacifico:carriera'); };
const REG = JSON.stringify({ v: VERSIONE_REGOLE, seme: 1, modalita: 'dogfight', righe: [[0, 0, 0, 10]], aereo: 'p51' });
const mime = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.webp': 'image/webp', '.png': 'image/png', '.glb': 'model/gltf-binary', '.woff2': 'font/woff2', '.mp3': 'audio/mpeg', '.ogg': 'audio/ogg', '.wasm': 'application/wasm', '.webmanifest': 'application/manifest+json' };
const servita = carrieraP51();
const srv = http.createServer((q, r) => {
  const u = new URL(q.url, 'http://x'); let p = u.pathname;
  const json = o => { r.setHeader('content-type', 'application/json'); r.end(JSON.stringify(o)); };
  if (p === '/api/sessione.php') return json({ autenticato: true, csrf: 'tok', utente: 'davide' });
  if (p === '/api/gestione.php') {
    const az = u.searchParams.get('azione');
    if (az === 'giochi.salvataggio') return json({ dati: JSON.parse(servita), giro: 3, aggiornato: '2026-12-16' });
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
const misuraJpeg = b => {   // larghezza e altezza dal primo marcatore SOF del jpg
  if (b[0] !== 0xff || b[1] !== 0xd8) return null;
  for (let i = 2; i < b.length - 9;) { if (b[i] !== 0xff) { i++; continue; } const m = b[i + 1]; if (m >= 0xc0 && m <= 0xc3) return { h: b.readUInt16BE(i + 5), w: b.readUInt16BE(i + 7) }; i += 2 + b.readUInt16BE(i + 2); }
  return null;
};

// ---- i gesti ----
// mouse: trascinamento e rotella veri. Tocco: eventi touch veri via CDP (Chromium); dove non c'è (WebKit) eventi pointer di tipo «touch» sulla pagina.
async function gesti(p, ctx, tocco) {
  let cdp = null;
  if (tocco) { try { cdp = await ctx.newCDPSession(p); } catch { cdp = null; } }
  const sint = (tipo, pts) => p.evaluate(([t, ps]) => {   // eventi pointer finti (solo dove manca CDP): arrivano come i veri, dal bersaglio sotto il dito
    for (const q of ps) {
      const el = document.elementFromPoint(q.x, q.y) || document.body;
      el.dispatchEvent(new PointerEvent(t, { pointerId: q.id, pointerType: 'touch', isPrimary: q.id === 1, clientX: q.x, clientY: q.y, bubbles: true, cancelable: true, composed: true, button: 0, buttons: t === 'pointerup' ? 0 : 1 }));
    }
  }, [tipo, pts]);
  const punti = pts => pts.map(q => ({ x: q.x, y: q.y, id: q.id }));
  return {
    cdp: !!cdp,
    async giu(pts) { if (cdp) await cdp.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: punti(pts) }); else await sint('pointerdown', pts); },
    async muovi(pts) { if (cdp) await cdp.send('Input.dispatchTouchEvent', { type: 'touchMove', touchPoints: punti(pts) }); else await sint('pointermove', pts); },
    async su(pts) { if (cdp) await cdp.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] }); else await sint('pointerup', pts); },
  };
}
const centro = async (p, sel) => p.evaluate(s => { const e = document.querySelector(s); if (!e) return null; const r = e.getBoundingClientRect(); return { x: r.left + r.width / 2, y: r.top + r.height / 2, w: r.width, h: r.height, vis: !e.closest('[hidden]') && getComputedStyle(e).display !== 'none' }; }, sel);
const premi = async (p, tocco, sel) => {   // un clic o un tocco veri, nel mezzo del pulsante (fallisce se un altro elemento lo copre: lo vedrebbe anche la persona)
  const c = await centro(p, sel); if (!c || !c.vis) throw new Error('pulsante non visibile: ' + sel);
  const sopra = await p.evaluate(([x, y, s]) => { const e = document.elementFromPoint(x, y); return !!e && !!e.closest(s); }, [c.x, c.y, sel]);
  if (!sopra) throw new Error('pulsante coperto da un altro elemento: ' + sel);
  if (tocco) await p.touchscreen.tap(c.x, c.y); else { await p.mouse.move(c.x, c.y); await p.mouse.click(c.x, c.y); }
};
const buffer = p => p.screenshot({ scale: 'css', type: 'png' });
const diversi = (a, b) => !a.equals(b);
const EN = !process.env.LINGUA || process.env.LINGUA === 'en';   // le scritte si confrontano solo in inglese; nelle altre lingue contano le misure

async function prova(m, d, variante) {
  const { W, H, tocco } = d, et = `${m.nome} ${d.nome} ${W}x${H}${variante ? ' ' + variante : ''}`, file = `${m.nome}-${d.nome}${variante ? '-' + variante : ''}`;
  const ctx = await m.browser.newContext({ viewport: { width: W, height: H }, hasTouch: tocco, isMobile: tocco, deviceScaleFactor: d.dpr, userAgent: d.ua, acceptDownloads: true });
  await ctx.addInitScript(([v, r]) => { localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', r); }, [servita, REG]);
  if (variante === 'senza-blocco') await ctx.addInitScript(() => { delete Element.prototype.requestPointerLock; });
  // il foglio di condivisione di iPhone e iPad: finto (nel browser di prova non c'è), registra che cosa gli arriva
  if (tocco) await ctx.addInitScript(() => {
    window.__condivisioni = []; window.__rifiutaCondivisione = false;
    const canShare = dati => !!(dati && dati.files && dati.files.length);
    const share = async dati => { window.__condivisioni.push({ n: dati.files.length, nome: dati.files[0].name, tipo: dati.files[0].type, byte: dati.files[0].size }); if (window.__rifiutaCondivisione) { const e = new Error('rifiutata'); e.name = 'NotAllowedError'; throw e; } };
    try { Object.defineProperty(navigator, 'canShare', { value: canShare, configurable: true }); Object.defineProperty(navigator, 'share', { value: share, configurable: true }); } catch { navigator.canShare = canShare; navigator.share = share; }
  });
  const pag = await ctx.newPage(); const errs = [], mancanti = [];
  pag.on('pageerror', e => errs.push('pageerror ' + e.message.slice(0, 140)));
  pag.on('console', x => { if (x.type() === 'error') errs.push(x.text().slice(0, 140)); });
  pag.on('response', r => { if (r.status() >= 400 && !/\/api\//.test(r.url())) mancanti.push(r.status() + ' ' + r.url().slice(-60)); });
  await pag.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&test=1&q=bassa&modalita=dogfight${process.env.LINGUA ? '&lingua=' + process.env.LINGUA : ''}`);
  await pag.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 180000 });
  await pag.waitForTimeout(1200);
  await pag.evaluate(() => window.__volo.vaiMissione('convoy'));
  await pag.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 180000 });
  await pag.waitForFunction(() => !/ap-entra|ap-carica/.test(document.body.className), null, { timeout: 60000 }).catch(() => {});   // finita l'apertura del gioco
  await pag.waitForTimeout(1500);
  await pag.evaluate(() => document.getElementById('pausa').click());   // la pausa (non è quello che si prova: si prova ciò che viene dopo)
  await pag.waitForFunction(() => window.__volo.modo() === 'pausa', null, { timeout: 20000 }).catch(async e => { throw new Error(`la pausa non parte (modo ${await pag.evaluate(() => window.__volo.modo() + ' · ' + document.body.className)})`); });
  await pag.waitForTimeout(500);
  const g = await gesti(pag, ctx, tocco);

  // 1. PHOTO MODE dal menu di pausa, con un clic o un tocco veri
  let entrato = true; try { await premi(pag, tocco, '#foto-entra'); } catch (e) { entrato = false; ok(`${et}: PHOTO MODE si preme dal menu di pausa`, false, e.message); }
  if (!entrato) { await ctx.close(); return; }
  await pag.waitForFunction(() => document.body.classList.contains('foto'), null, { timeout: 10000 }).catch(() => {});
  await pag.waitForTimeout(700);
  const dentro = await pag.evaluate(() => {
    const L = innerWidth, A = innerHeight, v = [];
    for (const e of document.querySelectorAll('#foto-barra button, #foto-avviso')) {
      const q = e.getBoundingClientRect(); if (!q.width) continue; v.push([e.dataset.scatta !== undefined ? 'scatta' : e.dataset.esci !== undefined ? 'esci' : e.dataset.fuoco !== undefined ? 'blur' : e.dataset.filtro || e.id, q, e.tagName === 'BUTTON']);
    }
    const fuori = v.filter(([, q]) => q.left < -1 || q.top < -1 || q.right > L + 1 || q.bottom > A + 1).map(([n, q]) => n + ' ' + [q.left, q.top, q.right, q.bottom].map(Math.round));
    const sov = []; for (let i = 0; i < v.length; i++) for (let j = i + 1; j < v.length; j++) { const a = v[i][1], b = v[j][1], w = Math.min(a.right, b.right) - Math.max(a.left, b.left), h = Math.min(a.bottom, b.bottom) - Math.max(a.top, b.top); if (w > 2 && h > 2) sov.push(v[i][0] + '×' + v[j][0]); }
    const piccoli = v.filter(([, q, b]) => b && Math.min(q.width, q.height) < 43.5).map(([n, q]) => n + ' ' + Math.round(q.width) + 'x' + Math.round(q.height));
    const acceso = id => { const e = document.getElementById(id); return !!e && !e.hidden && getComputedStyle(e).display !== 'none' && getComputedStyle(e).visibility !== 'hidden' && e.getBoundingClientRect().width > 0; };
    const hudAcceso = ['hud', 'pulsanti', 'stick', 'radio', 'schermo', 'clicca', 'ruota'].filter(acceso);
    return { n: v.length, fuori, sov, piccoli, hudAcceso, cursore: getComputedStyle(document.body).cursor, scrollX: document.documentElement.scrollWidth - L, scrollY: document.documentElement.scrollHeight - A };
  });
  ok(`${et}: in modalità foto i comandi (DONE, cinque filtri, TAKE PHOTO, suggerimento) ci sono`, dentro.n >= 8, 'visibili ' + dentro.n);
  ok(`${et}: i comandi stanno dentro lo schermo, senza scorrimento`, !dentro.fuori.length && dentro.scrollX <= 1 && dentro.scrollY <= 1, dentro.fuori.join(' | ') + ` scroll ${dentro.scrollX},${dentro.scrollY}`);
  ok(`${et}: i comandi non si sovrappongono`, !dentro.sov.length, dentro.sov.join(' '));
  if (tocco) ok(`${et}: ogni pulsante è alto e largo almeno 44 px (tocco)`, !dentro.piccoli.length, dentro.piccoli.join(' | '));
  ok(`${et}: HUD, pulsanti di volo, menu e velo CLICK TO FLY sono spenti (schermo pulito)`, !dentro.hudAcceso.length, dentro.hudAcceso.join(' '));
  if (!tocco) ok(`${et}: il cursore del mouse si vede`, dentro.cursore !== 'none', dentro.cursore);
  await pag.screenshot({ path: `${OUT}/${file}-1-camera.png`, scale: 'css' });

  // 2. trascina per girare: la vista cambia, il puntatore NON si blocca (era il difetto), lo stick del volo non compare
  const prima = await buffer(pag);
  const x0 = Math.round(W * 0.5), y0 = Math.round(H * 0.3);
  let stickVisto = false;
  if (tocco) {
    await g.giu([{ x: x0, y: y0, id: 1 }]);
    for (let i = 1; i <= 6; i++) { await g.muovi([{ x: x0 + i * W * 0.04, y: y0 - i * 4, id: 1 }]); await pag.waitForTimeout(40); }
    stickVisto = await pag.evaluate(() => !document.getElementById('stick').hidden);
    await g.su([{ x: x0 + W * 0.24, y: y0 - 24, id: 1 }]);
  } else {
    await pag.mouse.move(x0, y0); await pag.mouse.down(); await pag.mouse.move(x0 + W * 0.25, y0 - 30, { steps: 8 }); await pag.mouse.up();
  }
  await pag.waitForTimeout(700);
  const dopoGiro = await buffer(pag);
  const bloccato = await pag.evaluate(() => !!document.pointerLockElement);
  ok(`${et}: trascinando la camera gira (${tocco ? 'un dito' : 'mouse'}${g.cdp ? ', tocco vero' : tocco ? ', tocco simulato' : ''})`, diversi(prima, dopoGiro));
  ok(`${et}: dopo il trascinamento il puntatore NON è bloccato (i pulsanti restano cliccabili)`, !bloccato);
  if (tocco) ok(`${et}: col dito lo stick del volo non compare`, !stickVisto);

  // 3. avvicina: rotella o pizzico
  const cz = await buffer(pag);
  if (tocco) {
    const cx = W / 2, cy = H * 0.4;
    await g.giu([{ x: cx - 30, y: cy, id: 1 }, { x: cx + 30, y: cy, id: 2 }]);
    for (let i = 1; i <= 6; i++) { await g.muovi([{ x: cx - 30 - i * 10, y: cy, id: 1 }, { x: cx + 30 + i * 10, y: cy, id: 2 }]); await pag.waitForTimeout(40); }
    await g.su([{ x: cx - 90, y: cy, id: 1 }, { x: cx + 90, y: cy, id: 2 }]);
  } else { await pag.mouse.move(W / 2, H * 0.4); await pag.mouse.wheel(0, -500); }
  await pag.waitForTimeout(700);
  ok(`${et}: ${tocco ? 'il pizzico' : 'la rotella'} avvicina la camera`, diversi(cz, await buffer(pag)));

  // 4. un filtro
  try { await premi(pag, tocco, '[data-filtro="seppia"]'); } catch (e) { ok(`${et}: il filtro SEPIA si preme`, false, e.message); }
  await pag.waitForTimeout(300);
  const filtro = await pag.evaluate(() => ({ on: document.querySelector('[data-filtro="seppia"]').classList.contains('on'), css: document.getElementById('mondo').style.filter }));
  ok(`${et}: il clic sul filtro SEPIA lo accende (anche dopo aver trascinato)`, filtro.on && /sepia/.test(filtro.css), JSON.stringify(filtro));

  // 4b. (18/12, tornati) i filtri KODACHROME e NEWSREEL e FOCUS BLUR: dal vivo cambiano l'aspetto e il velo della profondità di campo; si scatta con SEPIA + FOCUS BLUR,
  // così lo scatto passa dalla sfocatura fatta a mano (foto.js, elabora) nel browser vero
  for (const f of ['kodachrome', 'cinegiornale']) {
    try { await premi(pag, tocco, `[data-filtro="${f}"]`); } catch (e) { ok(`${et}: il filtro ${f} si preme`, false, e.message); }
    await pag.waitForTimeout(250);
    const r = await pag.evaluate(f => ({ on: document.querySelector(`[data-filtro="${f}"]`).classList.contains('on'), css: document.getElementById('mondo').style.filter }), f);
    ok(`${et}: il filtro ${f.toUpperCase()} si accende e cambia l'aspetto`, r.on && !!r.css && r.css !== 'none', r.css);
  }
  try { await premi(pag, tocco, '[data-dof]'); } catch (e) { ok(`${et}: FOCUS BLUR si preme`, false, e.message); }
  await pag.waitForTimeout(250);
  const dofOn = await pag.evaluate(() => ({ velo: !document.getElementById('foto-dof').hidden, premuto: document.querySelector('[data-dof]').getAttribute('aria-pressed') }));
  ok(`${et}: FOCUS BLUR accende il velo della profondità di campo`, dofOn.velo && dofOn.premuto === 'true', JSON.stringify(dofOn));
  try { await premi(pag, tocco, '[data-filtro="seppia"]'); } catch (e) { ok(`${et}: si torna a SEPIA`, false, e.message); }
  await pag.waitForTimeout(250);

  // 5. TAKE PHOTO
  let scattata = true; try { await premi(pag, tocco, '[data-scatta]'); } catch (e) { scattata = false; ok(`${et}: TAKE PHOTO si preme`, false, e.message); }
  if (!scattata) { await ctx.close(); return; }
  const t0 = Date.now();
  const arrivata = await pag.waitForFunction(() => !document.getElementById('foto-anteprima').hidden, null, { timeout: 240000 }).then(() => true, () => false);
  ok(`${et}: TAKE PHOTO mostra l'anteprima`, arrivata, `in ${((Date.now() - t0) / 1000).toFixed(1)} s`);
  if (!arrivata) { await pag.screenshot({ path: `${OUT}/${file}-2-scatto-bloccato.png`, scale: 'css' }); await ctx.close(); return; }
  await pag.waitForTimeout(900);
  const ant = await pag.evaluate(() => {
    const f = window.__ultimaFoto || {}, img = document.querySelector('#foto-anteprima img'), L = innerWidth, A = innerHeight, v = [];
    for (const e of document.querySelectorAll('#foto-anteprima img, #foto-anteprima button, #foto-anteprima [data-stato]')) { const q = e.getBoundingClientRect(); if (q.width) v.push([e.tagName === 'IMG' ? 'foto' : e.dataset.salva !== undefined ? 'salva' : e.dataset.ancora !== undefined ? 'ancora' : 'stato', q, e.tagName === 'BUTTON']); }
    const fuori = v.filter(([, q]) => q.left < -1 || q.top < -1 || q.right > L + 1 || q.bottom > A + 1).map(([n, q]) => n + ' ' + [q.left, q.top, q.right, q.bottom].map(Math.round));
    const sov = []; for (let i = 0; i < v.length; i++) for (let j = i + 1; j < v.length; j++) { const a = v[i][1], b = v[j][1], w = Math.min(a.right, b.right) - Math.max(a.left, b.left), h = Math.min(a.bottom, b.bottom) - Math.max(a.top, b.top); if (w > 2 && h > 2) sov.push(v[i][0] + '×' + v[j][0]); }
    const piccoli = v.filter(([, q, b]) => b && Math.min(q.width, q.height) < 43.5).map(([n, q]) => n + ' ' + Math.round(q.width) + 'x' + Math.round(q.height));
    return { f, nat: [img.naturalWidth, img.naturalHeight], fuori, sov, piccoli, salva: document.querySelector('[data-salva]').textContent, stato: document.querySelector('#foto-anteprima [data-stato]').textContent, barra: document.getElementById('foto-barra').hidden, canvas: [document.getElementById('mondo').width, document.getElementById('mondo').height], hudAcceso: ['hud', 'pulsanti', 'stick', 'radio', 'schermo'].filter(id => { const e = document.getElementById(id); return e && !e.hidden && getComputedStyle(e).display !== 'none'; }) };
  });
  await pag.screenshot({ path: `${OUT}/${file}-3-anteprima.png`, scale: 'css' });
  const attesaW = Math.floor(W * Math.min(d.dpr, 4));
  ok(`${et}: la foto ha la risoluzione dello schermo (${ant.f.w}×${ant.f.h}, attesa ${attesaW} di larghezza) e il rapporto giusto`, ant.f.w >= attesaW * 0.98 && Math.abs(ant.f.w / ant.f.h - W / H) < 0.02, `${ant.f.w}×${ant.f.h}`);
  ok(`${et}: l'immagine dell'anteprima è davvero la foto (misure naturali = ${ant.f.w}×${ant.f.h}) e pesa più di 30 KB`, ant.nat[0] === ant.f.w && ant.nat[1] === ant.f.h && ant.f.byte > 30000, `naturale ${ant.nat}, ${ant.f.byte} byte`);
  ok(`${et}: dopo lo scatto la risoluzione del volo torna com'era (canvas ${ant.canvas})`, ant.canvas[0] <= Math.floor(W * Math.min(d.dpr, 4)) + 1);
  ok(`${et}: l'anteprima sta dentro lo schermo, senza sovrapposizioni${tocco ? ' e con pulsanti da 44 px' : ''}`, !ant.fuori.length && !ant.sov.length && (!tocco || !ant.piccoli.length), [...ant.fuori, ...ant.sov, ...ant.piccoli].join(' | '));
  ok(`${et}: nell'anteprima il pulsante dice «${tocco ? 'SAVE OR SHARE' : 'SAVE PHOTO'}» e i comandi della camera sono nascosti`, (!EN || ant.salva === (tocco ? 'SAVE OR SHARE' : 'SAVE PHOTO')) && ant.salva.length > 2 && ant.barra, ant.salva);
  ok(`${et}: nella foto non c'è l'HUD (resta spento)`, !ant.hudAcceso.length, ant.hudAcceso.join(' '));

  // 6. SAVE
  if (tocco) {
    await premi(pag, true, '[data-salva]'); await pag.waitForTimeout(600);
    const c = await pag.evaluate(() => ({ c: window.__condivisioni, stato: document.querySelector('#foto-anteprima [data-stato]').textContent }));
    ok(`${et}: SAVE OR SHARE apre il foglio di condivisione con un file jpeg (da lì «Salva immagine» la mette in Foto)`, c.c.length === 1 && c.c[0].n === 1 && c.c[0].tipo === 'image/jpeg' && /^pacifico-\d{8}-\d{6}\.jpg$/.test(c.c[0].nome) && c.c[0].byte === ant.f.byte && (!EN || c.stato === 'SHARED') && c.stato.length > 1, JSON.stringify(c));
    await pag.evaluate(() => { window.__rifiutaCondivisione = true; });
    const dl = pag.waitForEvent('download', { timeout: 20000 }).catch(() => null);
    await premi(pag, true, '[data-salva]'); const dw = await dl;
    ok(`${et}: se la condivisione è rifiutata, la foto si scarica lo stesso (ripiego)`, !!dw);
    if (dw) { await dw.saveAs(`${OUT}/${file}-foto.jpg`); }
  } else {
    const dl = pag.waitForEvent('download', { timeout: 30000 }).catch(() => null);
    await premi(pag, false, '[data-salva]'); const dw = await dl;
    let letto = null; if (dw) { const f = `${OUT}/${file}-foto.jpg`; await dw.saveAs(f); letto = misuraJpeg(fs.readFileSync(f)); }
    ok(`${et}: SAVE PHOTO col mouse scarica un jpg vero, ${ant.f.w}×${ant.f.h}`, !!dw && !!letto && letto.w === ant.f.w && letto.h === ant.f.h && /^pacifico-\d{8}-\d{6}\.jpg$/.test(dw.suggestedFilename()), dw ? dw.suggestedFilename() + ' ' + JSON.stringify(letto) : 'nessun download');
    ok(`${et}: dopo il salvataggio il messaggio dice SAVED …`, await pag.evaluate(en => { const t = document.querySelector('#foto-anteprima [data-stato]').textContent; return en ? /^SAVED pacifico-/.test(t) : t.includes('pacifico-'); }, EN));
  }

  // 7. TAKE ANOTHER, poi (Mac) la tastiera: Spazio scatta, Invio salva, Esc torna indietro
  await premi(pag, tocco, '[data-ancora]'); await pag.waitForTimeout(500);
  ok(`${et}: TAKE ANOTHER riporta ai comandi della camera`, await pag.evaluate(() => document.getElementById('foto-anteprima').hidden && !document.getElementById('foto-barra').hidden));
  if (!tocco) {
    await pag.keyboard.press('Space');
    const k = await pag.waitForFunction(() => !document.getElementById('foto-anteprima').hidden, null, { timeout: 240000 }).then(() => true, () => false);
    ok(`${et}: la barra spaziatrice scatta`, k);
    if (k) {
      const dl2 = pag.waitForEvent('download', { timeout: 30000 }).catch(() => null);
      await pag.keyboard.press('Enter'); const d2 = await dl2;
      ok(`${et}: Invio nell'anteprima salva (e il gioco non riprende il volo)`, !!d2 && await pag.evaluate(() => window.__volo.modo() === 'pausa' && document.body.classList.contains('foto')));
      await pag.keyboard.press('Escape'); await pag.waitForTimeout(300);
      ok(`${et}: Esc nell'anteprima torna alla camera`, await pag.evaluate(() => document.getElementById('foto-anteprima').hidden && !document.getElementById('foto-barra').hidden && document.body.classList.contains('foto')));
    }
  }

  // 7b. FOCUS BLUR (profondità di campo vera): la stessa inquadratura con e senza. Con FOCUS BLUR lo sfondo (mare, isola, cielo) perde dettaglio, l'aereo no.
  {
    const misura = nomeFile => pag.evaluate(async ([nome]) => {   // l'energia dei dettagli (differenza tra pixel vicini) in una griglia 12×16 sulla foto dell'anteprima
      const img = document.querySelector('#foto-anteprima img'), cw = Math.min(img.naturalWidth, 1200), ch = Math.round(cw * img.naturalHeight / img.naturalWidth);
      const c = document.createElement('canvas'); c.width = cw; c.height = ch; const x = c.getContext('2d', { willReadFrequently: true }); x.drawImage(img, 0, 0, cw, ch);
      const d = x.getImageData(0, 0, cw, ch).data, C = 12, R = 16, e = new Array(C * R).fill(0), n = new Array(C * R).fill(0);
      const g = (px, py) => { const k = (py * cw + px) * 4; return 0.299 * d[k] + 0.587 * d[k + 1] + 0.114 * d[k + 2]; };
      for (let py = 0; py < ch - 1; py++) for (let px = 0; px < cw - 1; px++) { const b = Math.min(R - 1, Math.floor(py / ch * R)) * C + Math.min(C - 1, Math.floor(px / cw * C)); const v = g(px, py); e[b] += Math.abs(v - g(px + 1, py)) + Math.abs(v - g(px, py + 1)); n[b] += 2; }
      return { C, R, e: e.map((v, i) => v / Math.max(1, n[i])), fuoco: (window.__ultimaFoto || {}).fuoco, jpg: c.toDataURL('image/jpeg', 0.9) };
    }, [nomeFile]);
    const scattaEMisura = async () => {
      await premi(pag, tocco, '[data-scatta]');
      await pag.waitForFunction(() => !document.getElementById('foto-anteprima').hidden, null, { timeout: 240000 });
      await pag.waitForTimeout(500); return misura();
    };
    await premi(pag, tocco, '[data-filtro="nessuno"]'); await pag.waitForTimeout(200);   // senza filtro: la grana non sporca il confronto
    const chip = await pag.evaluate(() => { const b = document.querySelector('[data-dof]'), q = b ? b.getBoundingClientRect() : { width: 0, height: 0 }; return { premuto: b && b.getAttribute('aria-pressed'), acceso: b && b.classList.contains('on'), w: q.width, h: q.height, testo: b && b.textContent }; });
    ok(`${et}: il pulsante FOCUS BLUR è acceso (si è acceso sopra)${tocco ? ' ed è alto almeno 44 px' : ''}`, chip.premuto === 'true' && chip.acceso && chip.w > 0 && (!tocco || Math.min(chip.w, chip.h) >= 43.5) && (!EN || chip.testo === 'FOCUS BLUR'), JSON.stringify(chip));
    const A = await scattaEMisura(); fs.writeFileSync(`${OUT}/${file}-5-blur-si.jpg`, Buffer.from(A.jpg.split(',')[1], 'base64'));
    await premi(pag, tocco, '[data-ancora]'); await pag.waitForTimeout(300);
    await premi(pag, tocco, '[data-dof]'); await pag.waitForTimeout(200);
    ok(`${et}: il clic su FOCUS BLUR lo spegne e lo dice (e il velo dal vivo sparisce)`, await pag.evaluate(() => { const b = document.querySelector('[data-dof]'); return b.getAttribute('aria-pressed') === 'false' && !b.classList.contains('on') && document.getElementById('foto-dof').hidden; }));
    const B = await scattaEMisura(); fs.writeFileSync(`${OUT}/${file}-6-blur-no.jpg`, Buffer.from(B.jpg.split(',')[1], 'base64'));
    await premi(pag, tocco, '[data-ancora]'); await pag.waitForTimeout(300);
    await premi(pag, tocco, '[data-dof]'); await pag.waitForTimeout(200);   // lo si lascia com'era (acceso)
    const somma = (v, idx) => idx.reduce((t, i) => t + v[i], 0), tutti = [...B.e.keys()];
    const nelCentro = i => { const x = ((i % B.C) + 0.5) / B.C, y = (Math.floor(i / B.C) + 0.5) / B.R; return x > 0.3 && x < 0.7 && y > 0.25 && y < 0.75; };
    const fuori = tutti.filter(i => !nelCentro(i)), centro = tutti.filter(nelCentro);
    const medio = [...fuori.map(i => B.e[i])].sort((a, b) => a - b)[Math.floor(fuori.length / 2)];
    const sfondo = fuori.filter(i => B.e[i] >= medio), soggetto = [...centro].sort((a, b) => B.e[b] - B.e[a]).slice(0, Math.max(3, Math.round(centro.length * 0.3)));
    const rSfondo = somma(A.e, sfondo) / Math.max(1e-9, somma(B.e, sfondo)), rSoggetto = (r => r[Math.floor(r.length / 2)])(soggetto.map(i => A.e[i] / Math.max(1e-9, B.e[i])).sort((a, b) => a - b)), dettaglio = somma(B.e, sfondo) / sfondo.length;
    ok(`${et}: con BLUR la foto dice che la profondità c'è (stato ok, parte a fuoco e parte sfocata); senza BLUR dice «spento»`, A.fuoco && A.fuoco.stato === 'ok' && A.fuoco.nitidi > 0 && A.fuoco.sfocati > 0.05 && B.fuoco && B.fuoco.stato === 'spento', JSON.stringify([A.fuoco, B.fuoco && B.fuoco.stato]));
    ok(`${et}: lo sfondo ha dettagli da sfocare in questa inquadratura (prova significativa)`, dettaglio > 0.8, `energia media ${dettaglio.toFixed(2)}`);
    ok(`${et}: con BLUR lo sfondo perde almeno il 35 % dei dettagli (mare, isola, nuvole più morbidi)`, rSfondo < 0.65, `rapporto ${rSfondo.toFixed(2)} (con/senza)`);
    ok(`${et}: l'aereo resta nitido (nei blocchi con più dettaglio al centro, in mediana, restano almeno all'85 %)`, rSoggetto > 0.85, `rapporto ${rSoggetto.toFixed(2)}`);
    ok(`${et}: dopo le foto con e senza BLUR la camera si trascina ancora e il gioco disegna (nessuno stato della scheda rimasto cambiato)`, await (async () => {
      const a = await buffer(pag);
      if (tocco) { await g.giu([{ x: W * 0.5, y: H * 0.3, id: 1 }]); for (let i = 1; i <= 5; i++) { await g.muovi([{ x: W * 0.5 - i * W * 0.04, y: H * 0.3, id: 1 }]); await pag.waitForTimeout(40); } await g.su([{ x: W * 0.3, y: H * 0.3, id: 1 }]); }
      else { await pag.mouse.move(W * 0.5, H * 0.3); await pag.mouse.down(); await pag.mouse.move(W * 0.3, H * 0.3, { steps: 6 }); await pag.mouse.up(); }
      await pag.waitForTimeout(600); const b = await buffer(pag); return diversi(a, b) && b.length > 40000;
    })());
  }

  // 8. DONE → menu di pausa → RESUME
  await premi(pag, tocco, '[data-esci]'); await pag.waitForTimeout(500);
  ok(`${et}: DONE torna al menu di pausa`, await pag.evaluate(() => window.__volo.modo() === 'pausa' && !document.body.classList.contains('foto') && document.getElementById('foto-barra').hidden && !document.getElementById('riprendi').hidden));
  await pag.screenshot({ path: `${OUT}/${file}-4-pausa.png`, scale: 'css' });
  await premi(pag, tocco, '#riprendi'); await pag.waitForTimeout(600);
  ok(`${et}: RESUME riprende il volo`, await pag.evaluate(() => window.__volo.modo() === 'volo'));
  ok(`${et}: console senza errori, nessuna risorsa mancante`, !errs.length && !mancanti.length, [...errs, ...mancanti].slice(0, 3).join(' | '));
  await ctx.close();
}

const scelti = process.argv.slice(2);
const motori = await motoriProva();
console.log('motori:', motori.map(m => m.nome).join(', '), '· foto in', OUT);
for (const m of motori) {
  for (const d of DISPOSITIVI) {
    if (scelti.length && !scelti.includes(d.famiglia)) continue;
    console.log(`--- ${m.nome} ${d.nome} ${d.W}x${d.H} (dpr ${d.dpr}${d.tocco ? ', tocco' : ', mouse'})`);
    try { await prova(m, d, ''); } catch (e) { ok(`${m.nome} ${d.nome}: la prova arriva in fondo`, false, String(e.message).split('\n')[0]); }
    // il Mac anche senza blocco del puntatore (Safari su iPadOS col trackpad, WebKit di Playwright): la modalità foto non lo usa mai
    if (d.famiglia === 'desktop' && process.env.SENZA_BLOCCO !== '0') {
      console.log(`--- ${m.nome} ${d.nome} senza requestPointerLock`);
      try { await prova(m, d, 'senza-blocco'); } catch (e) { ok(`${m.nome} ${d.nome} senza blocco: la prova arriva in fondo`, false, String(e.message).split('\n')[0]); }
    }
  }
  await m.browser.close();
}
srv.close();
console.log(errori ? `${errori} problemi` : 'tutto a posto');
process.exit(errori ? 1 : 0);
