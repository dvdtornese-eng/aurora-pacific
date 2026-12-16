// Aurora Squadron: Pacific 1942 — l'uomo di coperta (16/12). Solo grafica.
//
// Davide (16/12): «i modelli umani devono sembrare più umani». Il personale di coperta, il segnalatore dell'atterraggio (LSO) e
// il segnalatore della catapulta erano scatole (torso a blocco, braccia a bastone, testa a palla). Qui un uomo di 1,76 m con le
// misure vere: spalle larghe il doppio della testa, collo, naso e orecchie, cosce e polpacci che si stringono, stivali, braccia
// piegate al gomito con mani di 18 cm (non più grosse della faccia), e l'elmo di stoffa coi occhialoni alzati del personale
// di coperta. Circa 520 triangoli, una geometria sola con i colori nei vertici.
//
// Guarda verso −z (come tutto il gioco). Il colore della maglia si può lasciare all'istanza: `tinta` 1 nei punti della maglia e
// dell'elmo, e `materialeUomini()` fa moltiplicare quei punti per il colore dell'istanza (setColorAt); gli altri colori restano.
import * as THREE from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';

// (16/12) `leggero`: meno lati nei tubi e nelle sfere (circa la metà dei triangoli), per chi sta in tanti nella scena
let RID = 1;
const Y = new THREE.Vector3(0, 1, 0), v = new THREE.Vector3(), q = new THREE.Quaternion();
const PELLE = [0.78, 0.58, 0.44], STIVALI = [0.12, 0.1, 0.09], OCCHIALI = [0.1, 0.1, 0.11], LENTI = [0.45, 0.55, 0.5], CAPELLI = [0.16, 0.11, 0.08], LABBRA = [0.55, 0.3, 0.27], BIANCO = [0.9, 0.9, 0.88];

// una forma con i colori nei vertici (color) e un numero `tinta` (1 = prende il colore dell'istanza)
function colora(g, c, tinta = 0) {
  const n = g.attributes.position.count, col = new Float32Array(n * 3), t = new Float32Array(n);
  for (let i = 0; i < n; i++) { col[i * 3] = c[0]; col[i * 3 + 1] = c[1]; col[i * 3 + 2] = c[2]; t[i] = tinta; }
  g.setAttribute('color', new THREE.BufferAttribute(col, 3));
  g.setAttribute('tinta', new THREE.BufferAttribute(t, 1));
  g.deleteAttribute('uv');
  return g;
}
// a quale pezzo appartiene un punto: 0 busto e testa, 1 e 2 gamba sinistra e destra, 3 e 4 braccio sinistro e destro (il vertex
// shader di materialeUomini li muove attorno all'anca e alla spalla)
const osso = (gs, o) => { for (const g of [].concat(gs)) g.setAttribute('osso', new THREE.BufferAttribute(new Float32Array(g.attributes.position.count).fill(o), 1)); return gs; };

// un tubo da a a b, largo r0 in a e r1 in b
function tubo(a, b, r0, r1, c, tinta, seg = 7) {
  v.set(b[0] - a[0], b[1] - a[1], b[2] - a[2]);
  const g = new THREE.CylinderGeometry(r1, r0, v.length(), Math.max(4, Math.round(seg * RID)), 1);
  g.applyQuaternion(q.setFromUnitVectors(Y, v.normalize()));
  g.translate((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2);
  return colora(g, c, tinta);
}
const ovale = (p, rx, ry, rz, c, tinta, seg = 8, anelli = 6) => colora(new THREE.SphereGeometry(1, Math.max(4, Math.round(seg * RID)), Math.max(3, Math.round(anelli * (RID < 1 ? 0.67 : 1)))).scale(rx, ry, rz).translate(p[0], p[1], p[2]), c, tinta);

// un braccio piegato appeso alla spalla (0,0,0): dall'alto in basso lungo −y, il gomito un po' indietro, la mano un po' avanti.
// lato −1 o 1 dice solo da che parte la mano guarda
function braccio(manica, tinta, guanto, o = 0) {
  return osso([tubo([0, 0, 0], [0.02, -0.28, 0.025], 0.056, 0.046, manica, tinta), tubo([0.02, -0.28, 0.025], [0.005, -0.53, -0.04], 0.046, 0.036, manica, tinta),
    ovale([0.003, -0.6, -0.055], 0.036, 0.065, 0.026, guanto, 0, 6, 5)], o);
}

// L'uomo intero. opzioni: maglia [r,g,b] (con tinta: 1 il colore lo mette l'istanza), pantaloni, elmo [r,g,b] o null (capelli),
// occhialoni (sull'elmo), braccia [sinistro, destro]: quali mettere (le altre le attacca chi le vuole muovere: `bracciaUomo`)
export function uomoGeometria({ maglia = [0.9, 0.9, 0.9], tinta = 0, pantaloni = [0.3, 0.3, 0.24], elmo = null, occhialoni = false, braccia = [true, true], guanti = null, leggero = false, senzaVolto = false } = {}) {
  RID = leggero ? 0.6 : 1;
  const el = elmo || maglia, tel = elmo ? 0 : tinta, mano = guanti || PELLE, p = [];
  for (const l of [-1, 1]) {
    p.push(...osso([tubo([l * 0.1, 0.96, 0], [l * 0.105, 0.52, -0.012], 0.097, 0.07, pantaloni, 0, 7),          // coscia
      tubo([l * 0.105, 0.52, -0.012], [l * 0.1, 0.09, 0.004], 0.068, 0.05, pantaloni, 0, 7),             // polpaccio
      ovale([l * 0.1, 0.05, -0.035], 0.055, 0.05, 0.13, STIVALI, 0, 7, 4)], l < 0 ? 1 : 2),              // stivale
      ovale([l * 0.215, 1.385, 0], 0.075, 0.075, 0.07, maglia, tinta, 7, 5));                            // spalla
    if (braccia[l < 0 ? 0 : 1]) {
      const g = braccio(maglia, tinta, mano, l < 0 ? 3 : 4);
      // l'altra parte della mano e il gomito: le braccia partono dalla spalla e guardano un po' in fuori
      for (const m of g) { m.applyMatrix4(new THREE.Matrix4().makeRotationZ(-l * 0.1).setPosition(l * 0.26, 1.385, 0)); p.push(m); }
    }
  }
  p.push(ovale([0, 0.96, 0], 0.165, 0.085, 0.092, pantaloni, 0, 8, 5),                                     // bacino
    colora(new THREE.CylinderGeometry(0.2, 0.158, 0.56, Math.max(6, Math.round(10 * RID)), 1).scale(1, 1, 0.62).translate(0, 1.18, 0), maglia, tinta),   // busto
    tubo([0, 1.43, 0], [0, 1.495, -0.005], 0.082, 0.066, maglia, tinta, 8),                              // colletto
    tubo([0, 1.42, 0], [0, 1.52, -0.01], 0.056, 0.05, PELLE, 0, 7),                                      // collo
    ovale([0, 1.62, -0.005], 0.085, 0.108, 0.098, PELLE, 0, 9, 7));                                       // testa
  // (16/12) senzaVolto: per chi si vede solo da lontano (meccanici delle basi) niente naso, occhi, bocca, mento, sopracciglia e orecchie
  if (!senzaVolto) p.push(ovale([0, 1.595, -0.098], 0.016, 0.022, 0.028, PELLE, 0, 5, 4),                                       // naso
    ovale([-0.034, 1.628, -0.088], 0.017, 0.01, 0.01, BIANCO, 0, 5, 3), ovale([0.034, 1.628, -0.088], 0.017, 0.01, 0.01, BIANCO, 0, 5, 3),
    ovale([-0.034, 1.628, -0.095], 0.008, 0.008, 0.005, OCCHIALI, 0, 4, 3), ovale([0.034, 1.628, -0.095], 0.008, 0.008, 0.005, OCCHIALI, 0, 4, 3),   // occhi
    ovale([0, 1.562, -0.083], 0.024, 0.005, 0.01, LABBRA, 0, 6, 3),                                       // bocca
    ovale([0, 1.535, -0.062], 0.04, 0.028, 0.04, PELLE, 0, 6, 4),                                        // mento
    colora(new THREE.BoxGeometry(0.04, 0.009, 0.012).rotateZ(0.12).translate(-0.036, 1.646, -0.092), CAPELLI, 0), colora(new THREE.BoxGeometry(0.04, 0.009, 0.012).rotateZ(-0.12).translate(0.036, 1.646, -0.092), CAPELLI, 0),   // sopracciglia
    ovale([-0.088, 1.62, 0.0], 0.014, 0.03, 0.022, PELLE, 0, 5, 4), ovale([0.088, 1.62, 0.0], 0.014, 0.03, 0.022, PELLE, 0, 5, 4));  // orecchie
  // l'elmo di stoffa (mezza sfera con il bordo che scende dietro) oppure i capelli
  const cuffia = new THREE.SphereGeometry(1, 9, 5, 0, Math.PI * 2, 0, Math.PI * 0.52).scale(elmo ? 0.097 : 0.09, elmo ? 0.1 : 0.088, elmo ? 0.112 : 0.104).translate(0, 1.645, 0.004);
  p.push(colora(cuffia, el, tel));
  if (occhialoni) p.push(colora(new THREE.BoxGeometry(0.15, 0.036, 0.026).translate(0, 1.68, -0.1), OCCHIALI, 0),
    ovale([-0.036, 1.68, -0.116], 0.026, 0.02, 0.008, LENTI, 0, 5, 3), ovale([0.036, 1.68, -0.116], 0.026, 0.02, 0.01, LENTI, 0, 5, 3));
  for (const g of p) if (!g.attributes.osso) osso(g, 0);
  RID = 1;
  return mergeGeometries(p);
}

// un braccio da muovere (perno nella spalla): lungo −y a riposo. Per quelli orizzontali del segnalatore dell'atterraggio, lato ±1
// lo gira lungo ±x (poi si muove con rotation.z del perno)
export function bracciaUomo(manica, lato = 0, guanto = null) {
  const g = mergeGeometries(braccio(manica, 0, guanto || PELLE, 0));
  if (lato) g.applyMatrix4(new THREE.Matrix4().makeRotationZ(lato * Math.PI / 2));
  return g;
}

// il materiale: colori nei vertici, e dove `tinta` è 1 (maglia ed elmo) anche il colore dell'istanza. Il movimento sta nello shader:
// attributo di istanza `moto` (x: 0 fermo, 1 cammina, 2 saluta con il braccio destro alzato, 3 lavora con le braccia avanti, 4 corre; y: fase) e `uTempo` in
// userData.tempo.value (secondi). Anche gambe e braccia girano attorno all'anca e alla spalla, senza ossa e senza costo per la CPU
export function materialeUomini() {
  const m = new THREE.MeshLambertMaterial({ vertexColors: true }), tempo = { value: 0 };
  m.userData.tempo = tempo;
  m.onBeforeCompile = sh => {
    sh.uniforms.uTempo = tempo;
    sh.vertexShader = 'attribute float tinta;\nattribute float osso;\nattribute vec2 moto;\nuniform float uTempo;\n' + sh.vertexShader
      .replace('#include <color_vertex>', `#ifdef USE_COLOR_ALPHA
        vColor.a = 1.0;
      #endif
      vColor.rgb = color.rgb;
      #ifdef USE_INSTANCING_COLOR
        vColor.rgb *= mix(vec3(1.0), instanceColor.rgb, tinta);
      #endif`)
      .replace('#include <beginnormal_vertex>', `#include <beginnormal_vertex>
      float _a = 0.0, _sx = (osso < 1.5 || (osso > 2.5 && osso < 3.5)) ? -1.0 : 1.0;
      vec3 _pv = vec3(0.0);
      if (osso > 0.5 && moto.x > 0.5) {
        float ph = uTempo * 5.2 + moto.y;
        bool gamba = osso < 2.5;
        _pv = gamba ? vec3(_sx * 0.1, 0.96, 0.0) : vec3(_sx * 0.26, 1.385, 0.0);
        if (moto.x < 1.5) _a = gamba ? -_sx * 0.42 * sin(ph) : _sx * 0.38 * sin(ph);
        else if (moto.x < 2.5) { if (!gamba) _a = _sx > 0.0 ? 2.7 + 0.3 * sin(uTempo * 8.0 + moto.y) : 0.15; }
        else if (moto.x < 3.5) { if (!gamba) _a = 1.0 + 0.15 * sin(uTempo * 3.0 + moto.y); }          // lavora: le braccia avanti
        else { float pr = uTempo * 10.0 + moto.y; _a = gamba ? -_sx * 0.85 * sin(pr) : _sx * 0.7 * sin(pr); }   // corre
      }
      float _c = cos(_a), _s = sin(_a);
      objectNormal = vec3(objectNormal.x, _c * objectNormal.y - _s * objectNormal.z, _s * objectNormal.y + _c * objectNormal.z);`)
      .replace('#include <begin_vertex>', `#include <begin_vertex>
      { vec3 r = transformed - _pv; transformed = _pv + vec3(r.x, _c * r.y - _s * r.z, _s * r.y + _c * r.z); }`);
  };
  m.customProgramCacheKey = () => 'uomini-movimento';
  return m;
}
