// Aurora Squadron: Pacific 1942 — controlla il registro degli aerei del giocatore (src/aerei/, 12/12 W1) prima della
// pubblicazione: se una scheda è incompleta, punta a un file che non c'è o manca dei crediti, la build si ferma.
//
// Ogni aereo pilotabile è UNA scheda, src/aerei/<id>.js (solo dati, niente three.js), elencata in src/aerei/index.js,
// più una riga di numeri della simulazione in src/sim/aerei-dati.js (velocità, virata, danno, corazza). Come si aggiunge
// un aereo, passo per passo: AGGIUNGERE-UN-AEREO.md. Qui si controlla:
//   elenco     ogni file src/aerei/*.js (tranne index.js) è nel registro, con l'id uguale al nome del file; id unici
//   campi      catalogo, modello, sagoma, cabina, occhi, attacchi, bocche, tettuccio, battaglia, crediti, e l'elica
//              (P-51D, costruttore 'mustang') o le eliche e la preparazione (gli altri, costruttore 'caccia'), con i
//              tipi giusti
//   file       il modello (.glb) e l'immagine della cabina (.webp) esistono
//   sim        la riga in sim/aerei-dati.js con tutti i CAMPI_SIM (numeri positivi), e nessuna riga senza scheda
//   crediti    ogni file dei crediti è nominato in CREDITS.md e il nome del menu sta nei crediti di index.html
//   sagoma     un aereo pronto ha la sua sagoma in src/menu/sagome.css (strumenti/crea-sagome.mjs la scrive)
//   regola     (Davide 4/12) un aereo pronto ha il tettuccio di vetro: senza, pronto deve essere false
// Dal 15/12 (N5, la catena completa per gli aerei nuovi) si controllano anche:
//   sigla      la sigla corta del selettore sopra FLY: c'è, al massimo 8 caratteri, uguale a catalogo.breve, unica
//   motore     suonoMotore è un tipo che l'audio sa suonare ('merlin', 'radiale'), le sue voci stanno nella banca dei suoni
//              (src/audio/banca-dati.js) e src/audio/gioco.js (MOTORE) suona lo stesso motore per quell'aereo
//   cabina     l'immagine è un WebP vero e grande come tutte le altre (CABINA in grafica/cabine.js); nessun file del gioco
//              chiede CABINA.url.<chiave> con una chiave che non è un id del registro (finirebbe su /undefined)
//   carrello   il modello del carrello (carrello-<id>.glb) c'è ed è un .glb valido: lo monta grafica/carrello.js
//   vetro      (regola permanente di Davide) tettuccio di vetro trasparente col pilota dentro: dichiarato nella scheda,
//              coerente con le misure del tettuccio e con il codice che lo disegna (grafica/tettuccio.js: materiale
//              trasparente, e chi lo monta in grafica/mustang.js e grafica/caccia.js lo chiama e siede il pilota)
// Gli errori fermano la build; gli avvisi (stampati prima dell'esito) no.
//
// Uso: node app-sorgenti/aurora-squadron/pacifico/strumenti/controlla-aerei.mjs
// Esce con 1 e l'elenco degli errori se qualcosa non va.

import { readFileSync, readdirSync, existsSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join, basename } from 'node:path';
import { AEREI_GIOCO, PRIMO } from '../src/aerei/index.js';
import { AEREI, CAMPI_SIM } from '../src/sim/aerei-dati.js';
import { BANCA } from '../src/audio/banca-dati.js';       // solo dati: la banca dei suoni registrati
import { CABINA } from '../src/grafica/cabine.js';        // solo dati: la misura comune delle immagini di cabina

const qui = dirname(fileURLToPath(import.meta.url));
const gioco = join(qui, '..');
const errori = [];
const avvisi = [];
const sbaglia = (id, testo) => errori.push(`${id}: ${testo}`);
const avverti = (id, testo) => avvisi.push(`${id}: ${testo}`);

const numero = v => typeof v === 'number' && Number.isFinite(v);
const punto = (v, n = 3) => Array.isArray(v) && v.length === n && v.every(numero);
const testo = v => typeof v === 'string' && v.trim().length > 0;
const coppie = v => Array.isArray(v) && v.length >= 2 && v.every(p => punto(p, 2));
// un URL di new URL(…, import.meta.url): in Node è un file://
const percorso = u => { try { return fileURLToPath(u); } catch { return null; } };

// ---- piccoli lettori di file, senza librerie (la build gira senza three.js né gltf-transform)
// un .glb: l'intestazione «glTF», la lunghezza giusta e il blocco JSON (i nomi dei nodi servono al carrello)
function leggiGlb(file) {
  const b = readFileSync(file);
  if (b.length < 20 || b.toString('latin1', 0, 4) !== 'glTF') return { errore: 'non è un file .glb (manca l\'intestazione glTF)' };
  if (b.readUInt32LE(8) !== b.length) return { errore: `è troncato o corrotto (l'intestazione dice ${b.readUInt32LE(8)} byte, ce ne sono ${b.length})` };
  const lunghezza = b.readUInt32LE(12);
  if (b.toString('latin1', 16, 20) !== 'JSON') return { errore: 'manca il blocco JSON' };
  try { return { json: JSON.parse(b.toString('utf8', 20, 20 + lunghezza)) }; } catch { return { errore: 'il blocco JSON non si legge' }; }
}
// un .webp: larghezza e altezza dall'intestazione (VP8X, VP8L o VP8); null se non è un WebP
function misuraWebp(b) {
  if (b.length < 30 || b.toString('latin1', 0, 4) !== 'RIFF' || b.toString('latin1', 8, 12) !== 'WEBP') return null;
  const tipo = b.toString('latin1', 12, 16);
  if (tipo === 'VP8X') return [1 + b.readUIntLE(24, 3), 1 + b.readUIntLE(27, 3)];
  if (tipo === 'VP8L' && b[20] === 0x2f) { const v = b.readUInt32LE(21); return [1 + (v & 0x3fff), 1 + ((v >> 14) & 0x3fff)]; }
  if (tipo === 'VP8 ' && b[23] === 0x9d && b[24] === 0x01 && b[25] === 0x2a) return [b.readUInt16LE(26) & 0x3fff, b.readUInt16LE(28) & 0x3fff];
  return null;
}
// il corpo di una funzione esportata (da «export function nome(» alla prima graffa chiusa a inizio riga), o null
function corpoFunzione(sorgente, nome) {
  const i = sorgente.indexOf(`export function ${nome}(`);
  if (i < 0) return null;
  const f = sorgente.indexOf('\n}', i);
  return sorgente.slice(i, f < 0 ? undefined : f + 2);
}
// tutti i .js di una cartella, a ogni profondità
function elencaJs(dir) {
  const fuori = [];
  for (const e of readdirSync(dir, { withFileTypes: true })) {
    const p = join(dir, e.name);
    if (e.isDirectory()) fuori.push(...elencaJs(p));
    else if (e.name.endsWith('.js')) fuori.push(p);
  }
  return fuori;
}
const leggi = rel => { try { return readFileSync(join(gioco, rel), 'utf8'); } catch { return null; } };

// i motori che l'audio del giocatore sa suonare (src/audio/gioco.js): tipo → le voci della banca dei suoni (foglio «motori»)
const MOTORI = { merlin: ['merlinBasso', 'merlinAlto'], radiale: ['radiale'] };
// il tettuccio non è «opaco» se il suo materiale lascia passare almeno il 40% della luce (oggi 0,35 di opacità)
const OPACITA_MAX = 0.6;

const CREDITI = readFileSync(join(gioco, 'CREDITS.md'), 'utf8');
const MENU = readFileSync(join(gioco, 'index.html'), 'utf8');
const SAGOME = readFileSync(join(gioco, 'src/menu/sagome.css'), 'utf8');

// ---- elenco: i file della cartella contro il registro
const cartella = readdirSync(join(gioco, 'src/aerei')).filter(f => f.endsWith('.js') && f !== 'index.js').map(f => basename(f, '.js'));
const ids = AEREI_GIOCO.map(s => s && s.id);
for (const f of cartella) if (!ids.includes(f)) sbaglia(f, `src/aerei/${f}.js non è nel registro: aggiungilo in src/aerei/index.js`);
for (const id of ids) if (!cartella.includes(id)) sbaglia(id, `nel registro ma non c'è il file src/aerei/${id}.js (l'id deve essere il nome del file)`);
const doppi = ids.filter((id, i) => ids.indexOf(id) !== i);
for (const id of new Set(doppi)) sbaglia(id, 'id ripetuto nel registro');
if (!ids.includes(PRIMO)) sbaglia(PRIMO, 'PRIMO (src/aerei/index.js) non è nel registro');

// ---- le sigle sono uniche (il selettore sopra FLY le mostra grandi: due uguali non si distinguono)
const sigle = AEREI_GIOCO.map(s => s && s.sigla).filter(testo);
for (const sg of new Set(sigle.filter((x, i) => sigle.indexOf(x) !== i))) sbaglia(sg, 'sigla ripetuta: ogni aereo ha la sua');

// ---- il motore: la banca dei suoni e la tabella di src/audio/gioco.js
for (const [tipo, voci] of Object.entries(MOTORI)) for (const v of voci) {
  const c = BANCA.motori && BANCA.motori.voci && BANCA.motori.voci[v] && BANCA.motori.voci[v].ciclo;
  if (!Array.isArray(c) || !c.every(numero) || c.length !== 2 || !(c[0] >= 0 && c[0] < c[1] && c[1] <= BANCA.motori.durata)) {
    sbaglia(`motore ${tipo}`, `la voce «${v}» non è nella banca dei suoni (src/audio/banca-dati.js, foglio «motori») o il suo anello non è valido: il motore non si sentirebbe`);
  }
}
// gioco.js decide davvero quale motore suona per ogni aereo (const MOTORE = { p51: 'merlin', … }): deve coincidere con la scheda.
// Se un giorno legge la scheda direttamente la tabella sparisce e questo controllo si ferma da solo
const GIOCO_AUDIO = leggi('src/audio/gioco.js');
const mTab = GIOCO_AUDIO && GIOCO_AUDIO.match(/const MOTORE = \{([^}]*)\}/);
const tabellaMotori = mTab ? Object.fromEntries([...mTab[1].matchAll(/([a-z0-9]+)\s*:\s*'([a-z]+)'/g)].map(m => [m[1], m[2]])) : null;

// ---- il vetro del tettuccio: il codice che lo disegna (regola permanente di Davide del 4/12)
const TETTUCCIO = leggi('src/grafica/tettuccio.js');
if (!TETTUCCIO) sbaglia('vetro', 'src/grafica/tettuccio.js non si legge');
else {
  const mat = corpoFunzione(TETTUCCIO, 'materialeVetro');
  const op = mat && mat.match(/opacity:\s*([0-9.]+)/);
  if (!mat) sbaglia('vetro', 'grafica/tettuccio.js non ha più materialeVetro(): chi lo cerca per controllare il vetro non lo trova');
  else if (!/transparent:\s*true/.test(mat)) sbaglia('vetro', 'il materiale del tettuccio (materialeVetro, grafica/tettuccio.js) non è trasparente: la regola di Davide del 4/12 vuole il vetro, mai opaco');
  else if (!op || !(Number(op[1]) > 0 && Number(op[1]) <= OPACITA_MAX)) sbaglia('vetro', `l'opacità del vetro (${op ? op[1] : 'non trovata'}) deve stare tra 0 (escluso) e ${OPACITA_MAX}: più opaco non si vede il pilota`);
  // ogni costruttore del tettuccio usa quel materiale e mette dentro la testa del pilota
  for (const nome of ['creaTettuccio', 'creaTettuccioDalFile']) {
    const f = corpoFunzione(TETTUCCIO, nome);
    if (!f) sbaglia('vetro', `grafica/tettuccio.js non ha più ${nome}()`);
    else {
      if (!f.includes('materialeVetro()')) sbaglia('vetro', `${nome}() non usa materialeVetro(): il tettuccio non sarebbe di vetro trasparente`);
      if (!/TestaPilota|postoPilota/.test(f)) sbaglia('vetro', `${nome}() non mette la testa del pilota sotto il vetro`);
    }
  }
}
// chi monta l'aereo chiama il costruttore del tettuccio e siede il pilota
const COSTRUTTORI = { mustang: ['src/grafica/mustang.js', 'creaTettuccio('], caccia: ['src/grafica/caccia.js', 'creaTettuccioDalFile('] };
for (const k of new Set(AEREI_GIOCO.map(s => s && s.modello && s.modello.costruttore).filter(c => COSTRUTTORI[c]))) {
  const [rel, chiamata] = COSTRUTTORI[k], src = leggi(rel);
  if (!src) sbaglia('vetro', `${rel} non si legge`);
  else {
    if (!src.includes(chiamata)) sbaglia('vetro', `${rel} non chiama ${chiamata}…): gli aerei col costruttore «${k}» non avrebbero il tettuccio di vetro`);
    if (!src.includes('siediPilota')) sbaglia('vetro', `${rel} non siede il pilota (siediPilota): il tettuccio sarebbe vuoto`);
  }
}
// il pilota di Meshy: se il suo file manca il gioco ripiega su quello fatto in codice (si vede lo stesso), ma conviene saperlo
const PILOTA = leggi('src/grafica/pilota-vivo.js');
if (PILOTA) for (const m of PILOTA.matchAll(/new URL\('(\.\.\/modelli\/[^']+\.glb)'/g)) {
  if (!existsSync(join(gioco, 'src/grafica', m[1]))) avverti('pilota', `${m[1]} non c'è: il pilota sarà quello fatto in codice, più povero`);
}

// ---- la cabina: nessun file del gioco chiede un'immagine con una chiave che non è un id del registro
// (12/12: apertura.js chiedeva CABINA.url.p51d, ma l'id è p51: la richiesta finiva su /undefined)
for (const f of elencaJs(join(gioco, 'src'))) {
  const righe = readFileSync(f, 'utf8').split('\n');
  righe.forEach((riga, i) => {
    for (const m of riga.matchAll(/CABINA\.url(?:\.([A-Za-z_$][\w$]*)|\[\s*(['"`])([^'"`$]+)\2\s*\])/g)) {
      const chiave = m[1] || m[3];
      if (!ids.includes(chiave)) sbaglia('cabina', `${f.slice(gioco.length + 1)}:${i + 1} chiede CABINA.url.${chiave}, ma nel registro non c'è un aereo «${chiave}» (gli id sono ${ids.join(', ')}): la richiesta finirebbe su /undefined`);
    }
  });
}

// ---- ogni scheda
for (const s of AEREI_GIOCO) {
  const id = s && s.id;
  if (!testo(id) || !/^[a-z0-9]+$/.test(id)) { sbaglia(String(id), 'id mancante o non fatto solo di lettere minuscole e cifre'); continue; }

  // catalogo (la voce dell'hangar)
  const c = s.catalogo;
  if (!c) sbaglia(id, 'manca catalogo');
  else {
    if (!testo(c.nome)) sbaglia(id, 'catalogo.nome mancante');
    if (!testo(c.breve) || c.breve.length > 8) sbaglia(id, 'catalogo.breve mancante o più lungo di 8 caratteri (sta sotto la sagoma)');
    if (!['free', 'punti', 'premium'].includes(c.tipo)) sbaglia(id, `catalogo.tipo «${c.tipo}»: deve essere free, punti o premium`);
    if (!numero(c.punti) || c.punti < 0) sbaglia(id, 'catalogo.punti deve essere un numero ≥ 0');
    if (typeof c.pronto !== 'boolean') sbaglia(id, 'catalogo.pronto deve essere true o false');
    if (!testo(c.testo)) sbaglia(id, 'catalogo.testo mancante (la frase dell\'hangar, in inglese)');
    if (id === PRIMO && c.tipo !== 'free') sbaglia(id, 'il primo aereo deve essere free: è quello con cui si parte');
  }

  // modello e chi lo monta
  const m = s.modello;
  let modelloGlb = null;   // il modello letto (intestazione e nodi), se c'è
  if (!m || !['mustang', 'caccia'].includes(m.costruttore)) sbaglia(id, 'modello.costruttore deve essere mustang o caccia');
  const glb = m && percorso(m.file);
  if (!glb || !glb.endsWith('.glb')) sbaglia(id, 'modello.file deve essere new URL(\'../modelli/<nome>.glb\', import.meta.url).href');
  else if (!existsSync(glb)) sbaglia(id, `il modello ${basename(glb)} non c'è in src/modelli/`);
  else { modelloGlb = leggiGlb(glb); if (modelloGlb.errore) sbaglia(id, `il modello ${basename(glb)} ${modelloGlb.errore}`); }

  // sagoma e cabina
  if (!s.sagoma || !numero(s.sagoma.giro)) sbaglia(id, 'sagoma.giro deve essere un numero (gradi, 0 se il muso è già in su)');
  const webp = percorso(s.cabina);
  if (!webp || !webp.endsWith('.webp')) sbaglia(id, 'cabina deve essere new URL(\'../grafica/cabine/<nome>.webp\', import.meta.url).href');
  else if (!existsSync(webp)) sbaglia(id, `l'immagine della cabina ${basename(webp)} non c'è in src/grafica/cabine/`);
  else {
    const mis = misuraWebp(readFileSync(webp));
    if (!mis) sbaglia(id, `l'immagine della cabina ${basename(webp)} non è un WebP valido`);
    else if (mis[0] !== CABINA.largo || mis[1] !== CABINA.alto) sbaglia(id, `la cabina ${basename(webp)} è ${mis[0]}×${mis[1]}: tutte devono essere ${CABINA.largo}×${CABINA.alto} (grafica/cabine.js: hud.js le mette alla scala vera degli angoli)`);
  }
  if (CABINA.url[id] !== s.cabina) sbaglia(id, 'CABINA.url (grafica/cabine.js) non ha la cabina di questa scheda: è il registro che la compila, controlla che l\'aereo sia in AEREI_GIOCO');

  // la sigla del selettore (N6): la stessa di catalogo.breve
  if (!testo(s.sigla) || s.sigla.length > 8) sbaglia(id, 'manca la sigla (o è più lunga di 8 caratteri): è il nome corto grande del selettore sopra FLY, es. «P-51D»');
  else if (c && s.sigla !== c.breve) sbaglia(id, `sigla «${s.sigla}» diversa da catalogo.breve «${c.breve}»: hangar e selettore mostrerebbero due nomi per lo stesso aereo`);

  // il suono del motore (N5): un tipo che l'audio sa suonare, con le sue voci nella banca; gioco.js deve suonare lo stesso
  if (!MOTORI[s.suonoMotore]) sbaglia(id, `suonoMotore «${s.suonoMotore}» non esiste: deve essere ${Object.keys(MOTORI).map(k => `«${k}»`).join(' o ')} (i motori registrati in src/audio/banca-dati.js; un motore nuovo si aggiunge prima all'audio)`);
  else if (tabellaMotori) {
    if (!tabellaMotori[id]) sbaglia(id, `src/audio/gioco.js (MOTORE) non conosce l'aereo: sentirebbe il Merlin di riserva invece di «${s.suonoMotore}». Aggiungi ${id}: '${s.suonoMotore}' (solo audio)`);
    else if (tabellaMotori[id] !== s.suonoMotore) sbaglia(id, `la scheda dice suonoMotore «${s.suonoMotore}» ma src/audio/gioco.js (MOTORE) suona «${tabellaMotori[id]}»: deve essere lo stesso`);
  }

  // il carrello (N2): il suo modello (strumenti/prepara-carrello.mjs) è a parte, grafica/carrello.js lo monta nel gruppo
  // «Carrello» del clone e lo muove quando la simulazione mette `carrello` vero nello stato del volo
  if (!testo(s.carrello)) sbaglia(id, `carrello deve essere l'indirizzo del modello del carrello: new URL('../modelli/carrello-${id}.glb', import.meta.url).href (strumenti/prepara-carrello.mjs lo prepara, AGGIUNGERE-UN-AEREO.md)`);
  else {
    const f = percorso(s.carrello);
    if (!f || !existsSync(f)) sbaglia(id, `il carrello punta a un file che non c'è (${s.carrello})`);
    else { const g = leggiGlb(f); if (g.errore) sbaglia(id, `il modello del carrello ${g.errore}`); else if (!(g.json.nodes || []).length) sbaglia(id, 'il modello del carrello è vuoto (nessun nodo)'); }
  }

  // il vetro del tettuccio (regola permanente di Davide del 4/12): dichiarato, e coerente con le misure del tettuccio
  const vt = s.vetro;
  if (!vt || typeof vt.trasparente !== 'boolean' || typeof vt.pilota !== 'boolean') sbaglia(id, 'vetro deve essere { trasparente: true, pilota: true } (il tettuccio è di vetro trasparente col pilota dentro: regola di Davide del 4/12)');
  else if (!vt.trasparente || !vt.pilota) {
    const cosa = [!vt.trasparente && 'tettuccio non di vetro trasparente', !vt.pilota && 'senza pilota visibile'].filter(Boolean).join(' e ');
    if (c && c.pronto) sbaglia(id, `pronto ma ${cosa}: l'aereo del giocatore visto da fuori ha SEMPRE il tettuccio di vetro trasparente col pilota dentro (regola di Davide, permanente). Finché non ce l'ha, pronto: false`);
    else avverti(id, `${cosa}: va bene finché pronto è false, poi il controllo ferma la build`);
  }

  // occhi, visuali, canne
  if (!punto(s.occhi)) sbaglia(id, 'occhi deve essere [x, y, z]');
  for (const k of ['dorso', 'ala', 'muso', 'coda']) if (!s.attacchi || !punto(s.attacchi[k])) sbaglia(id, `attacchi.${k} deve essere [x, y, z]`);
  if (!Array.isArray(s.bocche) || s.bocche.length < 1 || !s.bocche.every(b => punto(b))) sbaglia(id, 'bocche deve essere una lista di [x, y, z] (le canne dell\'ala destra)');

  // elica (P-51D) o eliche (gli altri) e tettuccio, nella forma che il loro costruttore legge
  const t = s.tettuccio;
  if (m && m.costruttore === 'mustang') {
    const e = s.elica;
    if (!e || !numero(e.faccia) || !numero(e.disco) || !numero(e.raggio) || !Number.isInteger(e.pale) || !coppie(e.ogiva)) sbaglia(id, 'elica {faccia, disco, raggio, pale, ogiva} incompleta');
    if (t && (![t.da, t.arco, t.a, t.pilotaZ, t.palpebra].every(numero) || !coppie(t.bordo) || !coppie(t.cima) || !coppie(t.pianta))) sbaglia(id, 'tettuccio {da, arco, a, bordo, cima, pilotaZ, palpebra, pianta} incompleto');
  } else if (m && m.costruttore === 'caccia') {
    const e = s.eliche;
    if (!Array.isArray(e) || e.length < 1 || !e.every(x => x && [x.x, x.z, x.raggio].every(numero) && Number.isInteger(x.pale) && (x.verso === 1 || x.verso === -1))) sbaglia(id, 'eliche deve essere una lista di {x, z, pale, raggio, verso: 1 o −1}');
    if (t && (![t.da, t.arco, t.a, t.xmax, t.alto, t.pilotaZ, t.palpebra].every(numero) || !coppie(t.bordo) || !Array.isArray(t.archi) || !t.archi.every(numero) || !testo(t.telaio))) sbaglia(id, 'tettuccio {da, arco, a, bordo, xmax, alto, archi, pilotaZ, palpebra, telaio} incompleto');
    // come si prepara il modello (strumenti/prepara-caccia.mjs e cuoci-dettagli.mjs la leggono da qui)
    const p = s.preparazione;
    if (!p || ![p.misura, p.beccheggio].every(numero) || !Array.isArray(p.dischi) || !p.dischi.every(d => punto(d)) || !['carrello', 'sotto', 'pale'].every(k => Array.isArray(p[k]))) sbaglia(id, 'preparazione {misura, beccheggio, dischi, carrello, sotto, pale} incompleta (strumenti/prepara-caccia.mjs)');
  }
  // le misure del tettuccio si tengono: il vetro va da `da` ad `a` con l'arco in mezzo, il bordo lo copre tutto, il pilota e
  // gli occhi stanno sotto il vetro (creaTettuccio e creaTettuccioDalFile leggono proprio questi numeri)
  if (t && [t.da, t.arco, t.a, t.pilotaZ].every(numero) && coppie(t.bordo)) {
    const zs = t.bordo.map(b => b[0]);
    if (!(t.da < t.arco && t.arco < t.a)) sbaglia(id, `tettuccio: servono da < arco < a (oggi ${t.da}, ${t.arco}, ${t.a})`);
    if (!(t.pilotaZ > t.da && t.pilotaZ < t.a)) sbaglia(id, `tettuccio.pilotaZ ${t.pilotaZ} non sta sotto il vetro (da ${t.da} a ${t.a}): il pilota sarebbe fuori dal tettuccio`);
    if (punto(s.occhi) && !(s.occhi[2] >= t.da && s.occhi[2] <= t.a)) sbaglia(id, `occhi (z ${s.occhi[2]}) fuori dal tettuccio (da ${t.da} a ${t.a}): la visuale COCKPIT guarderebbe da fuori del vetro`);
    if (zs.some((z, i) => i && z <= zs[i - 1])) sbaglia(id, 'tettuccio.bordo: le z devono crescere (da davanti verso la coda)');
    if (zs[0] > t.da || zs[zs.length - 1] < t.a) sbaglia(id, `tettuccio.bordo (z da ${zs[0]} a ${zs[zs.length - 1]}) non copre tutto il vetro (da ${t.da} a ${t.a}): il bordo comincia 2 cm prima di da e finisce 2 cm dopo a`);
    if (Array.isArray(t.archi) && t.archi.some(z => z < t.da || z > t.a)) sbaglia(id, 'tettuccio.archi: un arco del telaio sta fuori dal vetro');
  }
  // la regola del 4/12: l'aereo del giocatore visto da fuori ha il tettuccio di vetro col pilota dentro
  if (c && c.pronto && !t) sbaglia(id, 'pronto senza tettuccio: un aereo del giocatore deve avere il tettuccio di vetro col pilota (regola di Davide del 4/12), altrimenti pronto: false');

  // lo stesso aereo nella battaglia
  const b = s.battaglia;
  if (!b || !testo(b.modello)) sbaglia(id, 'battaglia.modello mancante (il nome in grafica/flotta.js, FLOTTA)');
  else {
    const scatola = x => x && punto(x.x, 2) && punto(x.z, 2) && numero(x.sotto) && (x.gambe === undefined || numero(x.gambe));
    if (!Array.isArray(b.carrello) || !b.carrello.every(scatola)) sbaglia(id, 'battaglia.carrello deve essere una lista (anche vuota) di {x: [da, a], z: [da, a], sotto, gambe?}');
    const e = b.elica;
    if (e !== null && !(e && punto(e.asse, 2) && [e.z, e.raggio].every(numero) && Number.isInteger(e.pale) && Array.isArray(e.tagli) && e.tagli.every(x => punto(x, 3)))) sbaglia(id, 'battaglia.elica deve essere null o {asse: [x, y], z, raggio, pale, tagli: [[da, a, r]]}');
  }

  // crediti
  const cr = s.crediti;
  if (!cr || !Array.isArray(cr.file) || cr.file.length < 1 || !cr.file.every(testo) || !testo(cr.menu)) sbaglia(id, 'crediti {file: [...], menu} incompleto');
  else {
    for (const f of cr.file) if (!CREDITI.includes(f)) sbaglia(id, `${f} non è nominato in CREDITS.md (ogni risorsa ha la sua riga, con autore e licenza)`);
    if (!MENU.includes(cr.menu)) sbaglia(id, `«${cr.menu}» non è nei crediti del menu (index.html)`);
    if (glb && !cr.file.includes(basename(glb))) sbaglia(id, `crediti.file non contiene il modello ${basename(glb)}`);
    if (webp && !cr.file.includes(basename(webp))) sbaglia(id, `crediti.file non contiene la cabina ${basename(webp)}`);
  }

  // sagoma nel selettore sopra FLY
  if (c && c.pronto && !SAGOME.includes(`data-sagoma="${id}"`)) sbaglia(id, 'manca la sagoma in src/menu/sagome.css: node strumenti/crea-sagome.mjs');

  // la riga della simulazione
  const r = AEREI[id];
  if (!r) sbaglia(id, 'manca la riga in src/sim/aerei-dati.js');
  else for (const k of CAMPI_SIM) if (!numero(r[k]) || r[k] <= 0) sbaglia(id, `sim/aerei-dati.js: ${k} deve essere un numero > 0`);
}
for (const id of Object.keys(AEREI)) if (!ids.includes(id)) sbaglia(id, 'riga in src/sim/aerei-dati.js senza la sua scheda in src/aerei/');

// (18/12) le VARIANTI: un aereo che è lo stesso aereo di un altro con un altro modello (campo `variante: '<id del base>'` nella scheda: il P-47D
// razorback di «Olive Thunderbolt» è il P-47, lo Zero «TSU-46» è l'A6M). Non è un aereo nuovo: stessi numeri di volo, stessi punti per aprirlo, stesso
// motore, stessa fazione; cambiano modello, carrello e livrea (e `ruote`, che è del carrello). Così non nascono due P-47 o due Zero con prestazioni
// diverse per caso, e la parentela resta scritta e controllata. Un aereo davvero nuovo non ha `variante`.
for (const s of AEREI_GIOCO) {
  if (!s || s.variante === undefined) continue;
  const id = s.id, base = AEREI_GIOCO.find(b => b && b.id === s.variante);
  if (!testo(s.variante)) { sbaglia(id, 'variante deve essere l\'id (testo) dell\'aereo di cui è una variante'); continue; }
  if (!base) { sbaglia(id, `variante «${s.variante}»: non c'è una scheda con quell'id`); continue; }
  if (base.variante !== undefined) sbaglia(id, `variante «${s.variante}»: anche quello è una variante (la catena si ferma al primo aereo vero)`);
  if (base.id === id) sbaglia(id, 'una variante di sé stessa');
  if (s.catalogo && base.catalogo && (s.catalogo.tipo !== base.catalogo.tipo || s.catalogo.punti !== base.catalogo.punti)) sbaglia(id, `variante di ${base.id}: si apre come lui (tipo e punti di catalogo uguali: ${base.catalogo.tipo}, ${base.catalogo.punti})`);
  if (s.suonoMotore !== base.suonoMotore) sbaglia(id, `variante di ${base.id}: stesso motore (suonoMotore «${base.suonoMotore}»)`);
  const rs = AEREI[id], rb = AEREI[base.id];
  if (rs && rb) for (const k of CAMPI_SIM.filter(k => k !== 'ruote')) if (rs[k] !== rb[k]) sbaglia(id, `variante di ${base.id}: sim/aerei-dati.js ${k} deve essere uguale a quello di ${base.id} (${rb[k]}), è ${rs[k]}; solo \`ruote\` (misurato sul suo carrello) può cambiare`);
  if ((s.pilota || 'usa') !== (base.pilota || 'usa')) sbaglia(id, `variante di ${base.id}: stesso pilota (fazione), ${base.pilota || 'usa'}`);
}

if (avvisi.length) for (const a of avvisi) console.warn(`controlla-aerei: avviso — ${a}`);
if (errori.length) {
  console.error(`controlla-aerei: ${errori.length} errori nel registro degli aerei (come si fa: AGGIUNGERE-UN-AEREO.md)`);
  for (const e of errori) console.error('  ' + e);
  process.exit(1);
}
console.log(`controlla-aerei: ${AEREI_GIOCO.length} aerei in regola (${ids.join(', ')})`);
