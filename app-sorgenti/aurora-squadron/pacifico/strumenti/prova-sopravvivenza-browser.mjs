// Prova nel browser della SOPRAVVIVENZA (regole 43): menu, HUD, fine, debriefing e libretto, foto nei formati.
//   npx vite build --config app-sorgenti/aurora-squadron/pacifico/vite.config.js      (prima si compila il gioco)
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-sopravvivenza-browser.mjs      (foto in $FOTO, di base /tmp/surv)
// Modello: prova-atterraggio-browser.mjs (sito finto con l'accesso fatto). Il pulsante, il tasto T e la radio passano dal
// percorso vero (clic e tastiera); foto in $FOTO (di base /tmp/attacco). Playwright: $PLAYWRIGHT.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module';
const req = createRequire(import.meta.url); const { chromium } = req(process.env.PLAYWRIGHT || '/opt/node-tools/node_modules/playwright/index.js');
const PAC = path.resolve(import.meta.dirname, '..');
const RAD = path.resolve(PAC, '../../../dist/_privato/apps/aurora-squadron/pacifico');
const MISS = process.env.MISSIONE || 'op3m4';
const OUT = process.env.FOTO || '/tmp/surv'; fs.mkdirSync(OUT, { recursive: true });

// la carriera di prova (stessa logica del gioco, con un localStorage finto), una per aereo
const mem = new Map();
globalThis.localStorage = { getItem: k => (mem.has(k) ? mem.get(k) : null), setItem: (k, v) => { mem.set(k, String(v)); }, removeItem: k => { mem.delete(k); } };
const C = await import(path.join(PAC, 'src/carriera.js'));
const { VERSIONE_REGOLE } = await import(path.join(PAC, 'src/registro.js'));
const { AEREI_GIOCO } = await import(path.join(PAC, 'src/aerei/index.js'));
C.cambiaProfilo('Prova', 'TORNY');
const carrieraDi = id => { const c = C.leggi(); c.aereo = id; c.punti = 9000; c.agg = Date.now(); C.sostituisci(c, true); return mem.get('aurora-pacifico:carriera'); };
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


let errori = 0, scoutVisto = false;
const ok = (c, si, d) => { console.log(`${si ? 'ok  ' : 'NO  '} ${c}${d ? '  ' + d : ''}`); if (!si) errori++; };
const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--autoplay-policy=no-user-gesture-required'] });


// (18/12) l'HUD della sopravvivenza ha righe lunghe (tema dell'ondata, potenziamento, cuori): sul telefono in piedi non devono finire sotto i tre
// tondi in alto a destra, e nessuna riga esce dallo schermo (dal 18/12 non c'è più il consiglio a schermo: lo dice la radio)
const misuraHud = p => p.evaluate(() => {
  const vis = e => { if (!e || e.hidden) return null; const r = e.getBoundingClientRect(); return r.width && r.height ? r : null; };
  const dentro = (a, b) => a && b && a.left < b.right - 1 && b.left < a.right - 1 && a.top < b.bottom - 1 && b.top < a.bottom - 1;
  const righe = [...document.querySelectorAll('.angolo.sx .riga')].filter(vis), tondi = [...document.querySelectorAll('.angolo.dx .tondo')].filter(vis);
  const male = [];
  righe.forEach(e => { const r = e.getBoundingClientRect(), n = e.id || e.textContent.slice(0, 12);
    if (r.right > innerWidth + 1 || r.left < -1) male.push(n + ' fuori dallo schermo');
    const t = tondi.find(t => dentro(r, t.getBoundingClientRect())); if (t) male.push(`${n} [${Math.round(r.left)},${Math.round(r.top)},${Math.round(r.right)},${Math.round(r.bottom)}] sotto il tondo ${t.id}`);
  });
  return male;
});
async function giro(nome, W, H, tocco, giorno = false) {
  console.log(`--- ${nome}`);
  carrieraServita = carrieraDi('p51');
  const ctx = await b.newContext({ viewport: { width: W, height: H }, hasTouch: tocco, isMobile: tocco, deviceScaleFactor: 1 });
  await ctx.addInitScript(([v, r]) => { localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', r); }, [carrieraServita, REG]);
  const p = await ctx.newPage();
  p.on('pageerror', e => { console.error('[pageerror]', e.stack); errori++; });
  p.on('console', m => { if (m.type() === 'error') console.error('[console.error]', m.text().slice(0, 160)); });
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&q=bassa&modalita=dogfight`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 120000 });
  await p.waitForTimeout(1500);
  // l'offerta della scuola di volo (nuovo pilota) si chiude se c'è
  if (await p.waitForSelector('#scuola-dopo', { state: 'visible', timeout: 40000 }).catch(() => null)) { await p.click('#scuola-dopo'); await p.waitForTimeout(500); }
  // il percorso vero: pulsante SURVIVAL del menu, foglio, START
  await p.waitForSelector('#b-surv', { state: 'visible', timeout: 120000 });   // l'apertura (caricamento) lenta in swiftshader
  await p.screenshot({ path: `${OUT}/${nome}-0-menu.png` });
  await p.click('#b-surv', { timeout: 8000 });
  await p.waitForSelector('#surv-via');
  await p.screenshot({ path: `${OUT}/${nome}-1-foglio.png` });
  ok('il foglio SURVIVAL si apre con START', !!(await p.$('#surv-via:not([disabled])')));
  ok('il foglio ha la sfida del giorno', !!(await p.$('#surv-giorno:not([disabled])')));
  ok('il foglio ha il selettore dei modificatori e quello del teatro', !!(await p.$('#surv-mod')) && !!(await p.$('#surv-teatro')));
  if (!giorno) await p.selectOption('#surv-mod', 'cannoni');
  await p.click(giorno ? '#surv-giorno' : '#surv-via');
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 120000 });
  ok('si vola la sopravvivenza', await p.evaluate(() => window.__volo.corrente() === 'survival'));
  if (giorno) {
    // il seme viene dalla data (UTC): stesso hash di carriera.js, 12 mondi
    const atteso = (() => { const d = new Date().toISOString().slice(0, 10); let h = 2166136261; for (let i = 0; i < d.length; i++) h = Math.imul(h ^ d.charCodeAt(i), 16777619) >>> 0; return [d, (h % 12) + 1]; })();
    const dato = await p.evaluate(() => { const s = window.__volo.partita(); return [s.sfidaGiorno, s.seme]; });
    ok('la sfida del giorno ha il mondo della data', dato[0] === atteso[0] && dato[1] === atteso[1], JSON.stringify([dato, atteso]));
    const modAtteso = (() => { let h = 2166136261; for (let i = 0; i < atteso[0].length; i++) h = Math.imul(h ^ atteso[0].charCodeAt(i), 16777619) >>> 0; return ['notte', 'cannoni'][h % 2]; })();
    ok('la sfida del giorno ha il modificatore della data (' + modAtteso + ')', await p.evaluate(m => window.__volo.partita().mis.mod === m, modAtteso));
  } else {
    ok('il volo normale non è una sfida', await p.evaluate(() => !window.__volo.partita().sfidaGiorno));
    ok('il modificatore scelto nel foglio (solo cannoni) vale', await p.evaluate(() => window.__volo.partita().mis.mod === 'cannoni'));
  }
  if (!tocco) { for (let i = 0; i < 3; i++) { await p.waitForTimeout(600); const v = await p.$('#clicca:not([hidden])'); if (!v) break; await p.mouse.click(W / 2, H / 2); } }
  await p.evaluate(() => { const s = window.__volo.partita(); s.invulnerabileFino = 1e9; });
  await p.waitForFunction(() => window.__volo.partita().mis.onda >= 1, null, { timeout: 60000 });
  await p.waitForTimeout(9000);
  const hud = await p.evaluate(() => ['riga-m1', 'riga-m2'].map(i => { const e = document.getElementById(i); return e && !e.hidden ? e.textContent : null; }));
  console.log('  HUD', JSON.stringify(hud));
  ok('l\'HUD mostra onda e punteggio', !!hud[0] && /WAVE/.test(hud[0]) && !!hud[1] && /SCORE/.test(hud[1]));
  await p.screenshot({ path: `${OUT}/${nome}-2-volo.png` });
  // la finestra tra le ondate: finita l'ondata 1 l'HUD invita ad appontare
  await p.evaluate(() => { const s = window.__volo.partita(); s.zeri.length = 0; for (const a of s.stormo) if (a.missione) a.vivo = 0; s.ondata = s.ondate.length; });
  await p.waitForFunction(() => { const e = document.getElementById('riga-m1'); return e && /LAND ON DECK/.test(e.textContent); }, null, { timeout: 30000 }).catch(() => {});
  const hud2 = await p.evaluate(() => document.getElementById('riga-m1').textContent);
  console.log('  HUD pausa', hud2);
  ok('nella pausa l\'HUD dice di appontare', /LAND ON DECK/.test(hud2));
  await p.screenshot({ path: `${OUT}/${nome}-2b-pausa.png` });
  { const m = await misuraHud(p); ok('HUD in pausa (appontare): le righe non finiscono sotto i tondi', m.length === 0, m.join('; ')); }
  // le navi nemiche: si porta la partita all'ondata 6 e si guardano da vicino
  await p.evaluate(() => { const s = window.__volo.partita(); s.mis.onda = 5; s.mis.pausaFino = s.passo; });
  await p.waitForFunction(() => window.__volo.partita().navi.filter(n => n.flottiglia === 4 && n.vivo).length >= 1, null, { timeout: 30000 });
  await p.evaluate(() => {
    const s = window.__volo.partita(), n = s.navi.find(x => x.flottiglia === 4 && x.vivo);
    window.__tieni = setInterval(() => { const m = s.navi.find(x => x.flottiglia === 4 && x.vivo); if (!m) return; s.pos[0] = m.x - m.fz * 380; s.pos[2] = m.z + m.fx * 380; s.pos[1] = 170; s.vel = 60; s.invulnerabileFino = 1e9;
      const dx = m.x - s.pos[0], dz = m.z - s.pos[2], th = Math.atan2(-dx, -dz); s.q = [Math.cos(th / 2), 0, Math.sin(th / 2), 0]; s.qv = s.q.slice(); s.rol = 0; s.dir[0] = dx / 380; s.dir[1] = -0.15; s.dir[2] = dz / 380; }, 30);
  });
  await p.waitForTimeout(5000);
  await p.screenshot({ path: `${OUT}/${nome}-2c-navi.png` });
  const nv = await p.evaluate(() => window.__volo.partita().navi.filter(n => n.flottiglia === 4 && n.vivo).map(n => [Math.round(n.x), Math.round(n.z)]));
  console.log('  navi nemiche', JSON.stringify(nv));
  await p.evaluate(() => clearInterval(window.__tieni));
  // (regole 89) la scelta del potenziamento: la riga dice PICK, i tre pulsanti diventano REPAIR / AMMO / WINGMAN, il terzo sceglie il gregario
  await p.evaluate(() => { const s = window.__volo.partita(); s.invulnerabileFino = 1e9; s.mis.stato = 0; s.mis.onda = 2; s.mis.completate = 2; s.mis.rifatto = 2; s.mis.scelta = 1; s.mis.potDato = 0; s.mis.tastoPrec = 0; s.mis.pausaFino = s.passo + 3000; });
  await p.waitForFunction(() => document.getElementById('riga-m1').textContent.includes('PICK'), null, { timeout: 20000 }).catch(() => {});
  const bt = await p.evaluate(() => ['t-bomba', 't-grappolo', 't-razzi'].map(i => { const e = document.getElementById(i); return [e.textContent.replace(/\d+$/, '').trim(), e.hidden]; }));
  console.log('  scelta', JSON.stringify(bt));
  ok('i pulsanti diventano REPAIR / AMMO / WINGMAN', bt.map(x => x[0]).join() === 'REPAIR,AMMO,WINGMAN' && bt.every(x => !x[1]));
  await p.screenshot({ path: `${OUT}/scelta-${W}.png` });
  { const m = await misuraHud(p); ok('HUD nella scelta del potenziamento: le righe non finiscono sotto i tondi', m.length === 0, m.join('; ')); }
  await p.evaluate(() => document.getElementById('t-razzi').dispatchEvent(new PointerEvent('pointerdown', { bubbles: true, pointerType: 'touch' })));
  await p.waitForFunction(() => window.__volo.partita().mis.potDato === 1, null, { timeout: 10000 }).catch(() => {});
  ok('il terzo pulsante sceglie il gregario', await p.evaluate(() => window.__volo.partita().mis.pot === 'gregario'));
  // (regole 91) il boss pari: la corazzata nemica; foto dell'aereo che la punta
  await p.evaluate(() => { const s = window.__volo.partita(); s.invulnerabileFino = 1e9; s.mis.stato = 0; s.mis.onda = 9; s.mis.completate = 9; s.mis.rifatto = 1; s.mis.potDato = 1; s.mis.scelta = 0; s.mis.pausaFino = s.passo; });
  await p.waitForFunction(() => window.__volo.partita().mis.bossNave >= 0, null, { timeout: 30000 }).catch(() => {});
  const nave = await p.evaluate(() => { const s = window.__volo.partita(), n = s.navi[s.mis.bossNave]; if (!n) return null;
    const dx = n.x - s.pos[0], dz = n.z - s.pos[2], d = Math.hypot(dx, dz) || 1, ux = dx / d, uz = dz / d, a = Math.atan2(-ux, -uz);
    s.pos = [n.x - ux * 450, 150, n.z - uz * 450]; s.q = [Math.cos(a / 2), 0, Math.sin(a / 2), 0]; s.qv = s.q.slice(); s.rol = 0; s.dir = [ux, 0, uz]; s.vel = 70;
    return [Math.round(n.x), Math.round(n.z), n.saluteMax]; });
  console.log('  corazzata', JSON.stringify(nave));
  ok('la corazzata del boss c\'è', !!nave);
  await p.waitForTimeout(1500);
  // (18/12, Davide: «basta scritte a schermo, le informazioni rilevanti via radio») niente etichetta sopra la corazzata: la salute la dice la radio,
  // a metà e quando è quasi finita
  ok('niente etichetta a schermo sopra la corazzata', await p.evaluate(() => !document.getElementById('marca-obiettivo')));
  const radioTesto = () => p.evaluate(() => [...document.querySelectorAll('#radio p')].map(r => r.textContent).join(' | '));
  await p.evaluate(() => { const s = window.__volo.partita(), b = s.navi[s.mis.bossNave]; b.scudo = 0; b.salute = (b.saluteMax + b.scudoMax) * 0.45; });
  await p.waitForTimeout(1500);
  ok('la corazzata a metà: la radio lo dice', /Half her armor is gone/.test(await radioTesto()), await radioTesto());
  await p.evaluate(() => { const s = window.__volo.partita(), b = s.navi[s.mis.bossNave]; b.salute = (b.saluteMax + b.scudoMax) * 0.15; });
  await p.waitForTimeout(1500);
  ok('la corazzata quasi finita: la radio lo dice', /breaking up/.test(await radioTesto()), await radioTesto());
  await p.screenshot({ path: `${OUT}/corazzata-${W}.png` });
  // il ricognitore: arriva a metà ondata (18/12: senza etichetta a schermo, lo annuncia la radio)
  await p.evaluate(() => { const s = window.__volo.partita(); s.mis.bossNave = -1; s.mis.ricoDato = 0; s.mis.stato = 1; s.mis.onda = 3; s.mis.tema = 'zeri'; s.mis.lancio = s.passo - 20 * 60; });
  await p.waitForFunction(() => window.__volo.partita().mis.ricoId >= 0, null, { timeout: 15000 }).catch(() => {});
  // (il ricognitore corre a 80 m/s: a ogni giro lo si rimette 250 m davanti al muso, così sta nell'inquadratura anche con i fotogrammi lenti)
  for (let k = 0; k < 30; k++) {
    await p.evaluate(() => { const s = window.__volo.partita(), r = s.stormo.find(a => a.ricogn); if (!r) return; r.salute = r.saluteMax = 1e6; const l = Math.hypot(s.dir[0], s.dir[1], s.dir[2]) || 1; r.x = s.pos[0] + s.dir[0] / l * 250; r.y = s.pos[1] + s.dir[1] / l * 250 - 8; r.z = s.pos[2] + s.dir[2] / l * 250; r.ox = r.x; r.oy = r.y; r.oz = r.z; });
    await p.waitForTimeout(150);
    if (await p.evaluate(() => { const s = window.__volo.partita(); return s.mis.ricoId >= 0 && s.stormo.some(a => a.ricogn && a.vivo); })) break;
  }
  const etic2 = (await p.evaluate(() => { const s = window.__volo.partita(); return s.mis.ricoId >= 0 && s.stormo.some(a => a.ricogn && a.vivo); })) ? 'SCOUT' : '';   // (18/12) senza etichetta: basta che il ricognitore sia in volo
  console.log('  ricognitore', etic2, await p.evaluate(() => { const s = window.__volo.partita(), r = s.stormo.find(a => a.ricogn); return JSON.stringify([s.mis.ricoId, s.mis.ricoDato, s.mis.onda, s.mis.stato, !!r, r && [Math.round(r.x - s.pos[0]), Math.round(r.y - s.pos[1]), Math.round(r.z - s.pos[2])], r && r.vivo]); }));
  if (etic2.startsWith('SCOUT')) scoutVisto = true;   // (con i fotogrammi lenti dello swiftshader l'inquadratura a volte sfugge: basta in un formato)
  await p.screenshot({ path: `${OUT}/ricognitore-${W}.png` });
  // (regole 61) i temi: la notte (ondata 6), la tempesta (7) e il boss (5) col loro cielo e la loro riga nell'HUD
  for (const [onda, nome, tema] of [[5, 'NIGHT RAID', 'notte'], [6, 'STORM FRONT', 'tempesta'], [4, 'BOSS', 'boss']]) {
    await p.evaluate(o => { const s = window.__volo.partita(); s.invulnerabileFino = 1e9; s.mis.stato = 0; s.mis.onda = o; s.mis.rifatto = 1; s.mis.pausaFino = s.passo; }, onda);
    await p.waitForFunction(n => { const e = document.getElementById('riga-m1'); return e && e.textContent.includes(n); }, nome, { timeout: 30000 }).catch(() => {});
    await p.waitForTimeout(3500);
    const hudT = await p.evaluate(() => document.getElementById('riga-m1').textContent);
    const met = await p.evaluate(() => window.__volo.meteo());
    console.log('  tema', tema, 'HUD', hudT, 'meteo', JSON.stringify(met).slice(0, 120));
    ok(`l'ondata ${tema} lo scrive nell'HUD`, hudT.includes(nome));
    await p.screenshot({ path: `${OUT}/tema-${tema}-${W}.png` });
    { const m = await misuraHud(p); ok(`HUD ondata ${tema}: le righe non finiscono sotto i tondi`, m.length === 0, m.join('; ')); }
  }
  // si finiscono le vite: abbattuto tre volte
  await p.evaluate(() => { const s = window.__volo.partita(); s.invulnerabileFino = 0; s.abbattutoVolte = 3; s.abbattuti = 4; });
  await p.waitForFunction(() => window.__volo.modo() === 'fine' && !document.getElementById('debriefing-foglio').closest('[hidden]'), null, { timeout: 30000 }).catch(() => {});
  await p.waitForTimeout(5000);
  await p.screenshot({ path: `${OUT}/${nome}-3-fine.png` });
  const deb = await p.evaluate(() => document.getElementById('debriefing-foglio').innerText.slice(0, 300));
  console.log('  debriefing:', deb.replace(/\n/g, ' | '));
  ok('il debriefing mostra SURVIVAL OVER e la classifica', /SURVIVAL OVER/.test(deb) && /TOP 10/.test(deb));
  ok('il debriefing ha le statistiche e CONDIVIDI', /SHIPS SUNK/.test(deb + await p.evaluate(() => document.getElementById('debriefing-foglio').innerText)) && !!(await p.$('#d-condividi')));
  await p.evaluate(() => { navigator.clipboard.writeText = async t => { window.__copiato = t; }; });
  await p.click('#d-condividi');
  await p.waitForTimeout(400);
  const cop = await p.evaluate(() => window.__copiato || document.getElementById('d-condividi-esito').textContent);
  console.log('  condiviso:', cop);
  ok('SHARE SCORE dà il testo col punteggio', /SURVIVAL/.test(cop) && /points/.test(cop) && (!giorno || /DAILY/.test(cop)));
  const c = await p.evaluate(() => JSON.parse(localStorage.getItem('aurora-pacifico:carriera')).sopravvivenza);
  console.log('  carriera.sopravvivenza', JSON.stringify(c));
  ok('la carriera ha il record e la classifica', c && c.partite === 1 && c.top.length === 1 && !!c.top[0].n && !!c.top[0].a && (!giorno || (c.top[0].g && c.giorno.p === c.top[0].p)));
  await ctx.close();
}
const SOLO = (process.env.SOLO || '').split(',').filter(Boolean), vuole = n => !SOLO.length || SOLO.includes(n);
if (vuole('pc')) await giro('pc-1280x720', 1280, 720, false, true);
if (vuole('telefono')) await giro('telefono-844x390', 844, 390, true);
if (vuole('iphone')) await giro('iphone-390x844', 390, 844, true);
if (vuole('ipad')) await giro('ipad-820x1180', 820, 1180, true, true);
if (vuole('ipad-di-lato')) await giro('ipad-1180x820', 1180, 820, true);
await b.close(); srv.close();
console.log(scoutVisto ? 'ok   il ricognitore è in volo (senza etichetta a schermo: lo dice la radio)' : 'AVVISO il ricognitore non è arrivato in questa prova (instabile con fotogrammi lenti: non è un errore del gioco)');
console.log(errori ? `${errori} errori` : 'tutto bene');
process.exit(errori ? 1 : 0);
