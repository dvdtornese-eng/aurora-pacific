// Le foglie delle piante «a ciuffi» (15/12, alberi nuovi: pacifico/ALBERI.md e REGOLE-GRAFICA.md regola 15).
// Le specie di piante.glb con il materiale a maschera (alphaMode MASK, vedi strumenti/prepara-alberi.mjs) sono fatte di
// cartoncini con la foto di un ciuffo, trasparente intorno. Al loro materiale (Lambert, di three) qui si aggiunge:
//   - il VENTO: tutta la pianta si piega e torna (più in cima che al piede), le foglie fremono. Quanto si muove ogni
//     vertice lo dice l'attributo _VENTO del modello (x: la pianta, y: le foglie). Ogni pianta ha la sua fase (dalla sua
//     posizione), così un boschetto non ondeggia a tempo come una coreografia. Lo stesso spostamento va nell'ombra
//     (materialeOmbra), altrimenti l'ombra resterebbe ferma sotto una chioma che si muove;
//   - la LUCE PASSANTE: guardando verso il sole le foglie si accendono un poco (la luce che passa attraverso una foglia
//     sottile), il segno più riconoscibile delle chiome vere controsole;
//   - le normali «a palla» del modello restano com'erano anche sul retro dei cartoncini (three le girerebbe: un ciuffo
//     visto da dietro diventerebbe scuro);
//   - la trasparenza che non si consuma da lontano: le immagini rimpicciolite (mipmap) mediano l'alfa e i ciuffi lontani
//     si sfilacciavano fino a sparire. Si alza l'alfa quanto più l'immagine è rimpicciolita (come in molti giochi).
// Il tempo del vento lo aggiorna scena.js a ogni fotogramma (VENTO.tempo). La roccia (opaca) non passa di qui.
import * as THREE from 'three';

export const VENTO = {
  tempo: { value: 0 },
  dir: { value: new THREE.Vector2(0.8, 0.6) },   // da dove a dove soffia (alisei: da nord-est verso sud-ovest più o meno)
  forza: { value: 1 },
};

const V_TESTA = /* glsl */`
attribute vec2 _vento;
uniform float ventoTempo;
uniform vec2 ventoDir;
uniform float ventoForza;
varying float vFoglia;
`;
// lo spostamento, nelle misure del modello (metri prima della scala della copia). Piega: fino al 3,5 % dell'altezza in
// cima (11 m di albero: una trentina di cm). Fremito: qualche centimetro lungo la normale, veloce
const V_SPOSTA = /* glsl */`
{
  vec3 sede = vec3(0.0);
  vec3 dirL = vec3(ventoDir.x, 0.0, ventoDir.y);
  #ifdef USE_INSTANCING
    sede = instanceMatrix[3].xyz;
    dirL = normalize(transpose(mat3(instanceMatrix)) * dirL);
  #endif
  float fase = dot(sede.xz, vec2(0.071, 0.053));
  float t = ventoTempo;
  float raffica = 0.7 + 0.3 * sin(t * 0.31 + fase * 0.4);
  float piega = raffica * (0.45 + 0.4 * sin(t * 1.05 + fase) + 0.15 * sin(t * 2.3 + fase * 1.7));
  float frem = sin(t * 6.3 + fase * 3.0 + dot(position, vec3(3.1, 2.3, 2.7))) * 0.6 + sin(t * 9.7 + dot(position, vec3(1.3, 4.1, 2.2))) * 0.4;
  transformed += dirL * (piega * _vento.x * max(position.y, 0.0) * 0.035 * ventoForza);
  transformed += normal * (frem * _vento.y * 0.045 * ventoForza * raffica);
  vFoglia = min(_vento.y * 4.0, 1.0);
}
`;
// l'alfa alzata secondo quanto è rimpicciolita l'immagine (livello di mipmap stimato dalle derivate delle UV)
const F_ALFA = /* glsl */`
#ifdef USE_MAP
{
  vec2 tUv = vMapUv * vec2(textureSize(map, 0));
  vec2 dx = dFdx(tUv), dy = dFdy(tUv);
  float lod = 0.5 * log2(max(max(dot(dx, dx), dot(dy, dy)), 1e-8));
  diffuseColor.a *= 1.0 + max(lod, 0.0) * 0.28;
}
#endif
`;
// la luce che passa: più forte guardando dritto verso il sole, solo sulle foglie (non sul legno)
const F_PASSA = /* glsl */`
#if NUM_DIR_LIGHTS > 0
{
  float verso = clamp(dot(-geometryViewDir, directionalLights[0].direction), 0.0, 1.0);
  float passa = pow(verso, 5.0) * 0.6 + pow(verso, 2.0) * 0.12;
  reflectedLight.directDiffuse += diffuseColor.rgb * directionalLights[0].color * passa * vFoglia;
}
#endif
`;

// aggiunge vento (sempre), luce passante e normali del modello (con `luce`) a un materiale di three
function vesti(mat, luce) {
  mat.onBeforeCompile = sh => {
    sh.uniforms.ventoTempo = VENTO.tempo;
    sh.uniforms.ventoDir = VENTO.dir;
    sh.uniforms.ventoForza = VENTO.forza;
    sh.vertexShader = sh.vertexShader
      .replace('#include <common>', '#include <common>\n' + V_TESTA)
      .replace('#include <begin_vertex>', '#include <begin_vertex>\n' + V_SPOSTA);
    let f = sh.fragmentShader
      .replace('#include <common>', '#include <common>\nvarying float vFoglia;')
      .replace('#include <map_fragment>', '#include <map_fragment>\n' + F_ALFA);
    if (luce) {
      f = f
        .replace('#include <normal_fragment_begin>', THREE.ShaderChunk.normal_fragment_begin.replace('normal *= faceDirection;', ''))
        .replace('#include <lights_fragment_end>', '#include <lights_fragment_end>\n' + F_PASSA);
    }
    sh.fragmentShader = f;
  };
  mat.customProgramCacheKey = () => (luce ? 'foglie-luce' : 'foglie-ombra');
  return mat;
}

// il materiale di una specie a ciuffi: Lambert con la sua immagine (trasparenza a maschera), due facce, colori dei vertici
// (l'ombra dentro la chioma), vento e luce passante
export function materialeFoglie(mappa, conColori) {
  return vesti(new THREE.MeshLambertMaterial({ map: mappa, alphaTest: 0.5, side: THREE.DoubleSide, vertexColors: !!conColori }), true);
}

// rifà le aggiunte su una copia (clone() di three non copia onBeforeCompile): per la forma media di terra.js
export function rivestiFoglie(mat) { return vesti(mat, true); }

// il materiale che le copie usano per fare ombra: la maschera dei ciuffi (senza, ogni cartoncino farebbe un'ombra
// quadrata) e lo stesso vento
export function materialeOmbra(mappa) {
  return vesti(new THREE.MeshDepthMaterial({ depthPacking: THREE.RGBADepthPacking, map: mappa, alphaTest: 0.5, side: THREE.DoubleSide }), false);
}

// la sola trasparenza che non si consuma, per i materiali della cottura delle sagome (sagome.js): GLSL da mettere dopo
// la lettura dell'immagine
export const GLSL_ALFA_LONTANA = F_ALFA;
