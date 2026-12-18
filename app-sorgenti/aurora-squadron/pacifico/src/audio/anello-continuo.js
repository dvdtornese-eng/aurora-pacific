// Aurora Squadron: Pacific 1942 — anelli senza giunzione (18/12, «suono strano che gira in continuo», iPhone).
// Un anello (motore, vento, sparatorie lontane, rombo di cabina) è un pezzo di registrazione ripetuto. Con loopStart/loopEnd la giunzione
// cade dove l'abbiamo misurata su Chromium; Safari/iPhone decodifica gli mp3 con un ritardo diverso e la giunzione può cadere su un punto
// qualunque: un «tic» che torna a ogni giro (3-4 s) e si sente come un suono che gira in continuo. Qui il pezzo si prepara una volta sola
// con la dissolvenza incrociata (potenza uguale, 80 ms) tra la coda e la testa: il giro si chiude da solo, qualunque sia il ritardo del decoder.
// Funzione pura sui campioni (Float32Array), provata in strumenti/prova-regressioni.mjs.
export function anelloContinuo(dati, sr, da, a, dissolvenza = 0.08) {
  const i0 = Math.max(0, Math.round(da * sr)), i1 = Math.min(dati.length, Math.round(a * sr)), n = i1 - i0;
  if (n < 64) return Float32Array.from(dati.subarray(i0, i1));
  const xf = Math.max(1, Math.min(Math.round(dissolvenza * sr), Math.floor(n / 3))), m = n - xf, out = new Float32Array(m);
  for (let i = 0; i < m; i++) out[i] = dati[i0 + i];
  // la testa si mescola con la coda che sarebbe seguita: alla fine del giro il campione successivo è già continuo
  for (let i = 0; i < xf; i++) { const t = (i + 0.5) / xf; out[i] = dati[i0 + i] * Math.sin(t * Math.PI / 2) + dati[i0 + m + i] * Math.cos(t * Math.PI / 2); }
  return out;
}
