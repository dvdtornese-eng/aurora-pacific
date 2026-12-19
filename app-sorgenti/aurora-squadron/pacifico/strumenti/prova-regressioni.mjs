// Prove di regressione del 17/12 (Node, senza browser, pochi secondi): ognuna blocca un difetto già successo online.
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-regressioni.mjs
// Parte da `npm run build` (e dal workflow): se una fallisce la pubblicazione si ferma. Ogni controllo dice quale difetto protegge.
import fs from 'node:fs'; import path from 'node:path';
const PAC = path.resolve(import.meta.dirname, '..');
const leggi = f => fs.readFileSync(path.join(PAC, f), 'utf8');   // un file che non esiste in questa versione fa fallire il controllo (e va in attesa), non la prova intera
// Controlli IN ATTESA delle novità tolte col ripristino del 18/12: elenco in prova-regressioni-attesa.json. Falliscono = ok (la novità non c'è);
// passano = la build si ferma finché non li si toglie dall'elenco (così non restano spenti per dimenticanza).
const IN_ATTESA = new Set(JSON.parse(fs.readFileSync(path.join(PAC, 'strumenti/prova-regressioni-attesa.json'), 'utf8')).nomi);
let inAttesa = 0;
let errori = 0;
const ok = (nome, si, d = '') => {
  if (IN_ATTESA.has(nome)) { if (si) { console.log(`NO  ${nome}  ora passa: toglilo da prova-regressioni-attesa.json`); errori++; } else { console.log(`att ${nome}  [in attesa: difetto aperto o novità tolta col ripristino]`); inAttesa++; } return; }
  console.log(`${si ? 'ok  ' : 'NO  '} ${nome}${d ? '  ' + d : ''}`); if (!si) errori++;
};

// 1. NUVOLE (17/12: «nuvole che riempiono il quadro»): un commit estraneo («Comparse») aveva allargato i cumuli grandi del 25-40%.
//    Tetto sulla larghezza e sull'altezza di ogni famiglia: più grandi di così coprono mezzo schermo dall'alto.
try {
  const src = leggi('src/grafica/nuvole.js');
  const fam = {};
  for (const m of src.matchAll(/^\s{2}(grandi|piccole|mezzo):\s*\{[^}]*largo:\s*\[(\d+),\s*(\d+)\],\s*alto:\s*\[([\d.]+),\s*([\d.]+)\]/gm)) fam[m[1]] = { l: [+m[2], +m[3]], a: [+m[4], +m[5]] };
  const TETTO = { grandi: 620, piccole: 200, mezzo: 300 };
  for (const [k, t] of Object.entries(TETTO)) ok(`nuvole ${k}: larghezza massima ≤ ${t} m`, !!fam[k] && Math.max(...fam[k].l) <= t, fam[k] ? JSON.stringify(fam[k].l) : 'famiglia non trovata');
  ok('nuvole grandi: altezza relativa ≤ 0,9', !!fam.grandi && Math.max(...fam.grandi.a) <= 0.9);
} catch (e) { ok('blocco 1: nuvole' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 2. SCIA DI CONDENSA ALTA del giocatore (17/12: «cunei bianchi» dalle punte delle ali, visti da dietro a 1500 m, la quota di partenza):
//    non deve nascere sotto i 1900 m, la quota di partenza del Dogfight è 1500.
try {
  const m = /\(gp\.position\.y - (\d+)\) \/ 150/.exec(leggi('src/scena.js'));
  ok('scia alta del giocatore: parte sopra la quota di partenza (1500 m)', !!m && +m[1] >= 1700, m ? `soglia ${m[1]} m` : 'riga non trovata');
} catch (e) { ok('blocco 2: scia di condensa alta' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 3. MARE (17/12: «mare con delle linee bianche»): le strisce di schiuma stirate si accendono solo in vera tempesta (≥ 0,65),
//    non col vento normale (la simulazione porta `tempesta` a 0,2-0,4 già a 6 m/s).
try {
  const m = /smoothstep\(([\d.]+),\s*([\d.]+),\s*tempesta\)\s*\*\s*smoothstep\(20\.0,\s*40\.0,\s*prof\);[^\n]*\n\s*creste = max\(creste, stri/.exec(leggi('src/grafica/mare.js'));
  ok('mare: strisce di schiuma solo in vera tempesta', !!m && +m[1] >= 0.6, m ? `da ${m[1]}` : 'riga non trovata');
} catch (e) { ok('blocco 3: mare' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 4. TRAILER (17/12: «aerei americani che sparano ad altri americani»; «voglio quelli blu delle portaerei»; 18/12: «modelli a forma di lego
//    orribile»): il trailer gira sempre col Corsair F4U blu (il modello di Meshy di Davide, già nel gioco: mai il P-51D, mai un aereo
//    costruito in codice come l'F6F) e gli Zero; con un aereo giapponese in carriera i nemici si vestivano da americani. La copia della
//    partita del trailer forza `aereo: AEREO_TRAILER` ('f4u').
try {
  const src = leggi('src/apertura/apertura.js');
  ok('trailer: la partita delle riprese forza l\'aereo del trailer (Corsair blu, mai il P-51D: 17/12)', /AEREO_TRAILER\s*=\s*'f4u'/.test(src) && /partitaTrailer\s*=\s*\(\)\s*=>\s*Object\.create\(partita\(\),\s*\{\s*aereo:\s*\{\s*value:\s*AEREO_TRAILER/.test(src));
  const mn = leggi('src/main.js');
  // (18/12) i filmati d'operazione hanno il lato giapponese (voce FG): chi gioca uno Zero o un Raiden lo vede col suo aereo (`giapponese(ae) ? ae : 'f4u'`), per tutti gli altri l'aereo dei filmati è uno solo, il Corsair
  ok('trailer: la scena parte col Corsair e main.js non rimette né il P-51D né l\'F6F (trailer, filmati)', /creaScena\([^\n]*conTrailer \? 'f4u'/.test(mn) && /trailer \? 'f4u'/.test(mn) && /creaFilmati\([^\n]*cambiaAereo\(giapponese\(ae\) \? ae : 'f4u'\)/.test(mn) && !/cambiaAereo\('(p51|f6f)'\)/.test(mn));
  const cp = leggi('src/apertura/copione.js') + leggi('src/apertura/filmati-dati.js');
  ok('trailer e filmati: nessun P-51 nel copione (modello: \'p51\')', !/modello:\s*'p51'/.test(cp) && !/modello:\s*'f6f'/.test(cp) && /modello:\s*'f4u'/.test(cp));
  ok('trailer: caricamento e trailer usano partitaTrailer', (src.match(/regia\.avvia\(partitaTrailer\(\)\)/g) || []).length >= 2);
} catch (e) { ok('blocco 4: trailer' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 4b. (18/12) NESSUN AEREO COSTRUITO IN CODICE NEL TRAILER. Davide ha ritirato l'F6F Hellcat («modelli a forma di lego orribile») e vuole solo
//     i suoi modelli di Meshy: nel trailer, nei filmati e nelle righe di main.js che li scelgono non c'è più «f6f» né «Hellcat», non c'è un
//     file f6f accanto al trailer (cabina, strumenti di cabina) e la cabina del trailer è quella del Corsair (f4u).
try {
  const { readdirSync, statSync, existsSync } = fs;
  const tutti = d => readdirSync(path.join(PAC, d)).flatMap(n => (statSync(path.join(PAC, d, n)).isDirectory() ? tutti(`${d}/${n}`) : [`${d}/${n}`]));
  const apertura = tutti('src/apertura');
  const nomi = [...apertura, ...tutti('strumenti/cabine')].filter(f => /f6f/i.test(f));
  const testo = apertura.filter(f => /\.(js|json|css|html|mjs)$/.test(f)).filter(f => /\b(f6f|hellcat)\b/i.test(leggi(f)));
  const mn = leggi('src/main.js').split('\n').map((r, i) => [i + 1, r]).filter(([, r]) => /\b(f6f|hellcat)\b/i.test(r) && /trailer|filmat|apertura|cambiaAereo|creaScena/i.test(r));
  ok('trailer: nessun F6F costruito in codice (né file, né riga in src/apertura o nelle righe di main.js per trailer e filmati)', !nomi.length && !testo.length && !mn.length,
    [...nomi, ...testo, ...mn.map(([n]) => `main.js:${n}`)].join(' '));
  ok('trailer: la cabina del trailer è quella del Corsair (apertura/cabina-f4u.webp, strumenti vivi)', existsSync(path.join(PAC, 'src/apertura/cabina-f4u.webp')) && /CABINA_TRAILER\s*=\s*\{\s*f4u:/.test(leggi('src/apertura/strumenti.js')) && /\n  f4u: \{\n\s+quadranti:/.test(leggi('src/apertura/strumenti.js')));
} catch (e) { ok('blocco 4b: nessun aereo costruito in codice nel trailer' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 5. KILL CAM (17/12: «la telecamera trema, si blocca, va in glitch»): al rallentatore la camera deve guardare il bersaglio dove lo si
//    DISEGNA (interpolato tra due passi), non la posizione dell'ultimo passo. Si prova il modulo vero con una scena finta.
try {
  global.matchMedia = () => ({ matches: false });
  const { creaKillCam } = await import(path.join(PAC, 'src/killcam.js'));
  let cam = null;
  const scena = { cinepresa: c => { cam = c ? { pos: [...c.pos], mira: [...c.mira] } : null; } };
  const el = () => ({ hidden: true, classList: { add() {}, remove() {} }, offsetWidth: 0, textContent: '' });
  const kc = creaKillCam({ scena, radice: el(), testo: el() });
  const z = { x: 0, y: 500, z: 0, ox: 0, oy: 500, oz: 0, vivo: true };
  const partita = { passo: 1000, finitoAl: -1, pos: [0, 500, 80] };
  ok('kill cam: parte', kc.proponi('aereo', z, partita, 100));
  let peggiore = 0;
  for (let f = 0; f < 40 && kc.attiva(); f++) {
    // un passo ogni 4 fotogrammi (rallentatore): il bersaglio va avanti di 3 m a passo
    const alfa = (f % 4) / 4;
    if (f % 4 === 0) { z.ox = z.x; z.oy = z.y; z.oz = z.z; z.x += 3; }
    kc.avanza(1 / 60, 100 + f / 60);
    kc.aggiorna(alfa);
    const disegnato = z.ox + (z.x - z.ox) * alfa;
    peggiore = Math.max(peggiore, Math.abs(cam.mira[0] - disegnato));
  }
  ok('kill cam: la mira segue il bersaglio disegnato (errore < 0,05 m)', peggiore < 0.05, `errore massimo ${peggiore.toFixed(3)} m`);
} catch (e) { ok('blocco 5: kill cam' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 6. RIENTRO ALLA BASE (17/12: «finisce le munizioni e non si capisce come ripartire»; 18/12, Davide: «basta scritte sovrascritte a schermo, le
//    informazioni rilevanti via radio»): prima c'era un cartello sulla scena (#rtb), ora lo dice la radio (riserva, secco, munizioni, winchester: le
//    due che mandano a casa sono urgenti, priorità 0, e dicono dove andare) e la freccia verde indica la pista; le barre FUEL e AMMO restano.
try {
  const rd = leggi('src/radio.js'), mn = leggi('src/main.js');
  ok('rientro alla base: nessun cartello a schermo (#rtb) né in index.html né in main.js', !/id="rtb"/.test(leggi('index.html')) && !/\$\('rtb'\)/.test(mn));
  ok('rientro alla base: la radio lo dice (riserva, secco, munizioni, winchester) e main.js le chiama dagli eventi della simulazione', /e === 'riserva' \|\| e === 'secco' \|\| e === 'munizioni' \|\| e === 'winchester'\) radio\.di\(e, tempo\)/.test(mn));
  ok('rientro alla base: «riserva», «secco» e «winchester» sono urgenti (priorità 0) e mandano alla pista (Midway, portaerei, freccia verde)', /\briserva: 0\b/.test(rd) && /\bsecco: 0\b/.test(rd) && /\bwinchester: 0\b/.test(rd) && /Land at Midway or on the carrier to refuel/.test(rd) && /follow the green arrow/.test(rd));
} catch (e) { ok('blocco 6: rientro alla base' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 7. FISCHIO TIPO LARSEN (17/12: «in volo ovunque va in Larsen»): la sirena dei tuffatori era un tono fisso a 690 Hz (e 1380, 2070) acceso
//    dagli Zero in picchiata a ogni inizio volo, e il sibilo del Merlin una sinusoide a volume 0,035. Misurato nel gioco vero: lo spettro
//    in volo non deve più avere picchi stretti a 690 Hz. Qui il controllo sul codice: sirena solo per D3A/SBD, ululato, volume basso.
try {
  const g = leggi('src/audio/gioco.js'), im = leggi('src/audio/impatti.js'), mf = leggi('src/audio/motori-firma.js');
  ok('sirena: solo bombardieri in picchiata (d3a, sbd)', /SIRENA_MODELLI = new Set\(\['d3a', 'sbd'\]\)/.test(g) && /SIRENA_MODELLI\.has\(MODELLI_BATTAGLIA\[a\.m\]\)/.test(g));
  ok('sirena: il tono ulula (non fisso)', /Math\.sin\(ctx\.currentTime \* 5\.5\)/.test(im));
  const vol = /attiva \? ([\d.]+) \* volume/.exec(im), sib = /gb\.gain\.value = ([\d.]+) \* S\.sibilo/.exec(mf);
  ok('sirena: volume ≤ 0,3', !!vol && +vol[1] <= 0.3, vol ? vol[1] : '');
  ok('sibilo del motore: volume ≤ 0,015', !!sib && +sib[1] <= 0.015, sib ? sib[1] : '');
} catch (e) { ok('blocco 7: fischio tipo larsen' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 7d. FIRMA SINTETICA DEI MOTORI SPENTA (17/12, «l'audio è un caos»): le seghe/quadre di motori-firma.js sopra i campioni davano toni fissi
//     (221, 441, 1319, 3085 Hz, +18 dB). Misurato nel gioco vero; qui il controllo che resti spenta e che nessun oscillatore continuo
//     nuovo entri nel mix senza averlo misurato (stesso test: prova-audio-musica-browser.mjs mix, picchi stazionari ≤ 10 dB).
try {
  const g = leggi('src/audio/gioco.js');
  ok('motori: firma sintetica spenta (FIRMA_SINTETICA = false)', /const FIRMA_SINTETICA = false;/.test(g) && /if \(FIRMA_SINTETICA\) \{ const chiave/.test(g) && /if \(FIRMA_SINTETICA\) \{ \/\/ la firma/.test(g));
} catch (e) { ok('blocco 7: fischio tipo larsen' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 7e. SUONI IDENTICI A PALLA SUL TELEFONO (17/12): con fotogrammi lenti più passi della simulazione cadevano sullo stesso istante e i colpi uguali si
//     sommavano. Ora l'ancora dei tempi parte dal passo più vecchio del fotogramma e `suona` non lascia partire più di 2 pezzi identici in 25 ms.
//     Misurato: prova-audio.mjs con FOT_MS=100 (10 fotogrammi/s) identici insieme 4 → 1. Qui il controllo sul codice.
try {
  const g = leggi('src/audio/gioco.js');
  ok('suoni: ancora dei tempi dal passo più vecchio del fotogramma', /if \(vecchio < Infinity\) istante\(vecchio\);/.test(g));
  ok('suoni: tetto ai pezzi identici entro 25 ms', /if \(gemelli >= 2\) return null;/.test(g) && /Math\.abs\(v\.t - t\) < 0\.025/.test(g));
} catch (e) { ok('blocco 7: fischio tipo larsen' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 7g. ANELLI SENZA GIUNZIONE (18/12, «suono strano che gira in continuo» da iPhone): gli anelli (motore, vento, fuoco lontano, cabina) si ripetono ogni 3-4 s; con
//     loopStart/loopEnd la giunzione dipende dal ritardo con cui il decoder taglia l'mp3 (diverso su Safari) e può dare un «tic» periodico. Ora il pezzo ha la
//     dissolvenza incrociata (audio/anello-continuo.js). Misura sintetica: con la giunzione sbagliata di ±0-0,5 s il salto sul giro è ≈ un passo tipico, non 7.
{
  const { anelloContinuo } = await import(new URL('../src/audio/anello-continuo.js', import.meta.url).href);
  const sr = 32000, x = new Float32Array(sr * 8); let q = 1;
  for (let i = 0; i < x.length; i++) { q = (q * 16807) % 2147483647; x[i] = (q / 2147483647 - 0.5) * 0.3 + 0.5 * Math.sin(2 * Math.PI * 85.3 * i / sr) + 0.3 * Math.sin(2 * Math.PI * 170.1 * i / sr); }
  let duro = 0, dis = 0, tip = 0, n = 0;
  for (let k = 0; k < 40; k++) {
    const a = 0.2 + k * 0.0137, z = a + 3.5; duro += Math.abs(x[Math.round(z * sr)] - x[Math.round(a * sr)]);
    const y = anelloContinuo(x, sr, a, z); dis += Math.abs(y[0] - y[y.length - 1]);
    let t = 0; for (let i = 1; i < y.length; i++) t += Math.abs(y[i] - y[i - 1]); tip += t / y.length; n++;
  }
  ok('anelli: giunzione con dissolvenza ≤ 1,5 passi tipici (dura: > 3)', dis / n <= 1.5 * tip / n && duro / n > 3 * tip / n, `dura ${(duro / n).toFixed(2)} · dissolvenza ${(dis / n).toFixed(2)} · passo ${(tip / n).toFixed(2)}`);
  const g = leggi('src/audio/gioco.js');
  ok('anelli: gioco.js usa anelloContinuo e nessun loopStart/loopEnd', /cicloContinuo\(b, a, z\)/.test(g) && !/src\.loopStart|src\.loopEnd/.test(g));
}

// 7h. LIVELLO MENU ↔ VOLO (18/12, «suoni a palla» su iPhone): nel gioco vero il volo era 15-16 dB più forte del menu. Ora effetti del volo a 0,7 e musica
//     del menu a 1,6 (misurato con prova-salto-volume-browser.mjs: salto 7 dB desktop, 1,6 dB telefono emulato; tetto 9 dB). Qui i numeri nel codice.
try {
  const g = leggi('src/audio/gioco.js'), mn = leggi('src/main.js');
  ok('livello: effetti del volo ≤ 0,75 e usati sul bus mix', /export const LIVELLO_EFFETTI_VOLO = 0\.7\b/.test(g) && /mix\.gain\.value = LIVELLO_EFFETTI_VOLO/.test(g));
  ok('livello: musica di menu/fine volo 1,6 (pausa 0,35, volo 1)', /modo === 'pausa' \? 0\.35 : 1\.6;/.test(mn) && /modo === 'volo'\) return attesa \? 0\.35 : 1;/.test(mn));
} catch (e) { ok('blocco 7h: livello menu/volo' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 8. TRAILER D'AVVIO INTERO (17/12: «l'hai tagliato»): all'avvio parte la versione intera (36 s); quella corta resta solo a WATCH INTRO se mai.
try {
  const a = leggi('src/apertura/apertura.js');
  ok("trailer d'avvio: parte intero (avviaTrailer(false) in pronto)", /progresso\(1, 'READY'\);[\s\S]{0,200}avviaTrailer\((false)?\)/.test(a) && !/avviaTrailer\(true\)/.test(a));
} catch (e) { ok("blocco 8: trailer d'avvio intero" + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 9. CAMERA DA DIETRO: L'AEREO INTERO NELLO SCHERMO (17/12: «i nuovi aerei non sono ben posizionati»; 18/12: «sull'iPhone in orizzontale lo schermo
//    si riempie del culo dell'aereo»). B-25, G4M e C-47 coprivano il 58-71% della larghezza e fino all'85% dell'altezza. La regola sta in
//    src/inquadratura.js e la prova coi vertici veri dei 15 modelli è strumenti/prova-inquadratura.mjs (nella build); qui il filo che le tiene
//    legate: scena.js usa la regola e la build esegue la prova.
try {
  const sc = leggi('src/scena.js'), pk = fs.readFileSync(path.join(PAC, '../../../package.json'), 'utf8');
  ok("camera dietro: l'aereo intero nel rettangolo sicuro (kDietro in scena.js)", /import \{[^}]*kDietro[^}]*\} from '\.\/inquadratura\.js'/.test(sc) && /kDietro\(\{[^}]*punti: profiloAereoOra/s.test(sc));
  ok('camera dietro: la prova strumenti/prova-inquadratura.mjs è nella build (npm run build)', /strumenti\/prova-inquadratura\.mjs/.test(pk) && fs.existsSync(path.join(PAC, 'strumenti/prova-inquadratura.mjs')));
} catch (e) { ok("blocco 9: camera da dietro, aereo intero nello schermo" + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 10. TRAILER BLOCCATO (17/12: «il video di presentazione è cambiato… l'hai tagliato»): durata, numero e confini delle scene sono quelli dell'originale
//     (36 s, 16 inquadrature dell'originale + `cannoni`, 18/12: Davide ha chiesto il Corsair che spara allo Zero con spari più spettacolari;
//     è un pezzo preso a `colpito`, nessuna scena tolta). Se si cambia il copione apposta, si aggiorna questa tabella nello stesso commit.
try {
  const { TRAILER, DURATA } = await import(new URL('../src/apertura/copione.js', import.meta.url).href);
  const ATTESE = [['gancio', 0, 3.1], ['squadriglia', 3.1, 6.06], ['elica', 6.06, 7.6], ['pilota', 7.6, 9.65], ['cabina', 9.65, 10.75], ['rottura', 10.75, 12.07], ['dal sole', 12.07, 14], ['virata', 14, 16], ['mirino', 16, 18.06], ['cannoni', 18.06, 19.56], ['colpito', 19.56, 21], ['in mare', 21, 24.02], ['flotta', 24.02, 26], ['contraerea', 26, 27.7], ['picchiata', 27.7, 29.62], ['impatto', 29.62, 32.57], ['titolo', 32.57, 37]];
  const q = TRAILER.inquadrature;
  ok('trailer: durata 36 s', DURATA === 36 && TRAILER.durata === 36);
  ok('trailer: 17 inquadrature (le 16 dell\'originale e i cannoni)', q.length === ATTESE.length && q.length === 17, q.length);
  ok('trailer: nomi e confini delle scene invariati', ATTESE.every((a, i) => q[i] && q[i].nome === a[0] && q[i].da === a[1] && q[i].a === a[2]));
} catch (e) { ok('blocco 10: trailer bloccato' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 11. PROPORZIONI DEGLI AEREI (17/12): apertura alare di ogni aereo del giocatore = quella vera (±3 %). L'inquadratura da dietro
//     si prova in prova-inquadratura.mjs (nella build) e nel browser con prova-dispositivi-browser.mjs.
try {
  const { AEREI_GIOCO } = await import(new URL('../src/aerei/index.js', import.meta.url).href);
  const VERE = { p51: 11.28, f4u: 12.5, p38: 15.85, p47: 12.42, tbf: 16.5, sbd: 11.2, a6m: 12, jfight: 11, f6f: 13.05, b25: 20.6, g3m: 24.89, c47: 29.11, p47d: 12.42, a6m46: 12, rustwing: 10.7 };   // sbd: il modello ha l'ala corta, scelta documentata in sbd.js
  const lista = Array.isArray(AEREI_GIOCO) ? AEREI_GIOCO : Object.values(AEREI_GIOCO);
  for (const a of lista) {
    if (a.id === 'p51') continue;   // il riferimento: modello fatto a mano, apertura 11,3 (CHASE_APERTURA)
    const vera = VERE[a.id];
    if (vera === undefined) { ok(`aereo ${a.id}: apertura nota`, false, 'aereo nuovo: aggiungerlo a VERE'); continue; }
    const m = a.preparazione && a.preparazione.misura;
    ok(`aereo ${a.id}: apertura ${m} m ≈ ${vera} m`, !!m && Math.abs(m - vera) / vera <= 0.03);
  }
} catch (e) { ok('blocco 11: proporzioni degli aerei' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 12. NEMICI DEL TRAILER E PILOTA FERMO (17/12: «p51d che sparano altri p51d invece dei giapponesi»; «il pilota non deve alzare le mani»).
//     Causa del primo: gli attori `ruolo: 'zero'` senza `modello` prendevano il default 'p51' e nemici3d disegna ciò che dice `m`.
//     Qui: ogni nemico del trailer si disegna come Zero (modello giapponese), ogni amico come aereo americano; nessun gesto con le
//     mani nel trailer (nemmeno `forza`, dal 18/12); la vita in volo muove davvero gli aerei.
try {
  const { TRAILER } = await import(new URL('../src/apertura/copione.js', import.meta.url).href);
  const { nomeModelloAttore } = await import(new URL('../src/apertura/modello-attore.js', import.meta.url).href);
  const { vitaPosa } = await import(new URL('../src/apertura/vita.js', import.meta.url).href);
  const GIAP = new Set(['zero', 'b5n', 'd3a', 'g3m', 'jfight']), USA_ = new Set(['f4u']);   // amici del trailer: solo il Corsair blu (17/12: non il P-51D; 18/12: non l'F6F costruito in codice)
  let nemici = 0, storti = [];
  for (const q of TRAILER.inquadrature) for (const [nome, d] of Object.entries(q.attori || {})) {
    const m = nomeModelloAttore(d);
    if (d.ruolo === 'zero') { nemici++; if (!GIAP.has(m)) storti.push(`${q.nome}/${nome}=${m}`); }
    else if (!USA_.has(m)) storti.push(`${q.nome}/${nome}=${m}`);
  }
  ok(`trailer: tutti i ${nemici} nemici sono giapponesi, gli amici americani`, nemici > 0 && !storti.length, storti.join(' '));
  const reg = leggi('src/apertura/regia.js');
  ok('regia: il modello dell\'attore viene da modelloAttore (niente default p51 per gli Zero)', /m:\s*modelloAttore\(d\)/.test(reg) && !/d\.modello \|\| 'p51'/.test(reg));
  const cop = leggi('src/apertura/copione.js');
  const gesti = [...cop.matchAll(/gesto:\s*\['(\w+)'/g)].map(m => m[1]);   // (18/12) nessuna eccezione: nemmeno `forza` (lo Zero che lotta con la cloche)
  ok('trailer: il pilota non fa gesti con le mani (solo testa e bocca)', gesti.length === 0, gesti.join(','));
  // la vita in volo: in 2,5 s (un'inquadratura) rollio e beccheggio cambiano abbastanza da vedersi, ma piano (niente scossette)
  let rolMax = 0, becMax = 0, velMax = 0, prev = null;
  for (let s = 0; s < 6; s++) for (let t = 0; t <= 2.5; t += 0.05) {
    const v = vitaPosa(10 + s * 7 + t, 1.3 + s * 2.1, 1, {}); rolMax = Math.max(rolMax, Math.abs(v.rol)); becMax = Math.max(becMax, Math.abs(v.bec));
    if (prev && t > 0) velMax = Math.max(velMax, Math.abs(v.rol - prev) / 0.05); prev = v.rol;
  }
  ok(`vita in volo: rollio fino a ${rolMax.toFixed(1)}°, beccheggio ${becMax.toFixed(1)}°`, rolMax >= 4 && becMax >= 1.5);
  ok(`vita in volo: mai scossette (rollio ${velMax.toFixed(1)}°/s ≤ 14)`, velMax <= 14);
} catch (e) { ok('blocco 12: nemici del trailer e pilota fermo' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 12b. (18/12) TRAILER E PORTAEREI (Davide/mondo 3D: con la portaerei d'epoca «il fumaiolo a sinistra può finire davanti alla camera»):
//      la regia del trailer gira a vuoto su cinque schermi (Mac, iPhone di lato e dritto, iPad di lato e in piedi) contro lo scafo vero
//      dei .glb (strumenti/prova-inquadrature-nave.mjs): la camera non attraversa la nave né ha parti alte nel terzo centrale entro 30 m,
//      l'isola e il fumaiolo non restano tagliati dal bordo del quadro per più di mezzo secondo (sul telefono dritto compariva il fumaiolo
//      a sinistra), la portaerei sta intera nel quadro per tutto il colpo, e niente bombe né razzi sotto gli aerei del trailer (carichi = Marte)
try {
  const { controlla } = await import(path.join(PAC, 'strumenti/prova-inquadrature-nave.mjs'));
  const r = await controlla({ semi: [1] });
  ok('trailer: camera fuori dalla portaerei, fumaiolo e isola non tagliati dal quadro, nave intera nel colpo, niente carichi sotto gli aerei', r.difetti.length === 0, r.difetti[0] || '');
} catch (e) { ok('blocco 12b: camere del trailer e portaerei' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 6. NAVI (17/12: «alcune navi si intersecavano e andavano insieme»): una nave ferita restava indietro e attraversava quelle dietro.
//    Dopo ogni passo gli scafi restano a più di 20 m (sim/navi.js, separaNavi); prova rapida nei casi con feriti e formazione stretta.
try {
  const { spawnSync } = await import('node:child_process');
  const r = spawnSync(process.execPath, [path.join(PAC, 'strumenti/prova-navi-distanze.mjs')], { env: { ...process.env, RAPIDA: '1' }, encoding: 'utf8' });
  ok('navi: mai due scafi a meno di 20 m (feriti, formazione stretta)', r.status === 0, (r.stdout || '').trim().split('\n').pop());
} catch (e) { ok('blocco 6: navi' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 7. GREGARI E CARICHI (17/12): bot sempre presenti e DAVANTI al giocatore (si vedono); niente bombe e razzi sotto le ali nel volo libero
//    e nel Dogfight (foto di Davide: «bombe e missili dove non servono»); la scuola dura poco (≤ 14 passi) e le bombe entrano solo al loro passo.
try {
  const { nuovaPartita } = await import(path.join(PAC, 'src/sim/volo.js'));
  const { LEZIONI } = await import(path.join(PAC, 'src/sim/scuola.js'));
  for (const modo of ['esplora', 'dogfight']) {
    const s = nuovaPartita(1, modo);
    const gr = s.stormo.filter(a => a.gregario);
    ok(`${modo}: due gregari`, gr.length === 2);
    ok(`${modo}: i gregari volano davanti al giocatore`, gr.every(g => (g.x - s.pos[0]) * s.dir[0] + (g.z - s.pos[2]) * s.dir[2] > 10));
    ok(`${modo}: nessun carico di bombe o razzi`, s.ord === null);
  }
  // (17/12, Davide: «hai mischiato le animazioni della scuola con quelle del Dogfight») i segni degli ordini ai gregari hanno uno stile
  // proprio (ordini: 1 → ambra/azzurro, anelli sottili), durano 5 s dopo l'ordine e non esistono nella scuola; il Dogfight non mostra segni della scuola
  const { segniOrdini } = await import(path.join(PAC, 'src/sim/gregari.js'));
  const { segniScuola } = await import(path.join(PAC, 'src/sim/scuola.js'));
  const dg = nuovaPartita(1, 'dogfight');
  ok('dogfight: nessun segno senza ordine recente', segniOrdini(dg) === null && segniScuola(dg) === null);
  dg.ordineAl = dg.passo; dg.ordine = 1;
  const so = segniOrdini(dg);
  ok('dogfight: dopo un ordine i segni sono di stile «ordini», mai da scuola', !!so && so.ordini === 1 && so.n === 0);
  dg.passo += 400;
  ok('dogfight: i segni degli ordini spariscono dopo 5 s', segniOrdini(dg) === null);
  const sc0 = nuovaPartita(1, 'dogfight', { scuola: 1 }); sc0.ordineAl = sc0.passo;
  ok('scuola: niente segni degli ordini (ha i suoi)', segniOrdini(sc0) === null);
  ok('missione d\'attacco: carico completo', nuovaPartita(1, 'dogfight', { missione: 'convoy' }).ord !== null);
  ok('scuola: al massimo 14 passi', LEZIONI[0].passi.length <= 14, String(LEZIONI[0].passi.length));
  ok('scuola: nessun carico all\'inizio', nuovaPartita(1, 'dogfight', { scuola: 1 }).ord === null);
  const f = nuovaPartita(1, 'esplora', { aiuto: 'facile' }), d = nuovaPartita(1, 'esplora', { aiuto: 'difficile' }), m = nuovaPartita(1, 'esplora');
  ok('rifornimento: facile senza carburante, medio 10 min, difficile 7 min', f.carb === -1 && m.carb === 1 && d.carb === 1 && m.minutiCarb === 10 && d.minutiCarb === 7);
} catch (e) { ok('blocco 7: gregari e carichi' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 13. F6F HELLCAT DI MESHY (18/12: Davide ha ritirato l'Hellcat costruito in codice, «lego orribile», e l'ha rifatto su Meshy). I tre file
//     sono del modello di Meshy e non di un generatore in codice: niente strumenti/crea-f6f.mjs, scheda e manifesto dicono «Meshy»; il
//     giocatore ha la normal map e al massimo 20.500 triangoli, la battaglia una copia da vicino e una leggera da lontano, le pale
//     ferme del file e il carrello sono tolti (preparazione.pale, battaglia.elica.tagli), la matricola «19» del fianco destro è raddrizzata.
try {
  const glb = f => { const b = fs.readFileSync(path.join(PAC, 'src/modelli', f)); const n = b.readUInt32LE(12); return JSON.parse(b.subarray(20, 20 + n).toString('utf8')); };
  const gi = glb('giocatore-f6f.glb'), ae = glb('aereo-f6f.glb'), ca = glb('carrello-f6f.glb');
  const tris = (j, nome) => { const m = j.meshes.find(x => (x.name || '') === nome); return m ? j.accessors[m.primitives[0].indices].count / 3 : -1; };
  ok('f6f giocatore: il materiale usa una normal map (pannelli e rivetti in rilievo)', !!gi.materials[0].normalTexture && gi.images.length >= 3);
  ok('f6f giocatore: una sola mesh, massimo 20.500 triangoli', gi.meshes.length === 1 && tris(gi, '') > 15000 && tris(gi, '') <= 20500, String(tris(gi, '')));
  ok('f6f battaglia: copia vicina fino a 6.000 triangoli e copia leggera (lod) fra 500 e 1.200', tris(ae, '') > 3000 && tris(ae, '') <= 6000 && tris(ae, 'lod') >= 500 && tris(ae, 'lod') <= 1200, `${tris(ae, '')} e ${tris(ae, 'lod')}`);
  ok('f6f carrello: due gambe e il ruotino di coda', ['CarrelloSinistra', 'CarrelloDestra', 'CarrelloCoda'].every(n => ca.nodes.some(x => x.name === n)));
  // (18/12) il ruotino di coda si era portato dietro un pezzo di timone (scatola `battaglia.carrello` troppo larga): nel gioco
  // era un'asta di 2 m sotto la coda e il timone del giocatore aveva un buco. Il perno giusto sta sotto la pancia, a z 3,3-4,3
  const coda = ca.nodes.find(x => x.name === 'CarrelloCoda');
  ok('f6f carrello: il ruotino di coda ha il perno sotto la pancia (y sotto −0,5, z 3,3-4,3), non sul timone', !!coda && !!coda.translation && coda.translation[1] < -0.5 && coda.translation[2] > 3.3 && coda.translation[2] < 4.3, coda && coda.translation ? coda.translation.map(v => v.toFixed(2)).join(',') : 'manca');
  ok('f6f: nessun generatore in codice (strumenti/crea-f6f.mjs non c\'è)', !fs.existsSync(path.join(PAC, 'strumenti/crea-f6f.mjs')));
  const sc = leggi('src/aerei/f6f.js'), man = JSON.parse(leggi('strumenti/origine-modelli.json')).modelli;
  ok('f6f: la scheda dice Meshy, non «in codice»', /Meshy/.test(sc) && !/costruit[oa] in codice con/.test(sc));
  ok('f6f: i tre file sono dichiarati di Meshy in origine-modelli.json', ['giocatore-f6f', 'aereo-f6f', 'carrello-f6f'].every(n => man[n] && man[n].origine === 'meshy'));
  ok('f6f: pale ferme del file tolte nel giocatore (preparazione.pale) e in battaglia (elica.tagli)', /pale:\s*\[\[/.test(sc) && /tagli:\s*\[\[/.test(sc));
  ok('f6f: la matricola «19» del fianco destro è raddrizzata nel giocatore e nei gregari (raddrizza-scritte.mjs conosce giocatore-f6f.glb e aereo-f6f.glb)', /'giocatore-f6f\.glb'/.test(leggi('strumenti/raddrizza-scritte.mjs')) && /'aereo-f6f\.glb'/.test(leggi('strumenti/raddrizza-scritte.mjs')));
} catch (e) { ok('blocco 13: f6f hellcat di Meshy' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 5. NEBBIA BASSA (17/12: «mare di latte» a 1200 m, scena bianca): i due teli a 35/85 m non devono coprire il mare visto da sopra.
//    Densità massima ≤ 0,6 e sparizione completa entro 900 m di quota della camera.
try {
  const src = leggi('src/grafica/luce-aria.js');
  const d = /mix\(0\.3, ([\d.]+), fitta\)/.exec(src), f = /1\.0 - smoothstep\(([\d.]+), ([\d.]+), cameraPosition\.y\)/.exec(src);
  ok('nebbia bassa: densità massima ≤ 0,6', !!d && +d[1] <= 0.6, d ? `max ${d[1]}` : 'riga non trovata');
  ok('nebbia bassa: sparisce entro 900 m di quota', !!f && +f[2] <= 900, f ? `${f[1]}-${f[2]} m` : 'riga non trovata');
} catch (e) { ok('blocco 5: nebbia bassa' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 14. HUD SU TELEFONO IN VERTICALE (17/12: «LOAD copre GUNS e le barre»): i contatori in alto a sinistra vanno a capo, quindi LOAD e
//     carburante/munizioni non possono avere un `top` fisso: stanno sotto il blocco, misurato da main.js (--sx-fondo).
//     (Controllo vero con le misure: strumenti/prova-dispositivi-browser.mjs, "elementi dell'HUD non si coprono".)
try {
  const css = leggi('src/stile.css') + '\n' + leggi('src/stile-40.css');
  const fissi = [...css.matchAll(/#(carico|carburante)(?:\.solo)?\s*\{[^}]*\btop:\s*calc\(max\(10px,env\(safe-area-inset-top\)\) \+ \d+px\)/g)].map(m => m[1]);
  ok('hud: carico e carburante non hanno un top fisso sotto i contatori', !fissi.length, fissi.join(' '));
  ok('hud: main.js misura il fondo dei contatori (--sx-fondo)', /--sx-fondo/.test(leggi('src/main.js')) && /var\(--sx-fondo/.test(css));
} catch (e) { ok('blocco 14: hud su telefono in verticale' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 15. PILOTA SENZA «MIMETICA A PUNTINI» (17/12: il giubbotto di Meshy, fatto di isolette di texture, con rilievo e grana a puntini
// sembrava neve). Il corpo usa un colore sfumato nello spazio (pilota-pulito.js) e il rilievo della grana si spegne dove c'è.
try {
  const pv = leggi('src/grafica/pilota-vivo.js'), pd = leggi('src/grafica/pilota-dettaglio.js'), pp = leggi('src/grafica/pilota-pulito.js');
  ok('pilota: il colore del corpo viene da coloriPuliti e arriva agli attributi pulito/pesoPulito', /coloriPuliti\(/.test(pv) && /'pulito'/.test(pv) && /'pesoPulito'/.test(pv));
  ok('pilota: lo shader spegne rilievo e macchie della grana dove il colore è pulito', /\(1\.0 - vPesoP\)/.test(pd) && (pd.match(/vPesoP/g) || []).length >= 5);
  ok('pilota: testa e mani restano con la texture originale (esclusi dal colore pulito)', /'Testa'/.test(pv) && /'ManoSx'/.test(pv) && /esclusi/.test(pp));
  ok('pilota: normal map attenuata (≤ 0,3) sul corpo', /normalScale\.setScalar\((0(\.\d+)?)\)/.test(pv) && +pv.match(/normalScale\.setScalar\(([\d.]+)\)/)[1] <= 0.3);
} catch (e) { ok('blocco 15: pilota senza «mimetica a puntini»' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 16. SCIE ALTE SOLO AI BOMBARDIERI (17/12: i gregari e i caccia nemici lasciavano nastri bianchi larghissimi, perché `grande` è un
// fattore di scala sempre vero). La condensa alta (nastro da 6 m, 20 s) parte solo dai pesanti (fattore > 1); la condensa
// delle ali dei caccia parte solo oltre 5 g; il nastro alto non supera 3 m di raggio.
try {
  const n3 = leggi('src/nemici3d.js'), ef = leggi('src/grafica/effetti.js');
  ok('scie alte: solo se grande > 1 (bombardieri), non per ogni aereo', /grande > 1 && a\.vivo && dz\.position\.y > QUOTA_SCIA/.test(n3));
  ok('condensa delle ali dei caccia: da 5 g', /\(st\.g - 5\) \/ 3/.test(n3));
  const r1 = +ef.match(/altaQuota: \{ r0: [\d.]+, r1: ([\d.]+)/)[1];
  ok('nastro alto: raggio finale ≤ 3 m', r1 <= 3, `r1 ${r1}`);
} catch (e) { ok('blocco 16: scie alte solo ai bombardieri' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 8. TELEFONO IN PIEDI (17/12, QA: «gli strumenti sono coperti da BOOST, FIRE e dal radar»): i tre quadranti stanno in fila a sinistra
//    di BOOST (raggio QV, primo a 14 px dal bordo), la minimappa sopra di loro; (l'avviso «ruota il telefono» ora lo dice la radio).
try {
  const hud = leggi('src/hud.js'), css = leggi('src/stile.css');
  const q = /const QV = (\d+)/.exec(hud);
  ok('telefono in piedi: tre quadranti a sinistra di BOOST (3 × 2 × QV + margini ≤ 190 px)', !!q && 14 + 6 * +q[1] + 12 <= 190, q ? `QV ${q[1]}` : 'QV non trovato');
  ok('telefono in piedi: la minimappa sale sopra i quadranti', /verticale\(w, h\)\) return \{ piccolo, r, mx[^}]*my: h - QV \* 2/.test(hud));
  ok('«ruota il telefono»: non è più un cartello sopra la scena (18/12), lo dice la radio una volta per volo (blocco 44)', !/id="ruota"/.test(leggi('index.html')) && !/#ruota\b/.test(css) && /radio\.istruzione\('Leader, turn your phone sideways/.test(leggi('src/main.js')));
} catch (e) { ok('blocco 8: telefono in piedi' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 9. HUD E MENU SU iPHONE (18/12): in piedi i contatori vanno a capo a sinistra dei tre tondi e LOAD/FUEL stanno sotto (--sx-fondo);
//    di lato i pulsanti del menu stanno tutti nello schermo. Prova nel browser: prova-dispositivi (iPhone).
try {
  const css = leggi('src/stile.css'), main = leggi('src/main.js');
  ok('telefono in piedi: contatori a capo e lontani dai tre tondi', /orientation:portrait\) and \(max-width:700px\)\{\s*\.angolo\.sx\{flex-wrap:wrap;[^}]*max-width:calc\(100% - 172px\)/.test(css));
  ok('telefono in piedi: LOAD e FUEL sotto il blocco dei contatori (--sx-fondo)', /#carico\{[^}]*var\(--sx-fondo/.test(css) && /#carburante\{[^}]*var\(--sx-fondo/.test(css) && /setProperty\('--sx-fondo'/.test(main));
  ok('iPhone di lato: menu compatto, tutti i pulsanti dentro lo schermo', /max-height:420px\)\{[^}]*\.menu\{gap:4px 14px\}[\s\S]*?\.m-btn\.primario\{min-height:40px/.test(css));
} catch (e) { ok('blocco 9: HUD e menu su iPhone' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 6. NUVOLE POVERE (18/12, Davide: «fatte come le farebbe un bambino»): le forme dei cumuli devono restare ricche (modello Meshy
//    a 1400 triangoli vicino / 350 lontano, non i 320/80 «poligoni» del 7/12) e lo shader deve avere i riccioli fini (terza ottava).
{
  const glb = fs.readFileSync(path.join(PAC, 'src/modelli/nuvole.glb'));
  ok('nuvole.glb: forme ricche (≥ 150 KB)', glb.length >= 150000, `${Math.round(glb.length / 1024)} KB`);
  ok('nuvole: lo shader ha la terza ottava di rumore', /n3\s*=\s*texture\(rumore/.test(leggi('src/grafica/nuvole.js')));
}

// 17. GREGARI UNO DENTRO L'ALTRO (18/12, Davide: «ci sono due modelli di aereo uno dentro l'altro quando gioco», dopo i gregari sempre presenti):
//     pilotaGregario non aveva nessuna separazione: i due gregari sceglievano lo stesso Zero e passavano dal giocatore o fra loro (centri a 1-4 m,
//     per secondi interi; su 495 voli di 2 minuti 231 avevano almeno un momento sotto i 12 m, in tutto 470 s). Con l'apertura di un P-51 di
//     11,3 m, sotto i 12 m i modelli si toccano. Ora `separaGregario` (sim/gregari.js, regole 114) sterza via dal punto di massimo avvicinamento.
//     Dieci voli simulati di 90 s col pilota automatico, in attesa e all'attacco (ordini COVER, ATTACK, TARGET, BREAK; sei missioni, due bravure):
//     nessuna coppia (giocatore, gregario, gregario) a meno di 12 m fra i centri.
try {
  const { nuovaPartita, passo } = await import(path.join(PAC, 'src/sim/volo.js'));
  const { creaPilota, ABILITA } = await import(path.join(PAC, 'strumenti/pilota-auto.mjs'));
  const MIN = 12, cattivi = [];
  // [missione, bravura, ordine]: 0 COVER, 1 ATTACK, 3 MY TARGET, 4 BREAK (sim/gregari.js ORDINE)
  const VOLI = [['scramble', 'discreto', 0], ['scramble', 'bravo', 0], ['hornets', 'discreto', 0], ['hornets', 'bravo', 0], ['scramble', 'discreto', 1],
    ['scramble', 'bravo', 3], ['hornets', 'discreto', 1], ['hornets', 'bravo', 4], ['fortress', 'discreto', 1], ['twofronts', 'discreto', 0]];
  for (const [id, ab, ord] of VOLI) {
    const s = nuovaPartita(1, 'dogfight', { missione: id }); s.invulnerabileFino = 1e9; s.ordine = ord;
    const pil = creaPilota(ABILITA[ab], 1);
    let minD = 1e9, sotto = 0;
    for (let i = 0; i < 60 * 90; i++) {
      passo(s, pil(s)); s.eventi.length = 0;
      const L = [s.pos]; for (const a of s.stormo) if (a.gregario && a.vivo) L.push([a.x, a.y, a.z]);
      let dentro = false;
      for (let a = 0; a < L.length; a++) for (let b = a + 1; b < L.length; b++) { const d = Math.hypot(L[a][0] - L[b][0], L[a][1] - L[b][1], L[a][2] - L[b][2]); if (d < minD) minD = d; if (d < MIN) dentro = true; }
      if (dentro) sotto++;
    }
    if (sotto) cattivi.push(`${id}/${ab}/ordine ${ord}: min ${minD.toFixed(1)} m, ${(sotto / 60).toFixed(1)} s sotto ${MIN} m`);
  }
  ok(`gregari: mai a meno di ${MIN} m dal giocatore né fra loro (${VOLI.length} voli simulati da 90 s, anche all'attacco)`, !cattivi.length, cattivi.join(' | '));
} catch (e) { ok('blocco 17: gregari uno dentro l\'altro' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 18. SCUOLA, PASSO «WINGMEN ATTACK» SALTATO (18/12, collaudo): entra() azzera S.b e il passo non lo reimposta, quindi `abbattutiGregari + abbattuti - S.b >= 1`
//     è vera appena si entra (i passi 6 e 7 hanno già dato due abbattimenti): la frase «They are attacking» e i segni durano un fotogramma.
//     Si entra nel passo come fa entra() (S.b = 0, poi l'`entra` del passo, se c'è) con due Zero già abbattuti dal giocatore: non deve essere già finito.
try {
  const { LEZIONI, creaScuola } = await import(path.join(PAC, 'src/sim/scuola.js'));
  const L = LEZIONI.find(l => l.passi.some(p => p.titolo === 'WINGMEN ATTACK'));
  const i = L.passi.findIndex(p => p.titolo === 'WINGMEN ATTACK'), S = creaScuola(L);
  const s = { abbattuti: 2, abbattutiGregari: 0, ordine: 1, zeri: [], stormo: [], pos: [0, 1000, 0], dir: [0, 0, 1], passo: 0 };
  S.p = i; S.b = 0; L.passi[i].entra?.(s, S);
  ok('scuola: il passo «WINGMEN ATTACK» non è già finito appena si entra (con 2 abbattimenti dei passi prima)', !L.passi[i].fatto(s, S));
} catch (e) { ok('blocco 18: scuola, passo WINGMEN ATTACK' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }
//     Stessa famiglia di difetti per TUTTI i passi: entrando in un passo con i contatori già alti dai passi prima (abbattimenti, bombardieri, bersagli
//     a terra, acrobazie), nessun passo deve essere già finito. Uno che lo è passa in un fotogramma e il giocatore non ne sente la frase né ne vede i segni.
try {
  const { LEZIONI, creaScuola } = await import(path.join(PAC, 'src/sim/scuola.js'));
  const L = LEZIONI[0], subito = [];
  L.passi.forEach((P, i) => {
    const S = creaScuola(L);
    // i gregari partono in formazione (ordine 2); il passo FORM UP viene dopo quello d'attacco (ordine 1)
    const s = { abbattuti: 6, abbattutiGregari: 2, giuBombardieri: 3, distruttiTerra: 3, manovre: 4, atterraggi: 0, ordine: P.titolo === 'FORM UP' ? 1 : 2, carrello: 0, rulla: true, usoArmi: 0, eventi: [],
      ord: { b: 0 }, ordigni: [], ordPronto: 0, zeri: [], stormo: [], aTerra: [], pos: [0, 400, 0], dir: [0, 0, 1], suolo: 0, passo: 600, vel: 60, spari: 0, prossimoColpo: 0 };
    S.p = i; S.da = s.passo; S.b = 0;
    try { P.entra?.(s, S); } catch { /* i passi che creano bersagli vogliono una partita vera: questi non dipendono dai contatori */ }
    let fatto = false; try { fatto = !!P.fatto(s, S); } catch { fatto = false; }
    if (fatto) subito.push(`${i + 1} ${P.titolo}`);
  });
  ok('scuola: nessun passo è già finito appena si entra (contatori alti dai passi prima)', !subito.length, subito.join(', '));
} catch (e) { ok('blocco 18b: scuola, passi già finiti all\'ingresso' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 19. CLICK TO FLY SENZA IL BLOCCO DEL PUNTATORE (18/12, CI: «webkit mac 1440x900: il volo gira» a 0,0 passi/s in tutte le esecuzioni): sul computer col
//     mouse il volo aspetta il clic che blocca il puntatore (velo CLICK TO FLY); se il browser non ha requestPointerLock (WebKit di Playwright su Linux,
//     iPadOS col trackpad [DA VERIFICARE]) comandi.blocca() esce in silenzio, non arriva nessun pointerlockerror e il volo resta fermo per sempre.
//     Riprodotto togliendo requestPointerLock a Chromium: 0 passi/s, body.attesa, e anche dopo un clic sul velo. Ora: conClic guarda il supporto
//     (puntatoreBloccabile), il clic senza risposta vale come rifiuto, e il mouse vola a puntatore libero (la cloche segue il cursore, comandi.js).
try {
  const main = leggi('src/main.js');
  const m = /const conClic = \(\) => \{([\s\S]*?)\n\};/.exec(main);
  ok('computer col mouse: senza requestPointerLock il volo non aspetta il clic (conClic)', !!m && /puntatoreBloccabile\(\)/.test(m[1]), m ? 'conClic non guarda puntatoreBloccabile()' : 'conClic non trovato');
  const { puntatoreBloccabile, clocheDaPosizione } = await import(path.join(PAC, 'src/comandi.js'));
  ok('puntatoreBloccabile: no senza Element, no senza requestPointerLock, sì con', !puntatoreBloccabile(undefined) && !puntatoreBloccabile({ prototype: {} }) && puntatoreBloccabile({ prototype: { requestPointerLock() {} } }));
  const c0 = clocheDaPosizione(720, 450, 1440, 900), cN = clocheDaPosizione(1440, 0, 1440, 900), cM = clocheDaPosizione(900, 450, 1440, 900);
  ok('puntatore libero: cursore al centro = cloche ferma, agli angoli = cloche piena, a metà strada = a metà', c0.x === 0 && c0.y === 0 && cN.x === 1 && cN.y === -1 && cM.x > 0.3 && cM.x < 0.9, JSON.stringify([c0, cN, cM]));
  // il clic senza risposta: main.js lo conta (SILENZIO_BLOCCO) e passa al puntatore libero; e il puntatore libero è davvero letto da leggi()
  ok('clic senza risposta del browser: dopo SILENZIO_BLOCCO si vola a puntatore libero', /const SILENZIO_BLOCCO = [\d.]+/.test(main) && /tempo - chiestoAl > SILENZIO_BLOCCO\) senzaBloccoPuntatore\(\)/.test(main) && /chiestoAl = tempo/.test(main));
  const com = leggi('src/comandi.js');
  ok('comandi.js legge il cursore quando senzaBlocco (clocheDaPosizione dentro leggi)', /stato\.senzaBlocco && stato\.mouse\.mosso && !document\.pointerLockElement/.test(com) && /clocheDaPosizione\(stato\.mouse\.x/.test(com));
  ok('il cursore si vede a croce a puntatore libero (stile.css .senza-blocco)', /body\.in-volo\.senza-blocco:not\(\.attesa\)[^{]*\{cursor:crosshair\}/.test(leggi('src/stile.css')));
} catch (e) { ok('blocco 19: CLICK TO FLY senza blocco del puntatore' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 20. HUD IN PIEDI SU iPHONE (18/12, collaudo: «troppo stipato»): i tre quadranti stanno in fila a sinistra di BOOST (3 × 2 × QV + margini ≤ 190 px, BOOST comincia
//     a ~200 px), la minimappa sale sopra di loro (e la chat con lei), l'avviso «ruota il telefono» è in alto e non sopra gli strumenti. Prova nel browser: prova-dispositivi.
try {
  const hud = leggi('src/hud.js'), css = leggi('src/stile.css');
  const q = /const QV = (\d+)/.exec(hud);
  ok('telefono in piedi: tre quadranti in fila a sinistra di BOOST (3 × 2 × QV + margini ≤ 190 px)', !!q && 14 + 6 * +q[1] + 2 * 4 <= 190, q ? `QV ${q[1]}` : 'QV non trovato');
  ok('telefono in piedi: i quadranti non stanno più al centro sotto la minimappa', /if \(verticale\(w, h\)\) \{[^}]*velocita\(x0, by, QV/.test(hud));
} catch (e) { ok('blocco 20: HUD in piedi' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }
// 21. SCUOLA DI LATO SU iPHONE (18/12): targhetta piccola in alto e frecce 3D più piccole nei punti liberi; il controllo vero è in prova-scuola-browser (844x390).
try {
  const css = leggi('src/stile.css'), sg = leggi('src/scuola-segni.js');
  ok('scuola di lato: cartello piccolo in alto al centro', /max-height:500px\)\{\s*#scuola-segno\{top:calc\([^}]*\+ 4px\);width:min\(44vw,360px\)/.test(css));
  // (18/12 sera) le frecce stanno nella scena, davanti al muso (scuola-segni.js): alte un sesto dello schermo, attorno al mirino e mai sotto il
  // cartello del titolo né fuori schermo; le misure su tutti gli schermi sono in controlla-segni-scuola.mjs (nella build)
  ok('scuola di lato: frecce 3D più piccole e nei punti liberi', /const s = Math\.min\(0\.17 \* h, 0\.3 \* w, 210\)/.test(sg) && /alto \+ 0\.65 \* s/.test(sg) && /sottoCartello\(tempo\)/.test(sg));
} catch (e) { ok('blocco 21: scuola di lato' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 10. EFFETTI A STRATI (17/12, Davide: «effetti slopy, voglio Call of Duty»: esplosioni, colpi e spruzzi erano «cubetti di un solo colore»):
//    scoppio con vampate a strati e raggiera di strisce incandescenti; colpo su aereo/nave con lampo + strisce + schegge + fumo chiaro;
//    flak con cuore di fuoco, strisce e bave; acqua alzata a nastro (getti, cortina di schiuma) in un insieme di nastri a parte;
//    tracciante con testa bianca e alone gaussiano; lampi di bocca lunghi con soffio di fumo. Niente condensa nuova (regola dura:
//    le scie bianche larghe solo con manovre forti, mai per ogni aereo o per i gregari).
try {
  const ef = leggi('src/grafica/effetti.js'), na = leggi('src/grafica/nastri.js'), tr = leggi('src/grafica/traccianti.js'), sc = leggi('src/scena.js');
  // il corpo di una funzione di effetti.js: dalla sua riga fino alla successiva «  function » o «  // (»
  const corpo = nome => { const i = ef.indexOf(`  function ${nome}(`); if (i < 0) return ''; const r = ef.slice(i + 10).search(/\n  (function |\/\/ \()/); return ef.slice(i, r < 0 ? undefined : i + 10 + r); };
  const esp = corpo('esplodi'), col = corpo('colpo'), fla = corpo('flak'), tuf = corpo('tuffo'), colo = corpo('colonna'), sci = corpo('scia');
  ok('effetti: lo scoppio ha le vampate a strati (fuoco più volte) e la raggiera di strisce', (esp.match(/TIPI\.fuoco/g) || []).length >= 2 && /striscie\(x, y, z/.test(esp), `fuoco ${(esp.match(/TIPI\.fuoco/g) || []).length}`);
  ok('effetti: lo scoppio a terra ha l\'anello di polvere (onda d\'urto)', /suolo && g >= 1\.25 && d < 2500/.test(esp) && /COL\.terra/.test(esp));
  ok('effetti: il colpo su aereo o nave ha lampo, strisce, fumo chiaro e schegge', /striscie\(x, y, z/.test(col) && /lampo\(/.test(col) && /COL\.fumoChiaro/.test(col) && /schegge\(/.test(col));
  ok('effetti: il colpo in mare è un getto a nastro (filoAcqua), grosso da lontano', /filoAcqua\(/.test(col) && /d \/ 170/.test(col));
  ok('effetti: la contraerea ha cuore di fuoco, strisce e bave a nastro', /COL\.rosso/.test(fla) && /striscie\(x, y, z/.test(fla) && /sfilacci\.push/.test(fla));
  ok('effetti: tuffo e colonna in mare sono getti a nastro con la cortina di schiuma', /filoAcqua\(/.test(tuf) && /cortina\(/.test(tuf) && /filoAcqua\(/.test(colo) && /cortina\(/.test(colo));
  ok('effetti: i getti d\'acqua stanno in un insieme di nastri a parte, aggiornato, svuotato e a posti sufficienti sul telefono',
    /const nastriAcqua = creaNastri\(scena, \{ quanti: Math\.round\(72 \* tantiAcqua\), punti: 26/.test(ef) && /nastriAcqua\.aggiorna\(dt/.test(ef) && /nastriAcqua\.svuota\(\)/.test(ef) && /tantiAcqua = Math\.max\(tanti, 0\.75\)/.test(ef));
  ok('effetti: aereo abbattuto = fiamma corta e scia nera a nastro (caduta)', /vita: caso\(0\.1, 0\.28\)/.test(sci) && /STILI\.caduta/.test(sci) && /caduta: \{ r0: 1\.8, r1: 12/.test(ef));
  ok('nastri: il velo d\'acqua (bordo sfrangiato) e il posto tolto solo a scie piatte più lontane', /step\(1\.5, vDati\.w\)/.test(na) && /st\.velo \? 2 : 0/.test(na) && /function nuovo\(chi, stile, x, y, z\)/.test(na));
  ok('traccianti: testa bianca e alone gaussiano (64×256), larghezza ×1,6', /cv\.width = 64; cv\.height = 256/.test(tr) && /Math\.exp\(-x \* x/.test(tr) && /perPixel \* pixel\) \* 1\.6/.test(tr));
  ok('bocca: lampo di 70 ms, più grande, e soffio di fumo chiaro alla canna', /lampoFino = ultimoTempo \+ 0\.07/.test(sc) && /lampoFisso/.test(sc) && /effetti\.fumo\.lancia\(M\.x, M\.y, M\.z[^\n]*effetti\.COL\.fumoChiaro/.test(sc));
  // regola dura: nessuna condensa nuova. Le chiamate a condensa() sono quelle del 16/12 (ali dei nemici in virata forte, ali del giocatore)
  // e nessuno stile bianco e largo che non sia steso sull'acqua
  const chiamate = [];
  const cerca = d => { for (const f of fs.readdirSync(path.join(PAC, d), { withFileTypes: true })) { const q = path.join(d, f.name); if (f.isDirectory()) cerca(q); else if (/\.js$/.test(f.name)) chiamate.push([q, (leggi(q).match(/\b(?:eff|effetti)\.condensa\(/g) || []).length]); } };
  cerca('src');
  const tot = chiamate.reduce((a, [, n]) => a + n, 0);
  ok('scie bianche: nessuna chiamata a condensa() in più (3: due ali dei nemici, una del giocatore)', tot <= 3, chiamate.filter(([, n]) => n).map(([f, n]) => `${f} ${n}`).join(', '));
  const larghi = [...ef.matchAll(/^\s+(\w+): \{ r0: [\d.]+, r1: ([\d.]+),[^\n]*da: COL\.condensa[^\n]*$/gm)].filter(m => !/piatto: true/.test(m[0]) && +m[2] > 3).map(m => m[1]);
  ok('scie bianche: nessuno stile bianco largo (> 3 m) che non sia steso sull\'acqua', larghi.length === 0, larghi.join(', '));
} catch (e) { ok('blocco 10b: effetti a strati' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 22. CAMERA DOPO UN SALTO (18/12, collaudo di Guardia, Survival: «dopo la rinascita la camera attraversa il mare e per qualche fotogramma
//     l'aereo non si vede»): quando il punto voluto della camera da dietro salta di più di 60 m (rinascita, cambio di visuale) il codice azzera
//     `cam.prec` ma NON la posizione `cam.pos`: la molla di `insegui` la porta al nuovo punto in una ventina di fotogrammi, sopra il mare, con
//     l'aereo fuori quadro o enorme. Il commento sopra dice «si riparte da fermi»: qui il controllo che anche `cam.pos` (o `cam.pronta = false`)
//     venga rimessa nel ramo del salto. Visto nelle foto del collaudo (rinascita in Survival, 16 fotogrammi); controllo sul codice.
//     CORRETTO (18/12, Atlante): il ramo del salto rimette `cam.pos` e `cam.su` dove starebbero in volo dritto; visto nel browser con un salto
//     di 3,9 km: camera a 15 m dall'aereo già al 1° fotogramma (prima 311 m). Il controllo è ora attivo (non è più in attesa).
try {
  const sc = leggi('src/scena.js');
  const m = sc.match(/if \(cam\.fot !== fotogramma - 1 \|\| cam\.prec\.distanceToSquared\(voluta\) > 3600\) \{([^}]*)\}/);
  ok('camera dietro: dopo un salto > 60 m anche la posizione della camera salta (non attraversa il mare)', !!m && /cam\.pos\.copy\(|cam\.pronta = false/.test(m[1]), m ? m[1].trim() : 'riga del salto non trovata');
} catch (e) { ok('blocco 22: camera dopo un salto' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 20. MODELLI DI DAVIDE SPARITI ONLINE (18/12: «vedo i modelli a blocchi tuoi e non più quelli di prima», nel menu e in volo): il service worker
//     del 16/12 sera teneva in memoria modelli compressi con meshopt SOTTO LO STESSO NOME dei modelli di oggi; dopo il ritorno alla versione
//     di prima il browser li serviva alla pagina, che non sa leggerli, e ogni modello ripiegava su quello fatto in codice. Rimedio: public/sw.js
//     «spegnitore», pulizia della memoria vecchia nella pagina (grafica/cache-vecchia.js) PRIMA di ogni caricamento di modelli, e in build
//     `controlla-glb-dist.mjs` (nome uguale = contenuto uguale, niente decoder mancanti, niente service worker che tiene file).
try {
  const sw = leggi('public/sw.js'), cv = leggi('src/grafica/cache-vecchia.js'), pj = fs.readFileSync(path.join(PAC, '../../../package.json'), 'utf8');
  ok('modelli vecchi in memoria: public/sw.js è lo «spegnitore» (svuota la memoria, si cancella, non intercetta richieste)', /caches\.delete/.test(sw) && /unregister\(\)/.test(sw) && !/addEventListener\(\s*['"]fetch['"]/.test(sw));
  ok('modelli vecchi in memoria: la pagina cancella service worker e memoria `pacifico-assets` all\'avvio', /export const cachePulita = pulisciCacheVecchia\(\)/.test(cv) && /caches\.delete\(MEMORIA_VECCHIA\)/.test(cv) && /pacifico-assets/.test(cv) && /unregister\(\)/.test(cv));
  // ogni file che scarica un modello .glb (GLTFLoader) aspetta la pulizia: altrimenti la richiesta passa dal vecchio service worker
  const senza = [];
  const cerca = d => { for (const e of fs.readdirSync(path.join(PAC, d), { withFileTypes: true })) { const q = path.join(d, e.name); if (e.isDirectory()) { if (e.name !== 'vendor') cerca(q); } else if (/\.js$/.test(e.name) && q !== 'src/grafica/cache-vecchia.js') { const t = leggi(q); if (/new GLTFLoader\(\)/.test(t) && !/cachePulita/.test(t)) senza.push(q); } } };
  cerca('src');
  ok('modelli vecchi in memoria: ogni file che carica modelli .glb aspetta la pulizia della memoria vecchia', senza.length === 0, senza.join(', '));
  ok('modelli vecchi in memoria: la flotta pulisce di nuovo se un modello non si legge perché è compresso', /MODELLO_DI_UN_ALTRA_VERSIONE\.test\(/.test(leggi('src/grafica/flotta.js')) && /await cachePulita/.test(leggi('src/grafica/flotta.js')));
  ok('modelli vecchi in memoria: `npm run build` esegue controlla-glb-dist.mjs dopo vite build', /vite build[^&]*&& node [^&]*controlla-glb-dist\.mjs/.test(pj));
  ok('modelli di Meshy: `npm run build` esegue controlla-origine-modelli.mjs (un modello a codice al posto di uno di Meshy ferma la build)', /controlla-origine-modelli\.mjs/.test(pj) && fs.existsSync(path.join(PAC, 'strumenti/origine-modelli.json')));
} catch (e) { ok('blocco 20: modelli vecchi in memoria del browser' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 23. CONSIGLI DEL PRIMO VOLO (rientrati il 18/12, consigli.js): chi non ha mai volato non sa che il pollice guida da qualunque punto
//     dello schermo. Regole di progetto da non perdere: i consigli sono solo interfaccia (non toccano la simulazione né il registro dei comandi,
//     quindi non cambiano `VERSIONE_REGOLE`), non bloccano i tocchi, in verticale stanno in alto (in basso coprirebbero i pulsanti), e nel volo
//     vero spariscono quando sullo schermo c'è altro (kill cam, epilogo, attesa del clic, replay).
try {
  const cs = leggi('src/consigli.js'), mj = leggi('src/main.js'), css = leggi('src/stile.css'), ht = leggi('index.html');
  ok('consigli: solo interfaccia (nessun import del registro né della simulazione di scrittura)', !/from '\.\/registro\.js'/.test(cs) && !/\bannota\(/.test(cs));
  ok('consigli: nessun cartello #consiglio nella pagina né nello stile (18/12: li dice la radio, vedi blocco 44)', !/id="consiglio"/.test(ht) && !/#consiglio\b/.test(css));
  ok('consigli: nel volo vero spariscono con kill cam, epilogo, attesa, replay, montaggio e cinegiornale', /if \(modo === 'volo'\) consigli\.aggiorna\(partita, ultimoComando, dt, !rivedendo && !epilogo && !attesa && !montaggio && !killcam\.attiva\(\) && !cg\.attivo\(\)( && !seggio)?\)/.test(mj) && /else consigli\.nascondi\(\)/.test(mj));   // (126) e da seduti a un posto di mitragliere
  ok('consigli: li dice la radio di Midway (main.js li passa a radio.istruzione), non toccano più la pagina', /creaConsigli\(\{ di: frase => radio\.istruzione\(frase, tempo\)/.test(mj) && !/\b(document|textContent|innerHTML|classList|getElementById)\b/.test(cs.replace(/\/\/[^\n]*/g, '')));
} catch (e) { ok('blocco 23: consigli del primo volo' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 24. FINE MISSIONE (rientrata il 18/12): stelle una a una, numeri che salgono, medaglie, pulsanti sempre in vista. Il debriefing è lungo, su
//     telefono i pulsanti RETRY / NEXT MISSION stavano in fondo, fuori vista: restano attaccati al bordo basso. Chi ha il movimento ridotto non vede
//     animazioni, e chi salta la sequenza («subito») ha subito i numeri veri e non quelli a metà del conteggio.
try {
  const st = leggi('src/stile-40.css'), mn = leggi('src/menu.js');
  ok('fine missione: RETRY / NEXT MISSION restano in vista in fondo al debriefing (sticky)', /\.foglio\[data-pagina=debriefing\] \.scelte\.tre\{position:sticky;bottom:/.test(st));
  ok('fine missione: con il movimento ridotto niente animazioni di stelle, medaglie e pagine', /@media \(prefers-reduced-motion:reduce\)\{\.cambia,\.d-stelle \.stelle \.piena svg,\.medaglie li\.d-entra,\.scelte\.tre \.m-btn\.vola\{animation:none!important\}\}/.test(st) && /\.subito \.stelle \.piena svg,\.subito \.scelte\.tre \.m-btn\.vola\{animation:none\}/.test(st));
  const cn = /function contaNumero\(dd, ritardo, sez\) \{([\s\S]*?)\n  \}\n/.exec(mn);
  ok('fine missione: i numeri salgono da 0 ma finiscono sul valore vero, subito se si salta o se la scheda è sparita', !!cn && /classList\.contains\('subito'\)\) \{ dd\.textContent = fin \+ suf; return; \}/.test(cn[1]) && /isConnected\) return/.test(cn[1]) && /Math\.round\(fin \* \(1 - \(1 - k\) \*\* 3\)\) \+ suf/.test(cn[1]));
} catch (e) { ok('blocco 24: fine missione' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 25. GANCIO D'ARRESTO STACCATO DALLA CODA (18/12, collaudo di Guardia con prova-gancio-browser: TBF a 0,93 m e SBD a 0,82 m dal modello): `creaGancio`
//     metteva il perno al fondo della scatola dell'aereo (b.min.y + 0,35), ma sui velivoli con la coda alta (TBF, SBD) il fondo della scatola è la pancia
//     sotto l'ala, a un metro dalla coda: il gancio pendeva nel vuoto. Ora il perno è un vertice vero del modello (puntoAttaccoGancio: il punto più basso
//     della mezzeria a un gancio di distanza dalla coda). Qui la funzione pura su una fusoliera sintetica a coda alta e il controllo che creaGancio la usi.
//     Sul modello vero: prova-gancio-browser.mjs (a mano, un caricamento per aereo).
try {
  const { puntoAttaccoGancio } = await import(path.join(PAC, 'src/grafica/carrello.js'));
  // fusoliera a coda alta: la mezzeria sale di 0,1 m ogni metro verso la coda (z da 0 a 6, y da -0,5 a +0,1), e sotto l'ala (z = 1) una pancia molto più bassa (y = -1,2)
  const vert = [];
  for (let z = 0; z <= 6.0001; z += 0.25) vert.push([0, -0.5 + 0.1 * z, z], [0.3, -0.35 + 0.1 * z, z], [-0.3, -0.35 + 0.1 * z, z]);
  vert.push([0, -1.2, 1], [1.5, -1.2, 1], [-1.5, -1.2, 1], [0, -1.2, 1.5]);
  const visita = fn => vert.forEach(v => fn(...v));
  const p = puntoAttaccoGancio(visita, 6, 1.1);
  const minY = Math.min(...vert.map(v => v[1]));
  const vicino = p ? Math.min(...vert.map(v => Math.hypot(v[0] - p[0], v[1] - p[1], v[2] - p[2]))) : Infinity;
  ok('gancio: il perno cade sulla pancia sotto la coda, non sul fondo della scatola dell\'aereo (coda alta)', !!p && p[1] > minY + 0.5 && Math.abs(p[2] - 4.9) <= 0.35, p ? JSON.stringify(p) : 'nessun punto');
  ok('gancio: il perno è un vertice vero del modello (attaccato per costruzione)', vicino < 1e-9, `distanza ${vicino}`);
  // fusoliera larga senza vertici in mezzeria stretta: allarga la striscia invece di restare senza perno
  const largo = fn => { for (let z = 3; z <= 6; z += 0.5) fn(0.4, -0.2, z); };
  const pl = puntoAttaccoGancio(largo, 6, 1.1);
  ok('gancio: senza vertici in mezzeria stretta si allarga la striscia (non resta senza perno)', !!pl && pl[0] === 0.4, pl ? JSON.stringify(pl) : 'null');
  ok('gancio: modello senza vertici vicino alla coda = nessun perno (si usa il ripiego)', puntoAttaccoGancio(fn => fn(0, 0, 0), 6, 1.1) === null);
  const car = leggi('src/grafica/carrello.js');
  const cg = /function creaGancio\(clone, gambe\) \{([\s\S]*?)\n\}\n/.exec(car);
  ok('creaGancio prende il perno da puntoAttaccoGancio (vertici del modello), non dal fondo della scatola', !!cg && /puntoAttaccoGancio\(/.test(cg[1]) && /if \(perno\) g\.position\.set\(perno\[0\], perno\[1\], perno\[2\]\)/.test(cg[1]) && !/^\s*g\.position\.set\(0, b\.min\.y/m.test(cg[1]), cg ? '' : 'creaGancio non trovata');
} catch (e) { ok('blocco 25: gancio d\'arresto attaccato alla coda' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }
// 26. FOGLI SURVIVAL / EARN YOUR WINGS SU IPHONE DI LATO (18/12, collaudo: «il foglio SURVIVAL è tagliato e START finisce sotto il bordo»):
//     i pulsanti del foglio restano in vista in fondo alla piastra (position:sticky) e il testo si stringe sotto i 500 px di altezza.
//     Prova nel browser: strumenti/prova-fogli-schermo-browser.mjs (iPhone, iPad, PC; START visibile senza scorrere).
try {
  const css = leggi('src/stile.css');
  ok('fogli SURVIVAL/scuola: i pulsanti (.scelte) sono sticky in fondo alla piastra', /\.scuola \.scelte\{[^}]*position:sticky;[^}]*bottom:/.test(css));
  ok('fogli SURVIVAL/scuola: di lato il testo e i numeri si stringono (max-height:500px)', /@media \(orientation:landscape\) and \(max-height:500px\)\{\s*\.scuola-testo\{[^}]*font-size:12px/.test(css));
  ok('prova-fogli-schermo-browser: esiste e controlla START senza scorrere', /senza scorrere/.test(leggi('strumenti/prova-fogli-schermo-browser.mjs')) && /#surv-via/.test(leggi('strumenti/prova-fogli-schermo-browser.mjs')));
} catch (e) { ok('blocco 26: fogli su iPhone di lato' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 26. SOGLIA DEI PASSI/S NEL CI (18/12: il run 4f0ae4e è fallito per «2,4 passi/s» sul Mac, poi verde al secondo tentativo): il ritmo dipende dalla macchina.
//     La prova-dispositivi misura UNA volta di più se è sotto soglia e vale la migliore; la soglia resta (un gioco fermo fa 0 in entrambe) e il passo resta bloccante.
try {
  const pd = leggi('strumenti/prova-dispositivi-browser.mjs');
  ok('soglia passi/s: sotto soglia si misura un\'altra volta (una sola) e vale la migliore', /ritmo <= PRODOTTO[\s\S]{1,400}await misuraRitmo\(\)[\s\S]{1,120}m2\.ritmo > ritmo/.test(pd) && (pd.match(/await misuraRitmo\(\)/g) || []).length === 2);
  ok('soglia passi/s: la soglia non è stata abbassata (resta 3 e il controllo usa ritmo > PRODOTTO)', /: 3;/.test(pd) && /ritmo > PRODOTTO/.test(pd));
} catch (e) { ok('blocco 26: soglia dei passi al secondo (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 27. DALLA PARTE DEL GIAPPONE (rientrata il 18/12, regole 116): chi pilota un aereo giapponese sente la Marina imperiale (non le frasi americane con i nomi
//     cambiati) e legge missioni sue. Difetti trovati al rientro: «Flying Bettyes over the lagoon» (il plurale di Fortress diventava «Bettyes» e nessun
//     dizionario lo traduceva) e SINK THE CARRIER che chiedeva «3 navi» quando l'obiettivo è una portaerei sola. La simulazione resta la stessa dal lato americano.
try {
  globalThis.localStorage ??= { getItem: () => null, setItem() {}, removeItem() {} };
  const url = f => new URL('file://' + path.join(PAC, f)).href;
  const { FRASI_GIAP } = await import(url('src/radio-giap.js'));
  const { MISSIONI, CAPITOLI, testoObiettivo } = await import(url('src/sim/missioni.js'));
  const { applicaLato } = await import(url('src/missioni-lato.js'));
  const rad = leggi('src/radio.js');
  const chiaviRadio = new Set([...rad.matchAll(/^ {2}(\w+): \[/gm)].map(m => m[1]));
  const orfane = Object.keys(FRASI_GIAP).filter(k => !chiaviRadio.has(k));
  ok('lato giapponese: ogni frase della radio imperiale ha la sua chiave nella radio (nessuna frase morta)', orfane.length === 0, orfane.join(' '));
  const parole = Object.values(FRASI_GIAP).flat().filter(([chi, cosa]) => /Bettyes|Fortress|\bZeros?\b|Midway|\bRed (Two|Three|Leader|flight)\b|Lady Lex|\bLSO\b/i.test(chi + ' ' + cosa)).map(l => l[1]);
  ok('lato giapponese: la radio imperiale non dice Fortress, Zero, Midway, Red Two né «Bettyes»', parole.length === 0, parole.slice(0, 2).join(' | '));
  const prima = JSON.stringify([MISSIONI, CAPITOLI]);
  applicaLato(true);
  const brutti = MISSIONI.filter(m => !m.nome || !m.testo || /undefined|NaN|\[object/.test(m.nome + m.testo + m.zona.luogo));
  ok('lato giapponese: nome, testo e luogo di tutte le 100 missioni sono scritti (niente undefined)', MISSIONI.length === 100 && brutti.length === 0, brutti.map(m => m.id).join(' '));
  const portaerei = MISSIONI.filter(m => m.obiettivi.some(o => o.tipo === 'portaerei'));
  ok('lato giapponese: dove l\'obiettivo è una portaerei il testo parla di una portaerei, non di «3 navi»', portaerei.length > 0 && portaerei.every(m => /carrier/i.test(m.testo) && !/sink \d+ ships/i.test(m.testo)), portaerei.map(m => m.id).join(' '));
  const aerei = MISSIONI.find(m => m.id === 'op6m2'), scorta = MISSIONI.find(m => m.id === 'op5m5');
  ok('lato giapponese: obiettivi propri (Henderson: 4 aerei a terra + 4 cannoni; scorta ai Betty: 6 aerei, ne bastano 4)', !!aerei && !!scorta && aerei.obiettivi.map(o => o.tipo).join() === 'aerei,cannoni' && testoObiettivo(aerei.obiettivi[0], aerei) === 'Destroy 4 parked aircraft' && scorta.obiettivi[0].vivi === 4 && scorta.eventi.find(e => e.tipo === 'scorta').n === 6);
  applicaLato(false);
  ok('lato americano: dopo applicaLato(false) missioni e capitoli sono identici agli originali (stessi numeri, stessi obiettivi)', JSON.stringify([MISSIONI, CAPITOLI]) === prima);
  const sm = leggi('src/sim/missioni.js');
  // dal lato giapponese ogni frase vista (missioni, obiettivi, stelle, radio imperiale) ha la sua traduzione in tutte le lingue; «All three Bettys survive» vuole la sua riga
  // esatta: senza, il modello «{} Bettys survive» la traduceva a pezzi («Sobreviven All three Betty»)
  const { execFileSync } = await import('node:child_process');
  const mancanti = {};
  for (const l of ['it', 'es', 'fr', 'de', 'ja', 'pt']) { const r = JSON.parse(execFileSync(process.execPath, [path.join(PAC, 'strumenti/lingua-lato-misura.mjs'), l], { encoding: 'utf8' })); if (r.length) mancanti[l] = r.slice(0, 2); }
  ok('lato giapponese: missioni, obiettivi, stelle e radio imperiale sono tradotti in it, es, fr, de, ja, pt', Object.keys(mancanti).length === 0, JSON.stringify(mancanti).slice(0, 200));
  const senzaRiga = ['it', 'es', 'fr', 'de', 'ja', 'pt'].filter(l => !leggi(`src/lingua/${l}-lato.js`).includes('"All three Bettys survive"'));
  ok('lato giapponese: «All three Bettys survive» ha la riga esatta in ogni lingua', senzaRiga.length === 0, senzaRiga.join(' '));
  const { veste } = await import(url('src/lato.js'));
  ok('lato giapponese: i B-17 da scortare si chiamano Betty (briefing, stelle, indicatore sullo schermo)', veste('Keep 4 B-17s alive') === 'Keep 4 Bettys alive' && veste('B-17 5.1 KM') === 'Betty 5.1 KM');
  ok('regole 116: l\'obiettivo «aerei» è deciso, scritto e mostrato (decidi, testoObiettivo, righeMissione)', /o\.tipo === 'aerei'\) return \(s\.distruttiAerei \| 0\) >= o\.n/.test(sm) && /o\.tipo === 'aerei'\) return `Destroy/.test(sm) && /o\.tipo === 'aerei'\) r\.push\(\['AIRCRAFT'/.test(sm));
  ok('regole 116: la radio e i menu rivestono la missione ad ogni volo e ad ogni pagina (main.js, menu.js)', /applicaLato\(giapponese\(partita\.aereo\)\)/.test(leggi('src/main.js')) && /applicaLato\(giapponese\(aereoScelto\(leggi\(\)\)\)\)/.test(leggi('src/menu.js')));
} catch (e) { ok('blocco 27: lato giapponese' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 19. SCIE DEI RAZZI (18/12, collaudo: «scie bianche dei razzi troppo vistose»): era un nastro bianco di condensa, largo fino a 4,8 m, opaco 0,8 e
//     lungo 2,6 s. Ora un filo di fumo grigio-chiaro, stretto, breve e meno opaco (STILI.razzo in grafica/effetti.js).
try {
  const ef = leggi('src/grafica/effetti.js');
  const m = ef.match(/^\s+razzo: \{ r0: ([\d.]+), r1: ([\d.]+), vita: ([\d.]+), op: ([\d.]+), da: COL\.(\w+),/m);
  ok('razzi: scia stretta (raggio finale ≤ 1,6 m, un nastro di 3,2 m al massimo)', !!m && +m[2] <= 1.6, m ? `r1 ${m[2]}` : 'stile non trovato');
  ok('razzi: scia breve (≤ 2 s) e non opaca (≤ 0,7)', !!m && +m[3] <= 2 && +m[4] <= 0.7, m ? `vita ${m[3]}, op ${m[4]}` : '');
  ok('razzi: scia di fumo grigio-chiaro, non il bianco della condensa', !!m && m[5] !== 'condensa', m ? m[5] : '');
} catch (e) { ok('blocco 19: scie dei razzi' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 28. GRADI, LIVREE, MEDAGLIE E COMPAGNI DELLA MARINA IMPERIALE (rientrati il 18/12, regole 116): dalla parte del Giappone il libretto ha i suoi sei gradi, le sue
//     quattro livree, le sue medaglie e i compagni di squadriglia con nome e grado giapponesi; la carriera salva sempre il nome americano e dal lato americano tutto
//     torna com'era. Un'insegna di grado che manca nelle forme SVG si disegnava vuota.
try {
  const url = f => new URL('file://' + path.join(PAC, f)).href;
  const { GRADI, LIVREE, MEDAGLIE, SBLOCCHI } = await import(url('src/onori.js'));
  const { FORME_INSEGNA } = await import(url('src/medaglie-svg.js'));
  const sq = await import(url('src/squadriglia.js'));
  const { applicaLato } = await import(url('src/missioni-lato.js'));
  const foto = () => JSON.stringify([GRADI.map(g => [g.nome, g.colore, g.insegna]), LIVREE.map(l => [l.nome, l.testo, l.tinta]), MEDAGLIE.map(m => [m.nome, m.metallo, m.stella, m.croce, m.cuore, m.piccola]), SBLOCCHI]);
  const p = { id: 3, a: 4, n: 'J. DUNN' }, prima = foto(), nomeUsa = sq.nomeCompleto(p);
  applicaLato(true);
  const giap = foto(), nomeGiap = sq.nomeCompleto(p);
  ok('lato giapponese: sei gradi imperiali (da Petty Officer a Lieutenant Commander), quattro livree, medaglie con nomi propri', GRADI.slice(0, 6).map(g => g.nome).join() === 'PETTY OFFICER 1ST CLASS,WARRANT OFFICER,ENSIGN,LIEUTENANT (J.G.),LIEUTENANT,LIEUTENANT COMMANDER' && LIVREE.map(l => l.nome).join() === 'STANDARD,DEEP GREEN,NIGHT RAIDER,AKAGI RED' && MEDAGLIE.some(m => m.nome === 'ORDER OF THE RISING SUN') && giap !== prima);
  const testiSblocchi = Object.values(SBLOCCHI).flatMap(g => Object.values(g).map(v => v.testo)).join(' | ');
  ok('lato giapponese: gli sblocchi dell\'hangar nominano i gradi e le medaglie imperiali, non quelli americani (Lieutenant (j.g.), Air Medal, Purple Heart, Navy Cross...)', /Reach the rank of WARRANT OFFICER/.test(testiSblocchi) && /Earn the medal: ORDER OF THE RISING SUN/.test(testiSblocchi) && !/Air Medal|Bronze Star|Purple Heart|Navy Cross|Distinguished Flying Cross|Reach Lieutenant/.test(testiSblocchi), testiSblocchi.slice(0, 160));
  const mn0 = leggi('src/menu.js');
  ok('lato giapponese: il libretto scrive «Imperial Navy» e non «US Navy» sopra i gradi (menu.js)', /giapponese\(aereoScelto\(c\)\) \? 'Imperial Navy' : 'US Navy'/.test(mn0));
  ok('lato giapponese: ogni insegna di grado ha la sua forma disegnata', GRADI.every(g => !!FORME_INSEGNA[g.insegna]), GRADI.filter(g => !FORME_INSEGNA[g.insegna]).map(g => g.insegna).join(' '));
  ok('lato giapponese: i compagni di squadriglia hanno nome e grado giapponesi (stesso id, stessa carriera), non quello americano', nomeGiap !== nomeUsa && /^(PO|CPO|ENS|LTJG|LT) [A-Z]\. [A-Z]+$/.test(nomeGiap) && !nomeGiap.includes('DUNN'), nomeGiap);
  applicaLato(false);
  ok('lato americano: gradi, livree, medaglie e compagni tornano com\'erano dopo il lato giapponese', foto() === prima && sq.nomeCompleto(p) === nomeUsa);
  const mn = leggi('src/main.js'), iV = mn.indexOf('applicaLato(giapponese(partita.aereo))'), iR = mn.indexOf('radio.nomi(partita.squadra');
  ok('lato giapponese: la veste è messa prima che la radio chiami i compagni per nome (main.js)', iV > 0 && iR > iV);
} catch (e) { ok('blocco 28: gradi e compagni imperiali' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 29. ASSI DI METÀ CAMPAGNA (rientrati il 18/12, regole 117): le missioni op4m7, op5m9, op6m7 e op7m8 hanno il loro asso (tinta, frasi, colore nel briefing); dal lato
//     giapponese sono assi americani con altro nome e altre frasi, e il lato americano torna com'era.
try {
  const url = f => new URL('file://' + path.join(PAC, f)).href;
  const { MISSIONI } = await import(url('src/sim/missioni.js'));
  const { applicaLato } = await import(url('src/missioni-lato.js'));
  const DOVE = { op4m7: ['ACE TAKEDA', 'jade', 'ACE HARLAN'], op5m9: ['ACE SORA', 'silver', 'ACE QUINN'], op6m7: ['ACE MORI', 'bronze', 'ACE BRAXTON'], op7m8: ['ACE HAYATE', 'teal', 'ACE GALE'] };
  const m = id => MISSIONI.find(x => x.id === id);
  const completi = Object.entries(DOVE).every(([id, [nome, colore]]) => { const x = m(id); return x && x.asso && x.asso.nome === nome && x.asso.tinta && x.asso.sfida && x.asso.perso && x.asso.frase && x.testo.includes(`${nome} flies with them, ${colore} markings`) && x.ondate && x.ondate.length; });
  ok('regole 117: i quattro assi di metà campagna esistono (nome, tinta, frasi, colore nel briefing, ondate)', !!completi);
  const conAsso = MISSIONI.filter(x => x.asso).map(x => x.id);
  ok('regole 117: gli assi sono i sei finali più i quattro di metà campagna, nient\'altro', conAsso.join(' ') === 'op3final op4m7 op5m9 op5final op6m7 op7m8 op7final op8final op9final op10final', conAsso.join(' '));
  const prima = JSON.stringify(Object.keys(DOVE).map(id => [m(id).asso, m(id).testo]));
  applicaLato(true);
  const giap = Object.entries(DOVE).map(([id, [, colore, usa]]) => ({ id, nome: m(id).asso.nome, testo: m(id).testo, colore, usa }));
  ok('lato giapponese: gli assi di metà campagna diventano assi americani (Harlan, Quinn, Braxton, Gale) col colore nel briefing, senza nomi giapponesi', giap.every(g => g.nome === g.usa && g.testo.includes(`${g.usa} flies with them, ${g.colore} markings`) && !/TAKEDA|SORA|MORI|HAYATE/.test(g.testo)), giap.map(g => g.nome).join(' '));
  applicaLato(false);
  ok('lato americano: gli assi di metà campagna tornano com\'erano dopo il lato giapponese', JSON.stringify(Object.keys(DOVE).map(id => [m(id).asso, m(id).testo])) === prima);
  const senza = ['it', 'es', 'fr', 'de', 'ja', 'pt'].filter(l => ['Harlan, jade wing.', 'Quinn falling.', 'Braxton, bronze wing.', 'Gale, the storm wing.'].some(f => !leggi(`src/lingua/${l}-lato.js`).includes(f)));
  ok('regole 117: le frasi degli assi americani di metà campagna sono nei dizionari delle sei lingue', senza.length === 0, senza.join(' '));
} catch (e) { ok('blocco 29: assi di metà campagna' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 27. PROVA-DISPOSITIVI TROPPO LENTA NEL CI (18/12): il trailer intero (fino a 15 min per dispositivo) su 10 combinazioni teneva il passo WebKit oltre 20 minuti,
//     il run sulla cima si bloccava e non andava online niente. Il trailer intero gira solo sul desktop (una volta per motore) e il passo del workflow ha un limite di tempo.
try {
  const pd = leggi('strumenti/prova-dispositivi-browser.mjs'), wf = fs.readFileSync(path.join(PAC, '../../../.github/workflows/pubblica.yml'), 'utf8');
  ok('prova-dispositivi: il trailer intero gira solo sul desktop (non su ogni dispositivo)', /SENZA_TRAILER && \(d\.famiglia === 'desktop'/.test(pd));
  ok('prova-dispositivi: prima del trailer si chiude la pagina del volo e il caricamento ha 120 s (run 112f648: goto 30 s)', /await p\.close\(\)\.catch\(\(\) => \{\}\);\s+const pt = await ctx\.newPage\(\)/.test(pd) && /intro=prova[^`]*`, \{ timeout: 120000 \}/.test(pd));
  ok('workflow: il passo WebKit ha un limite di tempo (timeout-minutes)', /Prova su iPhone, iPad e Mac[^\n]*\n\s+timeout-minutes: \d+/.test(wf));
} catch (e) { ok('blocco 27: prova-dispositivi lenta nel CI (errore nel controllo)', false, String(e.message).split('\n')[0]); }
// 30. TESTI DEGLI AEREI NELLE SEI LINGUE (18/12): la scheda dell'F6F è tornata con il testo dell'hangar solo in inglese; ogni aereo del giocatore
//     deve avere il suo testo (catalogo.testo) tradotto in it, es, fr, de, ja, pt (src/lingua/<lingua>-varie.js e -carriera.js).
try {
  const aerei = fs.readdirSync(path.join(PAC, 'src/aerei')).filter(f => f.endsWith('.js') && f !== 'index.js');
  const testi = aerei.map(f => [f, (leggi('src/aerei/' + f).match(/testo:\s*'((?:[^'\\]|\\.)*)'/) || [])[1]]).filter(([, t]) => t).map(([f, t]) => [f, t.replace(/\\(.)/g, '$1')]);
  const manca = [];
  for (const l of ['it', 'es', 'fr', 'de', 'ja', 'pt']) for (const f of ['varie', 'carriera']) {
    const dizio = leggi(`src/lingua/${l}-${f}.js`).replace(/\\(.)/g, '$1');
    for (const [a, t] of testi) if (!dizio.includes(t)) manca.push(`${l}-${f}/${a}`);
  }
  ok(`aerei: il testo dell'hangar di tutti i ${testi.length} aerei è tradotto nelle sei lingue`, testi.length >= 9 && !manca.length, manca.slice(0, 6).join(' '));
} catch (e) { ok('blocco 30: testi degli aerei nelle sei lingue' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 30. CARRELLI E ATTERRAGGIO (18/12, regole 118; Davide: «quasi tutti i modelli hanno i carrelli fatti male, il carrello posteriore non esisterebbe… di solito sono
//     solo i due carrelli sotto le ali, e in atterraggio va simulato bene»). I tre carrelli dei modelli (due principali sotto le ali, il ruotino sotto il timone, o il
//     muso sul P-38) c'erano già e sono giusti; quello che pareva «un carrello posteriore» era il gancio d'arresto: un'asta nera di un metro che scendeva con OGNI carrello,
//     anche su una pista di terra e sugli aerei dell'Esercito (P-51, P-47, P-38), e da dietro sembrava una gamba lunga sotto la coda. E la simulazione a terra aveva numeri
//     sbagliati (perno del F4U 0,7 m davanti alle ruote, J-Fight senza assetto, ruotino 5-12 cm dentro o 0,5 m sopra la pista). Ora: (a) un solo punto misurato dai .glb
//     (strumenti/carrello-controllo.mjs: numero e posto delle gambe, simmetria, ruotino in coda, assetto a tre punti, ruote e perno di rullaggio = modello), (b) il gancio
//     scende solo per appontare (gancioGiu), (c) rullaggio.js legge il perno da sim/pista.js (RUOTE_GEO) e non da una tabella sua.
try {
  const { controlla } = await import(path.join(PAC, 'strumenti/carrello-controllo.mjs'));
  await controlla(ok);
  const { gancioGiu } = await import(path.join(PAC, 'src/sim/pista.js'));
  const ponte = { ax: 0, az: 0, bx: 0, bz: 200, largo: 30, ponte: true }, terra = { ...ponte, ponte: false };
  const volo = (piste, extra = {}) => ({ carrello: 1, terreno: { piste }, rulla: 0, pistaTerra: -1, cata: 0, bolter: 0, pos: [0, 60, -500], dir: [0, -0.04, 1], ...extra });
  ok('gancio: giù sulla linea d\'avvicinamento di un ponte di portaerei', gancioGiu(volo([ponte])) === true);
  ok('gancio: SU su una pista di terra (era giù con ogni carrello)', gancioGiu(volo([terra])) === false);
  ok('gancio: SU col carrello su, anche davanti al ponte', gancioGiu(volo([ponte], { carrello: 0 })) === false);
  ok('gancio: SU se si vola via dal ponte (verso l\'altro lato)', gancioGiu(volo([ponte], { dir: [0, 0, -1] })) === false);
  ok('gancio: SU lontano dal ponte (oltre l\'avvicinamento) e senza mondo (menu, hangar)', gancioGiu(volo([ponte], { pos: [0, 60, -4000] })) === false && gancioGiu({ carrello: 1 }) === false && gancioGiu(null) === false);
  ok('gancio: giù mentre si rulla sul ponte, su appena parte la catapulta', gancioGiu(volo([ponte], { rulla: 1, pistaTerra: 0 })) === true && gancioGiu(volo([ponte], { rulla: 1, pistaTerra: 0, cata: 1 })) === false);
  ok('gancio: SU mentre si rulla su una pista di terra', gancioGiu(volo([terra], { rulla: 1, pistaTerra: 0 })) === false);
  ok('gancio: SU appena decollato dal ponte in salita, resta giù dopo un mancato aggancio (bolter)', gancioGiu(volo([ponte], { dir: [0, 0.3, 1] })) === false && gancioGiu(volo([ponte], { dir: [0, 0.3, 1], bolter: 1 })) === true);
  const car = leggi('src/grafica/carrello.js'), rul = leggi('src/grafica/rullaggio.js');
  ok('carrello.js: il gancio si vede solo se gancioGiu lo vuole (non più con ogni carrello giù)', /import \{ gancioGiu \} from '\.\.\/sim\/pista\.js'/.test(car) && /gancioGiu\(s\)/.test(car) && !/gancio\.visible\s*=\s*fuori/.test(car));
  ok('rullaggio.js: il perno di rullaggio viene da RUOTE_GEO di sim/pista.js (una tabella sola, misurata dai .glb)', /RUOTE_GEO\[/.test(rul) && /from '\.\.\/sim\/pista\.js'/.test(rul) && !/const GEO\s*=/.test(rul));
} catch (e) { ok('blocco 30: carrelli e atterraggio' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 31. VETRINA PULITA (18/12, Davide: «nel menu gli aerei che scelgo non devono avere le bombe attaccate, senza equipaggiamento aggiuntivo, tutti i modelli»):
//     con OPEN BATTLE la partita ha il carico d'attacco (4 bombe, 2 grappoli, 8 razzi) e la vetrina del menu (hangar, briefing, debriefing, pausa; anche la
//     copia del menu dal vivo, che eredita `ord`) lo disegnava appeso sotto le ali. Ora ordigni.aggiorna(…, pulito) non mostra nessun pezzo appeso quando la
//     vetrina è accesa, per OGNI aereo del giocatore; in volo il carico c'è ancora. Prova vera sul modulo (three senza WebGL), non solo sul testo.
try {
  const THREE = await import('three');
  const url = f => new URL('file://' + path.join(PAC, f)).href;
  const { creaOrdigni } = await import(url('src/grafica/ordigni.js'));
  const { AEREI_GIOCO } = await import(url('src/aerei/index.js'));
  const conta = g => { let n = 0; g.traverse(m => { if (m.userData.carico && m.isInstancedMesh && m.visible && m.count > 0) n += m.count; }); return n; };
  const sbagliati = [], senzaCarico = [], anteprima = [];
  for (const sch of AEREI_GIOCO) {
    const scena = new THREE.Scene(), cam = new THREE.PerspectiveCamera(), g = new THREE.Group(); scena.add(g);
    const o = creaOrdigni(scena, { nastro() {}, esplodi() {}, colpo() {} }, cam, g);
    o.montaCarico(sch.carico);
    const s = { ord: { b: 4, g: 2, r: 8 }, ordigni: [], siluri: [] };
    o.aggiorna(s, 0.016, 0.001, false);
    if (conta(g) !== 14) senzaCarico.push(sch.id);                 // in volo il carico si vede (4+2+8 pezzi)
    o.aggiorna(s, 0.016, 0.001, true);
    if (conta(g) !== 0) sbagliati.push(`${sch.id}:${conta(g)}`);    // nella vetrina mai
    o.aggiorna(s, 0.016, 0.001, false);
    if (conta(g) !== 14) senzaCarico.push(sch.id + '(dopo)');       // e al ritorno in volo ricompare
    // l'hangar delle armi (garage): con l'anteprima si vede appeso il carico scelto, e solo quello; tolta l'anteprima l'aereo è di nuovo pulito
    o.anteprimaCarico({ b: 0, g: 0, r: 16 }); o.aggiorna(s, 0.016, 0.001, true);
    if (conta(g) !== 16) anteprima.push(`${sch.id}:razzi ${conta(g)}`);
    o.anteprimaCarico({ b: 4, g: 2, r: 0 }); o.aggiorna(s, 0.016, 0.001, true);
    if (conta(g) !== 6) anteprima.push(`${sch.id}:bombe ${conta(g)}`);
    o.anteprimaCarico(null); o.aggiorna(s, 0.016, 0.001, true);
    if (conta(g) !== 0) anteprima.push(`${sch.id}:dopo ${conta(g)}`);
  }
  ok('vetrina pulita: con la vetrina accesa nessun aereo del giocatore mostra bombe, grappoli o razzi appesi (anche con carico pieno)', AEREI_GIOCO.length >= 8 && sbagliati.length === 0, sbagliati.join(' '));
  ok('vetrina pulita: in volo il carico appeso c\'è ancora, per ogni aereo (e torna dopo la vetrina)', senzaCarico.length === 0, senzaCarico.join(' '));
  ok('hangar delle armi: scelto il carico (solo razzi, solo bombe, tutte e due) si vede appeso a ogni aereo, e chiuso il foglio l\'aereo torna pulito', anteprima.length === 0, anteprima.join(' '));
  const { CARICHI } = await import(url('src/sim/armi.js'));
  const att = Object.fromEntries(CARICHI.attacco.map(c => [c.id, [c.b, c.g, c.r].join('/')]));
  ok('carichi d\'attacco: solo razzi (0/0/16), solo bombe (4/2/0), tutte e due (4/2/8), pulito (0/0/0); il primo resta STANDARD STRIKE (i voli di prima non cambiano)', att.rockets === '0/0/16' && att.bombs === '4/2/0' && att.std === '4/2/8' && att.guns === '0/0/0' && CARICHI.attacco[0].id === 'std', JSON.stringify(att));
  const mn = leggi('src/menu.js'), mj = leggi('src/main.js');
  ok('hangar delle armi: menu.js appende il carico scelto solo col foglio LOADOUT aperto sulla linguetta delle armi e lo toglie alla chiusura', /function anteprimaArmi\(\)[\s\S]{1,400}foglio\.dataset\.pagina === 'carico'[\s\S]{1,200}carico\(null\)/.test(mn) && /MutationObserver\(anteprimaArmi\)\.observe\(foglio/.test(mn) && /carico: o => \{ scena\?\.vetrinaCarico\(o\); ridisegna = 2; \}/.test(mj));
  const ix = leggi('index.html'), cs = leggi('src/stile.css');
  ok('hangar delle armi: sotto l\'aereo i tasti CLEAN · ROCKETS · BOMBS · BOTH (Dogfight: CLEAN · 4 · 8 razzi), l\'aereo entra pulito e torna pulito all\'uscita', /id="g-carichi"/.test(ix) && /\.g-chip\{/.test(cs)
    && /attacco: \[\['guns', 'CLEAN'\], \['rockets', 'ROCKETS'\], \['bombs', 'BOMBS'\], \['std', 'BOTH'\]\]/.test(mn) && /gAnte = false;   \/\/ si entra con l'aereo pulito/.test(mn) && /gAnte = false; anteprimaArmi\(\);   \/\/ fuori dall'hangar/.test(mn));
  const sc = leggi('src/scena.js');
  ok('vetrina pulita: scena.js passa lo stato della vetrina a ordigni.aggiorna (menu, hangar, briefing, debriefing, pausa)', /ordigni\.aggiorna\(s, dt, vista\.perPixel, vetrinaStato\.attiva\)/.test(sc));
  ok('hangar delle armi: il tasto acceso è quello che l\'aereo mostra (niente «BOTH» acceso con l\'aereo pulito)', /acceso = h\[fam\] === id && \(gAnte \|\| pulitoDiPartenza\)/.test(mn) && /aria-pressed="\$\{acceso\}"/.test(mn));
  // (18/12, Davide: «gli aerei giocano sempre senza equipaggiamento… in battaglia libera l'utente si carica le cose a scelta nell'hangar») il volo libero (OPEN BATTLE)
  // parte PULITO: ha la sua scelta (`libero`, di partenza CLEAN); le missioni d'attacco restano su STANDARD STRIKE; un replay del volo libero pulito scrive carico:'guns'
  const hg = await import(path.join(PAC, 'src/hangar.js'));
  ok('hangar: il volo libero parte pulito (scelta `libero` = CLEAN), le missioni d\'attacco restano su STANDARD STRIKE, il Dogfight senza carico (regole 134)',
    hg.leggiHangar().libero === 'guns' && hg.opzioniHangar(true, true).carico === 'guns' && hg.opzioniHangar(true, false).carico === 'std' && hg.opzioniHangar(false).carico === undefined);
  ok('hangar: il registro di un volo libero pulito scrive carico:guns (la simulazione senza `carico` prende STANDARD STRIKE), uno standard non scrive nulla',
    hg.diverse({ carico: 'guns', nastro: 'std', pilota: 'tu' }, true).carico === 'guns' && hg.diverse({ carico: 'std', nastro: 'std', pilota: 'tu' }, true).carico === undefined);
  ok('hangar: main.js dà al volo libero la scelta `libero`, il menu la mostra come gruppo OPEN BATTLE del foglio LOADOUT (famigliaOra)',
    /opzioniHangar\(attacco, !corrente && !scuolaCorrente && mod === 'esplora'\)/.test(mj) && /modalitaOra === 'esplora' \? 'libero' : null/.test(mn) && /\['libero', 'OPEN BATTLE'\]/.test(mn) && /TASTI_CARICO\.libero = TASTI_CARICO\.attacco/.test(mn));
  const c40 = leggi('src/stile-40.css');
  ok('hangar: il pulsante del via («FLY · OPEN BATTLE» e le traduzioni) va a capo e non esce dal pulsante (era tagliato a «OPEN BATT…» su iPhone)', /\.g-azioni \.m-btn\.vola\{white-space:normal;/.test(c40));
} catch (e) { ok('blocco 31: vetrina pulita' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 30. TRAILER: MANI FERME E SPARI (18/12, Davide: «il video di presentazione deve essere fatto con F4U che spara contro aereo giapponese, il pilota non muove le mani
//     o le dita e soprattutto gli spari devono essere più fighi»): nel trailer nessun pilota muove mani né dita (né gesti, né stick, né manetta, né dita sotto i g: prova
//     vera su creaPilota con uno scheletro finto, controprova senza `fermo`); la regia mira i colpi allo Zero davanti al bersaglio, i colpi a segno hanno il loro
//     effetto sul corpo dello Zero, l'inquadratura «cannoni» sta fuori dalla cabina e lo Zero resta nel quadro su cinque schermi; lampi di bocca, traccianti e bossoli
//     del cinema sono nel disegno (strumenti/prova-inquadrature-trailer.mjs).
try {
  const { controllaMani, controllaSpari } = await import(path.join(PAC, 'strumenti/prova-inquadrature-trailer.mjs'));
  const m = await controllaMani(), sp = await controllaSpari();
  ok('trailer: mani e dita dei piloti ferme (nessun gesto, stick, manetta o dita che si stringono), con la controprova che senza `fermo` si muovono', m.difetti.length === 0, m.difetti[0] || '');
  ok('trailer: il Corsair spara allo Zero (colpi mirati davanti al bersaglio, colpi a segno sul suo corpo, «cannoni» fuori dalla cabina, Zero nel quadro su 5 schermi, bossoli e traccianti nel disegno)', sp.difetti.length === 0, sp.difetti[0] || '');
} catch (e) { ok('blocco 30: mani ferme e spari del trailer' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 32. MODALITÀ FOTO (18/12, Davide: «con il modo foto posso orientare la telecamera ma non posso usare il mouse per scattare foto o fare altro o addirittura
//     salvare la foto»): comandi.js bloccava il puntatore a ogni pressione del mouse sulla superficie, anche in modalità foto, e dopo il primo trascinamento i
//     pulsanti non si potevano più cliccare. Ora la pressione non arriva al gioco, TAKE PHOTO scatta (mouse, tocco, Spazio), l'anteprima ha SAVE (scarica sul
//     Mac, foglio di condivisione su iPhone/iPad, ripiego se manca). Il modulo vero con un DOM finto: strumenti/prova-foto.mjs; col mouse e il tocco veri nel
//     browser: strumenti/prova-foto-browser.mjs (iPhone, iPad, Mac).
try {
  const { controlliFoto } = await import(new URL('file://' + path.join(PAC, 'strumenti/prova-foto.mjs')).href);
  await controlliFoto(ok);
  // (18/12) la profondità di campo (BLUR) e il salvataggio sul Safari dei telefoni: strumenti/prova-foto-fuoco.mjs
  const { controlliFuoco } = await import(new URL('file://' + path.join(PAC, 'strumenti/prova-foto-fuoco.mjs')).href);
  await controlliFuoco(ok);
} catch (e) { ok('blocco 32: modalità foto' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 33. IL FRONTE DEL PACIFICO (rientrato il 18/12): dieci isole in fila, pressione del nemico, isole prese e perse, carta animata nel menu. Un'isola in cima o in fondo
//     alla carta senza spazio sopra perdeva la bandiera (la carta ritaglia); i pulsanti della via del fronte giapponese uscivano dal foglio sull'iPhone in piedi;
//     di lato la carta era larga 200 px e i nomi sbordavano.
try {
  const url = f => new URL('file://' + path.join(PAC, f)).href;
  const F = await import(url('src/fronte.js'));
  const { MISSIONI } = await import(url('src/sim/missioni.js'));
  const tutte = [F.ISOLE, F.isoleDi(true, 'hawaii'), F.isoleDi(true, 'australia')];
  ok('fronte: tre carte (americana, Hawaii, Australia) con dieci isole ciascuna e un nome per isola', tutte.every(c => c.length === 10 && c.every((i, j) => i.k === j + 1 && i.nome && i.testo)));
  ok('fronte: ogni isola sta ad almeno 12 % dal bordo alto e a non più di 96 % dal basso (la bandiera sopra l\'isola non si ritaglia)', tutte.every(c => c.every(i => i.y >= 12 && i.y <= 96 && i.x >= 8 && i.x <= 92)), tutte.map(c => c.map(i => i.y).join(',')).join(' | '));
  const vuoto = () => ({ missioni: {}, fronte: F.fronteVuoto(), aereo: 'p51' });
  const c = vuoto(); const ms3 = MISSIONI.filter(m => m.capitolo === 3);
  const f1 = F.dopoMissione(c, 3, false);
  ok('fronte: una missione fallita fa salire la pressione sull\'isola, una riuscita la fa scendere', f1.pen > 0 && F.dopoMissione(c, 3, true).pen < f1.pen, JSON.stringify(f1));
  const d = vuoto(); for (const m of ms3) d.missioni[m.id] = { stelle: [1, 0, 0] };
  ok('fronte: completate tutte le missioni di un\'isola, è presa; con troppa pressione si perde e la carta la segna «persa»', F.isola(d, 3).presa && !F.isola(d, 3).persa && (d.fronte.pen[2] = F.PERSA_DA, F.isola(d, 3).persa) && F.fronte(d).isole[2].stato === 'persa');
  const sporco = F.pulisciFronte({ pen: [5, -3, 'x', 99999, null] });
  ok('fronte: dati sporchi nel salvataggio (negativi, testo, enormi, mancanti) tornano numeri tra 0 e il massimo', sporco.pen.length === 10 && sporco.pen.every(n => Number.isInteger(n) && n >= 0 && n <= F.PEN_MAX) && sporco.pen[0] === 5 && sporco.pen[1] === 0 && sporco.pen[3] === F.PEN_MAX);
  const cg = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10].flatMap(k => [F.cinegiornale(k, 'presa', false), F.cinegiornale(k, 'presa', true, 'hawaii'), F.cinegiornale(k, 'presa', true, 'australia')]);
  ok('fronte: il cinegiornale ha titolo e testo per ogni isola e ogni carta', cg.every(x => x && x.titolo && x.testo.length > 20));
  const mn = leggi('src/menu.js'), ix = leggi('index.html'), cs = leggi('src/stile-40.css');
  ok('fronte: la pagina è collegata (titolo, apertura dalla campagna, rinfresco, sezione in index.html)', /fronte: 'THE PACIFIC FRONT'/.test(mn) && /id="c-fronte"/.test(mn) && /riempi\.fronte = /.test(mn) && /id="fronte-foglio"/.test(ix) && /\['pilota', 'campagna', 'fronte', 'hangar'\]/.test(mn));
  ok('fronte: il debriefing dice che cosa cambia sul fronte e un\'isola presa porta un rinforzo (menu.js, carriera.js)', /notiziaFronte/.test(mn) && /dopoMissione\(c, s\.mis\.def\.capitolo/.test(leggi('src/carriera.js')) && /rinforzo\(c\)/.test(leggi('src/carriera.js')));
  ok('fronte: i pulsanti della via giapponese stanno in due colonne e vanno a capo (.rotta-giap)', /\.rotta-giap\{display:grid;grid-template-columns:1fr 1fr/.test(cs) && /\.rotta-giap \.m-btn\{[^}]*white-space:normal/.test(cs));
  ok('fronte: la carta è larga almeno 340 px anche di lato e i nomi delle isole vanno a capo (max-width)', /\.fronte-carta\{[^}]*width:min\(100%,max\(calc\(72vh \* \.7143\),340px\)\)/.test(cs) && /\.is-nome\{[^}]*max-width:128px/.test(cs));
  ok('fronte: la bandiera è piccola e sta sul bordo del tondo (non copre il nome dell\'isola sopra)', /\.is-bandiera\{[^}]*width:21px;height:15px;margin:-33px 0 0 5px/.test(cs));
} catch (e) { ok('blocco 33: fronte del Pacifico' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 34. CARTA TATTICA E OBIETTIVI IN PAUSA (rientrati il 18/12): la minimappa si ingrandisce con N o con un tocco breve; la versione di prima aveva un pulsante
//     trasparente sopra la minimappa, e il pollice dello stick (metà sinistra dello schermo, in basso) non partiva più se toccava lì. Ora il tocco si riconosce
//     senza fermare l'evento. Il consiglio si nascondeva con opacity, ma l'animazione di entrata la teneva a 1: va nascosto con visibility.
try {
  const hd = leggi('src/hud.js'), mn = leggi('src/main.js'), ix = leggi('index.html'), cs = leggi('src/stile-40.css'), me = leggi('src/menu.js');
  ok('carta tattica: la minimappa si ingrandisce (hud.js: commutaMappa, riquadroMappa, legenda)', /function commutaMappa\(\)/.test(hd) && /function riquadroMappa\(\)/.test(hd) && /legendaMappa\(/.test(hd) && /commutaMappa, riquadroMappa/.test(hd));
  ok('carta tattica: nessun pulsante trasparente sopra la minimappa (rubava il pollice dello stick)', !/id="mappa-tocco"/.test(ix) && !/#mappa-tocco/.test(cs));
  ok('carta tattica: il tasto N e il tocco breve (300 ms, 12 px) la commutano, senza fermare l\'evento (main.js)', /KeyN' && !e\.repeat && modo === 'volo'/.test(mn) && /e\.timeStamp - d\.t > 300 \|\| Math\.hypot\(e\.clientX - d\.x, e\.clientY - d\.y\) > 12/.test(mn) && !/pointerdown', e => \{[^}]*stopPropagation[^}]*tocchiMappa/.test(mn));
  ok('carta tattica: la chat della radio si nasconde con visibility (non opacity)', /body\.carta-grande #radio\{visibility:hidden\}/.test(cs));
  ok('carta tattica: il tasto N è nell\'elenco dei comandi', /<kbd>N<\/kbd><\/dt><dd>Tactical map/.test(ix));
  ok('pausa: il foglio degli obiettivi (index.html, menu.pausaObiettivi, main.js mostra) e niente nel Dogfight', /id="pausa-obiettivi"/.test(ix) && /function pausaObiettivi\(s\)/.test(me) && /m\.sopravvivenza \|\| !m\.obiettivi/.test(me) && /menu\.pausaObiettivi\(partita\)/.test(mn));
  ok('pausa: il foglio sta sotto la barra in alto (top ≥ 66 px) e sul telefono in piedi sotto il pulsante musica (top 150 px)', /#pausa-obiettivi\{[^}]*top:max\(66px/.test(cs) && /#pausa-obiettivi\{right:12px;top:150px/.test(cs));
} catch (e) { ok('blocco 34: carta tattica e obiettivi in pausa' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 35. IL CINEGIORNALE DI FINE OPERAZIONE (rientrato il 18/12): dopo l'ultima missione vinta di un'operazione, i voli migliori in bianco e nero con titoli anni '40.
//     Ogni volo ricordato è un registro intero e vive in localStorage, la stessa quota della carriera: la versione di prima non aveva tetto e dieci operazioni
//     potevano riempirla (e far fallire il salvataggio della carriera). La voce fuori campo si batte a macchina: va tradotta PRIMA, a frase intera.
try {
  const url = f => new URL('file://' + path.join(PAC, f)).href;
  const memCg = new Map(), vecchio = globalThis.localStorage;
  globalThis.localStorage = { getItem: k => (memCg.has(k) ? memCg.get(k) : null), setItem: (k, v) => { memCg.set(k, String(v)); }, removeItem: k => { memCg.delete(k); } };
  const CG = await import(url('src/cinegiornale.js'));
  const volo = (kb) => ({ v: 1, seme: 1, righe: [Array.from({ length: kb * 500 }, (_, i) => i % 7)], momenti: [[10, 1], [20, 3], [30, 2], [40, 4]] });
  for (let op = 1; op <= 10; op++) for (let k = 0; k < 3; k++) CG.ricorda(op, `op${op}m${k}`, `M${k}`, volo(40));
  const tutto = JSON.parse(memCg.get('aurora-pacifico:cinegiornale'));
  ok('cinegiornale: la memoria dei voli ricordati ha un tetto (10 operazioni da 3 voli non riempiono la quota della carriera)', memCg.get('aurora-pacifico:cinegiornale').length <= 620000, `${memCg.get('aurora-pacifico:cinegiornale').length} caratteri`);
  ok('cinegiornale: l\'operazione appena vinta resta sempre (si butta via la più vecchia)', CG.voli(10).length === 3 && !tutto[1]);
  ok('cinegiornale: al massimo tre voli per operazione, un volo senza momenti non entra', (() => { CG.ricorda(10, 'x', 'X', { righe: [[1]], momenti: [] }); return CG.voli(10).length === 3; })());
  ok('cinegiornale: la voce fuori campo ha una riga per ogni tipo di momento, per i due lati', [1, 2, 3, 4].every(t => typeof CG.rigaVoce(t, 0, false) === 'string' && typeof CG.rigaVoce(t, 5, true) === 'string') && CG.rigaVoce(1, 0, false) !== CG.rigaVoce(1, 0, true));
  // il comandante del debriefing (comandante.js): la frase dipende da chi ha volato e dal volo, e a parità di volo è sempre la stessa
  const CMD = await import(url('src/comandante.js'));
  const d = { ok: true, abbattuti: 3, nominativo: 'Torny', giap: false, abbattutoVolte: 0, caduti: [], feriti: [], stelle: 2, precisione: 60, record: false };
  ok('comandante: stessa partita, stesse parole; il nome del pilota è nella frase', CMD.fraseComandante(d) === CMD.fraseComandante({ ...d }) && /TORNY/.test(CMD.fraseComandante(d)));
  ok('comandante: vittoria e sconfitta, americano e giapponese, parlano in modo diverso', new Set([d, { ...d, ok: false }, { ...d, giap: true }, { ...d, ok: false, giap: true }].map(CMD.fraseComandante)).size === 4);
  ok('comandante: ricorda i compagni caduti e quelli lanciati col paracadute, e i 9 abbattimenti sono una cosa grande', /Whitlock/.test(CMD.fraseComandante({ ...d, caduti: ['Whitlock'] })) && /Moore/.test(CMD.fraseComandante({ ...d, feriti: ['Moore'] })) && CMD.fraseComandante({ ...d, abbattuti: 12 }) !== CMD.fraseComandante({ ...d, abbattuti: 1 }));
  const cmdm = leggi('src/comandante.js'), menu = leggi('src/menu.js'), cs40 = leggi('src/stile-40.css');
  ok('comandante: la frase si traduce intera prima di essere battuta a macchina (T = t di lingua.js)', /import \{ t \} from '\.\/lingua\.js'/.test(cmdm) && /const T = t;/.test(cmdm));
  ok('comandante: i timer si fermano da soli quando il foglio si chiude (niente resta acceso), e col movimento ridotto la frase compare intera', (cmdm.match(/!svg\.isConnected/g) || []).length === 2 && /prefers-reduced-motion: reduce[^\n]*el\.textContent = testo/.test(cmdm));
  ok('comandante: il debriefing ha il ritratto e la frase (menu.js), la frase vecchia si ferma prima della nuova', /<div class="d-comandante">\$\{comandanteSvg\(/.test(menu) && /fermaCmd\?\.\(\);/.test(menu) && /fermaCmd = parlaComandante\(/.test(menu) && /\.d-comandante\{display:flex/.test(cs40));
  globalThis.localStorage = vecchio;
  const mn = leggi('src/main.js'), cgm = leggi('src/cinegiornale.js'), ix = leggi('index.html'), cs = leggi('src/stile.css');
  ok('cinegiornale: la voce si traduce a frase intera prima di essere battuta a macchina (cinegiornale.js)', /import \{ t as trad \} from '\.\/lingua\.js'/.test(cgm) && /testo = trad\(testo\);[^\n]*\n[^\n]*clearInterval\(digita\)/.test(cgm));
  ok('cinegiornale: ogni volo vinto viene ricordato alla chiusura e i consigli tacciono durante il filmato (main.js)', /ricordaVolo\(/.test(mn) && /!killcam\.attiva\(\) && !cg\.attivo\(\)/.test(mn));
  ok('cinegiornale: col «movimento ridotto» e con l\'opzione dei filmati su NO non parte, e una sola volta per operazione (cgVisti)', /prefers-reduced-motion: reduce/.test(mn.slice(mn.indexOf('function vuoleCinegiornale'), mn.indexOf('function vuoleCinegiornale') + 700)) && /scelta === 'no'/.test(mn) && /cgVisti/.test(mn));
  ok('cinegiornale: il velo (index.html #cinegiornale) esiste e nasconde l\'HUD e i comandi (stile.css body.cinegiornale)', /id="cinegiornale"[^>]*hidden/.test(ix) && /id="cg-salta"/.test(ix) && /body\.cinegiornale #hud,[^{]*#pulsanti[^{]*\{visibility:hidden!important\}/.test(cs));
  ok('cinegiornale: la marca in alto cambia col lato (AURORA NEWS / IMPERIAL NAVY NEWS)', /\$\('cg-marca'\)\.textContent = giap \? 'IMPERIAL NAVY NEWS' : 'AURORA NEWS'/.test(mn));
  ok('cinegiornale: il tocco sul velo lo chiude al click, non al pointerdown (sul telefono di lato il click dello stesso tocco cadeva sul debriefing e lo chiudeva)', /radice\.addEventListener\('click'/.test(cgm) && !/radice\.addEventListener\('pointerdown'/.test(cgm));
  ok('cinegiornale: SKIP, un tocco o Invio lo chiudono, e il velo è sotto le finestre del menu (z-index 18)', /chiudi\(true\)/.test(cgm) && /#cinegiornale\{position:fixed;inset:0;z-index:18;/.test(cs));
} catch (e) { ok('blocco 35: cinegiornale' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 36. LE PROVE DEL BROWSER NON APRONO LA SCUOLA (18/12): sei strumenti (prova-portaerei-browser, prova-atterraggio-browser, prova-danni-browser, foto-mondo/teatri/basi)
//     scrivevano nel localStorage la chiave vecchia `aurora-pacifico:scuola` per saltare il foglio EARN YOUR WINGS; il gioco legge `aurora-pacifico:scuola2` (src/scuola.js),
//     così a volte il foglio si apriva sopra FLY e la prova cadeva su «#foglio intercepts pointer events» (a 1180×820 e 1280×720, non sul telefono: dipende dal tempo).
try {
  const chiave = /const CHIAVE = '([^']+)'/.exec(leggi('src/scuola.js'))[1];
  const vecchi = fs.readdirSync(path.join(PAC, 'strumenti')).filter(f => /\.mjs$/.test(f) && f !== 'prova-regressioni.mjs')
    .filter(f => leggi('strumenti/' + f).includes(`setItem('${chiave.replace(/\d+$/, '')}'`));
  ok(`strumenti del browser: nessuno scrive la chiave vecchia della scuola (il gioco legge ${chiave})`, vecchi.length === 0, vecchi.join(' '));
  const giusti = ['prova-portaerei-browser.mjs', 'prova-atterraggio-browser.mjs', 'prova-danni-browser.mjs'].filter(f => !leggi('strumenti/' + f).includes(`setItem('${chiave}'`));
  ok('strumenti del browser: le prove con il volo scrivono la chiave giusta della scuola (visto: true)', giusti.length === 0, giusti.join(' '));
} catch (e) { ok('blocco 36: chiave della scuola nelle prove del browser' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }
// 39. SOPRAVVIVENZA completa (18/12, reintroduzione SV, regole 122): ondate a tema, boss, potenziamenti, modificatori, sfida del giorno.
//     La simulazione ha la sua prova (prova-sopravvivenza.mjs, nella build); qui i legami che quella non vede: ogni testo nuovo ha la sua riga
//     nei sei dizionari (le frasi composte dell'HUD si traducono a pezzi, e un pezzo mancante restava inglese in silenzio), ogni modificatore
//     della sfida del giorno esiste, e il modificatore TEMPESTA c'è solo se c'è la simulazione delle celle di temporale (celleTempesta): è rientrato con la voce ME (regole 136).
try {
  const url = f => new URL('file://' + path.join(PAC, f)).href;
  const M = await import(url('src/sim/missioni.js')), C = await import(url('src/carriera.js'));
  const foglie = [...Object.values(M.TEMI), ...Object.values(M.NOMI_POT), 'REPAIR', 'WINGMAN', 'DAILY', 'DECK LANDINGS', 'LIVES USED', 'BOMBS DROPPED', 'SHARE SCORE', 'Shared.',
    'Score copied: paste it anywhere.', 'wave {} · {}', 'BATTLESHIP {}% · {} KM', 'SCOUT +{} · {} KM'];
  const manca = [];
  for (const l of ['it', 'es', 'fr', 'de', 'ja', 'pt']) {
    const tutte = {};
    for (const f of fs.readdirSync(path.join(PAC, 'src/lingua')).filter(f => f.startsWith(l + '-'))) Object.assign(tutte, (await import(url('src/lingua/' + f))).default);
    for (const k of foglie) if (!(k in tutte) || !String(tutte[k]).trim()) manca.push(l + ': ' + k);
  }
  ok('sopravvivenza: ondate a tema, potenziamenti, pulsanti, etichette e fine partita hanno la riga in tutte e sei le lingue', manca.length === 0, manca.slice(0, 4).join(' | '));
  ok('sopravvivenza: ogni tema del ciclo ha il suo nome, e ogni modificatore della sfida del giorno esiste in MODIFICATORI', M.SURV.ciclo.every(t => M.TEMI[t]) && C.MODI_SFIDA.every(k => M.MODIFICATORI[k]) && C.MODI_SFIDA.length === Object.keys(M.MODIFICATORI).length);
  const vsrc = leggi('src/sim/volo.js');
  ok('sopravvivenza: il modificatore TEMPESTA c\'è solo se la simulazione ha le celle di temporale (celleTempesta definita)', !!M.MODIFICATORI.tempesta === /function celleTempesta|celleTempesta\s*=|import[^;]*celleTempesta/.test(vsrc));
  const mn = leggi('src/main.js'), ix36 = leggi('index.html'), cs36 = leggi('src/stile.css');
  ok('sopravvivenza: niente etichetta sopra la corazzata e il ricognitore (18/12: via radio): la radio dice quando la corazzata è a metà e quasi finita, main.js non usa variabili che non dichiara (tipoV)', !/id="marca-obiettivo"/.test(ix36) && !/#marca-obiettivo/.test(cs36) && !/marca-obiettivo/.test(mn) && /radio\.di\('corazzataQuasi', tempo\)/.test(mn) && /radio\.di\('corazzataMeta', tempo\)/.test(mn) && (!/\btipoV\b/.test(mn) || /(let|const|var)\s+[^;]*\btipoV\b/.test(mn)));
  ok('sopravvivenza: durante la scelta del potenziamento i tre pulsanti delle armi diventano REPAIR / AMMO / WINGMAN (stessi bit dei tasti 1/2/3, s.tastiArmi)', /nomi = \['REPAIR', 'AMMO', 'WINGMAN'\]/.test(mn) && /s\.tastiArmi = /.test(vsrc) && /\.tasto\.arma\.scelta\{/.test(cs36));
  ok('sopravvivenza: sul telefono in piedi la riga dell\'ondata (lunga) sta da sola e più piccola, e su ogni schermo i contatori vanno a capo prima dei tondi; i contatori non finiscono sotto i tondi (prima finivano uno sopra l\'altro)',
    /classList\.toggle\('surv', !!\(partita\.mis && partita\.mis\.def\.sopravvivenza\)\)/.test(mn) && /#riga-m1\.surv\{flex:1 0 100%/.test(cs36) && /\n\.angolo\.sx\{flex-wrap:wrap;gap:6px 14px;max-width:calc\(100% - 204px\)\}/.test(cs36));
  ok('sopravvivenza: le registrazioni portano il modificatore (registro.modificatore) e il replay lo rimette', /registro\.modificatore = modificatore/.test(mn) && /replay \? replay\.modificatore/.test(mn));
} catch (e) { ok('blocco 39: sopravvivenza completa' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 32. L'AEREO DEL TRAILER NON È «GIALLO GRIGIO» (18/12, Davide: «smettila di mettere l'aereo di introduzione nel video giallo grigio, non mi piace»): il Corsair del
//     trailer è l'aereo del giocatore e scena.js gli moltiplicava la tinta della livrea scelta nell'hangar (VICTORY GOLD #e8c76a su un aereo blu = giallo-grigio sporco,
//     NIGHT RAIDER = grigio). Nel trailer e nei filmati (scena.cinema) la vernice è sempre quella d'epoca ('std'); fuori dalle riprese torna la livrea scelta. Il trailer
//     parte solo se in scena c'è il Corsair (se arriva il P-51D di ripiego o il Wildcat in codice si va dritti al menu). Prova vera nel browser: prova-dispositivi
//     (livrea oro scelta, il trailer intero, ogni fotogramma: livrea 'std', nessuna parte tinta, aereo f4u; poi la livrea oro torna).
try {
  const { livreaVista } = await import(path.join(PAC, 'src/apertura/livrea-trailer.js'));
  const { LIVREE } = await import(path.join(PAC, 'src/onori.js'));
  ok('trailer: nelle riprese ogni livrea scelta (oro, notte, mare...) si vede come lo standard; fuori dalle riprese resta quella scelta', LIVREE.every(l => livreaVista(l.id, 1) === 'std' && livreaVista(l.id, 0) === l.id), LIVREE.map(l => l.id + '→' + livreaVista(l.id, 1)).join(' '));
  const sc = leggi('src/scena.js'), mn = leggi('src/main.js'), ap = leggi('src/apertura/apertura.js'), pd = leggi('strumenti/prova-dispositivi-browser.mjs');
  ok('trailer: scena.js veste la livrea attraverso livreaVista (la tinta della livrea non arriva nelle riprese) e la rivede quando si entra o si esce dalle riprese', /from '\.\/apertura\/livrea-trailer\.js'/.test(sc) && /const id = livreaVista\(livreaId, cinemaF\);\s*\/\/[^\n]*\n\s*const tinta = LIVREA\[id\]/.test(sc) && /function cinema\(f\) \{\s*const vestita = livreaVista\(livreaId, cinemaF\);[\s\S]{0,200}vestiLivrea\(aereoOra\)/.test(sc));
  ok('trailer: parte solo col Corsair F4U (AEREO_TRAILER = f4u; main.js salta il trailer se in scena c\'è il P-51D di ripiego o il Wildcat in codice)', /const AEREO_TRAILER = 'f4u'/.test(ap) && /const corsair = scena\.aereoAttuale\(\) === 'f4u';/.test(mn) && /apertura\.pronto\(trailer && corsair\)/.test(mn) && /aereoAttuale: \(\) => attuale/.test(sc));
  ok('trailer: prova-dispositivi controlla nel browser la vernice di ogni fotogramma del trailer con la livrea oro scelta (livrea std, nessuna tinta, aereo f4u) e che la livrea torni dopo', /nel trailer l'aereo è il Corsair con i colori d'epoca, anche con la livrea oro scelta/.test(pd) && /finito il trailer torna la livrea scelta/.test(pd) && /vestiLivrea\('oro'\)/.test(pd));
} catch (e) { ok('blocco 32: aereo del trailer senza tinta di livrea' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 37. B-25 MITCHELL PILOTABILE (18/12, Davide: «se hai altri modelli falli vedere lì, permetti di volare anche con i bombardieri»): il bombardiere è un aereo del
//     giocatore come gli altri (modello Meshy, carrello, hangar, carico) ma ha DUE motori e il ruotino davanti. Qui le regole che lo tengono in piedi: due eliche
//     simmetriche una per gondola, bombe e razzi appesi FUORI dalle gondole e senza toccarsi (con le bombe nell'hangar le vedevo dentro il motore), triciclo
//     (come il P-38: ruotino davanti, assetto a terra dal modello, controllato da strumenti/carrello-controllo.mjs nel blocco 30), camera da dietro oltre la coda.
try {
  const { AEREI_GIOCO } = await import(new URL('../src/aerei/index.js', import.meta.url).href);
  const { ASSETTO, RUOTE_GEO } = await import(new URL('../src/sim/pista.js', import.meta.url).href);
  const { AEREI_CARRELLO, TRICICLO } = await import(new URL('file://' + path.join(PAC, 'strumenti/carrello-controllo.mjs')).href);
  const b = AEREI_GIOCO.find(a => a.id === 'b25');
  ok('b25: è tra gli aerei del giocatore, col suo modello e il suo carrello', !!b && /giocatore-b25\.glb/.test(b.modello.file) && /carrello-b25\.glb/.test(b.carrello || ''));
  if (b) {
    const el = b.eliche || [];
    ok('b25: due eliche simmetriche, una per gondola (x opposte, stessa z, versi opposti)', el.length === 2 && Math.abs(el[0].x + el[1].x) < 0.05 && el[0].z === el[1].z && el[0].verso === -el[1].verso && Math.abs(el[0].x) >= 2.5);
    const c = b.carico, gond = el.length ? Math.abs(el[0].x) + 1.03 : 99;   // la gondola arriva a x 3,9 (misurato)
    const st = c ? c.stazioni : {}, tutte = c ? [...st.bombe, ...st.grappolo, ...st.razzi] : [];
    ok('b25: il carico appeso sta sotto le ali, tutto FUORI dalle gondole (x ≥ 3,9 m)', !!c && tutte.length > 0 && Math.min(...tutte) >= gond, c ? `min ${Math.min(...tutte)}` : 'senza carico');
    const dist = l => l.slice(1).map((x, i) => Math.abs(x - l[i]));
    ok('b25: bombe, grappoli e razzi non si toccano (bombe ≥ 0,6 m una dall\'altra, razzi ≥ 0,2 m)', !!c && Math.min(...dist(st.bombe), ...dist(st.grappolo)) >= 0.6 && Math.min(...dist(st.razzi)) >= 0.2);
    ok('b25: la linea del ventre dell\'ala copre tutte le stazioni (nessun pezzo oltre la misura)', !!c && Math.max(...tutte) <= c.ala[c.ala.length - 1][0] + 0.01 && Math.min(...tutte) >= c.ala[0][0] - 0.2);
    ok('b25: la camera da dietro sta oltre la coda (z ≥ 12 m, il modello è lungo 17 m)', b.attacchi.coda[2] >= 12);
  }
  ok('b25: triciclo come il P-38 (assetto con `triciclo`, nel controllo del carrello, perno di rullaggio dal modello)', !!ASSETTO.b25 && ASSETTO.b25.triciclo === 1 && AEREI_CARRELLO.includes('b25') && TRICICLO.includes('b25') && !!RUOTE_GEO.b25);
  // senza gancio: i 20,6 m d'ala del B-25 non stanno tra l'isola e il bordo del ponte (19,5 m), e il bombardiere di terra non ha il gancio d'arresto: sul ponte il cavo non lo prende
  // (tocca e riparte dalla prua) e il gancio non si disegna; chi invece ci sta (tutti gli altri) deve poter appontare. Prova vera di sim: stesso avvicinamento del P-51D (prova-portaerei.mjs).
  const { PORTAEREI, posaPortaerei } = await import(new URL('../src/sim/mondo.js', import.meta.url).href);
  const { senzaGancio, gancioGiu } = await import(new URL('../src/sim/pista.js', import.meta.url).href);
  const { nuovaPartita, passo, TASTO } = await import(new URL('../src/sim/volo.js', import.meta.url).href);
  const { AEREI: DATI } = await import(new URL('../src/sim/aerei-dati.js', import.meta.url).href);
  const { atan2, cos, sen, clamp } = await import(new URL('../src/sim/numeri.js', import.meta.url).href);
  const vano = PORTAEREI.isola.x0 + PORTAEREI.scafo.semi;   // dal bordo di sinistra del ponte all'isola
  const larghi = AEREI_GIOCO.filter(a => a.preparazione && a.preparazione.misura > vano).map(a => a.id), senza = Object.keys(ASSETTO).filter(id => ASSETTO[id].senzaGancio);
  ok(`portaerei: chi non ci sta tra l'isola e il bordo del ponte (${vano} m) è senza gancio, e solo lui (larghi: ${larghi.join(',') || '—'})`, larghi.join() === senza.join(), `senza gancio: ${senza.join(',')}`);
  const ponte = aereo => {
    const s = nuovaPartita(1, 'esplora', { aereo }), R = DATI[aereo].ruote, ev = [];
    s.rotta.x = -1900; s.rotta.z = -3400; posaPortaerei(s.rotta, s.terreno);   // (regole 132) da mare aperto: a Midway la nave vira da sola per non toccare Sand Island
    const g = () => { const p = s.terreno.piste[4], dx = p.bx - p.ax, dz = p.bz - p.az, L = Math.sqrt(dx * dx + dz * dz); return { p, ux: dx / L, uz: dz / L }; };
    const g0 = g(), a = atan2(-g0.ux, -g0.uz), vel = aereo === 'b25' ? 50 : 62;   // il bimotore a 62 m/s arriva a 70 e tocca duro: l'avvicinamento è tarato sul P-51D
    s.pos = [g0.p.ax - g0.ux * 1400, g0.p.quota + R + 0.0612 * 1466 + 4, g0.p.az - g0.uz * 1400]; s.q = [cos(a / 2), 0, sen(a / 2), 0]; s.qv = s.q.slice(); s.rol = 0; s.dir = [g0.ux, 0, g0.uz]; s.vel = vel; s.invulnerabileFino = 1e9;
    let gancioAlTocco = null;
    for (let i = 0; i < 4500; i++) {
      const { p, ux, uz } = g(), d = (p.ax - s.pos[0]) * ux + (p.az - s.pos[2]) * uz, lat = -(s.pos[0] - p.ax) * uz + (s.pos[2] - p.az) * ux, hc = s.pos[1] - (p.quota + R);
      const voluta = clamp(-0.0612 + (0.0612 * (d + 66) - hc) / 120, -0.14, 0.04), rot = s.dir[0] * uz - s.dir[2] * ux, v2 = clamp(0.004 * lat, -0.12, 0.12);
      const c = s.rulla ? { sx: 0, sy: 0, b: aereo === 'b25' && s.vel > 5 ? TASTO.TURBO : 0 } : { sx: clamp(Math.round(150 * (rot - v2)), -60, 60), sy: clamp(Math.round(100 * (voluta - s.dir[1])), -100, 100), b: 0 };
      s.eventi.length = 0; passo(s, c); for (const e of s.eventi) ev.push(e);
      if (s.eventi.includes('atterra')) gancioAlTocco = gancioGiu(s);
      if (s.eventi.includes('schianto') || s.eventi.includes('decollo') || (s.rulla && s.vel === 0)) break;
    }
    return { ev, gancioAlTocco };
  };
  const bb = ponte('b25'), pp = ponte('p51');
  ok('b25: sul ponte non ha il gancio (senzaGancio, gancio su al tocco) e non prende il cavo: tocca e riparte dalla prua, senza schianto',
    senzaGancio({ aereo: 'b25' }) && !senzaGancio({ aereo: 'p51' }) && bb.gancioAlTocco === false && bb.ev.includes('atterra') && !bb.ev.includes('cavo') && bb.ev.includes('decollo') && !bb.ev.includes('schianto'), [...new Set(bb.ev)].join(' '));
  ok('portaerei: controprova, il P-51D nello stesso avvicinamento ha il gancio giù e prende il cavo', pp.gancioAlTocco === true && pp.ev.includes('cavo'), [...new Set(pp.ev)].join(' '));
} catch (e) { ok('blocco 37: B-25 pilotabile' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }
// ---- (18/12) caccia Meshy: P-47D RAZORBACK, A6M ZERO TSU-46, RUSTWING RELIC, e il nome lungo nell'hangar -------------------------------------
try {
  const url = f => new URL('file://' + path.join(PAC, f)).href;
  const { adattaNome, tieniAdattato, CORPO_MINIMO } = await import(url('src/adatta-nome.js'));
  // un elemento finto: la scritta misura `larghezzaA30` a corpo 30px e cresce col corpo; il contenitore è largo `clientWidth`
  const finto = (larghezzaA30, clientWidth) => { const el = { style: { fontSize: '' }, clientWidth, get scrollWidth() { return Math.max(clientWidth, Math.ceil(larghezzaA30 * (parseFloat(el.style.fontSize || '30') / 30))); } }; return el; };
  const vecchioGCS = globalThis.getComputedStyle; globalThis.getComputedStyle = el => ({ fontSize: (el.style.fontSize || '30px') });
  const lungo = finto(380, 250), corto = finto(180, 250), enorme = finto(2000, 100);
  const entraLungo = adattaNome(lungo), entraCorto = adattaNome(corto), entraEnorme = adattaNome(enorme);
  globalThis.getComputedStyle = vecchioGCS;
  ok('hangar, nome lungo: la scritta si rimpicciolisce finché ci sta intera (380 px in 250 px), quella corta resta del corpo del CSS', entraLungo && lungo.scrollWidth <= 250 && parseFloat(lungo.style.fontSize) < 30 && parseFloat(lungo.style.fontSize) >= CORPO_MINIMO && entraCorto && corto.style.fontSize === '', lungo.style.fontSize + ' / ' + corto.style.fontSize);
  ok('hangar, nome lungo: sotto il corpo minimo non scende (si legge sul telefono) e lo dice, invece di sparire', entraEnorme === false && parseFloat(enorme.style.fontSize) === CORPO_MINIMO, enorme.style.fontSize);
  const mnA = leggi('src/menu.js');
  ok('hangar, nome lungo: menu.js tiene adattato #g-nome (si rifà al cambio di testo, anche della traduzione, e di larghezza)', /import \{ tieniAdattato \} from '\.\/adatta-nome\.js'/.test(mnA) && /\$\('g-nome'\)\.textContent = a\.nome;\s*tieniAdattato\(\$\('g-nome'\)\);/.test(mnA) && /new MutationObserver\(rifai\)\.observe\(el, \{ childList: true, characterData: true, subtree: true \}\)/.test(leggi('src/adatta-nome.js')) && /ResizeObserver/.test(leggi('src/adatta-nome.js')));
  // i tre caccia nuovi: ognuno è nel catalogo, pilotabile, e le due varianti dichiarano la base (le tabelle del gioco le conoscono tutte)
  const { AEREI_GIOCO: GG, SCHEDA: SCH } = await import(url('src/aerei/index.js'));
  const { AEREI: SIM } = await import(url('src/sim/aerei-dati.js'));
  const nuovi = ['p47d', 'a6m46', 'rustwing'];
  const mancanti = nuovi.filter(id => !GG.some(a => a.id === id) || !SCH[id]?.catalogo?.pronto || !SIM[id]);
  ok('caccia Meshy: P-47D, A6M-46 e Rustwing Relic sono nel catalogo, pronti e con i numeri di volo', mancanti.length === 0 && GG.length >= 11, mancanti.join(' ') || String(GG.length));
  ok('caccia Meshy: le varianti dichiarano la base (P-47D → p47, A6M-46 → a6m) e volano con gli stessi numeri; Rustwing è un aereo nuovo', SCH.p47d.variante === 'p47' && SCH.a6m46.variante === 'a6m' && !SCH.rustwing.variante
    && ['vel', 'beccheggio', 'virata', 'danno', 'corazza'].every(k => SIM.p47d[k] === SIM.p47[k] && SIM.a6m46[k] === SIM.a6m[k]));
  const pdb = leggi('strumenti/prova-dispositivi-browser.mjs');
  ok('prova dispositivi, hangar: prima di aprirlo aspetta la fine dell\'apertura (body.apertura) e riprova il clic: in WebKit, col menu ancora coperto, misurava 0 aerei (run d2486eb)', /classList\.contains\('apertura'\)[\s\S]{1,200}\.g-pallini i[\s\S]{1,200}b-hangar/.test(pdb) && /nomiHangar\.length >= 11/.test(pdb));
} catch (e) { ok('blocco caccia Meshy: P-47D, A6M-46, Rustwing' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 38. G4M BETTY PILOTABILE (18/12, Davide: «se hai altri modelli falli vedere lì, permetti di volare anche con i bombardieri»; id `g3m`, il modello di Meshy che era già il bombardiere
//     bimotore giapponese della battaglia): aereo del giocatore con DUE eliche, carico fuori dalle gondole, ruotino di coda, dalla parte del Giappone con i gregari G4M, senza gancio
//     d'arresto (25 m d'ala), con tutte le righe dei dati (nulla «di riserva») e nessun carico nel menu (la vetrina pulita è nel blocco 31). Il controllo fa lo stesso per ogni
//     bombardiere pilotabile della lista: aggiungere il C-47 o altri è una riga in BOMBARDIERI.
try {
  const { AEREI_GIOCO } = await import(new URL('../src/aerei/index.js', import.meta.url).href);
  const { ASSETTO, RUOTE_GEO } = await import(new URL('../src/sim/pista.js', import.meta.url).href);
  const { AEREI: DATI } = await import(new URL('../src/sim/aerei-dati.js', import.meta.url).href);
  const { GIAPPONESI, MODELLO_GREGARIO } = await import(new URL('../src/lato.js', import.meta.url).href);
  const { MODELLI_BATTAGLIA } = await import(new URL('../src/sim/battaglia.js', import.meta.url).href);
  const { FLOTTA } = await import(new URL('../src/grafica/flotta.js', import.meta.url).href);
  const { CARRELLI } = await import(new URL('../src/grafica/carrelli.js', import.meta.url).href);
  const { AEREI_CARRELLO } = await import(new URL('file://' + path.join(PAC, 'strumenti/carrello-controllo.mjs')).href);
  const BOMBARDIERI = { g3m: { lato: 'giapponese', apertura: 24.89, lungo: 19.97, nome: 'G4M' }, c47: { lato: 'americano', apertura: 29.11, lungo: 19.43, nome: 'C-47' } };   // apertura e lunghezza vere (m) [DA VERIFICARE con fonti]
  const MSH = JSON.parse(leggi('strumenti/origine-modelli.json')).modelli;
  for (const [id, V] of Object.entries(BOMBARDIERI)) {
    const b = AEREI_GIOCO.find(a => a.id === id);
    ok(`${id}: è tra gli aerei del giocatore col suo modello e il suo carrello, tutti e tre di Meshy`, !!b && new RegExp(`giocatore-${id}\\.glb`).test(b.modello.file) && new RegExp(`carrello-${id}\\.glb`).test(b.carrello || '') &&
      ['giocatore-' + id, 'carrello-' + id].every(n => MSH[n] && MSH[n].origine === 'meshy'));
    if (!b) continue;
    const el = b.eliche || [], gond = el.length ? Math.abs(el[0].x) + 1.05 : 99;
    ok(`${id}: due eliche simmetriche, una per gondola (x opposte, stessa z, versi opposti)`, el.length === 2 && Math.abs(el[0].x + el[1].x) < 0.05 && el[0].z === el[1].z && el[0].verso === -el[1].verso && Math.abs(el[0].x) >= 2.5);
    const c = b.carico, st = c ? c.stazioni : {}, tutte = c ? [...st.bombe, ...st.grappolo, ...st.razzi] : [];
    ok(`${id}: bombe e razzi appesi sotto le ali, tutti FUORI dalle gondole (x ≥ ${gond.toFixed(1)} m) e dentro la linea del ventre`, !!c && tutte.length > 0 && Math.min(...tutte) >= gond && Math.max(...tutte) <= c.ala[c.ala.length - 1][0] + 0.01, c ? `min ${Math.min(...tutte)}` : 'senza carico');
    ok(`${id}: apertura ${b.preparazione.misura} m e riga dei dati di volo con ruote, assetto a terra e perno di rullaggio dal modello`, Math.abs(b.preparazione.misura - V.apertura) / V.apertura <= 0.03 && !!DATI[id] && DATI[id].ruote > 1.5 && !!ASSETTO[id] && !!RUOTE_GEO[id] && AEREI_CARRELLO.includes(id));
    ok(`${id}: senza gancio d'arresto (non sta sul ponte) e col carrello di coda, non a triciclo`, ASSETTO[id].senzaGancio === 1 && !ASSETTO[id].triciclo);
    ok(`${id}: la camera da dietro sta oltre la coda del modello (z ≥ ${(V.lungo / 2 + 2).toFixed(1)} m)`, b.attacchi.coda[2] >= V.lungo / 2 + 2);
    // (18/12, C-47) lo stesso aereo come gregario: il modello della battaglia c'è (di Meshy, con la sua apertura vera) e in volo non ha le ruote giù
    const fl = FLOTTA[b.battaglia.modello], bm = MSH['aereo-' + b.battaglia.modello];
    ok(`${id}: nella battaglia il modello «${b.battaglia.modello}» c'è in FLOTTA con la sua apertura vera, il file è di Meshy e il carrello di terra non vola (scatole in carrelli.js)`,
      !!fl && fl.tipo === 'aereo' && Math.abs(fl.misura - V.apertura) / V.apertura <= 0.03 && !!bm && bm.origine === 'meshy' && (CARRELLI[b.battaglia.modello] || []).length >= 2);
    if (b.preparazione.lunghezza) ok(`${id}: la fusoliera del file è stretta alla lunghezza vera (${V.lungo} m), non solo l'apertura`, Math.abs(b.preparazione.lunghezza - V.lungo) / V.lungo <= 0.01);
    ok(`${id}: dalla parte ${V.lato}: ${V.lato === 'giapponese' ? 'in GIAPPONESI e ' : ''}i gregari volano lo stesso aereo (MODELLO_GREGARIO → «${id}» in MODELLI_BATTAGLIA)`, (GIAPPONESI.includes(id) === (V.lato === 'giapponese')) && MODELLI_BATTAGLIA[MODELLO_GREGARIO[id]] === id);
    ok(`${id}: nome «${V.nome}» nel catalogo e nella sigla, testo dell'hangar in inglese con riga in sei lingue`, b.catalogo.breve === V.nome && b.sigla === V.nome && ['it', 'es', 'fr', 'de', 'ja', 'pt'].every(l => leggi(`src/lingua/${l}-carriera.js`).includes(b.catalogo.testo.replace(/'/g, "\\'")) || leggi(`src/lingua/${l}-carriera.js`).includes(b.catalogo.testo)));
  }
} catch (e) { ok('blocco 38: bombardieri pilotabili' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// DOGFIGHT SENZA ATTERRAGGIO, CON MUNIZIONI INFINITE (18/12, regole 127; Davide: «nel dogfight non prevedere atterraggio, prevedi ammo infinite»):
//     dalle regole 36/37/39 il Dogfight aveva il carburante (la pista 0 di Midway sta nell'arena) e 480 colpi: finiti, compariva «OUT OF AMMO · LAND AT BASE»
//     e la freccia verde verso Midway. Ora il Dogfight vero (né missione né scuola) parte con `carb` e `cartucce` a −1: niente barra, niente cartello, niente
//     freccia, niente avvisi radio. Il volo libero e le missioni con una pista nostra nell'arena restano come prima (carburante e 480 colpi).
try {
  const V = await import(new URL('../src/sim/volo.js', import.meta.url).href);
  const { AEREI } = await import(new URL('../src/sim/aerei-dati.js', import.meta.url).href);
  const { MISSIONI } = await import(new URL('../src/sim/missioni.js', import.meta.url).href);
  const conConto = Object.keys(AEREI).filter(id => { const s = V.nuovaPartita(1, 'dogfight', { aereo: id }); return s.carb >= 0 || s.cartucce >= 0 || V.serveBase(s); });
  ok('dogfight: nessun aereo ha carburante, conto dei colpi o richiamo alla base', Object.keys(AEREI).length > 0 && conConto.length === 0, conConto.join(', '));
  const dg = V.nuovaPartita(7, 'dogfight', {});
  dg.invulnerabileFino = 1e9;
  let spari = 0, avvisi = 0;
  for (let i = 0; i < 90 * V.HZ; i++) {
    dg.eventi.length = 0; V.passo(dg, { sx: 25, sy: dg.pos[1] < 1100 ? 20 : 0, b: V.TASTO.FUOCO });
    spari += dg.eventi.filter(e => e === 'sparo').length; avvisi += dg.eventi.filter(e => ['munizioni', 'winchester', 'riserva', 'secco'].includes(e)).length;
    dg.salute = 9999;
  }
  ok('dogfight: il grilletto tenuto per 90 s non finisce mai i colpi (più dei 480 del volo libero) e la radio non avvisa', spari > V.MUNIZIONI.colpi * 1.5 && avvisi === 0 && dg.cartucce === -1, `${spari} colpi, ${avvisi} avvisi`);
  ok('dogfight: senza carichi non si chiede mai di atterrare (serveBase falsa)', dg.ord === null && !V.serveBase(dg));
  const libero = V.nuovaPartita(1, 'esplora', {});
  ok('volo libero: carburante e 480 colpi contati come prima', libero.carb === 1 && libero.cartucce === V.MUNIZIONI.colpi);
  const conNave = MISSIONI.find(m => V.nuovaPartita(2, 'dogfight', { missione: m.id }).carb === 1);
  ok('missione con una pista nostra nell\'arena: carburante e colpi contati come prima', !!conNave && V.nuovaPartita(2, 'dogfight', { missione: conNave.id }).cartucce === V.MUNIZIONI.colpi, conNave && conNave.id);
  const main = leggi('src/main.js');
  ok('dogfight: la barra FUEL/AMMO si accende solo con carburante (haCarb = carb ≥ 0), mai a carb −1', /const haCarb = s\.carb >= 0/.test(main) && /hud\.fuel\.hidden = !haCarb/.test(main));
} catch (e) { ok('blocco dogfight: senza atterraggio, munizioni infinite' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// DOGFIGHT SENZA CARICHI (18/12, regole 134; Davide: «nel dogfight non ci sono razzi, non ci sono bombe, non c'è niente. Razzi e bombe sono un'eccezionalità: solo in alcune
//     partite della campagna dove tu lo prevedi»): fino alle regole 127 il Dogfight aveva la famiglia di carichi «aria» (CLEAN, 4 e 8 razzi) scelta nell'hangar, con i tasti sotto
//     l'aereo e il pulsante dei razzi sul telefono. Ora i carichi esistono solo per il volo libero e per le missioni d'attacco (`attacco: true`); il Dogfight e le altre missioni
//     volano con le sole mitragliatrici. La regola scritta sta in DECISIONI-DAVIDE.md.
try {
  const V = await import(new URL('../src/sim/volo.js', import.meta.url).href);
  const A = await import(new URL('../src/sim/armi.js', import.meta.url).href);
  const { AEREI } = await import(new URL('../src/sim/aerei-dati.js', import.meta.url).href);
  const { MISSIONI } = await import(new URL('../src/sim/missioni.js', import.meta.url).href);
  ok('carichi: esiste solo la famiglia «attacco» (nessuna famiglia «aria» con i razzi del Dogfight)', !('aria' in A.CARICHI) && A.CARICHI.attacco.length > 0);
  ok('carichi: famigliaCarico dà null per Dogfight, missioni senza `attacco` e scuola; «attacco» solo per il volo libero e le missioni d\'attacco',
    A.famigliaCarico(null, null, { raggio: 1 }) === null && A.famigliaCarico({ attacco: false }, null, { raggio: 1 }) === null && A.famigliaCarico(null, { id: 1 }, { raggio: 1 }) === null &&
    A.famigliaCarico({ attacco: true }, null, { raggio: 1 }) === 'attacco' && A.famigliaCarico(null, null, null) === 'attacco');
  const conCarico = [];
  for (const id of Object.keys(AEREI)) for (const c of ['guns', 'r4', 'r8', 'std', 'heavy', 'cluster', 'rockets', 'bombs']) {
    const s = V.nuovaPartita(1, 'dogfight', { aereo: id, carico: c });
    if (s.ord || s.ordPieno || s.carico) conCarico.push(`${id}/${c}`);
  }
  ok('dogfight: nessun aereo ha razzi, bombe o carico, qualunque carico si chieda (r4, r8, std, heavy…)', conCarico.length === 0, conCarico.slice(0, 4).join(', '));
  const dg = V.nuovaPartita(3, 'dogfight', {});
  let sgancio = 0;
  for (let i = 0; i < 240; i++) { dg.eventi.length = 0; V.passo(dg, { sx: 0, sy: 0, b: i % 30 === 0 ? (V.TASTO.RAZZI | V.TASTO.BOMBA | V.TASTO.GRAPPOLO) : 0 }); sgancio += dg.eventi.filter(e => e === 'razzi' || e === 'bomba').length; }
  ok('dogfight: i tasti di razzi, bombe e grappoli non sganciano niente', sgancio === 0 && dg.ordigni.length === 0);
  const senza = MISSIONI.filter(m => !m.attacco), con = MISSIONI.filter(m => m.attacco);
  const sbagliate = senza.filter(m => V.nuovaPartita(2, 'dogfight', { missione: m.id, carico: 'std' }).ord).map(m => m.id);
  ok(`missioni senza \`attacco\` (${senza.length}): nessun carico, nemmeno chiedendolo`, senza.length > 0 && sbagliate.length === 0, sbagliate.slice(0, 4).join(', '));
  ok(`missioni d'attacco (${con.length}): il carico c'è come prima`, con.length > 0 && con.every(m => V.nuovaPartita(2, 'dogfight', { missione: m.id }).ord));
  const lib = V.nuovaPartita(1, 'esplora', { carico: 'heavy' });
  ok('volo libero: il carico scelto nell\'hangar c\'è come prima (HEAVY: 6 bombe e 4 razzi)', !!lib.ord && lib.ord.b === 6 && lib.ord.r === 4);
  const hg2 = await import(path.join(PAC, 'src/hangar.js'));
  ok('hangar: nessuna scelta di carico per il Dogfight (opzioniHangar senza attacco né libero non dà `carico`)', hg2.opzioniHangar(false).carico === undefined && !('aria' in hg2.leggiHangar()));
  const mn2 = leggi('src/menu.js'), hn2 = leggi('src/hangar.js');
  ok('hangar e menu: nessun gruppo «aria» (famigliaOra dà null per il Dogfight e le missioni d\'aria; TASTI_CARICO e il foglio LOADOUT hanno solo attacco e libero; senza famiglia niente tasti né linguetta delle armi)',
    !/CARICHI\.aria/.test(mn2 + hn2) && !/\['aria',/.test(mn2) && !/\baria:\s*\[\[/.test(mn2) && /MISSIONE\[gDa\.id\]\?\.attacco \? 'attacco' : null/.test(mn2) && /if \(!fam\) \{ el\.innerHTML = ''; el\.hidden = true; return; \}/.test(mn2) && /\$\{fam \? `\s*<div data-scheda="armi"/.test(mn2));
  ok('regola scritta: DECISIONI-DAVIDE.md dice che nel Dogfight non ci sono razzi né bombe e che l\'hangar è una scena 3D', /Dogfight pulito/.test(leggi('DECISIONI-DAVIDE.md')) && /hangar 3D/.test(leggi('DECISIONI-DAVIDE.md')));
} catch (e) { ok('blocco dogfight senza carichi' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 40. FRECCIA DI BORDO CON TIPO E DISTANZA (16/12, rientra 18/12, voce IN): il triangolo rosso fuori schermo dice anche che cosa indica (ZERO, BOMBER, GROUND, TRUCK, FLAK, BASE;
//     nella sopravvivenza anche BATTLESHIP e SCOUT) davanti alla distanza, sulla stessa riga (con due righe la scritta finiva sotto i contatori). Difetti che questo blocco tiene fuori: un tipo senza riga nei sei dizionari (la scritta restava inglese), un tipo
//     assegnato in main.js senza essere dichiarato (ReferenceError al primo volo), e il triangolo o le scritte che escono dallo schermo (a 14 px dal bordo, sul telefono in piedi, il
//     muso sporgeva). La prova vera sta nel browser: prova-freccia-browser.mjs (iPhone, iPad, Mac; dopo la build).
try {
  const url = f => new URL('file://' + path.join(PAC, f)).href;
  const mn = leggi('src/main.js'), hs = leggi('src/hud.js');
  const tipi = new Set([...mn.matchAll(/(?:tipoV|tipoOb) = '([A-Z]+)'/g), ...mn.matchAll(/cerca\(s\.\w+, '([A-Z]+)'\)/g), ...mn.matchAll(/cerca = \(lista, tipo = '([A-Z]+)'\)/g)].map(m => m[1]));
  const attesi = ['ZERO', 'BOMBER', 'GROUND', 'TRUCK', 'FLAK', 'BASE', 'BATTLESHIP', 'SCOUT'];
  ok('freccia di bordo: main.js dà il tipo a ogni bersaglio (ZERO, BOMBER, GROUND, TRUCK, FLAK, BASE, BATTLESHIP, SCOUT) e lo passa a hud.js nei dati della freccia', attesi.every(t => tipi.has(t)) && /frecciaDati = \{[^}]*tipo: tipoV/.test(mn), [...tipi].join(' '));
  ok('freccia di bordo: tipoV è dichiarato prima di usarlo (let … tipoV = \'\') e tipoOb pure', /let [^;]*\btipoV = ''/.test(mn) && /let [^;]*\btipoOb = ''/.test(mn));
  const manca = [];
  for (const l of ['it', 'es', 'fr', 'de', 'ja', 'pt']) {
    const tutte = {};
    for (const f of fs.readdirSync(path.join(PAC, 'src/lingua')).filter(f => f.startsWith(l + '-'))) Object.assign(tutte, (await import(url('src/lingua/' + f))).default);
    for (const k of attesi) if (!(k in tutte) || !String(tutte[k]).trim()) manca.push(l + ': ' + k);
  }
  ok('freccia di bordo: ogni tipo ha la riga nelle sei lingue (hud.js lo traduce con t(), la scritta sta su canvas)', manca.length === 0, manca.slice(0, 4).join(' | '));
  ok('freccia di bordo: hud.js scrive il tipo tradotto davanti alla distanza, su una riga sola, misura le scritte (measureText) e tiene il triangolo dentro lo schermo vertice per vertice', /nome = tipo \? trad\(tipo\)/.test(hs) && /g\.measureText\(nome\)/.test(hs) && /VERTICI_FRECCIA/.test(hs) && /Math\.min\(w - ex\[1\], Math\.max\(-ex\[0\], P0\.x\)\)/.test(hs) && /freccia\.amica \? VERDE : ROSSO, memFreccia, freccia\.tipo/.test(hs));
  ok('freccia di bordo: la prova nel browser esiste e legge window.__volo.frecciaUltima()', fs.existsSync(path.join(PAC, 'strumenti/prova-freccia-browser.mjs')) && /frecciaUltima: \(\) => strumenti\.frecciaUltima\(\)/.test(mn) && /frecciaUltima: \(\) => ultimaFreccia/.test(hs));
} catch (e) { ok('blocco 40: freccia di bordo con tipo' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 41. CABINE 2D: OGNI AEREO LA SUA (18/12, Davide: «per tutti i modelli aerei devi prevedere una immagine del cockpit realistica»): quella dell'F6F era una COPIA di f4u.webp
//     (segnaposto, stessi byte). Ora ogni aereo ha la sua fotografia di Blender (strumenti/cabine/cabina.py, funzione per aereo) e non ne esistono due uguali.
try {
  const { createHash } = await import('node:crypto');
  const dir = path.join(PAC, 'src/grafica/cabine'), sha = {};
  for (const f of fs.readdirSync(dir).filter(f => f.endsWith('.webp'))) (sha[createHash('sha256').update(fs.readFileSync(path.join(dir, f))).digest('hex')] ||= []).push(f);
  const doppie = Object.values(sha).filter(v => v.length > 1).map(v => v.join('=')), py = leggi('strumenti/cabine/cabina.py');
  ok('cabine 2D: nessuna immagine di cabina è la copia di un\'altra (f6f.webp era f4u.webp)', doppie.length === 0, doppie.join(' '));
  ok('cabine 2D: cabina.py sa fotografare ogni cabina del gioco (una funzione per aereo, nella tabella AEREI), F6F compreso', ['p51d', 'p47', 'f4u', 'p38', 'tbf', 'sbd', 'a6m', 'jfight', 'c47', 'g3m', 'rustwing', 'f6f', 'b25'].every(n => new RegExp(`def ${n}\\(\\)`).test(py) && fs.existsSync(path.join(dir, n + '.webp'))) && /'f6f': f6f/.test(py));
  const segnaposto = fs.readdirSync(path.join(PAC, 'src/aerei')).filter(f => f.endsWith('.js') && /SEGNAPOSTO/.test(leggi('src/aerei/' + f)));
  ok('cabine 2D: nessuna scheda aerea dice «SEGNAPOSTO» per la cabina (ognuna ha la sua)', segnaposto.length === 0, segnaposto.join(' '));
} catch (e) { ok('blocco 41: cabine 2D' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 42. LIBRETTO E SCUOLA IN STILE ANNI '40 + RADIO CHE NON SI FERMA (16/12, rientra 18/12, voce C3): il libretto del pilota (tessera di carta, numeri a stencil, gradi come un ruolino
//     coi timbri) e la scheda della scuola (testo a macchina da scrivere, ali d'ambra) vestono il carattere della carta di stile-40.css. Le regole devono colpire classi che il menu
//     disegna davvero (una regola su una classe che non esiste è codice morto: era il caso dei biglietti delle lezioni, tolti), e le variabili che usano devono esistere. La radio,
//     se un elenco di frasi ha un buco, non deve fermare il gioco con un TypeError (il giro a turno pesca a caso): ogni voce di FRASI è una terna [chi, cosa, nemico?] e il pescaggio ha la sua guardia.
try {
  const css = leggi('src/stile-40.css'), menu = leggi('src/menu.js'), rad = leggi('src/radio.js');
  const classi = ['p-testa', 'p-numeri', 'gradi', 'grado-ins', 'corpo-foglio', 'scuola-testo', 'scuola-ali'];
  const senza = classi.filter(c => !new RegExp('(^|[\\s,>}])\\.' + c + '[\\s{.,>:[]', 'm').test(css) || !(menu.includes(c) || leggi('index.html').includes(c)));
  ok('anni \'40: il libretto e la scuola hanno le loro regole in stile-40.css e le classi esistono nel menu (nessuna regola morta)', senza.length === 0, senza.join(' '));
  const usate = [...new Set([...css.slice(css.indexOf('(16/12) il libretto del pilota')).matchAll(/var\(--([a-z-]+)/g)].map(m => m[1]))];
  const dichiarate = usate.filter(v => !new RegExp('--' + v + '\\s*:').test(css) && !new RegExp('--' + v + '\\s*:').test(leggi('src/stile.css')));
  ok('anni \'40: le variabili usate dal libretto e dalla scuola (--titolo, --carta, --foglio, --scrosta, --ambra...) sono dichiarate', dichiarate.length === 0, dichiarate.join(' '));
  const i = rad.indexOf('const FRASI = '), j = rad.indexOf('const PRIORITA'), blk = rad.slice(i + 14, j), F = new Function('return ' + blk.slice(0, blk.lastIndexOf('};') + 1))();
  const male = [];
  for (const [k, l] of Object.entries(F)) { if (!Array.isArray(l) || !l.length) { male.push(k); continue; } l.forEach((x, n) => { if (!Array.isArray(x) || typeof x[0] !== 'string' || typeof x[1] !== 'string') male.push(`${k}[${n}]`); }); }
  ok('radio: ogni voce di FRASI è un elenco non vuoto di terne [chi, cosa, nemico?] (nessun buco che fermi il gioco)', male.length === 0, male.slice(0, 4).join(' '));
  ok('radio: se una frase manca il pescaggio lo dice in console e riparte dalla prima (niente TypeError nel volo)', /!Array\.isArray\(l\[giro\[tipo\]\]\)/.test(rad) && /let \[chi, cosa, nemico\] = l\[giro\[tipo\]\] \|\| \[\]/.test(rad));
} catch (e) { ok('blocco 42: libretto e scuola anni \'40, radio' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 43. IA, PARTE C (16/12, rientra 18/12, regole 125): gli aerosiluranti nemici arrivano a TENAGLIA (due gruppi dalle due prue della portaerei), dalla parte del Giappone con i
//     siluranti americani arrivano gli SBD in PICCHIATA, le navi nemiche sotto attacco aereo virano stretto e il cacciatorpediniere stende la CORTINA, la contraerea di bordo
//     prende di mira chi picchia. Le prove (prova-navi-furbe, prova-scorta-sola, prova-picchiata, prova-flotta) stanno nella catena di build; qui si controlla che i pezzi
//     siano collegati e le frasi radio tradotte (la scritta sta su canvas e nel registro radio: una frase senza riga uscirebbe in inglese in una lingua).
try {
  const url = f => new URL('file://' + path.join(PAC, f)).href;
  const bat = leggi('src/sim/battaglia.js'), mis = leggi('src/sim/missioni.js'), nav = leggi('src/sim/navi.js'), nem = leggi('src/sim/nemici.js'), main = leggi('src/main.js'), rad = leggi('src/radio.js'), pk = leggi('../../../package.json');
  ok('tenaglia: siluranteMissione divide i B5N in due gruppi (55° a sinistra e a destra della rotta della nave), l\'evento arriva alla radio e la frase c\'è', /const tenaglia = o\.n >= 2 && !s\.scuola/.test(bat) && /s\.eventi\.push\(tenaglia \? 'tenaglia' : 'siluranti'\)/.test(bat) && /e === 'tenaglia'/.test(main) && /tenaglia: \[/.test(rad));
  ok('picchiata: dalla parte del Giappone con i siluranti americani arrivano gli SBD (picchiataMissione) e puntano giù fino a bassa quota', /export function picchiataMissione/.test(bat) && /giapponese\(s\.aereo\) && s\.nave\) picchiataMissione/.test(mis) && /a\.picchia && !a\.aCasa\) \? 12/.test(bat));
  ok('navi furbe: virata stretta (STRETTA in navi.js), cortina del cacciatorpediniere (n.fumo), flak concentrata sul picchiatore (s.picchia) e nella cortina (cortinaSu)', /const STRETTA = /.test(nav) && /if \(n\.tipo === 2\) n\.fumo = 1/.test(nav) && /s\.picchia = s\.dir\[1\] < -0\.3/.test(nem) && /export function cortinaSu/.test(nem));
  ok('IA parte C: le prove (navi furbe, scorta sola, picchiata) sono nella catena di build', ['prova-navi-furbe', 'prova-scorta-sola', 'prova-picchiata'].every(n => pk.includes(n + '.mjs') && fs.existsSync(path.join(PAC, 'strumenti/' + n + '.mjs'))));
  const chiavi = ['Torpedo planes on both bows! They are pinching us!', 'Torpedo bombers from two sides, low on the water! Split up, Red Leader!', 'Torpedo bombers from two sides, low on the water! Split up, Sakura Leader!'], manca = [];
  for (const l of ['it', 'es', 'fr', 'de', 'ja', 'pt']) {
    const tutte = {};
    for (const f of fs.readdirSync(path.join(PAC, 'src/lingua')).filter(f => f.startsWith(l + '-'))) Object.assign(tutte, (await import(url('src/lingua/' + f))).default);
    for (const k of chiavi) if (!(k in tutte) || !String(tutte[k]).trim()) manca.push(l + ': ' + k);
  }
  ok('tenaglia: le frasi radio (anche la variante Sakura Leader) hanno la riga nelle sei lingue', manca.length === 0, manca.slice(0, 3).join(' | '));
} catch (e) { ok('blocco 43: IA parte C (tenaglia, picchiata, navi furbe)' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }
// 45. MITRAGLIERI DEI BOMBARDIERI (18/12, Davide: «per gli aerei grandi che hanno le mitragliatrici sono quelle a sparare in automatico contro gli aerei quando si avvicinano, mentre
//     il giocatore non spara la mitragliatrice ma attiva solo i mitraglieri che sparano in direzione avversaria se sono vicini»; il coordinatore: vale anche per i bombardieri del computer, nemici e
//     alleati). Prima il tasto di fuoco del B-25 e del G4M sparava le armi del muso, i bombardieri nemici sparavano a 360° dal centro e i gregari bombardieri non sparavano. Qui: ogni posto
//     (torretta, coda, finestrini) sta sul modello, spara solo dentro il suo settore, e il tasto li attiva senza sparare in avanti (sim/mitraglieri.js, regole 126).
try {
  const { POSTI, SOLO } = await import(new URL('../src/sim/mitraglieri.js', import.meta.url).href);
  const { AEREI_GIOCO } = await import(new URL('../src/aerei/index.js', import.meta.url).href);
  const { nuovaPartita, passo, TASTO, improntaStato } = await import(new URL('../src/sim/volo.js', import.meta.url).href);
  const { NEMICI } = await import(new URL('../src/sim/nemici.js', import.meta.url).href);
  const { nuovoAereo, mitraglieriIA, mitraglieri, MODELLI_BATTAGLIA } = await import(new URL('../src/sim/battaglia.js', import.meta.url).href);
  const { GIAPPONE, USA } = await import(new URL('../src/squadre.js', import.meta.url).href);
  // i dati: chi ha i posti, e ogni posto sta dentro il suo modello con un settore e una portata sensati
  ok('mitraglieri: B-25, G4M, TBF e SBD hanno i posti; il C-47 (trasporto), il P-51D e gli altri caccia no', ['b25', 'g3m', 'tbf', 'sbd'].every(id => POSTI[id] && POSTI[id].length > 0) && !POSTI.c47 && !POSTI.p51 && !POSTI.f4u && !POSTI.a6m);
  ok('mitraglieri: sul B-25 e sul G4M il fuoco non va in avanti (SOLO), sul TBF e sull\'SBD sì', SOLO.has('b25') && SOLO.has('g3m') && !SOLO.has('tbf') && !SOLO.has('sbd'));
  const scheda = Object.fromEntries(AEREI_GIOCO.map(a => [a.id, a]));
  const fuori = [];
  for (const [id, posti] of Object.entries(POSTI)) {
    const semi = (scheda[id] ? scheda[id].preparazione.misura : 25) / 2;
    for (const P of posti) {
      const l = Math.hypot(...P.asse);
      if (Math.abs(l - 1) > 1e-6 || P.cos < 0 || P.cos > 0.95 || P.portata < 200 || P.portata > 700 || P.cadenza < 3 || Math.abs(P.pos[0]) > semi || Math.abs(P.pos[1]) > 4 || Math.abs(P.pos[2]) > 13) fuori.push(`${id}/${P.nome}`);
    }
  }
  ok('mitraglieri: ogni posto ha l\'asse unitario, un settore, una portata e sta dentro l\'aereo (semiapertura, quota, lunghezza)', fuori.length === 0, fuori.join(', '));
  // la coda è dietro e il muso non è coperto da nessun posto del B-25 e del G4M (davanti un bombardiere è indifeso)
  const davanti = id => POSTI[id].some(P => P.asse[2] < -0.3 && P.cos < 0.9);
  ok('mitraglieri: nessun posto del B-25 e del G4M guarda in avanti (le armi del muso non ci sono più), e ognuno ha la coda con un cono stretto dietro', !davanti('b25') && !davanti('g3m') && ['b25', 'g3m'].every(id => POSTI[id].some(P => P.asse[2] > 0.95 && P.pos[2] > 7)));

  // il giocatore: un Zero a 250 m (dietro, davanti) e il tasto di fuoco premuto o no
  const volo = (aereo, dove, fuoco, cart) => {
    const s = nuovaPartita(3, 'dogfight', { aereo });
    s.zeri.length = 0; s.zeriTotali = 0; s.stormo.length = 0; s.invulnerabileFino = 1e9; s.passo = 600;
    s.cartucce = cart !== undefined ? cart : 480;   // (127) nel Dogfight i colpi sono infiniti (−1): il conto si accende a mano per provare il costo dei mitraglieri (volo libero e missioni lo hanno)
    const d = s.dir, k = dove === 'dietro' ? -250 : 250, y = dove === 'dietro' ? 20 : 10;
    s.zeri.push({ x: s.pos[0] + d[0] * k, y: s.pos[1] + y, z: s.pos[2] + d[2] * k, ox: 0, oy: 0, oz: 0, fx: d[0], fy: d[1], fz: d[2], vel: s.vel * 0.98, bancata: 0, giro: 0, giroDa: -1000, stato: 0, timer: 0,
      salute: NEMICI.saluteZero, saluteMax: NEMICI.saluteZero, scudo: NEMICI.scudoZero, scudoMax: NEMICI.scudoZero, vivo: 1, colpitoAl: -1, abbattutoAl: -1, prossimoColpo: 0, raffica: 0, lato: 1, id: 900, fuori: 0, fuggito: 0, squadra: GIAPPONE, docile: 1, quota: s.pos[1] + y });
    s.zeriTotali = 1;
    let mitr = 0, avanti = 0, colpiMitr = 0, kill = -1;
    for (let i = 0; i < 360; i++) {
      s.eventi.length = 0; passo(s, { sx: 0, sy: 0, b: fuoco ? TASTO.FUOCO : 0 });
      for (const e of s.eventi) { if (e === 'sparoMitr') mitr++; if (e === 'sparo') avanti++; }
      colpiMitr += s.colpi.filter(c => c.mitr).length ? 1 : 0;
      if (kill < 0 && s.abbattuti > 0) kill = i;
    }
    return { s, mitr, avanti, colpiMitr, kill, impronta: improntaStato(s) };
  };
  const b25 = volo('b25', 'dietro', true);
  ok('mitraglieri: B-25 col fuoco premuto e uno Zero alle spalle: i mitraglieri sparano (evento sparoMitr, colpi `mitr`), le armi del muso NO, lo Zero cade e costano cartucce', b25.mitr > 5 && b25.avanti === 0 && b25.colpiMitr > 0 && b25.kill >= 0 && b25.s.cartucce < 480 && b25.s.mitrUso > 5, `mitr ${b25.mitr} avanti ${b25.avanti} abbattuto a ${b25.kill} cartucce ${b25.s.cartucce}`);
  const spento = volo('b25', 'dietro', false);
  ok('mitraglieri: senza il tasto di fuoco i mitraglieri tacciono (il giocatore li attiva, Davide)', spento.mitr === 0 && spento.avanti === 0 && spento.s.cartucce === 480 && spento.kill < 0);
  const fronte = volo('b25', 'davanti', true);
  ok('mitraglieri: uno Zero davanti al muso del B-25 NON viene colpito da nessuno (il settore: dal muso un bombardiere è indifeso) e il fuoco non parte in avanti', fronte.mitr === 0 && fronte.avanti === 0 && fronte.kill < 0, `mitr ${fronte.mitr} avanti ${fronte.avanti}`);
  const vuoto = volo('b25', 'dietro', true, 0);
  ok('mitraglieri: a cartucce finite (winchester) tacciono anche loro', vuoto.mitr === 0 && vuoto.kill < 0);
  const g = volo('g3m', 'dietro', true), tb = volo('tbf', 'dietro', true), sb = volo('sbd', 'dietro', true), p = volo('p51', 'dietro', true), c = volo('c47', 'dietro', true);
  ok('mitraglieri: anche il G4M spara dai suoi posti senza armi in avanti, il TBF e l\'SBD sparano in avanti E col mitragliere', g.mitr > 5 && g.avanti === 0 && tb.mitr > 0 && tb.avanti > 0 && sb.mitr > 0 && sb.avanti > 0, `g3m ${g.mitr}/${g.avanti} tbf ${tb.mitr}/${tb.avanti} sbd ${sb.mitr}/${sb.avanti}`);
  ok('mitraglieri: controprova, il P-51D e il C-47 non hanno mitraglieri (sparano come prima in avanti, nessun colpo `mitr`)', p.mitr === 0 && p.avanti > 0 && c.mitr === 0 && c.avanti > 0 && !p.s.mitrUso && !c.s.mitrUso);
  const b25bis = volo('b25', 'dietro', true);
  ok('mitraglieri: due voli uguali danno la stessa impronta (deterministici) e il fuoco dei mitraglieri entra nell\'impronta', b25.impronta === b25bis.impronta && b25.impronta !== spento.impronta);

  // il computer: un bombardiere nemico (G4M, il modello `g3m` della battaglia) con un caccia americano alle spalle, davanti, sopra, sotto
  const IA = (modello, squadra, rel, opz = {}) => {
    const s = nuovaPartita(1, 'dogfight'); s.stormo.length = 0; s.zeri.length = 0; s.passo = 1000;
    const a = nuovoAereo(s, squadra, MODELLI_BATTAGLIA.indexOf(modello), 1, 0, 800, 0, 0, -1);
    Object.assign(a, opz.a || {}); s.stormo.push(a);
    const nem = squadra === GIAPPONE ? USA : GIAPPONE;
    let b;
    if (opz.zero) {
      b = { x: rel[0], y: 800 + rel[1], z: rel[2], fx: 0, fy: 0, fz: -1, vel: 70, vivo: 1, salute: 100, saluteMax: 100, scudo: 0, scudoMax: 0, squadra: GIAPPONE, id: 901 };
      s.zeri.push(b);
    } else { b = nuovoAereo(s, nem, 4, 0, rel[0], 800 + rel[1], rel[2], 0, -1); s.stormo.push(b); }
    const raffiche = [];
    for (let i = 0; i < 600; i++) { s.passo++; s.lampi.length = 0; mitraglieriIA(s, a); for (const l of s.lampi) if (l.tipo === 'raffica') raffiche.push(l); }
    return { a, b, raffiche, s };
  };
  const dietro = IA('g3m', GIAPPONE, [0, 0, 220]), davantiG = IA('g3m', GIAPPONE, [0, 0, -220]), sopraG = IA('g3m', GIAPPONE, [0, 160, 40]), sottoG = IA('g3m', GIAPPONE, [0, -160, 40]);
  ok('mitraglieri del computer: il G4M nemico spara al caccia americano alle spalle dalla coda e dal dorso (i lampi partono dai posti, dietro il centro, verso il caccia), a probabilità lo colpisce',
    dietro.raffiche.length >= 10 && dietro.raffiche.every(l => l.sq === GIAPPONE && l.bocca === 1 && l.z > 0 && l.fz > 0.9) && dietro.b.salute < dietro.b.saluteMax, `${dietro.raffiche.length} raffiche, salute ${dietro.b.salute}`);
  ok('mitraglieri del computer: davanti al muso e sotto il ventre il G4M non ha armi (nessuna raffica), sopra la torretta dorsale sì', davantiG.raffiche.length === 0 && sottoG.raffiche.length === 0 && sopraG.raffiche.length >= 5 && sopraG.raffiche.every(l => l.y > 800 + 1));
  const b17 = IA('b17', USA, [0, 0, 220], { a: { contro: 1 } });
  const fortezzaSotto = IA('b17', USA, [0, -150, 40], { a: { contro: 1 } });
  ok('mitraglieri del computer: un B-17 amico spara allo Zero dietro di sé (coda) e sotto (sfera ventrale) e i lampi sono americani', b17.raffiche.length >= 5 && b17.raffiche.every(l => l.sq === USA) && fortezzaSotto.raffiche.length >= 5);
  const di = IA('b17', USA, [0, 0, 220], { a: { sorvolo: 1, contro: 1 } });
  ok('mitraglieri del computer: i B-17 di passaggio nel Dogfight non combattono e un bombardiere a terra non spara', di.raffiche.length === 0 && IA('g3m', GIAPPONE, [0, 0, 220], { a: { cv: { terra: 1 } } }).raffiche.length === 0);
  const greg = IA('tbf', USA, [0, 0, 220], { zero: true, a: { gregario: 1 } });
  ok('mitraglieri del computer: un gregario TBF spara agli Zero (anche quelli di nemici.js) che gli stanno alle spalle e li colpisce', greg.raffiche.length >= 5 && greg.b.salute < greg.b.saluteMax && greg.raffiche.every(l => l.sq === USA && l.z > 0), `${greg.raffiche.length} raffiche, salute ${greg.b.salute}`);
  const caccia = IA('p51', USA, [0, 0, 220], { zero: true, a: { gregario: 1 } });
  ok('mitraglieri del computer: controprova, un gregario P-51 (caccia) non ha posti e non spara da qui', caccia.raffiche.length === 0);

  // i colpi veri dei bombardieri nemici contro il giocatore partono dal posto che lo copre (non dal centro) e non ci sono davanti al muso
  const contro = rel => {
    const s = nuovaPartita(1, 'dogfight'); s.stormo.length = 0; s.zeri.length = 0; s.passo = 1000; s.fermoFino = 0;
    const a = nuovoAereo(s, GIAPPONE, MODELLI_BATTAGLIA.indexOf('g3m'), 1, 0, 800, 0, 0, -1); s.stormo.push(a);
    s.pos = [rel[0], 800 + rel[1], rel[2]]; s.dir = [0, 0, -1]; s.vel = 70;
    let primo = null;
    for (let i = 0; i < 400; i++) { s.passo++; mitraglieri(s, a); if (!primo && s.colpiNemici.length) primo = { ...s.colpiNemici[0] }; }
    return { primo, n: s.colpiNemici.length };
  };
  const cD = contro([0, 0, 250]), cF = contro([0, 0, -250]);
  ok('mitraglieri del computer: contro il giocatore alle spalle i colpi veri partono dalla coda del G4M (z oltre 5 m dal centro, `tipo` 0) e dal muso nessuno spara', !!cD.primo && cD.primo.z > 5 && cD.primo.tipo === 0 && cF.n === 0, cD.primo ? `parte da z ${cD.primo.z.toFixed(1)}` : 'nessun colpo');

  // (18/12, unito alla difesa dei bombardieri 16/12) fuoco incrociato: i posti di un'incursione sparano all'attaccante della formazione anche un po' oltre la
  // loro portata (480 m, `difesa.portataAiuto` 650 m), un bombardiere che non è in formazione no; e i colpi veri da dietro e a pari quota fanno più male
  const incrocio = incursione => {
    const s = nuovaPartita(1, 'dogfight'); s.stormo.length = 0; s.zeri.length = 0; s.passo = 1000; s.fermoFino = 1e9;
    const a = nuovoAereo(s, GIAPPONE, MODELLI_BATTAGLIA.indexOf('g3m'), 1, 0, 800, 0, 0, -1); if (incursione) a.incursione = 1; s.stormo.push(a);
    s.stormo.push(nuovoAereo(s, USA, 4, 0, 0, 800, 580, 0, -1));
    let raffiche = 0;
    for (let i = 0; i < 300; i++) { s.passo++; s.lampi.length = 0; mitraglieriIA(s, a); raffiche += s.lampi.filter(l => l.tipo === 'raffica').length; }
    return raffiche;
  };
  ok('mitraglieri del computer: fuoco incrociato, a 580 m (oltre i 480 m del posto) spara solo il bombardiere dell\'incursione, quello fuori formazione no', incrocio(true) >= 5 && incrocio(false) === 0, `${incrocio(true)} / ${incrocio(false)} raffiche`);
  const dannoDa = rel => {
    const s = nuovaPartita(1, 'dogfight'); s.stormo.length = 0; s.zeri.length = 0; s.passo = 1000; s.fermoFino = 0;
    const a = nuovoAereo(s, GIAPPONE, MODELLI_BATTAGLIA.indexOf('g3m'), 1, 0, 800, 0, 0, -1); s.stormo.push(a);
    s.pos = [rel[0], 800 + rel[1], rel[2]]; s.dir = [0, 0, -1]; s.vel = 70;
    for (let i = 0; i < 400 && !s.colpiNemici.length; i++) { s.passo++; mitraglieri(s, a); }
    return s.colpiNemici.length ? s.colpiNemici[0].danno : 0;
  };
  const dBasso = dannoDa([0, 0, 250]), dAlto = dannoDa([0, 120, 250]);
  ok('mitraglieri del computer: da dietro e a pari quota i colpi veri fanno più danno (angoli di tiro della difesa), dall\'alto meno', dBasso > 0 && dAlto > 0 && dBasso > dAlto * 1.5, `pari quota ${dBasso}, dall'alto ${dAlto}`);

  // la grafica e il suono ci sono: il colpo di un mitragliere si disegna dal suo posto (non dalle bocche delle ali), il suono e la vibrazione leggono l'evento
  const scena = leggi('src/scena.js'), main = leggi('src/main.js'), audio = leggi('src/audio/gioco.js');
  ok('mitraglieri: la scena disegna i colpi `mitr` dal posto, in linea retta, con un lampo alla canna (non dalle bocche del muso); main.js e l\'audio gestiscono sparoMitr',
    /const mit = c\.mitr > 0/.test(scena) && /effetti\.bocca\(hx, hy, hz\)/.test(scena) && /e === 'sparoMitr'/.test(main) && /case 'sparoMitr'/.test(audio) && !/scena\.sparo\(k\)[\s\S]{0,40}sparoMitr/.test(main));
} catch (e) { ok('blocco 45: mitraglieri dei bombardieri' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 46. IL POSTO DI MITRAGLIERE (18/12, Davide: «nei bombardieri per sparare prevedi la possibilità di cambiare visuale ed essere uno dei mitraglieri, di volta in volta le diverse mitragliatrici,
//     e sparare ai nemici da lì»). Dalla visuale MITRAGLIERE (il pulsante VIEW, V/C, H, L3) si siede a un posto: lo stick mira la canna dentro il suo settore, il fuoco spara solo da lì,
//     l'aereo vola dritto da solo e gli altri posti tacciono. Il posto è nel comando (3 bit di `b` dal bit 15), quindi nella registrazione (sim/mitraglieri.js, regole 126).
try {
  const { POSTI, postoDelComando, POSTO_BIT } = await import(new URL('../src/sim/mitraglieri.js', import.meta.url).href);
  const { nuovaPartita, passo, TASTO, improntaStato } = await import(new URL('../src/sim/volo.js', import.meta.url).href);
  const { NEMICI } = await import(new URL('../src/sim/nemici.js', import.meta.url).href);
  const { GIAPPONE } = await import(new URL('../src/squadre.js', import.meta.url).href);
  const { nuovoRegistro, annota, lettore } = await import(new URL('../src/registro.js', import.meta.url).href);
  const B = k => k << POSTO_BIT;
  const rQ = (q, v) => { const [w, x, y, z] = q, [vx, vy, vz] = v, tx = 2 * (y * vz - z * vy), ty = 2 * (z * vx - x * vz), tz = 2 * (x * vy - y * vx); return [vx + w * tx + (y * tz - z * ty), vy + w * ty + (z * tx - x * tz), vz + w * tz + (x * ty - y * tx)]; };
  const nuova = (aereo, dietro) => {   // un Zero docile a 250 m dietro (e 20 m sopra) il giocatore, o nessuno
    const s = nuovaPartita(3, 'dogfight', { aereo });
    s.zeri.length = 0; s.zeriTotali = 0; s.stormo.length = 0; s.invulnerabileFino = 1e9; s.passo = 600;
    s.cartucce = 480;   // (127) nel Dogfight i colpi sono infiniti (−1): il conto si accende a mano per provare il costo dei mitraglieri
    if (dietro) {
      const d = s.dir;
      s.zeri.push({ x: s.pos[0] - d[0] * 250, y: s.pos[1] + 20, z: s.pos[2] - d[2] * 250, ox: 0, oy: 0, oz: 0, fx: d[0], fy: d[1], fz: d[2], vel: s.vel * 0.98, bancata: 0, giro: 0, giroDa: -1000, stato: 0, timer: 0,
        salute: NEMICI.saluteZero, saluteMax: NEMICI.saluteZero, scudo: NEMICI.scudoZero, scudoMax: NEMICI.scudoZero, vivo: 1, colpitoAl: -1, abbattutoAl: -1, prossimoColpo: 0, raffica: 0, lato: 1, id: 900, fuori: 0, fuggito: 0, squadra: GIAPPONE, docile: 1, quota: s.pos[1] + 20 });
      s.zeriTotali = 1;
    }
    return s;
  };
  // il numero del posto nel comando: solo dove l'aereo ha i posti e il numero c'è
  ok('posto di mitragliere: il numero sta nei bit 15-17 di `b` e vale solo sugli aerei con i posti (P-51D, C-47: 0; B-25 con 4 posti: 5 non c\'è)',
    postoDelComando({ aereo: 'b25' }, { b: B(2) | TASTO.FUOCO }) === 2 && postoDelComando({ aereo: 'p51' }, { b: B(1) }) === 0 && postoDelComando({ aereo: 'c47' }, { b: B(1) }) === 0 && postoDelComando({ aereo: 'b25' }, { b: B(5) }) === 0 && postoDelComando({ aereo: 'sbd' }, { b: B(1) }) === 1 && postoDelComando({ aereo: 'sbd' }, { b: B(2) }) === 0);
  // la registrazione porta il posto e lo rilegge uguale
  const reg = nuovoRegistro(3); annota(reg, { sx: 5, sy: -5, b: B(3) | TASTO.FUOCO }); annota(reg, { sx: 0, sy: 0, b: 0 });
  const lg = lettore(reg), c1 = lg(), c2 = lg();
  ok('posto di mitragliere: la registrazione dei comandi conserva il posto (b con i bit alti, riletto uguale)', c1.b === (B(3) | TASTO.FUOCO) && c2.b === 0 && postoDelComando({ aereo: 'b25' }, c1) === 3);
  // il tiro dal posto di coda: i colpi sono tutti del posto 2, niente colpi in avanti, il nemico alle spalle cade
  const coda = nuova('b25', true);
  let mitr = 0, avanti = 0, kill = -1, altri = 0;
  for (let i = 0; i < 480; i++) {
    coda.eventi.length = 0; passo(coda, { sx: 0, sy: 0, b: TASTO.FUOCO | B(2) });
    for (const e of coda.eventi) { if (e === 'sparoMitr') mitr++; if (e === 'sparo') avanti++; }
    altri += coda.colpi.filter(c => c.mitr && c.mitr !== 2).length;
    if (kill < 0 && coda.abbattuti > 0) kill = i;
  }
  ok('posto di mitragliere: seduto in coda (B-25, posto 2) col fuoco, spara solo la coda (colpi `mitr` 2, nessun altro posto, nessun colpo in avanti) e lo Zero alle spalle cade',
    mitr > 20 && avanti === 0 && altri === 0 && kill >= 0 && coda.cartucce < 480, `sparoMitr ${mitr} avanti ${avanti} altri ${altri} kill ${kill}`);
  ok('posto di mitragliere: lo stato dice dove si è seduti (s.posto 2, mira unitaria nel settore della coda)', coda.posto === 2 && Math.abs(Math.hypot(...coda.mitrAim) - 1) < 1e-9 && coda.mitrAim[2] > 0.9);
  // senza il fuoco e senza fuoco automatico: silenzio, anche con lo Zero nel mirino
  const quieto = nuova('b25', true);
  for (let i = 0; i < 180; i++) passo(quieto, { sx: 0, sy: 0, b: B(2) });
  ok('posto di mitragliere: seduti ma senza fuoco non si spara (nemmeno con lo Zero nel mirino) e il mirino sa che c\'è un nemico (mitrBers > 0)', !quieto.mitrUso && quieto.cartucce === 480 && quieto.mitrBers > 100);
  // il fuoco automatico dell'opzione spara da solo solo con un nemico vicino alla mira
  const a1 = nuova('b25', true), a2 = nuova('b25', false);
  let n1 = 0, n2 = 0;
  for (let i = 0; i < 120; i++) { a1.eventi.length = 0; a2.eventi.length = 0; passo(a1, { sx: 0, sy: 0, b: TASTO.AUTOFUOCO | B(2) }); passo(a2, { sx: 0, sy: 0, b: TASTO.AUTOFUOCO | B(2) }); n1 += a1.eventi.filter(e => e === 'sparoMitr').length; n2 += a2.eventi.filter(e => e === 'sparoMitr').length; }
  ok('posto di mitragliere: col fuoco automatico spara da solo se c\'è un nemico vicino alla mira, a cielo vuoto no', n1 > 10 && n2 === 0, `con nemico ${n1}, senza ${n2}`);
  // lo stick muove la mira, non l'aereo; dentro il settore; lo stesso stick da pilota gira l'aereo
  const m = nuova('b25', false), pil = nuova('b25', false), d0 = [...m.dir];
  for (let i = 0; i < 300; i++) { passo(m, { sx: 100, sy: 70, b: B(2) }); passo(pil, { sx: 100, sy: 70, b: 0 }); }
  const P2 = POSTI.b25[1], A = m.mitrAim, dentro = A[0] * P2.asse[0] + A[1] * P2.asse[1] + A[2] * P2.asse[2];
  const dd = v => v[0] * d0[0] + v[1] * d0[1] + v[2] * d0[2];
  ok('posto di mitragliere: lo stick muove la mira (a destra guardando indietro è −x), che resta unitaria e dentro il cono del posto; l\'aereo non vira (da pilota lo stesso stick sì)',
    A[0] < -0.2 && Math.abs(Math.hypot(...A) - 1) < 1e-9 && dentro >= P2.cos - 1e-9 && dd(m.dir) > 0.99999 && dd(pil.dir) < 0.9, `mira ${A.map(v => v.toFixed(2))} dentro ${dentro.toFixed(3)} dritto ${dd(m.dir).toFixed(5)} pilota ${dd(pil.dir).toFixed(3)}`);
  // verso l'alto non si arriva mai allo zenit (il «sopra» della camera resterebbe indefinito) e niente NaN
  const su = nuova('b25', false);
  for (let i = 0; i < 600; i++) passo(su, { sx: 0, sy: 100, b: B(1) });
  ok('posto di mitragliere: la torretta dorsale alzata al massimo non raggiunge lo zenit (|y| ≤ 0,995) e i numeri restano finiti', Math.abs(su.mitrAim[1]) <= 0.995 + 1e-12 && su.mitrAim.every(Number.isFinite));
  // senza bersaglio il colpo parte lungo la mira (relativa all'aereo): è quello che si vede dalla camera
  const lib = nuova('b25', false);
  passo(lib, { sx: 0, sy: 0, b: B(3) }); passo(lib, { sx: 0, sy: 0, b: TASTO.FUOCO | B(3) });
  const cc = lib.colpi.find(c => c.mitr === 3), vc = lib.P.velColpo;
  const rel = cc ? [(cc.vx - lib.dir[0] * lib.vel) / vc, (cc.vy - lib.dir[1] * lib.vel) / vc, (cc.vz - lib.dir[2] * lib.vel) / vc] : [0, 0, 0], aw = rQ(lib.q, lib.mitrAim);
  ok('posto di mitragliere: senza bersaglio il colpo parte dalla canna del posto lungo la mira (a meno della dispersione)', !!cc && rel[0] * aw[0] + rel[1] * aw[1] + rel[2] * aw[2] > 0.99, `coseno ${(rel[0] * aw[0] + rel[1] * aw[1] + rel[2] * aw[2]).toFixed(4)}`);
  // il resto del volo: stesso volo uguale impronta, il posto cambia l'impronta (ma solo da quando si usa)
  const i1 = nuova('b25', true), i2 = nuova('b25', true), i3 = nuova('b25', true);
  for (let i = 0; i < 200; i++) { passo(i1, { sx: 10, sy: 0, b: TASTO.FUOCO | B(2) }); passo(i2, { sx: 10, sy: 0, b: TASTO.FUOCO | B(2) }); passo(i3, { sx: 10, sy: 0, b: TASTO.FUOCO }); }
  ok('posto di mitragliere: due voli uguali danno la stessa impronta; seduti o al comando è un\'altra', improntaStato(i1) === improntaStato(i2) && improntaStato(i1) !== improntaStato(i3));
  // controprova: il P-51D con i bit del posto vola e spara come sempre, senza stato di posto
  const p1 = nuova('p51', true), p2 = nuova('p51', true);
  for (let i = 0; i < 120; i++) { passo(p1, { sx: 20, sy: 0, b: TASTO.FUOCO | B(2) }); passo(p2, { sx: 20, sy: 0, b: TASTO.FUOCO }); }
  ok('posto di mitragliere: controprova, il P-51D ignora il posto (stessa impronta con o senza i bit, spara in avanti)', improntaStato(p1) === improntaStato(p2) && !p1.postoUsato && p1.spari > 5);
  // la grafica e i comandi: la camera sta al posto, il mirino ad anello, il pulsante VIEW passa ai posti, il posto entra nel comando, i testi sono tradotti
  const sc = leggi('src/scena.js'), mn = leggi('src/main.js'), hd = leggi('src/hud.js'), ix = leggi('index.html'), cs = leggi('src/stile.css');
  ok('posto di mitragliere: scena.js ha la visuale `mitragliere` (camera alla canna, lungo la mira) fuori da VISTE; hud.js il mirino ad anello; index.html e stile.css il nome del posto', /mitragliere: \{ titolo: 'GUNNER'/.test(sc) && /vv === VISTA\.mitragliere && !fermo && s\.posto > 0/.test(sc) && !/VISTE = \[[^\]]*mitragliere/.test(sc) && /function mirinoPosto/.test(hd) && /id="posto-mitr"/.test(ix) && /#posto-mitr\{/.test(cs));
  ok('posto di mitragliere: main.js mette i posti nel giro delle visuali (VIEW, V, C), H e L3 li passano, il numero entra nel comando e non si guarda dietro da seduti', /giroViste/.test(mn) && /cmd\.b \|= seggio << POSTO_BIT/.test(mn) && /e\.code === 'KeyH'/.test(mn) && /buttons\[10\]/.test(mn) && /!seggio && \(indietro\.tasto/.test(mn));
  // (18/12, regola di Davide «niente scritte a schermo, le informazioni via radio») il pulsante del posto porta solo il numero; il nome lo dice la radio, in sei lingue
  const ix2 = leggi('index.html'), mn2 = leggi('src/main.js'), rd2 = leggi('src/radio.js');
  ok('posto di mitragliere: il pulsante porta solo il numero (nessun nome sopra la scena) e il nome del posto lo dice la radio con la voce del posto',
    /<button[^>]*id="posto-mitr"[^>]*><b id="pm-n"><\/b><kbd class="pm-k">H<\/kbd><\/button>/.test(ix2) && !/pm-nome|pm-t\b/.test(ix2 + mn2) && /radio\.istruzione\('Guns up, Leader!', tempo, P\.nome\)/.test(mn2) && /const chiave = chi \+ '\|' \+ cosa/.test(rd2));
  const urlL = f => new URL('file://' + path.join(PAC, f)).href, mancaR = [];
  for (const l of ['it', 'es', 'fr', 'de', 'ja', 'pt']) { const d = (await import(urlL('src/lingua/' + l + '-radio.js'))).default; if (!String(d['Guns up, Leader!'] || '').trim()) mancaR.push(l); }
  ok('posto di mitragliere: la frase radio «Guns up, Leader!» ha la riga nelle sei lingue', mancaR.length === 0, mancaR.join(' '));
} catch (e) { ok('blocco 46: posto di mitragliere' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 44. NIENTE SCRITTE A SCHERMO SOPRA LA SCENA (18/12, Davide: «ti avevo già detto basta tutte ste scritte sovrascritte a schermo anche male: dai solo le
//     informazioni rilevanti per il gioco e falle via radio»). Sopra la scena c'erano cartelli che comparivano e sparivano (VIEW · COCKPIT, LOOK BACK,
//     MUSIC ON, i consigli del primo volo, il cartello di rientro, l'etichetta sulla corazzata, il nome sugli anelli della radio). Ora restano i
//     contatori, gli strumenti, le barre, i pulsanti, la minimappa e i numeri (distanze) accanto a frecce e anelli (la freccia di bordo porta anche il tipo, voce IN: ZERO, BOMBER…); il resto lo dice la radio di bordo
//     (radio.js, `istruzione` per consigli e avvisi dei comandi). Il controllo qui sotto ferma la build se in index.html, sopra la scena, compare un
//     elemento che non è nell'elenco: un cartello nuovo va fatto dire dalla radio; se è uno strumento vero, lo si aggiunge all'elenco dicendo perché.
try {
  const ht = leggi('index.html'), mn = leggi('src/main.js'), css = leggi('src/stile.css') + leggi('src/stile-40.css'), cs = leggi('src/consigli.js'), hd = leggi('src/hud.js'), rd = leggi('src/radio.js');
  const idDi = x => [...x.matchAll(/ id="([^"]+)"/g)].map(m => m[1]);
  const a = ht.indexOf('<div id="hud"'), b = ht.indexOf('<div id="stick"'), c = ht.indexOf('<!-- menu, pausa e fine volo');
  // contatori, strumenti, barre, pulsanti, minimappa, chat della radio e il cartello della scuola di volo (la lezione stessa, non un avviso)
  const PERMESSI_HUD = ['hud', 'strumenti', 'riga-zeri', 'h-zeri', 'riga-m1', 'h-m1', 'h-m1-n', 'riga-m2', 'h-m2', 'h-m2-n', 'riga-terra', 'h-terra', 'h-tempo', 'armi', 'salute', 'h-salute',
    'carico', 'h-cb', 'h-cg', 'h-cr', 'carburante', 'h-fuel-n', 'h-fuel', 'h-ammo-n', 'h-ammo-b', 'h-ammo', 'visuale', 'musica', 'pausa', 'colpito', 'scuola-segno', 'radio', 'debug',
    'posto-mitr', 'pm-n'];   // posto-mitr (e pm-n, il suo numero): un PULSANTE col solo numero del posto di mitragliere (2/4), come VIEW; il nome della canna lo dice la radio (voce del posto, «Guns up, Leader!»)
  const PERMESSI_TASTI = ['stick', 'pomello', 'pulsanti', 't-fuoco', 't-turbo', 't-freno', 't-manovra', 't-carrello', 't-ordini', 't-bomba', 't-grappolo', 't-razzi', 't-vista', 't-dietro'];
  ok('niente scritte a schermo: in volo l\'HUD ha solo contatori, strumenti, barre, pulsanti, radio e cartello della scuola', a > 0 && b > a && idDi(ht.slice(a, b)).every(i => PERMESSI_HUD.includes(i)), idDi(ht.slice(a, b)).filter(i => !PERMESSI_HUD.includes(i)).join(', '));
  ok('niente scritte a schermo: i pulsanti a schermo sono quelli noti (nessun cartello tra i tasti)', b > 0 && c > b && idDi(ht.slice(b, c)).every(i => PERMESSI_TASTI.includes(i)), idDi(ht.slice(b, c)).filter(i => !PERMESSI_TASTI.includes(i)).join(', '));
  const TOLTI = ['messaggio', 'consiglio', 'rtb', 'marca-obiettivo', 'avviso', 'ruota'];
  ok('niente scritte a schermo: messaggio, consiglio, cartello di rientro, etichetta dell\'obiettivo e avviso non esistono più (pagina, stile, main.js)',
    TOLTI.every(i => !ht.includes(`id="${i}"`) && !new RegExp(`#${i}[\\s{.,:\\[]`).test(css) && !mn.includes(`$('${i}')`) && !mn.includes(`getElementById('${i}')`)));
  ok('niente scritte a schermo: main.js non ha più messaggio(), messaggioVista() né la coda dei messaggi', !/function (messaggio|messaggioVista|scriviMessaggio)\b/.test(mn) && !/\bmessaggio(Vista)?\(/.test(mn) && !/hud\.messaggio/.test(mn));
  ok('niente scritte a schermo: i nomi sugli anelli dei segnali radio non si disegnano più (resta la distanza)', /const testo = distTesto\(dist\);/.test(hd) && !/trad\(q\.testo\)/.test(hd));
  ok('niente scritte a schermo: la scritta della freccia di bordo (tipo e distanza) non finisce sulla chat della radio (telefono di lato: la copriva, ora che la radio dice anche i consigli)', /function triangolo[\s\S]*?const zc = zonaChat\(w, h\)[\s\S]*?tx = mancino \? c0 - 8 - wTot \/ 2 : c1x \+ 8 \+ wTot \/ 2/.test(hd));
  ok('niente scritte a schermo: la radio ha istruzione() e la usano i consigli, «il mouse non si blocca» e lo schermo intero', /function istruzione\(/.test(rd) && /istruzione,/.test(rd) && /creaConsigli\(\{ di: frase => radio\.istruzione\(frase, tempo\)/.test(mn) && /radio\.istruzione\('Leader, the mouse won\\'t lock/.test(mn) && /radio\.istruzione\('Full screen is not available here/.test(mn));
  // le frasi nuove: ognuna in tutte le lingue (la build di controlla-lingua guarda anche questo, ma qui si dice cosa protegge)
  const { creaConsigli, FRASI_CONSIGLI } = await import(path.join(PAC, 'src/consigli.js'));
  const { DIZIONARI } = await import(path.join(PAC, 'src/lingua/dizionari.js'));
  const ALTRE = ["Leader, turn your phone sideways for a wider view.", "Leader, the mouse won't lock. Aim with the pointer, the keyboard works too.", 'Full screen is not available here. Tap Share, then Add to Home Screen.', 'Kirishima is hit hard. Half her armor is gone!', "Kirishima is breaking up! One more pass and she's finished!"];
  for (const l of ['it', 'es', 'fr', 'de', 'ja', 'pt']) {
    const chiavi = new Set(DIZIONARI[l].flatMap(d => Object.keys(d)));
    const mancano = [...FRASI_CONSIGLI, ...ALTRE].filter(f => !chiavi.has(f));
    ok(`niente scritte a schermo: le ${FRASI_CONSIGLI.length + ALTRE.length} frasi dette in radio hanno la riga in ${l}`, mancano.length === 0, mancano.slice(0, 2).join(' | '));
  }
  // i consigli «a macchina»: la radio dice una frase alla volta, e la stessa non si ripete a ogni fotogramma
  const dette = [], visti = [];
  const cons = creaConsigli({ di: f => dette.push(f), dispositivo: () => 'tocco', voli: () => 0, visti: () => visti, ricorda: id => visti.push(id) });
  const st = { zeri: [{ vivo: true, x: 0, y: 0, z: 3000, id: 0 }], abbattuti: 0, pos: [0, 0, 0], dir: [1, 0, 0], scuola: false, ord: null, carb: -1, carrello: 0, rulla: 0, terreno: { piste: [] }, aTerra: [], mezzi: [] };
  const passo = (sec, sx = 0) => { for (let i = 0; i < Math.round(sec * 30); i++) cons.aggiorna(st, { sx, sy: 0, b: 0 }, 1 / 30, true); };
  passo(6);
  ok('consigli: fermi per 6 s la radio dice UNA frase sullo sterzo (non una a fotogramma)', dette.length === 1 && /steer/.test(dette[0]) && /^Leader, /.test(dette[0]), JSON.stringify(dette));
  passo(1.5, 100);
  ok('consigli: dopo aver sterzato la radio indica il nemico («Turn toward the red marker»), una volta', dette.length === 2 && /red marker/.test(dette[1]), JSON.stringify(dette));
  st.dir = [0, 0, 1]; st.zeri[0].z = 1000; passo(2);
  ok('consigli: col nemico nell\'anello la radio dice di tenere premuto il fuoco', dette.length === 3 && /Hold FIRE/.test(dette[2]), JSON.stringify(dette));
  for (let k = 0; k < 6; k++) { st.dir = [1, 0, 0]; passo(0.5); st.dir = [0, 0, 1]; passo(0.5); }   // il bersaglio entra ed esce dall'anello per 6 s
  ok('consigli: se il nemico entra ed esce dall\'anello la frase non si ripete prima di 20 s', dette.length <= 4, JSON.stringify(dette));
  st.abbattuti = 1; passo(1);
  ok('consigli: al primo abbattimento la radio dice di finire gli altri, e ogni frase detta è una di quelle tradotte', /finish the rest/.test(dette[dette.length - 1]) && dette.every(f => FRASI_CONSIGLI.includes(f)), JSON.stringify(dette.slice(-2)));
} catch (e) { ok('blocco 44: niente scritte a schermo' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 46. FUMO, ARIA E ACQUA ALZATA (18/12, Davide: «Fai ripartire tutto ciò che è fermo»; rientrano dal 16-17/12): il vento sull'aria (alisei senza vento di partita,
//     fermo nel trailer), le colonne di fumo a nastro che si piegano col vento (al più 10 incendi, le navi con fiamme più alte, i depositi), l'aria che trema sopra
//     scoppi e fuochi (schermo.calore), le scie di condensa alte dei bombardieri (e del giocatore da 1900 m) e le scie delle ali da 5 g, la colonna d'acqua del
//     siluro nella fiancata. Il vero effetti.js gira in Node e si leggono i vertici dei nastri: strumenti/prova-fx-aria.mjs. Sbarco e Mk 13 restano fuori (Meshy).
try {
  const { controllaAria } = await import(new URL('file://' + path.join(PAC, 'strumenti/prova-fx-aria.mjs')).href);
  const r = await controllaAria();
  for (const c of r.tutti) ok(c.nome, c.si, c.d);
} catch (e) { ok('blocco 46: fumo, aria e acqua alzata' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 47. IL VENTO VERO E LA PORTAEREI CONTROVENTO (16/12, rientra 18/12, voce PO, regole 131): ogni partita ha il suo vento (deriva in volo, velocità rispetto all'aria sulle ali, la nave
//     si mette controvento quando chi gioca è vicino), il fumo ne è portato e la carta tattica grande ne mostra la freccia e i km/h. La fisica la prova `prova-portaerei.mjs` (nella
//     build); qui si controlla che i pezzi siano collegati e che la scritta sul canvas abbia la riga nelle sei lingue (una frase senza riga uscirebbe in inglese).
try {
  const url = f => new URL('file://' + path.join(PAC, f)).href;
  const mondo = leggi('src/sim/mondo.js'), volo = leggi('src/sim/volo.js'), eff = leggi('src/grafica/effetti.js'), scena = leggi('src/scena.js'), hud = leggi('src/hud.js'), pk = leggi('../../../package.json');
  ok('vento: ventoDi(seme) e la rotta della portaerei come stato di partita (avanzaNave, naveIniziale), non più una funzione del tempo', /export function ventoDi\(seme\)/.test(mondo) && /export function avanzaNave\(/.test(mondo) && /export const naveIniziale/.test(mondo) && !/export function muoviPortaerei/.test(mondo));
  ok('vento: la nave si mette controvento da 10 km e in finale (entro 4 km) tiene la rotta', /dG < 10000/.test(mondo) && /dG < 4000/.test(mondo));
  ok('vento: l\'aereo è portato dal vento in volo, le ali sentono la velocità rispetto all\'aria e la scuola è senza vento', /\(s\.dir\[0\] \* s\.vel \+ s\.vento\.vx\)/.test(volo) && /vA = Math\.max\(0, v \+ testa\)/.test(volo) && /lezione \? \{ vx: 0, vz: 0, forza: 0 \} : ventoDi\(seme\)/.test(volo));
  ok('vento: il fumo ne è portato (VENTO_ARIA, impostato da scena.js a ogni fotogramma)', /export const VENTO_ARIA/.test(eff) && /VENTO_ARIA\.x = s\.vento\.vx/.test(scena));
  ok('vento: la carta tattica grande mostra la freccia e i km/h (hud.js, chiave tradotta)', /legendaMappa\(s, mx, my, r, F\)/.test(hud) && /trad\(`WIND \$\{kmh\} KM\/H`\)/.test(hud));
  ok('vento: prova-portaerei.mjs è nella catena di build', pk.includes('strumenti/prova-portaerei.mjs'));
  const manca = [];
  for (const l of ['it', 'es', 'fr', 'de', 'ja', 'pt']) {
    const tutte = {};
    for (const f of fs.readdirSync(path.join(PAC, 'src/lingua')).filter(f => f.startsWith(l + '-'))) Object.assign(tutte, (await import(url('src/lingua/' + f))).default);
    if (!String(tutte['WIND {} KM/H'] || '').includes('{}')) manca.push(l);
  }
  ok('vento: la scritta «WIND {} KM/H» ha la riga con il pezzo variabile nelle sei lingue', manca.length === 0, manca.join(' '));
} catch (e) { ok('blocco 47: vento e portaerei controvento' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 48. LA PORTAEREI GIAPPONESE PER CHI VOLA COL GIAPPONE (16/12, rientra 18/12, voce PO parte 2, regole 129): chi pilota un aereo giapponese parte e appontaggio dalla portaerei
//     giapponese (ponte piano ±16 m, isola a sinistra, nessuna catapulta); la scelta si fa a ogni partita dall'aereo. La fisica del ponte la prova `prova-portaerei.mjs` (sezione 7,
//     nella build), le posizioni sul ponte `prova-mondo3d.mjs`; qui i collegamenti: sim, luci, aerei fermi, scorta e niente personale in codice sul ponte giapponese.
try {
  const mondo = leggi('src/sim/mondo.js'), volo = leggi('src/sim/volo.js'), lso = leggi('src/grafica/lso.js'), n3d = leggi('src/nemici3d.js'), vp = leggi('src/grafica/vita-ponte.js');
  ok('ponte giapponese: vestiPortaerei(giapponese(aereo)) prima di creaMondo, a ogni nuova partita', /export function vestiPortaerei\(giap\)/.test(mondo) && /vestiPortaerei\(giapponese\(opzioni\.aereo\)\);[^\n]*\n\s*const terreno = creaMondo\(seme\)/.test(volo));
  ok('ponte giapponese: senza catapulta (senzaCata: la pista lo dice, passoRulla non lancia, il segnalatore della catapulta non si disegna)', /senzaCata: 1/.test(mondo) && /!pista\.senzaCata && !s\.cata && turbo/.test(volo) && /PORTAEREI\.senzaCata\) \{ cataOn = false/.test(lso));
  ok('ponte giapponese: le luci di poppa e dell\'isola seguono PORTAEREI.scafo e PORTAEREI.isola (anche quelle americane, prima a X 26 nel vuoto)', /luce\(-S\.semi \+ 2, S\.poppa/.test(lso) && /luce\(iX, \(I\.z0 \+ I\.z1\) \/ 2, Q \+ alta/.test(lso) && !/luce\(26, 20/.test(lso));
  ok('ponte giapponese: il modello della base (baseNave), gli aerei fermi e la scorta si scelgono dall\'aereo (portaereiGiap, Zero fermi, Trento e Fubuki)', /const baseNave = \(\) => flotta\[giap \? 'portaereiGiap' : 'portaerei'\]/.test(n3d) && /giap \? SUL_PONTE_GIAP : SUL_PONTE/.test(n3d) && /nm0 === 'indianapolis' \? 'trento' : 'fubuki'/.test(n3d) && /export const SUL_PONTE_GIAP/.test(vp));
  ok('ponte giapponese: il personale e l\'ascensore (disegnati sul ponte americano) non si mettono sul ponte giapponese', /vitaPonte = giap \? null : creaVitaPonte\(/.test(n3d));
  ok('ponte giapponese: schiuma e scia della base usano lo scafo del modello giusto', !/flotta\.portaerei\.userData\.scafo/.test(n3d) && /baseNave\(\)\.userData\.scafo/.test(n3d));
} catch (e) { ok('blocco 48: portaerei giapponese' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 49. LA FRECCIA DICE IL TIPO VERO ANCHE DAL LATO GIAPPONESE (16/12, rientra 18/12, voce IN completata): chi vola un aereo giapponese vede nemici americani (Corsair, Mustang, B-17...):
//     la freccia dell'HUD non può dire ZERO (e il contatore YANKEES). Il nome viene dal modello con cui il nemico è disegnato (nemici3d.js `tipoNemico`, via scena.js).
try {
  const n3d = leggi('src/nemici3d.js'), scena = leggi('src/scena.js'), main = leggi('src/main.js');
  ok('freccia: il tipo vero (CORSAIR, MUSTANG, B-17...) viene dal modello con cui il nemico è disegnato (tipoNemico di nemici3d.js, passato da scena.js)', /const tipoNemico = a => NOMI_TIPO\[VOLO\[indiceVolo\(a\)\]\] \|\| ''/.test(n3d) && /tipoNemico: a => nemici\.tipoNemico\(a\)/.test(scena));
  ok('freccia: solo dal lato giapponese main.js usa il tipo vero (dal lato americano restano ZERO, BOMBER...)', /tipoV = giapponese\(s\.aereo\) && scena\.tipoNemico \? scena\.tipoNemico\(t\) \|\| tipo : tipo/.test(main));
  // ogni modello che un nemico può avere dal lato giapponese ha il suo nome (f4u, p51, p47, p38, tbf, sbd, b25, b17, f6f)
  const nomi = n3d.match(/const NOMI_TIPO = \{([^}]*)\}/)?.[1] || '';
  const mancano = ['f4u', 'p51', 'p47', 'p38', 'tbf', 'sbd', 'b25', 'b17', 'f6f'].filter(m => !new RegExp(`\\b${m}:`).test(nomi));
  ok('freccia: i nove aerei americani che il Giappone incontra hanno il nome del tipo', mancano.length === 0, mancano.join(' '));
} catch (e) { ok('blocco 49: freccia con il tipo vero' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 50. IL MARE MOSSO SULLA PORTAEREI (16/12, rientra 18/12, voce PO parte 3, regole 130): dal vento il ponte beccheggia e si alza. La fisica la prova `prova-portaerei.mjs` (sezione 8, nella
//     build); qui i collegamenti: la nave e tutto ciò che sta sul ponte si posano con il mare (posaNave), la scorta no (posaRotta: a centinaia di metri un beccheggio la alzerebbe di 14 m),
//     il vento segue il cielo del volo e la scuola resta calma.
try {
  const mondo = leggi('src/sim/mondo.js'), volo = leggi('src/sim/volo.js'), lso = leggi('src/grafica/lso.js'), vp = leggi('src/grafica/vita-ponte.js'), n3d = leggi('src/nemici3d.js'), scena = leggi('src/scena.js'), pn = leggi('src/grafica/posa-nave.js');
  ok('mare mosso: beccheggio e alzata dal vento (nv.mare, nv.t), quota del ponte come piano inclinato (quotaPonte) usata dal suolo e dalla pista', /beccheggio: 0, alza: 0/.test(mondo) && /export const quotaPonte = \(Z, X = 0\) =>/.test(mondo) && /nv\.t \+= dt; nv\.mare = Math\.min\(1, vento\.forza \/ 10\)/.test(mondo) && /const q = quotaPonte\(Z, X\) \+/.test(mondo) && /p\.quota = quotaPonte\(/.test(mondo));
  ok('mare mosso: il vento segue il cielo del volo (s.semeMeteo di main.js) e la scuola resta senza vento', /s\.semeMeteo !== undefined && s\.ventoDi !== s\.semeMeteo/.test(volo) && /if \(!s\.scuola\) s\.vento = ventoDi\(s\.semeMeteo\)/.test(volo));
  ok('mare mosso: posa-nave.js ha posaNave (con beccheggio e alzata) e posaRotta (solo rotta)', /export function posaNave\(m\)/.test(pn) && /makeRotationX\(P\.beccheggio\)/.test(pn) && /export function posaRotta\(m\)/.test(pn));
  ok('mare mosso: cavi, luci, catapulta e segnalatore (lso.js) e personale (vita-ponte.js) si posano con posaNave, non con la sola rotta', /posaNave\(g\.matrix\)/.test(lso) && /posaNave\(gn\.matrix\)/.test(lso) && /posaNave\(gc\.matrix\)/.test(lso) && !/makeRotationY\(PORTAEREI\.psi\)/.test(lso) && /posaNave\(base\)/.test(vp) && !/makeRotationY\(PORTAEREI\.psi\)/.test(vp));
  ok('mare mosso: la portaerei e il suo ponte (nemici3d.js) seguono il mare, la scorta solo la rotta (userData.scorta → posaScorta)', /posaNave\(posaBase\); posaRotta\(posaScorta\)/.test(n3d) && /im\.userData\.scorta \? posaScorta : posaBase/.test(n3d) && /si\.userData\.scorta = true/.test(n3d));
  ok('mare mosso: il vapore della catapulta sta sul ponte che beccheggia (quotaPonte in scena.js)', /const y = quotaPonte\(cat\[1\]\) \+ 0\.35/.test(scena));
} catch (e) { ok('blocco 50: mare mosso' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 51. I GUASTI E LA BARRICATA, IL ROLLIO DEL PONTE (16/12, rientra 18/12, voce PO parte 4, regole 131): un aereo molto danneggiato (salute sotto 45) può tornare col gancio o il carrello che non
//     scendono; sul ponte i cavi non servono e una rete a PISTA.barricata metri da poppa lo ferma (gli costa salute, oltre PISTA.barricataVel cede). Il ponte ha anche il rollio e una velocità
//     verticale che il tocco conta. La fisica la prova `prova-portaerei.mjs` (sezioni 8 e 9, nella build); qui i collegamenti: la radio (LSO americano e giapponese) dice il guasto e la barricata
//     (nell'originale del 16/12 le frasi c'erano ma `main.js` non le mandava alla radio), le frasi hanno la riga nelle sei lingue. La rete disegnata sul ponte NON è tornata (era costruita in codice:
//     aspetta un modello Meshy).
try {
  const volo = leggi('src/sim/volo.js'), mondo = leggi('src/sim/mondo.js'), pista = leggi('src/sim/pista.js'), main = leggi('src/main.js'), radio = leggi('src/radio.js'), giap = leggi('src/radio-giap.js'), pn = leggi('src/grafica/posa-nave.js');
  const url = f => new URL('file://' + path.join(PAC, f)).href;
  ok('guasti: si decidono una volta sola dal danno (salute sotto 45), solo dove si torna alla base con una portaerei (non scuola, non Dogfight vero, non B-25 senza gancio)', /function guastoDaDanno\(s\)/.test(volo) && /s\.guastoDeciso \|\| s\.scuola \|\| s\.carb < 0 \|\| s\.salute >= 45/.test(volo) && /senzaGancio\(s\)/.test(volo.slice(volo.indexOf('function guastoDaDanno'), volo.indexOf('function portaereiAvanti'))));
  ok('guasti: il carrello bloccato su conta come giù per il volo (giu(s)) e al tocco si va sul ventre; il carrello non esce a comando', /const giu = s => s\.carrello \|\| s\.guasto === 2/.test(volo) && /s\.eventi\.push\('guastoCarrello'\)/.test(volo) && /s\.eventi\.push\('ventre'\)/.test(volo));
  ok('guasti: la barricata (PISTA.barricata, barricataVel, barricataStop) prende il posto dei cavi e il guasto si azzera con il riarmo e la ricomparsa', /barricata: 122/.test(pista) && /barricataVel: 80/.test(pista) && /barricataStop: 45/.test(pista) && /s\.cavo = 9;/.test(volo) && (volo.match(/s\.guasto = 0; s\.guastoDeciso = 0; s\.barricata = 0;/g) || []).length === 2);
  ok('ponte: rollio e velocità verticale (vAlza, vBecc, vRoll, velVerticalePonte), la pista porta `vy` e il tocco la conta; la grafica ruota anche di rollio', /rollio: 0, vAlza: 0, vBecc: 0, vRoll: 0/.test(mondo) && /export const velVerticalePonte/.test(mondo) && /p\.vy = velVerticalePonte\(xm, zm\)/.test(mondo) && /\(piste\[i\]\.vy \|\| 0\)/.test(pista) && /makeRotationZ\(P\.rollio\)/.test(pn));
  ok('radio: il guasto e la barricata arrivano alla radio (main.js), con frasi americane e giapponesi', /guasto\[12\]\|guastoCarrello\|barricata\|barricataSfondata/.test(main) && ['guasto1', 'guasto2', 'guastoCarrello', 'barricata', 'barricataSfondata'].every(k => new RegExp('\\b' + k + ': \\[\\[').test(radio) && new RegExp('\\b' + k + ': \\[\\[').test(giap)));
  const frasi = [...radio.matchAll(/\b(?:guasto1|guasto2|guastoCarrello|barricata|barricataSfondata): \[\['LSO', '((?:[^'\\]|\\.)*)'\]\]/g)].map(m => m[1].replace(/\\'/g, "'"))
    .concat([...giap.matchAll(/\b(?:guasto1|guasto2|guastoCarrello|barricata|barricataSfondata): \[\['LANDING OFFICER', '((?:[^'\\]|\\.)*)'\]\]/g)].map(m => m[1].replace(/\\'/g, "'")));
  const manca = [];
  for (const l of ['it', 'es', 'fr', 'de', 'ja', 'pt']) {
    const d = (await import(url('src/lingua/' + l + '-radio.js'))).default;
    for (const f of frasi) if (!d[f]) manca.push(l + ': ' + f.slice(0, 30));
  }
  ok('radio: le frasi del guasto e della barricata hanno la riga in tutte e sei le lingue (' + frasi.length + ' frasi)', frasi.length === 10 && manca.length === 0, manca.slice(0, 3).join(' | '));
} catch (e) { ok('blocco 51: guasti e barricata' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 52. LA NAVE SI TIENE LONTANA DALLA COSTA (16/12, rientra 18/12, voce PO parte 5, regole 132): la portaerei guardava solo il vento e il giro attorno a casa, e a Midway la partenza ha Sand Island a 800 m.
//     Ora vira prima di toccare terra (le secche non contano: nella laguna resterebbe intrappolata). La fisica la prova `prova-portaerei.mjs` (sezione 10, nella build: 25 minuti in dodici mondi);
//     qui i collegamenti: la rotta porta lo stato della virata, la sim passa la terra emersa alla nave senza allocare a ogni passo, e le prove del ponte partono da mare aperto.
try {
  const mondo = leggi('src/sim/mondo.js'), volo = leggi('src/sim/volo.js'), pp = leggi('strumenti/prova-portaerei.mjs');
  ok('costa: avanzaNave riceve terra(x, z) e la rotta porta n, evita, evitaT (liberoAvanti guarda 1,1 km avanti, a destra e a sinistra)', /export function avanzaNave\(nv, vento, g, dt, terra = null\)/.test(mondo) && /n: 0, evita: 0, evitaT: 0/.test(mondo) && /function liberoAvanti\(nv, psi, terra\)/.test(mondo) && /const LIBERO = 1100/.test(mondo));
  ok('costa: la sim passa la terra emersa (quotaSuolo > 0,1: le secche non contano) con una funzione fissa, senza allocare a ogni passo', /_sNave = s; avanzaNave\(.*, _terraNave\)/.test(volo) && /const _terraNave = \(x, z\) => quotaSuolo\(_sNave\.terreno, x, z\) > 0\.1/.test(volo));
  ok('costa: prova-portaerei parte da mare aperto (nuovaAperta) e ha la sezione 10 della costa nei tre teatri e quattro scenari', /const nuovaAperta = /.test(pp) && /10\. la costa: la nave non va mai sopra terra/.test(pp) && /\[0, 1, 2\]\.flatMap\(t => \[1, 2, 3, 4\]/.test(pp));
} catch (e) { ok('blocco 52: la nave e la costa' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 53. IL CONTO ALLA ROVESCIA DELLA CATAPULTA (16/12, rientra 18/12, voce PO parte 6, regole 133): da fermi col turbo l'ufficiale di lancio dà tre richiami (uno ogni 0,7 s) e il via parte dopo 2,1 s.
//     La sequenza la prova `prova-portaerei.mjs` (nella build); qui i collegamenti: il conto è nella sim e nello stato, i tre fischi suonano, il telefono vibra, il braccio dell'ufficiale
//     lo segue e di notte le palette sono luminose. La bacchetta in mano come tubo costruito in codice NON è tornata.
try {
  const volo = leggi('src/sim/volo.js'), main = leggi('src/main.js'), audio = leggi('src/audio/gioco.js'), lso = leggi('src/grafica/lso.js');
  ok('catapulta: il conto (cataConto: 3 richiami al passo 1, 43, 85 e il via al 127) tiene l\'aereo e si azzera lasciando il turbo, sul ponte con catapulta', /cataConto: 0/.test(volo) && /s\.cataConto === 1\) s\.eventi\.push\('cata3'\); else if \(s\.cataConto === 43\) s\.eventi\.push\('cata2'\); else if \(s\.cataConto === 85\) s\.eventi\.push\('cata1'\)/.test(volo) && /s\.cataConto >= 127/.test(volo) && /else if \(!s\.cata\) s\.cataConto = 0/.test(volo) && /!pista\.senzaCata && !s\.cata && turbo && v < 4 && !freno/.test(volo));
  ok('catapulta: i tre richiami suonano (fischi) e fanno vibrare il telefono', /case 'cata3': case 'cata2': ponte\.fischio/.test(audio) && /case 'cata1': ponte\.fischio/.test(audio) && /e === 'cata3' \|\| e === 'cata2' \|\| e === 'cata1'\) \{ comandi\.vibra/.test(main));
  ok('catapulta: il braccio del segnalatore segue il conto e di notte palette e bacchetta si illuminano (alone), senza tubi costruiti in codice', /sigC\.posa\(conto \* conto \* 0\.55\)/.test(lso) && /aloniPalette/.test(lso) && /lume\(f\)/.test(lso) && /sigC\.lume\(forza\); sigN\.lume\(forza\)/.test(lso) && !/CylinderGeometry\(0\.025/.test(lso));
} catch (e) { ok('blocco 53: conto alla rovescia della catapulta' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 54. LE RIPRESE DAL PONTE (16/12, rientra 18/12, voce PO parte 7, solo grafica): all'ultimo richiamo del conto della catapulta e quando il gancio prende il cavo la camera si mette sul ponte e guarda
//     l'aereo (cine-lancio.js), poi torna alla vista normale. La ripresa la prova `prova-cine-lancio.mjs` (nella build, con una cinepresa finta); qui i collegamenti: l'opzione nelle impostazioni
//     (con la riga nelle sei lingue), le tre partenze e l'arresto in main.js, e che non parta durante un replay, la kill cam o un filmato (la cinepresa è una sola).
try {
  const main = leggi('src/main.js'), html = leggi('index.html'), pk = leggi('../../../package.json');
  const url = f => new URL('file://' + path.join(PAC, f)).href;
  ok('riprese dal ponte: l\'opzione «Deck shot cams» (o-cinelancio) c\'è nelle impostazioni e in main.js, con preferenza `cinelancio`', /id="o-cinelancio"/.test(html) && /\$\('o-cinelancio'\)/.test(main) && /pref\.cinelancio !== 'no'/.test(main) && /cinelancio: e\.target\.value/.test(main));
  ok('riprese dal ponte: parte all\'ultimo richiamo (cata1) e al cavo, non durante replay, kill cam o filmati; si ferma con un tocco, con Invio e fuori dal volo', /e === 'cata1' && !killcam\.attiva\(\) && !filmati\.attivo\(\) && !rivedendo\) cineLancio\.avvia\(partita, tempo\)/.test(main) && /!killcam\.attiva\(\) && !filmati\.attivo\(\) && !rivedendo\) cineLancio\.avvia\(partita, tempo, 'cavo'\)/.test(main) && /if \(cineLancio\.attiva\(\)\) cineLancio\.passo\(partita, tempo\)/.test(main) && /pointerdown', \(\) => \{ if \(cineLancio\.attiva\(\)\) cineLancio\.ferma\(\)/.test(main) && /!inVolo && cineLancio\.attiva\(\)\) cineLancio\.ferma\(\)/.test(main));
  ok('riprese dal ponte: prova-cine-lancio.mjs è nella catena di build', pk.includes('strumenti/prova-cine-lancio.mjs'));
  const manca = [];
  for (const l of ['it', 'es', 'fr', 'de', 'ja', 'pt']) {
    const tutte = {};
    for (const f of fs.readdirSync(path.join(PAC, 'src/lingua')).filter(f => f.startsWith(l + '-'))) Object.assign(tutte, (await import(url('src/lingua/' + f))).default);
    for (const k of ['Deck shot cams', 'a short film-style shot from the deck at the catapult launch and when the hook catches the wire, then back to your view; tap or Enter skips it']) if (!tutte[k]) manca.push(l);
  }
  ok('riprese dal ponte: l\'opzione e la sua spiegazione hanno la riga nelle sei lingue', manca.length === 0, manca.join(' '));
} catch (e) { ok('blocco 54: riprese dal ponte' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 55. L'HANGAR È UNA SCENA 3D VERA (18/12, Davide: «l'hangar non è un menu di Windows, l'hangar è un hangar 3D: switchi partita, entri in una scena 3D in cui c'è
//     l'hangar con l'aereo che cambia quando lo cambi e fai personalizzare l'aereo; ti ho già detto che nel dogfight non ci sono razzi, non ci sono bombe»). Era la vetrina:
//     l'aereo in volo sul mare con un foglio 2D sopra. Ora: scena a parte (grafica/hangar3d.js) con l'edificio Meshy, l'aereo a terra col carrello giù, la vernice scelta
//     lì, nessun tasto del carico quando la partita non lo prevede (famigliaOra() nullo). La regola è scritta in DECISIONI-DAVIDE.md; la prova nel browser è prova-hangar3d-browser.mjs.
try {
  const dec = leggi('DECISIONI-DAVIDE.md'), h3 = leggi('src/grafica/hangar3d.js'), scena = leggi('src/scena.js'), main = leggi('src/main.js'), menu = leggi('src/menu.js'), idx = leggi('index.html');
  const org = leggi('strumenti/origine-modelli.json'), sch = leggi('src/grafica/schermo.js'), car = leggi('src/grafica/carrello.js');
  const regola = dec.split('## Hangar = scena 3D vera')[1]?.split('\n## ')[0] || '';
  ok('hangar 3D: la regola di Davide è scritta in DECISIONI-DAVIDE.md (scena 3D vera, aereo che cambia, vernice lì, carichi mai nel Dogfight)', /scena 3D/.test(regola) && /edificio-hangar/.test(regola) && /Dogfight/.test(regola) && /livrea|PAINT/.test(regola));
  ok('hangar 3D: l\'edificio è il Meshy edificio-hangar (dichiarato in origine-modelli.json), preso con ogniModello: niente edificio fatto in codice', /"edificio-hangar"/.test(org) && /ogniModello\(/.test(h3) && /nome !== 'hangar'/.test(h3) && !/BoxGeometry|ExtrudeGeometry|LatheGeometry/.test(h3));
  ok('hangar 3D: scena a parte con pavimento, pedana, ombra e luci proprie; il mondo non si disegna mentre l\'hangar è aperto', /new THREE\.Scene\(\)/.test(h3) && /const pavimento = new THREE\.Mesh/.test(h3) && /SpotLight/.test(h3) && /if \(hangar\.on\) \{ disegnaHangar\(s, dt, tempo\); return; \}/.test(scena) && /cambiaScena\(nuova\)/.test(sch));
  ok('hangar 3D: l\'hangar si accende e si spegne con il garage del menu (main.js posaVetrina → scena.hangar), e si spegne in volo', /scena\.hangar\(menu\.garage\(\)\)/.test(main) && /scena\.hangar\(false\)/.test(main));
  ok('hangar 3D: cambiando aereo il vecchio esce da un lato e il nuovo entra dall\'altro (hangarEsce / hangarEntra / hangarMonta, il verso viene dalle frecce)', /function hangarEsce\(/.test(scena) && /function hangarEntra\(/.test(scena) && /function hangarMonta\(/.test(scena) && /aereo\(a\.id, verso\)/.test(menu) && /scena\.cambiaAereo\([^)]*verso\)/.test(main));
  ok('hangar 3D: l\'aereo sta a terra col carrello già giù (sH.subito: niente ruote che escono mentre entra) e nell\'assetto della simulazione (posaParcheggiato usa ASSETTO e RUOTE_GEO)', /subito: true/.test(scena) && /s\.subito/.test(car) && /ASSETTO\[id\]/.test(h3) && /RUOTE_GEO\[id\]/.test(h3));
  ok('hangar 3D: la vernice (PAINT) si sceglie nell\'hangar con campioni di colore (disegnaLivree) e cambia subito l\'aereo (livrea → scena.impostaLivrea)', /function disegnaLivree\(/.test(menu) && /disegnaLivree\(\);/.test(menu) && /id="g-livree"/.test(idx) && /livrea\(b\.dataset\.id\)/.test(menu));
  ok('hangar 3D: il posto libero #garage-posto è vuoto (la sala 3D si vede, niente tasti o righello sopra); i tasti del carico stanno nella piastra', /<div class="g-posto" id="garage-posto"><\/div>/.test(idx) && /id="g-carichi"/.test(idx) && idx.indexOf('id="g-carichi"') > idx.indexOf('class="g-pannello"'));
  // (18/12) la camera dell'hangar gira in tondo: all'80% della sala attraversava un oggetto dell'edificio e una volta per giro (41 s) lo schermo diventava piatto per 3 fotogrammi.
  // Il margine (HANGAR.margine) è la parte della mezza sala dove può arrivare la camera, e con lei cresce la sala (scalaPer): sotto 0,6 resta nella zona libera. Il giro vero lo prova prova-hangar3d-browser.mjs
  const mg = /margine: ([\d.]+)/.exec(h3);
  ok('hangar 3D: la camera resta nella zona libera della sala (margine ≤ 0,6: oltre attraversa scaffali e ufficio e lo schermo diventa piatto una volta per giro)', !!mg && +mg[1] <= 0.6 && +mg[1] >= 0.3, mg ? `margine ${mg[1]}` : 'non trovato');
  // il comportamento: ogni aereo del gioco sta a terra dentro l'hangar (ruote sul pavimento) e la sala si scala sull'aereo (un C-47 non sta nel capannone di un caccia)
  const THREE = await import('three'), H = await import(path.join(PAC, 'src/grafica/hangar3d.js')), D = await import(path.join(PAC, 'src/sim/aerei-dati.js'));
  const p = new THREE.Vector3(), q = new THREE.Quaternion(), ids = Object.keys(D.AEREI);
  const brutti = ids.filter(id => { try { H.posaParcheggiato(id, Math.PI, 0, 0, p, q); return !(isFinite(p.y) && p.y > -2 && p.y < 6 && Math.abs(q.length() - 1) < 1e-6); } catch { return true; } });
  ok('hangar 3D: ogni aereo del gioco (' + ids.length + ') ha una posa a terra valida (centro tra −2 e 6 m dal pavimento, quaternione unitario)', brutti.length === 0 && ids.length >= 14, brutti.join(' '));
  ok('hangar 3D: la sala cresce con l\'aereo (scalaPer: un bombardiere da 29 m sta in un capannone più grande di quello di un caccia da 11 m) e mai sotto il minimo', H.scalaPer(29) >= 2 && H.scalaPer(29) > H.scalaPer(11) && H.scalaPer(5) >= H.HANGAR.scalaMin);
} catch (e) { ok('blocco 55: hangar 3D' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 56. IL TRAFFICO ATTORNO ALLA PORTAEREI E IL WAVE OFF (16/12, rientra 18/12, voce PO parte 8, solo grafica più un richiamo alla radio): tre caccia VERI (F4U, Zero sul ponte giapponese: il modello lo sceglie nemici3d.js, il
//     modulo decide solo posa, rotta e carrello) fanno il giro catapulta → circuito → finale → cavo → ascensore → catapulta; con chi gioca in finale chi sta per scendere aspetta in volo e chi arriva troppo vicino fa il wave off.
//     Il giro lo prova prova-portaerei.mjs (sezione 11: nessun salto, ruote giù sul ponte e in finale, mare mosso, wave off, nessuna sovrapposizione); qui i collegamenti: che siano aerei del modello vero (niente geometrie in
//     codice), il carrello dato come lo dà la sim (`cv.car`, `cv.agl`) perché nemici3d.js ne ricavi la copia con le ruote, il ponte che segue il mare mosso, e il richiamo «Wave off» col muso storto in sim/volo.js.
try {
  const traf = leggi('src/grafica/traffico-ponte.js'), n3d = leggi('src/nemici3d.js'), volo = leggi('src/sim/volo.js'), pp = leggi('strumenti/prova-portaerei.mjs');
  ok('traffico: sono aerei veri (nessuna geometria o mesh costruita in codice, solo posa e carrello)', !/THREE|Geometry|new Mesh|BoxGeometry/.test(traf) && /creaTrafficoPonte\(\{ giap \}\)/.test(n3d) && /IDX\[giap \? 'zero' : 'f4u'\]/.test(n3d) && /for \(const t of tt\) inCoda\(t, t\.v, 1\)/.test(n3d));
  ok('traffico: solo dove la portaerei c\'è e fuori dalle scuole; `vista.senzaTraffico` lo spegne', /!s\.scuola && !s\.lezione && s\.terreno\.piste\.some\(q => q\.ponte\) && !\(vista && vista\.senzaTraffico\)/.test(n3d));
  ok('traffico: il carrello è quello della sim (cv.car e cv.agl: giù sul ponte, in catapulta, nel wave off e in finale, su in volo), la quota del ponte è PISTA.altRuote', /cv: \{ car: 0, agl: 0 \}/.test(traf) && /a\.cv\.car = gia \? 1 : 0; a\.cv\.agl = Math\.max\(DECK_ALT, h\)/.test(traf) && /DECK_ALT = PISTA\.altRuote/.test(traf) && /const ruoteGiu = l => l < RUOTE_SU \|\| l > LARIA - LF - s4 \/ 2/.test(traf) && /pen, 0, gia\)/.test(traf));
  ok('traffico: sul ponte segue il mare mosso (beccheggio, rollio e alzata: stessa formula di quotaPonte), la sfumatura si spegne entro 40 m di quota', /Math\.sin\(PORTAEREI\.beccheggio\)/.test(traf) && /Math\.sin\(PORTAEREI\.rollio\)/.test(traf) && /1 - lisc\(0, 40, h\)/.test(traf));
  ok('traffico: dopo il cavo rulla fino all\'ascensore dipinto, scende, risale, torna alla catapulta e si gira col muso verso prua (mai attraverso il ponte in un punto qualsiasi), e non esce dal pozzo se la corsia non è libera', /const USCITA = giap \? \[SF, EL\] : \[SF, PASSO, EL\], INGRESSO/.test(traf) && /\[7\.5, -27\]/.test(traf) && /x\.td < T1 \+ TG \|\| x\.td > T2/.test(traf) && /a\.suPonte = q\.m === 'p'/.test(traf));
  ok('wave off: chi arriva a meno di 1,5 km dietro chi gioca, in linea, vola via col carrello giù (stato `r`); l\'attesa in volo e il giro non cambiano', /q\.m = 'r'/.test(traf) && /posa\(a, X, Z, hh, uX, uZ, \(q\.h1 - q\.h0\) \/ \(L - 66 \+ 600\) \* 1\.5, 0, true\)/.test(traf));
  ok('wave off del segnalatore (LSO): fuori asse da vicino (a meno di 200 m, oltre 30 m dalla linea) lo dice anche col muso storto, prima del controllo dell\'allineamento; senza bump di VERSIONE_REGOLE (solo evento e parole, non entra nell\'impronta)', /Math\.abs\(lato\) > 30 && s\.passo - s\.lsoPasso >= PISTA\.lsoPausa\) \{ s\.lsoTipo = 'lsoRiprova'/.test(volo) && volo.indexOf("Math.abs(lato) > 30 && s.passo - s.lsoPasso") < volo.indexOf('if (lf < 0.3) return;') && !/lsoTipo|lsoPasso/.test(volo.slice(volo.indexOf('export function improntaStato'), volo.indexOf('export function improntaStato') + 1800)));
  ok('traffico e wave off: le sezioni 11 e 12 di prova-portaerei.mjs (nella build) li provano, wave off del segnalatore compreso', /11\. il traffico attorno alla portaerei/.test(pp) && /12\. il wave off del segnalatore/.test(pp) && /la portaerei giapponese ha un'altra pista/.test(pp));
} catch (e) { ok('blocco 56: traffico e wave off' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 57. I FILMATI D'OPERAZIONE DALLA PARTE GIAPPONESE (16/12, rientrano 18/12, voce FG, solo presentazione: la sim non cambia): chi gioca un Zero o un Raiden vede il filmato dal suo lato: la carta ruotata di 180° che parte dall'AKAGI,
//     il decollo senza catapulta e l'atterraggio sul ponte giapponese (pista a X 2, non a X -6), i gregari dello stesso aereo, il finale «THE FLEET HOLDS». Chi gioca americano vede esattamente il filmato di prima.
//     Il percorso lo prova prova-filmati-giap.mjs (nella build: durate e inquadrature americane identiche, ponte giapponese, niente catapulta, finale, mappa); qui i collegamenti nei sorgenti.
try {
  const dati = leggi('src/apertura/filmati-dati.js'), fil = leggi('src/filmati.js'), main = leggi('src/main.js'), css = leggi('src/stile.css'), pf = leggi('strumenti/prova-filmati-giap.mjs'), pk = leggi('../../../package.json');
  ok('filmati giapponesi: il copione dipende dall\'aereo scelto (`copioneOperazione(k, aereo)`), la pista si legge al momento (X della portaerei vestita), niente catapulta né navetta sul ponte giapponese', /export function copioneOperazione\(k, aereo = 'f4u'\)/.test(dati) && /const corsia = \(\) => PORTAEREI\.pista\.a\[0\]/.test(dati) && /navetta = giap \? null : \{ da: t \}/.test(fil + dati) && /giap \? 'zero'|mod = aereo === 'a6m' \? 'zero' : aereo/.test(dati));
  ok('filmati giapponesi: il finale ha le sue parole (FINALE_GIAP: «THE FLEET HOLDS», radio Sakura/LSO/AKAGI) e la carta ruotata parte dall\'AKAGI con la freccia (`svgMappa(f, giap)`, `#fm-freccia`, `.fm-freccia`)', /export const FINALE_GIAP = \{/.test(dati) && /THE FLEET HOLDS/.test(dati) && /export function svgMappa\(f, giap = false\)/.test(fil) && /fm-freccia/.test(fil) && /\.fm-freccia\{/.test(css));
  ok('filmati giapponesi: main.js passa l\'aereo del giocatore (carriera) al filmato e alla scena, e la partita del filmato nasce col ponte giapponese; l\'americano resta F4U', /scena\.cambiaAereo\(giapponese\(ae\) \? ae : 'f4u'\)/.test(main) && /filmati\.gira\(k, nuovaPartita\(semeTeatro\(2, TEATRO_OPERAZIONE\[k\] \| 0\), 'esplora', giapponese\(ae\) \? \{ aereo: ae \} : undefined\)/.test(main) && /gira\(op, base, fine, ae = 'f4u'\)/.test(fil));
  ok('filmati giapponesi: nessun modello costruito in codice (la nave dipinta nella carta è un disegno SVG, gli aerei sono quelli veri), `veste` per i nomi (MIDWAY → AIRBASE) e prova-filmati-giap.mjs nella catena di build', !/BoxGeometry|new THREE\.Mesh|CylinderGeometry/.test(fil) && /\bveste\b/.test(fil) && /prova-filmati-giap\.mjs/.test(pk) && /tutto ok/.test(pf));
} catch (e) { ok('blocco 57: filmati dalla parte giapponese' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 58. LA PORTAEREI NEMICA COLPITA (16/12, rientra 18/12, voce PN, solo grafica: la sim ricorda solo DOVE sono arrivati i colpi, senza entrare nell'impronta): l'hangar brucia e scoppiano i depositi a soglie di danno, il ponte
//     prende fuoco dove sono arrivati i colpi, la benzina scoppia nell'hangar, gli aerei in fiamme scivolano in mare dal fianco che va sotto e, affondando, la nave va giù di prua o di poppa secondo i colpi.
//     Gli aerei che scivolano sono i modelli veri (nessuna scatola al loro posto); le lamiere del ponte piegato erano scatole nel codice e NON sono tornate (serve un modello Meshy).
//     La parte della sim la prova prova-portaerei-colpita.mjs (nella build: colpi a prua e a poppa, impronta invariata); qui i collegamenti nei sorgenti. Foto: prova-portaerei-affonda-browser.mjs (PUNTO=1 prua, -1 poppa).
try {
  const n3d = leggi('src/nemici3d.js'), nem = leggi('src/sim/nemici.js'), arm = leggi('src/sim/armi.js'), vol = leggi('src/sim/volo.js'), pk = leggi('../../../package.json');
  ok('portaerei colpita: la sim segna dove arrivano i colpi sullo scafo (`colpiPeso`, `colpiLungo`: -1 poppa … +1 prua) sia dai proiettili che dalle bombe, e solo la grafica li legge (non entrano nell\'impronta)', /n\.colpiPeso = \(n\.colpiPeso \|\| 0\) \+ c\.danno; n\.colpiLungo = \(n\.colpiLungo \|\| 0\) \+ c\.danno \* lungo \/ L/.test(nem) && /n\.colpiPeso = \(n\.colpiPeso \|\| 0\) \+ q; n\.colpiLungo = \(n\.colpiLungo \|\| 0\) \+ q \* clampLungo\(lungo \/ L\)/.test(arm) && !/colpiPeso|colpiLungo/.test(vol.slice(vol.indexOf('export function improntaStato'), vol.indexOf('export function improntaStato') + 2500)));
  ok('portaerei colpita: incendi e scoppi dove sono arrivati i colpi (`puntoColpi`), benzina nell\'hangar, scoppi alle soglie di danno e affondamento di prua o di poppa (`inclina(k, giu, puntoColpi(n))`)', /const puntoColpi = n => n\.colpiPeso > 0 \? n\.colpiLungo \/ n\.colpiPeso : 0/.test(n3d) && /function inclina\(k, giu, p = 0\)/.test(n3d) && /inclina\(k, giu, puntoColpi\(n\)\)/.test(n3d) && /const soglie = \[0\.35, 0\.6, 0\.85\]/.test(n3d) && /dm > 0\.4 && tempo >= V\.prossimoH/.test(n3d) && /if \(n\.tipo === 0\) portaereiColpita\(/.test(n3d));
  ok('portaerei colpita: gli aerei che scivolano in mare (dal danno e mentre affonda) sono i modelli veri della flotta (`cadPool`, istanze di `flotta[nome]`), nessuna scatola al loro posto e nessuna lamiera a scatola sul ponte', /function cadPool\(nome\)/.test(n3d) && /istanze\(scena, flotta\[nome\], CAD_MAX/.test(n3d) && /function aereiScivolano\(/.test(n3d) && /if \(!n\.vivo && n\.tipo === 0 && im\) aereiScivolano\(/.test(n3d) && !/COL_LAMIERA|COL_AEREO_BRUCIATO|const extra = \[\]/.test(n3d) && !/d\.scale\.set\(14, 2\.2, 11\)/.test(n3d) && /const MAXNAUF = 70/.test(n3d));
  ok('portaerei colpita: la quota del ponte si cerca col raggio sul modello vero una volta per modello (`trovaPonte`, senza creare una mesh a ogni fotogramma)', /const ponteDelModello = new Map\(\)/.test(n3d) && /const trovaPonte = \(nm, geo, T\) =>/.test(n3d) && !/trovaPonte\(nm, new THREE\.Mesh/.test(n3d));
  ok('portaerei colpita: prova-portaerei-colpita.mjs nella catena di build e foto prua/poppa con prova-portaerei-affonda-browser.mjs', /prova-portaerei-colpita\.mjs/.test(pk) && fs.existsSync(path.join(PAC, 'strumenti/prova-portaerei-affonda-browser.mjs')));
} catch (e) { ok('blocco 58: la portaerei nemica colpita' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 59. I DANNI CHE SI VEDONO (16/12, rientrano 18/12, voce DN, solo grafica: la sim non cambia): i cannoni e i mezzi a terra feriti ma vivi fumano a nastro (colonna che sale e ricomincia), a 35% e 65% un pezzo salta via e
//     annerisce a gradini; sul proprio aereo ogni colpo preso fa una crepa sul parabrezza (al massimo 6, con l'olio se la salute è bassa) e gli strumenti tremano e sbagliano (sotto il 60% di salute), a tratti impazziscono.
//     NON tornano qui: le batterie di costa ferite (le batterie non ci sono ancora) e il pilota colpito col paracadute aperto (il paracadute è della voce EM, `emergenza.js`).
//     Il vetro lo prova prova-danni-vetro.mjs (nella build: una tela finta conta i tratti); le foto prova-danni-terra-browser.mjs, prova-danni-browser.mjs e prova-strumenti-browser.mjs; qui i collegamenti nei sorgenti.
try {
  const n3d = leggi('src/nemici3d.js'), olio = leggi('src/grafica/danni-aereo.js'), hud = leggi('src/hud.js'), sc = leggi('src/scena.js'), pk = leggi('../../../package.json');
  ok('danni a terra: cannoni e mezzi feriti fumano a nastro (`ferito`: colonna che sale 9 m/s e ricomincia ogni 5 s, due nastri sfalsati), pezzi a 35% e 65%, annerimento a gradini (`livAnn`); nessun modello costruito in codice', /function ferito\(eff, o, tempo, fumaOra, quota = 1\.5\)/.test(n3d) && /f > 0\.35 && V\.st < 1/.test(n3d) && /f > 0\.65 && V\.st < 2/.test(n3d) && /const ph = \(\(tempo \+ k \* 2\.5\) % 5\)/.test(n3d) && /const liv = ferito\(eff, g, tempo, fumaOra\)/.test(n3d) && /const liv = ferito\(eff, m, tempo, fumaOra, 2\)/.test(n3d) && /liv !== \(g\.livAnn \|\| 0\)/.test(n3d) && /liv !== \(m\.livAnn \|\| 0\)/.test(n3d));
  ok('crepe sul parabrezza: una per colpo preso (`s.colpiPresi` passa da scena.js all\'olio), al massimo 6, via con la riparazione; l\'olio resta legato alla salute', /function aggiorna\(salute, tempo, forza, colpi = 0\)/.test(olio) && /if \(crepe\.length >= 6\) crepe\.shift\(\)/.test(olio) && /colpi < colpiVisti \|\| salute >= 96/.test(olio) && /olio\.aggiorna\([^)]*s\.colpiPresi \|\| 0\)/.test(sc));
  ok('strumenti che impazziscono: `guastoStrumenti` (sotto il 60% di salute tremano, sotto il 35% sbagliano e a tratti impazziscono) alimenta velocità, bussola e altimetro in entrambe le disposizioni dell\'HUD (in piedi e di lato), con la velocità tenuta tra 0 e 760 km/h', (hud.match(/const gs = guastoStrumenti\(s\.salute, s\.passo \/ 60, quota\)/g) || []).length === 2 && (hud.match(/Math\.min\(760, Math\.max\(0, s\.vel \* 3\.6 \+ gs\.vel\)\)/g) || []).length === 2 && /function guastoStrumenti\(salute, ora, quotaVera\)/.test(hud) && !/Math\.random/.test(hud.slice(hud.indexOf('function guastoStrumenti'), hud.indexOf('function guastoStrumenti') + 1200)));
  ok('danni a terra e vetro: prova-danni-vetro.mjs nella catena di build e le tre prove con foto nel browser ci sono', /prova-danni-vetro\.mjs/.test(pk) && ['prova-danni-terra-browser.mjs', 'prova-danni-browser.mjs', 'prova-strumenti-browser.mjs'].every(f => fs.existsSync(path.join(PAC, 'strumenti', f))));
} catch (e) { ok('blocco 59: i danni che si vedono' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 60. IL SILURO MK 13 DEL TBF (16/12, rientra 18/12, voce AR, regole 135): chi vola il TBF può scegliere nell'hangar il carico MK 13 (un siluro e 4 razzi); col tasto della bomba lo lancia basso (< 90 m dal mare) e lento (< 85 m/s):
//     entra in acqua, corre a 24 m/s e colpisce la nave nemica sul suo cammino; lanciato troppo alto o veloce si rompe. Le navi nemiche pettinano la scia. Gli altri aerei non hanno questo carico (per loro torna quello di partenza).
//     Pulsante TORP (verde/rosso secondo quota e velocità), segno d'impatto verde/rosso, camera dell'arma (siluro e bombe con una nave davanti). Il Mk 13 si disegna con la forma del siluro dei B5N (un solo pool, nessuna geometria nuova):
//     il modello vero del Mk 13 aspetta Meshy. La sim la prova prova-siluro.mjs (nella build); le foto foto-siluro-browser.mjs, prova-arma-browser.mjs e foto-carichi.mjs --siluro; qui i collegamenti nei sorgenti.
try {
  const arm = leggi('src/sim/armi.js'), navi = leggi('src/sim/navi.js'), vol = leggi('src/sim/volo.js'), ord = leggi('src/grafica/ordigni.js'), seg = leggi('src/grafica/segni.js'), main = leggi('src/main.js'), kc = leggi('src/killcam.js'),
    css = leggi('src/stile.css'), hang = leggi('src/hangar.js'), menu = leggi('src/menu.js'), tbf = leggi('src/aerei/tbf.js'), pk = leggi('../../../package.json');
  ok('siluro Mk 13: il carico `mk13` è solo del TBF (`aereo: \'tbf\'`), `caricoPer` fa tornare il carico di partenza agli altri aerei e l\'hangar e il menu lo offrono solo col TBF (`caricoDisponibile`)', /id: 'mk13'[^\n]*siluro: 1, aereo: 'tbf'/.test(arm) && /export function caricoPer/.test(arm) && /caricoPer\(fam, o\.carico, o\.aereo\)/.test(vol) && /caricoDisponibile\(c, aereoScelto/.test(menu) && /caricoDisponibile/.test(hang));
  ok('siluro Mk 13: lancio basso e lento (`ARMI.siluro` quotaMax 90, velMax 85), corsa in acqua (`s.mk13`, `passoSiluri`), colpo sulla fiancata, entra nell\'impronta (`improntaArmi`) e nasce `s.mk13` in `creaArmi`', /ARMI\.siluro = \{ quotaMax: 90, velMax: 85/.test(arm) && /function passoSiluri/.test(arm) && /s\.mk13 = \[\]/.test(arm) && /s\.mk13\.length\) \{ v\.push\(s\.mk13\.length/.test(arm));
  ok('siluro Mk 13: le navi nemiche pettinano la scia (`n.pettina`, minaccia col siluro in acqua) e lo disegna la grafica col corpo e la scia del siluro dei B5N (`TIPO.SILURO`, `s.mk13`, `MISURE.mk13`), appeso sotto il ventre del TBF (`scheda.siluro`) senza bombe sotto le ali', /n\.pettina = 1/.test(navi) && /o\.t === TIPO\.SILURO/.test(ord) && /const MK = s && s\.mk13/.test(ord) && /mk13: \{ lungo: 4\.1, largo: 0\.57 \}/.test(ord) && /carico\.siluro = fai\(gSiluro/.test(ord) && /siluro: \{ y: -1\.76, z: 0\.8 \}/.test(tbf));
  ok('siluro Mk 13: nessun modello costruito in codice per il Mk 13 (riusa `gSiluro`, il modello vero aspetta Meshy: `modelli-meshy-mancanti`)', !/gMk13|imMk13/.test(ord));
  ok('siluro Mk 13: il pulsante dice TORP e si accende verde/rosso (`data-lancio`), il segno d\'impatto è verde o rosso secondo quota e velocità', /hud\.tb\.firstChild\.nodeValue = sil \? 'TORP' : 'BOMB'/.test(main) && /hud\.tb\.dataset\.lancio = lancio/.test(main) && /\.tasto\.arma\[data-lancio=ok\]/.test(css) && /\.tasto\.arma\[data-lancio=no\]/.test(css) && /const sil = s\.siluroCarico, bene = sil/.test(seg));
  ok('siluro Mk 13: la camera dell\'arma (`arma` in killcam.js, `camArma` in main.js) segue siluro e bombe fino all\'impatto solo con una nave nemica entro 3 km davanti, e finisce 1,3 s dopo (`finito`)', /arma: \{ durata: 9,/.test(kc) && /c\.chiuso = c\.t \+ 1\.3/.test(kc) && /function camArma\(\)/.test(main) && /\{ radio\.di\('sgancio', tempo\); camArma\(\); \}/.test(main) && /naveVicina\(s, true\)/.test(main));
  ok('siluro Mk 13: prova-siluro.mjs nella catena di build, e le prove con foto nel browser ci sono', /prova-siluro\.mjs/.test(pk) && ['foto-siluro-browser.mjs', 'prova-arma-browser.mjs'].every(f => fs.existsSync(path.join(PAC, 'strumenti', f))));
  const lingue = ['it', 'es', 'fr', 'de', 'ja', 'pt'], hudL = l => leggi(`src/lingua/${l}-hud.js`), varL = l => leggi(`src/lingua/${l}-varie.js`);
  ok('siluro Mk 13: le sei lingue hanno il carico, i pulsanti e la camera dell\'arma (MK 13 TORPEDO, 1 TORPEDO, TORP, Torpedo (1), BOMBS AWAY)', lingue.every(l => ["'MK 13 TORPEDO'", "'1 TORPEDO'", "'TORP'", "'Torpedo (1)'", "'TBF Avenger only: 1 torpedo and 4 rockets. Drop it low and slow or it breaks'"].every(k => hudL(l).includes(k)) && varL(l).includes('"BOMBS AWAY"')));
} catch (e) { ok('blocco 60: il siluro Mk 13 del TBF' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 61. LO SGANCIO DAL PILONE (16/12, rientra 18/12, voce AR-2, solo grafica: la sim aggiunge `pz` agli ordigni, fuori dall'impronta): ogni ordigno sganciato dice quale pezzo appeso se ne va (`pz`) e la grafica lo fa partire dal punto
//     di quel pezzo, non dal centro dell'aereo; la differenza si scioglie in 2,5 s, la bomba e il siluro si staccano col muso che beccheggia e il razzo ha la vampata dell'accensione. I piloni fissi che restano vuoti (box nel codice) NON sono tornati:
//     il pilone resta quello che si appende al pezzo (`conPilone`). La grafica la prova prova-sgancio.mjs (nella build, con three.js senza schermo); la sim nel punto 5 di prova-siluro.mjs; la foto prova-sgancio-browser.mjs (ESTERNA=1).
try {
  const arm = leggi('src/sim/armi.js'), ord = leggi('src/grafica/ordigni.js'), pk = leggi('../../../package.json');
  ok('sgancio: la sim dà a ogni ordigno sganciato l\'indice del pezzo appeso che se ne va (`pz`: bombe, grappoli, siluro e i due razzi di una salva), senza toccare l\'impronta', /lascia\(s, s\.siluroCarico \? TIPO\.SILURO : TIPO\.BOMBA, O\.b\)/.test(arm) && /lascia\(s, TIPO\.GRAPPOLO, O\.g\)/.test(arm) && /pz: O\.r \+ \(lato > 0 \? 1 : 0\)/.test(arm) && !/pz/.test((arm.match(/export function improntaArmi[\s\S]*?\n\}/) || [''])[0]));
  ok('sgancio: la grafica fa partire bomba, grappolo, razzo e siluro dal loro pezzo appeso (`partenza`, `dolce` in 2,5 s), con il muso che beccheggia (`bec` in `stendi`) e la vampata dei razzi nei primi 0,4 s', /function partenza\(o\)/.test(ord) && /const dolce = /.test(ord) && /function stendi\(x, y, z, vx, vy, vz, mis, bec = 0\)/.test(ord) && /vamp = 1 \+ 3 \* Math\.max\(0, 1 - p\.t \/ 0\.4\)/.test(ord) && /carico\.mat = \{ b: mB, g: mG, r: mR, s: mS \}/.test(ord));
  ok('sgancio: nessun pilone fisso a scatola nel codice (la forma del pilone resta quella appesa al pezzo) e prova-sgancio.mjs nella catena di build', !/gPilone|carico\.pilastri/.test(ord) && /prova-sgancio\.mjs/.test(pk) && fs.existsSync(path.join(PAC, 'strumenti/prova-sgancio-browser.mjs')));
} catch (e) { ok('blocco 61: lo sgancio dal pilone' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 62. IL TERRENO DELLE BASI (16/12, rientra 18/12, voce MB-1, solo grafica): la pista della base nemica (indice 3 di `mondo.piste`) è di terra battuta, con i segni delle ruote e senza le strisce della soglia; lungo la costa nascono palme di riva
//     (le specie vere di Davide, nessuna forma nuova) fino a metà del tetto delle palme, e il tetto sale da un quinto a un quarto. Le coste si cercano una volta sola (`trattiCosta`, `puntiCosta` in risacca.js). Gli scogli a icosaedro del
//     commit d5c42c4 (`scogli.js`), le difese, i meccanici e le bandiere di MB NON tornano: erano costruiti nel codice e l'isola ha già le rocce vere (`vere.roccia`); aspettano i modelli di Meshy. Foto: foto-basi-browser.mjs (pista-terra, riva-palme).
try {
  const ter = leggi('src/grafica/terra.js'), ris = leggi('src/grafica/risacca.js'), mondo = leggi('src/sim/mondo.js');
  ok('basi: la pista dopo le tre di Eastern Island è di terra battuta (`texturePistaTerra`, `dura = indice >= 3`) e non ha le strisce della soglia', /function texturePistaTerra\(\)/.test(ter) && /const dura = indice >= 3/.test(ter) && /if \(dura\) continue;[^\n]*soglia/.test(ter));
  ok('basi: la sim tiene le piste nell\'ordine che la grafica si aspetta (tre di Eastern Island, poi la base nemica, poi la portaerei)', /const piste = \[\.\.\.PISTE_MIDWAY, base\.pista, pistaPortaerei\(\)\]/.test(mondo));
  ok('basi: le coste si cercano una volta sola per mondo (`trattiCosta`, `puntiCosta` esportate da risacca.js e `creaRisacca` le usa)', /export function trattiCosta\(mondo\)/.test(ris) && /export function puntiCosta\(mondo\)/.test(ris) && /const tratti = trattiCosta\(mondo\);/.test(ris) && /import \{ puntiCosta \} from '\.\/risacca\.js'/.test(ter));
  ok('basi: le palme di riva usano le specie vere (`sP`, `metti`) lungo `puntiCosta`, entro 4-24 m dalla riva, e il tetto delle palme è `quante / 4`', /for \(const k0 of puntiCosta\(mondo\)\)/.test(ter) && /metti\(sP, x, y - 0\.2, z, g,[^\n]*palmeRiva\+\+/.test(ter) && /gr\.userData\.palmeRiva = palmeRiva/.test(ter) && (ter.match(/n: 'palma'[^\n]*max: Math\.floor\(quante \/ 4\)/g) || []).length === 2);
  ok('basi: nessuno scoglio o forma costruita nel codice per le basi (`scogli.js` non c\'è: le rocce sono quelle vere) e la foto delle basi ha la pista di terra e la riva con le palme', !fs.existsSync(path.join(PAC, 'src/grafica/scogli.js')) && ['pista-terra', 'riva-palme'].every(n => leggi('strumenti/foto-basi-browser.mjs').includes(`'${n}'`)));
} catch (e) { ok('blocco 62: il terreno delle basi' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 63. IL VOLTO VIVO DEL PILOTA (16/12, rientra 18/12, voce PI, solo grafica): sulla testa di Meshy, attaccati all'osso `Testa`, ci sono pochi pezzi piccoli (luce negli occhi, riflessi sulle lenti, due palpebre che battono, la bocca che si apre quando il pilota
//     parla alla radio, `parla`) dentro un LOD che li spegne oltre 14 m, più la tinta calda della pelle nei vertici (`coloriPelle`). Il pilota resta il modello Meshy: i pezzi sono dettagli sulla sua testa, non un modello nuovo. Il comportamento lo prova
//     prova-volto.mjs (nella build); qui i collegamenti nei sorgenti. NON è tornato `pilota-pulito.js` (16ad0cf, corpo senza mimetica a puntini): corregge `pilota-dettaglio.js`, che nasce con la voce del trailer (62967ae), e rientra con quella.
try {
  const vol = leggi('src/grafica/volto-pilota.js'), pil = leggi('src/grafica/pilota-vivo.js'), vivi = leggi('src/grafica/aerei-vivi.js'), regia = leggi('src/apertura/regia.js'), pk = leggi('../../../package.json');
  ok('volto: il pilota ha il volto vivo sulla testa (`creaVolto` aggiunto alla maglia, segue l\'osso `Testa` e riceve `parla` ogni fotogramma) e la pelle ha la tinta calda nei vertici (`coloriPelle`, `vertexColors`)', /import \{ creaVolto \} from '\.\/volto-pilota\.js'/.test(pil) && /maglia\.add\(volto\.oggetto\)/.test(pil) && /volto\.segui\(per\.Testa\.matrixWorld\); volto\.aggiorna\(dt, t, st\.parla \? 1 : 0\)/.test(pil) && /coloriPelle\(P1, I, W, tipo\)/.test(pil) && /materiale\.vertexColors = true/.test(pil));
  ok('volto: `parla` arriva dal copione e dagli aerei vivi fino al pilota (regia.js, aerei-vivi.js, siediPilota)', /parla: !!\(o && o\.parla\)/.test(regia) && /parla: o && o\.parla/.test(vivi) && /parla: s\.pilota && s\.pilota\.parla/.test(pil));
  ok('volto: solo pezzi piccoli sulla testa (sfere e rettangoli, un LOD a 14 m, niente scatole o cilindri: il pilota resta il modello Meshy) e prova-volto.mjs nella catena di build', /const DISTANZA = 14/.test(vol) && !/BoxGeometry|CylinderGeometry|LatheGeometry|ExtrudeGeometry|CapsuleGeometry/.test(vol) && /prova-volto\.mjs/.test(pk) && fs.existsSync(path.join(PAC, 'strumenti', 'prova-volto.mjs')));
  ok('volto: le misure del volto stanno sul modello vero (`FACCIA` per `usa` e `giap`): il glb del pilota non è cambiato dal commit che le ha misurate', /const FACCIA = \{\s*usa:/.test(vol) && /giap:/.test(vol) && fs.existsSync(path.join(PAC, 'src/modelli/pilota-usa.glb')) && fs.existsSync(path.join(PAC, 'src/modelli/pilota-giap.glb')));
} catch (e) { ok('blocco 63: il volto vivo del pilota' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 64. I TEMPORALI (16/12, rientrano 18/12, voce ME-1, regole 136): le missioni col cielo da tempesta hanno tre celle di temporale e la turbolenza (`celleTempesta`, `raffica` in sim/mondo.js, `s.tempesta` e `s.turb` in sim/volo.js, la spinta in `passo` dopo la deriva del vento e prima di `limiti`);
//     la grafica ha le tende di pioggia sotto le nuvole scure (un solo disegno, fino a 8 teli di shader, sopra le celle se ci sono), il fulmine che si ripete e cade dentro le celle, la camera che sobbalza, il mare più mosso con le strisce di schiuma nel verso del mare
//     (`tempesta` nello shader del mare, `meteo.impostaCelle`, `meteo.impostaMare`: un solo livello di mare per grafica e simulazione). Nessuna forma costruita nel codice: le tende sono un telo con lo shader della pioggia. La sim la prova prova-tempesta.mjs (nella build); le foto prova-tempesta-browser.mjs.
try {
  const mon = leggi('src/sim/mondo.js'), vol = leggi('src/sim/volo.js'), mis = leggi('src/sim/missioni-dati.js'), met = leggi('src/grafica/meteo.js'), mar = leggi('src/grafica/mare.js'), sce = leggi('src/scena.js'), pk = leggi('../../../package.json'), reg = leggi('src/registro.js'), sto = leggi('REGOLE-STORIA.md');
  ok('temporali: la sim ha le celle (`celleTempesta`, tre per missione da tempesta) e la raffica deterministica (`raffica`, solo seni del passo, niente numeri a caso)', /export function celleTempesta\(seme, arena\)/.test(mon) && /export function raffica\(celle, x, z, n\)/.test(mon) && !/Math\.random/.test(mon.slice(mon.indexOf('export function celleTempesta'), mon.indexOf('export function posaPortaerei'))));
  ok('temporali: `s.tempesta` e `s.turb` nascono in `nuovaPartita` solo col cielo da tempesta (`livello >= 3`) e la raffica sposta l\'aereo in `passo` dopo la deriva del vento e prima di `limiti`', /tempesta: def && def\.cielo && def\.cielo\.livello >= 3 && arena \? celleTempesta\(seme, arena\) : null, turb: 0/.test(vol) && /s\.turb = r\.k;/.test(vol) && vol.indexOf('s.vento.vx) * dt') < vol.indexOf('raffica(s.tempesta') && vol.indexOf('raffica(s.tempesta') < vol.indexOf('limiti(s, P);'));
  ok('temporali: dalla terza operazione anche il posto 3 delle operazioni pari è un temporale del mattino (`CIELO_TEMPESTA`)', /const CIELO_TEMPESTA = \{ ora: 9\.5, livello: 3 \}/.test(mis) && /i % 10 === 3 && k % 2 === 0 \? CIELO_TEMPESTA/.test(mis));
  ok('temporali: le tende di pioggia (un solo disegno, `TENDE` teli con lo shader della pioggia), il fulmine doppio e dentro le celle (`rifai`), `impostaCelle` e `impostaMare` nel meteo; il mare ha la furia (`tempesta`) e le strisce di schiuma', /const TENDE = 8/.test(met) && /function creaTende\(\)/.test(met) && /rifai = !secondo/.test(met) && /impostaCelle: c =>/.test(met) && /impostaMare: m =>/.test(met) && /Math\.max\(furia, mareSim \* 0\.85\)/.test(met) && /tempesta: \{ value: 0 \}/.test(mar) && /float stri = texture2D\(celle/.test(mar));
  ok('temporali: la scena dà al meteo le celle della missione e il mare della sim, e nelle celle la camera sobbalza (`s.turb`)', /meteo\.impostaCelle\(nuova\.tempesta\)/.test(sce) && /meteo\.impostaMare\(s\.rotta \? s\.rotta\.mare : 0\)/.test(sce) && /if \(s\.turb > 0\.02 && !fermo/.test(sce));
  ok('temporali: prova-tempesta.mjs nella catena di build, VERSIONE_REGOLE 136 e la riga 136 in cima a REGOLE-STORIA', /prova-tempesta\.mjs/.test(pk) && /VERSIONE_REGOLE = 136;/.test(reg) && /^- 136 \(18\/12, voce ME/m.test(sto.slice(sto.indexOf('\n- ') + 1)));
} catch (e) { ok('blocco 64: i temporali' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 65. LA LUCE NELL'ARIA E I CUMULI (16/12, rientrano 18/12, voce ME-2, solo grafica, nessuna regola nuova): nebbia bassa del mattino, arcobaleno (principale e secondario) dopo la pioggia e raggi di sole
//     tra le nuvole (`luce-aria.js`: tre disegni, spenti quando non servono, nella versione FINALE del 17/12: nebbia al massimo 0,6 e sparita oltre 900 m, arcobaleno più largo, raggi visibili anche di lato); i rivoli
//     sul tettuccio in cabina sotto la pioggia (`rivoli` in schermo.js); il fulmine che accende le nuvole da dentro (`lampi` in nuvole.js); l'ombra dei cumuli sul suolo e sui monti (`ombra-nuvole.js`, la
//     stessa mappa del mare); la nebbia che dentro la nuvola si fa latte (con le misure del 17/12, 0,0022 e 0,55). I cumuli grandi più grossi del 16/12 NON tornano: il 17/12 erano stati riportati alla misura giusta
//     (a84999f). Il comportamento lo prova prova-luce-aria.mjs (nella build); qui i collegamenti nei sorgenti.
try {
  const luc = leggi('src/grafica/luce-aria.js'), met = leggi('src/grafica/meteo.js'), nuv = leggi('src/grafica/nuvole.js'), omb = leggi('src/grafica/ombra-nuvole.js'), sch = leggi('src/grafica/schermo.js'), ter = leggi('src/grafica/terra.js'), ril = leggi('src/grafica/rilievi.js'), sce = leggi('src/scena.js'), sol = leggi('src/sim/sole.js'), mai = leggi('src/main.js'), pk = leggi('../../../package.json');
  ok('luce: tre disegni (nebbia, arcobaleno, raggi) nati spenti e spenti di nuovo quando non servono, così nei cieli normali il budget del telefono non cambia', (luc.match(/m\.visible = false;/g) || []).length === 3 && /nebbia\.visible = stato\.nebbia > 0\.03/.test(luc) && /arco\.visible = stato\.arco > 0\.02/.test(luc) && /raggi\.visible = stato\.raggi > 0\.03/.test(luc));
  ok('luce: la nebbia ha le misure del 17/12 (densità al massimo 0,6, sfuma da 350 a 900 m, al mattino fino alle 9:00) e i raggi si vedono anche di lato', /mix\(0\.3, 0\.6, fitta\)/.test(luc) && /1\.0 - smoothstep\(350\.0, 900\.0, cameraPosition\.y\)/.test(luc) && /liscio\(7\.2, 9\.0, c\.ora\)/.test(luc) && /0\.3 \+ 0\.7 \* pow\(max\(dot\(d, soleDir\), 0\.0\), 2\.0\)/.test(luc));
  ok('luce: l\'arcobaleno ha i due archi (38°–45,5° e il secondario 50°–55° più debole)', /38 \* Math\.PI \/ 180, 45\.5 \* Math\.PI \/ 180, 0\], \[50 \* Math\.PI \/ 180, 55 \* Math\.PI \/ 180, 1\]/.test(luc));
  ok('luce: il meteo la crea, la passa a ogni fotogramma col cielo del momento (`luce.aggiorna`, `prova: prog.fx`), la azzera con `reimposta` e le dà il risparmio; `?nebbia`, `?arcobaleno`, `?raggi` la forzano (main.js, sim/sole.js)', /creaLuceAria\(scena\)/.test(met) && /luce\.aggiorna\(\{ camera, t, dt, ora: c\.ora[^\n]*prova: prog\.fx \}\)/.test(met) && /luce\.reimposta\(\)/.test(met) && /function risparmia\(n\) \{ luce\.risparmia\(n\)/.test(met) && /\['nebbia', 'nebbia'\], \['arco', 'arcobaleno'\], \['raggi', 'raggi'\]/.test(mai) && (sol.match(/fx: forza\.fx/g) || []).length === 2);
  ok('luce: i rivoli sul tettuccio solo in cabina sotto la pioggia (nello schermo e nel meteo, sparsi e chiari: trasparenti, niente scuro) e il fulmine che accende le nuvole dentro (`lampi`, dove è caduto, blu-bianco)', /uniform vec3 rivoli;/.test(sch) && /taglio \* rivoli\.x \* 0\.7\) \+ 0\.045 \* taglio \* rivoli\.x/.test(sch) && /u\.rivoli\.value\.set\(gpu && !vista\.lente \? liscio\(0\.25, 0\.9, stato\.pioggia\) : 0/.test(met) && /uniform vec4 lampi;/.test(nuv) && /vec3\(0\.78, 0\.86, 1\.0\), clamp\(lampi\.w \* exp\(-dl \/ 2600\.0\)/.test(nuv) && /m\.uniforms\.lampi\.value\.set\(lampoX, 700, lampoZ, guizzo\)/.test(met) && /lampoX = sx; lampoZ = sz;/.test(met));
  ok('ombra dei cumuli: una mappa sola per mare, suolo e monti (`OMBRA` in ombra-nuvole.js, `applicaOmbra` in terra.js e rilievi.js, riempita da scena.js con `ombreSulMare`, forza dal meteo col sole), a 500 m come il mare e niente ombra oltre', /export function applicaOmbra\(s, wp\)/.test(omb) && /QUOTA_CUMULI = 500/.test(omb) && /applicaOmbra\(s, 'vPos'\)/.test(ter) && /applicaOmbra\(s, 'vMondo'\)/.test(ril) && /OMBRA\.ombraNuv\.value = om\.texture; OMBRA\.riqOmbra\.value\.set\(om\.x, om\.z, om\.lato\)/.test(sce) && /OMBRA\.soleOmbra\.value\.copy\(soleDir\); OMBRA\.forzaOmbra\.value = liscio\(0\.15, 0\.7, k\.sole\.g\) \* \(1 - B\)/.test(met));
  ok('nuvole: dentro la nuvola il mondo si fa latte con le misure del 17/12 (`LATTE_DENS` 0,0022, `LATTE_MESCOLA` 0,55: a 1200 m, a livello delle cime, non diventa tutto bianco) e i cumuli grandi restano alla misura giusta (largo 450-600, alto 0,85-0,4)', /LATTE_DENS = 0\.0022, LATTE_MESCOLA = 0\.55/.test(sce) && /scena\.fog\.density = comuni\.nebbiaDens\.value = scena\.fog\.density \+ nebbiaNube \* LATTE_DENS/.test(sce) && /grandi: \{[^\n]*largo: \[450, 600\], alto: \[0\.85, 0\.4\]/.test(nuv));
  ok('luce e ombra: nessuna forma costruita nel codice (niente scatole, cilindri o sfere: solo teli e nastri con lo shader) e prova-luce-aria.mjs nella catena di build', !/BoxGeometry|CylinderGeometry|SphereGeometry|LatheGeometry|ExtrudeGeometry/.test(luc + omb) && /prova-luce-aria\.mjs/.test(pk));
} catch (e) { ok('blocco 65: la luce nell\'aria e i cumuli' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

// 66. LE ONDE VERE DEL MARE (16/12, rientrano 18/12, voce MA, solo grafica, nessuna regola nuova): il mare non è più una lastra ma una maglia ad anelli (28 m fino a 700 m, poi più larghi fino a 30 km, circa 10.000
//     triangoli, `anelliMare`) e il suo vertex shader alza e abbassa i vertici con due onde lunghe (0,35 m a mare calmo, fino a 2,75 m col temporale, piatte oltre 1 km e nei bassi fondali); `onda.js` ha la stessa formula e le
//     navi salgono e scendono con l'acqua lungo tutto lo scafo (`altezzaOnda`, `ondaScafo`), il loro taglio al pelo dell'acqua scende con la tempesta (`PELO_ACQUA.constant`). Il mare segue la camera a scatti di 40 m (la maglia fitta). Maglia e formula le prova
//     prova-onda.mjs (nella build); qui i collegamenti nei sorgenti. NON tornata la scorta della portaerei che segue l'onda (`deScorta`, dentro la voce PO «scorta col timone»).
try {
  const mar = leggi('src/grafica/mare.js'), ond = leggi('src/grafica/onda.js'), n3d = leggi('src/nemici3d.js'), sce = leggi('src/scena.js'), pk = leggi('../../../package.json');
  ok('onde: il mare è la maglia ad anelli (`anelliMare`, non più una lastra di due triangoli), con lo shader dei vertici che legge il fondale e tiene piatta l\'acqua bassa, e riempie `ONDA` a ogni disegno', /new THREE\.Mesh\(anelliMare\(\), mat\)/.test(mar) && !/PlaneGeometry\(52000/.test(mar) && /smoothstep\(2\.0, 22\.0, prof\)/.test(mar) && /ONDA\.ora = mat\.uniforms\.ora\.value; ONDA\.tempesta = mat\.uniforms\.tempesta\.value; ONDA\.cx = cam\.position\.x; ONDA\.cz = cam\.position\.z;/.test(mar));
  ok('onde: il mare segue la camera a scatti di 40 m, quanto la maglia fitta (a scatti di 1 km come la lastra di prima, la camera uscirebbe dagli anelli fitti)', /mare\.position\.set\(Math\.round\(camera\.position\.x \/ 40\) \* 40, 0, Math\.round\(camera\.position\.z \/ 40\) \* 40\)/.test(sce));
  ok('onde: le navi salgono e scendono con l\'onda vera lungo tutto lo scafo (`ondaScafo`: quota e beccheggio della retta che segue l\'acqua in 5 punti, spenti in 10 s se affondano) e il loro taglio al pelo dell\'acqua scende con la tempesta (0,5 + 1,9 per `ONDA.tempesta`)', /ow = ondaScafo\(x, z, n\.fx, n\.fz, T\.lungo\)/.test(n3d) && /ow\.h \* kOnda/.test(n3d) && /ow\.bec \* kOnda/.test(n3d) && /kOnda = n\.vivo \? 1 : Math\.max\(0, 1 - giu \/ 10\)/.test(n3d) && /PELO_ACQUA\.constant = 0\.5 \+ 1\.9 \* ONDA\.tempesta;/.test(n3d) && /import \{ ondaScafo, ONDA \} from '\.\/grafica\/onda\.js'/.test(n3d) && /export function ondaScafo\(x, z, fx, fz, lungo\)/.test(ond) && /AFFONDO_TEMPESTA = 0\.6/.test(ond) && /- AFFONDO_TEMPESTA \* ONDA\.tempesta/.test(ond));
  ok('onde: nessuna forma costruita nel codice (solo la maglia del mare e una formula) e prova-onda.mjs nella catena di build', !/BoxGeometry|CylinderGeometry|SphereGeometry/.test(ond) && /export function altezzaOnda\(x, z\)/.test(ond) && /prova-onda\.mjs/.test(pk));
} catch (e) { ok('blocco 66: le onde vere del mare' + ' (errore nel controllo)', false, String(e.message).split('\n')[0]); }

console.log(errori ? `\n${errori} controlli falliti` : `\ntutto ok${inAttesa ? ` (${inAttesa} in attesa delle novità tolte)` : ''}`);
process.exit(errori ? 1 : 0);
