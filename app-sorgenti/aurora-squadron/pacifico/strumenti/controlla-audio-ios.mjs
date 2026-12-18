// Controllo di build (18/12): l'audio dell'intro su iPhone. Senza sessione audio «playback» l'interruttore del silenzioso
// tiene muta la Web Audio; e touchend/click (gli unici gesti che sbloccano l'audio su iOS) non devono essere scartati.
import { readFileSync } from 'node:fs';
const leggi = f => readFileSync(new URL('../' + f, import.meta.url), 'utf8');
const su = leggi('src/suoni.js'), ap = leggi('src/apertura/apertura.js');
const prove = [
  ['sessione audio «playback» a ogni avvio', /audioSession\.type = 'playback'/.test(su) && /sessioneAudio\(\);\s*\n\s*if \(ctx\)/.test(su)],
  ['touchend e click svegliano l\'audio prima di ogni scarto del gesto', /e\.type === 'touchend' \|\| e\.type === 'click'\) && !fonica\.suona\(\)\) suoni\.avvia\(\);\s*\n\s*if \(fase === 'carica'\)/.test(ap)],
  ['nessun aereo 2D sul menu (titolo-passa)', !/titolo-passa::after|aereo-passa/.test(leggi('src/stile-40.css') + leggi('src/stile.css'))],
];
let ko = 0;
for (const [n, v] of prove) { console.log(v ? 'ok  ' : 'FALLITO', n); if (!v) ko++; }
process.exit(ko ? 1 : 0);
