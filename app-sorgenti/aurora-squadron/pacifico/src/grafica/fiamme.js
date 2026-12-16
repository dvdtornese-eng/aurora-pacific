// Aurora Squadron: Pacific 1942 — fuoco e fumo a fotogrammi (5/12, giro «Effekseer»). Solo grafica: qui si usa Math
// liberamente.
//
// Davide: «porta gli effetti nel gioco», dopo aver chiesto la skill di Effekseer (lo strumento con cui gli studi fanno
// esplosioni e fumo). Effekseer vero nel browser vuole WebAssembly, che le regole di sicurezza del sito oggi non
// permettono (la versione solo JavaScript pesa 600 KB): qui si fa la stessa cosa con three.js, con le stesse regole
// del mestiere (vedi .claude/skills/effekseer-vfx-web/SKILL.md):
//   fotogrammi   ogni particella è una piccola animazione cotta in una texture (grafica/fiamme.webp, la rifà
//                strumenti/cuoci-fiamme.mjs): la palla di fuoco si gonfia in riccioli e si apre in buchi, lo sbuffo di
//                fumo si allarga a cavolfiore e si sfilaccia. Due fotogrammi vicini si fondono: niente scatti
//   calore       la stessa particella nasce fuoco e diventa fumo: la texture dice dove è più calda, la particella si
//                raffredda col tempo e il colore scende bianco → giallo → arancio → rosso scuro → fuliggine. Il fumo
//                nasce dentro il fuoco, come nelle foto vere, e dura molto più del fuoco
//   erosione     il fumo non sbiadisce tutto insieme: una soglia che sale con l'età mangia prima le parti sottili
//                (bordi e buchi), così si sfilaccia invece di diventare una macchia trasparente
//   luce         il fumo ha una superficie (le normali cotte nella texture): è chiaro dal lato del sole vero, scuro
//                dall'altro
//   scie         le scintille e le schegge si allungano nella direzione in cui corrono (una riga, non un pallino)
//   un disegno   fuoco e fumo in una sola chiamata di disegno, con l'alfa «premoltiplicata»: il fuoco somma luce
//                (alfa 0), il fumo copre (alfa piena), e la stessa particella passa dall'uno all'altro. Le particelle si
//                ordinano dalla più lontana alla più vicina (a scaglioni di distanza: costa poco), così il fumo davanti
//                copre il fuoco dietro e non il contrario
// Le regole del vecchio sistema (grafica/effetti.js) restano: da lontano il fuoco brilla meno e vira all'arancio, non
// diventa mai più piccolo di un pixel e mezzo (più trasparente, invece), ogni particella ha un tetto di luce (il
// bagliore della post-produzione ne ha un altro), da vicinissimo sparisce invece di coprire lo schermo, e la nebbia la
// copre come copre il resto. In più nessuna particella è più grande dello schermo (sul telefono il costo vero è l'area
// ridisegnata: uno sbuffo enorme davanti alla camera la ridisegna tutta): oltre, si stringe e si fa più trasparente.
//
// I tipi di particella (TIPI) e la loro cella nella texture sono scritti in cima a strumenti/cuoci-fiamme.mjs.

import * as THREE from 'three';
import urlFiamme from './fiamme.webp';
import { glslAria, UNIFORMI_ATM } from './atmosfera.js';

// i tipi: blocco della texture e se è un'animazione (16 fotogrammi) o una variante ferma
export const TIPI = { fuoco: 0, fumo: 1, lampo: 2, punto: 3, flak: 4, terra: 5 };
// per tipo: blocco (0-3) e prima cella; i tipi fermi scelgono a caso fra le loro varianti
const CELLE = [
  { blocco: 0, da: 0, varianti: 0 },    // fuoco: animato
  { blocco: 1, da: 0, varianti: 0 },    // fumo: animato
  { blocco: 2, da: 0, varianti: 4 },    // lampo: 4 varianti
  { blocco: 3, da: 0, varianti: 1 },    // punto
  { blocco: 3, da: 1, varianti: 2 },    // flak: celle 1 e 2
  { blocco: 3, da: 3, varianti: 1 },    // corona di terra
];

// luce del fuoco con la distanza: come grafica/effetti.js (LUCE): pieno fino a 300 m, poi cala fino a 800 m dove resta
// 0,45 del bianco; tetto: il massimo di luce di una particella; punto: il raggio minimo in pixel
const LUCE = { vicino: 300, lontano: 800, lumeLontano: 0.45, tetto: 2.5, punto: 1.5 };
// i colori del fuoco (foto vere: niente rosa; il bianco solo nel nucleo per un attimo)
const RAMPA = { nucleo: '#fff4d6', giallo: '#ffc867', fuoco: '#ffa848', raffredda: '#d6541c' };
// scaglioni di distanza per l'ordine di disegno (logaritmici: vicino fitti, lontano larghi)
const SCAGLIONI = 96;

// una texture di riserva se fiamme.webp non arriva (una macchia tonda in ogni cella): gli effetti restano visibili
function riserva() {
  const L = 256, cv = document.createElement('canvas'); cv.width = cv.height = L;
  const g = cv.getContext('2d'), img = g.createImageData(L, L);
  for (let j = 0; j < L; j++) for (let i = 0; i < L; i++) {
    // 16 celle da 16 px in ogni blocco da 128: le coordinate dentro la cella
    const blocco = (i >= 128 ? 1 : 0) + (j >= 128 ? 2 : 0), n = blocco < 2 ? 32 : 64;
    const x = ((i % n) + 0.5) / n * 2 - 1, y = ((j % n) + 0.5) / n * 2 - 1, r2 = x * x + y * y;
    const d = Math.max(0, 1 - r2 * 1.3), p = (j * L + i) * 4;
    img.data[p] = (blocco === 1 ? 0 : Math.exp(-r2 * 3)) * 255; img.data[p + 1] = (x * 0.4 + 0.5) * 255; img.data[p + 2] = (-y * 0.4 + 0.5) * 255;
    img.data[p + 3] = d * d * 230;
  }
  g.putImageData(img, 0, 0);
  const t = new THREE.CanvasTexture(cv); t.flipY = false;
  return t;
}

// max: quante particelle al massimo (quando sono finite, la nuova prende il posto di una vecchia); soleDir: verso il
// sole; lume: quanto più del bianco brilla il fuoco (vedi splendore() in grafica/schermo.js); camera: per l'ordine
export function creaFiamme(scena, { max = 900, soleDir = new THREE.Vector3(0, 1, 0), lume = 1, camera = null } = {}) {
  const quad = new THREE.PlaneGeometry(2, 2);
  const g = new THREE.InstancedBufferGeometry();
  g.setIndex(quad.index); g.setAttribute('position', quad.attributes.position); g.setAttribute('uv', quad.attributes.uv);
  const attr = (nome, n) => {
    const a = new THREE.InstancedBufferAttribute(new Float32Array(max * n), n);
    a.setUsage(THREE.DynamicDrawUsage); g.setAttribute(nome, a); return a;
  };
  const aCentro = attr('centro', 4);     // x, y, z, raggio (stesso nome del vecchio sistema: le prove misurano l'area)
  const aMoto = attr('moto', 4);         // velocità (per allungare le scintille), quanti secondi di corsa si allunga
  const aStato = attr('stato', 4);       // fotogramma, angolo, calore adesso, opacità
  const aTinta = attr('tinta', 4);       // colore del fumo (lineare), soglia dell'erosione
  const aCella = attr('cella', 2);       // blocco, cella ferma (−1 per le animazioni)
  g.instanceCount = 0;

  let mappa;
  try {
    mappa = new THREE.TextureLoader().load(urlFiamme, undefined, undefined, () => { mat.uniforms.mappa.value = riserva(); });
  } catch { mappa = riserva(); }
  mappa.flipY = false; mappa.generateMipmaps = true; mappa.minFilter = THREE.LinearMipmapLinearFilter; mappa.magFilter = THREE.LinearFilter;
  mappa.colorSpace = THREE.NoColorSpace;   // sono dati (calore, normali, densità), non colori

  const C = s => new THREE.Color(s);
  const mat = new THREE.ShaderMaterial({
    uniforms: {
      mappa: { value: mappa }, nebbiaCol: { value: scena.fog ? scena.fog.color : new THREE.Color(1, 1, 1) }, nebbiaDens: { value: scena.fog ? scena.fog.density : 0 }, ...UNIFORMI_ATM,
      soleDir: { value: soleDir }, lume: { value: lume },
      lumeVicino: { value: LUCE.vicino }, lumeLontano: { value: LUCE.lontano }, lumeFar: { value: LUCE.lumeLontano }, tetto: { value: LUCE.tetto },
      pxM: { value: 0.0016 }, mezzaVista: { value: 0.6 },
      cNucleo: { value: C(RAMPA.nucleo) }, cGiallo: { value: C(RAMPA.giallo) }, cFuoco: { value: C(RAMPA.fuoco) }, cRaffredda: { value: C(RAMPA.raffredda) },
    },
    vertexShader: `
      attribute vec4 centro, moto, stato, tinta; attribute vec2 cella;
      uniform vec3 soleDir; uniform float lumeVicino, lumeLontano, pxM, mezzaVista;
      varying vec2 vUv0, vUv1; varying float vMisto, vCalore, vAlfa, vSoglia, vDist, vLontano, vQuota, vFascia;
      varying vec3 vTinta, vLuce, vFoschia, vFoschiaCol;
      uniform vec3 nebbiaCol; uniform float nebbiaDens;
      ${glslAria('nebbiaCol', 'nebbiaDens')}
      // l'origine di una cella nella texture (1024 px; blocchi 0-1 a 16 celle da 128 px, 2-3 a 4 celle da 256 px)
      vec2 origine(float blocco, float k) {
        float n = blocco < 1.5 ? 4.0 : 2.0;
        vec2 b = vec2(mod(blocco, 2.0), floor(blocco / 2.0)) * 0.5;
        return b + vec2(mod(k, n), floor(k / n)) * (0.5 / n);
      }
      void main() {
        vec3 dx = vec3(viewMatrix[0][0], viewMatrix[1][0], viewMatrix[2][0]);
        vec3 dy = vec3(viewMatrix[0][1], viewMatrix[1][1], viewMatrix[2][1]);
        vec3 c = centro.xyz;
        float r = centro.w;
        vec3 verso = normalize(cameraPosition - c);
        float dc = distance(c, cameraPosition);
        vAlfa = stato.w;
        // mai più grande dello schermo: oltre, si stringe e si fa più trasparente (stessa luce in tutto)
        float rMax = dc * mezzaVista * 1.1;
        if (r > rMax) { vAlfa *= rMax * rMax / (r * r); r = rMax; }
        // mai più piccola di PUNTO pixel: più trasparente invece (il fuoco non sotto 0,3, se no da lontano sparisce)
        float rMin = dc * pxM * ${LUCE.punto.toFixed(2)};
        if (r < rMin) { vAlfa *= max(stato.z > 0.05 ? 0.3 : 0.0, r * r / (rMin * rMin)); r = rMin; }
        // gli assi della particella: girata del suo angolo, oppure allungata nella direzione della corsa
        float ca = cos(stato.y), sa = sin(stato.y);
        vec3 ax = dx * ca + dy * sa, ay = -dx * sa + dy * ca;
        vec3 sp = position.x * ax * r + position.y * ay * r;
        if (moto.w > 0.0) {
          vec3 v = moto.xyz - dot(moto.xyz, verso) * verso;        // la corsa vista dalla camera
          float lv = length(v);
          if (lv > 0.01) {
            vec3 ux = v / lv, uy = normalize(cross(verso, ux));
            float l = lv * moto.w;                                    // metri di riga dietro la particella
            sp = ux * (position.x * (r + l * 0.5) - l * 0.5) + uy * position.y * r;
            ax = ux; ay = uy;
          }
        }
        vec4 mv = viewMatrix * vec4(c + sp, 1.0);
        vDist = -mv.z;
        // (16/12, regola 16) morbida sul mare: la quota vera del punto e la fascia in cui sfuma (senza leggere la profondità)
        vQuota = (c + sp).y; vFascia = clamp(r * 0.5, 0.4, 3.0);
        // la foschia di grafica/atmosfera.js, come isole e navi: ai vertici (su una particella non cambia)
        vec3 rel = mv.xyz * mat3(viewMatrix);
        vFoschia = atmQuanta(rel, 1.0); vFoschiaCol = atmColore(rel / max(length(rel), 0.001));
        // da vicinissimo svanisce (come il vecchio sistema)
        vAlfa *= smoothstep(0.8, 1.6 + r * 0.7, vDist);
        // fotogrammi: due vicini e quanto dell'uno e dell'altro
        float k0, k1;
        if (cella.y < 0.0) { k0 = floor(stato.x); k1 = min(k0 + 1.0, 15.0); vMisto = stato.x - k0; }
        else { k0 = cella.y; k1 = k0; vMisto = 0.0; }
        float celLato = cella.x < 1.5 ? 0.125 : 0.25;
        vec2 q = vec2(uv.x, 1.0 - uv.y) * celLato;
        vUv0 = origine(cella.x, k0) + q; vUv1 = origine(cella.x, k1) + q;
        // il fuoco lontano brilla meno e vira all'arancio (distanza vera: girando la camera non cambia)
        float k = 1.0 - smoothstep(lumeVicino, lumeLontano, dc);
        vLontano = 1.0 - k;
        vCalore = stato.z; vTinta = tinta.rgb; vSoglia = tinta.w;
        // il sole negli assi della particella (x, y sul quadrato, z verso la camera): la luce si fa per pixel
        vLuce = vec3(dot(soleDir, ax), dot(soleDir, ay), dot(soleDir, verso));
        gl_Position = projectionMatrix * mv;
      }`,
    fragmentShader: `
      uniform sampler2D mappa; uniform vec3 cNucleo, cGiallo, cFuoco, cRaffredda; uniform float lume, lumeFar, tetto;
      varying vec2 vUv0, vUv1; varying float vMisto, vCalore, vAlfa, vSoglia, vDist, vLontano, vQuota, vFascia;
      varying vec3 vTinta, vLuce, vFoschia, vFoschiaCol;
      // il colore del fuoco col calore: rosso scuro → arancio → giallo → bianco (lineare)
      vec3 rampa(float T) {
        vec3 c = cRaffredda * 0.55 * smoothstep(0.1, 0.32, T);
        c = mix(c, cFuoco, smoothstep(0.3, 0.55, T));
        c = mix(c, cGiallo, smoothstep(0.55, 0.78, T));
        return mix(c, cNucleo, smoothstep(0.8, 0.98, T));
      }
      void main() {
        vec4 s = mix(texture2D(mappa, vUv0), texture2D(mappa, vUv1), vMisto);
        // erosione: con l'età la soglia sale e se ne vanno prima le parti sottili
        float a = s.a * smoothstep(vSoglia, vSoglia + 0.35, s.a) * vAlfa * smoothstep(0.0, vFascia, vQuota);   // il livello del mare è y 0: niente riga dritta dove il fumo lo incontra
        if (a < 0.003) discard;
        vec3 f = vFoschia;
        // fumo: la normale della superficie e il sole (mezzo Lambert: anche il lato in ombra prende la luce del cielo)
        vec3 n = vec3(s.g * 2.0 - 1.0, s.b * 2.0 - 1.0, 0.0);
        n.z = sqrt(max(0.0, 1.0 - dot(n.xy, n.xy)));
        float luce = 0.6 + 0.52 * clamp(dot(n, vLuce) * 0.5 + 0.5, 0.0, 1.0);
        vec3 fumo = mix(vTinta * luce, vFoschiaCol, f);
        // fuoco: il calore della texture per la temperatura della particella. Sopra il bianco (lume) solo la parte più
        // calda: con la post-produzione accende il bagliore, l'arancio resta arancio
        // da lontano (vLontano 1) la luce scende a lumeFar e il colore vira all'arancio
        float T = s.r * vCalore;
        vec3 e = rampa(T) * mix(1.35 * mix(1.0, lume, smoothstep(0.55, 1.0, T)), lumeFar, vLontano);
        e = mix(e, vec3(1.0, 0.35, 0.06) * dot(e, vec3(0.4)), vLontano * 0.7) * (1.0 - f);
        e = min(e, vec3(tetto));
        // le parti calde coprono poco (la luce passa), il fumo copre del tutto
        float copre = a * (1.0 - 0.85 * smoothstep(0.2, 0.65, T));
        vec3 fumoOut = linearToOutputTexel(vec4(fumo, 1.0)).rgb, fuocoOut = linearToOutputTexel(vec4(e, 1.0)).rgb;
        gl_FragColor = vec4(fumoOut * copre + fuocoOut * a, copre);
      }`,
    transparent: true, depthWrite: false,
    blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor, blendEquation: THREE.AddEquation,
    blendSrcAlpha: THREE.OneFactor, blendDstAlpha: THREE.OneMinusSrcAlphaFactor,
  });
  const mesh = new THREE.Mesh(g, mat);
  mesh.frustumCulled = false; mesh.renderOrder = 3;
  scena.add(mesh);

  // ---- stato delle particelle, a colonne (niente oggetti nuovi a ogni fotogramma) ----
  const P = new Float32Array(max * 3), V = new Float32Array(max * 3);
  const R = new Float32Array(max * 3);       // r0, r1, crescita (esponente: 1 lineare, 3 in fretta all'inizio)
  const T = new Float32Array(max * 3);       // età, vita, ritardo
  const Q = new Float32Array(max * 4);       // calore iniziale, quando è freddo (frazione della vita), opacità, erosione
  const F = new Float32Array(max * 4);       // gravità, attrito, angolo, giro/s
  const C0 = new Float32Array(max * 3), C1 = new Float32Array(max * 3);
  const A = new Float32Array(max);           // allungamento (secondi di corsa)
  const TI = new Uint8Array(max), VA = new Int8Array(max);   // tipo, variante (−1 animato)
  const D = new Float32Array(max), ORD = new Uint16Array(max), CONTA = new Uint32Array(SCAGLIONI + 1);
  let n = 0, prossimo = 0;
  const NERO = new THREE.Color(0x1d1b1a);

  // o: { tipo, r0, r1, vita, calore, freddo, tinta, tinta2, op, grav, attrito, ritardo, allunga, angolo, giro, erosione, crescita }
  // (tutti con un valore di base: si scrive solo quello che serve). Velocità in m/s, gravità in m/s² verso il basso
  // (negativa: sale), attrito in 1/s
  // a serbatoio pieno si sacrifica la più vecchia (per età/vita) fra 24 prese di fila: costa poco e non spegne
  // uno sbuffo appena nato in mezzo a una scia (quello farebbe un buco, cioè di nuovo le perline)
  function vecchia() {
    let meglio = prossimo, fMax = -1;
    for (let k = 0; k < 24; k++) {
      const j = (prossimo + k) % max, f = (T[j * 3] - T[j * 3 + 2]) / T[j * 3 + 1];
      if (f > fMax) { fMax = f; meglio = j; }
    }
    prossimo = (prossimo + 24) % max;
    return meglio;
  }
  function lancia(x, y, z, vx, vy, vz, o) {
    let i;
    if (n < max) i = n++;
    else i = vecchia();
    P[i * 3] = x; P[i * 3 + 1] = y; P[i * 3 + 2] = z;
    V[i * 3] = vx; V[i * 3 + 1] = vy; V[i * 3 + 2] = vz;
    const tipo = o.tipo || 0, cel = CELLE[tipo];
    R[i * 3] = o.r0 ?? 1; R[i * 3 + 1] = o.r1 ?? o.r0 ?? 1; R[i * 3 + 2] = o.crescita ?? 2.2;
    T[i * 3] = 0; T[i * 3 + 1] = o.vita ?? 1; T[i * 3 + 2] = o.ritardo ?? 0;
    Q[i * 4] = o.calore ?? 0; Q[i * 4 + 1] = o.freddo ?? 0.3; Q[i * 4 + 2] = o.op ?? 1; Q[i * 4 + 3] = o.erosione ?? 0.6;
    F[i * 4] = o.grav ?? 0; F[i * 4 + 1] = o.attrito ?? 0; F[i * 4 + 2] = o.angolo ?? Math.random() * 6.283; F[i * 4 + 3] = o.giro ?? (Math.random() - 0.5) * 0.8;
    const t0 = o.tinta || NERO, t1 = o.tinta2 || t0;
    C0[i * 3] = t0.r; C0[i * 3 + 1] = t0.g; C0[i * 3 + 2] = t0.b;
    C1[i * 3] = t1.r; C1[i * 3 + 1] = t1.g; C1[i * 3 + 2] = t1.b;
    A[i] = o.allunga ?? 0;
    TI[i] = tipo; VA[i] = cel.varianti ? cel.da + ((Math.random() * cel.varianti) | 0) : -1;
  }
  function togli(i) {
    const j = --n;
    if (i === j) return;
    P.copyWithin(i * 3, j * 3, j * 3 + 3); V.copyWithin(i * 3, j * 3, j * 3 + 3); R.copyWithin(i * 3, j * 3, j * 3 + 3);
    T.copyWithin(i * 3, j * 3, j * 3 + 3); Q.copyWithin(i * 4, j * 4, j * 4 + 4); F.copyWithin(i * 4, j * 4, j * 4 + 4);
    C0.copyWithin(i * 3, j * 3, j * 3 + 3); C1.copyWithin(i * 3, j * 3, j * 3 + 3);
    A[i] = A[j]; TI[i] = TI[j]; VA[i] = VA[j];
  }

  const cam = new THREE.Vector3(), avanti = new THREE.Vector3();
  function aggiorna(dt, vista) {
    if (vista && vista.perPixel) mat.uniforms.pxM.value = vista.perPixel;
    if (scena.fog) mat.uniforms.nebbiaDens.value = scena.fog.density;   // quella del meteo, non solo quella dell'avvio
    if (camera) { mat.uniforms.mezzaVista.value = Math.tan(camera.fov * Math.PI / 360); cam.copy(camera.position); camera.getWorldDirection(avanti); }
    // 1: la fisica, e la distanza lungo la vista di chi è nato (per l'ordine)
    CONTA.fill(0);
    let vivi = 0;
    for (let i = n - 1; i >= 0; i--) {
      T[i * 3] += dt;
      const t = T[i * 3] - T[i * 3 + 2];
      if (t > T[i * 3 + 1]) { togli(i); continue; }
      if (t < 0) { D[i] = -1; continue; }                     // non ancora nata (ritardo)
      const att = Math.exp(-F[i * 4 + 1] * dt);
      V[i * 3] *= att; V[i * 3 + 1] = V[i * 3 + 1] * att - F[i * 4] * dt; V[i * 3 + 2] *= att;
      P[i * 3] += V[i * 3] * dt; P[i * 3 + 1] += V[i * 3 + 1] * dt; P[i * 3 + 2] += V[i * 3 + 2] * dt;
      F[i * 4 + 2] += F[i * 4 + 3] * dt;
      const z = (P[i * 3] - cam.x) * avanti.x + (P[i * 3 + 1] - cam.y) * avanti.y + (P[i * 3 + 2] - cam.z) * avanti.z;
      if (z < -R[i * 3 + 1] * 2) { D[i] = -1; continue; }   // tutta dietro la camera: non si disegna
      const s = Math.min(SCAGLIONI - 1, Math.max(0, Math.floor(Math.log2(Math.max(1, z)) * 7.4)));
      D[i] = s; CONTA[s + 1]++; vivi++;
    }
    // 2: l'ordine: prima gli scaglioni lontani (conteggio: costa come un giro solo)
    let somma = 0;
    for (let s = SCAGLIONI - 1; s >= 0; s--) { const c = CONTA[s + 1]; CONTA[s + 1] = somma; somma += c; }
    for (let i = 0; i < n; i++) if (D[i] >= 0) ORD[CONTA[D[i] + 1]++] = i;
    // 3: si scrive quello che vede lo shader, nell'ordine
    const Ce = aCentro.array, Mo = aMoto.array, St = aStato.array, Ti = aTinta.array, Ca = aCella.array;
    for (let m = 0; m < vivi; m++) {
      const i = ORD[m];
      const t = T[i * 3] - T[i * 3 + 2], vita = T[i * 3 + 1], f = t / vita;
      const cr = 1 - Math.pow(1 - f, R[i * 3 + 2]);
      Ce[m * 4] = P[i * 3]; Ce[m * 4 + 1] = P[i * 3 + 1]; Ce[m * 4 + 2] = P[i * 3 + 2];
      Ce[m * 4 + 3] = R[i * 3] + (R[i * 3 + 1] - R[i * 3]) * cr;
      Mo[m * 4] = V[i * 3]; Mo[m * 4 + 1] = V[i * 3 + 1]; Mo[m * 4 + 2] = V[i * 3 + 2]; Mo[m * 4 + 3] = A[i];
      // calore: parte da `calore` e scende a zero a `freddo` della vita (curva: resta caldo un attimo, poi cala)
      const fr = Math.max(0, 1 - f / Math.max(0.01, Q[i * 4 + 1]));
      const nasce = Math.min(1, t * 22), muore = 1 - Math.max(0, (f - 0.88) / 0.12);
      St[m * 4] = f * 15; St[m * 4 + 1] = F[i * 4 + 2]; St[m * 4 + 2] = Q[i * 4] * fr * Math.sqrt(fr); St[m * 4 + 3] = Q[i * 4 + 2] * nasce * muore;
      Ti[m * 4] = C0[i * 3] + (C1[i * 3] - C0[i * 3]) * f;
      Ti[m * 4 + 1] = C0[i * 3 + 1] + (C1[i * 3 + 1] - C0[i * 3 + 1]) * f;
      Ti[m * 4 + 2] = C0[i * 3 + 2] + (C1[i * 3 + 2] - C0[i * 3 + 2]) * f;
      Ti[m * 4 + 3] = Q[i * 4 + 3] * Math.pow(f, 1.5);
      Ca[m * 2] = CELLE[TI[i]].blocco; Ca[m * 2 + 1] = VA[i];
    }
    g.instanceCount = vivi;
    for (const a of [aCentro, aMoto, aStato, aTinta, aCella]) { a.clearUpdateRanges(); a.addUpdateRange(0, vivi * a.itemSize); a.needsUpdate = true; }
  }
  return {
    lancia, aggiorna, TIPI, max, mat, mesh,
    svuota: () => { n = 0; g.instanceCount = 0; },
    quanti: () => n,
    lume: v => { mat.uniforms.lume.value = v; },
  };
}
