// Aurora Squadron: Pacific 1942 — disegna i rilievi veri (isole e vulcano) dove li mette sim/rilievi.js.
//
// Come i terreni dei giochi grandi: niente maglia da fotogrammetria (buchi, lastre piatte sul mare, foto stirata sulle
// pareti), ma una maglia costruita dalla mappa delle quote (src/modelli/rilievi.bin, cotta una volta da
// strumenti/cuoci-rilievi.mjs: per Kauai, Oahu e Ua Pou è la quota vera, 513 × 513 punti).
// (2/12) La maglia segue l'errore, come nei motori di terreni: un albero di triangoli rettangoli che si dividono a
// metà solo dove la forma del monte lo chiede (creste, valli), e solo quanto basta perché l'errore visto sullo
// schermo resti sotto un pixel o due (Lindstrom e Pascucci, 2001). Vicino all'isola tanti triangoli, lontano pochi,
// nella stessa maglia e senza fessure; la nebbia, che da lontano toglie contrasto, ne fa risparmiare altri.
// Prima c'erano tre griglie uniformi scelte a distanze fisse: da lontano una cresta su otto restava fuori.
// La luce non dipende dai triangoli: le normali si leggono pixel per pixel da una texture (normali «cotte» dalla
// mappa fine), insieme all'occlusione ambientale cotta (valli più scure) e alla vegetazione presa dai colori della
// foto. Il colore è quello delle isole fatte in codice (grafica/terra.js): stessa tavolozza e stesso dettaglio del
// suolo, la roccia sulle pareti è stesa da tre lati («triplanare»), così non si stira mai.
// La riva si taglia dove la quota letta dalla texture passa lo zero: una linea morbida, non a scalini di triangolo.
// Arriva qualche istante dopo l'avvio; fino ad allora non si vede (la simulazione conosce già i rilievi).

import { applicaOmbra } from './ombra-nuvole.js';
import * as THREE from 'three';
import { RILIEVI } from '../sim/rilievi.js';
import { MAPPE } from './rilievi-mappe.js';
import { dettaglioSuolo, C } from './terra.js';
import { segnaTerra } from './mare.js';
import { dopoEssenziali } from './flotta.js';

const FILE = new URL('../modelli/rilievi.bin', import.meta.url).href;

// la cima più alta di un rilievo, nel mondo (per il pennacchio di fumo del vulcano): dalla griglia della simulazione
export function cima(r) {
  const d = r.d, n = d.n;
  let k = 0;
  for (let i = 1; i < d.dm.length; i++) if (d.dm[i] > d.dm[k]) k = i;
  const ix = k % (n + 1), iz = Math.floor(k / (n + 1));
  return { x: r.x + (d.x0 + ix * r.dx) * r.scala, y: (d.dm[k] / 10 - r.giu) * r.scala, z: r.z + (d.z0 + iz * r.dz) * r.scala };
}

// l'aspetto di ogni isola: cenere al posto dell'erba secca (il vulcano), vegetazione in più di quella che si legge
// dalla foto (Aogashima: la foto è scura e poco verde, l'isola vera è coperta di bosco)
const ASPETTO = { vulcano: { cenere: true, solchi: 22 }, aogashima: { verde: 0.3 } };

// le texture di un'isola: la quota (mezza precisione, per la riva) e normali + vegetazione + occlusione (8 bit)
function texture(m, H, veg, ao, q) {
  const N1 = m.n + 1, NN = N1 * N1;
  const q16 = new Uint16Array(NN);
  for (let k = 0; k < NN; k++) q16[k] = THREE.DataUtils.toHalfFloat(H[k]);
  const tQuota = new THREE.DataTexture(q16, N1, N1, THREE.RedFormat, THREE.HalfFloatType);
  tQuota.magFilter = tQuota.minFilter = THREE.LinearFilter;
  tQuota.needsUpdate = true;
  const nv = new Uint8Array(NN * 4), p2 = 2 * m.passo;
  for (let j = 0; j < N1; j++) for (let i = 0; i < N1; i++) {
    const k = j * N1 + i;
    const hx = H[j * N1 + Math.min(m.n, i + 1)] - H[j * N1 + Math.max(0, i - 1)];
    const hz = H[Math.min(m.n, j + 1) * N1 + i] - H[Math.max(0, j - 1) * N1 + i];
    const nx = -hx / p2, nz = -hz / p2, l = Math.hypot(nx, 1, nz);
    nv[k * 4] = Math.round((nx / l * 0.5 + 0.5) * 255);
    nv[k * 4 + 1] = Math.round((nz / l * 0.5 + 0.5) * 255);
    nv[k * 4 + 2] = veg[k];
    nv[k * 4 + 3] = ao[k];
  }
  const tNorm = new THREE.DataTexture(nv, N1, N1, THREE.RGBAFormat, THREE.UnsignedByteType);
  tNorm.magFilter = THREE.LinearFilter; tNorm.minFilter = THREE.LinearMipmapLinearFilter; tNorm.generateMipmaps = true;
  tNorm.anisotropy = q.anisotropia || 4;
  tNorm.needsUpdate = true;
  return { tQuota, tNorm };
}

// ---- la maglia che segue l'errore ----
// Ogni triangolo dell'albero ha l'ipotenusa da a a b e l'angolo retto in c; si divide nel punto medio m
// dell'ipotenusa (i figli sono c-a-m e b-c-m). Per ogni punto m si tengono:
//   err: quanto la quota vera in m si stacca dalla media di a e b (l'errore se non si divide), preso col massimo
//        su tutti i punti che stanno sotto m nell'albero;
//   rag: il raggio di una sfera intorno a m che contiene tutti quei punti.
// Così vale la regola che evita le fessure: se un punto va diviso, vanno divisi anche quelli sopra di lui.
function albero(H, N1, passo) {
  const n = N1 - 1, nTri = n * n * 2 - 2, nPadri = nTri - n * n;
  const err = new Float32Array(N1 * N1), rag = new Float32Array(N1 * N1);
  // H qui è la quota della maglia, mai sotto lo zero (vedi creaRilievi): la forma del fondo non conta, lo mostra il mare
  const h = k => H[k];
  const lontano = (m, f, fx, fy, mx, my) => Math.hypot((fx - mx) * passo, h(f) - h(m), (fy - my) * passo) + rag[f];
  for (let i = nTri - 1; i >= 0; i--) {
    let id = i + 2, ax = 0, ay = 0, bx = 0, by = 0, cx = 0, cy = 0;
    if (id & 1) { bx = by = cx = n; } else { ax = ay = cy = n; }
    while ((id >>= 1) > 1) {
      const mx = (ax + bx) >> 1, my = (ay + by) >> 1;
      if (id & 1) { bx = ax; by = ay; ax = cx; ay = cy; } else { ax = bx; ay = by; bx = cx; by = cy; }
      cx = mx; cy = my;
    }
    const mx = (ax + bx) >> 1, my = (ay + by) >> 1, m = my * N1 + mx;
    let e = Math.abs(h(m) - (h(ay * N1 + ax) + h(by * N1 + bx)) / 2), r = 0;
    if (i < nPadri) {
      const lx = (ax + cx) >> 1, ly = (ay + cy) >> 1, rx = (bx + cx) >> 1, ry = (by + cy) >> 1;
      const l = ly * N1 + lx, d = ry * N1 + rx;
      e = Math.max(e, err[l], err[d]);
      r = Math.max(lontano(m, l, lx, ly, mx, my), lontano(m, d, rx, ry, mx, my));
    }
    if (e > err[m]) err[m] = e;
    if (r > rag[m]) rag[m] = r;
  }
  return { err, rag };
}

// la maglia per una posizione della camera. kpx: pixel per metro a un metro di distanza, diviso l'errore ammesso in
// pixel; nebbia: densità della foschia (scena.fog). Un punto si divide se il suo errore, visto da dove sta la camera,
// supera l'errore ammesso; la nebbia toglie contrasto con la distanza e l'errore ammesso cresce un poco con lei.
// (2/12, Davide: «le isole lontane le hai ridotte troppo») Prima cresceva fino a 4 volte: il profilo di un monte
// contro il cielo si vede anche nella foschia, e sul telefono le sei isole grandi finivano con 1.300 triangoli in
// tutto (Ua Pou 551, le guglie spianate). Ora al massimo 1,7 volte.
const NEBBIA_MIN = 0.6;
function costruisci(s, cam, kpx, nebbia) {
  const t0 = performance.now();
  const { N1, H, err, rag, x0, z0, passo } = s, n = N1 - 1;
  const nuovo = s.nuovo, giro = ++s.giro;
  let nv = 0, ni = 0, P = s.P, Nn = s.Nn, I = s.I;
  const usa = k => {
    if (s.visto[k] === giro) return nuovo[k];
    s.visto[k] = giro;
    if (nv * 3 + 3 > P.length) { const p2 = new Float32Array(P.length * 2); p2.set(P); P = p2; const n2 = new Float32Array(Nn.length * 2); n2.set(Nn); Nn = n2; }
    const i = k % N1, j = (k - i) / N1;
    P[nv * 3] = x0 + i * passo; P[nv * 3 + 1] = H[k]; P[nv * 3 + 2] = z0 + j * passo;
    // la normale dalle quote intorno (la luce vera la fa la texture delle normali, pixel per pixel)
    const hx = H[j * N1 + Math.min(n, i + 1)] - H[j * N1 + Math.max(0, i - 1)], hz = H[Math.min(n, j + 1) * N1 + i] - H[Math.max(0, j - 1) * N1 + i];
    const l = Math.hypot(hx, 2 * passo, hz);
    Nn[nv * 3] = -hx / l; Nn[nv * 3 + 1] = 2 * passo / l; Nn[nv * 3 + 2] = -hz / l;
    nuovo[k] = nv;
    return nv++;
  };
  const metti = (a, b, c) => {
    if (Math.max(s.Hv[a], s.Hv[b], s.Hv[c]) < -8) return;   // tutto sott'acqua (quota vera): ci pensa il mare
    if (ni + 3 > I.length) { const i2 = new Uint32Array(I.length * 2); i2.set(I); I = i2; }
    const ax = a % N1, ay = (a - ax) / N1, bx = b % N1, by = (b - bx) / N1, cx = c % N1, cy = (c - cx) / N1;
    // in senso antiorario visto dall'alto (i triangoli dell'albero girano un po' in un verso e un po' nell'altro)
    const A = usa(a), B = usa(b), C = usa(c);
    if ((by - ay) * (cx - ax) - (bx - ax) * (cy - ay) > 0) { I[ni] = A; I[ni + 1] = B; I[ni + 2] = C; }
    else { I[ni] = A; I[ni + 1] = C; I[ni + 2] = B; }
    ni += 3;
  };
  const d2 = nebbia * nebbia;
  const dividi = (mx, my) => {
    const m = my * N1 + mx, e = err[m];
    if (e <= 0) return false;
    const dx = x0 + mx * passo - cam.x, dy = H[m] - cam.y, dz = z0 + my * passo - cam.z;
    const d = Math.max(0, Math.sqrt(dx * dx + dy * dy + dz * dz) - rag[m]);
    return e * kpx * Math.max(NEBBIA_MIN, Math.exp(-d2 * d * d)) > d;
  };
  const scendi = (ax, ay, bx, by, cx, cy) => {
    const mx = (ax + bx) >> 1, my = (ay + by) >> 1;
    if (Math.abs(ax - cx) + Math.abs(ay - cy) > 1 && dividi(mx, my)) {
      scendi(cx, cy, ax, ay, mx, my);
      scendi(bx, by, cx, cy, mx, my);
    } else metti(ay * N1 + ax, by * N1 + bx, cy * N1 + cx);
  };
  scendi(0, 0, n, n, n, 0);
  scendi(n, n, 0, 0, 0, n);
  // nella stessa geometria finché c'è posto (si manda alla scheda solo il pezzo usato), se no una geometria nuova
  let g = s.mesh.geometry;
  if (P !== s.P || I !== s.I || !g.index) {
    s.P = P; s.Nn = Nn; s.I = I;
    const vecchia = g;
    g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.BufferAttribute(P, 3));
    g.setAttribute('normal', new THREE.BufferAttribute(Nn, 3));
    g.setIndex(new THREE.BufferAttribute(I, 1));
    g.boundingSphere = s.sfera;
    s.mesh.geometry = g;
    vecchia.dispose();
  } else {
    for (const [a, k] of [[g.attributes.position, 3], [g.attributes.normal, 3]]) { a.clearUpdateRanges(); a.addUpdateRange(0, nv * k); a.needsUpdate = true; }
    g.index.clearUpdateRanges(); g.index.addUpdateRange(0, ni); g.index.needsUpdate = true;
  }
  g.setDrawRange(0, ni);
  s.triangoli = ni / 3;
  s.mesh.visible = ni > 0;
  s.ms = performance.now() - t0;   // per ?debug: quanto è costata la maglia
}

function materiale(m, tex, nome, cimaQuota, dettaglio, cimaXZ, raggio) {
  // segnaTerra: dove l'isola si vede (quota sopra zero, il resto lo scarta lo shader) il mare non si disegna (mare.js)
  const mat = segnaTerra(new THREE.MeshLambertMaterial({ color: 0xffffff }));
  const N1 = m.n + 1, lato = N1 * m.passo;
  const asp = ASPETTO[nome] || {};
  const secco = asp.cenere ? C.cenere : C.erbaSecca.clone().lerp(C.erbaVerde, 0.3);
  mat.onBeforeCompile = s => {
    applicaOmbra(s, 'vMondo');   // (16/12) l'ombra dei cumuli (ombra-nuvole.js)
    Object.assign(s.uniforms, {
      tQuota: { value: tex.tQuota }, tNorm: { value: tex.tNorm }, dettaglio: { value: dettaglio },
      media: { value: dettaglio.userData.media },
      // x0, z0 (spostati di mezzo nodo: il centro del texel è il nodo), 1 / lato, quota della cima
      orig: { value: new THREE.Vector4(m.x0 - m.passo / 2, m.z0 - m.passo / 2, 1 / lato, Math.max(50, cimaQuota)) },
      vegPiu: { value: asp.verde || 0 },
      // canaloni (solo il vulcano): quanti intorno alla cima, dove sta la cima, quanto sono profondi al massimo (m)
      erosione: { value: new THREE.Vector4(asp.solchi || 0, cimaXZ ? cimaXZ.x : 0, cimaXZ ? cimaXZ.y : 0, 18) },
      raggioIsola: { value: raggio || 1 },
      cSpiaggia: { value: C.spiaggia }, cBagnato: { value: C.bagnato }, cSecco: { value: secco },
      cErba: { value: C.erbaVerde }, cMacchia: { value: C.macchia }, cGiungla: { value: C.giungla },
      cRoccia: { value: C.roccia }, cTerra: { value: asp.cenere ? C.roccia : C.terra },
    });
    s.vertexShader = s.vertexShader
      .replace('#include <common>', '#include <common>\nvarying vec3 vMondo;')
      .replace('#include <project_vertex>', '#include <project_vertex>\n  vMondo = (modelMatrix * vec4(transformed, 1.0)).xyz;');
    s.fragmentShader = s.fragmentShader
      .replace('#include <common>', `#include <common>
        varying vec3 vMondo;
        uniform sampler2D tQuota, tNorm, dettaglio; uniform vec4 media, orig, erosione; uniform float vegPiu, raggioIsola;
        float hashV(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
        float rumoreV(vec2 p) {
          vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
          return mix(mix(hashV(i), hashV(i + vec2(1.0, 0.0)), f.x), mix(hashV(i + vec2(0.0, 1.0)), hashV(i + vec2(1.0, 1.0)), f.x), f.y);
        }
        uniform vec3 cSpiaggia, cBagnato, cSecco, cErba, cMacchia, cGiungla, cRoccia, cTerra;`)
      .replace('#include <color_fragment>', `#include <color_fragment>
        vec2 uvm = (vMondo.xz - orig.xy) * orig.z;
        float quota = texture2D(tQuota, uvm).r;
        // la riva: sotto lo zero il suolo non si disegna, il fondo lo mostra il mare (grafica/mare.js)
        if (quota < 0.0) discard;
        vec4 nv = texture2D(tNorm, uvm);
        vec3 nTer = vec3(nv.r * 2.0 - 1.0, 0.0, nv.g * 2.0 - 1.0);
        nTer.y = sqrt(max(0.02, 1.0 - dot(nTer.xz, nTer.xz)));
        float pend = 1.0 - nTer.y;                  // 0 in piano, 0,29 a 45 gradi
        float alto = quota / orig.w;                // 0 sulla riva, 1 in cima
        vec2 xz = vMondo.xz;
        // (2/12) il vulcano era un cono liscio: la mappa delle quote ha un punto ogni 19 m e i canaloni scavati
        // dall'acqua sui fianchi (larghi 100-300 m, profondi decine di metri) non ci stanno. Come fanno i giochi
        // grandi, si aggiungono nella luce e nel colore, non nei triangoli: a raggiera dalla cima, serpeggianti, i
        // piccoli che nascono più in basso dove il fianco si allarga. Sotto qualche pixel di larghezza svaniscono
        // (niente sfarfallio da lontano). Le colate di lava scura scendono dalla cima in lingue di lunghezza diversa.
        float solco = 0.0, lava = 0.0;
        if (erosione.x > 0.0) {
          vec2 rel = xz - erosione.yz;
          float r = max(length(rel), 1.0);
          vec2 dir = rel / r, tang = vec2(-dir.y, dir.x);
          float mov = (rumoreV(xz / 900.0) - 0.5) * 0.12 + (rumoreV(xz / 260.0 + 7.3) - 0.5) * 0.04;
          float ang = atan(rel.y, rel.x) + mov;
          float pix = length(fwidth(xz));
          float peso = smoothstep(0.03, 0.14, pend) * smoothstep(90.0, 450.0, r) * smoothstep(3.0, 50.0, quota);
          vec2 grad = vec2(0.0);
          for (int i = 0; i < 2; i++) {
            float N = i == 0 ? erosione.x : erosione.x * 2.0 + 1.0;
            float largo = 6.2832 * r / N;                       // metri da una cresta all'altra
            float vedo = smoothstep(0.4, 0.14, pix / largo);
            float a = (i == 0 ? 1.0 - 0.5 * smoothstep(0.55, 0.9, r / raggioIsola) : 0.6 * smoothstep(0.3, 0.6, r / raggioIsola))
              * vedo * peso * min(erosione.w, largo * 0.12);
            float u = ang * N / 6.2832, fu = fract(u);
            float t = abs(fu - 0.5) * 2.0;                      // 0 nel fondo del canalone, 1 sulla cresta
            // profilo a V col fondo stretto e la cresta tonda: quota a * (1 - (1 - t)^2), qui la sua pendenza
            grad += tang * (4.0 * a * (1.0 - t) * sign(fu - 0.5) * N / (6.2832 * r));
            solco = max(solco, (1.0 - t) * (1.0 - t) * a / erosione.w);
          }
          nTer = normalize(vec3(nTer.x / nTer.y - grad.x, 1.0, nTer.z / nTer.y - grad.y));
          pend = 1.0 - nTer.y;
          // le colate scendono nel fondo di qualche canalone (uno su quattro circa, scelto a caso per ognuno): così sono
          // strette (40-130 m, si allargano scendendo), seguono le curve del canalone e finiscono ognuna a una distanza
          // sua, col bordo e la punta a lobi. (Una macchia di rumore a raggiera, prima, faceva un cuneo largo 400 m che
          // sembrava un'ombra sbagliata.)
          float u0 = ang * erosione.x / 6.2832;
          float k0 = mod(floor(u0), erosione.x);
          float h0 = fract(sin(k0 * 12.9898 + 4.1) * 43758.5453);
          float t0 = abs(fract(u0) - 0.5) * 2.0;
          float lobi = rumoreV(xz / 110.0 + 3.7) - 0.5;
          float largoL = 0.26 + 0.16 * lobi;
          float bordo = max(0.04, 2.0 * pix * erosione.x / (6.2832 * r));
          float fine = raggioIsola * (0.35 + 0.5 * fract(h0 * 7.13)) + lobi * 260.0;
          lava = step(0.74, h0) * (1.0 - smoothstep(largoL - bordo, largoL, t0)) * smoothstep(150.0, 350.0, r)
               * (1.0 - smoothstep(fine - 120.0, fine, r)) * smoothstep(8.0, 40.0, quota);
        }
        float dCam = length(cameraPosition - vMondo);
        // oltre i 7 km il dettaglio del suolo è già tutto sfumato nella sua media: lì non si legge (cinque letture
        // di texture in meno per ogni pixel delle isole lontane, lo stesso colore)
        vec4 d = media; float dRoccia = media.a;
        if (dCam < 7500.0) {
          // dettaglio del suolo come nelle isole in codice: due letture ruotate e una maschera contro le ripetizioni
          vec4 dA = texture2D(dettaglio, mat2(0.8, -0.6, 0.6, 0.8) * xz / 61.0 + 0.31);
          vec4 dB = texture2D(dettaglio, mat2(-0.28, 0.96, -0.96, -0.28) * xz / 47.0 + 0.67);
          float msk = smoothstep(0.38, 0.62, texture2D(dettaglio, xz / 260.0 + 0.19).g);
          d = mix(mix(dA, dB, msk), media, smoothstep(2500.0, 6000.0, dCam));
          // roccia stesa da tre lati: sulle pareti si legge dal piano verticale, niente stiramenti
          vec3 bw = pow(abs(nTer), vec3(4.0)); bw /= bw.x + bw.y + bw.z;
          float rx = texture2D(dettaglio, vMondo.zy / vec2(43.0, 29.0) + 0.41).a;
          float rz = texture2D(dettaglio, vMondo.xy / vec2(43.0, 29.0) + 0.83).a;
          dRoccia = mix(rx * bw.x + d.a * bw.y + rz * bw.z, media.a, smoothstep(3000.0, 7000.0, dCam));
        }
        // grandi chiazze (1,9 e 4,3 km) per rompere l'uniformità da lontano
        vec4 m1 = texture2D(dettaglio, xz / 1900.0 + 0.13), m2 = texture2D(dettaglio, mat2(0.6, 0.8, -0.8, 0.6) * xz / 4300.0 + 0.57);
        float chiazza = (m1.g + m2.r) - 1.0;
        // vegetazione: quella della foto, sfumata con il rumore; poca in cima e sulle pareti ripide
        float veg = smoothstep(0.12, 0.55, nv.b + vegPiu + (m1.b - 0.5) * 0.35) * (1.0 - smoothstep(0.82, 1.0, alto));
        // terreni: secco (erba o cenere), verde (erba, macchia, giungla), roccia, spiaggia
        vec3 secco = mix(cSecco, cTerra, smoothstep(0.45, 0.75, m2.b) * 0.6);
        vec3 verde = mix(cErba, mix(cMacchia, cGiungla, smoothstep(0.35, 0.7, alto + chiazza * 0.3)), smoothstep(0.25, 0.6, veg));
        vec3 col = mix(secco, verde, veg);
        float roccia = smoothstep(0.2, 0.42, pend + (m1.a - 0.5) * 0.2) ;
        roccia = max(roccia, smoothstep(0.86, 0.98, alto) * (1.0 - veg));
        col = mix(col, mix(cRoccia, cRoccia * vec3(1.12, 1.04, 0.92), m2.g), roccia);
        float riva = (1.0 - smoothstep(2.5, 7.0, quota)) * (1.0 - smoothstep(0.12, 0.3, pend));
        col = mix(col, mix(cBagnato, cSpiaggia, smoothstep(0.3, 1.6, quota)), riva);
        // il dettaglio scurisce e schiarisce secondo il terreno che si vede (come le isole in codice)
        float l = mix(mix(mix(d.g, d.b, veg), dRoccia, roccia), d.r, riva);
        col *= 0.4 + l * 1.2;
        col *= 1.0 + chiazza * 0.18;
        // occlusione ambientale cotta: le valli più scure
        col *= 0.55 + 0.45 * nv.a;
        col = mix(col, cRoccia * vec3(0.5, 0.47, 0.46) * (0.75 + 0.5 * d.a), lava * 0.75);
        col *= 1.0 - solco * 0.35;
        diffuseColor.rgb = col;`)
      .replace('#include <normal_fragment_maps>', `#include <normal_fragment_maps>
        normal = normalize((viewMatrix * vec4(nTer, 0.0)).xyz);`);
  };
  mat.customProgramCacheKey = () => 'rilievo-pacifico';
  return mat;
}

// il file delle mappe: compresso (gzip) se lo strumento l'ha scritto così, e se il server non l'ha già aperto lui
async function leggiFile() {
  await dopoEssenziali();   // (16/12) dopo gli aerei per partire (grafica/flotta.js)
  const r = await fetch(FILE);
  if (!r.ok) throw new Error(r.status);
  const buf = await r.arrayBuffer(), b = new Uint8Array(buf, 0, 2);
  if (b[0] !== 0x1f || b[1] !== 0x8b) return buf;
  return new Response(new Blob([buf]).stream().pipeThrough(new DecompressionStream('gzip'))).arrayBuffer();
}

// pronta(t): (7/12) facoltativo, si chiama con ogni texture appena fatta, per mandarla alla scheda subito (scena.js usa
// renderer.initTexture). Senza, la scheda la riceveva la prima volta che l'isola entrava nello schermo, a metà volo:
// fino a 2 MB e i loro mipmap in un fotogramma solo, uno scatto. Tutte insieme sono 6,9 MB
export function creaRilievi(scena, q, pronta = null) {
  const gruppo = new THREE.Group();
  scena.add(gruppo);
  const isole = [];
  // errore ammesso, in pixel dello schermo (bassa qualità: più grande, meno triangoli)
  const pixel = q.erroreRilievi || 1.5;
  leggiFile().then(buf => {
    const dettaglio = dettaglioSuolo(q);
    for (const r of RILIEVI) {
      const m = MAPPE[r.nome];
      if (!m) continue;
      const N1 = m.n + 1, NN = N1 * N1;
      const q16 = new Int16Array(buf, m.inizio, NN);
      const veg = new Uint8Array(buf, m.inizio + NN * 2, NN), ao = new Uint8Array(buf, m.inizio + NN * 3, NN);
      const H = new Float32Array(NN);
      let alto = 0;
      for (let k = 0; k < NN; k++) { H[k] = q16[k] / 10; alto = Math.max(alto, H[k]); }
      // la cima (il punto più alto) e il raggio dell'isola (quello di un cerchio grande come la parte emersa)
      let kc = 0, emersi = 0;
      for (let k = 0; k < NN; k++) { if (H[k] > H[kc]) kc = k; if (H[k] > 0) emersi++; }
      const cimaXZ = new THREE.Vector2(m.x0 + (kc % N1) * m.passo, m.z0 + Math.floor(kc / N1) * m.passo);
      const raggio = Math.sqrt(emersi / Math.PI) * m.passo;
      const tex = texture(m, H, veg, ao, q);
      if (pronta) { pronta(tex.tQuota); pronta(tex.tNorm); }
      const mat = materiale(m, tex, r.nome, alto, dettaglio, cimaXZ, raggio);
      const lato = m.n * m.passo;
      const mesh = new THREE.Mesh(new THREE.BufferGeometry(), mat);
      mesh.visible = false; mesh.matrixAutoUpdate = false;
      gruppo.add(mesh);
      const sfera = new THREE.Sphere(new THREE.Vector3(m.x0 + lato / 2, alto / 2, m.z0 + lato / 2), Math.hypot(lato / 2, lato / 2, alto / 2 + 10));
      // (6/12, Davide: «una delle isole tremava su e giù con il mare, c'era chiaramente uno sfasamento di posizioni»)
      // La riva si taglia con la quota della texture (pixel per pixel), ma il pixel sta dove lo mette la maglia, che
      // da lontano ha un errore di metri e prima scendeva anche sott'acqua: un vertice del fondale a -40 m tirava giù
      // il triangolo della riva. Dal 5/12 il mare si disegna dopo le cose solide e ne legge la profondità: quella terra
      // sotto il pelo dell'acqua la copriva lui o no a seconda di quanto la scheda lo spinge indietro (polygonOffset:
      // cambia con l'inclinazione della camera, e ogni scheda lo fa a modo suo). Misurato (Chrome, SwiftShader): da
      // ferma, cambiando la spinta come fa una virata, la riva si spostava di un pixel fino al 10% delle colonne; in
      // virata con una spinta debole, da un fotogramma all'altro nel 29% delle colonne. Ora la maglia non va mai
      // sotto lo zero (Hm): la terra sta sopra il mare o alla sua quota, dove vince lei, e la riva è solo quella della
      // texture, qualunque sia la spinta (stesse prove: 0% da ferma, 4% in virata). Sott'acqua tutto piatto (il fondo
      // lo disegna il mare). Hv: la quota vera, per non mettere i triangoli tutti sott'acqua.
      const Hm = new Float32Array(NN);
      for (let k = 0; k < NN; k++) Hm[k] = Math.max(H[k], 0);
      isole.push({ mesh, N1, H: Hm, Hv: H, ...albero(Hm, N1, m.passo), x0: m.x0, z0: m.z0, passo: m.passo, x1: m.x0 + lato, z1: m.z0 + lato, alto, sfera,
        nuovo: new Int32Array(NN), visto: new Uint32Array(NN), giro: 0,
        P: new Float32Array(3 * 8192), Nn: new Float32Array(3 * 8192), I: new Uint32Array(3 * 16384),
        ultima: null, kpx: 0, triangoli: 0 });
    }
  }).catch(e => console.warn('rilievi non caricati:', e));
  // da chiamare a ogni disegno: la posizione della camera, i metri per pixel a un metro di distanza (pixel della
  // risoluzione piena del livello di qualità, non di quella abbassata dal telefono che fatica: l'immagine più piccola
  // viene stirata sullo schermo e un profilo sbagliato si vedrebbe ancora di più) e la densità della foschia. Rifà la maglia di un'isola quando la camera si è spostata di una parte
  // della sua distanza (o è cambiato lo zoom), una sola isola per disegno perché il lavoro non si accumuli.
  gruppo.userData.aggiorna = (cam, metriPerPixel = 0.0015, nebbia = 0) => {
    const kpx = 1 / (metriPerPixel * pixel);
    let peggio = null, quanto = 1;
    for (const s of isole) {
      if (!s.ultima) { if (quanto < 1e9) { peggio = s; quanto = 1e9; } continue; }
      const dx = Math.max(s.x0 - cam.x, 0, cam.x - s.x1), dz = Math.max(s.z0 - cam.z, 0, cam.z - s.z1);
      const dist = Math.hypot(dx, dz, Math.max(0, cam.y - s.alto));
      const mosso = s.ultima.distanceTo(cam) / Math.max(20, dist * 0.04) + Math.abs(Math.log(kpx / s.kpx)) / 0.1;
      if (mosso > quanto) { peggio = s; quanto = mosso; }
    }
    if (!peggio) return;
    costruisci(peggio, cam, kpx, nebbia);
    peggio.ultima = (peggio.ultima || new THREE.Vector3()).copy(cam);
    peggio.kpx = kpx;
  };
  gruppo.userData.triangoli = () => isole.map(s => ({ triangoli: s.triangoli, ms: +(s.ms || 0).toFixed(1) }));
  // rifà tutte le maglie (una per disegno), per le prove
  gruppo.userData.rifai = () => { for (const s of isole) s.ultima = null; };
  return gruppo;
}
