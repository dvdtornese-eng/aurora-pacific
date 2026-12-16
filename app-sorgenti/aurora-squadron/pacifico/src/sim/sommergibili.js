// Aurora Squadron: Pacific 1942 — i sommergibili nemici (16/12).
//
// Nelle missioni di pattuglia (`def.sommergibili`) alcuni sommergibili navigano in superficie. Se vedono il giocatore
// (vicino e sotto i 900 m) si immergono dopo un attimo; sott'acqua restano finché non si è allontanato, poi riemergono.
// Si colpiscono con bombe e razzi (armi.js `esplodi`); sott'acqua il colpo vale molto meno. Stesse regole di volo.js:
// niente Math.random né trigonometria di Math, tutto dipende dal passo.
//
// [DA VERIFICARE] Salute e velocità sono inventate per la prova.

import { sen, cos } from './numeri.js';
import { quotaSuolo } from './mondo.js';

export const SOMM = {
  lungo: 78,          // m, lo scafo
  salute: 2600,       // una bomba in superficie (3200), tre sotto l'acqua, tre razzi
  vedeDist: 1800,     // m orizzontali a cui vede il giocatore
  vedeQuota: 900,     // m: più in alto non lo vede
  ritardo: 90,        // passi tra «visto» e inizio immersione (1,5 s)
  tuffo: 1500,        // passi per immergersi del tutto (25 s)
  riemerge: 1800,     // passi per tornare in superficie (30 s)
  restaSotto: 3600,   // passi minimi sott'acqua (60 s)
  lontano: 2500,      // m: il giocatore deve essere più lontano per farlo riemergere
  profondita: 9,      // m, quota dello scafo del tutto immerso
  sconto: 0.65,       // quanto un colpo vale meno sott'acqua (alla massima profondità)
};

export function creaSommergibili(s) {
  s.sommergibili = [];
  const n = s.mis && s.mis.def && s.mis.def.sommergibili | 0;
  if (!n || s.scuola) return;
  for (let k = 0; k < n; k++) {
    // si cerca mare aperto a 1800+k·600 m dalla partenza, girando l'angolo finché non si trova
    for (let j = 0; j < 12; j++) {
      const a = k * 2.1 + 0.7 + j * 0.5, d = 1800 + k * 600 + j * 150;
      const x = s.pos[0] + cos(a) * d, z = s.pos[2] + sen(a) * d;
      if (quotaSuolo(s.terreno, x, z) > -8) continue;
      const g = a + 1.4 + k;   // rotta qualunque, di traverso
      s.sommergibili.push({ x, z, ox: x, oz: z, ang: g, fx: cos(g), fz: sen(g), prof: 0, visto: -1, sott: -1, vivo: 1,
        salute: SOMM.salute, saluteMax: SOMM.salute, affondataAl: -1, colpitoAl: -1, tuffoAl: -1 });
      break;
    }
  }
}

export function muoviSommergibili(s) {
  if (!s.sommergibili || !s.sommergibili.length) return;
  const px = s.pos[0], py = s.pos[1], pz = s.pos[2];
  for (const m of s.sommergibili) {
    m.ox = m.x; m.oz = m.z;
    if (!m.vivo) continue;
    const dx = px - m.x, dz = pz - m.z, d2 = dx * dx + dz * dz;
    const vede = d2 < SOMM.vedeDist * SOMM.vedeDist && py < SOMM.vedeQuota;
    if (vede && m.visto < 0 && m.prof < 1) m.visto = s.passo;
    if (m.visto >= 0 && m.prof < 1 && s.passo - m.visto >= SOMM.ritardo) {
      m.prof = Math.min(1, m.prof + 1 / SOMM.tuffo);
      if (m.tuffoAl < 0) { m.tuffoAl = s.passo; m.sott = -1; }
      if (m.prof >= 1) m.sott = s.passo;
    } else if (m.prof >= 1 && m.sott >= 0) {
      if (s.passo - m.sott > SOMM.restaSotto && d2 > SOMM.lontano * SOMM.lontano) { m.prof = 1 - 1 / SOMM.riemerge; m.visto = -1; m.sott = -1; m.tuffoAl = -1; }
    } else if (m.prof > 0 && m.prof < 1 && m.visto < 0) {
      m.prof = Math.max(0, m.prof - 1 / SOMM.riemerge);   // sta riemergendo
    }
    // rotta: lenta, con una virata dolce; se la costa è vicina torna al largo
    const v = (m.prof > 0.5 ? 2.5 : 5) / 60;
    const nx = m.x + m.fx * v * 60 * 8, nz = m.z + m.fz * v * 60 * 8;
    const girare = quotaSuolo(s.terreno, nx, nz) > -6;
    m.ang += (girare ? 0.02 : 0.0008 * sen(s.passo * 0.003 + m.ox));
    m.fx = cos(m.ang); m.fz = sen(m.ang);
    m.x += m.fx * v; m.z += m.fz * v;
  }
}

// un colpo di bomba o di razzo a (x,y,z)
export function colpisciSommergibili(s, x, y, z, R, danno, cala) {
  let r = 0;   // 2: colpito in superficie, 1: colpito sott'acqua, 0: niente
  if (!s.sommergibili) return r;
  for (const m of s.sommergibili) {
    if (!m.vivo) continue;
    // distanza dallo scafo (un segmento lungo m.fx,m.fz), alla sua profondità
    const ox = x - m.x, oz = z - m.z, L = SOMM.lungo / 2;
    const lungo = Math.max(-L, Math.min(L, ox * m.fx + oz * m.fz));
    const px = ox - m.fx * lungo, pz = oz - m.fz * lungo, py = y + m.prof * SOMM.profondita;
    const d = Math.sqrt(px * px + pz * pz + py * py);
    let q = cala(d, R, danno) * (1 - SOMM.sconto * m.prof);
    if (q <= 0) continue;
    m.salute -= q; m.colpitoAl = s.passo; r = Math.max(r, m.prof < 0.3 ? 2 : 1);
    if (m.visto < 0) m.visto = s.passo;   // un colpo vicino lo fa scendere
    if (m.salute <= 0) {
      m.vivo = 0; m.salute = 0; m.affondataAl = s.passo;
      s.naviAffondate = (s.naviAffondate | 0) + 1;
      s.eventi.push('distrutto', 'sommergibile');
      s.lampi.push({ tipo: 'sommergibileAffondato', x: m.x, y: -m.prof * SOMM.profondita, z: m.z, fx: m.fx, fz: m.fz });
    }
  }
  return r;
}

export function improntaSommergibili(s, v) {
  if (!s.sommergibili) return;
  for (const m of s.sommergibili) v.push(m.x, m.z, m.prof, m.salute, m.vivo);
}
