// Prove di regressione del 17/12 (Node, senza browser, pochi secondi): ognuna blocca un difetto già successo online.
//   node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-regressioni.mjs
// Parte da `npm run build` (e dal workflow): se una fallisce la pubblicazione si ferma. Ogni controllo dice quale difetto protegge.
import fs from 'node:fs'; import path from 'node:path';
const PAC = path.resolve(import.meta.dirname, '..');
const leggi = f => fs.readFileSync(path.join(PAC, f), 'utf8');
let errori = 0;
const ok = (nome, si, d = '') => { console.log(`${si ? 'ok  ' : 'NO  '} ${nome}${d ? '  ' + d : ''}`); if (!si) errori++; };

// 1. NUVOLE (17/12: «nuvole che riempiono il quadro»): un commit estraneo («Comparse») aveva allargato i cumuli grandi del 25-40%.
//    Tetto sulla larghezza e sull'altezza di ogni famiglia: più grandi di così coprono mezzo schermo dall'alto.
{
  const src = leggi('src/grafica/nuvole.js');
  const fam = {};
  for (const m of src.matchAll(/^\s{2}(grandi|piccole|mezzo):\s*\{[^}]*largo:\s*\[(\d+),\s*(\d+)\],\s*alto:\s*\[([\d.]+),\s*([\d.]+)\]/gm)) fam[m[1]] = { l: [+m[2], +m[3]], a: [+m[4], +m[5]] };
  const TETTO = { grandi: 620, piccole: 200, mezzo: 300 };
  for (const [k, t] of Object.entries(TETTO)) ok(`nuvole ${k}: larghezza massima ≤ ${t} m`, !!fam[k] && Math.max(...fam[k].l) <= t, fam[k] ? JSON.stringify(fam[k].l) : 'famiglia non trovata');
  ok('nuvole grandi: altezza relativa ≤ 0,9', !!fam.grandi && Math.max(...fam.grandi.a) <= 0.9);
}

// 2. SCIA DI CONDENSA ALTA del giocatore (17/12: «cunei bianchi» dalle punte delle ali, visti da dietro a 1500 m, la quota di partenza):
//    non deve nascere sotto i 1900 m, la quota di partenza del Dogfight è 1500.
{
  const m = /\(gp\.position\.y - (\d+)\) \/ 150/.exec(leggi('src/scena.js'));
  ok('scia alta del giocatore: parte sopra la quota di partenza (1500 m)', !!m && +m[1] >= 1700, m ? `soglia ${m[1]} m` : 'riga non trovata');
}

// 3. MARE (17/12: «mare con delle linee bianche»): le strisce di schiuma stirate si accendono solo in vera tempesta (≥ 0,65),
//    non col vento normale (la simulazione porta `tempesta` a 0,2-0,4 già a 6 m/s).
{
  const m = /smoothstep\(([\d.]+),\s*([\d.]+),\s*tempesta\)\s*\*\s*smoothstep\(20\.0,\s*40\.0,\s*prof\);[^\n]*\n\s*creste = max\(creste, stri/.exec(leggi('src/grafica/mare.js'));
  ok('mare: strisce di schiuma solo in vera tempesta', !!m && +m[1] >= 0.6, m ? `da ${m[1]}` : 'riga non trovata');
}

// 4. TRAILER (17/12: «aerei americani che sparano ad altri americani»): il trailer gira sempre col P-51D e gli Zero; con un aereo
//    giapponese in carriera i nemici si vestivano da americani. La copia della partita del trailer forza `aereo: 'p51'`.
{
  const src = leggi('src/apertura/apertura.js');
  ok('trailer: la partita delle riprese forza il P-51D', /partitaTrailer\s*=\s*\(\)\s*=>\s*Object\.create\(partita\(\),\s*\{\s*aereo:\s*\{\s*value:\s*'p51'/.test(src));
  ok('trailer: caricamento e trailer usano partitaTrailer', (src.match(/regia\.avvia\(partitaTrailer\(\)\)/g) || []).length >= 2);
}

// 5. KILL CAM (17/12: «la telecamera trema, si blocca, va in glitch»): al rallentatore la camera deve guardare il bersaglio dove lo si
//    DISEGNA (interpolato tra due passi), non la posizione dell'ultimo passo. Si prova il modulo vero con una scena finta.
{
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
}

// 6. RIENTRO ALLA BASE (17/12: «finisce le munizioni e non si capisce come ripartire»): c'è il cartello con le istruzioni, e in tutte le lingue.
{
  ok('cartello rientro: elemento nella pagina', /id="rtb"/.test(leggi('index.html')));
  ok('cartello rientro: acceso da main.js', /\$\('rtb'\)/.test(leggi('src/main.js')) && /OUT OF AMMO/.test(leggi('src/main.js')));
  for (const l of ['it', 'es', 'fr', 'de', 'ja', 'pt']) {
    const t = leggi(`src/lingua/${l}-hud.js`);
    ok(`cartello rientro: tradotto in ${l}`, /'OUT OF AMMO'/.test(t) && /LAND AT BASE TO REARM AND REFUEL/.test(t));
  }
}

// 7. FISCHIO TIPO LARSEN (17/12: «in volo ovunque va in Larsen»): la sirena dei tuffatori era un tono fisso a 690 Hz (e 1380, 2070) acceso
//    dagli Zero in picchiata a ogni inizio volo, e il sibilo del Merlin una sinusoide a volume 0,035. Misurato nel gioco vero: lo spettro
//    in volo non deve più avere picchi stretti a 690 Hz. Qui il controllo sul codice: sirena solo per D3A/SBD, ululato, volume basso.
{
  const g = leggi('src/audio/gioco.js'), im = leggi('src/audio/impatti.js'), mf = leggi('src/audio/motori-firma.js');
  ok('sirena: solo bombardieri in picchiata (d3a, sbd)', /SIRENA_MODELLI = new Set\(\['d3a', 'sbd'\]\)/.test(g) && /SIRENA_MODELLI\.has\(MODELLI_BATTAGLIA\[a\.m\]\)/.test(g));
  ok('sirena: il tono ulula (non fisso)', /Math\.sin\(ctx\.currentTime \* 5\.5\)/.test(im));
  const vol = /attiva \? ([\d.]+) \* volume/.exec(im), sib = /gb\.gain\.value = ([\d.]+) \* S\.sibilo/.exec(mf);
  ok('sirena: volume ≤ 0,3', !!vol && +vol[1] <= 0.3, vol ? vol[1] : '');
  ok('sibilo del motore: volume ≤ 0,015', !!sib && +sib[1] <= 0.015, sib ? sib[1] : '');
}

// 7b. SUONI DI IMPATTO E SCHIOCCHI (17/12, «suoni ancora da migliorare»): i colpi in mare/a terra e i proiettili che sfiorano erano muti.
//     Ora li fa audio/spruzzi.js (solo rumore filtrato e toni che SCENDONO: mai un oscillatore a frequenza fissa, per non rifare il fischio Larsen).
//     Misurato con `prova-audio.mjs --pagina=spruzzi` (banda 5-12 kHz +15 dB sugli spruzzi sul fondo del volo, picco < -6 dBFS); qui il controllo sul codice.
{
  const sp = leggi('src/audio/spruzzi.js'), g = leggi('src/audio/gioco.js');
  const osc = (sp.match(/createOscillator\(/g) || []).length, rampe = (sp.match(/frequency\.exponentialRampToValueAtTime/g) || []).length;
  ok('spruzzi: ogni oscillatore ha una rampa di frequenza (nessun tono fisso)', osc >= 1 && rampe >= osc, `${osc}/${rampe}`);
  ok("spruzzi: nessun oscillatore continuo (start senza stop)", !/\.start\(0\)/.test(sp) && /o\.stop\(/.test(sp));
  ok("spruzzi: collegati in gioco.js (lampo 'impatto' e proiettili sfiorati)", /case 'impatto':/.test(g) && /spruzzi\.spruzzo/.test(g) && /spruzzi\.schiocco/.test(g));
}

// 7c. ARIA (17/12): turbolenza, stanza di cabina, onda d'urto in audio/aria.js: solo rumore filtrato, nessun oscillatore (niente fischi).
//     Misurato con `prova-audio.mjs --pagina=aria` (buffet in picchiata e alti g +1,5 dB sul volo livellato, picchi del mix < -7,8 dBFS).
{
  const ar = leggi('src/audio/aria.js'), g = leggi('src/audio/gioco.js');
  ok('aria: nessun oscillatore (rumore filtrato, mai toni)', !/createOscillator\(/.test(ar));
  ok('aria: buffet, stanza e onda collegati in gioco.js', /ariaFx\?\.buffet/.test(g) && /ariaFx\?\.stanza/.test(g) && /ariaFx\?\.onda/.test(g));
  const k = /cupo\.g\.gain\.setTargetAtTime\(([\d.]+) \*/.exec(ar), m = /medio\.g\.gain\.setTargetAtTime\(([\d.]+) \*/.exec(ar);
  ok('aria: volume del buffet ≤ 0,2 (cupo) e ≤ 0,12 (medio)', !!k && !!m && +k[1] <= 0.2 && +m[1] <= 0.12);
}

// 8. TRAILER D'AVVIO INTERO (17/12: «l'hai tagliato»): all'avvio parte la versione intera (36 s); quella corta resta solo a WATCH INTRO se mai.
{
  const a = leggi('src/apertura/apertura.js');
  ok("trailer d'avvio: parte intero (avviaTrailer(false) in pronto)", /progresso\(1, 'READY'\);[\s\S]{0,200}avviaTrailer\(false\)/.test(a));
}

// 9. CAMERA DA DIETRO IN PROPORZIONE ALL'APERTURA (17/12: «i nuovi aerei non sono ben posizionati»): P-38 e TBF riempivano lo schermo 1,5 volte il
//    P-51D. Misurato nel browser con strumenti/prova-aerei-dietro-browser.mjs (tutti entro ±15 %); qui il controllo sul codice.
{
  const sc = leggi('src/scena.js');
  ok('camera dietro: distanza scalata con aperturaAereo / CHASE_APERTURA', /const sc = Math\.min\([\d.]+, Math\.max\(1, aperturaAereo \/ CHASE_APERTURA\)\)/.test(sc) && /\* sc - lag/.test(sc));
}

// 10. TRAILER BLOCCATO (17/12: «il video di presentazione è cambiato… l'hai tagliato»): durata, numero e confini delle scene sono quelli dell'originale
//     (36 s, 16 inquadrature). Se si cambia il copione apposta, si aggiorna questa tabella nello stesso commit.
{
  const { TRAILER, DURATA } = await import(new URL('../src/apertura/copione.js', import.meta.url).href);
  const ATTESE = [['gancio', 0, 3.1], ['squadriglia', 3.1, 6.06], ['elica', 6.06, 7.6], ['pilota', 7.6, 9.65], ['cabina', 9.65, 10.75], ['rottura', 10.75, 12.07], ['dal sole', 12.07, 14], ['virata', 14, 16], ['mirino', 16, 18.06], ['colpito', 18.06, 21], ['in mare', 21, 24.02], ['flotta', 24.02, 26], ['contraerea', 26, 27.7], ['picchiata', 27.7, 29.62], ['impatto', 29.62, 32.57], ['titolo', 32.57, 37]];
  const q = TRAILER.inquadrature;
  ok('trailer: durata 36 s', DURATA === 36 && TRAILER.durata === 36);
  ok('trailer: 16 inquadrature come l\'originale', q.length === ATTESE.length, q.length);
  ok('trailer: nomi e confini delle scene invariati', ATTESE.every((a, i) => q[i] && q[i].nome === a[0] && q[i].da === a[1] && q[i].a === a[2]));
}

// 11. PROPORZIONI DEGLI AEREI (17/12): apertura alare di ogni aereo del giocatore = quella vera (±3 %). L'inquadratura da dietro
//     (larghezza sullo schermo ±15 % dal P-51D) si misura nel browser con prova-aerei-dietro-browser.mjs.
{
  const { AEREI_GIOCO } = await import(new URL('../src/aerei/index.js', import.meta.url).href);
  const VERE = { p51: 11.28, f4u: 12.5, p38: 15.85, p47: 12.42, tbf: 16.5, sbd: 11.2, a6m: 12, jfight: 11 };   // sbd: il modello ha l'ala corta, scelta documentata in sbd.js
  const lista = Array.isArray(AEREI_GIOCO) ? AEREI_GIOCO : Object.values(AEREI_GIOCO);
  for (const a of lista) {
    if (a.id === 'p51') continue;   // il riferimento: modello fatto a mano, apertura 11,3 (CHASE_APERTURA)
    const vera = VERE[a.id];
    if (vera === undefined) { ok(`aereo ${a.id}: apertura nota`, false, 'aereo nuovo: aggiungerlo a VERE'); continue; }
    const m = a.preparazione && a.preparazione.misura;
    ok(`aereo ${a.id}: apertura ${m} m ≈ ${vera} m`, !!m && Math.abs(m - vera) / vera <= 0.03);
  }
}

console.log(errori ? `\n${errori} controlli falliti` : '\ntutto ok');
process.exit(errori ? 1 : 0);
