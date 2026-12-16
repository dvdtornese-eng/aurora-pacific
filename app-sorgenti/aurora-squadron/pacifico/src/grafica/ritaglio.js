// Ritaglio delle copie (2/12, punti 3 e 6 delle tecniche da grande studio). Aerei, navi, mezzi e contraerea sono
// gruppi di copie (InstancedMesh) sparse su tutta la mappa: three.js non può scartarle (frustumCulled = false), così
// ogni copia finiva nel disegno e nella mappa delle ombre anche a chilometri o alle spalle della camera (misurato: circa
// 60 mila triangoli solo nelle ombre, su 320 mila del fotogramma).
// A ogni fotogramma, dopo che nemici3d.js ha scritto le copie (ritaglia):
//  - nel disegno restano solo le copie dentro l'inquadratura, con un margine pari alla loro grandezza;
//  - le ombre le fa un gemello che vede solo la luce (strato 1: la camera del giocatore non lo vede, quella del sole
//    sì, vedi scena.js) e ha solo le copie dentro il riquadro dell'ombra.
// Le copie intere restano da parte: chi le scrive per indice (aerei a terra posati una volta, torrette annerite una
// volta sola) all'inizio del fotogramma dopo le ritrova come le aveva lasciate (rimetti). Se in un fotogramma non si
// ritaglia (manca la camera), il fotogramma dopo non si rimette niente: le copie sono già intere.
// (2/12, punto 5) Copie leggere secondo la grandezza sullo schermo: chi viene seguito con la sua copia leggera (`lod`,
// strumenti/aggiungi-lod.mjs) passa a quella appena sullo schermo è più piccolo di PX_LEGGERA pixel, come nei giochi
// grandi (prima un aereo a terra o una contraerea erano a pieno dettaglio anche a un chilometro, larghi 3 pixel).
// Le copie lontane vanno in un secondo gemello con la forma leggera, visto dalla camera del giocatore.
import * as THREE from 'three';

export const STRATO_OMBRE = 1;
// sotto questa larghezza sullo schermo (pixel CSS) la copia leggera non si distingue dal modello: ha un decimo dei
// triangoli e la stessa livrea. Per un caccia vuol dire circa 150 m sul telefono e 400 m sul PC
export const PX_LEGGERA = 28;
// la distanza oltre la quale una cosa di raggio r passa alla copia leggera (perPixel: metri per pixel a un metro dalla
// camera, vedi scena.js): mai oltre i 900 m di prima
export const distanzaLeggera = (r, perPixel) => Math.min(900, 2 * r / (perPixel * PX_LEGGERA));

// (7/12) n numeri da da[i…] ad a[j…], senza creare viste (subarray): una vista per copia e per fotogramma erano
// migliaia di oggetti al secondo per il raccoglitore della memoria, che poi si fermava a pulire
function copia(da, i, a, j, n) { for (let t = 0; t < n; t++) a[j + t] = da[i + t]; }

// nascosta (facoltativa): (cx, cy, cz, x, y, z, r) → vero se il terreno copre la copia (grafica/occlusione.js)
export function creaRitaglio(scena, nascosta = null) {
  const seguite = new Map();   // InstancedMesh → { M, C, n, visibile, ombra (il gemello), leggera, forma, centro, raggio }
  const frustum = new THREE.Frustum(), pv = new THREE.Matrix4();
  const dir = new THREE.Vector3();

  // la sfera intorno alla forma (si rilegge quando arriva il modello vero al posto di quello fatto in codice)
  function sfera(d, g) {
    if (!g.boundingSphere) g.computeBoundingSphere();
    d.forma = g; d.centro.copy(g.boundingSphere.center); d.raggio = g.boundingSphere.radius;
  }
  // lontana (facoltativa): { geometria, materiale } della copia leggera, per le copie piccole sullo schermo
  function segui(im, lontana = null) {
    if (seguite.has(im)) return;
    const cap = im.instanceMatrix.count;
    const d = {
      M: new Float32Array(cap * 16), C: im.instanceColor ? new Float32Array(cap * 3) : null, n: -1, visibile: im.visible,
      ombra: null, leggera: null, forma: null, centro: new THREE.Vector3(), raggio: 0,
    };
    if (lontana) {
      const l = d.leggera = new THREE.InstancedMesh(lontana.geometria, lontana.materiale, cap);
      if (im.instanceColor) l.instanceColor = new THREE.InstancedBufferAttribute(new Float32Array(cap * 3).fill(1), 3);
      l.count = 0; l.visible = false; l.frustumCulled = false; l.receiveShadow = im.receiveShadow; l.renderOrder = im.renderOrder;
      scena.add(l);
    }
    sfera(d, im.geometry);
    seguite.set(im, d);
  }
  function lascia(im) {
    const d = seguite.get(im);
    if (!d) return;
    if (d.ombra) { scena.remove(d.ombra); d.ombra.dispose(); }
    if (d.leggera) { scena.remove(d.leggera); d.leggera.dispose(); }
    seguite.delete(im);
  }

  // all'inizio del fotogramma, prima che le copie si scrivano: tornano intere, nell'ordine di chi le ha scritte
  function rimetti() {
    for (const [im, d] of seguite) {
      if (d.n < 0) continue;
      im.instanceMatrix.array.set(d.M.subarray(0, d.n * 16));
      if (d.C && im.instanceColor) im.instanceColor.array.set(d.C.subarray(0, d.n * 3));
      im.count = d.n; im.visible = d.visibile && d.n > 0;
      if (d.leggera) { d.leggera.count = 0; d.leggera.visible = false; }
      d.n = -1;
    }
  }

  // dopo che le copie sono scritte. camera: quella del giocatore; sole: la DirectionalLight con l'ombra (o null);
  // perPixel: metri per pixel a un metro dalla camera (0: niente copie leggere)
  function ritaglia(camera, sole, perPixel = 0) {
    if (!camera) return;
    camera.updateMatrixWorld();
    frustum.setFromProjectionMatrix(pv.multiplyMatrices(camera.projectionMatrix, camera.matrixWorldInverse));
    const P = frustum.planes;
    const cam = camera.matrixWorld.elements, kx = cam[12], ky = cam[13], kz = cam[14];
    // una copia di raggio r passa alla forma leggera oltre r × perR metri (come distanzaLeggera)
    const perR = perPixel > 0 ? 2 / (perPixel * PX_LEGGERA) : 0;
    // il riquadro dell'ombra: un parallelepipedo lungo la luce, lato 2 × lato intorno al bersaglio del sole
    let ox = 0, oy = 0, oz = 0, lato = 0, lungo = 0;
    const conOmbre = !!(sole && sole.castShadow);
    if (conOmbre) {
      const t = sole.target.position, c = sole.shadow.camera;
      dir.subVectors(sole.position, t);
      lungo = dir.length(); dir.multiplyScalar(1 / Math.max(1e-6, lungo));
      ox = t.x; oy = t.y; oz = t.z;
      // il quadrato del riquadro sta tutto nel cerchio di raggio lato × √2
      lato = c.right * 1.4143;
      lungo = Math.max(lungo, c.far - lungo);
    }
    for (const [im, d] of seguite) {
      // chi deve fare ombra la passa al gemello (anche se castShadow è stato acceso dopo segui)
      if (im.castShadow) {
        im.castShadow = false;
        if (!d.ombra) {
          d.ombra = new THREE.InstancedMesh(im.geometry, im.material, im.instanceMatrix.count);
          d.ombra.count = 0; d.ombra.frustumCulled = false; d.ombra.castShadow = true;
          d.ombra.layers.set(STRATO_OMBRE);
          scena.add(d.ombra);
        }
      }
      if (d.forma !== im.geometry) sfera(d, im.geometry);
      if (d.ombra && (d.ombra.geometry !== im.geometry || d.ombra.material !== im.material)) {
        d.ombra.geometry = im.geometry; d.ombra.material = im.material;
      }
      const n = im.count, M = im.instanceMatrix.array, C = im.instanceColor ? im.instanceColor.array : null;
      // le copie intere, da parte
      d.n = n; d.visibile = im.visible;
      d.M.set(M.subarray(0, n * 16));
      if (d.C && C) d.C.set(C.subarray(0, n * 3));
      const S = d.M, SC = d.C, c = d.centro, R = d.raggio;
      const OM = d.ombra ? d.ombra.instanceMatrix.array : null;
      const LM = d.leggera && perR ? d.leggera.instanceMatrix.array : null, LC = LM && d.leggera.instanceColor ? d.leggera.instanceColor.array : null;
      let k = 0, j = 0, L = 0;
      if (d.visibile) for (let i = 0; i < n; i++) {
        const o = i * 16;
        // la sfera intorno alla copia: il centro della forma portato dalla matrice, il raggio per la scala più grande
        const x = S[o] * c.x + S[o + 4] * c.y + S[o + 8] * c.z + S[o + 12];
        const y = S[o + 1] * c.x + S[o + 5] * c.y + S[o + 9] * c.z + S[o + 13];
        const z = S[o + 2] * c.x + S[o + 6] * c.y + S[o + 10] * c.z + S[o + 14];
        const s2 = Math.max(S[o] * S[o] + S[o + 1] * S[o + 1] + S[o + 2] * S[o + 2],
          S[o + 4] * S[o + 4] + S[o + 5] * S[o + 5] + S[o + 6] * S[o + 6],
          S[o + 8] * S[o + 8] + S[o + 9] * S[o + 9] + S[o + 10] * S[o + 10]);
        const r = R * Math.sqrt(s2);
        let dentro = true;
        for (let p = 0; p < 6; p++) {
          const pl = P[p];
          if (pl.normal.x * x + pl.normal.y * y + pl.normal.z * z + pl.constant < -r) { dentro = false; break; }
        }
        // (16/12, W13.2) dietro un'isola: non si disegna (l'ombra resta)
        if (dentro && nascosta && nascosta(kx, ky, kz, x, y, z, r)) dentro = false;
        // piccola sullo schermo: alla copia leggera (le copie sono poche decine: la radice si può fare)
        if (dentro && LM && Math.hypot(x - kx, y - ky, z - kz) > Math.min(900, r * perR)) {
          copia(S, o, LM, L * 16, 16);
          if (LC && SC) copia(SC, i * 3, LC, L * 3, 3);
          L++;
        } else if (dentro) {
          if (k !== i) {
            copia(S, o, M, k * 16, 16);
            if (C && SC) copia(SC, i * 3, C, k * 3, 3);
          }
          k++;
        }
        if (OM && conOmbre) {
          const vx = x - ox, vy = y - oy, vz = z - oz;
          const lungo2 = vx * dir.x + vy * dir.y + vz * dir.z;
          const perp2 = vx * vx + vy * vy + vz * vz - lungo2 * lungo2;
          if (Math.abs(lungo2) < lungo + r && perp2 < (lato + r) * (lato + r)) { copia(S, o, OM, j * 16, 16); j++; }
        }
      }
      im.count = k; im.visible = d.visibile && k > 0;
      const am = im.instanceMatrix;
      am.clearUpdateRanges(); am.addUpdateRange(0, Math.max(1, k) * 16); am.needsUpdate = true;
      if (im.instanceColor) { const ac = im.instanceColor; ac.clearUpdateRanges(); ac.addUpdateRange(0, Math.max(1, k) * 3); ac.needsUpdate = true; }
      if (d.leggera) {
        const l = d.leggera;
        l.count = L; l.visible = L > 0;
        l.instanceMatrix.clearUpdateRanges(); l.instanceMatrix.addUpdateRange(0, Math.max(1, L) * 16); l.instanceMatrix.needsUpdate = true;
        if (l.instanceColor) { l.instanceColor.clearUpdateRanges(); l.instanceColor.addUpdateRange(0, Math.max(1, L) * 3); l.instanceColor.needsUpdate = true; }
      }
      if (d.ombra) {
        d.ombra.count = j; d.ombra.visible = j > 0;
        const ao = d.ombra.instanceMatrix;
        ao.clearUpdateRanges(); ao.addUpdateRange(0, Math.max(1, j) * 16); ao.needsUpdate = true;
      }
    }
  }

  // per le prove: quante copie in tutto, quante disegnate, quante nelle ombre
  function conta() {
    let tutte = 0, viste = 0, ombre = 0, leggere = 0;
    for (const [im, d] of seguite) {
      tutte += Math.max(0, d.n); viste += im.visible ? im.count : 0; ombre += d.ombra && d.ombra.visible ? d.ombra.count : 0;
      leggere += d.leggera && d.leggera.visible ? d.leggera.count : 0;
    }
    return { tutte, viste, ombre, leggere };
  }

  // per le prove: tutte le copie di nuovo nel disegno (e, con ombre, nella mappa delle ombre), per confrontare il
  // fotogramma ritagliato con quello intero. Il fotogramma dopo si ritaglia di nuovo da solo
  function intere(ombre) {
    rimetti();
    for (const [im, d] of seguite) {
      im.instanceMatrix.clearUpdateRanges(); im.instanceMatrix.needsUpdate = true;
      if (im.instanceColor) { im.instanceColor.clearUpdateRanges(); im.instanceColor.needsUpdate = true; }
      if (ombre && d.ombra) { im.castShadow = true; d.ombra.visible = false; }
    }
  }

  return { segui, lascia, rimetti, ritaglia, conta, intere };
}
