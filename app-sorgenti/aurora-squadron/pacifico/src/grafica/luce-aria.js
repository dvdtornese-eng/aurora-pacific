// Aurora Squadron: Pacific 1942 — la luce nell'aria: nebbia bassa del mattino, arcobaleno dopo la pioggia, raggi di sole tra le
// nuvole. Solo grafica (16/12). Li regge grafica/meteo.js, che passa il cielo del momento a `aggiorna`.
//
// Tre disegni in tutto (uno ciascuno), spenti del tutto (visible = false) quando non servono, così il budget del telefono
// (150 chiamate) non cambia nei cieli normali. Niente particelle: teli e nastri continui.
//
//   nebbia bassa  due teli orizzontali a 35 e 85 m, grandi 14 km, che seguono la camera a scatti di 500 m. Le chiazze sono
//                 rumore fermo nel mondo (una texture di 128 punti, due letture) che scorre piano col vento. Sono disegnati
//                 con la profondità: quello che sta più in alto del telo (la cima di un monte) ne esce, quello che sta più
//                 in basso (il mare, le valli, le piste) resta sotto la nebbia. Così la nebbia riempie le valli delle isole.
//                 C'è all'alba e al mattino (sfuma dalle 7:12 alle 9:00), con la foschia alta di una missione, e mai
//                 sotto la pioggia; densità al massimo 0,6 (chiazze, mai un lenzuolo bianco) e da 350 a 900 m di quota sfuma:
//                 da sopra i 900 m si vede il mare, non un velo (17/12: a 1200 m prima era un mare di latte).
//   arcobaleno    un nastro di 7,5° tra 38° e 45,5° dal punto opposto al sole, più il secondario (50°–55°, più debole e coi
//                 colori rovesciati), grande come il cielo (7 km, segue la camera): si vede
//                 con il sole basso (sotto circa 42°) alle spalle e il cielo che ha appena piovuto: l'umido sale con la
//                 pioggia e cala in 70 s, l'arco vale se il cielo si è aperto. Sotto l'orizzonte sfuma.
//   raggi         sette teli stretti e lunghi che scendono dalle nuvole al mare lungo la direzione dei raggi di sole,
//                 davanti verso il sole. Con cielo a nuvole rotte (livello tra 0,2 e 1,7) e sole non troppo alto; più forti
//                 con la foschia. Più forti guardando verso il sole, ma si vedono anche di lato (17/12; prima solo di fronte).
import * as THREE from 'three';
import { rng } from '../sim/numeri.js';

const liscio = (a, b, x) => { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t); };
const RAGGIO_CIELO = 7000;

// ---------------------------------------------------------------- nebbia bassa
const QUOTE = [35, 85], LATO = 14000, GRIGLIA = 18;
function creaNebbia() {
  // rumore fermo: 128 x 128 punti a caso (due canali), ripetibile; la luce lo legge con la lineare
  const dati = new Uint8Array(128 * 128 * 4), caso = rng(1942);
  for (let i = 0; i < dati.length; i++) dati[i] = Math.floor(caso() * 256);
  // due passate di sfocatura 3x3 (ripetibile) e poi il contrasto si riallarga: chiazze morbide, non granelli
  for (let giro = 0; giro < 3; giro++) {
    const c = dati.slice();
    for (let y = 0; y < 128; y++) for (let x = 0; x < 128; x++) for (let k = 0; k < 4; k++) {
      let s = 0;
      for (let dy = -1; dy <= 1; dy++) for (let dx = -1; dx <= 1; dx++) s += c[(((y + dy) & 127) * 128 + ((x + dx) & 127)) * 4 + k];
      dati[(y * 128 + x) * 4 + k] = s / 9;
    }
  }
  for (let k = 0; k < 4; k++) {
    let lo = 255, hi = 0;
    for (let i = k; i < dati.length; i += 4) { lo = Math.min(lo, dati[i]); hi = Math.max(hi, dati[i]); }
    for (let i = k; i < dati.length; i += 4) dati[i] = (dati[i] - lo) * 255 / Math.max(1, hi - lo);
  }
  const tex = new THREE.DataTexture(dati, 128, 128, THREE.RGBAFormat);
  tex.wrapS = tex.wrapT = THREE.RepeatWrapping; tex.magFilter = tex.minFilter = THREE.LinearFilter; tex.needsUpdate = true;
  const pos = [], idx = [], liv = [];
  for (let k = 0; k < QUOTE.length; k++) {
    const base = pos.length / 3;
    for (let j = 0; j <= GRIGLIA; j++) for (let i = 0; i <= GRIGLIA; i++) {
      pos.push((i / GRIGLIA - 0.5) * LATO, QUOTE[k], (j / GRIGLIA - 0.5) * LATO); liv.push(k);
    }
    for (let j = 0; j < GRIGLIA; j++) for (let i = 0; i < GRIGLIA; i++) {
      const a = base + j * (GRIGLIA + 1) + i, b = a + 1, c = a + GRIGLIA + 1, d = c + 1;
      idx.push(a, c, b, b, c, d);
    }
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setAttribute('livello', new THREE.Float32BufferAttribute(liv, 1));
  g.setIndex(idx);
  const mat = new THREE.ShaderMaterial({
    uniforms: { rumore: { value: tex }, fitta: { value: 0 }, colore: { value: new THREE.Color('#d8dde0') }, soleCol: { value: new THREE.Color('#fff1d8') },
      soleDir: { value: new THREE.Vector3(0, 1, 0) }, tempo: { value: 0 } },
    vertexShader: `
      attribute float livello; varying vec3 vW; varying float vL;
      void main() { vec4 w = modelMatrix * vec4(position, 1.0); vW = w.xyz; vL = livello; gl_Position = projectionMatrix * viewMatrix * w; }`,
    fragmentShader: `
      uniform sampler2D rumore; uniform float fitta, tempo; uniform vec3 colore, soleCol, soleDir; varying vec3 vW; varying float vL;
      void main() {
        vec2 p = vW.xz, vento = vec2(1.0, 0.3) * tempo;
        vec4 a = texture2D(rumore, (p + vento * 4.0 + vL * 977.0) / 3600.0), b = texture2D(rumore, (p * 1.3 - vento * 7.0) / 900.0);
        float n = a.r * 0.5 + a.g * 0.3 + b.b * 0.2;
        // più fitta: più chiazze e più piene (due teli: quello alto un poco più rado)
        float soglia = 0.5 - 0.35 * fitta - 0.07 * vL;
        float dens = smoothstep(soglia, soglia + 0.4, n) * mix(0.3, 0.6, fitta) * mix(1.0, 0.7, vL);   // (17/12) al massimo 0,6: chiazze, mai un lenzuolo bianco
        vec3 rel = vW - cameraPosition; float d = length(rel);
        dens *= smoothstep(40.0, 420.0, d) * (1.0 - smoothstep(4800.0, 6800.0, d));
        dens *= 1.0 - smoothstep(350.0, 900.0, cameraPosition.y);   // (17/12, era 900–1700: a 1200 m il mare era un mare di latte) da sopra i 900 m si vede il mare, non un velo
        if (dens < 0.01) discard;
        float s = max(dot(rel / d, soleDir), 0.0);
        vec3 c = colore + soleCol * (pow(s, 5.0) * 0.22);
        gl_FragColor = vec4(c, dens);
      }`,
    transparent: true, depthWrite: false, fog: false,
  });
  const m = new THREE.Mesh(g, mat);
  m.frustumCulled = false; m.renderOrder = 2; m.visible = false;
  return m;
}

// ---------------------------------------------------------------- arcobaleno
function creaArco() {
  // l'arco principale (38°–45,5° dal punto opposto al sole) e quello secondario, più debole e con i colori rovesciati (50°–55°)
  const SEG = 96, BANDE = [[38 * Math.PI / 180, 45.5 * Math.PI / 180, 0], [50 * Math.PI / 180, 55 * Math.PI / 180, 1]], pos = [], par = [], idx = [];
  for (const [T0, T1, sec] of BANDE) {
    const base = pos.length / 3;
    for (let i = 0; i <= SEG; i++) for (let k = 0; k < 2; k++) {
      const f = i / SEG * Math.PI * 2, th = k ? T1 : T0;
      pos.push(RAGGIO_CIELO * Math.sin(th) * Math.cos(f), RAGGIO_CIELO * Math.sin(th) * Math.sin(f), RAGGIO_CIELO * Math.cos(th)); par.push(k, sec);
      if (i < SEG) { const a = base + i * 2; idx.push(a, a + 1, a + 2, a + 1, a + 3, a + 2); }
    }
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setAttribute('t', new THREE.Float32BufferAttribute(par, 2));
  g.setIndex(idx);
  const mat = new THREE.ShaderMaterial({
    uniforms: { forza: { value: 0 } },
    vertexShader: `attribute vec2 t; varying vec2 vT; varying float vY;
      void main() { vec4 w = modelMatrix * vec4(position, 1.0); vT = t; vY = (w.y - modelMatrix[3].y) / ${RAGGIO_CIELO.toFixed(1)}; gl_Position = projectionMatrix * viewMatrix * w; }`,
    fragmentShader: `uniform float forza; varying vec2 vT; varying float vY;
      void main() {
        // dal viola (dentro) al rosso (fuori); il secondario al contrario; il bordo del nastro sfuma
        float u = vT.y > 0.5 ? 1.0 - vT.x : vT.x;
        float h = 0.78 * (1.0 - u);
        vec3 c = clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
        float a = sin(3.14159 * vT.x);
        a = pow(a, 0.8) * forza * smoothstep(0.0, 0.08, vY) * (vT.y > 0.5 ? 0.38 : 1.0);   // sotto l'orizzonte niente
        if (a < 0.01) discard;
        gl_FragColor = vec4(mix(c, vec3(1.0), 0.18) * 0.95, a * 0.8);
      }`,
    transparent: true, depthWrite: false, fog: false, side: THREE.DoubleSide, blending: THREE.AdditiveBlending, toneMapped: false,
  });
  const m = new THREE.Mesh(g, mat);
  m.frustumCulled = false; m.renderOrder = 1; m.visible = false;
  return m;
}

// ---------------------------------------------------------------- raggi di sole
const RAGGI = 7, GIRO = 12000;
function creaRaggi() {
  const pos = [], idx = [];
  for (let i = 0; i < RAGGI; i++) { pos.push(-1, 0, i, 1, 0, i, -1, 1, i, 1, 1, i); idx.push(i * 4, i * 4 + 1, i * 4 + 2, i * 4 + 1, i * 4 + 3, i * 4 + 2); }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setIndex(idx);
  const base = Array.from({ length: RAGGI }, () => new THREE.Vector4());   // x, z del piede (sul mare), larghezza, forza
  const mat = new THREE.ShaderMaterial({
    uniforms: { base: { value: base }, soleDir: { value: new THREE.Vector3(0, 1, 0) }, soleCol: { value: new THREE.Color('#fff0d0') }, forza: { value: 0 }, tempo: { value: 0 }, alto: { value: 1000 } },
    vertexShader: `
      uniform vec4 base[${RAGGI}]; uniform vec3 soleDir; uniform float alto; varying vec3 vQ; varying vec3 vW;
      void main() {
        vec4 b = base[int(position.z)];
        // il raggio va dal piede (sul mare) su verso il sole fino alla base delle nuvole, alto metri più in alto
        vec3 piede = vec3(b.x, 0.0, b.y), cima = piede + soleDir * (alto / max(soleDir.y, 0.12));
        vec3 p = mix(piede, cima, position.y);
        // il nastro è largo (b.z) e sempre rivolto alla camera attorno al suo asse
        vec3 asse = normalize(cima - piede); vec3 alCam = cameraPosition - p;
        vec3 lato = normalize(cross(asse, alCam));
        p += lato * position.x * b.z;
        vW = p; vQ = vec3(position.x, position.y, position.z + fract(b.x * 0.0011 + b.y * 0.0017));
        gl_Position = projectionMatrix * viewMatrix * vec4(p, 1.0);
        if (b.w <= 0.0) gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
      }`,
    fragmentShader: `
      uniform vec3 soleDir, soleCol; uniform float forza, tempo; varying vec3 vQ; varying vec3 vW;
      void main() {
        float u = vQ.x, v = vQ.y;
        float bordo = smoothstep(1.0, 0.25, abs(u)), lungo = smoothstep(0.0, 0.25, v) * (1.0 - smoothstep(0.6, 1.0, v)) * 0.6 + 0.4 * (1.0 - v);
        float onda = 0.75 + 0.25 * sin(tempo * 0.4 + vQ.z * 9.0 + u * 3.0);
        vec3 d = normalize(vW - cameraPosition);
        float verso = 0.3 + 0.7 * pow(max(dot(d, soleDir), 0.0), 2.0);   // più forti verso il sole, ma si vedono anche di lato
        float dist = length(vW - cameraPosition);
        float a = bordo * lungo * onda * verso * forza * smoothstep(200.0, 1200.0, dist) * (1.0 - smoothstep(6000.0, 9000.0, dist));
        if (a < 0.005) discard;
        gl_FragColor = vec4(soleCol * 0.95, a * 0.6);
      }`,
    transparent: true, depthWrite: false, fog: false, side: THREE.DoubleSide, blending: THREE.AdditiveBlending, toneMapped: false,
  });
  const m = new THREE.Mesh(g, mat);
  m.frustumCulled = false; m.renderOrder = 2; m.visible = false;
  m.userData.base = base;
  return m;
}

// ---------------------------------------------------------------- il regista
export function creaLuceAria(scena) {
  const nebbia = creaNebbia(), arco = creaArco(), raggi = creaRaggi();
  scena.add(nebbia, arco, raggi);
  const ancore = (() => { const c = rng(1943); return Array.from({ length: RAGGI }, () => [c() * GIRO, c() * GIRO, 110 + c() * 190]); })();
  const anti = new THREE.Vector3(), Z = new THREE.Vector3(0, 0, 1);
  let umido = 0, strati = 2;
  const stato = { nebbia: 0, arco: 0, raggi: 0 };

  // c: { t, dt, ora, L (livello 0..3), pioggia 0..1, buio 0..1, soleDir, soleCol (THREE.Color), passa (quanto passa il sole 0..1),
  //      foschiaCol, foschiaProg (moltiplicatore della missione, 1 = normale), camera, prova: { arco, nebbia, raggi } (null o 0..1) }
  function aggiorna(c) {
    const { camera, soleDir, L } = c, prova = c.prova || {};
    umido = Math.max(c.pioggia, umido - Math.min(c.dt, 0.1) / 70);
    const sole = Math.max(0, soleDir.y), apertura = 1 - liscio(0.7, 1.5, L);
    // quanta nebbia bassa: mattino presto, foschia alta della missione, mai sotto la pioggia
    const mattino = 0.7 * (1 - liscio(7.2, 9.0, c.ora)) * liscio(4.6, 5.5, c.ora);
    const alta = liscio(1.3, 2.6, c.foschiaProg || 1);
    stato.nebbia = prova.nebbia ?? Math.max(mattino, alta) * (1 - liscio(1.2, 2.0, L)) * (1 - c.buio * 0.5);
    // arcobaleno: sole basso e aperto, appena dopo la pioggia
    stato.arco = prova.arco ?? Math.min(1, umido * 1.6) * apertura * (1 - liscio(0.62, 0.76, sole)) * liscio(0.04, 0.14, sole) * Math.min(1, c.passa * 2.2) * (1 - c.buio);
    // raggi: nuvole rotte, sole non troppo alto, più forti con la nebbia
    stato.raggi = prova.raggi ?? liscio(0.15, 0.55, L) * (1 - liscio(1.5, 2.0, L)) * (1 - liscio(0.55, 0.85, sole)) * liscio(0.05, 0.2, sole) * (0.55 + 0.45 * Math.max(stato.nebbia, 0)) * Math.min(1, c.passa * 3) * (1 - c.buio);

    const cp = camera.position;
    nebbia.visible = stato.nebbia > 0.03;
    if (nebbia.visible) {
      nebbia.position.set(Math.round(cp.x / 500) * 500, 0, Math.round(cp.z / 500) * 500);
      const u = nebbia.material.uniforms;
      u.fitta.value = Math.min(1, stato.nebbia); u.tempo.value = c.t % 3000;
      u.colore.value.copy(c.foschiaCol).lerp(c.soleCol, 0.12).multiplyScalar(1.04); u.soleCol.value.copy(c.soleCol); u.soleDir.value.copy(soleDir);
      nebbia.geometry.setDrawRange(0, strati * GRIGLIA * GRIGLIA * 6);
    }
    arco.visible = stato.arco > 0.02;
    if (arco.visible) {
      arco.position.copy(cp);
      anti.copy(soleDir).negate();
      arco.quaternion.setFromUnitVectors(Z, anti);
      arco.material.uniforms.forza.value = stato.arco;
    }
    raggi.visible = stato.raggi > 0.03;
    if (raggi.visible) {
      const u = raggi.material.uniforms, b = raggi.userData.base;
      u.soleDir.value.copy(soleDir); u.soleCol.value.copy(c.soleCol).lerp(new THREE.Color('#ffffff'), 0.35); u.forza.value = stato.raggi; u.tempo.value = c.t % 1000;
      // i piedi dei raggi: dentro il cielo davanti verso il sole (entro ±55° dall'azimut del sole), fermi nel mondo e riportati vicino alla camera
      const az = Math.atan2(soleDir.z, soleDir.x);
      u.alto.value = 900 + 500 * (1 - Math.min(1, stato.nebbia));
      for (let i = 0; i < RAGGI; i++) {
        const a = ancore[i], ang = az + (a[0] / GIRO - 0.5) * 3.6, d = 1500 + (a[1] / GIRO) * 3500;
        // la posizione dipende dalla camera (come se i raggi stessero sempre davanti): scorre piano col tempo
        const x = cp.x + Math.cos(ang) * d + Math.sin(c.t * 0.05 + i) * 60, z = cp.z + Math.sin(ang) * d;
        b[i].set(x, z, a[2], 1);
      }
    }
  }
  return { aggiorna, risparmia: n => { strati = n >= 2 ? 1 : 2; }, stato: () => stato, reimposta: () => { umido = 0; } };
}
