// Aurora Pacific — la camera che insegue, uguale con qualsiasi durata del fotogramma (10/12).
//
// Davide (10/12): «il gioco parte ma l'aereo trema, sembra bloccato, va avanti e indietro». La causa, misurata con
// l'orologio finto (strumenti/prova-insegui.mjs e la prova dei primi 10 secondi): la camera dietro l'aereo si avvicinava
// al suo punto con `pos.lerp(voluta, 1 − e^(−k·dt))`, un passo verso dove il punto è A FINE fotogramma. Quanto la camera
// resta indietro in volo dritto dipende allora dalla durata del fotogramma: a 1/60 s 0,087·v, a 0,1 s 0,054·v (a 82 m/s
// 7,1 m contro 4,4 m). Nei primi secondi del volo i fotogrammi lunghi sono tanti (immagini che salgono sulla scheda,
// programmi della scheda, la fisica dei rottami, la memoria che si libera): a ognuno l'aereo balzava verso la camera
// di qualche metro e poi tornava indietro in un quarto di secondo. Sul telefono, avanti e indietro, avanti e indietro.
//
// Qui la molla è risolta esatta: x' = k·(T(t) − x), con il punto T che nel fotogramma va dritto da dove era (`prec`) a
// dove è ora (`meta`). In volo dritto la camera resta indietro di v/k qualunque sia dt, e un fotogramma lungo è uguale a
// tanti corti di fila. Una curva o uno scatto del punto si spalmano sul fotogramma come una rampa (niente rimbalzi).
//
//   x(dt) = meta − scia + (x − prec + scia)·e^(−k·dt),   scia = (meta − prec) / (k·dt)
//
// x, prec, meta: vettori di three.js (x e prec cambiano). `tmp` un vettore di appoggio.
export function insegui(x, prec, meta, k, dt, tmp) {
  if (dt > 1e-6) {
    const e = Math.exp(-k * dt);
    tmp.subVectors(meta, prec).multiplyScalar(1 / (k * dt));
    x.sub(prec).add(tmp).multiplyScalar(e).add(meta).sub(tmp);
  }
  prec.copy(meta);
  return x;
}

// La costante della molla esatta che resta indietro quanto la vecchia `lerp` a 60 fotogrammi al secondo: così a 60 al
// secondo (il caso di tutti i giorni, quello che Davide ha visto e approvato) l'inquadratura resta identica al pixel, e
// cambiano solo i fotogrammi lunghi o corti. Per la lerp a 60 Hz lo scarto è v·dt / (e^(k·dt) − 1) → k' = (e^(k/60) − 1)·60.
export const kEsatta = (k, hz = 60) => (Math.exp(k / hz) - 1) * hz;
