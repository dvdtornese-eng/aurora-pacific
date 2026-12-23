// I controlli del gioco leggono i loro file con «node:fs». Nel browser leggono da dati.mjs, con gli stessi percorsi.
import DATI from './dati.mjs';

const RADICE = new URL('../', import.meta.url).href;
const chiave = u => { const h = new URL(u).href; return h.startsWith(RADICE) ? h.slice(RADICE.length) : h; };
const dentro = u => chiave(u).replace(/\/?$/, '/');

export const existsSync = u => chiave(u) in DATI || Object.keys(DATI).some(k => k.startsWith(dentro(u)));
export function readFileSync(u) {
  const k = chiave(u);
  if (!(k in DATI)) throw new Error(`manca ${k} tra i dati dello studio`);
  return DATI[k];
}
export function readdirSync(u) {
  const base = dentro(u);
  return [...new Set(Object.keys(DATI).filter(k => k.startsWith(base)).map(k => k.slice(base.length).split('/')[0]))];
}
