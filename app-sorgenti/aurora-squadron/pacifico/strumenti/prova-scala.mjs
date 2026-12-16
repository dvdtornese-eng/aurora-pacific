// Prova della scala della risoluzione (src/scala.js), senza browser: `node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-scala.mjs`
// Telefoni finti: ogni gradino costa un certo tempo per fotogramma, lo schermo ha il suo tetto (60, o 30 col risparmio
// energetico) e disegna a fotogrammi interi (un fotogramma che non sta in 1/60 di secondo ne prende due, come iOS).
// Gli scoppi aggiungono fatica per qualche secondo. Si controlla dove finisce la scala.
import { creaScala, REGOLE_SCALA } from '../src/scala.js';

// i gradini della qualità media su un iPhone 3x (main.js, scalaGradini): 2, 1.75, 1.5, 1.5 r1, 1.25 r1, 1.25 r2, 1 r2, 1 r3, 0.75 r3
const DPR = [2, 1.75, 1.5, 1.5, 1.25, 1.25, 1, 1, 0.75];
const RISPARMIO = [0, 0, 0, 1, 1, 2, 2, 3, 3];
// (5/12, secondo giro) si parte dal gradino più nitido (prima da 1,5: metà dei pixel per lato su un iPhone da 3)
const VIA = 0;
// il costo relativo di ogni gradino, come lo calcola main.js (costoGradino)
const COSTI = DPR.map((d, k) => d * d * [1, 0.9, 0.8, 0.55][RISPARMIO[k]]);
let errori = 0;
const verifica = (cosa, ok, dettagli) => { console.log(`${ok ? 'ok  ' : 'NO  '} ${cosa}${dettagli ? '  ' + dettagli : ''}`); if (!ok) errori++; };

// ms: millisecondi di lavoro per fotogramma al gradino k (scala con i pixel); tetto: Hz dello schermo;
// scoppi: [[da, a, ms in più]] in secondi di volo
// rumore: ogni fotogramma costa ± questa frazione in più o in meno (a caso, sempre la stessa serie): così uno schermo a
// 60 Hz fa medie vere fra 30 e 60 (un fotogramma ne prende uno, il dopo due), come un telefono vero in battaglia.
// via: da quale gradino si parte (le prove della scala vecchia partivano da 1,5)
function vola({ ms, tetto, durata = 240, scoppi = [], rumore = 0, via = VIA }) {
  const scala = creaScala(DPR.length, via, REGOLE_SCALA, COSTI);
  const vsync = 1000 / tetto;
  let seme = 12345;
  const caso = () => ((seme = (seme * 1103515245 + 12345) & 0x7fffffff) / 0x7fffffff);
  let t = 0, conta = 0, tempo = 0, attesa = 3, k = via;
  const visti = [];
  while (t < durata) {
    const extra = scoppi.reduce((a, [da, a2, m]) => a + (t >= da && t < a2 ? m : 0), 0);
    const lavoro = (ms(k) + extra) * (1 + rumore * (caso() * 2 - 1));
    const dt = Math.max(1, Math.ceil(lavoro / vsync - 1e-9)) * vsync / 1000;
    t += dt;
    if (attesa > 0) { attesa -= dt; continue; }
    conta++; tempo += dt;
    if (tempo < REGOLE_SCALA.finestra) continue;
    const fps = conta / tempo; conta = 0; tempo = 0;
    const nuovo = scala.finestra(fps, t);
    if (nuovo >= 0) { k = nuovo; attesa = 1; visti.push(`${t.toFixed(0)}s→g${k}`); }
  }
  return { k, visti, chiusi: scala.chiusi(t) };
}
// i fotogrammi al secondo veri di un gradino (stesso telefono finto, 60 s di volo senza scoppi)
function fpsDi(k, { ms, tetto, rumore = 0 }) {
  const vsync = 1000 / tetto;
  let seme = 999, t = 0, n = 0;
  const caso = () => ((seme = (seme * 1103515245 + 12345) & 0x7fffffff) / 0x7fffffff);
  while (t < 60) { t += Math.max(1, Math.ceil(ms(k) * (1 + rumore * (caso() * 2 - 1)) / vsync - 1e-9)) * vsync / 1000; n++; }
  return n / t;
}
// lavoro che cresce coi pixel disegnati (dpr²), più una parte fissa
const costo = (fisso, perPixel) => k => fisso + perPixel * DPR[k] * DPR[k] * [1, 1, 1, 0.9, 0.9, 0.8, 0.8, 0.55, 0.55][k];

// 1. telefono forte a 60 Hz: sale fino in cima (come prima)
{ const r = vola({ ms: costo(4, 2.5), tetto: 60 }); verifica('forte a 60 Hz: sale al dpr 2', DPR[r.k] === 2, r.visti.join(' ')); }
// 2. stesso telefono col risparmio energetico (tetto 30): prima restava a 1,5 per sempre; ora sale
{ const r = vola({ ms: costo(4, 2.5), tetto: 30 }); verifica('forte col risparmio energetico (30 Hz): sale al dpr 2', DPR[r.k] === 2, r.visti.join(' ')); }
// 3. uno scoppio vicino che per 1 s fa perdere un fotogramma su due (15 fps) a un telefono fermo a 30: la finestra
// scende a ~24 fps, ma una sola finestra lenta non basta più per scendere
{ const r = vola({ ms: costo(4, 4), tetto: 30, scoppi: [[60, 61, 14], [130, 131, 14]] });
  verifica('scoppio breve a 30 Hz: nessun gradino perso', DPR[r.k] >= 1.75, r.visti.join(' ')); }
// 4. telefono debole a 60 Hz: 1,5 costa 40 ms (25 fps) → scende, e resta dove regge almeno 27
{ const r = vola({ ms: costo(10, 13.3), tetto: 60 });
  const fpsFinale = 1000 / (Math.ceil(costo(10, 13.3)(r.k) / 16.667 - 1e-9) * 16.667);
  verifica('debole: scende fino a dove tiene almeno 27 fps', fpsFinale >= 27, `g${r.k} dpr ${DPR[r.k]} ~${fpsFinale.toFixed(0)} fps ${r.visti.join(' ')}`); }
// 5. combattimento lungo e pesante (30 s a +15 ms) su telefono a 30: può scendere, ma dopo deve risalire
{ const r = vola({ ms: costo(4, 4), tetto: 30, durata: 300, scoppi: [[40, 70, 15]] });
  verifica('battaglia lunga a 30 Hz: dopo risale', DPR[r.k] >= 1.75, r.visti.join(' ')); }
// 6. una salita che non regge (dpr 2 costa troppo a 30 Hz): torna giù, il gradino si chiude e si riprova di rado
{ const r = vola({ ms: k => (k <= 0 ? 36 : 25), tetto: 30, durata: 600 });
  const salite = r.visti.filter(v => v.endsWith('g0')).length;
  verifica('salita che non regge: torna giù e riprova al massimo ogni tanto', r.k === 1 && salite >= 2 && salite <= 6, `${salite} tentativi, ${r.visti.join(' ')}`); }
// 7. schermo a 60 Hz, telefono che fa 40-45 fps a 1,5: non deve salire a un gradino che lo porta sotto 30
{ const r = vola({ ms: k => 6 + 9 * DPR[k] * DPR[k], tetto: 60, durata: 400 });
  const fps = 1000 / (Math.ceil((6 + 9 * DPR[r.k] * DPR[r.k]) / 16.667 - 1e-9) * 16.667);
  verifica('60 Hz a metà strada: resta fluido (almeno 27 fps)', fps >= 27, `dpr ${DPR[r.k]} ~${fps.toFixed(0)} fps ${r.visti.join(' ')}`); }
// 8. battaglia pesante (30 s in cui ogni fotogramma costa 25 ms in più) a 30 Hz: la scala del 4/12 scendeva a dpr 1 e
// restava lì fino alla fine (quadretti di 3×3 punti su un iPhone); ora deve tornare in cima
{ const r = vola({ ms: costo(4, 4), tetto: 30, durata: 300, scoppi: [[40, 70, 25]] });
  verifica('battaglia pesante a 30 Hz: scende e poi torna al dpr 2', DPR[r.k] === 2 && r.visti.some(v => v.endsWith('g6')), r.visti.join(' ')); }

// 9. (5/12, secondo giro) schermo a 60 Hz, telefono che dopo una battaglia fa 40-54 fps a dpr 1,25-1,5: la scala vecchia
// (55 per salire) restava lì per sempre. Ora deve risalire fin dove tiene almeno 29 fps
{ const tel = { ms: k => 3 + 5.5 * COSTI[k], tetto: 60, rumore: 0.35 };
  const r = vola({ ...tel, durata: 400, scoppi: [[20, 60, 30]] });
  const fps = fpsDi(r.k, tel);
  verifica('60 Hz, 40-54 fps dopo la battaglia: risale nitido e resta sopra 29', DPR[r.k] >= 1.75 && fps >= 29,
    `dpr ${DPR[r.k]} ~${fps.toFixed(0)} fps (a 1,5: ~${fpsDi(2, tel).toFixed(0)}) ${r.visti.join(' ')}`); }
// 10. telefono che a 1,5 fa i suoi 60 fps e a 2 ne fa 30-40: prima restava a 1,5 (la salita «costava fluidità»); ora
// resta a 2, sopra il pavimento dei 29
{ const tel = { ms: k => 2 + 5.8 * COSTI[k], tetto: 60, rumore: 0.08 };
  const r = vola({ ...tel, durata: 300 });
  const fps = fpsDi(r.k, tel);
  verifica('60 fps a 1,5 e 30-40 a 2: resta a 2', DPR[r.k] === 2 && fps >= 29, `~${fps.toFixed(0)} fps a 2, ${fpsDi(2, tel).toFixed(0)} a 1,5 ${r.visti.join(' ')}`); }
// 11. stesso telefono partendo da 1,5 come la versione di prima: deve salire a 2
{ const tel = { ms: k => 2 + 5.8 * COSTI[k], tetto: 60, rumore: 0.08 };
  const r = vola({ ...tel, durata: 300, via: 2 });
  verifica('partendo da 1,5 sale a 2', DPR[r.k] === 2, r.visti.join(' ')); }

if (errori) { console.error(`${errori} prove NON passate`); process.exit(1); }
console.log('scala: tutto bene');
