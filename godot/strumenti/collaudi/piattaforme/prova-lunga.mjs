#!/usr/bin/env node
// Prova lunga (cancello G6): il gioco resta in volo nella battaglia aperta («atollo», che va avanti senza fine e in fase di prova non fa
// cadere chi gioca) e ogni 20 secondi si guarda se la memoria cresce e se la pagina si ricarica o si chiude. Server, spia e browser sono
// quelli di prova-browser.mjs; la pagina si prepara come è scritto in testa a quel file.
//   node godot/strumenti/collaudi/piattaforme/prova-lunga.mjs [--minuti 15] [--motore chromium|webkit|safari] [--formati iphone,android]
//        [--cartella godot-prove/pacchi/pagina-web] [--riscaldamento 3] [--guasto ricarica|errore: controprova dal vero, deve uscire 1]
//   node godot/strumenti/collaudi/piattaforme/prova-lunga.mjs --autoprova      # il giudizio sa diventare rosso?
// Passa se: zero ricariche e chiusure, nessun errore, al più 2 programmi della scheda grafica preparati in volo, e dal minuto 3 alla fine
// la memoria non cresce più di 150 MB né del 15%.
// Scrive godot-prove/uscite/lunga-<motore>/resoconto.json, il diario della pagina e qualche foto. Uscite: 0 bene, 1 difetto, 2 non verificato.
// Con la scheda grafica finta (cloud, GitHub) il gioco va piano: quanti fotogrammi fa non si giudica, basta che ne faccia.
import fs from 'node:fs';
import path from 'node:path';
import { RADICE } from '../comune.mjs';
import { apri, leggiScheda, leggiTela, megabyte, processi, RIGHE_GUASTE, SCHERMI, servi } from './prova-browser.mjs';

const TETTO_MB = 150, TETTO_PARTI = 0.15, OGNI_S = 20, MB = 1024 * 1024;
// programmi della scheda grafica preparati in pieno volo (ognuno è uno scatto su un telefono): ciò che nasce a metà battaglia va disegnato prima
const TETTO_PROGRAMMI = 2;
const MEMORIE = { pagina: 'pagina', gpu: 'scheda grafica', wasm: 'WebAssembly', immagini: 'immagini' };
const NECESSARIE = ['pagina', 'wasm'];   // senza queste la prova non vale; le altre non ci sono dappertutto
// «chiuso da solo» lo scrive la pagina (pagina.js) quando il gioco muore e lei resta aperta
const guasta = (riga) => RIGHE_GUASTE.test(riga) || riga.startsWith('chiuso da solo');

const mediana = (v) => { const o = [...v].sort((a, b) => a - b); return (o[(o.length - 1) >> 1] + o[o.length >> 1]) / 2; };

/** Il giudizio, solo sui numeri raccolti. `campioni`: { minuto, fotogrammi, pagina, gpu, wasm, immagini }, memorie in MB (null = non letta). */
export function giudica({ campioni, minuti, riscaldamento = 3, ricariche = 0, chiusure = 0, errori = [], interrotta = [], nati = [] }) {
  const difetti = [], nonVerificato = [...interrotta], crescita = {};
  if (nati.length > TETTO_PROGRAMMI) difetti.push(`preparati in volo ${nati.length} programmi della scheda grafica, il tetto è ${TETTO_PROGRAMMI}`);
  if (ricariche) difetti.push(`la pagina si è ricaricata (${ricariche})`);
  if (chiusure) difetti.push(`la pagina si è chiusa (${chiusure})`);
  if (errori.length) difetti.push(`errori in console (${errori.length} diversi), il primo: ${errori[0]}`);
  const fermi = campioni.filter((c) => c.fotogrammi === 0).length;
  if (fermi) difetti.push(`il gioco si è fermato: ${fermi} volte nessun fotogramma nuovo`);
  const ultimo = campioni.at(-1)?.minuto ?? 0;
  if (ultimo < minuti - 0.5) nonVerificato.push(`la prova è arrivata al minuto ${ultimo.toFixed(1)} invece che a ${minuti}`);
  for (const [k, nome] of Object.entries(MEMORIE)) {
    const letti = campioni.filter((c) => c[k] > 0), dopo = letti.filter((c) => c.minuto >= riscaldamento);
    if (dopo.length < 4 || dopo.at(-1).minuto - dopo[0].minuto < 0.9) {
      if (NECESSARIE.includes(k)) nonVerificato.push(letti.length ? `${nome}: troppo pochi campioni dopo il minuto ${riscaldamento} per giudicare la crescita` : `memoria «${nome}» mai letta`);
      continue;
    }
    // mediane di tre campioni (due se sono pochi): un picco da solo non fa testo, né all'inizio né alla fine
    const n = Math.min(3, dopo.length >> 1), da = mediana(dopo.slice(0, n).map((c) => c[k])), a = mediana(dopo.slice(-n).map((c) => c[k]));
    const c = crescita[k] = { da: Math.round(da), a: Math.round(a), mb: Math.round(a - da), percento: Math.round((a - da) / da * 1000) / 10, massimo: Math.round(Math.max(...letti.map((x) => x[k]))) };
    if (a - da > TETTO_MB || (a - da) / da > TETTO_PARTI)
      difetti.push(`memoria «${nome}» cresciuta di ${c.mb} MB (${c.percento}%) dal minuto ${riscaldamento} alla fine: il tetto è ${TETTO_MB} MB e ${TETTO_PARTI * 100}%`);
  }
  return { difetti, nonVerificato, crescita, codice: difetti.length ? 1 : nonVerificato.length ? 2 : 0 };
}

/** Casi inventati, buoni e guasti: il giudizio deve dare l'uscita giusta. */
function autoprova() {
  const serie = (pagina, n = 45) => Array.from({ length: n }, (_, i) => { const minuto = (i + 1) / 3; return { minuto, fotogrammi: 30, pagina: pagina(minuto), gpu: 300, wasm: 400, immagini: 200 }; });
  const ferma = serie(() => 600);
  let falliti = 0;
  for (const [nome, atteso, caso] of [
    ['memoria ferma', 0, { campioni: ferma }],
    ['cresce solo nel riscaldamento', 0, { campioni: serie((m) => Math.min(600, 200 + m * 200)) }],
    ['un picco da solo alla fine', 0, { campioni: serie((m) => (m === 15 ? 1200 : 600)) }],
    ['più di 150 MB ma meno del 15%', 1, { campioni: serie((m) => 1500 + Math.max(0, m - 3) * 16) }],
    ['più del 15% ma meno di 150 MB', 1, { campioni: serie((m) => 500 + Math.max(0, m - 3) * 9) }],
    ['una ricarica', 1, { campioni: ferma, ricariche: 1 }],
    ['una chiusura', 1, { campioni: ferma, chiusure: 1 }],
    ['un errore in console', 1, { campioni: ferma, errori: ['SCRIPT ERROR: finto'] }],
    ['il gioco si ferma', 1, { campioni: ferma.map((c, i) => (i === 20 ? { ...c, fotogrammi: 0 } : c)) }],
    ['corsa troppo corta', 2, { campioni: serie(() => 600, 6), minuti: 2 }],
    ['finita prima del tempo', 2, { campioni: serie(() => 600, 24) }],
    ['memoria della pagina mai letta', 2, { campioni: serie(() => null) }],
    ['uscito dal volo', 2, { campioni: ferma, interrotta: ['finto'] }],
    ['due programmi nati in volo', 0, { campioni: ferma, nati: [1, 2] }],
    ['troppi programmi nati in volo', 1, { campioni: ferma, nati: [1, 2, 3] }],
  ]) {
    const { codice } = giudica({ minuti: 15, ...caso });
    if (codice !== atteso) falliti++;
    console.log(`${codice === atteso ? 'bene ' : 'MALE '} ${nome}: uscita ${codice}, attesa ${atteso}`);
  }
  console.log(falliti ? `Autoprova: ${falliti} casi FALLITI` : 'Autoprova: tutti i casi superati');
  return falliti ? 1 : 0;
}

// --- memoria dei programmi del browser -------------------------------------------------------------------------------

// Linux: i programmi aperti da questa prova, con la memoria contata dividendo fra loro le parti in comune (PSS)
function processiLinux() {
  const figli = new Map(), leggi = (f) => { try { return fs.readFileSync(f, 'utf8'); } catch { return ''; } };
  for (const pid of fs.readdirSync('/proc').filter((n) => /^\d+$/.test(n))) {
    const stato = leggi(`/proc/${pid}/stat`), padre = Number(stato.slice(stato.lastIndexOf(')') + 2).split(' ')[1]);
    if (padre) figli.set(padre, [...(figli.get(padre) || []), Number(pid)]);
  }
  const coda = [process.pid], tutti = [];
  while (coda.length) for (const f of figli.get(coda.pop()) || []) { coda.push(f); tutti.push(f); }
  return tutti.map((pid) => ({ pid, comando: leggi(`/proc/${pid}/cmdline`).replaceAll('\0', ' '), mb: Number(/^Pss:\s+(\d+)/m.exec(leggi(`/proc/${pid}/smaps_rollup`))?.[1] || 0) / 1024 }));
}

/** La pagina del gioco (il programma più grande fra quelli che tengono pagine) e la scheda grafica, in MB; null dove non si legge. */
function memoria() {
  const mac = process.platform === 'darwin';
  const tutti = mac ? processi().map((p) => ({ pid: p.pid, comando: p.nome, mb: megabyte(p.peso) })) : process.platform === 'linux' ? processiLinux() : [];
  const quali = (re) => tutti.filter((p) => re.test(p.comando) && p.mb > 0);
  const pagina = quali(mac ? /WebContent/ : /--type=renderer|WebKitWebProcess|WPEWebProcess/).sort((a, b) => b.mb - a.mb)[0];
  const gpu = quali(mac ? /WebKit\.GPU|GPUProcess|SimMetalHost/ : /--type=gpu-process|WebKitGPUProcess|WPEGPUProcess/);
  return { pagina: pagina ? Math.round(pagina.mb) : null, gpu: gpu.length ? Math.round(gpu.reduce((t, p) => t + p.mb, 0)) : null, processo: pagina?.pid ?? null };
}

// --- dentro la pagina ------------------------------------------------------------------------------------------------

// un segno che sparisce se la pagina riparte, e quante volte la finestra ha perso il fuoco (il gioco allora si mette in pausa da solo)
function segna() {
  const l = window.__lunga = { fuoco_perso: 0 };
  addEventListener('blur', () => l.fuoco_perso++);
  document.addEventListener('visibilitychange', () => { if (document.hidden) l.fuoco_perso++; });
  return true;
}
// le righe e i guasti si portano via ogni volta: la spia ne tiene al massimo 3000
function raccogli() {
  const s = window.__spia;
  if (!s) return null;
  const fotogrammi = s.quadri;
  s.quadri = 0;
  s.passi.length = 0;
  return { ripartita: !window.__lunga, fuoco_perso: window.__lunga?.fuoco_perso || 0, fotogrammi, righe: s.righe.splice(0), guasti: s.guasti.splice(0), persa: !!s.persa,
    wasm: s.memoria ? s.memoria.buffer.byteLength : 0, immagini: s.immagini, modelli: s.modelli, tele: s.tele, programmi: s.programmi, vivi: { ...s.vivi }, nati: s.nati.splice(0), tolti: s.tolti };
}

const pausa = (ms) => new Promise((f) => { setTimeout(f, ms); });
// una pagina bloccata non deve tenere ferma la prova per sempre
const entro = (promessa, s, cosa) => {
  let sveglia;
  return Promise.race([promessa, new Promise((_, no) => { sveglia = setTimeout(() => no(new Error(`${cosa}: nessuna risposta in ${s} s`)), s * 1000); })]).finally(() => clearTimeout(sveglia));
};

async function corsa(op, motore, server, nome, dove) {
  const minuti = Number(op.minuti || 15), riscaldamento = Number(op.riscaldamento || 3), attesa = motore === 'safari' && !nome.startsWith('mac') ? 600 : 420;
  const dati = { campioni: [], ricariche: 0, chiusure: 0, errori: [], interrotta: [], nati: [], tolti: 0 };
  const diario = path.join(dove, `${nome}.txt`);
  let pagina, caricamenti = 0, perse = 0, fotoPrima = null, prossimaFoto = 0;
  // ogni volta che la pagina si carica chiede index.html al server (no-store): così si conta anche una ripartenza che dentro non si vede
  const conta = (q) => { if (['/', '/index.html'].includes(new URL(q.url, 'http://x').pathname)) caricamenti++; };
  server.on('request', conta);

  const errore = (testo) => { const riga = testo.split('\n')[0].slice(0, 300); if (!dati.errori.includes(riga) && dati.errori.length < 30) { dati.errori.push(riga); console.log(`ERRORE: ${riga}`); } };
  /** porta via righe e guasti dalla pagina; null = la spia non c'è (la pagina sta ripartendo) */
  const leggi = async () => {
    const d = await entro(pagina.valuta(raccogli), 180, 'la pagina');
    if (!d) return null;
    if (d.righe.length) fs.appendFileSync(diario, `${d.righe.join('\n')}\n`);
    for (const r of d.righe.filter(guasta)) errore(r);
    for (const g of d.guasti) errore(`errore della pagina: ${g}`);
    dati.nati.push(...d.nati);
    dati.tolti = d.tolti;
    if (d.persa) errore('il browser ha tolto la scheda grafica al gioco');
    return d;
  };
  const inVolo = async () => {
    const fine = Date.now() + attesa * 1000;
    while (Date.now() < fine) {
      if (pagina.chiusa) throw new Error('la pagina si è chiusa prima di arrivare in volo');
      const d = await leggi().catch((e) => { if (pagina.chiusa) throw e; return null; });
      if (d?.righe.some((r) => r.includes('SCENA volo'))) return;
      await pausa(1000);
    }
    throw new Error(`dopo ${attesa} s il volo non è arrivato`);
  };
  const foto = async (minuto) => {
    const png = await entro(pagina.foto(), 180, 'la foto'), [w, h] = await pagina.lati();
    fs.writeFileSync(path.join(dove, `${nome}-minuto-${minuto.toFixed(0).padStart(2, '0')}.png`), png);
    if (png.length < w * h / 40) errore(`schermo nero? La foto al minuto ${minuto.toFixed(1)} è quasi vuota (${png.length} byte)`);
    if (fotoPrima && png.equals(fotoPrima)) errore(`il gioco sembra fermo: al minuto ${minuto.toFixed(1)} la foto è identica a quella di prima`);
    fotoPrima = png;
  };

  try {
    pagina = await apri(motore, nome, server);
    await pagina.vai(`${server.via()}?scena=volo&missione=atollo&seme=7`);
    console.log(`${nome}: ${await pagina.valuta(leggiScheda).catch((e) => e.message)}`);
    await inVolo();
    console.log(`${nome}: in volo. ${(await pagina.valuta(leggiTela)).testo}`);
    await pagina.valuta(segna);
    await pagina.valuta(raccogli);
    await pagina.valuta(() => { window.__spia.in_volo = true; });
    const inizio = Date.now(), durata = minuti * 60000;
    console.log('  min  pagina  scheda  wasm  immagini  fotogrammi  modelli  tele  programmi  oggetti accesi (tamponi, immagini, programmi, vertici, attese)   (MB)');
    for (let passato = 0; passato < durata;) {
      const quando = Math.min(durata, (Math.floor(passato / (OGNI_S * 1000)) + 1) * OGNI_S * 1000);
      try {
        // si gira in tondo (per restare dentro la battaglia invece di andare dritti fino al bordo) e ogni tanto si spara
        await entro(pagina.batti('KeyA', 4000), 180, 'il tasto della virata');
        await entro(pagina.batti('KeyJ', 2000), 180, 'il tasto del fuoco');
        await pausa(Math.max(0, inizio + quando - Date.now()));
        if (op.guasto && dati.campioni.length === 1 && !dati.guastato) {
          dati.guastato = op.guasto;
          await pagina.valuta(op.guasto === 'ricarica' ? () => { setTimeout(() => location.reload(), 0); } : () => { console.error('ERROR: guasto finto della controprova'); });
          await pausa(3000);
        }
        let d = await leggi();
        if (pagina.chiusa) throw new Error('chiusa');
        if (!d || d.ripartita) {   // il conto delle ricariche si fa qui e dal server; poi si aspetta di nuovo il volo
          perse++;
          console.log(`${nome}: la pagina è ripartita da capo al minuto ${((Date.now() - inizio) / 60000).toFixed(1)}`);
          if (!d?.righe.some((r) => r.includes('SCENA volo'))) await inVolo();
          await pagina.valuta(segna);
          d = await leggi();
        }
        const altra = d.righe.find((r) => /^SCENA (?!volo)/.test(r));
        if (altra) dati.interrotta.push(`il gioco è uscito dal volo (${altra}): da lì in poi la prova non vale`);
        if (d.fuoco_perso && !dati.interrotta.some((x) => x.startsWith('la finestra'))) dati.interrotta.push('la finestra ha perso il fuoco e il gioco si mette in pausa: la prova non vale');
        passato = Date.now() - inizio;
        const m = memoria();
        const c = { minuto: Math.round(passato / 600) / 100, fotogrammi: d.fotogrammi, pagina: m.pagina, gpu: m.gpu, wasm: d.wasm ? Math.round(d.wasm / MB) : null, immagini: d.immagini ? Math.round(d.immagini / MB) : null, processo: m.processo,
          // non entrano nel giudizio: dicono chi è cresciuto quando cresce la scheda grafica
          modelli: Math.round(d.modelli / MB), tele: Math.round(d.tele / MB), programmi: d.programmi, vivi: d.vivi };
        dati.campioni.push(c);
        console.log([c.minuto.toFixed(1).padStart(5), ...[c.pagina, c.gpu, c.wasm, c.immagini].map((x) => String(x ?? '—').padStart(6)), String(c.fotogrammi).padStart(11), String(c.modelli).padStart(7), String(c.tele).padStart(4), String(c.programmi).padStart(9),
          ['Buffer', 'Texture', 'Program', 'VertexArray', 'Sync'].map((g) => c.vivi?.[g] ?? '—').join(' ')].join('  '));
        if (altra) break;
        const minuto = passato / 60000;
        if (minuto >= prossimaFoto || passato >= durata) { await foto(minuto); prossimaFoto = (Math.floor(minuto / 5) + 1) * 5; }
      } catch (e) {
        // una chiusura vera: la pagina è caduta, o il browser non risponde più
        dati.chiusure++;
        errore(`la pagina non risponde più al minuto ${((Date.now() - inizio) / 60000).toFixed(1)}: ${e.message}`);
        break;
      }
      dati.ricariche = Math.max(perse, caricamenti - 1);
      fs.writeFileSync(path.join(dove, `${nome}.json`), JSON.stringify(dati));   // se la prova viene tagliata, i numeri fin qui restano
    }
  } catch (e) { dati.interrotta.push(e.message.split('\n')[0]); }
  dati.ricariche = Math.max(perse, caricamenti - 1, 0);
  server.off('request', conta);
  await pagina?.chiudi().catch(() => {});
  return { schermo: nome, ...dati, ...giudica({ ...dati, minuti, riscaldamento }) };
}

async function principale(op) {
  const cartella = path.resolve(op.cartella || path.join(RADICE, 'godot-prove/pacchi/pagina-web'));
  if (!fs.existsSync(path.join(cartella, 'index.html'))) throw new Error(`manca ${cartella}/index.html: va preparata, i comandi sono in cima a prova-browser.mjs`);
  const motore = op.motore || 'chromium', formati = String(op.formati || 'iphone').split(',');
  if (!['chromium', 'webkit', 'safari'].includes(motore)) throw new Error(`motore sconosciuto: ${motore} (chromium, webkit o safari)`);
  for (const nome of formati) if (!SCHERMI[nome]) throw new Error(`schermo sconosciuto: ${nome} (ci sono ${Object.keys(SCHERMI).join(', ')})`);
  if (!(Number(op.minuti || 15) > 0)) throw new Error('--minuti vuole un numero maggiore di zero');
  const dove = path.join(RADICE, 'godot-prove/uscite', `lunga-${motore}`);
  fs.rmSync(dove, { recursive: true, force: true }); fs.mkdirSync(dove, { recursive: true });
  const server = await servi(cartella), prove = [];
  for (const nome of formati) {
    const e = await corsa(op, motore, server, nome, dove);
    prove.push(e);
    fs.writeFileSync(path.join(dove, 'resoconto.json'), JSON.stringify({ motore, minuti: Number(op.minuti || 15), riscaldamento: Number(op.riscaldamento || 3), prove }, null, 2));
    console.log(`\n${motore} ${nome}: ${e.campioni.length} campioni, ${e.ricariche} ricariche, ${e.chiusure} chiusure, ${e.errori.length} errori`);
    if (Object.keys(e.crescita).length) console.log('  memoria          dopo il riscaldamento   alla fine   crescita            massimo   (MB)');
    for (const [k, c] of Object.entries(e.crescita)) console.log(`  ${MEMORIE[k].padEnd(16)} ${String(c.da).padStart(21)} ${String(c.a).padStart(11)}   ${`${c.mb >= 0 ? '+' : ''}${c.mb} (${c.percento}%)`.padEnd(18)} ${String(c.massimo).padStart(7)}`);
    const gruppi = new Map();
    for (const n of e.nati) { const k = `${n.nomi.slice(0, 7).join(' ') || '(senza materiale)'} | ${n.opzioni.join(' ')}`; const g = gruppi.get(k) || gruppi.set(k, { volte: 0, mai_visti: 0, primo: n.quando }).get(k); g.volte++; g.mai_visti += n.rifatto ? 0 : 1; }
    console.log(`  programmi della scheda grafica nati in volo: ${e.nati.length} (mai visti prima ${e.nati.filter((n) => !n.rifatto).length}, rifatti ${e.nati.filter((n) => n.rifatto).length}), buttati ${e.tolti}`);
    for (const [k, g] of [...gruppi].sort((a, b) => b[1].volte - a[1].volte).slice(0, 40)) console.log(`    ${String(g.volte).padStart(3)} volte, ${g.mai_visti} mai visti, dal secondo ${g.primo}: ${k}`);
    for (const d of e.difetti) console.log(`  DIFETTO: ${d}`);
    for (const d of e.nonVerificato) console.log(`  NON VERIFICATO: ${d}`);
    console.log(`${['ok    ', 'ERRORE', 'NON VERIFICATO'][e.codice]} ${motore} ${nome}`);
  }
  server.close();
  console.log(`resoconto in ${path.relative(RADICE, path.join(dove, 'resoconto.json'))}`);
  return prove.some((e) => e.codice === 1) ? 1 : prove.some((e) => e.codice) ? 2 : 0;
}

const op = {};
for (let i = 2; i < process.argv.length; i++) {
  if (!process.argv[i].startsWith('--')) continue;
  const valore = process.argv[i + 1];
  op[process.argv[i].slice(2)] = valore === undefined || valore.startsWith('--') ? 'true' : valore;
}
try {
  process.exit(op.autoprova ? autoprova() : await principale(op));
} catch (e) {
  console.error(`NON VERIFICATO: ${e.message}`);
  process.exit(2);
}
