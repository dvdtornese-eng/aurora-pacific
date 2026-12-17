// Aurora Squadron: Pacific 1942 — il dettaglio fine sul pilota (17/12). Davide: «lavora di più sulle texture, che siano
// realistiche un minimo». La texture di Meshy è una sola e morbida per tutto il corpo: da vicino (la ripresa del pilota nel
// trailer) la pelle è cera e il cuoio plastica. Qui, nel materiale, tre strati procedurali (niente file nuovi):
//   grana    rumore fine (pori sulla pelle, trama della stoffa, grana del cuoio) che scurisce e schiarisce il colore di ±17 %
//   macchie  variazioni larghe: pelle più rossa sulle guance e sul naso, cuoio consumato più chiaro, sporco scuro
//   rilievo  la stessa grana come rugosità della superficie (normale), e la lucentezza che cambia (la pelle brilla un poco)
// Sparisce da sola quando un pixel è più largo di una cella (fwidth): da lontano il pilota è come prima, senza sfarfallio.
// La pelle si riconosce dal colore (rosso > verde > blu, poco scuro): sul cuoio scuro e sulla tuta cambia solo grana e macchie.
import * as THREE from 'three';

const RUMORE = /* glsl */`
#define PD_GRANA_STOFFA 0.10
#define PD_GRANA_PELLE 0.12
float pdHash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float pdRum(vec2 p) {
  vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
  return mix(mix(pdHash(i), pdHash(i + vec2(1.0, 0.0)), f.x), mix(pdHash(i + vec2(0.0, 1.0)), pdHash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float pdGrana(vec2 uv) { return 0.55 * pdRum(uv * 700.0) + 0.3 * pdRum(uv * 1900.0 + 7.3) + 0.15 * pdRum(uv * 4300.0 + 3.1); }
`;

export function aggiungiDettaglio(materiale, tipo = 'usa', pulito = false) {
  if (materiale.userData.dettaglio) return materiale;
  materiale.userData.dettaglio = true;
  const rilievo = tipo === 'usa' ? 1.0 : 0.8;
  materiale.onBeforeCompile = sh => {
    sh.uniforms.pdRilievo = { value: rilievo };
    if (pulito) {   // colore del corpo sfumato (pilota-pulito.js), con un poco del dettaglio della texture
      sh.vertexShader = sh.vertexShader.replace('#include <common>', '#include <common>\nattribute vec3 pulito;\nattribute float pesoPulito;\nvarying vec3 vPulito;\nvarying float vPesoP;')
        .replace('#include <begin_vertex>', '#include <begin_vertex>\nvPulito = pulito; vPesoP = pesoPulito;');
      sh.fragmentShader = sh.fragmentShader.replace('#include <common>', '#include <common>\nvarying vec3 vPulito;\nvarying float vPesoP;');
    }
    sh.fragmentShader = sh.fragmentShader
      .replace('#include <common>', '#include <common>\nuniform float pdRilievo;\nfloat pdAltezza = 0.0, pdPelle = 0.0;\n' + RUMORE)
      .replace('#include <map_fragment>', `#include <map_fragment>
      ${pulito ? `{
        float lt = dot(diffuseColor.rgb, vec3(0.3, 0.55, 0.15)), lp = max(dot(vPulito, vec3(0.3, 0.55, 0.15)), 0.004);
        diffuseColor.rgb = mix(diffuseColor.rgb, vPulito * mix(1.0, clamp(lt / lp, 0.55, 1.5), 0.2), vPesoP);
      }` : ''}
      {
        // quanto lontano si è: una cella di 700 per unità di uv è fine se il pixel la copre due volte o più
        float larghezza = max(fwidth(vMapUv.x), fwidth(vMapUv.y)) * 700.0;
        float vicino = (1.0 - smoothstep(0.35, 1.1, larghezza))${pulito ? ' * (1.0 - 0.9 * vPesoP)' : ''};
        float g = pdGrana(vMapUv), larga = pdRum(vMapUv * 55.0) * 0.65 + pdRum(vMapUv * 160.0 + 2.0) * 0.35;
        vec3 c = diffuseColor.rgb;
        float lum = dot(c, vec3(0.3, 0.55, 0.15));
        pdPelle = smoothstep(0.02, 0.09, c.r - c.b) * step(c.g, c.r + 0.01) * smoothstep(0.12, 0.3, lum);
        // grana: scura e chiara attorno al colore (più forte sul cuoio e sulla stoffa)
        float k = mix(PD_GRANA_STOFFA, PD_GRANA_PELLE, pdPelle) * vicino;
        c *= 1.0 + (g - 0.5) * k;
        // macchie larghe: la pelle si arrossa a chiazze, il resto si consuma e si sporca
        float sfuma = ${pulito ? '(1.0 - vPesoP)' : '1.0'};
        c = mix(c, c * vec3(1.07, 0.90, 0.86), pdPelle * smoothstep(0.35, 0.75, larga) * 0.7 * sfuma);
        c *= 1.0 + (larga - 0.5) * mix(0.30, 0.12, pdPelle) * sfuma;
        diffuseColor.rgb = c;
        pdAltezza = (g - 0.5) * vicino * (0.6 + 0.4 * (1.0 - pdPelle));
      }`)
      .replace('#include <roughnessmap_fragment>', `#include <roughnessmap_fragment>
      roughnessFactor = clamp(roughnessFactor - pdPelle * 0.12 + (pdAltezza * 0.35), 0.35, 1.0);`)
      .replace('#include <normal_fragment_maps>', `#include <normal_fragment_maps>
      {
        // il rilievo dalla grana: la pendenza sullo schermo (come perturbNormalArb di three)
        vec3 dpx = dFdx(-vViewPosition), dpy = dFdy(-vViewPosition);
        vec3 r1 = cross(dpy, normal), r2 = cross(normal, dpx);
        float det = dot(dpx, r1);
        float dHx = dFdx(pdAltezza), dHy = dFdy(pdAltezza);
        vec3 grad = sign(det) * (dHx * r1 + dHy * r2);
        normal = normalize(abs(det) * normal - grad * 0.9 * pdRilievo${pulito ? ' * (1.0 - vPesoP)' : ''});
      }`);
  };
  materiale.customProgramCacheKey = () => 'pilota-dettaglio-' + tipo + (pulito ? '-p' : '');
  materiale.needsUpdate = true;
  return materiale;
}
