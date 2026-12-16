// Aurora Squadron: Pacific 1942 — i riflessi del sole nell'obiettivo (lens flare, 6/12). Solo grafica.
//
// Davide (6/12): «il sole deve essere con i flare, nel senso che quando il giocatore ci passa davanti e guarda il sole
// deve avere gli effetti flare tipici». Quando il sole è nell'inquadratura e si vede davvero:
//   - attorno al sole una stella di raggi sottili, un alone caldo e un anello iridato appena accennato
//   - lungo la retta che va dal sole al centro dello schermo (e oltre), i «fantasmi» delle lenti: dischi ed esagoni
//     (la forma del diaframma) tenui, ambra, verde acqua, viola
//   - il sole che esce dallo schermo spegne tutto in modo morbido (oltre il bordo per un terzo dello schermo)
// Se lo copre qualcosa (un aereo, il proprio aereo, una nuvola, un'isola, il telaio della cabina) i riflessi si
// spengono, e in parte se lo copre in parte (il bordo di una nuvola).
//
// Come si sa se il sole si vede: senza chiedere niente alla CPU. La scena è già disegnata nell'immagine a colori estesi
// della post-produzione (grafica/schermo.js), dove il disco del sole arriva fino a 6 volte il bianco e tutto il resto
// (cielo, nuvole, mare) sta sotto 1 (vedi il cielo in scena.js). Un passaggio grande UN pixel legge 13 punti attorno al
// sole: per ognuno quanto supera il bianco rispetto a quanto dovrebbe superarlo un sole libero in quel punto. La media
// è la visibilità, smorzata nel tempo (TAU) perché un'elica o una nuvola sfilacciata non la facciano sfarfallare. Il
// pixel resta sulla scheda: i riflessi (un'unica chiamata, quadrati sommati sopra l'immagine finita) lo leggono nel
// vertex shader e, se il sole è coperto, si chiudono in un punto (nessun pixel da colorare).
// Costo: due chiamate a fotogramma quando il sole è nell'inquadratura, zero quando non c'è. Solo con la
// post-produzione (qualità media e alta): in bassa, o col telefono in risparmio, non c'è l'immagine da cui misurare.

import * as THREE from 'three';

// smorzamento della visibilità (s): la metà in circa 50 ms
const TAU = 0.07;
// raggio del cerchio di misura attorno al centro del sole (radianti, circa 0,8°): dentro il disco pieno del cielo
const RAGGIO_MISURA = 0.014;
// quanto è forte tutto l'insieme (sopra l'immagine finita, dopo la curva di tono)
const FORZA = 1.0;

// i pezzi: k = dove stanno sulla retta sole → centro (0 sul sole, 1 al centro, 2 dalla parte opposta), lato (in
// altezze dello schermo), colore, tipo (0 stella, 1 disco, 2 esagono, 3 anello iridato), forza
const PEZZI = [
  { k: 0, lato: 0.62, colore: '#fff1d6', tipo: 0, forza: 0.55 },
  { k: 0, lato: 0.34, colore: '#ffffff', tipo: 3, forza: 0.055 },
  { k: 0.42, lato: 0.035, colore: '#ffcf8a', tipo: 1, forza: 0.16 },
  { k: 0.66, lato: 0.075, colore: '#8fe0c8', tipo: 2, forza: 0.07 },
  { k: 0.86, lato: 0.022, colore: '#ffe0a8', tipo: 1, forza: 0.14 },
  { k: 1.18, lato: 0.11, colore: '#b49aff', tipo: 2, forza: 0.045 },
  { k: 1.42, lato: 0.05, colore: '#ffb46a', tipo: 1, forza: 0.09 },
  { k: 1.72, lato: 0.17, colore: '#7fc6ff', tipo: 1, forza: 0.035 },
  { k: 2.05, lato: 0.065, colore: '#c8ff9a', tipo: 2, forza: 0.06 },
];

// i 13 punti di misura (in raggi): il centro, 6 a metà, 6 sul bordo
const PUNTI = [[0, 0]];
for (let i = 0; i < 6; i++) {
  const a = i * Math.PI / 3, b = a + Math.PI / 6;
  PUNTI.push([0.5 * Math.cos(a), 0.5 * Math.sin(a)], [Math.cos(b), Math.sin(b)]);
}

const VERTICE_PIENO = /* glsl */`
  varying vec2 vUv;
  void main() { vUv = position.xy * 0.5 + 0.5; gl_Position = vec4(position.xy, 0.0, 1.0); }`;

const MISURA = /* glsl */`
  uniform sampler2D tScena;
  uniform sampler2D tPrima;
  uniform vec2 uSole;       // il sole sullo schermo (0..1)
  uniform vec2 uRaggio;     // RAGGIO_MISURA in frazioni dello schermo (x, y)
  uniform float uLum;       // luminosità del colore del sole (soleCol del cielo)
  uniform float uMescola;   // quanto della misura nuova entra (smorzamento)
  const vec2 PUNTI[13] = vec2[13](${PUNTI.map(([x, y]) => `vec2(${x.toFixed(4)}, ${y.toFixed(4)})`).join(', ')});
  void main() {
    float somma = 0.0, peso = 0.0;
    for (int i = 0; i < 13; i++) {
      vec2 uv = uSole + PUNTI[i] * uRaggio;
      if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) continue;
      // quanto supera il bianco un sole libero in quel punto (il disco del cielo: pow(cos θ, 1800) · 6 ≈ e^(-900 θ²) · 6)
      float t = length(PUNTI[i]) * ${RAGGIO_MISURA.toFixed(4)};
      float atteso = max(uLum * 6.0 * exp(-900.0 * t * t), 0.05);
      float l = dot(texture2D(tScena, uv).rgb, vec3(0.2126, 0.7152, 0.0722));
      somma += clamp((l - 1.0) / atteso, 0.0, 1.0);
      peso += 1.0;
    }
    float prima = texture2D(tPrima, vec2(0.5)).r;
    float ora = peso > 0.0 ? smoothstep(0.08, 0.85, somma / peso) : prima;
    gl_FragColor = vec4(mix(prima, ora, uMescola), 0.0, 0.0, 1.0);
  }`;

const VERTICE_RIFLESSI = /* glsl */`
  uniform sampler2D tVista;
  uniform vec2 uSole;       // il sole in coordinate dello schermo (-1..1)
  uniform float uAspetto;   // larghezza / altezza
  uniform float uForza;     // forza del sole e uscita dallo schermo (CPU)
  attribute float aK, aLato, aTipo, aForza;
  attribute vec3 aColore;
  varying vec2 vQ;
  varying vec3 vColore;
  varying float vTipo, vAng;
  void main() {
    float f = texture2D(tVista, vec2(0.5)).r * uForza * aForza;
    vQ = position.xy; vColore = aColore * f; vTipo = aTipo;
    // la stella gira appena con la posizione del sole (come girando l'obiettivo)
    vAng = (uSole.x * 0.6 + uSole.y * 0.35);
    vec2 c = uSole * (1.0 - aK);
    vec2 p = c + vec2(position.x / uAspetto, position.y) * aLato;
    // sole coperto: il quadrato si chiude in un punto fuori dallo schermo, nessun pixel
    gl_Position = f < 0.002 ? vec4(2.0, 2.0, 2.0, 1.0) : vec4(p, 0.0, 1.0);
  }`;

const FRAMMENTO_RIFLESSI = /* glsl */`
  varying vec2 vQ;
  varying vec3 vColore;
  varying float vTipo, vAng;
  vec3 iride(float x) { return clamp(vec3(1.5 - abs(x * 4.0 - 3.0), 1.5 - abs(x * 4.0 - 2.0), 1.5 - abs(x * 4.0 - 1.0)), 0.0, 1.0); }
  void main() {
    float r = length(vQ);
    vec3 c;
    if (vTipo < 0.5) {
      // la stella: alone morbido, velo largo, sei raggi sottili e sei più deboli in mezzo
      float a = atan(vQ.y, vQ.x) + vAng;
      float raggi = pow(abs(cos(a * 3.0)), 90.0) + 0.35 * pow(abs(cos(a * 3.0 + 1.5708)), 160.0);
      float s = exp(-r * r * 60.0) * 0.9 + exp(-r * 5.0) * 0.12 + raggi * exp(-r * 3.2) * 0.55;
      c = vColore * s * (1.0 - smoothstep(0.85, 1.0, r));
    } else if (vTipo < 1.5) {
      // disco: bordo un po' più chiaro, come i fantasmi veri
      float s = (1.0 - smoothstep(0.8, 1.0, r)) * (0.55 + 0.45 * smoothstep(0.5, 0.95, r));
      c = vColore * s;
    } else if (vTipo < 2.5) {
      // esagono (il diaframma), girato di poco
      vec2 q = abs(mat2(0.966, -0.259, 0.259, 0.966) * vQ);
      float h = max(q.x * 0.866 + q.y * 0.5, q.y);
      float s = (1.0 - smoothstep(0.82, 0.98, h)) * (0.5 + 0.5 * smoothstep(0.45, 0.92, h));
      c = vColore * s;
    } else {
      // l'anello iridato attorno al sole
      float s = exp(-pow((r - 0.8) / 0.075, 2.0));
      c = vColore * s * iride(clamp((r - 0.68) / 0.24, 0.0, 1.0));
    }
    gl_FragColor = vec4(c, 0.0);
  }`;

export function creaLente(renderer) {
  const opz = { type: THREE.HalfFloatType, minFilter: THREE.NearestFilter, magFilter: THREE.NearestFilter, depthBuffer: false, stencilBuffer: false };
  const vista = [new THREE.WebGLRenderTarget(1, 1, opz), new THREE.WebGLRenderTarget(1, 1, opz)];
  let quale = 0, daCapo = true;
  const cam = new THREE.OrthographicCamera(-1, 1, 1, -1, 0, 1);

  // il passaggio di misura: un triangolo che copre il pixel
  const tri = new THREE.BufferGeometry();
  tri.setAttribute('position', new THREE.Float32BufferAttribute([-1, -1, 0, 3, -1, 0, -1, 3, 0], 3));
  const matMisura = new THREE.ShaderMaterial({
    uniforms: { tScena: { value: null }, tPrima: { value: null }, uSole: { value: new THREE.Vector2() }, uRaggio: { value: new THREE.Vector2() }, uLum: { value: 1 }, uMescola: { value: 1 } },
    vertexShader: VERTICE_PIENO, fragmentShader: MISURA, depthTest: false, depthWrite: false, toneMapped: false,
  });
  const scenaMisura = new THREE.Scene();
  const triMesh = new THREE.Mesh(tri, matMisura); triMesh.frustumCulled = false; scenaMisura.add(triMesh);

  // i riflessi: un quadrato per pezzo, tutti in un'unica chiamata
  const quad = new THREE.InstancedBufferGeometry();
  quad.setAttribute('position', new THREE.Float32BufferAttribute([-1, -1, 0, 1, -1, 0, 1, 1, 0, -1, 1, 0], 3));
  quad.setIndex([0, 1, 2, 0, 2, 3]);
  const att = (nome, n, f) => quad.setAttribute(nome, new THREE.InstancedBufferAttribute(new Float32Array(PEZZI.flatMap(f)), n));
  att('aK', 1, p => [p.k]); att('aLato', 1, p => [p.lato]); att('aTipo', 1, p => [p.tipo]); att('aForza', 1, p => [p.forza * FORZA]);
  att('aColore', 3, p => new THREE.Color(p.colore).toArray());   // sopra l'immagine finita: i colori come sono
  quad.instanceCount = PEZZI.length;
  const matRiflessi = new THREE.ShaderMaterial({
    uniforms: { tVista: { value: null }, uSole: { value: new THREE.Vector2() }, uAspetto: { value: 1 }, uForza: { value: 0 } },
    vertexShader: VERTICE_RIFLESSI, fragmentShader: FRAMMENTO_RIFLESSI,
    blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneFactor, blendEquation: THREE.AddEquation,
    transparent: true, depthTest: false, depthWrite: false, toneMapped: false,
  });
  const scenaRiflessi = new THREE.Scene();
  const riflessi = new THREE.Mesh(quad, matRiflessi); riflessi.frustumCulled = false; scenaRiflessi.add(riflessi);

  // (7/12) i due shader e i due pixel pronti subito, al caricamento. Prima nascevano la prima volta che il sole entrava
  // nello schermo, a metà volo: due programmi da compilare in quel fotogramma, uno scatto. Ognuno si compila col
  // bersaglio dove poi disegna (il pixel di misura o lo schermo): per three.js sono programmi diversi
  const bersaglio = renderer.getRenderTarget();
  renderer.initRenderTarget(vista[0]); renderer.initRenderTarget(vista[1]);
  renderer.setRenderTarget(vista[0]); renderer.compile(scenaMisura, cam);
  renderer.setRenderTarget(null); renderer.compile(scenaRiflessi, cam);
  renderer.setRenderTarget(bersaglio);

  const v = new THREE.Vector3(), d = new THREE.Vector3();
  let coperto = 0;   // quanto copre la cabina 2D (copertura, vedi sotto), smorzato come la misura
  return {
    // dopo che la post-produzione ha disegnato lo schermo. scenaHdr: l'immagine a colori estesi della scena;
    // soleDir: verso il sole; soleCol: il colore del sole del cielo (meteo.js lo abbassa col cielo coperto);
    // copertura(x, y): quanto copre in quel punto (0..1; x e y da 0 a 1 dall'angolo in alto a sinistra) ciò che sta
    // sopra la scena e l'immagine a colori estesi non vede, o null. Oggi la cabina 2D della visuale COCKPIT, che la
    // HUD disegna sopra il canvas (hud.js, coperturaCabina): col sole dietro un montante niente riflessi
    disegna(camera, scenaHdr, soleDir, soleCol, dt, copertura = null) {
      // il sole davanti alla camera? (direzione nello spazio della camera: davanti è z negativo)
      d.copy(soleDir).transformDirection(camera.matrixWorldInverse);
      const lum = 0.2126 * soleCol.r + 0.7152 * soleCol.g + 0.0722 * soleCol.b;
      let forza = d.z < -0.05 ? THREE.MathUtils.smoothstep(lum, 0.3, 0.75) : 0;
      if (forza > 0) {
        v.copy(camera.position).addScaledVector(soleDir, 1000).project(camera);
        const fuori = Math.max(Math.abs(v.x), Math.abs(v.y)) - 1;   // quanto è oltre il bordo (in mezzi schermi)
        forza *= 1 - THREE.MathUtils.smoothstep(fuori, 0, 0.6);
      }
      // il raggio del disco su cui si misura, in frazioni dell'altezza dello schermo
      const ty = Math.tan(RAGGIO_MISURA) / Math.tan(THREE.MathUtils.degToRad(camera.fov) / 2) * 0.5;
      if (forza > 0 && copertura) {
        // cinque punti sul disco del sole, con la stessa soglia morbida della misura (MISURA)
        const sx = v.x * 0.5 + 0.5, sy = 0.5 - v.y * 0.5, tx = ty / camera.aspect;
        const c = (copertura(sx, sy) + copertura(sx + tx, sy) + copertura(sx - tx, sy) + copertura(sx, sy + ty) + copertura(sx, sy - ty)) / 5;
        coperto = daCapo ? c : coperto + (c - coperto) * (1 - Math.exp(-dt / TAU));
        forza *= THREE.MathUtils.smoothstep(1 - coperto, 0.08, 0.85);
      } else coperto = 0;
      if (forza <= 0.001) { daCapo = true; return; }
      // la misura: dal pixel di prima a quello nuovo
      const prima = vista[quale], dopo = vista[quale ^ 1];
      const u = matMisura.uniforms;
      u.tScena.value = scenaHdr; u.tPrima.value = prima.texture;
      u.uSole.value.set(v.x * 0.5 + 0.5, v.y * 0.5 + 0.5);
      u.uRaggio.value.set(ty / camera.aspect, ty);
      u.uLum.value = lum;
      u.uMescola.value = daCapo ? 1 : 1 - Math.exp(-dt / TAU);
      daCapo = false;
      const autoClear = renderer.autoClear;
      renderer.autoClear = false;
      renderer.setRenderTarget(dopo);
      renderer.render(scenaMisura, cam);
      quale ^= 1;
      // i riflessi, sommati sopra lo schermo
      const r = matRiflessi.uniforms;
      r.tVista.value = dopo.texture; r.uSole.value.set(v.x, v.y); r.uAspetto.value = camera.aspect; r.uForza.value = forza;
      renderer.setRenderTarget(null);
      renderer.render(scenaRiflessi, cam);
      renderer.autoClear = autoClear;
    },
    // la qualità cambia o la post-produzione si spegne: si riparte senza smorzamento
    azzera() { daCapo = true; },
    // per le prove (?debug): quanto copre la cabina 2D il sole (0..1, smorzato)
    coperto: () => coperto,
    // per le prove (?debug): la visibilità del sole misurata nell'ultimo fotogramma (0..1), -1 se non misurata
    leggi() {
      if (daCapo) return -1;
      const px = new Uint16Array(4);
      renderer.readRenderTargetPixels(vista[quale], 0, 0, 1, 1, px);
      return THREE.DataUtils.fromHalfFloat(px[0]);
    },
  };
}
