// Aurora Squadron: Pacific 1942 — tagliare la maglia di un modello lungo un piano. Solo grafica: qui si usa Math
// liberamente.
//
// Serve al P-51D del giocatore (grafica/mustang.js): il file di Meshy è un guscio unico, senza pezzi. Per staccarne una
// parte con un bordo dritto (il tettuccio, gli alettoni, i flap, gli equilibratori, il timone) i triangoli a cavallo
// della linea si tagliano in due lungo il piano, così il pezzo si stacca proprio lì e non a dentini.

import * as THREE from 'three';

// Taglia lungo `piano` i triangoli della geometria g (con l'indice; attributi qualsiasi) che lo attraversano, solo quelli
// con il centro per cui filtro(centro) è vero. Ogni triangolo tagliato diventa tre triangoli, con due vertici nuovi sul
// piano: posizione, uv e il resto interpolati lungo lo spigolo, la normale rinormalizzata. Un vertice nuovo è condiviso
// dai due triangoli dello stesso spigolo, così la maglia resta chiusa. Il verso dei triangoli non cambia.
// Torna quanti triangoli ha tagliato. g cambia sul posto (attributi nuovi in Float32, indice nuovo)
export function tagliaPiano(g, piano, filtro = () => true) {
  const nomi = Object.keys(g.attributes), pos = g.attributes.position;
  const dati = nomi.map(n => { const a = g.attributes[n], out = new Array(a.count * a.itemSize); for (let i = 0; i < a.count; i++) for (let c = 0; c < a.itemSize; c++) out[i * a.itemSize + c] = a.getComponent(i, c); return out; });
  const lati = nomi.map(n => g.attributes[n].itemSize);
  const iNorm = nomi.indexOf('normal');
  const v = new THREE.Vector3(), centro = new THREE.Vector3(), dist = [];
  for (let i = 0; i < pos.count; i++) dist.push(piano.distanceToPoint(v.fromBufferAttribute(pos, i)));
  let n = pos.count, tagliati = 0;
  const spigoli = new Map();
  // il vertice sul piano tra a e b (nuovo, o quello già fatto per lo stesso spigolo)
  function sulPiano(a, b) {
    const k = a < b ? a * 1e7 + b : b * 1e7 + a;
    const fatto = spigoli.get(k);
    if (fatto !== undefined) return fatto;
    const t = dist[a] / (dist[a] - dist[b]);
    for (let j = 0; j < nomi.length; j++) {
      const d = dati[j], s = lati[j];
      for (let c = 0; c < s; c++) d.push(d[a * s + c] + (d[b * s + c] - d[a * s + c]) * t);
      if (j === iNorm) {
        const o = n * 3, l = Math.hypot(d[o], d[o + 1], d[o + 2]) || 1;
        d[o] /= l; d[o + 1] /= l; d[o + 2] /= l;
      }
    }
    dist.push(0);
    spigoli.set(k, n);
    return n++;
  }
  const idx = g.index.array, out = [];
  for (let t = 0; t < idx.length; t += 3) {
    const a = idx[t], b = idx[t + 1], c = idx[t + 2];
    const sa = dist[a] > 0, sb = dist[b] > 0, sc = dist[c] > 0;
    if (sa === sb && sb === sc) { out.push(a, b, c); continue; }
    centro.set(0, 0, 0);
    for (const i of [a, b, c]) centro.add(v.fromBufferAttribute(pos, i));
    if (!filtro(centro.multiplyScalar(1 / 3))) { out.push(a, b, c); continue; }
    // il vertice da solo da una parte del piano, e gli altri due nell'ordine del triangolo
    const [solo, o1, o2] = sb === sc ? [a, b, c] : sa === sc ? [b, c, a] : [c, a, b];
    const p = sulPiano(solo, o1), q = sulPiano(solo, o2);
    out.push(solo, p, q, p, o1, o2, p, o2, q);
    tagliati++;
  }
  nomi.forEach((nome, j) => g.setAttribute(nome, new THREE.BufferAttribute(new Float32Array(dati[j]), lati[j])));
  g.setIndex(out);
  return tagliati;
}
