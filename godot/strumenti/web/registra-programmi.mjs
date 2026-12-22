// I testi dei programmi della scheda grafica, accanto agli altri pezzi della pagina: chi apre il gioco per la prima volta li fa preparare
// mentre scarica, invece di aspettarli uno alla volta (programmi.js). Li raccoglie prova-browser.mjs --registra true, aprendo la pagina
// appena preparata e giocando fino al volo; se quel giro non riesce la pagina resta com'è, e funziona lo stesso.
import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';
import crypto from 'node:crypto';

/** cartella: quella scritta da impacchetta.mjs. motore: webkit (Safari, ogni browser su iPhone) o chromium (gli altri). byte: ciò che dà
 * auroraProgrammi.esporta(). Rende quanti programmi contiene */
export function mettiProgrammi(cartella, motore, byte) {
  const { programmi, righe, modi } = JSON.parse(zlib.gunzipSync(byte));
  if (!modi || !righe.length || programmi.length < 20) throw new Error(`il registro dei programmi è quasi vuoto (${programmi.length}): non lo metto nella pagina`);
  const pezzi = path.join(cartella, 'pezzi'), nome = `programmi-${motore}-${crypto.createHash('sha256').update(byte).digest('hex').slice(0, 10)}.bin`;
  for (const f of fs.readdirSync(pezzi)) if (f.startsWith(`programmi-${motore}-`)) fs.rmSync(path.join(pezzi, f));
  fs.writeFileSync(path.join(pezzi, nome), byte);
  const pagina = path.join(cartella, 'index.html'), html = fs.readFileSync(pagina, 'utf8');
  const trovata = html.match(/id="configurazione">(\{.*?\})</s);
  if (!trovata) throw new Error('index.html: non trovo la configurazione');
  const config = JSON.parse(trovata[1]);
  config.programmi = { ...config.programmi, [motore]: `pezzi/${nome}` };
  fs.writeFileSync(pagina, html.replace(trovata[1], () => JSON.stringify(config).replaceAll('<', '\\u003c')));
  return programmi.length;
}
