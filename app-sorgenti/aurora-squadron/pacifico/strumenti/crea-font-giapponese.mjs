// Il font giapponese (16/12): Noto Sans JP (licenza OFL), ridotto ai soli caratteri che servono al gioco in giapponese:
// kana, punteggiatura e tutti i kanji che compaiono nei dizionari src/lingua/ja-*.js. Pesi 400 e 700 → src/font/noto-sans-jp-*.woff2
// (circa 100-150 KB ciascuno). Si carica SOLO se la lingua è il giapponese (lingua.js, caricaFontGiapponese). Il kanji che non c'è
// nel sottoinsieme ripiega sul font di sistema. Da rifare (e committare) quando nei dizionari ja compaiono kanji nuovi.
// Uso:  mkdir /tmp/fj && cd /tmp/fj && npm i @expo-google-fonts/noto-sans-jp   (solo per avere i TTF; non va nel repo)
//       pip install fonttools brotli
//       node strumenti/crea-font-giapponese.mjs /tmp/fj/node_modules/@expo-google-fonts/noto-sans-jp
import fs from 'node:fs'; import path from 'node:path'; import { execFileSync } from 'node:child_process';
const qui = path.resolve(import.meta.dirname, '..');
const sorgente = process.argv[2]; if (!sorgente) { console.error('serve la cartella di @expo-google-fonts/noto-sans-jp'); process.exit(1); }
const NOMI = ['interfaccia', 'missioni', 'radio', 'carriera', 'scuola', 'varie', 'menu', 'hud', 'lato'];
const caratteri = new Set();
for (const n of NOMI) { const d = (await import(path.join(qui, `src/lingua/ja-${n}.js`))).default; for (const v of Object.values(d)) for (const c of String(v)) caratteri.add(c); }
const testo = [...caratteri].join('');
fs.mkdirSync('/tmp/fj-sub', { recursive: true });
fs.writeFileSync('/tmp/fj-sub/testo.txt', testo);
const pesi = { 400: '400Regular/NotoSansJP_400Regular.ttf', 700: '700Bold/NotoSansJP_700Bold.ttf' };
for (const [peso, rel] of Object.entries(pesi)) {
  const out = path.join(qui, `src/font/noto-sans-jp-${peso}.woff2`);
  execFileSync('pyftsubset', [path.join(sorgente, rel), '--text-file=/tmp/fj-sub/testo.txt', '--unicodes=U+3000-30FF,U+FF00-FFEF,U+0020-007E', '--flavor=woff2', '--layout-features=*', `--output-file=${out}`]);
  console.log(out, fs.statSync(out).size, 'byte');
}
console.log(caratteri.size, 'caratteri distinti nei dizionari ja');
