// Aurora Squadron: Pacific 1942 — i segni sopra i bersagli (27/11): rombi, angoli, anticipo e barre della vita.
// Solo grafica: legge la partita e non la cambia, quindi qui si usa Math liberamente.
//
// Davide (27/11): «ogni segno dei nemici rosso, che sia a terra, una nave o in aria. I segni non devono vedersi tutti
// insieme: per quello c'è la mappa in basso a sinistra. Segnalamelo quando arrivo entro una certa distanza o quando è
// proprio davanti al mio mirino». E prima: «i rombi sopra nemici e amici si disegnano davanti al mio aereo quando ci
// passo sopra».
//
//   chi ha il segno   chi è entro VICINO metri (aerei 900, a terra 500, navi 1000), più al massimo 3 di quelli
//                     proprio davanti al mirino (cono di 5°, fino a OLTRE metri); in tutto al massimo 4 sul telefono
//                     e 6 sugli altri: prima quelli davanti al mirino, poi i più vicini. Il resto lo dice la minimappa
//   colori            ogni nemico rosso (aerei, navi, contraerea, bersagli a terra), gli amici del colore della squadra
//   lontano (>1,5 km) un piccolo rombo pieno sopra il bersaglio
//   medio             un rombo vuoto intorno al bersaglio, grande quanto lui sullo schermo (al massimo 72 px); il
//                     principale, che oltre i 600 m ha il rombo vuoto dell'anticipo, ha invece quello pieno sopra
//   vicino (<600 m)   il bersaglio principale (il migliore nel cono di 12° entro 1,5 km: più largo di quello dei
//                     segni, così l'aiuto alla mira resta lo stesso) ha quattro angoli che si stringono (al massimo
//                     90 px)
//   anticipo          il principale, fino a 1,5 km, ha il rombo dell'anticipo: dove mirare perché i colpi lo
//                     incontrino, contando dove sarà e quanto cadono i colpi nel frattempo (3/12: prima solo sotto i
//                     600 m, dove la caduta è di un metro e mezzo; da lontano si tirava a occhio e i colpi passavano
//                     sotto e dietro). Il punto al centro si riempie quando la mira è giusta
//   barra della vita  sottile e piccola, solo sul principale e SOTTO gli angoli: passando dietro l'ala sparisce prima
//                     del segno, non galleggia sopra l'aereo
//   segnali radio     un anello che lampeggia sul punto di cui parla la radio, solo oltre 2 km e lontano dal mirino
//                     (lo decide hud.js: il nome e la distanza restano scritti lì)
//   linee (N3, 15/12) «come la linea del tiro in FIFA», solo al livello di aiuto Facile (vista.aiuto, D9) e solo sul principale:
//                     · la traiettoria prevista dell'aereo nemico: puntini rossi che partono da lui e vanno dove sarà
//                       nel prossimo secondo e mezzo (3 s da 1,2 km), dalla sua velocità e dalla sua virata (stimata
//                       dal cambio di direzione tra un passo e l'altro); si assottigliano e sbiadiscono, in fondo un
//                       anellino
//                     · la linea dei propri colpi: puntini crema dal muso fino al collimatore (la distanza del rombo dell'anticipo), lungo l'arco vero
//                       dei colpi (870 m/s più la velocità dell'aereo, con la caduta di 9,8 m/s²): dove cadono i colpi si
//                       vede, e si vede se passano accanto al nemico
//                     I puntini stanno a distanza uguale SULLO SCHERMO (come una linea tratteggiata, non come istanti
//                     uguali nel tempo), tutti dentro la stessa chiamata di disegno dei segni: nessuna in più.
//   armi d'attacco (16/12, hangar, regole 35: Davide «prevedi metodo HUD a schermo di aiuto anche per razzi o bombe a sgancio»)
//                     · dove cadrebbe una bomba sganciata adesso (cerchio con quattro tacche): la caduta vera della simulazione
//                       (velocità dell'aereo, 9,8 m/s², suolo e mare), fino a 20 s di caduta
//                     · dove arrivano i razzi (croce a quattro tacche): la loro traiettoria (380 m/s più l'aereo, caduta 3,5 m/s²)
//                       fino al suolo, o alla distanza del nemico principale se è in aria
//                     Livelli d'aiuto: Facile = i due punti, diventano VERDI quando c'è un nemico nel raggio dello scoppio, più
//                     i puntini della caduta della bomba; Medio = i due punti, sempre crema; Difficile = niente.
//                     Nel volo libero, in riserva di carburante o senza più carico, un anello verde sulla pista di Midway più
//                     vicina (dove si fa il pieno), finché non si è a 1,5 km
//
// Tutto in UNA chiamata di disegno: un quadrato a istanze, la forma la disegna lo shader (distanze con segno, bordi
// lisci con fwidth e un contorno scuro di un pixel e mezzo), sempre grande uguale in pixel. Sopra a tutto (niente
// profondità) ma MAI sopra il proprio aereo: l'aereo scrive 1 nello stencil (vedi marcaStencil in scena.js) e qui si
// disegna solo dove lo stencil non è 1. Colori fino a 1: il bagliore della post-produzione non li accende.

import * as THREE from 'three';
import { REGOLE, PASSO } from '../sim/volo.js';
import { TIPI_NAVE } from '../sim/navi.js';
import { MODELLI_BATTAGLIA } from '../sim/battaglia.js';
import { SQUADRE, amica } from '../squadre.js';
import { ARMI } from '../sim/armi.js';
import { quotaSuolo } from '../sim/mondo.js';
import { serveBase, baseVicina } from '../sim/volo.js';

// categorie dei bersagli
const AEREO = 0, BATTAGLIA = 1, CONTRAEREA = 2, TERRA = 3, MEZZO = 4, NAVE = 5;
const NOMI = ['aereo', 'battaglia', 'contraerea', 'terra', 'mezzo', 'nave'];
// entro quanti metri un bersaglio ha sempre il suo segno (Davide 30/11: «ancora tutti insieme»)
const VICINO = [900, 900, 500, 500, 500, 1000];
// fin dove arriva il segno di chi sta proprio davanti al mirino
const OLTRE = [3500, 3500, 3000, 3000, 3000, 6000];
// barra della vita (solo del principale): entro quanti metri, mai oltre VICINO, e quanto è larga in pixel
const BARRA_D = [900, 900, 500, 500, 500, 1000];
const BARRA_L = [26, 22, 18, 18, 16, 36];
// il cono per scegliere il principale (aiuto alla mira) e quello, più stretto, per dare il segno a chi è lontano
const CONO = Math.cos(12 * Math.PI / 180), CONO_SEGNO = Math.cos(5 * Math.PI / 180), NEL_CONO = 3;
const LONTANO = 1500, PRESO = 600, STRETTO = 150;
const MAX_SEGNI = typeof matchMedia === 'function' && matchMedia('(pointer: coarse)').matches ? 4 : 6;
const MAX_ANELLI = 4;
// forme (vedi lo shader)
const PIENO = 0, VUOTO = 1, ANGOLI = 2, ANTICIPO = 3, BARRA = 4, ANELLO = 5, PUNTO = 6, ANELLINO = 7, IMPATTO = 8, RAZZI = 9;
// le linee di traiettoria (N3): quanti puntini al massimo per linea (sul telefono meno: schermo piccolo, 4 segni soli),
// ogni quanti pixel un puntino, e in quanti tratti si spezza la traiettoria prima di metterci i puntini
const PUNTI_NEMICO = MAX_SEGNI === 4 ? 14 : 22, PUNTI_COLPI = MAX_SEGNI === 4 ? 10 : 16;
const SPAZIO_NEMICO = 13, SPAZIO_COLPI = 15, TRATTI = 24;
// istanze: un segno ciascuno, il principale con angoli, anticipo e barra, gli anelli dei segnali radio e i puntini delle linee
// (35) i mirini delle armi d'attacco: il punto della bomba, quello dei razzi, l'anello della pista per il pieno e i puntini della caduta
const PUNTI_CADUTA = MAX_SEGNI === 4 ? 9 : 14;
const MAXI = MAX_SEGNI + 3 + MAX_ANELLI + PUNTI_NEMICO + 1 + PUNTI_COLPI + 3 + PUNTI_CADUTA;
const VERDE = new THREE.Color('#5ee87a'), ROSSO = new THREE.Color('#ff3b30'), AMBRA = new THREE.Color('#ff9f0a'), BLU = new THREE.Color('#5aa0ff'), CREMA = new THREE.Color('#efe4c4');
const COL_SQUADRA = SQUADRE.map(q => new THREE.Color(q.segno));
const B17 = MODELLI_BATTAGLIA.indexOf('b17');
const clamp = (v, a, b) => (v < a ? a : v > b ? b : v);

const VERTICI = `
attribute vec3 centro; attribute vec4 colore; attribute vec4 dati;
uniform float pxMondo;
varying vec2 vP; varying vec4 vCol; varying vec4 vDati;
void main() {
  vec4 c = viewMatrix * vec4(centro, 1.0);
  // dietro la camera: fuori dallo schermo
  if (c.z > -0.2) { gl_Position = vec4(0.0, 0.0, 2.0, 1.0); return; }
  // il quadrato copre la forma più il contorno; dati.z = lato in pixel, dati.w = spostamento in su in pixel
  float meta = dati.z * 0.5 + 3.0;
  vP = position.xy * meta;
  // metri per pixel a quella distanza: così il segno resta grande uguale sullo schermo
  float k = -c.z * pxMondo;
  c.xy += (vP + vec2(0.0, dati.w)) * k;
  vCol = colore; vDati = dati;
  gl_Position = projectionMatrix * c;
}`;

const FRAMMENTI = `
varying vec2 vP; varying vec4 vCol; varying vec4 vDati;
// distanze con segno in pixel (negative dentro)
float rombo(vec2 p, float r) { return (abs(p.x) + abs(p.y) - r) * 0.7071; }
float tratto(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)); }
void main() {
  float forma = vDati.x, par = vDati.y, meta = vDati.z * 0.5;
  vec2 p = vP;
  float aa = 0.6 * length(fwidth(p)) + 0.05;   // mezzo pixel vero: bordi lisci a ogni densità di schermo
  float d, bordo;
  // (1/12, Davide: «i segni sono un po' troppo spessi»: linee più sottili, contorno scuro di 0,7 px invece di 1,5; 2/12: sul
  // telefono nascondevano ancora l'aereo, quindi angoli più corti, più piccoli e un po' trasparenti)
  if (forma < 0.5) {                     // rombo pieno, un po' alto (lontano)
    d = rombo(vec2(p.x, p.y * 0.8), meta);
    bordo = d - 0.8;
  } else if (forma < 1.5) {              // rombo vuoto intorno al bersaglio
    d = abs(rombo(p, meta - 1.0)) - 0.5;
    bordo = d - 0.7;
  } else if (forma < 2.5) {              // quattro angoli: la parte che resta di un quadrato
    vec2 q = abs(p); float l = meta * 0.22 + 2.5;
    d = min(tratto(q, vec2(meta - l, meta), vec2(meta, meta)), tratto(q, vec2(meta, meta - l), vec2(meta, meta))) - 0.6;
    bordo = d - 0.7;
  } else if (forma < 3.5) {              // anticipo: rombo vuoto e un punto, pieno quando la mira è giusta
    float r = abs(rombo(p, meta - 1.0)) - 0.5;
    float c = par > 0.5 ? length(p) - 2.4 : abs(length(p) - 2.3) - 0.45;
    d = min(r, c);
    bordo = d - 0.7;
  } else if (forma < 4.5) {              // barra della vita: fondo scuro, la parte piena colorata
    vec2 q = abs(p) - vec2(meta, 1.0);
    float scatola = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
    d = max(scatola, p.x - (-meta + 2.0 * meta * par));
    bordo = scatola - 1.0;
  } else if (forma < 5.5) {              // segnale della radio: un anello con un punto (diverso dai rombi)
    d = min(abs(length(p) - (meta - 2.0)) - 0.9, length(p) - 2.0);
    bordo = d - 0.8;
  } else if (forma < 6.5) {              // puntino di una linea di traiettoria: pieno, contorno scuro sottile
    d = length(p) - meta;
    bordo = d - 0.9;
  } else if (forma < 7.5) {              // la fine della traiettoria prevista: un anellino vuoto
    d = abs(length(p) - (meta - 0.9)) - 0.75;
    bordo = d - 0.9;
  } else if (forma < 8.5) {              // (35) dove cade la bomba: cerchio, punto al centro e quattro tacche verso il centro
    vec2 q = abs(p);
    float tac = min(tratto(q, vec2(0.0, meta * 0.42), vec2(0.0, meta * 0.78)), tratto(q, vec2(meta * 0.42, 0.0), vec2(meta * 0.78, 0.0)));
    d = min(min(abs(length(p) - (meta - 1.0)) - 0.65, tac - 0.6), length(p) - 2.0);
    bordo = d - 0.8;
  } else {                               // (35) dove arrivano i razzi: quattro tacche a croce e un punto (niente cerchio)
    vec2 q = abs(p);
    d = min(min(tratto(q, vec2(0.0, meta * 0.38), vec2(0.0, meta)), tratto(q, vec2(meta * 0.38, 0.0), vec2(meta, 0.0))) - 0.75, length(p) - 1.9);
    bordo = d - 0.8;
  }
  float pieno = 1.0 - smoothstep(-aa, aa, d);
  float scuro = 1.0 - smoothstep(-aa, aa, bordo);
  float a = max(pieno, scuro * 0.6);
  if (a < 0.004) discard;
  vec3 c = mix(vec3(0.012, 0.016, 0.02), vCol.rgb, pieno / max(a, 0.001));
  gl_FragColor = vec4(c, a * vCol.a);
  #include <colorspace_fragment>
}`;

// scena: dove aggiungere i segni. Restituisce aggiorna (a ogni fotogramma), bersaglio (per l'interfaccia), mostra e
// segnali (l'elenco dei segnali della radio, da hud.js).
export function creaSegni(scena) {
  const quad = new THREE.PlaneGeometry(2, 2);
  const geo = new THREE.InstancedBufferGeometry();
  geo.setIndex(quad.index); geo.setAttribute('position', quad.attributes.position);
  const centro = new THREE.InstancedBufferAttribute(new Float32Array(MAXI * 3), 3).setUsage(THREE.DynamicDrawUsage);
  const colore = new THREE.InstancedBufferAttribute(new Float32Array(MAXI * 4), 4).setUsage(THREE.DynamicDrawUsage);
  const dati = new THREE.InstancedBufferAttribute(new Float32Array(MAXI * 4), 4).setUsage(THREE.DynamicDrawUsage);
  geo.setAttribute('centro', centro); geo.setAttribute('colore', colore); geo.setAttribute('dati', dati);
  geo.instanceCount = 0;
  const mat = new THREE.ShaderMaterial({
    uniforms: { pxMondo: { value: 0.001 } }, vertexShader: VERTICI, fragmentShader: FRAMMENTI,
    transparent: true, depthTest: false, depthWrite: false, toneMapped: false, fog: false,
    // lo stencil: si disegna solo dove il proprio aereo NON ha scritto 1; questo materiale non lo cambia
    stencilWrite: true, stencilWriteMask: 0, stencilFunc: THREE.NotEqualStencilFunc, stencilRef: 1, stencilFuncMask: 0xff,
    stencilFail: THREE.KeepStencilOp, stencilZFail: THREE.KeepStencilOp, stencilZPass: THREE.KeepStencilOp,
  });
  const mesh = new THREE.Mesh(geo, mat);
  mesh.frustumCulled = false; mesh.renderOrder = 10; mesh.visible = false;
  scena.add(mesh);

  let n = 0, acceso = true;
  function metti(x, y, z, col, alfa, forma, par, lato, su) {
    if (n >= MAXI) return;
    const c = centro.array, k = colore.array, q = dati.array;
    c[n * 3] = x; c[n * 3 + 1] = y; c[n * 3 + 2] = z;
    k[n * 4] = col.r; k[n * 4 + 1] = col.g; k[n * 4 + 2] = col.b; k[n * 4 + 3] = alfa;
    q[n * 4] = forma; q[n * 4 + 1] = par; q[n * 4 + 2] = lato; q[n * 4 + 3] = su;
    n++;
  }

  // ---- la scelta, senza creare oggetti a ogni fotogramma: i migliori MAX_SEGNI in una lista ordinata ----
  const lista = Array.from({ length: MAX_SEGNI }, () => ({ o: null, cat: 0, x: 0, y: 0, z: 0, d: 0, r: 0, sq: 0, amico: false, chiave: 0, soloCono: false }));
  // quanti nella lista, e quanti di loro ci sono solo perché stanno davanti al mirino (lontani)
  let quanti = 0, coniN = 0;
  // i segnali della radio (l'elenco di hud.js; ognuno con anello = true quando va disegnato)
  let segnali = null;
  // il principale: il migliore nel cono entro 1,5 km (solo nemici)
  const P = { o: null, cat: 0, x: 0, y: 0, z: 0, d: 0, r: 0, costo: 0 };
  let primaO = null;
  // quello che legge l'interfaccia (vedi bersaglio): sempre lo stesso oggetto
  const B = { dist: 0, L: new THREE.Vector3(), dentro: false, tipo: '', x: 0, y: 0, z: 0, segno: 0 };
  let haB = false;
  let px = 0, py = 0, pz = 0, fx = 0, fy = 0, fz = -1;

  // toglie la voce j tenendo l'ordine: l'oggetto finisce in fondo, libero
  function togli(j) {
    const t = lista[j];
    for (let i = j; i < quanti - 1; i++) lista[i] = lista[i + 1];
    lista[quanti - 1] = t; quanti--;
    if (t.soloCono) coniN--;
  }

  function considera(o, cat, x, y, z, sq, r) {
    const dx = x - px, dy = y - py, dz = z - pz, d = Math.sqrt(dx * dx + dy * dy + dz * dz);
    if (d < 8) return;
    const c = (dx * fx + dy * fy + dz * fz) / d;
    const amico = !!SQUADRE[sq || 0].amica;
    // il principale si sceglie nel cono largo, anche se poi non ha il segno: l'aiuto alla mira non cambia
    if (!amico && c > CONO && d < LONTANO) {
      // più centrato e più vicino è meglio; chi era già il principale resta tale (niente salti tra due bersagli)
      const costo = (1 - c) / (1 - CONO) + d / LONTANO - (o === primaO ? 0.25 : 0);
      if (!P.o || costo < P.costo) { P.o = o; P.cat = cat; P.x = x; P.y = y; P.z = z; P.d = d; P.r = r; P.costo = costo; }
    }
    const vicino = d < VICINO[cat], centrato = c > CONO_SEGNO && d < OLTRE[cat];
    if (!vicino && !centrato) return;
    const soloCono = !vicino;
    // prima quelli davanti al mirino (i più centrati), poi i più vicini; gli amici contano un po' meno dei nemici
    const chiave = centrato ? (1 - c) + (vicino ? 0 : 0.5) : 1e5 + d * (amico ? 1.5 : 1);
    if (soloCono && coniN >= NEL_CONO) {
      // già tre lontani davanti al mirino: entra solo se è più centrato del peggiore, che esce
      let j = quanti - 1;
      while (!lista[j].soloCono) j--;
      if (chiave >= lista[j].chiave) return;
      togli(j);
    }
    if (quanti === MAX_SEGNI && chiave >= lista[MAX_SEGNI - 1].chiave) return;
    const pieno = quanti === MAX_SEGNI;
    let i = pieno ? MAX_SEGNI - 1 : quanti++;
    const t = lista[i];
    if (pieno && t.soloCono) coniN--;   // l'ultimo esce per far posto
    while (i > 0 && lista[i - 1].chiave > chiave) { lista[i] = lista[i - 1]; i--; }
    lista[i] = t;
    t.o = o; t.cat = cat; t.x = x; t.y = y; t.z = z; t.d = d; t.r = r; t.sq = sq || 0; t.amico = amico; t.chiave = chiave;
    t.soloCono = soloCono; if (soloCono) coniN++;
  }

  const frazione = o => {
    const tot = (o.scudoMax || 0) + o.saluteMax;
    return tot > 0 ? clamp((Math.max(0, o.scudo || 0) + Math.max(0, o.salute)) / tot, 0, 1) : 1;
  };
  // la barra della vita del principale, SOTTO gli angoli (lato: il lato degli angoli in pixel)
  function barra(lato) {
    if (P.d > BARRA_D[P.cat] || P.d < 15) return;
    const f = frazione(P.o), lim = BARRA_D[P.cat];
    // piena da vicino, poi sbiadisce negli ultimi metri prima di sparire
    metti(P.x, P.y, P.z, f > 0.5 ? AMBRA : ROSSO, Math.min(1, (lim - P.d) / (lim * 0.2)), BARRA, f, BARRA_L[P.cat], -(lato * 0.5 + 6));
  }

  // ---- le linee di traiettoria (N3, 15/12): puntini lungo un percorso del mondo, a distanza uguale SULLO SCHERMO ----
  // Il percorso si riempie in trX/trY/trZ (TRATTI + 1 punti del mondo), proiettaTraccia lo porta in pixel (trU/trV) e
  // puntini lo dispone sul segno: si usa la stessa matematica dello shader (k = -z · perPixel), niente chiamate in più.
  const trX = new Float32Array(TRATTI + 1), trY = new Float32Array(TRATTI + 1), trZ = new Float32Array(TRATTI + 1);
  const trU = new Float32Array(TRATTI + 1), trV = new Float32Array(TRATTI + 1), trL = new Float32Array(TRATTI + 1);
  let trN = 0;   // quanti punti buoni, dall'inizio: la traccia si ferma al primo dietro la camera o troppo fuori schermo
  // la virata del principale: velocità angolare (vettore, rad/s) stimata dal cambio di direzione tra un passo e l'altro,
  // un po' addolcita (l'IA cambia rotta a scatti); si azzera quando cambia il principale
  const vir = { o: null, passo: -1, fx: 0, fy: 0, fz: 1, wx: 0, wy: 0, wz: 0 };
  const VIRATA_MAX = 1.5;   // rad/s: un caccia da combattimento non gira più forte di così (86°/s)

  function stimaVirata(s, o) {
    const nuovo = vir.o !== o || s.passo < vir.passo || s.passo - vir.passo > 12;
    if (!nuovo) {
      const dn = s.passo - vir.passo;
      if (dn === 0) return;
      const k = 1 / (dn * PASSO);
      // direzione di prima × direzione di adesso: l'asse della rotazione e, per angoli piccoli, il suo angolo
      const oy = o.fy || 0, cx = vir.fy * o.fz - vir.fz * oy, cy = vir.fz * o.fx - vir.fx * o.fz, cz = vir.fx * oy - vir.fy * o.fx;
      // lisciatura 0,2 a passo, uguale a qualunque frequenza di fotogrammi (a 30 fps i passi sono due per volta)
      const q = 1 - Math.pow(0.8, dn);
      vir.wx += (cx * k - vir.wx) * q; vir.wy += (cy * k - vir.wy) * q; vir.wz += (cz * k - vir.wz) * q;
      const w = Math.hypot(vir.wx, vir.wy, vir.wz);
      if (w > VIRATA_MAX) { const r = VIRATA_MAX / w; vir.wx *= r; vir.wy *= r; vir.wz *= r; }
    } else { vir.wx = vir.wy = vir.wz = 0; }
    vir.o = o; vir.passo = s.passo; vir.fx = o.fx; vir.fy = o.fy || 0; vir.fz = o.fz;
  }

  function proiettaTraccia(quanti, camera, pp) {
    const e = camera.matrixWorldInverse.elements;
    trN = 0;
    for (let i = 0; i < quanti; i++) {
      const x = trX[i], y = trY[i], z = trZ[i];
      const vz = e[2] * x + e[6] * y + e[10] * z + e[14];
      let buono = vz < -0.5;
      let u = 0, v = 0;
      if (buono) {
        const k = 1 / (-vz * pp);
        u = (e[0] * x + e[4] * y + e[8] * z + e[12]) * k; v = (e[1] * x + e[5] * y + e[9] * z + e[13]) * k;
        buono = Math.abs(u) <= 3000 && Math.abs(v) <= 3000;   // scritto così per scartare anche i NaN
      }
      // i punti iniziali non validi (dietro la camera) si saltano; dopo il primo valido, il primo non valido chiude la traccia
      if (!buono) { if (trN === 0) continue; break; }
      trX[trN] = x; trY[trN] = y; trZ[trN] = z; trU[trN] = u; trV[trN] = v; trN++;
    }
  }

  // mette i puntini lungo la traccia proiettata: saltando i primi `inizio` pixel (il segno del bersaglio) e gli ultimi
  // `fine`, a `spazio` pixel uno dall'altro (più larghi se non ci stanno maxP: mai più di maxP). Alfa e grandezza
  // vanno da a0 a a1 e da l0 a l1 lungo la linea. true se ne ha messi.
  function puntini(inizio, fine, maxP, spazio, col, a0, a1, l0, l1) {
    if (trN < 2) return false;
    trL[0] = 0;
    for (let i = 1; i < trN; i++) trL[i] = trL[i - 1] + Math.hypot(trU[i] - trU[i - 1], trV[i] - trV[i - 1]);
    const tot = trL[trN - 1], utile = tot - inizio - fine;
    if (utile < 8) return false;
    const passo = Math.max(spazio, utile / maxP);
    let j = 1;
    for (let i = 0, d = inizio; i < maxP && d <= tot - fine + 1e-3; i++, d += passo) {
      while (j < trN - 1 && trL[j] < d) j++;
      const da = trL[j - 1], seg = trL[j] - da, f = seg > 1e-6 ? (d - da) / seg : 0, w = (d - inizio) / utile;
      metti(trX[j - 1] + (trX[j] - trX[j - 1]) * f, trY[j - 1] + (trY[j] - trY[j - 1]) * f, trZ[j - 1] + (trZ[j] - trZ[j - 1]) * f,
        col, a0 + (a1 - a0) * w, PUNTO, 0, l0 + (l1 - l0) * w, 0);
    }
    return true;
  }

  // dove sarà il nemico principale nel prossimo secondo e mezzo (3 s da 1,2 km): va dritto alla sua velocità, curvando
  // come stava curvando (stimaVirata). Si ferma sul mare. rPx: quanto è grande sullo schermo; fuori: dove cominciano
  // i puntini oltre il suo segno (in pixel)
  function lineaNemico(o, rPx, fuori, camera, pp, fade) {
    const vel = o.vel || 0;
    if (vel < 20) return;
    const H = 1.5 + 1.5 * clamp((P.d - PRESO) / PRESO, 0, 1), dt = H / TRATTI;
    let dx = o.fx, dy = o.fy || 0, dz = o.fz;
    const m = Math.hypot(dx, dy, dz) || 1; dx /= m; dy /= m; dz /= m;
    let x = P.x, y = P.y, z = P.z, quanti = TRATTI + 1;
    trX[0] = x; trY[0] = y; trZ[0] = z;
    for (let i = 1; i <= TRATTI; i++) {
      // la direzione ruota intorno all'asse della virata: d += (ω × d)·dt, poi si riporta a lunghezza uno
      const ax = (vir.wy * dz - vir.wz * dy) * dt, ay = (vir.wz * dx - vir.wx * dz) * dt, az = (vir.wx * dy - vir.wy * dx) * dt;
      dx += ax; dy += ay; dz += az;
      const r = 1 / (Math.hypot(dx, dy, dz) || 1); dx *= r; dy *= r; dz *= r;
      x += dx * vel * dt; y += dy * vel * dt; z += dz * vel * dt;
      if (y < 0.5) { y = 0.5; trX[i] = x; trY[i] = y; trZ[i] = z; quanti = i + 1; break; }
      trX[i] = x; trY[i] = y; trZ[i] = z;
    }
    proiettaTraccia(quanti, camera, pp);
    const intera = trN === quanti;
    if (puntini(Math.max(clamp(rPx + 10, 14, 70), fuori), intera ? 8 : 0, PUNTI_NEMICO, SPAZIO_NEMICO, ROSSO, 0.85 * fade, 0.25 * fade, 6, 3.4) && intera) {
      metti(trX[quanti - 1], trY[quanti - 1], trZ[quanti - 1], ROSSO, 0.4 * fade, ANELLINO, 0, 10, 0);
    }
  }

  // dove vanno i propri colpi mirando come adesso: l'arco vero (870 m/s più la velocità dell'aereo, e la caduta di 9,8 m/s²)
  // dal muso fino alla distanza del rombo dell'anticipo. Se la mira è giusta la linea passa dal bersaglio.
  function lineaColpi(s, camera, pp, fade) {
    const dist = Math.hypot(B.L.x - px, B.L.y - py, B.L.z - pz);
    if (dist < 120) return;
    const vC = REGOLE.velColpo + s.vel, g = REGOLE.caduta, T = dist / vC, t0 = 3 / vC;
    for (let i = 0; i <= TRATTI; i++) {
      const t = t0 + (T - t0) * i / TRATTI;
      trX[i] = px + fx * vC * t; trY[i] = py + fy * vC * t - 0.5 * g * t * t; trZ[i] = pz + fz * vC * t;
    }
    proiettaTraccia(TRATTI + 1, camera, pp);
    // parte dal muso (dietro l'aereo la linea non si vede: lo stencil la nasconde) e finisce fuori dall'anello del collimatore
    // (24 px), per non coprirlo; più chiara e un filo più grossa quando la mira è giusta. Solo da dietro (chiama aggiorna):
    // dalle altre visuali la camera sta sul muso, sull'ala o negli occhi del pilota e la linea scenderebbe di centinaia di pixel
    const su = B.dentro ? 1 : 0;
    puntini(0, 30, PUNTI_COLPI, SPAZIO_COLPI, CREMA, (0.8 + 0.15 * su) * fade, (0.4 + 0.3 * su) * fade, 4.6 + su, 3 + su);
  }

  // (35) c'è un nemico (a terra, in mare o un mezzo) nel raggio R intorno a (x, z)? Le navi contano dallo scafo
  function nemicoVicino(s, x, z, R) {
    const vicino = lista => { for (const o of lista) { if (!o.vivo || amica(o.squadra || 0)) continue; const dx = o.x - x, dz = o.z - z; if (dx * dx + dz * dz < R * R) return true; } return false; };
    if (vicino(s.aTerra) || vicino(s.mezzi) || vicino(s.contraerea)) return true;
    for (const n of s.navi) {
      if (!n.vivo || amica(n.squadra)) continue;
      const L = TIPI_NAVE[n.tipo].lungo / 2, ox = x - n.x, oz = z - n.z;
      const dl = Math.max(Math.abs(ox * n.fx + oz * n.fz) - L, 0), dw = Math.max(Math.abs(ox * n.fz - oz * n.fx) - L * 2 * ARMI.scafo, 0);
      if (dl * dl + dw * dw < R * R) return true;
    }
    return false;
  }
  function armiAttacco(s, vista) {
    const facile = vista.aiuto === 'facile', O = s.ord;
    // l'anello della pista nostra più vicina (Midway o il ponte della portaerei) se serve il pieno o il riarmo
    if (serveBase(s)) {
      const b = baseVicina(s, px, pz);
      if (b.d > 1500) metti(b.x, b.y + 4, b.z, VERDE, 0.95, ANELLO, 0, 30, 0);
    }
    if (!O || vista.aiuto === 'difficile') return;
    // la bomba: parte 2,5 m sotto l'aereo con la sua velocità (direzione di marcia), cade fino al suolo o al mare
    if (O.b > 0 || O.g > 0) {
      const dt = 1 / 15, x0 = px, y0 = py - 2.5, z0 = pz, vx = s.dir[0] * s.vel, vy0 = s.dir[1] * s.vel, vz = s.dir[2] * s.vel;
      const punto = i => { const tt = i * dt; return [x0 + vx * tt, y0 + vy0 * tt - 4.9 * tt * tt, z0 + vz * tt]; };
      let x = x0, y = y0, z = z0, N = 0, colpo = false;
      for (let i = 1; i <= 300; i++) {
        [x, y, z] = punto(i);
        const suolo = Math.max(quotaSuolo(s.terreno, x, z), 0);
        if (y <= suolo) { y = suolo; colpo = true; N = i; break; }
      }
      // i puntini della caduta: TRATTI tratti uguali dall'aereo al punto
      let k = 0;
      if (colpo) { for (k = 0; k <= TRATTI; k++) { const q = punto(N * k / TRATTI); trX[k] = q[0]; trY[k] = Math.max(q[1], y); trZ[k] = q[2]; } k = TRATTI; }
      if (colpo && Math.hypot(x - px, z - pz) < 3500) {
        const R = ARMI.bomba.raggio * (s.raggioArmi || 1), su = facile && nemicoVicino(s, x, z, R * 0.66);
        if (facile) {
          vista.camera.updateMatrixWorld();
          proiettaTraccia(k + 1, vista.camera, vista.perPixel);
          puntini(26, 18, PUNTI_CADUTA, 22, su ? VERDE : CREMA, 0.15, 0.6, 3, 3.6);
        }
        // (regole 135) col siluro il segno è dove tocca l'acqua: verde se si lancia bene (quota e velocità), rosso se si romperebbe
        const sil = s.siluroCarico, bene = sil && py - Math.max(quotaSuolo(s.terreno, px, pz), 0) <= ARMI.siluro.quotaMax && s.vel <= ARMI.siluro.velMax;
        metti(x, y + 1, z, sil ? (bene ? VERDE : ROSSO) : su ? VERDE : CREMA, 0.95, IMPATTO, 0, su ? 40 : 34, 0);
      }
    }
    // i razzi: dal muso, a 380 m/s più l'aereo, con la caduta loro; fino al suolo o al nemico principale in aria
    if (O.r >= 2) {
      const A = ARMI.razzo, v = A.vel + s.vel, dt = 1 / 30, vita = A.vita / 60;
      let x = px + fx * 4, y = py - 0.6 + fy * 4, z = pz + fz * 4, vx = fx * v, vy = fy * v, vz = fz * v, t = 0, fine = false, aria = false;
      const bersaglio = P.o && (P.cat === AEREO || P.cat === BATTAGLIA) && P.d < v * vita ? P : null;
      while (t < vita) {
        t += dt; vy -= A.caduta * dt; x += vx * dt; y += vy * dt; z += vz * dt;
        if (y <= Math.max(quotaSuolo(s.terreno, x, z), 0)) { fine = true; break; }
        if (bersaglio && Math.hypot(x - px, y - py, z - pz) >= bersaglio.d) { fine = aria = true; break; }
      }
      if (fine) {
        let su = false;
        if (facile) {
          if (aria) {
            // dove sarà il nemico quando arriva il razzo (dritto alla sua velocità)
            const o = bersaglio.o, ov = o.vel || 0, ex = bersaglio.x + o.fx * ov * t, ey = bersaglio.y + (o.fy || 0) * ov * t, ez = bersaglio.z + o.fz * ov * t;
            su = Math.hypot(ex - x, ey - y, ez - z) < A.aria;
          } else su = nemicoVicino(s, x, z, A.raggio * (s.raggioArmi || 1) * 0.7);
        }
        metti(x, y + (aria ? 0 : 1), z, su ? VERDE : CREMA, 0.9, RAZZI, 0, su ? 26 : 22, 0);
      }
    }
  }

  // s: la partita; a: dove siamo tra due passi (0..1); vista: { camera, pos, perPixel, p, F, mirino } (vedi scena.js)
  function aggiorna(s, a, tempo, vista) {
    n = 0; quanti = 0; coniN = 0; P.o = null; haB = false;
    if (!acceso || !vista) { geo.instanceCount = 0; mesh.visible = false; return; }
    px = vista.p.x; py = vista.p.y; pz = vista.p.z; fx = vista.F.x; fy = vista.F.y; fz = vista.F.z;
    const pp = vista.perPixel, cam = vista.pos;
    // la grandezza sullo schermo si misura dalla camera, non dall'aereo: da dietro cambia poco, nel passaggio (camera
    // ferma lontana dall'aereo) moltissimo
    const dCam = (x, y, z) => Math.max(1, Math.hypot(x - cam.x, y - cam.y, z - cam.z));

    for (const z of s.zeri) if (z.vivo) considera(z, AEREO, z.ox + (z.x - z.ox) * a, z.oy + (z.y - z.oy) * a, z.oz + (z.z - z.oz) * a, z.squadra, 6);
    if (s.stormo) for (const b of s.stormo) if (b.vivo) considera(b, BATTAGLIA, b.ox + (b.x - b.ox) * a, b.oy + (b.y - b.oy) * a, b.oz + (b.z - b.oz) * a, b.squadra, b.ruolo ? (b.m === B17 ? 16 : 11) : 6);
    for (const g of s.contraerea) if (g.vivo) considera(g, CONTRAEREA, g.x, g.y + 1, g.z, g.squadra, 5);
    for (const t of s.aTerra) if (t.vivo) considera(t, TERRA, t.x, t.y, t.z, t.squadra, t.tipo === 1 ? 7 : 6);
    for (const m of s.mezzi) if (m.vivo) considera(m, MEZZO, m.ox + (m.x - m.ox) * a, m.oy + (m.y - m.oy) * a + 0.5, m.oz + (m.z - m.oz) * a, m.squadra, 3);
    // (3/12) nel dogfight la pattuglia americana gira dentro l'arena, quindi è quasi sempre entro 1 km: col suo segno
    // avrebbe tre rombi blu grandi sempre sullo schermo e, sul telefono (4 segni al massimo), toglierebbe il posto agli
    // Zero. Lì è solo paesaggio (non le si spara e non spara): niente segno, la si vede e basta
    for (const v of s.navi) if (v.vivo && !(s.arena && SQUADRE[v.squadra || 0].amica)) considera(v, NAVE, v.ox + (v.x - v.ox) * a, v.tipo === 0 ? 12 : 8, v.oz + (v.z - v.oz) * a, v.squadra, TIPI_NAVE[v.tipo].lungo / 2);
    primaO = P.o;

    // il principale: anticipo (dove sarà quando arrivano i colpi) e mira giusta
    if (P.o) {
      const o = P.o, vel = o.vel || 0;
      let vx = P.cat === AEREO || P.cat === BATTAGLIA || P.cat === MEZZO ? o.fx * vel : 0;
      const vy = P.cat === AEREO || P.cat === BATTAGLIA ? (o.fy || 0) * vel : 0;
      let vz = P.cat === AEREO || P.cat === BATTAGLIA || P.cat === MEZZO ? o.fz * vel : 0;
      // le navi non hanno `vel`: la velocità è quanto si sono spostate nell'ultimo passo (6-7 m/s: a 1,5 km sono 10 m)
      if (P.cat === NAVE) { vx = (o.x - o.ox) / PASSO; vz = (o.z - o.oz) / PASSO; }
      // i colpi vanno lungo il muso a velColpo più la velocità dell'aereo (e cadono: vedi sotto)
      const vColpo = REGOLE.velColpo + s.vel, g = REGOLE.caduta;
      let lx = P.x, ly = P.y, lz = P.z;
      // (2/12) i colpi cadono di g·t²/2: per colpire si mira sopra, quindi il rombo sale. Da vicino sono pochi metri
      // (1,7 m a 600 m), da lontano tanti (4,4 m a 900 m, 12 m a 1,5 km). Due giri bastano: provato coi colpi della
      // simulazione, mirando al rombo si passa a meno di mezzo metro da un bersaglio fermo fino a 1,5 km
      for (let k = 0; k < 2; k++) {
        const t = Math.sqrt((lx - px) ** 2 + (ly - py) ** 2 + (lz - pz) ** 2) / vColpo;
        lx = P.x + vx * t; ly = P.y + vy * t + 0.5 * g * t * t; lz = P.z + vz * t;
      }
      // quanto passano lontano i colpi: la distanza del punto d'anticipo dalla linea del muso (le armi sono a ±2,6 m).
      // Una nave è lunga ma bassa: di lato conta mezza lunghezza, in altezza una decina di metri (prima, mirando 50 m
      // sopra una portaerei, il mirino diceva «giusto» e i colpi passavano sopra)
      const dx = lx - px, dy = ly - py, dz = lz - pz, lungo = dx * fx + dy * fy + dz * fz;
      let dentro;
      if (P.cat === NAVE) {
        const ox = dx - fx * lungo, oy = dy - fy * lungo, oz = dz - fz * lungo;
        dentro = lungo > 0 && Math.abs(oy) < 10 + 2.6 && Math.sqrt(ox * ox + oz * oz) < P.r + 2.6;
      } else {
        const fuori = Math.sqrt(Math.max(0, dx * dx + dy * dy + dz * dz - lungo * lungo));
        dentro = lungo > 0 && fuori < P.r + 2.6;
      }
      B.dist = P.d; B.L.set(lx, ly, lz); B.dentro = dentro; B.tipo = NOMI[P.cat];
      B.x = P.x; B.y = P.y; B.z = P.z; B.segno = 0;   // segno: quanto si vede il rombo dell'anticipo (0..1), lo mette più sotto
      haB = true;
    }
    // aereo giù (abbattuto o schiantato), o una visuale senza mirino (il passaggio): niente angoli né anticipo.
    // Gli angoli sotto i 600 m, il rombo dell'anticipo per tutto il cono del principale (fino a 1,5 km)
    const giu = s.passo < s.fermoFino;
    const conAnticipo = haB && !giu && vista.mirino !== false && vista.aiuto !== 'difficile';   // D9: al livello difficile niente rombo
    const conAngoli = conAnticipo && P.d <= PRESO;

    let segnato = conAngoli;   // il principale ha un segno sullo schermo (gli angoli, o il suo rombo da lontano)
    for (let i = 0; i < quanti; i++) {
      const t = lista[i];
      if (t.o === P.o) segnato = true;
      if (conAngoli && t.o === P.o) continue;   // il principale ha gli angoli (sotto)
      const col = t.amico ? COL_SQUADRA[t.sq] : ROSSO;
      const rPx = t.r / (dCam(t.x, t.y, t.z) * pp);
      // il principale oltre i 600 m ha già il rombo vuoto dell'anticipo: il suo segno è il rombo pieno piccolo sopra,
      // come i lontani (3/12: due rombi vuoti uguali uno accanto all'altro non si capiva quale fosse dove mirare)
      if (t.d > LONTANO || (conAnticipo && t.o === P.o)) {
        const lato = t.amico ? 9 : 11, su = Math.max(rPx, 3) + 9;
        metti(t.x, t.y, t.z, col, 0.85, PIENO, 0, lato, su);
      } else {
        metti(t.x, t.y, t.z, col, 0.8, VUOTO, 0, clamp(2.83 * rPx + 10, 18, 72), 0);
      }
    }
    let latoAngoli = 0;
    if (conAngoli) {
      // quattro angoli che si stringono avvicinandosi (aperti a 600 m, chiusi a 150 m), mai più larghi di 90 px
      const apri = clamp((P.d - STRETTO) / (PRESO - STRETTO), 0, 1);
      const lato = Math.min(90, clamp(2.4 * P.r / (dCam(P.x, P.y, P.z) * pp) + 16, 26, 190) * (1 + 0.6 * apri));
      metti(P.x, P.y, P.z, ROSSO, 0.85, ANGOLI, apri, lato, 0);
      barra(lato);
      latoAngoli = lato;
    }
    if (conAnticipo && segnato) {
      // solo se il bersaglio ha il suo segno (un rombo da solo nel cielo non si capirebbe di chi è). Da lontano un filo
      // più piccolo e trasparente, e sfuma negli ultimi 200 m prima dei 1,5 km, dove il principale smette di esserlo
      const lontano = clamp((P.d - PRESO) / (LONTANO - PRESO), 0, 1);
      const alfa = 0.9 * (1 - 0.15 * lontano) * clamp((LONTANO - P.d) / 200, 0, 1);
      metti(B.L.x, B.L.y, B.L.z, ROSSO, alfa, ANTICIPO, B.dentro ? 1 : 0, 16 - 2 * lontano, 0);
      B.segno = alfa / 0.9;
    }
    // gli anelli dei segnali radio (hud.js decide quali e quando: lampeggiano)
    if (segnali) {
      let k = 0;
      for (const q of segnali) {
        if (!q.anello || k >= MAX_ANELLI) continue;
        metti(q.x, q.y, q.z, q.amico ? BLU : ROSSO, 0.95, ANELLO, 0, 28, 0);
        k++;
      }
    }
    // (35) i mirini delle armi d'attacco e l'anello della pista per il pieno
    if (!giu && !s.rulla && vista.mirino !== false) armiAttacco(s, vista);
    // (N3) le linee di traiettoria: solo al livello di aiuto Facile (D9), solo dove c'è il rombo dell'anticipo (lo stesso
    // permesso, la stessa sfumatura nell'ultimo tratto prima dei 1,5 km), e dopo gli anelli della radio, perché se mai le
    // istanze non bastassero saltino prima le linee. La linea dei colpi solo da dietro (vedi lineaColpi)
    if (conAnticipo && segnato && vista.aiuto === 'facile') {
      const camera = vista.camera;
      camera.updateMatrixWorld();
      const fade = clamp((LONTANO - P.d) / 200, 0, 1);
      const aereo = P.cat === AEREO || P.cat === BATTAGLIA;
      if (aereo) {
        stimaVirata(s, P.o);
        lineaNemico(P.o, P.r / (dCam(P.x, P.y, P.z) * pp), latoAngoli * 0.5 + 6, camera, pp, fade);
      } else vir.o = null;
      if (vista.nome === 'dietro') lineaColpi(s, camera, pp, fade);
    }

    geo.instanceCount = n;
    mesh.visible = n > 0;
    mat.uniforms.pxMondo.value = pp;
    if (n) {
      centro.clearUpdateRanges(); colore.clearUpdateRanges(); dati.clearUpdateRanges();
      centro.addUpdateRange(0, n * 3); colore.addUpdateRange(0, n * 4); dati.addUpdateRange(0, n * 4);
      centro.needsUpdate = true; colore.needsUpdate = true; dati.needsUpdate = true;
    }
  }

  return {
    aggiorna,
    // il bersaglio principale per il collimatore e la mappa ({ dist, L, dentro, tipo, x, y, z }), o null
    bersaglio: () => (haB ? B : null),
    mostra: on => { acceso = !!on; },
    // l'elenco dei segnali della radio di hud.js (lo stesso array, letto a ogni fotogramma)
    segnali: elenco => { segnali = elenco; },
  };
}
