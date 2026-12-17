// Build della prova di Aurora Squadron: Pacific 1942 (Fase 3: Eastern Island di Midway, mare, P-51D, visuali):
// finisce in dist/_privato/apps/aurora-squadron/pacifico/, cioè /apps/aurora-squadron/pacifico/
// (e /p/<token>/pacifico/ dal link pubblico del gioco).
// Va eseguita DOPO la build del gioco 2D, che svuota la cartella aurora-squadron. Non condivide codice con le altre build:
// i file presi dalla prova di volo (../volo/) sono copiati qui, così le due prove possono cambiare ognuna per conto suo.
import { defineConfig } from 'vite';
import { resolve } from 'node:path';
import { execSync } from 'node:child_process';
import { comprimiModelli } from './strumenti/plugin-meshopt.mjs';
import { serviceWorker } from './strumenti/plugin-sw.mjs';

const qui = import.meta.dirname;

// La versione che si pubblica: il commit da cui nasce la compilazione. Si scrive in fondo al menu del gioco, così si vede
// al volo se il telefono sta facendo girare l'ultima pubblicazione o una vecchia rimasta in memoria (Davide 3/12).
function versione() {
  if (process.env.AURORA_VERSIONE) return process.env.AURORA_VERSIONE;   // la prova di portabilità compila una copia senza .git
  try { return execSync('git rev-parse --short HEAD', { cwd: qui, stdio: ['ignore', 'pipe', 'ignore'] }).toString().trim() || 'dev'; }
  catch { return 'dev'; }
}

export default defineConfig({
  root: qui,
  base: './',
  define: { __VERSIONE__: JSON.stringify(versione()) },
  // public/: il manifesto e le icone per aggiungere il gioco alla schermata Home (schermo intero sul telefono)
  plugins: [comprimiModelli(), serviceWorker()],
  publicDir: resolve(qui, 'public'),
  build: {
    outDir: resolve(qui, '../../../dist/_privato/apps/aurora-squadron/pacifico'),
    emptyOutDir: true,
    target: 'es2020',
    assetsInlineLimit: 0,
    chunkSizeWarningLimit: 900,
  },
});
