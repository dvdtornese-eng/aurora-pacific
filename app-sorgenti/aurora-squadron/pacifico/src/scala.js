// Aurora Squadron: Pacific 1942 — la scala della risoluzione: quando salire e quando scendere di un gradino (main.js
// fa i gradini: risoluzione e risparmio della scena). Qui solo la decisione, senza browser: così si prova con
// `node strumenti/prova-scala.mjs` con una serie di fotogrammi al secondo inventati.
//
// Davide (5/12): «vedevo ancora gli effetti pixellati giocando dal telefonino». La scala del 4/12 aveva tre difetti,
// tutti negli istanti delle esplosioni (tanti sbuffi grandi e trasparenti: è lì che il telefono rallenta):
//   1. bastava UNA finestra lenta (2,5 s) per scendere: uno scoppio vicino e la risoluzione calava per un attimo di fatica;
//   2. per risalire servivano 55 fotogrammi al secondo. Col risparmio energetico l'iPhone ne disegna al massimo 30 (e uno
//      schermo a 60 che non ce la fa a 60 ne disegna 30, a fotogrammi alterni): in quei casi la scala NON risaliva mai, e
//      dopo il primo scoppio si volava pixellati fino alla fine;
//   3. una salita fallita (magari proprio durante uno scoppio) chiudeva quel gradino per tutta la sessione.
// Ora:
//   giù       sotto GIU due finestre di fila (uno scoppio non basta), o sotto CROLLO in una sola
//   su        MARGINE: due finestre di fila abbastanza veloci da restare sopra OBIETTIVO anche col gradino più
//             nitido (si stima coi pixel in più: `costi`, da main.js), oppure FERMO: tre finestre di fila sopra
//             FERMO.min e tutte vicine tra loro (entro FERMO.banda): il telefono è inchiodato al suo tetto (30 col
//             risparmio energetico) e ha margine; si prova un gradino più nitido
//   tiene?    la finestra dopo una salita deve restare sopra TIENI_MIN: se no si torna giù e quel gradino resta chiuso
//             per CHIUSO secondi, che raddoppiano a ogni salita fallita lì (fino a CHIUSO_MAX). Poi si riprova: niente
//             gradino chiuso per sempre per colpa di un momento pesante
// (5/12, secondo giro) Davide: «si vede ancora molto pixelato sul mio iPhone». Le regole di prima tenevano i 60
// fotogrammi al secondo a costo della nitidezza: per salire ne servivano 55, e dopo la salita il telefono doveva tenerne il
// 92% di prima. Su uno schermo a 60 Hz un telefono che faceva 40-54 fotogrammi non saliva mai, e uno a 60 non accettava di
// scendere a 30-40 per un gradino più nitido: si restava a metà risoluzione (1,5 pixel per punto su un iPhone da 3)
// anche con margine da vendere. Ora conta la nitidezza, con un pavimento di fluidità: si sale finché si resta sopra i 30
// fotogrammi al secondo (e si scende sotto i 27, come prima).
export const REGOLE_SCALA = {
  finestra: 2.5,
  giu: 27, crollo: 20,
  obiettivo: 30,
  fermo: { min: 28.5, banda: 2.5, finestre: 3 },
  tieniMin: 29,
  chiuso: 30, chiusoMax: 240,
};

// passi: quanti gradini (0 = il più nitido); via: da dove si parte; costi: quanto costa disegnare ogni gradino (numeri
// relativi: pixel disegnati × quanto lavoro toglie il risparmio). Senza, ogni salita conta come 1,36 volte il lavoro (da
// 1,5 a 1,75 pixel per punto)
export function creaScala(passi, via, R = REGOLE_SCALA, costi = null) {
  // quanto costa in più salire al gradino k − 1
  const rapporto = k => (costi && costi[k] > 0 && costi[k - 1] > 0 ? Math.max(1, costi[k - 1] / costi[k]) : 1.36);
  let gradino = via;
  let storia = [];            // le finestre misurate da quando si è sul gradino
  let salito = false;         // si è appena saliti: la prossima finestra dice se il gradino regge
  const chiusi = new Map();   // gradino → { fino, durata }: salita fallita, non si riprova prima di `fino`

  const chiuso = (k, t) => { const c = chiusi.get(k); return !!c && t < c.fino; };
  const vai = k => { gradino = k; storia = []; return k; };

  // una finestra finita: fps misurati, t adesso. Restituisce il gradino nuovo, o -1 se si resta
  function finestra(fps, t) {
    storia.push(fps);
    if (salito) {
      salito = false;
      if (fps < Math.max(R.giu, R.tieniMin)) {
        // la salita costa fluidità: giù, e questo gradino si chiude per un po' (di più a ogni fallimento)
        const c = chiusi.get(gradino), durata = c ? Math.min(R.chiusoMax, c.durata * 2) : R.chiuso;
        chiusi.set(gradino, { fino: t + durata, durata });
        return vai(Math.min(passi - 1, gradino + 1));
      }
      storia = [fps];
      return -1;
    }
    const n = storia.length;
    const lento = fps < R.crollo || (fps < R.giu && n >= 2 && storia[n - 2] < R.giu);
    if (lento) return gradino < passi - 1 ? vai(gradino + 1) : -1;
    if (gradino === 0 || chiuso(gradino - 1, t)) return -1;
    const ultime = k => storia.slice(-k);
    let su = 0;
    if (n >= 2 && ultime(2).every(f => f / rapporto(gradino) >= R.obiettivo)) su = (storia[n - 1] + storia[n - 2]) / 2;
    else if (n >= R.fermo.finestre) {
      const u = ultime(R.fermo.finestre), alto = Math.max(...u), basso = Math.min(...u);
      if (basso >= R.fermo.min && alto - basso <= R.fermo.banda) su = u.reduce((a, b) => a + b, 0) / u.length;
    }
    if (!su) return -1;
    salito = true;
    return vai(gradino - 1);
  }
  return {
    finestra,
    gradino: () => gradino,
    // per ?debug e le prove: i gradini chiusi adesso (gradino: secondi che mancano)
    chiusi: t => Object.fromEntries([...chiusi].filter(([, c]) => t < c.fino).map(([k, c]) => [k, Math.round(c.fino - t)])),
  };
}
