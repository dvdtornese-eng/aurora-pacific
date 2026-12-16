// Aurora Squadron: Pacific 1942 — lo sbarco anfibio (16/12, regole 72).
//
// Una missione con `def.sbarco = N`: N mezzi da sbarco americani partono al largo della base nemica e vanno dritti verso la
// spiaggia. Quattro batterie costiere sparano ai mezzi (colonne d'acqua, ogni tanto un colpo a segno), gli Zero che passano
// vicino ai mezzi li mitragliano, un incrociatore e due cacciatorpediniere bombardano la costa (e logorano le batterie) mentre
// i cacciatorpediniere stendono la cortina di fumo avanti e indietro davanti alla spiaggia. Il giocatore le protegge:
// abbatte gli Zero e distrugge le batterie con bombe e razzi. Riuscita se N mezzi toccano la spiaggia.
// Stesse regole di volo.js: niente Math.random né trigonometria di Math, tutto dipende dal passo e da casuale(s).
//
// [DA VERIFICARE] Velocità, salute e rapidità del fuoco sono inventate: la prova (prova-sbarco-browser.mjs) le tara.

import { sen, cos, atan2 } from './numeri.js';
import { quotaSuolo } from './mondo.js';
import { casuale } from './nemici.js';
import { aggiungiNaveFissa } from './navi.js';

export const SBARCO = {
  partenza: 2000,      // m dalla spiaggia
  vel: 9.5,            // m/s dei mezzi
  salute: 700,         // un mezzo
  colpo: 220,          // danno di un colpo di batteria a segno
  probColpo: 0.16,     // quanti colpi delle batterie vanno a segno
  tiroMin: 420, tiroVar: 200,   // passi tra due colpi di una batteria (7-10 s)
  portata: 3000,       // m dalla batteria
  battSalute: 1500,    // una batteria (una bomba la distrugge, due razzi)
  bombardaDanno: 50,   // quanto toglie alle batterie un colpo di nave a segno
  zeroRaggio: 600,     // m: uno Zero più vicino di così a un mezzo lo mitraglia
  zeroDanno: 0.5,      // salute per passo (30 al secondo)
};

// il mezzo nel mondo: si parte a `dist` metri dalla spiaggia, di lato `lat`
function posto(sb, dist, lat) { return [sb.sx + sb.ux * dist - sb.uz * lat, sb.sz + sb.uz * dist + sb.ux * lat]; }

export function creaSbarco(s) {
  s.sbarchi = []; s.batterieCosta = []; s.sbarcati = 0; s.sbarcoFatto = -1; s.sbarcoPersi = 0; s.batterieGiu = 0; s.sbarco = null;
  const N = s.mis && s.mis.def && s.mis.def.sbarco | 0;
  if (!N || s.scuola) return;
  const b = s.terreno.base;
  // la rotta: verso est se l'acqua è libera per 3,2 km dopo la costa, altrimenti si gira di 15° alla volta
  let sb = null;
  for (let k = 0; k < 24 && !sb; k++) {
    const a = ((k & 1 ? 1 : -1) * ((k + 1) >> 1)) * 0.2618;
    const ux = cos(a), uz = sen(a);
    let r = 0; while (r < 3000 && quotaSuolo(s.terreno, b.cx + ux * r, b.cz + uz * r) > 0.3) r += 20;
    if (r >= 3000) continue;
    let libero = true;
    for (let q = r; q < r + SBARCO.partenza + 900; q += 40) if (quotaSuolo(s.terreno, b.cx + ux * q, b.cz + uz * q) > 0.3) { libero = false; break; }
    if (libero) sb = { ux, uz, sx: b.cx + ux * r, sz: b.cz + uz * r };
  }
  if (!sb) return;
  s.sbarco = sb;
  for (let k = 0; k < N; k++) {
    const [x, z] = posto(sb, SBARCO.partenza + (k & 1) * 70 + (k >> 1) * 15, (k - (N - 1) / 2) * 34);
    s.sbarchi.push({ x, z, ox: x, oz: z, fx: -sb.ux, fz: -sb.uz, vivo: 1, sbarcato: 0, salute: SBARCO.salute, saluteMax: SBARCO.salute, affondataAl: -1, sbarcatoAl: -1, colpitoAl: -1 });
  }
  // le batterie: sulla terra dietro la spiaggia, a tratti di lato; si cerca terra soda entrando verso l'interno
  // (regole 72) sulla costa, non sul pendio: dalla riva verso l'interno di 15 m alla volta, la prima quota fra 0,6 e 7 m
  const lati = [-170, -60, 55, 165];
  lati.forEach((lat, j) => {
    let x = 0, z = 0, ok = false;
    for (let q = 0; q < 16 && !ok; q++) { [x, z] = posto(sb, -15 - q * 15 - (j & 1) * 12, lat); const h = quotaSuolo(s.terreno, x, z); ok = h > 0.6 && h < 7; }
    if (ok) s.batterieCosta.push({ x, y: quotaSuolo(s.terreno, x, z) + 1, z, vivo: 1, salute: SBARCO.battSalute, saluteMax: SBARCO.battSalute, prossimo: 600 + j * 150, distruttaAl: -1, colpitoAl: -1, mira: 0 });
  });
  // le navi: un incrociatore davanti alla spiaggia e due cacciatorpediniere che le vanno avanti e indietro (la cortina di fumo)
  sb.navi = [aggiungiNaveFissa(s, 1, 0), aggiungiNaveFissa(s, 2, 1), aggiungiNaveFissa(s, 2, -1)];
  sb.navi.forEach((n, i) => { n.prossimoTiro = 500 + i * 140; n.fumo = i > 0 ? 1 : 0; });
  muoviSbarco(s, true);
  for (const m of sb.navi) { m.ox = m.x; m.oz = m.z; }
}

// dove stanno le navi del bombardamento: il cacciatorpediniere va e viene di lato (±160 m, 240 s di giro), l'incrociatore sta fermo
function posizioneNavi(s) {
  const sb = s.sbarco, t = s.passo / 60;
  sb.navi.forEach((n, i) => {
    const dist = i === 0 ? 1500 : 1300 + i * 60, om = 6.283185307179586 / 240, f = i === 0 ? 0 : om * t + i * 2.2;
    const lat = i === 0 ? 0 : 160 * sen(f), vl = i === 0 ? 0 : cos(f);
    const [x, z] = posto(sb, dist, lat);
    n.x = x; n.z = z;
    const lv = vl >= 0 ? 1 : -1;
    n.fx = i === 0 ? -sb.ux : -sb.uz * lv; n.fz = i === 0 ? -sb.uz : sb.ux * lv;
  });
}

export function muoviSbarco(s, inizio = false) {
  const sb = s.sbarco;
  if (!sb) return;
  for (const n of sb.navi) { n.ox = n.x; n.oz = n.z; }
  posizioneNavi(s);
  if (inizio) return;
  const passo = s.passo, v = SBARCO.vel / 60;
  // i mezzi
  for (const m of s.sbarchi) {
    m.ox = m.x; m.oz = m.z;
    if (!m.vivo || m.sbarcato) continue;
    m.x += m.fx * v; m.z += m.fz * v;
    if (quotaSuolo(s.terreno, m.x, m.z) > -0.3) {
      m.sbarcato = 1; m.sbarcatoAl = passo; s.sbarcati++; s.eventi.push('sbarcato');
      s.lampi.push({ tipo: 'impatto', x: m.x, y: 0.5, z: m.z, mare: 0 });
    }
    // gli Zero vicini li mitragliano
    for (const z of s.zeri) {
      if (!z.vivo) continue;
      const dx = z.x - m.x, dz = z.z - m.z;
      if (dx * dx + dz * dz < SBARCO.zeroRaggio * SBARCO.zeroRaggio && z.y < 500) {
        m.salute -= SBARCO.zeroDanno; m.colpitoAl = passo;
        if (passo % 12 === 0) s.lampi.push({ tipo: 'impatto', x: m.x + (casuale(s) - 0.5) * 12, y: 0.3, z: m.z + (casuale(s) - 0.5) * 12, mare: 1 });
      }
    }
    if (m.salute <= 0) perso(s, m);
  }
  // le batterie sparano al mezzo più vicino che non è ancora a terra
  for (const b of s.batterieCosta) {
    if (!b.vivo || passo < b.prossimo) continue;
    let m0 = null, d0 = SBARCO.portata * SBARCO.portata;
    for (const m of s.sbarchi) { if (!m.vivo || m.sbarcato) continue; const d = (m.x - b.x) ** 2 + (m.z - b.z) ** 2; if (d < d0) { d0 = d; m0 = m; } }
    if (!m0) { b.prossimo = passo + 60; continue; }
    b.prossimo = passo + SBARCO.tiroMin + Math.floor(casuale(s) * SBARCO.tiroVar);
    b.mira = atan2(m0.x - b.x, m0.z - b.z);
    s.lampi.push({ tipo: 'bocca', x: b.x, y: b.y + 2, z: b.z });
    if (casuale(s) < SBARCO.probColpo) {
      m0.salute -= SBARCO.colpo; m0.colpitoAl = passo;
      s.lampi.push({ tipo: 'bombaNave', x: m0.x, y: 3, z: m0.z });
      if (m0.salute <= 0) perso(s, m0);
    } else s.lampi.push({ tipo: 'colonnaMare', x: m0.x + (casuale(s) - 0.5) * 120, z: m0.z + (casuale(s) - 0.5) * 120, g: 1.2 });
  }
  // le navi bombardano la costa: a turno una batteria viva, a volte a segno
  sb.navi.forEach((n, i) => {
    if (passo < n.prossimoTiro) return;
    n.prossimoTiro = passo + 380 + Math.floor(casuale(s) * 160);
    const vive = s.batterieCosta.filter(b => b.vivo);
    s.lampi.push({ tipo: 'bocca', x: n.x + n.fx * 20, y: 9, z: n.z + n.fz * 20 });
    const base = vive.length ? vive[(Math.floor(passo / 400) + i) % vive.length] : { x: sb.sx - sb.ux * 160, z: sb.sz - sb.uz * 160, y: 2, fintaBatteria: 1 };
    const x = base.x + (casuale(s) - 0.5) * 90, z = base.z + (casuale(s) - 0.5) * 90;
    s.lampi.push({ tipo: 'esplosione', x, y: quotaSuolo(s.terreno, x, z) + 1, z });
    if (!base.fintaBatteria && (x - base.x) ** 2 + (z - base.z) ** 2 < 45 * 45) danneggiaBatteria(s, base, SBARCO.bombardaDanno);
  });
}

function perso(s, m) {
  m.vivo = 0; m.salute = 0; m.affondataAl = s.passo; s.sbarcoPersi++;
  s.eventi.push('sbarcoPerso');
  s.lampi.push({ tipo: 'esplosione', x: m.x, y: 2, z: m.z });
}

function danneggiaBatteria(s, b, q) {
  b.salute -= q; b.colpitoAl = s.passo;
  if (b.salute <= 0 && b.vivo) {
    b.vivo = 0; b.salute = 0; b.distruttaAl = s.passo; s.batterieGiu++; s.eventi.push('distrutto');
    s.lampi.push({ tipo: 'esplosione', x: b.x, y: b.y + 1, z: b.z });
  }
}

// un colpo di bomba o di razzo a (x,y,z): colpisce le batterie vive nel raggio. true se ne ha colpita una
export function colpisciSbarco(s, x, y, z, R, danno, cala) {
  let colpita = false;
  if (!s.batterieCosta) return colpita;
  for (const b of s.batterieCosta) {
    if (!b.vivo) continue;
    const dx = b.x - x, dy = b.y - y, dz = b.z - z, q = cala(Math.sqrt(dx * dx + dy * dy + dz * dz), R, danno);
    if (q <= 0) continue;
    colpita = true; danneggiaBatteria(s, b, q);
  }
  return colpita;
}

// l'obiettivo: -1 se i mezzi rimasti non bastano più
export function sbarcoStato(s, n) {
  if (!s.sbarco) return 0;
  // (regole 72) riuscita 20 s dopo il sesto mezzo a terra: si vedono scendere i soldati e avanzare i carri
  if (s.sbarcati >= n) { if (s.sbarcoFatto === undefined || s.sbarcoFatto < 0) s.sbarcoFatto = s.passo; return s.passo - s.sbarcoFatto >= 1200 ? 1 : 0; }
  return s.sbarchi.length - s.sbarcoPersi < n ? -1 : 0;
}

export function improntaSbarco(s, v) {
  if (!s.sbarco) return;
  v.push(s.sbarcoFatto);
  for (const m of s.sbarchi) v.push(m.x, m.z, m.salute, m.sbarcato);
  for (const b of s.batterieCosta) v.push(b.salute, b.prossimo);
}
