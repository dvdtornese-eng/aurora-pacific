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
