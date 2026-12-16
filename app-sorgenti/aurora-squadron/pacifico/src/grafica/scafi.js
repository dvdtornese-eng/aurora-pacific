// Aurora Squadron: Pacific 1942 — lo scafo «pieno» delle navi vere (2/12).
// Davide: «le navi si vedono bucate, non poggiano nel mare: alcune sembrano sospese, altre navigano sotto l'acqua».
// I modelli delle navi sono alleggeriti (strumenti/alleggerisci-modello.mjs): nei fianchi restano dei buchi (fino al 13%
// dei lati è aperto). Il mare si disegna per primo e senza profondità (grafica/mare.js) e lo scafo è tagliato a quota
// zero (nemici3d.js): da ogni buco si vedeva il mare DENTRO la nave, e la nave sembrava una sagoma posata sull'acqua.
// Qui, una volta per modello, si costruisce un «tappo» scuro dentro lo scafo: segue la linea di galleggiamento un filo
// più stretto, sale fino al ponte e si chiude sopra. Dai buchi si vede l'interno in ombra, non più il mare.
//
// Come si misura: il modello si taglia a fette orizzontali ogni mezzo metro; ogni fetta dà, per ogni tratto lungo lo
// scafo, il punto più esterno a sinistra e a destra. La linea di galleggiamento è la fetta più stretta fra 0 e 2 m
// (così il tappo resta dentro anche dove lo scafo si allarga salendo); l'altezza è l'ultima fetta ancora larga quanto
// lo scafo (meno mezzo metro, e la più bassa dei tratti vicini: dove il ponte fa uno scalino il tappo non sporge).
// Le misure stanno anche in g.userData.scafo: le usa la schiuma attorno allo scafo (nemici3d.js).

const FETTA = 0.5, PRIMA = 0.25;       // fette ogni mezzo metro, la prima a 25 cm sopra l'acqua
const ACQUA = 4;                       // le fette della linea di galleggiamento (fino a 1,75 m)
const RIENTRO = 0.35;                  // quanto il tappo sta dentro il fianco (m)
const LARGO_SCAFO = 0.85;              // una fetta è «scafo» se arriva almeno all'85% della linea di galleggiamento
const BUCO = 3;                        // fette di fila senza fianco che si accettano (un buco alto fino a 1,5 m)
const FONDO = -1;                      // il tappo scende sotto il pelo dell'acqua (lì lo taglia il piano a quota zero)

// misura uno scafo. pos: posizioni (x, y, z) con la prua verso −z e il pelo dell'acqua a y = 0; ind: indici o null;
// passo: lunghezza dei tratti (m). Torna { z0, passo, sx, dx, alto } (un valore per tratto, NaN dove non c'è scafo)
export function misuraScafo(pos, ind, passo = 2) {
  const nv = pos.length / 3, nt = ind ? ind.length / 3 : nv / 3;
  let z0 = Infinity, z1 = -Infinity, y1 = -Infinity;
  for (let i = 0; i < nv; i++) { const y = pos[i * 3 + 1], z = pos[i * 3 + 2]; if (z < z0) z0 = z; if (z > z1) z1 = z; if (y > y1) y1 = y; }
  const nb = Math.max(1, Math.ceil((z1 - z0) / passo));
  const nf = Math.max(ACQUA, Math.min(80, Math.floor((Math.min(y1, 40) - PRIMA) / FETTA) + 1));
  // per ogni fetta e tratto: il punto più a sinistra (x < 0) e più a destra (x > 0); NaN = nessun fianco lì
  const sx = new Float32Array(nf * nb).fill(NaN), dx = new Float32Array(nf * nb).fill(NaN);
  const segna = (f, x, z) => {
    const b = Math.min(nb - 1, Math.max(0, Math.floor((z - z0) / passo))), k = f * nb + b;
    if (x < 0) { if (!(sx[k] <= x)) sx[k] = x; } else if (!(dx[k] >= x)) dx[k] = x;
  };
  const vi = t => ind ? ind[t] : t;
  const p = [0, 0, 0, 0, 0, 0];   // i (fino a) due punti dove il triangolo attraversa la fetta: x, z
  for (let t = 0; t < nt; t++) {
    const a = vi(t * 3) * 3, b = vi(t * 3 + 1) * 3, c = vi(t * 3 + 2) * 3;
    const ya = pos[a + 1], yb = pos[b + 1], yc = pos[c + 1];
    const lo = Math.min(ya, yb, yc), hi = Math.max(ya, yb, yc);
    const f0 = Math.max(0, Math.ceil((lo - PRIMA) / FETTA)), f1 = Math.min(nf - 1, Math.floor((hi - PRIMA) / FETTA));
    for (let f = f0; f <= f1; f++) {
      const y = PRIMA + f * FETTA;
      let n = 0;
      for (const [i, j] of [[a, b], [b, c], [c, a]]) {
        const yi = pos[i + 1], yj = pos[j + 1];
        if ((yi <= y) === (yj <= y)) continue;
        const u = (y - yi) / (yj - yi);
        p[n * 2] = pos[i] + (pos[j] - pos[i]) * u; p[n * 2 + 1] = pos[i + 2] + (pos[j + 2] - pos[i + 2]) * u; n++;
        if (n === 2) break;
      }
      if (n < 2) { if (n === 1) segna(f, p[0], p[1]); continue; }
      // il segmento si percorre a passi di mezzo tratto: un triangolo lungo segna tutti i tratti che attraversa
      const quanti = Math.ceil(Math.abs(p[3] - p[1]) / (passo * 0.5)) + 1;
      for (let s = 0; s <= quanti; s++) { const u = s / quanti; segna(f, p[0] + (p[2] - p[0]) * u, p[1] + (p[3] - p[1]) * u); }
    }
  }
  // la linea di galleggiamento: per ogni lato la fetta più stretta fra quelle basse che lo hanno
  const lineaS = new Float32Array(nb).fill(NaN), lineaD = new Float32Array(nb).fill(NaN);
  for (let b = 0; b < nb; b++) {
    for (let f = 0; f < ACQUA; f++) {
      const s = sx[f * nb + b], d = dx[f * nb + b];
      if (s === s && !(lineaS[b] >= s)) lineaS[b] = s;
      if (d === d && !(lineaD[b] <= d)) lineaD[b] = d;
    }
  }
  riempiBuchi(lineaS); riempiBuchi(lineaD);
  // mediana, poi il tratto più stretto fra sé e i vicini: dove lo scafo si stringe (prua, poppa) il tappo non sporge
  const S = stringi(mediana(lineaS), 1), D = stringi(mediana(lineaD), -1);
  // l'altezza: l'ultima fetta ancora larga quanto lo scafo, lato per lato (un buco alto fino a BUCO fette non la
  // ferma), e poi la più bassa dei due lati: l'isola di una portaerei, tutta su un fianco, non alza il tappo
  const altoGrezzo = new Float32Array(nb).fill(NaN);
  const ultimaFetta = (b, lato, soglia) => {
    let ultima = 0, vuote = 0;
    for (let f = 0; f < nf; f++) {
      const v = lato[f * nb + b];
      if (v === v && Math.abs(v) >= soglia) { ultima = f; vuote = 0; } else if (++vuote > BUCO) break;
    }
    return ultima;
  };
  for (let b = 0; b < nb; b++) {
    if (!(D[b] - S[b] > 1)) continue;
    const ultima = Math.min(ultimaFetta(b, sx, -S[b] * LARGO_SCAFO), ultimaFetta(b, dx, D[b] * LARGO_SCAFO));
    altoGrezzo[b] = Math.max(1, PRIMA + ultima * FETTA - 0.5);
  }
  // dove il ponte fa uno scalino il tappo prende la quota più bassa dei tratti vicini (due per parte)
  const alto = new Float32Array(nb).fill(NaN);
  for (let b = 0; b < nb; b++) {
    if (altoGrezzo[b] !== altoGrezzo[b]) continue;
    let m = altoGrezzo[b];
    for (let k = -2; k <= 2; k++) { const v = altoGrezzo[b + k]; if (v === v && v < m) m = v; }
    alto[b] = m;
  }
  // il tappo sta un filo dentro il fianco; dove resta più stretto di 30 cm (le punte) non c'è
  for (let b = 0; b < nb; b++) {
    S[b] += RIENTRO; D[b] -= RIENTRO;
    if (!(D[b] - S[b] > 0.3) || alto[b] !== alto[b]) { S[b] = D[b] = alto[b] = NaN; }
  }
  return { z0, passo, sx: S, dx: D, alto };
}

// i tratti vuoti fra due tratti misurati (un buco nel fianco proprio al pelo dell'acqua) si riempiono a metà strada
function riempiBuchi(a) {
  let prima = -1;
  for (let b = 0; b < a.length; b++) {
    if (a[b] !== a[b]) continue;
    if (prima >= 0 && b - prima > 1) for (let k = prima + 1; k < b; k++) a[k] = a[prima] + (a[b] - a[prima]) * (k - prima) / (b - prima);
    prima = b;
  }
}
// mediana su cinque tratti: un pezzo che sporge (una scaletta, una lancia) non allarga il tappo
function mediana(a) {
  const out = new Float32Array(a.length).fill(NaN), w = [];
  for (let b = 0; b < a.length; b++) {
    if (a[b] !== a[b]) continue;
    w.length = 0;
    for (let k = -2; k <= 2; k++) { const v = a[b + k]; if (v === v) w.push(v); }
    w.sort((x, y) => x - y);
    out[b] = w[w.length >> 1];
  }
  return out;
}

// per ogni tratto il valore più vicino al centro fra sé e i due vicini (verso: 1 a sinistra, −1 a destra)
function stringi(a, verso) {
  const out = new Float32Array(a.length).fill(NaN);
  for (let b = 0; b < a.length; b++) {
    if (a[b] !== a[b]) continue;
    let m = a[b];
    for (const k of [b - 1, b + 1]) { const v = a[k]; if (v === v && (v - m) * verso > 0) m = v; }
    out[b] = m;
  }
  return out;
}

// i triangoli del tappo (senza indici): fianco sinistro, fianco destro, coperchio e le due chiusure in punta.
// Torna { pos, nor } in Float32Array, con le facce girate verso fuori
export function tappoScafo(m) {
  const pos = [], nor = [];
  const tri = (a, b, c) => {
    pos.push(...a, ...b, ...c);
    const ux = b[0] - a[0], uy = b[1] - a[1], uz = b[2] - a[2], vx = c[0] - a[0], vy = c[1] - a[1], vz = c[2] - a[2];
    let nx = uy * vz - uz * vy, ny = uz * vx - ux * vz, nz = ux * vy - uy * vx;
    const l = Math.hypot(nx, ny, nz) || 1; nx /= l; ny /= l; nz /= l;
    for (let k = 0; k < 3; k++) nor.push(nx, ny, nz);
  };
  const quad = (a, b, c, d) => { tri(a, b, c); tri(a, c, d); };
  const { z0, passo, sx, dx, alto } = m, nb = sx.length;
  const z = b => z0 + (b + 0.5) * passo;
  let primo = -1;
  for (let b = 0; b < nb; b++) {
    const ok = alto[b] === alto[b], dopo = b + 1 < nb && alto[b + 1] === alto[b + 1];
    if (ok && primo < 0) {   // chiusura a prua (guarda −z)
      primo = b;
      quad([sx[b], FONDO, z(b)], [sx[b], alto[b], z(b)], [dx[b], alto[b], z(b)], [dx[b], FONDO, z(b)]);
    }
    if (!ok) continue;
    if (dopo) {
      const a = b, c = b + 1;
      // fianco sinistro (guarda −x), fianco destro (guarda +x), coperchio (guarda +y)
      quad([sx[a], FONDO, z(a)], [sx[c], FONDO, z(c)], [sx[c], alto[c], z(c)], [sx[a], alto[a], z(a)]);
      quad([dx[a], FONDO, z(a)], [dx[a], alto[a], z(a)], [dx[c], alto[c], z(c)], [dx[c], FONDO, z(c)]);
      quad([sx[a], alto[a], z(a)], [sx[c], alto[c], z(c)], [dx[c], alto[c], z(c)], [dx[a], alto[a], z(a)]);
    } else {                 // chiusura a poppa (guarda +z), poi si ricomincia se più indietro c'è altro scafo
      quad([sx[b], FONDO, z(b)], [dx[b], FONDO, z(b)], [dx[b], alto[b], z(b)], [sx[b], alto[b], z(b)]);
      primo = -1;
    }
  }
  return { pos: new Float32Array(pos), nor: new Float32Array(nor) };
}

// la linea di galleggiamento in breve, per la schiuma: dove inizia e finisce lo scafo (z) e la sua larghezza massima
export function lineaScafo(m) {
  let a = Infinity, b = -Infinity, largo = 0;
  for (let i = 0; i < m.sx.length; i++) {
    if (m.alto[i] !== m.alto[i]) continue;
    const z = m.z0 + (i + 0.5) * m.passo;
    if (z < a) a = z; if (z > b) b = z;
    largo = Math.max(largo, m.dx[i] - m.sx[i] + 2 * RIENTRO);
  }
  return a < b ? { prua: a - m.passo / 2, poppa: b + m.passo / 2, largo } : null;
}
