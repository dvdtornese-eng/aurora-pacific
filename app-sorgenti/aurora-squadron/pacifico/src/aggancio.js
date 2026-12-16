// Aurora Squadron: Pacific 1942 — il tempo di un fotogramma agganciato al battito dello schermo (7/12). Solo il ciclo
// di gioco: la simulazione non lo vede (va sempre a passi fissi di PASSO, vedi main.js).
//
// Davide (7/12): «la visuale normale che insegue l'aereo scattava in ogni condizione, con ogni risoluzione». Lo schermo
// mostra un fotogramma ogni 16,67 ms (60 Hz; 8,33 a 120 Hz, 33,3 col risparmio energetico), ma il tempo che il browser
// passa al gioco non è così preciso: Safari lo dà a millesimi interi (16, 17, 17…) e ogni browser lo sposta un poco da
// un fotogramma all'altro. Il ciclo fa partire i passi di simulazione con l'accumulo di quel tempo: quando il resto
// dell'accumulo sta vicino a un passo intero, un errore di mezzo millesimo basta a fare 0 passi in un fotogramma e 2 in
// quello dopo (misurato con strumenti/cadenza.mjs e strumenti/prova-aggancio.mjs: con l'orologio dell'iPhone due
// fotogrammi su tre), e la molla della camera, che segue con il tempo del fotogramma, riceveva 16 o 17 ms a caso.
//
// Qui si stima il battito dello schermo (la media dei fotogrammi normali). Se è un numero intero di mezzi passi
// (8,33 ms: 120, 60, 40, 30 fotogrammi al secondo, con uno scarto di STIMA_TOLLERANZA), ogni fotogramma vale un numero
// intero di battiti esatti: a 60 Hz 1/60 s tondo, un passo, sempre, e la camera si muove ogni volta della stessa
// quantità; un fotogramma perso vale due battiti esatti. Gli altri schermi (90, 144 Hz…) restano col tempo vero, come
// prima. Ciò che si arrotonda non si perde: si mette da parte (debito) e quando arriva a un passo intero, o il
// fotogramma non si aggancia, si restituisce tutto, così il gioco non va né avanti né indietro rispetto all'orologio
// (con uno schermo da 59,94 Hz un passo in più ogni 17 secondi circa).
//
// Funzione pura (niente browser): strumenti/prova-aggancio.mjs la prova.

export const AGGANCIO = {
  media: 0.05,               // quanto pesa un fotogramma nella stima del battito (media mobile di una ventina; nei
                             // primi venti la media vera di quelli visti, così la stima è buona già dopo tre o quattro)
  normale: 0.25,             // un fotogramma entra nella stima se dura quanto il battito ±25%
  ristima: 20,               // dopo tanti fotogrammi di fila fuori dalla stima, il battito è cambiato: si riparte
  stimaTolleranza: 0.0004,   // s: quanto il battito stimato può stare lontano da un numero intero di mezzi passi
  tolleranza: 0.3,           // un fotogramma si aggancia se sta entro questa frazione di battito da un numero intero
  battitiMax: 4,             // oltre 4 battiti il fotogramma è perso davvero: tempo vero
  debitoMax: 1,              // in passi: oltre, il tempo messo da parte torna tutto nel fotogramma
};

export function creaAggancio(PASSO, R = AGGANCIO) {
  const mezzo = PASSO / 2;
  let debito = 0, stima = 0, strani = 0, visti = 0;
  // il tempo vero, più quello messo da parte
  const vero = v => { const u = Math.max(0, v + debito); debito = 0; return u; };
  // v: secondi passati dal fotogramma prima; restituisce i secondi da usare per questo fotogramma
  function aggancia(v) {
    if (!(v > 0)) return 0;
    // la stima del battito, solo con i fotogrammi normali (quelli persi non la spostano)
    if (stima === 0) { if (v > 0.004 && v < 0.05) { stima = v; visti = 1; } }
    else if (Math.abs(v - stima) < stima * R.normale) {
      visti++;
      stima += (v - stima) * Math.max(R.media, 1 / visti);
      strani = 0;
    }
    else if (++strani > R.ristima) { stima = v > 0.004 && v < 0.05 ? v : 0; visti = stima ? 1 : 0; strani = 0; }
    if (stima === 0) return vero(v);
    const j = Math.round(stima / mezzo);
    if (j < 1 || Math.abs(stima - j * mezzo) > R.stimaTolleranza) return vero(v);
    const battito = j * mezzo, k = Math.round(v / battito);
    if (k < 1 || k > R.battitiMax || Math.abs(v - k * battito) > battito * R.tolleranza) return vero(v);
    let usato = k * battito;
    debito += v - usato;
    if (Math.abs(debito) > PASSO * R.debitoMax) { usato += debito; debito = 0; }
    return usato;
  }
  aggancia.debito = () => debito;
  aggancia.battito = () => stima;
  return aggancia;
}
