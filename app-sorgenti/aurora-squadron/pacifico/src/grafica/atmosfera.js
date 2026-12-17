// Aurora Squadron: Pacific 1942 — la prospettiva aerea al posto della nebbia di un colore (Davide 5/12: «Accendila
// subito»). Solo grafica, la simulazione non la vede.
//
// Prima la foschia era THREE.FogExp2: un colore solo, lo stesso in ogni direzione e a ogni quota. Verso il sole il
// cielo ha un bagliore chiaro e caldo, la foschia no: le isole lontane controsole restavano sagome più scure del cielo
// dietro. Ora:
//   - il colore della foschia è quello del cielo dietro al punto, con lo stesso gradiente e lo stesso bagliore del sole
//     dello sfondo (scena.js, creaCielo; senza il disco del sole): da lontano le cose si sciolgono nel cielo;
//   - il blu si perde prima del rosso (CANALI): a metà distanza isole e navi tirano all'azzurro, come nelle foto;
//   - verso l'alto l'aria si dirada (QUOTA_ARIA): da bassi le cime escono dalla foschia prima delle basi, e un aereo
//     sopra di noi resta più nitido di uno alla stessa distanza sotto.
// Quanta foschia c'è in orizzontale e verso il basso resta quella di prima (stessa formula esponenziale al quadrato,
// stessa densità del meteo): le distanze a cui le cose spariscono non cambiano, e con loro i dettagli delle isole che
// rilievi.js toglie dove la foschia li copre.
//
// I materiali di three (Lambert, Standard, Basic...) prendono la foschia dai pezzi di shader fog_*: qui si riscrivono una
// volta, prima che si compili qualunque materiale. I valori condivisi (colore del cielo, sole) sono Float32Array: three
// copia le uniform di ogni materiale da ShaderLib, ma un Float32Array lo passa per riferimento (non è un oggetto di
// three né un Array), così un solo aggiornamento a fotogramma vale per tutti.
import * as THREE from 'three';

// (17/12, Davide: «tutta la scena è bianca, il mare quasi bianco a strisce, le nuvole che riempiono lo schermo») l'alone del sole
// nel cielo, nella foschia e nel mare riflesso: largo (potenza 6) e stretto (potenza 90). Con 0,18 e 0,35 il cielo e la foschia
// verso il sole superavano il bianco su mezzo schermo e il bagliore della post-produzione (soglia 1,0, solo qualità media e alta:
// per questo nel cloud in bassa non si vedeva) li stendeva su tutto come un velo di latte. Ora l'alone resta sotto il bianco
// (strumenti/prova-mondo3d.mjs controlla i tre posti dove è scritto); il disco vero del sole (potenza 1800) è a parte
export const ALONE_SOLE = { largo: 0.07, stretto: 0.2 };
// il cielo, la foschia e il mare riflesso non vanno mai oltre questo (il bianco è 1,0): solo il disco del sole lo supera
export const TETTO_ALONE = '0.985';
// quota di scala della foschia (m): salendo di tanto l'aria è e volte più rada (foschia marina bassa)
export const QUOTA_ARIA = 1200;
// quanto in fretta si perde ogni canale (rosso, verde, blu): pesati sulla luminosità fanno circa 1, così la foschia
// complessiva resta quella del meteo. Già moltiplicati per log2(e): la GPU fa exp2 in un'istruzione sola
const CANALI = [0.85, 1.0, 1.25];
const CANALI_2 = `vec3(${CANALI.map(c => (c * Math.LOG2E).toFixed(5)).join(', ')})`;

const ATM = { cielo: new Float32Array([0.33, 0.55, 0.72]), sole: new Float32Array([0, 1, 0]), soleCol: new Float32Array(3) };
// da mettere fra le uniform di uno ShaderMaterial che usa glslAria()
export const UNIFORMI_ATM = { atmCielo: { value: ATM.cielo }, atmSole: { value: ATM.sole }, atmSoleCol: { value: ATM.soleCol } };

// quanta foschia per canale con spessore ottico t (densità × distanza × diradamento): la parte che si fa a ogni pixel
const GLSL_VELA = `vec3 atmVela(float t) { return 1.0 - exp2(-t * t * ${CANALI_2}); }`;

// le funzioni GLSL; col e dens: i nomi delle uniform del colore all'orizzonte e della densità (dichiarate da chi le usa)
//   atmColore(d)              il colore della foschia guardando nella direzione d (unitaria, nel mondo)
//   atmDirada(rel, sale)      quanto l'aria si dirada lungo il raggio fino al punto rel (dalla camera al punto, metri,
//                             nel mondo): 1 in piano e in discesa, meno salendo; sale 0: mai (le nuvole)
//   atmQuanta(rel, sale)      quanta foschia per canale fino al punto rel
//   atmFoschia(c, rel, sale)  il colore c visto attraverso la foschia
// Colore e diradamento cambiano piano da un punto all'altro: dove si può si calcolano ai vertici e passano interpolati
// (installaAtmosfera, nuvole, effetti); a ogni pixel resta solo atmVela, che segue la distanza esatta
export function glslAria(col, dens) {
  return /* glsl */`
uniform vec3 atmCielo, atmSole, atmSoleCol;
vec3 atmColore(vec3 d) {
  vec3 c = mix(${col}, atmCielo, smoothstep(0.0, 0.18, max(d.y, 0.0)));
  float s = max(dot(d, atmSole), 0.0), s2 = s * s;
  return min(c + atmSoleCol * (s2 * s2 * s2 * ${ALONE_SOLE.largo.toFixed(2)} + pow(s, 90.0) * ${ALONE_SOLE.stretto.toFixed(2)}), vec3(${TETTO_ALONE}));
}
float atmDirada(vec3 rel, float sale) {
  // la densità media lungo il raggio, salendo di rel.y con l'aria che si dirada: (1 - e^-k) / k, con k = salita / quota
  float k = sale * max(rel.y, 0.0) / ${QUOTA_ARIA.toFixed(1)};
  return k < 0.001 ? 1.0 - 0.5 * k : (1.0 - exp(-k)) / k;
}
${GLSL_VELA}
vec3 atmQuanta(vec3 rel, float sale) { return atmVela(${dens} * length(rel) * atmDirada(rel, sale)); }
vec3 atmFoschia(vec3 c, vec3 rel, float sale) {
  return mix(c, atmColore(rel / max(length(rel), 0.001)), atmQuanta(rel, sale));
}`;
}

let installata = false;
// riscrive i pezzi di shader della foschia di three e aggiunge le uniform condivise a tutti i materiali che la usano.
// Va chiamata prima che il renderer compili il primo materiale (creaScena, all'inizio).
// Ai vertici: la direzione dalla camera (vFogRel), il colore della foschia e il diradamento verso l'alto. A ogni pixel:
// la distanza esatta (length di vFogRel interpolato) e atmVela. Il colore e il diradamento interpolati sbagliano di
// pochissimo anche su un triangolo grande (cambiano piano con la direzione e la quota); la quantità di foschia no,
// perché cresce col quadrato della distanza: per questo quella resta per pixel, come nella nebbia di three
export function installaAtmosfera() {
  if (installata) return;
  installata = true;
  for (const k of Object.keys(THREE.ShaderLib)) {
    const u = THREE.ShaderLib[k].uniforms;
    if (u && u.fogColor) Object.assign(u, UNIFORMI_ATM);
  }
  const C = THREE.ShaderChunk;
  C.fog_pars_vertex = `#ifdef USE_FOG
  varying vec3 vFogRel;
  #ifdef FOG_EXP2
    varying vec3 vFogCol;
    varying float vFogDil;
    uniform vec3 fogColor;
    uniform float fogDensity;
    ${glslAria('fogColor', 'fogDensity')}
  #endif
#endif
`;
  // dalla camera al punto, nel mondo: mvPosition è nel riferimento della camera, la parte di rotazione di viewMatrix
  // trasposta lo riporta negli assi del mondo (la camera non è scalata)
  C.fog_vertex = `#ifdef USE_FOG
  vFogRel = mvPosition.xyz * mat3(viewMatrix);
  #ifdef FOG_EXP2
    vFogCol = atmColore(vFogRel / max(length(vFogRel), 0.001));
    vFogDil = atmDirada(vFogRel, 1.0);
  #endif
#endif
`;
  C.fog_pars_fragment = `#ifdef USE_FOG
  uniform vec3 fogColor;
  varying vec3 vFogRel;
  #ifdef FOG_EXP2
    uniform float fogDensity;
    varying vec3 vFogCol;
    varying float vFogDil;
    ${GLSL_VELA}
  #else
    uniform float fogNear;
    uniform float fogFar;
  #endif
#endif
`;
  C.fog_fragment = `#ifdef USE_FOG
  #ifdef FOG_EXP2
    gl_FragColor.rgb = mix(gl_FragColor.rgb, vFogCol, atmVela(fogDensity * length(vFogRel) * vFogDil));
  #else
    gl_FragColor.rgb = mix(gl_FragColor.rgb, fogColor, smoothstep(fogNear, fogFar, length(vFogRel)));
  #endif
#endif
`;
}

// a ogni fotogramma, dopo il meteo: colore del cielo, direzione e luce del sole come li ha lo sfondo
export function aggiornaAtmosfera(cieloMat) {
  const u = cieloMat.uniforms;
  ATM.cielo[0] = u.cielo.value.r; ATM.cielo[1] = u.cielo.value.g; ATM.cielo[2] = u.cielo.value.b;
  ATM.sole[0] = u.soleDir.value.x; ATM.sole[1] = u.soleDir.value.y; ATM.sole[2] = u.soleDir.value.z;
  ATM.soleCol[0] = u.soleCol.value.r; ATM.soleCol[1] = u.soleCol.value.g; ATM.soleCol[2] = u.soleCol.value.b;
}
