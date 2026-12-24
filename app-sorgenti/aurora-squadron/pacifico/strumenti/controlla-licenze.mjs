// Aurora Squadron: Pacific 1942 — controlla che nel gioco non torni materiale che NON si può ripubblicare (23/12).
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/controlla-licenze.mjs
// Parte da `npm run build`: se un controllo fallisce la pubblicazione si ferma.
//
// Il repository è pubblico. Pixabay (musiche e suoni) vieta di distribuire i file da soli, la licenza Standard di Sketchfab
// (il modello M71) vieta di rendere il file scaricabile: il 23/12 Davide ha scelto di toglierli e sostituirli. Si guarda:
//   1. nessuno dei file tolti è tornato, neanche con un altro nome (impronta sha256);
//   2. in src/musica ci sono solo brani di Kevin MacLeod (CC BY 4.0);
//   3. i fogli dei suoni e la musica di volo si fanno solo da fonti libere (suoni-gioco.py, musiche-libere.py);
//   4. i crediti nel menu non citano più Pixabay o la M71 e citano l'autore della musica.
import fs from 'node:fs'; import path from 'node:path'; import crypto from 'node:crypto';
import { PAC, REPO } from './comune.mjs';

const errori = [];
const VIETATI = new Map(`
  2c89bc844432436d01773115aa75ba567dc02ab9d1073158055740689c47cd9b src/audio/fogli/ambienti.mp3
  1803c52eb4f2114d5b9d73ebb4a223c096bed7f910b38cfff8e9b5fd75587ec0 src/audio/fogli/armi.mp3
  c682ebae9241fa2b49a196844e2d7726ec05903ad0c2c7c7c5a0b2b2921aaa57 src/audio/fogli/colpi.mp3
  0ed5c4bb1f8ac0626e53922cd3ac0cf0776a311af1bc8fec1010becf966ec8cf src/audio/fogli/motori.mp3
  0572301510137a390f9148e0f1c6e5ad17f22cbfa92896063b08b17f983a3901 src/audio/fogli/passaggi.mp3
  5bbbb7cc18634a4ae7d8080529ca981a3cf45e72b56414f6c56be1cadbe1ee10 src/audio/fogli/radio.mp3
  a3e5173982d60f5682aeb1f754c4b502e9ee34c0446e0048aad43c131aa37a41 src/modelli/terra-m71.glb
  25effd83e982edf70fca03ac1db933501a2a9ee42abfbaea9dded35289c833c1 src/musica/apalonbeats-war.mp3
  e3efb28fdd0f672f1b92fc702ae61963e657eb3d1b612efee0159079bf4cd0c0 src/musica/apertura-epic-3.mp3
  11ceb69f73c10e96e0a006121d29a288b6f89c957165da22606be53283e2e202 src/musica/atlasaudio-war-epic.mp3
  7934c8b15f798d306ce5c828bbc28f7b7001b56c0e6755ce829dcaa68c3a9a73 src/musica/cyberwave-orchestra-combat-loop.mp3
  e040e9081c56861ace8a3cf39d5c874530fa498a46ca41eb3674d8b15ed5d71a src/musica/dennish18-military-battle-ww2.mp3
  aaad69add4527b73b6a5287977398ac9b54545da6ef62bbb97fbb4fe30395afb src/musica/electroanimals-air.mp3
  b365915c7f1450bf172e38d2f466ba0b7f7c44b4e2299f7b7813e93c72b39a2e src/musica/india-happy-war-drums.mp3
  5f8d658f9062619a1573609a7d4c7adbaf37340a96ba32ffbd8e5079f0a6d66c src/musica/muzaproduction-air-combat.mp3
  366eb144d2111c55b0995b9a312bab1b1a05342af47e62136a2b5919f2003940 src/musica/nastelbom-war.mp3
  f35a52340d02c2b2158cfbf035a2cb1bb961e46e0f5309900823d5428d89c611 src/musica/paulyudin-war.mp3
  1d9db809862723185f16c6bd3d67bbed9798a8000d2bbe2dd6c35771b3c175ab src/musica/playlistsons-combat.mp3
  6ba589be7c0caaf5b74f382d079a5858eabe94f1c5cdd06820c7325576f2fbb4 src/musica/rinesh-the-war.mp3
  5dc046ea90769824d29a35f416bbb1bb11db547bb399bc9961ace0af41f5c1b7 src/musica/senormusica81-epic-3.mp3
  db03f09b74f22c22c3f64d32a78ed8fe58e820887f30a166c85abbc0ae45abe5 src/musica/the-mountain-war.mp3
  5346170a444034ae4a3abe01a2d9ebe1a3e68be8f1a3ea619dc35ae80a95a17a src/musica/viacheslavstarostin-war-music.mp3
  261d6af7db30fbf1cf4be1c92e074fb479f95c01d0dec2140c5dda0e3d9a73f9 src/musica/yevhenastafiev-military-war.mp3
  023ac7f49d1717886f1a74fc5cdfcd6d93495019d321ef47bd6ef7ab7c126102 src/musica/yevhenastafiev-war-trailer.mp3
`.trim().split('\n').map(r => r.trim().split(' ')));

// 1 e 2
(function cerca(d) {
  for (const e of fs.readdirSync(d, { withFileTypes: true })) {
    const f = path.join(d, e.name);
    if (e.isDirectory()) { cerca(f); continue; }
    if (!/\.(mp3|ogg|wav|m4a|glb)$/i.test(e.name)) continue;
    const h = crypto.createHash('sha256').update(fs.readFileSync(f)).digest('hex');
    if (VIETATI.has(h)) errori.push(`${path.relative(PAC, f)}: è il file tolto ${VIETATI.get(h)}`);
  }
})(path.join(PAC, 'src'));
for (const n of fs.readdirSync(path.join(PAC, 'src/musica'))) {
  if (!/^(kevin-macleod-[a-z0-9-]+|apertura-macleod)\.mp3$/.test(n)) errori.push(`src/musica/${n}: qui stanno solo i brani di Kevin MacLeod (CC BY 4.0); un brano nuovo di altri va prima scritto in CREDITS.md e aggiunto a questo controllo`);
}

// 3
const SUONI = 'godot/audio/suoni/';
const elenco = JSON.parse(fs.readFileSync(path.join(REPO, SUONI, 'RISORSE.json'), 'utf8'));
const risorse = new Map((Array.isArray(elenco) ? elenco : Object.values(elenco).find(Array.isArray)).map(r => [r.file, r]));
const PY = n => fs.readFileSync(path.join(PAC, 'strumenti', n), 'utf8');

const fonti = PY('suoni-gioco.py').match(/^FONTI = \{\n([\s\S]*?)\n\}/m)?.[1];
if (!fonti) errori.push('suoni-gioco.py: non trovo più l\'elenco FONTI');
else for (const riga of fonti.split('\n')) {
  const m = riga.match(/^\s*'(\w+)':\s*(?:\{'file': )?(?:([GT]) \+ )?'([^']+)'/);
  if (!m) { errori.push(`suoni-gioco.py, riga di FONTI che non so leggere: ${riga.trim()}`); continue; }
  const [, voce, radice, resto] = m;
  const via = (radice === 'G' ? SUONI : radice === 'T' ? 'app-sorgenti/aurora-squadron/pacifico/src/apertura/suoni/' : '') + resto;
  if (!fs.existsSync(path.join(REPO, via))) errori.push(`suoni-gioco.py «${voce}»: ${via} non c'è`);
  if (via.startsWith(SUONI)) {
    const l = risorse.get(via.slice(SUONI.length))?.licenza;
    if (l !== 'CC0' && l !== 'propria') errori.push(`suoni-gioco.py «${voce}»: ${via} ha licenza «${l}», non CC0 né nostra`);
  } else if (!via.startsWith('app-sorgenti/aurora-squadron/pacifico/src/apertura/suoni/') && !via.startsWith('godot/personaggi/voci/'))
    errori.push(`suoni-gioco.py «${voce}»: ${via} non viene da una fonte controllata`);
}

const anelli = [...PY('musiche-libere.py').matchAll(/'(musica_\w+)'/g)].map(m => m[1] + '.ogg');
if (!anelli.length) errori.push('musiche-libere.py: non trovo più gli anelli di partenza');
for (const a of new Set(anelli)) {
  const r = risorse.get(a);
  if (r?.licenza !== 'CC-BY-4.0' || !r?.autore?.startsWith('Kevin MacLeod')) errori.push(`musiche-libere.py: ${SUONI}${a} non risulta di Kevin MacLeod, CC BY 4.0`);
}

// 4
const menu = fs.readFileSync(path.join(PAC, 'index.html'), 'utf8');
if (/pixabay|\bM71\b/i.test(menu)) errori.push('index.html: i crediti citano ancora Pixabay o la M71');
if (!menu.includes('Kevin MacLeod')) errori.push('index.html: nei crediti manca Kevin MacLeod (la licenza CC BY lo chiede)');

if (errori.length) { console.error(errori.map(e => 'licenze: ERRORE — ' + e).join('\n')); process.exit(1); }
console.log(`licenze: nessun file che non si può ripubblicare (${VIETATI.size} impronte escluse, ${new Set(anelli).size} anelli di musica controllati)`);
