// Aurora Pacific — il controllo delle inquadrature del trailer d'apertura (10/12, giro 5). Davide (analisi del trailer):
// in 6 inquadrature su 16 il soggetto era minuscolo o fuori dal quadro, su telefono peggio, e una camera finiva dentro
// il muso di un gregario. Questo strumento apre il gioco in prova (?intro=prova), fa girare a vuoto la regia del trailer
// (apertura/controllo.js: niente disegno, niente audio) e per ogni inquadratura stampa:
//   visto    la parte del tempo in cui il soggetto sta nel quadro
//   grande   la parte del tempo in cui il soggetto è grande almeno quanto --minimo (frazione del lato corto del quadro: l'altezza sul PC, la larghezza sul telefono dritto)
//   mediana  la grandezza tipica del soggetto
//   vicino   la distanza più corta fra la camera e un aereo (le camere attaccate al proprio aereo non contano lui)
// sullo schermo del PC (960×540) e del telefono dritto (390×844). Un'inquadratura passa se il soggetto si vede almeno
// per il 90% del tempo, è grande almeno per --tempo (0,5) del tempo e nessun aereo passa a meno di --distanza (10 m).
// Le inquadrature con `controllo: false` nel copione (un passaggio voluto, il titolo) si stampano ma non bocciano.
//
// Uso: node strumenti/prova-inquadrature.mjs <url del gioco compilato> [--minimo=0.25] [--tempo=0.5] [--distanza=10]
//   PLAYWRIGHT=/percorso/di/playwright se non si trova da solo
import { createRequire } from 'node:module';

const args = process.argv.slice(2);
const opz = Object.fromEntries(args.filter(a => a.startsWith('--')).map(a => { const [k, v] = a.slice(2).split('='); return [k, v ?? true]; }));
const [base] = args.filter(a => !a.startsWith('--'));
if (!base) { console.error('uso: node strumenti/prova-inquadrature.mjs <url> [--minimo=0.25] [--tempo=0.5] [--distanza=10]'); process.exit(1); }
const MINIMO = +(opz.minimo || 0.25), TEMPO = +(opz.tempo || 0.5), DISTANZA = +(opz.distanza || 10);

function trovaPlaywright() {
  const req = createRequire(import.meta.url);
  for (const p of [process.env.PLAYWRIGHT, 'playwright', 'playwright-core', '/opt/node-tools/node_modules/playwright/index.js'].filter(Boolean)) { try { return req(p); } catch { /* prossimo */ } }
  throw new Error('playwright non trovato: PLAYWRIGHT=/percorso/node_modules/playwright');
}
const { chromium } = trovaPlaywright();
const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });

const schermi = [['PC', 960, 540], ['telefono', 390, 844]];
let bocciate = 0;
for (const [nome, W, H] of schermi) {
  const p = await browser.newPage({ viewport: { width: W, height: H }, deviceScaleFactor: 1 });
  p.on('pageerror', e => console.error('[pageerror]', e.message));
  const url = new URL(base); url.searchParams.set('intro', 'prova'); url.searchParams.set('dt', String(1 / 12));
  await p.goto(url.href);
  await p.waitForFunction(() => window.__apertura && window.__apertura.controlla, null, { timeout: 180000 });
  // la partita del menu dev'esserci (le navi): si aspetta che il trailer parta
  await p.waitForFunction(() => window.__apertura.fase() === 'trailer', null, { timeout: 180000 });
  const r = await p.evaluate(m => window.__apertura.controlla({ minimo: m }), MINIMO);
  console.log(`\n${nome} ${r.W}×${r.H} (soggetto grande = almeno ${r.minimo} del lato corto)`);
  console.log('  #  inquadratura   da-a s        soggetto          visto  grande  mediana  vicino(m)  esito');
  for (const q of r.inquadrature) {
    const ok = q.visto >= 0.9 && q.grande >= TEMPO && !(q.vicino !== null && q.vicino < DISTANZA);
    if (!ok && q.controllo !== false) bocciate++;
    console.log(`  ${String(q.i).padStart(2)}  ${q.nome.padEnd(13)} ${(q.da + '-' + q.a).padEnd(12)} ${String(q.soggetto).padEnd(17)} ${String(q.visto).padStart(5)}  ${String(q.grande).padStart(6)}  ${String(q.mediana).padStart(7)}  ${String(q.vicino).padStart(6)} ${q.chi.padEnd(5)} ${ok ? 'ok' : q.controllo === false ? '(libera)' : 'NO'}`);
  }
  await p.close();
}
await browser.close();
console.log(bocciate ? `\n${bocciate} inquadrature da rifare` : '\ntutte le inquadrature passano');
process.exit(bocciate ? 2 : 0);
