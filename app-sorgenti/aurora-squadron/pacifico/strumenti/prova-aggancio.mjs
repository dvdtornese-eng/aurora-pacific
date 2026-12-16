// Prova dell'aggancio del tempo al battito dello schermo (src/aggancio.js), senza browser:
// `node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-aggancio.mjs`
// Si fa girare il ciclo di main.js (accumulo, passi fissi) con gli orologi dei browser veri: Chrome (preciso, tremolio
// di qualche centesimo di millesimo), Safari (millesimi interi), 120 Hz, 30 col risparmio energetico, fotogrammi persi,
// uno schermo da 59,94 Hz e uno da 144. Si conta quanti fotogrammi fanno un numero di passi diverso da quello giusto e
// si controlla che il tempo del gioco resti con l'orologio.
import { creaAggancio } from '../src/aggancio.js';

const PASSO = 1 / 60;
let errori = 0;
const verifica = (cosa, ok, dettagli) => { console.log(`${ok ? 'ok  ' : 'NO  '} ${cosa}${dettagli ? '  ' + dettagli : ''}`); if (!ok) errori++; };

// intervalli: ms veri fra un fotogramma e l'altro (a ripetizione); interi: l'orologio arrotonda al millesimo;
// tremolio: ms a caso in più o in meno sul momento della chiamata; fase: dove parte l'orologio (ms).
// I passi si contano dal decimo fotogramma: in main.js il ciclo gira già nel menu e nell'attesa del clic, secondi prima
// del volo, e la stima del battito ha bisogno di tre o quattro fotogrammi (il tempo del gioco si conta tutto).
function gira({ intervalli, interi = false, tremolio = 0, fase = 1000, n = 6000, conAggancio = true, riscaldamento = 10 }) {
  const aggancia = creaAggancio(PASSO);
  let seme = 12345;
  const caso = () => { seme = (seme * 1664525 + 1013904223) >>> 0; return seme / 4294967296 - 0.5; };
  let vero = fase, ultimo = null, accumulo = 0, tempoGioco = 0, primo = 0;
  const passi = {};
  for (let i = 0; i < n; i++) {
    vero += intervalli[i % intervalli.length];
    let ora = vero + tremolio * 2 * caso();
    if (interi) ora = Math.round(ora);
    if (ultimo === null) { ultimo = ora; primo = ora; continue; }
    const misurato = Math.max(0, (ora - ultimo) / 1000);
    ultimo = ora;
    const dt = Math.min(0.1, conAggancio ? aggancia(misurato) : misurato);
    tempoGioco += dt;
    accumulo = Math.min(accumulo + dt, PASSO * 8);
    let fatti = 0;
    while (accumulo >= PASSO) { fatti++; accumulo -= PASSO; }
    if (i >= riscaldamento) passi[fatti] = (passi[fatti] || 0) + 1;
  }
  // quanto il tempo del gioco si stacca dall'orologio (quello che il browser ha dato, dal primo fotogramma all'ultimo)
  return { passi, deriva: tempoGioco * 1000 - (ultimo - primo) };
}
const fuori = (passi, giusti) => Object.entries(passi).filter(([k]) => !giusti.includes(+k)).reduce((a, [, v]) => a + v, 0);
const F = 1000 / 60;
const casi = [
  { nome: 'Chrome 60 Hz (orologio preciso, ±0,05 ms)', intervalli: [F], tremolio: 0.05, giusti: [1] },
  { nome: 'iPhone 60 Hz (millesimi interi)', intervalli: [F], interi: true, giusti: [1] },
  { nome: 'iPhone 60 Hz (millesimi interi, ±0,4 ms)', intervalli: [F], interi: true, tremolio: 0.4, giusti: [1] },
  { nome: 'iPhone risparmio energetico 30 Hz', intervalli: [2 * F], interi: true, tremolio: 0.4, giusti: [2] },
  { nome: 'schermo 120 Hz (millesimi interi)', intervalli: [F / 2], interi: true, tremolio: 0.2, giusti: [0, 1] },
  { nome: 'iPhone 60 Hz che perde un fotogramma su tre (circa 40)', intervalli: [F, F, 2 * F], interi: true, tremolio: 0.4, giusti: [1, 2] },
];
for (const c of casi) {
  const prima = gira({ ...c, conAggancio: false }), dopo = gira(c);
  const n = Object.values(dopo.passi).reduce((a, b) => a + b, 0);
  const sbagliati = fuori(dopo.passi, c.giusti), sbagliatiPrima = fuori(prima.passi, c.giusti);
  verifica(`${c.nome}: fotogrammi con passi sbagliati`, sbagliati === 0,
    `${sbagliati} su ${n} (senza aggancio ${sbagliatiPrima}) · passi ${JSON.stringify(dopo.passi)}`);
  verifica(`${c.nome}: il gioco resta con l'orologio`, Math.abs(dopo.deriva) < 1000 / 60 + 1, `deriva ${dopo.deriva.toFixed(2)} ms dopo ${(n / 60).toFixed(0)} s`);
}
// i fotogrammi persi restano persi: un fotogramma lungo il doppio fa due passi, tre volte tre
{
  const r = gira({ intervalli: [...Array(36).fill(F), 2 * F], interi: true, tremolio: 0.4 });
  verifica('fotogramma perso ogni 37: due passi in quello lungo, uno negli altri', fuori(r.passi, [1, 2]) === 0 && r.passi[2] >= 155, JSON.stringify(r.passi));
}
// uno schermo un filo più lento (59,94 Hz): il tempo arrotondato torna, al massimo con un passo in meno ogni tanto
{
  const r = gira({ intervalli: [1000 / 59.94], interi: true, tremolio: 0.3, n: 12000 });
  const n = Object.values(r.passi).reduce((a, b) => a + b, 0);
  verifica('schermo da 59,94 Hz: quasi sempre un passo', (r.passi[1] || 0) / n > 0.998 && Math.abs(r.deriva) < 1000 / 60 + 1, `${JSON.stringify(r.passi)} deriva ${r.deriva.toFixed(1)} ms`);
}
// 144 Hz e 90 Hz non si agganciano (troppo lontani dai mezzi passi): tempo vero, come prima
{
  for (const hz of [144, 90]) {
    const r = gira({ intervalli: [1000 / hz], interi: true, tremolio: 0.2 });
    const a = creaAggancio(PASSO); let u = 0;
    for (let i = 0; i < 100; i++) u = a(1 / hz);
    verifica(`${hz} Hz: tempo vero e il gioco con l'orologio`, Math.abs(u - 1 / hz) < 1e-12 && Math.abs(r.deriva) < 1, `${(u * 1000).toFixed(3)} ms, deriva ${r.deriva.toFixed(2)} ms`);
  }
}
// i casi limite: zero, negativo, una pausa lunga
{
  const a = creaAggancio(PASSO);
  verifica('zero e negativo danno zero', a(0) === 0 && a(-0.01) === 0);
  for (let i = 0; i < 60; i++) a(1 / 60 + (i % 3 - 1) * 0.0005);
  const u = a(0.0502);
  verifica('a 60 Hz due fotogrammi persi (50,2 ms) diventano 3 passi esatti', Math.abs(u - PASSO * 3) < 1e-12, `${(u * 1000).toFixed(4)} ms`);
  verifica('una pausa di mezzo secondo resta mezzo secondo (più il tempo messo da parte)', Math.abs(a(0.5) - 0.5) < 0.002);
}
console.log(errori ? `\n${errori} prove NON passate` : '\ntutte le prove passate');
process.exit(errori ? 1 : 0);
