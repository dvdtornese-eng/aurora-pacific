// Prova nel browser dei segni della scuola di volo: stanno DAVANTI all'aereo, mai nel tratto camera-aereo (18/12, Davide: «nella
// scuola di volo le frecce e gli indicatori devono stare di fronte all'aereo, non dietro tra aereo e telecamera: altrimenti non
// vedo nulla»).
//   npm run build  (o vite build, prima)   poi   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-scuola-segni-browser.mjs [iphone|ipad|desktop ...]
// Per ogni dispositivo (iPhone e iPad in piedi e di lato, Mac) e per ogni visuale (da dietro, cabina, dorso, ala) fa partire la
// scuola, mette un segno alla volta (freccia a sinistra, a destra, su, giù, anello sul bersaglio, anello fuori schermo, anello
// sulla pista) e misura (scena.info().segniScuola): ogni segno sta più lontano dell'aereo dalla camera di almeno OLTRE_AEREO metri,
// lungo l'asse e in linea d'aria, e dentro lo schermo. Salva una foto per caso in $FOTO (o /tmp/scuola-segni).
// PROVA_SOLO_FOTO=1: solo le foto (per mettere a confronto una build vecchia, senza le misure). VISUALI=dietro,cabina; CASI=sx,su ...
// Motori: WebKit se installato, altrimenti Chromium col profilo del dispositivo (vedi comune.mjs, motoriProva).
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { DISPOSITIVI, motoriProva, PAC, RAD, cartellaFoto } from './comune.mjs';

const mem = new Map();
globalThis.localStorage = { getItem: k => (mem.has(k) ? mem.get(k) : null), setItem: (k, v) => { mem.set(k, String(v)); }, removeItem: k => { mem.delete(k); } };
const C = await import(path.join(PAC, 'src/carriera.js'));
C.cambiaProfilo('Prova', 'TORNY');
const c0 = C.leggi(); c0.punti = 9000; c0.voli = 12; c0.vittorie = 40; c0.aereo = 'p51'; c0.agg = Date.now(); C.sostituisci(c0, true);
const VERA = mem.get('aurora-pacifico:carriera');
const { VERSIONE_REGOLE } = await import(path.join(PAC, 'src/registro.js'));
const REG = JSON.stringify({ v: VERSIONE_REGOLE, seme: 1, modalita: 'dogfight', righe: [[0, 0, 0, 10]], aereo: 'p51' });
const { OLTRE_AEREO } = await import(path.join(PAC, 'src/scuola-segni.js'));

const mime = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.webp': 'image/webp', '.png': 'image/png', '.glb': 'model/gltf-binary', '.woff2': 'font/woff2', '.mp3': 'audio/mpeg', '.ogg': 'audio/ogg', '.webmanifest': 'application/manifest+json' };
const srv = http.createServer((q, r) => {
  const u = new URL(q.url, 'http://x'); let p = u.pathname;
  const json = o => { r.setHeader('content-type', 'application/json'); r.end(JSON.stringify(o)); };
  if (p === '/api/sessione.php') return json({ autenticato: true, csrf: 'tok', utente: 'davide' });
  if (p === '/api/gestione.php') {
    const az = u.searchParams.get('azione');
    if (az === 'giochi.salvataggio') return json({ dati: JSON.parse(VERA), giro: 3, aggiornato: '2026-12-18' });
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
const out = cartellaFoto('scuola-segni');
const SOLO_FOTO = !!process.env.PROVA_SOLO_FOTO;
const scelti = process.argv.slice(2);
const VISUALI = (process.env.VISUALI || 'dietro,cabina,dorso,ala').split(',');
// i casi: il passo della scuola (per il titolo nell'HTML) e i segni da mostrare (si calcolano nella pagina a ogni fotogramma)
const CASI = { sx: 0, dx: 1, su: 2, giu: 3, anello: 7, fuori: 7, pista: 18 };
const SCELTI = (process.env.CASI || Object.keys(CASI).join(',')).split(',');

const motori = await motoriProva();
console.log('motori:', motori.map(m => m.nome).join(', '));
for (const m of motori) {
  for (const d of DISPOSITIVI) {
    if (scelti.length && !scelti.includes(d.famiglia)) continue;
    const { W, H } = d, tocco = d.tocco, et = `${m.nome} ${d.nome} ${W}x${H}`;
    const ctx = await m.browser.newContext({ viewport: { width: W, height: H }, hasTouch: tocco, isMobile: tocco, deviceScaleFactor: 1, userAgent: d.ua });
    await ctx.addInitScript(([v, r]) => { localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', r); }, [VERA, REG]);
    const p = await ctx.newPage(); const errs = [];
    p.on('pageerror', e => { errs.push(e.message); console.error('[pageerror]', e.message); });
    await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0`);
    await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 120000 });
    await p.waitForFunction(() => window.__volo.carriera().voli === 12, null, { timeout: 60000 });
    await p.evaluate(() => window.__volo.vaiScuola(1));
    await p.waitForFunction(() => window.__volo.modo() === 'volo' && window.__volo.partita()?.scuola && !document.getElementById('scuola-segno').hidden, null, { timeout: 120000 });
    for (const vis of VISUALI) {
      for (const caso of SCELTI) {
        await p.evaluate(([k, caso, vis]) => {
          window.__volo.impostaVisuale(vis);
          const s = window.__volo.partita(), S = s.scuola, P = S.lez.passi[k];
          S.p = k; S.a = 0; S.b = 0; S.da = s.passo; P.fatto = () => false;   // (solo per misurare: il passo resta fermo)
          // il bersaglio: 600 m davanti al muso (o dietro, per «fuori»); la pista: dove sta
          const dove = m => ({ x: s.pos[0] + s.dir[0] * m, y: s.pos[1] + s.dir[1] * m, z: s.pos[2] + s.dir[2] * m });
          P.segni = () => caso === 'anello' ? [{ t: 'bersaglio', ...dove(600), ok: false }] : caso === 'fuori' ? [{ t: 'bersaglio', ...dove(-600), ok: false }]
            : caso === 'pista' ? [{ t: 'meta', x: -2300, y: 40, z: 700, ok: false }] : [{ t: caso, ok: false }];
        }, [CASI[caso], caso, vis]);
        await p.waitForFunction(([k]) => document.querySelector('#scuola-segno .ss-titolo').textContent === window.__volo.partita().scuola.lez.passi[k].titolo, [CASI[caso]], { timeout: 60000 });
        await p.waitForTimeout(900);
        const mis = SOLO_FOTO ? null : await p.evaluate(() => window.__volo.info().segniScuola);
        await p.screenshot({ path: `${out}/${d.nome}-${vis}-${caso}.png` });
        if (SOLO_FOTO) continue;
        const nome = `${et} · ${vis} · ${caso}`;
        if (!mis || !mis.segni.length) { ok(`${nome}: i segni ci sono`, false, 'nessun segno misurato'); continue; }
        const minimo = mis.dAereo + OLTRE_AEREO - 0.5;
        const vicini = mis.segni.filter(g => g.z < minimo || g.dist < minimo);
        ok(`${nome}: ogni segno sta oltre l'aereo (camera-aereo ${mis.dAereo.toFixed(1)} m, segni da ${Math.min(...mis.segni.map(g => g.z)).toFixed(0)} m)`, !vicini.length,
          vicini.length ? `troppo vicini: ${vicini.map(g => `${g.t} ${g.z.toFixed(1)} m`).join(', ')}` : '');
        const fuoriSchermo = mis.segni.filter(g => g.x - g.mezza < -0.15 * g.mezza || g.x + g.mezza > mis.w + 0.15 * g.mezza || g.y - g.mezza < -0.15 * g.mezza || g.y + g.mezza > mis.h + 0.15 * g.mezza);
        ok(`${nome}: dentro lo schermo`, !fuoriSchermo.length, fuoriSchermo.length ? fuoriSchermo.map(g => `${g.t} (${g.x.toFixed(0)},${g.y.toFixed(0)}) r${g.mezza.toFixed(0)}`).join(', ') : '');
      }
    }
    ok(`${et}: nessun errore di pagina`, errs.length === 0, errs.join(' / ').slice(0, 200));
    await ctx.close();
  }
}
for (const m of motori) await m.browser.close();
srv.close();
if (errori) { console.error(`\n${errori} controlli falliti`); process.exit(1); }
console.log('\ntutto ok');
