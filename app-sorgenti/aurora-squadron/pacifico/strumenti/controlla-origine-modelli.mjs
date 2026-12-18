// Aurora Squadron: Pacific 1942 — controlla DA DOVE viene ogni modello .glb che entra nel gioco (18/12).
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/controlla-origine-modelli.mjs
//   node .../controlla-origine-modelli.mjs --aggiorna aereo-p51 carrello-p51    (dopo aver cambiato apposta quei file)
// Parte da `npm run build`: se un controllo fallisce la pubblicazione si ferma.
//
// Davide (18/12): «hai tolto i modelli che avevo scaricato da Meshy e hai messo i modelli tuoi fatti a forma di lego orribile».
// Un modello fatto a codice (a blocchi) entrato al posto di uno di Meshy non deve passare senza che qualcuno lo scriva chiaro.
// strumenti/origine-modelli.json dice, per ogni .glb di src/modelli, se è di Meshy (di Davide), di terzi (Sketchfab, CC), misto
// o nostro, e ne fissa l'impronta (sha256). Controlli:
//   1. ogni .glb di src/ ha la sua riga nel file delle origini, e ogni riga ha il suo file;
//   2. l'impronta è quella: se un file cambia (per esempio un modello di Meshy sostituito da uno costruito a codice) la build si
//      ferma finché chi lo ha cambiato non conferma l'origine con --aggiorna (e il cambio si vede nella revisione);
//   3. «nostro» (fatto da noi) solo per i modelli elencati qui sotto in NOSTRI_PERMESSI: aggiungerne uno è una scelta da dichiarare;
//   4. gli aerei che il giocatore pilota (src/aerei/*.js) usano solo modelli di Meshy;
//   5. ogni modello nominato dal codice (flotta.js, schede degli aerei, altri caricatori) è nell'elenco delle origini.
import fs from 'node:fs'; import path from 'node:path'; import crypto from 'node:crypto';
import { PAC } from './comune.mjs';

const FILE_ORIGINI = path.join(PAC, 'strumenti/origine-modelli.json');
// i soli modelli che possiamo costruire noi a codice, con il motivo (CREDITS.md li dice «Nostro»)
const NOSTRI_PERMESSI = new Set([
  'carrello-jfight',   // il modello di Meshy del J-Fight vola già col carrello chiuso: non c'è un carrello di Meshy da usare
  'carrello-sbd',      // idem per l'SBD
]);
const ORIGINI = new Set(['meshy', 'sketchfab', 'misto', 'nostro']);

const sha = f => crypto.createHash('sha256').update(fs.readFileSync(f)).digest('hex');
const sorgenti = new Map();   // nome senza estensione → percorso
(function cerca(d) {
  for (const e of fs.readdirSync(d, { withFileTypes: true })) {
    const p = path.join(d, e.name);
    if (e.isDirectory()) { if (e.name !== 'vendor') cerca(p); }
    else if (e.name.endsWith('.glb')) sorgenti.set(e.name.slice(0, -4), p);
  }
})(path.join(PAC, 'src'));

const doc = JSON.parse(fs.readFileSync(FILE_ORIGINI, 'utf8'));
const M = doc.modelli;

// ---- --aggiorna: ricalcola l'impronta dei modelli nominati (la scelta resta di chi lo lancia) ----
const iAgg = process.argv.indexOf('--aggiorna');
if (iAgg >= 0) {
  const nomi = process.argv.slice(iAgg + 1).filter(a => !a.startsWith('--'));
  if (!nomi.length) { console.log('NO   --aggiorna vuole i nomi dei modelli (es. --aggiorna aereo-p51); controlla che l\'origine scritta sia ancora vera'); process.exit(1); }
  for (const n of nomi) {
    if (!sorgenti.has(n)) { console.log(`NO   ${n}: non c'è in src`); process.exit(1); }
    M[n] ||= { origine: 'meshy', uso: 'DA SCRIVERE' };
    M[n].sha256 = sha(sorgenti.get(n));
    console.log(`ok   ${n}: impronta aggiornata (origine «${M[n].origine}»: se non è più vera, cambiala in origine-modelli.json)`);
  }
  fs.writeFileSync(FILE_ORIGINI, JSON.stringify(doc, null, 1) + '\n');
  process.exit(0);
}

let errori = 0;
const ok = (nome, si, d = '') => { console.log(`${si ? 'ok  ' : 'NO  '} ${nome}${d ? '  ' + d : ''}`); if (!si) errori++; };

// 1. elenco = file
const senzaRiga = [...sorgenti.keys()].filter(n => !M[n]), senzaFile = Object.keys(M).filter(n => !sorgenti.has(n));
ok('modelli: ogni .glb di src ha la sua riga in origine-modelli.json e viceversa', !senzaRiga.length && !senzaFile.length,
  [senzaRiga.length ? `senza riga: ${senzaRiga.join(', ')}` : '', senzaFile.length ? `senza file: ${senzaFile.join(', ')}` : ''].filter(Boolean).join('; '));
ok('modelli: ogni origine è una di meshy, sketchfab, misto, nostro', Object.entries(M).every(([, v]) => ORIGINI.has(v.origine)), Object.entries(M).filter(([, v]) => !ORIGINI.has(v.origine)).map(([n]) => n).join(', '));

// 2. impronte
const cambiati = Object.keys(M).filter(n => sorgenti.has(n) && M[n].sha256 !== sha(sorgenti.get(n)));
ok('modelli: nessun .glb è cambiato senza confermare l\'origine (impronta)', cambiati.length === 0,
  cambiati.length ? `cambiati: ${cambiati.slice(0, 6).join(', ')}${cambiati.length > 6 ? '…' : ''} → se è voluto e l'origine è ancora vera: node strumenti/controlla-origine-modelli.mjs --aggiorna ${cambiati.slice(0, 3).join(' ')}` : '');

// 3. «nostro» solo se permesso
const nostri = Object.entries(M).filter(([, v]) => v.origine === 'nostro').map(([n]) => n);
ok('modelli: solo i modelli «nostri» ammessi sono fatti a codice (Davide vuole i modelli di Meshy)', nostri.every(n => NOSTRI_PERMESSI.has(n)) && [...NOSTRI_PERMESSI].every(n => !M[n] || M[n].origine === 'nostro'),
  nostri.filter(n => !NOSTRI_PERMESSI.has(n)).map(n => `${n} non è ammesso`).join(', '));

// 4. gli aerei del giocatore sono di Meshy
const dirAerei = path.join(PAC, 'src/aerei');
for (const f of fs.readdirSync(dirAerei).filter(f => f.endsWith('.js') && f !== 'index.js')) {
  const t = fs.readFileSync(path.join(dirAerei, f), 'utf8');
  const nomi = [...t.matchAll(/modelli\/([a-z0-9-]+)\.glb/g)].map(m => m[1]);
  const pilotabile = nomi.filter(n => /^(giocatore-|p51d$)/.test(n));
  ok(`aereo ${f.slice(0, -3)}: ha un modello da pilotare`, pilotabile.length >= 1, nomi.join(', '));
  ok(`aereo ${f.slice(0, -3)}: il modello da pilotare è di Meshy`, pilotabile.every(n => M[n] && M[n].origine === 'meshy'), pilotabile.map(n => `${n}=${M[n] && M[n].origine}`).join(', '));
  ok(`aereo ${f.slice(0, -3)}: il carrello è di Meshy o dichiarato «nostro»`, nomi.filter(n => /^carrello-/.test(n)).every(n => M[n] && (M[n].origine === 'meshy' || NOSTRI_PERMESSI.has(n))));
}

// 5. ogni modello nominato dal codice è nell'elenco
const nominati = new Set();
const leggiCodice = d => { for (const e of fs.readdirSync(d, { withFileTypes: true })) { const p = path.join(d, e.name); if (e.isDirectory()) { if (e.name !== 'vendor' && e.name !== 'lingua') leggiCodice(p); } else if (/\.js$/.test(e.name)) {
  const t = fs.readFileSync(p, 'utf8');
  for (const m of t.matchAll(/modelli\/([a-z0-9-]+)\.glb/g)) nominati.add(m[1]);
  if (e.name === 'flotta.js') for (const m of t.matchAll(/\bfile\('([a-z0-9-]+)'\)/g)) nominati.add(m[1]);
} } };
leggiCodice(path.join(PAC, 'src'));
const ignoti = [...nominati].filter(n => !M[n]);
ok('modelli: ogni modello nominato dal codice ha l\'origine scritta', ignoti.length === 0, ignoti.join(', '));
const conta = o => Object.values(M).filter(v => v.origine === o).length;
console.log(`     ${Object.keys(M).length} modelli: ${conta('meshy')} di Meshy, ${conta('sketchfab')} di terzi, ${conta('misto')} misti, ${conta('nostro')} nostri`);

console.log(errori ? `\n${errori} controlli falliti` : '\norigine dei modelli: ok');
process.exit(errori ? 1 : 0);
