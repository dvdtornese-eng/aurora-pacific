// Aurora Squadron: Pacific 1942 — fuoco, fumo, scintille e detriti. Solo grafica: qui si usa Math liberamente.
//
// Tutto è fatto di «particelle»: quadrati sempre rivolti alla camera con una macchia morbida disegnata al volo (quattro
// varianti in una texture, girate a caso, così due sbuffi vicini non sono mai uguali). Due famiglie, ciascuna una sola
// chiamata di disegno:
//   fumo   sfuma sopra la scena (fumo nero, polvere, vapore, gli scoppi scuri della contraerea)
//   fuoco  si somma alla luce (palle di fuoco, lampi, scintille, braci): brilla anche contro il cielo chiaro
// Le particelle vivono in array fissi (niente oggetti nuovi a ogni fotogramma): quando sono finite, la nuova prende il
// posto della più vecchia. Da molto vicino svaniscono invece di coprire lo schermo.
//
// Davide (27/11): «le esplosioni a terra, viste da un aereo basso, sembrano esplosioni nucleari». Per questo il fuoco:
//   misure vere   il lampo di una bomba è largo una decina di metri e dura un decimo di secondo; la palla di fuoco
//                 sono pochi sbuffi piccoli; il colpo di mitragliatrice a terra è un filo di polvere e una scintilla
//   da lontano    oltre 300 m brilla sempre meno e vira all'arancio (da 800 m scende a 0,45 del bianco, sotto la luce
//                 normale: non accende il bagliore), e non
//                 diventa mai più piccolo di un paio di pixel (più trasparente, invece): un punto arancio, non un
//                 sole e nemmeno un puntino che sfarfalla
//   tetto         ogni sbuffo ha un massimo di luce, e il bagliore (grafica/schermo.js) non legge mai più di TETTO:
//                 tanti sbuffi uno sull'altro non fanno un sole
//   dettaglio     oltre 800 m solo il lampo e due sbuffi di fuoco (niente scintille né detriti); oltre 3 km il lampo
//                 e metà del fumo
//
// Ricette (usate da nemici3d.js e scena.js):
//   esplodi    un aereo o un mezzo che salta: lampo, palla di fuoco, scintille, detriti che volano lasciando una scia
//              di fumo, colonna di fumo nero che sale
//   colpo      un proiettile a segno: scintille, lampo piccolo, sbuffo di fumo (polvere se a terra; in mare un getto
//              d'acqua sottile, goccioline e una chiazza di schiuma)
//   scia       chi cade in fiamme: fiammata e fumo nero dietro
//   rogo       la colonna di fumo di un relitto o di un incendio
//   flak       lo scoppio della contraerea pesante
// (5/12) Fuoco e fumo di esplodi, colpo (non in mare), scia, rogo e flak usano le particelle a fotogrammi di
// grafica/fiamme.js: la palla di fuoco che diventa fumo, il fumo che si sfilaccia, le scintille allungate. Le regole di
// mestiere sono quelle della skill .claude/skills/effekseer-vfx-web: ogni scoppio ha un tempo (un lampo di due-tre
// fotogrammi, il corpo, le schegge, il fumo che resta e dura molto più del fuoco), colori da foto vera, poche
// particelle grandi e ricche invece di tante macchie uguali (sul telefono il costo vero è l'area ridisegnata).
// L'acqua (schiuma, prua, colonna, tuffo, colpo in mare) resta sulle particelle di qui.

import * as THREE from 'three';
import { glslAria, UNIFORMI_ATM } from './atmosfera.js';
import { creaFiamme, TIPI } from './fiamme.js';
import { creaNastri } from './nastri.js';

// quattro macchie morbide in una texture 2 × 2; `fuoco`: più fitte e con il nucleo pieno
function atlante(fuoco) {
  const L = 128, cv = document.createElement('canvas'); cv.width = cv.height = L * 2;
  const g = cv.getContext('2d');
  for (let v = 0; v < 4; v++) {
    const ox = (v % 2) * L, oy = Math.floor(v / 2) * L, c = L / 2;
    g.save(); g.beginPath(); g.rect(ox, oy, L, L); g.clip();
    const n = fuoco ? 16 : 9;
    for (let i = 0; i < n; i++) {
      const a = Math.random() * 6.283, d = Math.random() * (fuoco ? 22 : 26);
      const x = ox + c + Math.cos(a) * d, y = oy + c + Math.sin(a) * d, r = (fuoco ? 14 : 20) + Math.random() * (fuoco ? 22 : 24);
      const gr = g.createRadialGradient(x, y, 0, x, y, r);
      if (fuoco) { gr.addColorStop(0, 'rgba(255,255,255,0.55)'); gr.addColorStop(0.5, 'rgba(255,255,255,0.22)'); gr.addColorStop(1, 'rgba(255,255,255,0)'); }
      else { gr.addColorStop(0, 'rgba(255,255,255,0.55)'); gr.addColorStop(0.55, 'rgba(255,255,255,0.28)'); gr.addColorStop(1, 'rgba(255,255,255,0)'); }
      g.fillStyle = gr; g.fillRect(ox, oy, L, L);
    }
    if (fuoco) {   // nucleo caldo
      const gr = g.createRadialGradient(ox + c, oy + c, 0, ox + c, oy + c, 26);
      gr.addColorStop(0, 'rgba(255,255,255,0.7)'); gr.addColorStop(1, 'rgba(255,255,255,0)');
      g.fillStyle = gr; g.fillRect(ox, oy, L, L);
    }
    g.restore();
  }
  const t = new THREE.CanvasTexture(cv);
  return t;
}

// quanto brilla il fuoco con la distanza dalla camera: pieno fino a LUCE.vicino (300 m), poi cala fino a LUCE.lontano
// (800 m), da dove resta LUCE.lumeLontano (0,45: sotto 1, così anche qualche sbuffo sommato resta sotto la soglia del
// bagliore). LUCE.tettoSbuffo: il massimo di luce di un solo sbuffo (la somma di tanti la ferma il tetto del bagliore,
// in grafica/schermo.js). LUCE.punto: il raggio minimo in pixel di uno sbuffo di fuoco lontano
const LUCE = { vicino: 300, lontano: 800, lumeLontano: 0.45, tettoSbuffo: 2.5, punto: 1.5 };

// un insieme di particelle (una chiamata di disegno)
function creaParticelle(scena, max, additivo, ordine, soleDir, lume) {
  const quad = new THREE.PlaneGeometry(2, 2);
  const g = new THREE.InstancedBufferGeometry();
  g.setIndex(quad.index); g.setAttribute('position', quad.attributes.position); g.setAttribute('uv', quad.attributes.uv);
  const aCentro = new THREE.InstancedBufferAttribute(new Float32Array(max * 4), 4);     // x, y, z, raggio
  const aColore = new THREE.InstancedBufferAttribute(new Float32Array(max * 4), 4);     // r, g, b, opacità
  const aGiro = new THREE.InstancedBufferAttribute(new Float32Array(max * 2), 2);       // angolo, variante
  for (const a of [aCentro, aColore, aGiro]) a.setUsage(THREE.DynamicDrawUsage);
  g.setAttribute('centro', aCentro); g.setAttribute('colore', aColore); g.setAttribute('giro', aGiro);
  g.instanceCount = 0;
  const mat = new THREE.ShaderMaterial({
    uniforms: { mappa: { value: atlante(additivo) }, nebbiaCol: { value: scena.fog.color }, nebbiaDens: { value: scena.fog.density }, ...UNIFORMI_ATM,
      soleDir: { value: soleDir }, lume: { value: lume },
      // solo per il fuoco: luce con la distanza, tetto di uno sbuffo, metri per pixel a un metro (da scena.js)
      lumeVicino: { value: LUCE.vicino }, lumeLontano: { value: LUCE.lontano }, lumeFar: { value: LUCE.lumeLontano },
      tetto: { value: LUCE.tettoSbuffo }, pxM: { value: 0.0016 } },
    vertexShader: `
      attribute vec4 centro; attribute vec4 colore; attribute vec2 giro;
      uniform vec3 soleDir; uniform float lume, lumeVicino, lumeLontano, lumeFar, pxM;
      varying vec2 vUv; varying vec4 vCol; varying float vDist, vSole, vLume; varying vec3 vFoschia, vFoschiaCol;
      uniform vec3 nebbiaCol; uniform float nebbiaDens;
      ${glslAria('nebbiaCol', 'nebbiaDens')}
      void main() {
        vec3 dx = vec3(viewMatrix[0][0], viewMatrix[1][0], viewMatrix[2][0]);
        vec3 dy = vec3(viewMatrix[0][1], viewMatrix[1][1], viewMatrix[2][1]);
        float c = cos(giro.x), s = sin(giro.x);
        vec2 p = vec2(position.x * c - position.y * s, position.x * s + position.y * c);
        vec3 bordo = dx * p.x + dy * p.y;
        float r = centro.w;
        vCol = colore; vLume = lume;
        ${additivo ? `// (27/11) fuoco lontano: meno luce e più arancio (distanza vera, non la profondità: girando la camera
        // non cambia); mai più piccolo di PUNTO pixel, più trasparente quanto più è stato allargato
        float dc = distance(centro.xyz, cameraPosition);
        float k = 1.0 - smoothstep(lumeVicino, lumeLontano, dc);
        vLume = mix(lumeFar, lume, k);
        vCol.rgb = mix(colore.rgb, vec3(1.0, 0.35, 0.06), (1.0 - k) * 0.7);
        float rMin = dc * pxM * ${LUCE.punto.toFixed(2)};
        if (r < rMin) { vCol.a *= max(0.3, r * r / (rMin * rMin)); r = rMin; }` : ''}
        vec4 mv = viewMatrix * vec4(centro.xyz + bordo * r, 1.0);
        // (26/11) volume finto: il lato dello sbuffo verso il sole è più chiaro, quello opposto più scuro
        vSole = dot(normalize(bordo), soleDir);
        float v = giro.y;
        vUv = (uv + vec2(mod(v, 2.0), floor(v / 2.0))) * 0.5;
        vDist = -mv.z;
        // la foschia di grafica/atmosfera.js, come isole e navi: ai vertici (su uno sbuffo non cambia)
        vec3 rel = mv.xyz * mat3(viewMatrix);
        vFoschia = atmQuanta(rel, 1.0); vFoschiaCol = atmColore(rel / max(length(rel), 0.001));
        vCol.a *= smoothstep(0.8, 1.6 + centro.w * 0.7, vDist);
        gl_Position = projectionMatrix * mv;
      }`,
    fragmentShader: `
      uniform sampler2D mappa; uniform float lume, tetto;
      varying vec2 vUv; varying vec4 vCol; varying float vDist, vSole, vLume; varying vec3 vFoschia, vFoschiaCol;
      void main() {
        float a = texture2D(mappa, vUv).a * vCol.a;
        if (a < 0.004) discard;
        vec3 f = vFoschia;
        // fuoco: sopra il bianco (lume), così con la post-produzione accende il bagliore. Senza post-produzione gli sbuffi
        // si sommano già codificati per lo schermo (sRGB), dove l'arancio ha molto verde e la somma va al giallo-bianco;
        // con la post-produzione si sommano a luce lineare, dove l'arancio è quasi solo rosso: la radice gli rende il
        // verde, se no la palla di fuoco resta rossa. vLume: lume da vicino, meno da lontano; tetto: il massimo di uno
        // sbuffo. Fumo: luce e ombra del sole
        ${additivo ? 'vec3 c = lume > 1.0 ? pow(vCol.rgb, vec3(0.5)) : vCol.rgb;\n        gl_FragColor = vec4(min(c * vLume * a * (1.0 - f), vec3(tetto)), 1.0);'
          : 'vec3 c = vCol.rgb * (0.82 + 0.3 * clamp(vSole * 0.5 + 0.5, 0.0, 1.0));\n        gl_FragColor = vec4(mix(c, vFoschiaCol, f), a);'}
        #include <colorspace_fragment>
      }`,
    transparent: true, depthWrite: false,
    blending: additivo ? THREE.CustomBlending : THREE.NormalBlending,
    ...(additivo ? { blendSrc: THREE.OneFactor, blendDst: THREE.OneFactor, blendEquation: THREE.AddEquation } : {}),
  });
  const mesh = new THREE.Mesh(g, mat);
  mesh.frustumCulled = false; mesh.renderOrder = ordine;
  scena.add(mesh);

  // stato delle particelle, a colonne
  const P = new Float32Array(max * 3), V = new Float32Array(max * 3);
  const C0 = new Float32Array(max * 3), C1 = new Float32Array(max * 3);
  const R = new Float32Array(max * 2), T = new Float32Array(max * 4);   // r0 r1 · t vita ritardo opacità
  const F = new Float32Array(max * 4);                                    // gravità, attrito, angolo, giro/s
  const VAR = new Uint8Array(max);
  let n = 0, prossimo = 0;
  // da: colore iniziale, a: finale (THREE.Color); grav: m/s² verso il basso (negativa = sale); attrito: 1/s
  function lancia(x, y, z, vx, vy, vz, r0, r1, vita, da, a, op = 1, grav = 0, attrito = 0, ritardo = 0) {
    let i;
    if (n < max) i = n++;
    else { i = prossimo; prossimo = (prossimo + 1) % max; }
    P[i * 3] = x; P[i * 3 + 1] = y; P[i * 3 + 2] = z;
    V[i * 3] = vx; V[i * 3 + 1] = vy; V[i * 3 + 2] = vz;
    C0[i * 3] = da.r; C0[i * 3 + 1] = da.g; C0[i * 3 + 2] = da.b;
    C1[i * 3] = a.r; C1[i * 3 + 1] = a.g; C1[i * 3 + 2] = a.b;
    R[i * 2] = r0; R[i * 2 + 1] = r1;
    T[i * 4] = 0; T[i * 4 + 1] = vita; T[i * 4 + 2] = ritardo; T[i * 4 + 3] = op;
    F[i * 4] = grav; F[i * 4 + 1] = attrito; F[i * 4 + 2] = Math.random() * 6.283; F[i * 4 + 3] = (Math.random() - 0.5) * 1.2;
    VAR[i] = (Math.random() * 4) | 0;
  }
  // toglie la particella i (l'ultima prende il suo posto)
  function togli(i) {
    const j = --n;
    if (i === j) return;
    P.copyWithin(i * 3, j * 3, j * 3 + 3); V.copyWithin(i * 3, j * 3, j * 3 + 3);
    C0.copyWithin(i * 3, j * 3, j * 3 + 3); C1.copyWithin(i * 3, j * 3, j * 3 + 3);
    R.copyWithin(i * 2, j * 2, j * 2 + 2); T.copyWithin(i * 4, j * 4, j * 4 + 4); F.copyWithin(i * 4, j * 4, j * 4 + 4);
    VAR[i] = VAR[j];
  }
  function aggiorna(dt) {
    const Ce = aCentro.array, Ko = aColore.array, Gi = aGiro.array;
    let m = 0;
    for (let i = n - 1; i >= 0; i--) {
      T[i * 4] += dt;
      const t = T[i * 4] - T[i * 4 + 2], vita = T[i * 4 + 1];
      if (t > vita) { togli(i); continue; }
      if (t < 0) continue;                       // non ancora nata (ritardo)
      const att = Math.exp(-F[i * 4 + 1] * dt);
      V[i * 3] *= att; V[i * 3 + 1] = V[i * 3 + 1] * att - F[i * 4] * dt; V[i * 3 + 2] *= att;
      const kv = 0.5 + Math.min(1, P[i * 3 + 1] / 150) * 0.5;   // in alto il vento è più forte che sul mare
      P[i * 3] += (V[i * 3] + VENTO_ARIA.x * kv) * dt; P[i * 3 + 1] += V[i * 3 + 1] * dt; P[i * 3 + 2] += (V[i * 3 + 2] + VENTO_ARIA.z * kv) * dt;
      F[i * 4 + 2] += F[i * 4 + 3] * dt;
      const f = t / vita, cf = Math.min(1, f * 3);
      Ce[m * 4] = P[i * 3]; Ce[m * 4 + 1] = P[i * 3 + 1]; Ce[m * 4 + 2] = P[i * 3 + 2];
      Ce[m * 4 + 3] = R[i * 2] + (R[i * 2 + 1] - R[i * 2]) * Math.sqrt(f);
      Ko[m * 4] = C0[i * 3] + (C1[i * 3] - C0[i * 3]) * cf;
      Ko[m * 4 + 1] = C0[i * 3 + 1] + (C1[i * 3 + 1] - C0[i * 3 + 1]) * cf;
      Ko[m * 4 + 2] = C0[i * 3 + 2] + (C1[i * 3 + 2] - C0[i * 3 + 2]) * cf;
      Ko[m * 4 + 3] = T[i * 4 + 3] * (1 - f) * Math.min(1, t * 18);
      Gi[m * 2] = F[i * 4 + 2]; Gi[m * 2 + 1] = VAR[i];
      m++;
    }
    g.instanceCount = m;
    aCentro.needsUpdate = true; aColore.needsUpdate = true; aGiro.needsUpdate = true;
  }
  return { lancia, aggiorna, svuota: () => { n = 0; g.instanceCount = 0; }, quanti: () => n, max, mat };
}

// tavolozza (si crea una volta: niente colori letti da stringhe a ogni particella)
const K = s => new THREE.Color(s);
const COL = {
  bianco: K('#fffbe8'), giallo: K('#ffd060'), arancio: K('#ff7a1e'), rosso: K('#b8300c'), brace: K('#ff5a10'), spento: K('#2a0a02'),
  nero: K('#1d1b1a'), fumoScuro: K('#2e2b29'), fumoGrigio: K('#6f6c68'), fumoChiaro: K('#b9b8b4'),
  polvere: K('#a8956f'), polvereChiara: K('#cfc0a0'), spruzzo: K('#eef6f7'), schiuma: K('#cfe2e6'),
  // (15/12, giro 3: «flak nero col cuore rosso») più nero di prima (#2a2622 / #4a4540)
  flak: K('#1c1a19'), flakChiaro: K('#3a3633'),
  // (10/12, giro 5) solo nel trailer: la nube un po' più chiara, che col sole si legge come una nube e non come un buco
  flakCinema: K('#3a342e'), flakCinemaChiaro: K('#81796f'),
  // (5/12) per grafica/fiamme.js, dalle foto: fuliggine, fumo, polvere (niente rosa, niente nero puro)
  // (16/12) la palla di fuoco breve di uno Zero abbattuto: color sabbia, non arancio
  sabbia: K('#e0c288'), sabbiaScura: K('#9c7e4e'),
  fuliggine: K('#26201d'), fumoMedio: K('#4a443f'), fumoVecchio: K('#6e6862'), condensa: K('#f2f6f8'), bolle: K('#e2f7ea'), bolleVecchie: K('#a9ddc9'), terra: K('#8a7a64'), terraChiara: K('#ad9f88'),
};
const caso = (a, b) => a + Math.random() * (b - a);
const intorno = r => (Math.random() - 0.5) * 2 * r;

// soleDir: verso il sole (lo stesso vettore che muove il meteo); lume: vedi splendore() in grafica/schermo.js;
// camera: per la distanza degli scoppi (da lontano meno particelle)
// (regole 56) il vento sull'aria: scena.js lo imposta a ogni fotogramma (m/s, x e z del mondo); il fumo ne è portato, di più in
// alto. Col vento della simulazione (`partita.vento`, quando c'è) o, senza, con gli alisei; nel trailer resta 0 (le sue riprese
// hanno già il loro fumo piegato: VENTO_FUMO di rogoCinema)
export const VENTO_ARIA = { x: 0, z: 0 };
export function creaEffetti(scena, q, soleDir = new THREE.Vector3(0, 1, 0), lume = 1, camera = null) {
  const tanti = q.ombre >= 2048 ? 1 : q.piante > 1000 ? 0.75 : 0.5;     // meno particelle sui telefoni deboli
  const fumo = creaParticelle(scena, Math.round(1100 * tanti), false, 3, soleDir, lume);
  const fuoco = creaParticelle(scena, Math.round(700 * tanti), true, 4, soleDir, lume);
  // (5/12) fuoco e fumo a fotogrammi (grafica/fiamme.js): una particella vale una coppia fuoco + fumo di prima
  const fiamme = creaFiamme(scena, { max: Math.round(900 * tanti), soleDir, lume, camera });
  const { lancia } = fiamme;
  // (16/12) le scie continue (grafica/nastri.js): condensa, fumo di chi è colpito o cade, razzi, detriti, gomme
  const nastri = creaNastri(scena, { quanti: Math.round(64 * tanti), punti: 112, camera });
  const VENTO_COLONNA = { x: 0, z: 0 };   // il vento che piega le colonne di fumo (lo decide aggiornaColonne)
  // gli stili dei nastri (vedi nastri.js): raggio, vita, opacità, colori, quanto salgono, passo, quanto si sfilacciano
  const STILI = {
    // il filo di vapore all'estremità dell'ala: sottilissimo alla nascita, si apre in una fascia morbida e svanisce
    condensa: { r0: 0.08, r1: 0.95, vita: 2.2, op: 0.66, da: COL.condensa, a: COL.fumoChiaro, sale: 0, passo: 2, ruvido: 0.5, grana: 6 },
    // (16/12) le scie di condensa ad alta quota: un nastro bianco lungo, sottile alla nascita, che si apre piano e dura quasi
    // venti secondi (bombardieri in quota): dietro un aereo veloce sono quasi due chilometri
    altaQuota: { r0: 0.7, r1: 3, vita: 20, op: 0.7, da: COL.condensa, a: COL.fumoChiaro, sale: 0.15, passo: 6, ruvido: 0.5, grana: 16 },
    // chi è colpito e vola ancora: un filo grigio che si apre; più danno, più scuro (fumataScura)
    fumata: { r0: 0.7, r1: 4.2, vita: 2.4, op: 0.55, da: COL.fumoGrigio, a: COL.fumoChiaro, sale: 1, passo: 2.5, ruvido: 0.7, grana: 7 },
    fumataScura: { r0: 0.9, r1: 5.5, vita: 3.6, op: 0.7, da: COL.fumoScuro, a: COL.fumoGrigio, sale: 1, passo: 2.5, ruvido: 0.7, grana: 8 },
    // chi cade in fiamme: la colonna di fumo nero dietro la fiammata, larga e lunga
    scia: { r0: 1.4, r1: 8.5, vita: 4.2, op: 0.85, da: COL.fuliggine, a: COL.fumoMedio, sale: 0.5, passo: 3, ruvido: 0.75, grana: 11 },
    // la colonna di chi precipita (17/12): più grossa, piena e lunga della `scia` (che serve anche a periscopi e navi)
    caduta: { r0: 1.8, r1: 12, vita: 5.5, op: 0.95, da: COL.nero, a: COL.fumoMedio, sale: 0.5, passo: 3, ruvido: 0.75, grana: 11 },
    // (16/12) la colonna di un incendio a terra o di un relitto: scura e stretta alla base, sale, si allarga e si piega col vento
    // (17/12: più trasparente e meno nera, con sopra gli sbuffi illuminati di aggiornaColonne)
    colonna: { r0: 2.2, r1: 15, vita: 20, op: 0.55, da: COL.fumoScuro, a: COL.fumoVecchio, sale: 6.5, passo: 5, ruvido: 0.65, grana: 16, vento: VENTO_COLONNA },
    // i detriti che volano via da uno scoppio: fili di fumo scuro
    detrito: { r0: 0.45, r1: 2.6, vita: 1.6, op: 0.7, da: COL.fuliggine, a: COL.fumoMedio, sale: 0.4, passo: 1, ruvido: 0.6, grana: 4 },
    // il razzo: un filo di fumo grigio-chiaro, stretto e breve (18/12, collaudo: «scie bianche dei razzi troppo vistose»: era un nastro
    // bianco di 4,8 m che restava 2,6 s con opacità 0,8; ora 2,6 m, 1,7 s, opacità 0,62 e grigio, non bianco di condensa)
    razzo: { r0: 0.2, r1: 1.3, vita: 1.7, op: 0.62, da: COL.fumoChiaro, a: COL.fumoGrigio, sale: 0.2, passo: 1.5, ruvido: 0.45, grana: 6 },
    // (42) la scia di un siluro in acqua: bolle bianco-verdi, sottile e continua, piatta sull'acqua, che si allarga piano
    siluro: { r0: 0.55, r1: 3.6, vita: 14, op: 0.85, da: COL.bolle, a: COL.bolleVecchie, sale: 0, passo: 3, ruvido: 0.7, grana: 3.5, piatto: true },
    // (43) le navi: la scia di poppa, un nastro piatto e largo steso sull'acqua che si allarga e svanisce in mezzo minuto;
    // i bracci dell'onda di prua, due fili più stretti che partono dagli spigoli della prua e si aprono
    scieNave: { r0: 2.5, r1: 9, vita: 34, op: 0.5, da: COL.condensa, a: COL.schiuma, sale: 0, passo: 7, ruvido: 0.7, grana: 18, piatto: true },
    scieProra: { r0: 0.8, r1: 4.5, vita: 12, op: 0.6, da: COL.condensa, a: COL.schiuma, sale: 0, passo: 4, ruvido: 0.5, grana: 9, piatto: true },
    // le gomme che strisciano sulla pista: un nastro basso di fumo chiaro che si allarga
    gomma: { r0: 0.3, r1: 2.6, vita: 1.8, op: 0.55, da: COL.fumoChiaro, a: COL.fumoGrigio, sale: 0.5, passo: 0.6, ruvido: 0.55, grana: 3 },
  };
  // forma corta per chi è fuori da qui (ordigni.js, rullaggio.js, nemici3d.js): nome dello stile invece dell'oggetto
  const nastro = (chi, x, y, z, nome, alfa = 1, largo = 1) => nastri.segui(chi, x, y, z, STILI[nome], alfa, largo);
  // detriti che volano via lasciando una scia (pochi: si muovono qui, la scia sono particelle di fiamme)
  const detriti = [];
  // (16/12) l'acqua alzata dagli scoppi e dai colpi: getti a nastro (non puntini). Un getto è la traiettoria di una
  // goccia grossa: sale, ricade, e il suo nastro bianco disegna l'arco; sulla superficie si ferma e svanisce. Un
  // insieme di nastri a parte (una chiamata di disegno in più, solo quando c'è acqua alzata; punti corti) per non rubare i
  // posti ai fumi. Sui telefoni resta a tre quarti dei posti: sotto, una colonna intera non c'entra e la cortina non nasce
  const tantiAcqua = Math.max(tanti, 0.75);
  const nastriAcqua = creaNastri(scena, { quanti: Math.round(72 * tantiAcqua), punti: 26, camera });
  const MAX_GETTI = Math.round(60 * tantiAcqua);
  const STILE_GETTO = { r0: 0.35, r1: 1.6, vita: 1.9, op: 0.85, da: COL.spruzzo, a: COL.schiuma, sale: 0, passo: 1.6, ruvido: 0.9, grana: 2.5, velo: true };
  const PESO = 16;   // l'acqua ricade svelta, come gli altri spruzzi: con 9,8 gli archi durano troppo e si vedono solo le salite
  // la ricaduta: tre anelli di schiuma piatti, uno sopra l'altro, disegnati quando i getti tornano giù; invecchiando si
  // allargano (r0 → r1, ognuno col suo passo) e si fondono in un velo sfilacciato. Uno per getto lasciava tavolette separate
  const STILE_CORTINA = { r0: 3.5, r1: 11, vita: 3.6, op: 0.38, da: COL.spruzzo, a: COL.schiuma, sale: 0, passo: 1.2, ruvido: 1, grana: 3.5, piatto: true, velo: true };
  const STILE_CORTINA_LARGA = { ...STILE_CORTINA, r0: 2.5, r1: 16, vita: 4.6, op: 0.3, grana: 5.5 };
  // (16/12) la nuvola nera della contraerea che si sfilaccia: pochi nastri scuri che partono dal centro dello scoppio,
  // rallentano e salgono, aprendosi in bave di fumo (sopra la nuvola a fotogrammi, che resta il corpo)
  const STILE_SFILACCIO = { r0: 0.5, r1: 2.4, vita: 2.6, op: 0.62, da: COL.fuliggine, a: COL.fumoMedio, sale: 1.1, passo: 1.2, ruvido: 1, grana: 3.5, velo: true };
  const getti = [], cortine = [], sfilacci = [];
  // un getto da (x, z) sul mare con velocità (vx, vy, vz); l: larghezza (1 = un colpo di mitragliatrice)
  function filoAcqua(x, z, vx, vy, vz, l = 1, st = null) {
    if (getti.length > MAX_GETTI) return;
    getti.push({ x, y: 0.3, z, vx, vy, vz, l, st, t: 0, vita: Math.max(0.6, 2 * vy / PESO) + 0.5, fine: false });
  }
  function cortina(x, z, g) {
    if (cortine.length > 8) return;
    // mezza larghezza sempre minore del raggio: se no la striscia si ripiega su sé stessa e fa schegge
    cortine.push({ x, z, r: 6 * g, l: 0.42 * g, fra: 0.7, st: STILE_CORTINA }, { x, z, r: 11 * g, l: 0.52 * g, fra: 1.3, st: STILE_CORTINA_LARGA },
      { x, z, r: 17 * g, l: 0.75 * g, fra: 2, st: STILE_CORTINA });
  }
  // (16/12) un siluro nella fiancata: una colonna stretta e alta (40-60 m) di getti che restano pieni fino a terra, la base che si
  // apre e la cortina di schiuma che ricade
  const STILE_ALTO = { ...STILE_GETTO, r0: 0.8, r1: 2.6, vita: 3.4, op: 0.9, passo: 3 };
  function siluro(x, z) {
    getti.length = Math.min(getti.length, 30);   // il posto per la colonna c'è sempre
    for (let k = 0; k < 18; k++) { const a = k * 2.4, v = caso(0.5, 4);
      filoAcqua(x + Math.cos(a) * v, z + Math.sin(a) * v, Math.cos(a) * v, caso(28, 45), Math.sin(a) * v, 2.4, STILE_ALTO); }
    for (let k = 0; k < 10; k++) { const a = k * 0.63, v = caso(9, 16); filoAcqua(x, z, Math.cos(a) * v, caso(7, 15), Math.sin(a) * v, 1.8); }
    cortina(x, z, 1.4);
  }
  // metri dalla camera (0 se non c'è: tutto pieno)
  const distanza = (x, y, z) => camera ? Math.hypot(x - camera.position.x, y - camera.position.y, z - camera.position.z) : 0;
  // oltre DETTAGLIO_FINO niente scintille né detriti, oltre FUMO_PIENO_FINO solo lampo e fumo
  const DETTAGLIO_FINO = 800, FUMO_PIENO_FINO = 3000;
  // (12/12, W4a) Effekseer vero (grafica/fx/effekseer.js, lo collega scena.js in api.fx): se è pronto e lo scoppio è
  // abbastanza vicino, lampo, fuoco e scintille li fa lui e qui restano il fumo che dura, i detriti e la polvere (vedi
  // grafica/fx/catalogo.js). null: lo fa fiamme.js come prima (lontano, in bassa, motore non arrivato, troppi insieme).
  // g: grandezza (lo spazio cresce come g, il tempo rallenta come g^0,25: uno scoppio grande non sembra un modellino)
  const conFx = (nome, x, y, z, d, g = 1) =>
    api.fx && api.fx.vicino(d) ? api.fx.suona(nome, x, y, z, { d, scala: g, velocita: g > 1 ? g ** -0.25 : 1 }) : null;

  // ---- le parti di uno scoppio (5/12). Ogni ricetta qui sotto le mette insieme ----
  // il lampo: due-tre fotogrammi di bianco (il «contatto»), poi solo il resto. r: raggio finale
  const lampo = (x, y, z, r, vita = 0.09, calore = 1.25) =>
    lancia(x, y, z, 0, 0, 0, { tipo: TIPI.lampo, r0: r * 0.5, r1: r, crescita: 3, vita, calore, freddo: 3, erosione: 0, giro: 0 });
  // scintille e schegge: punti caldi allungati nella direzione della corsa (righe, non pallini), che cadono
  function scintille(x, y, z, quante, v0, v1, vita0 = 0.35, vita1 = 0.8, grav = 14) {
    for (let k = 0; k < quante; k++) {
      const a = Math.random() * 6.283, e = caso(-0.35, 1), v = caso(v0, v1), o = 1 - Math.abs(e) * 0.5;
      lancia(x, y, z, Math.cos(a) * v * o, e * v, Math.sin(a) * v * o, { tipo: TIPI.punto, r0: caso(0.14, 0.22), r1: 0.06, crescita: 1,
        vita: caso(vita0, vita1), calore: 1.25, freddo: 1.7, erosione: 0, grav, attrito: 1.3, allunga: 0.045, giro: 0 });
    }
  }
  // fumo che resta: sbuffi a cavolfiore che salgono, si allargano piano, si schiariscono e si sfilacciano
  function sbuffi(x, y, z, quanti, g, { da = COL.fuliggine, a = COL.fumoVecchio, r0 = 5, r1 = 15, vita0 = 5, vita1 = 8, giro = 4, op = 0.85, sale = 3.5, ritardo = 0.4 } = {}) {
    for (let k = 0; k < quanti; k++) {
      lancia(x + intorno(giro * g), y + caso(0, giro) * g, z + intorno(giro * g), intorno(2), caso(sale * 0.6, sale * 1.4), intorno(2), {
        tipo: TIPI.fumo, r0: r0 * g, r1: caso(r1 * 0.85, r1 * 1.15) * g, crescita: 2.2, vita: caso(vita0, vita1), tinta: da, tinta2: a,
        op, erosione: 0.65, grav: -0.25, attrito: 0.5, ritardo: caso(0.1, ritardo) });
    }
  }

  // (16/12) il vapore della catapulta: sbuffi bianchi bassi che si allargano e si sfilacciano in un secondo e mezzo (g: grandezza)
  function vapore(x, y, z, g = 1) {
    sbuffi(x, y, z, 3, g, { da: COL.fumoChiaro, a: COL.bianco, r0: 1.1, r1: 5.5, vita0: 1.2, vita1: 2.2, giro: 0.6, op: 0.65, sale: 1.6, ritardo: 0.05 });
  }

  // un aereo o un mezzo che salta. g: grandezza (1 = un caccia, 1.8 = una bomba), aTerra: polvere alla base.
  // (27/11) misure vere: il lampo arriva a 7-13 m (non cresce con g oltre il doppio) e dura un decimo di secondo; la
  // palla di fuoco sono pochi sbuffi di qualche metro; il fumo (che non brilla) porta la grandezza.
  // (5/12) il tempo dello scoppio: lampo bianco (3 fotogrammi) → palla di fuoco che si gonfia in fretta e rallenta
  // (5-7 particelle di fuoco che si raffreddano in fuliggine e salgono) → scintille e detriti con la scia → il fumo che
  // resta, che nasce un po' dopo e dura 5-8 secondi. A terra una corona di terra e la polvere che corre di lato
  // sabbia (16/12): uno Zero abbattuto in aria: la palla di fuoco è una vampata color sabbia di 0,15-0,3 s (non i 2-3 s
  // arancio di prima); lampo, scintille, detriti e fumo che resta sono quelli di sempre
  function esplodi(x, y, z, g = 1, aTerra = false, sabbia = false) {
    const d = distanza(x, y, z), gl = Math.min(g, 2);
    luceScoppio(d, 0.55 * gl);
    if (!api.cinema) caldo(x, y, z, 9 * gl, 2.5);   // l'aria che trema sopra lo scoppio (schermo.calore)
    // (13/12) a terra lo scoppio di Effekseer parte qualche metro più su: i suoi sbuffi sono quadrati rivolti alla camera e,
    // nati al suolo, il terreno ne tagliava la metà bassa con una riga dritta
    const efk = sabbia ? null : conFx('scoppio', x, aTerra ? y + 2.5 * gl : y, z, d, g);   // lampo, palla di fuoco, fuliggine, onda e scintille
    if (!efk) lampo(x, y, z, 12 + 5 * gl, 0.09, 1.4);   // il quadrato è più grande di quello che si vede: il nucleo ne prende metà
    // (17/12) a terra (fuori dal trailer) il lampo è più forte e sempre breve, la palla di fuoco più bassa e corta
    const suolo = aTerra && !api.cinema;
    if (suolo && g >= 1.25) lampo(x, y + 3 * gl, z, 18 * gl, 0.12, 1.8);
    if (sabbia) for (let k = 0; k < (d > FUMO_PIENO_FINO ? 1 : 3); k++) {   // la vampata: pochi sbuffi sabbia che si gonfiano e svaniscono
      lancia(x + intorno(1 * g), y + intorno(0.8 * g), z + intorno(1 * g), intorno(6), intorno(4), intorno(6), {
        tipo: TIPI.fumo, r0: 2.2 * g, r1: caso(6, 7.5) * g, crescita: 3, vita: caso(0.15, 0.3), tinta: COL.sabbia, tinta2: COL.sabbiaScura,
        op: 0.95, erosione: 0.5, grav: 0, attrito: 3 });
    }
    const nf = efk || sabbia ? 0 : d > FUMO_PIENO_FINO ? 1 : d > DETTAGLIO_FINO ? 3 : Math.round(4 + 2 * g);
    for (let k = 0; k < nf; k++) {                                                                      // palla di fuoco
      const a = Math.random() * 6.283, v = caso(5, 11) * Math.sqrt(g);
      lancia(x + intorno(1.2 * g), y + intorno(1 * g), z + intorno(1.2 * g), Math.cos(a) * v, caso(1, 6) * Math.sqrt(g), Math.sin(a) * v, {
        tipo: TIPI.fuoco, r0: 2.2 * g, r1: caso(6, 7.5) * g * (suolo ? 0.8 : 1), crescita: 3, vita: caso(2.2, 3.2) * (suolo ? 0.6 : 1), calore: caso(1.1, 1.25), freddo: caso(0.2, 0.3),
        tinta: COL.fuliggine, tinta2: COL.fumoMedio, erosione: 0.75, grav: -2.5, attrito: 3.2, ritardo: caso(0, 0.05) });
    }
    if (d <= DETTAGLIO_FINO) {
      if (!efk) scintille(x, y, z, Math.round(8 + 4 * g), 22, 55);
      const nd = Math.round(4 * g);   // (15/12, giro 3) quattro per un caccia, prima tre
      for (let k = 0; k < nd && detriti.length < 30; k++) {                                            // detriti con la scia
        const a = Math.random() * 6.283, v = caso(18, 38);
        // a terra salgono, ricadono e si fermano dove toccano
        detriti.push({ x, y, z, vx: Math.cos(a) * v, vy: caso(8, 28) + (suolo ? 6 : 0), vz: Math.sin(a) * v, t: 0, vita: suolo ? caso(3, 5) : caso(1.1, 2), resto: 0, y0: suolo ? y - 2.5 : -1e9 });
      }
    }
    // (17/12, «fuoco a strati come nel riferimento») la palla di fuoco non è un solo getto: dopo il primo lampo si riaccendono
    // due-tre vampate rosso-arancio più larghe che salgono (con la luce di sotto), e una raggiera di strisce incandescenti che
    // cadono. Con la riserva delle fiamme quasi piena (telefoni) restano le strisce e il fumo
    if (!sabbia && d < FUMO_PIENO_FINO && fiamme.quanti() < fiamme.max * 0.75) for (let k = 0; k < (d > DETTAGLIO_FINO ? 2 : 3); k++) {
      lancia(x + intorno(2.2 * g), y + caso(0, 2.5 * g), z + intorno(2.2 * g), intorno(4), caso(3, 8), intorno(4), {
        tipo: TIPI.fuoco, r0: 3 * g, r1: caso(7, 10) * g * (suolo ? 0.8 : 1), crescita: 2.5, vita: caso(1.1, 1.7), calore: caso(1.0, 1.15), freddo: 0.45,
        tinta: COL.fuliggine, tinta2: COL.fumoMedio, erosione: 0.7, grav: -3.5, attrito: 2.2, ritardo: caso(0.1, 0.35) });
    }
    if (d < 1500) striscie(x, y, z, Math.round(14 + 6 * gl), 1.4 + 0.5 * gl);
    // (15/12, giro 3: «fumo nero che sale») il fumo che resta parte nero e si schiarisce meno, e sale più in fretta.
    // (17/12) a strati: parte scuro (fumoScuro) e sbiadisce nel grigio caldo, un po' più trasparente di prima
    if (!suolo) sbuffi(x, y + 2 * g, z, d > FUMO_PIENO_FINO ? 2 : Math.round(3 + 1.5 * g), g, { da: COL.fumoScuro, a: COL.fumoVecchio, sale: 4.8, op: 0.78 });   // fumo che resta
    else {   // a terra: pochi sbuffi brevi alla base, il fumo che resta è la colonna a nastro
      sbuffi(x, y + 2 * g, z, 2, g, { da: COL.fumoScuro, a: COL.fumoVecchio, sale: 4.8, vita0: 2, vita1: 3.5, op: 0.7 });
      if (g >= 1) colonnaFumo(x, y, z, 0.6 * gl, 4);
    }
    // (16/12) l'onda d'urto a terra: un anello di polvere scura, bassa, che corre via e si ferma a 30-40 m
    if (suolo && g >= 1.25 && d < 2500) for (let k = 0; k < 30; k++) {
      const a = k / 30 * 6.283 + intorno(0.06), v = caso(64, 74) * Math.sqrt(gl / 1.8);
      fumo.lancia(x + Math.cos(a) * 4, y + 0.6, z + Math.sin(a) * 4, Math.cos(a) * v, caso(0.5, 2), Math.sin(a) * v,
        1.6 * gl, caso(3.8, 4.6) * gl, caso(1.1, 1.6), COL.terra, COL.terraChiara, 0.85, 0.5, 2);
    }
    if (api.cinema && d <= FUMO_PIENO_FINO) esplodiCinema(x, y, z, g, aTerra, d);
    if (aTerra) {                                                                                       // terra e polvere
      lancia(x, y + 3 * g, z, 0, 0, 0, { tipo: TIPI.terra, r0: 4 * g, r1: 8.5 * g, crescita: 2.5, vita: 1.5, tinta: COL.terra, tinta2: COL.terraChiara,
        op: 0.9, erosione: 0.85, giro: 0, angolo: 0, grav: 0 });
      const np = d > FUMO_PIENO_FINO ? 2 : 5;
      for (let k = 0; k < np; k++) {
        const a = (k + Math.random() * 0.6) / np * 6.283, v = caso(12, 20);
        lancia(x + Math.cos(a) * 3, y + 1.5, z + Math.sin(a) * 3, Math.cos(a) * v, caso(0.5, 2), Math.sin(a) * v, {
          tipo: TIPI.fumo, r0: 2.5, r1: caso(7, 10) * Math.sqrt(g), crescita: 2, vita: caso(3, 4.5), tinta: COL.terra, tinta2: COL.terraChiara,
          op: 0.75, erosione: 0.7, grav: -0.2, attrito: 1.8 });
      }
    }
  }

  // (9/12, giro 2) il trailer d'apertura (scena.cinema, api.cinema 0..1). Davide: «le animazioni particellari che
  // riguardano esplosioni o cadute nell'acqua, magari solo per questo tipo di video falle un po' più articolate». Solo
  // lì, il gioco resta com'è: sopra lo scoppio di sempre un secondo strato di fumo più largo e lento, l'onda d'urto (un
  // anello chiaro che corre in fuori e svanisce in mezzo secondo), due-tre scoppi secondari un attimo dopo, più
  // scintille e più detriti con la scia
  function esplodiCinema(x, y, z, g, aTerra, d) {
    const gl = Math.min(g, 2.5), sg = Math.sqrt(gl);
    sbuffi(x, y + 3 * gl, z, Math.round(2 + 2 * gl), gl * 1.3, { da: COL.fumoScuro, a: COL.fumoMedio, r0: 6, r1: 17, vita0: 6, vita1: 9, giro: 6, op: 0.85, sale: 2.4, ritardo: 0.8 });
    const na = d > DETTAGLIO_FINO ? 8 : 16;
    for (let k = 0; k < na; k++) {
      const a = (k + Math.random() * 0.5) / na * 6.283, v = caso(42, 62) * sg;
      fumo.lancia(x + Math.cos(a) * 2, y + (aTerra ? 1 : intorno(1)), z + Math.sin(a) * 2, Math.cos(a) * v, aTerra ? caso(0.5, 3) : intorno(5), Math.sin(a) * v,
        1.2 * gl, caso(5, 8) * gl, caso(0.45, 0.7), COL.fumoChiaro, COL.fumoChiaro, 0.3, 0, 3.8);
    }
    const ns = 2 + Math.round(gl * 0.6);
    for (let k = 0; k < ns; k++) {
      const a = Math.random() * 6.283, r = caso(3, 7) * gl, rit = caso(0.12, 0.5);
      lampo(x + Math.cos(a) * r, y + caso(0, 4) * gl, z + Math.sin(a) * r, 7 + 3 * gl, 0.07, 1.3);
      for (let j = 0; j < 3; j++) lancia(x + Math.cos(a) * r + intorno(1.5), y + caso(0, 4) * gl, z + Math.sin(a) * r + intorno(1.5), intorno(5), caso(2, 6), intorno(5), {
        tipo: TIPI.fuoco, r0: 1.6 * gl, r1: caso(4, 5.5) * gl, crescita: 3, vita: caso(1.6, 2.4), calore: caso(1.1, 1.25), freddo: caso(0.25, 0.35),
        tinta: COL.fuliggine, tinta2: COL.fumoMedio, erosione: 0.75, grav: -2.5, attrito: 3, ritardo: rit + caso(0, 0.06) });
    }
    if (d <= DETTAGLIO_FINO) {
      scintille(x, y, z, Math.round(10 + 6 * gl), 30, 75, 0.4, 1.0);
      const nd = Math.round(4 * gl);
      for (let k = 0; k < nd && detriti.length < 60; k++) {
        const a = Math.random() * 6.283, v = caso(22, 48);
        detriti.push({ x, y, z, vx: Math.cos(a) * v, vy: caso(12, 34), vz: Math.sin(a) * v, t: 0, vita: caso(1.3, 2.4), resto: 0 });
      }
    }
  }
  // ---- l'acqua del trailer (13/12, W5) ----
  // Con gli sbuffi morbidi di `fumo`, da 100-200 m un tuffo o una bomba in mare erano tre o quattro palle di nebbia
  // sfocate che restavano a mezz'aria. Qui sono le particelle a fotogrammi (grafica/fiamme.js), bianche: bordo
  // strappato, che si sfrangia mentre ricade. Un getto: tanti sbuffi stretti, i più svelti al centro e più sottili
  const ACQUA = { tipo: TIPI.fumo, tinta: COL.schiuma, tinta2: COL.schiuma, crescita: 1.6, attrito: 0.12, grav: 14 };
  function getto(x, z, n, alto, largo, dx = 0, dz = 0, rit = 0) {
    for (let k = 0; k < n; k++) {
      const f = k / n, a = Math.random() * 6.283, q = caso(0, 1) * (1.1 - f) * largo;     // f verso 1: il cuore del getto
      lancia(x + Math.cos(a) * q, 0.2, z + Math.sin(a) * q, Math.cos(a) * q * 0.5 + dx, caso(0.82, 1) * alto * (0.35 + 0.65 * f), Math.sin(a) * q * 0.5 + dz, { ...ACQUA,
        r0: caso(0.25, 0.5) * largo, r1: caso(0.6, 1.15) * largo * (1.25 - 0.5 * f), vita: caso(0.075, 0.1) * alto * (0.55 + 0.45 * f), op: caso(0.6, 0.9), erosione: 0.95, ritardo: rit + caso(0, 0.12) });
    }
  }
  function corona(x, z, n, v, g, rit = 0) {
    for (let k = 0; k < n; k++) {
      const a = k / n * 6.283 + intorno(0.25), w = caso(0.6, 1) * v;
      lancia(x, 0.4, z, Math.cos(a) * w, caso(0.4, 0.75) * v, Math.sin(a) * w, { ...ACQUA, attrito: 0.5, r0: 0.5 * g, r1: caso(1.3, 2.2) * g, vita: caso(0.9, 1.4), op: 0.8, erosione: 0.9, ritardo: rit });
    }
  }
  // un aereo che finisce in mare: il getto alto, i rimbalzi in avanti uno dopo l'altro, la corona, la nebbia bassa
  function tuffoCinema(x, z, g, fx, fz) {
    const pieno = fiamme.quanti() > fiamme.max * 0.7, m = pieno ? 0.5 : 1;
    getto(x, z, Math.round(40 * m), 36 * Math.sqrt(g), 2.6 * g, fx * 5, fz * 5);
    corona(x, z, Math.round(16 * m), 17, g);
    for (let j = 1; j <= 3; j++) {
      const gj = g * (1 - j * 0.2), px = x + fx * (8 + 12 * j) * g, pz = z + fz * (8 + 12 * j) * g;
      getto(px, pz, Math.round(14 * m), 17 * gj, 1.9 * gj, fx * 9, fz * 9, 0.16 * j);
      corona(px, pz, Math.round(8 * m), 9 * gj, 0.7 * gj, 0.16 * j);
    }
    for (let k = 0; k < 3; k++) lancia(x + intorno(7 * g), 1.5, z + intorno(7 * g), fx * 3 + intorno(1), caso(0.3, 1), fz * 3 + intorno(1), { ...ACQUA, grav: 0, r0: 3 * g, r1: caso(7, 10) * g, vita: caso(3, 4.5), op: 0.28, erosione: 0.5, ritardo: 0.4 });
  }
  // una bomba in mare: nelle foto vere un getto stretto e fitto che sale a 50-60 m, resta un attimo e ricade in pioggia
  function colonnaCinema(x, z, g) {
    const s = Math.sqrt(g / 1.6), m = fiamme.quanti() > fiamme.max * 0.7 ? 0.5 : 1;
    getto(x, z, Math.round(38 * m), 38 * s, 2.8 * s);
    corona(x, z, Math.round(16 * m), 15 * s, s);
  }

  // un colpo a segno: su un aereo, su una nave o su un bersaglio a terra; contro il suolo o il mare.
  // (27/11) misure vere: in mare uno spruzzo bianco (niente fuoco); a terra un filo di polvere di un paio di metri e
  // una scintilla; su un aereo un lampo di un metro. Oltre DETTAGLIO_FINO niente scintille
  function colpo(x, y, z, dove = 'aereo') {
    if (dove === 'mare') {
      // (2/12) prima quattro sbuffi uguali in cerchio (da sopra un anello piatto, finto). Un .50 in mare alza un getto
      // sottile di qualche metro che ricade (sbuffi uno sopra l'altro: partono uno dopo l'altro), schizza goccioline di
      // lato e lascia una chiazza di schiuma che resta un attimo sull'acqua. Da lontano (dove si mira: 300-600 m) il
      // getto vero sarebbe di pochi pixel: cresce con la distanza (g), così si vede dove vanno i colpi
      const d = distanza(x, y, z), g = Math.min(2.8, Math.max(1.3, d / 170));   // (17/12) più grosso: da 300 m un getto da .50 è un pennacchio bianco, non un filo
      // (16/12) il getto è un nastro: un filo principale che sale dritto e, da vicino, getti più bassi che escono a raggiera
      // e ricadono a velo (la cortina nasce da sola dove toccano l'acqua); niente pile di sbuffi
      filoAcqua(x, z, intorno(1.4) * g, caso(11, 15) * Math.sqrt(g), intorno(1.4) * g, 1.1 * g);
      if (d <= DETTAGLIO_FINO * 2) for (let k = 0; k < 7; k++) {
        const a = (k + Math.random()) * 0.898, v = caso(2.8, 5.5) * g;
        filoAcqua(x, z, Math.cos(a) * v, caso(6, 11.5) * Math.sqrt(g), Math.sin(a) * v, g);
      }
      fumo.lancia(x, y + 0.2, z, 0, 0.2, 0, 0.8 * g, caso(3.4, 4.4) * g, caso(2.2, 3), COL.spruzzo, COL.schiuma, 0.8, 0, 1);
      fumo.lancia(x, y + 2 * g, z, intorno(0.5), caso(1.5, 3), intorno(0.5), 0.9 * g, caso(2.4, 3.4) * g, caso(1.4, 2), COL.spruzzo, COL.fumoChiaro, 0.45, 0, 1);   // (17/12) la nebbia che resta sopra il getto
      return;
    }
    const vicino = distanza(x, y, z) <= DETTAGLIO_FINO;
    if (dove === 'suolo') {
      // (5/12) una piccola corona di terra che schizza in su e uno sbuffo di polvere che resta un attimo
      lancia(x, y + 0.8, z, 0, 0, 0, { tipo: TIPI.terra, r0: 0.7, r1: 1.9, crescita: 2.5, vita: caso(0.6, 0.8), tinta: COL.terra, tinta2: COL.terraChiara, op: 0.9, erosione: 0.8, giro: 0, angolo: 0 });
      lancia(x, y + 0.6, z, intorno(0.6), caso(1.5, 3.5), intorno(0.6), { tipo: TIPI.fumo, r0: 0.6, r1: 2.4, vita: caso(1, 1.4), tinta: COL.polvere, tinta2: COL.polvereChiara, op: 0.8, erosione: 0.7, attrito: 1.5 });
      if (vicino) scintille(x, y + 0.2, z, 2, 4, 9, 0.15, 0.3, 20);
      return;
    }
    // su un aereo o su una nave. (17/12, «effetti slopy, voglio Call of Duty») Prima: una nuvoletta grigia che copriva il
    // punto d'impatto e scintille minuscole. Ora, come in un gioco di oggi: un lampo caldo netto, una raggiera di strisce
    // incandescenti che sfrecciano e cadono (lunghe, non pallini), lamierini scuri, e solo un soffio sottile di fumo
    // chiaro che si sfilaccia. Tutto cresce con la distanza (sz) perché a 300 m un colpo sia ancora un lampo e non un puntino.
    const dd = distanza(x, y, z), sz = Math.min(3.2, Math.max(1, dd / 130)), nave = dove === 'nave';
    if (api.cinema && !nave) return colpoCinema(x, y, z, dd, sz);
    if (!conFx('colpo', x, y, z, dd, nave ? 1.4 : 1)) lampo(x, y, z, 3.4 * sz * (nave ? 1.3 : 1), 0.08, 1.5);
    else lampo(x, y, z, 1.4 * sz, 0.05, 1.4);
    if (dd <= 1500) striscie(x, y, z, vicino ? 12 : 7, sz);
    lancia(x, y, z, intorno(0.8), caso(0.3, 1.4), intorno(0.8), { tipo: TIPI.fumo, r0: 0.5 * sz, r1: (nave ? 3.6 : 2.6) * sz, vita: caso(0.9, 1.5),
      tinta: COL.fumoGrigio, tinta2: COL.fumoChiaro, op: 0.5, erosione: 0.85, grav: -0.7, attrito: 1.2 });
    if (vicino) schegge(x, y, z, nave ? 4 : 3);
  }
  // (18/12, Davide: «gli spari devono essere più fighi») nel trailer un colpo a segno su un aereo è un piccolo evento: il lampo del
  // contatto, un nucleo di fuoco che dura un attimo, una raggiera fitta di strisce incandescenti, scintille che restano in aria
  // più a lungo, lamierini scuri e un soffio di fumo nero. Tutto dalle stesse particelle di prima: nessuna chiamata di disegno in più
  function colpoCinema(x, y, z, dd, sz) {
    lampo(x, y, z, 3.8 * sz, 0.07, 1.9);
    lancia(x, y, z, 0, 0.6, 0, { tipo: TIPI.fuoco, r0: 0.5 * sz, r1: 1.8 * sz, crescita: 2, vita: caso(0.22, 0.4), calore: 1.3, freddo: 0.5,
      tinta: COL.fuliggine, op: 0.9, erosione: 0.7, grav: -1 });
    if (dd <= 1500) {
      striscie(x, y, z, 20, sz * 1.25);
      scintille(x, y, z, 6, 10, 26, 0.5, 1.1, 9);
      schegge(x, y, z, 5);
    }
    // (il fumo: sottile e grigio, un colpo ogni due; una nube nera per colpo copriva l'aereo)
    if (Math.random() < 0.5) lancia(x, y, z, intorno(1), caso(0.6, 1.8), intorno(1), { tipo: TIPI.fumo, r0: 0.35 * sz, r1: 1.5 * sz, vita: caso(0.7, 1.2),
      tinta: COL.fumoGrigio, tinta2: COL.fumoChiaro, op: 0.4, erosione: 0.85, grav: -0.8, attrito: 1.2 });
  }
  // (18/12) un bossolo d'ottone: un puntino giallo che esce dall'arma con la velocità dell'aereo, l'aria lo frena subito (resta
  // indietro come una scia di scintille d'oro) e cade
  function bossolo(x, y, z, vx, vy, vz) {
    lancia(x, y, z, vx, vy, vz, { tipo: TIPI.punto, r0: 0.24, r1: 0.18, crescita: 1, vita: caso(0.9, 1.5), calore: 0.8, freddo: 3, erosione: 0,
      grav: 9, attrito: 2.4, allunga: 0.03, giro: 0 });
  }
  // (17/12) le strisce incandescenti di un colpo o di uno scoppio: punti caldi molto allungati lungo la corsa, bianchi alla
  // nascita e arancio quando cadono; escono a sfera, un po' più verso l'alto che verso il basso
  function striscie(x, y, z, quante, sz = 1) {
    for (let k = 0; k < quante; k++) {
      const a = Math.random() * 6.283, e = caso(-0.45, 1), v = caso(20, 55) * (0.7 + sz * 0.3), o = 1 - Math.abs(e) * 0.5;
      lancia(x, y, z, Math.cos(a) * v * o, e * v, Math.sin(a) * v * o, { tipo: TIPI.punto, r0: caso(0.16, 0.26) * sz, r1: 0.05 * sz, crescita: 1,
        vita: caso(0.22, 0.5), calore: 1.5, freddo: 2.2, erosione: 0, grav: 11, attrito: 0.9, allunga: 0.07, giro: 0 });
    }
  }
  // schegge: pezzetti scuri di lamiera che volano via e cadono (alfa normale, non brillano)
  function schegge(x, y, z, quante) {
    for (let k = 0; k < quante; k++) {
      const a = Math.random() * 6.283, v = caso(8, 22);
      lancia(x, y, z, Math.cos(a) * v, caso(-2, 9), Math.sin(a) * v, { tipo: TIPI.fumo, r0: caso(0.18, 0.3), r1: 0.14, crescita: 1,
        vita: caso(0.55, 0.95), tinta: COL.nero, tinta2: COL.fumoScuro, op: 1, erosione: 0, grav: 12, attrito: 0.9 });
    }
  }

  // dietro chi brucia o cade: fiammata e fumo nero. chi: un oggetto che resta lo stesso finché cade (l'aereo della
  // simulazione): con lui le particelle nascono a passi di qualche metro lungo il tratto fatto dall'ultima chiamata, così
  // la scia è continua (Davide al telefono: prima, a 100 m/s, era una collana di perline). Senza: una per chiamata
  const ultimaScia = new WeakMap();
  function scia(x, y, z, forza = 1, chi = null) {
    const da = segno(chi, x, y, z), dx = da ? x - da.x : 0, dy = da ? y - da.y : 0, dz = da ? z - da.z : 0;
    const tratto = da ? fatto(dx, dy, dz) : 0;
    // da lontano passi doppi ma sbuffi doppi: la scia resta un filo continuo. Ogni sbuffo nasce più largo
    // del passo (raggio 1,2-1,25 volte il passo), così il successivo lo copre e non si vedono perline
    // (5/12: con raggio 2 m ogni 4 m, da 700 m la scia era una fila di palline)
    const lontano = distanza(x, y, z) > 1500 ? 2 : 1, passoF = 1.4 * forza * lontano, passoS = 4 * forza * lontano;
    // la fiamma: sbuffi piccoli e fitti, corta (10-30 m a 110 m/s: con vite lunghe era un salsicciotto arancio di 90 m)
    const rF = Math.max(1.4 * forza, 1.2 * passoF);
    lungo(da, 'fiamma', tratto, passoF, 16, (u) => lancia(x - dx * u + intorno(0.3), y - dy * u + intorno(0.3), z - dz * u + intorno(0.3), intorno(1), caso(0, 1), intorno(1), {
      tipo: TIPI.fuoco, r0: rF, r1: rF * 2.3, crescita: 2, vita: caso(0.1, 0.28), calore: caso(1.15, 1.3), freddo: 0.75,
      tinta: COL.fuliggine, op: 0.8, erosione: 0.8, attrito: 1, grav: -1 }));   // vite sparse: il nero sfuma nel grigio, non si stacca
    // il fumo nero (16/12): un nastro solo che si allarga e resta qualche secondo, non più sbuffi in fila
    if (chi) nastri.segui(chi, x, y, z, STILI.caduta, 1, forza);
    if (da) { da.x = x; da.y = y; da.z = z; }
  }
  // il fumo grigio di chi è colpito ma vola ancora: stessa idea, un filo leggero che si apre e sparisce presto
  // (prima: uno sbuffo ogni 0,045 s del fumo vecchio, cioè perline ogni 5 m)
  // (16/12) forza: sale col danno; scuro (0-1): più danno, fumo più nero e fitto
  function fumata(x, y, z, chi, forza = 1, scuro = 0) {
    // (16/12) un nastro, non più sbuffi: più danno, più largo, più denso e più scuro
    if (!chi) return;
    nastri.segui(chi, x, y, z, scuro > 0.5 ? STILI.fumataScura : STILI.fumata, Math.min(1, 0.75 + 0.35 * scuro), forza);
  }
  // (16/12, Davide: «virate molto strette: la scia bianca dalle ali, per il realismo») la condensa all'estremità di un'ala:
  // in una virata stretta la pressione cala sull'ala, l'aria umida del Pacifico condensa e lascia un filo bianco che si
  // allarga e si scioglie in un paio di secondi. `chi` è un oggetto per ogni estremità (la scia continua lungo il
  // tratto fatto, come fumata); forza 0-1 è quanto è stretta la virata. Particelle di fumo bianco: un filo sottile, non perline
  // (16/12, giro 2: «fai una linea unica, non 10.000 sbuffi») un nastro continuo (grafica/nastri.js): forza decide
  // quanto è denso e largo, e quando la virata si allenta il filo si assottiglia e sparisce da solo
  function condensa(x, y, z, chi, forza) {
    nastri.segui(chi, x, y, z, STILI.condensa, Math.min(1, 0.12 + 0.95 * forza), 0.7 + 0.5 * forza);
  }
  // dove era chi lascia la scia l'ultima volta (la scia nasce lungo il tratto fatto da allora)
  function segno(chi, x, y, z) {
    if (!chi) return null;
    let da = ultimaScia.get(chi);
    if (!da) { da = { x, y, z, fiamma: 0, fumo: 0 }; ultimaScia.set(chi, da); }
    return da;
  }
  // un salto (teletrasporto, una partita nuova): si riparte da qui
  function fatto(dx, dy, dz) { const l = Math.hypot(dx, dy, dz); return l > 80 ? 0 : l; }
  // gli sbuffi lungo il tratto, uno ogni `passo` metri (al più `max` per volta: il resto non si accumula, se no
  // dopo un intoppo ne uscirebbe una raffica). u = quanto indietro sul tratto, da 0 (qui) a 1 (l'ultima volta)
  function lungo(da, chiave, tratto, passo, max, fai) {
    if (!da) { fai(0); return; }
    da[chiave] += tratto;
    const n = Math.min(max, Math.floor(da[chiave] / passo));
    for (let k = 1; k <= n; k++) fai(Math.min(1, Math.max(0, (da[chiave] - passo * k) / Math.max(tratto, 1e-6))));
    da[chiave] = Math.min(da[chiave] - n * passo, passo);
  }
  // una colonna che sale da un relitto a terra o in mare (fuoco basso, fumo nero alto). Chiamata qualche volta al
  // secondo per ogni incendio (fino a 16 insieme): il fumo, a sbuffi grandi che durano, ne prende uno su due
  // forza 0-1: quanto è in alto (decide la grandezza e l'opacità); un nastro continuo da ogni punto che `chi` ricorda
  function condensaAlta(x, y, z, chi, forza) {
    nastri.segui(chi, x, y, z, STILI.altaQuota, Math.min(1, 0.25 + 0.75 * forza), 0.8 + 0.5 * forza);
  }
  // (16/12) punti caldi per l'aria che trema (schermo.js `calore`): un fuoco vivo e uno scoppio recente. Max 12; chi è già
  // lì entro 8 m si rinnova invece di aggiungersi (rogo è chiamato a ogni fotogramma)
  const caldi = [];
  function caldo(x, y, z, r, vita) {
    for (const c of caldi) if (Math.abs(c.x - x) < 8 && Math.abs(c.z - z) < 8 && Math.abs(c.y - y) < 8) { c.t = 0; c.vita = Math.max(c.vita, vita); c.r = Math.max(c.r, r); return; }
    if (caldi.length >= 12) caldi.shift();
    caldi.push({ x, y, z, r, t: 0, vita });
  }
  // `alte`: una nave (le fiamme sono più alte e vive)
  function rogo(x, y, z, forza = 1, alte = false) {
    caldo(x, y + 2, z, 6 * forza, 0.6);
    if (api.cinema) return rogoCinema(x, y, z, forza);
    colonnaFumo(x, y, z, forza, 4, alte);
  }
  // (16/12) gli incendi: una colonna a nastro continuo (niente sbuffi in fila) con le fiamme alla base. Chi brucia chiama
  // rogo ogni tanto: le chiamate vicine (entro 15 m) sono lo stesso incendio, che si spegne `resta` secondi dopo l'ultima
  const colonne = [], MAX_COLONNE = 10;
  function colonnaFumo(x, y, z, forza, resta, alte = false) {
    let c = colonne.find(c => Math.abs(c.x - x) < 15 && Math.abs(c.z - z) < 15 && Math.abs(c.y - y) < 20);
    if (!c) {
      if (colonne.length >= MAX_COLONNE) {   // tutti occupati: il nuovo prende il posto del più lontano, se è più vicino di lui
        let k = 0; for (let i = 1; i < colonne.length; i++) if (distanza(colonne[i].x, colonne[i].y, colonne[i].z) > distanza(colonne[k].x, colonne[k].y, colonne[k].z)) k = i;
        if (distanza(x, y, z) >= distanza(colonne[k].x, colonne[k].y, colonne[k].z)) return;
        colonne.splice(k, 1);
      }
      colonne.push(c = { x, y, z, forza, resta, alte, fiamma: 0, a: {}, b: {} });
    } else {   // una nave che brucia si muove: la base la segue
      c.x += (x - c.x) * 0.15; c.y += (y - c.y) * 0.15; c.z += (z - c.z) * 0.15;
      c.forza = Math.max(c.forza, forza); c.resta = Math.max(c.resta, resta);
    }
  }
  function aggiornaColonne(dt) {
    // il vento della partita; con aria ferma gli alisei (da nord-est), se no la colonna è un palo
    const calma = Math.hypot(VENTO_ARIA.x, VENTO_ARIA.z) < 2.5;
    VENTO_COLONNA.x = calma ? -3.2 : VENTO_ARIA.x; VENTO_COLONNA.z = calma ? 2.2 : VENTO_ARIA.z;
    for (let i = colonne.length - 1; i >= 0; i--) {
      const c = colonne[i];
      if ((c.resta -= dt) <= 0) { colonne.splice(i, 1); continue; }
      const f = Math.min(2.6, c.forza), vivo = Math.min(1, c.resta);
      nastri.segui(c.a, c.x, c.y + 2, c.z, STILI.colonna, vivo, 0.35 + 0.65 * f);
      if (f >= 1.5) nastri.segui(c.b, c.x + 2.5 * f, c.y + 1, c.z - 1.5 * f, STILI.colonna, 0.8 * vivo, 0.6 * f);   // i grandi: due fili intrecciati
      if ((c.fiamma -= dt) > 0 || distanza(c.x, c.y, c.z) > 2500) continue;
      c.fiamma = 0.11;
      // (17/12, «cubetti sfumati di un colore unico, nero») il nastro da solo è un tubo piatto: sopra gli si mettono sbuffi di
      // fumo a fotogrammi (illuminati dal sole, chiari da un lato e scuri dall'altro, che si sfilacciano) e braci che salgono,
      // così la colonna ha volume e un'origine incandescente. Con la riserva piena restano solo nastro e fiamme
      if (fiamme.quanti() < fiamme.max * 0.7) {
        c.fumo = (c.fumo || 0) - 1;
        if (c.fumo <= 0) {
          c.fumo = 2;
          const vx = VENTO_COLONNA.x * 0.6, vz = VENTO_COLONNA.z * 0.6, h2 = c.alte ? 1.6 : 1;
          lancia(c.x + intorno(1.2 * f), c.y + 2 + caso(0, 2), c.z + intorno(1.2 * f), vx + intorno(0.8), caso(5, 9) * h2, vz + intorno(0.8), {
            tipo: TIPI.fumo, r0: 1.4 * f, r1: caso(7, 11) * f, crescita: 2.2, vita: caso(4.5, 6.5), tinta: COL.fuliggine, tinta2: COL.fumoVecchio,
            op: 0.85, erosione: 0.6, grav: -0.5, attrito: 0.35 });
        }
        if (distanza(c.x, c.y, c.z) < 900) for (let k = 0; k < 2; k++) lancia(c.x + intorno(1.5 * f), c.y + 1, c.z + intorno(1.5 * f), intorno(2.5), caso(6, 15), intorno(2.5), {
          tipo: TIPI.punto, r0: caso(0.12, 0.2), r1: 0.04, crescita: 1, vita: caso(0.7, 1.7), calore: 1.35, freddo: 1.4, erosione: 0, grav: -1.5, attrito: 0.5, allunga: 0.02, giro: 0 });
      }
      if (Math.random() < 0.5) lampo(c.x, c.y + 2.5, c.z, 4.5 * f, 0.14, 0.9);   // il chiarore della base
      const h = c.alte ? 2.4 : 1;   // sulle navi lingue più alte e vive
      lancia(c.x + intorno(1.6 * f), c.y + caso(0, 1), c.z + intorno(1.6 * f), intorno(1), caso(4, 7) * Math.sqrt(f) * h, intorno(1), {
        tipo: TIPI.fuoco, r0: 1.8 * f, r1: caso(3.6, 5) * f * (c.alte ? 1.3 : 1), crescita: 2, vita: caso(0.7, 1.15) * (c.alte ? 1.3 : 1), calore: caso(1.25, 1.45), freddo: 0.38,
        tinta: COL.fuliggine, erosione: 0.8, grav: -3 });
    }
  }
  // (10/12, trailer) una nave che brucia nel trailer: lingue di fuoco più grandi e una colonna di fumo nero che sale
  // per un centinaio di metri e si piega col vento (sempre dalla stessa parte), invece dei pennacchi da 15 m del gioco.
  // Davide (analisi): «la portaerei che brucia al titolo» deve leggersi da lontano
  const VENTO_FUMO = [3.2, 0, 1.4];
  function rogoCinema(x, y, z, forza) {
    // con la riserva quasi piena (telefoni: 450 particelle) meno fiamme e meno fumo, ma la colonna resta
    const lontano = distanza(x, y, z) > 3500, pieno = fiamme.quanti() > fiamme.max * 0.75;
    if (!lontano) for (let k = 0; k < (pieno ? 1 : 2); k++) lancia(x + intorno(4), y + caso(0, 2), z + intorno(4), intorno(0.6), caso(3, 6), intorno(0.6), {
      tipo: TIPI.fuoco, r0: 2 * forza, r1: caso(4, 6.5) * forza, crescita: 2, vita: caso(0.8, 1.25), calore: caso(1, 1.15), freddo: 0.55,
      tinta: COL.fuliggine, erosione: 0.75, grav: -2.5 });
    if (Math.random() < (pieno ? 0.4 : 0.75)) lancia(x + intorno(3), y + 2, z + intorno(3), VENTO_FUMO[0] + intorno(1), caso(9, 14), VENTO_FUMO[2] + intorno(1), {
      tipo: TIPI.fumo, r0: 4 * forza, r1: caso(24, 36) * forza, crescita: 1.4, vita: caso(8, 11), tinta: COL.fuliggine, tinta2: COL.fumoVecchio,
      op: 0.85, erosione: 0.55, grav: -0.15, attrito: 0.08 });
  }
  // lo scoppio della contraerea pesante (5/12): un lampo corto, la palla nera dal bordo strappato (con un filo di
  // arancio dentro per un attimo), qualche sbuffo intorno che resta e si sfilaccia, e da vicino le schegge accese.
  // Prima erano 7 sbuffi tondi da 15 m l'uno sopra l'altro: un terzo dell'area da ridisegnare, ed è la contraerea che
  // ne fa tanti insieme
  function flak(x, y, z) {
    const d = distanza(x, y, z);
    if (d > 7000) return;
    luceScoppio(d, 0.3);
    if (api.cinema) return flakCinema(x, y, z, d);
    const vicino = d < 1600, pieno = fiamme.quanti() > fiamme.max * 0.7, g = vicino ? 1.25 : 1;
    const efk = conFx('flak', x, y, z, d, g);   // lampo, cuore di fuoco, sbuffo scuro e schegge
    if (!efk) lampo(x, y, z, 10 * g, 0.09, 1.5);
    // (17/12) il cuore di fuoco: una vampata arancio-rossa che si spegne in un quarto di secondo dentro la nube nera, e le
    // schegge che escono a raggiera (strisce incandescenti): così lo scoppio ha un istante di luce e non è solo una macchia
    if (d < 4000) lancia(x, y, z, 0, 0.5, 0, { tipo: TIPI.fuoco, r0: 2.5 * g, r1: 7 * g, crescita: 3, vita: caso(0.22, 0.34), calore: 1.35, freddo: 1.5,
      tinta: COL.rosso, tinta2: COL.spento, op: 1, erosione: 0.4, giro: intorno(0.2) });
    if (d < 2600) striscie(x, y, z, vicino ? 14 : 8, Math.min(3.4, Math.max(1.6, d / 500)) * 1.5);
    lancia(x, y, z, 0, 0.3, 0, { tipo: TIPI.flak, r0: 5 * g, r1: 12 * g, crescita: 4, vita: caso(3.5, 5), calore: 0.65, freddo: 0.035,
      tinta: COL.flak, tinta2: COL.flakChiaro, op: 0.95, erosione: 0.75, giro: intorno(0.15) });
    const n = pieno ? 0 : vicino ? 3 : d > 3500 ? 1 : 2;
    for (let k = 0; k < n; k++) lancia(x + intorno(5 * g), y + intorno(4 * g), z + intorno(5 * g), intorno(1.5), caso(0.3, 0.8), intorno(1.5), {
      tipo: TIPI.fumo, r0: 4 * g, r1: caso(12, 15) * g, crescita: 2, vita: caso(4.5, 6.5), tinta: COL.flak, tinta2: COL.flakChiaro,
      op: 0.8, erosione: 0.65, attrito: 0.6, ritardo: caso(0.04, 0.2) });
    if (vicino && !pieno && !efk) scintille(x, y, z, 4, 40, 70, 0.25, 0.4, 9);
    // le bave: 3 nastri scuri che escono a raggiera, solo da vicino (max 18 vivi)
    if (d < 1600 && sfilacci.length < 18) for (let k = 0; k < 3; k++) {
      const a = Math.random() * 6.283, e = caso(-0.3, 0.9), v = caso(22, 46), c = Math.cos(e);
      sfilacci.push({ x, y, z, vx: Math.cos(a) * c * v, vy: Math.sin(e) * v + 3, vz: Math.sin(a) * c * v, f: caso(0, 6.283), l: caso(0.7, 1.3), t: 0, vita: caso(2.4, 3.2) });
    }
  }

  // (10/12, giro 5) lo scoppio nel trailer. Davide (analisi): «flak a macchie»: da vicino e a decine erano palle
  // nere piatte. Qui: un lampo più grande e un cuore di fuoco che si spegne in un terzo di secondo (si vede anche in
  // un fotogramma fermo), la nube grigio scura più trasparente e sfilacciata, che cresce in fretta e col sole si
  // schiarisce, due sbuffi chiari che restano, le schegge sempre. Nel gioco resta flak() com'era
  function flakCinema(x, y, z, d) {
    const g = d < 1600 ? 1.15 : 1, pieno = fiamme.quanti() > fiamme.max * 0.7;
    const efk = conFx('flak', x, y, z, d, 1.3 * g);   // nel trailer un po' più grande
    if (!efk) {
      lampo(x, y, z, 11 * g, 0.12, 1.4);
      lancia(x, y, z, 0, 0, 0, { tipo: TIPI.fuoco, r0: 2.5 * g, r1: 7 * g, crescita: 4, vita: 0.35, calore: 1.2, freddo: 1.8,
        tinta: COL.fuliggine, tinta2: COL.flakChiaro, erosione: 0.6, giro: intorno(0.3) });
    }
    lancia(x, y, z, 0, 0.3, 0, { tipo: TIPI.flak, r0: 4 * g, r1: 13 * g, crescita: 5, vita: caso(3, 4), calore: 0.8, freddo: 0.08,
      tinta: COL.flakCinema, tinta2: COL.flakCinemaChiaro, op: 0.78, erosione: 0.85, giro: intorno(0.2) });
    if (!pieno) for (let k = 0; k < 2; k++) lancia(x + intorno(4 * g), y + intorno(3 * g), z + intorno(4 * g), intorno(1.2), caso(0.4, 1), intorno(1.2), {
      tipo: TIPI.fumo, r0: 3 * g, r1: caso(10, 14) * g, crescita: 2, vita: caso(3, 4.5), tinta: COL.fumoGrigio, tinta2: COL.fumoChiaro,
      op: 0.45, erosione: 0.75, attrito: 0.6, ritardo: caso(0.05, 0.25) });
    if (d < 3000 && !efk) scintille(x, y, z, d < 1600 ? 7 : 4, 50, 90, 0.25, 0.5, 9);
  }

  // vista: quello che scena.js sa della camera (qui serve perPixel, per la grandezza minima del fuoco lontano)
  // (16/12) luce dinamica degli scoppi, senza luci vere (niente programmi nuovi sul telefono): ogni scoppio vicino
  // accende per un attimo (0,4 s, calo rapido) la luce del cielo e quella del sole di un calore arancio; scena.js legge
  // `api.bagliore` (0..1) e lo somma. Conta solo il più forte entro 500 m dalla camera
  const scoppi = [];
  function luceScoppio(d, f) {
    if (d > 500 || api.cinema) return;
    const k = f * (1 - d / 500) * (1 - d / 500);
    if (k > 0.02) { if (scoppi.length > 8) scoppi.shift(); scoppi.push({ k, t: 0 }); }
  }
  function aggiornaBagliore(dt) {
    let m = 0;
    for (let i = scoppi.length - 1; i >= 0; i--) {
      const e = scoppi[i]; e.t += dt;
      if (e.t > 0.4) { scoppi.splice(i, 1); continue; }
      const v = e.k * (1 - e.t / 0.4) * (1 - e.t / 0.4);
      if (v > m) m = v;
    }
    api.bagliore = Math.min(1, m);
  }
  function aggiorna(dt, vista) {
    aggiornaBagliore(dt);
    aggiornaColonne(dt);
    for (let i = caldi.length - 1; i >= 0; i--) { caldi[i].t += dt; if (caldi[i].t > caldi[i].vita) caldi.splice(i, 1); }
    if (vista && vista.perPixel) fuoco.mat.uniforms.pxM.value = vista.perPixel;
    // la foschia che ha deciso il meteo (con la pioggia è più fitta): prima restava quella dell'avvio
    if (scena.fog) fumo.mat.uniforms.nebbiaDens.value = fuoco.mat.uniforms.nebbiaDens.value = scena.fog.density;
    // i detriti: la scia nasce a passi di 1,2 m lungo il tratto fatto (non una volta per fotogramma: a 30 fps una
    // fila di pallini staccati), con fuoco che si raffredda in fumo
    for (let i = detriti.length - 1; i >= 0; i--) {
      const d = detriti[i];
      d.t += dt;
      if (d.t > d.vita || (d.vy < 0 && d.y < d.y0)) { detriti.splice(i, 1); continue; }
      const ox = d.x, oy = d.y, oz = d.z;
      d.vy -= 9.8 * dt; d.x += d.vx * dt; d.y += d.vy * dt; d.z += d.vz * dt;
      d.resto += Math.hypot(d.x - ox, d.y - oy, d.z - oz);
      // (16/12) il fumo è un nastro che segue il detrito; il fuoco solo vicino alla testa, corto
      const f = 1 - d.t / d.vita, passo = 2.4, nuovi = Math.min(4, Math.floor(d.resto / passo));
      nastri.segui(d, d.x, d.y, d.z, STILI.detrito, 0.45 + 0.55 * f, 0.7 + 0.5 * f);
      for (let k = 0; k < nuovi && d.t < 0.8; k++) {   // il fuoco solo all'inizio: dopo resta il filo di fumo (niente file di pallini)
        const u = 1 - (k + 1) / nuovi;
        lancia(d.x + (ox - d.x) * u, d.y + (oy - d.y) * u, d.z + (oz - d.z) * u, 0, 0.5, 0, {
          tipo: TIPI.fuoco, r0: 0.7 + 0.4 * f, r1: 1.4 + 0.5 * f, crescita: 1.6, vita: caso(0.25, 0.45), calore: 0.7 + 0.6 * f, freddo: 0.5,
          tinta: COL.fuliggine, tinta2: COL.fumoMedio, op: 0.5 + 0.4 * f, erosione: 0.8, grav: -0.4, attrito: 0.6 });
      }
      d.resto -= nuovi * passo;
    }
    for (let i = getti.length - 1; i >= 0; i--) {
      const q = getti[i];
      q.t += dt;
      if (q.t > q.vita || q.fine) { getti.splice(i, 1); continue; }
      q.vy -= PESO * dt; q.x += q.vx * dt; q.y += q.vy * dt; q.z += q.vz * dt;
      if (q.y < 0.25 && q.vy < 0) { q.fine = true; q.y = 0.25; }
      // ricadendo il getto si apre in un velo: più largo e più tenue
      const giu = Math.min(1, Math.max(0, -q.vy / 14));
      nastriAcqua.segui(q, q.x, q.y, q.z, q.st || STILE_GETTO, (1 - 0.8 * q.t / q.vita) * (1 - 0.4 * giu), q.l * (1 + 0.8 * giu));
    }
    for (let i = sfilacci.length - 1; i >= 0; i--) {
      const f = sfilacci[i], att = Math.exp(-1.5 * dt);
      f.t += dt;
      if (f.t > f.vita) { sfilacci.splice(i, 1); continue; }
      f.vx *= att; f.vy *= att; f.vz *= att;
      // il ricciolo: la punta serpeggia, così la bava non è una riga dritta
      const s = Math.sin(f.f + f.t * 9) * 11, u = Math.cos(f.f * 2 + f.t * 6.5) * 11;
      f.x += (f.vx + s) * dt; f.y += (f.vy + u) * dt; f.z += (f.vz - s) * dt;
      nastriAcqua.segui(f, f.x, f.y, f.z, STILE_SFILACCIO, 1 - f.t / f.vita, f.l);
    }
    for (let i = cortine.length - 1; i >= 0; i--) {
      const c = cortine[i];
      if ((c.fra -= dt) > 0) continue;
      cortine.splice(i, 1);
      // 24 passi: un giro intero più due, così la giuntura (la coda è trasparente) si chiude
      const chi = {};
      for (let k = 0; k < 24; k++) {
        const a = k / 22 * 6.283, r = c.r * (1 + 0.2 * Math.sin(3 * a + c.x) + 0.12 * Math.sin(5 * a + c.z));
        nastriAcqua.segui(chi, c.x + Math.cos(a) * r, 0.25, c.z + Math.sin(a) * r, c.st, 1, c.l);
      }
    }
    fumo.aggiorna(dt); fuoco.aggiorna(dt); fiamme.aggiorna(dt, vista); nastri.aggiorna(dt, vista && vista.perPixel); nastriAcqua.aggiorna(dt, vista && vista.perPixel);
  }
  // schiuma bassa e lieve per i getti a nastro (colonna, tuffo): la schiuma di una nave che affonda è larga 9-16 m e, alla base
  // di un getto, farebbe una palla bianca che copre l'arco
  function schiumaLieve(x, z, forza = 1) {
    fumo.lancia(x + intorno(3), 0.3, z + intorno(3), intorno(1.5), caso(0.1, 0.5), intorno(1.5), caso(1, 2) * forza, caso(4, 8) * forza,
      caso(2.5, 4), COL.spruzzo, COL.schiuma, 0.45, 0, 0.6);
    if (Math.random() < 0.35) fumo.lancia(x + intorno(2), 0.5, z + intorno(2), intorno(2), caso(4, 9), intorno(2), 0.8, caso(3, 5) * forza,
      caso(0.8, 1.3), COL.spruzzo, COL.schiuma, 0.85, 12, 0.5);
  }
  // schiuma bianca sull'acqua intorno a una nave che affonda: bolle e ribollire basso, qualche spruzzo che sale
  function schiuma(x, z, forza = 1) {
    fumo.lancia(x + intorno(3), 0.6, z + intorno(3), intorno(1.5), caso(0.3, 1.2), intorno(1.5), caso(2, 4) * forza, caso(9, 16) * forza,
      caso(2.5, 4), COL.spruzzo, COL.schiuma, 0.8, 0, 0.6);
    if (Math.random() < 0.35) fumo.lancia(x + intorno(2), 0.5, z + intorno(2), intorno(2), caso(4, 9), intorno(2), 0.8, caso(3, 5) * forza,
      caso(0.8, 1.3), COL.spruzzo, COL.schiuma, 0.85, 12, 0.5);
  }
  // (2/12) l'acqua che una nave in moto alza a prua: ciuffi bianchi lungo i primi metri dei due fianchi, dove l'onda
  // sale sullo scafo, che si aprono verso l'esterno e ricadono. Visti di lato sono loro a far leggere l'onda (la schiuma
  // stesa sull'acqua, radente, si vede appena). fx, fz: verso dove va la nave; g: grandezza (1 per un cacciatorpediniere)
  function prua(x, z, fx, fz, g = 1) {
    // (13/12) nel trailer la portaerei si vede da 200 m: ciuffi da 8-11 m erano due palle di nebbia ferme sul fianco. Tanti e
    // piccoli, bassi, lungo tutto il baffo
    if (api.cinema) {
      for (let k = 0; k < 8; k++) {
        const lato = k % 2 ? 1 : -1, px = -fz * lato, pz = fx * lato, dietro = caso(0, 9) * g, fuori = (0.6 + dietro * 0.3) * g, v = caso(1.5, 4) * g;
        fumo.lancia(x - fx * dietro + px * fuori, 0.3, z - fz * dietro + pz * fuori, px * v, caso(2, 4.5) * Math.sqrt(g), pz * v,
          0.25 * g, caso(0.7, 1.3) * g, caso(0.6, 1.1), COL.spruzzo, COL.schiuma, 0.8, 9, 0.8, caso(0, 0.08));
      }
      return;
    }
    for (const lato of [-1, 1]) {
      if (Math.random() < 0.35) continue;
      // dietro: quanti metri dietro la punta; fuori: il fianco, che si allarga allontanandosi dalla punta
      // (fuori parte un metro oltre il fianco: lo scafo svasato a prua coprirebbe uno spruzzo nato attaccato)
      const px = -fz * lato, pz = fx * lato, dietro = caso(0, 5) * g, fuori = (1 + dietro * 0.3) * g, v = caso(2.5, 4.5) * g;
      fumo.lancia(x - fx * dietro + px * fuori + intorno(0.3), 0.6, z - fz * dietro + pz * fuori + intorno(0.3),
        px * v + fx * 2, caso(3, 5) * Math.sqrt(g), pz * v + fz * 2,
        0.8 * g, caso(3.5, 5) * g, caso(1, 1.5), COL.spruzzo, COL.schiuma, 0.9, 9, 0.6);
    }
  }
  // (25/11) una bomba grossa in mare: una colonna d'acqua alta che ricade, con la schiuma alla base
  function colonna(x, z, g = 1) {
    if (api.cinema) return colonnaCinema(x, z, g);
    // (16/12) la colonna: getti a nastro che salgono a 25-45 m e ricadono aprendosi, più un velo basso di nebbia d'acqua
    const nj = Math.round((distanza(x, 2, z) > DETTAGLIO_FINO ? 6 : 12) * Math.min(g, 1.6));
    for (let k = 0; k < nj; k++) { const a = Math.random() * 6.283, r = caso(0, 4) * g, v = caso(3, 13) * g;
      filoAcqua(x + Math.cos(a) * r, z + Math.sin(a) * r, Math.cos(a) * v, caso(16, 30) * Math.sqrt(g), Math.sin(a) * v, 2 * g); }
    cortina(x, z, g);
    for (let k = 0; k < 3; k++) fumo.lancia(x + intorno(4 * g), 0.5, z + intorno(4 * g), intorno(2), caso(8, 14) * g, intorno(2),
      caso(3, 5) * g, caso(7, 11) * g, caso(1.6, 2.4), COL.spruzzo, COL.schiuma, 0.5, 14, 0.4);
    for (let k = 0; k < 6; k++) schiumaLieve(x + intorno(10 * g), z + intorno(10 * g), 1.2 * g);
    // (16/12) l'onda d'urto: un anello di spruzzi bassi che corre via dal punto d'impatto
    const anello = g > 0.6 && distanza(x, 2, z) < 2500 ? 16 : 0;
    for (let k = 0; k < anello; k++) {
      const a = k / anello * 6.283 + intorno(0.15), v = caso(16, 24) * g;
      fumo.lancia(x + Math.cos(a) * 5 * g, 0.5, z + Math.sin(a) * 5 * g, Math.cos(a) * v, caso(2, 4), Math.sin(a) * v,
        caso(1, 1.6) * g, caso(3, 5) * g, caso(1.2, 2), COL.spruzzo, COL.schiuma, 0.35, 8, 0.6);
    }
  }
  // (2/12) un aereo che finisce in mare. Davide: «quando un aereo cade in mare non deve esplodere sul mare come se fosse
  // sulla terra, si deve vedere acqua». Niente palla di fuoco né fumo nero: l'urto alza una colonna bianca che ricade,
  // un ventaglio d'acqua spinto in avanti nel verso in cui andava l'aereo (aperto a V, come quando un sasso piatto
  // tocca l'acqua di striscio), una corona di goccioloni tutt'intorno, un velo di nebbia che resta qualche secondo, la
  // schiuma lungo la scia e un filo di vapore grigio (il motore caldo). fx, fz: verso dove andava (anche non lunghi 1);
  // g: grandezza (1 un caccia, 1.4 un bimotore)
  function tuffo(x, z, g = 1, fx = 0, fz = 0) {
    const lf = Math.hypot(fx, fz) || 1; fx /= lf; fz /= lf;
    if (api.cinema) return tuffoCinema(x, z, g * 1.15, fx, fz);
    const d = distanza(x, 2, z), mezzo = d > DETTAGLIO_FINO ? 0.5 : 1, sg = Math.sqrt(g);
    // la colonna: tanti sbuffi stretti che salgono a 15-35 m e ricadono, un po' spinti in avanti. (2/12 sera) Stretti e
    // fitti, non grossi: con sbuffi da 8-13 m la colonna si gonfiava in una palla di cotone che sembrava una nuvola
    // (16/12) a nastri: ogni getto è un arco bianco, la colonna è un mazzo di archi
    for (let k = 0; k < 18 * g * mezzo; k++) {
      const avanti = caso(2, 7);
      filoAcqua(x + intorno(1.2 * g), z + intorno(1.2 * g), intorno(6) * g + fx * avanti, caso(16, 32) * sg, intorno(6) * g + fz * avanti, 2.4 * g);
    }
    // (17/12) il corpo della colonna: sbuffi a fotogrammi più grossi e più fitti, illuminati dal sole (prima tre sbuffi sottili)
    for (let k = 0; k < (d > DETTAGLIO_FINO ? 4 : 7); k++) fumo.lancia(x + intorno(1.8 * g), 0.5 + k * 1.2 * g, z + intorno(1.8 * g), intorno(1.6) * g + fx * 3, caso(9, 17) * sg, intorno(1.6) * g + fz * 3,
      caso(1.6, 2.4) * g, caso(5, 8) * g, caso(1.9, 2.8), COL.spruzzo, COL.schiuma, 0.62, 14, 0.25, caso(0, 0.25));
    cortina(x + fx * 5 * g, z + fz * 5 * g, 0.75 * g);
    // (17/12) la nebbia d'acqua che si apre a corona quando la colonna ricade: sbuffi bassi che corrono in fuori a raggiera
    // (dopo mezzo secondo), chiari e trasparenti, così attorno alla colonna c'è un anello di schiuma sospesa e non solo il getto
    if (d <= DETTAGLIO_FINO * 2) for (let k = 0; k < 8; k++) {
      const a = (k + Math.random()) / 8 * 6.283, v = caso(5, 11) * g;
      fumo.lancia(x + Math.cos(a) * 2 * g, 1.5, z + Math.sin(a) * 2 * g, Math.cos(a) * v, caso(0.5, 2), Math.sin(a) * v,
        caso(2, 3) * g, caso(7, 11) * g, caso(2.2, 3.2), COL.spruzzo, COL.schiuma, 0.36, 0, 1.1, caso(0.35, 0.8));
    }
    // il ventaglio: getti bassi e lunghi lungo la rotta, aperti a V
    for (let k = 0; k < 7 * g * mezzo; k++) {
      const ap = intorno(0.55), v = caso(14, 30) * sg;
      filoAcqua(x + fx * 2, z + fz * 2, (fx - fz * ap) * v, caso(5, 12), (fz + fx * ap) * v, 1.5 * g);
    }
    // la corona: goccioloni che schizzano tutt'intorno e ricadono (solo da vicino)
    if (d <= DETTAGLIO_FINO) for (let k = 0; k < 8; k++) {
      const a = Math.random() * 6.283, v = caso(6, 14) * g;
      filoAcqua(x, z, Math.cos(a) * v, caso(9, 16), Math.sin(a) * v, 0.9 * g);
    }
    // il velo di nebbia che resta: largo, basso e lento, porta via un po' del bianco col vento della corsa
    for (let k = 0; k < 4 * g; k++) fumo.lancia(x + intorno(6 * g), 2, z + intorno(6 * g), intorno(1.5) + fx * 2, caso(0.5, 2), intorno(1.5) + fz * 2,
      caso(2.5, 4) * g, caso(8, 12) * g, caso(4, 6), COL.spruzzo, COL.fumoChiaro, 0.3, -0.1, 0.3, caso(0.4, 0.9));
    // la schiuma dove è andato giù e lungo i primi metri della scia
    // (piccola: la schiuma della nave che affonda è larga 9-16 m, qui farebbe una palla bianca alla base della colonna)
    for (let k = 0; k < 5 * g; k++) schiumaLieve(x + fx * k * 4 * g + intorno(4 * g), z + fz * k * 4 * g + intorno(4 * g), 0.6 * g);
    // un filo di vapore grigio (il motore caldo che va sott'acqua): niente fuoco
    if (d <= FUMO_PIENO_FINO) fumo.lancia(x, 1.5, z, intorno(1), caso(2, 4), intorno(1), 1.5 * g, caso(6, 10) * g, caso(3, 4.5), COL.fumoGrigio, COL.fumoChiaro, 0.3, -0.2, 0.4, 0.5);
  }
  // (16/12) un deposito di carburante che salta: palla di fuoco grande, scoppi a catena, anello di polvere e fiamme che corre via
  // (l'onda d'urto, la fa esplodi), colonna di fumo nero a nastro. g: grandezza (1 = un serbatoio)
  function deposito(x, y, z, g = 1) {
    // (16/12) il lampo bianco-arancio che abbaglia, grande come l'edificio, e la palla di fuoco più alta e larga
    lampo(x, y + 6 * g, z, 40 * g, 0.18, 2.2);
    esplodi(x, y + 2, z, 2.4 * g, true);
    for (let k = 0; k < 6; k++) { const a = k * 1.05; lancia(x + Math.cos(a) * 3 * g, y + 3, z + Math.sin(a) * 3 * g, Math.cos(a) * 8, caso(8, 16), Math.sin(a) * 8, {
      tipo: TIPI.fuoco, r0: 5 * g, r1: 13 * g, crescita: 2.2, vita: caso(0.9, 1.5), calore: 1.3, freddo: 0.55, tinta: COL.fuliggine, op: 0.95, erosione: 0.7, grav: -3 }); }
    for (let k = 0; k < 4; k++) esplodi(x + intorno(8 * g), y + caso(2, 9), z + intorno(8 * g), 1.2 * g, true);
    for (let k = 0; k < 6; k++) rogo(x + intorno(6 * g), y, z + intorno(6 * g), 1.6 * g);
    colonnaFumo(x, y, z, 2.6 * Math.min(g, 1.3), 6);
  }
  // (16/12) lo schianto di un aereo: il carburante schizza lungo la rotta (ux, uz) in vampate; a terra, in più, l'impatto solleva
  // un anello di polvere e un cratere di fuoco; in mare, getti di vapore e una chiazza di fuoco sull'acqua. g: grandezza
  function schianto(x, y, z, g, ux, uz, mare) {
    for (let k = 0; k < 5; k++) {
      const u = 6 + k * 9 * g, p = intorno(5);
      lancia(x + ux * u - uz * p, y + 0.8, z + uz * u + ux * p, ux * 6, caso(2, 6), uz * 6, {
        tipo: TIPI.fuoco, r0: 2 * g, r1: 5.5 * g, crescita: 2, vita: caso(0.8, 1.4), calore: 1.2, freddo: 0.6, tinta: COL.fuliggine, op: 0.9, erosione: 0.7, grav: -1.5 });
    }
    if (mare) {
      for (let k = 0; k < 5; k++) fuocoAcqua(x + ux * k * 9 + intorno(5), z + uz * k * 9 + intorno(5), 1.2 * g);
      for (let k = 0; k < 6; k++) fumo.lancia(x + ux * k * 8 + intorno(4), 0.8, z + uz * k * 8 + intorno(4), intorno(2), caso(6, 12), intorno(2), 1.2 * g, caso(4, 7) * g, caso(1.5, 2.5), COL.fumoGrigio, COL.fumoChiaro, 0.5, 4, 0.4);
      return;
    }
    if (distanza(x, y, z) < 2500) for (let k = 0; k < 14; k++) {
      const a = k / 14 * 6.283 + intorno(0.2), v = caso(10, 20) * g;
      fumo.lancia(x + Math.cos(a) * 2, y + 0.8, z + Math.sin(a) * 2, Math.cos(a) * v, caso(1, 3), Math.sin(a) * v, caso(1, 1.6) * g, caso(4, 7) * g, caso(1.2, 2), COL.sabbia, COL.sabbiaScura, 0.7, 6, 0.5);
    }
    lampo(x, y + 2, z, 18 * g, 0.1, 1.6);
  }
  // (16/12) un fuoco largo e basso sull'acqua (carburante che brucia): lingue arancio sparse, con un alone debole.
  // L'alone forte e a tre per volta faceva una fila di palle bianche accecanti
  function fuocoAcqua(x, z, f = 1) {
    if (Math.random() < 0.35) lampo(x + intorno(5), 1, z + intorno(5), (2 + Math.random() * 2) * f + 1, caso(0.2, 0.35), 0.7);
    for (let k = 0; k < 2; k++) if (Math.random() < 0.6) lancia(x + intorno(7), 0.8, z + intorno(7), intorno(1), caso(2.5, 6), intorno(1), {
      tipo: TIPI.fuoco, r0: 0.9 * f + 0.6, r1: 2.6 * f + 0.8, crescita: 1.8, vita: caso(0.5, 0.9), calore: 1.15, freddo: 0.35, tinta: COL.fuliggine, tinta2: COL.fumoMedio, op: 0.95, erosione: 0.75, grav: -2.5 });
  }
  function svuota() { fumo.svuota(); fuoco.svuota(); fiamme.svuota(); nastri.svuota(); nastriAcqua.svuota(); detriti.length = 0; getti.length = 0; cortine.length = 0; sfilacci.length = 0; colonne.length = 0; caldi.length = 0; }
  // quanto più del bianco brilla il fuoco: 1 quando la post-produzione si spegne (risparmio 3, vedi scena.risparmia)
  function luce(v) { fumo.mat.uniforms.lume.value = v; fuoco.mat.uniforms.lume.value = v; fiamme.lume(v); }
  // cinema: lo accende scena.cinema solo mentre gira il trailer (vedi esplodiCinema)
  // (10/12, trailer) la vampata alla bocca di una mitragliera di bordo: la regia la chiede solo nel trailer (lampi con
  // `bocca`), così si vede da dove parte ogni fila di traccianti
  const bocca = (x, y, z) => lampo(x, y, z, 2.2, 0.06, 1.3);
  // fx: Effekseer (scena.js lo mette qui dopo averlo creato; null finché non c'è)
  const api = { cinema: 0, bagliore: 0, caldi, fx: null, fumo, fuoco, fiamme, COL, esplodi, vapore, colpo, bossolo, scia, fumata, condensa, condensaAlta, nastro, nastri, rogo, flak, siluro, schiuma, prua, colonna, tuffo, deposito, schianto, fuocoAcqua, bocca, aggiorna, svuota, lume: luce,
    quanti: () => fumo.quanti() + fuoco.quanti() + fiamme.quanti() };
  return api;
}
