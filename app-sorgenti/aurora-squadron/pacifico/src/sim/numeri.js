// Aurora Squadron 3D — matematica deterministica per la simulazione.
//
// La simulazione deve dare lo stesso risultato, bit per bit, su ogni browser e sul server che in futuro rigiocherà le
// partite (classifica a prova di trucco). Somma, sottrazione, moltiplicazione, divisione e radice quadrata sono esatte
// per lo standard IEEE 754 e quindi uguali ovunque; Math.sin, Math.cos, Math.atan2, Math.exp, Math.pow invece NO
// (ogni motore JavaScript le calcola a modo suo). Qui ci sono versioni scritte solo con le operazioni esatte.
// Regola: dentro `sim/` si usano solo queste funzioni, Math.sqrt, Math.abs, Math.min, Math.max, Math.floor, Math.imul.

export const PI = 3.141592653589793;
export const DUE_PI = 6.283185307179586;
export const MEZZO_PI = 1.5707963267948966;
export const GRADI = PI / 180;

export const clamp = (v, a, b) => (v < a ? a : v > b ? b : v);

// seno con riduzione all'intervallo [-π/2, π/2] e serie di Taylor fino a x^15 (errore < 1e-12, più che sufficiente)
export function sen(x) {
  // porta x in [-π, π]
  x = x - DUE_PI * Math.floor((x + PI) / DUE_PI);
  // simmetria: sin(π - x) = sin(x)
  if (x > MEZZO_PI) x = PI - x;
  else if (x < -MEZZO_PI) x = -PI - x;
  const x2 = x * x;
  // forma di Horner: x(1 - x²/6(1 - x²/20(1 - x²/42(1 - x²/72(1 - x²/110(1 - x²/156(1 - x²/210)))))))
  return x * (1 - x2 / 6 * (1 - x2 / 20 * (1 - x2 / 42 * (1 - x2 / 72 * (1 - x2 / 110 * (1 - x2 / 156 * (1 - x2 / 210)))))));
}
export const cos = x => sen(x + MEZZO_PI);

// arcotangente a due argomenti (serve all'interfaccia e ai controlli, non all'integrazione)
export function atan2(y, x) {
  if (x === 0 && y === 0) return 0;
  const ax = Math.abs(x), ay = Math.abs(y);
  // atan di un rapporto in [0,1], poi si ricompone il quadrante
  const scambia = ay > ax;
  let t = scambia ? ax / ay : ay / ax;
  // riduzione: atan(t) = π/6 + atan((t·√3 - 1)/(t + √3)) quando t > 2 - √3
  let base = 0;
  if (t > 0.2679491924311227) { base = PI / 6; t = (t * 1.7320508075688772 - 1) / (t + 1.7320508075688772); }
  const t2 = t * t;
  let a = base + t * (1 - t2 * (1 / 3 - t2 * (1 / 5 - t2 * (1 / 7 - t2 * (1 / 9 - t2 * (1 / 11 - t2 / 13))))));
  if (scambia) a = MEZZO_PI - a;
  if (x < 0) a = PI - a;
  return y < 0 ? -a : a;
}

// generatore pseudo-casuale con seme (mulberry32): Math.imul e >>> sono esatti ovunque
export function rng(seme) {
  let s = seme >>> 0;
  return function () {
    s = (s + 0x6d2b79f5) >>> 0;
    let t = s;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

// mescola due interi in un numero in [0,1): serve al rumore del terreno
export function hash2(x, y, seme) {
  let h = Math.imul(x | 0, 374761393) ^ Math.imul(y | 0, 668265263) ^ Math.imul(seme | 0, 2246822519);
  h = Math.imul(h ^ (h >>> 13), 1274126177);
  h ^= h >>> 16;
  return (h >>> 0) / 4294967296;
}

// impronta di una lista di numeri (FNV-1a sui byte dei double): due partite uguali danno la stessa impronta
const _f = new Float64Array(1), _b = new Uint8Array(_f.buffer);
export function impronta(numeri, h = 2166136261) {
  for (let i = 0; i < numeri.length; i++) {
    _f[0] = numeri[i];
    for (let k = 0; k < 8; k++) { h ^= _b[k]; h = Math.imul(h, 16777619); }
  }
  return h >>> 0;
}
