// Aurora Squadron: Pacific 1942 — il disco dell'elica che gira (6/12).
//
// Davide (6/12): «l'elica non si deve praticamente vedere, si deve vedere quasi solo la sagoma, l'effetto realistico non
// c'è, devi farlo». Prima si vedevano le pale vere che giravano a 40-90 radianti al secondo: a 30-60 fotogrammi al
// secondo il giro tra un fotogramma e l'altro è quasi un quarto di giro, e le quattro pale sembravano ferme o lente,
// nitide, su un disco grigio quasi trasparente. Un'elica vera a 1.200-1.400 giri al minuto all'occhio è una velatura:
// in ogni punto del disco si vede la pala per la frazione di tempo in cui ci passa sopra.
//
// Qui le pale si nascondono (scena.js, vista e anima) e resta questo disco, disegnato in un solo passaggio:
//   - la velatura: in ogni raggio la frazione del giro coperta dalle pale (numero di pale × corda / circonferenza),
//     abbassata molto (FORZA), così vicino al mozzo è un'ombra appena scura e verso la punta quasi niente
//   - le punte gialle: un anello sottile, il bordo dell'elica, la «sagoma» che si nota
//   - le pale fantasma: le pale si indovinano appena, più scure in pochi spicchi che girano lentamente, come nelle
//     riprese dei film d'epoca (l'effetto stroboscopico)
//   - dentro l'ogiva niente (la copre lei), bordo esterno sfumato di un pixel
//   - visto di taglio (di fianco) un po' più marcato, se no un disco piatto sparirebbe del tutto
// Lo stesso disco serve per P-51D, F4U e P-47 e, specchiato, per la seconda elica del P-38 (che gira al contrario).
// Il profilo delle pale è quello di grafica/mustang.js (geometriaPala, usata da tutti gli aerei pilotabili).

import * as THREE from 'three';

// quanto si vede, al massimo: 1 sarebbe la velatura fisica (fino a un terzo di grigio vicino al mozzo con quattro pale)
const FORZA = 0.32;
// quanto girano gli spicchi più scuri (radianti al secondo, più giri del motore = un po' più veloci)
export const GIRO_FANTASMI = { base: 1.4, giri: 1.6 };

// raggio della geometria: il disco va scalato a raggio vero / RAGGIO_DISCO
export const RAGGIO_DISCO = 1;

const vertice = /* glsl */`
  varying vec2 vP;
  varying vec3 vN, vVista;
  #include <common>
  #include <logdepthbuf_pars_vertex>
  void main() {
    vP = position.xy;
    vec4 mv = modelViewMatrix * vec4(position, 1.0);
    vN = normalMatrix * vec3(0.0, 0.0, 1.0); vVista = -mv.xyz;
    gl_Position = projectionMatrix * mv;
    #include <logdepthbuf_vertex>
  }`;

const frammento = /* glsl */`
  uniform float uPale;      // numero di pale
  uniform float uFase;      // rotazione degli spicchi scuri (radianti)
  uniform float uForza;     // 0..1: la visuale (cabina, muso) e i giri
  uniform float uFantasmi;  // quanto si vedono gli spicchi (meno con più giri)
  uniform float uMozzo;     // raggio dell'ogiva, in frazioni del raggio
  uniform vec3 uScuro;
  uniform vec3 uPunta;
  varying vec2 vP;
  varying vec3 vN, vVista;
  #include <common>
  #include <logdepthbuf_pars_fragment>
  void main() {
    #include <logdepthbuf_fragment>
    float r = length(vP);
    // sfumatura del bordo: un pixel e mezzo, ma non di più (di taglio fwidth diventa enorme e cancellerebbe il disco)
    float aa = min(fwidth(r) * 1.5, 0.06) + 1e-4;
    // la corda della pala (m, su un'elica di 1,70 m) lungo il raggio, come geometriaPala: 0,11 al mozzo, 0,27 a metà,
    // 0,15 in punta
    float corda = 0.11 + 0.16 * smoothstep(0.12, 0.45, r) - 0.12 * smoothstep(0.7, 1.0, r);
    float copre = clamp(uPale * corda / (6.2832 * max(r, 0.1) * 1.70), 0.0, 1.0);
    // le pale fantasma: uPale spicchi stretti che girano
    float ang = atan(vP.y, vP.x);
    float spicchi = pow(0.5 + 0.5 * cos(uPale * (ang - uFase)), 8.0);
    float a = copre * (1.0 + uFantasmi * 1.6 * spicchi);
    // le punte gialle (da 0,895 a 1 del raggio): un anello, più marcato sul bordo esterno
    float punta = smoothstep(0.885 - aa, 0.905 + aa, r);
    vec3 colore = mix(uScuro, uPunta, punta);
    a = mix(a, 0.22 * uPale / 4.0 * (0.7 + 0.3 * smoothstep(0.93, 0.99, r)) * (1.0 + uFantasmi * 0.8 * spicchi), punta);
    // dentro l'ogiva niente, fuori dal disco niente (bordo sfumato di un pixel e mezzo)
    a *= smoothstep(uMozzo, uMozzo + 0.05, r) * (1.0 - smoothstep(1.0 - aa, 1.0, r));
    // di taglio il disco è una linea sottile e sparirebbe: lo sguardo radente attraversa più «pale» (fino a 3 volte),
    // così di profilo resta un'ellisse appena accennata, come le eliche vere viste di fianco
    float obliquo = clamp(1.0 / max(abs(dot(normalize(vN), normalize(vVista))), 0.2), 1.0, 3.0);
    gl_FragColor = vec4(colore, min(a * obliquo * uForza * ${FORZA.toFixed(3)}, 0.5));
    #include <tonemapping_fragment>
    #include <colorspace_fragment>
  }`;

// un materiale per aereo: uPale cambia da un aereo all'altro (scena.js, usaModello)
export function creaMaterialeElica() {
  return new THREE.ShaderMaterial({
    uniforms: {
      uPale: { value: 4 }, uFase: { value: 0 }, uForza: { value: 1 }, uFantasmi: { value: 1 }, uMozzo: { value: 0.11 },
      uScuro: { value: new THREE.Color('#151515') }, uPunta: { value: new THREE.Color('#e8b81c') },
    },
    vertexShader: vertice, fragmentShader: frammento,
    transparent: true, depthWrite: false, side: THREE.DoubleSide,
  });
}

export function creaGeometriaElica() {
  return new THREE.CircleGeometry(RAGGIO_DISCO, 64);
}

// ---- (9/12) le eliche degli altri aerei: lo stesso disco, a istanze (una chiamata di disegno per tutte) ----
// Davide (9/12, sul trailer): «quasi tutte le eliche di tutti gli aerei avevano le eliche bloccate». I modelli Meshy degli
// altri aerei hanno le pale dentro la forma: in volo si tagliano via (grafica/carrelli.js, perVolo) e al loro posto gira
// questo disco. Ogni copia porta i suoi dati nel colore di istanza, perché il ritaglio (grafica/ritaglio.js) sposta
// matrici e colori insieme quando compatta le copie: r = fase iniziale (0..1 del giro), g = pale / 8, b = punte
// (0 gialle americane, 1 rosse giapponesi). uTempo fa girare gli spicchi; uForza, uFantasmi e uGiro li alza il trailer.
const verticeIstanze = /* glsl */`
  varying vec2 vP;
  varying vec3 vN, vVista, vDisco;
  #include <common>
  #include <logdepthbuf_pars_vertex>
  void main() {
    vP = position.xy;
    mat4 m = mat4(1.0);
    #ifdef USE_INSTANCING
      m = instanceMatrix;
    #endif
    #ifdef USE_INSTANCING_COLOR
      vDisco = instanceColor;
    #else
      vDisco = vec3(0.0, 0.5, 0.0);
    #endif
    vec4 mv = modelViewMatrix * m * vec4(position, 1.0);
    vN = mat3(modelViewMatrix) * mat3(m) * vec3(0.0, 0.0, 1.0); vVista = -mv.xyz;
    gl_Position = projectionMatrix * mv;
    #include <logdepthbuf_vertex>
  }`;

const frammentoIstanze = frammento
  .replace('uniform float uPale;      // numero di pale\n', '')
  .replace('uniform float uFase;      // rotazione degli spicchi scuri (radianti)\n', 'uniform float uTempo, uGiro;\n')
  .replace('uniform vec3 uPunta;', 'uniform vec3 uPunta, uPuntaRossa;')
  .replace('varying vec3 vN, vVista;', 'varying vec3 vN, vVista, vDisco;')
  .replace('#include <logdepthbuf_fragment>', `#include <logdepthbuf_fragment>
    float uPale = floor(vDisco.g * 8.0 + 0.5);
    float uFase = vDisco.r * 6.2832 + uTempo * uGiro;`)
  .replace('vec3 colore = mix(uScuro, uPunta, punta);', 'vec3 colore = mix(uScuro, mix(uPunta, uPuntaRossa, vDisco.b), punta);');

export function creaMaterialeElicheIstanze() {
  return new THREE.ShaderMaterial({
    uniforms: {
      uTempo: { value: 0 }, uGiro: { value: GIRO_FANTASMI.base + GIRO_FANTASMI.giri * 0.6 }, uForza: { value: 1 },
      uFantasmi: { value: 1 }, uMozzo: { value: 0.13 },
      uScuro: { value: new THREE.Color('#151515') }, uPunta: { value: new THREE.Color('#e8b81c') },
      uPuntaRossa: { value: new THREE.Color('#a8321f') },
    },
    vertexShader: verticeIstanze, fragmentShader: frammentoIstanze,
    transparent: true, depthWrite: false, side: THREE.DoubleSide,
  });
}
