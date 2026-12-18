// Aurora Squadron: Pacific 1942 — prova «un solo aereo» del giocatore (18/12, Icaro). Difetto: l'aereo del giocatore si vede DOPPIO
// (due modelli sovrapposti nello stesso punto: il ripiego Wildcat sotto il modello vero, il modello di prima rimasto nel gruppo dopo un
// cambio d'aereo, un gregario o un nemico messo sopra il giocatore). Qui si carica la scena vera e si contano i pezzi:
//   · nel gruppo dell'aereo (`__scena.aereo`) UN solo modello (nodo con `userData.occhi`), e visibile;
//   · fuori dal modello si vede solo il disco dell'elica (shader) o un lampo (additivo): nessuna mesh del ripiego a colori;
//   · dentro il modello UN solo «Corpo» visibile, e nessuna coppia di mesh visibili con la stessa forma nello stesso punto;
//   · nessun altro aereo (istanze dei nemici e dei gregari, mesh grosse fuori dal gruppo) a meno di 6 m dal giocatore;
//   · dopo un cambio d'aereo veloce nell'hangar (a, poi b, poi quello provato) resta UN solo modello, quello giusto.
// Si guardano tre momenti: menu/hangar, in volo (3 s dopo il via), dopo il cambio d'aereo. Le mesh su strati che la camera non vede
// (la sagoma delle ombre) non contano. Uso (dopo `npm run build`, una prova alla volta, SwiftShader è lento):
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-aereo-unico-browser.mjs [larghezza altezza]   (SOLO=f6f,p51,f4u,tbf: quali aerei)
// Gli aerei di default: f6f e altri tre (p51 il riferimento, f4u e tbf). Esce con 1 se qualcosa non va. Non è nella build (serve il browser).
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { PAC, RAD, lanciaBrowser } from './comune.mjs';

const AEREI = (process.env.SOLO || 'f6f,p51,f4u,tbf').split(',');
const [W, H] = [+process.argv[2] || 844, +process.argv[3] || 390];
const mem = new Map();
globalThis.localStorage = { getItem: k => (mem.has(k) ? mem.get(k) : null), setItem: (k, v) => { mem.set(k, String(v)); }, removeItem: k => { mem.delete(k); } };
const C = await import(path.join(PAC, 'src/carriera.js'));
const { VERSIONE_REGOLE } = await import(path.join(PAC, 'src/registro.js'));
const { SCHEDA } = await import(path.join(PAC, 'src/aerei/index.js'));
const REG = JSON.stringify({ v: VERSIONE_REGOLE, seme: 1, modalita: 'dogfight', righe: [[0, 0, 0, 10]], aereo: 'p51' });
const mime = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.webp': 'image/webp', '.png': 'image/png', '.glb': 'model/gltf-binary', '.woff2': 'font/woff2', '.mp3': 'audio/mpeg', '.wasm': 'application/wasm', '.ogg': 'audio/ogg' };
let car = '';
const srv = http.createServer((q, r) => {
  const u = new URL(q.url, 'http://x'); let p = u.pathname;
  const json = o => { r.setHeader('content-type', 'application/json'); r.end(JSON.stringify(o)); };
  if (p === '/api/sessione.php') return json({ autenticato: true, csrf: 'tok', utente: 'davide' });
  if (p === '/api/gestione.php') {
    const az = u.searchParams.get('azione');
    if (az === 'giochi.salvataggio') return json({ dati: JSON.parse(car), giro: 3, aggiornato: 'x' });
    if (az === 'giochi.salva') { q.resume(); return json({ salvato: true, giro: 4 }); }
    r.statusCode = 404; return r.end();
  }
  const B = '/apps/aurora-squadron/pacifico/';
  if (!p.startsWith(B)) { r.statusCode = 404; return r.end(); }
  p = p.slice(B.length) || 'index.html';
  const f = path.join(RAD, p);
  if (!f.startsWith(RAD) || !fs.existsSync(f) || fs.statSync(f).isDirectory()) { r.statusCode = 404; return r.end(); }
  r.setHeader('content-type', mime[path.extname(f)] || 'application/octet-stream'); fs.createReadStream(f).pipe(r);
}).listen(0);
const port = srv.address().port;
const b = await lanciaBrowser({ args: ['--no-sandbox', '--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--autoplay-policy=no-user-gesture-required'] });

let errori = 0;
const ok = (nome, si, d = '') => { console.log(`${si ? 'ok  ' : 'NO  '} ${nome}${d ? '  ' + d : ''}`); if (!si) errori++; };

// Dentro la pagina: conta i pezzi dell'aereo del giocatore (gruppo `__scena.aereo`) e cosa c'è vicino a lui.
const CONTA = () => {
  const S = window.__scena, g = S.aereo, cam = S.camera;
  S.scena.updateMatrixWorld(true);
  const V = g.position.constructor, v = new V(), w = new V();
  const sotto = (o, r) => { for (let x = o; x; x = x.parent) if (x === r) return true; return false; };
  const vis = (o, r) => { for (let x = o; x && x !== r.parent; x = x.parent) if (!x.visible) return false; return true; };
  const visibile = m => m.isMesh && vis(m, g) && m.layers.test(cam.layers);   // lo strato delle ombre la camera non lo vede
  const modelli = g.children.filter(c => c.userData && c.userData.occhi);
  const vivi = modelli.filter(c => c.visible);
  const modello = vivi[0];
  const fuori = [], dentro = [];
  g.traverse(m => {
    if (!visibile(m)) return;
    if (vivi.some(c => sotto(m, c))) { dentro.push(m); return; }   // sotto un modello (anche un secondo, se c'è)
    const mt = [].concat(m.material || [])[0] || {};
    const disco = !!(mt.uniforms && mt.uniforms.uFase), lampo = mt.blending === 2;   // AdditiveBlending
    if (!disco && !lampo) fuori.push((m.name || m.parent.name || m.geometry.type) + ' (' + Math.round(m.geometry.attributes.position ? m.geometry.attributes.position.count : 0) + ' vertici)');
  });
  const tri = m => (m.geometry.index ? m.geometry.index.count : m.geometry.attributes.position.count) / 3;
  const corpi = dentro.filter(m => m.name === 'Corpo').length;
  // due mesh visibili con la stessa forma nello stesso posto (stessi triangoli e scatola del mondo, al centimetro): un secondo modello sovrapposto
  const chiavi = new Map(), doppie = [];
  for (const m of dentro) {
    if (tri(m) < 100) continue;
    m.geometry.computeBoundingBox && !m.geometry.boundingBox && m.geometry.computeBoundingBox();
    const bb = m.geometry.boundingBox; if (!bb) continue;
    const a = bb.min.clone().applyMatrix4(m.matrixWorld), z = bb.max.clone().applyMatrix4(m.matrixWorld);
    const k = [tri(m), a.x, a.y, a.z, z.x, z.y, z.z].map(n => Math.round(n * 20)).join(',');
    if (chiavi.has(k)) doppie.push(m.name + ' = ' + chiavi.get(k)); else chiavi.set(k, m.name || '?');
  }
  // altri aerei vicino al giocatore: istanze dei nemici e dei gregari, mesh grosse fuori dal gruppo
  const vicini = []; let minimo = 1e9;
  S.scena.traverse(o => {
    if (sotto(o, g) || !vis(o, S.scena) || !o.layers.test(cam.layers)) return;
    const n = o.geometry && o.geometry.attributes && o.geometry.attributes.position ? o.geometry.attributes.position.count : 0;
    if (o.isInstancedMesh && o.count > 0 && n > 1000) {
      const m = new o.matrixWorld.constructor();
      for (let i = 0; i < o.count; i++) { o.getMatrixAt(i, m); m.premultiply(o.matrixWorld); v.setFromMatrixPosition(m); const d = v.distanceTo(g.position); if (d < minimo) minimo = d; if (d < 6) vicini.push('istanza ' + i + ' a ' + d.toFixed(1) + ' m'); }
    } else if (o.isMesh && !o.isInstancedMesh && n > 1000 && !/mare|terra|isol|nuvol|cielo|sole|sky|ocean/i.test(o.name || '')) {
      o.getWorldPosition(w); const d = w.distanceTo(g.position); if (d < 6) vicini.push((o.name || o.parent.name || 'mesh') + ' a ' + d.toFixed(1) + ' m');
    }
  });
  return {
    nomi: modelli.map(c => c.name), modelli: modelli.length, visibili: vivi.length, nome: modello ? modello.name : '', corpi, fuori, doppie, vicini, minimo: Math.round(minimo * 10) / 10,
    mesh: dentro.length, triangoli: Math.round(dentro.reduce((s, m) => s + tri(m), 0)),
  };
};
const valuta = (etichetta, r, nomeAtteso) => {
  ok(`${etichetta}: un solo modello nel gruppo del giocatore (${r.nomi.join(',') || 'nessuno'})`, r.modelli === 1 && r.visibili === 1);
  ok(`${etichetta}: è l'aereo giusto (${r.nome})`, r.nome === nomeAtteso);
  ok(`${etichetta}: un solo «Corpo» visibile`, r.corpi === 1, String(r.corpi));
  ok(`${etichetta}: fuori dal modello solo disco e lampi (niente ripiego a colori)`, r.fuori.length === 0, r.fuori.slice(0, 4).join(' | '));
  ok(`${etichetta}: nessuna mesh doppia nello stesso punto`, r.doppie.length === 0, r.doppie.slice(0, 3).join(' | '));
  ok(`${etichetta}: nessun altro aereo a meno di 6 m (il più vicino a ${r.minimo > 1e8 ? 'nessuno' : r.minimo + ' m'})`, r.vicini.length === 0, r.vicini.slice(0, 3).join(' | '));
};

for (const id of AEREI) {
  if (!SCHEDA[id]) { ok(`${id}: l'aereo esiste`, false); continue; }
  const nome = id === 'p51' ? 'Mustang' : 'Caccia-' + id, altri = ['p51', 'f4u', 'tbf', 'f6f'].filter(x => x !== id);
  mem.clear(); C.cambiaProfilo('Prova', 'TORNY');
  const c = C.leggi(); c.aereo = id; c.punti = 9000; c.agg = Date.now(); C.sostituisci(c, true); car = mem.get('aurora-pacifico:carriera');
  const ctx = await b.newContext({ viewport: { width: W, height: H }, hasTouch: true, isMobile: true });
  await ctx.addInitScript(([v, r]) => {
    localStorage.setItem('aurora-pacifico:carriera', v); localStorage.setItem('aurora-pacifico:conto', 'davide'); localStorage.setItem('aurora-pacifico:ultimo', r);
    localStorage.setItem('aurora-pacifico:scuola', JSON.stringify({ fatte: [], visto: true })); localStorage.setItem('aurora-pacifico:scuola2', JSON.stringify({ fatte: [], visto: true }));
  }, [car, REG]);
  const p = await ctx.newPage(); const errs = [];
  p.on('pageerror', e => errs.push('pageerror ' + e.message.slice(0, 140)));
  await p.goto(`http://127.0.0.1:${port}/apps/aurora-squadron/pacifico/?intro=0&test=1&q=bassa&modalita=dogfight&meteo=0&ora=10&debug`);
  await p.waitForFunction(() => window.__volo && !document.getElementById('vai').disabled, null, { timeout: 180000 });
  await p.waitForFunction(() => !document.body.classList.contains('apertura'), null, { timeout: 180000 });
  await p.waitForTimeout(1500);
  const menu = await p.evaluate(CONTA);
  valuta(`${id} menu`, menu, nome);
  await p.waitForSelector('#vai', { state: 'visible' }); await p.click('#vai');
  await p.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 180000 });
  for (let i = 0; i < 3; i++) { await p.waitForTimeout(800); if (!(await p.$('#clicca:not([hidden])'))) break; await p.touchscreen.tap(W / 2, H / 2); }
  await p.waitForTimeout(3000);
  const volo = await p.evaluate(CONTA);
  valuta(`${id} in volo`, volo, nome);
  // controllo del controllo: un secondo modello messo apposta nello stesso punto, e un pezzo del ripiego acceso, DEVONO essere visti
  await p.evaluate(() => { const g = window.__scena.aereo, m = g.children.find(c => c.userData.occhi && c.visible); const d = m.clone(); d.name = '__doppio'; g.add(d); });
  const doppio = await p.evaluate(CONTA);
  await p.evaluate(() => { const g = window.__scena.aereo; g.remove(g.getObjectByName('__doppio')); const f = g.children.find(c => c.isMesh && !c.visible && !c.userData.occhi && c.geometry.attributes.position.count > 100); if (f) { f.visible = true; f.name = '__ripiego'; } });
  const ripiego = await p.evaluate(CONTA);
  await p.evaluate(() => { const f = window.__scena.aereo.getObjectByName('__ripiego'); if (f) f.visible = false; });
  ok(`${id}: il controllo vede un secondo modello sovrapposto`, doppio.modelli === 2 && doppio.corpi === 2 && doppio.doppie.length > 0, `modelli ${doppio.modelli}, corpi ${doppio.corpi}, doppie ${doppio.doppie.length}`);
  ok(`${id}: il controllo vede un pezzo del ripiego acceso`, ripiego.fuori.length > 0, ripiego.fuori.join(' | '));
  // cambio veloce d'aereo (come due tocchi di fila nell'hangar): vince l'ultimo, il modello di prima esce dal gruppo
  await p.evaluate(([a, z, u]) => { window.__scena.cambiaAereo(a); window.__scena.cambiaAereo(z); window.__scena.cambiaAereo(u); }, [altri[0], altri[1], id]);
  await p.waitForFunction(n => window.__scena.aereo.children.some(c => c.userData.occhi && c.name === n), nome, { timeout: 180000 });
  await p.waitForTimeout(1500);
  valuta(`${id} dopo il cambio veloce d'aereo`, await p.evaluate(CONTA), nome);
  ok(`${id}: nessun errore di pagina`, errs.length === 0, errs.slice(0, 2).join(' | '));
  console.log(`    ${id}: ${volo.mesh} mesh e ${volo.triangoli} triangoli visibili in volo`);
  await ctx.close();
}
await b.close(); srv.close();
console.log(errori ? `\n${errori} controlli falliti` : '\ntutto ok');
process.exit(errori ? 1 : 0);
