// Controllo delle lingue (16/12): elenca le frasi inglesi che NON hanno traduzione nei dizionari src/lingua/{it,es,fr,de}-*.js
// (e le chiavi che una lingua non ha rispetto all'italiano, che è la lingua di riferimento).
// (18/12) FERMA la build (esce con 1) se una lingua ha frasi senza traduzione, chiavi che mancano o vuote, o se la lingua non è più collegata
// al gioco (selettore, collegamento in main.js, font giapponese): il ripristino del 18/12 aveva tolto le lingue senza che nessuno se ne accorgesse.
// Prima era solo un avviso. Guarda i testi che si possono leggere senza avviare il gioco:
// l'HTML (index.html: testo e attributi), nome, testo e luogo di tutte le missioni, le frasi della radio (radio.js).
// Controlla anche che il font giapponese ridotto abbia tutti i caratteri dei dizionari ja e che le etichette della mappa vadano a capo.
// Per il resto (menu composti, HUD, volo, pausa, debriefing) c'è strumenti/prova-lingua-layout.mjs (npm run prova-lingua), che apre il gioco vero
// in ogni lingua su iPhone, iPad e Mac: serve la build e Playwright, quindi non sta nella build ma si esegue prima di ogni pubblicazione che tocca testi o menu.
// Uso: node strumenti/controlla-lingua.mjs     (con  --tutto  elenca anche le frasi coperte)
import fs from 'node:fs'; import path from 'node:path'; import zlib from 'node:zlib';
const PAC = path.resolve(import.meta.dirname, '..');
const dir = path.join(PAC, 'src/lingua');
const NOMI = ['interfaccia', 'missioni', 'radio', 'carriera', 'scuola', 'varie', 'menu', 'hud', 'lato'];
const carica = async l => { const o = {}; for (const n of NOMI) { const f = path.join(dir, `${l}-${n}.js`); if (fs.existsSync(f)) Object.assign(o, (await import(f)).default); } return o; };
const LING = ['it', 'es', 'fr', 'de', 'ja', 'pt'];
const DIZ = {}; for (const l of LING) DIZ[l] = await carica(l);
const IT = Object.assign({}, ...LING.map(l => DIZ[l]));   // (18/12) il riferimento è l'unione di tutte le lingue: una chiave che manca a una sola (era l'italiano) si vede
const compila = d => { const e = new Set(); const m = []; for (const k of Object.keys(d)) { if (k.includes('{}')) m.push(new RegExp('^' + k.split('{}').map(p => p.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')).join('.+?') + '$', 's')); else e.add(k); } return { e, m }; };
let esatte = new Set(); let modelli = [];
const coperta = s => {
  s = s.trim();
  if (!/[A-Za-z]{2}/.test(s)) return true;
  if (/^[A-Z0-9][A-Za-z0-9.+\-↑↓ ]{0,14}$/.test(s) && s.split(' ').length <= 2 && !/[a-z]{3} [a-z]{3}/.test(s) && !/ [a-z]/.test(s)) return true;   // sigle, tasti e nomi propri (MUSTANG, D-PAD ↑, Chung Mu): uguali in italiano
  if (esatte.has(s) || modelli.some(r => r.test(s))) return true;
  const m = /^(.*?)([.…:!?]+)$/.exec(s);
  return !!(m && (esatte.has(m[1]) || modelli.some(r => r.test(m[1]))));
};
const frasi = new Map();   // frase → dove (tutte quelle trovate; la copertura si guarda dopo, lingua per lingua)
const guarda = (s, dove) => { if (s && !frasi.has(s.trim())) frasi.set(s.trim(), dove); };

// 1. l'HTML: testo tra i tag e attributi che si leggono
const html = fs.readFileSync(path.join(PAC, 'index.html'), 'utf8').replace(/<!--[\s\S]*?-->/g, '').replace(/<(script|style)[\s\S]*?<\/\1>/g, '');
for (const m of html.matchAll(/>([^<>]+)</g)) guarda(m[1].replace(/&amp;/g, '&').replace(/&middot;/g, '·').replace(/\s+/g, ' '), 'index.html');
for (const m of html.matchAll(/\b(?:title|aria-label|placeholder|alt|data-titolo|data-breve)="([^"]+)"/g)) guarda(m[1].replace(/&amp;/g, '&'), 'index.html (attributo)');

// 2. le missioni (importa la simulazione: solo dati)
try {
  const { MISSIONI, SOPRAVVIVENZA, CAPITOLI } = await import(path.join(PAC, 'src/sim/missioni.js'));
  for (const m of [...MISSIONI, SOPRAVVIVENZA]) {
    guarda(m.nome, `missione ${m.id}`); guarda(m.testo, `missione ${m.id}`); guarda(m.zona?.luogo, `missione ${m.id}`);
    if (m.asso) { guarda(m.asso.nome, `asso ${m.id}`); guarda(m.asso.frase, `asso ${m.id}`); guarda(m.asso.perso, `asso ${m.id}`); guarda(m.asso.sfida, `asso ${m.id}`); }
  }
  for (const c of CAPITOLI || []) guarda(c.nome, 'capitolo');
  // le stesse cento missioni dalla parte del Giappone (missioni-lato.js riscrive nome, testo e luogo)
  // (18/12) nella versione ripristinata missioni-lato.js può non esserci: allora si saltano e basta
  if (fs.existsSync(path.join(PAC, 'src/missioni-lato.js'))) {
    const { applicaLato } = await import(path.join(PAC, 'src/missioni-lato.js'));
    applicaLato(true);
    for (const m of MISSIONI) { guarda(m.nome, `missione ${m.id} (Giappone)`); guarda(m.testo, `missione ${m.id} (Giappone)`); guarda(m.zona?.luogo, `missione ${m.id} (Giappone)`); }
    applicaLato(false);
  }
} catch (e) { console.log('(missioni non lette: ' + e.message.split('\n')[0] + ')'); }

// 3. la radio: le coppie ['CHI', 'frase'] di radio.js
const radio = ['radio.js', 'radio-giap.js'].map(f => fs.existsSync(path.join(PAC, 'src', f)) ? fs.readFileSync(path.join(PAC, 'src', f), 'utf8') : '').join('\n');
for (const m of radio.matchAll(/\[\s*'([A-Z][A-Z0-9 .'-]*)'\s*,\s*('(?:[^'\\]|\\.)*'|"(?:[^"\\]|\\.)*")/g)) {
  let frase; try { frase = eval(m[2]); } catch { continue; }   // solo una stringa letterale del nostro codice
  guarda(frase, 'radio.js');
}


// 4. testi scritti in tabelle e messaggi del codice (fronte.js, cinegiornale.js e i messaggio('...') di main.js): ogni stringa
// letterale con almeno due parole inglesi (non un import, non un id). Qualche falso allarme è possibile: si risolve con una riga identica.
const leggiLetterali = (file, solo) => {
  const f = path.join(PAC, 'src', file); if (!fs.existsSync(f)) return;
  const t = fs.readFileSync(f, 'utf8').split('\n').filter(r => !/^\s*(import|\/\/|export .* from)/.test(r)).map(r => r.replace(/\/\/ .*$/, '')).join('\n');
  for (const m of t.matchAll(/'((?:[^'\\\n]|\\.){8,})'/g)) {
    const v = m[1].replace(/\\'/g, "'");
    if (!/^[A-Z][A-Za-z,'.;:!?\- ]*[a-z]{2,}[A-Za-z,'.;:!?\- ]* [A-Za-z]/.test(v) && !/^[A-Z][A-Z0-9' ,.!?()·×+-]{7,}$/.test(v)) continue;
    if (/^(en-US|aurora|http|#|\.|[a-z-]+ [a-z-]+:)/.test(v) || /^[a-z0-9 .#:-]+$/.test(v)) continue;
    if (solo && !solo.test(m[0])) continue;
    guarda(v, file);
  }
};
leggiLetterali('fronte.js'); leggiLetterali('cinegiornale.js'); leggiLetterali('main.js', /^'[A-Z][A-Z0-9 !?,.'()·×+-]+'$/);
// i consigli del primo volo (consigli.js): frasi in maiuscolo, anche con «·» e punti interrogativi
if (fs.existsSync(path.join(PAC, 'src/consigli.js'))) for (const m of fs.readFileSync(path.join(PAC, 'src/consigli.js'), 'utf8').matchAll(/'((?:[^'\\\n]|\\.){10,})'/g)) { const v = m[1].replace(/\\'/g, "'"); if (/^[A-Z0-9][A-Z0-9 ,.!?:·'()\/-]+$/.test(v) && v.includes(' ')) guarda(v, 'consigli.js'); }
// 4b. (18/12) la pagina del fronte compone frasi in menu.js (comunicati, scheda dell'isola, resoconto): ognuna, riempita con valori di prova,
// deve avere la sua traduzione. Se si cambia un testo in menu.js si cambia anche questa lista (strumenti/foto-fronte.mjs con LINGUA=xx la guarda sul vero schermo).
for (const f of ['THE PACIFIC FRONT', 'HELD', 'LOST', 'LOST · RETAKE IT', 'CONTROL', 'ENEMY PRESSURE', 'RETAKE ISLAND', '/3 islands held', 'front at', 'MIDWAY: HELD, control 100%',
  'The front is here. Complete 4 more missions to take it. A failed mission raises the enemy pressure.', 'The front is here. Complete 1 more mission to take it. A failed mission raises the enemy pressure.',
  'Held by us. Every mission you fail here, and every one you leave undone elsewhere, gives the enemy time.', 'Beyond the front. Take the islands before it first.',
  'Counterattack! The enemy took it back (pressure 44, it falls at 40). Win a mission here to retake it.',
  'MIDWAY is ours.', 'The front moves forward.', 'Counterattack: MIDWAY is lost.', 'The front falls back. Win a mission there to retake it.', 'MIDWAY is retaken.', 'The front holds.',
  'MIDWAY: enemy pressure down to 12.', 'MIDWAY: enemy pressure up to 20.', 'MIDWAY: OURS', 'MIDWAY: LOST', 'MIDWAY: RETAKEN',
  'The enemy counterattacked at dawn and took MIDWAY back. Our units fell back to the sea. The front has moved.', 'Our flag is back on MIDWAY. The counterattack broke on the beaches and the front holds again.',
  'was shot down and did not come back.', 'was shot down, but bailed out and is back wounded.', 'arrives as a reinforcement.', 'was wounded in the fall of the island.']) guarda(f, 'menu.js (fronte)');
// la legenda della carta tattica grande (hud.js, scritta sul canvas con t())
for (const f of ['ENEMY', 'FRIEND', 'ZONE']) guarda(f, 'hud.js (carta tattica)');
// il foglio degli obiettivi nella pausa (menu.js, pausaObiettivi)
for (const f of ['OBJECTIVES', 'FOR THE STARS']) guarda(f, 'menu.js (pausa)');
// le schede del cinegiornale di fine operazione (main.js, avviaCinegiornale: titoli composti con numeri romani e conteggi)
for (const f of ['Operation IV', 'Operation IV complete', '12 Zeros downed', '12 Yankees downed', 'Mission 2 of 3', 'The sea lanes hold', 'The Pacific war goes on', 'The Combined Fleet holds the Pacific', 'Aurora News presents', 'Imperial Navy News presents', 'AURORA NEWS', 'IMPERIAL NAVY NEWS']) guarda(f, 'main.js (cinegiornale)');
// le frasi del comandante del debriefing (comandante.js): ogni modello, riempito con valori di prova, si traduce a frase intera prima di essere battuto a macchina
for (const f of [
  'Well flown, 4.',
  '4, the mission is accomplished.',
  'Excellent, 4. The fleet is pleased.',
  '4, you did your duty.',
  'Well done, 4.',
  'Nice flying, 4.',
  '4, mission accomplished.',
  'Good work out there, 4.',
  '4, the mission failed.',
  '4, we did not reach the objective.',
  'A hard day, 4.',
  '4, that one got away from us.',
  '4, we did not make it today.',
  'Tough one, 4.',
  'One enemy down.',
  '4 enemy aircraft down.',
  '4 kills, and you came back.',
  '4 kills confirmed. Good shooting.',
  "4 enemy down. That is a squadron's work.",
  '4 confirmed kills. The whole base is talking about it.',
  '4 enemy down! The sky was yours today.',
  '4 kills. I have not seen the like since the war began.',
  '4% on target, that is a marksman.',
  'A new best, too.',
  'We lost 4 of ours, 4 and others. We will remember them.',
  'We lost 4 of ours, 4. We will remember them.',
  'We lost 4. We will remember him.',
  'They shot you down 4 times today.',
  'You went into the water once, but you are here.',
  'Rest, and be ready.',
  'The Emperor will hear of this.',
  'Eat, sleep, and fly again.',
  'Get some rest, we fly again at dawn.',
  'Go get a hot meal. Out.',
  'The coffee is on me tonight.',
  'Study what went wrong and fly again.',
  'The fleet needs you. Go again.',
  'Clear your head and we go again. Out.',
  'Check your aircraft, then try it once more.',
  'A bailed out and is safe, that is what matters.',
  'A and B bailed out and are safe, that is what matters.',
  'The Japanese commander',
  'The squadron commander']) guarda(f, 'comandante.js');
const TUTTO = process.argv.includes('--tutto');
let fallita = false;
for (const l of LING) {
  const c = compila(DIZ[l]); esatte = c.e; modelli = c.m;
  const mancano = [...frasi].filter(([f]) => !coperta(f));
  const senzaChiave = Object.keys(IT).filter(k => !(k in DIZ[l]));   // chiavi che le altre lingue hanno e questa no
  const vuote = Object.entries(DIZ[l]).filter(([k, v]) => !String(v).trim()).length;
  // la frase lunga di OPEN BATTLE deve contenere la traduzione della sua parte «You start right off their coast» (main.js ci inserisce la quota)
  const lunga = Object.keys(DIZ[l]).find(k => k.startsWith('June 1942. Zeros are coming in from the enemy island east of Midway.'));
  const corta = DIZ[l]['You start right off their coast'];
  const introOk = !lunga || !DIZ[l][lunga] || !corta || DIZ[l][lunga].includes(corta);
  const voci = Object.keys(DIZ[l]).length;
  if (mancano.length || senzaChiave.length || vuote || !introOk) fallita = true;
  if (!mancano.length && !senzaChiave.length && !vuote && introOk) { console.log(`lingua ${l}: ${voci} voci, tutto coperto (HTML, missioni, radio)`); continue; }
  console.log(`lingua ${l}: ERRORE (la build si ferma) — ${voci} voci; ${mancano.length} frasi trovate senza traduzione, ${senzaChiave.length} chiavi che mancano rispetto all'italiano, ${vuote} vuote${introOk ? '' : '; INTRO: la frase di OPEN BATTLE non contiene «You start right off their coast» tradotta'}`);
  let n = 0; for (const [f, d] of mancano) { if (n++ < (TUTTO ? 1e9 : 8)) console.log(`  [${d}] ${JSON.stringify(f)}`); }
  if (TUTTO) for (const k of senzaChiave) console.log(`  [manca rispetto a it] ${JSON.stringify(k)}`);
}
// ---- (18/12) la lingua è collegata al gioco? ----
let rotti = 0;
const no = m => { console.log('lingua: ERRORE (la build si ferma) — ' + m); rotti++; };
const leggi = f => fs.existsSync(path.join(PAC, f)) ? fs.readFileSync(path.join(PAC, f), 'utf8') : '';
const htmlSrc = leggi('index.html'), mainSrc = leggi('src/main.js'), linguaSrc = leggi('src/lingua.js'), dizSrc = leggi('src/lingua/dizionari.js');
const selettore = /<select id="o-lingua">([\s\S]*?)<\/select>/.exec(htmlSrc);
for (const l of ['en', ...LING]) if (!selettore || !selettore[1].includes(`value="${l}"`)) no(`il selettore della lingua (index.html, #o-lingua) non ha «${l}»`);
if (!/data-scheda="lingua"/.test(htmlSrc)) no('la scheda LANGUAGE delle impostazioni non c\'è più (index.html)');
if (!/from '\.\/lingua\.js'/.test(mainSrc) || !/collegaLingua\(/.test(mainSrc)) no('main.js non collega più la lingua (import di lingua.js e collegaLingua)');
for (const f of ['menu.js', 'hud.js', 'radio.js']) if (!/from '\.\/lingua\.js'/.test(leggi('src/' + f))) no(`src/${f} non traduce più i testi composti (manca l'import di lingua.js)`);
for (const l of LING) if (!dizSrc.includes(`${l}-interfaccia`) && !dizSrc.includes(`'${l}'`) && !dizSrc.includes(`${l}:`)) no(`dizionari.js non elenca la lingua «${l}»`);
for (const f of ['src/font/noto-sans-jp-400.woff2', 'src/font/noto-sans-jp-700.woff2']) if (!fs.existsSync(path.join(PAC, f))) no(`manca il font giapponese ${f}`);
if (!/noto-sans-jp/i.test(leggi('CREDITS.md'))) no('il font giapponese non è in CREDITS.md');
if (!/LINGUE = \[[^\]]*'ja'[^\]]*\]/.test(linguaSrc)) no('lingua.js non elenca tutte le lingue');
// (18/12) il font giapponese ridotto ha TUTTI i caratteri dei dizionari ja? Un kanji nuovo senza glifo si vede come un quadratino vuoto («tofu»);
// il font è un sottoinsieme (crea-font-giapponese.mjs): se manca un carattere si rifà. Si legge la tabella cmap del woff2 (brotli, senza strumenti esterni).
const caratteriDelFont = file => {
  const b = fs.readFileSync(file); let o = 48; const nT = b.readUInt16BE(12), totComp = b.readUInt32BE(20);
  const uint128 = () => { let v = 0; for (let i = 0; i < 5; i++) { const x = b[o++]; v = v * 128 + (x & 127); if (!(x & 128)) break; } return v; };
  const TAG = ['cmap', 'head', 'hhea', 'hmtx', 'maxp', 'name', 'OS/2', 'post', 'cvt ', 'fpgm', 'glyf', 'loca', 'prep'];
  const tab = [];
  for (let i = 0; i < nT; i++) {
    const fl = b[o++]; const ix = fl & 63, ver = fl >> 6; const tag = ix === 63 ? b.toString('latin1', o, (o += 4)) : TAG[ix];
    const orig = uint128(); const trasf = (tag === 'glyf' || tag === 'loca') ? ver === 0 : ver !== 0;
    tab.push({ tag, len: trasf ? uint128() : orig });
  }
  const dati = zlib.brotliDecompressSync(b.subarray(o, o + totComp)); let p = 0, cmap = null;
  for (const t of tab) { if (t.tag === 'cmap') cmap = dati.subarray(p, p + t.len); p += t.len; }
  if (!cmap) throw new Error('niente cmap');
  const insieme = new Set(); const nSub = cmap.readUInt16BE(2);
  for (let i = 0; i < nSub; i++) {
    const s = cmap.readUInt32BE(4 + i * 8 + 4), fmt = cmap.readUInt16BE(s);
    if (fmt === 4) {
      const n = cmap.readUInt16BE(s + 6) / 2, fine = s + 14, ini = fine + n * 2 + 2;
      for (let k = 0; k < n; k++) { const e = cmap.readUInt16BE(fine + k * 2), a = cmap.readUInt16BE(ini + k * 2); for (let c = a; c <= e && c < 0xFFFF; c++) insieme.add(c); }
    } else if (fmt === 12) {
      const n = cmap.readUInt32BE(s + 12); for (let k = 0; k < n; k++) { const a = cmap.readUInt32BE(s + 16 + k * 12), e = cmap.readUInt32BE(s + 20 + k * 12); for (let c = a; c <= e; c++) insieme.add(c); }
    }
  }
  return insieme;
};
try {
  const usati = new Set(); for (const v of Object.values(DIZ.ja)) for (const ch of String(v)) usati.add(ch.codePointAt(0));
  for (const f of ['400', '700']) {
    const file = path.join(PAC, `src/font/noto-sans-jp-${f}.woff2`); if (!fs.existsSync(file)) continue;
    const nel = caratteriDelFont(file);
    const senza = [...usati].filter(c => c > 0x7f && !nel.has(c) && !/\s/.test(String.fromCodePoint(c)) && c !== 0xFE0F && c !== 0x200B);
    if (senza.length) no(`il font giapponese (${f}) non ha ${senza.length} caratteri dei dizionari ja: «${senza.slice(0, 12).map(c => String.fromCodePoint(c)).join('')}»: rifarlo con strumenti/crea-font-giapponese.mjs`);
  }
} catch (e) { no('lettura del font giapponese fallita: ' + String(e.message).split('\n')[0]); }
// (18/12) etichette della mappa della campagna (iPhone in piedi: «FIRST ON THE WATER», «ZWEIFRONTENKRIEG» uscivano dal riquadro): vanno a capo dentro il riquadro.
{ const css = leggi('src/stile.css');
  if (!/\.mappa-c\{container-type:inline-size\}/.test(css) || !/\.tm-nome b\{[^}]*overflow-wrap:anywhere/.test(css) || !/\.tm-nome\{max-width:min\(\d+px,calc\(50cqw/.test(css)) no('le etichette della mappa della campagna non vanno più a capo nel riquadro (stile.css: .mappa-c, .tm-nome)'); }
// (18/12) pulsanti che su iPhone in piedi (390 px) sono usciti dal riquadro con una traduzione troppo lunga (prova-lingua-layout): tetto di lunghezza per lingua.
// «SAVE REPLAY» in francese («ENREGISTRER REPLAY», 18 lettere) veniva tagliato nel debriefing. Un difetto nuovo di questo tipo: aggiungi qui la sua riga.
const BOTTONI_STRETTI = { 'SAVE REPLAY': 14 };
for (const l of LING) for (const [k, max] of Object.entries(BOTTONI_STRETTI)) { const v = DIZ[l][k]; if (v && [...v].length > max) no(`${l}: «${k}» → «${v}» è lungo ${[...v].length} lettere (massimo ${max}): esce dal pulsante su iPhone`); }
if (!rotti) console.log('lingua: collegata (selettore, scheda, main.js, menu, hud, radio, font giapponese con tutti i caratteri, crediti, etichette della mappa)');
process.exit((rotti || fallita) ? 1 : 0);
