// Nuvole vere (6/12, Davide: «stessa cosa per le nuvole», dopo le piante): i cumuli sono forme 3D prese dai modelli
// Meshy di Davide («Dreamlit Clouds» e «Violet Thunderclouds»), preparate una volta da strumenti/prepara-nuvole.mjs in
// modelli/nuvole.glb: cinque forme, ognuna in due livelli di dettaglio («vicina», 320 triangoli, e «lontana», 80),
// larghe 1 e con la base piatta a y = 0. Prima ogni nuvola era un grappolo di quadrati rivolti alla camera con un
// cerchio sfumato (vedi creaNuvole in scena.js, che resta come ripiego se il file non arriva).
// Rifatte il 7/12 (Davide: «le nuvole stonano rispetto il resto dello scenario, cerca di farle meno complesse, più
// soffici e leggere come poligoni»): le forme del 6/12 avevano tutti i riccioli di Meshy (840–1500 triangoli), erano
// bianche piene col bordo netto e sembravano popcorn incollato sul cielo. Ora le forme sono ammorbidite (pochi
// rigonfiamenti larghi), il bordo si dirada per un bel tratto e da lontano si fondono con la foschia.
//
// Come si disegnano:
//   - per forma e livello due InstancedMesh con la stessa geometria e le stesse matrici; le liste si rifanno a ogni
//     fotogramma (sono un centinaio di nuvole), dalla più lontana alla più vicina: fuori dall'inquadratura niente, la
//     forma vicina sotto `larghezza × 4 + 300` metri, oltre la lontana;
//   - la prima maglia disegna la parte piena della nuvola e ne scrive la profondità, la seconda la parte rada (il bordo
//     che sfuma nel cielo, sfrangiato da un rumore 3D) solo dove davanti non c'è già una parte piena. Così di ogni
//     nuvola si vede solo la superficie davanti, senza i rigonfiamenti di dietro che passano sopra quelli davanti. Si
//     disegnano prima di fumo e fuoco (renderOrder 0,69 e 0,7): il fumo davanti alla nuvola resta davanti, quello
//     dietro lo copre la nuvola. Svaniscono quando la camera ci entra;
//   - la luce: il sole molto avvolto e la luce del cielo da sopra (la pancia resta un poco più grigio-azzurra), la cima
//     più chiara, le pieghe appena più scure (l'occlusione cotta nei vertici), il bordo rado più chiaro e acceso
//     guardando verso il sole, la foschia col colore del cielo dietro. I colori `chiaro` e `ombra` li muove il meteo.
//
// Le tre famiglie restano quelle di prima (grandi lontani, piccole in mezzo alla battaglia, «in mezzo» solo nel
// difficile col tempo che cambia): le nuvole «in mezzo» non sfumano più, nascono piccole e crescono.
import * as THREE from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import { cachePulita } from './cache-vecchia.js';   // (18/12) i modelli aspettano che la memoria vecchia del browser sia pulita
import { glslAria } from './atmosfera.js';
import { rng } from '../sim/numeri.js';

const URL_NUVOLE = new URL('../modelli/nuvole.glb', import.meta.url).href;
const ATTESE_MS = [1500, 4000, 10000, 20000];
const attendi = ms => new Promise(r => setTimeout(r, ms));

let promessa = null;
// risponde con [{ vicina, lontana, sfere: Float32Array (x, y, z, r…), alto }, …] oppure null
export function caricaNuvole() {
  if (!promessa) promessa = (async () => {
    await cachePulita;
    for (let t = 0; ; t++) {
      try {
        const r = await fetch(URL_NUVOLE, { credentials: 'same-origin' });
        if (!r.ok) throw new Error(`HTTP ${r.status}`);
        const gltf = await new GLTFLoader().parseAsync(await r.arrayBuffer(), '');
        const maglie = {};
        gltf.scene.traverse(o => { if (o.isMesh) maglie[o.name] = o; });
        const forme = [];
        for (let i = 0; maglie[`nuvola-${i}`]; i++) {
          const v = maglie[`nuvola-${i}`], l = maglie[`nuvola-${i}-lontana`];
          if (!l || !v.geometry.attributes._nuv || !Array.isArray(v.userData.sfere)) throw new SyntaxError(`nuvola-${i} incompleta`);
          forme.push({ vicina: v.geometry, lontana: l.geometry, sfere: Float32Array.from(v.userData.sfere), alto: v.userData.alto || 0.4 });
        }
        if (forme.length < 4) throw new SyntaxError('nuvole.glb con meno di quattro forme');
        return forme;
      } catch (e) {
        console.warn(`nuvole vere non arrivate (tentativo ${t + 1}):`, e && e.message ? e.message : e);
        if (t >= ATTESE_MS.length || e instanceof SyntaxError) return null;
        await attendi(ATTESE_MS[t]);
      }
    }
  })();
  return promessa;
}

// le famiglie: quante (frazione di q.nuvole), dove (anello attorno al centro, metri), quota della base, larghezza,
// quanto alte rispetto alla forma, a che distanza dalla camera cominciano a svanire (vicino), quali forme
// (0–1 i banchi lunghi di «Violet», 2–4 i cumuli gonfi di «Dreamlit»). Le stesse misure di prima, viste intere
export const FAMIGLIE = {
  grandi: { seme: 9001, quante: 0.55, dMin: 1500, dMax: 11000, base: [620, 280], largo: [450, 600], alto: [0.85, 0.4], vicino: [15, 140], forme: [0, 0, 1, 2, 3, 4] },
  piccole: { seme: 4242, quante: 0.16, dMin: 0, dMax: 5500, base: [250, 400], largo: [120, 180], alto: [0.8, 0.35], vicino: [4, 30], forme: [2, 3, 4, 1] },
  // solo nel livello difficile quando il tempo cambia: banchi più grossi tra 450 e 950 m, dove volano gli Zero
  mezzo: { seme: 5151, quante: 0.3, dMin: 0, dMax: 5200, base: [450, 380], largo: [260, 280], alto: [0.8, 0.35], vicino: [8, 60], forme: [0, 1, 2, 3, 4] },
};
const ORDINE_FAMIGLIE = ['grandi', 'piccole', 'mezzo'];
// quante ne restano a ogni gradino di risparmio (vedi risparmia in scena.js)
const RISPARMIO = { grandi: [1, 1, 0.6, 0.45], piccole: [1, 1, 1, 0.7], mezzo: [1, 1, 0.8, 0.6] };

// il rumore del bordo e dei rigonfiamenti: una texture 3D di 32³ valori a caso, sfocata tre volte (così la lettura
// lineare della scheda video è già morbida, niente scalini) e che si ripete senza cuciture. Una lettura per ottava,
// invece di calcolare il rumore nello shader (le nuvole coprono mezzo schermo, due volte)
function creaRumore() {
  const N = 32, caso = rng(777), v = new Float32Array(N * N * N), t = new Float32Array(N * N * N);
  for (let i = 0; i < v.length; i++) v[i] = caso();
  const id = (x, y, z) => ((z + N) % N) * N * N + ((y + N) % N) * N + ((x + N) % N);
  for (let passo = 0; passo < 3; passo++) for (const asse of [[1, 0, 0], [0, 1, 0], [0, 0, 1]]) {
    for (let z = 0; z < N; z++) for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
      const [a, b, c] = asse;
      t[id(x, y, z)] = (v[id(x - a, y - b, z - c)] + 2 * v[id(x, y, z)] + v[id(x + a, y + b, z + c)]) / 4;
    }
    v.set(t);
  }
  let lo = 1, hi = 0;
  for (const x of v) { lo = Math.min(lo, x); hi = Math.max(hi, x); }
  const dati = new Uint8Array(v.length);
  for (let i = 0; i < v.length; i++) dati[i] = Math.round((v[i] - lo) / (hi - lo) * 255);
  const tex = new THREE.Data3DTexture(dati, N, N, N);
  tex.format = THREE.RedFormat; tex.type = THREE.UnsignedByteType;
  tex.minFilter = tex.magFilter = THREE.LinearFilter;
  tex.wrapS = tex.wrapT = tex.wrapR = THREE.RepeatWrapping;
  tex.unpackAlignment = 1; tex.needsUpdate = true;
  return tex;
}

// (7/12, Davide: «più soffici») le misure del bordo. Sul coseno fra la superficie e lo sguardo (0 al contorno, 1 di
// fronte) la nuvola comincia a BORDO_DA e diventa piena a BORDO_A (BORDO_PICCOLA in più per le nuvole piccole sullo
// schermo); FRANGIA è quanto il rumore sposta quel bordo; sotto BASE (+ BASE_PICCOLA) dell'altezza i fianchi si
// diradano verso la base piatta; PIENA è la soglia sopra cui la nuvola scrive la profondità; FOSCHIA quanta foschia
// prende rispetto alla distanza vera (prima 0,8: da lontano restavano bianche e nette mentre isole e mare sbiadivano;
// 1,1 le faceva sparire troppo presto).
// BORDO_DA non è zero apposta: con pochi triangoli la normale sfumata sul contorno vero della maglia non è ancora di
// taglio (fino a 0,3 nella forma lontana), e con zero si vedevano gli spigoli dei triangoli contro il cielo
const MORBIDEZZA = { BORDO_DA: '0.10', BORDO_A: '0.80', BORDO_PICCOLA: '0.3', FRANGIA: '0.42', BASE: '0.12', BASE_PICCOLA: '0.12', PIENA: '0.92', FOSCHIA: '1.0' };

// i due shader (il vertex è uno solo). dati: (vicino da, quanto è schiacciata rispetto a una palla, tinta, quanto alta
// rispetto alla forma)
const VERTEX = `
  attribute vec2 _nuv; attribute vec4 dati;
  varying vec3 vN, vW, vP, vFoschia, vFoschiaCol; varying float vOcc, vAlt, vVicino, vTinta, vTondo, vPiccola;
  __NEBBIA__
  void main() {
    vec4 w = modelMatrix * instanceMatrix * vec4(position, 1.0);
    // la copia è larga «s» e alta «s × dati.w»: la normale giusta è quella divisa per la scala, cioè (n.x, n.y / h², n.z)
    // ruotata e scalata come la forma, poi normalizzata
    vN = normalize(mat3(modelMatrix * instanceMatrix) * vec3(normal.x, normal.y / (dati.w * dati.w), normal.z));
    vW = w.xyz; vOcc = _nuv.x; vAlt = _nuv.y; vTinta = dati.z; vTondo = dati.y;
    // il posto nella forma (larga 1) per il rumore, spostato per copia (la tinta fa da seme): due nuvole con la stessa
    // forma non hanno lo stesso bordo
    vP = position * 2.2 + dati.z * 61.0;
    vec4 mv = viewMatrix * w;
    vVicino = smoothstep(dati.x, dati.x * 8.0, -mv.z);   // da dentro la nuvola svanisce invece di coprire tutto
    // quanto è piccola sullo schermo (larghezza diviso distanza: 0 da 0,16 in su, 1 sotto 0,04): una nuvola piccola e
    // lontana ha il bordo di due pixel, cioè netto; le si allarga la sfumatura finché resta un batuffolo
    vec3 posto = (modelMatrix * vec4(instanceMatrix[3].xyz, 1.0)).xyz;
    vPiccola = 1.0 - smoothstep(0.04, 0.16, length(instanceMatrix[0].xyz) / max(distance(posto, cameraPosition), 1.0));
    // la foschia col colore del cielo dietro, come per isole e mare alla stessa distanza (FOSCHIA), senza l'aria più
    // rada salendo
    vec3 rel = w.xyz - cameraPosition;
    vFoschia = atmQuanta(rel * FOSCHIA, 0.0); vFoschiaCol = atmColore(rel / max(length(rel), 0.001));
    gl_Position = projectionMatrix * mv;
  }`;
const FRAGMENT = `
  uniform vec3 chiaro, ombra, soleDir; uniform vec4 lampi;   // lampi: dove è caduto il fulmine (x, y, z) e quanto è acceso (0..1)
  uniform highp sampler3D rumore;
  varying vec3 vN, vW, vP, vFoschia, vFoschiaCol; varying float vOcc, vAlt, vVicino, vTinta, vTondo, vPiccola;
  void main() {
    vec3 N = normalize(vN), V = normalize(cameraPosition - vW);
    // quanto «di fronte» si guarda la superficie, misurato come se la nuvola fosse tonda (schiacciata in altezza di
    // vTondo): così un cumulo basso e largo visto di fianco resta pieno nel corpo (lo sguardo ne attraversa tanto) e si
    // dirada solo verso la cima, invece di diventare tutto un velo perché la sua superficie guarda in su
    float nv = dot(N, V) / (length(vec3(N.x, N.y * vTondo, N.z)) * length(vec3(V.x, V.y / vTondo, V.z)));
    // due ottave di rumore (0–1, media circa 0,5)
    float n1 = texture(rumore, vP).r, n2 = texture(rumore, vP * 2.31 + 0.37).r, n3 = texture(rumore, vP * 5.7 + 0.71).r;
    float n = n1 * 0.5 + n2 * 0.3 + n3 * 0.2;   // (18/12) terza ottava: riccioli fini sul bordo e sulla luce, il cavolfiore dei cumuli veri
    // il bordo soffice: piena solo dove la si guarda di fronte, poi si dirada per un bel tratto verso il contorno (il
    // quadrato allunga la coda: prima sfumava solo nell'ultimo pezzo, un bordo netto da adesivo), prima o dopo secondo
    // il rumore
    // il rumore
    float a = smoothstep(BORDO_DA, BORDO_A + BORDO_PICCOLA * vPiccola, nv + (n - 0.5) * FRANGIA);
    a *= a;
    // la base piatta: vista di fianco o da sopra i fianchi si diradano nell'ultimo tratto verso il basso (niente riga
    // dritta sotto la nuvola); da sotto no, lì si guarda proprio la base
    a *= mix(1.0, smoothstep(0.0, BASE + BASE_PICCOLA * vPiccola, vAlt + (n - 0.5) * 0.08), smoothstep(-0.12, 0.08, V.y) * (1.0 - clamp(-N.y * 1.5, 0.0, 1.0)));
    a *= vVicino;
    #ifdef SOLO_PIENA
      if (a < PIENA) discard;
    #else
      if (a < 0.004) discard;
    #endif
    // la luce, tutta morbida: il sole molto avvolto (il lato in ombra è solo un poco più grigio-azzurro) e la luce del
    // cielo da sopra (la pancia della nuvola resta in ombra), tutte e due più forti verso la cima
    // (16/12) il rumore fa anche da rigonfiamenti nella luce (batuffoli chiari e pieghe in ombra), senza letture in più
    float luce = clamp((dot(N, soleDir) + 0.8) / 1.8 + (n - 0.5) * 0.95 + (n3 - 0.5) * 0.35, 0.0, 1.0), su = smoothstep(-0.7, 0.6, N.y);
    float q = (0.6 * luce + 0.4 * su) * (0.62 + 0.38 * smoothstep(0.0, 0.7, vAlt));   // (18/12) base più in ombra, cima più accesa
    // (16/12) ombre fredde e cime calde, con più stacco: prima il cumulo era di un grigio quasi uguale dappertutto
    vec3 c = mix(ombra * vec3(0.9, 0.95, 1.03), chiaro * vec3(1.02, 1.0, 0.96), smoothstep(0.08, 0.92, q));
    // le pieghe tra i rigonfiamenti appena più scure; il rumore schiarisce e scurisce un filo (non è piatta)
    c *= mix(0.9, 1.0, vOcc) * (0.97 + 0.06 * n);
    // dove la nuvola è rada (verso il contorno) la luce la attraversa: più chiara, e accesa guardando verso il sole
    float rada = 1.0 - smoothstep(0.0, 0.75, nv), verso = pow(max(dot(-V, soleDir), 0.0), 6.0);
    c = mix(c, chiaro, rada * 0.35) + chiaro * rada * rada * verso * 0.85;
    c *= vTinta;
    // (16/12) il fulmine dentro le nuvole: la luce la attraversa e le accende dall'interno, di più nel corpo pieno e vicino
    // al punto dove è caduto (a 2-3 km si spegne), blu-bianca
    if (lampi.w > 0.01) {
      float dl = distance(vW, lampi.xyz), dentroN = smoothstep(0.1, 0.8, nv);
      c = mix(c, vec3(0.78, 0.86, 1.0), clamp(lampi.w * exp(-dl / 2600.0) * (0.5 + 0.5 * dentroN) * 1.9, 0.0, 0.97));
    }
    // sotto il bianco, come il cielo: nell'immagine a colori estesi solo il disco del sole supera 1, ed è così che i
    // riflessi della lente (grafica/lente.js) sanno se il sole è coperto. Un bordo in controluce sopra 1 li lascerebbe
    // accesi dietro la nuvola (e farebbe alone col bagliore)
    c = min(c, vec3(0.98));
    gl_FragColor = vec4(mix(c, vFoschiaCol, vFoschia), a);
    #include <tonemapping_fragment>
    #include <colorspace_fragment>
  }`;

// forme: da caricaNuvole. comuni: le uniformi della foschia di scena.js. soleDir: il vettore del sole (lo muove il
// meteo). centro: { cx, cz } attorno a cui stanno le nuvole. q: la qualità (q.nuvole = quanti cumuli grandi)
export function creaNuvoleVere(forme, { comuni, soleDir, centro, q }) {
  const nebbia = `uniform vec3 nebbiaCol; uniform float nebbiaDens;\n${glslAria('nebbiaCol', 'nebbiaDens')}`;
  const vs = VERTEX.replace('__NEBBIA__', nebbia);
  // chiaro e ombra sono gli stessi oggetti in tutti i materiali: il meteo ne aggiorna uno e cambiano tutti
  const colori = { chiaro: { value: new THREE.Color('#ffffff') }, ombra: { value: new THREE.Color('#9eabb7') }, lampi: { value: new THREE.Vector4(0, 700, 0, 0) } };
  const rumore = { value: creaRumore() };
  const materiale = (defines, extra) => new THREE.ShaderMaterial({
    uniforms: { ...comuni, soleDir: { value: soleDir }, ...colori, rumore }, vertexShader: vs, fragmentShader: FRAGMENT,
    defines: { ...MORBIDEZZA, ...defines }, ...extra,
  });
  // le due passate (vedi in cima): la parte piena scrive colore e profondità; quella rada solo il colore, dove
  // davanti non c'è già una parte piena (la prova «più vicino», non «più vicino o uguale»: così la superficie già
  // disegnata dalla prima passata non si disegna due volte)
  const piena = materiale({ SOLO_PIENA: '' }, { transparent: true, depthWrite: true });
  const rada = materiale({}, { transparent: true, depthWrite: false, depthFunc: THREE.LessDepth });

  // le nuvole, famiglia per famiglia, sempre uguali (seme fisso): posto, giro, larghezza, quanto alte, tinta, forma
  const nuvole = [];
  for (const nome of ORDINE_FAMIGLIE) {
    const o = FAMIGLIE[nome], caso = rng(o.seme), quante = Math.round(q.nuvole * o.quante);
    for (let i = 0; i < quante; i++) {
      const ang = caso() * 6.283, d = o.dMin + Math.sqrt(caso()) * (o.dMax - o.dMin);
      const f = o.forme[Math.floor(caso() * o.forme.length) % o.forme.length] % forme.length;
      const largo = o.largo[0] + caso() * o.largo[1], h = o.alto[0] + caso() * o.alto[1];
      nuvole.push({
        famiglia: nome, k: i, forma: f, x: centro.cx + Math.cos(ang) * d, y: o.base[0] + caso() * o.base[1], z: centro.cz + Math.sin(ang) * d,
        giro: caso() * 6.283, largo, h, tinta: 0.95 + caso() * 0.08, vicino: o.vicino,
        alto: largo * h * forme[f].alto,   // metri, dalla base alla cima
        // quanto è schiacciata rispetto a una palla (altezza diviso mezza larghezza): serve al bordo, vedi lo shader
        tondo: Math.max(0.35, Math.min(1.4, 2 * h * forme[f].alto)),
      });
    }
  }
  const totali = Object.fromEntries(ORDINE_FAMIGLIE.map(n => [n, nuvole.filter(c => c.famiglia === n).length]));

  // per forma e livello due InstancedMesh (la parte piena e quella rada) con la stessa geometria, le stesse matrici e
  // lo stesso `dati` per copia, rifatti a ogni fotogramma. Prima tutte le parti piene, poi tutte quelle rade; dentro
  // ogni passata prima le forme lontane, poi le vicine
  const gruppo = new THREE.Group();
  gruppo.name = 'nuvole';
  const conta = forme.map(() => 0);
  for (const c of nuvole) conta[c.forma]++;
  const maglie = forme.map((F, f) => [F.vicina, F.lontana].map((geo, lontana) => {
    const max = Math.max(1, conta[f]);
    const g = geo.clone();
    g.setAttribute('dati', new THREE.InstancedBufferAttribute(new Float32Array(max * 4), 4).setUsage(THREE.DynamicDrawUsage));
    const coppia = [piena, rada].map((mat, k) => {
      const im = new THREE.InstancedMesh(g, mat, max);
      im.count = 0; im.visible = false; im.frustumCulled = false;
      im.renderOrder = (k ? 0.7 : 0.69) - (lontana ? 0.002 : 0);
      im.name = `nuvola-${f}${lontana ? '-lontana' : ''}${k ? '-rada' : ''}`;
      gruppo.add(im);
      return im;
    });
    coppia[1].instanceMatrix = coppia[0].instanceMatrix;   // una sola copia delle matrici per le due passate
    coppia[0].instanceMatrix.setUsage(THREE.DynamicDrawUsage);
    return coppia;
  }));

  const m4 = new THREE.Matrix4(), qt = new THREE.Quaternion(), sc = new THREE.Vector3(), ps = new THREE.Vector3(), su = new THREE.Vector3(0, 1, 0);
  const frustum = new THREE.Frustum(), pv = new THREE.Matrix4(), sfera = new THREE.Sphere();
  let risparmio = 0, presenzaMezzo = 0;
  const attiva = c => c.k < Math.round(totali[c.famiglia] * RISPARMIO[c.famiglia][risparmio]) && (c.famiglia !== 'mezzo' || presenzaMezzo > 0.01);
  // le nuvole «in mezzo» nascono piccole e crescono con la presenza (la radice: a 1 % sono un decimo, non spuntano grandi)
  const crescita = c => (c.famiglia === 'mezzo' ? Math.sqrt(Math.min(1, presenzaMezzo)) : 1);
  // dalla più lontana alla più vicina: dentro ogni maglia le copie si disegnano in quest'ordine, e dove due nuvole
  // rade si sovrappongono quella davanti resta davanti
  const inVista = [], perDistanza = (a, b) => b.d2 - a.d2;

  function aggiorna(camera, presenza) {
    presenzaMezzo = presenza;
    pv.multiplyMatrices(camera.projectionMatrix, camera.matrixWorldInverse);
    frustum.setFromProjectionMatrix(pv);
    const cx = camera.position.x, cy = camera.position.y, cz = camera.position.z;
    for (const m of maglie) for (const coppia of m) coppia[0].count = 0;
    inVista.length = 0;
    for (const c of nuvole) {
      if (!attiva(c)) continue;
      const s = c.largo * crescita(c);
      sfera.center.set(c.x, c.y + c.alto * 0.5, c.z); sfera.radius = s * 0.62;
      if (!frustum.intersectsSphere(sfera)) continue;
      const dx = c.x - cx, dy = sfera.center.y - cy, dz = c.z - cz;
      c.d2 = dx * dx + dy * dy + dz * dz; c.s = s;
      inVista.push(c);
    }
    inVista.sort(perDistanza);
    for (const c of inVista) {
      const s = c.s, lontana = c.d2 > (s * 4 + 300) ** 2 ? 1 : 0;
      const im = maglie[c.forma][lontana][0], k = im.count++;
      qt.setFromAxisAngle(su, c.giro); sc.set(s, s * c.h, s); ps.set(c.x, c.y, c.z);
      im.setMatrixAt(k, m4.compose(ps, qt, sc));
      im.geometry.attributes.dati.setXYZW(k, c.vicino[0], c.tondo, c.tinta, c.h);
    }
    for (const m of maglie) for (const coppia of m) {
      const im = coppia[0];
      coppia[1].count = im.count;
      coppia[0].visible = coppia[1].visible = im.count > 0;
      if (!im.count) continue;
      im.instanceMatrix.clearUpdateRanges(); im.instanceMatrix.addUpdateRange(0, im.count * 16); im.instanceMatrix.needsUpdate = true;
      const d = im.geometry.attributes.dati;
      d.clearUpdateRanges(); d.addUpdateRange(0, im.count * 4); d.needsUpdate = true;
    }
  }

  // quanto la camera sta dentro una nuvola (0 fuori, verso 1 al centro di una delle sfere della forma), per il vetro
  // che si fa bianco. Le nuvole «in mezzo» contano solo quando sono quasi piene
  const loc = new THREE.Vector3();
  function dentro(cx, cy, cz) {
    let meglio = 0;
    for (const c of nuvole) {
      if (!attiva(c) || (c.famiglia === 'mezzo' && presenzaMezzo < 0.5)) continue;
      const s = c.largo * crescita(c), dx = cx - c.x, dy = cy - c.y, dz = cz - c.z;
      if (dy < -5 || dy > c.alto + 5 || dx * dx + dz * dz > s * s * 0.36) continue;
      // nella forma (larga 1): giro all'indietro, poi diviso per la scala
      const co = Math.cos(-c.giro), si = Math.sin(-c.giro);
      loc.set((co * dx + si * dz) / s, dy / (s * c.h), (-si * dx + co * dz) / s);
      const S = forme[c.forma].sfere;
      for (let i = 0; i < S.length; i += 4) {
        const ex = loc.x - S[i], ey = loc.y - S[i + 1], ez = loc.z - S[i + 2], r = S[i + 3];
        const d2 = ex * ex + ey * ey + ez * ez;
        if (d2 < r * r) { const f = 1 - Math.sqrt(d2) / r; if (f > meglio) meglio = f; }
      }
    }
    return meglio;
  }

  // (16/12, fase E) l'impronta dei cumuli fissi (grandi e piccole) vista dall'alto, per l'ombra sul mare
  // (grafica/mare.js): 512² su 24 km, dischi morbidi e un poco storti. Si cuoce una volta
  function ombreSulMare() {
    const N = 512, lato = 24000, dati = new Uint8Array(N * N);
    for (const c of nuvole) {
      if (c.famiglia === 'mezzo') continue;
      const cx = ((c.x - centro.cx) / lato + 0.5) * N, cz = ((c.z - centro.cz) / lato + 0.5) * N, r = Math.max(1.5, c.largo * 0.5 / lato * N);
      for (let j = Math.max(1, Math.floor(cz - r * 1.3)); j <= Math.min(N - 2, cz + r * 1.3); j++) {
        for (let i = Math.max(1, Math.floor(cx - r * 1.3)); i <= Math.min(N - 2, cx + r * 1.3); i++) {
          const dx = i - cx, dz = j - cz, a = Math.atan2(dz, dx);
          const d = Math.hypot(dx, dz) / (r * (1 + 0.18 * Math.sin(a * 3 + c.giro) + 0.1 * Math.sin(a * 5 - c.giro)));
          const v = Math.round(255 * Math.max(0, Math.min(1, (1.15 - d) / 0.6)));
          if (v > dati[j * N + i]) dati[j * N + i] = v;
        }
      }
    }
    const texture = new THREE.DataTexture(dati, N, N, THREE.RedFormat, THREE.UnsignedByteType);
    texture.magFilter = THREE.LinearFilter; texture.minFilter = THREE.LinearMipmapLinearFilter; texture.generateMipmaps = true;
    texture.needsUpdate = true;
    return { texture, x: centro.cx, z: centro.cz, lato };
  }

  return {
    ombreSulMare,
    // il meteo cambia chiaro e ombra di questo materiale: sono gli stessi oggetti negli altri
    gruppo, materiale: rada, aggiorna, dentro,
    risparmia(n) { risparmio = Math.max(0, Math.min(3, n | 0)); },
    // per le prove: quante nuvole e triangoli per forma
    conta: () => maglie.map(m => m.map(coppia => coppia[0].count)),
    lista: () => nuvole.filter(attiva).map(c => ({ famiglia: c.famiglia, x: c.x, y: c.y, z: c.z, largo: c.largo, alto: c.alto })),   // per le prove
  };
}
