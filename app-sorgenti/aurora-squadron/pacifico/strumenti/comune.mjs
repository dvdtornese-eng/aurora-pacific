// Percorsi e strumenti comuni degli script in strumenti/ (18/12). Niente percorsi assoluti nei singoli script: si chiede qui.
//   import { PAC, RAD, playwright } from './comune.mjs';
// Tutto si ricava dalla posizione di QUESTO file: la cartella del gioco può stare dove si vuole.
import path from 'node:path';
import fs from 'node:fs';
import os from 'node:os';
import { createRequire } from 'node:module';

export const PAC = path.resolve(import.meta.dirname, '..');                      // la cartella del gioco (pacifico/)
export const REPO = path.resolve(PAC, '../../..');                               // la radice del repo (dove c'è package.json)
export const RAD = path.join(REPO, 'dist/_privato/apps/aurora-squadron/pacifico'); // la build

// Playwright: prima $PLAYWRIGHT, poi il pacchetto del repo (npm ci), poi l'installazione di sistema degli ambienti cloud.
export function playwright() {
  const req = createRequire(path.join(REPO, 'package.json'));
  const prove = [process.env.PLAYWRIGHT, 'playwright', 'playwright-core', '/opt/node-tools/node_modules/playwright/index.js'].filter(Boolean);
  let primo = null;
  for (const p of prove) {
    try { const m = req(p); primo ||= m; if (m.chromium && fs.existsSync(m.chromium.executablePath())) return m; } catch { /* prossimo */ }   // meglio quello che ha il suo Chromium installato
  }
  if (primo) return primo;
  throw new Error('Playwright non trovato: `npm ci` oppure PLAYWRIGHT=/percorso/di/playwright/index.js');
}

// Cartella di lavoro/foto: $FOTO se c'è, altrimenti una cartella nuova nella temporanea del sistema operativo.
export function cartellaFoto(nome) {
  const d = process.env.FOTO || path.join(os.tmpdir(), nome);
  fs.mkdirSync(d, { recursive: true });
  return d;
}

// Apre Chromium con il primo Playwright che ha il suo browser installato (quello del repo può volere una versione di Chromium
// diversa da quella dell'ambiente). Ritorna il browser; lancia un errore se nessuno parte.
export async function lanciaBrowser(opzioni = {}) {
  const req = createRequire(path.join(REPO, 'package.json'));
  const prove = [process.env.PLAYWRIGHT, 'playwright', 'playwright-core', '/opt/node-tools/node_modules/playwright/index.js'].filter(Boolean);
  let ultimo = null;
  for (const p of prove) {
    try { return await req(p).chromium.launch({ args: ['--no-sandbox'], ...opzioni }); } catch (e) { ultimo = e; }
  }
  throw ultimo || new Error('nessun Playwright');
}

// ---- Dispositivi di prova (17/12, regola di Davide: ogni modifica va provata su Mac/desktop, iPhone e tablet) ----
// Misure come i dispositivi veri (Playwright usa le stesse); `famiglia` serve per sceglierli da riga di comando.
const UA_IPHONE = 'Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1';
const UA_IPAD = 'Mozilla/5.0 (iPad; CPU OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1';
export const DISPOSITIVI = [
  { famiglia: 'iphone', nome: 'iphone-in-piedi', W: 390, H: 844, dpr: 3, tocco: true, ua: UA_IPHONE },
  { famiglia: 'iphone', nome: 'iphone-di-lato', W: 844, H: 390, dpr: 3, tocco: true, ua: UA_IPHONE },
  { famiglia: 'ipad', nome: 'ipad-in-piedi', W: 820, H: 1180, dpr: 2, tocco: true, ua: UA_IPAD },
  { famiglia: 'ipad', nome: 'ipad-di-lato', W: 1180, H: 820, dpr: 2, tocco: true, ua: UA_IPAD },
  { famiglia: 'desktop', nome: 'mac', W: 1440, H: 900, dpr: 1, tocco: false, ua: undefined },
];

// I motori per le prove sui dispositivi: WebKit (come Safari su iPhone/iPad/Mac) se è installato (`npx playwright install webkit`),
// poi Chromium con le stesse misure (schermo, tocco). Ritorna [{ nome, browser }]; la prova scrive quale ha usato.
// Nel cloud senza rete verso playwright.download.prss.microsoft.com WebKit non si installa: resta solo Chromium [DA VERIFICARE su Safari].
export async function motoriProva() {
  const req = createRequire(path.join(REPO, 'package.json'));
  const prove = [process.env.PLAYWRIGHT, 'playwright', 'playwright-core', '/opt/node-tools/node_modules/playwright/index.js'].filter(Boolean);
  const out = [];
  const gl = ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--autoplay-policy=no-user-gesture-required'];
  for (const p of prove) {
    let m; try { m = req(p); } catch { continue; }
    if (!out.some(o => o.nome === 'webkit') && !process.env.SENZA_WEBKIT) { try { out.push({ nome: 'webkit', browser: await m.webkit.launch() }); } catch { /* non installato */ } }
    if (!out.some(o => o.nome === 'chromium')) { try { out.push({ nome: 'chromium', browser: await m.chromium.launch({ args: ['--no-sandbox', ...gl] }) }); } catch { /* prossimo */ } }
  }
  if (!out.length) throw new Error('nessun browser di prova (Playwright non trovato o senza browser)');
  return out;
}

// ---- L'aereo del giocatore sullo schermo (18/12, vedi src/inquadratura.js e prova-dispositivi-browser.mjs) ----
// Quanto schermo occupa il CORPO dell'aereo visto dalla camera di quel momento: { larg, alto, sopra, sotto } in frazioni dello
// schermo (sopra e sotto contate dall'alto). Serve la pagina aperta con ?debug (window.__scena). Si proiettano i vertici veri
// (uno ogni tanti, al massimo 4000), come li disegna la camera: nessuna stima.
export function misuraAereoSchermo(pagina) {
  return pagina.evaluate(() => {
    const S = window.__scena; if (!S) return null;
    const cam = S.camera, V = cam.position.constructor, v = new V(); let corpo = null;
    cam.updateMatrixWorld(); S.aereo.updateMatrixWorld(true);
    S.aereo.traverse(o => { if (o.name === 'Corpo' && o.isMesh) corpo = o; });
    if (!corpo) return null;
    const pos = corpo.geometry.attributes.position, st = Math.max(1, Math.floor(pos.count / 4000));
    let x0 = 9, x1 = -9, y0 = 9, y1 = -9;
    for (let i = 0; i < pos.count; i += st) {
      v.fromBufferAttribute(pos, i).applyMatrix4(corpo.matrixWorld).project(cam);
      if (v.z > 1) continue;
      x0 = Math.min(x0, v.x); x1 = Math.max(x1, v.x); y0 = Math.min(y0, v.y); y1 = Math.max(y1, v.y);
    }
    return { larg: (x1 - x0) / 2, alto: (y1 - y0) / 2, sopra: 0.5 - y1 / 2, sotto: 0.5 - y0 / 2, distanza: cam.position.distanceTo(S.aereo.position) };
  });
}
