// Pacific 1942 — l'idrovolante di soccorso (16/12). Solo grafica: se il pilota si lancia sopra il mare, un PBY Catalina (ala a
// parasole, scafo, galleggianti alle punte, due motori radiali) arriva da lontano, ammara a poche decine di metri da lui, si
// ferma accanto e lo raccoglie; poi riparte e decolla. Parte quando si apre il paracadute (sopra l'acqua) e non dipende dalla
// simulazione: la partita dopo cinque secondi fa ricomparire l'aereo e il pilota «sale a bordo» (il suo gruppo si spegne).
// Un solo gruppo (~700 triangoli, una mesh unita + due eliche + la scia), nascosto quando non serve.
// Dimensioni del vero PBY-5A: apertura 31,7 m, lunghezza 19,5 m, altezza 6,2 m. Naso verso +z, y su.
import * as THREE from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';

const GRIGIO = new THREE.Color(0x58697b), CHIARO = new THREE.Color(0xdde1e3), MOTORE = new THREE.Color(0x2a2a2c), VETRO = new THREE.Color(0x1d2a33);
const BLU = new THREE.Color(0x1c3f8f), BIANCO = new THREE.Color(0xf2f2ee), ROSSO = new THREE.Color(0xc2302c);

// colore per vertice: f(x, y, z, ny) → Color (ny: la normale verso l'alto, -1..1)
function tingi(g, f) {
  g = g.index ? g.toNonIndexed() : g;
  const p = g.attributes.position, n = g.attributes.normal, c = new Float32Array(p.count * 3), k = new THREE.Color();
  for (let i = 0; i < p.count; i++) { k.copy(f(p.getX(i), p.getY(i), p.getZ(i), n ? n.getY(i) : 0)); c[i * 3] = k.r; c[i * 3 + 1] = k.g; c[i * 3 + 2] = k.b; }
  g.setAttribute('color', new THREE.BufferAttribute(c, 3));
  g.deleteAttribute('uv');
  return g;
}
const pezzo = (g, x, y, z, rx = 0, ry = 0, rz = 0) => { g.rotateX(rx); g.rotateY(ry); g.rotateZ(rz); g.translate(x, y, z); return g; };
const unito = (g, c) => tingi(g, () => c);

function scafoEAla() {
  const p = [];
  // lo scafo: parte alta grigio-blu, parte bassa bianca (la linea di galleggiamento a y ≈ 1,9)
  p.push(tingi(pezzo(new THREE.CapsuleGeometry(1.4, 11.5, 4, 10).scale(1, 1.12, 1), 0, 2.3, 0.3, Math.PI / 2), (x, y) => (y < 1.9 ? CHIARO : GRIGIO)));
  p.push(tingi(pezzo(new THREE.ConeGeometry(1.35, 7.5, 10).scale(1, 1, 0.7), 0, 2.55, -9.6, -Math.PI / 2), (x, y) => (y < 1.9 ? CHIARO : GRIGIO)));
  // l'ala a parasole sul suo pilone: sopra grigio-blu, sotto chiara
  p.push(tingi(pezzo(new THREE.BoxGeometry(31.7, 0.9, 4.6), 0, 5.7, 0.8), (x, y, z, ny) => (ny > 0.3 ? GRIGIO : CHIARO)));
  p.push(unito(pezzo(new THREE.BoxGeometry(1.4, 2.6, 2.6), 0, 4.4, 0.9), GRIGIO));
  // i motori radiali sul bordo d'attacco e le loro gondole
  for (const l of [-1, 1]) {
    p.push(unito(pezzo(new THREE.CylinderGeometry(0.82, 0.78, 2.4, 12), l * 4.7, 5.7, 3.9, Math.PI / 2), MOTORE));
    p.push(unito(pezzo(new THREE.CylinderGeometry(0.6, 0.82, 1.3, 12), l * 4.7, 5.7, 2.5, Math.PI / 2), GRIGIO));
    p.push(unito(pezzo(new THREE.ConeGeometry(0.32, 0.6, 8), l * 4.7, 5.7, 5.4, Math.PI / 2), CHIARO));
    // i galleggianti alle punte (con il loro montante)
    p.push(unito(pezzo(new THREE.CapsuleGeometry(0.34, 1.9, 3, 8), l * 14.3, 4.1, 0.9, Math.PI / 2), CHIARO));
    p.push(unito(pezzo(new THREE.BoxGeometry(0.16, 1.7, 0.5), l * 14.3, 4.9, 0.9), GRIGIO));
    // le «bolle» di mitragliera sui fianchi
    p.push(unito(pezzo(new THREE.SphereGeometry(0.9, 8, 6), l * 1.2, 3.5, -3.2), VETRO));
  }
  // la coda: deriva e piano orizzontale
  p.push(tingi(pezzo(new THREE.BoxGeometry(0.4, 5.2, 3.4), 0, 5.0, -9.3), (x, y) => (y > 3.2 ? GRIGIO : CHIARO)));
  p.push(unito(pezzo(new THREE.BoxGeometry(9.6, 0.36, 2.3), 0, 6.6, -9.1), GRIGIO));
  // il vetro della cabina di pilotaggio, sul davanti dello scafo
  p.push(unito(pezzo(new THREE.SphereGeometry(0.85, 8, 6).scale(1.2, 0.8, 1.6), 0, 3.85, 4.1), VETRO));
  // le coccarde (blu, stella bianca, centro rosso come nel '42): sui fianchi dello scafo e sull'ala
  const coccarda = (x, y, z, ry, rx = 0) => {
    for (const [r, c, d] of [[0.95, BLU, 0], [0.58, BIANCO, 0.015], [0.2, ROSSO, 0.03]]) {
      const g = new THREE.CircleGeometry(r, 12);
      g.rotateX(rx); g.rotateY(ry); g.translate(x, y, z);
      const a = new THREE.Vector3(Math.sin(ry), 0, Math.cos(ry)); if (rx) { a.set(0, rx < 0 ? 1 : -1, 0); }
      g.translate(a.x * d, a.y * d, a.z * d);
      p.push(unito(g, c));
    }
  };
  coccarda(1.5, 2.7, -3.4, Math.PI / 2); coccarda(-1.5, 2.7, -3.4, -Math.PI / 2);
  coccarda(-10, 6.17, 0.8, 0, -Math.PI / 2); coccarda(10, 5.23, 0.8, 0, Math.PI / 2);
  return mergeGeometries(p.map(g => (g.index ? g.toNonIndexed() : g)));
}

// un'elica: tre pale scure con la punta gialla e un disco chiaro che dà il moto
function elica() {
  const gr = new THREE.Group();
  const p = [];
  for (let k = 0; k < 3; k++) {
    const g = new THREE.BoxGeometry(0.2, 1.65, 0.05); g.translate(0, 0.9, 0); g.rotateZ(k * Math.PI * 2 / 3);
    p.push(tingi(g, (x, y) => (new THREE.Color(MOTORE)).lerp(new THREE.Color(0xd8b020), Math.max(0, (Math.hypot(x, y) - 1.4) / 0.4))));
  }
  gr.add(new THREE.Mesh(mergeGeometries(p.map(g => g.toNonIndexed())), new THREE.MeshBasicMaterial({ vertexColors: true, side: THREE.DoubleSide })));
  const disco = new THREE.Mesh(new THREE.CircleGeometry(1.8, 16), new THREE.MeshBasicMaterial({ color: 0xdfe4e6, transparent: true, opacity: 0.16, side: THREE.DoubleSide, depthWrite: false }));
  gr.add(disco);
  return gr;
}

const smooth = (a, b, x) => { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t); };

// scena: la scena di three. Torna { aggiorna(z, mare, dt), gruppo, stato }
export function creaCatalina(scena) {
  const gruppo = new THREE.Group(); gruppo.visible = false; scena.add(gruppo);
  const fusto = new THREE.Mesh(scafoEAla(), new THREE.MeshLambertMaterial({ vertexColors: true }));
  const eliche = [elica(), elica()];
  eliche[0].position.set(-4.7, 5.7, 5.75); eliche[1].position.set(4.7, 5.7, 5.75);
  gruppo.add(fusto, ...eliche);
  // la scia sull'acqua: un triangolo bianco lungo dietro lo scafo
  const gScia = new THREE.BufferGeometry().setAttribute('position', new THREE.Float32BufferAttribute([0, 0, 0, -0.5, 0, -1, 0.5, 0, -1], 3));
  const scia = new THREE.Mesh(gScia, new THREE.MeshBasicMaterial({ color: 0xf4f8fa, transparent: true, opacity: 0.5, side: THREE.DoubleSide, depthWrite: false }));
  scia.visible = false; scena.add(scia);

  // il copione (s: la posizione lungo la rotta rispetto al pilota, m; t: secondi dall'avvio)
  const D0 = 640, V0 = 44, DS = 110, V1 = 38, VF = 3, ATT = 8.5, STOP = -9;
  const TA = (D0 - DS) / V0, A = (V1 * V1 - VF * VF) / (2 * (DS + STOP)), TR = (V1 - VF) / A, T2 = TA + TR, S1 = -DS + V1 * TR - A * TR * TR / 2, S2 = S1 + VF * 2.5 / 2;
  let vOra = 0, attivo = false, t = 0, px = 0, pz = 0, fx = 0, fz = 1, ultimo = -1, preso = false;
  const stato = () => ({ attivo, t: +t.toFixed(1), preso });

  function avvia(z) { attivo = true; t = 0; preso = false; ultimo = z.t0; px = z.x; pz = z.z; const a = 0.6 + (z.t0 % 7) * 0.9; fx = Math.sin(a); fz = Math.cos(a); gruppo.visible = true; }

  function aggiorna(z, mare, dt) {
    if (!attivo) { if (z && mare && z.aperto && !z.fine && z.t0 !== ultimo) avvia(z); else return; }
    if (z && z.morto && !preso) { attivo = false; gruppo.visible = false; scia.visible = false; return; }   // il pilota è stato colpito (sim/nemici.js ferisci): niente da raccogliere
    if (z && !z.fine) { px = z.x; pz = z.z; }   // finché scende, la rotta segue il pilota
    t += dt;
    let s, y, v, beccheggio = 0, rollio = 0;
    if (t < TA) {   // avvicinamento: scende dolce da 52 m e si raddrizza a pelo d'acqua
      s = -D0 + V0 * t; v = V0;
      const k = t / TA; y = 1.0 + 52 * (1 - k) * (1 - k) * (1 - 0.15 * k);
      beccheggio = -0.05 + 0.2 * smooth(TA - 3.2, TA - 0.4, t);
      rollio = 0.05 * Math.sin(t * 0.7);
    } else if (t < T2) {   // la corsa in acqua: frena fino a pochi m/s
      const u = t - TA; v = V1 - A * u; s = -DS + V1 * u - A * u * u / 2; y = 0.9;
      beccheggio = 0.1 * (1 - smooth(0, 1.8, u)) - 0.02; rollio = 0.03 * Math.sin(u * 3);
    } else if (t < T2 + 2.5) {   // gli ultimi metri
      const u = t - T2; v = VF * (1 - u / 2.5); s = S1 + VF * u - VF * u * u / 5; y = 0.85;
      rollio = 0.02 * Math.sin(t * 1.2);
    } else if (t < T2 + 2.5 + ATT) {   // fermo accanto al pilota: lo issano a bordo
      const u = t - T2 - 2.5; v = 0; s = S2; y = 0.85 + 0.04 * Math.sin(u * 1.4); rollio = 0.025 * Math.sin(u * 1.1);
      preso = true;
    } else {   // riparte e decolla
      const u = t - T2 - 2.5 - ATT, base = S2;
      const acc = 3.1; v = Math.min(44, acc * u); s = base + (v < 44 ? acc * u * u / 2 : 44 * 44 / (2 * acc) + 44 * (u - 44 / acc));
      const dal = Math.max(0, u - 12.5);   // stacca dopo ~12 s e sale
      y = 0.85 + dal * dal * 0.7; beccheggio = -0.02 - 0.1 * smooth(12, 14, u); rollio = 0;
      if (u > 55) { attivo = false; gruppo.visible = false; scia.visible = false; return; }
    }
    vOra = v;
    // un fianco di 9 m: il pilota galleggia accanto allo scafo
    const rx = fz, rz = -fx, lato = 9;
    gruppo.position.set(px + fx * s + rx * lato, y - 0.9, pz + fz * s + rz * lato);
    gruppo.rotation.set(-beccheggio, Math.atan2(fx, fz), rollio, 'YXZ');
    for (const e of eliche) e.rotation.z += dt * (v > 1 ? 70 : 22);
    // la scia: dietro lo scafo, lunga e larga secondo la velocità, solo finché sta nell'acqua
    const inAcqua = y < 2.2 && v > 0.8;
    scia.visible = inAcqua;
    if (inAcqua) {
      const L = Math.min(70, 8 + v * 1.7), Wd = 3 + v * 0.22;
      scia.position.set(gruppo.position.x - fx * 7, 0.12, gruppo.position.z - fz * 7);
      scia.rotation.set(0, Math.atan2(fx, fz), 0); scia.scale.set(Wd, 1, L);
      scia.material.opacity = Math.min(0.6, 0.15 + v * 0.012);
    }
  }
  // per l'audio (audio/gioco.js, fonteSoccorso): dove sta e quanto corre
  const fonte = () => (attivo ? { attivo: true, tipo: 'catalina', x: gruppo.position.x, y: gruppo.position.y + 3, z: gruppo.position.z, vx: fx * vOra, vy: 0, vz: fz * vOra, v: vOra, giri: Math.min(1, 0.35 + vOra / 60) } : null);
  return { aggiorna, gruppo, stato, fonte };
}
