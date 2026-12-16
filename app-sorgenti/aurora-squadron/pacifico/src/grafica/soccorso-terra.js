// Pacific 1942 — il soccorso a terra (16/12). Solo grafica: se il pilota si lancia sulla terraferma, una jeep americana con tre
// soldati arriva da ~220 m, si ferma a una decina di metri da lui, i soldati scendono di corsa e lo raggiungono; quando la partita lo
// fa ricomparire (5 s dopo l'atterraggio) tornano alla jeep e ripartono. Parte all'apertura del paracadute, solo se la rotta (campionata
// ogni 40 m) resta sul suolo asciutto; se non c'è una rotta libera non viene nessuno. Un gruppo: la jeep (~150 triangoli) e tre uomini
// veri (grafica/uomo.js, `moto` dello shader: 3 lavora, 4 corre). Come il Catalina non dipende dalla simulazione.
import * as THREE from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';
import { uomoGeometria, materialeUomini } from './uomo.js';

const OLIVA = [0.28, 0.32, 0.2], SCURO = [0.09, 0.09, 0.09], VETRO = [0.16, 0.22, 0.26], BIANCO = [0.9, 0.9, 0.86];
const colora = (g, c) => { g = g.index ? g.toNonIndexed() : g; const n = g.attributes.position.count, col = new Float32Array(n * 3); for (let i = 0; i < n; i++) col.set(c, i * 3); g.setAttribute('color', new THREE.BufferAttribute(col, 3)); g.deleteAttribute('uv'); return g; };
// naso verso +z, origine a terra al centro
function jeepGeometria() {
  const p = [];
  p.push(colora(new THREE.BoxGeometry(1.55, 0.5, 3.3).translate(0, 0.72, 0), OLIVA));                 // la scocca
  p.push(colora(new THREE.BoxGeometry(1.3, 0.34, 1.0).translate(0, 1.04, 1.0), OLIVA));                // il cofano rialzato
  p.push(colora(new THREE.BoxGeometry(1.5, 0.06, 0.06).translate(0, 1.3, 0.35), SCURO));               // la cornice del parabrezza
  p.push(colora(new THREE.BoxGeometry(1.4, 0.34, 0.03).translate(0, 1.13, 0.35), VETRO));
  for (const x of [-0.6, 0.6]) for (const z of [-1.0, 1.05]) p.push(colora(new THREE.CylinderGeometry(0.36, 0.36, 0.26, 12).rotateZ(Math.PI / 2).translate(x * 1.1, 0.36, z), SCURO));
  p.push(colora(new THREE.CircleGeometry(0.2, 10).rotateX(-Math.PI / 2).translate(0, 1.215, 1.05), BIANCO));   // la stella sul cofano
  p.push(colora(new THREE.BoxGeometry(1.0, 0.1, 0.5).translate(0, 0.5, -1.7), SCURO));                  // il paraurti dietro
  return mergeGeometries(p);
}
const COLORI = [0x6f7a4a, 0x7a7350, 0x66704a];
const smooth = (a, b, x) => { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t); };

// quota(x, z): il suolo solido (sim/mondo.js quotaSolida). Torna { aggiorna(z, terra, dt, tempo), fonte }
export function creaSoccorsoTerra(scena, quota) {
  const jeep = new THREE.Mesh(jeepGeometria(), new THREE.MeshLambertMaterial({ vertexColors: true }));
  jeep.visible = false; scena.add(jeep);
  const mat = materialeUomini(), MAX = 3;
  const uomini = new THREE.InstancedMesh(uomoGeometria({ tinta: 1, leggero: true }), mat, MAX);
  const moto = new THREE.InstancedBufferAttribute(new Float32Array(MAX * 2), 2); uomini.geometry.setAttribute('moto', moto);
  uomini.frustumCulled = false; uomini.castShadow = false; uomini.count = 0; uomini.setColorAt(0, new THREE.Color(1, 1, 1)); scena.add(uomini);
  const ob = new THREE.Object3D(), col = new THREE.Color();

  const V = 17, DIST = 220, STOP = 11;   // m/s, da dove parte, a che distanza dal pilota si ferma
  let attivo = false, t = 0, px = 0, pz = 0, fx = 0, fz = 1, ultimo = -1, tFine = -1, vOra = 0, sx = 0, sz = 0, s0 = 0;
  // la rotta libera: da 220 m, dai punti della bussola, a passi di 40 m, tutto sul suolo asciutto e non troppo ripido
  function rotta(x, z) {
    for (let k = 0; k < 8; k++) {
      const a = (k * 0.785 + 0.4), ax = Math.sin(a), az = Math.cos(a); let ok = true, h0 = quota(x, z);
      for (let d = 12; d <= DIST && ok; d += 40) { const h = quota(x + ax * d, z + az * d); ok = h > 0.8 && Math.abs(h - h0) < 9; h0 = h; }
      if (ok) return [ax, az];
    }
    return null;
  }
  function avvia(z) {
    ultimo = z.t0; const r = rotta(z.x, z.z); if (!r) return;
    attivo = true; t = 0; tFine = -1; px = z.x; pz = z.z; fx = -r[0]; fz = -r[1];   // si muove verso il pilota: direzione opposta a dove nasce
    s0 = -DIST; jeep.visible = true; uomini.count = MAX;
  }
  // la posizione della jeep lungo la rotta: s negativa = prima del pilota (poi si ferma a −STOP, e riparte indietro)
  const TA = (DIST - STOP) / V;
  function aggiorna(z, terra, dt, tempo) {
    if (!attivo) { if (z && terra && z.aperto && !z.fine && !z.morto && z.t0 !== ultimo) avvia(z); else return; }
    if (z && z.morto && tFine < 0) { attivo = false; jeep.visible = false; uomini.count = 0; return; }
    if (z && !z.fine) { px = z.x; pz = z.z; }
    t += dt;
    if (!z && tFine < 0) tFine = t;   // la partita ha fatto ricomparire l'aereo: il pilota è «a bordo»
    // la jeep: arriva, frena negli ultimi 25 m, aspetta, dopo tFine + 3 s riparte girandosi
    let s, v;
    const sosta = Math.min(1, Math.max(0, t - TA));
    if (t < TA - 1.5) { s = -DIST + V * t; v = V; }
    else if (t < TA) { const u = t - (TA - 1.5); v = V * (1 - u / 1.5 * 0.9); s = -DIST + V * (TA - 1.5) + V * (u - u * u / 3 * 0.9); }
    else { v = 0; s = -STOP; }
    const via = tFine >= 0 ? t - tFine - 3.2 : -1;   // da qui riparte
    let yaw = Math.atan2(fx, fz);
    if (via > 0) { const k = smooth(0, 2.2, via); yaw += Math.PI * k; v = 6 * k + via * 0.8; s = -STOP - 6 * via * k - 0.4 * via * via; if (via > 22) { attivo = false; jeep.visible = false; uomini.count = 0; return; } }
    if (via < 0 && t >= TA) v = 0;
    vOra = v;
    // a terra: quota nelle quattro ruote per l'assetto
    const rx = fz, rz = -fx;
    const jx = px + fx * s + rx * 6, jz = pz + fz * s + rz * 6;   // la rotta passa 6 m di lato: il pilota non è sotto le ruote
    const ch = Math.sin(yaw), cw = Math.cos(yaw);
    const hf = quota(jx + ch * 1.4, jz + cw * 1.4), hb = quota(jx - ch * 1.4, jz - cw * 1.4), h = (hf + hb) / 2;
    jeep.position.set(jx, h, jz); jeep.rotation.set(-Math.atan2(hf - hb, 2.8), yaw, 0.012 * Math.sin(tempo * 9) * (v > 1 ? 1 : 0), 'YXZ');
    sx = jx; sz = jz;
    // i soldati: dentro la jeep finché non si ferma; scendono e corrono al pilota (tre posti sull'arco di 3 m); poi tornano
    const sedili = [[-0.38, 0.3], [0.38, 0.3], [0, -0.9]];
    for (let i = 0; i < MAX; i++) {
      const [lx, lz] = sedili[i];
      const sedx = jx + (lx * cw + lz * ch), sedz = jz + (-lx * ch + lz * cw);   // il sedile nel mondo
      const ax = px + rx * (i - 1) * 1.3 + fx * (-1.6 + (i === 2 ? 1.4 : 0)), az = pz + rz * (i - 1) * 1.3 + fz * (-1.6 + (i === 2 ? 1.4 : 0));   // accanto al pilota
      const parti = TA + 0.4 + i * 0.35;            // quando scende
      const ritorna = tFine >= 0 ? tFine + 0.8 + i * 0.3 : 1e9;
      let x, zz, y, m = 0, ry = yaw, k;
      if (t < parti) { x = sedx; zz = sedz; y = h + 0.28; ry = yaw; }
      else if (t < ritorna) {
        k = Math.min(1, (t - parti) / 3);                       // la corsa dura 3 s
        const ex = sedx + (lx > 0 ? 1 : -1) * 0.9 * cw, ez = sedz - (lx > 0 ? 1 : -1) * 0.9 * ch;
        x = ex + (ax - ex) * k; zz = ez + (az - ez) * k; y = quota(x, zz); m = k < 1 ? 4 : 3; ry = Math.atan2(ax - ex, az - ez);
        if (k >= 1) ry = Math.atan2(px - x, pz - zz);           // guardano il pilota
      } else {
        const k2 = Math.min(1, (t - ritorna) / 3);
        const ex = sedx, ez = sedz;
        x = ax + (ex - ax) * k2; zz = az + (ez - az) * k2; y = k2 < 1 ? quota(x, zz) : h + 0.28; m = k2 < 1 ? 4 : 0; ry = k2 < 1 ? Math.atan2(ex - ax, ez - az) : yaw;
      }
      ob.position.set(x, y, zz); ob.rotation.set(0, ry, 0); ob.scale.setScalar(1); ob.updateMatrix();
      uomini.setMatrixAt(i, ob.matrix); uomini.setColorAt(i, col.setHex(COLORI[i]));
      moto.setXY(i, m, i * 1.9 + t * 0);
    }
    uomini.instanceMatrix.needsUpdate = true; uomini.instanceColor.needsUpdate = true; moto.needsUpdate = true;
    mat.userData.tempo.value = tempo;
  }
  const fonte = () => (attivo ? { attivo: true, tipo: 'jeep', x: sx, y: jeep.position.y + 1, z: sz, vx: Math.sin(jeep.rotation.y) * vOra, vy: 0, vz: Math.cos(jeep.rotation.y) * vOra, v: vOra, giri: 0.5 } : null);
  return { aggiorna, fonte, jeep };
}
