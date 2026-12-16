// Le piante piatte: tre modi di disegnare una pianta con pochissimi triangoli, per le tre fasce di distanza dopo le
// forme vere (vedi creaPiante in terra.js). Tutte nascono da fotografie della forma vera, fatte una volta all'avvio.
//
//   - CARTONCINI (7/12, le «foliage cards» dei giochi grandi), a media distanza: la pianta è fatta di 4 fogli ritagliati,
//     tre in piedi incrociati a 60° e uno steso all'altezza della chioma, ognuno con la foto della pianta presa di
//     fronte a quel foglio. 8 triangoli al posto di qualche centinaio, e muovendosi i fogli scorrono uno sull'altro come
//     i rami veri: da qui non si vede il «cambio di foto» che ha la sagoma. I fogli messi di taglio si spengono.
//   - SAGOME (2/12, gli «impostori ottaedrici»), da lontano: la pianta si fotografa da 64 direzioni della metà di sopra
//     del cielo (dal lato, dall'alto e in mezzo), ogni foto in una casella. La pianta è un quadrato di 2 triangoli che
//     mostra la foto presa dalla direzione più vicina a quella della camera. Le direzioni stanno su un ottaedro
//     schiacciato in un quadrato (la metà di sopra): il centro è la vista dall'alto, il bordo è l'orizzonte.
//   - CARTELLI (7/12, i «billboard»), lontanissimo, dove una pianta è alta pochi pixel: un quadrato sempre girato verso
//     la camera, con la foto presa da un lato solo (4 foto per specie, da quattro altezze, mescolate a due a due).
//
// Accanto al colore si cuoce la normale di ogni pixel: la luce del sole si calcola come sulla pianta vera, anche quando
// il meteo sposta il sole lungo il giorno. (Sui cartelli, la prima prova con la luce di una palla faceva le palme
// lontane scure: le fronde guardano in su.)
// (7/12) Tutte le specie stanno nella stessa immagine, una per modo: così le piante piatte di tutte le specie si
// disegnano con una chiamata sola per modo (prima una per specie).
// Tra una fascia e l'altra il passaggio è sfumato a puntini (GLSL_SFUMA): vicino al confine si disegnano tutte e due le
// forme, e ogni pixel sceglie l'una o l'altra con la stessa grana, così non c'è lo scatto del cambio.
import * as THREE from 'three';
import { GLSL_ALFA_LONTANA } from './foglie.js';

// quante specie al massimo (le tabelle degli shader hanno questa misura)
const MAX_SPECIE = 4;
// le altezze (gradi sopra l'orizzonte) da cui si fotografano i cartelli
const QUOTE_CARTELLI = [10, 35, 60, 85];

// dal quadrato [0,1]² alla direzione (y in su), e la base della foto: destra e su
function direzione(gx, gy, d) {
  const px = gx * 2 - 1, py = gy * 2 - 1;
  const tx = (px + py) / 2, tz = (px - py) / 2;
  return d.set(tx, 1 - Math.abs(tx) - Math.abs(tz), tz).normalize();
}
function base(d, r, u) {
  if (Math.abs(d.y) > 0.999) r.set(1, 0, 0); else r.set(d.z, 0, -d.x).normalize();   // su × d
  u.crossVectors(d, r);
}

// ---------------------------------------------------------------- la sfumatura tra le fasce
// `sfuma` (metri dalla camera): la forma entra tra x e y ed esce tra z e w. Ai vertici si calcola quanto è entrata e
// quanto è uscita la pianta intera (dal suo piede), a ogni pixel una grana fissa sullo schermo decide se disegnarlo.
// Due forme della stessa pianta con lo stesso confine si spartiscono i pixel senza buchi né doppioni
const GLSL_SFUMA_V = /* glsl */`
  uniform vec4 sfuma;
  flat varying vec2 vSfuma;
  vec2 quantoSfuma(vec3 piede) {
    float d = distance(cameraPosition, piede);
    return vec2(clamp((d - sfuma.x) / max(sfuma.y - sfuma.x, 0.001), 0.0, 1.0), clamp((d - sfuma.z) / max(sfuma.w - sfuma.z, 0.001), 0.0, 1.0));
  }
`;
const GLSL_SFUMA_F = /* glsl */`
  flat varying vec2 vSfuma;
  float granaSfuma(vec2 sposta) { return fract(52.9829189 * fract(dot(gl_FragCoord.xy + sposta, vec2(0.06711056, 0.00583715)))); }
`;
// in fondo ai vertici: la pianta che non è ancora entrata o è già uscita va fuori dallo schermo (non costa pixel)
const GLSL_SFUMA_FUORI = /* glsl */`
  #include <fog_vertex>
  if (vSfuma.x <= 0.0 || vSfuma.y >= 1.0) gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
`;
const GLSL_SFUMA_SCARTA = /* glsl */`
  { float gS = granaSfuma(vec2(0.0)); if (gS >= vSfuma.x || gS < vSfuma.y) discard; }
`;

// aggiunge l'uscita (e l'entrata) sfumata a un materiale di three di una forma vera (Lambert con le copie): la forma
// «media» sfuma nei cartoncini. fasce: Vector4 come `sfuma`
export function sfumaMaglia(mat, fasce) {
  // (15/12) un materiale che ha già le sue aggiunte (le foglie a ciuffi, foglie.js) le tiene: prima le sue, poi la sfumatura
  const prima = Object.prototype.hasOwnProperty.call(mat, 'onBeforeCompile') ? mat.onBeforeCompile : null;
  const chiave = prima ? mat.customProgramCacheKey() : '';
  mat.onBeforeCompile = (sh, r) => {
    if (prima) prima(sh, r);
    sh.uniforms.sfuma = { value: fasce };
    sh.vertexShader = sh.vertexShader
      .replace('#include <common>', '#include <common>\n' + GLSL_SFUMA_V)
      .replace('#include <begin_vertex>', /* glsl */`
        #include <begin_vertex>
        #ifdef USE_INSTANCING
          vSfuma = quantoSfuma((modelMatrix * instanceMatrix[3]).xyz);
        #else
          vSfuma = quantoSfuma(modelMatrix[3].xyz);
        #endif
      `)
      .replace('#include <fog_vertex>', GLSL_SFUMA_FUORI);
    sh.fragmentShader = sh.fragmentShader
      .replace('#include <common>', '#include <common>\n' + GLSL_SFUMA_F)
      .replace('#include <clipping_planes_fragment>', '#include <clipping_planes_fragment>\n' + GLSL_SFUMA_SCARTA);
  };
  mat.customProgramCacheKey = () => 'maglia-sfumata' + chiave;
  return mat;
}

// ---------------------------------------------------------------- la cottura
// le foto si fanno piccole (64 pixel a casella) da un'immagine grande: rimpicciolita, la trasparenza dei ciuffi si
// media e si consumerebbe. Si alza come nel gioco (foglie.js)
function ritaglioAlfa(mat) {
  mat.onBeforeCompile = sh => { sh.fragmentShader = sh.fragmentShader.replace('#include <map_fragment>', '#include <map_fragment>\n' + GLSL_ALFA_LONTANA); };
  mat.customProgramCacheKey = () => 'cottura-ciuffi';
  return mat;
}
// misure di una forma: il centro e il raggio della sfera intorno al riquadro (la pianta sta tutta nella foto da ogni
// lato) e l'altezza della chioma (dove va il foglio steso dei cartoncini: la media, pesata sulla superficie vista
// dall'alto, dei triangoli della metà di sopra)
function misura(geo) {
  geo.computeBoundingBox();
  const bb = geo.boundingBox, centro = bb.getCenter(new THREE.Vector3());
  const raggio = bb.getSize(new THREE.Vector3()).length() / 2 * 1.02;
  const p = geo.attributes.position, ix = geo.index, n = ix ? ix.count : p.count;
  const a = new THREE.Vector3(), b = new THREE.Vector3(), c = new THREE.Vector3(), soglia = bb.min.y + (bb.max.y - bb.min.y) * 0.4;
  let somma = 0, peso = 0;
  for (let i = 0; i < n; i += 3) {
    a.fromBufferAttribute(p, ix ? ix.getX(i) : i); b.fromBufferAttribute(p, ix ? ix.getX(i + 1) : i + 1); c.fromBufferAttribute(p, ix ? ix.getX(i + 2) : i + 2);
    const y = (a.y + b.y + c.y) / 3;
    if (y < soglia) continue;
    // il doppio dell'area del triangolo schiacciato a terra
    const w = Math.abs((b.x - a.x) * (c.z - a.z) - (b.z - a.z) * (c.x - a.x));
    somma += w * y; peso += w;
  }
  return { centro, raggio, cima: peso > 0 ? somma / peso : centro.y };
}

// Cuoce le foto di tutte le specie nei tre modi. specie: [{ n, geo, mappa, medio, alfa }] (al massimo 4): geo è la forma
// vera, con i colori dei vertici o con la texture `mappa`; `medio` è il colore medio della pianta (lineare), che fa da
// fondo sotto il trasparente (se manca si calcola dai colori dei vertici). `alfa`: la specie è a ciuffi (cartoncini con
// la trasparenza a maschera, foglie.js): le foto tengono il ritaglio dei ciuffi (senza, ogni cartoncino verrebbe un
// quadrato pieno) e l'ombra dentro la chioma (i colori dei vertici). px: lato di una casella delle sagome; i
// cartoncini, che si guardano più da vicino, hanno foto larghe il doppio
export function cuociLontane(renderer, specie, { caselle = 8, px = 64 } = {}) {
  if (!specie.length || specie.length > MAX_SPECIE) throw new Error('specie di piante: da 1 a ' + MAX_SPECIE);
  const righe = specie.length;
  const lavori = specie.map(s => {
    // il colore medio sotto il trasparente: i pixel di bordo, filtrati, non diventano neri
    const medio = new THREE.Color(0, 0, 0);
    if (s.medio) medio.copy(s.medio);
    else {
      const col = s.geo.attributes.color;
      for (let i = 0; i < col.count; i++) medio.r += col.getX(i), medio.g += col.getY(i), medio.b += col.getZ(i);
      medio.multiplyScalar(1 / Math.max(1, col.count));
    }
    // il colore così com'è (texture o colori dei vertici, senza luce)
    const matColore = s.alfa ? ritaglioAlfa(new THREE.MeshBasicMaterial({ map: s.mappa, alphaTest: 0.5, side: THREE.DoubleSide, vertexColors: !!s.geo.attributes.color }))
      : s.mappa
        ? new THREE.MeshBasicMaterial({ map: s.mappa, side: THREE.DoubleSide })
        : new THREE.MeshBasicMaterial({ vertexColors: true, side: THREE.DoubleSide });
    // la normale di una specie a ciuffi: con lo stesso ritaglio, e senza girarla sul retro (le normali «a palla» del
    // modello valgono per tutte e due le facce dei cartoncini)
    const matNormale = s.alfa ? new THREE.ShaderMaterial({
      side: THREE.DoubleSide,
      uniforms: { mappa: { value: s.mappa } },
      vertexShader: 'varying vec3 vN; varying vec2 vUv; void main() { vN = normal; vUv = uv; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); }',
      fragmentShader: `uniform sampler2D mappa; varying vec3 vN; varying vec2 vUv;
        void main() {
          vec2 tUv = vUv * vec2(textureSize(mappa, 0)); vec2 dx = dFdx(tUv), dy = dFdy(tUv);
          float lod = 0.5 * log2(max(max(dot(dx, dx), dot(dy, dy)), 1e-8));
          if (texture2D(mappa, vUv).a * (1.0 + max(lod, 0.0) * 0.28) < 0.5) discard;
          gl_FragColor = vec4(normalize(vN) * 0.5 + 0.5, 1.0);
        }`,
    }) : null;
    return { n: s.n, geo: s.geo, medio, matColore, matNormale, ...misura(s.geo) };
  });
  // la normale nello spazio della pianta, da 0 a 1
  const matNormale = new THREE.ShaderMaterial({
    side: THREE.DoubleSide,
    vertexShader: 'varying vec3 vN; void main() { vN = normal; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); }',
    fragmentShader: 'varying vec3 vN; void main() { vec3 n = normalize(vN); if (!gl_FrontFacing) n = -n; gl_FragColor = vec4(n * 0.5 + 0.5, 1.0); }',
  });
  // il fondo (colore sotto la trasparenza) si dipinge con un quadrato a tutto schermo: il clear del renderer non basta,
  // con l'alfa premoltiplicata (quella di serie) un colore con alfa 0 diventa nero, e il nero filtrato fa i bordi scuri
  // (e dalla normale (-1,-1,-1) le piante lontane uscivano quasi nere)
  const matFondo = new THREE.ShaderMaterial({
    uniforms: { fondo: { value: new THREE.Color() } },
    vertexShader: 'void main() { gl_Position = vec4(position.xy * 2.0, 0.0, 1.0); }',
    fragmentShader: 'uniform vec3 fondo; void main() { gl_FragColor = vec4(fondo, 0.0); }',
    depthTest: false, depthWrite: false, blending: THREE.NoBlending,
  });
  const scenaFondo = new THREE.Scene(), quadroFondo = new THREE.Mesh(new THREE.PlaneGeometry(1, 1), matFondo);
  quadroFondo.frustumCulled = false;
  scenaFondo.add(quadroFondo);
  const scenaCottura = new THREE.Scene(), mesh = new THREE.Mesh(lavori[0].geo, matNormale);
  mesh.frustumCulled = false;
  scenaCottura.add(mesh);
  const cam = new THREE.OrthographicCamera(-1, 1, 1, -1, 0.01, 10);
  const opz = { minFilter: THREE.LinearMipmapLinearFilter, magFilter: THREE.LinearFilter, generateMipmaps: true, depthBuffer: true };
  const r = new THREE.Vector3(), u = new THREE.Vector3(), SU = new THREE.Color(0.5, 1, 0.5);
  const tutti = [];
  // un'immagine: per ogni specie la sua zona (pixel) e le sue viste [{ d, x, y, lato }]. Con `conNormale` anche la
  // gemella delle normali. Le versioni rimpicciolite dell'immagine si fanno una volta sola, dopo l'ultima foto (three
  // le rifarebbe a ogni foto: centinaia di volte)
  function immagine(largo, alto, zone, conNormale) {
    const rtColore = new THREE.WebGLRenderTarget(largo, alto, opz);
    const rtNormale = conNormale ? new THREE.WebGLRenderTarget(largo, alto, opz) : null;
    for (const [rt, normale] of [[rtColore, false], [rtNormale, true]]) {
      if (!rt) continue;
      tutti.push(rt);
      rt.texture.mipmapsAutoUpdate = false;
      rt.scissorTest = false; rt.viewport.set(0, 0, largo, alto);
      renderer.setRenderTarget(rt);
      renderer.clear(true, true, false);
      lavori.forEach((l, k) => {
        const z = zone[k];
        // il fondo della zona; quello della normale guarda in su (i bordi filtrati prendono la luce del cielo, non il buio)
        rt.viewport.set(z.x, z.y, z.w, z.h); rt.scissor.set(z.x, z.y, z.w, z.h); rt.scissorTest = true;
        renderer.setRenderTarget(rt);
        matFondo.uniforms.fondo.value.copy(normale ? SU : l.medio);
        renderer.render(scenaFondo, cam);
        mesh.geometry = l.geo; mesh.material = normale ? l.matNormale || matNormale : l.matColore;
        cam.left = cam.bottom = -l.raggio; cam.right = cam.top = l.raggio; cam.far = l.raggio * 4;
        cam.updateProjectionMatrix();
        z.viste.forEach((v, i) => {
          base(v.d, r, u);
          cam.position.copy(l.centro).addScaledVector(v.d, l.raggio * 2);
          cam.up.copy(u);
          cam.lookAt(l.centro);
          cam.updateMatrixWorld();
          rt.viewport.set(v.x, v.y, v.lato, v.lato); rt.scissor.set(v.x, v.y, v.lato, v.lato);
          if (k === lavori.length - 1 && i === z.viste.length - 1) rt.texture.mipmapsAutoUpdate = true;
          renderer.setRenderTarget(rt);
          renderer.render(scenaCottura, cam);
        });
      });
      rt.scissorTest = false; rt.viewport.set(0, 0, largo, alto);
    }
    return { colore: rtColore.texture, normale: rtNormale ? rtNormale.texture : null };
  }
  // stato del renderer da rimettere com'era
  const prima = { rt: renderer.getRenderTarget(), auto: renderer.autoClear, alfa: renderer.getClearAlpha(), colore: renderer.getClearColor(new THREE.Color()) };
  renderer.autoClear = false;
  let sagome, cartoncini, cartelli;
  try {
    // sagome: le specie in una griglia (2 per lato), ognuna con le sue caselle × caselle foto
    const perLato = Math.ceil(Math.sqrt(righe)), tessera = caselle * px;
    sagome = immagine(perLato * tessera, Math.ceil(righe / perLato) * tessera, lavori.map((l, k) => {
      const x0 = (k % perLato) * tessera, y0 = Math.floor(k / perLato) * tessera, viste = [];
      for (let j = 0; j < caselle; j++) for (let i = 0; i < caselle; i++)
        viste.push({ d: direzione((i + 0.5) / caselle, (j + 0.5) / caselle, new THREE.Vector3()), x: x0 + i * px, y: y0 + j * px, lato: px });
      return { x: x0, y: y0, w: tessera, h: tessera, viste };
    }), true);
    Object.assign(sagome, { caselle, griglia: new THREE.Vector2(perLato, Math.ceil(righe / perLato)) });
    // cartoncini: una riga per specie, 4 foto: i tre fogli in piedi (0°, 60°, 120°) e quello steso (dall'alto)
    const pc = px * 2;
    cartoncini = immagine(4 * pc, righe * pc, lavori.map((l, k) => ({
      x: 0, y: k * pc, w: 4 * pc, h: pc,
      viste: [0, 1, 2, 3].map(c => {
        const a = c * Math.PI / 3;
        return { d: c < 3 ? new THREE.Vector3(Math.sin(a), 0, Math.cos(a)) : new THREE.Vector3(0, 1, 0), x: c * pc, y: k * pc, lato: pc };
      }),
    })), true);
    cartoncini.griglia = new THREE.Vector2(4, righe);
    // cartelli: una riga per specie, 4 foto da quattro altezze (sempre dallo stesso lato). Larghe quanto le caselle delle
    // sagome: con la metà dei pixel la trasparenza rimpicciolita si rialzava meno, e le palme si sfilacciavano
    const pb = px;
    cartelli = immagine(QUOTE_CARTELLI.length * pb, righe * pb, lavori.map((l, k) => ({
      x: 0, y: k * pb, w: QUOTE_CARTELLI.length * pb, h: pb,
      viste: QUOTE_CARTELLI.map((gradi, c) => {
        const a = gradi * Math.PI / 180;
        return { d: new THREE.Vector3(0, Math.sin(a), Math.cos(a)), x: c * pb, y: k * pb, lato: pb };
      }),
    })), true);
    cartelli.griglia = new THREE.Vector2(QUOTE_CARTELLI.length, righe);
  } finally {
    renderer.setRenderTarget(prima.rt);
    renderer.autoClear = prima.auto;
    renderer.setClearColor(prima.colore, prima.alfa);
    for (const l of lavori) { l.matColore.dispose(); if (l.matNormale) l.matNormale.dispose(); }
    matNormale.dispose(); matFondo.dispose(); quadroFondo.geometry.dispose();
  }
  // le tabelle per gli shader: centro e raggio di ogni specie, e l'altezza della chioma
  const tabella = [], cime = [];
  for (let k = 0; k < MAX_SPECIE; k++) {
    const l = lavori[Math.min(k, righe - 1)];
    tabella.push(new THREE.Vector4(l.centro.x, l.centro.y, l.centro.z, l.raggio)); cime.push(l.cima);
  }
  return {
    nomi: lavori.map(l => l.n), tabella, cime, sagome, cartoncini, cartelli, rt: tutti,
    // le immagini sulla scheda video (i materiali li butta chi butta le piante)
    libera() { for (const rt of tutti) rt.dispose(); },
  };
}

// ---------------------------------------------------------------- le forme
// il quadrato di 2 triangoli (posizioni da -0,5 a 0,5) che diventa la sagoma o il cartello
export const QUADRO = new THREE.PlaneGeometry(1, 1);
// i 4 fogli dei cartoncini: 4 quadrati come QUADRO, in z il numero del foglio (0, 1, 2 in piedi; 3 steso)
export const FOGLI = (() => {
  const pos = [], uv = [], nor = [], idx = [];
  for (let c = 0; c < 4; c++) {
    for (const [x, y] of [[-0.5, -0.5], [0.5, -0.5], [0.5, 0.5], [-0.5, 0.5]]) { pos.push(x, y, c); uv.push(x + 0.5, y + 0.5); nor.push(0, 0, 1); }
    idx.push(c * 4, c * 4 + 1, c * 4 + 2, c * 4, c * 4 + 2, c * 4 + 3);
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3));
  g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
  g.setIndex(idx);
  return g;
})();
// la forma per le copie di più specie: la stessa, con in più per ogni copia il numero della specie
export function formaConSpecie(forma, capienza) {
  const g = forma.clone();
  g.setAttribute('specie', new THREE.InstancedBufferAttribute(new Float32Array(Math.max(1, capienza)), 1));
  return g;
}

// ---------------------------------------------------------------- i materiali
// pezzi comuni ai tre: la tabella delle specie, la foto, la matrice della pianta
const GLSL_PIATTE_V = /* glsl */`
  attribute float specie;
  uniform vec4 tabella[${MAX_SPECIE}];   // per specie: centro xyz della pianta, raggio
  uniform vec2 griglia;                  // quante foto per lato nell'immagine
  varying vec2 vUvS;
` + GLSL_SFUMA_V;
const GLSL_MATRICE = /* glsl */`
  // la pianta è girata e allungata dalla sua matrice
  mat4 mP = modelMatrix;
  #ifdef USE_INSTANCING
    mP = mP * instanceMatrix;
  #endif
  vSfuma = quantoSfuma(mP[3].xyz);
  vec4 sg = tabella[int(specie + 0.5)];
`;
// il bordo della foto: da lontano le texture rimpicciolite fanno la media della trasparenza e la pianta si sfila: la si
// rialza un poco per ogni livello di riduzione, poi un bordo netto largo un pixel (anche da vicino, ingrandita)
const GLSL_RITAGLIO = /* glsl */`
  vec4 fc = fotoPianta();
  vec2 dimT = vec2(textureSize(tColore, 0));
  vec2 dxT = dFdx(vUvS * dimT), dyT = dFdy(vUvS * dimT);
  float livello = max(0.0, 0.5 * log2(max(dot(dxT, dxT), dot(dyT, dyT))));
  float al = fc.a * (1.0 + livello * 0.25);
  al = (al - 0.5) / max(fwidth(al), 1e-4) + 0.5;
  if (al < 0.5) discard;
  diffuseColor.rgb *= fc.rgb;
`;
// un Lambert (stessa luce delle piante vere) a cui il colore e la normale arrivano dalla foto
function materialePiatto(chiave, uniformi, vertici, parametriV, pixel, parametriF, normale) {
  const mat = new THREE.MeshLambertMaterial({ color: 0xffffff, side: THREE.DoubleSide });
  mat.onBeforeCompile = sh => {
    Object.assign(sh.uniforms, uniformi);
    sh.vertexShader = sh.vertexShader
      .replace('#include <common>', '#include <common>\n' + GLSL_PIATTE_V + parametriV)
      .replace('#include <begin_vertex>', GLSL_MATRICE + vertici)
      .replace('#include <fog_vertex>', GLSL_SFUMA_FUORI);
    sh.fragmentShader = sh.fragmentShader
      .replace('#include <common>', '#include <common>\nuniform sampler2D tColore;\nvarying vec2 vUvS;\n' + GLSL_SFUMA_F + parametriF
        + (parametriF.includes('fotoPianta') ? '' : 'vec4 fotoPianta() { return texture2D(tColore, vUvS); }\n'))
      .replace('#include <color_fragment>', '#include <color_fragment>\n' + GLSL_SFUMA_SCARTA + pixel + GLSL_RITAGLIO)
      .replace('#include <normal_fragment_maps>', normale);
  };
  // le uniform (immagini, fasce) cambiano da un materiale all'altro, il programma è lo stesso
  mat.customProgramCacheKey = () => chiave;
  return mat;
}
// la normale letta dalla foto, portata nel mondo con l'inversa trasposta (la pianta può essere schiacciata)
const GLSL_NORMALE_V = /* glsl */`
  mat3 nM = transpose(inverse(mat3(mP)));
  vNx = nM[0]; vNy = nM[1]; vNz = nM[2];
`;

// la sagoma: l (cuociLontane), fasce (Vector4, vedi `sfuma`)
export function materialeSagome(l, fasce) {
  return materialePiatto('sagome',
    { tColore: { value: l.sagome.colore }, tNormale: { value: l.sagome.normale }, tabella: { value: l.tabella }, griglia: { value: l.sagome.griglia }, caselle: { value: l.sagome.caselle }, sfuma: { value: fasce } },
    /* glsl */`
      // la camera vista dalla pianta: da lì la casella più vicina
      vec3 camL = (inverse(mP) * vec4(cameraPosition, 1.0)).xyz - sg.xyz;
      camL.y = max(camL.y, 0.0);
      vec3 aO = camL / max(1e-4, abs(camL.x) + abs(camL.y) + abs(camL.z));
      vec2 gO = vec2(aO.x + aO.z, aO.x - aO.z) * 0.5 + 0.5;
      vec2 cella = min(floor(gO * caselle), vec2(caselle - 1.0));
      vec3 dF = dirCasella((cella + 0.5) / caselle);
      vec3 rF = abs(dF.y) > 0.999 ? vec3(1.0, 0.0, 0.0) : normalize(vec3(dF.z, 0.0, -dF.x));
      vec3 uF = cross(dF, rF);
      // il quadrato sta di fronte alla direzione della foto (non della camera): così la foto combacia
      vec3 transformed = sg.xyz + (rF * position.x + uF * position.y) * 2.0 * sg.w;
      // la zona della specie nell'immagine, poi la casella
      vec2 zona = vec2(mod(specie + 0.5, griglia.x) - 0.5, floor((specie + 0.5) / griglia.x));
      vUvS = (zona + (cella + uv) / caselle) / griglia;
    ` + GLSL_NORMALE_V,
    /* glsl */`
      uniform float caselle;
      varying vec3 vNx, vNy, vNz;
      vec3 dirCasella(vec2 g) {
        vec2 p = g * 2.0 - 1.0;
        vec2 t = vec2(p.x + p.y, p.x - p.y) * 0.5;
        return normalize(vec3(t.x, 1.0 - abs(t.x) - abs(t.y), t.y));
      }
    `,
    '',
    'uniform sampler2D tNormale;\nvarying vec3 vNx, vNy, vNz;\n',
    /* glsl */`
      vec3 nP = texture2D(tNormale, vUvS).xyz * 2.0 - 1.0;
      normal = normalize((viewMatrix * vec4(normalize(mat3(vNx, vNy, vNz) * nP), 0.0)).xyz);
    `);
}

// i cartoncini. I fogli di taglio rispetto alla camera si spengono (a puntini, tra `taglio.x` e `taglio.y` per quelli in
// piedi, tra z e w per quello steso): di un foglio di taglio si vedrebbe solo una riga
export function materialeCartoncini(l, fasce) {
  return materialePiatto('cartoncini',
    { tColore: { value: l.cartoncini.colore }, tNormale: { value: l.cartoncini.normale }, tabella: { value: l.tabella }, griglia: { value: l.cartoncini.griglia }, cime: { value: l.cime }, sfuma: { value: fasce },
      taglio: { value: new THREE.Vector4(0.3, 0.5, 0.16, 0.36) } },
    /* glsl */`
      // il foglio: quelli in piedi girano di 60° l'uno dall'altro intorno al centro della pianta, quello steso sta
      // all'altezza della chioma. nC è da dove è stata presa la foto, rC e uC la destra e il su della foto
      float foglio = position.z;
      float aC = foglio * 1.0471976;
      bool steso = foglio > 2.5;
      vec3 nC = steso ? vec3(0.0, 1.0, 0.0) : vec3(sin(aC), 0.0, cos(aC));
      vec3 rC = steso ? vec3(1.0, 0.0, 0.0) : vec3(nC.z, 0.0, -nC.x);
      vec3 uC = steso ? vec3(0.0, 0.0, -1.0) : vec3(0.0, 1.0, 0.0);
      vec3 piedeC = steso ? vec3(sg.x, cime[int(specie + 0.5)], sg.z) : sg.xyz;
      vec3 transformed = piedeC + (rC * position.x + uC * position.y) * 2.0 * sg.w;
      vUvS = (vec2(foglio, specie) + uv) / griglia;
    ` + GLSL_NORMALE_V + /* glsl */`
      // quanto il foglio è di fronte alla camera (1) o di taglio (0), nel mondo
      vec3 nW = normalize(nM * nC);
      float fronte = abs(dot(nW, normalize(cameraPosition - (mP * vec4(piedeC, 1.0)).xyz)));
      vFronte = steso ? clamp((fronte - taglio.z) / (taglio.w - taglio.z), 0.0, 1.0) : clamp((fronte - taglio.x) / (taglio.y - taglio.x), 0.0, 1.0);
      vNc = nC;
    `,
    /* glsl */`
      uniform float cime[${MAX_SPECIE}];
      uniform vec4 taglio;
      varying vec3 vNx, vNy, vNz;
      flat varying float vFronte;
      flat varying vec3 vNc;
    `,
    /* glsl */`
      if (vFronte < 1.0 && granaFoglio() >= vFronte) discard;
    `,
    /* glsl */`
      uniform sampler2D tNormale;
      uniform vec2 griglia;
      varying vec3 vNx, vNy, vNz;
      flat varying float vFronte;
      flat varying vec3 vNc;
      // una grana a macchie ferme sul foglio (24 per lato della foto): il foglio si dirada come fogliame, e la trama
      // si muove con la pianta invece di restare ferma sullo schermo
      float granaFoglio() {
        uvec2 b = uvec2(floor(vUvS * griglia * 24.0));
        uint h = b.x * 0x8da6b343u ^ b.y * 0xd8163841u;
        h ^= h >> 15; h *= 0x2c1b3c6du; h ^= h >> 12; h *= 0x297a2d39u; h ^= h >> 15;
        return float(h & 0xffffu) / 65536.0;
      }
    `,
    /* glsl */`
      vec3 nP = texture2D(tNormale, vUvS).xyz * 2.0 - 1.0;
      // dal retro del foglio si vede l'altro lato della pianta: la normale si specchia nel foglio
      if (!gl_FrontFacing) nP = reflect(nP, vNc);
      normal = normalize((viewMatrix * vec4(normalize(mat3(vNx, vNy, vNz) * nP), 0.0)).xyz);
    `);
}

// i cartelli: sempre girati verso la camera; la foto è quella dell'altezza più vicina a quella da cui si guarda
export function materialeCartelli(l, fasce) {
  const q0 = QUOTE_CARTELLI[0], passo = QUOTE_CARTELLI[1] - QUOTE_CARTELLI[0];
  return materialePiatto('cartelli',
    { tColore: { value: l.cartelli.colore }, tNormale: { value: l.cartelli.normale }, tabella: { value: l.tabella }, griglia: { value: l.cartelli.griglia }, sfuma: { value: fasce } },
    /* glsl */`
      vec3 camL = (inverse(mP) * vec4(cameraPosition, 1.0)).xyz - sg.xyz;
      vec3 dB = normalize(camL);
      vec3 rB = abs(dB.y) > 0.999 ? vec3(1.0, 0.0, 0.0) : normalize(vec3(dB.z, 0.0, -dB.x));
      vec3 uB = cross(dB, rB);
      vec3 transformed = sg.xyz + (rB * position.x + uB * position.y) * 2.0 * sg.w;
      float gradi = degrees(asin(clamp(dB.y, 0.0, 1.0)));
      float quota = clamp((gradi - ${q0.toFixed(1)}) / ${passo.toFixed(1)}, 0.0, griglia.x - 1.0);
      vQuota = vec2(min(floor(quota), griglia.x - 2.0), 0.0);
      vQuota.y = quota - vQuota.x;
      vUvS = (vec2(vQuota.x, specie) + uv) / griglia;
      // da dove è stata presa la foto (mescolata tra le due): seno e coseno dell'altezza
      float aF = radians(${q0.toFixed(1)} + (vQuota.x + vQuota.y) * ${passo.toFixed(1)});
      vFoto = vec2(sin(aF), cos(aF));
    ` + GLSL_NORMALE_V.replace('vNx = nM[0]; vNy = nM[1]; vNz = nM[2];', 'vNx = nM * rB; vNy = nM * uB; vNz = nM * dB;'),
    'varying vec3 vNx, vNy, vNz;\nflat varying vec2 vQuota, vFoto;\n',
    '',
    /* glsl */`
      uniform vec2 griglia;
      uniform sampler2D tNormale;
      varying vec3 vNx, vNy, vNz;
      flat varying vec2 vQuota, vFoto;
      // la foto dell'altezza di sotto e quella di sopra, mescolate secondo l'altezza della camera
      vec4 fotoPianta() { return mix(texture2D(tColore, vUvS), texture2D(tColore, vUvS + vec2(1.0 / griglia.x, 0.0)), vQuota.y); }
    `,
    /* glsl */`
      vec3 nF = mix(texture2D(tNormale, vUvS).xyz, texture2D(tNormale, vUvS + vec2(1.0 / griglia.x, 0.0)).xyz, vQuota.y) * 2.0 - 1.0;
      // la normale cotta è nello spazio della pianta vista dalla foto: si prende rispetto alla foto (destra, su, verso
      // la camera) e si rimette uguale rispetto al cartello, che guarda la camera da qualunque lato
      vec3 dF = vec3(0.0, vFoto.x, vFoto.y), rF = vec3(1.0, 0.0, 0.0), uF = cross(dF, rF);
      vec3 nP = vec3(dot(nF, rF), dot(nF, uF), dot(nF, dF));
      normal = normalize((viewMatrix * vec4(normalize(mat3(vNx, vNy, vNz) * nP), 0.0)).xyz);
    `);
}

// per le prove: un'immagine cotta (l.sagome, l.cartoncini o l.cartelli, il colore) su una tela 2D
export function immagineCotta(renderer, l, quale = 'sagome') {
  const rt = l.rt.find(r => r.texture === l[quale].colore), w = rt.width, h = rt.height, buf = new Uint8Array(w * h * 4);
  renderer.readRenderTargetPixels(rt, 0, 0, w, h, buf);
  return { w, h, buf };
}
