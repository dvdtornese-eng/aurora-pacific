// Aurora Squadron: Pacific 1942 — le «isole» di una maglia: i gruppi di triangoli attaccati fra loro. Un modello di
// Meshy è un guscio solo; quando gli si tolgono dei pezzi per posizione (carrello, serbatoi, pale ferme:
// strumenti/prepara-caccia.mjs) può restare un pezzetto che non tocca più niente, sospeso accanto all'aereo.
//
// Davide (7/12): «il P-47 ha un pezzo di solido nero bloccato vicino all'elica». Era il fondo di una pala ferma: il
// taglio delle pale finiva a z −4,87 e quel pezzo (47 triangoli, 34 cm) stava appena dietro, fuori dalla cappottatura.
//
// Qui c'è solo il conto, senza librerie, per chi lo usa:
//   strumenti/controlla-modelli.mjs  ferma la build se un aereo del giocatore ha un pezzo staccato che si vede
//   strumenti/togli-isole.mjs        li elenca e li toglie dal file
// Non tutto ciò che è staccato è un resto: una PEZZA (eUnaPezza, qui sotto) è pelle nuova appoggiata sul corpo.

// pos: le posizioni dei vertici (x, y, z in fila, in metri nel riferimento del gioco); ind: gli indici dei triangoli.
// I vertici nello stesso punto contano come uno solo (lungo le cuciture della texture sono doppi): `passo` è la
// griglia su cui si arrotondano (un decimo di millimetro).
// Torna le isole dalla più grande: { triangoli: [numero del triangolo…], min, max, centro, diagonale }
export function trovaIsole(pos, ind, passo = 1e-4) {
  const nv = pos.length / 3, nt = Math.floor(ind.length / 3);
  // un numero per ogni punto dello spazio
  const punti = new Map(), punto = new Int32Array(nv);
  for (let i = 0; i < nv; i++) {
    const k = `${Math.round(pos[i * 3] / passo)},${Math.round(pos[i * 3 + 1] / passo)},${Math.round(pos[i * 3 + 2] / passo)}`;
    let n = punti.get(k);
    if (n === undefined) { n = punti.size; punti.set(k, n); }
    punto[i] = n;
  }
  // unione dei punti che stanno nello stesso triangolo
  const capo = Int32Array.from({ length: punti.size }, (_, i) => i);
  const trova = a => { while (capo[a] !== a) { capo[a] = capo[capo[a]]; a = capo[a]; } return a; };
  for (let t = 0; t < nt; t++) {
    const a = trova(punto[ind[t * 3]]);
    capo[trova(punto[ind[t * 3 + 1]])] = a;
    capo[trova(punto[ind[t * 3 + 2]])] = a;
  }
  const per = new Map();
  for (let t = 0; t < nt; t++) {
    const c = trova(punto[ind[t * 3]]);
    let isola = per.get(c);
    if (!isola) per.set(c, isola = { triangoli: [], min: [Infinity, Infinity, Infinity], max: [-Infinity, -Infinity, -Infinity] });
    isola.triangoli.push(t);
    for (let k = 0; k < 3; k++) for (let a = 0; a < 3; a++) {
      const v = pos[ind[t * 3 + k] * 3 + a];
      if (v < isola.min[a]) isola.min[a] = v;
      if (v > isola.max[a]) isola.max[a] = v;
    }
  }
  const isole = [...per.values()];
  for (const i of isole) {
    i.centro = i.min.map((m, a) => (m + i.max[a]) / 2);
    i.diagonale = Math.hypot(...i.max.map((m, a) => m - i.min[a]));
  }
  return isole.sort((a, b) => b.triangoli.length - a.triangoli.length);
}

// Una PEZZA è un'isola appoggiata sul corpo: una lastra (con un bordo, non un guscio chiuso) e tutto il suo bordo a
// meno di `tolleranza` dalla pelle del corpo. Non è un resto sospeso: è pelle rifatta sopra un buco. Le fa
// strumenti/togli-moncone.mjs (8/12, sotto le ali del P-51D, 4 mm fuori dalla pelle vera); togli-isole le lascia,
// controlla-modelli non le conta. Un pezzo sospeso, anche se vicino, ha almeno un punto del bordo lontano dalla pelle.
// Tolleranza 2 cm: le pezze del P-51D arrivano a 11 mm sul bordo d'attacco (la pelle sotto curva fra un vertice e
// l'altro); i resti sospesi misurati l'8/12 su P-51D e Corsair stanno da 2,7 cm in su.
// isola e corpo come li torna trovaIsole (il corpo è la prima); pos e ind come per trovaIsole.
export function eUnaPezza(isola, corpo, pos, ind, tolleranza = PEZZA_TOLLERANZA) {
  return bordoDalCorpo(isola, corpo, pos, ind, tolleranza) <= tolleranza;
}

// quanto è lontano dalla pelle del corpo il punto del bordo più lontano (metri); Infinity per un guscio chiuso. Smette
// di cercare (e torna un numero più grande) appena un punto supera `basta`.
export function bordoDalCorpo(isola, corpo, pos, ind, basta = Infinity, passo = 1e-4) {
  // il bordo: i lati usati da un triangolo solo dell'isola (vertici nello stesso punto contano come uno)
  const chiave = i => `${Math.round(pos[i * 3] / passo)},${Math.round(pos[i * 3 + 1] / passo)},${Math.round(pos[i * 3 + 2] / passo)}`;
  const lati = new Map();
  for (const t of isola.triangoli) for (let k = 0; k < 3; k++) {
    const a = ind[t * 3 + k], b = ind[t * 3 + (k + 1) % 3], ka = chiave(a), kb = chiave(b);
    const l = ka < kb ? `${ka}|${kb}` : `${kb}|${ka}`;
    const c = lati.get(l);
    lati.set(l, c ? { n: c.n + 1, a, b } : { n: 1, a, b });
  }
  const bordo = new Set();
  for (const { n, a, b } of lati.values()) if (n === 1) { bordo.add(a); bordo.add(b); }
  if (!bordo.size) return Infinity;   // un guscio chiuso sta in piedi da solo: non è una pezza
  // i triangoli del corpo vicino all'isola (nella sua scatola allargata di `basta`, o di 10 cm)
  const largo = Number.isFinite(basta) ? basta : 0.1;
  const vicini = corpo.triangoli.filter(t => {
    for (let a = 0; a < 3; a++) {
      const v = [0, 1, 2].map(k => pos[ind[t * 3 + k] * 3 + a]);
      if (Math.max(...v) < isola.min[a] - largo || Math.min(...v) > isola.max[a] + largo) return false;
    }
    return true;
  }).map(t => [0, 1, 2].map(k => { const j = ind[t * 3 + k]; return [pos[j * 3], pos[j * 3 + 1], pos[j * 3 + 2]]; }));
  let peggio = 0;
  for (const i of bordo) {
    const p = [pos[i * 3], pos[i * 3 + 1], pos[i * 3 + 2]];
    let d = Infinity;
    for (const v of vicini) { d = Math.min(d, distanzaTriangolo(p, ...v)); if (d <= peggio) break; }
    peggio = Math.max(peggio, d);
    if (peggio > basta) break;
  }
  return peggio;
}

export const PEZZA_TOLLERANZA = 0.02;

// distanza di un punto da un triangolo (il punto più vicino del triangolo: Ericson, Real-Time Collision Detection 5.1.5)
export function distanzaTriangolo(p, a, b, c) {
  const sub = (u, v) => [u[0] - v[0], u[1] - v[1], u[2] - v[2]], dot = (u, v) => u[0] * v[0] + u[1] * v[1] + u[2] * v[2];
  const ab = sub(b, a), ac = sub(c, a), ap = sub(p, a);
  const d1 = dot(ab, ap), d2 = dot(ac, ap);
  const dist = q => Math.hypot(p[0] - q[0], p[1] - q[1], p[2] - q[2]);
  const lungo = (o, u, s) => [o[0] + u[0] * s, o[1] + u[1] * s, o[2] + u[2] * s];
  if (d1 <= 0 && d2 <= 0) return dist(a);
  const bp = sub(p, b), d3 = dot(ab, bp), d4 = dot(ac, bp);
  if (d3 >= 0 && d4 <= d3) return dist(b);
  const vc = d1 * d4 - d3 * d2;
  if (vc <= 0 && d1 >= 0 && d3 <= 0) return dist(lungo(a, ab, d1 / (d1 - d3)));
  const cp = sub(p, c), d5 = dot(ab, cp), d6 = dot(ac, cp);
  if (d6 >= 0 && d5 <= d6) return dist(c);
  const vb = d5 * d2 - d1 * d6;
  if (vb <= 0 && d2 >= 0 && d6 <= 0) return dist(lungo(a, ac, d2 / (d2 - d6)));
  const va = d3 * d6 - d5 * d4;
  if (va <= 0 && d4 - d3 >= 0 && d5 - d6 >= 0) return dist(lungo(b, sub(c, b), (d4 - d3) / ((d4 - d3) + (d5 - d6))));
  const den = 1 / (va + vb + vc), v = vb * den, w = vc * den;
  return dist([a[0] + ab[0] * v + ac[0] * w, a[1] + ab[1] * v + ac[1] * w, a[2] + ab[2] * v + ac[2] * w]);
}

// una riga per dire dov'è un'isola e quanto è grande (i metri con la virgola, come nel resto dei messaggi)
export function descriviIsola(i) {
  const m = v => v.toFixed(2).replace('.', ',').replace('-', '−');
  return `${i.triangoli.length} triangoli, ${Math.round(i.diagonale * 100)} cm, attorno a x ${m(i.centro[0])} y ${m(i.centro[1])} z ${m(i.centro[2])}`;
}
