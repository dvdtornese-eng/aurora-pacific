// Aurora Squadron: Pacific 1942 — le scie continue: nastri che seguono chi le lascia. Solo grafica: qui si usa Math
// liberamente.
//
// (16/12, Davide: «molti effetti sono ancora particellari, tutti puntini. Fai una linea unica: quando l'aereo vira e
// esce la scia bianca, non 10.000 sbuffi che volano in aria») La condensa dalle ali, il fumo di chi è colpito o cade,
// la scia dei razzi, il fumo dei detriti e delle gomme erano file di particelle: da vicino perline, da lontano
// puntini. Qui sono invece un nastro solo, come nei giochi di volo veri («ribbon trail»):
//   punti     chi lascia la scia chiama segui() a ogni fotogramma; ogni qualche metro il punto in testa si ferma nell'aria
//             e ne nasce uno nuovo, che segue l'aereo. I punti fermi invecchiano, salgono piano (il fumo) e muoiono
//   nastro    tra un punto e il successivo una striscia rivolta alla camera: larghezza che cresce con l'età (il filo
//             sottile all'estremità dell'ala si apre in una fascia morbida), opacità che sfuma verso la coda
//   bordi     morbidi in larghezza; un rumore fermo nel mondo (legato ai metri della scia, non allo schermo) la rende
//             vapore e non nastro di plastica, e con l'età la sfilaccia («erosione», come il fumo di fiamme.js)
//   lontano   mai più sottile di un pixel e mezzo (più trasparente, invece): da 3 km resta un filo, non sfarfalla
// Tutti i nastri sono una sola chiamata di disegno, in array fissi: niente oggetti nuovi a ogni fotogramma.
// Quando chi la lascia smette di chiamare (la virata finisce, il razzo scoppia), il nastro resta dov'è e muore di
// vecchiaia; alla chiamata dopo ne nasce uno nuovo.

import * as THREE from 'three';
import { glslAria, UNIFORMI_ATM } from './atmosfera.js';

// gli stili: r0, r1 raggio (metri) alla nascita e a fine vita; vita in secondi; op opacità; da, a colore alla nascita e
// a fine vita (THREE.Color, li mette effetti.js); sale m/s verso l'alto; passo: metri minimi tra due punti; ruvido 0-1:
// quanto il rumore la sfilaccia; grana: metri di scia per un ciclo del rumore; velo: acqua, bordo largo e sfrangiato
export function creaNastri(scena, { quanti = 48, punti = 112, camera = null } = {}) {
  const VERT = quanti * punti * 2;
  const g = new THREE.BufferGeometry();
  const aPos = new THREE.BufferAttribute(new Float32Array(VERT * 3), 3);
  const aCol = new THREE.BufferAttribute(new Float32Array(VERT * 4), 4);   // r, g, b, opacità
  const aUv = new THREE.BufferAttribute(new Float32Array(VERT * 4), 4);    // lungo (metri / grana), lato −1..1, età 0..1, ruvido
  for (const a of [aPos, aCol, aUv]) a.setUsage(THREE.DynamicDrawUsage);
  g.setAttribute('position', aPos); g.setAttribute('colore', aCol); g.setAttribute('dati', aUv);
  const indici = new THREE.BufferAttribute(new Uint16Array(quanti * (punti - 1) * 6), 1);
  indici.setUsage(THREE.DynamicDrawUsage);
  g.setIndex(indici);
  g.setDrawRange(0, 0);

  const mat = new THREE.ShaderMaterial({
    uniforms: { nebbiaCol: { value: scena.fog ? scena.fog.color : new THREE.Color(0xffffff) }, nebbiaDens: { value: scena.fog ? scena.fog.density : 0 }, ...UNIFORMI_ATM },
    vertexShader: /* glsl */`
      attribute vec4 colore; attribute vec4 dati;
      uniform vec3 nebbiaCol; uniform float nebbiaDens;
      varying vec4 vCol; varying vec4 vDati; varying vec3 vFoschia, vFoschiaCol;
      ${glslAria('nebbiaCol', 'nebbiaDens')}
      void main() {
        vec4 mv = viewMatrix * vec4(position, 1.0);
        vCol = colore; vDati = dati;
        vec3 rel = mv.xyz * mat3(viewMatrix);
        vFoschia = atmQuanta(rel, 1.0); vFoschiaCol = atmColore(rel / max(length(rel), 0.001));
        // da vicinissimo sparisce invece di coprire lo schermo
        vCol.a *= smoothstep(1.2, 6.0, -mv.z);
        gl_Position = projectionMatrix * mv;
      }`,
    fragmentShader: /* glsl */`
      varying vec4 vCol; varying vec4 vDati; varying vec3 vFoschia, vFoschiaCol;
      float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
      float rumore(vec2 p) {
        vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
        return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y);
      }
      void main() {
        // il rumore fermo lungo la scia: grandi sbuffi (lenti) e un dettaglio fine, che cambia anche di lato
        float n1 = rumore(vec2(vDati.x, vDati.y * 0.8 + 3.0));
        float n2 = rumore(vec2(vDati.x * 2.9 + 11.0, vDati.y * 2.4));
        float n = 0.62 * n1 + 0.38 * n2;
        // il bordo ondeggia col rumore (non una riga dritta) e il profilo è pieno al centro, morbido ai lati
        // velo (acqua): arriva come ruvido + 2; il bordo si sfrangia più forte e il taglio dell'opacità è più dolce
        float velo = step(1.5, vDati.w), ruv = vDati.w - 2.0 * velo;
        float frange = velo * (rumore(vec2(vDati.x * 5.3, vDati.y * 4.0 + 17.0)) - 0.5);
        float l = abs(vDati.y) * (1.0 + (rumore(vec2(vDati.x * 1.7 + 5.0, sign(vDati.y) * 7.0)) - 0.45) * (0.7 + 0.7 * velo) * ruv + 0.6 * frange);
        float corpo = clamp(1.0 - l * l, 0.0, 1.0); corpo *= corpo;
        float d = corpo * mix(1.0, 0.35 + 1.3 * n, ruv) * (1.0 + 0.7 * frange);
        // l'erosione: con l'età la soglia sale e mangia prima le parti sottili
        float s = vDati.z * 0.55 * ruv;
        float a = vCol.a * smoothstep(s, s + 0.45 + 0.65 * velo, d);
        if (a < 0.004) discard;
        // gli sbuffi più densi un po' più chiari (il sole sopra), i buchi più scuri: volume finto
        vec3 c = vCol.rgb * (1.0 + (n1 - 0.5) * 0.45 * ruv);
        gl_FragColor = vec4(mix(c, vFoschiaCol, vFoschia), a);
        #include <colorspace_fragment>
      }`,
    // le due facce: il verso dei triangoli dipende da che lato si guarda la scia
    transparent: true, depthWrite: false, side: THREE.DoubleSide,
  });
  const mesh = new THREE.Mesh(g, mat);
  // sempre visibile (con niente da disegnare non disegna): così lo shader si compila al caricamento con gli altri
  mesh.frustumCulled = false; mesh.renderOrder = 3;
  scena.add(mesh);

  // i nastri: punti a colonne in un anello (inizio = il più vecchio)
  const P = new Float32Array(quanti * punti * 3);   // posizione
  const T = new Float32Array(quanti * punti);       // nato (secondi dell'orologio)
  const S = new Float32Array(quanti * punti);       // metri di scia percorsi fino a lì
  const A = new Float32Array(quanti * punti);       // opacità (0-1, la «forza» di chi la lascia)
  const W = new Float32Array(quanti * punti);       // larghezza in più (1 = quella dello stile)
  const N = [];
  for (let i = 0; i < quanti; i++) N.push({ libero: true, chi: null, stile: null, inizio: 0, n: 0, ultima: 0, staccato: false, metri: 0, v: 0, tFermo: 0 });
  const mappa = new WeakMap();   // chi → nastro
  let ora = 0, vivi = 0;
  const STACCA = 0.3;            // senza chiamate per tanto, il nastro si stacca da chi lo lasciava

  const idx = (i, k) => i * punti + ((N[i].inizio + k) % punti);
  // quanto è lontano dalla camera un nastro (il suo ultimo punto)
  const lontananza = (i) => { if (!camera) return 0; const j = idx(i, N[i].n - 1); return Math.hypot(P[j * 3] - camera.position.x, P[j * 3 + 1] - camera.position.y, P[j * 3 + 2] - camera.position.z); };
  function nuovo(chi, stile, x, y, z) {
    // un posto libero; se non c'è, il nastro staccato più vecchio; poi la scia di nave (stesa sull'acqua) più lontana: le
    // navi di una flotta riempivano tutti i posti e fumo, detriti e getti ripartivano da zero a ogni fotogramma, senza
    // vedersi mai. Una scia piatta nuova toglie solo una scia piatta più lontana di lei, se no aspetta (-1)
    let libero = -1, staccato = -1, piatta = -1, altro = -1, vecchio = Infinity, vecchioA = Infinity;
    let lungi = stile.piatto && camera ? Math.hypot(x - camera.position.x, y - camera.position.y, z - camera.position.z) + 50 : -1;
    for (let i = 0; i < quanti; i++) {
      const r = N[i];
      if (r.libero) { libero = i; break; }
      if (r.staccato) { if (r.ultima < vecchio) { vecchio = r.ultima; staccato = i; } }
      else if (r.stile.piatto) { const l = lontananza(i); if (l > lungi) { lungi = l; piatta = i; } }
      else if (r.ultima < vecchioA) { vecchioA = r.ultima; altro = i; }
    }
    const scelto = libero >= 0 ? libero : staccato >= 0 ? staccato : piatta >= 0 ? piatta : stile.piatto ? -1 : altro;
    if (scelto < 0) return -1;
    const r = N[scelto];
    if (!r.libero && r.chi) mappa.delete(r.chi);
    Object.assign(r, { libero: false, chi, stile, inizio: 0, n: 0, ultima: ora, staccato: false, metri: 0, v: 0, tFermo: ora });
    mappa.set(chi, scelto);
    return scelto;
  }
  function metti(i, k, x, y, z, a, w) {
    const j = idx(i, k);
    P[j * 3] = x; P[j * 3 + 1] = y; P[j * 3 + 2] = z; T[j] = ora; A[j] = a; W[j] = w; S[j] = N[i].metri;
  }
  function aggiungi(i, x, y, z, a, w) {
    const r = N[i];
    if (r.n === punti) { r.inizio = (r.inizio + 1) % punti; r.n--; }   // pieno: la coda si accorcia
    metti(i, r.n++, x, y, z, a, w);
  }

  // chi: un oggetto che resta lo stesso finché lascia la scia; alfa 0-1: quanto è densa ora; largo: larghezza in più
  function segui(chi, x, y, z, stile, alfa = 1, largo = 1) {
    let i = mappa.get(chi);
    let r = i === undefined ? null : N[i];
    if (r && (r.libero || r.chi !== chi || r.staccato || r.stile !== stile || ora - r.ultima > STACCA)) { if (r.chi === chi && !r.libero) r.staccato = true; r = null; }
    if (r && r.n < 2) { r.staccato = true; r = null; }
    if (r) {   // un salto (partita nuova, teletrasporto): si riparte da qui
      const j = idx(i, r.n - 1), dx = x - P[j * 3], dy = y - P[j * 3 + 1], dz = z - P[j * 3 + 2];
      if (dx * dx + dy * dy + dz * dz > 120 * 120) { r.staccato = true; r = null; }
    }
    if (!r) {
      i = nuovo(chi, stile, x, y, z); if (i < 0) return;
      r = N[i];
      aggiungi(i, x, y, z, alfa, largo);   // la coda ferma
      aggiungi(i, x, y, z, alfa, largo);   // la testa che segue
      return;
    }
    const dtc = ora - r.ultima;
    r.ultima = ora;
    // la testa segue chi la lascia; quando è abbastanza lontana dal punto prima si ferma e ne nasce una nuova
    const jt = idx(i, r.n - 1), jp = idx(i, r.n - 2);
    const mossa = Math.hypot(x - P[jt * 3], y - P[jt * 3 + 1], z - P[jt * 3 + 2]);
    if (dtc > 0) r.v += (mossa / dtc - r.v) * 0.3;
    r.metri += mossa + (stile.vento && dtc > 0 ? stile.sale * dtc : 0);   // colonna ferma alla base: il rumore scorre lo stesso
    P[jt * 3] = x; P[jt * 3 + 1] = y; P[jt * 3 + 2] = z; T[jt] = ora; A[jt] = alfa; W[jt] = largo; S[jt] = r.metri;
    const dp = Math.hypot(x - P[jp * 3], y - P[jp * 3 + 1], z - P[jp * 3 + 2]);
    // il passo: quello dello stile, più lungo da lontano e quando si va così veloci che i punti non basterebbero
    const lontano = camera ? Math.hypot(x - camera.position.x, y - camera.position.y, z - camera.position.z) > 1500 ? 2.5 : 1 : 1;
    const passo = Math.max(stile.passo * lontano, r.v * stile.vita / (punti - 6));
    if (dp >= passo || ora - r.tFermo > (stile.vento ? 0.7 : 0.25)) { r.tFermo = ora; aggiungi(i, x, y, z, alfa, largo); }
  }

  const tmp = { t: new THREE.Vector3(), c: new THREE.Vector3(), s: new THREE.Vector3(), prima: new THREE.Vector3(), destra: new THREE.Vector3() };
  // perPixel: metri per pixel a un metro dalla camera (scena.js); niente: nessun minimo in pixel
  function aggiorna(dt, perPixel = 0) {
    ora += dt;
    if (scena.fog) mat.uniforms.nebbiaDens.value = scena.fog.density;
    const cp = camera ? camera.position : tmp.c.set(0, 0, 0);
    if (camera) tmp.destra.setFromMatrixColumn(camera.matrixWorld, 0);
    else tmp.destra.set(1, 0, 0);
    const Po = aPos.array, Co = aCol.array, Uo = aUv.array, Io = indici.array;
    let v = 0, ni = 0;
    vivi = 0;
    for (let i = 0; i < quanti; i++) {
      const r = N[i];
      if (r.libero) continue;
      if (!r.staccato && ora - r.ultima > STACCA) r.staccato = true;
      const st = r.stile;
      // il fumo sale piano; i punti morti escono dalla coda
      // colonna di fumo (st.vento: {x, z}): i punti salgono meno man mano che il fumo si raffredda, il vento li prende
      // piano (così la colonna si curva invece di restare una riga) e ondeggiano un poco
      if (st.vento && dt > 0) for (let k = 0; k < r.n - (r.staccato ? 0 : 1); k++) {
        const j = idx(i, k), eta = ora - T[j], preso = Math.min(1, eta / 6);
        P[j * 3] += (st.vento.x * preso + Math.sin(S[j] * 0.11 + eta * 0.7) * 0.6) * dt;
        P[j * 3 + 1] += st.sale * (1 - 0.6 * Math.min(1, eta / st.vita)) * dt;
        P[j * 3 + 2] += (st.vento.z * preso + Math.cos(S[j] * 0.08 + eta * 0.6) * 0.6) * dt;
      }
      if (!st.vento && st.sale && dt > 0) for (let k = 0; k < r.n - (r.staccato ? 0 : 1); k++) P[idx(i, k) * 3 + 1] += st.sale * dt;
      while (r.n && ora - T[idx(i, 0)] > st.vita) { r.inizio = (r.inizio + 1) % punti; r.n--; }
      if (r.n < 2) {   // finito: il posto torna libero
        r.libero = true; if (r.chi) mappa.delete(r.chi); r.chi = null; r.n = 0;
        continue;
      }
      vivi += r.n;
      const v0 = v;
      tmp.prima.copy(tmp.destra);
      for (let k = 0; k < r.n; k++) {
        // i getti d'acqua, larghi, guardano tre punti più in là: in cima all'arco non si ripiegano in schegge
        // le colonne, larghe, con una direzione sola (coda → testa): con quella di ogni tratto i lati si incrociavano e facevano
        // schegge scure
        const q = st.velo && !st.piatto ? 3 : 1;
        const j = idx(i, k), ja = idx(i, st.vento ? 0 : Math.max(0, k - q)), jb = idx(i, st.vento ? r.n - 1 : Math.min(r.n - 1, k + q));
        const x = P[j * 3], y = P[j * 3 + 1], z = P[j * 3 + 2];
        tmp.t.set(P[jb * 3] - P[ja * 3], P[jb * 3 + 1] - P[ja * 3 + 1], P[jb * 3 + 2] - P[ja * 3 + 2]);
        tmp.c.set(cp.x - x, cp.y - y, cp.z - z);
        const dc = tmp.c.length() || 1;
        // il lato del nastro: perpendicolare alla scia e alla vista. Guardando la scia di punta il prodotto è quasi
        // nullo: si tiene quello di prima (niente nastri che si girano di colpo né fiocchi a farfalla)
        const lt = tmp.t.length();
        if (st.piatto) {   // (43) stesa sull'acqua (scia delle navi): il lato è sempre orizzontale, da qualunque parte si guardi
          const lh = Math.hypot(tmp.t.x, tmp.t.z);
          if (lh > 1e-4) { tmp.s.set(-tmp.t.z / lh, 0, tmp.t.x / lh); tmp.prima.copy(tmp.s); } else tmp.s.copy(tmp.prima);
        } else {
        tmp.s.crossVectors(tmp.t, tmp.c);
        const ls = tmp.s.length();
        if (ls > 0.08 * lt * dc && lt > 1e-4) {
          tmp.s.multiplyScalar(1 / ls);
          if (tmp.s.dot(tmp.prima) < 0) tmp.s.negate();
          tmp.prima.copy(tmp.s);
        } else tmp.s.copy(tmp.prima);
        }
        const eta = Math.max(0, ora - T[j]), f = Math.min(1, eta / st.vita);
        let w = (st.r0 + (st.r1 - st.r0) * Math.sqrt(f)) * W[j];
        // opacità: nasce in un attimo, sfuma verso la coda; la coda e la testa del nastro si chiudono morbide
        let a = st.op * A[j] * Math.pow(1 - f, 1.4) * Math.min(1, eta * 14 + (k === r.n - 1 ? 0.15 : 0.35));
        if (k === 0) a = 0;
        if (perPixel > 0) {   // mai più sottile di un pixel e mezzo: da lontano più trasparente, invece
          const wMin = dc * perPixel * 0.75;
          if (w < wMin) { a *= Math.max(0.25, w / wMin); w = wMin; }
        }
        const cr = st.da.r + (st.a.r - st.da.r) * Math.min(1, f * 1.2);
        const cg = st.da.g + (st.a.g - st.da.g) * Math.min(1, f * 1.2);
        const cb = st.da.b + (st.a.b - st.da.b) * Math.min(1, f * 1.2);
        const u = S[j] / st.grana;
        for (let lato = -1; lato <= 1; lato += 2) {
          Po[v * 3] = x + tmp.s.x * w * lato; Po[v * 3 + 1] = y + tmp.s.y * w * lato; Po[v * 3 + 2] = z + tmp.s.z * w * lato;
          Co[v * 4] = cr; Co[v * 4 + 1] = cg; Co[v * 4 + 2] = cb; Co[v * 4 + 3] = a;
          Uo[v * 4] = u; Uo[v * 4 + 1] = lato; Uo[v * 4 + 2] = f; Uo[v * 4 + 3] = st.ruvido + (st.velo ? 2 : 0);
          v++;
        }
      }
      for (let k = 0; k < r.n - 1; k++) {
        const b = v0 + k * 2;
        Io[ni++] = b; Io[ni++] = b + 1; Io[ni++] = b + 2;
        Io[ni++] = b + 1; Io[ni++] = b + 3; Io[ni++] = b + 2;
      }
    }
    g.setDrawRange(0, ni);
    if (v) {
      aPos.clearUpdateRanges(); aPos.addUpdateRange(0, v * 3); aPos.needsUpdate = true;
      aCol.clearUpdateRanges(); aCol.addUpdateRange(0, v * 4); aCol.needsUpdate = true;
      aUv.clearUpdateRanges(); aUv.addUpdateRange(0, v * 4); aUv.needsUpdate = true;
      indici.clearUpdateRanges(); indici.addUpdateRange(0, ni); indici.needsUpdate = true;
    }
  }
  function svuota() {
    for (const r of N) { if (r.chi) mappa.delete(r.chi); r.libero = true; r.chi = null; r.n = 0; }
    g.setDrawRange(0, 0);
  }
  return { segui, aggiorna, svuota, quanti: () => vivi, mat, mesh };
}
