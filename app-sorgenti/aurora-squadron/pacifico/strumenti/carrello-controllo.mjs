// Aurora Squadron: Pacific 1942 — controllo del carrello di ogni aereo del giocatore (18/12, Icaro, regole 118).
// Davide (18/12): «quasi tutti i modelli hanno dei carrelli fatti male, il carrello posteriore non esisterebbe, di solito sono solo i
// due carrelli sotto le ali, e in atterraggio va simulato bene». Qui si misurano i VERTICI VERI di src/modelli/carrello-<id>.glb
// (le gambe giù, nel riferimento dell'aereo: muso −z, y in alto) e si controlla che:
//   1. le gambe siano tre e al posto giusto: due principali simmetriche sotto le ali, davanti al baricentro, più UNA sola sulla mezzeria,
//      in fondo (ruotino di coda) oppure davanti (P-38, triciclo); niente gambe «a metà» fusoliera;
//   2. i numeri della simulazione e della grafica siano quelli del modello: `ruote` (aerei-dati.js), `ASSETTO.riposo` e `RUOTE_GEO` (pista.js);
//   3. nell'assetto di riposo le TRE ruote tocchino la pista (il ruotino non galleggia e non entra sotto).
// Uso:  node app-sorgenti/aurora-squadron/pacifico/strumenti/carrello-controllo.mjs            (il controllo, parte dalla prova-regressioni)
//       node .../carrello-controllo.mjs --misura                                                (stampa le misure e i numeri da scrivere)
import path from 'node:path';
import { NodeIO } from '@gltf-transform/core';
import { ALL_EXTENSIONS } from '@gltf-transform/extensions';
import { PAC } from './comune.mjs';

export const AEREI_CARRELLO = ['p51', 'f4u', 'p38', 'p47', 'tbf', 'sbd', 'a6m', 'jfight', 'f6f', 'b25', 'g3m', 'c47', 'p47d', 'a6m46', 'rustwing'];
// i due a triciclo (ruotino davanti, non dietro): il P-38 e il B-25 (18/12)
export const TRICICLO = ['p38', 'b25'];

// m: composizione di matrici 4×4 a colonne (come glTF)
const per = (a, b) => { const o = new Array(16).fill(0); for (let c = 0; c < 4; c++) for (let r = 0; r < 4; r++) for (let k = 0; k < 4; k++) o[c * 4 + r] += a[k * 4 + r] * b[c * 4 + k]; return o; };
function visita(nodo, M, fn) {
  const W = per(M, nodo.getMatrix()), mesh = nodo.getMesh();
  if (mesh) for (const p of mesh.listPrimitives()) {
    const P = p.getAttribute('POSITION'), v = [0, 0, 0];
    for (let i = 0; i < P.getCount(); i++) { P.getElement(i, v); fn(W[0] * v[0] + W[4] * v[1] + W[8] * v[2] + W[12], W[1] * v[0] + W[5] * v[1] + W[9] * v[2] + W[13], W[2] * v[0] + W[6] * v[1] + W[10] * v[2] + W[14]); }
  }
  for (const f of nodo.listChildren()) visita(f, W, fn);
}
const IDENT = [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1];

// le gambe di un carrello (gambe giù): per ognuna il punto di contatto (il centro dei vertici entro 4 cm dal più basso) e la scatola
export async function misuraGambe(id) {
  const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
  const doc = await io.read(path.join(PAC, `src/modelli/carrello-${id}.glb`));
  const gambe = {};
  for (const nodo of doc.getRoot().listScenes()[0].listChildren()) {
    const pts = []; visita(nodo, IDENT, (x, y, z) => pts.push([x, y, z]));
    const mn = [1e9, 1e9, 1e9], mx = [-1e9, -1e9, -1e9];
    for (const p of pts) for (let k = 0; k < 3; k++) { mn[k] = Math.min(mn[k], p[k]); mx[k] = Math.max(mx[k], p[k]); }
    const bas = pts.filter(p => p[1] < mn[1] + 0.04);
    gambe[nodo.getName().replace('Carrello', '')] = {
      x: bas.reduce((s, p) => s + p[0], 0) / bas.length, y: mn[1], z: bas.reduce((s, p) => s + p[2], 0) / bas.length, min: mn, max: mx,
    };
  }
  return gambe;
}

// i numeri che il resto del gioco deve avere: ruote (m sotto l'origine), asse (z delle principali), largo (x di ognuna), riposo (rad)
export function derivati(g) {
  const terza = g.Coda || g.Muso;
  const yP = (g.Sinistra.y + g.Destra.y) / 2, zP = (g.Sinistra.z + g.Destra.z) / 2;
  const dy = terza.y - yP, dz = terza.z - zP;
  return { ruote: -yP, asse: zP, largo: (Math.abs(g.Sinistra.x) + Math.abs(g.Destra.x)) / 2, riposo: Math.atan(dy / dz), triciclo: !g.Coda, terza, dy, dz };
}
// quanto sta sopra la pista (m) la terza ruota quando l'aereo, a ruote principali posate, ha l'assetto `fi` (muso su, rad): zero = tocca
export const altezzaTerza = (d, fi) => d.dy * Math.cos(fi) - d.dz * Math.sin(fi);

export async function controlla(ok) {
  const { AEREI } = await import(path.join(PAC, 'src/sim/aerei-dati.js'));
  const { ASSETTO, RUOTE_GEO } = await import(path.join(PAC, 'src/sim/pista.js'));
  for (const id of AEREI_CARRELLO) {
    const g = await misuraGambe(id), nomi = Object.keys(g).sort().join(',');
    const tri = TRICICLO.includes(id);
    ok(`carrello ${id}: tre gambe (Destra, Sinistra e ${tri ? 'Muso' : 'Coda'}), niente altro`, nomi === (tri ? 'Destra,Muso,Sinistra' : 'Coda,Destra,Sinistra'), nomi);
    if (!g.Sinistra || !g.Destra || !(g.Coda || g.Muso)) continue;
    const d = derivati(g), L = g.Sinistra, R = g.Destra, T = d.terza;
    ok(`carrello ${id}: le due principali sono simmetriche (x opposta, stessa quota e stessa z)`, Math.abs(L.x + R.x) <= 0.12 && Math.abs(L.y - R.y) <= 0.05 && Math.abs(L.z - R.z) <= 0.15,
      `x ${L.x.toFixed(2)}/${R.x.toFixed(2)} y ${L.y.toFixed(2)}/${R.y.toFixed(2)} z ${L.z.toFixed(2)}/${R.z.toFixed(2)}`);
    ok(`carrello ${id}: le principali stanno sotto le ali, larghe (≥ 1,0 m per lato) e davanti al baricentro (z da −6 a −0,5 m: il C-47 ha le ruote sotto gondole che stanno a −4,7)`, d.largo >= 1 && d.asse < -0.5 && d.asse > -6, `largo ${d.largo.toFixed(2)} z ${d.asse.toFixed(2)}`);
    ok(`carrello ${id}: ${tri ? 'il ruotino anteriore' : 'il ruotino di coda'} sta sulla mezzeria, ${tri ? 'davanti alle principali' : 'in fondo, ad almeno 4,5 m dalle principali (non a metà fusoliera)'}`,
      Math.abs(T.x) <= 0.12 && (tri ? d.dz <= -2.5 : d.dz >= 4.5 && T.z >= 2), `x ${T.x.toFixed(2)} z ${T.z.toFixed(2)} (${d.dz.toFixed(2)} m dalle principali)`);
    ok(`carrello ${id}: la terza ruota è più alta del fondo delle principali del dislivello giusto per un assetto da 0 a 17° (non una gamba lunga)`, d.riposo >= -0.01 && d.riposo <= 0.3, `assetto ${(d.riposo * 180 / Math.PI).toFixed(1)}°`);
    ok(`carrello ${id}: ruote (aerei-dati.js) = fondo delle ruote del modello`, Math.abs(AEREI[id].ruote - d.ruote) <= 0.03, `${AEREI[id].ruote} contro ${d.ruote.toFixed(2)}`);
    const geo = RUOTE_GEO[id] || {};
    ok(`carrello ${id}: attorno a cui ruota l'aereo a terra (RUOTE_GEO asse e largo) = ruote principali del modello`, Math.abs((geo.asse ?? 99) - d.asse) <= 0.05 && Math.abs((geo.largo ?? 99) - d.largo) <= 0.05,
      `asse ${geo.asse} contro ${d.asse.toFixed(2)}, largo ${geo.largo} contro ${d.largo.toFixed(2)}`);
    const A = ASSETTO[id];
    ok(`carrello ${id}: l'aereo ha il suo assetto a terra in ASSETTO (non quello di riserva)`, !!A);
    if (A) {
      const h = altezzaTerza(d, A.riposo);
      ok(`carrello ${id}: nell'assetto di riposo le tre ruote toccano la pista (la terza a meno di 3 cm)`, Math.abs(h) <= 0.03, `${(h * 100).toFixed(1)} cm ${h > 0 ? 'sopra' : 'sotto'} (riposo ${A.riposo}, dal modello ${d.riposo.toFixed(3)})`);
      ok(`carrello ${id}: triciclo solo per il P-38 e il B-25`, !!A.triciclo === tri);
    }
  }
}

// ---- a mano: --misura stampa i numeri da scrivere in sim/pista.js e sim/aerei-dati.js
if (process.argv[1] && path.resolve(process.argv[1]) === import.meta.filename) {
  if (process.argv.includes('--misura')) {
    const r = n => +n.toFixed(2);
    for (const id of AEREI_CARRELLO) {
      const g = await misuraGambe(id), d = derivati(g);
      console.log(`${id}: ruote ${r(d.ruote)}  RUOTE_GEO { asse: ${r(d.asse)}, largo: ${r(d.largo)} }  riposo ${+d.riposo.toFixed(3)} rad (${(d.riposo * 180 / Math.PI).toFixed(1)}°)  terza (${r(d.terza.x)}, ${r(d.terza.y)}, ${r(d.terza.z)})`);
    }
  } else {
    let errori = 0;
    await controlla((nome, si, dett = '') => { console.log(`${si ? 'ok  ' : 'NO  '} ${nome}${dett ? '  ' + dett : ''}`); if (!si) errori++; });
    console.log(errori ? `\n${errori} controlli falliti` : '\ntutto ok');
    process.exit(errori ? 1 : 0);
  }
}
