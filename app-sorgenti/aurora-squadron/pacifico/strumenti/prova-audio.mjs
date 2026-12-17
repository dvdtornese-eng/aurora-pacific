// Prova d'ascolto dell'audio del volo, prima e dopo (15/12). Suona «fuori linea» in Chromium 74 secondi di volo finto
// (strumenti/prova-audio/pagina.js: pattuglia, duello, contraerea, flotta, picchiata e abbattuto) col gioco di prima
// (suoni.js e colonna.js del commit `--prima`, di serie 6efd144, l'ultimo col volo tutto sintetizzato) e con quello di
// adesso, e scrive nella cartella `--uscita`:
//   prima.mp3, dopo.mp3              da ascoltare (effetti + musica, come escono dalle casse)
//   misure.md, misure.json           volume percepito (LUFS) per tratto di effetti e musica, picchi veri, regolarità
//                                    degli spari, voci accese al massimo, costo per fotogramma, brani suonati, e il
//                                    makeup automatico di compressore e limitatore (COMPENSA in src/audio/gioco.js)
//   *-4canali.wav (con --wav)        effetti sui canali 1-2, musica su 3-4
//   node strumenti/prova-audio.mjs [--uscita=DIR] [--prima=COMMIT] [--solo=prima|dopo] [--seme=N] [--wav]
//        [--porta=N] [--senza=mezzi,cabina,incursione,lontani|tutti] [--pagina=NOME]
//   --porta: la porta di Vite (5199 se manca; se è occupata Vite ne prende un'altra e qui si usa quella vera);
//   --senza: spegne gli ingressi nuovi del volo finto (mezzi a terra, vista cabina nel duello, evento 'incursione', aerei
//            lontani): con `tutti` il volo è quello di prima, per confrontare;  --pagina: un'altra pagina.html/js della cartella
//   In fondo a misure.md (e in `volo` di misure.json): anelli (sorgenti in loop) e come il volo finto esercita gli ingressi nuovi.
// Servono ffmpeg e il Chromium di Playwright. Non tocca src/: le copie di prima stanno in strumenti/prova-audio/_prima
// e si cancellano alla fine.
import { createServer } from 'vite';
import { execFileSync, spawnSync } from 'node:child_process';
import { mkdirSync, writeFileSync, appendFileSync, rmSync, readFileSync, existsSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { createRequire } from 'node:module';

// Playwright: quello del progetto se c'è, se no quello installato a parte (come strumenti/prova-fx.mjs)
const req = createRequire(import.meta.url);
function playwright() {
  for (const p of [process.env.PLAYWRIGHT, 'playwright', 'playwright-core', '/opt/node-tools/node_modules/playwright/index.js'].filter(Boolean)) { try { return req(p); } catch { /* prossimo */ } }
  throw new Error('playwright non trovato');
}
const { chromium } = playwright();

const qui = resolve(import.meta.dirname, '..');
const arg = Object.fromEntries(process.argv.slice(2).map(a => { const [k, v] = a.replace(/^--/, '').split('='); return [k, v ?? true]; }));
const USCITA = resolve(arg.uscita || '/tmp/prova-audio');
const PRIMA = arg.prima || '6efd144';
const MODI = arg.solo ? [arg.solo] : ['prima', 'dopo'];
const SEME = Number(arg.seme || 7);
const PORTA = Number(arg.porta || 5199);
const PAGINA = arg.pagina && arg.pagina !== true ? String(arg.pagina) : 'pagina';
const SENZA = arg.senza && arg.senza !== true ? String(arg.senza).split(',').filter(Boolean) : [];
let TRATTI = [['pattuglia', 0, 10], ['duello', 10, 28], ['flak', 28, 42], ['flotta', 42, 58], ['picchiata', 58, 74]];   // (16/12) se la pagina ha i suoi tratti, valgono quelli
mkdirSync(USCITA, { recursive: true });

// ---- le copie di prima (suoni.js e colonna.js del commit PRIMA, con gli import rivolti a src/) ----
const dirPrima = join(qui, 'strumenti/prova-audio/_prima');
if (MODI.includes('prima')) {
  mkdirSync(dirPrima, { recursive: true });
  const git = f => execFileSync('git', ['show', `${PRIMA}:app-sorgenti/aurora-squadron/pacifico/src/${f}`], { cwd: qui }).toString();
  writeFileSync(join(dirPrima, 'suoni.js'), git('suoni.js').replace("'./musica.js'", "'../../../src/musica.js'").replace("'./colpo-arma.js'", "'../../../src/colpo-arma.js'"));
  writeFileSync(join(dirPrima, 'colonna.js'), git('colonna.js').replaceAll('`./musica/', '`../../../src/musica/').replaceAll("'./musica/", "'../../../src/musica/"));
}

const server = await createServer({ configFile: join(qui, 'vite.config.js'), server: { port: PORTA, hmr: false, watch: null }, logLevel: 'warn' });
await server.listen();
const porta = server.httpServer.address().port;   // quella vera: se PORTA era occupata Vite ne ha presa un'altra
const browser = await chromium.launch();
const risultati = {};
try {
  const page = await browser.newPage();
  page.on('console', m => { if (m.type() === 'error' || m.type() === 'warning') console.log('[pagina]', m.text()); });
  page.on('pageerror', e => console.log('[pagina] errore:', e.message));
  const file = {};
  // (17/12) quanto lavorano compressore e limitatore: a ogni fotogramma finto si legge la riduzione (dB) di ogni DynamicsCompressor del contesto fuori linea
  await page.addInitScript(() => {
    window.__dc = []; window.__rid = {}; window.__starts = []; window.__bufId = new WeakMap(); let __nb = 0;
    const cr = OfflineAudioContext.prototype.createDynamicsCompressor;
    OfflineAudioContext.prototype.createDynamicsCompressor = function () { const n = cr.call(this); window.__dc.push(n); return n; };
    // sorgenti (buffer e oscillatori) accese in ogni istante del fotogramma: partenza, durata o stop; i loop senza stop restano accesi
    window.__src = []; window.__attive = [];
    for (const [cls, nome] of [[OfflineAudioContext, 'createBufferSource'], [OfflineAudioContext, 'createOscillator']]) {
      const o = cls.prototype[nome];
      cls.prototype[nome] = function () {
        const n = o.call(this); const r = { t0: Infinity, fine: Infinity, loop: false, osc: nome === 'createOscillator' }; window.__src.push(r);
        const st = n.start, sp = n.stop;
        n.start = function (t = 0, off, dur) { r.t0 = Math.max(t, 0); r.loop = !!n.loop; if (n.buffer && !n.loop) { if (!window.__bufId.has(n.buffer)) window.__bufId.set(n.buffer, ++__nb); window.__starts.push([r.t0, window.__bufId.get(n.buffer), Math.round((off || 0) * 1000)]); } if (dur !== undefined) r.fine = r.t0 + dur; else if (!n.loop && n.buffer) r.fine = r.t0 + n.buffer.duration / Math.max(0.01, n.playbackRate.value); return st.apply(n, arguments); };
        n.stop = function (t = 0) { r.fine = Math.min(r.fine, t); return sp.apply(n, arguments); };
        return n;
      };
    }
    const su = OfflineAudioContext.prototype.suspend;
    OfflineAudioContext.prototype.suspend = function (t) { return su.call(this, t).then(() => { { const t = this.currentTime; let c = 0, l = 0; for (const r of window.__src) if (r.t0 <= t && t < r.fine) { c++; if (r.fine === Infinity) l++; } window.__attive.push([t, c, l]); } window.__dc.forEach((n, i) => { (window.__rid[i] = window.__rid[i] || []).push(n.reduction); }); }); };
  });
  if (process.env.FOT_MS) await page.addInitScript(ms => { window.__fotMs = ms; }, Number(process.env.FOT_MS));
  await page.exposeFunction('__salvaPezzo', (modo, i, b64) => {
    const f = join(USCITA, `${modo}-dati.f32`);
    if (i === 0) writeFileSync(f, Buffer.alloc(0));
    appendFileSync(f, Buffer.from(b64, 'base64'));
    file[modo] = f;
  });
  await page.goto(`http://localhost:${porta}/strumenti/prova-audio/${PAGINA}.html`);
  await page.waitForFunction(() => window.__provaAudio, null, { timeout: 120000 });
  TRATTI = await page.evaluate(() => window.__provaAudio.TRATTI) || TRATTI;
  risultati.compensa = await page.evaluate(() => window.__provaAudio.compensa());
  console.log('makeup automatico (uscita/ingresso):', risultati.compensa);
  for (const modo of MODI) {
    console.log(`rendering ${modo}…`);
    const r = await page.evaluate(([m, s, z]) => window.__provaAudio.rendi(m, { seme: s, senza: z }), [modo, SEME, SENZA]);
    risultati[modo] = r;
    r.riduzione = await page.evaluate(() => Object.values(window.__rid).map(a => ({ n: a.length, media: a.reduce((x, y) => x + y, 0) / a.length, sotto3: a.filter(v => v < -3).length / a.length, sotto6: a.filter(v => v < -6).length / a.length, min: Math.min(...a) })));
    r.sorgenti = await page.evaluate(() => { const a = window.__attive; return { massimo: Math.max(...a.map(x => x[1])), massimoLoop: Math.max(...a.map(x => x[2])), media: a.reduce((x, y) => x + y[1], 0) / a.length, perSecondo: a.filter((_, i) => i % 40 === 0).map(x => [+x[0].toFixed(0), x[1]]) }; });
    r.gemelli = await page.evaluate(() => { const st = window.__starts.slice().sort((a, b) => a[0] - b[0]); let peggio = 0, coppie = 0; for (let i = 0; i < st.length; i++) { let n = 1; for (let j = i + 1; j < st.length && st[j][0] - st[i][0] < 0.025; j++) if (st[j][1] === st[i][1] && st[j][2] === st[i][2]) n++; if (n > 1) coppie++; peggio = Math.max(peggio, n); } return { partenze: st.length, gemelliInsieme: coppie, peggio }; });
    console.log('  suoni identici partiti insieme (25 ms):', JSON.stringify(r.gemelli));
    console.log('  sorgenti accese insieme:', JSON.stringify({ massimo: r.sorgenti.massimo, loopSenzaFine: r.sorgenti.massimoLoop, media: +r.sorgenti.media.toFixed(0) }));
    console.log('  riduzione dinamica (dB; compressore, limitatore…):', JSON.stringify(r.riduzione.map(x => ({ media: +x.media.toFixed(1), min: +x.min.toFixed(1), '%<-3': +(100 * x.sotto3).toFixed(0), '%<-6': +(100 * x.sotto6).toFixed(0) }))));
    console.log(`  ${r.tempoRendering} s, ${r.fotogrammi} fotogrammi, costo ${JSON.stringify(r.costoMs)} ms`);
    scriviWav(file[modo], join(USCITA, `${modo}-4canali.wav`), r.frequenza);
    rmSync(file[modo]);
  }
} finally {
  await browser.close();
  await server.close();
  if (MODI.includes('prima')) rmSync(dirPrima, { recursive: true, force: true });   // solo se l'ho fatta io (un altro giro solo-prima la usa)
}

// ---- WAV float32 a 4 canali ----
function scriviWav(dati, f, sr) {
  const d = readFileSync(dati), h = Buffer.alloc(44);
  h.write('RIFF', 0); h.writeUInt32LE(36 + d.length, 4); h.write('WAVE', 8); h.write('fmt ', 12); h.writeUInt32LE(16, 16);
  h.writeUInt16LE(3, 20); h.writeUInt16LE(4, 22); h.writeUInt32LE(sr, 24); h.writeUInt32LE(sr * 16, 28); h.writeUInt16LE(16, 32); h.writeUInt16LE(32, 34);
  h.write('data', 36); h.writeUInt32LE(d.length, 40);
  writeFileSync(f, Buffer.concat([h, d]));
}

// ---- le misure ----
const PAN = { mix: 'pan=stereo|c0=c0+c2|c1=c1+c3', effetti: 'pan=stereo|c0=c0|c1=c1', musica: 'pan=stereo|c0=c2|c1=c3' };
// volume percepito (EBU R128), LRA e picco vero di un tratto: ffmpeg scrive le misure su stderr
function leggi(wav, quale, da, a) {
  const out = execSyncErr(['-ss', String(da), '-t', String(a - da), '-i', wav, '-af', `${PAN[quale]},ebur128=peak=true`, '-f', 'null', '-']);
  const s = out.slice(out.lastIndexOf('Summary:'));
  const num = re => { const m = s.match(re); return m ? Number(m[1]) : null; };
  return { I: num(/I:\s+(-?[\d.]+|-inf) LUFS/), LRA: num(/LRA:\s+(-?[\d.]+) LU/), picco: num(/Peak:\s+(-?[\d.]+|-inf) dBFS/) };
}
function execSyncErr(a) {
  const r = spawnSync('ffmpeg', ['-hide_banner', '-nostats', ...a], { encoding: 'utf8', maxBuffer: 1 << 26 });
  return r.stderr;
}

// la regolarità degli spari: gli istanti in cui suona ogni colpo del giocatore (prima: il fotogramma in cui il synth lo
// suona; dopo: l'istante che audio/gioco.js gli dà sull'orologio dell'audio), raffica per raffica (pause > 0,2 s)
function regolarita(t) {
  const iv = [];
  for (let i = 1; i < t.length; i++) { const d = (t[i] - t[i - 1]) * 1000; if (d < 200) iv.push(d); }
  const media = iv.reduce((s, x) => s + x, 0) / (iv.length || 1);
  const sd = Math.sqrt(iv.reduce((s, x) => s + (x - media) ** 2, 0) / (iv.length || 1));
  return { colpi: t.length, intervalloMs: +media.toFixed(1), scartoMs: +sd.toFixed(1), minMs: +Math.min(...iv).toFixed(1), maxMs: +Math.max(...iv).toFixed(1) };
}

const misure = { seme: SEME, prima: PRIMA, compensa: risultati.compensa, modi: {} };
for (const modo of MODI) {
  const wav = join(USCITA, `${modo}-4canali.wav`);
  const m = { tratti: {}, intero: {} };
  for (const q of ['mix', 'effetti', 'musica']) m.intero[q] = leggi(wav, q, 0, 74);
  for (const [nome, da, a] of TRATTI) m.tratti[nome] = Object.fromEntries(['mix', 'effetti', 'musica'].map(q => [q, leggi(wav, q, da, a)]));
  m.spari = regolarita(risultati[modo].spari);
  m.gioco = { costoMs: risultati[modo].costoMs, vociMassime: risultati[modo].vociMassime, brani: risultati[modo].brani, tempoRendering: risultati[modo].tempoRendering, intensita: risultati[modo].intensita };
  m.volo = { anelli: risultati[modo].anelli, extra: risultati[modo].extra, ingressi: risultati[modo].ingressi };   // nuovo (15/12)
  misure.modi[modo] = m;
  // da ascoltare: effetti + musica, mp3
  execFileSync('ffmpeg', ['-hide_banner', '-loglevel', 'error', '-y', '-i', wav, '-af', PAN.mix, '-c:a', 'libmp3lame', '-b:a', '192k', join(USCITA, `${modo}.mp3`)]);
  if (!arg.wav) rmSync(wav);
}
writeFileSync(join(USCITA, 'misure.json'), JSON.stringify(misure, null, 1));

// ---- il riassunto leggibile ----
const f1 = x => (x === null || x === undefined ? '—' : Number(x).toFixed(1));
let md = `# Prova d'ascolto dell'audio del volo\n\nSeme ${SEME}; «prima» = commit ${PRIMA}. Musica al 50 %, effetti e generale al 100 % (i valori di serie del gioco).\n\n`;
md += `Makeup automatico di Web Audio (uscita/ingresso sotto soglia): ${Object.entries(misure.compensa || {}).map(([k, v]) => `${k} ${v}`).join(', ')}\n\n`;
md += '| tratto | modo | effetti LUFS | musica LUFS | effetti − musica | mix LUFS | picco vero mix dBFS |\n|---|---|---|---|---|---|---|\n';
for (const [nome] of [...TRATTI, ['intero']]) for (const modo of MODI) {
  const t = nome === 'intero' ? misure.modi[modo].intero : misure.modi[modo].tratti[nome];
  md += `| ${nome} | ${modo} | ${f1(t.effetti.I)} | ${f1(t.musica.I)} | ${t.effetti.I !== null && t.musica.I !== null ? f1(t.effetti.I - t.musica.I) : '—'} | ${f1(t.mix.I)} | ${f1(t.mix.picco)} |\n`;
}
md += '\nRegolarità degli spari del giocatore (tutte le raffiche; il simulatore spara ogni 5 passi = 83,3 ms):\n\n';
for (const modo of MODI) { const s = misure.modi[modo].spari; md += `- ${modo}: ${s.colpi} colpi, intervallo medio ${s.intervalloMs} ms, scarto ${s.scartoMs} ms (min ${s.minMs}, max ${s.maxMs})\n`; }
md += '\nCosto dell\'audio per fotogramma (ms, Chromium senza GPU, rendering fuori linea):\n\n';
for (const modo of MODI) md += `- ${modo}: ${JSON.stringify(misure.modi[modo].gioco.costoMs)}\n`;
if (misure.modi.dopo) {
  md += `\nVoci accese al massimo (dopo): ${JSON.stringify(misure.modi.dopo.gioco.vociMassime)}\n`;
  md += `\nIntensità della musica (dopo, ogni 0,5 s): ${misure.modi.dopo.gioco.intensita.map(([t, x]) => `${t}:${x}`).join(' ')}\n`;
}
for (const modo of MODI) md += `\nBrani (${modo}): ${misure.modi[modo].gioco.brani.map(b => `${b.t} s ${b.brano}`).join(' · ')}\n`;
// ---- in fondo, nuovo (15/12): gli anelli e come il volo finto esercita gli ingressi dei suoni nuovi ----
if (MODI.every(modo => misure.modi[modo].volo.ingressi)) {   // (una pagina di prova più vecchia, con --pagina, non li misura)
md += '\n## Anelli e ingressi del volo finto\n\n';
md += 'Anelli (sorgenti che girano in loop, create in tutto il giro): ' + MODI.map(modo => `${modo} ${misure.modi[modo].volo.anelli}`).join(', ') + '\n';
for (const modo of MODI) { const e = misure.modi[modo].volo.extra; if (Object.keys(e || {}).length) md += `\nAltri numeri di stato() (massimo, ${modo}): ${JSON.stringify(e)}\n`; }
{
  const base = misure.modi[MODI[0]].volo.ingressi, uguali = MODI.every(modo => JSON.stringify(misure.modi[modo].volo.ingressi) === JSON.stringify(base));
  md += `\nIngressi spenti con --senza: ${base.senza.length ? base.senza.join(', ') : 'nessuno'}. Mezzi a terra: ${base.mezzi.length ? base.mezzi.map(x => `${x.tipo ? 'jeep' : 'camion'} ${x.fermo ? 'ferma' : x.vel + ' m/s'} (squadra ${x.squadra})`).join(', ') : 'nessuno'}.\n`;
  md += `Incursioni (evento 'incursione'): ${base.incursioni.length ? base.incursioni.map(x => `${x.t} s (pista più vicina a ${x.distPistaOrizzM} m in orizzontale, ${x.distPista3DM} m in 3D)`).join(' · ') : 'nessuna'}.\n`;
  md += `Il volo è ${uguali ? 'identico' : 'DIVERSO'} nei modi misurati (${MODI.join(', ')}).\n\n`;
  md += '| tratto | secondi | cabina s | mezzo in moto entro 450 m (orizz.) s | idem in 3D dalla camera s | più vicino è fermo s | distanza minima mezzo in moto orizz. / 3D m | aerei lontani min-max | distanza minima lontani m | lontani sotto soglia s | giapponesi lontani, minimo orizz. m |\n|---|---|---|---|---|---|---|---|---|---|---|\n';
  for (const [nome] of TRATTI) { const t = base.tratti?.[nome]; if (!t) continue; md += `| ${nome} | ${f1(t.secondi)} | ${f1(t.cabina)} | ${f1(t.mezzoMoto450)} | ${f1(t.mezzoMoto3D450)} | ${f1(t.fermoPiuVicino)} | ${f1(t.mezzoMotoMinOrizz)} / ${f1(t.mezzoMotoMin3D)} | ${t.lontaniMin ?? '—'}-${t.lontaniMax} | ${f1(t.lontaniDistMin)} | ${f1(t.lontaniSottoSoglia)} | ${f1(t.giapponesiLontaniMinOrizz)} |\n`; }
}
}
writeFileSync(join(USCITA, 'misure.md'), md);
console.log(md);
if (!existsSync(join(USCITA, 'dopo.mp3')) && MODI.includes('dopo')) process.exitCode = 1;
