// Aurora Squadron: Pacific 1942 — il volto vivo del pilota (16/12). Solo grafica.
//
// Davide (16/12): i modelli umani nei filmati devono sembrare più umani. La testa di Meshy è buona ma ferma: occhi senza luce,
// bocca che non si muove alla radio. Qui, sopra la testa e attaccato all'osso `Testa`, si mettono pochi pezzi piccoli:
//   fissi      riflesso di luce negli occhi, riflessi sulle lenti degli occhiali da volo (una mesh, colori nei
//              vertici, geometria condivisa fra tutti i piloti dello stesso tipo)
//   mobili     palpebre che si chiudono ogni tanto (battito) e apertura della bocca quando parla alla radio (una seconda mesh,
//              ~100 vertici che si aggiornano solo quando qualcosa cambia)
// Le misure sono in metri nel riferimento dell'osso Testa (centro della testa seduta = origine di `posti.Testa`), prese con
// un raggio dalla camera davanti al volto: FACCIA[tipo]. Tutto sta dentro un THREE.LOD: oltre DISTANZA metri dalla camera
// non si disegna (due chiamate in meno per ogni pilota lontano).
import * as THREE from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';

const DISTANZA = 14;
// occhi (centro dell'iride), bocca (centro e mezza larghezza), lenti degli occhiali (centro e normale), colore della pelle attorno agli occhi (lineare)
const FACCIA = {
  usa: { occhi: [[0.0305, 0.1342, -0.0724], [-0.0318, 0.1343, -0.0691]], bocca: [-0.0055, 0.0752, -0.0949], bw: 0.022,
    lenti: [[0.0436, 0.2115, -0.0762, 0.34, 0.45, -0.82], [-0.0437, 0.2102, -0.075, -0.41, 0.47, -0.78]], pelle: [0.31, 0.235, 0.165], labbra: [0.2, 0.1, 0.085] },
  giap: { occhi: [[0.0313, 0.1203, -0.0342], [-0.036, 0.1203, -0.0277]], bocca: [-0.003, 0.0474, -0.0518], bw: 0.027,
    lenti: [[0.0345, 0.2088, -0.0284, 0.41, 0.57, -0.71], [-0.0486, 0.2099, -0.0193, -0.44, 0.52, -0.73]], pelle: [0.62, 0.4, 0.32], labbra: [0.42, 0.2, 0.18] },
};
const BIANCO = [1, 1, 0.96], RIFLESSO = [0.42, 0.48, 0.57], GOLA = [0.05, 0.016, 0.016];

function colora(g, c) {
  const n = g.attributes.position.count, col = new Float32Array(n * 3);
  for (let i = 0; i < n; i++) col.set(c, i * 3);
  g.setAttribute('color', new THREE.BufferAttribute(col, 3));
  g.deleteAttribute('uv');
  return g;
}
const sfera = (p, rx, ry, rz, c, seg = 6, an = 4) => colora(new THREE.SphereGeometry(1, seg, an).scale(rx, ry, rz).translate(p[0], p[1], p[2]), c);

// un rettangolo di lunghezza lung e larghezza lar centrato in c, lungo la direzione u girata verso w di `ang` radianti
function quad(c, u, w, ang, lung, lar) {
  const d = u.clone().multiplyScalar(Math.cos(ang)).addScaledVector(w, Math.sin(ang)), e = w.clone().multiplyScalar(Math.cos(ang)).addScaledVector(u, -Math.sin(ang));
  const pts = [[-1, -1], [1, -1], [1, 1], [-1, 1]].map(([a, b]) => c.clone().addScaledVector(d, a * lung / 2).addScaledVector(e, b * lar / 2));
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.BufferAttribute(new Float32Array(pts.flatMap(q => q.toArray())), 3));
  g.setIndex([0, 1, 2, 0, 2, 3]); g.computeVertexNormals();
  return g;
}
// i pezzi fissi, una volta per tipo
const fissi = {};
function geometriaFissa(tipo) {
  if (fissi[tipo]) return fissi[tipo];
  const F = FACCIA[tipo], p = [];
  for (const o of F.occhi) {
    p.push(sfera([o[0] + 0.0042, o[1] + 0.0028, o[2] - 0.0030], 0.0013, 0.0013, 0.0006, BIANCO));   // luce nell'occhio
  }
  const n = new THREE.Vector3(), u = new THREE.Vector3(), w = new THREE.Vector3(), X = new THREE.Vector3(1, 0, 0);
  for (const l of F.lenti) {
    n.set(l[3], l[4], l[5]).normalize();
    // due assi sul piano della lente: u verso +x (a sinistra di chi guarda), w su
    u.copy(X).addScaledVector(n, -n.x).normalize(); w.crossVectors(u, n).multiplyScalar(n.z < 0 ? 1 : -1);
    if (w.y < 0) w.negate();
    // il riflesso sta in alto a sinistra di chi guarda: una striscia inclinata e un punto, appena fuori dal vetro
    const c = new THREE.Vector3(l[0], l[1], l[2]).addScaledVector(u, 0.008).addScaledVector(w, 0.006).addScaledVector(n, 0.0035);
    p.push(colora(quad(c, u, w, 0.45, 0.015, 0.002), RIFLESSO), colora(quad(c.clone().addScaledVector(u, -0.012).addScaledVector(w, -0.0065), u, w, 0.45, 0.004, 0.002), RIFLESSO));
  }
  return (fissi[tipo] = mergeGeometries(p));
}

// il volto di un pilota di `tipo` ('usa' | 'giap'). Torna { oggetto, segui(matriceTesta), aggiorna(dt, t, parla) }
export function creaVolto(tipo, seme = 0) {
  const F = FACCIA[tipo] || FACCIA.usa;
  const matFissa = new THREE.MeshBasicMaterial({ vertexColors: true, side: THREE.DoubleSide, polygonOffset: true, polygonOffsetFactor: -2, polygonOffsetUnits: -2 });
  const fissa = new THREE.Mesh(geometriaFissa(tipo in FACCIA ? tipo : 'usa'), matFissa);
  // pezzi mobili: due palpebre e la bocca. Ognuno: una sfera con i suoi punti base, centro e misure (scala y cambia)
  const pezzi = [];
  const geoms = [];
  const aggiungi = (centro, rx, ry, rz, colore, bordo) => {
    const g = colora(new THREE.SphereGeometry(1, 10, 6), colore), pos = g.attributes.position, base = Float32Array.from(pos.array);
    // bordo morbido: dal centro scuro al colore delle labbra verso il contorno
    if (bordo) for (let i = 0; i < pos.count; i++) {
      const k = THREE.MathUtils.smoothstep(Math.hypot(base[i * 3], base[i * 3 + 1]), 0.2, 1);
      for (let c = 0; c < 3; c++) g.attributes.color.array[i * 3 + c] = colore[c] + (bordo[c] - colore[c]) * k;
    }
    pezzi.push({ g, pos, base, centro, rx, ry, rz, n: pos.count });
    geoms.push(g);
  };
  for (const o of F.occhi) aggiungi([o[0], o[1] + 0.0004, o[2] - 0.0026], 0.0128, 0.0068, 0.0008, F.pelle);
  aggiungi([F.bocca[0], F.bocca[1], F.bocca[2] - 0.0035], F.bw * 0.6, 0.0062, 0.0016, GOLA, F.labbra);
  const unita = mergeGeometries(geoms, false);
  // dopo il merge le posizioni stanno in un solo attributo: tengo l'indice di partenza di ogni pezzo
  let inizio = 0;
  for (const z of pezzi) { z.i0 = inizio; inizio += z.n; z.g.dispose(); }
  const matMobile = new THREE.MeshLambertMaterial({ vertexColors: true, polygonOffset: true, polygonOffsetFactor: -1, polygonOffsetUnits: -1 });
  const mobile = new THREE.Mesh(unita, matMobile);
  unita.attributes.position.setUsage(THREE.DynamicDrawUsage);
  const gruppo = new THREE.Group();
  gruppo.matrixAutoUpdate = false;
  gruppo.add(fissa, mobile);
  for (const m of [fissa, mobile]) { m.frustumCulled = false; m.renderOrder = 2; }
  const oggetto = new THREE.LOD();
  oggetto.addLevel(gruppo, 0);
  oggetto.addLevel(new THREE.Object3D(), DISTANZA);
  oggetto.name = 'VoltoPilota';

  // lo stato: prossimo battito, quanto è chiusa la palpebra, quanto è aperta la bocca (lisciata)
  let prossimo = 1.5 + ((seme * 7.31) % 3), apertura = 0, battito = -1, ultimoDisegno = [-1, -1, -1];
  const imposta = (z, sy) => {
    // scala y 0 = invisibile (piatta): si appiattisce sul centro
    const P = unita.attributes.position.array, b = z.base, nn = z.n;
    const s = Math.max(0.0001, sy);
    for (let i = 0; i < nn; i++) {
      P[(z.i0 + i) * 3] = z.centro[0] + b[i * 3] * z.rx;
      P[(z.i0 + i) * 3 + 1] = z.centro[1] + b[i * 3 + 1] * z.ry * s;
      P[(z.i0 + i) * 3 + 2] = z.centro[2] + b[i * 3 + 2] * z.rz;
    }
  };
  const disegna = (chiusa, bocca) => {
    if (Math.abs(chiusa - ultimoDisegno[0]) < 0.01 && Math.abs(bocca - ultimoDisegno[1]) < 0.01) return;
    ultimoDisegno[0] = chiusa; ultimoDisegno[1] = bocca;
    imposta(pezzi[0], chiusa); imposta(pezzi[1], chiusa); imposta(pezzi[2], bocca);
    unita.attributes.position.needsUpdate = true;
  };
  imposta(pezzi[0], 0); imposta(pezzi[1], 0); imposta(pezzi[2], 0);

  return {
    oggetto,
    // la matrice dell'osso Testa nel riferimento della maglia
    segui(m) { gruppo.matrix.copy(m); gruppo.matrixWorldNeedsUpdate = true; },
    // dt in secondi; t un orologio; parla 0..1 (quanto parla alla radio)
    aggiorna(dt, t, parla = 0) {
      prossimo -= dt;
      if (prossimo <= 0 && battito < 0) { battito = 0; prossimo = 2.2 + ((Math.sin(t * 12.9898 + seme * 78.233) * 43758.5453) % 1 + 1) % 1 * 3.8; }
      let chiusa = 0;
      if (battito >= 0) { battito += dt; const u = battito / 0.16; chiusa = u < 0.4 ? u / 0.4 : Math.max(0, 1 - (u - 0.4) / 0.6); if (u >= 1) battito = -1; }
      // la bocca: ritmo di sillabe (due onde che si sovrappongono), apre e chiude, e si spegne in fretta quando smette
      const sil = Math.max(0, Math.sin(t * 13 + 2.2 * Math.sin(t * 3.1))) * (0.55 + 0.45 * Math.sin(t * 5.3 + 1));
      const voglia = parla > 0 ? parla * (0.18 + 0.82 * sil) : 0;
      apertura += (voglia - apertura) * Math.min(1, dt * 22);
      disegna(chiusa, apertura < 0.03 ? 0 : apertura);
    },
  };
}
