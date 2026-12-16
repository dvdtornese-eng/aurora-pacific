// Aurora Squadron: Pacific 1942 — le foto degli alberi (15/12, nato per la prova di pacifico/ALBERI.md §5).
//
// Apre il gioco in Chromium (SwiftShader nel cloud, o il Chrome vero con --gpu) una volta per variante delle piante
// (oggi = le piante del gioco; un altro nome aggiunge ?piante=<nome>, che il gioco leggeva solo durante la prova:
// commit 97deb48, grafica/piante.js. Per confrontare due build basta lanciarlo due volte, con cartelle diverse) e fotografa le stesse
// pose con la cinepresa ferma del debug (window.__scena.cinepresa). Le pose si scelgono dalle piante stesse, che stanno
// negli stessi posti in tutte le varianti (terra.js le mette con lo stesso seme):
//   vicino      il boschetto più fitto di alberi, da 28 m, dal lato del mare (la camera guarda verso l'isola)
//   medio       lo stesso da 150 m, 35 m più in alto
//   lontano     da 420 m e 110 m (un passaggio basso)
//   alto        da 950 m e 320 m (le sagome e i cartelli)
//   palme       il gruppo di palme più fitto, da 22 m
//   controsole  il boschetto da 35 m, guardando verso il sole (con --controsole: un giro in più alle 17:30)
//   volo        la vista di gioco: dietro l'aereo, 120 m sopra Eastern Island (la posa «eastern» di misura-scene.mjs)
// Per ogni posa scrive anche triangoli e chiamate di disegno del fotogramma intero, con le piante e senza (la differenza
// è quanto costano le piante), in misure-<formato>.json. Con --vento anche 24 fotogrammi della posa vicino in fila
// (vento-<formato>-<variante>/), per farne un filmato.
//
// Uso (dalla radice del repository, col gioco servito da un server qualunque, per esempio la build in una cartella):
//   NODE_PATH=$(npm root -g) node app-sorgenti/aurora-squadron/pacifico/strumenti/foto-alberi.mjs <url> --foto=cartella
//     [--varianti=oggi] [--formati=pc,telefono] [--pose=vicino,…] [--vento] [--controsole] [--gpu]
// Una sola istanza alla volta (SwiftShader usa tutti i processori). Mentre gira, non salvare file del gioco se è servito
// da Vite: la pagina si ricaricherebbe.
import { createRequire } from 'node:module';
import { mkdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

const args = process.argv.slice(2);
const opz = Object.fromEntries(args.filter(a => a.startsWith('--')).map(a => { const [k, v] = a.slice(2).split('='); return [k, v ?? true]; }));
const [base] = args.filter(a => !a.startsWith('--'));
if (!base || !opz.foto) { console.error('uso: node foto-alberi.mjs <url> --foto=cartella [--varianti=oggi] [--formati=pc,telefono] [--vento] [--controsole]'); process.exit(1); }
const FORMATI = { pc: { w: 1280, h: 720, q: 'alta' }, telefono: { w: 390, h: 844, q: 'media' } };
const varianti = String(opz.varianti || 'oggi').split(',');
const formati = String(opz.formati || 'pc,telefono').split(',').filter(f => FORMATI[f]);
const FISSI = 'debug&scenario=1&meteo=sereno&dpr=1&intro=0&modalita=esplora';
mkdirSync(opz.foto, { recursive: true });

function trovaPlaywright() {
  const req = createRequire(import.meta.url);
  for (const p of [process.env.PLAYWRIGHT, 'playwright', 'playwright-core', '/opt/node-tools/node_modules/playwright/index.js'].filter(Boolean)) { try { return req(p); } catch { /* prossimo */ } }
  throw new Error('playwright non trovato: NODE_PATH=$(npm root -g) o PLAYWRIGHT=/percorso/node_modules/playwright');
}
const { chromium } = trovaPlaywright();
const browser = opz.gpu
  ? await chromium.launch({ channel: 'chrome', headless: false, args: ['--ignore-gpu-blocklist', '--disable-background-timer-throttling', '--disable-renderer-backgrounding'] })
  : await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const T0 = Date.now();
const passo = m => console.log(`${((Date.now() - T0) / 1000).toFixed(0).padStart(5)} s  ${m}`);

// ---------------------------------------------------------------- nella pagina, prima che parta il gioco
function preparaPagina() {
  // senza il blocco del puntatore il volo aspetta il clic dopo FLY: la simulazione resta ferma, la scena si disegna
  delete Element.prototype.requestPointerLock;
  // un giro di requestAnimationFrame registrato dopo quello del gioco legge il fotogramma appena disegnato
  const raf = window.requestAnimationFrame.bind(window);
  const C = window.__conta = { n: 0, campioni: null };
  window.__contaAvvia = () => {
    if (C.avviato) return; C.avviato = true;
    const giro = () => {
      raf(giro); C.n++;
      if (C.campioni && window.__scena) { const r = window.__scena.renderer.info.render; C.campioni.push([r.triangles, r.calls]); }
    };
    raf(giro);
  };
  window.__fotogrammi = n => new Promise(ok => { const fine = C.n + n; const t = () => (C.n >= fine ? ok() : raf(t)); raf(t); });
}

// le pose, calcolate nella pagina dalle piante in uso
function calcolaPose() {
  const sp = window.__scena.piante().userData.specie;
  const P = (k, i) => { const M = sp[k].matrici; return [M[i * 16 + 12], M[i * 16 + 13], M[i * 16 + 14]]; };
  const k = n => sp.findIndex(s => s.n === n);
  // la pianta di una specie con più compagne della stessa specie entro r metri
  const piuFitta = (kk, r) => {
    let meglio = 0, quante = -1;
    for (let i = 0; i < sp[kk].tante; i++) {
      const a = P(kk, i); let c = 0;
      for (let j = 0; j < sp[kk].tante; j++) { const b = P(kk, j); if ((a[0] - b[0]) ** 2 + (a[2] - b[2]) ** 2 < r * r) c++; }
      if (c > quante) { quante = c; meglio = i; }
    }
    return { p: P(kk, meglio), quante };
  };
  // dal lato del mare: la direzione dal centro delle piante intorno (700 m) verso il bersaglio
  const versoMare = t => {
    let x = 0, z = 0, n = 0;
    for (let kk = 0; kk < sp.length; kk++) for (let i = 0; i < sp[kk].tante; i++) {
      const a = P(kk, i); if ((a[0] - t[0]) ** 2 + (a[2] - t[2]) ** 2 < 700 * 700) { x += a[0]; z += a[2]; n++; }
    }
    const dx = t[0] - x / n, dz = t[2] - z / n, l = Math.hypot(dx, dz) || 1;
    return [dx / l, dz / l];
  };
  // la camera non deve stare dentro una pianta: si gira intorno al bersaglio finché il posto è libero (6 m)
  const libero = (x, z) => { for (let kk = 0; kk < sp.length; kk++) for (let i = 0; i < sp[kk].tante; i++) { const a = P(kk, i); if ((a[0] - x) ** 2 + (a[2] - z) ** 2 < 36) return false; } return true; };
  const posa = (t, d, dist, h, alza, fov) => {
    let [dx, dz] = d;
    for (let g = 0; g < 18; g++) {
      if (libero(t[0] + dx * dist, t[2] + dz * dist)) break;
      const a = 0.35, c = Math.cos(a), s = Math.sin(a); [dx, dz] = [dx * c - dz * s, dx * s + dz * c];
    }
    return { pos: [t[0] + dx * dist, t[1] + h, t[2] + dz * dist], mira: [t[0], t[1] + alza, t[2]], fov };
  };
  const bosco = piuFitta(k('albero'), 40), palme = piuFitta(k('palma'), 30);
  const dB = versoMare(bosco.p), dP = versoMare(palme.p);
  // il sole: la luce direzionale più forte (la direzione verso il sole, in pianta)
  let sole = null;
  window.__scena.scena.traverse(o => { if (o.isDirectionalLight && (!sole || o.intensity > sole.intensity)) sole = o; });
  sole.updateMatrixWorld(); sole.target.updateMatrixWorld();
  const vs = new sole.position.constructor().setFromMatrixPosition(sole.matrixWorld).sub(new sole.position.constructor().setFromMatrixPosition(sole.target.matrixWorld));
  const ls = Math.hypot(vs.x, vs.z) || 1;
  return {
    info: { bosco: bosco.p.map(Math.round), alberiVicini: bosco.quante, palme: palme.p.map(Math.round), palmeVicine: palme.quante, soleAlto: +(Math.atan2(vs.y, ls) * 180 / Math.PI).toFixed(1) },
    pose: {
      vicino: posa(bosco.p, dB, 28, 6, 5, 50),
      medio: posa(bosco.p, dB, 150, 35, 4, 45),
      lontano: posa(bosco.p, dB, 420, 110, 0, 45),
      alto: posa(bosco.p, dB, 950, 320, 0, 45),
      palme: posa(palme.p, dP, 22, 4, 6, 50),
      // controsole: la camera dalla parte opposta al sole, guarda la chioma con il sole dietro
      controsole: posa(bosco.p, [-vs.x / ls, -vs.z / ls], 35, 3, 9, 55),
    },
  };
}

// la posa di gioco: l'aereo 120 m sopra Eastern Island verso ovest, la camera dietro (come misura-scene.mjs)
function posaVolo() {
  const s = window.__volo.partita();
  const x = 1500, z = 300, vx = -1100, vz = -100;
  let fx = vx - x, fz = vz - z; const l = Math.hypot(fx, fz); fx /= l; fz /= l;
  const ca = -fz, sa = -fx, ch = Math.sqrt(Math.max(0, (1 + ca) / 2)), sh = ch > 1e-6 ? sa / (2 * ch) : 1;
  const a = -3 * Math.PI / 360, pw = Math.cos(a), px = Math.sin(a);
  s.pos[0] = x; s.pos[1] = 120; s.pos[2] = z; s.q = [ch * pw, ch * px, sh * pw, -sh * px]; s.qv = s.q.slice(); s.salute = 100;
  window.__volo.impostaVisuale('dietro');
}

const mediana = a => { const s = [...a].sort((x, y) => x - y); return s.length ? s[Math.floor(s.length / 2)] : 0; };
async function campiona(page, n = 6) {
  await page.evaluate(() => { window.__conta.campioni = []; });
  await page.evaluate(n => window.__fotogrammi(n), n);
  const c = await page.evaluate(() => { const c = window.__conta.campioni; window.__conta.campioni = null; return c; });
  return { triangoli: mediana(c.map(x => x[0])), chiamate: mediana(c.map(x => x[1])) };
}
// il fotogramma con le piante e senza: la differenza è il costo delle piante
async function costo(page) {
  const con = await campiona(page);
  await page.evaluate(() => { window.__scena.piante().visible = false; });
  await page.evaluate(() => window.__fotogrammi(3));
  const senza = await campiona(page);
  await page.evaluate(() => { window.__scena.piante().visible = true; });
  await page.evaluate(() => window.__fotogrammi(3));
  return { con, senza, piante: { triangoli: con.triangoli - senza.triangoli, chiamate: con.chiamate - senza.chiamate } };
}

async function giro(formato, variante, ora, nomi) {
  const F = FORMATI[formato];
  const ctx = await browser.newContext({ viewport: { width: F.w, height: F.h }, deviceScaleFactor: 1 });
  const page = await ctx.newPage();
  const errori = [];
  page.on('pageerror', e => { errori.push(e.message); console.log('  [pageerror]', e.message); });
  page.on('console', m => { if (m.type() === 'error' || /shader|WebGL/i.test(m.text())) console.log(`  [${m.type()}]`, m.text().slice(0, 300)); });
  await page.addInitScript(preparaPagina);
  const url = `${base}${base.includes('?') ? '&' : '?'}${FISSI}&ora=${ora}&q=${F.q}${variante === 'oggi' ? '' : `&piante=${variante}`}`;
  const out = { url, pose: {}, errori };
  try {
    await page.goto(url);
    await page.waitForFunction(() => window.__volo && window.__scena && !document.getElementById('vai').disabled, null, { timeout: 600000 });
    await page.click('#vai');
    await page.waitForFunction(() => window.__volo.modo() === 'volo', null, { timeout: 300000 });
    await page.evaluate(() => window.__contaAvvia());
    await page.evaluate(() => window.__fotogrammi(10));
    // la variante è arrivata davvero? (le specie a ciuffi hanno il materiale con alphaTest)
    out.ciuffi = await page.evaluate(() => {
      const n = new Set(); window.__scena.piante().traverse(o => { if (o.isInstancedMesh && o.material.alphaTest > 0) n.add(o.material.uuid); });
      return n.size;
    });
    // via scritte e strumenti sopra la scena: resta solo il disegno 3D
    await page.evaluate(() => {
      const tela = window.__scena.renderer.domElement;
      for (const e of document.querySelectorAll('body *')) if (e !== tela && !e.contains(tela)) e.style.visibility = 'hidden';
    });
    const { info, pose } = await page.evaluate(calcolaPose);
    out.info = info;
    for (const nome of nomi) {
      if (nome === 'volo') {
        await page.evaluate(() => window.__scena.cinepresa(null));
        for (let k = 0; k < 4; k++) { await page.evaluate(posaVolo); await page.evaluate(() => window.__fotogrammi(5)); }
      } else {
        await page.evaluate(p => window.__scena.cinepresa(p), pose[nome]);
        // le liste delle piante si rifanno dopo lo spostamento; le sfumature si assestano
        await page.evaluate(() => window.__fotogrammi(12));
      }
      const file = `${formato}-${nome}-${variante}.jpg`;
      await page.screenshot({ path: join(opz.foto, file), type: 'jpeg', quality: 90 });
      out.pose[nome] = { posa: pose[nome] || 'eastern', ...(await costo(page)) };
      const c = out.pose[nome];
      passo(`${formato} ${variante} ${nome}: ${c.con.triangoli} triangoli (${c.piante.triangoli} delle piante), ${c.con.chiamate} chiamate (${c.piante.chiamate})`);
      if (nome === 'vicino' && opz.vento) {
        const dir = join(opz.foto, `vento-${formato}-${variante}`);
        mkdirSync(dir, { recursive: true });
        for (let i = 0; i < 24; i++) {
          await page.screenshot({ path: join(dir, `${String(i).padStart(2, '0')}.jpg`), type: 'jpeg', quality: 85 });
          await page.evaluate(() => window.__fotogrammi(1));
        }
        out.ventoTempo = await page.evaluate(() => performance.now());
      }
    }
  } finally { await ctx.close(); }
  return out;
}

const POSE_GIORNO = opz.pose ? String(opz.pose).split(',') : ['vicino', 'medio', 'lontano', 'alto', 'palme', 'volo'];
for (const formato of formati) {
  const risultati = {};
  for (const v of varianti) {
    passo(`${formato} ${v}: si apre il gioco`);
    risultati[v] = await giro(formato, v, 11, POSE_GIORNO);
    if (opz.controsole && formato === 'pc') {
      const sera = await giro(formato, v, 17.5, ['controsole']);
      risultati[v].pose.controsole = sera.pose.controsole;
      risultati[v].infoSera = sera.info;
    }
    writeFileSync(join(opz.foto, `misure-${formato}.json`), JSON.stringify(risultati, null, 1));
  }
}
await browser.close();
passo('fatto');
